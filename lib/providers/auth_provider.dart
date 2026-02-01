import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../Data/firestore_service.dart';
import '../Models/user.dart';

/// Auth user state - includes both authentication and role info
class AuthUser {
  final User? firebaseUser;
  final bool isStoreOwner;
  final bool isAuthenticated;
  final Map<String, dynamic>? userData;

  AuthUser({
    this.firebaseUser,
    this.isStoreOwner = false,
    this.isAuthenticated = false,
    this.userData,
  });

  String? get uid => firebaseUser?.uid;
  String? get email => firebaseUser?.email;
  String? get displayName => firebaseUser?.displayName;
  String? get photoUrl => firebaseUser?.photoURL;

  AuthUser copyWith({
    User? firebaseUser,
    bool? isStoreOwner,
    bool? isAuthenticated,
    Map<String, dynamic>? userData,
  }) {
    return AuthUser(
      firebaseUser: firebaseUser ?? this.firebaseUser,
      isStoreOwner: isStoreOwner ?? this.isStoreOwner,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      userData: userData ?? this.userData,
    );
  }
}

/// Authentication state notifier for centralized auth management
class AuthNotifier extends StateNotifier<AsyncValue<AuthUser>> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestore = FirestoreService();
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  AuthNotifier() : super(const AsyncValue.loading()) {
    _initializeAuth();
  }

  /// Initialize auth state on app startup
  void _initializeAuth() {
    _auth.authStateChanges().listen((firebaseUser) async {
      if (firebaseUser != null) {
        await _loadUserData(firebaseUser);
      } else {
        state = AsyncValue.data(AuthUser());
      }
    });
  }

  /// Load user data and role from Firestore
  Future<void> _loadUserData(User firebaseUser) async {
    try {
      final uid = firebaseUser.uid;

      // Fetch both role and user data in parallel to reduce total time
      final results = await Future.wait<dynamic>(
        [
          _firestore.getChangeUserData(uid),
          _firestore.getUserData(uid),
        ],
        eagerError: false,
      );

      final roleData = results[0] as Map<String, dynamic>?;
      var userData = results[1] as Map<String, dynamic>?;

      final isStoreOwner = roleData?['isStoreOwner'] ?? false;

      final authUser = AuthUser(
        firebaseUser: firebaseUser,
        isStoreOwner: isStoreOwner,
        isAuthenticated: true,
        userData: userData,
      );

      state = AsyncValue.data(authUser);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  /// Sign in with Google
  ///
  /// On Web: Uses signInSilently() first (recommended approach to avoid deprecation warnings),
  ///         then falls back to signIn() if needed
  /// On Native: Uses standard signIn() flow
  Future<bool> signInWithGoogle() async {
    try {
      state = const AsyncValue.loading();

      if (kIsWeb) {
        // Web: Use Firebase Auth popup directly for more reliable ID tokens
        // and to avoid deprecated google_sign_in plugin issues on web.
        final googleProvider = GoogleAuthProvider();
        googleProvider.setCustomParameters({'prompt': 'select_account'});

        try {
          final userCredential = await _auth.signInWithPopup(googleProvider);
          final firebaseUser = userCredential.user;

          if (firebaseUser != null) {
            await _loadUserData(firebaseUser);
            return true;
          }
        } catch (e) {
          // Handle web specific errors like popup blocked
          debugPrint('Google Sign-In Web Error: $e');
          if (e.toString().contains('popup-closed-by-user')) {
            // User closed the popup, not a hard error
            state = AsyncValue.data(AuthUser());
            return false;
          }
          rethrow;
        }
      } else {
        // Native platforms: Use standard flow
        await _googleSignIn.signOut();
        final googleUser = await _googleSignIn.signIn();

        if (googleUser == null) {
          // User cancelled sign-in
          state = AsyncValue.data(AuthUser());
          return false;
        }

        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        final userCredential = await _auth.signInWithCredential(credential);
        final firebaseUser = userCredential.user;

        if (firebaseUser != null) {
          await _loadUserData(firebaseUser);
          return true;
        }
      }

      state = AsyncValue.data(AuthUser());
      return false;
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      return false;
    }
  }

  /// Switch user role (customer ↔ store owner)
  Future<bool> switchRole() async {
    try {
      final currentState = state;
      if (currentState is! AsyncData) return false;

      final authUser = currentState.value;
      if (authUser?.firebaseUser == null) return false;

      final uid = authUser!.firebaseUser!.uid;
      final newIsStoreOwner = !authUser.isStoreOwner;

      // Update in Firestore
      final model = ChangeUseModel(
        isUser: newIsStoreOwner,
        userId: uid,
      );

      await FirestoreService().updateChangeuser(model, newIsStoreOwner);

      // Update local state
      final updatedUser = authUser.copyWith(isStoreOwner: newIsStoreOwner);
      state = AsyncValue.data(updatedUser);

      return true;
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      return false;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      state = AsyncValue.data(AuthUser());
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  /// Check if this is a new user (no role set yet)
  bool get isNewUser {
    final currentState = state;
    if (currentState is! AsyncData) return false;
    final authUser = currentState.value;
    return authUser?.isAuthenticated == true && authUser?.isStoreOwner != true;
  }

  /// Refresh auth state
  Future<void> refresh() async {
    final firebaseUser = _auth.currentUser;
    if (firebaseUser != null) {
      await _loadUserData(firebaseUser);
    } else {
      state = AsyncValue.data(AuthUser());
    }
  }
}

/// Central auth provider
final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<AuthUser>>(
  (ref) => AuthNotifier(),
);

/// Convenient getters for specific auth data
final currentUserProvider = Provider<AuthUser?>((ref) {
  final authAsync = ref.watch(authProvider);
  return authAsync.whenData((auth) => auth.isAuthenticated ? auth : null).value;
});

final isAuthenticatedProvider = Provider<bool>((ref) {
  final auth = ref.watch(authProvider).value;
  return auth?.isAuthenticated ?? false;
});

final isStoreOwnerProvider = Provider<bool>((ref) {
  final auth = ref.watch(authProvider).value;
  return auth?.isStoreOwner ?? false;
});

final isCustomerProvider = Provider<bool>((ref) {
  final auth = ref.watch(authProvider).value;
  return (auth?.isAuthenticated ?? false) && !(auth?.isStoreOwner ?? false);
});

final currentUserIdProvider = Provider<String?>((ref) {
  final auth = ref.watch(authProvider).value;
  return auth?.uid;
});
