import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_provider.dart'; // Import canonical auth provider

/// App onboarding steps derived strictly from Firestore state.
enum AppOnboardingStep {
  loading,
  notAuthenticated,
  needsRoleSelection,
  needsCustomerProfileSetup,
  needsStoreProfileSetup,
  completed,
  error, // New: explicit error state
}

/// Tracks if the splash screen has been shown in this session
final splashShownProvider = StateProvider<bool>((ref) => false);

/// Stream of Firebase auth changes - imported from auth_provider.dart
/// Note: Use authProvider for full auth state with role information
final authStateProvider = StreamProvider<User?>(
  (ref) => FirebaseAuth.instance.authStateChanges(),
);

/// Stream of the authoritative user document from Firestore (Customer Profile).
final appUserStreamProvider =
    StreamProvider<DocumentSnapshot<Map<String, dynamic>>?>((ref) {
  return ref.watch(authStateProvider).when(
        data: (user) {
          if (user == null) return Stream.value(null);
          return FirebaseFirestore.instance
              .collection('User')
              .doc(user.uid)
              .snapshots();
        },
        loading: () => const Stream.empty(),
        error: (e, st) => Stream.error(e, st),
      );
});

/// Stream of the authoritative store document from Firestore (Business Profile).
final appStoreStreamProvider =
    StreamProvider<DocumentSnapshot<Map<String, dynamic>>?>((ref) {
  return ref.watch(authStateProvider).when(
        data: (user) {
          if (user == null) return Stream.value(null);
          return FirebaseFirestore.instance
              .collection('Stores')
              .doc(user.uid)
              .snapshots();
        },
        loading: () => const Stream.empty(),
        error: (e, st) => Stream.error(e, st),
      );
});

/// Stream of the role selection intent from Firestore.
final appRoleIntentStreamProvider =
    StreamProvider<DocumentSnapshot<Map<String, dynamic>>?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) {
      if (user == null) return Stream.value(null);
      return FirebaseFirestore.instance
          .collection('ChangeUser')
          .doc(user.uid)
          .snapshots();
    },
    loading: () => const Stream.empty(),
    error: (_, __) => const Stream.empty(),
  );
});

/// Validates if the user document has specific fields set
bool _hasField(DocumentSnapshot<Map<String, dynamic>>? doc, String field) {
  if (doc == null || !doc.exists || doc.data() == null) return false;
  final val = doc.data()![field];
  if (val is String) return val.isNotEmpty;
  return val != null;
}

/// The Single Source of Truth for where the user should be.
/// Follows strict role-based logic:
/// 1. If not authenticated -> Login
/// 2. If no role intent (ChangeUser) -> Role Selection
/// 3. If Intent is StoreOwner:
///    - If 'Stores' doc exists -> Completed
///    - Else -> Needs Store Setup
/// 4. If Intent is Customer:
///    - If 'User' doc exists AND profileCompleted -> Completed
///    - Else -> Needs Customer Setup
final onboardingStateProvider = Provider<AppOnboardingStep>((ref) {
  final authState = ref.watch(authStateProvider);
  final intentAsync = ref.watch(appRoleIntentStreamProvider);
  final userDocAsync = ref.watch(appUserStreamProvider);
  final storeDocAsync = ref.watch(appStoreStreamProvider);

  return authState.when(
    data: (user) {
      if (user == null) return AppOnboardingStep.notAuthenticated;

      return intentAsync.when(
        data: (intentDoc) {
          // 1. If no intent doc -> Must select role
          if (intentDoc == null || !intentDoc.exists) {
            // Check if they already have legacy documents (for existing users)
            final storeDoc = storeDocAsync.value;
            if (storeDoc != null && storeDoc.exists) {
              return AppOnboardingStep.completed;
            }

            final userDoc = userDocAsync.value;
            if (userDoc != null &&
                userDoc.exists &&
                userDoc.data()?['profileCompleted'] == true) {
              return AppOnboardingStep.completed;
            }

            return AppOnboardingStep.needsRoleSelection;
          }

          final intentData = intentDoc.data();
          final isStoreOwner = intentData?['isStoreOwner'] == true;

          if (isStoreOwner) {
            // 2. Intent is Store Owner
            return storeDocAsync.when(
              data: (storeDoc) {
                if (storeDoc != null && storeDoc.exists) {
                  return AppOnboardingStep.completed;
                }
                return AppOnboardingStep.needsStoreProfileSetup;
              },
              loading: () => AppOnboardingStep.loading,
              error: (_, __) => AppOnboardingStep.error,
            );
          } else {
            // 3. Intent is Customer
            return userDocAsync.when(
              data: (userDoc) {
                if (userDoc != null &&
                    userDoc.exists &&
                    userDoc.data()?['profileCompleted'] == true) {
                  return AppOnboardingStep.completed;
                }
                return AppOnboardingStep.needsCustomerProfileSetup;
              },
              loading: () => AppOnboardingStep.loading,
              error: (_, __) => AppOnboardingStep.error,
            );
          }
        },
        loading: () => AppOnboardingStep.loading,
        error: (error, _) => AppOnboardingStep.error,
      );
    },
    loading: () => AppOnboardingStep.loading,
    error: (_, __) => AppOnboardingStep.notAuthenticated,
  );
});
