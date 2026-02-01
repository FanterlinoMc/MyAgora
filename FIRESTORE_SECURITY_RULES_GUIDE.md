# Firestore Security Rules - Complete Guide

## 🔒 Overview

This document explains the comprehensive Firestore security rules for the Clowdstores application. These rules replace the insecure temporary rules and provide production-ready security.

## 📋 Table of Contents

1. [Quick Deployment](#quick-deployment)
2. [Rule Structure](#rule-structure)
3. [Collection-by-Collection Breakdown](#collection-by-collection-breakdown)
4. [Testing Your Rules](#testing-your-rules)
5. [Common Issues & Solutions](#common-issues--solutions)

---

## 🚀 Quick Deployment

### Step 1: Deploy via Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project
3. Navigate to **Firestore Database** → **Rules** tab
4. Copy the contents of `firestore.rules` file
5. Paste into the rules editor
6. Click **Publish**

### Step 2: Deploy via Firebase CLI (Recommended)

```bash
# Install Firebase CLI if you haven't already
npm install -g firebase-tools

# Login to Firebase
firebase login

# Initialize Firebase in your project (if not already done)
firebase init firestore

# Deploy the rules
firebase deploy --only firestore:rules
```

### Step 3: Verify Deployment

After deploying, you should see:
```
✔ Deploy complete!
Rules published successfully
```

**Important:** Restart your Flutter app after deploying rules. Hot reload won't pick up security rule changes.

---

## 🏗️ Rule Structure

### Helper Functions

The rules use helper functions for cleaner, more maintainable code:

```javascript
// Check if user is authenticated
function isAuthenticated() {
  return request.auth != null;
}

// Check if user owns the resource
function isOwner(userId) {
  return isAuthenticated() && request.auth.uid == userId;
}

// Check if user is a store owner
function isStoreOwner(storeId) {
  return isAuthenticated() && request.auth.uid == storeId;
}
```

---

## 📚 Collection-by-Collection Breakdown

### 1. User Collections

#### **User** Collection
- **Read:** ✅ Public (anyone can read user profiles)
- **Create:** ✅ Only the user themselves
- **Update:** ✅ Only the user themselves
- **Delete:** ✅ Only the user themselves

**Why public read?** Store profiles, customer profiles, and public information need to be accessible to all users.

#### **ChangeUser** Collection
- **Read:** ✅ Only the user themselves
- **Create:** ✅ Only the user themselves (must include `userId` and `isUser` fields)
- **Update:** ✅ Only the user themselves
- **Delete:** ✅ Only the user themselves

**Purpose:** Tracks user role (customer vs. store owner) for role-based navigation.

---

### 2. Store Collections

#### **Stores** / **stores** Collections
- **Read:** ✅ Public (anyone can browse stores)
- **Create:** ✅ Only the store owner (userId == storeId)
- **Update:** ✅ Only the store owner
- **Delete:** ✅ Only the store owner

**Note:** Both `Stores` (capital S, legacy) and `stores` (lowercase, new) are supported.

**Subcollections:**
- `categories/{categoryId}` - Store categories
- `Tables/{tableId}` - Tables for coffee shops

---

### 3. Product Collections

#### **product/{storeId}/product/{productId}**
- **Read:** ✅ Public (anyone can view products)
- **Create:** ✅ Only the store owner
- **Update:** ✅ Only the store owner
- **Delete:** ✅ Only the store owner

**Structure:** Products are nested under store IDs for better organization.

---

### 4. Order & Cart Collections

#### **orders** Collection
- **Read:** ✅ Customer who placed the order OR store owner
- **Create:** ✅ Authenticated users (must set their own userId)
- **Update:** ✅ Customer OR store owner (for status updates)
- **Delete:** ✅ Only the customer who created the order

#### **carts** Collection
- **Read:** ✅ Only the cart owner
- **Create:** ✅ Only the cart owner
- **Update:** ✅ Only the cart owner
- **Delete:** ✅ Only the cart owner

---

### 5. Review Collections

#### **stores/{storeId}/Reviews/{reviewId}**
- **Read:** ✅ Public
- **Create:** ✅ Authenticated users (must set their own userId)
- **Update:** ✅ Review author OR store owner (for replies)
- **Delete:** ✅ Only the review author

**Subcollections:**
- `Replies/{replyId}` - Review replies
- `reactions/{userId}` - User reactions (like, love, etc.)
- `likes/{userId}` - Simple likes

---

### 6. Chat Collections

#### **chatRoom/{chatRoomId}**
- **Read:** ✅ Only participants in the chat
- **Create:** ✅ Authenticated users
- **Update:** ✅ Only participants in the chat

**Chat Room ID Format:** `userId1_userId2` or similar format containing participant IDs.

**Subcollection:**
- `messages/{messageId}` - Chat messages

---

### 7. Social Features

#### **shoppingFeed** Collection
- **Read:** ✅ Public
- **Create:** ✅ Authenticated users
- **Update:** ✅ Only the post author
- **Delete:** ✅ Only the post author

#### **favorites** Collection
- **Read:** ✅ Authenticated users
- **Create/Update/Delete:** ✅ Only the favorite owner

---

### 8. Rankings & Analytics

#### **top_ranks** Collection
- **Read:** ✅ Public (for leaderboards)
- **Write:** ✅ Authenticated users (typically backend/admin)

#### **ranking_snapshots** Collection
- **Read:** ✅ Public
- **Write:** ✅ Authenticated users

---

## 🧪 Testing Your Rules

### Test 1: User Can Create Their Own Profile

```dart
// This should SUCCEED
await FirebaseFirestore.instance
  .collection('User')
  .doc(currentUser.uid)
  .set({
    'name': 'John Doe',
    'phone': '+1234567890',
  });
```

### Test 2: User Cannot Create Another User's Profile

```dart
// This should FAIL with permission-denied
await FirebaseFirestore.instance
  .collection('User')
  .doc('someOtherUserId')
  .set({
    'name': 'Hacker',
    'phone': '+0000000000',
  });
```

### Test 3: User Can Select Role

```dart
// This should SUCCEED
await FirebaseFirestore.instance
  .collection('ChangeUser')
  .doc(currentUser.uid)
  .set({
    'userId': currentUser.uid,
    'isUser': true, // or false for customer
  });
```

### Test 4: Store Owner Can Create Products

```dart
// This should SUCCEED if user is authenticated and storeId == user.uid
await FirebaseFirestore.instance
  .collection('product')
  .doc(currentUser.uid)
  .collection('product')
  .add({
    'name': 'Test Product',
    'price': 9.99,
  });
```

### Test 5: Customer Cannot Create Products for Another Store

```dart
// This should FAIL with permission-denied
await FirebaseFirestore.instance
  .collection('product')
  .doc('someOtherStoreId')
  .collection('product')
  .add({
    'name': 'Fake Product',
    'price': 0.01,
  });
```

---

## 🐛 Common Issues & Solutions

### Issue 1: "Missing or insufficient permissions"

**Cause:** User is trying to access a resource they don't have permission for.

**Solution:**
1. Check that the user is authenticated: `FirebaseAuth.instance.currentUser != null`
2. Verify the user is accessing their own resources (userId == auth.uid)
3. Check the console for the exact operation that failed

### Issue 2: Rules not taking effect

**Cause:** Rules are cached or not deployed properly.

**Solution:**
1. Verify rules are published in Firebase Console
2. **Restart your app completely** (hot reload doesn't work for rule changes)
3. Clear app data/cache
4. Check the "Rules" tab shows the latest timestamp

### Issue 3: ChangeUser document creation fails

**Cause:** Missing required fields or wrong userId.

**Solution:**
```dart
// Ensure you're using the correct format
final changeUserModel = ChangeUseModel(
  userId: currentUser.uid, // Must match auth.uid
  isUser: true, // Required field
);
```

### Issue 4: Chat rooms not accessible

**Cause:** Chat room ID doesn't contain the user's ID.

**Solution:**
Ensure chat room IDs follow the format: `userId1_userId2` or contain the participant IDs.

---

## 🔐 Security Best Practices

### 1. Never Trust Client Data
The rules validate that:
- Users can only set their own `userId` in documents
- Required fields are present
- Users can't impersonate others

### 2. Principle of Least Privilege
- Users can only access what they need
- Public data (stores, products, reviews) is read-only for non-owners
- Private data (carts, orders) is restricted to owners

### 3. Defense in Depth
- Authentication check: `isAuthenticated()`
- Ownership check: `isOwner(userId)`
- Field validation: `hasRequiredFields(['field1', 'field2'])`

### 4. Audit and Monitor
- Check Firebase Console → Firestore → Usage tab
- Monitor for unusual access patterns
- Review denied requests in logs

---

## 📝 Rule Modification Guide

### Adding a New Collection

```javascript
match /myNewCollection/{docId} {
  // Define who can read
  allow read: if <condition>;
  
  // Define who can create
  allow create: if <condition>;
  
  // Define who can update
  allow update: if <condition>;
  
  // Define who can delete
  allow delete: if <condition>;
}
```

### Common Patterns

**Pattern 1: User-owned documents**
```javascript
match /myCollection/{userId} {
  allow read, write: if isOwner(userId);
}
```

**Pattern 2: Public read, owner write**
```javascript
match /myCollection/{docId} {
  allow read: if true;
  allow write: if isAuthenticated() && resource.data.ownerId == request.auth.uid;
}
```

**Pattern 3: Authenticated users only**
```javascript
match /myCollection/{docId} {
  allow read, write: if isAuthenticated();
}
```

---

## 🎯 Next Steps

1. ✅ Deploy the rules to Firebase
2. ✅ Restart your Flutter app
3. ✅ Test the role selection flow
4. ✅ Test creating products (as store owner)
5. ✅ Test creating orders (as customer)
6. ✅ Monitor Firebase Console for any permission errors

---

## 📞 Support

If you encounter issues:

1. Check the Firebase Console → Firestore → Rules tab for syntax errors
2. Review the Flutter console for permission-denied errors
3. Use the Firebase Emulator Suite for local testing:
   ```bash
   firebase emulators:start
   ```

---

## 🔄 Version History

- **v1.0** (2026-01-27): Initial production-ready rules
  - Complete coverage of all collections
  - Role-based access control
  - Comprehensive security checks

---

**Remember:** Security rules are your first line of defense. Always test thoroughly before deploying to production!
