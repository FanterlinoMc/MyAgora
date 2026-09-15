// Crash reporting with Firebase Crashlytics: Android and iOS only.
//
// Crashlytics has no web implementation, and the app is live on the web. The
// web build compiles `crash_reporting_stub.dart`, whose methods do nothing,
// so `flutter build web` never imports `firebase_crashlytics` at all (the
// plugin declares only android and ios). Every other target compiles
// `crash_reporting_native.dart`, which also checks the platform at run time
// (Android or iOS) before calling the plugin.
//
// Both files expose the same `CrashReporting` API:
//   init()                     after Firebase.initializeApp; turns collection
//                              on outside debug (AppConfig.enableCrashlytics)
//   recordFlutterError(d)      from FlutterError.onError (ErrorHandler)
//   recordError(e, s)          from PlatformDispatcher.onError (ErrorHandler)
//   recordLoggedError(m, e, s) from AppLogger.error / wtf (non-fatal)
//   attachRouter(router)       keeps the `route` custom key current
//
// What is sent, and what is kept out, is in `crash_reporting_rules.dart`.

export 'crash_reporting_stub.dart'
    if (dart.library.io) 'crash_reporting_native.dart';
