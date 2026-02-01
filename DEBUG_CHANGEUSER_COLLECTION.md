# ChangeUser Collection Creation - Debug Guide

## Issue Summary
The `ChangeUser` collection is not being created when a user selects their role (Store Owner or Customer) on the role selection screen.

## Debug Logging Added

I've added comprehensive logging to trace the exact execution flow:

### 1. Role Selection Screen (`role_selection_screen.dart`)
**Location**: `_handleContinue()` method

**Logs Added**:
```
=== ROLE SELECTION DEBUG ===
Selected role: [storeOwner/customer]
Is store owner: [true/false]
Current user ID: [uid]

Step 1: Creating ChangeUser document...
ChangeUser model - userId: [uid], isUser: [true/false]
ChangeUser toMap: {isStoreOwner: [true/false], userId: [uid]}
✓ ChangeUser document created successfully

Step 2: Updating User document with role...
✓ User document updated with role

Step 3: Navigating to user form...
=== ROLE SELECTION COMPLETE ===
```

### 2. FirestoreService (`firestore_service.dart`)

**`changeUser()` method logs**:
```
FirestoreService.changeUser called
  - userId: [uid]
  - isStoreOwner: [true/false]
  - Writing to: ChangeUser/[uid]
  - Data: {isStoreOwner: [true/false], userId: [uid]}
  - ChangeUser document written successfully
```

**`updateUserProfile()` method logs**:
```
FirestoreService.updateUserProfile called
  - userId: [uid]
  - Writing to: User/[uid]
  - Data: {userName: '', phone: '', role: [storeOwner/customer], updatedAt: [timestamp]}
  - User document updated successfully
```

## How to Debug

### Step 1: Run the App in Debug Mode
```bash
flutter run
```

### Step 2: Open Developer Console
- **VS Code**: View → Debug Console
- **Android Studio**: Run → View Breakpoints → Logcat
- **Chrome DevTools**: F12 → Console

### Step 3: Perform Role Selection
1. Sign in with Google
2. Select either "Store Owner" or "Customer" role
3. Click "Continue to Profile Setup"

### Step 4: Check Console Output
Look for the debug logs in this order:

```
[DEBUG] === ROLE SELECTION DEBUG ===
[DEBUG] Selected role: storeOwner
[DEBUG] Is store owner: true
[DEBUG] Current user ID: abc123xyz...
[DEBUG] Step 1: Creating ChangeUser document...
[DEBUG] ChangeUser model - userId: abc123xyz..., isUser: true
[DEBUG] ChangeUser toMap: {isStoreOwner: true, userId: abc123xyz...}
[DEBUG] FirestoreService.changeUser called
[DEBUG]   - userId: abc123xyz...
[DEBUG]   - isStoreOwner: true
[DEBUG]   - Writing to: ChangeUser/abc123xyz...
[DEBUG]   - Data: {isStoreOwner: true, userId: abc123xyz...}
[DEBUG]   - ChangeUser document written successfully
[DEBUG] ✓ ChangeUser document created successfully
[DEBUG] Step 2: Updating User document with role...
[DEBUG] FirestoreService.updateUserProfile called
[DEBUG]   - userId: abc123xyz...
[DEBUG]   - Writing to: User/abc123xyz...
[DEBUG]   - Data: {userName: , phone: , role: storeOwner, updatedAt: ...}
[DEBUG]   - User document updated successfully
[DEBUG] ✓ User document updated with role
[DEBUG] Step 3: Navigating to user form...
[DEBUG] === ROLE SELECTION COMPLETE ===
```

## Potential Issues to Check

### Issue 1: Missing User ID
**Symptom**: Log shows `Current user ID: null`
**Cause**: User not authenticated
**Solution**: Ensure Google Sign-In completed successfully

### Issue 2: Exception Before ChangeUser Write
**Symptom**: Logs stop before "FirestoreService.changeUser called"
**Cause**: Error in role selection logic
**Solution**: Check error message in console

### Issue 3: Firestore Write Fails
**Symptom**: "FirestoreService.changeUser called" appears but not "ChangeUser document written successfully"
**Cause**: Firestore permission error or network issue
**Solution**: 
- Check Firestore Rules
- Check network connectivity
- Verify Firebase project configuration

### Issue 4: Document Written But Not Visible
**Symptom**: All logs show success but document not in Firestore Console
**Cause**: Viewing wrong project or collection
**Solution**:
- Verify you're looking at the correct Firebase project
- Check collection name is exactly `ChangeUser` (case-sensitive)
- Refresh Firestore Console

## Firestore Rules to Check

Ensure your Firestore rules allow writes to the `ChangeUser` collection:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Allow authenticated users to write their own ChangeUser document
    match /ChangeUser/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Allow authenticated users to write their own User document
    match /User/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## Expected Firestore Structure

After successful role selection, you should see:

### ChangeUser Collection
```
ChangeUser/
  └── [userId]/
      ├── isStoreOwner: true/false
      └── userId: "[userId]"
```

### User Collection
```
User/
  └── [userId]/
      ├── userName: ""
      ├── phone: ""
      ├── role: "storeOwner" or "customer"
      ├── email: "[user@email.com]"
      ├── photoUrl: "[google-photo-url]"
      └── updatedAt: [timestamp]
```

## Next Steps

1. **Run the app** and perform role selection
2. **Copy all console logs** from the debug session
3. **Check Firestore Console** to verify if documents were created
4. **Share the logs** if the issue persists

The comprehensive logging will help identify exactly where the process is failing.
