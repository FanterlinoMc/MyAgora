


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

  // Initialize mobile network helper for better connectivity detection
  await MobileNetworkHelper().initialize();

  // Initialize Firebase using the service
  debugPrint('Starting Firebase initialization...');
  await FirebaseService.initialize();
  debugPrint(
      'Firebase initialization completed. Status: ${FirebaseService.isInitialized}');

  // Initialize local notification service
  await LocalNotificationService().initialize();

  runApp(KeyboardVisibilityProvider(
    child: const ProviderScope(child: MyApp()),
  ));

  // After the app is running, prompt for notification permission and
  // initialize Firebase Messaging only if the user grants permission.
  // Use a short delay to let the UI settle and ensure navigator has a context.
  kIsWeb
      ? Future.microtask(() async {
          await Future.delayed(const Duration(milliseconds: 500));
          final ctx = appNavigatorKey.currentContext;
          if (ctx != null) {
            await LocalNotificationService().requestPermissionAndInitFcm(ctx);
          }
        })
      : await Future.delayed(const Duration(milliseconds: 10));

  // Start in-app TopRanksWriter in non-production environments. This
  // keeps ranking writes local for testing/development. Disable in
  // production to avoid multiple writers running across clients.
  if (AppConfig.enableTopRanksWriter) {
    try {
      final topRanksWriter = TopRanksWriter();
      topRanksWriter.start();
      // Keep reference if later shutdown is needed (not stored globally intentionally).
      debugPrint('TopRanksWriter started (development mode)');
    } catch (e) {
      debugPrint('Failed to start TopRanksWriter: $e');
    }
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch for language changes
    final currentLocale = ref.watch(languageProvider);
    final themeMode = ref.watch(themeProvider);

    // Load cached route state on app startup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(cacheState.notifier).loadRouteSates();

      // Trigger ranking initialization in background
      // This calculates ranking scores for all stores
      ref.read(initializeRankingsProvider);
    });

    // Warm up deep link service so it starts listening on app start
    // (no-op if already initialized).
    // ignore: unused_result
    ref.read(deepLinkServiceProvider);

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
          appBarTheme: const AppBarTheme(centerTitle: true),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30)),
            ),
          ),
          textTheme: const TextTheme(),
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          useMaterial3: true,
          colorSchemeSeed: appBarColor,
          appBarTheme: const AppBarTheme(centerTitle: true),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30)),
            ),
          ),
          scaffoldBackgroundColor: const Color(0xFF121212),
          cardColor: const Color(0xFF1E1E1E),
          textTheme: const TextTheme().apply(
            bodyColor: Colors.white,
            displayColor: Colors.white,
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
