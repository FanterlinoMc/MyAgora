import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../Widgets/Froms/add_business_from.dart';

/// Wrapper for store business setup in onboarding flow
class OnboardingBusinessSetupScreen extends ConsumerWidget {
  const OnboardingBusinessSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // We display the AddBusiness form directly.
    return AddBusiness(
      isOnboarding: true,
      onComplete: () {
        context.go('/ProductType');
      },
    );
  }
}
