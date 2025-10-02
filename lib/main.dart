import 'package:clowdstores/Widgets/text_styles.dart';
import 'package:clowdstores/l10n/app_localizations.dart';
import 'package:clowdstores/services/firebase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'package:url_strategy/url_strategy.dart';
import 'dart:html' as html;

import 'Data/local_notification_service.dart';
import 'config/app_config.dart';
import 'helpers/error_handler.dart';
import 'helpers/seo_meta.dart';
import 'helpers/router.dart';
import 'providers/language_provider.dart';
import 'providers/theme_provider.dart';
import 'scroll_behavior.dart';

Future<void> main() async {
  // Clean URLs for Flutter web (no #)
  setPathUrlStrategy();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarIconBrightness: Brightness.dark,
      statusBarColor: Color(0x00000000))); // Transparent

  WidgetsFlutterBinding.ensureInitialized();

  // Initialize error handling for production
  ErrorHandler.initialize();

  // Initialize Firebase using the service
  debugPrint('Starting Firebase initialization...');
  await FirebaseService.initialize();
  debugPrint(
      'Firebase initialization completed. Status: ${FirebaseService.isInitialized}');

  // Initialize local notification service
  await LocalNotificationService().initialize();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch for language changes
    final currentLocale = ref.watch(languageProvider);
    final themeMode = ref.watch(themeProvider);

    return MaterialApp.router(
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
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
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
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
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

        // Basic dynamic SEO per navigation (can be extended per route)
        final uri = Uri.base;
        final path = uri.path;
        final isHome = path == '/' || path.isEmpty;
        final title = isHome
            ? 'CloudeStores – قارن أسعار الأزياء المحلية في مصر'
            : 'CloudeStores – ' + path.replaceAll('/', ' ').trim();
        SeoMetaHelper.setTitle(title);
        SeoMetaHelper.setMeta(
          name: 'description',
          content:
              'اكتشف أفضل العروض من العلامات والمتاجر المصرية. قارن الأسعار في القاهرة والإسكندرية وباقي المحافظات.',
        );
        SeoMetaHelper.setProperty(
          property: 'og:title',
          content: title,
        );
        SeoMetaHelper.setProperty(
          property: 'og:url',
          content: html.window.location.href,
        );

        return ResponsiveBreakpoints.builder(
          child: child!,
          breakpoints: const [
            Breakpoint(start: 0, end: 450, name: MOBILE),
            Breakpoint(start: 451, end: 800, name: TABLET),
            Breakpoint(start: 801, end: 1920, name: DESKTOP),
            Breakpoint(start: 1921, end: double.infinity, name: '4K'),
          ],
        );
      },
      // Performance settings
      showPerformanceOverlay: AppConfig.showPerformanceOverlay,
      // showSemanticsDebugger: AppConfig.showSemanticsDebugger,
    );
  }
}
