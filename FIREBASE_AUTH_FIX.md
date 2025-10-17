# Firebase Auth Domain Authorization Fix

## Current Issue
The error `firebase_auth/unauthorized-domain` occurs because the current domain is not authorized in your Firebase project settings.

## Steps to Fix

### 1. Firebase Console Configuration
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: `cloudestores`
3. Go to **Authentication** → **Settings** → **Authorized domains**
4. Add the following domains:
   - `localhost` (for local development)
   - `127.0.0.1` (for local development)
   - `cloudestores.com` (your production domain)
   - `cloudestores.firebaseapp.com` (Firebase hosting domain)
   - Any other domains where you'll deploy the app

### 2. Google Cloud Console Configuration
1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Select your project: `cloudestores`
3. Go to **APIs & Services** → **Credentials**
4. Find your OAuth 2.0 Client ID: `282936097128-4l1fid3ck7t4pq1f39csj4no2du78tfn.apps.googleusercontent.com`
5. Click **Edit**
6. Add authorized JavaScript origins:
   - `http://localhost:3000` (for local development)
   - `http://localhost:5000` (for local development)
   - `https://cloudestores.com` (production)
   - `https://cloudestores.firebaseapp.com` (Firebase hosting)
7. Add authorized redirect URIs:
   - `https://cloudestores.firebaseapp.com/__/auth/handler`
   - `https://cloudestores.com/__/auth/handler`

### 3. Code Changes Made
- ✅ Fixed Firebase options to match web/index.html configuration
- ✅ Added better error handling for unauthorized domain
- ✅ Added redirect result handler for fallback authentication
- ✅ Improved error messages for users

### 4. Testing
After making the console changes:
1. Clear browser cache and cookies
2. Try signing in again
3. If still failing, check browser console for specific error codes

### 5. Alternative: Use Firebase Hosting
If domain authorization continues to be problematic, consider deploying to Firebase Hosting:
```bash
firebase deploy --only hosting
```
This will give you a `cloudestores.firebaseapp.com` domain that's automatically authorized.

## Current Configuration
- **Project ID**: `cloudestores`
- **Auth Domain**: `cloudestores.firebaseapp.com`
- **Web App ID**: `1:282936097128:web:e99511957a469d16b63edd`
- **Client ID**: `282936097128-4l1fid3ck7t4pq1f39csj4no2du78tfn.apps.googleusercontent.com`
