import 'package:flutter/foundation.dart';

class AppConfig {
  // App Information
  static const String appName = 'myagoraz';
  static const String appVersion = '1.0.0';

  // Environment Configuration
  static bool get isProduction => kReleaseMode;
  static bool get isDevelopment => kDebugMode;
  static bool get isProfile => kProfileMode;

  // API Configuration
  static String get baseUrl {
    if (isProduction) {
      return 'https://api.myagoraz.com';
    } else {
      return 'https://dev-api.myagoraz.com';
    }
  }

  // Firebase Configuration
  static bool get enableAnalytics => isProduction;
  static bool get enableCrashlytics => isProduction;

  // Feature Flags
  static bool get enableLogging => !isProduction;
  static bool get enableDebugBanner => isDevelopment;
  // Enables the in-app SupabaseTopRanksWriter (development/testing only).
  // Deliberately false in production: every client running this would be a
  // competing writer to the shared `top_ranks` table. main.dart also skips it
  // on web entirely.
  //
  // KNOWN GAP: because of the above, nothing writes ranking scores in a
  // production build — the ranking is only refreshed by developer devices.
  // The fix is a scheduled server-side job (Supabase edge/cron function) that
  // owns ranking writes; this flag should stay dev-only regardless.
  static bool get enableTopRanksWriter => isDevelopment;

  // Show lightweight ranking debug labels in the UI (storeId, score, updatedAt)
  static bool get enableRankingDebugLabels => isDevelopment;

  // Performance Settings
  static int get cacheMaxSize => isProduction ? 100 : 50; // MB
  static Duration get networkTimeout => const Duration(seconds: 30);
  static int get maxRetryAttempts => 3;

  // UI Configuration
  static double get animationDuration => 300.0; // milliseconds
  static bool get enableHapticFeedback => true;

  // Security Settings
  static bool get enableNetworkSecurity => isProduction;
  static bool get enableCertificatePinning => isProduction;

  // Development Only Settings
  static bool get showPerformanceOverlay => isDevelopment && false;
  static bool get showSemanticsDebugger => isDevelopment && false;

  // Performance Monitoring
  static bool get enablePerformanceMonitoring => isDevelopment;
  static bool get enableRebuildTracking => isDevelopment;
  static bool get enableMemoryMonitoring => isDevelopment;
}
