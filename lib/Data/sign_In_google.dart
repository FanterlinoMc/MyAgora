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
    try {
      // Trigger the authentication flow
      final GoogleSignInAccount? googleUser = await _googleSignIn
          .signIn()
          .whenComplete(() => _googleSignIn.signInSilently());

      // Return null if sign in was cancelled
      if (googleUser == null) {
        AppLogger.debug('Google Sign In cancelled by user');
        return null;
      }

      // Obtain the auth details
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Create credentials
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in with Firebase
      final userCredential = await _auth.signInWithCredential(credential);

      var newUser = UserModel(
        userName: userCredential.user!.displayName!,
        userId: userCredential.user!.uid,
        email: userCredential.user!.email!,
        photoUrl: userCredential.user!.photoURL!,
      );
      firestoreService.saveUser(newUser);
      route.chanageUid(userCredential.user!.uid);
      route.routeSates();

      notifyListeners();
      return userCredential;
    } catch (e) {
      AppLogger.debug(
        'Error during Google Sign In -------------------------------------: $e',
      );
      rethrow;
    }
  }

  /// Sign out from both Firebase and Google
  Future<void> signOut() async {
    try {
      await Future.wait([_auth.signOut(), _googleSignIn.signOut()]);
      notifyListeners();
    } catch (e) {
      AppLogger.debug('Error during sign out: $e');
      rethrow;
    }
  }

  /// Check if user is signed in
  bool get isSignedIn => _auth.currentUser != null;

  /// Get current user
  User? get currentUser => _auth.currentUser;
}
