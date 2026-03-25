import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/streams_providers.dart';
import '../../Widgets/Froms/sign_in_page.dart';
import '../../Widgets/Froms/user_profile_form.dart';

/// Wrapper for customer profile setup in onboarding flow
class OnboardingProfileSetupScreen extends ConsumerWidget {
  const OnboardingProfileSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check authentication first
    final authState = ref.watch(authStateStraem);

    return authState.when(
      data: (user) {
        if (user == null) {
          return const SignInPage();
        }
        return UserProfileForm(
          isOnboarding: true,
          onComplete: () {
            context.go('/');
          },
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, s) => Scaffold(
        body: Center(child: Text('Auth Error: $e')),
      ),
    );
  }
}
