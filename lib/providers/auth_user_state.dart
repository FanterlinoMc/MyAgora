import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/roles/role_provider.dart';
import '../features/roles/role_repository.dart';
import 'supabase_auth_providers.dart';

class AuthUserState {
  final User? user;
  final UserOnboardingProfile? profile;
  final bool isLoading;

  const AuthUserState({
    required this.user,
    required this.profile,
    required this.isLoading,
  });
}

final authUserProfileProvider =
    FutureProvider.autoDispose.family<UserOnboardingProfile, String>(
        (ref, userId) async {
  final repository = ref.watch(roleRepositoryProvider);
  return repository.fetchUserOnboardingProfile(userId);
});

final authUserStateProvider = Provider<AsyncValue<AuthUserState>>((ref) {
  final authAsync = ref.watch(supabaseUserStreamProvider);

  return authAsync.when(
    loading: () => const AsyncValue.loading(),
    error: (error, stackTrace) => AsyncValue.error(error, stackTrace),
    data: (user) {
      if (user == null) {
        return const AsyncValue.data(
          AuthUserState(
            user: null,
            profile: null,
            isLoading: false,
          ),
        );
      }

      final profileAsync = ref.watch(authUserProfileProvider(user.id));
      return profileAsync.when(
        loading: () => AsyncValue.data(
          AuthUserState(
            user: user,
            profile: null,
            isLoading: true,
          ),
        ),
        error: (error, stackTrace) => AsyncValue.error(error, stackTrace),
        data: (profile) => AsyncValue.data(
          AuthUserState(
            user: user,
            profile: profile,
            isLoading: false,
          ),
        ),
      );
    },
  );
});
