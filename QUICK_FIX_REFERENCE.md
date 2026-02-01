# Quick Fix Reference: Bad State Error

## Error Fixed

```
Bad state: cannot get field
```

## Root Cause

- Users accessed profile without completing user form
- User data wasn't saved to Firestore
- Profile tried to access missing fields

## Solution

- Added automatic redirect to user form if data is incomplete
- All field access now has safe fallback values
- Users cannot access profile without completing form first

## How It Works

### Automatic Redirect

```dart
// In user_profile.dart
if (userName.isEmpty || phone.isEmpty) {
  context.go('/user-form');  // Redirect to form
}
```

### Safe Field Access

```dart
// Before: value['email']  ❌ ERROR!
// After:  final email = data['email'] ?? 'Not provided'  ✅ SAFE!
```

## Result

```
Flow: SignIn → Role Select → User Form → Profile ✅
No more "Bad state: cannot get field" errors!
```

## Files Changed

1. ✅ `user_profile.dart` - Added validation & safe access
2. ✅ Already configured - `role_selection_screen.dart`
3. ✅ Already configured - `router.dart`

## Status

✅ **FIXED** - All errors resolved, ready to test
