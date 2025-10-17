import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../Models/user.dart';
import '../helpers/app_logger.dart';
import '../helpers/change_notifiiers.dart';
import '../helpers/network_status.dart' as net;
import '../providers/cache_provider.dart';

class SignInWithGoogle extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // Only used on mobile/desktop
  final GoogleSignIn _googleSignIn = GoogleSignIn();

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

  /// Handle redirect result after signInWithRedirect
  Future<UserCredential?> handleRedirectResult() async {
    try {
      final result = await _auth.getRedirectResult();
      if (result.user != null) {
        await _postSignIn(result);
        return result;
      }
      return null;
    } catch (e) {
      AppLogger.debug('Error handling redirect result: $e');
      rethrow;
    }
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

    if (!net.isOnline) {
      throw Exception('No internet connection');
    }

    try {
      _isSigningIn = true;

      if (kIsWeb) {
        // On Flutter web, prefer Firebase Auth popup flow
        final provider = GoogleAuthProvider();
        provider.setCustomParameters({
          'prompt': 'select_account',
          'hd': '', // Allow any domain
        });
        try {
          final cred = await _auth.signInWithPopup(provider);
          await _postSignIn(cred);
          return cred;
        } on FirebaseAuthException catch (e) {
          // Handle specific Firebase Auth errors
          if (e.code == 'unauthorized-domain') {
            throw Exception(
                'Domain not authorized. Please add cloudestores.com to Firebase Console → Authentication → Settings → Authorized domains.');
          } else if (e.code == 'popup-blocked') {
            throw Exception(
                'Popup was blocked. Please allow popups for this site and try again.');
          } else if (e.code == 'operation-not-supported-in-this-environment') {
            // Fall back to redirect if popup not supported
            await _auth.signInWithRedirect(provider);
            return null;
          } else if (e.code == 'auth/network-request-failed') {
            throw Exception(
                'Network error. Please check your internet connection and try again.');
          }
          rethrow;
        }
      }

      // Mobile/desktop flow using google_sign_in
      GoogleSignInAccount? googleUser = await _googleSignIn.signInSilently();
      googleUser ??= await _googleSignIn.signIn();
      if (googleUser == null) {
        AppLogger.debug('Google Sign In cancelled by user');
        return null;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Validate tokens
      if (googleAuth.accessToken == null || googleAuth.idToken == null) {
        throw Exception('Failed to obtain Google authentication tokens');
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      await _postSignIn(userCredential);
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

  Future<void> _postSignIn(UserCredential userCredential) async {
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
  }

  /// Sign out from both Firebase and Google
  Future<void> signOut() async {
    try {
      _isSigningIn = false; // Reset the flag

      // Sign out from Google first, then Firebase
      if (!kIsWeb) {
        await _googleSignIn.signOut();
      }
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
