import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/streams_providers.dart';
import '../../Widgets/Froms/sign_in_page.dart';
import 'role_selection_screen.dart';

/// Wrapper for role selection in onboarding flow
class OnboardingRoleSelectionScreen extends ConsumerWidget {
  const OnboardingRoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check authentication first
    final authState = ref.watch(authStateStraem);

    return authState.when(
      data: (user) {
        if (user == null) {
          return const SignInPage();
        }
        return RoleSelectionScreen(
          allowRoleSwitch: false,
          onRoleSelected: (isStoreOwner) {
            if (isStoreOwner) {
              context.go('/onboarding/business-setup');
            } else {
              context.go('/onboarding/customer-setup');
            }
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
