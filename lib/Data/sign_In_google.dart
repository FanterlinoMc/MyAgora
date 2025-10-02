import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../Models/user.dart';
import '../helpers/app_logger.dart';
import '../helpers/change_notifiiers.dart';
import '../providers/cache_provider.dart';

class SignInWithGoogle extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    // Use the web client ID from your google-services.json for better compatibility
    clientId:
        '282936097128-4l1fid3ck7t4pq1f39csj4no2du78tfn.apps.googleusercontent.com',
  );

  // Add a flag to prevent multiple simultaneous sign-in attempts
  bool _isSigningIn = false;

  /// Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();
  final CacheProvider route = CacheProvider();

  /// Gets the current user ID
  /// Throws if no user is signed in
  Future<String> getCurrentUserId() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('No user signed in');
    }
    return user.uid;
  }

  /// Sign in with Google
  /// Returns UserCredential on success
  /// Returns null if sign in was cancelled
  /// Throws on error
  Future<UserCredential?> signInWithGoogle() async {
    // Prevent multiple simultaneous sign-in attempts
    if (_isSigningIn) {
      AppLogger.debug(
          'Sign in already in progress, ignoring duplicate request');
      return null;
    }

    try {
      _isSigningIn = true;

      // First try silent sign-in to check if user is already signed in
      GoogleSignInAccount? googleUser = await _googleSignIn.signInSilently();

      // If silent sign-in fails, trigger the interactive sign-in flow
      googleUser ??= await _googleSignIn.signIn();

      // Return null if sign in was cancelled
      if (googleUser == null) {
        AppLogger.debug('Google Sign In cancelled by user');
        return null;
      }

      // Obtain the auth details
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Validate tokens
      if (googleAuth.accessToken == null || googleAuth.idToken == null) {
        throw Exception('Failed to obtain Google authentication tokens');
      }

      // Create credentials
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in with Firebase
      final userCredential = await _auth.signInWithCredential(credential);

      // Validate user data
      if (userCredential.user == null) {
        throw Exception('Failed to create Firebase user');
      }

      var newUser = UserModel(
        userName: userCredential.user!.displayName ?? 'Unknown User',
        userId: userCredential.user!.uid,
        email: userCredential.user!.email ?? '',
        photoUrl: userCredential.user!.photoURL ?? '',
      );

      await firestoreService.saveUser(newUser);
      route.chanageUid(userCredential.user!.uid);
      route.routeSates();

      notifyListeners();
      return userCredential;
    } catch (e) {
      AppLogger.debug(
        'Error during Google Sign In -------------------------------------: $e',
      );
      rethrow;
    } finally {
      _isSigningIn = false;
    }
  }

  /// Sign out from both Firebase and Google
  Future<void> signOut() async {
    try {
      _isSigningIn = false; // Reset the flag

      // Sign out from Google first, then Firebase
      await _googleSignIn.signOut();
      await _auth.signOut();

      notifyListeners();
    } catch (e) {
      AppLogger.debug('Error during sign out: $e');
      rethrow;
    }
  }

  /// Check if user is signed in
  bool get isSignedIn => _auth.currentUser != null;

  /// Check if sign-in process is currently in progress
  bool get isSigningIn => _isSigningIn;

  /// Get current user
  User? get currentUser => _auth.currentUser;
}
