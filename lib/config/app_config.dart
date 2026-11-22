import 'package:flutter/foundation.dart';

class AppConfig {
  // App Information
  // The in-app brand: "MyAgora" (CTO, 2026-11-22; was "Agora"). MyAgoraz is the company,
  // domain and store-listing name, and the package id stays myagoraz.
  static const String appName = 'MyAgora';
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
  // Crashlytics collection (Android and iOS; there is none on the web). Read
  // by CrashReporting.init, which passes it to
  // setCrashlyticsCollectionEnabled. Off in debug, on in profile and release.
  static bool get enableCrashlytics => !kDebugMode;

  // Feature Flags
  static bool get enableLogging => !isProduction;
  static bool get enableDebugBanner => isDevelopment;
  // Ranking scores are written only by the server: pg_cron job
  // `refresh_top_ranks`, every 15 minutes (CLAUDE.md, The ranking). The
  // client writer and its `enableTopRanksWriter` switch were removed on
  // 2026-09-15.

  // Show lightweight ranking debug labels in the UI (storeId, score, updatedAt)
  static bool get enableRankingDebugLabels => isDevelopment;

  // Month-over-month rank movement ("Monthly movers", "Up 2 since last month",
  // the movement arrows beside a store's rank on its profile, its dashboard
  // and its products). OFF by founder decision M-15 (D-10c): the claim ledger
  // allows in-session movement only, and no monthly movers until Phase 3.
  // In-session movement — the Ranked board's deltas against the previous live
  // update — is NOT behind this switch and stays visible.
  //
  // With this off, every gated surface renders nothing (no empty card, no
  // leftover gap) and its providers are never watched, so no
  // `get_monthly_movers` query runs. The code is kept intact behind the switch.
  //
  // Do not turn this on until ALL of these are true:
  //   1. The server ranking writer is alive: pg_cron job `refresh_top_ranks`
  //      (every 15 minutes) is still stamping `top_ranks.updated_at`.
  //   2. At least one full calendar month of ranking snapshots has been saved
  //      by the daily pg_cron job `capture_monthly_ranking_snapshot`. Confirm
  //      the job exists in `cron.job` first (CLAUDE.md, The ranking). The app
  //      captures nothing while this switch is off: `monthlyMoversProvider`
  //      is never watched.
  //   3. Every category that shows movement has at least five ranked stores.
  static bool get showMonthlyRankMovement => false;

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
