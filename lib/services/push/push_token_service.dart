// Real push notifications, device half: ask for the FCM token at the right
// moment, keep it stored for the signed-in user, and take it away again when
// they leave.
//
// What this file is and is not:
//   * It is the ONLY place in the app that calls `getToken()`. The receive half
//     (the background handler in `main.dart`, `NotificationForegroundBridge` in
//     messaging's `notification_provider.dart`, the Android FCM service in the
//     manifest) was already wired and is untouched.
//   * There is no sender. Nothing pushes yet. Once the CTO adds the Firebase
//     credentials and someone writes a sender, a stored token is all it needs.
//   * Every failure is silent: no Firebase configuration, a denied permission,
//     a browser with no push support, a database with no token store. The
//     reader sees no error and the app does not crash. The in-app inbox, its
//     badge and the local banner do not depend on any of this.
//
// Permission timing — the two bugs the 2026-09-24 notification audit named:
//   * Android used to ask at cold start, from
//     `LocalNotificationService.initialize()`, before anyone had signed in. We
//     now ask from [_registerFor], i.e. after sign-in, through
//     `FirebaseMessaging.requestPermission()` (which raises the Android 13+
//     POST_NOTIFICATIONS prompt — `FlutterFirebasePermissionManager` asks for
//     exactly that permission). Messaging still has to delete its cold-start
//     ask; see the report.
//   * Web used to ask when a notification arrived, outside a user gesture,
//     which browsers routinely deny for good. This file never asks on web by
//     itself: [enableFromUserGesture] does, and it must be called from a real
//     tap. The notifications page is messaging's, so the method is exposed
//     rather than wired here.
//
// Who starts it: `FirebaseService.initialize()`, in its `finally`, once Firebase
// is up. [start] is idempotent and returns immediately in the FCM background
// isolate (where Supabase was never initialised).

import 'dart:async';
import 'dart:ui' as ui;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:universal_html/html.dart' as html;

import '../../config/app_config.dart';
import '../../helpers/app_logger.dart';
import 'push_config.dart';
import 'push_token_repository.dart';

/// What a caller (messaging's notifications page, a settings row) needs to know
/// before it offers to turn push on.
@immutable
class PushAvailability {
  const PushAvailability({
    required this.supported,
    required this.configured,
    required this.granted,
    required this.canAsk,
  });

  /// This platform can hold an FCM token (android, ios, web) and, on web, the
  /// browser supports push at all.
  final bool supported;

  /// Web only: a VAPID public key is configured (see `push_config.dart`). Always
  /// true on Android and iOS, which need no such key.
  final bool configured;

  /// Notification permission is already granted.
  final bool granted;

  /// Asking now could still succeed, so an affordance is worth showing. False
  /// when permission is already granted, already permanently denied, or when
  /// nothing here is supported or configured.
  final bool canAsk;

  /// True when a push could actually be delivered to this device today —
  /// permission granted and, on web, a key configured. It does not mean a
  /// sender exists.
  bool get enabled => supported && configured && granted;

  static const PushAvailability none = PushAvailability(
    supported: false,
    configured: false,
    granted: false,
    canAsk: false,
  );
}

class PushTokenService {
  PushTokenService._();

  static final PushTokenService instance = PushTokenService._();

  /// The token this device last registered, remembered so that a sign-out can
  /// delete the exact row even after a restart, and so that a rotated token's
  /// predecessor can be removed. Only the token is kept on disk: the delete is
  /// keyed on it, so there is no reason to write a user id to the device.
  static const String _storedTokenKey = 'push_token_last';

  /// The Android channel `AndroidManifest.xml` names in
  /// `com.google.firebase.messaging.default_notification_channel_id`, and the
  /// default channel of `LocalNotificationService.showNotification`
  /// (messaging's). The three values must stay in step with that file: a
  /// notification the FCM SDK renders while the app is dead lands in this
  /// channel, and the foreground path uses the same one, so a reader sees one
  /// channel in Android settings instead of two plus an SDK fallback.
  static const String androidDefaultChannelId = 'general_notifications';
  static const String _androidDefaultChannelName = 'General Notifications';
  static const String _androidDefaultChannelDescription =
      'General app notifications';

  final PushTokenRepository _repository = const PushTokenRepository();

  bool _started = false;
  bool _busy = false;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;

  /// The token stored in this app session, and the user it was stored for.
  String? _registeredToken;
  String? _registeredUserId;

  /// Subscribe to sign-in, sign-out and token refresh, and register the token
  /// of a session that is already signed in. Safe to call more than once.
  void start() {
    if (_started) {
      return;
    }
    if (!pushIsSupportedPlatform) {
      // Desktop: nothing to do, and nothing to retry.
      _started = true;
      return;
    }

    final GoTrueClient? auth = _auth();
    if (auth == null) {
      // Supabase is not initialised here — the FCM background isolate. Leave
      // `_started` false so the app isolate can still start properly.
      return;
    }
    _started = true;

    try {
      _authSubscription = auth.onAuthStateChange.listen(
        _onAuthState,
        onError: (Object error) =>
            AppLogger.debug('Push: auth stream error ignored: $error'),
      );
    } catch (error) {
      AppLogger.debug('Push: could not watch auth state: $error');
    }

    try {
      // On the web this is a no-op broadcast stream (firebase_messaging_web
      // returns one deliberately), so subscribing is safe everywhere.
      _tokenRefreshSubscription = FirebaseMessaging.instance.onTokenRefresh
          .listen(_onTokenRefresh, onError: (Object _) {});
    } catch (error) {
      AppLogger.debug('Push: onTokenRefresh unavailable: $error');
    }

    final String? userId = _currentUserId();
    if (userId != null) {
      // A session restored at launch is a signed-in reader, so this counts as
      // "after sign-in" and may ask. It must: `AuthChangeEvent.signedIn` fires
      // only on an actual sign-in, so a reader who has not answered the prompt
      // yet would otherwise never be asked again on any later launch. Android
      // and iOS do not raise a second dialog once it has been answered, so this
      // cannot nag; on web `_hasPermission` refuses to ask at all.
      unawaited(_registerFor(userId, mayAsk: !kIsWeb));
    }
  }

  /// Ask for permission from inside a real user gesture, then store the token.
  ///
  /// This is the web's only workable moment: a browser ignores or permanently
  /// denies a prompt raised outside a gesture. Call it from the tap itself, not
  /// from a post-frame callback or a future that has already yielded.
  ///
  /// Returns true when push is enabled for this device afterwards. It never
  /// throws.
  Future<bool> enableFromUserGesture() async {
    if (!pushIsSupportedPlatform) {
      return false;
    }
    try {
      if (kIsWeb && _vapidKey() == null) {
        // No key, no web token. Asking would prompt the reader for a permission
        // that cannot be used.
        AppLogger.debug('Push: web push is not configured (no VAPID key)');
        return false;
      }
      // Nothing is awaited before the prompt on purpose: a browser only honours
      // a permission request while the tap's transient activation is still
      // live, so the check for "already granted" is left to
      // `requestPermission()` itself, which prompts nobody who has already
      // answered.
      final NotificationSettings settings =
          await FirebaseMessaging.instance.requestPermission();
      if (!_isGranted(settings)) {
        AppLogger.debug('Push: permission not granted by the reader');
        return false;
      }
      if (!await _pushSupportedHere()) {
        return false;
      }

      final String? userId = _currentUserId();
      if (userId == null) {
        // Permission is granted; the token follows at sign-in.
        return true;
      }
      await _registerFor(userId, mayAsk: false);
      return true;
    } catch (error) {
      AppLogger.debug('Push: enableFromUserGesture failed: $error');
      return false;
    }
  }

  /// What a caller should show. Never throws.
  Future<PushAvailability> availability() async {
    if (!pushIsSupportedPlatform) {
      return PushAvailability.none;
    }
    try {
      final bool configured = !kIsWeb || _vapidKey() != null;
      final bool supported = await _pushSupportedHere();
      if (!supported) {
        return PushAvailability.none;
      }
      final NotificationSettings settings =
          await FirebaseMessaging.instance.getNotificationSettings();
      final bool granted = _isGranted(settings);
      final bool denied =
          settings.authorizationStatus == AuthorizationStatus.denied;
      return PushAvailability(
        supported: supported,
        configured: configured,
        granted: granted,
        canAsk: supported && configured && !granted && !denied,
      );
    } catch (error) {
      AppLogger.debug('Push: availability unavailable: $error');
      return PushAvailability.none;
    }
  }

  /// Forget this device: remove the stored row and make the token itself
  /// unusable. Call it **before** signing out or deleting the account, while a
  /// valid session can still authorise the delete; it also runs by itself on
  /// `AuthChangeEvent.signedOut`, which is the case where the JWT has already
  /// gone.
  Future<void> forgetDevice() => _forget();

  /// Release the subscriptions. Nothing in the app calls this; it exists so a
  /// test or a future teardown can.
  Future<void> stop() async {
    await _authSubscription?.cancel();
    await _tokenRefreshSubscription?.cancel();
    _authSubscription = null;
    _tokenRefreshSubscription = null;
    _started = false;
  }

  // ───────────────────────── internals ─────────────────────────

  void _onAuthState(AuthState state) {
    final String? userId = state.session?.user.id ?? _currentUserId();
    switch (state.event) {
      case AuthChangeEvent.signedOut:
        unawaited(_forget());
        break;
      case AuthChangeEvent.signedIn:
        if (userId != null) {
          // The one moment we may ask: the reader has just signed in.
          unawaited(_registerFor(userId, mayAsk: true));
        }
        break;
      case AuthChangeEvent.initialSession:
        if (userId != null) {
          // Same reasoning as in start(): a restored session is the only other
          // moment a returning reader can be asked.
          unawaited(_registerFor(userId, mayAsk: !kIsWeb));
        }
        break;
      case AuthChangeEvent.tokenRefreshed:
      case AuthChangeEvent.userUpdated:
        if (userId != null) {
          unawaited(_registerFor(userId, mayAsk: false));
        }
        break;
      default:
        break;
    }
  }

  void _onTokenRefresh(String token) {
    final String? userId = _currentUserId();
    if (userId == null || token.trim().isEmpty) {
      return;
    }
    unawaited(_registerFor(userId, mayAsk: false, knownToken: token.trim()));
  }

  /// Store the token for [userId]. [mayAsk] allows the platform permission
  /// prompt: true on Android and iOS right after sign-in and for a session
  /// restored at launch (the only two moments a signed-in reader can be asked,
  /// and neither platform raises a second dialog once it has been answered),
  /// false for a token refresh or a user update, and never true on the web,
  /// where a prompt needs a gesture.
  Future<void> _registerFor(
    String userId, {
    required bool mayAsk,
    String? knownToken,
  }) async {
    if (_busy) {
      return;
    }
    _busy = true;
    try {
      if (!await _pushSupportedHere()) {
        return;
      }
      if (!await _hasPermission(mayAsk: mayAsk)) {
        return;
      }
      await _ensureAndroidDefaultChannel();

      final String? token = knownToken ?? await _fetchToken();
      if (token == null || token.isEmpty) {
        return;
      }
      if (token == _registeredToken && userId == _registeredUserId) {
        // Already stored in this app session. A cold start still registers
        // once, which is what moves `last_seen_at`.
        return;
      }

      final String? platform = pushPlatformLabel();
      if (platform == null) {
        return;
      }

      final String? previous = await _readStoredToken();
      if (previous != null && previous.isNotEmpty && previous != token) {
        // The token rotated (or a different reader signed in on this device):
        // the old one can no longer receive anything, so drop its row.
        await _repository.forget(previous);
      }

      final bool stored = await _repository.register(
        token: token,
        platform: platform,
        appVersion: AppConfig.appVersion,
        locale: await _localeCode(),
      );
      _registeredToken = token;
      _registeredUserId = userId;
      // Remembered either way: the token exists on the device from here on, and
      // a sign-out should try to remove it even if the store was absent when it
      // was created.
      await _remember(token);
      if (stored) {
        AppLogger.info('Push token registered for this device');
      }
    } catch (error) {
      AppLogger.debug('Push: registration skipped: $error');
    } finally {
      _busy = false;
    }
  }

  Future<void> _forget() async {
    final String? token = _registeredToken ?? await _readStoredToken();
    _registeredToken = null;
    _registeredUserId = null;
    if (token != null && token.isNotEmpty) {
      // Delete the row first: on an explicit call this still has a valid JWT.
      await _repository.forget(token);
    }
    try {
      // Then make the token itself unusable, so pushes stop even when the row
      // survived (a signed-out session, or no token store at all). FCM answers
      // the sender UNREGISTERED afterwards, which is the server's prune signal.
      await FirebaseMessaging.instance.deleteToken();
    } catch (error) {
      AppLogger.debug('Push: deleteToken skipped: $error');
    }
    await _remember(null);
  }

  Future<bool> _hasPermission({required bool mayAsk}) async {
    try {
      final FirebaseMessaging messaging = FirebaseMessaging.instance;
      NotificationSettings settings = await messaging.getNotificationSettings();
      if (_isGranted(settings)) {
        return true;
      }
      if (!mayAsk || kIsWeb) {
        // The web asks only from a gesture: enableFromUserGesture().
        return false;
      }
      settings = await messaging.requestPermission();
      return _isGranted(settings);
    } catch (error) {
      AppLogger.debug('Push: permission check unavailable: $error');
      return false;
    }
  }

  bool _isGranted(NotificationSettings settings) {
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<String?> _fetchToken() async {
    try {
      if (kIsWeb) {
        final String? key = _vapidKey();
        if (key == null) {
          return null;
        }
        return await FirebaseMessaging.instance.getToken(vapidKey: key);
      }
      return await FirebaseMessaging.instance.getToken();
    } catch (error) {
      // No Firebase configuration, no service worker, a browser that refuses
      // push: all of them land here and all of them are silent.
      AppLogger.debug('Push: no token available: $error');
      return null;
    }
  }

  /// False only for a web browser with no push support. True everywhere else,
  /// including when the check itself cannot run.
  Future<bool> _pushSupportedHere() async {
    if (!kIsWeb) {
      return true;
    }
    try {
      return await FirebaseMessaging.instance.isSupported();
    } catch (error) {
      AppLogger.debug('Push: isSupported() unavailable: $error');
      return false;
    }
  }

  /// The VAPID public key, from `--dart-define` or the `web/index.html` meta
  /// tag. Null when web push is not configured.
  String? _vapidKey() {
    String? fromDocument;
    if (kIsWeb) {
      try {
        final html.Element? meta = html.document
            .querySelector('meta[name="$kPushVapidMetaName"]');
        fromDocument = meta?.attributes['content'];
      } catch (_) {
        fromDocument = null;
      }
    }
    return resolvePushVapidKey(
      fromEnvironment: kPushVapidKeyFromEnvironment,
      fromDocument: fromDocument,
    );
  }

  /// Create the channel the manifest names, so a notification the FCM SDK
  /// renders while the app is dead has a real channel with the importance the
  /// foreground path uses. Creating a channel that exists only updates its name
  /// and description, so this is safe to repeat.
  Future<void> _ensureAndroidDefaultChannel() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    try {
      final AndroidFlutterLocalNotificationsPlugin? android =
          FlutterLocalNotificationsPlugin()
              .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          androidDefaultChannelId,
          _androidDefaultChannelName,
          description: _androidDefaultChannelDescription,
          importance: Importance.max,
        ),
      );
    } catch (error) {
      AppLogger.debug('Push: could not create the default channel: $error');
    }
  }

  /// The app locale, for the sender to write in. Reads the same
  /// SharedPreferences key `LanguageProvider` persists
  /// (`lib/providers/language_provider.dart`, `selected_language`), falling back
  /// to the platform locale and then to English.
  Future<String> _localeCode() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? saved = prefs.getString('selected_language');
      if (saved != null && saved.trim().isNotEmpty) {
        return saved.trim();
      }
    } catch (_) {
      // Fall through to the platform locale.
    }
    final String device =
        ui.PlatformDispatcher.instance.locale.languageCode.toLowerCase();
    return device == 'ar' ? 'ar' : 'en';
  }

  Future<void> _remember(String? token) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (token == null || token.isEmpty) {
        await prefs.remove(_storedTokenKey);
        return;
      }
      await prefs.setString(_storedTokenKey, token);
    } catch (error) {
      AppLogger.debug('Push: could not remember the token locally: $error');
    }
  }

  Future<String?> _readStoredToken() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      return prefs.getString(_storedTokenKey);
    } catch (_) {
      return null;
    }
  }

  GoTrueClient? _auth() {
    try {
      return Supabase.instance.client.auth;
    } catch (_) {
      // AssertionError / LateInitializationError, not an Exception: Supabase was
      // never initialised in this isolate.
      return null;
    }
  }

  String? _currentUserId() {
    try {
      final String? id = Supabase.instance.client.auth.currentUser?.id;
      if (id == null || id.trim().isEmpty) {
        return null;
      }
      return id;
    } catch (_) {
      return null;
    }
  }
}
