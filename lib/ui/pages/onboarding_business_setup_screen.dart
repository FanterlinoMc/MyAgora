import 'package:flutter/material.dart';
// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/streams_providers.dart';
import '../../Widgets/Froms/sign_in_page.dart';
import '../../Widgets/Froms/add_business_from.dart';

/// Wrapper for store business setup in onboarding flow
class OnboardingBusinessSetupScreen extends ConsumerWidget {
  final DocumentSnapshot? storeInfo;

  const OnboardingBusinessSetupScreen({
    super.key,
    this.storeInfo,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check authentication first
    final authState = ref.watch(authStateStraem);

    return authState.when(
      data: (user) {
        if (user == null) {
          return const SignInPage();
        }

        // Determine if we are in onboarding mode or update mode
        final bool isActuallyOnboarding = storeInfo == null;

        return AddBusiness(
          storeInfo: storeInfo,
          isOnboarding: isActuallyOnboarding,
          onComplete: () {
            if (isActuallyOnboarding) {
              context.go('/ProductType');
            } else {
              // If editing, just go back to previous screen (Dashboard)
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/Dashboard');
              }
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
