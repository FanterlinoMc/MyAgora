import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../Widgets/Froms/sign_in_page.dart';
import '../../../Widgets/Froms/add_business_from.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/onboarding_providers.dart';

/// `/onboarding/business-setup`: first-run store setup, and the step a
/// shopper reaches from "Open a store" (`confirmAndOpenStore` in
/// `ui/pages/User/you_sections.dart`). Both arrive with the role already set
/// to `store_owner`; merchant's [AddBusiness] creates the store and confirms
/// ownership, and its "Not a business owner?" link is the way back.
class StoreSetupScreen extends ConsumerWidget {
  const StoreSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // When the account becomes an owner, restart the stores stream so the
    // shell's owner tab and dashboard read the new row at once rather than
    // waiting on realtime. Done from a listener, not from `onComplete`: the
    // router leaves this route on that same transition, and `AddBusiness`
    // skips `onComplete` once it is unmounted. The container is taken now and
    // used after the frame, because this widget may be gone by then.
    final container = ProviderScope.containerOf(context, listen: false);
    ref.listen<AppOnboardingStep>(onboardingStateProvider, (previous, next) {
      if (next == AppOnboardingStep.completedStoreOwner &&
          previous != AppOnboardingStep.completedStoreOwner) {
        Future.microtask(() => container.invalidate(appStoreStreamProvider));
      }
    });

    final userId = ref.watch(currentUserIdProvider);

    if (userId == null) {
      return const SignInPage();
    }

    return AddBusiness(
      isOnboarding: true,
      onComplete: () {
        context.go('/');
      },
    );
  }
}
