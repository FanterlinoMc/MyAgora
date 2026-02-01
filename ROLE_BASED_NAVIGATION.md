# Role Selection - Role-Based Navigation

## ✅ What Changed

Updated the role selection screen to navigate users to **different forms** based on their selected role:
- **Customer** → `/user-form`
- **Store Owner** → `/business-form`

This provides role-specific onboarding experiences tailored to each user type.

---

## 🎯 New Navigation Flow

### Customer Path
```
1. User selects "Customer" role
   ↓
2. Create ChangeUser document (isStoreOwner: false)
   ↓
3. Show message: "Customer role selected - Complete your profile"
   ↓
4. Navigate to /user-form
   ↓
5. Customer completes personal profile
```

### Store Owner Path
```
1. User selects "Store Owner" role
   ↓
2. Create ChangeUser document (isStoreOwner: true)
   ↓
3. Show message: "Store Owner role selected - Complete your business profile"
   ↓
4. Navigate to /business-form
   ↓
5. Store owner completes business profile
```

---

## 🔍 Code Changes

### Navigation Logic

**Before:**
```dart
// Everyone went to the same form
if (mounted) {
  context.go('/user-form', extra: isStoreOwner);
}
```

**After:**
```dart
// Navigate based on role:
// - Customer → /user-form
// - Store Owner → /business-form
if (mounted) {
  if (isStoreOwner) {
    AppLogger.debug('Navigating to business form for store owner...');
    context.go('/business-form', extra: isStoreOwner);
  } else {
    AppLogger.debug('Navigating to user form for customer...');
    context.go('/user-form', extra: isStoreOwner);
  }
}
```

### Updated Messages

**Customer:**
```
"Customer role selected - Complete your profile"
```

**Store Owner:**
```
"Store Owner role selected - Complete your business profile"
```

---

## 📊 Complete Flow Diagram

```
┌─────────────────────────────────────────┐
│        Role Selection Screen            │
│  ┌─────────────┐    ┌─────────────┐    │
│  │  Customer   │    │Store Owner  │    │
│  └──────┬──────┘    └──────┬──────┘    │
└─────────┼──────────────────┼───────────┘
          │                  │
          │                  │
    ┌─────▼─────┐      ┌────▼──────┐
    │ChangeUser │      │ChangeUser │
    │isStoreOwner│     │isStoreOwner│
    │   false   │      │   true    │
    └─────┬─────┘      └────┬──────┘
          │                  │
          │                  │
    ┌─────▼─────┐      ┌────▼──────┐
    │/user-form │      │/business- │
    │           │      │   form    │
    │Personal   │      │Business   │
    │Profile    │      │Profile    │
    └─────┬─────┘      └────┬──────┘
          │                  │
          │                  │
    ┌─────▼─────┐      ┌────▼──────┐
    │   User    │      │   User    │
    │ Document  │      │ Document  │
    │  Created  │      │  Created  │
    └─────┬─────┘      └────┬──────┘
          │                  │
          └────────┬─────────┘
                   │
            ┌──────▼──────┐
            │  App Home   │
            └─────────────┘
```

---

## 🎨 Form Differences

### /user-form (Customer)
**Purpose:** Collect personal profile information

**Expected Fields:**
- Name (required)
- Phone (required)
- Profile picture (optional)
- Address (optional)
- Preferences (optional)

**Focus:** Personal shopping experience

---

### /business-form (Store Owner)
**Purpose:** Collect business profile information

**Expected Fields:**
- Business name (required)
- Owner name (required)
- Phone (required)
- Business address (required)
- Business category (required)
- Business description (optional)
- Business logo (optional)
- Operating hours (optional)

**Focus:** Business setup and store creation

---

## 📝 Debug Output

### Customer Selection:
```
🐛 === ROLE SELECTION DEBUG ===
🐛 Selected role: customer
🐛 Is store owner: false
🐛 Current user ID: abc123
🐛 Creating ChangeUser document...
🐛 ChangeUser model - userId: abc123, isUser: false
🐛 ✓ ChangeUser document created successfully
🐛 Navigating to user form for customer...
🐛 === ROLE SELECTION COMPLETE ===
```

### Store Owner Selection:
```
🐛 === ROLE SELECTION DEBUG ===
🐛 Selected role: storeOwner
🐛 Is store owner: true
🐛 Current user ID: xyz789
🐛 Creating ChangeUser document...
🐛 ChangeUser model - userId: xyz789, isUser: true
🐛 ✓ ChangeUser document created successfully
🐛 Navigating to business form for store owner...
🐛 === ROLE SELECTION COMPLETE ===
```

---

## ✨ Benefits

### 1. **Role-Specific Experience**
- Customers see personal profile fields
- Store owners see business-focused fields
- Tailored onboarding for each user type

### 2. **Clear Separation**
- Different forms for different purposes
- Easier to maintain and update
- Better code organization

### 3. **Better UX**
- Users only see relevant fields
- Faster onboarding
- Less confusion

### 4. **Flexibility**
- Easy to add role-specific features
- Can customize each form independently
- Scalable for future user types

---

## 🧪 Testing Checklist

### Customer Flow:
- [ ] Select "Customer" role
- [ ] ✅ ChangeUser document created with `isStoreOwner: false`
- [ ] ✅ Message shows "Complete your profile"
- [ ] ✅ Navigates to `/user-form`
- [ ] ✅ User form shows personal profile fields
- [ ] ✅ User document created after form submission

### Store Owner Flow:
- [ ] Select "Store Owner" role
- [ ] ✅ ChangeUser document created with `isStoreOwner: true`
- [ ] ✅ Message shows "Complete your business profile"
- [ ] ✅ Navigates to `/business-form`
- [ ] ✅ Business form shows business profile fields
- [ ] ✅ User document + Store document created after form submission

---

## 🔧 Next Steps

### 1. Verify Routes Exist
Make sure your router has both routes defined:
```dart
GoRoute(
  path: '/user-form',
  builder: (context, state) => UserFormScreen(
    isStoreOwner: state.extra as bool? ?? false,
  ),
),
GoRoute(
  path: '/business-form',
  builder: (context, state) => BusinessFormScreen(
    isStoreOwner: state.extra as bool? ?? true,
  ),
),
```

### 2. Update Forms
- **UserFormScreen**: Focus on personal profile
- **BusinessFormScreen**: Focus on business setup

### 3. Document Creation
- **UserFormScreen**: Create User document
- **BusinessFormScreen**: Create User document + Store document

---

## 📋 Route Configuration

### Expected Router Setup:
```dart
final router = GoRouter(
  routes: [
    // ... other routes ...
    
    GoRoute(
      path: '/role-selection',
      builder: (context, state) => RoleSelectionScreen(),
    ),
    
    GoRoute(
      path: '/user-form',
      builder: (context, state) => UserFormScreen(
        isStoreOwner: state.extra as bool? ?? false,
      ),
    ),
    
    GoRoute(
      path: '/business-form',
      builder: (context, state) => BusinessFormScreen(
        isStoreOwner: state.extra as bool? ?? true,
      ),
    ),
    
    // ... other routes ...
  ],
);
```

---

## 🎯 Summary

| Aspect | Customer | Store Owner |
|--------|----------|-------------|
| **Role** | customer | storeOwner |
| **ChangeUser.isStoreOwner** | false | true |
| **Navigation** | /user-form | /business-form |
| **Message** | "Complete your profile" | "Complete your business profile" |
| **Form Focus** | Personal info | Business info |
| **Documents Created** | User | User + Store |

---

**Status:** ✅ Role-based navigation implemented

**Date:** 2026-01-27

**Impact:** Medium - Provides tailored onboarding experience for each user type
