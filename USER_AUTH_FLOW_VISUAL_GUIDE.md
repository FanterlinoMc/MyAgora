# User Authentication Flow - Visual Guide

## Complete Flow Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                    AUTHENTICATION FLOW                          │
└─────────────────────────────────────────────────────────────────┘

1. SIGN IN PAGE (user_from.dart / sign_in_page.dart)
   ┌──────────────────────────┐
   │  Google Sign-In Button   │
   │  Privacy Policy Link     │
   └───────────┬──────────────┘
               │
               ├─ On Success: Firebase Auth creates user
               │
               └──▶ 2. ROLE SELECTION SCREEN

2. ROLE SELECTION SCREEN (role_selection_screen.dart)
   ┌────────────────────────────────┐
   │  Choose Your Role               │
   │  ┌──────────────────────────┐  │
   │  │  Customer                │  │
   │  │  - Browse products       │  │
   │  │  - Place orders          │  │
   │  │  - Leave reviews         │  │
   │  └──────────────────────────┘  │
   │  ┌──────────────────────────┐  │
   │  │  Store Owner             │  │
   │  │  - Manage store          │  │
   │  │  - Add products          │  │
   │  │  - Receive orders        │  │
   │  │  - View analytics        │  │
   │  └──────────────────────────┘  │
   └───────────┬────────────────────┘
               │
               ├─ On Role Selection:
               │  1. Save role to Firestore (ChangeUser collection)
               │  2. Cache user type (SharedPreferences)
               │  3. Show success message
               │
               └──▶ 3. USER FORM PAGE

3. USER FORM PAGE (user_form_page.dart) ⭐ NEW
   ┌────────────────────────────────┐
   │  Complete Your Profile          │
   │  (or: Complete Store Information) │
   │  ┌──────────────────────────┐  │
   │  │  [📷] Add Photo         │  │
   │  └──────────────────────────┘  │
   │  ┌──────────────────────────┐  │
   │  │  Full Name: [________]   │  │
   │  │  Phone: [______________] │  │
   │  └──────────────────────────┘  │
   │  ┌──────────────────────────┐  │
   │  │  [Save & Continue]       │  │
   │  │  [Skip for Now]          │  │
   │  └──────────────────────────┘  │
   └───────────┬────────────────────┘
               │
               ├─ On Save:
               │  1. Validate form inputs
               │  2. Upload profile image to Firebase Storage (optional)
               │  3. Save user data to Firestore (User collection)
               │  4. Show success message
               │
               ├─ On Skip:
               │  1. Navigate to profile without saving
               │  2. User can fill later from settings
               │
               └──▶ 4. USER PROFILE PAGE

4. USER PROFILE PAGE (user_profile.dart)
   ┌────────────────────────────────┐
   │  User Profile                   │
   │  ┌──────────────────────────┐  │
   │  │  [Profile Picture]       │  │
   │  │  Name: John Doe          │  │
   │  │  Email: john@example.com │  │
   │  └──────────────────────────┘  │
   │  [Cart] [Favorites] [Orders]    │
   │  [Settings] [Sign Out]          │
   └────────────────────────────────┘

   ✅ User has completed authentication
      and basic profile setup
```

## Data Flow

```
┌─────────────────┐
│  Google Auth    │
└────────┬────────┘
         │
         ├─► Firebase Auth (firebaseUser)
         │   - UID
         │   - Email
         │   - Display Name
         │   - Photo URL
         │
         └─► Firestore Collections
             │
             ├─► ChangeUser (Role Selection)
             │   {
             │     'userId': uid,
             │     'isStoreOwner': boolean
             │   }
             │
             ├─► User (User Profile)
             │   {
             │     'userId': uid,
             │     'userName': string,
             │     'phone': string,
             │     'photoUrl': string (optional),
             │     'email': string,
             │     'updatedAt': timestamp
             │   }
             │
             └─► Firebase Storage
                 users/{uid}/profile_picture (optional)
```

## State Management

```
Riverpod Providers:
├─ authProvider (Auth State)
│  └─ Tracks: firebaseUser, isStoreOwner, isAuthenticated, userData
│
├─ isChangeUserNotifer (Role Change Provider)
│  └─ Manages: Role selection and persistence
│
└─ getUserInfo (Profile Data Provider)
   └─ Watches: User collection from Firestore
```

## Component Hierarchy

```
MyApp
├─ Material App Router
│  └─ GoRouter
│     ├─ / (Home/Splash)
│     ├─ /SignInPage
│     ├─ /onboarding/role-selection (RoleSelectionScreen)
│     ├─ /user-form (UserFormPage) ⭐ NEW
│     └─ /FreeUser (UserProfile)
│
└─ Providers (via ProviderScope)
   ├─ authProvider
   ├─ isChangeUserNotifer
   └─ getUserInfo
```

## Form Validation

```
UserFormPage Validation:

Full Name Field:
  ✓ Required (not empty)
  ✓ Minimum 2 characters
  ✗ Shows error if empty
  ✗ Shows error if < 2 characters

Phone Number Field:
  ✓ Required (not empty)
  ✓ At least 10 digits
  ✗ Shows error if empty
  ✗ Shows error if < 10 digits

Profile Image:
  ✓ Optional
  ✓ Image picked from gallery
  ✓ Uploaded to Firebase Storage if selected
```

## Error Handling

```
UserFormPage Error Scenarios:

1. User Not Authenticated
   → Show: "User not authenticated"
   → Action: Navigate to sign in

2. Image Upload Failure
   → Show: "Error picking image: [error]"
   → Action: User can retry

3. Firestore Save Failure
   → Show: "Error saving profile: [error]"
   → Action: User can retry

4. Form Validation Failure
   → Show: Field-specific error messages
   → Action: Highlight invalid fields
```

## Routes

```
Navigation Routes:

/SignInPage
  └─ onPressed: authNotifier.signInWithGoogle()

/onboarding/role-selection
  └─ onTap: _selectRole(isStoreOwner)

/user-form (extra: isStoreOwner boolean)
  └─ onPressed: _saveUserData()

/FreeUser (Profile Page)
  └─ Final destination after setup complete
```

## Key Files

```
lib/
├─ ui/pages/
│  ├─ User/
│  │  ├─ user_form_page.dart ⭐ NEW
│  │  └─ user_profile.dart
│  └─ role_selection_screen.dart (MODIFIED)
│
├─ Widgets/Froms/
│  └─ user_from.dart (UserLogIn)
│
├─ Data/
│  └─ firestore_service.dart (MODIFIED - Fixed collections)
│
├─ helpers/
│  └─ router.dart (MODIFIED - Added /user-form route)
│
└─ providers/
   └─ auth_provider.dart
```

## Performance Considerations

✅ Optimized transitions for mobile
✅ Image compression (imageQuality: 80)
✅ Async/await for non-blocking operations
✅ Loading states during API calls
✅ Form validation before submission
✅ Error recovery and retry mechanisms
