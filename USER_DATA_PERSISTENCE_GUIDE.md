# User Data Persistence & Profile Display Guide

## Overview

This guide documents how user profile data (picture, name, and phone) is saved to Firestore and displayed on the user's profile page.

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     USER FORM PAGE                              │
│              (lib/ui/pages/User/user_form_page.dart)            │
│                                                                  │
│  Collects:                                                      │
│  • Name (via TextFormField)                                    │
│  • Phone (via TextFormField)                                   │
│  • Profile Picture (via ImagePicker)                           │
└──────────────────────────┬──────────────────────────────────────┘
                           │
                           │ Calls: _saveUserData()
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                   FIRESTORE SERVICE                             │
│            (lib/Data/firestore_service.dart)                    │
│                                                                  │
│  Method: updateUserProfile(userId, name, phone, profileImage)  │
│                                                                  │
│  Step 1: Saves name & phone immediately                        │
│  └─ Collection: 'User'                                         │
│  └─ Document: {userId}                                         │
│  └─ Fields: userName, phone, updatedAt                         │
│  └─ Uses: SetOptions(merge: true) - preserves other fields     │
│                                                                  │
│  Step 2: Updates Firebase Auth displayName (async)             │
│                                                                  │
│  Step 3: Uploads image to Firebase Storage (async)             │
│  └─ Path: users/{userId}/profile_picture                       │
│  └─ Updates photoUrl field after upload completes              │
└──────────────────────────┬──────────────────────────────────────┘
                           │
           ┌───────────────┼───────────────┐
           │               │               │
     Firestore DB    Firebase Auth   Firebase Storage
     (name, phone)   (displayName)    (profile image)
           │               │               │
           └───────────────┼───────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                  USER PROFILE PAGE                              │
│             (lib/ui/pages/User/user_profile.dart)               │
│                                                                  │
│  Retrieves data via Riverpod provider: getUserInfo             │
│  Displays:                                                      │
│  • Profile Picture (from photoUrl - cached with ExtendedImage) │
│  • User Name (from userName)                                   │
│  • Email (from email)                                          │
│  • Phone Number (from phone) ✨ NEW                            │
└─────────────────────────────────────────────────────────────────┘
```

## Data Flow Details

### 1. Form Collection (user_form_page.dart)

**Key Code:**

```dart
Future<void> _saveUserData() async {
  final userId = _firestoreService.uid;

  unawaited(_firestoreService.updateUserProfile(
    userId: userId,
    name: _nameController.text.trim(),
    phone: _phoneController.text.trim(),
    profileImage: kIsWeb ? null : _profileImage,
  ));

  // Navigate immediately (non-blocking)
  context.go('/FreeUser');
}
```

**Image Handling:**

- Images selected from gallery with compression (60% quality, max 800x800px)
- On mobile: Passed as `File` object
- On web: Passed as `null` (web image upload requires different handling)

### 2. Data Persistence (firestore_service.dart)

**Firestore Storage:**

```
Collection: User
Document: {userId}
Fields:
  - userName: String (from form name field)
  - phone: String (from form phone field)
  - photoUrl: String (URL after image upload, populated async)
  - updatedAt: Timestamp (server-side timestamp)
  - [other fields preserved with merge: true]
```

**Image Upload Pipeline:**

```
1. Receives File object (or null on web)
2. Uploads to Firebase Storage: users/{userId}/profile_picture
3. Gets download URL
4. Updates Firestore photoUrl field with download URL
5. All async (non-blocking) - happens in background
```

**Important:** Uses `SetOptions(merge: true)` to preserve existing Firestore fields while updating profile data.

### 3. Data Display (user_profile.dart)

**Retrieval Method:**

```dart
final data = value.data() as Map<String, dynamic>? ?? {};
final photoUrl = data['photoUrl'] as String? ?? '';
final userName = data['userName'] as String? ?? 'User';
final email = data['email'] as String? ?? 'Not provided';
final phone = data['phone'] as String? ?? '';
```

**Display Components:**

#### Profile Picture

```dart
ExtendedImage.network(
  photoUrl,
  fit: BoxFit.cover,
  cache: true,  // Enables caching
  loadStateChanged: (state) {
    // Shows loading indicator while downloading
  },
)
// Falls back to Icons.person if photoUrl is empty
```

#### Name

```dart
Text(userName)  // Displayed as heading
```

#### Email

```dart
Container(
  decoration: BoxDecoration(
    color: theme.colorScheme.surfaceVariant,
    borderRadius: BorderRadius.circular(20),
  ),
  child: Text(email),
)
```

#### Phone Number ✨ (NEW)

```dart
if (phone.isNotEmpty) ...[
  Container(
    decoration: BoxDecoration(
      color: theme.colorScheme.primaryContainer.withOpacity(0.3),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        Icon(Icons.phone),
        Text(phone),
      ],
    ),
  ),
]
```

## Complete Data Journey Example

```
USER ACTION:
1. Opens user_form_page.dart
2. Enters name: "Ahmed Ali"
3. Enters phone: "+1-555-0100"
4. Selects profile picture
5. Clicks "Save Profile"

↓

FORM VALIDATION:
- Validates name is not empty
- Validates phone is not empty
- Shows loading indicator

↓

FIRESTORE SERVICE CALL:
updateUserProfile(
  userId: "user123",
  name: "Ahmed Ali",
  phone: "+1-555-0100",
  profileImage: File(...),
)

↓

IMMEDIATE FIRESTORE UPDATE:
Firestore > User > user123
{
  userName: "Ahmed Ali",
  phone: "+1-555-0100",
  updatedAt: <server-timestamp>,
  // Other fields preserved
}

↓

ASYNC BACKGROUND TASKS (Non-blocking):
1. Update Firebase Auth displayName
2. Upload image to Firebase Storage
3. Get download URL
4. Update photoUrl in Firestore

↓

USER NAVIGATION:
Page automatically navigates to /FreeUser
Success message shown

↓

DATA DISPLAY:
Profile page (user_profile.dart) shows:
✓ Profile picture (from photoUrl)
✓ "Ahmed Ali" (from userName)
✓ Email badge
✓ "+1-555-0100" (from phone) ← NEW

↓

AUTOMATIC REFRESH:
Riverpod provider watches Firestore changes
Profile updates automatically when data changes
```

## Implementation Checklist

### ✅ Completed Components

- [x] Form collects name, phone, and image
- [x] Form validates required fields
- [x] Form submits to Firestore service
- [x] Firestore service saves name and phone immediately
- [x] Firestore service uploads image asynchronously
- [x] Firestore service updates download URL after upload
- [x] Profile page retrieves data from Firestore
- [x] Profile page displays name
- [x] Profile page displays email
- [x] Profile page displays cached profile picture
- [x] Profile page displays phone number (NEW)
- [x] Phone number only shows if not empty
- [x] Responsive design for all screen sizes
- [x] Error handling with try-catch blocks
- [x] Logging with AppLogger for debugging

### Configuration Files

**pubspec.yaml Dependencies:**

```yaml
extended_image: ^latest # For cached network images
firebase_storage: ^latest
cloud_firestore: ^latest
firebase_auth: ^latest
image_picker: ^latest
flutter_riverpod: ^latest
```

## Testing the Flow

### Test Case 1: Desktop/Web Upload

```
1. Open app on web browser
2. Navigate to user form
3. Enter name: "Test User"
4. Enter phone: "123-456-7890"
5. Image selection may not work on web (by design)
6. Click save
7. Verify Firestore has: userName, phone
8. Navigate to profile page
9. Verify name and phone display correctly
```

### Test Case 2: Mobile Full Upload

```
1. Open app on mobile device
2. Navigate to user form
3. Enter name: "Mobile User"
4. Enter phone: "555-123-4567"
5. Select image from gallery
6. Click save
7. Verify Firestore has: userName, phone, updatedAt
8. Wait 2-3 seconds for image upload to complete
9. Verify Firestore has: photoUrl (with image URL)
10. Navigate to profile page
11. Verify all data displays correctly:
    - Profile picture visible
    - Name displayed
    - Phone displayed with phone icon
    - Email displayed
```

### Test Case 3: Data Validation

```
1. Try to save form with empty name
2. Verify validation error message
3. Try to save with empty phone
4. Verify validation error message
5. Enter both fields and save
6. Verify profile displays on next page
```

## Firestore Database Schema

```
Collection: User
└─ Document: {userId}
   ├─ userName: String
   ├─ phone: String
   ├─ email: String
   ├─ photoUrl: String (populated async)
   ├─ updatedAt: Timestamp (server-generated)
   └─ [other user fields]
```

## File Locations Reference

| Component              | File Path                               |
| ---------------------- | --------------------------------------- |
| User Form              | `lib/ui/pages/User/user_form_page.dart` |
| Profile Display        | `lib/ui/pages/User/user_profile.dart`   |
| Firestore Service      | `lib/Data/firestore_service.dart`       |
| Form Method            | `firestore_service.dart` line 1139      |
| Profile Display Method | `user_profile.dart` line 125            |

## Troubleshooting

### Issue: Profile shows but phone doesn't display

**Solution:** Phone field only displays if `phone.isNotEmpty`. Verify phone value was saved to Firestore.

### Issue: Profile picture doesn't appear

**Solution:**

- Check that image uploaded to Firebase Storage successfully
- Verify `photoUrl` field exists in Firestore document
- Check network permissions for image loading
- Clear app cache and reload

### Issue: Form submission seems to hang

**Solution:** This is normal! Form saves asynchronously. Navigation happens immediately while image uploads in background. Check Firestore to confirm data was saved.

### Issue: Web platform image not uploading

**Solution:** This is by design. The code passes `null` for `profileImage` on web platform. To enable web image upload, see "Web Image Upload" section below.

## Web Image Upload (Optional Enhancement)

To enable image upload on web, you would need to:

1. Install `file_picker` package (supports web)
2. Update `user_form_page.dart` to use file_picker on web
3. Update `firestore_service.dart` to handle `Uint8List` from web file picker
4. Update Firebase Storage rules to allow web uploads

```dart
// Example enhancement (not yet implemented)
if (kIsWeb) {
  // Use file_picker instead of image_picker
  final bytes = await _filePicker.pickImage();
  // Upload as Uint8List
  await ref.putData(bytes);
} else {
  // Existing File-based upload
}
```

## AppGate Integration (Cost-Optimized Routing)

Add the provided `AppGate` widget (`lib/helpers/app_gate.dart`) at your app root
to enforce the "one Firestore read per session" rule. Example usage in
`main.dart` (wrap your MaterialApp / Router):

```dart
// In main.dart
runApp(ProviderScope(
  child: MaterialApp(
    home: const AppGate(),
  ),
));
```

Behavior summary:

- Not authenticated -> `SignInPage`
- Authenticated + no user doc -> `OnboardingRoleSelectionScreen`
- User doc exists + `profileCompleted == false` -> `OnboardingProfileSetupScreen`
- Profile complete -> main app (`MyTab` on web, fallback screen on mobile)

The `AppGate` uses `authStateProvider` and `userDocOnceProvider(uid)` so the
application performs at most one Firestore `get()` per signed-in session. To
refresh the cached user document after a profile update, call:

```dart
ref.invalidate(userDocOnceProvider(uid));
```

Only invalidate when you intentionally change the user document (profile edit,
role change) to avoid extra reads.

## Provider Usage Examples

- Get the current auth user (no Firestore cost):

```dart
final auth = ref.watch(authStateProvider);
auth.when(data: (u) => print(u?.uid), loading: () {}, error: (_) {});
```

- Read the cached user document once (no snapshot):

```dart
final userDoc = await ref.read(userDocOnceProvider(uid).future);
if (userDoc != null) {
  final data = userDoc.data();
}
```

- Use a live stream only when explicitly needed (autoDispose):

```dart
final live = ref.watch(userDocStreamProvider(uid));
```

## Testing the Providers & AppGate

1. Start app with an unauthenticated session — you should see `SignInPage`.
2. Sign in with Google — the app should call Firestore `.get()` once for the user
   document and route to role selection or onboarding depending on presence
   of the user doc.
3. Complete onboarding and save the profile. After saving, call
   `ref.invalidate(userDocOnceProvider(uid))` to refresh the cached doc only
   when needed.
4. Verify that during a normal app session (navigate around) no additional
   Firestore reads for the user doc occur.

## Performance Considerations

1. **Image Compression:** Applied at selection time (60% quality, 800x800px) for faster uploads
2. **Async Upload:** Image upload is non-blocking - doesn't delay user navigation
3. **Caching:** ExtendedImage caches profile pictures locally
4. **Merge Updates:** Uses Firestore merge to avoid overwriting other user fields
5. **Server Timestamps:** Uses `FieldValue.serverTimestamp()` for accurate time tracking

## Security Notes

- User data is saved only for authenticated users (checked via `uid`)
- Firebase Firestore rules should restrict user access to their own document
- Firebase Storage rules should restrict image uploads to authenticated users
- Image URLs are public download URLs (appropriate for profile pictures)

## Recent Updates

✨ **New Feature Added:**

- Phone number now displays on user profile page with phone icon
- Only displays if phone number is not empty
- Styled with primary container color
- Responsive for all screen sizes

---

**Document Version:** 1.0
**Last Updated:** 2024
**Status:** Production Ready ✅
