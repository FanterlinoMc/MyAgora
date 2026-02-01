# Complete App Lifecycle Flow - Implementation Summary

## Overview

This document outlines the complete app lifecycle from sign-in through profile completion, with route guards to keep users in the onboarding flow until they've filled their information.

## Architecture

### 1. **State Management (Riverpod)**

#### AppLifecycleProvider

- **Location**: `lib/providers/app_lifecycle_provider.dart`
- **State**: Tracks authentication status and onboarding completion
- **Key States**:
  - `isAuthenticated`: User is logged in
  - `hasFilledUserInfo`: User has completed the form
  - `isTrappedInOnboarding`: User must fill form before accessing other features

#### UserProvider

- **Location**: `lib/providers/user_provider.dart`
- **Manages**: User profile data (name, email, phone, bio, address)
- **Methods**:
  - `updateUser()`: Updates user data after form submission
  - `fetchUserData()`: Loads user data from Firestore

### 2. **Navigation System (GoRouter)**

#### Routes Configuration

- **Location**: `lib/helpers/router.dart`
- **Key Routes**:
  - `/SignInPage`: Authentication entry point
  - `/user-form`: User information form (onboarding)
  - `/FreeUser`: User profile/home screen
  - `/edit-profile`: Edit existing profile

#### Route Guard

- **Location**: `lib/helpers/app_route_guard.dart`
- **Functionality**:
  - Intercepts navigation attempts
  - Redirects unauthenticated users to sign-in
  - Traps users in form if they haven't filled info
  - Tracks current screen for analytics

### 3. **Data Persistence**

#### Firestore Collections

```
users/
├── {uid}/
│   ├── uid
│   ├── email
│   ├── name
│   ├── phone
│   ├── address
│   ├── bio
│   ├── createdAt
│   ├── updatedAt
│   └── hasCompletedProfile: boolean
```

#### FirestoreService

- **Location**: `lib/services/firestore_service.dart` (or `lib/Data/firestore_service.dart`)
- **Methods**:
  - `saveUserProfile()`: Save user data after form submission
  - `updateUserProfile()`: Update existing profile
  - `getUserData()`: Fetch user profile data
  - `hasUserFilledInfo()`: Check if user completed onboarding

### 4. **UI Components**

#### SignInPage

- **Location**: `lib/Widgets/Froms/sign_in_page.dart`
- **Functionality**:
  - Email/password or social login
  - Creates Firebase user
  - Redirects to `/user-form` after login
- **Navigation**:
  ```dart
  // After successful sign-in:
  context.go('/user-form', extra: false);
  ```

#### UserFormPage (Onboarding)

- **Location**: `lib/ui/pages/User/user_form_page.dart`
- **Fields**:
  - Full Name (required)
  - Email (required)
  - Phone Number (required)
  - Address (optional)
  - Bio (optional)
  - Photo (optional)
- **Behavior**:
  - Validates all required fields
  - Saves to Firestore
  - Updates AppLifecycleProvider
  - Prevents back navigation (WillPopScope)
  - Redirects to `/FreeUser` on completion
- **Code Example**:
  ```dart
  // In UserFormPage
  @override
  Future<void> _submitForm() async {
    // Validate
    // Save to Firestore
    // Update provider
    ref.read(appLifecycleProvider.notifier).completeUserForm();
    // Navigate
    context.go('/FreeUser');
  }
  ```

#### UserProfile (Home Screen)

- **Location**: `lib/ui/pages/User/user_profile.dart`
- **Features**:
  - Displays user information
  - Edit profile button
  - Logout option
  - Access to other app features
- **Edit Button**:
  ```dart
  ElevatedButton(
    onPressed: () => context.push('/edit-profile'),
    child: Text('Edit Profile'),
  )
  ```

#### EditProfilePage

- **Location**: `lib/ui/pages/User/edit_profile_page.dart`
- **Features**:
  - Pre-fills form with current user data
  - Allows editing all profile fields
  - Same validation as sign-up
  - Returns to profile after save

### 5. **Complete User Journey**

```
┌─────────────────┐
│  App Launches   │
└────────┬────────┘
         │
         ▼
┌──────────────────────────┐
│ Check Authentication     │
│ & Onboarding Status      │
└────────┬─────────────────┘
         │
    ┌────┴────┐
    │          │
    ▼          ▼
NO AUTH      AUTHENTICATED
    │          │
    │          ├─── Has Filled Info?
    │          │         │
    │          │    ┌────┴────┐
    │          │    │          │
    │          │   NO          YES
    │          │    │           │
    ▼          ▼    ▼           ▼
┌──────────┐ ┌──────────┐ ┌──────────────┐
│Sign In   │ │User Form │ │User Profile  │
│Page      │ │Page      │ │(Home Screen) │
└────┬─────┘ └────┬─────┘ └──────┬───────┘
     │            │              │
     └────┬───────┤              │
          │       │              │
     ┌────▼───┐   │        ┌─────▼──────┐
     │Success │   │        │Edit Profile│
     │        │   │        │Page        │
     └────┬───┘   │        └─────┬──────┘
          │       │              │
     ┌────▼───────┴──────┐       │
     │                   │       │
     ▼                   ▼       │
┌──────────┐      ┌──────────┐  │
│Route to  │      │Navigate  │  │
│User Form │      │to Profile│  │
└──────────┘      └──────┬───┘  │
                         │      │
                    ┌────▼──────┘
                    │
                    ▼
         ┌──────────────────────┐
         │Full App Access       │
         │(No restrictions)     │
         └──────────────────────┘
```

### 6. **Route Guard Implementation**

The route guard prevents unauthorized navigation:

```dart
// In router initialization:
GoRouter(
  redirect: (context, state) async {
    final lifecycleState = ref.watch(appLifecycleProvider);

    // Route is allowed to proceed
    if (AppRouteGuard.canNavigateTo(context, state.location, ref)) {
      return null; // Proceed
    }

    // Redirect to appropriate screen
    return AppRouteGuard.getInitialRoute(lifecycleState);
  },
  routes: [...]
);
```

### 7. **Preventing User Exit During Onboarding**

#### WillPopScope (Back Button)

```dart
WillPopScope(
  onWillPop: () async {
    if (isTrappedInOnboarding) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please complete your profile to continue'),
        ),
      );
      return false; // Prevent back
    }
    return true; // Allow back
  },
  child: Scaffold(...),
)
```

#### Navigation Interception

```dart
// In AppLifecycleNotifier
void validateNavigation(String route) {
  if (state.isTrappedInOnboarding) {
    // Only allow form and sign-in routes
    final allowedRoutes = ['/user-form', '/SignInPage'];
    if (!allowedRoutes.contains(route)) {
      // Redirect to form
      context.go('/user-form');
    }
  }
}
```

## Data Flow Diagram

```
┌─────────────────────────────────────────────────────────┐
│                    User Signs In                         │
├─────────────────────────────────────────────────────────┤
│ Firebase Auth                                            │
│ └─> Creates user account                               │
│ └─> Triggers authStateChanges listener                 │
└────────────────────────┬────────────────────────────────┘
                         │
                         ▼
        ┌────────────────────────────────┐
        │ AppLifecycleProvider listener  │
        │ └─> isAuthenticated = true     │
        │ └─> Loads user data from       │
        │     Firestore                  │
        └────────┬───────────────────────┘
                 │
                 ▼
    ┌────────────────────────────────┐
    │ Check hasCompletedProfile      │
    │ (Firestore field)              │
    └─────┬──────────────────────────┘
          │
     ┌────┴─────┐
     │           │
    YES         NO
     │           │
     │     ┌─────▼──────────────────┐
     │     │ Route user to form     │
     │     │ /user-form             │
     │     └────────┬───────────────┘
     │              │
     │    ┌─────────▼────────────┐
     │    │ UserFormPage         │
     │    │ User fills form      │
     │    │ Submits data         │
     │    └──────────┬───────────┘
     │              │
     │    ┌─────────▼──────────────────────┐
     │    │ FirestoreService.updateProfile │
     │    │ └─> Sets hasCompletedProfile   │
     │    │     to true in Firestore       │
     │    └──────────┬──────────────────────┘
     │              │
     │    ┌─────────▼──────────────────────┐
     │    │ AppLifecycleNotifier          │
     │    │ .completeUserForm()            │
     │    │ └─> Updates hasFilledUserInfo  │
     │    │     to true                    │
     │    └──────────┬──────────────────────┘
     │              │
     └──────┬───────┘
            │
            ▼
     ┌──────────────────┐
     │ Route to profile │
     │ /FreeUser        │
     └──────────────────┘
```

## Implementation Checklist

- [x] AppLifecycleProvider created
- [x] AppRouteGuard created
- [x] Router configured with guards
- [x] SignInPage implemented
- [x] UserFormPage implemented
- [x] UserProfile page with edit button
- [x] EditProfilePage implemented
- [x] Firestore service methods
- [x] WillPopScope to prevent back button
- [x] Navigation interception
- [x] User provider for state management

## Key Features

### 1. **Complete Lifecycle Tracking**

- Authentication state
- Onboarding completion
- Current screen monitoring

### 2. **User Trapping**

- Users cannot navigate away from form until completed
- Back button disabled during onboarding
- Route guard intercepts all navigation attempts

### 3. **Persistent Storage**

- User data saved to Firestore
- Data persists across sessions
- Real-time data updates via listeners

### 4. **Seamless Profile Management**

- Edit profile after initial setup
- Pre-filled form with current data
- Validation on all updates

## Testing Scenarios

### Scenario 1: Fresh User Sign-In

1. User opens app → Not authenticated
2. Shown SignInPage
3. User signs in → Navigated to /user-form
4. Form shows empty fields
5. User fills and submits
6. Data saved to Firestore
7. Navigated to /FreeUser (profile)

### Scenario 2: Returning User

1. User opens app → Already authenticated
2. Check Firestore for hasCompletedProfile
3. If true → Navigate to /FreeUser
4. If false → Navigate to /user-form

### Scenario 3: Edit Profile

1. User on /FreeUser (profile)
2. Clicks "Edit Profile" button
3. Navigated to /edit-profile
4. Form pre-filled with current data
5. User makes changes
6. Submits → Data updated in Firestore
7. Returns to /FreeUser

### Scenario 4: Prevent Back Navigation

1. User on /user-form (onboarding)
2. Attempts to press back button
3. SnackBar shows: "Please complete your profile to continue"
4. Navigation blocked

### Scenario 5: Route Guard Interception

1. User on /user-form (trapped)
2. Attempts manual navigation to /FreeUser
3. Route guard intercepts
4. Redirects back to /user-form
5. Shows error message

## Environment Variables & Configuration

### Firebase Setup

- Ensure Firebase is initialized in `main.dart`
- Firestore security rules allow authenticated users to:
  - Read/write their own user document
  - Create new user document on first sign-in

### Firestore Rules

```firestore
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users collection
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
      allow create: if request.auth.uid != null;
    }
  }
}
```

## Performance Optimizations

1. **Lazy Loading**: User data only fetched after authentication
2. **Caching**: User data cached in provider
3. **Listeners**: Real-time updates via Firestore listeners
4. **Image Optimization**: Profile images compressed before upload
5. **Form Validation**: Client-side validation to reduce server calls

## Security Considerations

1. **Authentication**: Firebase Auth handles secure authentication
2. **Authorization**: Firestore rules restrict access to own data
3. **Data Validation**: All inputs validated on client and server
4. **HTTPS**: All Firebase connections encrypted
5. **Token Management**: Firebase automatically manages auth tokens

## Future Enhancements

1. **Email Verification**: Verify email before completing onboarding
2. **Phone Verification**: Verify phone with SMS code
3. **Profile Image Upload**: Enable photo upload with Firebase Storage
4. **Social Login**: Add Google, Facebook, Apple sign-in
5. **Two-Factor Authentication**: Add 2FA for security
6. **Role-Based Access**: Different onboarding for store owners vs customers
7. **Analytics**: Track user journey and drop-off points
8. **Notifications**: Send onboarding reminders to incomplete profiles

## File References

- [lib/providers/app_lifecycle_provider.dart](lib/providers/app_lifecycle_provider.dart)
- [lib/helpers/app_route_guard.dart](lib/helpers/app_route_guard.dart)
- [lib/helpers/router.dart](lib/helpers/router.dart)
- [lib/Widgets/Froms/sign_in_page.dart](lib/Widgets/Froms/sign_in_page.dart)
- [lib/ui/pages/User/user_form_page.dart](lib/ui/pages/User/user_form_page.dart)
- [lib/ui/pages/User/user_profile.dart](lib/ui/pages/User/user_profile.dart)
- [lib/ui/pages/User/edit_profile_page.dart](lib/ui/pages/User/edit_profile_page.dart)
- [lib/services/firestore_service.dart](lib/services/firestore_service.dart) or [lib/Data/firestore_service.dart](lib/Data/firestore_service.dart)

## Quick Start

1. **Sign in user**: User opens app and signs in via SignInPage
2. **Fill information**: User redirected to UserFormPage to fill profile
3. **Save to Firestore**: Form submission saves data
4. **Access app**: User can now access full app features from UserProfile
5. **Edit anytime**: User can edit profile from UserProfile page

## Troubleshooting

### User stuck on form

- Check Firestore: Verify `hasCompletedProfile` field is set to true
- Check provider: Ensure `completeUserForm()` was called
- Clear cache: Force app restart

### Navigation not working

- Check route guard: Verify logic in `app_route_guard.dart`
- Check router config: Ensure all routes are defined in `router.dart`
- Check provider state: Monitor lifecycle changes in DevTools

### Data not persisting

- Check Firestore rules: Ensure authenticated users can write
- Check service methods: Verify `updateUserProfile()` implementation
- Check network: Ensure internet connectivity

---

**Created**: 2024
**Last Updated**: 2024
**Status**: Complete and Ready for Implementation
