import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/supabase/supabase_client.dart';
import 'role_repository.dart';
import '../../providers/supabase_auth_providers.dart';

final roleRepositoryProvider = Provider((ref) {
  return RoleRepository(Supabase.instance.client);
});

/// Provider that fetches and caches the user's role from the user_roles table.
final userRoleProvider = FutureProvider.autoDispose<String?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;

  final repository = ref.watch(roleRepositoryProvider);
  return repository.getUserRole(userId);
});

/// StateNotifier for managing role selection and updates.
final userRoleNotifierProvider = StateNotifierProvider<UserRoleNotifier, AsyncValue<String?>>((ref) {
  return UserRoleNotifier(ref);
});

class UserRoleNotifier extends StateNotifier<AsyncValue<String?>> {
  final Ref _ref;

  UserRoleNotifier(this._ref) : super(const AsyncValue.loading()) {
    _init();
  }

  void _init() {
    // Sync with the future provider
    _ref.listen(userRoleProvider, (previous, next) {
      state = next;
    }, fireImmediately: true);
  }

  Future<void> selectRole(String role) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    state = const AsyncValue.loading();
    try {
      final repository = _ref.read(roleRepositoryProvider);
      await repository.setUserRole(user.id, role);
      state = AsyncValue.data(role);
      
      // Force refresh the future provider
      _ref.invalidate(userRoleProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
