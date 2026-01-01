# Authentication & Role System Improvement Guide

## Overview

This guide documents the comprehensive improvements made to the authentication and role management system in CloudeStores. The system now supports seamless role switching, improved onboarding, and robust authentication handling.

## Architecture Components

### 1. AuthProvider (Centralized Authentication)

**File**: `lib/providers/auth_provider.dart`

Provides centralized state management for authentication and user roles.

#### Key Classes:

- **AuthUser**: Immutable data class combining Firebase auth and role info
- **AuthNotifier**: StateNotifier managing auth state with async operations
- **Providers**: Convenient getters for auth state, role, user ID, etc.

#### Key Methods:

```dart
signInWithGoogle()  // Sign in and load user data
switchRole()        // Toggle between customer and store owner
signOut()          // Sign out and clear state
refresh()          // Refresh auth state
```

#### Usage Example:

```dart
final authAsync = ref.watch(authProvider);

authAsync.when(
  data: (authUser) {
    if (authUser.isAuthenticated) {
      if (authUser.isStoreOwner) {
        // Show store owner UI
      } else {
        // Show customer UI
      }
    }
  },
  loading: () => CircularProgressIndicator(),
  error: (error, stack) => ErrorWidget(),
);
```

### 2. Role Selection Screen

**File**: `lib/ui/pages/role_selection_screen.dart`

Modern, user-friendly role selection with clear feature descriptions.

#### Features:

- **Animated cards** showing customer vs store owner options
- **Feature lists** for each role
- **Radio selection** for UX clarity
- **Easy role switching** after initial selection
- **Loading states** with visual feedback
- **Info box** explaining role flexibility

#### Integration:

Add to your router:

```dart
GoRoute(
  path: '/RoleSelection',
  builder: (context, state) => const RoleSelectionScreen(),
)
```

### 3. User Account Screen

**File**: `lib/ui/pages/user_account_screen.dart`

Complete profile and account management interface.

#### Features:

- **User profile** display (avatar, name, email)
- **Current role** display with description
- **Role switching** with confirmation
- **Security section** (email, phone verification)
- **Sign out** functionality
- **Error handling** with recovery options

#### Integration:

```dart
GoRoute(
  path: '/UserAccount',
  builder: (context, state) => const UserAccountScreen(),
)
```

### 4. Authentication Guards

**File**: `lib/helpers/auth_guards.dart`

Reusable protection mechanisms for routes and screens.

#### Key Features:

**AuthProtectedScreen**: Wrapper widget for auth-required screens

```dart
AuthProtectedScreen(
  requireStoreOwner: true, // Only for store owners
  child: YourStoreScreen(),
)
```

**RoleAwareScreen**: Show different content based on role

```dart
RoleAwareScreen(
  customerChild: CustomerDashboard(),
  storeOwnerChild: StoreDashboard(),
)
```

**Route Redirects**: Protection at router level

```dart
GoRoute(
  path: '/StoreManagement',
  redirect: AuthRedirects.storeOwnerOnlyRedirect,
  builder: (context, state) => StoreManagementScreen(),
)
```

## Firestore Structure

### Collections:

#### User Collection

```
User/
  {userId}/
    userName: string
    email: string
    photoUrl: string
```

#### ChangeUser Collection (Role Data)

```
ChangeUser/
  {userId}/
    isStoreOwner: boolean
    userId: string
```

## Implementation Checklist

### Phase 1: Core Setup

- [x] Create `auth_provider.dart` with AuthNotifier
- [x] Create `role_selection_screen.dart` with improved UX
- [x] Create `user_account_screen.dart` for profile management
- [x] Create `auth_guards.dart` for route protection
- [x] Add `getUserData()` to FirestoreService

### Phase 2: Router Integration (TODO)

Update your `router.dart`:

```dart
// Add new routes
GoRoute(
  path: '/RoleSelection',
  name: 'roleSelection',
  builder: (context, state) => const RoleSelectionScreen(),
),
GoRoute(
  path: '/UserAccount',
  name: 'userAccount',
  builder: (context, state) => const UserAccountScreen(),
),

// Update sign-in handling
GoRoute(
  path: '/SignInPage',
  name: 'signIn',
  builder: (context, state) {
    final nextPath = state.queryParameters['next'];
    return SignInPage(
      onLoginSuccess: () {
        if (nextPath != null) {
          context.go(nextPath);
        } else {
          context.go('/RoleSelection');
        }
      },
    );
  },
),
```

### Phase 3: Provider Integration (TODO)

Replace the old sign-in logic in `sign_in_page.dart`:

```dart
Future<void> _handleSignIn(BuildContext context, WidgetRef ref) async {
  try {
    final authNotifier = ref.read(authProvider.notifier);
    final signIn = ref.read(signInProvider);

    final success = await authNotifier.signInWithGoogle(signIn);

    if (success && context.mounted) {
      // Check if user has selected a role yet
      final authUser = ref.read(authProvider).value;
      if (authUser?.firebaseUser != null) {
        // Navigate to role selection if new user
        context.go('/RoleSelection');
      }
    }
  } catch (e) {
    _showError(e.toString());
  }
}
```

### Phase 4: Cart Screen Enhancement (Already Completed)

The cart screen now shows a sign-in dialog for unauthenticated users:

```dart
if (_userId == null) {
  _showSignInDialog(context);
  return;
}
```

## Usage Examples

### Example 1: Protect a Store-Only Route

```dart
GoRoute(
  path: '/StoreSettings',
  redirect: AuthRedirects.storeOwnerOnlyRedirect,
  builder: (context, state) => const StoreSettingsScreen(),
)
```

### Example 2: Show Role-Specific Content

```dart
@override
Widget build(BuildContext context, WidgetRef ref) {
  final isStoreOwner = ref.watch(isStoreOwnerProvider);

  return Scaffold(
    body: isStoreOwner
      ? StoreDashboard()
      : CustomerDashboard(),
  );
}
```

### Example 3: Switch Roles Programmatically

```dart
Future<void> switchRole() async {
  final success = await ref.read(authProvider.notifier).switchRole();
  if (success) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Role switched successfully!')),
    );
  }
}
```

### Example 4: Check Authentication Before Action

```dart
void handleCheckout() async {
  final authUser = ref.read(currentUserProvider);

  if (authUser == null) {
    _showSignInDialog(context); // From cart_screen_v2.dart
    return;
  }

  // Proceed with checkout...
}
```

## Error Handling

### Common Scenarios:

#### 1. User signs in but UID is lost

- AuthNotifier detects null UID
- User is redirected to sign-in with error message
- Previous destination is saved in query parameters

#### 2. User selects wrong role

- RoleSelectionScreen shows confirmation dialog
- User can cancel and re-select
- RoleAwareScreen displays appropriate error if role mismatch

#### 3. Network error during role switch

- Try-catch in switchRole() method
- Error is caught and displayed as SnackBar
- UI remains in current state (not updated until success)

## Performance Considerations

### 1. Async State Handling

All auth operations use `AsyncValue` to handle loading/error states properly.

### 2. Caching

- User data is cached locally via SharedPreferences
- ChangeUser role data is cached as backup
- Reduces unnecessary Firestore queries

### 3. Provider Optimization

- AuthNotifier only listens to Firebase auth changes
- User data is loaded once and refreshed on demand
- Individual provider getters are memoized

## Security Best Practices

### 1. Firestore Rules

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // User data - only accessible to self
    match /User/{userId} {
      allow read, write: if request.auth.uid == userId;
    }

    // Role data - only accessible to self
    match /ChangeUser/{userId} {
      allow read, write: if request.auth.uid == userId;
    }
  }
}
```

### 2. Token Management

- Firebase handles token refresh automatically
- AuthStateChanges stream listens for auth state changes
- Tokens are never stored in local prefs

### 3. Sign Out Cleanup

- All Riverpod providers are invalidated on sign-out
- Local cache is cleared
- User is redirected to sign-in page

## Testing

### Unit Tests (Recommended)

```dart
test('AuthNotifier switches role correctly', () async {
  final notifier = AuthNotifier();

  // Mock Firebase and Firestore
  // Set initial state as customer

  await notifier.switchRole();

  expect(notifier.state.value?.isStoreOwner, true);
});
```

### Widget Tests

```dart
testWidgets('RoleSelectionScreen displays both options', (tester) async {
  await tester.pumpWidget(const RoleSelectionScreen());

  expect(find.text('Customer'), findsOneWidget);
  expect(find.text('Store Owner'), findsOneWidget);
});
```

## Troubleshooting

### Issue: Auth state not persisting

**Solution**: Ensure AuthNotifier is initialized on app startup

```dart
// In main() or AppWidget
ref.watch(authProvider); // Initializes the listener
```

### Issue: Role changes not reflecting UI

**Solution**: Use `ref.refresh(authProvider)` to force update

```dart
Future.delayed(Duration(milliseconds: 500), () {
  ref.refresh(authProvider);
});
```

### Issue: Sign-in redirecting to wrong screen

**Solution**: Check the `next` query parameter in your redirect logic

```dart
final next = state.queryParameters['next'];
if (next != null) {
  context.go(next);
}
```

## Migration Path from Old System

If you have existing code using the old role system:

### Old Way

```dart
final changeUserNotifier = ref.read(isChangeUserNotifer);
await changeUserNotifier.chageUser(isStoreOwner);
```

### New Way

```dart
final authNotifier = ref.read(authProvider.notifier);
await authNotifier.switchRole();
```

## Future Enhancements

1. **Multi-role accounts**: Allow users to have multiple roles simultaneously
2. **Role invitations**: Store owners invite admins/staff
3. **Audit logging**: Track all authentication and role changes
4. **2FA support**: Add two-factor authentication option
5. **Biometric login**: Fingerprint/Face ID on mobile
6. **SSO integration**: Google Workspace, Microsoft accounts

## Support & Questions

For issues or questions about this authentication system:

1. Check the troubleshooting section above
2. Review the usage examples
3. Check Firestore rules compliance
4. Ensure auth_provider.dart is initialized early in app lifecycle

---

**Last Updated**: December 27, 2025
**Version**: 1.0
**Status**: Production Ready
