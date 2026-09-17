import 'package:flutter/foundation.dart';

/// Central source of truth for OAuth callback URLs.
///
/// Mobile uses a custom scheme owned by this app so users return directly to
/// the Flutter app instead of a Supabase-hosted redirect page.
///
/// Web returns to the origin the user started on, when that origin is one of
/// [knownWebOrigins] or a loopback host (development). Otherwise it returns to
/// [webAppOrigin] (`https://myagoraz.com` unless overridden at build time).
/// Before 2026-09-14 web always returned to [webAppOrigin], so a shopper who
/// started on `myagoraz.web.app` ended up signed in on `myagoraz.com`, a
/// different origin with separate storage.
///
/// Every origin used here must be on the Supabase Auth redirect allow-list,
/// including the `from` query (see [webCallbackUri]). An origin that is not
/// listed makes Supabase fall back to its Site URL.
class AuthRedirectConfig {
  static const String mobileScheme = 'com.believers.myagoraz';
  static const String mobileCallbackHost = 'auth-callback';
  static const String webCallbackPath = '/auth/callback';

  /// The query parameter that carries the in-app destination through the
  /// OAuth round trip. The router reads it on `/auth/callback`.
  static const String fromQueryParameter = 'from';

  /// The fallback origin, for a web build served from an origin that is not
  /// one of [knownWebOrigins].
  static const String webAppOrigin = String.fromEnvironment(
    'MYAGORAZ_WEB_APP_ORIGIN',
    defaultValue: 'https://myagoraz.com',
  );

  /// No longer needed: a loopback origin is always returned to now. Kept so a
  /// build script that still passes the define does not break.
  static const bool useLocalWebAuthRedirect = bool.fromEnvironment(
    'MYAGORAZ_USE_LOCAL_WEB_AUTH_REDIRECT',
    defaultValue: false,
  );

  /// Production origins this app is served from. `myagoraz.com` is canonical
  /// (CTO, 2026-09-14). `myagoraz.firebaseapp.com` is the second name Firebase
  /// Hosting serves every site under by default.
  static const Set<String> knownWebOrigins = <String>{
    'https://myagoraz.com',
    'https://myagoraz.web.app',
    'https://myagoraz.firebaseapp.com',
  };

  static final Uri mobileCallbackUri = Uri(
    scheme: mobileScheme,
    host: mobileCallbackHost,
  );

  static bool _isLoopbackHost(String host) {
    return host == 'localhost' || host == '127.0.0.1' || host == '0.0.0.0';
  }

  /// The origin sign-in should return to, given the page the user is on.
  static Uri webReturnOrigin({Uri? currentUri}) {
    final base = currentUri ?? Uri.base;
    final isHttp = base.scheme == 'https' || base.scheme == 'http';
    if (isHttp && base.host.isNotEmpty) {
      final current = Uri(
        scheme: base.scheme,
        host: base.host,
        port: base.hasPort ? base.port : null,
      );
      if (_isLoopbackHost(base.host) ||
          knownWebOrigins.contains(current.toString())) {
        return current;
      }
    }
    return Uri.parse(webAppOrigin);
  }

  /// `<origin>/auth/callback`, with `?from=<path>` when [from] is a safe
  /// in-app path (see [safeInAppPath]). An unsafe [from] is dropped.
  static Uri webCallbackUri({Uri? currentUri, String? from}) {
    final origin = webReturnOrigin(currentUri: currentUri);
    final safeFrom = safeInAppPath(from);

    return origin.replace(
      path: webCallbackPath,
      queryParameters: safeFrom == null
          ? null
          : <String, String>{fromQueryParameter: safeFrom},
      fragment: null,
    );
  }

  static String googleOAuthRedirectTo({Uri? currentUri, String? from}) {
    if (!kIsWeb) {
      // Mobile keeps the user on the in-app `/SignInPage?from=…` route while
      // the browser is open, and the router already honours `from` there.
      return mobileCallbackUri.toString();
    }

    return webCallbackUri(currentUri: currentUri, from: from).toString();
  }

  /// [candidate] when it is a relative path inside this app, else null.
  ///
  /// The value travels out to Google and Supabase and comes back in a URL
  /// anyone can craft, so it is checked in both directions. Accepted: a single
  /// leading `/`, no scheme, no authority, no backslash, no control
  /// characters, not a sign-in route and not an onboarding step (either would
  /// loop: onboarding hands the return path on to its next step).
  static String? safeInAppPath(String? candidate) {
    if (candidate == null) return null;
    final value = candidate.trim();
    if (value.isEmpty || !value.startsWith('/')) return null;
    if (value.startsWith('//')) return null;
    if (value.contains('\\')) return null;
    if (value.codeUnits.any((unit) => unit < 0x20 || unit == 0x7F)) {
      return null;
    }

    final Uri parsed;
    try {
      parsed = Uri.parse(value);
    } on FormatException {
      return null;
    }
    if (parsed.hasScheme || parsed.hasAuthority) return null;

    final path = parsed.path;
    if (path == webCallbackPath || path == '/SignInPage') return null;
    if (path.startsWith(onboardingPathPrefix)) return null;

    return value;
  }

  /// Every first-run step lives under this prefix (role selection, shopper
  /// setup, store setup).
  static const String onboardingPathPrefix = '/onboarding/';

  /// [path] with `?from=<returnPath>` when [returnPath] is a safe in-app path
  /// other than `/`, else [path] unchanged.
  ///
  /// How the page a guest was on survives first run (fix pass C): sign-in or
  /// the OAuth callback carries `from`, and each onboarding step hands it to
  /// the next (the router's redirects, role selection's Continue, shopper
  /// setup's finish), until a completed shopper lands on it.
  static String withReturnPath(String path, String? returnPath) {
    final safe = safeInAppPath(returnPath);
    if (safe == null || safe == '/') return path;
    return Uri(
      path: path,
      queryParameters: <String, String>{fromQueryParameter: safe},
    ).toString();
  }

  /// The return path a route's URL carries, filtered by [safeInAppPath].
  ///
  /// On sign-in, the callback and an onboarding step that is the `from`
  /// parameter. On any other route it is the route itself: the page a
  /// half-onboarded account was trying to open when it was sent to a step.
  static String? returnPathOf(Uri location) {
    final path = location.path;
    final carriesFrom = path == webCallbackPath ||
        path == '/SignInPage' ||
        path.startsWith(onboardingPathPrefix);
    return safeInAppPath(
      carriesFrom
          ? location.queryParameters[fromQueryParameter]
          : location.toString(),
    );
  }

  static bool isAuthCallbackUri(Uri uri) {
    if (uri.scheme == mobileScheme && uri.host == mobileCallbackHost) {
      return true;
    }

    return (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.path == webCallbackPath;
  }
}
