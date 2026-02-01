# Firestore Security Rules - Required for ChangeUser Collection

## Current Issue
The logs show that the code is executing correctly and attempting to write to Firestore, but the write operation is not completing. This is **99% likely a Firestore Security Rules issue**.

## Required Firestore Rules

Add these rules to your Firebase Console → Firestore Database → Rules:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // ============================================
    // CRITICAL: ChangeUser Collection Rules
    // ============================================
    match /ChangeUser/{userId} {
      // Allow authenticated users to read/write their own ChangeUser document
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // ============================================
    // User Collection Rules
    // ============================================
    match /User/{userId} {
      // Allow authenticated users to read/write their own User document
      allow read, write: if request.auth != null && request.auth.uid == userId;
      
      // Allow anyone to read user profiles (for public profiles)
      allow read: if true;
    }
    
    // ============================================
    // Other Collections (add as needed)
    // ============================================
    match /Stores/{storeId} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.uid == storeId;
    }
    
    match /product/{userId}/product/{productId} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## How to Apply These Rules

### Step 1: Open Firebase Console
1. Go to https://console.firebase.google.com
2. Select your project
3. Click "Firestore Database" in the left menu
4. Click the "Rules" tab

### Step 2: Update Rules
1. Copy the rules above
2. Paste them into the rules editor
3. Click "Publish"

### Step 3: Verify Rules Are Active
After publishing, you should see a message like:
```
Rules published successfully
Last updated: [timestamp]
```

## Testing After Rule Update

1. **Restart your Flutter app** (hot reload won't pick up rule changes)
2. **Sign in again**
3. **Select a role**
4. **Check the console logs**

You should now see:
```
🐛 FirestoreService.changeUser called
🐛   - userId: F32p9dAZP3PXtQdFtLfznGyK89g2
🐛   - isStoreOwner: false
🐛   - Writing to: ChangeUser/F32p9dAZP3PXtQdFtLfznGyK89g2
🐛   - Data: {isStoreOwner: false, userId: F32p9dAZP3PXtQdFtLfznGyK89g2}
🐛   - ChangeUser document written successfully  ← THIS SHOULD APPEAR NOW
🐛 ✓ ChangeUser document created successfully
```

## Alternative: Temporary Test Rules (Development Only)

**WARNING: These rules are INSECURE and should ONLY be used for testing!**

If you want to quickly test if permissions are the issue:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if true;  // INSECURE - TESTING ONLY
    }
  }
}
```

If the ChangeUser collection is created with these test rules, you know the issue was permissions. Then switch back to the secure rules above.

## Checking for Permission Errors in Console

Look for errors like:
```
[cloud_firestore/permission-denied] Missing or insufficient permissions
```

Or in the browser console (if running on web):
```
FirebaseError: Missing or insufficient permissions
```

## Next Steps

1. ✅ Apply the Firestore rules above
2. ✅ Restart your app
3. ✅ Try selecting a role again
4. ✅ Share the new console output

The logs will confirm if the write succeeded!
