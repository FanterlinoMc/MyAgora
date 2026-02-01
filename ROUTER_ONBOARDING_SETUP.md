# Router Configuration for Improved Onboarding

Add these routes to `lib/helpers/router.dart` in the `routes` list of `clowdRouter`:

## Required Imports

Add to the top of `router.dart`:

```dart
import '../ui/pages/onboarding_role_selection_screen.dart';
import '../ui/pages/onboarding_business_setup_screen.dart';
import '../ui/pages/onboarding_profile_setup_screen.dart';
```

## Routes to Add

Add these routes to the `routes` list in `clowdRouter` (after the `/SignInPage` route):

```dart
  // Onboarding routes for improved flow
  GoRoute(
    path: '/onboarding/role-selection',
    name: 'onboardingRoleSelection',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: ValueKey('onboardingRoleSelection_${state.uri}'),
        child: const OnboardingRoleSelectionScreen(),
        transitionsBuilder: _buildOptimizedTransition,
      );
    },
  ),
  GoRoute(
    path: '/onboarding/business-setup',
    name: 'onboardingBusinessSetup',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: ValueKey('onboardingBusinessSetup_${state.uri}'),
        child: const OnboardingBusinessSetupScreen(),
        transitionsBuilder: _buildOptimizedTransition,
      );
    },
  ),
  GoRoute(
    path: '/onboarding/profile-setup',
    name: 'onboardingProfileSetup',
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: ValueKey('onboardingProfileSetup_${state.uri}'),
        child: const OnboardingProfileSetupScreen(),
        transitionsBuilder: _buildOptimizedTransition,
      );
    },
  ),
```

## Location Reference

Place these routes in the following order in your `routes` list:

1. `/SignInPage` (existing)
2. `/UserLogIn` (existing)
3. **`/onboarding/role-selection`** ← ADD HERE
4. **`/onboarding/business-setup`** ← ADD HERE
5. **`/onboarding/profile-setup`** ← ADD HERE
6. ... rest of existing routes

## After Adding Routes

1. Save the file
2. Run `flutter pub get` (if needed)
3. Test the onboarding flow:
   ```bash
   flutter run -d chrome
   # Navigate through: Sign In → Role Selection → Setup → Home
   ```

## Verification Checklist

- [ ] Routes added to `router.dart`
- [ ] Imports added
- [ ] App compiles without errors
- [ ] Navigation between screens works smoothly
- [ ] Back button works on each screen
- [ ] Transitions are smooth

## Troubleshooting

### "OnboardingRoleSelectionScreen is not defined"

→ Make sure import is added at the top of `router.dart`

### "Route not found" error

→ Double-check the path matches exactly (case-sensitive)

### Transitions look jerky

→ Verify `_buildOptimizedTransition` is being used

### State not persisting

→ Check that onboarding provider is being watched in your screens
