# Onboarding Flow - Visual & Architecture Guide

## 🎨 User Journey Diagram

```
┌──────────────────────────────────────────────────────────────────┐
│                     ONBOARDING JOURNEY                           │
└──────────────────────────────────────────────────────────────────┘

                          USER STARTS APP
                                │
                                ↓
                    ┌───────────────────────┐
                    │  NOT AUTHENTICATED    │
                    │   (Show Sign In)      │
                    └───────────────────────┘
                                │
                    Click "Sign In" button
                                │
                                ↓
                    ┌───────────────────────┐
                    │  Google Auth Dialog   │
                    │  (User Authenticates)│
                    └───────────────────────┘
                                │ success
                                ↓
                    ┌───────────────────────┐
                    │ SIGNED IN             │
                    │ onboarding.stage =    │
                    │ OnboardingStage.      │
                    │   signedIn            │
                    └───────────────────────┘
                                │
            ref.watch(nextOnboardingRouteProvider)
                                │
                                ↓
                    ┌───────────────────────┐
                    │ ROLE SELECTION        │
                    │ [Store] [Customer]    │
                    └───────────────────────┘
                                │
                ┌───────────────┴───────────────┐
                │                               │
        SELECT STORE              SELECT CUSTOMER
        OWNER
                │                               │
                ↓                               ↓
        ┌───────────────────┐        ┌───────────────────┐
        │ BUSINESS SETUP    │        │ PROFILE SETUP     │
        │ · Name            │        │ · Full Name       │
        │ · Category        │        │ · Phone           │
        │ · Address         │        │ · Address         │
        │ · Phone           │        │ · Preferences     │
        │ · Hours           │        │ [Skip or Complete]│
        │ [Complete/Skip]   │        └───────────────────┘
        └───────────────────┘                 │
                │                             │
        OnboardingManager.                OnboardingManager.
        completeBusinessSetup()           completeProfileSetup()
                │                             │
                └───────────────┬─────────────┘
                                │
                    completeOnboarding()
                                │
                                ↓
                    ┌───────────────────────┐
                    │    HOME SCREEN (/)    │
                    │  Fully onboarded      │
                    │  Ready to use app     │
                    └───────────────────────┘
```

## 🏗️ Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                      RIVERPOD STATE LAYER                       │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐  │
│  │ onboardingProvider (StateNotifierProvider)             │  │
│  ├─────────────────────────────────────────────────────────┤  │
│  │ State: OnboardingState                                 │  │
│  │ ├─ stage: OnboardingStage enum                        │  │
│  │ ├─ isLoading: bool                                    │  │
│  │ ├─ errorMessage: String?                              │  │
│  │ └─ metadata: Map<String, dynamic>                     │  │
│  │                                                         │  │
│  │ Notifier: OnboardingNotifier                           │  │
│  │ ├─ startOnboarding()                                  │  │
│  │ ├─ selectRole(isStoreOwner)                           │  │
│  │ ├─ moveToBusinessSetup()                              │  │
│  │ ├─ moveToProfileSetup()                               │  │
│  │ ├─ completeOnboarding(finalData)                      │  │
│  │ ├─ setLoading(bool)                                   │  │
│  │ ├─ setError(String)                                   │  │
│  │ └─ reset()                                             │  │
│  └─────────────────────────────────────────────────────────┘  │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐  │
│  │ authProvider (StateNotifierProvider)                   │  │
│  ├─────────────────────────────────────────────────────────┤  │
│  │ State: AsyncValue<AuthUser>                            │  │
│  │ ├─ firebaseUser: User?                                 │  │
│  │ ├─ isAuthenticated: bool                               │  │
│  │ ├─ isStoreOwner: bool                                  │  │
│  │ └─ userData: Map<String, dynamic>?                     │  │
│  │                                                         │  │
│  │ Key Methods:                                            │  │
│  │ ├─ signInWithGoogle()                                  │  │
│  │ ├─ switchRole()                                        │  │
│  │ ├─ signOut()                                           │  │
│  │ └─ refresh()                                           │  │
│  └─────────────────────────────────────────────────────────┘  │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
                                │
                                │ provides state
                                ↓
┌─────────────────────────────────────────────────────────────────┐
│                   NAVIGATION ORCHESTRATION LAYER                │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  OnboardingManager (Helper Service)                            │
│  ├─ navigateToNextStep(context, ref) ← SMART NAVIGATION       │
│  │  └─ Determines next route based on current state           │
│  │                                                             │
│  ├─ selectRole(context, ref, isStoreOwner)                   │
│  │  └─ Updates provider → navigates to setup                 │
│  │                                                             │
│  ├─ completeBusinessSetup(context, ref, data)                │
│  │  └─ Saves data → navigates to home                        │
│  │                                                             │
│  ├─ completeProfileSetup(context, ref, data)                 │
│  │  └─ Saves data → navigates to home                        │
│  │                                                             │
│  ├─ skipSetup(context, ref)                                  │
│  │  └─ Complete onboarding → navigate to home                │
│  │                                                             │
│  ├─ goBack(context, ref)                                     │
│  │  └─ Navigate to previous screen                           │
│  │                                                             │
│  └─ reset(ref)                                               │
│     └─ Clear all onboarding state (on sign out)              │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
                                │
                                │ controls navigation
                                ↓
┌─────────────────────────────────────────────────────────────────┐
│                    SCREEN LAYER (UI)                            │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│  ┌──────────────────┐  ┌──────────────────┐  ┌─────────────┐  │
│  │  SignInPage      │  │ RoleSelection    │  │ Business    │  │
│  │  ────────────    │  │ ──────────────   │  │ Setup       │  │
│  │ • Google auth    │  │ • Store owner    │  │ ───────     │  │
│  │ • Error handling │  │ • Customer       │  │ • Form      │  │
│  │ • Loading state  │  │ • Back button    │  │ • Skip btn  │  │
│  └──────────────────┘  └──────────────────┘  └─────────────┘  │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │              ProfileSetup                                │  │
│  │              ──────────────                              │  │
│  │              • Form                                      │  │
│  │              • Skip button                               │  │
│  │              • Back navigation                           │  │
│  └──────────────────────────────────────────────────────────┘  │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

## 📊 State Transitions Diagram

```
OnboardingStage Transitions:

notStarted
    │
    ├─ User signs in
    ↓
signedIn
    │
    ├─ User selects role
    ↓
roleSelected
    │
    ├─ If isStoreOwner: true
    ├──→ businessSetup
    │       ├─ User completes business form
    │       └──→ completed
    │
    ├─ If isStoreOwner: false
    ├──→ profileSetup
    │       ├─ User completes profile form
    │       └──→ completed
    │
    └─ Both paths lead to home (/)
```

## 🔄 Data Flow During Onboarding

```
Step 1: SIGN IN
┌──────────────────────────────────────┐
│ User clicks "Sign In with Google"    │
└──────────────────────────────────────┘
                  ↓
         Google Authenticates
                  ↓
    ┌────────────────────────────────┐
    │ FirebaseAuth.currentUser ≠ null│
    └────────────────────────────────┘
                  ↓
    AuthProvider.signInWithGoogle()
                  ↓
    onboardingProvider.startOnboarding()
    (stage = OnboardingStage.signedIn)
                  ↓
    nextOnboardingRouteProvider
    → '/onboarding/role-selection'

─────────────────────────────────────────

Step 2: SELECT ROLE
┌──────────────────────────────────────┐
│ User clicks [Store Owner] or         │
│ [Customer]                           │
└──────────────────────────────────────┘
                  ↓
    OnboardingManager.selectRole()
                  ↓
    onboardingProvider.selectRole(isStoreOwner)
                  ↓
    metadata['isStoreOwner'] = true/false
    stage = OnboardingStage.roleSelected
                  ↓
    nextOnboardingRouteProvider determines:
    • isStoreOwner? → '/onboarding/business-setup'
    • !isStoreOwner? → '/onboarding/profile-setup'

─────────────────────────────────────────

Step 3: BUSINESS/PROFILE SETUP
┌──────────────────────────────────────┐
│ User fills form and clicks "Complete"│
└──────────────────────────────────────┘
                  ↓
    OnboardingManager.complete*Setup(
      context, ref,
      data: formData
    )
                  ↓
    onboardingProvider.completeOnboarding(
      finalData: formData
    )
                  ↓
    Merge finalData into metadata:
    metadata = {
      'isStoreOwner': true/false,
      'businessName': '...',
      'category': '...',
      ... all form fields
    }
                  ↓
    stage = OnboardingStage.completed
                  ↓
    context.go('/')
                  ↓
    ✅ HOME SCREEN - Onboarding complete!
```

## 🎯 Smart Navigation Logic

```
nextOnboardingRouteProvider logic:

if (stage == OnboardingStage.notStarted)
    → '/SignInPage'

if (stage == OnboardingStage.signedIn)
    → '/onboarding/role-selection'

if (stage == OnboardingStage.roleSelected)
    if (metadata['isStoreOwner'] == true)
        → '/onboarding/business-setup'
    else
        → '/onboarding/profile-setup'

if (stage == OnboardingStage.businessSetup)
    → '/onboarding/business-setup'

if (stage == OnboardingStage.profileSetup)
    → '/onboarding/profile-setup'

if (stage == OnboardingStage.completed)
    → '/'
```

## 📱 Widget Tree During Onboarding

```
MyApp
  │
  ├─ ProviderScope
  │   │
  │   ├─ authProvider ────────────────┐
  │   ├─ onboardingProvider ──────────┤
  │   └─ other providers             │
  │                                   │
  │       MaterialApp                 │
  │       └─ GoRouter                 │
  │           └─ routes               │
  │               ├─ / (home)         │
  │               ├─ /SignInPage ◄────┼─ navigateToNextStep()
  │               ├─ /onboarding/role-selection ◄──┤
  │               ├─ /onboarding/business-setup  ◄──┤
  │               ├─ /onboarding/profile-setup   ◄──┤
  │               └─ ... other routes │
  │                                   │
  │   Each screen watches:            │
  │   └─ onboardingProvider          │
  │   └─ authProvider                │
  │   └─ nextOnboardingRouteProvider │
  │                                   │
```

## 🔐 State Persistence

```
Onboarding metadata persists through all screens:

Sign In
    ↓
metadata = {}

After Role Selection
    ↓
metadata = {
  'isStoreOwner': true
}

After Business Form
    ↓
metadata = {
  'isStoreOwner': true,
  'businessName': 'My Shop',
  'category': 'Fashion',
  'city': 'Cairo',
  'phone': '+20...',
  'address': '...',
  ... all form data ...
}

Complete Onboarding
    ↓
All metadata data is available for final processing
```

## 🧪 Test Scenarios

### Scenario 1: Fresh User Store Owner Path

```
notStarted → signedIn → roleSelected → businessSetup → completed → home
```

### Scenario 2: Fresh User Customer Path

```
notStarted → signedIn → roleSelected → profileSetup → completed → home
```

### Scenario 3: User Skips Setup

```
notStarted → signedIn → roleSelected → (skip) → completed → home
```

### Scenario 4: User Goes Back

```
roleSelected → signedIn (goBack) → /SignInPage
```

### Scenario 5: Sign Out & Back In

```
completed → reset() → notStarted
```

---

**This architecture ensures**:
✅ Clear state tracking
✅ Predictable navigation
✅ Easy to debug
✅ Simple to extend
✅ Smooth UX
