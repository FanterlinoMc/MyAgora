# User Authentication Flow - Testing Guide

## Pre-Testing Checklist

- [ ] Flutter dependencies updated: `flutter pub get`
- [ ] Firebase project configured in `lib/firebase_options.dart`
- [ ] Firestore collections created: `User`, `ChangeUser`
- [ ] Firebase Storage bucket configured
- [ ] Google Sign-In credentials configured
- [ ] Hot reload/restart available for testing

## Manual Testing Steps

### Test 1: Complete Authentication Flow (Happy Path)

**Scenario:** New user signs up and completes profile

**Steps:**

1. Launch the app: `flutter run`
2. Navigate to sign in page
3. Click "Sign up with Google"
4. Sign in with Google account
5. Choose role: "Customer" or "Store Owner"
   - ✅ Should see success message: "Welcome, Customer!" or "Welcome, Store Owner!"
   - ✅ Should navigate to User Form page
6. Fill form:
   - Full Name: Enter valid name (e.g., "John Doe")
   - Phone: Enter 10+ digit number (e.g., "+1 234-567-8900")
   - Profile Picture: (Optional) Tap camera icon, select image from gallery
7. Click "Save & Continue"
   - ✅ Should show loading state
   - ✅ Should show success message: "Profile saved successfully!"
   - ✅ Should navigate to profile page (/FreeUser)
8. Verify in profile page:
   - ✅ Name should be displayed
   - ✅ Profile picture should be visible (if uploaded)

**Expected Results:**

- Form data saved to Firestore `User` collection
- Role saved to Firestore `ChangeUser` collection
- Profile image uploaded to Firebase Storage
- User navigated to profile page

---

### Test 2: Skip User Form

**Scenario:** User chooses to skip profile setup initially

**Steps:**

1. Complete sign in and role selection (steps 1-5 from Test 1)
2. On User Form page, click "Skip for Now"
   - ✅ Should navigate directly to profile page without saving

**Expected Results:**

- No data saved to Firestore
- User can edit profile later from settings
- Navigation completes successfully

---

### Test 3: Form Validation

**Scenario:** Test form validation errors

**Test 3a - Empty Name Field:**

1. Leave Full Name empty
2. Enter valid phone number
3. Click "Save & Continue"
   - ✅ Should show error: "Please enter your full name"
   - ✅ Form should NOT submit

**Test 3b - Short Name:**

1. Enter "J" (single character)
2. Enter valid phone number
3. Click "Save & Continue"
   - ✅ Should show error: "Name must be at least 2 characters"
   - ✅ Form should NOT submit

**Test 3c - Empty Phone:**

1. Enter valid name
2. Leave phone empty
3. Click "Save & Continue"
   - ✅ Should show error: "Please enter your phone number"
   - ✅ Form should NOT submit

**Test 3d - Invalid Phone:**

1. Enter valid name
2. Enter "123" (too short)
3. Click "Save & Continue"
   - ✅ Should show error: "Please enter a valid phone number"
   - ✅ Form should NOT submit

**Test 3e - Valid Phone Formats:**
These should all be accepted:

- "1234567890" (10 digits)
- "+1-234-567-8900" (with formatting)
- "+20 100 123 4567" (international format)
- "001122334455" (12 digits)

---

### Test 4: Image Upload

**Scenario:** Test profile image upload functionality

**Steps:**

1. On User Form page, tap the camera icon/photo area
   - ✅ Should open image picker (gallery)
2. Select an image
   - ✅ Image should display in the circular avatar
   - ✅ "Add Photo" text should disappear
3. Fill form and save
   - ✅ Image should upload to Firebase Storage at `users/{uid}/profile_picture`
   - ✅ `photoUrl` should be saved in Firestore User document

**Expected Results:**

- Image successfully uploaded to Firebase Storage
- Download URL stored in Firestore
- Image visible in profile page after reload

---

### Test 5: Multiple Users

**Scenario:** Test with different user accounts

**Steps:**

1. Complete Test 1 with User A
2. Sign out from profile settings
3. Sign in with User B (different Google account)
4. Complete User Form with different data
5. Verify each user's data is separate

**Expected Results:**

- Each user has separate Firestore documents
- Each user has separate Firebase Storage images
- No data mixing between users

---

### Test 6: Responsive Design

**Scenario:** Test on different screen sizes

**Test 6a - Mobile (320px width):**

1. Run on mobile device or emulator
   - ✅ Form should be readable
   - ✅ Buttons should be tappable
   - ✅ Image should scale properly

**Test 6b - Tablet (600px width):**

1. Run on tablet or large phone
   - ✅ Form should use full space efficiently
   - ✅ Text should be readable
   - ✅ Layout should adapt

**Test 6c - Web (1200px+ width):**

1. Run `flutter run -d chrome`
   - ✅ Form should be centered and constrained to 500px
   - ✅ Should work smoothly on web

---

### Test 7: Error Recovery

**Scenario:** Test error handling and recovery

**Test 7a - Network Error During Save:**

1. Turn off internet connection
2. Fill form with valid data
3. Click "Save & Continue"
   - ✅ Should show error message with exception details
   - ✅ Should keep form data intact
   - ✅ Turn internet back on
4. Click "Save & Continue" again
   - ✅ Should save successfully

**Test 7b - Image Upload Failure:**

1. Select very large image (>50MB)
2. Fill form and click "Save & Continue"
   - ✅ Should handle gracefully with error message
   - ✅ Should allow retry without form reset

---

### Test 8: Role-Based Form Titles

**Scenario:** Verify form title changes based on role

**Steps:**

1. Complete sign in and select "Customer" role
2. On User Form page, check title
   - ✅ Should show: "Complete Your Profile"
3. Go back and select "Store Owner" role
4. On User Form page, check title
   - ✅ Should show: "Complete Store Information"

---

## Firebase Console Verification

After testing, verify data in Firebase Console:

### Firestore Collections Check:

**User Collection:**

```
Collection: User
Document: {uid}
Fields:
  - userName: string
  - phone: string
  - photoUrl: string (optional)
  - email: string
  - userId: string
  - updatedAt: timestamp
```

**ChangeUser Collection:**

```
Collection: ChangeUser
Document: {uid}
Fields:
  - isStoreOwner: boolean
  - userId: string
```

### Firebase Storage Check:

```
Bucket: project-id.appspot.com
Path: users/{uid}/profile_picture
- Should contain uploaded profile images
- Should have correct CORS settings
- Should be readable with getDownloadURL()
```

---

## Debugging Tips

### Enable Logs:

```dart
// In main.dart, enable debug logging
debugPrint('Starting Firebase initialization...');
```

### Check Firestore Rules:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /User/{userId} {
      allow read, write: if request.auth.uid == userId;
    }
    match /ChangeUser/{userId} {
      allow read, write: if request.auth.uid == userId;
    }
  }
}
```

### Common Issues:

**Issue:** Form not submitting

- ✅ Check validation errors in UI
- ✅ Check console logs for validation details

**Issue:** Image not uploading

- ✅ Check Firebase Storage rules
- ✅ Check image file size
- ✅ Check Firebase Storage bucket exists

**Issue:** Data not saved to Firestore

- ✅ Check Firestore rules allow write
- ✅ Check Firebase is initialized
- ✅ Check user is authenticated
- ✅ Check collection name matches (case-sensitive)

**Issue:** Profile not loading

- ✅ Check getUserInfo stream provider
- ✅ Verify data was saved to Firestore
- ✅ Check Firestore read rules

---

## Performance Testing

### Load Testing:

1. Fill form 10 times with different users
2. Monitor:
   - Form response time
   - Image upload speed
   - Firestore write latency
   - Navigation smoothness

### Memory Testing:

1. Monitor memory usage during image selection
2. Monitor memory after navigating between screens
3. Check for memory leaks with repeated sign in/out

---

## Automated Testing (Optional)

### Widget Tests:

```dart
// test/user_form_page_test.dart
testWidgets('UserFormPage validates name field', (WidgetTester tester) async {
  await tester.pumpWidget(/* your app */);

  // Find form field
  final nameField = find.byType(TextFormField).first;

  // Enter invalid data
  await tester.enterText(nameField, 'J');

  // Submit form
  await tester.tap(find.byText('Save & Continue'));
  await tester.pump();

  // Verify error shown
  expect(find.text('Name must be at least 2 characters'), findsOneWidget);
});
```

### Integration Tests:

```dart
// integration_test/auth_flow_test.dart
testWidgets('Complete auth flow', (WidgetTester tester) async {
  // Full end-to-end test of authentication flow
});
```

---

## Success Criteria

✅ User can sign in with Google
✅ User can select role
✅ User is navigated to form
✅ Form validates inputs correctly
✅ Form saves to Firestore successfully
✅ Images upload to Storage
✅ User navigates to profile page
✅ Profile page displays saved data
✅ Works on mobile, tablet, and web
✅ Error handling and recovery works
✅ All responsive design requirements met

---

## Sign-Off

Once all tests pass, mark the feature as complete:

- Date Tested: **\*\***\_\_\_**\*\***
- Tested By: **\*\***\_\_\_**\*\***
- Devices: ☐ Android ☐ iOS ☐ Web ☐ Windows
- Notes: **********\*\*\*\***********\_**********\*\*\*\***********

**Status: ✅ READY FOR PRODUCTION**
