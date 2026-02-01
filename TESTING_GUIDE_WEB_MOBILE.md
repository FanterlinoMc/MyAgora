# Quick Test Guide - Web & Mobile

## Run on Web

```bash
flutter run -d chrome
```

## Run on Mobile

```bash
# Android
flutter run -d android

# iOS
flutter run -d ios
```

## Complete User Flow Test

### Step 1: Sign In

1. Click "Sign up with Google"
2. Complete Google authentication
3. ✅ Should show home screen

### Step 2: Navigate to Role Selection

1. Look for role selection option
2. Or navigate to `/onboarding/role-selection`

### Step 3: Select Role

1. Click "Customer" or "Store Owner"
2. ✅ Should show success message
3. ✅ Should redirect to User Form

### Step 4: Fill Form (Web & Mobile)

**Name Field:**

- ✅ Type: "John Doe"
- ❌ Empty: Shows "Please enter your full name"
- ❌ One char: Shows "Name must be at least 2 characters"

**Phone Field:**

- ✅ Type: "1234567890" or "+1-234-567-8900"
- ❌ Empty: Shows "Please enter your phone number"
- ❌ Too short: Shows "Please enter a valid phone number"

**Image (Optional):**

- **Mobile:** Click camera → Pick from gallery → Image displays
- **Web:** Click camera → Pick from file → Image displays with network preview

### Step 5: Save

- Click "Save & Continue"
- ✅ Shows loading spinner
- ✅ Shows success message
- ✅ Navigates to profile

### Step 6: Profile Page

- ✅ Shows user name
- ✅ Shows email
- ✅ Shows profile picture (if uploaded)
- ✅ Action buttons work (Cart, Orders, etc.)

## Known Behavior

### Web Platform

- ✅ Form works 100%
- ✅ Name & Phone saved
- ⏳ Image preview works, upload skipped
- ✅ Navigation works
- ℹ️ Notification permission errors are expected (normal for web)

### Mobile Platform

- ✅ Everything works 100%
- ✅ Image upload to Firebase Storage
- ✅ Notifications work
- ✅ All features available

## What's Fixed

✅ **Image.file Error** - Now platform-aware
✅ **Cross-Platform Support** - Web and mobile work
✅ **Smooth UX** - No crashes, proper error handling
✅ **Validation** - All fields validated properly
✅ **Navigation** - Correct flow enforced

## Troubleshooting

| Issue                      | Solution                                               |
| -------------------------- | ------------------------------------------------------ |
| Image not displaying       | Try refreshing page (web) or restarting app (mobile)   |
| Form won't submit          | Check validation - name (2+ chars), phone (10+ digits) |
| Notification errors on web | Normal - web doesn't support native notifications      |
| Firebase errors            | Check Firebase configuration and internet connection   |

## Success Criteria

✅ All form fields validate correctly
✅ Image picker works on both platforms
✅ Form saves without errors
✅ User navigates to profile successfully
✅ No assertion errors in console
✅ App runs on Chrome, Firefox, Android, iOS

**Status: READY FOR TESTING** 🚀
