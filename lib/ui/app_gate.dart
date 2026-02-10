import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/onboarding_providers.dart';
import '../Widgets/Froms/sign_in_page.dart';
import 'pages/onboarding_role_selection_screen.dart';
import 'pages/onboarding_profile_setup_screen.dart';
import 'pages/profile/profile_page.dart'; // Contains StoreProfile
import 'pages/User/user_profile.dart'; // Contains UserProfile
import '../Widgets/tab.dart'; // Contains MyTab
import '../Widgets/navigation_bar.dart'; // Contains NaviBar

import 'pages/onboarding_business_setup_screen.dart';
import '../helpers/splash_screen.dart'; // Import Splash Screen

/// AppGate is the top-level controller for the application's view state.
/// It enforces the routing rules based on authentication and onboarding state
/// while strictly adhering to the "one Firestore read per session" rule.
class AppGate extends ConsumerStatefulWidget {
  const AppGate({super.key});

  @override
  ConsumerState<AppGate> createState() => _AppGateState();
}

class _AppGateState extends ConsumerState<AppGate> {
  DateTime? _loadingStartTime;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      final splashShown = ref.watch(splashShownProvider);
      if (!splashShown) {
        return MyCustomSplashScreen(
          onFinish: () {
            ref.read(splashShownProvider.notifier).state = true;
          },
        );
      }
    }

    final onboardingStep = ref.watch(onboardingStateProvider);

    // Track loading time for timeout detection
    if (onboardingStep == AppOnboardingStep.loading) {
      _loadingStartTime ??= DateTime.now();

      // Check if loading for more than 10 seconds
      final loadingDuration = DateTime.now().difference(_loadingStartTime!);
      if (loadingDuration.inSeconds > 10) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 24),
                  const Text(
                    'Taking longer than usual...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Please check your internet connection',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } else {
      // Reset loading timer when not loading
      _loadingStartTime = null;
    }

    switch (onboardingStep) {
      case AppOnboardingStep.loading:
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      case AppOnboardingStep.notAuthenticated:
        return const SignInPage();
      case AppOnboardingStep.needsRoleSelection:
        return const OnboardingRoleSelectionScreen();
      case AppOnboardingStep.needsCustomerProfileSetup:
        return const OnboardingProfileSetupScreen();
      case AppOnboardingStep.needsStoreProfileSetup:
        return const OnboardingBusinessSetupScreen();
      case AppOnboardingStep.completed:
        return _getLandingPage(ref);
      case AppOnboardingStep.error:
        // Show error screen with retry
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 80,
                    color: Colors.red[400],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Unable to Load Profile',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'There was a problem loading your profile data. Please check your internet connection and try again.',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () {
                      // Invalidate providers to retry
                      ref.invalidate(appUserStreamProvider);
                      ref.invalidate(authStateProvider);
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Try Again'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    }
  }
}

Widget _getLandingPage(WidgetRef ref) {
  final roleIntent = ref.watch(appRoleIntentStreamProvider);
  return roleIntent.when(
    data: (data) {
      final isStoreOwner = data?.data()?['isStoreOwner'] == true;
      if (isStoreOwner) {
        return const StoreProfile();
      } else {
        return const UserProfile();
      }
    },
    loading: () => const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    ),
    error: (e, s) => const Scaffold(
      body: Center(
        child: Text('Error loading profile'),
      ),
    ),
  );
}
