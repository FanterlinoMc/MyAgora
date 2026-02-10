import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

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
            context.go('/DashBrod');
          }
        }
      },
    );
  }
}
