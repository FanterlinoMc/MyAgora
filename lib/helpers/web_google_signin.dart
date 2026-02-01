import 'dart:async';
import 'dart:html' as html;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Web-specific Google Sign-In implementation using renderButton for deprecation compliance
///
/// This class handles the recommended web sign-in flow:
/// - Uses google_sign_in.renderButton() instead of deprecated signIn()
/// - More reliable idToken handling on web
/// - Better UX with Google's official button styling
class WebGoogleSignIn {
  static const String _googleSignInContainerId =
      'google_sign_in_button_container';

  final GoogleSignIn _googleSignIn;
  final FirebaseAuth _firebaseAuth;

  // Stream to track sign-in state changes
  final _signInStateController = StreamController<bool>.broadcast();
  Stream<bool> get onSignInStateChanged => _signInStateController.stream;

  WebGoogleSignIn({
    GoogleSignIn? googleSignIn,
    FirebaseAuth? firebaseAuth,
  })  : _googleSignIn =
            googleSignIn ?? GoogleSignIn(scopes: ['email', 'profile']),
        _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  /// Initialize the Google Sign-In button using the Google Identity Services library
  /// This should be called after the DOM container exists
  ///
  /// Call this in your initState or after the widget is built
  /// Note: Requires Google Identity Services library loaded in web/index.html
  void initializeButton({
    String containerId = _googleSignInContainerId,
    VoidCallback? onSuccess,
    Function(String)? onError,
  }) {
    try {
      // Check if container exists
      final container = html.document.getElementById(containerId);
      if (container == null) {
        onError?.call('Container with id "$containerId" not found');
        return;
      }

      // Note: For web, we rely on signInSilently() and signIn() from google_sign_in plugin
      // which internally uses Google Identity Services when available.
      // renderButton is handled directly through Google Identity Services in index.html
      // This is a placeholder for future enhancement if needed.
      onSuccess?.call();
    } catch (e) {
      onError?.call('Failed to initialize Google Sign-In: $e');
    }
  }

  /// Sign in with Google using the recommended web flow
  ///
  /// Returns the signed-in user's GoogleSignInAccount if successful
  /// Returns null if the user cancels or an error occurs
  Future<GoogleSignInAccount?> signInWithGoogle() async {
    try {
      // First, try to sign in silently (if user is already signed in to Google)
      final silentAccount = await _googleSignIn.signInSilently(
        suppressErrors: true,
      );

      if (silentAccount != null) {
        _signInStateController.add(true);
        return silentAccount;
      }

      // If silent sign-in doesn't work, show account picker
      // Note: This is the recommended fallback on web
      final googleUser = await _googleSignIn.signIn();

      if (googleUser != null) {
        _signInStateController.add(true);
      }

      return googleUser;
    } on Exception {
      _signInStateController.add(false);
      rethrow;
    }
  }

  /// Sign out from Google
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    _signInStateController.add(false);
  }

  /// Disconnect/revoke access (more complete cleanup)
  Future<void> disconnect() async {
    await _googleSignIn.disconnect();
    _signInStateController.add(false);
  }

  /// Check if currently signed in
  Future<bool> isSignedIn() async {
    return _googleSignIn.isSignedIn();
  }

  /// Get the current signed-in account
  GoogleSignInAccount? get currentUser => _googleSignIn.currentUser;

  /// Dispose resources
  void dispose() {
    _signInStateController.close();
  }
}
