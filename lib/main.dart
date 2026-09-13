import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:url_strategy/url_strategy.dart';

import 'Data/local_notification_service.dart';
import 'Widgets/text_styles.dart';
import 'config/app_config.dart';
import 'config/supabase_config.dart';
import 'core/deep_links/application/providers/deep_link_service.dart';
import 'helpers/app_logger.dart';
import 'helpers/change_notifiiers.dart';
import 'helpers/error_handler.dart';
import 'helpers/mobile_network_helper.dart';
import 'helpers/router.dart';
import 'l10n/app_localizations.dart';
import 'providers/language_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/realtime_ranking_providers.dart';
import 'providers/system_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/video_optimization_providers.dart' as video_providers;
import 'scroll_behavior.dart';
import 'ui/Notification/global_event_overlay.dart';
import 'services/firebase_service.dart';
import 'services/network_handling_service.dart';
import 'services/supabase/supabase_client.dart';
import 'services/supabase/realtime/supabase_realtime_service.dart';
import 'services/supabase/realtime/supabase_top_ranks_writer.dart';
import 'services/event_bus/app_event_bus.dart';
import 'services/user_interaction_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await FirebaseService.initialize();
  await LocalNotificationService().initialize();

  if (message.notification != null) {
    return;
  }

  final payload = <String, dynamic>{
    ...message.data,
    if (message.messageId != null && message.messageId!.trim().isNotEmpty)
      'notificationId': message.messageId,
    if ((message.data['title'] ?? '').toString().trim().isEmpty &&
        message.notification?.title != null)
      'title': message.notification!.title,
    if ((message.data['body'] ?? '').toString().trim().isEmpty &&
        message.notification?.body != null)
      'body': message.notification!.body,
  };

  final title = payload['title']?.toString().trim();
  final body = payload['body']?.toString().trim();
  if (title == null || title.isEmpty || body == null || body.isEmpty) {
    return;
  }

  await LocalNotificationService.showBackgroundRemoteMessageNotification(
    title: title,
    body: body,
    payload: payload,
  );
}

void main() {
  // CRITICAL: Everything must run in the SAME zone for Flutter Web compatibility
  // This prevents "Zone mismatch" fatal errors
  runZonedGuarded<void>(
    () async {
      // MUST be FIRST and INSIDE the same zone as runApp()
      WidgetsFlutterBinding.ensureInitialized();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // Now safe to call platform-specific code after binding is ready
      setPathUrlStrategy();

      // Safe to set system UI after binding initialization
      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          statusBarIconBrightness: Brightness.dark,
          statusBarColor: Color(0x00000000), // Transparent
        ),
      );

      // Initialize error handling for production (must be in same zone)
      ErrorHandler.initialize();

      // Initialize Supabase and Firebase services in parallel
      try {
        // Initialize Supabase FIRST (replaces Firebase for most operations)
        await SupabaseClientManager.initialize(
          supabaseUrl: SupabaseConfig.projectUrl,
          supabaseAnonKey: SupabaseConfig.anonKey,
        );
        AppLogger.info('✓ Supabase initialized successfully');
      } catch (e) {
        AppLogger.error('✗ Supabase initialization failed: $e');
      }

      // Initialize other services in parallel
      await Future.wait<void>(
        [
          FirebaseService.initialize(),
          MobileNetworkHelper().initialize(),
          NetworkHandlingService().initialize(),
          LocalNotificationService().initialize(),
        ],
        eagerError: false,
      );
      AppLogger.info(
        'Initialization completed. Firebase: ${FirebaseService.isInitialized}',
      );

      // runApp MUST be in the same zone as ensureInitialized()
      runApp(const KeyboardVisibilityProvider(
        child: ProviderScope(child: MyApp()),
      ));

      // After the app is running, prompt for notification permission and
      // initialize Firebase Messaging in the background (non-blocking)
      if (kIsWeb) {
        // Use addPostFrameCallback to ensure widget tree is built
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Future.delayed(const Duration(milliseconds: 500), () async {
            try {
              final ctx = appNavigatorKey.currentContext;
              if (ctx != null && ctx.mounted) {
                await LocalNotificationService().initialize();
              }
            } catch (e) {
              AppLogger.error('FCM initialization error: $e');
            }
          });
        });
      }

      // Supabase initialization is handled above
    },
    (error, stack) {
      // Global error handler for uncaught async errors
      AppLogger.error('Uncaught error: $error', error, stack);
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'main',
          informationCollector: () sync* {
            yield DiagnosticsNode.message('Unhandled zone exception');
          },
        ),
      );
    },
  );
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  SupabaseTopRanksWriter? _topRanksWriter;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      ref.read(supabaseRealtimeServiceProvider).initialize();

      if (AppConfig.enableTopRanksWriter && !kIsWeb) {
        final eventBus = ref.read(eventBusProvider);
        _topRanksWriter =
            SupabaseTopRanksWriter(Supabase.instance.client, eventBus);
        _topRanksWriter!.start();
      } else if (AppConfig.enableTopRanksWriter && kIsWeb) {
        AppLogger.info(
          'Skipping SupabaseTopRanksWriter on web: client-side ranking writes should run on a backend path.',
        );
      }

      Future.microtask(() => ref.read(cacheState.notifier).loadRouteSates());
      Future.microtask(() => ref.read(notificationCenterProvider.notifier));
      Future.microtask(() => ref.read(notificationForegroundBridgeProvider));
      Future.microtask(() => ref.read(localNotificationTapBridgeProvider));
      Future.microtask(() => ref.read(initializeRankingsProvider));
      Future.microtask(() => ref.read(deepLinkServiceProvider));
    });
  }

  @override
  void dispose() {
    _topRanksWriter?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch for language changes
    final currentLocale = ref.watch(languageProvider);
    final themeMode = ref.watch(themeProvider);
    // Positive tracking pulls Arabic's joined letters apart, so button labels
    // carry none in Arabic (same rule as AgoraTokens.arabic()).
    final buttonLetterSpacing =
        currentLocale.languageCode == 'ar' ? 0.0 : 0.5;

    return GestureDetector(
      onTap: () {
        // Track user interaction for web autoplay policy
        UserInteractionService().markUserInteraction();
      },
      onPanStart: (_) {
        // Track user interaction for web autoplay policy
        UserInteractionService().markUserInteraction();
      },
      child: MaterialApp.router(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        scrollBehavior: MyCustomScrollBehavior(),
        locale: currentLocale, // Use the current locale from provider
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: appBarColor,
          brightness: Brightness.light,
          // Per-locale brand face. Alexandria was referenced by styles for
          // years but never applied app-wide: the font was not registered in
          // pubspec (fixed 576fce6a) and this theme set no family, so Arabic
          // fell back to the default face. Latin numerals inside Arabic text
          // (prices, ranks) are pinned back to Roboto via AgoraTokens.numerals.
          fontFamily:
              currentLocale.languageCode == 'ar' ? 'Alexandria' : 'Roboto',
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            elevation: 0,
          ),
          // Enhanced button theme with modern radius
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(12), // Modern, not pill-shaped
              ),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              minimumSize: const Size(0, 48), // Accessibility
              textStyle: TextStyle(
                fontWeight: FontWeight.w600,
                letterSpacing: buttonLetterSpacing,
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              minimumSize: const Size(0, 48),
              side: BorderSide(
                width: 1.5,
                color: appBarColor.withOpacity(0.3),
              ),
              textStyle: TextStyle(
                fontWeight: FontWeight.w600,
                letterSpacing: buttonLetterSpacing,
              ),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          // Enhanced card theme with subtle border
          cardTheme: CardThemeData(
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: Colors.black.withOpacity(0.08),
                width: 1,
              ),
            ),
          ),
          // Input decoration theme
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.black.withOpacity(0.2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: appBarColor,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
          // Dialog theme
          dialogTheme: const DialogThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
            elevation: 8,
          ),
          // Bottom sheet theme
          bottomSheetTheme: const BottomSheetThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            clipBehavior: Clip.antiAlias,
          ),
          textTheme: const TextTheme(),
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          useMaterial3: true,
          colorSchemeSeed: appBarColor,
          // Same per-locale family as the light theme above.
          fontFamily:
              currentLocale.languageCode == 'ar' ? 'Alexandria' : 'Roboto',
          appBarTheme: const AppBarTheme(
            centerTitle: true,
            elevation: 0,
          ),
          // Enhanced button theme for dark mode
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              minimumSize: const Size(0, 48),
              textStyle: TextStyle(
                fontWeight: FontWeight.w600,
                letterSpacing: buttonLetterSpacing,
              ),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              minimumSize: const Size(0, 48),
              side: BorderSide(
                width: 1.5,
                color: Colors.white.withOpacity(0.3),
              ),
              textStyle: TextStyle(
                fontWeight: FontWeight.w600,
                letterSpacing: buttonLetterSpacing,
              ),
            ),
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          // Enhanced card theme for dark mode
          cardTheme: CardThemeData(
            elevation: 0,
            clipBehavior: Clip.antiAlias,
            surfaceTintColor: Colors.transparent,
            color: const Color(0xFF151A20), // Blue-grey, warmer
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: Colors.white.withOpacity(0.08),
                width: 1,
              ),
            ),
          ),
          // Input decoration theme for dark mode
          inputDecorationTheme: InputDecorationTheme(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: Colors.white.withOpacity(0.2),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: appBarColor.withOpacity(0.8),
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
          // Dialog theme for dark mode
          dialogTheme: const DialogThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(16)),
            ),
            elevation: 8,
            backgroundColor: Color(0xFF151A20),
          ),
          // Bottom sheet theme for dark mode
          bottomSheetTheme: const BottomSheetThemeData(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            backgroundColor: Color(0xFF151A20),
          ),
          scaffoldBackgroundColor: const Color(0xFF0A0E12), // Blue-tinted dark
          cardColor: const Color(0xFF151A20), // Blue-grey
          textTheme: const TextTheme().apply(
            bodyColor: const Color(0xFFE8EDF2), // Softer white
            displayColor: const Color(0xFFE8EDF2),
          ),
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        themeMode: themeMode,
        routerConfig: ref.watch(routerProvider),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'), // English
          Locale('ar'), // Arabic
        ],
        // Production-ready builder with error handling
        builder: (context, child) {
          // Handle errors at the widget level
          ErrorWidget.builder = (FlutterErrorDetails details) {
            return ErrorHandler.errorWidget(details.toString());
          };

          Widget content = ResponsiveBreakpoints.builder(
            child: child!,
            breakpoints: const [
              Breakpoint(start: 0, end: 450, name: MOBILE),
              Breakpoint(start: 451, end: 800, name: TABLET),
              Breakpoint(start: 801, end: 1920, name: DESKTOP),
              Breakpoint(start: 1921, end: 9999, name: '4K'),
            ],
          );

          // Global offline banner (web aware)
          final online = ref.watch(video_providers.isOnlineProvider);
          final schemaReady = ref.watch(supabaseSchemaReadyProvider);

          return Column(
            children: [
              if (!online)
                Container(
                  width: double.infinity,
                  color: Colors.red.withOpacity(0.9),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.wifi_off, color: Colors.white),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context)?.offlineBannerMessage ??
                              'You are offline. Some features may be unavailable.',
                          style: bodyLarge.copyWith(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              if (!schemaReady)
                Container(
                  width: double.infinity,
                  color: Colors.orange.shade900,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.warning, color: Colors.white),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context)
                                  ?.arFixBDatabaseNotSetup ??
                              'Database Not Setup! Please run "supabase/migrations/20260314_init_schema.sql" in your Supabase SQL Editor to enable data storage.',
                          style: bodyMedium.copyWith(
                              color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(supabaseSchemaReadyProvider.notifier)
                            .checkReadiness(),
                        child: Text(
                            (AppLocalizations.of(context)?.retry ?? 'Retry')
                                .toUpperCase(),
                            style: const TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: GlobalEventOverlay(child: content),
              ),
            ],
          );
        },
        // Performance settings
        showPerformanceOverlay: AppConfig.showPerformanceOverlay,
        // showSemanticsDebugger: AppConfig.showSemanticsDebugger,
      ),
    );
  }
}
