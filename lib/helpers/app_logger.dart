import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

import '../services/crash_reporting.dart';

class AppLogger {
  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 2,
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      printTime: true,
    ),
    level: kDebugMode ? Level.debug : Level.info,
  );

  static void debug(String message, [dynamic error, StackTrace? stackTrace]) {
    if (kDebugMode) {
      _logger.d(message, error: error, stackTrace: stackTrace);
    }
  }

  static void info(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.i(message, error: error, stackTrace: stackTrace);
  }

  static void warning(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.w(message, error: error, stackTrace: stackTrace);
  }

  /// Logs, and on Android/iOS release builds sends a non-fatal Crashlytics
  /// report (deduplicated and capped per session; see crash_reporting.dart).
  static void error(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.e(message, error: error, stackTrace: stackTrace);
    CrashReporting.recordLoggedError(message, error, stackTrace);
  }

  /// Logs like [error] without reporting to Crashlytics. For the global
  /// handlers (ErrorHandler, main's zone), which report the error themselves
  /// as fatal and would otherwise send it twice.
  static void errorLocal(String message,
      [dynamic error, StackTrace? stackTrace]) {
    _logger.e(message, error: error, stackTrace: stackTrace);
  }

  static void wtf(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.f(message, error: error, stackTrace: stackTrace);
    CrashReporting.recordLoggedError(message, error, stackTrace);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    error('NoSuchMethod: ${invocation.memberName}');
    return super.noSuchMethod(invocation);
  }
}
