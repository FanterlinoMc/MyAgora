# App Lifecycle - Visual Architecture & System Diagrams

## 1. Complete System Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           MYAGORAZ APP LIFECYCLE                             │
└─────────────────────────────────────────────────────────────────────────────┘

┌──────────────────┐         ┌──────────────────────┐         ┌──────────────┐
│   UI LAYER       │◄────────┤  STATE MANAGEMENT    │────────►│ DATA LAYER   │
└──────────────────┘         └──────────────────────┘         └──────────────┘
        │                             │                              │
        ├─ SignInPage                ├─ AppLifecycleProvider        ├─ Firebase Auth
        ├─ UserFormPage             ├─ UserProvider                 └─ Firestore
        ├─ UserProfile              └─ Other Providers
        └─ EditProfilePage

        ▼
┌──────────────────┐         ┌──────────────────────┐         ┌──────────────┐
│  NAVIGATION      │◄────────┤  ROUTE GUARDS        │────────►│  SERVICES    │
└──────────────────┘         └──────────────────────┘         └──────────────┘
        │                             │                              │
        ├─ /SignInPage              ├─ AppRouteGuard               ├─ FirestoreService
        ├─ /user-form               └─ Navigation Observer        └─ FirebaseService
        ├─ /FreeUser
        └─ /edit-profile
```

## 2. Data Flow Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                      USER JOURNEY DATA FLOW                          │
└─────────────────────────────────────────────────────────────────────┘

                           ┌──────────────┐
                           │   App Start  │
                           └────────┬─────┘
                                    │
                    ┌───────────────▼───────────────┐
                    │  Check Firebase Auth Status   │
                    └────┬──────────────────┬───────┘
                         │                  │
                    NOT AUTH          AUTHENTICATED
                         │                  │
                    ┌────▼──────┐      ┌──▼──────────────┐
                    │ SignInPage │      │  Check Firestore│
                    └────┬──────┘      │ hasCompleted... │
                         │            │   Profile       │
                    ┌────▼──────┐      └──┬─────┬────────┘
                    │Credentials│         │     │
                    │  Entered  │      FALSE   TRUE
                    └────┬──────┘         │     │
                         │          ┌─────▼─┐  │
                    ┌────▼──────────┤UserForm   │
                    │                │  Page   │
                    │  Firebase Auth │         │
                    │  User Created  └────┬────┘
                    │                     │
                    │            ┌────────▼────────┐
                    │            │  User Fills     │
                    │            │  Form & Submit  │
                    │            └────────┬────────┘
                    │                     │
                    │            ┌────────▼────────────┐
                    │            │  Save to Firestore  │
                    │            │  hasCompleted=true  │
                    │            └────────┬────────────┘
                    │                     │
                    │            ┌────────▼────────────┐
                    │            │  Update AppLifecycle│
                    │            │  completeUserForm() │
                    │            └────────┬────────────┘
                    │                     │
                    └────┬────────────────┤
                         │                │
                    ┌────▼────────────────▼────┐
                    │    Navigate to Profile    │
                    │     /FreeUser Route       │
                    └────┬─────────────────────┘
                         │
                    ┌────▼──────────────┐
                    │  Full App Access  │
                    │  User Unlocked    │
                    └───────────────────┘
```

## 3. State Management Flow

```
┌──────────────────────────────────────────────────────────────┐
│            RIVERPOD STATE MANAGEMENT ARCHITECTURE             │
└──────────────────────────────────────────────────────────────┘

                    ┌─────────────────────┐
                    │ AppLifecycleProvider│
                    │  (StateNotifier)    │
                    └──────────┬──────────┘
                               │
                    ┌──────────▼──────────┐
                    │   AppLifecycleState │
                    │                     │
                    │ • isAuthenticated   │
                    │ • hasFilledUserInfo │
                    │ • firebaseUser      │
                    │ • userData          │
                    │ • currentScreen     │
                    └──────────┬──────────┘
                               │
                ┌──────────────┼──────────────┐
                │              │              │
                ▼              ▼              ▼
           ┌─────────┐  ┌──────────┐  ┌──────────────┐
           │ Computed│  │ Notifier │  │ Listener     │
           │ Properties  │ Methods │  │ (Auth Changes)
           │              │              │
           │• Trapped     │• complete... │
           │• ShouldShow  │• updateScreen│
           │• Redirects   │• signOut     │
           └─────────┘  └──────────┘  └──────────────┘


                    ┌──────────────────┐
                    │   UserProvider   │
                    │ (StateNotifier)  │
                    └────────┬─────────┘
                             │
                    ┌────────▼────────┐
                    │  UserModel?     │
                    │  (Nullable)     │
                    │                 │
                    │• uid            │
                    │• name           │
                    │• email          │
                    │• phone          │
                    │• address        │
                    │• bio            │
                    │• photoUrl       │
                    └────────┬────────┘
                             │
                    ┌────────▼────────┐
                    │ Notifier Methods│
                    │                 │
                    │• updateUser()   │
                    │• setUser()      │
                    │• clearUser()    │
                    └─────────────────┘
```

## 4. Navigation State Machine

```
┌────────────────────────────────────────────────────────────────┐
│           NAVIGATION STATE TRANSITIONS                          │
└────────────────────────────────────────────────────────────────┘

                    START
                     │
                     ▼
        ┌────────────────────────┐
        │   Check Auth State     │
        │ (Firebase Auth)        │
        └────┬──────────────┬────┘
             │              │
          [NO]          [YES]
             │              │
             ▼              ▼
        [SIGNED_OUT]    [SIGNED_IN]
             │              │
             │         ┌────▼──────────┐
             │         │ Check Firestore│
             │         │ for profile    │
             │         └────┬────────┬──┘
             │             │        │
             │          [NO]       [YES]
             │             │        │
             ▼             ▼        ▼
      ┌──────────┐   ┌─────────┐ ┌─────────┐
      │SIGN_IN_  │   │ONBOARDING  │UNLOCKED │
      │STATE     │   │STATE       │STATE    │
      │          │   │            │         │
      │/SignIn   │   │/user-form  │/FreeUser│
      │Page      │   │(Trapped)   │& other  │
      └────┬─────┘   └──┬──────┬──┘ routes  │
           │            │      │            │
           │    [Complete │    │            │
           │     Form]    │    │            │
           │            │      │            │
           │    ┌───────▼──┐   │            │
           │    │Save to FS│   │            │
           │    │Update    │   │            │
           │    │Provider  │   │            │
           │    └───────┬──┘   │            │
           │            │      │            │
           │    ┌───────▼──────────┐       │
           │    │ Transition to    │       │
           │    │ UNLOCKED State   │       │
           │    └─────────┬────────┘       │
           │              │                │
           └──────────────┼────────────────┘
                          │
                    ┌─────▼──────┐
                    │  Full App  │
                    │  Access    │
                    └────────────┘

Legend:
[State] = System State
/route = Navigation Route
User actions shown in [brackets]
```

## 5. Component Interaction Diagram

```
┌──────────────────────────────────────────────────────────────────────┐
│                   COMPONENT INTERACTION FLOW                          │
└──────────────────────────────────────────────────────────────────────┘

┌───────────────┐         ┌──────────────────┐         ┌──────────────┐
│  SignInPage   │         │  UserFormPage    │         │ UserProfile  │
│  (UI Component)         │  (UI Component)  │         │(UI Component)│
└────────┬──────┘         └────────┬─────────┘         └──────┬───────┘
         │                         │                          │
         │ [Sign In]              │ [Fill Form]             │ [View Profile]
         │                         │                          │
         ├────────┬────────────────┼──────────┬───────────────┤
         │        │                │          │               │
         │        ▼                │          ▼               │
         │   ┌─────────────┐      │    ┌────────────┐        │
         │   │Firebase Auth│      │    │ Validators │        │
         │   │             │      │    │            │        │
         │   │• Create user│      │    │• Required  │        │
         │   │• Sign in    │      │    │• Email fmt │        │
         │   │• Get token  │      │    │• Phone fmt │        │
         │   └─────────────┘      │    └────────────┘        │
         │        │                │          │               │
         │        │   ┌────────────┼──────────┤               │
         │        │   │            │          │               │
         │        │   ▼            │          ▼               │
         │        ├──────────────┐ │    ┌──────────────┐      │
         │        │AppLifecycle  │ │    │FirestoreService
         │        │Provider      │ │    │              │      │
         │        │              │ │    │• Save data   │      │
         │        │• isAuth=true │ │    │• Get user    │      │
         │        │• Trigger     │ │    │• Update prof │      │
         │        │  redirect    │ │    │• Check cmpl. │      │
         │        └──────┬───────┘ │    └──────┬───────┘      │
         │               │         │           │               │
         │               │         │    ┌──────▼────────┐      │
         │               │         │    │  Firestore    │      │
         │               │         │    │  Database     │      │
         │               │         │    │               │      │
         │               │         │    │  users/       │      │
         │               │         │    │  {uid}/       │      │
         │               │         │    │  - name       │      │
         │               │         │    │  - email      │      │
         │               │         │    │  - phone      │      │
         │               │         │    │  - address    │      │
         │               │         │    │  - bio        │      │
         │               │         │    │  - completed  │      │
         │               │         │    │  - timestamp  │      │
         │               │         │    └──────┬────────┘      │
         │               │         │           │               │
         │               │         └───────┬───┘               │
         │               │                 │                   │
         │    ┌──────────┴──────────┐      │   ┌──────────────┤
         │    │                     │      │   │              │
         │    ▼                     ▼      ▼   ▼              │
         │  ┌──────────────────────────────────────┐          │
         │  │    AppRouteGuard                     │          │
         │  │    (Navigation Validation)           │          │
         │  │                                      │          │
         │  │ • Intercepts all navigation          │          │
         │  │ • Checks authentication state        │          │
         │  │ • Checks onboarding completion       │          │
         │  │ • Redirects if rules violated        │          │
         │  │ • Traps in form if needed            │          │
         │  └──────────────────────────────────────┘          │
         │                     │                               │
         │                     ▼                               │
         │            ┌──────────────────┐                     │
         │            │  GoRouter Config │                     │
         │            │  (Routes Updated)│                     │
         │            │                  │                     │
         │            │  Navigation      │                     │
         │            │  Allowed/Blocked │                     │
         │            └──────────────────┘                     │
         │                     │                               │
         └─────────────────────┼───────────────────────────────┘
                               │
                          ┌────▼────┐
                          │ Show UI  │
                          │ Or Error │
                          └──────────┘
```

## 6. Data Persistence Flow

```
┌──────────────────────────────────────────────────────────────┐
│             DATA PERSISTENCE ARCHITECTURE                     │
└──────────────────────────────────────────────────────────────┘

User Input (UI)
    │
    ▼
┌─────────────────────────────┐
│  Form Validation            │
│  • Required fields check    │
│  • Format validation        │
│  • Length validation        │
└────────────┬────────────────┘
             │
         [VALID]
             │
             ▼
┌─────────────────────────────────────┐
│  Prepare Data for Persistence       │
│  • Trim whitespace                  │
│  • Normalize formats                │
│  • Add metadata (timestamps)        │
└────────────┬────────────────────────┘
             │
             ▼
┌─────────────────────────────────────┐     ┌──────────────────┐
│  Save to Firestore                  │────►│  Network Check   │
│  • /users/{uid} document            │     │  • Connection ok?│
│  • Set fields                       │     │  • Retry logic   │
│  • Update timestamps                │     └──────────────────┘
└────────────┬────────────────────────┘
             │
         [SUCCESS]
             │
             ▼
┌─────────────────────────────────────┐
│  Update Local State                 │
│  • AppLifecycleProvider             │
│  • UserProvider                     │
│  • Mark as complete                 │
└────────────┬────────────────────────┘
             │
             ▼
┌─────────────────────────────────────┐
│  Enable Full App Access             │
│  • Unlock all routes                │
│  • Show user profile                │
│  • Remove onboarding restrictions   │
└─────────────────────────────────────┘

Return Flow (Loading User):

Firebase Auth
    │
    ▼
┌──────────────────────┐
│ User Authenticated?  │
└──┬──────────────┬────┘
   │              │
  NO             YES
   │              │
   │              ▼
   │         ┌──────────────────────────┐
   │         │ Fetch from Firestore     │
   │         │ /users/{uid}             │
   │         └──────────┬───────────────┘
   │                    │
   │         ┌──────────▼──────────┐
   │         │ Check hasCompleted  │
   │         │ Profile field       │
   │         └──────┬──────┬───────┘
   │              FALSE   TRUE
   │                │      │
   │         ┌──────▼──┐   ▼
   │         │Trap in  │┌────────┐
   │         │Form     ││Unlock  │
   │         │         ││App     │
   │         └────────┘└────────┘
   │              │       │
   └──────┬───────┴───────┘
          │
          ▼
    Set AppLifecycleState
    Trigger navigation
    Show appropriate UI
```

## 7. Error Handling Flow

```
┌────────────────────────────────────────────────────────┐
│           ERROR HANDLING & RECOVERY                     │
└────────────────────────────────────────────────────────┘

Operation Attempted
        │
        ▼
┌──────────────────────┐
│  Try/Catch Block     │
│  Execute Operation   │
└──┬───────────────┬───┘
   │               │
SUCCESS         ERROR
   │               │
   │               ▼
   │          ┌──────────────────────┐
   │          │  Identify Error Type  │
   │          │  (Category)          │
   │          └──┬──┬──┬──┬──┬───────┘
   │             │  │  │  │  │
   │        ┌────┘  │  │  │  └──────────┐
   │        │       │  │  │             │
   │        ▼       ▼  ▼  ▼             ▼
   │    [Network] [Auth][Validation][Not Found][Permission]
   │        │       │  │  │             │
   │        └───┬───┤  │  │             │
   │            │   │  │  │             │
   │        ┌───▼───▼──▼──▼─────────────▼──┐
   │        │   Handle Specific Error      │
   │        │   • User-friendly message   │
   │        │   • Retry logic             │
   │        │   • Fallback action         │
   │        └───┬──────────────────────────┘
   │            │
   │        ┌───▼──────────────────┐
   │        │ Show Error to User   │
   │        │ • SnackBar           │
   │        │ • Dialog             │
   │        │ • Inline message     │
   │        └───┬──────────────────┘
   │            │
   │        ┌───▼──────────────────┐
   │        │ Recovery Options     │
   │        │ • Retry button       │
   │        │ • Navigate back      │
   │        │ • Go to help         │
   │        └──────────────────────┘
   │
   └────────┬─────────────────────┐
            │                     │
            ▼                     ▼
        Continue          Log & Analyze
        Operation         (Dev tools)
```

## 8. Lifecycle Sequence Diagram

```
┌──────────────────────────────────────────────────────────────┐
│          USER JOURNEY - SEQUENCE DIAGRAM                      │
└──────────────────────────────────────────────────────────────┘

Time
  │
  ▼
┌──────────────────────────────────────────────────────────────┐
│ T0: App Start                                                 │
│                                                               │
│ main.dart                                                    │
│ └─ Initialize Firebase                                       │
│ └─ Initialize Providers                                      │
│ └─ Run App                                                   │
└───────────────────────────┬────────────────────────────────┘
                            │
                            ▼
┌──────────────────────────────────────────────────────────────┐
│ T1: Check Authentication                                     │
│                                                               │
│ AppLifecycleProvider                                         │
│ └─ Listen to Firebase Auth changes                           │
│    ├─ User = null → Show SignInPage                          │
│    └─ User != null → Check Firestore                        │
└───────────────────────────┬────────────────────────────────┘
                            │
                            ▼
┌──────────────────────────────────────────────────────────────┐
│ T2: User Not Authenticated (Case 1)                          │
│                                                               │
│ SignInPage                                                   │
│ └─ User enters credentials                                   │
│ └─ Firebase Auth validates                                   │
│ └─ User created in Firebase                                  │
│ └─ AppLifecycleProvider notified                             │
│    └─ isAuthenticated = true                                │
│    └─ Redirect to /user-form                                │
└───────────────────────────┬────────────────────────────────┘
                            │
                            ▼
┌──────────────────────────────────────────────────────────────┐
│ T3: Onboarding Flow                                          │
│                                                               │
│ UserFormPage                                                 │
│ └─ User fills form (name, email, phone, etc)               │
│ └─ Validation performed                                      │
│ └─ Form submitted                                            │
│    ├─ Save to Firestore /users/{uid}                        │
│    │  └─ hasCompletedProfile = true                         │
│    ├─ Update AppLifecycleProvider                            │
│    │  └─ hasFilledUserInfo = true                           │
│    ├─ Update UserProvider                                    │
│    │  └─ Store user data locally                            │
│    └─ Navigate to /FreeUser                                 │
└───────────────────────────┬────────────────────────────────┘
                            │
                            ▼
┌──────────────────────────────────────────────────────────────┐
│ T4: User Profile View                                        │
│                                                               │
│ UserProfile (/FreeUser)                                      │
│ └─ Display user information                                  │
│ └─ Show edit button                                          │
│ └─ Show other app features                                   │
│ └─ Full app access enabled                                   │
└───────────────────────────┬────────────────────────────────┘
                            │
                            ├─────────────────────┐
                            │                     │
                            ▼                     ▼
┌──────────────────────────┐          ┌──────────────────────────┐
│ T5a: Continue Shopping   │          │ T5b: Edit Profile       │
│                          │          │                          │
│ User browses app        │          │ Click Edit button       │
│ Full access             │          │                          │
│ No restrictions         │          │ EditProfilePage         │
└──────────────────────────┘          │ └─ Pre-fill form        │
                                      │ └─ User makes changes   │
                                      │ └─ Submit               │
                                      │    ├─ Save to Firestore │
                                      │    ├─ Update providers  │
                                      │    └─ Return to profile │
                                      └──────────────────────────┘

┌──────────────────────────────────────────────────────────────┐
│ T2: User Already Authenticated (Case 2)                      │
│                                                               │
│ AppLifecycleProvider                                         │
│ └─ Fetch user from Firestore                                │
│    ├─ hasCompletedProfile = true → Skip form, go to profile │
│    └─ hasCompletedProfile = false → Trap in form            │
│       └─ Show UserFormPage                                   │
│       └─ User must complete before accessing app             │
└──────────────────────────────────────────────────────────────┘
```

## 9. Permission & Access Matrix

```
┌──────────────────────────────────────────────────────────────┐
│             USER ACCESS & PERMISSIONS MATRIX                 │
└──────────────────────────────────────────────────────────────┘

                  Not Auth  Auth+Incomplete  Auth+Complete
                  ────────  ───────────────  ─────────────
/SignInPage       ✓ Access   ✓ Access        ✓ Access
/user-form        ✗ Blocked  ✓ Access        ✗ Blocked
/FreeUser         ✗ Blocked  ✗ Blocked       ✓ Access
/edit-profile     ✗ Blocked  ✗ Blocked       ✓ Access
/CartPage         ✗ Blocked  ✗ Blocked       ✓ Access
/Categories       ✗ Blocked  ✗ Blocked       ✓ Access
/SearchScreen     ✗ Blocked  ✗ Blocked       ✓ Access
Other Routes      ✗ Blocked  ✗ Blocked       ✓ Access

✓ = User can access
✗ = User blocked, redirected
```

---

**Diagram Version**: 1.0
**Created**: 2024
**Last Updated**: 2024
**Status**: Complete Reference Documentation
