# Onboarding Flow verification Checklist

## 1. Prerequisites
- Clean install or clear app data to ensure fresh state.
- Use a test Google account.

## 2. Authentication
- [ ] Launch app.
- [ ] Verify `AppGate` shows `SignInPage`.
- [ ] Sign in with Google.
- [ ] Verify navigation to `RoleSelectionScreen` (if new user).

## 3. Role Selection
- [ ] Verify `RoleSelectionScreen` is displayed with "Customer" and "Store Owner" cards.
- [ ] Select "Customer".
- [ ] Click "Continue".
- [ ] Verify:
    - Loading indicator on button.
    - Snackbar "Customer role selected".
    - Navigation to `UserProfileForm`.
    - **Firestore Verification**: manually check Firestore console:
        - `User/{uid}` should exist.
        - `User/{uid}/role` should be 'customer'.
        - `ChangeUser/{uid}/isStoreOwner` should be `false`.

## 4. Profile Setup (Web/Mobile)
- [ ] Verify `UserProfileForm` is displayed.
- [ ] Verify Name and Phone are pre-filled (if available from Google Auth/previous session).
- [ ] Enter/Edit Name and Phone.
- [ ] Pick a profile image.
- [ ] Click "Save Profile".
- [ ] Verify:
    - Loading state.
    - Snackbar "Profile saved successfully!".
    - Navigation to `MyTab` (Main App).
    - **Firestore Verification**:
        - `User/{uid}/userName` updated.
        - `User/{uid}/phone` updated.
        - `User/{uid}/profileCompleted` is `true`.
        - `User/{uid}/photoUrl` is set.

## 5. Resumability & Edge Cases
- [ ] **Kill App at Role Selection**:
    - Sign in -> Kill app -> Relaunch.
    - Should open `RoleSelectionScreen`.
- [ ] **Kill App at Profile Setup**:
    - Select Role -> Kill app -> Relaunch.
    - Should open `UserProfileForm`.
    - Role should NOT be lost (check Firestore).
- [ ] **Logout**:
    - Go to Profile -> Logout.
    - Should show `SignInPage`.

## 6. Role Switching (If allowed)
- [ ] If existing user, verify if `RoleSelectionScreen` can be accessed from Settings (if implemented in future).
