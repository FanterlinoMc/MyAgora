import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../compat/firestore_adapter.dart';
import 'auth_user_state.dart';
import 'supabase_auth_providers.dart';

/// App onboarding steps derived from user_roles and profile existence.
enum AppOnboardingStep {
  loading,
  notAuthenticated,
  needsRoleSelection,
  needsCustomerProfileSetup,
  needsStoreProfileSetup,
  completedStoreOwner,
  completedCustomer,
  error,
}

/// Tracks if the splash screen has been shown in this session
final splashShownProvider = StateProvider<bool>((ref) => false);

/// The Single Source of Truth for where the user should be.
///
/// Navigation depends on authenticated session + fresh onboarding profile.
/// We intentionally avoid routing on auth alone to prevent role-selection
/// flashes for returning users on slow or flaky networks.
final onboardingStateProvider = Provider<AppOnboardingStep>((ref) {
  final authUserState = ref.watch(authUserStateProvider);

  return authUserState.when(
    loading: () => AppOnboardingStep.loading,
    error: (_, __) => AppOnboardingStep.error,
    data: (state) {
      if (state.user == null) return AppOnboardingStep.notAuthenticated;
      if (state.isLoading || state.profile == null) {
        return AppOnboardingStep.loading;
      }

      final profile = state.profile!;
      final role = profile.role;

      if (role == null) {
        return AppOnboardingStep.needsRoleSelection;
      }

      if (role == 'customer') {
        return profile.hasCustomerProfile
            ? AppOnboardingStep.completedCustomer
            : AppOnboardingStep.needsCustomerProfileSetup;
      }

      if (role == 'store_owner') {
        return profile.hasStoreProfile
            ? AppOnboardingStep.completedStoreOwner
            : AppOnboardingStep.needsStoreProfileSetup;
      }

      return AppOnboardingStep.needsRoleSelection;
    },
  );
});

/// Provider for customer profile from the 'customers' table
final customerProfileProvider = StreamProvider.autoDispose<DocumentSnapshot<Map<String, dynamic>>?>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(null);

  final client = Supabase.instance.client;
  return client
      .from('customers')
      .stream(primaryKey: ['id'])
      .eq('id', userId)
      .map((data) {
        if (data.isEmpty) return DocumentSnapshot(userId, null, false);
        return DocumentSnapshot(userId, data.first, true);
      });
});

final supabaseSchemaReadyProvider = StateProvider<bool>((ref) => true); // Simplified for now
