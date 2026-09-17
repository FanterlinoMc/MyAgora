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
        if (profile.hasStoreProfile) {
          return AppOnboardingStep.completedStoreOwner;
        }
        // A shopper who chose "Open a store" and has not created it yet
        // (fix pass C). They already have a `customers` row, so they stay a
        // shopper everywhere (shell, You tab, router) instead of being held on
        // store setup, and resume it from "Open a store"
        // ([storeSetupPendingProvider]). First run has no `customers` row
        // and is still held on setup.
        return profile.hasCustomerProfile
            ? AppOnboardingStep.completedCustomer
            : AppOnboardingStep.needsStoreProfileSetup;
      }

      return AppOnboardingStep.needsRoleSelection;
    },
  );
});

/// True for a shopper part-way through "Open a store": role `store_owner`, a
/// `customers` row and no `stores` row. [onboardingStateProvider] reads such
/// an account as `completedCustomer`; this flag is what lets it back onto
/// `/onboarding/business-setup` (the router) and relabels the entry as
/// "Continue store setup" (You tab, `/Settings`, the 4f rail).
///
/// Deliberately not `autoDispose`: the router's redirect `ref.read`s it, and
/// an autoDispose provider read that way is rebuilt and dropped on every call.
final storeSetupPendingProvider = Provider<bool>((ref) {
  if (ref.watch(onboardingStateProvider) !=
      AppOnboardingStep.completedCustomer) {
    return false;
  }
  final profile = ref.watch(authUserStateProvider).valueOrNull?.profile;
  return profile != null &&
      profile.role == 'store_owner' &&
      profile.hasCustomerProfile &&
      !profile.hasStoreProfile;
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
