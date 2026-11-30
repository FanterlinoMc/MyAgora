import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../Widgets/Froms/sign_in_page.dart';
import '../../../Widgets/Froms/add_business_from.dart';
import '../../onboarding/onboarding_scaffold.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/onboarding_providers.dart';

/// `/onboarding/business-setup`: first-run store setup, and the step a
/// shopper reaches from "Open a store" (`confirmAndOpenStore` in
/// `ui/pages/User/you_sections.dart`). Both arrive with the role already set
/// to `store_owner`; merchant's [AddBusiness] creates the store and confirms
/// ownership, and its "Not a business owner?" link is the way back.
///
/// First run (no `customers` row) is held here by the router. A shopper from
/// "Open a store" is not (fix pass C): their step stays `completedCustomer`
/// while `storeSetupPendingProvider` is true, so they can leave and come back
/// through "Continue store setup". A store owner does not return to a
/// pre-sign-in `from` page: finishing lands on `/`, as before.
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

    // MyAgora's own colours, following the app's brightness like the other
    // onboarding screens. `AddBusiness` reads `colorScheme` roles on its
    // onboarding path since 2026-11-30 (merchant), so the dark pin that kept
    // its old signage inks legible is gone. The wrapper stays so the form's
    // own context (its dialogs, its palette) is below the brand theme too.
    return OnboardingBrandTheme(
      child: AddBusiness(
        isOnboarding: true,
        onComplete: () {
          context.go('/');
        },
      ),
    );
  }
}
