// Device-side configuration for real push notifications (FCM).
//
// Nothing in this file is a secret and nothing may become one. The two values
// push needs on the client are the Firebase options (already in
// `lib/firebase_options.dart` and `web/index.html`) and, on the web only, the
// **VAPID public key** of the Firebase project's Web Push certificate. That key
// is public by design — it travels to every browser — but it is still not
// written as a literal here, so that a checkout can never carry a project's
// configuration by accident and so that turning web push on is a deploy, not a
// code change.
//
// Where the VAPID key comes from, in this order:
//   1. `--dart-define=AGORA_FCM_VAPID_KEY=<key>` at build time (the override).
//   2. `<meta name="agora-fcm-vapid-key" content="<key>">` in `web/index.html`
//      (the normal slot: enabled by a deploy, with no 10-22 minute rebuild).
// With neither configured, the app asks for no web token at all and every push
// path degrades to silence: the in-app inbox, the badge and the local banner
// are unaffected.
//
// The server key / FCM HTTP v1 service account lives only with the CTO and in
// the sender's environment. It must never reach this repo.
//
// This file is deliberately pure (no `dart:html`, no Firebase, no Supabase) so
// its rules can be copied out and `dart run` on their own — `flutter test`
// cannot load a test in this checkout (CLAUDE.md).

import 'package:flutter/foundation.dart';

/// Build-time slot for the web VAPID public key.
///
/// `flutter build web --release --dart-define=AGORA_FCM_VAPID_KEY=<key>`.
/// Empty unless that define is passed, which is the normal case.
const String kPushVapidKeyFromEnvironment =
    String.fromEnvironment('AGORA_FCM_VAPID_KEY');

/// Runtime slot for the same key: the `name` of the meta tag in
/// `web/index.html` whose `content` holds it.
const String kPushVapidMetaName = 'agora-fcm-vapid-key';

/// The literal placeholder that ships in `web/index.html`. Treated as
/// "not configured", so a deployed placeholder cannot make `getToken()` throw
/// on every launch.
const String kPushVapidPlaceholder = 'REPLACE_WITH_VAPID_PUBLIC_KEY';

/// Anything that means "nobody has filled this in", compared lower-cased.
const List<String> kPushConfigPlaceholders = <String>[
  'replace_with_vapid_public_key',
  'your_vapid_public_key',
  'your_vapid_key_here',
  'changeme',
  'todo',
  'tbd',
  'none',
  'null',
  'undefined',
];

/// A real VAPID public key is an uncompressed P-256 point in base64url: 87 or
/// 88 characters. We accept anything comfortably long rather than pinning the
/// length, but reject the short junk a placeholder produces.
const int kPushVapidMinLength = 40;

/// Is [value] a configuration value we may actually use?
///
/// False for null, empty or whitespace, a known placeholder, anything holding
/// whitespace (no configuration value of ours does), and anything shorter than
/// [kPushVapidMinLength].
bool isConfiguredPushValue(String? value) {
  if (value == null) {
    return false;
  }
  final String trimmed = value.trim();
  if (trimmed.isEmpty) {
    return false;
  }
  if (kPushConfigPlaceholders.contains(trimmed.toLowerCase())) {
    return false;
  }
  if (trimmed.contains(RegExp(r'\s'))) {
    return false;
  }
  return trimmed.length >= kPushVapidMinLength;
}

/// The VAPID key to use, or null when web push is not configured.
///
/// [fromEnvironment] is the `--dart-define` value and wins; [fromDocument] is
/// the meta tag's `content`. Pure, so the precedence can be checked without a
/// browser.
String? resolvePushVapidKey({
  String? fromEnvironment,
  String? fromDocument,
}) {
  if (isConfiguredPushValue(fromEnvironment)) {
    return fromEnvironment!.trim();
  }
  if (isConfiguredPushValue(fromDocument)) {
    return fromDocument!.trim();
  }
  return null;
}

/// What a token row records as its platform: `android`, `ios` or `web`.
///
/// Null on every other platform, which is also how "we ask for no token here"
/// is decided ([pushIsSupportedPlatform]). macOS, Windows and Linux are not
/// shipped and FCM is not wired for them.
String? pushPlatformLabel({
  bool isWeb = kIsWeb,
  TargetPlatform? platform,
}) {
  if (isWeb) {
    return 'web';
  }
  switch (platform ?? defaultTargetPlatform) {
    case TargetPlatform.android:
      return 'android';
    case TargetPlatform.iOS:
      return 'ios';
    default:
      return null;
  }
}

/// True on the three platforms that can hold an FCM token here.
bool get pushIsSupportedPlatform => pushPlatformLabel() != null;
