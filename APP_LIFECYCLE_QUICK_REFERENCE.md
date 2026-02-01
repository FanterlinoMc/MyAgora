# App Lifecycle - Quick Reference & Code Snippets

## Quick Navigation Map

```
START
  ↓
[App Launches]
  ↓
[Check Firebase Auth Status]
  ├─ NOT authenticated → SignInPage
  └─ Authenticated → Check Firestore
         ↓
      [Check hasCompletedProfile]
         ├─ FALSE → UserFormPage (TRAPPED - can't leave)
         └─ TRUE → UserProfile (Full App Access)
              ↓
          [From Profile]
          ├─ Edit Button → EditProfilePage
          ├─ Other Features → Any Route
          └─ Logout → Back to SignInPage
```

## Essential Code Snippets

### 1. Check Lifecycle State

```dart
// In any widget
final lifecycleState = ref.watch(appLifecycleProvider);

if (lifecycleState.isAuthenticated) {
  // User is logged in
}

if (lifecycleState.isTrappedInOnboarding) {
  // User must complete form first
}

if (lifecycleState.shouldShowUserForm) {
  // User needs to fill information
}
```

### 2. Navigate Based on Lifecycle

```dart
// Check before navigating
void navigateToFeature() {
  final lifecycleState = ref.watch(appLifecycleProvider);

  if (lifecycleState.isTrappedInOnboarding) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please complete your profile first'),
      ),
    );
    context.go('/user-form');
    return;
  }

  // Safe to navigate
  context.go('/feature');
}
```

### 3. Complete Onboarding

```dart
// In UserFormPage, after saving to Firestore
await FirestoreService.instance.updateUserProfile(userId, {
  'name': nameController.text,
  'email': emailController.text,
  'phone': phoneController.text,
  'address': addressController.text,
  'bio': bioController.text,
  'hasCompletedProfile': true, // CRITICAL
  'updatedAt': DateTime.now(),
});

// Update provider
ref.read(appLifecycleProvider.notifier).completeUserForm();

// Navigate to profile
context.go('/FreeUser');
```

### 4. Update User Profile

```dart
// In EditProfilePage
Future<void> saveProfile() async {
  final userId = ref.read(userProvider)?.uid ?? '';

  await FirestoreService.instance.updateUserProfile(userId, {
    'name': nameController.text,
    'email': emailController.text,
    'phone': phoneController.text,
    'address': addressController.text,
    'bio': bioController.text,
    'updatedAt': DateTime.now(),
  });

  // Update local provider
  ref.read(userProvider.notifier).updateUser({
    'name': nameController.text,
    'email': emailController.text,
    'phone': phoneController.text,
    'address': addressController.text,
    'bio': bioController.text,
  });

  // Navigate back
  context.pop();
}
```

### 5. Prevent Back Navigation

```dart
@override
Widget build(BuildContext context) {
  return WillPopScope(
    onWillPop: () async {
      // Check if user is trapped
      final lifecycleState = ref.watch(appLifecycleProvider);
      if (lifecycleState.isTrappedInOnboarding) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please complete your profile to continue'),
            backgroundColor: Colors.orange,
          ),
        );
        return false; // Prevent back
      }
      return true; // Allow back
    },
    child: Scaffold(
      // ... content
    ),
  );
}
```

### 6. Sign Out User

```dart
Future<void> logout() async {
  await ref.read(appLifecycleProvider.notifier).signOut();
  context.go('/SignInPage');
}
```

### 7. Display User Data

```dart
@override
Widget build(BuildContext context) {
  final user = ref.watch(userProvider);

  if (user == null) {
    return const Center(child: CircularProgressIndicator());
  }

  return Column(
    children: [
      Text('Name: ${user.name}'),
      Text('Email: ${user.email}'),
      Text('Phone: ${user.phone}'),
      Text('Address: ${user.address}'),
      Text('Bio: ${user.bio}'),
    ],
  );
}
```

### 8. Validate Form

```dart
bool validateForm() {
  // Check name
  if (nameController.text.trim().isEmpty) {
    showError('Please enter your name');
    return false;
  }

  // Check email
  if (emailController.text.trim().isEmpty) {
    showError('Please enter your email');
    return false;
  }

  if (!isValidEmail(emailController.text.trim())) {
    showError('Please enter a valid email');
    return false;
  }

  // Check phone
  if (phoneController.text.trim().isEmpty) {
    showError('Please enter your phone number');
    return false;
  }

  return true;
}

bool isValidEmail(String email) {
  final regex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  return regex.hasMatch(email);
}
```

## State Management Cheat Sheet

### AppLifecycleProvider States

| State                                       | Meaning            | Action            |
| ------------------------------------------- | ------------------ | ----------------- |
| `!isAuthenticated`                          | User not logged in | Show SignInPage   |
| `isAuthenticated && isTrappedInOnboarding`  | Needs to fill form | Show UserFormPage |
| `isAuthenticated && !isTrappedInOnboarding` | Form complete      | Show UserProfile  |

### Provider Methods

```dart
// Complete form and unlock app
ref.read(appLifecycleProvider.notifier).completeUserForm();

// Update current screen (for analytics)
ref.read(appLifecycleProvider.notifier).updateCurrentScreen('/FreeUser');

// Sign out user
await ref.read(appLifecycleProvider.notifier).signOut();
```

## Firestore Data Structure

### User Document

```json
{
  "uid": "user-id-123",
  "email": "user@example.com",
  "name": "John Doe",
  "phone": "+1234567890",
  "address": "123 Main St, City",
  "bio": "User biography",
  "photoUrl": "https://...",
  "hasCompletedProfile": true,
  "createdAt": "2024-01-01T00:00:00Z",
  "updatedAt": "2024-01-02T00:00:00Z"
}
```

## Route Quick Reference

| Route           | Purpose      | Accessible                  |
| --------------- | ------------ | --------------------------- |
| `/SignInPage`   | Sign in/up   | Always                      |
| `/user-form`    | Fill profile | Only if trapped             |
| `/FreeUser`     | Home/Profile | If authenticated & complete |
| `/edit-profile` | Edit profile | If authenticated & complete |

## Error Handling Examples

### Handle Sign-In Error

```dart
try {
  final userCredential = await FirebaseAuth.instance
      .signInWithEmailAndPassword(email: email, password: password);

  if (userCredential.user != null) {
    context.go('/user-form');
  }
} on FirebaseAuthException catch (e) {
  if (e.code == 'user-not-found') {
    showError('No account found');
  } else if (e.code == 'wrong-password') {
    showError('Wrong password');
  } else {
    showError('Sign in failed: ${e.message}');
  }
}
```

### Handle Profile Save Error

```dart
try {
  await FirestoreService.instance.updateUserProfile(userId, data);
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Profile saved'), backgroundColor: Colors.green),
  );
} catch (e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
  );
}
```

## Testing Utilities

### Test Fresh User Sign-In

```dart
// 1. Create new Firebase user
await FirebaseAuth.instance.createUserWithEmailAndPassword(
  email: 'test@example.com',
  password: 'password123',
);

// 2. Should be redirected to /user-form
// 3. Verify Firestore has user with hasCompletedProfile: false

// 4. Fill and submit form
// 5. Verify Firestore now has hasCompletedProfile: true
```

### Test Returning User

```dart
// 1. Create user with hasCompletedProfile: true
// 2. Sign in again
// 3. Should be redirected to /FreeUser, NOT /user-form
```

### Test Edit Profile

```dart
// 1. On /FreeUser
// 2. Click Edit Profile
// 3. Form should pre-fill with current data
// 4. Change a field
// 5. Submit
// 6. Verify Firestore updated
// 7. Verify user provider updated
```

## Debugging Tips

### Check Current Lifecycle State

```dart
// Add to any widget
final lifecycleState = ref.watch(appLifecycleProvider);
debugPrint('Current state: $lifecycleState');
debugPrint('Is trapped: ${lifecycleState.isTrappedInOnboarding}');
debugPrint('Current screen: ${lifecycleState.currentScreen}');
```

### Monitor Firestore Writes

```dart
// In Flutter DevTools, check Network tab for Firestore operations
// Or add logging to FirestoreService:
print('Writing to users/$uid');
await _firestore.collection('users').doc(uid).update(data);
print('Write successful');
```

### Check Provider State

```dart
// In Flutter DevTools
// 1. Open Riverpod devtools
// 2. Select appLifecycleProvider
// 3. View current state
// 4. Watch for state changes
```

## Performance Checklist

- [ ] User data only fetched after authentication
- [ ] Firestore queries use proper indexing
- [ ] Images compressed before upload
- [ ] Form validation is client-side (fast)
- [ ] Providers use caching
- [ ] No unnecessary rebuilds
- [ ] Navigation uses `.go()` not `.push()`

## Security Checklist

- [ ] Firestore rules restrict to authenticated users
- [ ] Firestore rules restrict to user's own document
- [ ] No passwords logged
- [ ] No sensitive data in logs
- [ ] All connections use HTTPS
- [ ] Firebase handles token refresh
- [ ] User input is sanitized

## Common Patterns

### Pattern 1: Require Authentication

```dart
final lifecycleState = ref.watch(appLifecycleProvider);
if (!lifecycleState.isAuthenticated) {
  context.go('/SignInPage');
  return;
}
// Safe to use user data
```

### Pattern 2: Require Profile Complete

```dart
final lifecycleState = ref.watch(appLifecycleProvider);
if (lifecycleState.isTrappedInOnboarding) {
  context.go('/user-form');
  return;
}
// Profile is complete
```

### Pattern 3: Get Current User Data

```dart
final user = ref.watch(userProvider);
if (user == null) {
  // Load user data
  ref.read(userProvider.notifier).setUser(loadedUser);
}
```

### Pattern 4: Update User After Changes

```dart
// After editing profile
ref.read(userProvider.notifier).updateUser({
  'name': newName,
  'email': newEmail,
});
```

## Troubleshooting Quick Reference

| Problem                       | Check                                               |
| ----------------------------- | --------------------------------------------------- |
| User stuck on form            | Firestore: `hasCompletedProfile: true`?             |
| Can't navigate away from form | `WillPopScope` active? Route guard working?         |
| Form not saving               | Firestore rules allow write? Service method called? |
| User data not displaying      | Provider watched? Data in Firestore? Model matches? |
| Redirected to wrong page      | Lifecycle state correct? Routes defined?            |
| Sign out not working          | `signOut()` called? Firebase auth cleared?          |

## File Location Quick Links

```
lib/
├── providers/
│   └── app_lifecycle_provider.dart        # Lifecycle state
│   └── user_provider.dart                 # User data state
│
├── helpers/
│   ├── app_route_guard.dart               # Navigation guards
│   └── router.dart                        # All routes defined
│
├── services/
│   └── firestore_service.dart             # Firestore methods
│
├── Widgets/Forms/
│   └── sign_in_page.dart                  # Sign in UI
│
├── ui/pages/User/
│   ├── user_form_page.dart                # Onboarding form
│   ├── user_profile.dart                  # Profile/Home
│   └── edit_profile_page.dart             # Edit profile
│
└── main.dart                              # App entry point
```

## Next Steps

1. **Verify** all files exist and imports are correct
2. **Update** FirestoreService with required methods
3. **Test** complete flow from sign-in to profile
4. **Monitor** Firestore for data persistence
5. **Debug** any issues using provided tools
6. **Deploy** after thorough testing
7. **Monitor** production for edge cases

---

**Quick Ref Version**: 1.0
**Last Updated**: 2024
**For Questions**: See APP_LIFECYCLE_COMPLETE.md or APP_LIFECYCLE_INTEGRATION_GUIDE.md
