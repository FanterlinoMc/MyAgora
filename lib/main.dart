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
import 'core/deep_links/application/providers/deep_link_service.dart';
import 'helpers/change_notifiiers.dart';
import 'helpers/error_handler.dart';
import 'helpers/mobile_network_helper.dart';
import 'helpers/network_status.dart' as net;
import 'helpers/router.dart';
import 'l10n/app_localizations.dart';
import 'providers/language_provider.dart';
import 'providers/realtime_ranking_providers.dart';
import 'providers/theme_provider.dart';
import 'scroll_behavior.dart';
import 'services/firebase_service.dart';
import 'services/top_ranks_writer.dart';
import 'services/user_interaction_service.dart';

Future<void> main() async {
  // Clean URLs for Flutter web (no #)
  setPathUrlStrategy();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarIconBrightness: Brightness.dark,
      statusBarColor: Color(0x00000000))); // Transparent

  WidgetsFlutterBinding.ensureInitialized();

  // Initialize error handling for production
  ErrorHandler.initialize();

  // Initialize Firebase and other services in parallel
  debugPrint('Starting initialization...');
  await Future.wait<void>(
    [
      FirebaseService.initialize(),
      MobileNetworkHelper().initialize(),
      LocalNotificationService().initialize(),
    ],
    eagerError: false,
  );
  debugPrint(
      'Initialization completed. Firebase: ${FirebaseService.isInitialized}');

  runApp(KeyboardVisibilityProvider(
    child: const ProviderScope(child: MyApp()),
  ));

  // After the app is running, prompt for notification permission and
  // initialize Firebase Messaging in the background (non-blocking)
  if (kIsWeb) {
    Future.microtask(() async {
      await Future.delayed(const Duration(milliseconds: 300));
      final ctx = appNavigatorKey.currentContext;
      if (ctx != null) {
        await LocalNotificationService().requestPermissionAndInitFcm(ctx);
      }
    });
  }

  // Start in-app TopRanksWriter in non-production environments in background
  if (AppConfig.enableTopRanksWriter) {
    Future.microtask(() async {
      try {
        final topRanksWriter = TopRanksWriter();
        topRanksWriter.start();
        debugPrint('TopRanksWriter started (development mode)');
      } catch (e) {
        debugPrint('Failed to start TopRanksWriter: $e');
      }
    });
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch for language changes
    final currentLocale = ref.watch(languageProvider);
    final themeMode = ref.watch(themeProvider);

    // Load cached route state on app startup (non-blocking)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Load route state in background
      Future.microtask(() => ref.read(cacheState.notifier).loadRouteSates());

      // Trigger ranking initialization in background
      // This calculates ranking scores for all stores
      Future.microtask(() => ref.read(initializeRankingsProvider));
    });

    // Warm up deep link service in background
    // (no-op if already initialized).
    Future.microtask(() {
      // ignore: unused_result
      ref.read(deepLinkServiceProvider);
    });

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
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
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
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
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
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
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
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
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
        routerConfig: clowdRouter,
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
          return StreamBuilder<bool>(
            stream: net.onConnectivityChanged,
            initialData: net.isOnline,
            builder: (context, snap) {
              final online = snap.data ?? true;
              if (online) return content;
              return Column(
                children: [
                  Container(
                    width: double.infinity,
                    color: Colors.red.withOpacity(0.9),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Icon(Icons.wifi_off, color: Colors.white),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppLocalizations.of(context)
                                    ?.offlineBannerMessage ??
                                'You are offline. Some features may be unavailable.',
                            style: bodyLarge.copyWith(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: content),
                ],
              );
            },
          );
        },
        // Performance settings
        showPerformanceOverlay: AppConfig.showPerformanceOverlay,
        // showSemanticsDebugger: AppConfig.showSemanticsDebugger,
      ),
    );
  }
}
