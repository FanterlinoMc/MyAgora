import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../Widgets/Froms/user_profile_form.dart';

/// Wrapper for customer profile setup in onboarding flow
class OnboardingProfileSetupScreen extends ConsumerWidget {
  const OnboardingProfileSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return UserProfileForm(
      isOnboarding: true,
      onComplete: () {
        context.go('/');
      },
    );
  }
}
