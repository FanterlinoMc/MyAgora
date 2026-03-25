import 'package:flutter/foundation.dart';

/// Central source of truth for OAuth callback URLs.
///
/// Mobile uses a custom scheme owned by this app so users return directly to
/// the Flutter app instead of a Supabase-hosted redirect page.
class AuthRedirectConfig {
  static const String mobileScheme = 'com.believers.myagoraz';
  static const String mobileCallbackHost = 'auth-callback';
  static const String webCallbackPath = '/auth/callback';
  static const String webAppOrigin = String.fromEnvironment(
    'MYAGORAZ_WEB_APP_ORIGIN',
    defaultValue: 'https://myagoraz.com',
  );
  static const bool useLocalWebAuthRedirect = bool.fromEnvironment(
    'MYAGORAZ_USE_LOCAL_WEB_AUTH_REDIRECT',
    defaultValue: false,
  );

  static final Uri mobileCallbackUri = Uri(
    scheme: mobileScheme,
    host: mobileCallbackHost,
  );

  static bool _isLoopbackHost(String host) {
    return host == 'localhost' || host == '127.0.0.1' || host == '0.0.0.0';
  }

  static Uri webCallbackUri({Uri? currentUri}) {
    final base = currentUri ?? Uri.base;
    final shouldUseCurrentOrigin =
        useLocalWebAuthRedirect && _isLoopbackHost(base.host);

    final origin = shouldUseCurrentOrigin
        ? Uri(
            scheme: base.scheme,
            host: base.host,
            port: base.hasPort ? base.port : null,
          )
        : Uri.parse(webAppOrigin);

    return origin.replace(
      path: webCallbackPath,
      queryParameters: null,
      fragment: null,
    );
  }

  static String googleOAuthRedirectTo({Uri? currentUri}) {
    if (!kIsWeb) {
      return mobileCallbackUri.toString();
    }

    return webCallbackUri(currentUri: currentUri).toString();
  }

  static bool isAuthCallbackUri(Uri uri) {
    if (uri.scheme == mobileScheme && uri.host == mobileCallbackHost) {
      return true;
    }

    return (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.path == webCallbackPath;
  }
}
