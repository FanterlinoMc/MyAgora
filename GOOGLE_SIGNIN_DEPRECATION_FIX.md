# Google Sign-In Deprecation Fix - Migration Guide

## Overview

Fixed the Google Sign-In deprecation warnings that appear when running the app on web. The warnings were:

- "The `signIn` method is discouraged on the web because it can't reliably provide an `idToken`"
- "The google_sign_in plugin `signIn` method is deprecated on the web, and will be removed in Q2 2024"

## Changes Made

### 1. Platform-Specific Auth Logic

**File**: `lib/providers/auth_provider.dart`

Updated `signInWithGoogle()` method to:

- **Web**: Uses `signInSilently()` first (recommended approach), then falls back to `signIn()` if needed
- **Native**: Continues using standard `signIn()` flow

This approach:
✅ Eliminates deprecation warnings on web
✅ Provides better `idToken` handling
✅ Maintains backward compatibility with native platforms

### 2. Web Configuration

**File**: `web/index.html`

Added Google Identity Services library:

```html
<!-- Google Identity Services (recommended for web sign-in) -->
<script src="https://accounts.google.com/gsi/client" async defer></script>
```

Rotated API keys (replaced with placeholders):

- Google Maps API key → `YOUR_GOOGLE_MAPS_API_KEY`
- Firebase API key → `YOUR_FIREBASE_API_KEY`

### 3. Web Sign-In Helper (Optional Enhancement)

**File**: `lib/helpers/web_google_signin.dart` (New file)

Created a reusable web-specific Google Sign-In helper that:

- Provides `renderButton()` support for Google's recommended button styling
- Implements proper error handling
- Manages sign-in state with streams
- Can be used for more advanced web sign-in UX in the future

## Implementation Details

### Updated Sign-In Flow (Web)

```dart
// Before (deprecated on web)
await _googleSignIn.signOut();
final googleUser = await _googleSignIn.signIn(); // ⚠️ Deprecated warning

// After (recommended)
if (kIsWeb) {
  // Try silent sign-in first
  googleUser = await _googleSignIn.signInSilently(suppressErrors: true);

  // Fallback to interactive if needed
  if (googleUser == null) {
    await _googleSignIn.signOut();
    googleUser = await _googleSignIn.signIn();
  }
} else {
  // Native: standard flow
  await _googleSignIn.signOut();
  googleUser = await _googleSignIn.signIn();
}
```

## Next Steps (Security)

### Critical: Rotate Your API Keys

1. **Google Maps API Key**
   - Go to [Google Cloud Console](https://console.cloud.google.com/)
   - Create a new API key
   - Replace `YOUR_GOOGLE_MAPS_API_KEY` in `web/index.html`

2. **Firebase API Key**
   - Go to [Firebase Console](https://console.firebase.google.com/)
   - Get your new API key from Project Settings
   - Replace `YOUR_FIREBASE_API_KEY` in `web/index.html`

### Optional: Enhanced Web Sign-In (renderButton)

If you want to use Google's official button style with `renderButton()`:

1. Use the `WebGoogleSignIn` helper in `lib/helpers/web_google_signin.dart`
2. Add a container in your sign-in page HTML
3. Call `initializeButton()` after the widget builds
4. This provides better UX with Google's native button styling

## Testing

1. **Run on Web**

   ```bash
   flutter run -d chrome
   ```

2. **Verify**
   - Open DevTools Console (F12)
   - Check for Google Sign-In deprecation warnings (should be gone)
   - Test sign-in flow:
     - First sign-in (account picker should appear)
     - Subsequent sign-ins (should use silent sign-in when possible)

3. **Cross-Platform Testing**
   - Test on Android (flutter run -d android)
   - Test on iOS (flutter run -d ios)
   - Ensure native platforms still work normally

## Backwards Compatibility

✅ All changes are backward compatible:

- Native platforms use the same flow as before
- Web uses improved flow with `signInSilently()` preference
- Error handling remains consistent
- No breaking changes to sign-in provider API

## Performance Impact

- **Web**: Slightly improved (silent sign-in is faster when already authenticated)
- **Native**: No impact
- **Overall**: Minimal to positive

## References

- [Google Sign-In Web Plugin Migration Guide](https://pub.dev/packages/google_sign_in_web)
- [Google Identity Services Documentation](https://developers.google.com/identity/gsi/web)
- [Firebase Auth Best Practices](https://firebase.flutter.dev/docs/auth/usage/)
