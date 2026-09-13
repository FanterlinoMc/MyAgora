import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/compat/firestore_adapter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../Models/auth_user.dart';
import '../helpers/app_logger.dart';
import '../services/supabase/auth/auth_service.dart';
import '../Data/firestore_service.dart';
import '../Models/user.dart';
import '../features/roles/role_provider.dart';
import 'auth_user_state.dart';

// Core reactive auth pieces extracted to break circular dependency
export 'supabase_auth_providers.dart';
import 'supabase_auth_providers.dart';

/// Auth Service Provider
final authServiceProvider = Provider((ref) {
  return SupabaseAuthService();
});

/// Auth state status provider (unauthenticated, authenticated, loading, error)
final authStatusProvider = Provider<AuthState>((ref) {
  final authState = ref.watch(authProvider);
  return authState.when(
    data: (user) => user.isAuthenticated ? AuthState.authenticated : AuthState.unauthenticated,
    loading: () => AuthState.loading,
    error: (_, __) => AuthState.error,
  );
});

/// Raw stream of the user's profile document from the 'users' table.
final appUserStreamProvider = StreamProvider.autoDispose<DocumentSnapshot<Map<String, dynamic>>?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(null);

  final client = Supabase.instance.client;
  return client
      .from('users')
      .stream(primaryKey: ['id'])
      .eq('id', userId)
      .map((data) {
        if (data.isEmpty) return DocumentSnapshot(userId, null, false);
        return DocumentSnapshot(userId, data.first, true);
      });
});

/// Raw stream of the user's store document from the 'stores' table.
final appStoreStreamProvider = StreamProvider.autoDispose<DocumentSnapshot<Map<String, dynamic>>?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(null);

  final client = Supabase.instance.client;
  return client
      .from('stores')
      .stream(primaryKey: ['id'])
      .eq('owner_id', userId)
      .map((data) {
        if (data.isEmpty) return DocumentSnapshot(userId, null, false);
        final storeData = data.first;
        return DocumentSnapshot(storeData['id']?.toString() ?? userId, storeData, true);
      });
});

// Enum for auth states
enum AuthState {
  unauthenticated,
  authenticated,
  loading,
  error,
}


/// Main auth provider that returns the current authenticated user
/// Used by UI layers to access user information
/// Main auth provider that returns the current authenticated user
/// Used by UI layers to access user information
final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<AppAuthUser>>((ref) {
  final authService = ref.watch(authServiceProvider);
  return AuthNotifier(ref, authService);
});

class AuthNotifier extends StateNotifier<AsyncValue<AppAuthUser>> {
  final Ref _ref;
  final SupabaseAuthService _authService;

  AuthNotifier(this._ref, this._authService) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    _ref.listen<AsyncValue<AuthUserState>>(
      authUserStateProvider,
      (previous, next) {
        Future.microtask(() {
          if (!mounted) return;

          next.when(
            loading: () {
              state = const AsyncValue.loading();
            },
            error: (error, stackTrace) {
              state = AsyncValue.error(error, stackTrace);
            },
            data: (resolved) {
              if (resolved.user == null) {
                state = AsyncValue.data(AppAuthUser.empty());
                return;
              }

              if (resolved.isLoading || resolved.profile == null) {
                state = const AsyncValue.loading();
                return;
              }

              final role = resolved.profile!.role;
              state = AsyncValue.data(
                AppAuthUser.fromSupabaseUser(
                  resolved.user!,
                  isStoreOwner: role == 'store_owner',
                  role: role,
                ),
              );
            },
          );
        });
      },
      fireImmediately: true,
    );
  }

  Future<void> signOut() async {
    state = const AsyncValue.loading();
    try {
      await _authService.signOut();
      state = AsyncValue.data(AppAuthUser.empty());
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Launches Google OAuth sign-in.
  /// Returns [true] once the browser was successfully opened.
  /// Returns [false] if an exception was thrown (e.g. no internet, app not configured).
  ///
  /// The actual user ID and authentication state are set asynchronously via
  /// [onAuthStateChange] \u2014 do NOT read [currentUserIdProvider] immediately after
  /// this call returns.
  ///
  /// [from] is where to land after sign-in (see
  /// `SupabaseAuthService.signInWithGoogle`).
  Future<bool> signInWithGoogle({String? from}) async {
    // Do NOT set state to loading here \u2014 it causes the UI to rebuild and
    // hides any info snackbar shown before this call.
    try {
      await _authService.signInWithGoogle(from: from);
      // The OAuth flow has been launched in an external browser.
      // Auth state (including user ID) will be updated by _init()'s
      // onAuthStateChange listener once the user completes sign-in.
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }



  /// Switches the user's role intent
  Future<bool> switchRole(bool toStoreOwner) async {
    final userId = _ref.read(currentUserIdProvider);
    if (userId == null) return false;

    try {
      final targetRole = toStoreOwner ? 'store_owner' : 'customer';
      final firestoreService = FirestoreService();
      await firestoreService.changeUser(ChangeUseModel(
        userId: userId,
        isUser: toStoreOwner,
      ));

      // OPTIMISTIC UPDATE: Update local state immediately so UI reacts faster.
      // This helps bridge the gap before the database stream emits the change.
      final currentUser = _authService.currentUser;
      if (currentUser != null) {
        state = AsyncValue.data(AppAuthUser.fromSupabaseUser(
          currentUser,
          isStoreOwner: toStoreOwner,
          role: targetRole,
        ));
      }

      _ref.invalidate(userRoleProvider);
      _ref.invalidate(authUserProfileProvider(userId));
      _ref.invalidate(authUserStateProvider);

      try {
        final refreshedProfile =
            await _ref.refresh(authUserProfileProvider(userId).future);
        if (currentUser != null) {
          final resolvedRole = refreshedProfile.role ?? targetRole;
          state = AsyncValue.data(AppAuthUser.fromSupabaseUser(
            currentUser,
            isStoreOwner: resolvedRole == 'store_owner',
            role: resolvedRole,
          ));
        }
      } catch (e, st) {
        AppLogger.error(
          'Role updated, but onboarding refresh failed for $userId: $e',
          e,
          st,
        );
      }

      _ref.invalidate(authUserStateProvider);
      return true;
    } catch (e) {
      AppLogger.error('Failed to switch role: $e');
      return false;
    }
  }
}
