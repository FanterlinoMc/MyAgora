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
  //   1. The production ranking writer is running (server-side
  //      `refresh_top_ranks` on a schedule — `enableTopRanksWriter` is dev-only).
  //   2. At least one full calendar month of ranking snapshots has been saved.
  //      NOTE: `capture_monthly_ranking_snapshot()` is currently fired only by
  //      `monthlyMoversProvider`, which this switch stops watching — so with
  //      it off, nothing captures snapshots from the app. Capture must be
  //      scheduled server-side first, or turning this on will show nothing.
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
