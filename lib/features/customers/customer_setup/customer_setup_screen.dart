import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../Widgets/Froms/sign_in_page.dart';
import '../../../Widgets/Froms/user_profile_form.dart';
import '../../../providers/auth_provider.dart';
import '../../../services/supabase/auth/auth_redirect_config.dart';

class CustomerSetupScreen extends ConsumerWidget {
  const CustomerSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);

    if (userId == null) {
      return const SignInPage();
    }

    // The page a guest was on before sign-in rides this route as `?from=`
    // (fix pass C). Finishing ends there; the router's bounce off
    // `/onboarding/*` for a completed shopper reads the same parameter, so
    // whichever runs first lands in the same place.
    final returnPath =
        AuthRedirectConfig.returnPathOf(GoRouterState.of(context).uri);

    return UserProfileForm(
      isOnboarding: true,
      onComplete: () {
        context.go(returnPath ?? '/');
      },
    );
  }
}
