# Onboarding Flow Improvement - Implementation Guide

## Overview

This update provides a comprehensive, clean navigation flow for the onboarding process from sign-in through role selection to business/profile setup.

## New Files Created

### 1. **Onboarding Provider** (`lib/providers/onboarding_provider.dart`)

Manages the complete onboarding state with clear stages:

- `notStarted` - User not logged in
- `signedIn` - User authenticated, awaiting role selection
- `roleSelected` - User has selected a role
- `businessSetup` - Store owner: completing business details
- `profileSetup` - Customer: completing profile details
- `completed` - Onboarding finished

**Key Features:**

- Persistent state during onboarding
- Metadata storage for onboarding data
- Convenience providers for navigation

### 2. **Onboarding Manager** (`lib/helpers/onboarding_manager.dart`)

Orchestrates the entire onboarding flow with helper methods:

- `navigateToNextStep()` - Smart navigation based on current state
- `selectRole()` - Handle role selection
- `completeBusinessSetup()` - Complete store setup
- `completeProfileSetup()` - Complete customer profile
- `skipSetup()` - Allow skipping optional setup
- `goBack()` - Navigate backwards in flow
- `reset()` - Reset onboarding on sign out

### 3. **Onboarding Role Selection Screen** (`lib/ui/pages/onboarding_role_selection_screen.dart`)

Wrapper around `RoleSelectionScreen` specifically for onboarding context.

## Updated Files

### 1. **Sign-In Page** (`lib/Widgets/Froms/sign_in_page.dart`)

**Changes:**

- Integrated onboarding provider
- On successful sign-in, calls `OnboardingManager.navigateToNextStep()`
- Smooth transition to role selection
- Better state management

### 2. **Auth Provider** (`lib/providers/auth_provider.dart`)

**Changes:**

- Added `isNewUser` getter to detect new users
- Better integration with onboarding flow
- Prepared for onboarding state synchronization

### 3. **Role Selection Screen** (`lib/ui/pages/role_selection_screen.dart`)

**Changes:**

- Updated callback signature to `Function(bool isStoreOwner)?`
- Better integration with onboarding manager

## Navigation Flow

```
Start
  ↓
/SignInPage (Sign in with Google)
  ↓ (on success)
/onboarding/role-selection (Choose role)
  ↓ (if Store Owner)
/onboarding/business-setup (Fill business details)
  ↓ (on complete)
/ (Home screen)

  ↓ (if Customer)
/onboarding/profile-setup (Fill profile details)
  ↓ (on complete)
/ (Home screen)
```

## Integration Checklist

### ✅ Completed

- [x] Onboarding provider created
- [x] Onboarding manager created
- [x] Sign-in page updated
- [x] Auth provider enhanced
- [x] Role selection updated

### 📋 TODO - Update Router

You need to add these routes to `lib/helpers/router.dart`:

```dart
// Onboarding routes
GoRoute(
  path: '/onboarding/role-selection',
  name: 'onboardingRoleSelection',
  pageBuilder: (context, state) {
    return CustomTransitionPage(
      key: state.pageKey,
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
      key: state.pageKey,
      child: const AddBusinessFrom(), // Your existing form
      transitionsBuilder: _buildOptimizedTransition,
    );
  },
),
GoRoute(
  path: '/onboarding/profile-setup',
  name: 'onboardingProfileSetup',
  pageBuilder: (context, state) {
    return CustomTransitionPage(
      key: state.pageKey,
      child: const UserFrom(), // Your existing form
      transitionsBuilder: _buildOptimizedTransition,
    );
  },
),
```

### 📋 TODO - Create Onboarding Wrappers

Wrap existing forms with onboarding callbacks:

1. **Business Setup** (`lib/ui/pages/onboarding_business_setup_screen.dart`)
   - Wraps `AddBusinessFrom`
   - Calls `OnboardingManager.completeBusinessSetup()` on submit
   - Calls `OnboardingManager.goBack()` on back button

2. **Profile Setup** (`lib/ui/pages/onboarding_profile_setup_screen.dart`)
   - Wraps `UserFrom`
   - Calls `OnboardingManager.completeProfileSetup()` on submit
   - Calls `OnboardingManager.goBack()` on back button

### 📋 TODO - Update Main App

In `lib/main.dart`:

```dart
// On sign out, reset onboarding
OnboardingManager.reset(ref);
```

## State Management Benefits

✅ **Clean Navigation**: Each screen knows exactly where to go next
✅ **State Persistence**: Onboarding data preserved during setup
✅ **Flexible Callbacks**: Forms can trigger onboarding completion
✅ **Easy Debugging**: Clear stages and flow
✅ **Smooth Transitions**: Integrated with existing animation system
✅ **Mobile & Web**: Works on all platforms

## Usage Example

```dart
// In a form's submit handler:
await OnboardingManager.completeBusinessSetup(
  context,
  ref,
  businessData: {
    'businessName': _nameController.text,
    'category': _selectedCategory,
    // ... other data
  },
);

// Or skip setup:
await OnboardingManager.skipSetup(context, ref);

// Or go back:
OnboardingManager.goBack(context, ref);
```

## Testing the Flow

1. **Test Fresh Sign-In**

   ```bash
   flutter run -d chrome
   # Click Sign In
   # Should see role selection
   ```

2. **Test Role Selection**
   - Click "Store Owner"
   - Should navigate to `/onboarding/business-setup`
   - Click "Customer"
   - Should navigate to `/onboarding/profile-setup`

3. **Test Complete Flow**
   - Sign in → Role selection → Setup → Home screen
   - Verify smooth transitions and state preservation

## Performance Considerations

- Onboarding state is lightweight (minimal memory usage)
- No unnecessary rebuilds due to provider watching
- Transitions are optimized with existing animation system
- State persists across navigation for UX

## Future Enhancements

1. **Save Progress**: Save onboarding progress to Firestore for resumption
2. **Analytics**: Track which users complete vs abandon onboarding
3. **A/B Testing**: Test different onboarding flows
4. **Localization**: Localized onboarding messages
5. **Accessibility**: Enhanced a11y support for onboarding steps
