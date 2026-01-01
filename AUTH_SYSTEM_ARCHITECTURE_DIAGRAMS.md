# Authentication System Architecture Diagrams

## 1. State Flow Diagram

```
┌────────────────────────────────────────────────────────────┐
│                    Application Start                        │
└───────────────────────┬──────────────────────────────────────┘
                        │
                        ▼
        ┌───────────────────────────────────┐
        │  AuthProvider Initialization      │
        │  Listen to authStateChanges()     │
        └───────────────┬───────────────────┘
                        │
                ┌───────┴───────┐
                │               │
                ▼               ▼
        ┌──────────────┐  ┌──────────────┐
        │ User == null │  │ User != null │
        └──────┬───────┘  └──────┬───────┘
               │                 │
               ▼                 ▼
        ┌──────────────┐  ┌──────────────────────┐
        │ AuthUser()   │  │ Load User Data from  │
        │ (anonymous)  │  │ Firestore            │
        └──────────────┘  │ Load Role from DB    │
                          └──────┬───────────────┘
                                 │
                                 ▼
                          ┌──────────────────────┐
                          │ AuthUser(            │
                          │   firebaseUser,      │
                          │   isStoreOwner,      │
                          │   isAuthenticated,   │
                          │   userData           │
                          │ )                    │
                          └──────────────────────┘
```

## 2. Authentication Flow (New User)

```
┌─────────────────┐
│   App Launch    │
└────────┬────────┘
         │
         ▼
    ┌─────────────────┐
    │  Are you signed │
    │  in? (Firebase) │
    └────────┬────────┘
             │
        NO   │   YES
             │
      ┌──────▼─────────┐        ┌──────────────────┐
      │  Show SignIn   │        │ Load user role   │
      │  Page (Google) │        │ from ChangeUser  │
      └──────┬─────────┘        └────────┬─────────┘
             │                           │
             ▼                      YES  │   NO
      ┌──────────────┐          ┌────────▼──────┐
      │ Authenticate │          │ Role exists?  │
      │ with Google  │          └────┬──────────┘
      └──────┬───────┘               │
             │                  NO   │   YES
             │            ┌──────────┴─────────┐
             │            │                    │
             ▼            ▼                    ▼
      ┌────────────┐ ┌──────────────────┐ ┌────────────┐
      │ User ID    │ │ RoleSelection    │ │ Dashboard  │
      │ saved to   │ │ Screen           │ │ (based on  │
      │ cache      │ │ (choose role)    │ │ role)      │
      └─────┬──────┘ └─────┬────────────┘ └────────────┘
            │              │
            ▼              ▼
        ┌────────────────────────┐
        │ User Selection Saved   │
        │ to ChangeUser in DB    │
        └────────────────────────┘
```

## 3. Role Switching Flow

```
┌─────────────────────────────────┐
│ User in Account Settings Screen │
└────────────┬────────────────────┘
             │
             ▼
  ┌────────────────────────┐
  │ Taps "Switch Role"     │
  └────────────┬───────────┘
               │
               ▼
  ┌───────────────────────────┐
  │ Show Confirmation Dialog  │
  │ "Switch to [Other Role]?" │
  └────────────┬──────────────┘
               │
          ┌────┴─────┐
          │           │
     Cancel│          │Confirm
          │           │
          ▼           ▼
       Close    ┌──────────────┐
               │ Call          │
               │ switchRole()  │
               └────────┬──────┘
                        │
                        ▼
              ┌──────────────────────┐
              │ Toggle isStoreOwner  │
              │ Update in Firestore  │
              │ Update local cache   │
              └────────┬─────────────┘
                       │
                   ┌───┴────┐
                   │        │
              Success│      │Error
                   │        │
                   ▼        ▼
            ┌──────────┐ ┌──────────┐
            │ Show OK  │ │ Show err │
            │ SnackBar │ │ SnackBar │
            └────┬─────┘ └──────────┘
                 │
                 ▼
          ┌─────────────────┐
          │ Refresh AuthUI  │
          │ (UI Updates     │
          │  automatically) │
          └─────────────────┘
```

## 4. Sign-In Required Flow (e.g., Place Order)

```
┌──────────────────────────────────┐
│ User clicks "Place Order"        │
└────────────┬─────────────────────┘
             │
             ▼
  ┌─────────────────────────────┐
  │ _userId == null?            │
  │ (Check if authenticated)    │
  └────────────┬────────────────┘
               │
           ┌───┴────┐
           │        │
        YES│        │NO
          │         │
      ┌───▼───┐    ▼
      │ Show  │  Continue with
      │Sign-  │  Order Process
      │In     │  (No dialog)
      │Dialog │
      └───┬───┘
          │
          ▼
    ┌──────────────────┐
    │ Show Dialog:     │
    │ "Sign In Req"    │
    └───┬──────────────┘
        │
    ┌───┴──────┐
    │          │
 Cancel│       │Sign In
    │          │
    ▼          ▼
 Close    ┌─────────────────┐
          │ Navigate to:    │
          │ /SignInPage     │
          └─────────────────┘
```

## 5. Data Structure

```
┌────────────────────────────────────┐
│          AuthUser (in memory)      │
├────────────────────────────────────┤
│ - firebaseUser: User?              │  ← Firebase Auth User
│ - isStoreOwner: bool               │  ← Role info
│ - isAuthenticated: bool            │  ← Auth status
│ - userData: Map?                   │  ← User profile
│                                    │
│ Getters:                           │
│ - uid: String?                     │
│ - email: String?                   │
│ - displayName: String?             │
│ - photoUrl: String?                │
└────────────────────────────────────┘
         ▲
         │ Populated from
         │
    ┌────┴───────────────────────────┐
    │                                │
┌───▼──────────────────┐  ┌──────────▼─────────┐
│  Firebase Auth       │  │ Firestore Database │
├──────────────────────┤  ├────────────────────┤
│ - uid                │  │ User/              │
│ - email              │  │ {userId}/          │
│ - displayName        │  │   userName         │
│ - photoURL           │  │   email            │
│ - phoneNumber        │  │   photoUrl         │
│ - emailVerified      │  │   ...              │
└──────────────────────┘  │                    │
                          │ ChangeUser/        │
                          │ {userId}/          │
                          │   isStoreOwner     │
                          │   userId           │
                          └────────────────────┘
```

## 6. Provider Dependency Graph

```
┌─────────────────────────────────────────┐
│         authProvider                    │
│  StateNotifierProvider<AuthNotifier>    │
│  State: AsyncValue<AuthUser>            │
└────────────────┬──────────────────────┬─┘
                 │                      │
         ┌───────┴────────┐        ┌────▼───────────┐
         │                │        │                │
         ▼                ▼        ▼                ▼
  ┌────────────────┐ ┌─────────────────────┐ ┌────────────────┐
  │current          │ │isAuthenticated      │ │isStoreOwner    │
  │UserProvider     │ │Provider             │ │Provider        │
  │                 │ │                     │ │                │
  │Watches:         │ │Watches:             │ │Watches:        │
  │authProvider     │ │authProvider         │ │authProvider    │
  │                 │ │                     │ │                │
  │Returns:         │ │Returns:             │ │Returns:        │
  │AuthUser? (if    │ │bool (true if auth   │ │bool (true if   │
  │authenticated)   │ │user is logged in)   │ │store owner)    │
  └────────────────┘ └─────────────────────┘ └────────────────┘
         │                                          │
         │                      ┌──────────────────┤
         │                      │                  │
         ▼                      ▼                  ▼
    ┌─────────────────┐  ┌──────────────────┐ ┌─────────────────┐
    │isCustomerProvider│  │currentUserIdProv.│ │authGuards.dart  │
    │                 │  │                  │ │                 │
    │Combines:        │  │Returns: String?  │ │Uses providers   │
    │isAuthenticated  │  │(user UID)        │ │to protect routes│
    │+ !isStoreOwner  │  │                  │ │                 │
    └─────────────────┘  └──────────────────┘ └─────────────────┘
```

## 7. Widget Hierarchy

```
MyApp
├── GoRouter (with AuthRedirects)
│   ├── Route: /
│   ├── Route: /SignInPage
│   │   └── SignInPage
│   │       └── Contains sign-in logic
│   ├── Route: /RoleSelection
│   │   └── RoleSelectionScreen
│   │       └── _RoleCard (animated)
│   ├── Route: /UserAccount
│   │   └── UserAccountScreen
│   │       └── Uses AuthProvider
│   ├── Route: /CartScreen (protected)
│   │   └── AuthProtectedScreen (wrapper)
│   │       └── CartScreenV2
│   │           ├── Shows sign-in dialog if !authenticated
│   │           └── Contains _showSignInDialog()
│   └── ...
│
└── Observes: authProvider (globally)
    └── AuthNotifier listens to Firebase authStateChanges()
```

## 8. Error Recovery Flow

```
┌──────────────────────────────────┐
│  Error occurs during operation   │
│  (e.g., role switch, load user)  │
└────────────┬─────────────────────┘
             │
             ▼
    ┌──────────────────────┐
    │ Try-catch block      │
    │ catches exception    │
    └───────────┬──────────┘
                │
                ▼
     ┌────────────────────────┐
     │ State updated to:      │
     │ AsyncValue.error(e)    │
     └───────────┬────────────┘
                 │
                 ▼
     ┌────────────────────────┐
     │ Widget rebuilds with   │
     │ error state            │
     └───────────┬────────────┘
                 │
         ┌───────┴──────────┐
         │                  │
         ▼                  ▼
    ┌──────────────┐  ┌──────────────────┐
    │ Show Error   │  │ Show Error       │
    │ SnackBar     │  │ Screen with      │
    │              │  │ Retry button     │
    └────────────┬─┘  └────────┬─────────┘
                │              │
                └──────┬───────┘
                       │
                       ▼
            ┌──────────────────────┐
            │ User taps Retry      │
            │ (or retries action)  │
            └───────────┬──────────┘
                        │
                        ▼
               ┌─────────────────┐
               │ Operation       │
               │ retried         │
               └─────────────────┘
```

---

## Legend

```
┌──────┐  = Component/Screen/Function
└──────┘

┌──────────────┐
│ in memory    │  = Data in RAM
└──────────────┘

┌──────────────┐
│ Firestore DB │  = Data in database
└──────────────┘

┌──────────────┐
│ Firebase     │  = Firebase service
└──────────────┘

   ▼
   │  = Flow direction

   ┌─────┐
   │ X?  │  = Decision (if X is true)
   └─────┘
   /     \
```

---

**Note**: These diagrams represent the complete flow of the new authentication and role system. Use them as reference while implementing and debugging.
