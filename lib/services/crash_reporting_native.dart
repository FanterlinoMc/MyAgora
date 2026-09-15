// Android and iOS: Firebase Crashlytics. Import `crash_reporting.dart`, never
// this file, or the web build pulls in the plugin.
//
// Every method is safe to call at any time: before `init()`, in debug, on a
// desktop target, or when Firebase failed to start, it does nothing. A
// failing plugin call is swallowed, because an error while reporting an
// error must not become a second error.
//
// This file must not import `helpers/app_logger.dart`: AppLogger calls in
// here, and logging a reporting failure through it would loop.

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';
import 'crash_reporting_rules.dart';

class CrashReporting {
  CrashReporting._();

  static bool _enabled = false;
  static bool _initStarted = false;
  static StreamSubscription<AuthState>? _authSubscription;
  static String? _lastUserIdentifier;
  static GoRouter? _router;
  static String? _lastRoute;
  static final NonFatalBudget _nonFatalBudget = NonFatalBudget();

  /// Whether reports are being sent: Android or iOS, Firebase initialised,
  /// and `AppConfig.enableCrashlytics` (off in debug builds).
  static bool get isEnabled => _enabled;

  static bool get _supportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Call once, after `Firebase.initializeApp` (FirebaseService.initialize).
  /// Errors raised before this are logged but not reported.
  static Future<void> init() async {
    if (_initStarted || !_supportedPlatform) return;
    _initStarted = true;
    try {
      if (Firebase.apps.isEmpty) {
        debugPrint('CrashReporting: Firebase is not initialised; reports are off.');
        return;
      }
      final collect = AppConfig.enableCrashlytics;
      // Persists across launches, so a debug run leaves collection off until
      // the next release launch turns it back on.
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(collect);
      if (!collect) return;
      _enabled = true;
      _followSignedInUser();
      _reportRoute();
    } catch (e) {
      _enabled = false;
      debugPrint('CrashReporting: init failed, reports are off: $e');
    }
  }

  /// An error caught by the Flutter framework (FlutterError.onError).
  ///
  /// Sent through `recordError`, not the plugin's `recordFlutterError`, which
  /// also calls `FlutterError.presentError`: release builds have never dumped
  /// framework errors to the console, and this keeps it that way.
  static void recordFlutterError(
    FlutterErrorDetails details, {
    bool fatal = true,
  }) {
    if (!_enabled) return;
    final exception = scrubForCrashReport(details.exceptionAsString());
    final context = details.context
        ?.toStringDeep(minLevel: DiagnosticLevel.info)
        .trim();
    final reason = (context == null || context.isEmpty)
        ? null
        : scrubForCrashReport(context);
    final information = <Object>[];
    try {
      final collected = details.informationCollector?.call();
      if (collected != null) {
        for (final node in collected) {
          information.add(scrubForCrashReport(node.toString()));
        }
      }
    } catch (_) {
      // A collector that throws must not stop the report itself.
    }
    _quietly(() => FirebaseCrashlytics.instance.recordError(
          exception,
          details.stack,
          reason: reason,
          information: information,
          printDetails: false,
          fatal: fatal,
        ));
  }

  /// An uncaught error (PlatformDispatcher.onError), or any caught error a
  /// caller wants reported with its own stack.
  static void recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
    bool fatal = false,
  }) {
    if (!_enabled) return;
    _quietly(() => FirebaseCrashlytics.instance.recordError(
          scrubForCrashReport(error.toString()),
          stack ?? StackTrace.current,
          reason: reason == null ? null : scrubForCrashReport(reason),
          printDetails: false,
          fatal: fatal,
        ));
  }

  /// A non-fatal report for `AppLogger.error` / `AppLogger.wtf`.
  ///
  /// The exception is the error when there is one, and the log message is the
  /// reason. A message logged without an error becomes the exception itself.
  /// Without a stack, the stack is taken here, so its top frames are
  /// AppLogger and the line that logged. Each distinct report is sent once
  /// per session, and at most [kNonFatalReportsPerSession] are sent.
  static void recordLoggedError(
    String message, [
    Object? error,
    StackTrace? stack,
  ]) {
    if (!_enabled) return;
    final scrubbedMessage = scrubForCrashReport(message);
    final exception =
        error == null ? scrubbedMessage : scrubForCrashReport(error.toString());
    final reason = error == null ? null : scrubbedMessage;
    if (!_nonFatalBudget.admit('$exception\n$reason')) return;
    final trace = stack ?? StackTrace.current;
    _quietly(() => FirebaseCrashlytics.instance.recordError(
          exception,
          trace,
          reason: reason,
          printDetails: false,
        ));
  }

  /// Keeps the `route` custom key on the matched route template. Safe to call
  /// on every build: the same router is ignored, and a new one replaces the
  /// old listener.
  static void attachRouter(GoRouter router) {
    if (!_supportedPlatform || identical(_router, router)) return;
    try {
      _router?.routerDelegate.removeListener(_reportRoute);
    } catch (_) {
      // The previous router may already be disposed.
    }
    _router = router;
    router.routerDelegate.addListener(_reportRoute);
    _reportRoute();
  }

  static void _reportRoute() {
    if (!_enabled) return;
    final router = _router;
    if (router == null) return;
    String? fullPath;
    try {
      final configuration = router.routerDelegate.currentConfiguration;
      fullPath = configuration.isEmpty ? null : configuration.fullPath;
    } catch (_) {
      return;
    }
    final route = crashRouteKey(fullPath);
    if (route == _lastRoute) return;
    _lastRoute = route;
    _quietly(() => FirebaseCrashlytics.instance.setCustomKey('route', route));
  }

  /// The user identifier is the Supabase auth uuid while signed in, and
  /// empty otherwise. No email, name or phone is ever set.
  static void _followSignedInUser() {
    try {
      final auth = Supabase.instance.client.auth;
      _setUserIdentifier(auth.currentUser?.id);
      _authSubscription ??= auth.onAuthStateChange.listen(
        (state) => _setUserIdentifier(state.session?.user.id),
        onError: (Object _) {},
      );
    } catch (_) {
      // Supabase did not initialise: reports go out without a user id.
    }
  }

  static void _setUserIdentifier(String? userId) {
    final identifier = crashUserIdentifier(userId);
    if (identifier == _lastUserIdentifier) return;
    _lastUserIdentifier = identifier;
    _quietly(
      () => FirebaseCrashlytics.instance.setUserIdentifier(identifier),
    );
  }

  static void _quietly(Future<void> Function() call) {
    unawaited(() async {
      try {
        await call();
      } catch (e) {
        if (kDebugMode) debugPrint('CrashReporting: plugin call failed: $e');
      }
    }());
  }
}
