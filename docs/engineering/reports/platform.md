# Team `platform` — reports

Append-only. Newest entry at the bottom.

## 2026-09-14 — Team formed: state of the lane
- **Built:** none — baseline
- **Fixed:** none — baseline
- **Planned:** in priority order. Nothing below is written yet.
  1. `bug` Web icons: point `web/index.html:74-82` and `web/manifest.json:14-30` at files that exist (`icons/Icon-192.png`, `Icon-512.png`, `Icon-maskable-192/512.png`, `favicon-96x96.png`), and drop the references to the 152/167/180 and 32/16 sizes that were never added. Today every one of them serves `index.html` (verified live).
  2. `bug` Remove the Google Analytics snippet with placeholder ID `G-XXXXXXXXXX` (`web/index.html:93-101`), or set the real ID if the CTO gives one.
  3. `bug` Resize images on upload in `MediaUploader` (CLAUDE.md open item). `flutter_image_compress` is already a dependency with no importer (`pubspec.yaml:83`), so no package change is needed. Its web implementation may need a script tag in `index.html` (package docs, not checked). Web path at `media_uploader.dart:292-322`, mobile at `:373-386`.
  4. `bug` (likely) Android video posting: the `Permission.storage` gate at `media_uploader.dart:202-206` is undeclared in the manifest and never granted on Android 13+. `file_picker` does not need it. Remove the gate. Needs a device test by the CTO.
  5. `bug` Stop `_cleanupOldCachedMedia` (`media_uploader.dart:98-107,431-458`) from writing fresh `media_<ts>_old` SharedPreferences keys on every init, dispose and 6-hour tick. `ReadCache.getString` returns null for a missing key rather than throwing (cache_manager 1.0.0+4 `read_cache_service.dart:5-10`), so the write always runs and the keys grow without bound. Delete the dead cleanup helpers with it.
  6. `bug` Localise `MediaUploader`'s English snackbars and labels (`media_uploader.dart:131,139,172,192,205,228,297,317,328,369,379`). Strings requested below.
  7. `risk` Clear `_webMemoryCache` entries after upload or on dispose (`media_uploader.dart:731-750`), so product-form picks stop holding up to 20 MB (image) or 100 MB (video) for the session.
  8. `risk` Remove the hand-loaded Firebase JS SDK 9.23.0 compat scripts and inline `initializeApp` from `web/index.html:112-137`. `firebase_core_web` 3.5.0 injects its own 12.9.0 SDK regardless. Web FCM needs a check in a real browser afterwards.
  9. `risk` `compat/firestore_adapter.dart:86-90` ignores `orderBy` and `limit`; honour them, so its 5 live callers stop issuing unbounded selects.
  10. `risk` Drop the `cloud_firestore`/`firebase_auth` type checks from `helpers/error_mapper.dart:1-2,883-889`. This is the platform half of making those two packages removable.
  11. `risk` Remove the `functions` block from `firebase.json:27-29` (no `functions/` directory exists), so a bare `firebase deploy` is not a trap.
  12. `risk` Fix the stale ranking comments in `config/app_config.dart:34-37` and `:58-61`, which predate the server-side cron.
  13. `risk` iOS readiness before any iOS build: deployment target 11.0 (`project.pbxproj:277,355,404`), no Podfile. Android before any Play upload: release keystore, `ACCESS_BACKGROUND_LOCATION` and untyped `FOREGROUND_SERVICE` (`AndroidManifest.xml:5,12`), and optionally pinning SDK levels, which today float with Flutter (`build.gradle.kts:29,46-47`).
  14. `proposed feature — needs CTO approval` Crash reporting: `ErrorHandler` swallows uncaught errors in release (`error_handler.dart:37-44`) and nothing reports them.
  15. `proposed feature — needs CTO approval` Dependency cleanup: remove the 19 pubspec entries with no importer (listed in the team map; `cloud_functions` among them), then `cloud_firestore`, `firebase_auth` and `firebase_storage` once items 10 and the pos and feed needs below land. Keep `firebase_core` and `firebase_messaging` (FCM is live).
  16. `proposed feature — needs CTO approval` Working App Links / Universal Links for native builds: `assetlinks.json` (needs the release keystore's SHA-256) and AASA served from `myagoraz.com`. Also drop the `myagoraz.page.link` filter (Firebase Dynamic Links is discontinued).
- **Needs from the lead:**
  - Strings for item 6: pick/processing/cached/too-large/permission/crop messages (about 12 keys, en + ar). Exact list to follow with the change.
  - Deletion decision on the 37 files with no path from `main.dart` (21 with zero importers, 16 imported only by unreachable code), including all 12 `lib/admin/` files, the 3 dead `compat/` adapters and `features/sharing/`. List in the team map, Dead code.
  - OWNERS, possibly misassigned:
    - `lib/Data/firestore_service.dart` -> accounts: its only importers are 4 accounts files, and it is a Supabase role and profile facade, not Firebase.
    - `lib/services/network_handling_service.dart`, `lib/services/user_interaction_service.dart` and `lib/helpers/mobile_network_helper.dart` -> feed: video pause/resume on network loss and the web autoplay gate; importers are feed and `main.dart`.
    - `lib/helpers/streams_providers.dart` is domain providers (orders, cart, posts, products, discovery filters) read by storefront 20, commerce 10, messaging 7, discovery 6, merchant 6. It imports commerce, merchant and accounts providers. Consider splitting it by team.
    - `lib/core/constants/store_categories.dart` and `lib/core/utils/store_type_resolver.dart` are read only by merchant, plus one unreachable storefront file.
    - `lib/providers/cache_provider.dart` and `deep_link.dart` are imported only by commerce's `helpers/change_notifiiers.dart`.
  - STATUS.md: Known issues 1 (icons) and 5 (domain identity) are visible to every visitor. `main.dart:116` and `:138` call `LocalNotificationService().initialize()` twice on web (shared file); messaging owns whether the second call is a no-op.
- **Needs from other teams:**
  - **backend** -> the storage path layout you asked for:
    - `store-images`: `stores/<storeId>/store_image.<ext>`, upsert (`add_business_from.dart:452-455`)
    - `post-media`: `<storeId>/<postId>/<epochms>_<name>` (`post_from.dart:368-374`)
    - `product-images`: `<epochms>_<name>` at the bucket root, no prefix (`edit_product_fileds.dart:1420-1423`, `product.dart:757-760`)
    - `profile-images`: `<userId>/<file>` (`storage_service.dart:33`)
    - All keys pass `_sanitizeFileName` (`media_uploader.dart:739-742`), which turns Arabic characters into `_`.
  - **merchant** -> `Widgets/Froms/edit_product_fileds.dart:1420` and `Froms/product.dart:757`: pass an `objectPath` of `<storeId>/<productId>/...`, so backend can scope `product-images` policies by prefix. Also call `MediaUploaderHelper.clearCache` after upload, as `add_business_from.dart:668` does.
  - **pos** -> `systems/In_store_cart.dart:103,107` and `systems/optimize_widgets.dart:231-233`: drop the `FirebaseAuth.instance.currentUser` fallback. Nothing signs into Firebase, so it is always null, and it keeps `firebase_auth` on the live path.
  - **feed** -> `services/video_cache_service.dart:77`, `video_prefetch_service.dart:89`, `cdn_integration_service.dart:19`: confirm whether any live video still lives in Firebase Storage. If not, these are the last live `firebase_storage` users. Separately, `Widgets/media_display_widget.dart:125` sets `memCacheWidth` without `remoteImageWebRender`, so on web the decode width is ignored (CLAUDE.md trap).
  - **storefront** -> `helpers/firestore_utils.dart` and `ui/pages/profile/product_row.dart` import `cloud_firestore` for types only (`DocumentSnapshot`, `FirebaseException`); switch to the compat types or plain Dart when convenient.
  - **accounts, commerce, discovery, messaging, ranking** -> none.
- **Needs from the CTO:**
  - Which domain is canonical: `agora-egypt.com` (index.html canonical and og tags), `myagoraz.com` (robots, sitemap, share links) or `myagoraz.web.app`.
  - A real GA measurement ID, or approval to remove analytics (item 2).
  - Whether native Android/iOS release is in scope. If yes: a release keystore, `MAPS_API_KEY` for Android (still unset in `local.properties`), and decisions on items 13 and 16.
  - Approval or rejection of items 14, 15 and 16.
  - A device test of Android video posting before and after item 4.
  - Enable the Geocoding API for the web Maps key (`web/index.html:106`, the same key as the Firebase `apiKey` at `:126`). Until then a typed address cannot be located on web (CLAUDE.md open item; no code change needed).
- **Files touched:** `docs/engineering/teams/platform.md`, `docs/engineering/reports/platform.md`
- **Verified:**
  - Ran `bash tool/check_team_ownership.sh platform` (90 files), then read every listed file: small ones in full; `streams_providers.dart`, `media_uploader.dart`, `empty_states.dart`, `state_builders.dart`, `features_provider.dart` and `network_handling_service.dart` by declarations and the relevant bodies.
  - Resolved importers of every file by path across all 453 Dart files: relative, `package:myagoraz/`, and conditional `import`/`export`. Computed reachability from `lib/main.dart`, and cross-checked each dead file by basename across `lib/`, `test/`, `web/` and `pubspec.yaml`.
  - Mapped which Firebase packages have live importers, and what those files actually use.
  - Read `pubspec.yaml`, `pubspec.lock` versions, `firebase.json`, `.firebaserc`, `web/index.html`, `web/manifest.json`, `robots.txt`, `sitemap.xml`, `android/` Gradle files, `AndroidManifest.xml`, `proguard-rules.pro`, `ios/` project, entitlements and Info.plist, `.flutter_settings` (jdk-dir), Flutter's `flutter.version.json` and `FlutterExtension.kt` defaults, and `firebase_core_web` 3.5.0's SDK injection code, and cache_manager 1.0.0+4's `ReadCache`/`WriteCache`.
  - `git status` and `git diff` on owned files. After writing, `git diff --name-only` still lists only files that were dirty at session start, and the only new platform paths are these two docs.
  - Read-only HTTP probes: icon URLs (text/html vs image/png), live `main.dart.js` = 6,651,364 B on both `myagoraz.web.app` and `myagoraz.com` (matches local build), `Cache-Control: no-cache`, `.well-known/assetlinks.json` = `[]`, AASA with empty details, `agora-egypt.com` 301.
- **Not verified:**
  - Nothing was built, analyzed, run or deployed.
  - No device or browser test: Android video permission (item 4), the double Firebase SDK load in a live page (item 3), FCM on web, native deep links.
  - The iOS minimum Flutter 3.44.6 enforces.
  - Whether `ACCESS_BACKGROUND_LOCATION` is used by any code.
  - Callers of the no-op `FirestoreService` stubs, and whether messaging's `LocalNotificationService.initialize` is idempotent.
  - Usage counts for `streams_providers.dart` and `AppConfig` members are `grep -w` over `lib/` and may include name collisions or unreachable files.

## 2026-09-14 - Fix pass batch 2: search price cap and errors, chat list, web icons and domain, MediaUploader
- **Built:** none
- **Fixed:**
  - **Search hid every product over 5000 EGP.** New `kDiscoveryPriceFullRange` and `discoveryMaxPriceFor` in `streams_providers.dart`: when the slider end is at its maximum, `1e12` is sent instead of 5000 (the repository's `maxPrice` is non-nullable; product forms cap prices at 999,999.99). The category facet counts in `search_providers.dart` used the same bound and were changed too, so the rail and grid agree.
  - **Search errors showed "Nothing matched".** `discoveryProductsStreamProvider` rethrows, and `searchStoreResultsProvider` errors when the products half errors, so the page's existing offline state with Retry renders. (This batch held discovery's `search_providers.dart`.)
  - **Chat list unread counts go stale.** The documented refresh is `ref.invalidate(messageList)` after marking read; messaging wires it. Listening to every message change was rejected as too expensive.
  - **Chat counterpart names came from `users`**, closed to store owners by the contact-privacy migration. `messageList` reads `public_profiles`, falling back to `users`, then to "Customer".
  - **Web icons were all broken.** `index.html` and `manifest.json` point at files that exist (dimensions checked).
  - **Domain:** canonical, `og:url` and `twitter:url` now `https://myagoraz.com/` (CTO decision).
  - **MediaUploader wrote 10 new cache keys on every run.** The cleanup method, its 6-hour timer and both call sites are removed; nothing depended on them.
  - **Android video posting gate:** the undeclared `Permission.storage` request is removed. Needs a device test.
  - **MediaUploader English strings** now localised (10 new keys, added by the lead); raw exceptions go to the log, not the user; `_showError` checks `mounted`.
- **Planned:** resize images on upload; release `_webMemoryCache` after upload.
- **Needs from the lead:** 10 strings (added 2026-09-14, verified by Arabic count and key counts).
- **Needs from other teams:** messaging -> `ref.invalidate(messageList)` after `markConversationAsRead` in `chat_screen.dart` (brief sent). storefront -> make `maxPrice` nullable so no bound is sent at all. storefront or lead -> `og:image` / `twitter:image` point at files that do not exist.
- **Needs from the CTO:** a device test of Android video and image picking.
- **Files touched:** `helpers/media_uploader.dart`, `helpers/streams_providers.dart`, `ui/pages/product discovery/search_providers.dart`, `web/index.html`, `web/manifest.json`
- **Verified:** team parse check and invisible-character scan clean; `manifest.json` parses and every icon path exists; `products.price` is DOUBLE PRECISION. **Not verified:** icon content types live, the search error state on screen, unread refresh, Android video; analyze runs at batch end.
