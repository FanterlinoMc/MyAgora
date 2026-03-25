import 'package:myagoraz/ui/pages/chat_list.dart';
// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';

import '../pages/User/delivery_cart.dart';
import '../pages/User/user_profile.dart';
import '../pages/profile/profile_page.dart';
import '../store/dash_bord.dart';
import '../../Widgets/Froms/sign_in_page.dart';
import '../store/orders.dart';
import '../../providers/onboarding_providers.dart';

class WebProfile extends ConsumerWidget {
  const WebProfile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check authentication first
    final authState = ref.watch(authStateStraem);

    return authState.when(
      data: (user) {
        if (user == null) {
          return const SignInPage(redirectAfterSignIn: false);
        }

        // User is authenticated, proceed with onboarding-aware logic
        return Consumer(builder: (context, ref, child) {
          final onboardingState = ref.watch(onboardingStateProvider);

          switch (onboardingState) {
            case AppOnboardingStep.loading:
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            case AppOnboardingStep.needsRoleSelection:
            case AppOnboardingStep.needsStoreProfileSetup:
            case AppOnboardingStep.needsCustomerProfileSetup:
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            case AppOnboardingStep.error:
              return Center(child: Text(ref.l((l) => l.somethingWentWrong)));
            case AppOnboardingStep.notAuthenticated:
              return const SignInPage(redirectAfterSignIn: false);

            case AppOnboardingStep.completedStoreOwner:
            case AppOnboardingStep.completedCustomer:
              final isOwner =
                  onboardingState == AppOnboardingStep.completedStoreOwner;

              return ResponsiveVisibility(
                visible: true,
                replacement:
                    isOwner ? const StoreProfile() : const UserProfile(),
                hiddenConditions: const [Condition.smallerThan(name: DESKTOP)],
                child: ResponsiveRowColumn(
                  layout: ResponsiveRowColumnType.ROW,
                  children: [
                    ResponsiveRowColumnItem(
                      rowFlex: 1,
                      child: isOwner ? const Dashboard() : const CartPage(),
                    ),
                    ResponsiveRowColumnItem(
                      rowFlex: 1,
                      child:
                          isOwner ? const StoreProfile() : const UserProfile(),
                    ),
                    const ResponsiveRowColumnItem(
                      rowFlex: 1,
                      child: ChatList(),
                    ),
                  ],
                ),
              );
          }
        });
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, s) => Scaffold(
        body: Center(child: Text(ref.l((l) => l.authErrorMessage('$e')))),
      ),
    );
  }
}
