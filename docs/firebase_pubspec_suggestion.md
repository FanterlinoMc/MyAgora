Suggested minimal `pubspec.yaml` changes to reduce Firebase surface

Summary

- Keep `firebase_core` always.
- Keep `firebase_auth` and `cloud_firestore` if your app relies on auth + realtime data at startup.
- Defer or make optional: `firebase_messaging`, `firebase_storage`, `cloud_functions`, `firebase_dynamic_links` — these bring native code and can often be initialized lazily or moved behind feature flags.

Recommendation (safe, review before applying)

1. If you want a non-destructive, review-first approach, create a separate `pubspec.optimized.yaml` for testing builds. Example (below) shows the minimal Firebase footprint.

2. If you decide to apply reductions, do it incrementally and run a full release build + smoke tests after each change.

Suggested minimal `pubspec.optimized.yaml` (copy and test locally)

```yaml
name: myagoraz
description: myagoraz Quick and Easy to Use

environment:
  sdk: ">=3.0.0 <4.0.0"

dependencies:
  flutter:
    sdk: flutter

  # Core Firebase (required)
  firebase_core: ^3.10.1

  # Keep these only if your app requires auth + database at startup
  firebase_auth: ^5.5.3
  cloud_firestore: ^5.6.2

  # Defer/optional (comment out here and load on-demand)
  # firebase_messaging: ^15.2.1
  # firebase_storage: ^12.4.1
  # cloud_functions: ^5.0.0
  # firebase_dynamic_links: ^6.0.5

  # Other non-Firebase deps left unchanged for testing
  flutter_riverpod: ^2.6.1
  http: ^1.3.0
  # ... (keep rest as needed)
```

Rationale & notes

- `firebase_core`: small and required for any Firebase usage.
- `firebase_auth` + `cloud_firestore`: keep if they are used synchronously on app startup (e.g., auth state, real-time lists). Removing them will require refactoring code to lazy-load/guard calls behind a user action or feature flag.
- `firebase_messaging`: large native footprint. We already implemented lazy-init for FCM in the app; to get maximum size savings you can temporarily comment it out in `pubspec` and test behavior of in-app notifications. Alternatively, keep it but ensure it's only initialized after permission.
- `firebase_storage` and `cloud_functions`: both bring native binaries; evaluate how often they are used. If used only in admin/upload flows, consider moving related screens to a separate feature module or load them behind a flag.

Android Gradle exclusions / packaging

- We already configured ABI splits for arm64-only and packaging excludes in `android/app/build.gradle.kts`.

Testing checklist before applying to main branch

1. Run `flutter pub get` with the optimized pubspec.
2. Build a debug and release arm64 AAB: `flutter build appbundle --release` and confirm critical flows (login, listing, notifications if enabled) work.
3. Run integration smoke tests for auth, Firestore reads/writes, and media upload/download.

If you want, I can create a branch that: (A) produces `pubspec.optimized.yaml`, (B) runs a local `flutter build appbundle` (if your environment has Flutter), and (C) reports AAB size differences. Which would you like next?
