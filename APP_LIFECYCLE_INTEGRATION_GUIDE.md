# Complete App Lifecycle Integration Guide

## Step-by-Step Implementation

### Phase 1: Provider Setup

#### Step 1.1: Update AppLifecycleProvider

**File**: `lib/providers/app_lifecycle_provider.dart`

Ensure the provider has these key methods:

```dart
class AppLifecycleNotifier extends StateNotifier<AppLifecycleState> {
  // ... existing code ...

  /// Mark user as having completed form
  void completeUserForm() {
    state = state.copyWith(
      hasFilledUserInfo: true,
      hasCompletedOnboarding: true
    );
  }

  /// Update current screen
  void updateCurrentScreen(String screenName) {
    state = state.copyWith(currentScreen: screenName);
  }

  /// Sign out user
  Future<void> signOut() async {
    await _auth.signOut();
    state = AppLifecycleState(
      isAuthenticated: false,
      hasCompletedOnboarding: false,
      hasFilledUserInfo: false,
    );
  }
}
```

#### Step 1.2: Create/Update UserProvider

**File**: `lib/providers/user_provider.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../Models/user.dart';

class UserNotifier extends StateNotifier<UserModel?> {
  UserNotifier() : super(null);

  void updateUser(Map<String, dynamic> data) {
    if (state != null) {
      state = state!.copyWith(
        name: data['name'] ?? state!.name,
        email: data['email'] ?? state!.email,
        phone: data['phone'] ?? state!.phone,
        bio: data['bio'] ?? state!.bio,
        address: data['address'] ?? state!.address,
      );
    }
  }

  void setUser(UserModel? user) {
    state = user;
  }
}

final userProvider = StateNotifierProvider<UserNotifier, UserModel?>((ref) {
  return UserNotifier();
});
```

### Phase 2: Navigation Setup

#### Step 2.1: Create Route Guard

**File**: `lib/helpers/app_route_guard.dart` (already created above)

This file provides:

- `canNavigateTo()`: Checks if navigation is allowed
- `getInitialRoute()`: Determines initial route based on lifecycle state
- `AppNavigationObserver`: Tracks route changes

#### Step 2.2: Update Router Configuration

**File**: `lib/helpers/router.dart`

Add/update these routes:

```dart
// Sign-in route (always allowed)
GoRoute(
  path: '/SignInPage',
  name: 'SignInPage',
  pageBuilder: (context, state) {
    return CustomTransitionPage(
      child: const SignInPage(),
      transitionsBuilder: _buildOptimizedTransition,
    );
  },
),

// User form route (onboarding - trap users here)
GoRoute(
  path: '/user-form',
  name: 'user-form',
  pageBuilder: (context, state) {
    final isStoreOwner = state.extra as bool? ?? false;
    return CustomTransitionPage(
      child: UserFormPage(isStoreOwner: isStoreOwner),
      transitionsBuilder: _buildOptimizedTransition,
    );
  },
),

// Profile route (home screen)
GoRoute(
  path: '/FreeUser',
  name: 'FreeUser',
  pageBuilder: (context, state) {
    return CustomTransitionPage(
      child: const UserProfile(),
      transitionsBuilder: _buildOptimizedTransition,
    );
  },
),

// Edit profile route
GoRoute(
  path: '/edit-profile',
  name: 'edit-profile',
  pageBuilder: (context, state) {
    return CustomTransitionPage(
      child: const EditProfilePage(),
      transitionsBuilder: _buildOptimizedTransition,
    );
  },
),
```

### Phase 3: UI Component Updates

#### Step 3.1: Update SignInPage

**File**: `lib/Widgets/Froms/sign_in_page.dart`

After successful sign-in:

```dart
// In SignInPage, after user signs in:
Future<void> _handleSignInSuccess(User user) async {
  // Create user document if new user
  await FirestoreService.instance.createUserIfNew(user.uid, {
    'uid': user.uid,
    'email': user.email,
    'createdAt': DateTime.now(),
    'hasCompletedProfile': false, // Important: Mark as incomplete
  });

  // Navigate to form
  if (mounted) {
    context.go('/user-form', extra: false);
  }
}
```

#### Step 3.2: Update UserFormPage

**File**: `lib/ui/pages/User/user_form_page.dart`

Ensure form submission does this:

```dart
Future<void> _submitForm() async {
  if (!_validateForm()) return;

  setState(() => _isLoading = true);

  try {
    final userId = FirebaseAuth.instance.currentUser!.uid;

    // Save to Firestore
    await FirestoreService.instance.updateUserProfile(userId, {
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      'phone': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
      'bio': _bioController.text.trim(),
      'hasCompletedProfile': true, // Mark as complete
      'updatedAt': DateTime.now(),
    });

    // Update local state
    ref.read(userProvider.notifier).updateUser({
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      'phone': _phoneController.text.trim(),
      'address': _addressController.text.trim(),
      'bio': _bioController.text.trim(),
    });

    // Update lifecycle state
    ref.read(appLifecycleProvider.notifier).completeUserForm();

    // Navigate to profile
    if (mounted) {
      context.go('/FreeUser');
    }
  } catch (e) {
    // Handle error
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: $e')),
    );
  } finally {
    if (mounted) setState(() => _isLoading = false);
  }
}

// Prevent back button during onboarding
@override
Widget build(BuildContext context) {
  return WillPopScope(
    onWillPop: () async {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete your profile to continue'),
        ),
      );
      return false;
    },
    child: Scaffold(
      // ... form content ...
    ),
  );
}
```

#### Step 3.3: Update UserProfile (Home Page)

**File**: `lib/ui/pages/User/user_profile.dart`

Add edit button and display user info:

```dart
@override
Widget build(BuildContext context) {
  final user = ref.watch(userProvider);
  final lifecycleState = ref.watch(appLifecycleProvider);

  return Scaffold(
    appBar: AppBar(
      title: const Text('My Profile'),
      actions: [
        IconButton(
          icon: const Icon(Icons.logout),
          onPressed: _handleLogout,
        ),
      ],
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Display user info
          if (user != null)
            Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundImage: user.photoUrl != null
                      ? NetworkImage(user.photoUrl!)
                      : null,
                  child: user.photoUrl == null
                      ? const Icon(Icons.person, size: 50)
                      : null,
                ),
                const SizedBox(height: 16),
                Text(
                  user.name ?? 'Unknown User',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(user.email ?? ''),
                Text(user.phone ?? ''),
              ],
            ),
          const SizedBox(height: 32),

          // Edit button
          ElevatedButton.icon(
            onPressed: () => context.push('/edit-profile'),
            icon: const Icon(Icons.edit),
            label: const Text('Edit Profile'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Other menu items
          ListTile(
            leading: const Icon(Icons.shopping_cart),
            title: const Text('My Orders'),
            onTap: () => context.push('/UserOrders'),
          ),
          ListTile(
            leading: const Icon(Icons.favorite),
            title: const Text('Favorites'),
            onTap: () => context.push('/FavoritePage'),
          ),
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Settings'),
            onTap: () => context.push('/Settings'),
          ),
        ],
      ),
    ),
  );
}

Future<void> _handleLogout() async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Logout'),
      content: const Text('Are you sure you want to logout?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Logout'),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    await ref.read(appLifecycleProvider.notifier).signOut();
    if (mounted) {
      context.go('/SignInPage');
    }
  }
}
```

#### Step 3.4: Ensure EditProfilePage Exists

**File**: `lib/ui/pages/User/edit_profile_page.dart`

This file already exists. Verify it has:

- Pre-filled form fields with current user data
- Save functionality that updates Firestore
- Same validation as sign-up form
- Navigation back to profile after save

### Phase 4: Firestore Service Setup

#### Step 4.1: Add Methods to FirestoreService

**File**: `lib/Data/firestore_service.dart` (or `lib/services/firestore_service.dart`)

Add these methods:

```dart
class FirestoreService {
  static final FirestoreService _instance = FirestoreService._internal();

  factory FirestoreService() {
    return _instance;
  }

  FirestoreService._internal();

  static FirestoreService get instance => _instance;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Create user document if it doesn't exist
  Future<void> createUserIfNew(String uid, Map<String, dynamic> data) async {
    try {
      final docRef = _firestore.collection('users').doc(uid);
      final doc = await docRef.get();

      if (!doc.exists) {
        await docRef.set(data);
      }
    } catch (e) {
      print('Error creating user: $e');
      rethrow;
    }
  }

  /// Update user profile
  Future<void> updateUserProfile(
    String uid,
    Map<String, dynamic> data,
  ) async {
    try {
      await _firestore.collection('users').doc(uid).update(data);
    } catch (e) {
      print('Error updating profile: $e');
      rethrow;
    }
  }

  /// Get user data
  Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      return doc.data();
    } catch (e) {
      print('Error getting user data: $e');
      return null;
    }
  }

  /// Check if user has completed profile
  Future<bool> hasUserFilledInfo(String uid) async {
    try {
      final data = await getUserData(uid);
      return data?['hasCompletedProfile'] == true;
    } catch (e) {
      print('Error checking profile completion: $e');
      return false;
    }
  }
}
```

### Phase 5: Main App Setup

#### Step 5.1: Update main.dart

**File**: `lib/main.dart`

Ensure proper initialization:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize other services
  await FirebaseService.initialize();
  await UserInteractionService.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: clowdRouter,
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
        ),
        darkTheme: ThemeData.dark(useMaterial3: true),
      ),
    );
  }
}
```

### Phase 6: Firestore Rules Setup

#### Step 6.1: Update Security Rules

**File**: `firestore.rules`

```firestore
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Users collection - allow authenticated users to manage their own docs
    match /users/{userId} {
      allow read: if request.auth.uid == userId;
      allow create: if request.auth.uid == userId;
      allow update: if request.auth.uid == userId;
      allow delete: if request.auth.uid == userId;
    }

    // Other collections...
  }
}
```

Deploy with:

```bash
firebase deploy --only firestore:rules
```

## Testing Implementation

### Test Case 1: Fresh User Sign-In

1. Install and run the app
2. You should see SignInPage
3. Sign up with new account
4. Should be redirected to `/user-form`
5. Form fields should be empty
6. Fill all required fields
7. Submit form
8. Data should appear in Firestore
9. Should be redirected to `/FreeUser`

**Verify**:

- Firestore has user document with all fields
- `hasCompletedProfile` is `true`
- Can navigate to other screens

### Test Case 2: Returning User

1. Have a user with `hasCompletedProfile: true`
2. Close and reopen app
3. Should be redirected to `/FreeUser` directly

**Verify**:

- No form is shown
- User data is displayed

### Test Case 3: Incomplete User

1. Manually set `hasCompletedProfile: false` in Firestore
2. Close and reopen app
3. Should be redirected to `/user-form`

**Verify**:

- Cannot navigate away from form
- Back button is disabled
- Manual navigation is blocked

### Test Case 4: Edit Profile

1. On `/FreeUser` page
2. Click "Edit Profile" button
3. Form should pre-fill with current data
4. Make changes and submit
5. Should return to `/FreeUser`

**Verify**:

- Firestore is updated
- User provider reflects changes
- Display shows new values

## Monitoring & Debugging

### Enable Debugging

```dart
// In main.dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enable Firebase logging (development only)
  FirebaseAuth.instance.userChanges().listen((user) {
    debugPrint('Auth state changed: $user');
  });

  // ... rest of initialization
}
```

### Monitor Lifecycle Changes

```dart
// In any widget
@override
Widget build(BuildContext context) {
  final lifecycleState = ref.watch(appLifecycleProvider);

  debugPrint('Lifecycle state: $lifecycleState');
  debugPrint('Is trapped: ${lifecycleState.isTrappedInOnboarding}');

  return Scaffold(
    // ... UI
  );
}
```

### Check Firestore Data

1. Go to Firebase Console
2. Open Firestore Database
3. Navigate to `/users` collection
4. Verify user documents have all fields

## Common Issues & Solutions

### Issue: User stuck on form

**Solution**:

1. Check Firestore: Is `hasCompletedProfile` set to `true`?
2. Check provider: Is `completeUserForm()` being called?
3. Check navigation: Is `context.go('/FreeUser')` executing?
4. Restart app and clear cache

### Issue: Form navigating away too easily

**Solution**:

1. Verify `WillPopScope` is in place
2. Verify route guard is active
3. Verify all navigation uses `context.go()` not `context.push()`

### Issue: Data not saving to Firestore

**Solution**:

1. Check Firestore rules - allow write access
2. Check `updateUserProfile()` method
3. Check internet connectivity
4. Check Firebase console for errors

### Issue: User data not displaying

**Solution**:

1. Verify Firestore has data
2. Verify `userProvider` is being watched in widget
3. Verify data structure matches model
4. Check provider notifier implementation

## Performance Considerations

1. **Lazy Load**: Only fetch user data after authentication
2. **Cache Profiles**: Cache user data locally in provider
3. **Batch Updates**: Update all fields at once, not individually
4. **Optimize Images**: Compress profile images before upload
5. **Monitor Queries**: Use Firestore indexes for frequently queried fields

## Security Checklist

- [ ] Firestore rules restrict to authenticated users
- [ ] Firestore rules restrict to user's own document
- [ ] No sensitive data in Firestore
- [ ] No API keys in client code
- [ ] Firebase is initialized securely
- [ ] Passwords never logged
- [ ] Auth tokens managed by Firebase

## Deployment Checklist

- [ ] All providers implemented
- [ ] All routes defined
- [ ] UI components updated
- [ ] Firestore service methods added
- [ ] Firestore rules deployed
- [ ] Testing complete
- [ ] Error handling in place
- [ ] Logging configured
- [ ] Performance optimized

---

**Version**: 1.0
**Last Updated**: 2024
**Status**: Ready for Implementation
