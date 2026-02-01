import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'role_selection_screen.dart';

/// Wrapper for role selection in onboarding flow
class OnboardingRoleSelectionScreen extends ConsumerWidget {
  const OnboardingRoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RoleSelectionScreen(
      allowRoleSwitch: false,
      onRoleSelected: (isStoreOwner) {
        if (isStoreOwner) {
          context.go('/onboarding/business-setup');
        } else {
          context.go('/onboarding/profile-setup');
        }
      },
    );
  }
}
