# Firestore Security Rules - Quick Reference

## 🚀 Quick Deploy

```bash
firebase deploy --only firestore:rules
```

Then **restart your app** (hot reload won't work).

---

## 📊 Collection Access Matrix

| Collection | Read | Create | Update | Delete |
|------------|------|--------|--------|--------|
| **User/{userId}** | 🌍 Public | ✅ Owner only | ✅ Owner only | ✅ Owner only |
| **ChangeUser/{userId}** | ✅ Owner only | ✅ Owner only | ✅ Owner only | ✅ Owner only |
| **Stores/{storeId}** | 🌍 Public | ✅ Store owner | ✅ Store owner | ✅ Store owner |
| **product/{storeId}/product/{id}** | 🌍 Public | ✅ Store owner | ✅ Store owner | ✅ Store owner |
| **orders/{orderId}** | ✅ Customer or Store | ✅ Customer | ✅ Customer or Store | ✅ Customer only |
| **carts/{cartId}** | ✅ Owner only | ✅ Owner only | ✅ Owner only | ✅ Owner only |
| **Reviews/{reviewId}** | 🌍 Public | ✅ Authenticated | ✅ Author or Store | ✅ Author only |
| **chatRoom/{chatRoomId}** | ✅ Participants | ✅ Authenticated | ✅ Participants | ❌ No one |
| **shoppingFeed/{postId}** | 🌍 Public | ✅ Authenticated | ✅ Author only | ✅ Author only |
| **favorites/{favoriteId}** | ✅ Authenticated | ✅ Owner only | ✅ Owner only | ✅ Owner only |
| **top_ranks/{rankId}** | 🌍 Public | ✅ Authenticated | ✅ Authenticated | ✅ Authenticated |

**Legend:**
- 🌍 Public = Anyone can read
- ✅ Owner only = Only the document owner (userId == auth.uid)
- ✅ Authenticated = Any logged-in user
- ✅ Store owner = Store owner (storeId == auth.uid)
- ✅ Participants = Users involved in the chat

---

## 🔑 Key Rules to Remember

### 1. User Profile Creation
```dart
// ✅ ALLOWED: User creates their own profile
FirebaseFirestore.instance.collection('User').doc(currentUser.uid).set({
  'name': 'John Doe',
  'phone': '+1234567890',
});

// ❌ DENIED: User tries to create someone else's profile
FirebaseFirestore.instance.collection('User').doc('otherUserId').set({...});
```

### 2. Role Selection (ChangeUser)
```dart
// ✅ ALLOWED: User sets their own role
FirebaseFirestore.instance.collection('ChangeUser').doc(currentUser.uid).set({
  'userId': currentUser.uid,
  'isUser': true, // true = store owner, false = customer
});

// ❌ DENIED: Missing required fields
FirebaseFirestore.instance.collection('ChangeUser').doc(currentUser.uid).set({
  'userId': currentUser.uid,
  // Missing 'isUser' field
});
```

### 3. Store Management
```dart
// ✅ ALLOWED: Store owner creates their store
FirebaseFirestore.instance.collection('Stores').doc(currentUser.uid).set({
  'name': 'My Store',
  'description': 'Best store ever',
});

// ❌ DENIED: User tries to create a store for someone else
FirebaseFirestore.instance.collection('Stores').doc('otherStoreId').set({...});
```

### 4. Product Management
```dart
// ✅ ALLOWED: Store owner adds product to their store
FirebaseFirestore.instance
  .collection('product')
  .doc(currentUser.uid) // Must be current user's ID
  .collection('product')
  .add({
    'name': 'Product Name',
    'price': 9.99,
  });

// ❌ DENIED: User tries to add product to another store
FirebaseFirestore.instance
  .collection('product')
  .doc('otherStoreId')
  .collection('product')
  .add({...});
```

### 5. Orders
```dart
// ✅ ALLOWED: Customer creates order
FirebaseFirestore.instance.collection('orders').add({
  'userId': currentUser.uid, // Must be current user
  'storeId': 'someStoreId',
  'items': [...],
});

// ✅ ALLOWED: Customer or store owner reads order
FirebaseFirestore.instance
  .collection('orders')
  .where('userId', isEqualTo: currentUser.uid) // Customer's orders
  .get();

FirebaseFirestore.instance
  .collection('orders')
  .where('storeId', isEqualTo: currentUser.uid) // Store's orders
  .get();
```

### 6. Reviews
```dart
// ✅ ALLOWED: Customer creates review
FirebaseFirestore.instance
  .collection('stores')
  .doc(storeId)
  .collection('Reviews')
  .add({
    'userId': currentUser.uid,
    'rating': 5,
    'comment': 'Great store!',
  });

// ✅ ALLOWED: Store owner replies to review
FirebaseFirestore.instance
  .collection('stores')
  .doc(currentUser.uid) // Must be store owner
  .collection('Reviews')
  .doc(reviewId)
  .update({
    'ownerReply': 'Thank you!',
  });
```

---

## 🐛 Common Errors

### Error: "Missing or insufficient permissions"

**Cause:** You're trying to access something you don't have permission for.

**Quick Fixes:**
1. ✅ Make sure user is logged in: `FirebaseAuth.instance.currentUser != null`
2. ✅ Check you're using the correct userId: `currentUser.uid`
3. ✅ Verify required fields are present
4. ✅ Restart your app after deploying rules

### Error: "Document creation failed silently"

**Cause:** Rules are blocking the write, but no error is shown.

**Quick Fixes:**
1. ✅ Check Firebase Console → Firestore → Usage for denied requests
2. ✅ Add error handling to your Firestore calls:
   ```dart
   try {
     await FirebaseFirestore.instance.collection('...').add({...});
   } catch (e) {
     print('Firestore error: $e');
   }
   ```

---

## 🧪 Testing Checklist

After deploying rules, test these scenarios:

- [ ] User can sign up and create profile
- [ ] User can select role (customer/store owner)
- [ ] Store owner can create store
- [ ] Store owner can add products
- [ ] Customer can add items to cart
- [ ] Customer can create orders
- [ ] Customer can write reviews
- [ ] Store owner can reply to reviews
- [ ] Users can chat with each other
- [ ] Users can view public data (stores, products, reviews)

---

## 📞 Emergency: Revert to Open Rules (Development Only)

**⚠️ WARNING: INSECURE - USE ONLY FOR TESTING**

If you need to quickly test if rules are the issue:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null; // Authenticated users only
    }
  }
}
```

**Remember to switch back to secure rules immediately after testing!**

---

## 📚 Full Documentation

For complete details, see: `FIRESTORE_SECURITY_RULES_GUIDE.md`

---

**Last Updated:** 2026-01-27
