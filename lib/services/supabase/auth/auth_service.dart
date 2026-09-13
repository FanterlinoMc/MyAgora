import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/app_logger.dart';
import 'auth_redirect_config.dart';
import '../supabase_client.dart';

/// Service for handling authentication with Supabase
/// Provides sign up, sign in, sign out, password reset, etc.
class SupabaseAuthService {
  final _clientManager = SupabaseClientManager();

  // Get the current user
  User? get currentUser => _clientManager.user;

  // Get the current user ID
  String? get userId => _clientManager.userId;

  // Check if user is authenticated
  bool get isAuthenticated => _clientManager.isAuthenticated;

  // Get the session
  Session? get session => _clientManager.session;

  /// Sign in with Google
  /// Launches the browser-based OAuth flow. The result is handled asynchronously
  /// via [onAuthStateChange] — do NOT block or check user ID synchronously here.
  ///
  /// Platform behaviour:
  ///  • **Web**    – redirects the current tab to `/auth/callback` on the
  ///                 current origin so the user returns to an in-app loading
  ///                 screen instead of a default redirect page.
  ///  • **Mobile** – opens an external browser; the OS routes the custom
  ///                 scheme callback (`com.believers.myagoraz://auth-callback`)
  ///                 back to the app via AndroidManifest / Info.plist.
  ///
  /// [from] is the in-app path to land on after sign-in. On web it rides the
  /// callback URL as `?from=` (only if it is a safe in-app path) and the
  /// router honours it on `/auth/callback`.
  Future<void> signInWithGoogle({String? from}) async {
    try {
      AppLogger.info('Attempting Google sign-in via OAuth...');
      final redirectTo = AuthRedirectConfig.googleOAuthRedirectTo(from: from);

      if (kIsWeb) {
        AppLogger.info('Web OAuth: redirectTo=$redirectTo');

        // LaunchMode.inAppWebView = redirect in the SAME browser tab.
        // This avoids the cross-origin error that occurs when a new tab
        // tries to communicate back to the original page.
        await Supabase.instance.client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: redirectTo,
          authScreenLaunchMode: LaunchMode.inAppWebView,
        );
      } else {
        // ── Mobile (Android / iOS) ─────────────────────────────────────────
        // Custom URI scheme registered in AndroidManifest.xml / Info.plist.
        // The OS routes the callback back to the app after the user
        // authenticates in the external browser.
        final launched = await Supabase.instance.client.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: redirectTo,
          authScreenLaunchMode: LaunchMode.externalApplication,
        );
        AppLogger.info('Mobile OAuth flow launched: $launched');
      }

      AppLogger.info('Google OAuth flow initiated successfully.');
      // Auth state (user ID) will be updated by onAuthStateChange once the
      // user completes sign-in.
    } catch (e) {
      AppLogger.error('Google sign-in launch failed: $e');
      rethrow;
    }
  }

  /// Sign up or sign in with OAuth provider (Google, etc.)
  /// For Flutter: Use the appropriate OAuthProvider
  /// Returns a boolean indicating if the sign-in flow was initiated
  Future<bool> signInWithOAuth({
    required OAuthProvider provider,
    required List<String>? scopes,
  }) async {
    try {
      AppLogger.info(
          'Attempting OAuth sign in with provider: ${provider.name}');
      final success = await Supabase.instance.client.auth.signInWithOAuth(
        provider,
        redirectTo: AuthRedirectConfig.googleOAuthRedirectTo(),
        scopes: scopes?.join(' '), // Supabase expects space-separated scopes
      );

      AppLogger.info('OAuth sign in flow initiated: $success');
      return success;
    } catch (e) {
      AppLogger.error('OAuth sign in failed: $e');
      rethrow;
    }
  }


  /// Update user metadata (custom claims, profile data, etc.)
  Future<User> updateUserMetadata({
    required Map<String, dynamic> metadata,
  }) async {
    try {
      if (!isAuthenticated) {
        throw Exception('User not authenticated');
      }
      AppLogger.info('Updating user metadata');
      final response = await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: metadata),
      );
      AppLogger.info('User metadata updated');
      return response.user!;
    } catch (e) {
      AppLogger.error('Update metadata failed: $e');
      rethrow;
    }
  }

  /// Sign out the current user
  Future<void> signOut() async {
    try {
      AppLogger.info('Signing out user');
      await _clientManager.auth.signOut();
      AppLogger.info('User signed out successfully');
    } catch (e) {
      AppLogger.error('Sign out failed: $e');
      rethrow;
    }
  }

  /// Check if a user session is still valid
  bool isSessionValid() {
    return session != null && !session!.isExpired;
  }

  /// Refresh the current session
  Future<Session?> refreshSession() async {
    try {
      if (!isAuthenticated) {
        return null;
      }
      AppLogger.info('Refreshing session');
      final response = await Supabase.instance.client.auth.refreshSession();
      AppLogger.info('Session refreshed successfully');
      return response.session;
    } catch (e) {
      AppLogger.error('Session refresh failed: $e');
      rethrow;
    }
  }

  /// Get the access token
  String? getAccessToken() {
    return session?.accessToken;
  }

  /// Listen to auth state changes
  /// Useful for updating UI when user logs in/out
  Stream<AuthState> onAuthStateChange() {
    return Supabase.instance.client.auth.onAuthStateChange;
  }

  /// Verify OTP for multi-factor authentication
  Future<AuthResponse> verifyOTP({
    required String email,
    required String token,
    required OtpType type,
  }) async {
    try {
      AppLogger.info('Verifying OTP for email: $email');
      final response = await Supabase.instance.client.auth.verifyOTP(
        email: email,
        token: token,
        type: type,
      );
      AppLogger.info('OTP verified successfully');
      return response;
    } catch (e) {
      AppLogger.error('OTP verification failed: $e');
      rethrow;
    }
  }

  /// Get the user's MFA factors
  Future<List<Factor>> getMFAFactors() async {
    try {
      final response = await Supabase.instance.client.auth.mfa.listFactors();
      // AuthMFAListFactorsResponse contains 'all' which is the list of factors
      return response.all;
    } catch (e) {
      AppLogger.error('Failed to get MFA factors: $e');
      rethrow;
    }
  }
}
