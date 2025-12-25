<!-- Copilot / AI agent instructions for clowdstores -->

# Quick Orientation for AI Coding Agents

This file contains concise, actionable knowledge to help an AI become productive in this repository.

- **Big picture**: This is a Flutter app (multi-platform: Android / iOS / web / windows) with backend Firebase Cloud Functions under `functions/`. The Flutter entrypoint is [lib/main.dart](lib/main.dart). State management uses `flutter_riverpod` with per-feature providers in `lib/providers/`.

- **Major components**:

  - App shell + routing: [lib/main.dart](lib/main.dart) and `helpers/router.dart` (MaterialApp.router).
  - State: Riverpod providers in `lib/providers/` (e.g., `language_provider`, `theme_provider`, `user_provider`).
  - Long-lived side-effects / utilities: `lib/services/` — e.g., `firebase_service.dart`, `user_interaction_service.dart`, and several video optimization services (`optimized_video_player`, `robust_video_player`, prefetch/cache services).
  - Native / cloud integration: `android/`, `ios/`, `windows/`, and `functions/index.js` (Firebase functions).

- **Why things are structured this way**: Services under `lib/services/` are used as singletons or managers initialized early (see `FirebaseService.initialize()` in [lib/services/firebase_service.dart](lib/services/firebase_service.dart)). Providers keep UI reactive and decoupled from side-effects.

- **Key files to inspect for context**:

  - [lib/main.dart](lib/main.dart) — app startup sequence (ErrorHandler, Firebase init, LocalNotificationService, ProviderScope).
  - [lib/services/firebase_service.dart](lib/services/firebase_service.dart) — robust Firebase init pattern (guards against duplicate initialization).
  - [functions/index.js](functions/index.js) — cloud functions and expectations for Firestore structure and FCM usage.
  - `lib/services/*video*` — video caching, prefetch, and controller-management patterns (careful with performance-sensitive changes).

- **Developer workflows / commands**

  - Install deps: `flutter pub get` (root) and `cd functions && npm install` for cloud functions.
  - Run locally (Flutter): `flutter run -d <device>` or `flutter run -d chrome` for web.
  - Build releases:
    - Android: `flutter build apk` or `flutter build appbundle`.
    - iOS: `flutter build ios` (CI: use `--no-codesign` where appropriate).
    - Web: `flutter build web`.
  - Functions deploy: `cd functions && firebase deploy --only functions` (ensure Firebase CLI logged in / project set).
  - Static analysis & tests: `dart analyze` / `flutter analyze` and `flutter test`.
  - VS Code task: There is a Windows build task named `build` (msbuild) visible in the workspace tasks — use Run Task → `build` for native/windows build flows.

- **Project-specific conventions & patterns**

  - Providers are feature-scoped (one file per provider in `lib/providers/`). Look for `*Provider` names and `ref.watch(...)` or `ref.read(...)` usage.
  - Services often provide `initialize()` and `reset()` patterns; initialize in app startup (`main`) and avoid duplicate init by using provided guards.
  - Error handling: `helpers/error_handler.dart` and `ErrorHandler.initialize()` are used globally; UI-level errors are routed through `ErrorWidget.builder` in [lib/main.dart](lib/main.dart).
  - Localization: `l10n/` and `l10n/app_localizations.dart` used; supported locales include English and Arabic.
  - Video playback: multiple optimized player implementations exist (e.g., `performance_optimized_video_player.dart`, `robust_video_player.dart`). Changes to video code should preserve prefetch/cache hooks and consider mobile vs web autoplay/user-interaction logic (`UserInteractionService`).
  - Firebase config is generated into `lib/firebase_options.dart` — do not manually edit; use FlutterFire CLI to regenerate.

- **Integration points / external deps to note**

  - Firebase (core, auth, firestore, messaging) — see `lib/services/firebase_service.dart` and `functions/index.js`.
  - Native Android keystore: `android/key.properties` and project `key.properties` files — treat secrets carefully.
  - Video and platform plugins live under `pubspec.yaml` and native folders — changes may require native rebuilds.

- **Editing guidance & examples**

  - When adding global initialization, prefer placing it in `main()` before `runApp()` and follow existing guard patterns (see `FirebaseService.initialize()`).
  - When adding a new provider, put it in `lib/providers/` and follow naming patterns: file snake_case, provider symbol `xyzProvider`.
  - If modifying cloud functions, mirror Firestore collection names/fields expected by app code (search for collection names like `User`, `Notifications` used in functions).

- **What not to change lightly**
  - `lib/firebase_options.dart` (auto-generated).
  - Platform-specific gradle/xcode configurations unless required; communicate with maintainers for release signing changes.
  - Performance-critical video caching/prefetch code without profiling on real devices.

If anything above is unclear or you want the agent to expand any area (example: add exact run/debug snippets for Android Studio, CI steps, or detail on video subsystems), tell me which section to expand.
