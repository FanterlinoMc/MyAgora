// The web (and any target without dart:io): crash reporting does nothing.
// Import `crash_reporting.dart`, never this file. The API mirrors
// `crash_reporting_native.dart`.

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

class CrashReporting {
  CrashReporting._();

  /// Always false here: there is no Crashlytics on this target.
  static bool get isEnabled => false;

  static Future<void> init() async {}

  static void recordFlutterError(
    FlutterErrorDetails details, {
    bool fatal = true,
  }) {}

  static void recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) {}

  static void recordLoggedError(
    String message, [
    Object? error,
    StackTrace? stack,
  ]) {}

  static void attachRouter(GoRouter router) {}
}
