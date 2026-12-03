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

## 2026-09-15 — Failed loads no longer read as "not available"; no blank seller line on shoppers' empty store grids
- **Built:** none
- **Fixed:**
  - **The product page, store profile and store grid said "not available" / "No products found" when a load failed.** `getProductDetailById`, `getProductsFamily` and `resolvedProfileStoreProvider` (`lib/helpers/streams_providers.dart`) caught every exception and returned `[]` or `null`. Each now logs and rethrows, so the watcher gets an `AsyncError`. "Not found" is unchanged: `getProductById`, `getStoreProducts`, `getOwnerStores` and `getStoreById` already answer an empty or non-UUID id, and a missing row, with `null`/`[]` without throwing, and they already rethrow real failures. `getProductsFamily` keeps its inferred `List<ProductModel>` type, because both returns are unchanged.
  - **`discoveryProductsStreamProvider` needed no change.** It has rethrown since the 2026-09-14 pass. `product_repository.getDiscoveryProducts` also already rethrows (PGRST205 still answers `[]`), so the brief's storefront item for it is already done.
  - **Every empty store grid on 2b/4b showed a blank second line, and the line was seller copy.** `EmptyStates.noProducts` (`lib/Widgets/empty_states.dart`) always rendered `readyToStartSelling`, whose key is in neither language map. The line and its 12px gap now render only when `showAddProductButton` is true (merchant's owner views: `edit_product.dart` `ProductRow`, `profile/product_row.dart` `_ProductTypeGrid`). Shoppers see the heading alone. The owner's line stays blank until the lead adds the string below.
  - **Readers checked** (grep over `lib/` and `test/`; `test/` has none):
    - `getProductDetailById`: `detail_page.dart` (storefront) has error branches on both compositions (`failed: true`, Retry).
    - `getProductsFamily`: `store_products_grid.dart` via `storeProfileProductsProvider` (`whenData` passes the error on), `store_profile_desktop_catalogue.dart` and `product_row_view.dart` (storefront) all have error branches with Retry. Merchant's `profile/product_row.dart` `_ProductTypeGrid` has an error branch that can now be reached, but its Retry reloads the wrong provider (see Needs from other teams).
    - **Known gap:** `EmptyStates.noProducts` uses `noProductsFound` as its heading in both cases. On the storefront error branches that pass `onRetry`, a failure still reads "No products found" above Try again. Storefront's parallel error states are expected to replace those branches, so the lead should confirm they do. `profile_view.dart` only invalidates it.
    - `resolvedProfileStoreProvider`: `profile_view.dart` (storefront) has an error branch with Retry. `ui/store/orders.dart` (commerce) reads `.valueOrNull`, which was already null on the old swallowed path, so its behaviour is identical. The in-file readers (`getStoreView`, `productRowView`, `getStoreOrders`, `getUserPost`) await `.future` inside their own try/catch and still return empty; I deliberately left them unchanged.
    - `discoveryProductsStreamProvider`: `search_providers.dart` `_searchProductRowsProvider` and `searchStoreResultsProvider` propagate `hasError`; `searchProductsTruncatedProvider` reads `valueOrNull`; `discovery_page.dart` renders `view.failed`.
    - No reader crashes or shows a worse state.
- **Planned:**
  - Many other providers in `streams_providers.dart` still swallow errors (for example `getStore`, `selectedStoreStream`, `orderDetailProvider`, `storeOrdersForStoreProvider`, `getUserPost`, `productRowView`, `getStoreOrders`, `getRandomProduct`). I'll convert them one surface at a time, when a brief names a screen that depends on one, because each needs its readers checked first.
  - A failure title for `EmptyStates.noProducts` when `onRetry` is set, which still reads "No products found" above Try again. I've left it alone because storefront is replacing those error branches in parallel.
- **Needs from the lead:** the missing map entries for the **existing** getter `readyToStartSelling` (`app_localizations.dart`, getter already present; add the `'en'` and `'ar'` entries only):

  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `readyToStartSelling` | get | Add your first product and start selling. | أضف منتجك الأول وابدأ البيع. | `lib/Widgets/empty_states.dart` `EmptyStates.noProducts`, owner view only (`showAddProductButton: true`) |

- **Needs from other teams:**
  - **storefront** → `lib/ui/store/products/detail_page.dart`, the comment above `retry()` says `getProductDetailById` "currently turns a failed fetch into an empty list". That is no longer true, so the empty branch now means not found only.
  - **merchant** → `lib/ui/pages/profile/product_row.dart` `_ProductTypeGrid`: its error branch's Retry calls `ref.refresh(getProducts)` (`allProductsStreamProvider`), but the widget watches `getProductsFamily((storeId:, productType:))`. Now that the family reports failures, the branch can be reached and its Retry reloads a different provider. It should be `ref.invalidate(getProductsFamily((storeId: storeId, productType: productType)))`. (`_ProductRowState`'s own error branch correctly refreshes `productRow`.)
- **Needs from the CTO:** none
- **Files touched:** `lib/helpers/streams_providers.dart`, `lib/Widgets/empty_states.dart`, `docs/engineering/teams/platform.md` (Contracts: failure contract and `noProducts` rule), `docs/engineering/reports/platform.md`
- **Verified:** `bash tool/team_verify.sh --team platform lib/helpers/streams_providers.dart lib/Widgets/empty_states.dart`:
  ```
  ok    every file is platform's
  ok    2 Dart file(s) parse
  ok    invisible characters: 2/2 files add none
  ok    strings: 32 uses checked against 1514 AppLocalizations members, 0 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    468  total
  PASS
  ```
  The gate passes with no FAIL even though the string is still missing: it checks for a missing *getter*, and `readyToStartSelling`'s getter exists. A key absent from both maps is only caught when `app_localizations.dart` is in the changed set. `AppLogger.error(message, [error, stackTrace])` matches the new calls.
- **Not verified:** nothing was analyzed, built or run. The error and empty states have not been seen on screen, and no load failure was reproduced.

## 2026-09-15 — Removed 19 unused packages from pubspec.yaml; admin chain and Firebase trio kept
- **Built:** none
- **Fixed:**
  - **19 `pubspec.yaml` dependencies had no importer** (CTO-approved removal). Each is proven unused four ways:
    - a `package:<name>/` grep over `lib/`, `test/`, `integration_test/`, `web/` and `tool/` Dart files, which also catches exports and conditional imports
    - a name grep over `android/app/build.gradle.kts`, `android/build.gradle.kts`, `android/settings.gradle.kts`, `AndroidManifest.xml`, `proguard-rules.pro`, `web/index.html`, `firebase.json`, `ios/Runner/Info.plist`, `AppDelegate.swift` and `analysis_options.yaml`
    - no `CupertinoIcons` in `lib/` or `test/`
    - no `flutter_native_splash.yaml`
  - Removed, exactly these 19 lines (versions as they were):
    ```
    cloud_functions: ^6.0.7
    sign_in_button: ^3.2.0
    flutter_image_compress: ^2.1.0
    provider: ^6.0.5
    bottom_navy_bar: ^6.1.0
    font_awesome_flutter: ^10.8.0
    board_datetime_picker: ^2.4.0
    internet_connection_checker_plus: ^2.7.1
    google_maps_flutter_web: ^0.5.10
    geoflutterfire_plus: ^0.0.32
    geolocator: ^14.0.1
    flutter_native_splash: ^2.2.19
    responsive_builder: ^0.7.1
    sn_progress_dialog: ^1.2.0
    simple_progress_indicators: ^0.2.0
    maps_toolkit: ^3.0.0
    cupertino_icons: ^1.0.8
    card_swiper: ^3.0.1
    sizer: ^3.0.5
    ```
    I also removed the two comment lines above `cupertino_icons` and the blank line after it. Nothing kept was reordered or changed version, `dev_dependencies` are unchanged, and there is no `dependency_overrides` section.
  - **Brief item 4 produced no deletions, by construction.** Every removed package had zero importers, so no dead file in this lane imports one. The only dead-file chain involved is `lib/admin/`, and it imports packages that were kept (see the table).

  | package | importers found | decision | why |
  |---|---|---|---|
  | cloud_functions | none | removed | `firebase.json`'s `functions` block is hosting config and `index.html:119` `firebase-functions-compat.js` is the JS SDK. Neither uses the Dart package |
  | sign_in_button | none | removed | unused |
  | flutter_image_compress | none | removed | unused (resize on upload is still open and would need it proposed again) |
  | provider | none | removed | unused directly. `chewie` still depends on it, so it stays in the lock transitively |
  | bottom_navy_bar | none | removed | unused |
  | font_awesome_flutter | none | removed | unused |
  | board_datetime_picker | none | removed | unused |
  | internet_connection_checker_plus | none | removed | unused |
  | google_maps_flutter_web | none | removed | `google_maps_flutter` 2.14.0 lists it as its web `default_package` and requires `^0.5.14`, which is tighter than our `^0.5.10`. It stays resolved transitively, locked at 0.5.14+3 |
  | geoflutterfire_plus | none | removed | unused |
  | geolocator | none | removed | unused. The manifest declares its own location permissions (`location` is kept) |
  | flutter_native_splash | none | removed | CLI generator with no config. Splash resources already generated in android/ios stay |
  | responsive_builder | none | removed | unused (`responsive_framework` is the live one) |
  | sn_progress_dialog | none | removed | unused |
  | simple_progress_indicators | none | removed | unused |
  | maps_toolkit | none | removed | unused |
  | cupertino_icons | none (no `CupertinoIcons` in `lib/` or `test/`) | removed | the package only ships a font, and nothing references it |
  | card_swiper | none | removed | unused |
  | sizer | none | removed | unused |
  | cloud_firestore | live, other teams: pos `lib/systems/models.dart` (`Timestamp`, 14 uses); ranking `Models/review.dart` (`Timestamp`); feed `services/video_prefetch_service.dart` (`DocumentSnapshot`); merchant/storefront `ui/pages/profile/product_row.dart` (`FirebaseException`); messaging `test/models/notification_model_test.dart`. Ours: `helpers/error_mapper.dart` (`FirebaseException`), `helpers/firestore_utils.dart` (`DocumentSnapshot`). Dead: `admin/data/firestore_stats_repository.dart`, `admin/providers/auth_admin_provider.dart`, `core/providers/firebase_providers.dart`, and in other teams `top_ranks_writer.dart`, `discover_top_ranks_provider.dart`, `user_data_provider.dart`, `viedo_reels.dart`, `info_cloumn.dart`, `features/product/data/product_repository.dart`, plus `Models/` `top_rank`, `table_order_model`, `table_model`, `order`, `messages_model`, `menu_item_model`, `like_model`, `favorite_store_model`, `comment_model`, `cart_item_model` (reachability of these Models not rechecked) | kept | live importers owned by other teams |
  | firebase_auth | ranking `ui/reviews/reviews_widget.dart` and `Models/review_model.dart` (`FirebaseAuth`/`User`); messaging `Models/messages_model.dart`. Ours: `helpers/error_mapper.dart` (`FirebaseAuthException` type check), dead `admin/providers/auth_admin_provider.dart` | kept | importers owned by other teams |
  | firebase_storage | feed `services/cdn_integration_service.dart`, `video_cache_service.dart`, `video_prefetch_service.dart` (`FirebaseStorage.refFromURL`). Ours: `helpers/media_uploader.dart` (dead `uploadToFirebaseStorage`), dead `helpers/web_image_uploader.dart` | kept | feed's live importers |
  | firebase_core, firebase_messaging | live (`main.dart`, messaging) | kept | brief: FCM is live |
  | google_sign_in | accounts' dead `helpers/web_google_signin.dart` only (OWNERS: accounts) | kept | not my file to delete |
  | fl_chart, csv, pdf, printing, rxdart | only the 12 `lib/admin/` files. `rxdart`'s only importer is `admin/data/firestore_stats_repository.dart`, the others are admin widgets | kept, **blocked** | Admin is proven unreachable: no importer of any admin file outside `lib/admin/` (relative and package paths), and no `AdminDashboard`/admin reference in `router.dart` or anywhere in `lib/`, `test/` or `web/`. My `rm -r lib/admin` was denied by the session's permission classifier, so I restored these five entries unchanged rather than leave importers without packages |
  | flutter_test, flutter_lints (dev) | `test/` (8 files); `analysis_options.yaml:10` `include: package:flutter_lints/flutter.yaml` | kept | in use |

- **Planned:** once `lib/admin/` is deleted, remove `fl_chart`, `csv`, `pdf`, `printing` and `rxdart` (five more lines). After that, `media_uploader.dart`'s dead `uploadToFirebaseStorage` and the dead `web_image_uploader.dart` are this lane's last `firebase_storage` importers. Removing them does not drop the package while feed still imports it.
- **Needs from the lead:**
  - **Delete `lib/admin/`** (12 files). A grep for `AdminDashboard|admin_|lib/admin|/admin` across `lib/`, `test/` and `web/` finds only self-references inside `lib/admin/`, so the folder is unreachable. My shell delete was refused by the permission system. A Glob afterwards confirms all 12 files are still intact, so nothing is half-deleted. After deleting:
    - delete OWNERS line 39, `lib/admin/                                                 platform`, and re-run `bash tool/check_team_ownership.sh`
    - remove from `pubspec.yaml`: `rxdart: ^0.28.0`, `fl_chart: ^0.68.0`, `csv: ^6.0.0`, `pdf: ^3.11.0`, `printing: ^5.13.4`
  - Run `flutter pub get`, then analyze, web and APK builds as planned. `google_maps_flutter_web` should stay at 0.5.14+3 and `provider` should stay in the lock as a transitive dependency.
- **Needs from other teams:**
  - **accounts:** `lib/helpers/web_google_signin.dart` is the only importer of `google_sign_in`. It is dead per this map; if accounts deletes it, the package can go. Also, `teams/accounts.md` still lists `authStateChangesProvider`/`isAdminProvider` from `admin/providers/auth_admin_provider.dart`; drop that row once admin is deleted.
  - **pos** (`systems/models.dart` `Timestamp`), **ranking** (`Models/review.dart` `Timestamp`; `reviews_widget.dart`, `Models/review_model.dart` `firebase_auth`), **feed** (the three storage services; `video_prefetch_service.dart` `DocumentSnapshot`), **messaging** (`Models/messages_model.dart`; `test/models/notification_model_test.dart`) and **merchant/storefront** (`ui/pages/profile/product_row.dart` `FirebaseException`): these are the live uses that keep `cloud_firestore`, `firebase_auth` and `firebase_storage` in the build. Replacing them with plain types would let those three packages go.
- **Needs from the CTO:** none (removal already approved)
- **Files touched:** `pubspec.yaml`; `docs/engineering/teams/platform.md` (Dead code pubspec list, Legacy Firebase `cloud_functions` and package versions, rule 5); `docs/engineering/reports/platform.md`. No Dart file was changed or deleted.
- **Verified:** no Dart files changed, so I ran the ownership checker (exit 0, 469 files total, no unowned or doubly-owned lines printed) and the gate on the one changed file, `bash tool/team_verify.sh --team platform pubspec.yaml`:
  ```
  ok    every file is platform's
  ok    no Dart files
  ok    invisible characters: 1/1 files add none
  ok    strings: 0 uses checked against 1548 AppLocalizations members, 0 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    469  total
  PASS
  ```
  `git diff pubspec.yaml` (read-only) shows only deletions, 22 lines in all: the 19 package lines above, the two `cupertino_icons` comment lines and the blank line after them. There are no `+` lines, so no kept entry was reordered or had its version changed. `google_maps_flutter` 2.14.0's pubspec in the pub cache declares `default_package: google_maps_flutter_web` and depends on `^0.5.14`, and `chewie` 1.13.0's pubspec depends on `provider`.
- **Not verified:** `flutter pub get`, analyze, and the web and APK builds (the lead's). On the Android side only the named config files were grepped, not generated plugin registrants (they are regenerated by pub get).

## 2026-09-15 — Resize store and product photos on upload (feature 2), plus dead-code cleanup
- **Built:** photos are scaled down before they are cached for upload, for new uploads only, **with no new package**.
  - **Where:** `MediaUploader`, the only path every store, product and post photo takes. The call sites are merchant's `product.dart`, `edit_product_fileds.dart` and `add_business_from.dart` (rendered by onboarding's `store_setup_screen.dart` and the owner's store form), and feed's `post_from.dart`. All four take the file name from `onMediaSelected`, so **no call site changes**.
  - **Cap:** new `MediaUploader.maxImageEdge`, default `kUploadMaxEdge = 1600`. 4608x3456 becomes 1600x1200, about 7.7 MB decoded instead of 64 MB, still sharp on a 2x desktop cover. `kUploadMaxEdgeLogo = 512` exists for a logo host. None goes through this path today: avatars use `image_picker` in accounts, already `maxWidth: 512, maxHeight: 512`. Smaller photos are untouched and nothing is upscaled. Videos are never touched.
  - **Web** (`lib/helpers/image_resize_web.dart`, selected by `lib/helpers/image_resize.dart` on `dart.library.js_interop`):
    - Decode: `createImageBitmap(blob, {imageOrientation: 'from-image'})`, which runs off the main thread. A browser that rejects the option falls back to a decoded `<img>`, which follows EXIF orientation by default in Chrome 81+, Firefox 77+ and Safari 13.1+.
    - Scale: canvas `drawImage` with `imageSmoothingQuality: 'high'`. Encode: `toBlob`.
    - Formats: JPEG and PNG only. GIF could be animated, so it is skipped, like WebP and HEIC. JPEG is re-encoded at 0.82. A PNG with any transparent pixel stays PNG. An opaque PNG becomes JPEG, and its name becomes `.jpg`, because storage_client 2.4.1 sets the content type from the key's extension (`fetch.dart`, `lookupMimeType(path)`).
    - Why no `package:web`: it is extension-type based and needs language 3.3, while the app is on 3.0. The file uses `dart:js_interop_unsafe`, like `address_geocoder_web.dart`. No pure-Dart decode runs on the page thread.
  - **Why JPEG and not WebP:** one output format keeps web and Android alike, and JPEG decodes everywhere. Canvas WebP encoding is not supported in every browser: an unsupported type falls back to PNG. Which Safari versions do this was not checked.
  - **Cost of the opaque-PNG check (web, PNG only):** one `getImageData` readback of the resized canvas, then a check of every fourth byte, at most about 1.9M at 1600x1200. The check stops at the first transparent pixel. I estimate tens of milliseconds on the main thread; not measured. If that shows as jank, drop the branch and keep PNG as PNG (a one-line change in `resizeImageForUpload`).
  - **Android/iOS** (`_cropImage`): the existing `image_cropper` 8.1.0 call now passes `maxWidth`/`maxHeight`. Its `ImageCropperDelegate.java` forwards them to uCrop's `withMaxResultSize`, and the platform codec decodes and scales, so no Dart decode or isolate is needed. Quality went from 80 to 82. PNG sources are now written as PNG: they used to be JPEG bytes under a `.png` name, which turned transparent pixels black. Non-PNG crops are named `.jpg` to match the cropper's output.
  - **Failure is safe:** a throw or a stall past 20 s in the web resize is logged with `AppLogger.warning` ("resizing <name> failed; uploading the original"), and the original bytes are cached and uploaded. On native the resize happens inside the crop call, so a failure there is the existing "couldn't prepare this image" message, as before.
  - **Sizing math** is pure Dart in `lib/helpers/image_resize_rules.dart` (`uploadResizeTarget`, `exifOrientationSwapsAxes`, `webResizableFormat`, `nativeCropFormat`, `uploadFileNameFor`). Assertions are under Verified.
- **Fixed:**
  - **Dead members removed from `media_uploader.dart`:** `uploadToFirebaseStorage` (no caller; its `firebase_storage` import went with it), `_pickAndCacheVideo`, `_aggressiveCleanup`, `_extractTimestampFromKey`. The grep for all four names now finds nothing.
  - **`getPosts` removed from `lib/helpers/streams_providers.dart`.** Its only remaining reference is feed's `_ref.invalidate(getPosts)` (see Needs from other teams). Nothing watches or reads it.
  - **`enableTopRanksWriter` removed from `lib/config/app_config.dart`.** The grep finds no reader; ranking deleted the writers. The file's two stale comments now name the pg_cron jobs `refresh_top_ranks` and `capture_monthly_ranking_snapshot`, which closes map rule 13.
  - **`chewie` is dead.** Nothing in `lib/`, `test/`, `web/`, `android/` or `ios/` references it, conditional imports included; only root `*.md` files and `pubspec.yaml`/`pubspec.lock` mention it. The pubspec line is under Needs from the lead.
- **Planned:**
  - Opaque PNG to JPEG on Android/iOS too. The cropper cannot tell whether a PNG is transparent, so it keeps PNG for now.
  - Resizing already-stored camera-size objects is out of scope (new uploads only). A one-off backfill would be **proposed — needs CTO approval**.
  - Once `lib/admin/` is deleted, remove its five packages (earlier entry).
  - Raise the 20 MB web photo limit in `_processWebImage`. It is checked on the original before resizing, so a larger photo is still refused even though it would now shrink.
- **Needs from the lead:**
  - **Delete 10 dead files** (my `rm` was refused by the permission classifier). Each has zero importers by path or basename across `lib/`, `test/`, `web/` and `tools/`:
    - `lib/helpers/web_image_uploader.dart`
    - `lib/helpers/firestore_result.dart`
    - `lib/helpers/global_utils.dart`
    - `lib/helpers/network_status.dart`, `lib/helpers/network_status_stub.dart`, `lib/helpers/network_status_web.dart`: **delete all three together.** The stub and web files are referenced only by `network_status.dart`'s conditional export, and `network_status.dart` itself has no importer.
    - `lib/helpers/responsive.dart`
    - `lib/compat/firebase_auth_adapter.dart`, `lib/compat/firebase_core_adapter.dart`, `lib/compat/firebase_storage_adapter.dart`

    No OWNERS change is needed: `lib/helpers/` and `lib/compat/` are directory entries.
  - **`pubspec.yaml`: remove `  chewie: ^1.7.5`** (line 88), then pub get. `provider` came in transitively through chewie and may leave the lock. Nothing imports `package:provider`.
  - **No pubspec additions.**
  - **`tools/migrate_top_ranks.dart` is broken.** It imports the deleted `package:myagoraz/services/top_ranks_writer.dart` (line 3). `tools/` is outside OWNERS and `flutter analyze lib/`, so no gate sees it. It is a one-off migration for the retired writer; I suggest deleting it.
  - **Strings:** none. No new OWNERS lines: the new files sit under `lib/helpers/`, which is platform's.
- **Needs from other teams:**
  - **feed → `lib/providers/shoppingfeed_pro.dart`: must land in the same commit as this batch.** Without it, `getPosts` is an undefined name there:
    In `createPost`, currently lines 118-124:
    ```diff
           await _feedRepo.createPost(post);
    -      _ref.invalidate(getPosts);
           // The redesigned feed (screen 2a) reads `feedPostsProvider`, not
           // `getPosts`. Invalidating the family with no argument clears every tab,
    ```
    Required: delete line 119. The comment's mention of `getPosts` is optional to reword. If `streams_providers.dart` has no other use in that file, its import may stay: `unused_import` is silenced.
  - **feed, FYI:**
    - `post_from.dart` photos are now resized to 1600 px too. GIFs and videos are untouched.
    - Two stale comments in `lib/providers/feed_providers.dart`: `:32` names the deleted `SupabaseTopRanksWriter._assignRanks`, and `:234` names `getPosts`.
  - **merchant, FYI:** no change needed. Object keys keep their layout. The extension now follows the bytes: a store photo picked as an opaque PNG on web is stored as `stores/<id>/store_image.jpg`.
  - **accounts:** none. Avatars are already capped at 512 by `image_picker` (`edit_profile_screen.dart` `_pickImage`, `user_profile_form.dart` `_pickImage`).
- **Needs from the CTO:** none (feature approved; no package added).
- **Files touched:**
  - **new:** `lib/helpers/image_resize.dart`, `lib/helpers/image_resize_rules.dart`, `lib/helpers/image_resize_stub.dart`, `lib/helpers/image_resize_web.dart`
  - **changed:** `lib/helpers/media_uploader.dart`, `lib/helpers/streams_providers.dart`, `lib/config/app_config.dart`, `docs/engineering/teams/platform.md`, `docs/engineering/reports/platform.md`
  - **deleted:** none (10 requested above)
- **Verified:**
  - Gate: `bash tool/team_verify.sh --team platform` on the seven Dart files:
    ```
    == 7 file(s) for platform
      ok    every file is platform's
      ok    7 Dart file(s) parse
      ok    invisible characters: 7/7 files add none
      ok    strings: 1 uses checked against 1562 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
      ok    462  total
    PASS
    ```
  - Sizing math: `image_resize_rules.dart` copied to a temp dir and run with `dart run` (`C:\src\flutter\bin\dart.bat`). **31 passed, 0 failed:**
    - Dimensions: 4608x3456 @1600 gives 1600x1200; 3456x4608 gives 1200x1600; 4000x3000 @512 gives 512x384; 3000x3000 gives 1600x1600; 4032x1816 gives 1600x721 (720.6 rounded); 10000x3 gives 1600x1 (floor of 1). Aspect ratio is kept within 1 px.
    - No upscale: 800x600 gives null (untouched); 1600x1200 exactly at the cap gives null; 1601x1 gives 1600x1; 0x100 gives null.
    - Orientation: stored 4608x3456 with EXIF 6 gives 1200x1600, and EXIF 8 does too; EXIF 3 gives 1600x1200. The swap holds for orientations 5 to 8 only.
    - Formats: jpg, JPG and jpeg give JPEG; png gives PNG; gif, webp, mp4 and a missing extension give null (untouched); native png stays PNG and heic gives JPEG.
    - Names: `1726_shop front.png` to JPEG gives `.jpg`; `.jpeg` and `.png` are kept in their own family; `gif` to JPEG gives `.jpg`; a missing extension gets `.jpg` added; `a.b/photo` gives `a.b/photo.jpg`.
  - The `image_cropper` 8.1.0 Dart API has `maxWidth`/`maxHeight` (`cropper.dart:56-57`), and the Android delegate passes them to `withMaxResultSize` (`ImageCropperDelegate.java:95`).
- **Not verified:**
  - `flutter analyze` and both builds (the lead's). They must confirm that the `dart:js_interop` calls compile under language 3.0, above all `Function.toJS` for the `toBlob` callback, which no other file in the repo uses yet.
  - The web path in a real browser: EXIF handling on iOS Safari, memory for a 12 MP decode on a budget phone, and the output size.
  - uCrop's aspect-preserving, scale-down-only behaviour was taken from its known source, not read here (only the plugin's forwarding was read).
  - iOS.
  - Nothing was visually or device tested.

## 2026-09-15 — Crash reporting with Firebase Crashlytics on Android and iOS (feature 17)
- **Built:**
  - **What it does.** Android now reports every uncaught error to Crashlytics, and so would iOS once it is built. Uncaught errors from `FlutterError.onError` and `PlatformDispatcher.onError` (plus main's zone, which reaches them through `FlutterError.reportError`) are sent as **fatal**. Everything logged through `AppLogger.error` or `AppLogger.wtf` is sent as **non-fatal**, with its stack. The app's behaviour does not change: `PlatformDispatcher.onError` still returns `true`.
  - **Where.** Setup lives in one new service, `lib/services/crash_reporting.dart`, which conditionally exports one of two files:
    - `crash_reporting_native.dart` on `dart.library.io`, which also checks at run time for `defaultTargetPlatform` Android/iOS and `!kIsWeb`
    - `crash_reporting_stub.dart` everywhere else, where every method is a no-op
  - **API.** Both files expose the same one: `CrashReporting.init()`, `recordFlutterError(details, {fatal})`, `recordError(error, stack, {reason, fatal})`, `recordLoggedError(message, [error, stack])`, `attachRouter(GoRouter)`, `isEnabled`. Every method does nothing before `init()`, in debug, on desktop, or if Firebase failed to start. A failing plugin call is swallowed, so reporting an error can never raise a second one.
  - **Collection.** `init()` calls `setCrashlyticsCollectionEnabled(AppConfig.enableCrashlytics)`, and that flag is now `!kDebugMode`. Debug is off; profile and release are on. This gives the flag its first reader, and its meaning changed from `kReleaseMode`, so profile builds now report too.
  - **Framework errors** go through the plugin's `recordError`, not its `recordFlutterError`. The latter also calls `FlutterError.presentError`, and release builds have never printed framework errors to the console. The exception text, context and information lines are all sent.
  - **Web.** A conditional import, not only a `kIsWeb` guard. `firebase_crashlytics` 5.0.8 declares only `android` and `ios` plugin platforms, so a runtime guard alone would still compile its Dart code and platform interface into `main.dart.js`, with method-channel calls that could only throw. With the export, `flutter build web` compiles the stub and never imports the package. The condition is `dart.library.io`, the opposite of `image_resize.dart`'s `dart.library.js_interop`, because here the native file is the special case.
  - **Personal data.** None is sent on purpose.
    - **User identifier.** Only the **Supabase auth uuid**, set from `Supabase.instance.client.auth.currentUser` and kept current by `onAuthStateChange`. `crashUserIdentifier` sends the id only if it matches the uuid pattern, and clears it on sign-out. No email, name or phone is ever set.
    - **Custom keys.** One, `route`: GoRouter's `routerDelegate.currentConfiguration.fullPath`, which is the route **template** (`/product/:id`), never the location. No ids, and no table `qr=` token, reach a report. I did not use `RoutingNavigatorObserver._routeLabel`, because it falls back to `route.toString()` and it lives in the lead-held `router.dart`.
    - **Scrubbing.** Every exception, reason and information line passes through `scrubForCrashReport` (`crash_reporting_rules.dart`), which masks emails, runs of 10+ digits (Egyptian mobiles, `+20 1xx xxx xxxx`; UUID groups are kept), JWTs, `Bearer` tokens and `access_token=`/`refresh_token=`/`token=`/`apikey=`/`qr=`/`code=`/`password=` values, then truncates to 4000 characters.
    - **Device info.** Model, OS, orientation and free memory are what Crashlytics collects by itself. Nothing is added.
  - **Volume.** `AppLogger.error` has 71 importers, so non-fatals go through `NonFatalBudget`: each distinct (exception, reason) pair is sent once per session, and at most 25 in all. When the log gave an error, the error is the exception and the message is the reason. A message logged alone is the exception, and its stack is taken inside `recordLoggedError`, so the top frames show the logging line.
  - **No double reports.** New `AppLogger.errorLocal(message, [error, stack])` logs without reporting. `ErrorHandler`'s two handlers use it, because they report the error themselves as fatal. The same swap is needed in main's zone handler (Needs from the lead).
- **Fixed:**
  - Map Known issue 12 / Rule 11: uncaught release errors were logged and dropped, and nothing reported them. They now reach Crashlytics on Android and iOS. The web is unchanged.
  - `AppConfig.enableCrashlytics` had no reader. It now has one, `CrashReporting.init`.
- **Planned:**
  - If the lead later obfuscates Dart (`--obfuscate --split-debug-info`), add `flutterfire upload-crashlytics-symbols` to the APK runbook. Without obfuscation, Dart frames need no symbol upload.
  - Once the first reports arrive, look at the non-fatal mix. If expected failures (offline fetches) dominate, move those call sites to `AppLogger.warning`, which is not reported. That change belongs to the owning teams.
  - Web crash reporting would need another product (for example Sentry): **proposed — needs CTO approval**, not scoped here.
- **Needs from the lead:**
  - **`pubspec.yaml`: already edited** (line 49, after `firebase_messaging`): `  firebase_crashlytics: 5.0.8`. Run pub get; **it needs network**, because neither `firebase_crashlytics` nor `firebase_crashlytics_platform_interface` is in the pub cache. The resolution should leave `firebase_core` at 4.5.0 and `firebase_core_platform_interface` at 6.0.2 (5.0.8 needs `^4.5.0` / `^6.0.2`; `stack_trace ^1.10.0` is already locked at 1.12.1). Expected lock delta: two new entries, `firebase_crashlytics` 5.0.8 and a transitive `firebase_crashlytics_platform_interface` (3.8.18 or a later 3.x), and no other Firebase version moves. If `firebase_core` moves, the pin did not hold; stop and report it.
  - **`lib/main.dart` (lead-held):**
    ```diff
    @@ imports
     import 'scroll_behavior.dart';
     import 'ui/Notification/global_event_overlay.dart';
    +import 'services/crash_reporting.dart';
     import 'services/firebase_service.dart';
    @@ main(), after the parallel init (Firebase.initializeApp runs inside FirebaseService.initialize)
           await Future.wait<void>(
             [
               FirebaseService.initialize(),
               MobileNetworkHelper().initialize(),
               NetworkHandlingService().initialize(),
               LocalNotificationService().initialize(),
             ],
             eagerError: false,
           );
    +      // Crashlytics needs Firebase.initializeApp (above). A no-op on the web.
    +      await CrashReporting.init();
           AppLogger.info(
             'Initialization completed. Firebase: ${FirebaseService.isInitialized}',
           );
    @@ runZonedGuarded onError
         (error, stack) {
           // Global error handler for uncaught async errors
    -      AppLogger.error('Uncaught error: $error', error, stack);
    +      // errorLocal: FlutterError.reportError below reports it as fatal.
    +      AppLogger.errorLocal('Uncaught error: $error', error, stack);
           FlutterError.reportError(
    @@ _MyAppState.initState, post-frame callback, with the other microtasks
           Future.microtask(() => ref.read(deepLinkServiceProvider));
    +      // Keeps Crashlytics' `route` key on the route template. No-op on the web.
    +      Future.microtask(
    +        () => CrashReporting.attachRouter(ref.read(routerProvider)),
    +      );
         });
    ```
    `routerConfig: ref.watch(routerProvider)` is unchanged. If `routerProvider` ever builds a new `GoRouter` (it watches `routerRefreshListenableProvider`), the key follows the first router until the next launch. `attachRouter` accepts a second call and swaps listeners, so a later caller can fix that.
    `ErrorHandler.initialize()` stays where it is, before Supabase and Firebase. Its handlers do nothing on Crashlytics until `init()` has run, so an error raised during startup is logged but not reported. Without the `errorLocal` swap, every uncaught zone error is sent twice: once as non-fatal from `AppLogger.error`, and once as fatal.
  - **Delete 2 dead files** (my `rm` was refused). Both have zero importers: grep for `logger_service.dart` and `async_error_handler.dart` across `lib/` and `test/` finds nothing, because their last importers (`top_ranks_writer.dart`, the two feed video files) were deleted.
    - `lib/services/logger_service.dart`
    - `lib/helpers/async_error_handler.dart`

    No OWNERS entry names either.
  - **OWNERS: no change needed.** The four new files resolve to platform through the existing `lib/services/  platform` directory line, which is the longest match. `bash tool/check_team_ownership.sh platform` lists all four.
  - **`tool/team_verify.sh:87` has a false-positive parse FAIL.** It greps `dart format` output for `error` case-insensitively, so `Changed lib/helpers/error_handler.dart` (a file already unformatted at HEAD) matches on the filename. **This is not new with this batch:** any batch that touches an unformatted file with "error" in its path (`error_handler.dart`, `error_mapper.dart`, `error_action_mapper.dart`) trips it. Suggested: grep `could not format` only, or match `error` only at the start of a line.
  - **Strings:** none.
- **Needs from other teams:** none required. FYI, all teams: `AppLogger.error`/`wtf` keep their signatures (71 importers, no call-site change) but now also send a non-fatal report on Android/iOS outside debug. Use `AppLogger.warning` for expected, handled failures you do not want reported, and never interpolate an email, name or phone into a log message. Scrubbing is a backstop, not a licence.
- **Needs from the CTO:**
  - **Firebase console, project `myagoraz`:** open Crashlytics and enable it for the Android app `com.believers.myagoraz` (`1:729176181120:android:2a33004c1a82531d175965`). The dashboard finishes onboarding only after the first report from a release APK, so after installing it, force one error, or just wait for real ones. **`google-services.json` does not need re-downloading:** Crashlytics adds no keys to it.
  - The first release APK build uploads the R8 mapping file, so the build machine needs network during that build.
  - iOS, later: Crashlytics for the iOS app in the same console, plus the Xcode work under Not verified / map Release iOS.
- **Files touched:**
  - **new:** `lib/services/crash_reporting.dart`, `lib/services/crash_reporting_native.dart`, `lib/services/crash_reporting_stub.dart`, `lib/services/crash_reporting_rules.dart`
  - **changed:** `lib/helpers/app_logger.dart` (`error`/`wtf` forward; new `errorLocal`), `lib/helpers/error_handler.dart` (`initialize` handlers), `lib/config/app_config.dart` (`enableCrashlytics`), `pubspec.yaml`, `android/settings.gradle.kts`, `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`, `docs/engineering/teams/platform.md`, `docs/engineering/reports/platform.md`
  - **deleted:** none (2 requested above)
- **Gradle, with versions and why they fit:**
  ```diff
  --- android/settings.gradle.kts
       // START: FlutterFire Configuration
  -    id("com.google.gms.google-services") version "4.4.0" apply false
  +    // 4.4.2, not 4.4.0: the Crashlytics Gradle plugin v3 needs 4.4.1+.
  +    id("com.google.gms.google-services") version "4.4.2" apply false
  +    // Crashlytics 3.x needs Gradle 8+, AGP 8.1+ and a JDK 17+ Gradle JVM.
  +    id("com.google.firebase.crashlytics") version "3.0.8" apply false
       // END: FlutterFire Configuration
  --- android/app/build.gradle.kts
       id("com.google.gms.google-services")
  +    // Uploads the R8 mapping file for minified release builds, so Java and
  +    // Kotlin frames in Crashlytics reports are readable.
  +    id("com.google.firebase.crashlytics")
   }
  --- android/app/proguard-rules.pro
   -keepattributes *Annotation*
  +# Crashlytics: keep file names and line numbers in native stack traces, and
  +# custom exception class names (Firebase's recommended rules).
  +-keepattributes SourceFile,LineNumberTable
  +-keep public class * extends java.lang.Exception
  ```
  - **Plugin 3.0.8** is the newest on Google Maven (metadata updated 2026-08-19). Firebase's v3.0.0 release note sets the minimums at Gradle 8, AGP 8.1 and google-services 4.4.1. This project has Gradle 8.11.1 and AGP 8.9.1, and google-services is now 4.4.2, whose release note says its Crashlytics integration "is now aware of variants". 4.5.0 exists but is newer than anything this project has run.
  - Its Gradle module metadata says `org.gradle.jvm.version: 17`. That is the JVM Gradle runs on (OpenJDK 21 here), not the app's `JavaVersion.VERSION_11`, so nothing else changes.
  - It needs `kotlin-stdlib 2.1.21` on the **build-script** classpath. Gradle resolves the higher stdlib there, and it does not move the project's Kotlin plugin (2.1.10), which already puts a 2.1.x stdlib on that classpath.
  - No `AndroidManifest.xml` change: collection is set in code, so the `firebase_crashlytics_collection_enabled` meta-data would be redundant. The existing `-keep class com.google.firebase.** { *; }` already covers the SDK.
- **Verified:**
  - Gate: `bash tool/team_verify.sh --team platform` on the seven Dart files:
    ```
    == 7 file(s) for platform
    == lane
      ok    every file is platform's
    == parse
      Changed lib/helpers/error_handler.dart
      Formatted 7 files (3 changed) in 0.10 seconds.
      FAIL  parse errors above
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      ok    strings: 7 uses checked against 1574 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    464  total
    FAIL
    ```
    **The one FAIL is the gate's filename false positive (Needs from the lead), not a parse error.** The same `dart format --output=none` over the seven files printed only `Changed ...` lines for three files, with **no `Could not format`, and exited 0**. `git show HEAD:lib/helpers/error_handler.dart` run through `dart format --output=none` also reports `Changed`, so that file was unformatted before this batch. My attempt to rerun the gate without `error_handler.dart` was refused by the permission classifier, so no clean PASS line exists for this batch.
  - **Versions, from primary sources:**
    - pub.dev API: `firebase_crashlytics` 5.0.8 (2026-03-02) needs `firebase_core ^4.5.0` and `firebase_crashlytics_platform_interface ^3.8.18`, while 5.1.0 needs `firebase_core ^4.6.0`. The 5.0.8 tarball's pubspec also needs `firebase_core_platform_interface ^6.0.2` and `stack_trace ^1.10.0`, and declares `android` and `ios` only.
    - `pubspec.lock`: firebase_core 4.5.0, firebase_core_platform_interface 6.0.2, stack_trace 1.12.1, go_router 14.8.1, supabase_flutter 2.12.0. firebase_core 4.5.0's Android BoM is 34.9.0.
    - go_router 14.8.1: `RouteMatchList.fullPath` (`match.dart:526`) and `routerDelegate.currentConfiguration` exist.
    - Plugin 5.0.8 `recordError` short-circuits nothing on the collection flag, so the `_enabled` gate in `CrashReporting` is what keeps debug silent. `recordFlutterError` calls `presentError`, which is why it is not used.
    - `android/app/google-services.json` exists: `project_id` `myagoraz`, package `com.believers.myagoraz`.
  - **Scrub and identity rules:** `crash_reporting_rules.dart` copied to a temp dir and run with `dart run`. **29 assertions, 0 failed:**
    - masked: emails (including `+` tags and `co.uk`), `01012345678`, `+20 101 234 5678`, `010-1234-5678`, `Bearer`, JWT, `qr=` and `access_token=`/`refresh_token=`
    - kept: UUIDs and short numbers (`404`, `250 ms`, `42883`)
    - truncation at 4000; the uuid identifier kept, trimmed, and an email, `null` and a non-uuid all refused
    - route template kept, the null or blank route gives `(none)`, the query stripped, capped at 200
    - budget: duplicate refused, cap refused, default 25
  - **Personal data in log text:** grep for `AppLogger.(error|wtf)(` with `email|phone|.name|userName|fullName|full_name|address` in `lib/` finds one hit, `user_repository.dart:79` `'getUserByEmail failed: $e'`. It names the operation and does not interpolate the address.
  - `lib/services/` resolves to platform, and `check_team_ownership.sh platform` lists the four new files.
- **Not verified:**
  - `flutter analyze`, pub get, the web build and the APK build (the lead's). The build must confirm that Gradle resolves plugin 3.0.8 with AGP 8.9.1 under `android.newDsl=false` / `android.builtInKotlin=false`. A mapping upload with no network may fail the release build; if it does, set `mappingFileUploadEnabled = false` for that build through the Crashlytics extension.
  - Import graph: `app_logger.dart` now imports `services/crash_reporting.dart`, whose native branch imports `supabase_flutter`, `go_router`, `firebase_core`, `firebase_crashlytics` and `config/app_config.dart`. `supabase_client.dart` imports `app_logger.dart`, so there is now a cycle through packages. Dart allows it, but only `flutter analyze` confirms no diagnostic. The stub imports `go_router` for the `attachRouter` signature only.
  - That the web build contains no `firebase_crashlytics` code. This follows from the conditional export, but only a grep of the built `main.dart.js` proves it.
  - That reports reach the console: no device run, no forced crash.
  - Log message text is written by developers and libraries. It was grepped, not audited, and the scrub masks patterns; it cannot catch a bare name.
  - iOS, which has never been built here: no Podfile, a deployment target of 11.0 against Firebase iOS SDK 12's iOS 15 minimum, and no dSYM phase. `ios/` was not changed.

## 2026-09-15 — streams_providers: providers stop turning failures into empty (STATUS §3)
- **Built:** none
- **Fixed:**
  - **A failed request read as "no data" on screen.** The catches in `lib/helpers/streams_providers.dart` returned `[]`/null, so the watchers' error branches never ran. Four providers now log and rethrow, or no longer catch, so their errors reach the screen as an `AsyncError`:
    - `orderDetailProvider`: an owner was told "This order is no longer available" during an outage.
    - `getStoreOrders`: the store orders page said "No orders yet" when the store lookup failed. Errors from the order stream itself already reached the page, because `yield*` forwards them past a surrounding `try` (checked with `dart run`, see Verified).
    - `productRow`: the product manager said "No products found".
    - `allProductsStreamProvider`: behaviour is unchanged. Its `try` wrapped only building the stream, never a fetch.

    "Not found", signed out and "owner has no store" still answer empty.
  - **Deleted 23 unread providers** (README rule 11), with `MapBounds` and `NearbyStoreQuery`. Each was proven unread by a word-boundary grep over `lib/` and `test/`, and no import resolves anything else to these names. The list:
    - From the brief: `storeSearchProvider`, `storeMapFiltered`, `storeMap`, `storeMapFilteredLegacy`, `getProductSuggtion`, `getRandomProduct`, `getProductDetail` (only a `refresh` and an `invalidate` elsewhere) and `discoveryProductsStreamProvider`.
    - Also: `getStoreView`, `productRowView`, `nearbyStoresMapProvider`, `storeOrdersForStoreProvider` and `getUserPostView`.
    - Unread stubs that returned a made-up empty: `getCategroise`, `reviewstream`, `getCheckOut`, `getLikes`, `offersForMyStoreProvider` and `offersByProductProvider`.
    - Unread, from the map's dead list: `storeProvider` (and its `store_porvider.dart` import), `getUserInfo`, `getchangeUser` and `getMessages`.

    Discovery's helpers (`DiscoveryProducts`, `enrichDiscoveryProducts`, `kDiscoveryProductLimit`, the five filter providers) stay: `search_providers.dart` uses them.
  - **The `'Store unavailable'` fallback no longer reaches a screen in English.** Messaging's `chat_sections.dart` matches it exactly (`_conversationNamePlaceholders`) and draws `l10n.storeUnavailable` at all three render sites: `chat_list.dart:345`, `chat_sections.dart:422` and `chat_screen.dart:496`. The row's `storeName` key has no reader in `lib/ui`. Translating the value in the provider would break that match. It is left as a wire value, with a comment naming the file that depends on it. No string needed.
  - **Three providers still swallow, on purpose, until their watchers change** (diffs below). Each catch now says so in a comment.

  | provider | watchers (file:line, team) | action taken | why |
  |---|---|---|---|
  | `productRow` | `Widgets/Froms/product.dart:191,220` merchant; `Widgets/Froms/edit_product_fileds.dart:396,507` merchant; `ui/pages/profile/product_row.dart:131,241` merchant (`/Profile` legacy) | log + rethrow; signed out / no store stays `[]` | all three have an error branch (`_failed`, error `MerchantNote`, `ErrorRetryWidget`) and none reads `.value` |
  | `getStoreOrders` | `ui/store/orders.dart:92` (listen, `whenData`), `:107` watch with error + Try again `:218-223` commerce; invalidated by `Widgets/order_status_button.dart:26,35,44` commerce, `ui/store/components/order_fulfilment.dart:291` commerce | try/catch removed; no store stays `QuerySnapshot([])` | the one watcher draws `unableToLoadOrders` with retry; `resolvedProfileStoreProvider` already logs its failure |
  | `orderDetailProvider` (the `streams_providers.dart` one; both call sites import it, neither imports `order_cart_provider.dart`) | `ui/store/order_detail.dart:135,147` commerce; invalidated by `order_fulfilment.dart:290` commerce | try/catch removed; a missing order stays `[]` | the watcher separates error (`couldNotLoadThisOrder`) from empty (`thisOrderIsNoLongerAvailable`); `getOrderById` logs and rethrows |
  | `allProductsStreamProvider` / `getProducts` | `ui/store/products/product_view.dart:19,71` merchant | try/catch removed | the catch never ran (it wrapped only building the stream); the watcher has an `error:` branch |
  | `getStore` | `helpers/router.dart:356,361` and `:404,409` lead (shared); `Widgets/Froms/product.dart:196` listen (fine), `:521` `.value` in build, `:713`, `:758` `.value` merchant; `ui/pages/profile/profile_radio.dart:19,23` merchant | unchanged; comment added | router's error branches open the product form and the create-a-store form, and `.value` throws on `AsyncError` in Riverpod 2.6.1 (`common.dart:493`), which would be a red screen in `_buildFulfilmentNote`. `profile_radio` has no error branch. **Rethrow after lead lands diff A and merchant lands B and C** |
  | `getStoreProductCategories` | `Widgets/Froms/product.dart:428,437` merchant (error note, fine); `Widgets/Froms/edit_product_fileds.dart:328,342` merchant (error → `SizedBox.shrink`); `Widgets/Froms/product_type.dart:98,173` merchant (acts only on `hasValue`), `:364` invalidate | unchanged apart from logging the failure once; signed out stays empty | the chips vanish on error, and ProductType shows an empty form over saved groups that Save would overwrite. **Rethrow after merchant lands D and E** |
  | `getUserPost` | `ui/pages/profile/profile_feed.dart:18,59` merchant (`/Profile` legacy); `ui/pages/profile/post.dart:70` merchant (dead); invalidated by `providers/shoppingfeed_pro.dart:232` feed | unchanged; comment added | `profile_feed`'s error branch draws `EmptyStates.noFeedPosts`, which is error drawn as empty. **Rethrow after merchant lands F**, or delete when `/Profile` retires, since it is then unwatched |
  | `selectedStoreStream` | `Widgets/Froms/edit_product_fileds.dart:1178,1186` merchant (error note); `ui/store/products/detail_page.dart:197`, `ui/store/products/web/product_detail_desktop.dart:102` storefront (`.valueOrNull`); `ui/reviews/store_reviews_page.dart:49` ranking (`.valueOrNull`) | **catch kept**; comment added | null is documented as "unknown", not "no store": commerce's `productStoreRefusesOrders` (`product_detail_dock.dart`) lets the server decide on it. The `.valueOrNull` readers would draw the same thing after a rethrow, and `getStoreById` already logs |
  | `_publicProfileById` (inside `messageList`) | `messageList` → `chat_sections.dart:375`, `unreadMessagesCountProvider` → `chat_list.dart:245,380`, `user_profile.dart:341`, `you_data.dart:91` | **catch kept** | the view read failing is what an unmigrated database (no `public_profiles`) does; it falls back to `users`, and only a second failure gives null |
  | `getUserOrders`, `getCart`, `getFavorites`, `getFavoriteStores` | (not changed) | none | no catch; signed out is a documented empty stream |
  | `getStorePostsFamily`, `getProductDetailById`, `getProductsFamily`, `resolvedProfileStoreProvider` | (not changed) | none | already rethrow (earlier passes) |
  | `getProductDetail` | `ui/pages/StoerViews/stores.dart:186` `ref.refresh` storefront (dead file); `ui/pages/profile/product_row.dart:274` `ref.invalidate` merchant | **deleted** | no reader; diffs G and H must land in the same commit |
  | `storeSearchProvider`, `storeMapFiltered`, `storeMap`, `storeMapFilteredLegacy`, `nearbyStoresMapProvider`, `getProductSuggtion`, `getRandomProduct`, `getStoreView`, `productRowView`, `storeOrdersForStoreProvider`, `discoveryProductsStreamProvider` | none | **deleted** | unwatched and unread; the ones that caught returned `[]` on failure |
  | `getCategroise`, `reviewstream`, `getCheckOut`, `getLikes`, `offersForMyStoreProvider`, `offersByProductProvider`, `getUserPostView`, `storeProvider`, `getUserInfo`, `getchangeUser`, `getMessages` | none | **deleted** | unread; the first six always returned an empty value whatever the data |
- **Planned:** once A–F land, turn the three pending catches into log plus `rethrow` (a three-line change each), and update the map's failure contract.
- **Needs from the lead:**
  - **Land G and H in the same commit as `streams_providers.dart`.** Without them `stores.dart` and `product_row.dart` name a deleted provider, which is an analyze error. Neither is reachable from `main.dart` today: `router.dart` no longer imports `profile_page.dart`, and its only importer, `web_Profile.dart`, has none. So it would not break the build, but it would break the analyze baseline.
  - **Diff A, `lib/helpers/router.dart`** (shared). The `getStore` error branches send an owner to the product form or the create-a-store form during an outage. It uses existing strings only, and `router.dart` already imports `app_localizations.dart`:
    ```diff
    @@ class _AddProductRouteGate … build
             final storeAsync = ref.watch(getStore(user.uid));
             return storeAsync.when(
               loading: () => const Scaffold(
                 body: Center(child: CircularProgressIndicator()),
               ),
    -          error: (_, __) => const AddProduct(),
    +          error: (_, __) => _OwnerStoreLoadFailed(
    +            onRetry: () => ref.invalidate(getStore(user.uid)),
    +          ),
               data: (stores) {
                 if (stores.isEmpty) {
    @@ class _EditStoreProfileRoute … build
             final storeAsync = ref.watch(getStore(user.uid));
             return storeAsync.when(
               loading: () => const Scaffold(
                 body: Center(child: CircularProgressIndicator()),
               ),
    -          error: (_, __) => const AddBusiness(),
    +          error: (_, __) => _OwnerStoreLoadFailed(
    +            onRetry: () => ref.invalidate(getStore(user.uid)),
    +          ),
               data: (stores) {
                 final existingStore = stores.isNotEmpty ? stores.first : null;
    @@ after class _EditStoreProfileRoute
    +/// The owner's store could not be read. Not the product form and not the
    +/// create-a-store form: either would act on "no store" when that is unknown.
    +class _OwnerStoreLoadFailed extends StatelessWidget {
    +  const _OwnerStoreLoadFailed({required this.onRetry});
    +
    +  final VoidCallback onRetry;
    +
    +  @override
    +  Widget build(BuildContext context) {
    +    final l10n = AppLocalizations.of(context)!;
    +    return Scaffold(
    +      appBar: AppBar(),
    +      body: Center(
    +        child: Padding(
    +          padding: const EdgeInsets.all(24),
    +          child: Column(
    +            mainAxisSize: MainAxisSize.min,
    +            children: <Widget>[
    +              Text(l10n.somethingWentWrong, textAlign: TextAlign.center),
    +              const SizedBox(height: 12),
    +              FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
    +            ],
    +          ),
    +        ),
    +      ),
    +    );
    +  }
    +}
    ```
    The `authAsync` error branches (`AddProduct()` at `:350`, `AddBusiness()` at `:398`) have the same shape but read a different provider, and are outside this brief.
  - Close the STATUS §3 item. `'Store unavailable'` is localised at render (see Fixed), so no string is needed.
  - Strings: none.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | none | | | | every diff reuses `somethingWentWrong`, `retry`, `errorLoadingCategories`, `couldNotLoadPostsMessage` |
- **Needs from other teams:**
  - **merchant → `lib/Widgets/Froms/product.dart`** (B). `.value` throws on an `AsyncError` in Riverpod 2.6.1:
    ```diff
    @@ _buildFulfilmentNote
    -    final stores = ref.watch(getStore(user?.uid ?? '')).value;
    +    final stores = ref.watch(getStore(user?.uid ?? '')).valueOrNull;
    @@ _onSave
    -    final snap = ref.read(getStore(user?.uid ?? '')).value;
    +    final snap = ref.read(getStore(user?.uid ?? '')).valueOrNull;
    @@ _handleSubmit
    -    final stores = ref.read(getStore(user.uid)).value;
    +    final storeState = ref.read(getStore(user.uid));
    +    // A failed read is not "no store": don't tell the owner to set one up.
    +    if (storeState.hasError && !storeState.hasValue) {
    +      throw Exception(_callbackL10n.somethingWentWrong);
    +    }
    +    final stores = storeState.valueOrNull;
         if (stores == null || stores.isEmpty) {
    ```
    `_onSave` already catches, strips `Exception: ` and shows the text.
  - **merchant → `lib/ui/pages/profile/profile_radio.dart`** (C):
    ```diff
    @@ build
    +      error: (_, __) => FloatingActionButton(
    +        onPressed: () => ref.invalidate(getStore(user?.uid ?? '')),
    +        tooltip: ref.l((localizations) => localizations.retry),
    +        child: const Icon(Icons.refresh_rounded),
    +      ),
           orElse: () => const SizedBox.shrink(),
    ```
    Or delete the file with `/Profile` (storefront feature 18).
  - **merchant → `lib/Widgets/Froms/edit_product_fileds.dart`** `_buildGroupChips` (D):
    ```diff
    -      error: (Object e, StackTrace s) => const SizedBox.shrink(),
    +      error: (Object e, StackTrace s) => Column(
    +        crossAxisAlignment: CrossAxisAlignment.start,
    +        mainAxisSize: MainAxisSize.min,
    +        children: <Widget>[
    +          MerchantNote(
    +            text: l10n.errorLoadingCategories,
    +            color: Theme.of(context).colorScheme.error,
    +          ),
    +          const SizedBox(height: kMerchantControlGap),
    +          MerchantPanelAction(
    +            label: l10n.retry,
    +            icon: Icons.refresh_rounded,
    +            onPressed: () => ref.invalidate(getStoreProductCategories),
    +          ),
    +        ],
    +      ),
    ```
  - **merchant → `lib/Widgets/Froms/product_type.dart`** (E). Show the failure, and refuse a save that would overwrite groups the form could not read:
    ```diff
    @@ build, after the ref.listen(getStoreProductCategories, …) block
    +    final bool categoriesFailed =
    +        !_loaded && ref.watch(getStoreProductCategories).hasError;
    @@ MerchantSection(title: l10n.productTypesSection, … children: <Widget>[
    +              if (categoriesFailed) ...<Widget>[
    +                MerchantNote(
    +                  text: l10n.errorLoadingCategories,
    +                  color: Theme.of(context).colorScheme.error,
    +                ),
    +                MerchantPanelAction(
    +                  label: l10n.retry,
    +                  icon: Icons.refresh_rounded,
    +                  onPressed: () => ref.invalidate(getStoreProductCategories),
    +                ),
    +              ],
                   MerchantTextField(
                     controller: _productTypeController0,
    @@ _onSave
         if (_isLoading) return;
    +    if (!_loaded && ref.read(getStoreProductCategories).hasError) {
    +      _showFeedback(context, l10n.errorLoadingCategories, false);
    +      return;
    +    }
    ```
    After a successful retry, the existing `ref.listen` loads the fields.
  - **merchant → `lib/ui/pages/profile/profile_feed.dart`** (F):
    ```diff
    -      error: (error, stack) => SliverToBoxAdapter(
    -        child: Padding(
    -          padding: const EdgeInsets.all(16.0),
    -          child: EmptyStates.noFeedPosts(context),
    -        ),
    -      ),
    +      error: (error, stack) => SliverToBoxAdapter(
    +        child: Padding(
    +          padding: const EdgeInsets.all(32.0),
    +          child: Column(
    +            mainAxisSize: MainAxisSize.min,
    +            children: <Widget>[
    +              Text(
    +                ref.l((localizations) => localizations.couldNotLoadPostsMessage),
    +                textAlign: TextAlign.center,
    +                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
    +                      color: Theme.of(context).colorScheme.onSurfaceVariant,
    +                    ),
    +              ),
    +              const SizedBox(height: 12),
    +              TextButton(
    +                onPressed: () => ref.invalidate(getUserPost),
    +                child: Text(ref.l((localizations) => localizations.retry)),
    +              ),
    +            ],
    +          ),
    +        ),
    +      ),
    ```
  - **storefront → `lib/ui/pages/StoerViews/stores.dart`** `_handleStoreTap` (G, same commit):
    ```diff
         if (context.mounted) {
           context.push(profileLocation(store.ownerId));
         }
    -    ref.refresh(getProductDetail);
       }
    ```
  - **merchant → `lib/ui/pages/profile/product_row.dart`** `_ProductTypeGrid` (H, same commit):
    ```diff
                     router.routeSates();
    -                ref.invalidate(getProductDetail);
                     if (context.mounted) {
    ```
  - **storefront → repositories, no rush:**
    - `StoreRepository.getStoresInBounds` and `ProductRepository.searchProducts` now have no caller in `lib/`. Their only callers were the deleted providers.
    - `product_repository.dart:169` has a comment naming the deleted `discoveryProductsStreamProvider`.
  - **discovery → `components/product_grid.dart:23`:** its comment names the deleted `discoveryProductsStreamProvider` (comment only).
- **Needs from the CTO:** none
- **Files touched:** `lib/helpers/streams_providers.dart`, `docs/engineering/teams/platform.md`, `docs/engineering/reports/platform.md`
- **Verified:**
  - Gate: `bash tool/team_verify.sh --team platform lib/helpers/streams_providers.dart`
    ```
    == 1 file(s) for platform
    == lane
      ok    every file is platform's
    == parse
      ok    1 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 1/1 files add none
      ok    strings: 0 uses checked against 1605 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    468  total
    PASS
    ```
  - A word-boundary grep for all 25 deleted names over `lib/` and `test/` leaves only these:
    - the two `getProductDetail` lines (G, H)
    - three comments (`detail_page.dart:68`, `product_grid.dart:23`, `product_repository.dart:169`)
    - a local variable `storeMap` in `profile_page.dart:106`
  - `AsyncValue.value` rethrowing on `AsyncError` was read in `riverpod-2.6.1/lib/src/common.dart:493`. `pubspec.lock` has flutter_riverpod 2.6.1.
  - `async*` error behaviour, tested with a standalone `dart run` in a temp dir. The test wraps `yield* Stream<int>.error(StateError('x'))` in a `try` inside `async*`. It printed only `outer: Bad state: x`: the inner `catch` never ran, and the error reached the consumer.
  - The gate with no file arguments (`bash tool/team_verify.sh --team platform`, run after the edits) also lists 1 file, `streams_providers.dart`, and PASSes. The map and this report are Markdown, which the gate does not check.
  - The strings the diffs use exist in both maps: `somethingWentWrong`, `retry`, `errorLoadingCategories` and `couldNotLoadPostsMessage`. Diffs D and E match the constructors in `merchant_form_parts.dart`: `MerchantNote({text, color})` and `MerchantPanelAction({label, onPressed, icon})`.
  - `getOwnerStores` and `getStoreById` answer an empty or non-UUID id with `[]`/null, and `getOrderById` answers a missing row with null. So the rethrowing providers still show "not found" as empty.
- **Not verified:**
  - `flutter analyze`. The gate does not see type errors or undefined names. Unused imports are silenced by `analysis_options.yaml`, and `text_normalizer.dart` and `foundation.dart` were already unused before this batch. The one known analyze exposure is the two `getProductDetail` references (G, H). The inferred type of `orderDetailProvider` should be unchanged (`List<dynamic>` before and after), but only analyze confirms it.
  - Diffs A–H were not applied or parsed.
  - Whether diffs C and F matter today: `profile_radio.dart` and `profile_feed.dart` sit under `profile_page.dart`, which nothing reachable imports. They guard the watchers only in case `/Profile` comes back.
  - Nothing is visually verified, including the new error states.

## 2026-09-17 — One-off storage tools: sweep orphaned post media, resize existing photos
- **Built:**
  - **`tool/sweep_orphaned_post_media.mjs`**
    - **What it compares.** It lists every `post-media` object through the Storage list API, walking folder by folder and paging. It reads every `posts` row with `select=*`, paged on `id` and checked against `Prefer: count=exact`.
    - **What counts as a reference.** An orphan is an object whose key appears in no post row. The tool checks every string in a row, including JSON columns and JSON stored as text. It recognises every stored form:
      - public, signed and render URLs
      - `storage/v1/object/public/<bucket>/<key>`
      - `<bucket>/<key>`
      - a bare key

      It drops query strings, decodes percent-encoding and ignores the bucket a URL names, so any doubt keeps the file. As a final check, it keeps any object whose raw or URL-encoded key appears anywhere in the rows' text.
    - **Dry run (the default).** It prints counts, bytes and sample public URLs, and writes `build/maintenance/orphaned_post_media.json`.
    - **`--delete`.** It deletes only the objects in that JSON, after listing the bucket again and re-reading every post. It skips an object that is gone, is now referenced, or was created or updated in the last 24 h. It deletes in batches of 100, checks Storage's returned count against the count sent, and writes the summary to `orphaned_post_media.deleted.json`.
    - **Safety checks.** It refuses to delete when:
      - the posts read returns no rows
      - no post references any file
      - over half the bucket looks orphaned (`--force-ratio` overrides this one only)

      It stops if it reads fewer rows than the exact count. Objects younger than 24 h (by the later of `created_at` and `updated_at`) are never listed as orphans, and `.emptyFolderPlaceholder` files are left alone.
  - **`tool/resize_existing_photos.mjs`**
    - **Dry run.** It lists `store-images`, `product-images` and `post-media`, ignoring videos. It reads each image's size from a 64 KB range read, or from the whole file when the size sits further in. It writes `build/maintenance/resize_plan.json`: each candidate with its size, orientation, target and bytes, plus every skip with its reason.
    - **`--apply`.** Options: `--limit n` to try a few first, `--bucket` for one bucket. For each candidate it:
      1. downloads the file and decodes it with `sharp`
      2. works out the target size again from the decoded image, and resizes
      3. checks the result's format, size and transparency
      4. backs up the original to `build/maintenance/originals/<bucket>/<path>` (an existing backup is never overwritten)
      5. uploads to the **same path** with `x-upsert: true`, the content type of the real format, and the object's existing `cache-control`

      It prints bytes saved and writes the summary to `resize_applied.json`.
    - **Sizing.** `uploadResizeTarget` is ported line for line from `image_resize_rules.dart`, including its integer round-half-up. Orientation is baked in with `sharp().rotate()` and no `withMetadata()`, so it is applied only once. JPEG is written at quality 82, and PNG keeps its alpha channel.
    - **Deliberate difference from the app.** JPEG stays JPEG and PNG stays PNG, always. The app saves an opaque PNG as `.jpg`, but here the key cannot change, and Storage's content type follows the extension.
    - **Skipped and logged:**
      - GIF, WebP, HEIC/HEIF/AVIF
      - anything that fails to decode, when the size is read or at `--apply`
      - files whose bytes don't match their extension (e.g. JPEG bytes under `.png`, which the old native cropper wrote)
  - **Both tools.**
    - They read `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` from the environment, and refuse to run without them, with a non-https URL, or with an unknown flag.
    - The key is sent only in request headers, and is never printed or written to a file.
    - Run steps and flags are in each file's header, and `--help` prints it.
    - The resize tool imports `listAllObjects`, `formatBytes` and `encodeKey` from the sweep tool, so keep the sweep file for as long as the resize tool is in use.
  - **`sharp` install:** `mkdir -p build/maintenance/node && cd build/maintenance/node && npm init -y && npm install sharp@0.34.5`.
    - Installed here, 0.34.5 loads from its prebuilt win32-x64 binary. npm warns that its install script was not run, and it works anyway.
    - The tool loads it only when resizing, from that folder (`MAINTENANCE_NODE_DIR` overrides the folder), so `--help` and the dry run work without it.
    - It is not in `pubspec.yaml`, and there is no `node_modules` at the repo root. That matters because `.gitignore` covers `build/` but not `node_modules`.
- **Fixed:** none
- **Planned:**
  - After the CTO's runs:
    - Read `resize_applied.json` and `orphaned_post_media.deleted.json`.
    - Spot-check a few resized store covers and product photos in the app, rotated phone shots above all.
    - Then propose deleting both tools. Keep `build/maintenance/originals/` until the photos are confirmed.
  - `risk` The sweep assumes only `posts` references post-media (`post_from.dart` is the only writer today). If a future feature stores post-media URLs elsewhere, that table must be added to the sweep before it runs again.
  - **Not covered:**
    - the legacy `posts` bucket (`postMediaBuckets` still lists it)
    - `profile-images` (avatars are already 512 px from `image_picker`)
    - orphans in `store-images` and `product-images`
- **Needs from the lead:** no strings, tokens or routes, but two things:
  - **Stage the two tools by hand.** `bash tool/team_verify.sh --team platform --list` prints nothing for this task (checked), because it only scans `lib/`, `test/` and `supabase/` for `.dart`/`.sql`. Staging `--list` plus the map and report would leave out:
    - `tool/sweep_orphaned_post_media.mjs`
    - `tool/resize_existing_photos.mjs`
  - **Not platform's:** `docs/engineering/reports/feed.md` and `docs/engineering/teams/feed.md` show as modified in the shared tree, from another batch.
  - **No OWNERS rows.** `check_team_ownership.sh` only checks `git ls-files -co -- lib test supabase | grep -E '^(lib/.*\.dart|test/.*\.dart|supabase/.*\.sql)$'`, so `tool/*.mjs` falls outside ownership. The gate's owners total did not change.
- **Needs from other teams:** none
- **Needs from the CTO:** run both tools with the service-role key set in the environment, **sweep first**:
  1. **Sweep:**
     1. Dry run.
     2. Open a few sample URLs and confirm no live post shows them.
     3. `--delete`.
  2. **Resize:**
     1. Dry run.
     2. `--apply --limit 3`, then check those photos in the app.
     3. `--apply`.

  **The order matters.** A resize replaces the file, which moves its `updated_at`, so the sweep's 24-hour grace period would hide every resized orphan for a day. It would also spend work resizing files that are about to be deleted.

  **Two warnings:**
  - Deleting cannot be undone. Storage has no trash.
  - After a resize, the CDN or a phone's image cache may show the old file until its cache expires (`max-age`, normally 3600 s).
- **Files touched:**
  - `tool/sweep_orphaned_post_media.mjs` (new)
  - `tool/resize_existing_photos.mjs` (new)
  - `docs/engineering/teams/platform.md`: Rule 5's "existing objects" line, and a Storage maintenance entry under Where to start
  - `docs/engineering/reports/platform.md`
  - Not tracked by git: `build/maintenance/node/` (the sharp install, gitignored)
  - No Dart edits.
- **Verified:**
  - **Gate:** `bash tool/team_verify.sh --team platform tool/sweep_orphaned_post_media.mjs tool/resize_existing_photos.mjs`
    ```
    == 2 file(s) for platform
    == lane
      ok    every file is platform's
    == parse
      ok    no Dart files
    == strings and invisible characters
      ok    invisible characters: 2/2 files add none
      ok    strings: 0 uses checked against 1608 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    399  total
    PASS
    ```
    The gate accepts `.mjs` files. The lane check skips anything that isn't Dart or SQL, and the invisible-character scan still covers them.
  - **`node tool/sweep_orphaned_post_media.mjs --self-check`: 13 passed, 0 failed.**
    - **Test data.** A fake Storage and database: 12 objects across store and post folders, and 7 post rows. The rows hold references as:
      - a public URL with `%20`
      - a video URL
      - a URL in `metadata`
      - a URL in the caption
      - `post-media/<key>`
      - a bare key
      - `photos` stored as JSON text

      A page size of 2 forces folder walking and paging.
    - **Dry run:** 12 objects, 7 rows, 7 referenced, 2 young (one new upload, one re-uploaded today), 2 orphans (1.3 KB).
    - **Paging:** a server row cap below the page size still reads every row, and reading fewer rows than the exact count stops the run.
    - **Delete.** Between the dry run and the delete, one orphan became referenced, one plan entry disappeared, a referenced file was added to the plan, and one file was re-uploaded. Only the one file still orphaned and old was deleted: in plan 5, deleted 1, gone 1, now referenced 2, within 24 h 1.
    - **Refusal:** delete refuses when the posts read returns no rows.
  - **`node tool/resize_existing_photos.mjs --self-check`: 13 passed, 0 failed.** The test images are real JPEG, PNG, GIF and WebP files generated with sharp, plus a fake HEIC header.
    - **Sizing:** every sizing assertion from the Dart report holds on the port.

      | input | result |
      |---|---|
      | 4608x3456 | 1600x1200 |
      | 3456x4608 | 1200x1600 |
      | 4000x3000 at max 512 | 512x384 |
      | 3000x3000 | 1600x1600 |
      | 4032x1816 | 1600x721 |
      | 10000x3 | 1600x1 |
      | 800x600, 1600x1200 | unchanged |
      | 1601x1 | 1600x1 |
      | 0x100 | unchanged |
      | 4608x3456, EXIF 6 or 8 | 1200x1600 |
      | 4608x3456, EXIF 3 | 1600x1200 |
    - **Size reading:** the reader matches sharp on size and orientation for six files. A JPEG with 130 KB of metadata before its size falls back to a full download.
    - **EXIF 6:** stored 3000x2000 (left red, right blue) becomes 1067x1600 with red on top and blue at the bottom, and no orientation tag is left. The rotation was applied exactly once.
    - **PNG transparency:** a 2400x1800 PNG with a transparent left half becomes a 1600x1200 PNG with 4 channels. The left half has alpha 0; the right half has alpha 255 and is green.
    - **Skips**, with the reasons as printed:
      - `jpeg header could not be read (failed to decode)`
      - `format .gif is not resized`
      - `bytes are jpeg under a .png name`
      - a readable size over a broken body is skipped at apply (`VipsJpeg: premature end of JPEG image`) and not backed up

      1200x800 and 1600x1200 are left alone.
    - **Apply against fake storage.** 4 photos resized, 305.6 KB down to 41.7 KB. They were uploaded to the same four paths with `x-upsert: true`, keeping `image/jpeg` or `image/png` and `max-age=3600`. Each backup is byte-identical to its original. A second apply resizes nothing and keeps the first backups.
  - Both tools refuse to run without the environment variables (exit 2), with an `http://` URL, or with an unknown flag. `--help` prints the header.
- **Not verified:**
  - **Nothing has run against the real project** (there is no key here). On the first dry run, confirm that:
    - the list API marks folders with `id: null` and returns `metadata.size` and `cacheControl`
    - `DELETE /storage/v1/object/post-media` with `{prefixes}` returns the deleted objects
    - range reads work on `/storage/v1/object/<bucket>/<path>` (a 200 instead of a 206 still works, only slower)
    - upload with `x-upsert` replaces the file
  - The visual quality of sharp's lanczos3 resize and quality-82 JPEG, compared with the browser canvas path the app uses.
  - Real phone photos: CMYK JPEGs and 16-bit PNGs.
  - How long the CDN keeps serving the old bytes after a replace.
  - Whether a service-role upsert clears the object's `owner` in `storage.objects`. Watch for it on the first apply. Read against backend's policies, no app path breaks: post-media deletion has a store-folder leg, store-images is folder-scoped, and product-images is never overwritten or deleted by the app.

## 2026-09-17 — Fix pass C: share-card image exists, share copy follows the marketing brief
- **Built:** `web/og-image.png`, a 1200x630 share card (76,115 B): the Agora mark from `web/icons/web-app-manifest-512x512.png`, scaled to 440 px and centred on the mark's own corner colour (rgb 1,21,33), no rendered text (sharp has no Arabic shaping). Made by `build/maintenance/node/make_share_card.js`, which is gitignored (`**/build/`), so its text is here:
  ```js
  const sharp = require('sharp'); const path = require('path');
  const root = path.resolve(__dirname, '..', '..', '..');
  const src = path.join(root, 'web', 'icons', 'web-app-manifest-512x512.png');
  const out = path.join(root, 'web', 'og-image.png');
  (async () => {
    const { data } = await sharp(src).extract({ left: 2, top: 2, width: 1, height: 1 })
      .removeAlpha().raw().toBuffer({ resolveWithObject: true });
    const background = { r: data[0], g: data[1], b: data[2], alpha: 1 };
    const logo = await sharp(src).resize(440, 440).png().toBuffer();
    await sharp({ create: { width: 1200, height: 630, channels: 3, background } })
      .composite([{ input: logo, left: 380, top: 95 }]).png({ compressionLevel: 9 }).toFile(out);
  })().catch((e) => { console.error(e); process.exit(1); });
  ```
- **Fixed:**
  - **Share image.** `web/index.html` pointed `og:image` at `/assets/agora-og-image.png` and `twitter:image` at `/assets/agora-twitter-image.png`. Neither file existed anywhere, and on Hosting the SPA rewrite answers a missing path with `index.html` (200 text/html), so every share card had no picture. Both now point at the absolute `https://myagoraz.com/og-image.png` (crawlers need absolute URLs), with `og:image:type`, `og:image:alt` and `twitter:image:alt` added. The file sits at the `web/` root, not `web/assets/`: `build/web/assets/` is Flutter's asset bundle (a pubspec asset is served at `/assets/assets/...`). Flutter copies `web/` into `build/web/`, so it ships as `build/web/og-image.png`.
  - **Other image references checked, no change needed:** the router's JSON-LD (`SeoNavigatorObserver` in `lib/helpers/router.dart`) has no image and never sets `og:image`, so the static tag survives navigation. Storefront's `detail_page.dart` `_setSeoMeta` sets `og:image` and JSON-LD `image` to the product's own photo URL, which is correct. `web/manifest.json` references only icons that exist.
  - **Share copy against `MARKETING_BRIEF.md` §8.** The description, `og:description`, `twitter:description`, the titles and the manifest's `name`/`description` claimed "best price" (بأفضل سعر), "trusted stores" (متاجر موثوقة), a "personalised feed" (فيد مخصص), "exclusive offers" (عروض حصرية), instant price comparison, and "all local fashion in one place" (كل الموضة المحلية, a coverage claim with three stores). Rewritten to what is true: local Egyptian brands and stores in one place, see their products, prices and posts (photos and video), and order from them in the app. No ranking, score or tracking wording. `og:site_name` "Agora Egypt" -> "Agora", and `author` "Agora Egypt" -> "MyAgoraz" (CLAUDE.md: the app is Agora, the company is MyAgoraz).
- **Planned:**
  - `web/icons/Icon-192.png` and `Icon-512.png` (the manifest's PWA icons, and the apple-touch icon) are **Flutter's placeholder logo**, not the Agora mark. Point the manifest and apple-touch icon at the Agora PNGs (or regenerate those files from `web-app-manifest-512x512.png`) in a later pass.
  - `meta keywords` still lists "مقارنة أسعار", "compare prices Egypt", "Alexandria stores", "عروض وخصومات", "AgoraHub". Search engines ignore the tag, so left alone; trim it with the icon pass.
- **Needs from the lead:**
  - `lib/helpers/router.dart`, `SeoNavigatorObserver._updateForUri`: the title says `myagoraz` (the app is Agora), a non-home page's title and `og:title` are the raw path (`myagoraz – SearchScreen`), and the description has a typo (بسهولت) and a price-comparison/best-offers claim. Anchored diff:
    ```diff
         final title = isHome
    -        ? 'myagoraz – قارن أسعار الأزياء المحلية في مصر'
    -        : 'myagoraz – ${path.replaceAll('/', ' ').trim()}';
    +        ? 'Agora – براندات مصرية محلية في مكان واحد'
    +        : 'Agora';
    ```
    ```diff
           content:
    -          'اكتشف أفضل العروض من العلامات والمتاجر المصرية. قارن الأسعار بسهولت.',
    +          'اكتشف براندات ومتاجر مصرية محلية، شوف منتجاتها وأسعارها ومنشوراتها، واطلب منها من التطبيق.',
    ```
    (`path` then has no other use on the non-home branch; `isHome` still needs it.)
  - `tool/team_verify.sh`: the invisible-character check reads binaries as text, so any new PNG FAILs (see Verified). Suggest skipping files git treats as binary.
  - **Stage these by hand:** `web/og-image.png` (new, untracked), `web/index.html` and `web/manifest.json`. `bash tool/team_verify.sh --team platform --list` prints nothing for this change, so staging from `--list` would drop all three, and the tags would ship without the image. No OWNERS entry is needed: `web/` is platform's and is not scanned (`OWNERS:14`).
- **Needs from other teams:** none
- **Needs from the CTO:** confirm that the `@AgoraEgypt` X handle (`twitter:creator`) exists, or tell us to remove the tag.
- **Files touched:**
  - `D:\Fanterlin's Projects\MyAgora\web\og-image.png` (new, binary, 1200x630 PNG)
  - `D:\Fanterlin's Projects\MyAgora\web\index.html`
  - `D:\Fanterlin's Projects\MyAgora\web\manifest.json`
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\platform.md` (stamp on line 3; fix-pass note; Web config facts: share tags and manifest icons; Known issue 5 corrected, since canonical/og:url/twitter:url already read `myagoraz.com`; `index.html` line pointers in Web page, Web config facts and Known issues 1, 3 and 4 replaced by anchors)
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\platform.md`
  - `D:\Fanterlin's Projects\MyAgora\build\maintenance\node\make_share_card.js` (new, gitignored)
- **Verified:**
  - `bash tool/team_verify.sh --team platform web/index.html web/manifest.json` -> `ok every file is platform's` · `ok no Dart files` · `ok invisible characters: 2/2 files add none` · `ok strings: 0 uses checked against 1617 AppLocalizations members, 0 missing` · `ok l10n: app_localizations.dart unchanged from HEAD` · `ok 393 total` (400 on the first run; other teams' files moved in between) · **PASS**
  - With `web/og-image.png` added to the call: lane, parse, strings, owners ok, but 19 lines `FAIL web/og-image.png: <n> new U+00xx` (control bytes). This is the gate reading PNG bytes as text, not a real finding; overall **FAIL** for that reason only.
  - `file web/og-image.png` -> `PNG image data, 1200 x 630, 8-bit/color RGBA`; viewed it: mark centred, no seam against the background.
  - `web/manifest.json` parses as JSON; `web/index.html` keeps `<html lang="ar" dir="ltr">`; no CR lines introduced (both files LF in the working copy, as before).
  - `build/web/assets/` holds the Flutter bundle (`AssetManifest.bin`, `assets/agora.png`, ...), which is why the card sits at the web root.
  - Flutter copies `web/` into `build/web/`: `web/favicon.svg` and `web/robots.txt` exist only in `web/`, and both are in the last `build/web/`. This is not yet confirmed for `og-image.png` itself, which needs the next build.
- **Not verified:** the live URL answering `image/png` rather than `index.html` (probe `content-type` after the next deploy); how Facebook, X and WhatsApp render the card (check with the Facebook Sharing Debugger after deploy, which also clears their cached preview).

## 2026-09-17 — Fix pass D: Agora PWA icons, truthful keywords, facet doc comment
- **Built:** none (regenerated assets and copy only).
- **Fixed:**
  - **PWA icons showed Flutter's logo.** `web/icons/Icon-192.png`, `Icon-512.png`, `Icon-maskable-192.png` and `Icon-maskable-512.png` (the four `manifest.json` icons; `Icon-192.png` is also the apple-touch icon) were Flutter's placeholder. They are regenerated from the Agora mark `web/icons/web-app-manifest-512x512.png` with sharp. Plain icons: the mark full bleed. Maskable icons: the whole mark scaled to 80% of the canvas, on the mark's own edge colour `rgb(1,21,33)` (sampled; the source edge is uniform, so there is no seam). The ring spans about 89% of the source, so about 71% here, inside the 80% safe-zone circle. All four are opaque RGB (the old maskables carried alpha). The generator is gitignored at `build/maintenance/node/make_pwa_icons.js`; its text:
    ```js
    const sharp = require('sharp');
    const path = require('path');
    const root = path.resolve(__dirname, '..', '..', '..');
    const icons = path.join(root, 'web', 'icons');
    const src = path.join(icons, 'web-app-manifest-512x512.png');
    (async () => {
      const { data } = await sharp(src).extract({ left: 2, top: 2, width: 1, height: 1 })
        .removeAlpha().raw().toBuffer({ resolveWithObject: true });
      const background = { r: data[0], g: data[1], b: data[2], alpha: 1 };
      for (const size of [192, 512]) {
        await sharp(src).resize(size, size).flatten({ background }).removeAlpha()
          .png({ compressionLevel: 9 }).toFile(path.join(icons, `Icon-${size}.png`));
        const inner = Math.round(size * 0.8);
        const logo = await sharp(src).resize(inner, inner).flatten({ background }).png().toBuffer();
        const off = Math.round((size - inner) / 2);
        await sharp({ create: { width: size, height: size, channels: 3, background } })
          .composite([{ input: logo, left: off, top: off }])
          .removeAlpha().png({ compressionLevel: 9 })
          .toFile(path.join(icons, `Icon-maskable-${size}.png`));
      }
    })().catch((e) => { console.error(e); process.exit(1); });
    ```
  - **Every icon reference checked.** `index.html` links `icons/Icon-192.png` (apple-touch), `favicon.ico` and `icons/favicon-96x96.png`, and `manifest.json` lists the four icons above. All six files exist with matching case. `favicon.ico` (16, 32 and 48 px frames; the 48 px frame was decoded and viewed) and `favicon-96x96.png` already showed the Agora mark, so neither changed. No reference was added or renamed, so `manifest.json` and the `index.html` link tags are unchanged.
  - **`meta keywords` made claims we cannot make.** Removed price comparison (مقارنة أسعار, compare prices Egypt), deals (عروض وخصومات, عروض أزياء), cities (Alexandria stores, متاجر الإسكندرية, online shopping Cairo, تسوق القاهرة; `MARKETING_BRIEF.md` §8, geographic coverage), the old name AgoraHub, and the fashion-only terms, which misdescribe a catalogue that also has cafés. It now reads `Agora, أجورا, local Egyptian brands, براندات مصرية محلية, local stores, متاجر محلية, Egypt, مصر, marketplace, سوق إلكتروني`.
  - **Stale doc comment on `enrichDiscoveryProducts`** (`lib/helpers/streams_providers.dart`). It said Search's facet query differs from the grid's only in `category: 'All'` and shares this city pass. Now it says: both Search callers pass `location: 'All'`, because the grid folds the city on the server. The facets count through `search_product_category_counts`, and only when that function is missing (PGRST202/PGRST203/42883) do they count an enriched sample and compare the city with `foldForSearch`. Comment only; no code or signature changed, so no importer is affected.
- **Planned:** the doc comments on `kDiscoveryProductLimit` and `DiscoveryProducts` (same file) still describe a "client-side location pass in `enrichDiscoveryProducts`" as live for discovery. Search now passes `'All'`, so that wording is stale too. It is a doc-only fix, not done here because it was outside the brief. `web/favicon.svg` (3.8 MB) is referenced by nothing, but Flutter still copies it into every build. Propose deleting it (needs the lead's OK).
- **Needs from the lead:** stage by hand, because these are binaries and the gate is not given them: `web/icons/Icon-192.png`, `web/icons/Icon-512.png`, `web/icons/Icon-maskable-192.png`, `web/icons/Icon-maskable-512.png` (all modified, tracked). No OWNERS entry is needed (`web/` is platform's, `OWNERS:14`). In `STATUS.md` §3 (the share-card row, ~:188), "Still open: PWA icons are Flutter placeholders" is now fixed in the repo, not deployed.
- **Needs from other teams:** none
- **Needs from the CTO:** none (live effect needs the next web deploy).
- **Files touched:**
  - Binaries (modified): `D:\Fanterlin's Projects\MyAgora\web\icons\Icon-192.png` (192x192, 21,701 B), `D:\Fanterlin's Projects\MyAgora\web\icons\Icon-512.png` (512x512, 47,319 B), `D:\Fanterlin's Projects\MyAgora\web\icons\Icon-maskable-192.png` (192x192, 16,839 B), `D:\Fanterlin's Projects\MyAgora\web\icons\Icon-maskable-512.png` (512x512, 57,598 B)
  - Text: `D:\Fanterlin's Projects\MyAgora\web\index.html` (keywords only), `D:\Fanterlin's Projects\MyAgora\lib\helpers\streams_providers.dart` (doc comment only), `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\platform.md` (stamp; Web config facts: keywords fact, manifest icons note; Known issue 1 now fixed in the repo, not deployed), `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\platform.md`
  - Gitignored: `D:\Fanterlin's Projects\MyAgora\build\maintenance\node\make_pwa_icons.js` (new)
- **Verified:**
  - `bash tool/team_verify.sh --team platform web/index.html lib/helpers/streams_providers.dart docs/engineering/teams/platform.md docs/engineering/reports/platform.md` -> `ok every file is platform's` · `ok 1 Dart file(s) parse` · `ok invisible characters: 4/4 files add none` · `ok strings: 0 uses checked against 1622 AppLocalizations members, 0 missing` · `ok l10n: keys en 1640 -> 1642, ar 1684 -> 1686; Arabic characters 32633 -> 32660 (+27)` (not this pass: `app_localizations.dart` was never in the file list, and the gate run before the report was written, over the other three files, said `app_localizations.dart unchanged from HEAD` with 1620 members; the deltas appeared between the two runs, from another session) · `ok 394 total` · **PASS**
  - sharp metadata: all four icons at the stated size, 3 channels, `hasAlpha: false`. All four were viewed: the Agora mark, centred, no seam, and on the maskables the ring clears the 80% circle.
  - `web/manifest.json` parses as JSON. Every `href` in `index.html` and every `src` in `manifest.json` resolves to an existing file under `web/`. `<html lang="ar" dir="ltr">` is unchanged.
- **Not verified:** how the install icon, the maskable crop and the apple-touch icon render on a real Android launcher or iOS home screen; the live URLs (they serve the previous deploy until the next one).

## 2026-09-21 — Play readiness for the Android app (code and config only)
- **Built:** nothing new. This was an audit plus four anchored config edits. No keystore was created, no secret was read or written, no build was run.
- **Fixed:**
  - **Three permissions removed from `android/app/src/main/AndroidManifest.xml`.** Declared permissions go 9 -> 6. The manifest still parses (`XmlDocument.Load`) and now declares exactly: `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `WAKE_LOCK`, `VIBRATE`, `POST_NOTIFICATIONS`.
    - `ACCESS_BACKGROUND_LOCATION` — **removed**, as briefed. Nothing runs location in the background: the only `package:location` importers are `lib/providers/delivery_fee.dart` (checkout's "Use my location") and `lib/providers/store_porvider.dart`, both foreground, and `enableBackgroundMode()` appears nowhere in `lib/`. No courier exists and M-16 forbids tracking copy. **No plugin injects it** — the manifest-merger blame report from the last release build (`android/app/build/intermediates/manifest_merge_blame_file/release/processReleaseMainManifest/manifest-merger-blame-release-report.txt:20-22`) names this file, line 5, as the only source. A plain deletion is therefore enough; **no `tools:node="remove"` was needed**, and the `tools` namespace was not added.
    - `FOREGROUND_SERVICE` — **removed** (it carried the comment "Location Pakage"). `location` 8.0.1 declares its own `FlutterLocationService` with `android:foregroundServiceType="location"`, and `LocationPlugin.java:52` binds it with `BIND_AUTO_CREATE` on attach-to-activity. Binding creates a service; it does not foreground one. `startForeground` is reachable only through `enableBackgroundMode()`, which no Dart file calls. **The plugin's service declaration was left alone on purpose** — removing it with `tools:node="remove"` would break that bind and with it "Use my location". Blame report: this file, line 12, was the only source of the permission.
    - `RECEIVE_BOOT_COMPLETED` — **removed**. It exists for notifications that must survive a reboot. `lib/Data/local_notification_service.dart` (418 lines, the only `flutter_local_notifications` importer) has no `zonedSchedule`, no `periodicallyShow`, no `AndroidScheduleMode` and no alarm of any kind; it only calls `show()`. `flutter_local_notifications` 20.1.0's own manifest declares only `VIBRATE` and `POST_NOTIFICATIONS`, so nothing re-injects it. Blame report: this file, line 8, was the only source.
    - A block comment in the manifest records each of those three decisions and the evidence, so the next reader does not re-add them.
  - **`android:label` is now `Agora`**, a literal (`AndroidManifest.xml:45`). It was `myagoraz`, the company name, not the app's (`AppConfig.appName`). No `strings.xml` exists and none was added: "Agora" is Latin in both locales, so there is no `values-ar` variant to keep in step.
  - **iOS display name agrees:** `ios/Runner/Info.plist` `CFBundleDisplayName` and `CFBundleName` both `myagoraz` -> `Agora`. `web/manifest.json` already agreed (`name` "Agora – براندات مصرية محلية في مكان واحد", `short_name` "Agora") and was not touched.
  - **SDK levels pinned** in `android/app/build.gradle.kts`: `compileSdk = 36`, `minSdk = 24`, `targetSdk = 36`, each with a comment, replacing `flutter.compileSdkVersion` / `flutter.minSdkVersion` / `flutter.targetSdkVersion`. This closes team map Rule 8 ("Android SDK levels float with Flutter ... with no diff here"), a reproducibility hazard for an artifact the CTO signs and uploads.
- **Answers to the brief:**
  1. **Permission audit.** Source of truth: each plugin's own `android/src/main/AndroidManifest.xml` in the pub cache, plus the merger blame report from the last release build.

     | permission | verdict | who actually needs it |
     |---|---|---|
     | `INTERNET` | **needed**, keep | everything (Supabase, storage, Maps, FCM). Also injected by `firebase_messaging` 16.1.2, and declared in the debug and profile source sets. |
     | `ACCESS_FINE_LOCATION` | **needed**, keep | also injected by `package:location` 8.0.1. Used by checkout's "Use my location" (`delivery_fee.dart:144-170`, which prices the 5 EGP/km fee), the store pin in `add_business_from.dart`, and Near me. |
     | `ACCESS_COARSE_LOCATION` | **needed**, keep | same, also injected by `location`. |
     | `ACCESS_BACKGROUND_LOCATION` | **not needed — removed** | nothing. App-manifest-only, verified in the blame report. |
     | `WAKE_LOCK` | **needed**, keep | not by our Dart code — it comes from `firebase_messaging`'s own manifest, for waking the device on a push. Kept declared here as well: deleting our line would change nothing in the merged output, and the explicit declaration survives a plugin swap. |
     | `VIBRATE` | **needed**, keep | injected by `flutter_local_notifications`. The notification channel is `Importance.max` (`local_notification_service.dart:129,180`), so vibration is a live feature. Same "deleting it changes nothing, so keep it explicit" reasoning. |
     | `RECEIVE_BOOT_COMPLETED` | **not needed — removed** | nothing. No scheduled or repeating notification exists. |
     | `POST_NOTIFICATIONS` | **needed**, keep | injected by both `flutter_local_notifications` and `firebase_messaging`. It is **requested at runtime**: `LocalNotificationService.initialize()` calls `AndroidFlutterLocalNotificationsPlugin.requestNotificationsPermission()`, so Android 13+ does get the prompt — but it fires during cold-start init (the `Future.wait` in `main.dart`, ~`:108-115`), before any context explains why. Worth a product decision later; not a Play blocker. |
     | `FOREGROUND_SERVICE` | **not needed — removed** | nothing. The `location` plugin's service is bound, never foregrounded. |

     **Correcting the brief's premise:** it named `flutter_local_notifications` and **`geolocator`** as the likely sources. `geolocator` was removed from `pubspec.yaml` on 2026-09-15 and has zero importers in `lib/`; the live location package is **`location` 8.0.1**. Worth carrying into the next brief.

     **Will dropping `FOREGROUND_SERVICE` break the build?** Evidence against, from the artifacts of the last successful release build (2026-09-15): that build already ran at `targetSdk 36` with `location`'s `foregroundServiceType="location"` service merged in and **no typed `FOREGROUND_SERVICE_LOCATION` permission**, and it completed — so the typed-FGS mismatch does not abort `lintVitalRelease` here. The residual delta is real and should be watched: that build still carried the legacy `FOREGROUND_SERVICE`, and this one does not. **A manifest-merge or lint failure at configuration time is the one build-time thing to check on the first `flutter build appbundle`.** If lint ever does object, the narrowest fix is `tools:remove="android:foregroundServiceType"` on the plugin's service — which keeps the service, so the `BIND_AUTO_CREATE` bind and "Use my location" survive.

     **If the Play Console asks about foreground services at upload** (it keys on the `FOREGROUND_SERVICE_*` permissions, which we no longer declare, so it should not): the answer is "the service is bound only, never foregrounded", and the fallback is the `tools:remove` above.

     **Two more arrive by merge and were left alone (report-only, CTO's call).** `WRITE_EXTERNAL_STORAGE` comes from `video_compress` 3.1.4's manifest (blame report line 44), and AGP implies `READ_EXTERNAL_STORAGE` from it (line 45). Neither is functionally needed: `video_compress` writes to app-scoped storage, and `media_uploader.dart:206-212` already records that the old `Permission.storage` gate was removed for exactly that reason. They are not restricted permissions and trigger no Play review, but they do widen the store listing's permission line. The recipe, **not applied, because it changes manifest merging and the gate cannot check that — it needs a real `flutter build appbundle` to prove**: add `xmlns:tools="http://schemas.android.com/tools"` to `<manifest>` and declare `<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" android:maxSdkVersion="28" tools:node="replace" />`. `READ_EXTERNAL_STORAGE` disappears with it.
  2. **App name** — done, see Fixed. All three surfaces (Android label, iOS bundle name, web manifest) now say Agora.
  3. **Target and compile SDK.** This checkout is Flutter **3.44.6** stable / Dart 3.12.2. Its `FlutterExtension.kt:23,26,34` resolves `compileSdkVersion = 36`, `minSdkVersion = 24`, `targetSdkVersion = 36`. **36 is the newest stable Android API**, so it clears Play's minimum target for new apps and for updates by construction — a Play floor is never above latest-stable. (Confirm the exact current floor and its deadline in the Play Console before the upload; it cannot be verified from this checkout.) **The pin changes no behaviour today** — same numbers — it only stops a `flutter upgrade` from silently moving the level of a signed artifact. What targeting 35/36 already means for us, all of it already satisfied:
     - **Android 14 typed foreground services:** a typed FGS needs its matching `FOREGROUND_SERVICE_*` permission. We now declare no FGS permission at all and never start one, so this is moot.
     - **Android 14 exact alarms:** `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` are not declared and nothing schedules one.
     - **16 KB page sizes (required for apps targeting API 35+):** AGP 8.9.1 with the Flutter 3.44 engine produces aligned `.so` files, and the only native libraries are the engine's plus the plugins'. **This is a pre-upload check for the lead, not a claim made here:** unzip the `.aab` and run Android's `check_elf_alignment.sh`, or `zipalign -c -P 16 -v`, over `base/lib/arm64-v8a/*.so`. Play also flags it at upload.
     - `minSdk` stays 24 (Android 7.0), unchanged.
  4. **Version.** `pubspec.yaml` is `version: 1.0.0+1` — `versionName` 1.0.0, `versionCode` 1. **`1.0.0+1` is correct for a first upload**; no edit was made. The rule the CTO must hold to: **a versionCode is burned permanently the moment a build reaches any track, internal testing included.** A rejected, halted or replaced upload does not give it back. So every subsequent upload needs a strictly greater integer — bump the number after the `+` in `pubspec.yaml` (`1.0.0+2`, `+3`, ...) even when `versionName` does not move, or pass `--build-number=N` to the build. `versionName` is the string shoppers see and may repeat. `android/app/build.gradle.kts` still reads both from `flutter.versionCode`/`flutter.versionName`, so `pubspec.yaml` stays the single place to change it, and `ios/Runner/Info.plist` already tracks the same values through `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)`.
  5. **Building and signing the `.aab` (for the lead and the CTO; not run here).**
     - Command, detached like the web build (CLAUDE.md, Environment gotchas), and **never while a web build is running** — the two together exhaust this 7.8 GB machine: `Start-Process flutter.bat -ArgumentList 'build','appbundle','--release' -WorkingDirectory (Get-Location).Path -RedirectStandardOutput $log -RedirectStandardError "$log.err" -WindowStyle Hidden`. Output: `build/app/outputs/bundle/release/app-release.aab`. Expect roughly the APK's ~56 minutes (R8). **The build needs network**: the `com.google.firebase.crashlytics` 3.0.8 plugin uploads the R8 mapping file during a minified release build.
     - **`android/key.properties` — fields only, never generated or stored here.** It is a four-line Java properties file that `build.gradle.kts:4-8` loads, and it is **already gitignored** (`android/.gitignore:11-13` covers `key.properties`, `**/*.keystore`, `**/*.jks`), so neither it nor the keystore can be committed by accident. The keys, exactly as the signing block reads them:
       - `storeFile` — path to the CTO's keystore file, relative to `android/` or absolute.
       - `storePassword` — the keystore's password.
       - `keyAlias` — the alias of the signing key inside that keystore.
       - `keyPassword` — that key's password.
       **Until the file exists, the release build type falls back to the debug signing config** — sideloadable, and rejected by Play. Creating the keystore is the CTO's job, on the CTO's machine; Play App Signing means the upload key can be rotated later, but the keystore file and its passwords must still be kept safe.
  6. **No `MAPS_API_KEY`: does it start and behave sanely?** Yes — **it does not crash, but a reviewer sees a blank map.** The `val mapsApiKey` block in `build.gradle.kts` (`defaultConfig`, ~`:71-77` after this pass's edits) resolves the key from `local.properties` or the environment, falls back to `""`, and logs a Gradle warning; the manifest passes it as `com.google.android.geo.API_KEY`. With an empty key the Maps SDK still creates the platform view and reports success — it just authorises nothing and draws grey tiles. `near_me_page.dart:803` already documents this: *"google_maps_flutter reports no tile failures, so a map that is created but draws no tiles (Android without MAPS_API_KEY) cannot be detected here."* The page's own guard (`_mapTimedOut` -> "Map unavailable") only catches a map that is never created, so it will not fire. Everything else on Near me — the distance-sorted store list, Open now, the rail — is Dart and unaffected. **Recommendation: set `MAPS_API_KEY` in `android/local.properties` before the first upload**, or a reviewer's screenshot of Near me is a grey rectangle with pins on nothing. No code change is needed once the key is there.
  7. **Cold first run without sign-in.** Nothing on the startup path asserts a signed-in user. `main.dart` runs Firebase, the network probe and notification init inside one `Future.wait(..., eagerError: false)` (~`:108-115`, grepped this pass — the team map's older `:111-119` had drifted), so a failure in any of them is logged, not thrown; the awaited `SupabaseClientManager.initialize(` (~`:98`) likewise only logs. The app opens on Ranked, which reads `top_ranks` rows with the anon key, and the marketplace is browsable signed out — that is what the live web build does today. The Android-only deltas on a cold first run are the FCM token fetch and the `location` plugin's service bind, both of which fail soft, plus the notification-permission prompt noted above. **Not device-tested** — no APK or bundle has been built or installed from this checkout since these edits, and nothing here was verified on hardware.
- **Planned:** nothing further in this lane until the CTO decides on the report-only items below.
- **Needs from the lead:**
  - Nothing to add to `app_localizations.dart` — this pass added no string.
  - `STATUS.md`: team map **Known issue 16** ("no release keystore; `ACCESS_BACKGROUND_LOCATION` and untyped `FOREGROUND_SERVICE` need policy review") is now half closed — both permissions are gone; the keystore is the remaining hard blocker.
  - When the `.aab` is built, run the 16 KB alignment check on `base/lib/arm64-v8a/*.so` before the upload.
- **Needs from other teams:** none. No public signature changed, no shared file was touched, and no Dart file was edited, so no importer in any team is affected.
- **Needs from the CTO:**
  1. **The release keystore, and `android/key.properties`** with the four fields above. This is the one hard blocker: without it every release build is debug-signed and Play refuses it.
  2. **`applicationId` confirmation before the first upload.** `com.believers.myagoraz` (`build.gradle.kts`, `defaultConfig`) is **permanent** — Play binds a package name to a listing for ever, and it cannot be changed afterwards. It reads as the old company name rather than Agora. If it should be something else, it must change **now**, and the change also moves the Android custom scheme and OAuth callback (`AndroidManifest.xml`), the iOS bundle id, the Firebase Android app registration and `google-services.json`.
  3. **`MAPS_API_KEY` for Android** (already in STATUS's pending list) — see 6 above.
  4. **ABI reach.** `packaging.jniLibs` (`build.gradle.kts`) keeps only `arm64-v8a` and excludes `armeabi-v7a`, `x86` and `x86_64`. That satisfies Play's 64-bit rule and keeps the bundle small, but it excludes 32-bit-only phones (still common on low-end Egyptian handsets) and x86_64 Chromebooks and emulators. A reach decision, not a defect.
  5. **`WRITE_EXTERNAL_STORAGE` / `READ_EXTERNAL_STORAGE`** from `video_compress` — apply the recipe in 1 above, or accept them on the listing.
  6. **App Links still cannot verify** (team map Known issue 2): live `myagoraz.com/.well-known/assetlinks.json` is `[]`, and it needs the release keystore's SHA-256 fingerprint, so it can only be written after item 1. The `myagoraz.page.link` intent filter targets the discontinued Firebase Dynamic Links and should be dropped.
  7. **Play Console paperwork this audit cannot do:** the Data safety form (the app collects location, photos and an email), a privacy policy URL (the app has `/Privacy`), the content rating questionnaire, and — since the app takes orders — the appropriate commerce declarations.
- **Files touched:**
  - `D:\Fanterlin's Projects\MyAgora\android\app\src\main\AndroidManifest.xml` (three permissions removed, with a block comment recording why; `android:label` -> `Agora`)
  - `D:\Fanterlin's Projects\MyAgora\android\app\build.gradle.kts` (`compileSdk`, `minSdk`, `targetSdk` pinned to 36/24/36 with comments; a comment on `versionCode`)
  - `D:\Fanterlin's Projects\MyAgora\ios\Runner\Info.plist` (`CFBundleDisplayName`, `CFBundleName` -> `Agora`)
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\teams\platform.md` (stamp; Release/Android manifest facts, Rule 8 and Known issue 16 rewritten)
  - `D:\Fanterlin's Projects\MyAgora\docs\engineering\reports\platform.md` (this entry)
  - Not touched: `pubspec.yaml` (1.0.0+1 is right for a first upload), `web/manifest.json` (already Agora), `android/local.properties`, `android/key.properties` (does not exist), any keystore.
- **Verified:**
  - `bash tool/team_verify.sh --team platform android/app/src/main/AndroidManifest.xml android/app/build.gradle.kts ios/Runner/Info.plist docs/engineering/teams/platform.md docs/engineering/reports/platform.md` -> `ok every file is platform's` · `ok no Dart files` · `ok invisible characters: 5/5 files add none` · `ok strings: 0 uses checked against 1776 AppLocalizations members, 0 missing` · `ok l10n: app_localizations.dart unchanged from HEAD` · `ok 417 total` · **PASS** (the same run over the three code files alone also passed, `3/3 files add none`)
  - `System.Xml.XmlDocument.Load` parses both edited XML files. The manifest's `//uses-permission` nodes are exactly the six listed above, down from nine.
  - Permission sources read directly, not assumed: the `location-8.0.1`, `flutter_local_notifications-20.1.0`, `firebase_messaging-16.1.2`, `video_compress-3.1.4`, `connectivity_plus`, `permission_handler_android`, `image_cropper-8.1.0`, `google_maps_flutter_android`, `share_plus`, `image_picker_android`, `url_launcher_android` and `geocoding_android` manifests in the pub cache, cross-checked against `manifest-merger-blame-release-report.txt` from the 2026-09-15 release build.
  - `permission_handler` is imported by exactly one file (`add_business_from.dart:107`) and used for exactly one call, `openAppSettings()` (`:676`). It declares no permission of its own, so it contributes nothing to the manifest.
- **Not verified:** **nothing parse-checked `android/app/build.gradle.kts`.** The gate printed `ok no Dart files`, and `XmlDocument.Load` covered only the two XML files; the Kotlin DSL has no checker short of a Gradle run. The edits there are comment lines plus three integer assignments, so the risk is low, but a configuration error would surface on the first build, not before it. Also unverified: no build was run, so the merged manifest after these edits, the R8 pass, the 16 KB alignment and the bundle's ABI splits are all unconfirmed; `flutter analyze` was not run (no Dart changed); nothing was tested on a device, including the blank-tile behaviour without `MAPS_API_KEY`, the notification prompt on Android 13+, and the cold first run signed out. iOS was not built — there is still no Podfile (Known issue 15), so the `Info.plist` change is untested there too.

## 2026-09-26 — Groundwork for real push: the device asks for a token, keeps it, and gives it back

- **Built:**
  - **The device half of FCM, in three new files under `lib/services/push/`.** `PushTokenService.instance` (`push_token_service.dart`) is now the **only** place in the app that calls `getToken()`. It subscribes to `onAuthStateChange` itself and to `onTokenRefresh`, so it needs no provider, no widget and no shared file: `AuthChangeEvent.signedIn` registers (and may ask for permission), `initialSession` / `tokenRefreshed` / `userUpdated` re-register without asking, `signedOut` forgets the device. On a rotated token the previous one is deleted before the new one is stored. `AppConfig.appVersion` and the app locale (the same SharedPreferences key `LanguageProvider` persists) travel with the row, because a sender needs to know which words to write and which payload shape this build understands.
  - **Started with no `main.dart` edit.** `FirebaseService.initialize()` calls `PushTokenService.instance.start()` from its `finally`, gated on `_isInitialized` — that block is reached by all three in-try paths (fresh init, "already initialised", duplicate-app), where a tail-of-method call would have been skipped by the `return` inside the try. `main.dart:101-108` awaits Supabase before `:111-119` runs `FirebaseService.initialize()`, so the auth listener attaches to a live client. The Crashlytics batch's pending `main.dart` diff (map, App startup 5a) is why this route was chosen: a one-line request can sit unapplied for eleven days, and this feature would have been dead in the meantime.
  - **`push_token_repository.dart`, which is also the contract for backend.** Two RPCs — `register_push_token(p_token, p_platform, p_app_version, p_locale)` and `delete_push_token(p_token)` — with the full requirement list in the file header (upsert on the token, a delete that works for an already-signed-out session, `on delete cascade` from `auth.users`, pruning on FCM `UNREGISTERED`). Nothing logs the token: it is a send capability.
  - **`push_config.dart`, pure and dependency-free**, holding where the web VAPID **public** key comes from and what counts as "not configured": `--dart-define=AGORA_FCM_VAPID_KEY` (the override) then `<meta name="agora-fcm-vapid-key">` in `web/index.html` (the normal slot: a deploy, not a 10-22 minute rebuild). `isConfiguredPushValue` rejects empty, whitespace-bearing, nine known placeholder words including the shipped `REPLACE_WITH_VAPID_PUBLIC_KEY`, and anything under 40 characters, so a deployed placeholder cannot make `getToken()` throw on every launch. No key, no web token, no prompt.
  - **`web/firebase-messaging-sw.js` and its registration.** Compat 9.23.0, the generation `index.html` already hand-loads, with the same public Firebase config object as `index.html` and `firebase_options.dart`. `onBackgroundMessage` returns early for a payload that carries a `notification` block — the browser has already drawn that one, and this is the same guard `firebaseMessagingBackgroundHandler` keeps in `main.dart` — needs both `data.title` and `data.body` before it shows anything, sets `dir: 'auto'` so an Arabic title lays out RTL, de-duplicates by notification / conversation / order id, and on click focuses an existing tab (navigating it when `data.route_name` is an in-app path) or opens one. `index.html` registers it at scope `/firebase-cloud-messaging-push-scope`, which is the scope the Firebase JS SDK uses itself, so the registration is idempotent with the SDK's and cannot replace Flutter's own worker at `/`. Registering installs the worker and asks the reader for nothing.
  - **A caller-facing API instead of a prompt we do not own.** `enableFromUserGesture()` (ask + register, from inside a real tap), `availability()` → `PushAvailability(supported, configured, granted, canAsk, enabled)`, `forgetDevice()`. Messaging's notifications page is where the web tap belongs; see **Needs from other teams**.
- **Fixed:**
  - **The web asked for permission on the arrival of a notification, outside a user gesture** (audit bug 2, messaging's `local_notification_service.dart` `_showWebNotification`), which browsers routinely deny for good. Nothing in platform's lane now asks on web except `enableFromUserGesture()`, and the service never calls `requestPermission()` on web by itself — `_hasPermission(mayAsk:)` refuses to ask when `kIsWeb`. **Fixed on our side only: the bug is still live in the app** until messaging deletes its own ask, and the order matters — messaging's deletion must land *before or with* any UI that calls `enableFromUserGesture()`, because one arrival-time prompt can record a permanent browser denial that no well-timed ask can undo.
  - **Android asked at cold start, before sign-in** (audit bug 1). The ask is now after sign-in, through `FirebaseMessaging.requestPermission()`, which requests `POST_NOTIFICATIONS` on Android 13+ (read in `firebase_messaging-16.1.2/android/.../FlutterFirebasePermissionManager.java:63`, not assumed). **Also fixed on our side only, and inert until messaging acts:** while `LocalNotificationService.initialize()` still asks at launch, the reader is prompted before sign-in exactly as before and our ask then finds permission already answered and shows nothing. Nothing regresses in the meantime; the fix simply does not take effect. The ask has two triggers, not one: `AuthChangeEvent.signedIn`, and a session restored at launch (`initialSession`, and `start()` itself). That second trigger is deliberate — `signedIn` fires only on an actual sign-in, so a reader who has not answered yet would otherwise never be asked again on any later launch; Android and iOS raise no second dialog once it has been answered, so it cannot nag, and on web `_hasPermission` still refuses to ask at all.
  - **`AndroidManifest.xml` named a notification channel the app never created.** `com.google.firebase.messaging.default_notification_channel_id` was `high_importance_channel`; nothing in `lib/` creates it, so a notification the FCM SDK renders while the app is dead would land in the SDK's fallback channel at default importance, under a name the reader has never seen. It is now `general_notifications`, messaging's `showNotification` default (created at `Importance.max`), and `PushTokenService` creates that channel eagerly when it registers a token so it exists before the first push. Foreground and closed-app notifications now share one channel. The icon (`@drawable/ic_notification`) and colour (`@color/colorAccent`) were checked to exist and were left alone.
  - **Sign-out could not have removed a token** even with the table in place: `AuthChangeEvent.signedOut` fires *after* the JWT is gone, so the delete runs as `anon`. Two answers: the contract asks backend to key the delete on the token alone, and the device calls `FirebaseMessaging.deleteToken()` regardless, which makes the token unusable immediately and turns the sender's next attempt into the `UNREGISTERED` that prunes the row.
- **Planned:** nothing further on the device side until the token store exists and the VAPID key is set; then re-check `register_push_token`'s real parameter names against this contract (a rename is a one-line change in `push_token_repository.dart`) and confirm on a device that a token is fetched and a background push is drawn. **Proposed — needs CTO approval:** the sender (a Supabase edge function or database webhook over FCM HTTP v1, sending **data-only** messages so the copy stays in the reader's language). It is not ours by ownership — `supabase/` is backend's — and it has no owner today.
- **Needs from the lead:**
  - **No l10n edit is needed for this batch.** The device half is silent by design and references no `AppLocalizations` member; the gate reports 0 missing. `C:\Users\User\AppData\Local\Temp\push_strings.json` holds four keys **for the caller**, ready to paste, and they should be added **only when messaging builds the affordance**, not before, or they ship unused:

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `pushEnableTitle` | get | Turn on notifications | تشغيل الإشعارات | messaging's notifications page, the enable row |
    | `pushEnableBody` | get | Hear about your orders and messages while the app is closed. | اعرف بطلباتك ورسائلك وأنت خارج التطبيق. | same |
    | `pushEnableAction` | get | Turn on | تشغيل | same, the button that calls `enableFromUserGesture()` |
    | `pushEnableBlocked` | get | Notifications are blocked in your browser or phone settings. | الإشعارات محجوبة من إعدادات المتصفح أو الهاتف. | same, when `availability().canAsk` is false and `granted` is false |
  - **No OWNERS edit:** `lib/services/` resolves to platform, so the three new files are already ours (the gate's owners check counts 427 and passes). `web/` is platform's out of band, which is why the lane check accepts the two web files.
  - **An optional `main.dart` line, NOT required:** if you would rather the start be visible in startup order, `PushTokenService.instance.start()` as a microtask beside the other bridges at `:183-201` is idempotent and harmless. The `FirebaseService` hook already covers it; do not add both expecting two effects.
- **Needs from other teams:**
  - **messaging → `lib/Data/local_notification_service.dart`, two deletions (the exact change, since the file is yours):**
    1. In `initialize()`, remove the Android block that asks at cold start — `final androidPlugin = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>(); if (androidPlugin != null) { final granted = await androidPlugin.requestNotificationsPermission(); ... }` (~:57-61) — and, if you agree it belongs to the same moment, the iOS `requestPermissions` block just below it (~:64-71). Keep the channel work and the `_plugin.initialize()` call. The ask now happens after sign-in in `PushTokenService._registerFor`, which requests `POST_NOTIFICATIONS` on Android 13+ and the iOS alert/badge/sound permission through `FirebaseMessaging.requestPermission()`. Without this deletion the reader is prompted twice on a fresh install, and once before they have any reason to say yes — which is the denial the audit is about.
    2. In `_showWebNotification` (~:265-267), stop calling `html.Notification.requestPermission()`. Show the notification when `permission == 'granted'` and return silently otherwise. Asking on arrival is outside a user gesture; a browser either ignores it or records a permanent denial, which also kills the later, well-timed ask.
  - **messaging → the notifications page (`lib/ui/pages/notifications_page.dart`), one row.** Call `await PushTokenService.instance.availability()`; when `canAsk` is true, draw a row using the four strings above, and on tap call `PushTokenService.instance.enableFromUserGesture()` **synchronously inside the tap handler** (no `await` before it, no post-frame callback: a browser only accepts a prompt raised from the gesture itself). It returns `Future<bool>` and never throws; false means "still off", and nothing else needs to change. This is the one thing the whole web push path waits on besides the key.
  - **accounts → `lib/ui/pages/User/delete_account.dart` and the sign-out paths (`settings_page.dart`, `you_page.dart`).** Call `await PushTokenService.instance.forgetDevice()` **before** `signOut()` / before deleting the account. It is safe to call signed out and it never throws; calling it early is what lets the server row be removed with a valid JWT. Without it the listener still runs on `signedOut`, but the delete is anonymous and depends on backend keying it on the token.
  - **backend → a new migration, `push_tokens` plus two functions.** Shape, as documented in `lib/services/push/push_token_repository.dart`: table `public.push_tokens (id uuid pk default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade, token text not null unique, platform text not null check (platform in ('android','ios','web')), app_version text, locale text, created_at timestamptz not null default now(), last_seen_at timestamptz not null default now())`, RLS on, own-rows select only, no client insert or update. `public.register_push_token(p_token text, p_platform text, p_app_version text, p_locale text)` — `security definer`, `auth.uid()` supplies `user_id`, upsert on `token` (moving `user_id` when a different reader signs in on the same device, and `last_seen_at` on every call, never a duplicate row); refuse with no session. `public.delete_push_token(p_token text)` — `security definer`, **must work with `auth.uid()` null**, because sign-out completes before the client hears about it; key it on the token, which is itself the capability. The client degrades silently on `PGRST202`, `PGRST203`, `PGRST205`, `42883`, `42P01` and `42501`, so an unapplied migration costs nothing. A row must carry only `user_id`, `token`, `platform`, `app_version`, `locale`, `created_at`, `last_seen_at`; it must **not** carry a device model, OS build, screen size, advertising or vendor id, IP address, coordinates, email, phone, or any session token. Please also say whether `notifications` rows and push should share one writer, since a guest with no account can receive neither.
- **Needs from the CTO:** the Firebase console steps and the two credentials, in the closing list below. Nothing in this batch needs a migration to be safe.
- **Files touched:**
  - `lib/services/push/push_token_service.dart` (new)
  - `lib/services/push/push_token_repository.dart` (new)
  - `lib/services/push/push_config.dart` (new)
  - `lib/services/firebase_service.dart`
  - `web/firebase-messaging-sw.js` (new)
  - `web/index.html`
  - `android/app/src/main/AndroidManifest.xml`
  - `docs/engineering/teams/platform.md`
  - `docs/engineering/reports/platform.md` (this entry)
  - `C:\Users\User\AppData\Local\Temp\push_strings.json` (the caller's strings, outside the repo)

  Deleted: none.
- **Verified:**
  - `bash tool/team_verify.sh --team platform lib/services/push/push_config.dart lib/services/push/push_token_repository.dart lib/services/push/push_token_service.dart lib/services/firebase_service.dart web/firebase-messaging-sw.js web/index.html android/app/src/main/AndroidManifest.xml`:

    ```
    == 7 file(s) for platform
    == lane
      ok    every file is platform's
    == parse
      ok    4 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      ok    strings: 0 uses checked against 1882 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    427  total
    PASS
    ```

    The same run over nine files — the seven above plus `docs/engineering/teams/platform.md` and this report — also PASSes, `invisible characters: 9/9 files add none`, after the last edit to `enableFromUserGesture` (the permission prompt is now raised with nothing awaited before it, so a browser's transient activation from the tap is still live).
  - **Package APIs read in the pub cache, not assumed.** `firebase_messaging-16.1.2/lib/src/messaging.dart`: `getToken({String? vapidKey})`, `deleteToken()`, `onTokenRefresh`, `isSupported()`, `getNotificationSettings()`, `requestPermission()` all exist as used. `firebase_messaging_web-4.1.3`: `getToken` returns **null** on an unsupported browser instead of throwing, and `onTokenRefresh` is deliberately a no-op broadcast stream, so subscribing to it on web is safe; its `getToken` also shows the JS SDK registers `firebase-messaging-sw.js` itself, which is why the scope in `index.html` matches the SDK's. `gotrue-2.18.0/lib/src/constants.dart`: the `AuthChangeEvent` values switched on exist, and `userDeleted` is deprecated, so it is not referenced. `flutter_local_notifications-20.1.0`: `createNotificationChannel(AndroidNotificationChannel)` and the `(id, name, {description, importance})` constructor as used.
  - **Unmigrated database.** Every write goes through `PushTokenRepository`, whose two RPCs do not exist on the live project: the call throws `PostgrestException` `PGRST202`, `isAbsentOrRefused` returns true, `AppLogger.debug` records it (never `AppLogger.error`, which would raise a non-fatal Crashlytics report), and the app carries on with no token stored. No column, table, view or existing RPC is read or written, and no existing RPC gained a parameter.
  - **Silent on every failure path, by construction.** `start()` returns without touching anything when the platform is unsupported or `Supabase.instance` throws (caught as `Object`, because "not initialised" is an `AssertionError` / `LateInitializationError`, not an `Exception`) — which is also the guard that keeps it inert in the FCM background isolate. `_fetchToken`, `_hasPermission`, `_pushSupportedHere`, `availability`, `enableFromUserGesture`, the channel creation, the SharedPreferences reads and writes and the VAPID meta read are each wrapped; none can throw into a caller and none shows the reader anything. Web asks for no token while the placeholder key is in place.
  - **No secret entered the repo.** The only value added to a tracked file is the placeholder `REPLACE_WITH_VAPID_PUBLIC_KEY`; the service worker repeats the public web Firebase config already in `index.html` and `firebase_options.dart` byte for byte (checked against both). No server key, no service account, no private VAPID half. The token itself is never logged.
  - `dart format --output=none` on the three new Dart files and `firebase_service.dart`: parse clean (it reported one formatting difference and wrote nothing, as `--output=none` does; the repo is not format-clean).
  - `web/index.html` still reads `<html lang="ar" dir="ltr">` and `firebase.json` still sends `Cache-Control: no-cache`: neither was touched.
- **Not verified:**
  - **Nothing was built, deployed or run.** No `flutter analyze` (the lead's, once per batch), no web build, no APK, no device. So: the service worker has never been registered by a browser, no token has ever been fetched on Android or web, the Android 13+ prompt has not been seen, `createNotificationChannel` has not run on a phone, and the manifest's new channel id has not been through a manifest merge.
  - **The service worker's JavaScript was not executed or linted** — there is no JS toolchain in this lane. It was written in ES5-compatible style (`var`, `function`, no optional chaining) and read line by line; a typo would show as a failed registration in the console, which is what the post-deploy probe should look for.
  - **`firebase-messaging-sw.js` must be probed after the next deploy**, for `content-type: application/javascript` and not `text/html`: the SPA rewrite in `firebase.json` answers a missing file with `index.html` at 200 (Rule 2), and a browser refuses to register that, silently.
  - **The two Firebase SDK generations on the page** (Known issue 3) now also include a service worker on the compat generation. Whether `firebase_core_web`'s injected 12.9.0 modules and this 9.23.0 worker can disagree about the same registration was reasoned about, not measured.
  - **The upgrade path leaves a stale channel row, and that is unverified on a device.** An existing install may already show `high_importance_channel` in Android's notification settings — the FCM SDK creates the id the manifest names as its default — and that row now goes unused, while `general_notifications` exists only once the app has shown a local notification or `PushTokenService` has created it. Not a defect, but a reader who upgrades can see one channel that no longer does anything. Android also never raises a channel's importance after creation; both paths create `general_notifications` at `Importance.max`, so no importance change is expected there.
  - Whether Android really raises no second dialog on a launch after a denial, which is what makes the `initialSession` ask safe: read from the POST_NOTIFICATIONS rules and `FlutterFirebasePermissionManager`, not tested on a phone. If it does nag, the one-line change is to ask only when `authorizationStatus == AuthorizationStatus.notDetermined`.
  - The contract itself: the RPC names and parameter names are ours to propose, and backend has not written them yet. If the real names differ, the two constants and one params map in `push_token_repository.dart` are the whole change.
- **What the CTO must do, and what still has no owner.** In order:
  1. **Firebase console → Project settings → Cloud Messaging.** Confirm the Cloud Messaging API (V1) is enabled for project `myagoraz`. Google has retired the legacy server key, so the sender will need a **service account JSON** (Project settings → Service accounts → Generate new private key) for FCM HTTP v1. **Keep it in the sender's environment only — never in this repo, and never in a message to an agent.**
  2. **Same page → Web configuration → Web Push certificates → Generate key pair.** Paste the **public** key (87-88 characters) into `web/index.html`'s `<meta name="agora-fcm-vapid-key" content="…">`, replacing `REPLACE_WITH_VAPID_PUBLIC_KEY`. That is a deploy, not a rebuild. Until it is done, web push is off and the app asks for no web token. The private half of that pair stays in the console.
  3. **Android:** nothing to configure — `google-services.json` and `firebase_options.dart` are already in place. iOS would additionally need an APNs auth key uploaded to the same page, and iOS has never been built here (Known issue 15).
  4. **Approve the token table:** backend's `push_tokens` migration, to the shape above. Until it is applied, no device keeps a token, so nothing can be sent to anyone.
  5. **Decide who writes the sender.** It has no owner. `supabase/` is backend's lane, the payload contract is messaging's (it decides the `data` keys the device reads), and platform owns neither. Until someone is given it, this batch changes nothing a reader can see: a closed app still receives nothing, on Android or web. The device is simply ready.

## 2026-10-03 — Play release hardening: the pass's work, finished and verified by the lead

The platform agent running this pass died mid-flight on an API rate limit, after
writing its code but before its report. The lead reviewed every change it left,
verified the claims that could be verified without a build, and committed them.
This entry is the lead's, not the agent's.

- **Kept, after checking the reasoning:**
  - `android/app/proguard-rules.pro` rewritten with justified keeps. The rules
    that survive are Crashlytics' `SourceFile,LineNumberTable` plus custom
    exception classes, `Signature`/`*Annotation*`, `kotlin.Metadata`,
    `com.google.firebase.**`, `com.google.android.gms.tasks.**`, the FCM
    `onMessageReceived`/`onNewToken` members, `@androidx.annotation.Keep`, and
    `R$*` int fields. **`-keepclassmembers class com.example.** { *; }` looks
    like a template leftover and is not:** `video_compress` 3.1.4 (pubspec:87)
    really publishes `com.example.video_compress.*`. Verified the package is
    still a dependency. Delete the rule only with the package.
  - `android/app/src/main/res/raw/keep.xml` (new): resource-shrinker keeps for
    `ic_notification` and `ic_launcher*`, which Dart resolves **by name** at run
    time (`local_notification_service.dart`), so the shrinker cannot see them.
    Both are reachable from the merged manifest today; this makes that
    independent of a meta-data entry nobody would think to check.
  - **Android 12+ splash fix**, `values-v31/styles.xml` and
    `values-night-v31/styles.xml`: from API 31 the system draws the starting
    window and only honours `windowBackground` when it is a flat colour. Ours is
    a layer-list over a 1×1 navy bitmap, so on API 31+ — most phones in the
    field — the splash fell back to the platform default: a white flash in light
    mode, black in dark. Both files now set
    `windowSplashScreenBackground` to `@color/colorPrimary` (#082032, verified in
    `values/colors.xml`), which is the colour that bitmap already paints. No new
    colour decision.
  - `android/build.gradle.kts`: `google-services` 4.4.0 → 4.4.2, to agree with
    `settings.gradle.kts`, where the same plugin is declared at 4.4.2. While they
    disagreed, which jar loaded depended on classloader order.
  - `tool/check_so_alignment.mjs` (new): checks the 16 KB page alignment Android
    15 needs, by parsing each `.so`'s PT_LOAD `p_align` — the check Play itself
    runs — and, for an APK, that the entries are STORED at 16 KB offsets. **Its
    `--self-check` passes here (6 assertions).** Run it on the bundle after the
    build.
- **Not reached by the pass; done by the lead instead:**
  - **Debug surfaces:** `/NotificationTest` is behind `kDebugMode` and out of
    `isPublicAppPath` (2026-09-24). `AppConfig.isDevelopment` / `enableCrashlytics`
    read `kDebugMode` the right way round, and the `kDebugMode` blocks in
    `error_handler.dart` / `error_mapper.dart` only *add* detail in debug. No
    inverted guard found.
  - **Seven raw `print(` calls remain** in release code —
    `services/optimized_video_player.dart:120`, `services/video_cache_service.dart`
    (×5), `ui/categroise/views/enhanced_feed.dart:165`. All are catch-arm
    diagnostics printing an exception, no personal data and no token, so they are
    noise in logcat rather than a leak. They should become `AppLogger` calls;
    filed here rather than fixed, because they are feed's and platform's files
    and this pass had no mandate in feed.
  - **Maps with no key:** `GoogleMap(` appears only in `near_me_page.dart`, which
    already carries an error-and-retry path (`ErrorRetryWidget`, `onRetry`). With
    no key the tiles are blank rather than a crash. Whether a blank map says
    anything to the reader is unproven until it is seen on a device.
  - **versionCode:** documented in `docs/PLAY_RELEASE.md` §4 — bump pubspec's
    build number per upload; Play rejects a reused one and an uploaded number
    cannot be freed.
- **Still open from the pass's brief:** the merged-manifest permission list can
  only be read from a real build, so it is step 4 of `docs/PLAY_RELEASE.md` §5.
- **Verified:** `bash tool/team_verify.sh` over the changed files: lane, parse,
  invisible characters, strings and owners all ok, l10n unchanged. The alignment
  tool's own self-check passes. **Not verified:** nothing was built, so the R8
  rules have not been exercised by a real minified build, the splash has not been
  seen on an API 31+ device, and the alignment check has not run on an artifact.

## 2026-11-22 — Redesign screens pass
- **Built:**
  - `lib/ui/Notification/commerce_ui.dart` `OrderCard` (the store's /OrderPage list, rendered by commerce's `lib/ui/store/orders.dart`): flat card via the new `CloudCard`; the status pill now has `OrderStatusPill`'s three looks (in flight: `primaryContainer` fill and `primary` text; delivered/completed: 1px `outline` edge and `onSurfaceVariant`; cancelled, and now also refunded/returned: 1px `error` edge and `error`), with `AgoraTokens.statusPillPadH/V`, `pill`, `title115` through `AgoraTokens.localized`. It mirrors the widget rather than reusing it, because `OrderStatusPill` takes a `ShopperOrder` and this card has only the raw token. The per-status icons and the six `Colors.amber/lightBlue/orange/teal/indigo/green` tints are gone. Every label is unchanged. The advance action is `FilledButton.tonalIcon` with explicit `primaryContainer`/`onPrimaryContainer`, not filled (see below). The address box is `surfaceContainer` instead of `surfaceVariant` at 0.35. The callbacks and the API are unchanged.
  - `lib/Widgets/card.dart` `CloudCard`: now a StatelessWidget, flat: `Material(surfaceContainerLow)` with a 1px `outlineVariant` edge at `AppRadius.card` (16), clipped, an InkWell with haptic on tap. There is no shadow, no hover scale and no hover border. The constructor (`key`, `child`, `height`, `onTap`) is identical, so every caller compiles.
  - `lib/Widgets/button.dart` `CloudButton`: success is `secondary`/`onSecondary` (was `Colors.green` at 0.8 with white), error is `error`/`onError`, the secondary idle fill is `surfaceContainerLow` with a 1px `outlineVariant` edge, and the primary's drop shadow is removed.
- **Fixed:**
  - `lib/helpers/snackbar_helper.dart`: snackbars took a raw `#2E7D32` and `Colors.orange` with white text, which fails in dark mode, where the roles are light. They are now palette pairs: success `secondary`/`onSecondary`, error `error`/`onError`, warning `tertiary`/`onTertiary`, info `inverseSurface`/`onInverseSurface` (the M3 default, so info no longer looks like success). Elevation is 0.
  - `lib/ui/Notification/global_event_overlay.dart`: the same four pairs replace `Colors.green/orange` and white content. Its info was `secondary`, which would have collided with the new success. The radius is now 12 and elevation 0.
  - `lib/helpers/error_handler.dart`: the dialog icon is `error`. The suggestion box is `primaryContainer` with an `outlineVariant` edge, a `primary` icon and `onPrimaryContainer` text (was `Colors.blue`). The crash screen icon is `error` through a `Builder`.
  - `lib/helpers/media_uploader.dart`: the error and success snackbars are `error`/`onError` and `secondary`/`onSecondary`, the error text is `error`, the operation text is `primary`, and the progress bar is `surfaceContainerHighest` track with `secondary` at 100% and `primary` otherwise. The native uCrop toolbar (`Colors.white`) is left as it is.
  - Grep of all 79 platform Dart files for `AgoraTokens.accent\b`, `onAccent`, `navy`, `ink\b`, `inkMuted`, `hairline\b`: the only hits are in `lib/ui/pages/explore/web/ranked_desktop_kit.dart`. `RankedStatTile`'s `onSignage` branch is a real dark-signage surface and is left as it is. `RankedTierChip` (fixed `tierGold`/`tierSilver` fill with `navy` text) is also left; see Planned.
- **Planned:**
  - `RankedTierChip`'s gold and silver fill is a candidate for the redesign's rank pill. It is discovery's look on the desktop board, so it needs discovery's or the lead's call before changing.
  - `ProductCard`'s `_ActionIconButton` still carries a primary-tinted drop shadow, and `ProductCard` prints a hard-coded `'Price'`. Neither was in this brief.
- **Needs from the lead:** none (no new strings, no shared-file edits).
- **Needs from other teams:** none. Visual change only, no API change, in these `CloudCard` callers: accounts (`lib/ui/pages/User/user_profile.dart`, ×3), merchant (`lib/ui/store/products/product_view.dart`), commerce (`lib/ui/store/orders.dart` via `OrderCard`), and platform's own `ProductCard`/`StoreCard`. `SnackBarHelper` callers (merchant, commerce, accounts, feed, pos) and `CloudButton` callers (merchant, accounts, commerce, storefront) get new colours with no API change.
- **Needs from the CTO:** none
- **Files touched:** `lib/ui/Notification/commerce_ui.dart`, `lib/Widgets/card.dart`, `lib/Widgets/button.dart`, `lib/ui/Notification/global_event_overlay.dart`, `lib/helpers/error_handler.dart`, `lib/helpers/snackbar_helper.dart`, `lib/helpers/media_uploader.dart`, `docs/engineering/reports/platform.md`
- **Verified:** `bash tool/team_verify.sh --team platform` over the 7 Dart files: `ok every file is platform's` · `ok 7 Dart file(s) parse` · `ok invisible characters: 7/7 files add none` · `ok strings: 22 uses checked against 1921 AppLocalizations members, 0 missing` · `ok l10n: app_localizations.dart unchanged from HEAD` · `ok 430 total` · `PASS`. Every role used (`onTertiary`, `onInverseSurface`, `surfaceContainer*`) was read in both `lightScheme` and `darkScheme`. `design_tokens.dart` has no top-level names that could clash with `text_styles.dart`. **Not verified:** analyze (the brief forbids it, so type errors beyond parse are checked by reading only), and nothing was rendered.

## 2026-11-22 — Redesign screens pass: shells (side nav, owner mode)
- **Built:**
  - `lib/Widgets/tab.dart` (desktop, >=900; handed over for this task): the top bar is replaced by the prototype's start-side nav (`.ma-sidenav`). It holds the MyAgora wordmark and the CUSTOMER_NAV order Discover · Ranked · Feed · Search · Near me · Orders · Chat · Account. Account reads Business for owners and carries the unread badge. Orders and Chat push `/UserOrders` and `/ChatList`; the other six are kept `IndexedStack` pages with the visited set and `TickerMode` pausing. The nav collapses to icons with tooltips, and the viewer's choice is kept in SharedPreferences `agora_sidenav_collapsed`. It is forced to icons below a 1156 viewport (900 + 256), so expanding never squeezes a desktop page under its breakpoint. The content box gets a `MediaQuery` with its own width, so a page's `AgoraTokens.isWeb` answers for the space it has: at a 900–972 viewport that is the phone composition rather than an overflowing desktop one. A slim top strip keeps the search affordance (unchanged), EN/ع and the cart with its badge. `?tab=` still maps ranked/feed/near-me/search/you; HomePage `onOpenTab` still switches tabs. The side nav is on the right in Arabic by construction (Row).
  - Owner mode in both shells: new `lib/providers/owner_mode_provider.dart` (`ownerModeProvider`, `StateProvider<bool>`, default false, session-only). When it is on for a `completedStoreOwner`, the shell shows its Account page (`OwnerStorefrontPage`) as the owner's **Page** and draws the owner nav: What you offer → `/EditProduct`, Orders → `/OrderPage`, Posts & chat → `/OwnerPosts`, Insights → `/Dashboard` (pushed; `Dashboard` takes route `extra`, so it is not embedded). Desktop: a "My business" context line on the brand tint (`secondaryContainer`), with "Back to browsing" in the foot (plum). Outside owner mode an owner gets a "My business" entry in the foot, which is the desktop way in. Phone (`lib/Widgets/navigation_bar.dart`): the owner bottom bar of five, under a "My business · Back to browsing" strip that sits on the bar, not over the page, so page headers keep their top inset. Leaving owner mode returns to the tab that was open.
  - Phone bar: shared `_BarFrame` (surfaceContainerLow, outlineVariant rule), plus the prototype's 3px plum active mark on the selected item.
- **Fixed:** none
- **Planned:** none
- **Needs from the lead:**
  - OWNERS: `lib/providers/owner_mode_provider.dart` → platform (the gate's owners check passed, so a glob may already cover it; confirm).
  - Router: a `GoRoute` `/OwnerPosts` → merchant's `OwnerPostsPage` (`lib/ui/store/owner_posts_page.dart`). Until it exists, the owner nav's Posts & chat push fails.
  - Strings:
    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | navMyBusiness | get | My business | شغلي | tab.dart `_SideNav` foot, `_OwnerContextLine`; navigation_bar.dart `_OwnerContextStrip` |
    | navBackToShopping | get | Back to browsing | ارجع للتصفح | tab.dart `_SideNav` foot; navigation_bar.dart `_OwnerContextStrip` |
    | navOwnerPosts | get | Posts & chat | المنشورات والشات | tab.dart `_SideNav`; navigation_bar.dart `_OwnerBottomNav` |
    | navCollapse | get | Collapse menu | صغّر القايمة | tab.dart `_SideNav` foot |
    | navExpand | get | Expand menu | كبّر القايمة | tab.dart `_SideNav` foot |
  - Existing getters reused: `navDiscover`, `navRanked`, `navFeed`, `navNearMe`, `navYou`, `navBusiness`, `searchAction` (Search / بحث), `myOrders` (My orders / طلباتي), `chats` (Chats / المحادثات), `orders`, `ownerNavPage`, `ownerNavOffer`, `ownerNavInsights`.
- **Needs from other teams:**
  - accounts → `lib/ui/pages/User/you_page.dart` `_BusinessRow` (and `web/account_desktop_rail.dart`, `youSwitchToBusiness`): today they push `/Dashboard`. To enter owner mode on the phone they should call `ref.read(ownerModeProvider.notifier).state = true;` (import `package:myagoraz/providers/owner_mode_provider.dart`), with or without the push. The phone shell has no clean hook of its own.
  - merchant → `owner_storefront_page.dart` owner header: it may offer the same switch.
- **Needs from the CTO:** none
- **Files touched:** `lib/Widgets/tab.dart`, `lib/Widgets/navigation_bar.dart`, `lib/providers/owner_mode_provider.dart` (new), `docs/engineering/teams/platform.md`, `docs/engineering/reports/platform.md`
- **Verified:** `bash tool/team_verify.sh --team platform lib/Widgets/tab.dart lib/Widgets/navigation_bar.dart lib/providers/owner_mode_provider.dart`:
  - `FAIL lib/Widgets/tab.dart is not platform's` and `FAIL lib/Widgets/navigation_bar.dart is not platform's`: both handed over by the brief.
  - `ok 3 Dart file(s) parse` · `ok invisible characters: 3/3 files add none`
  - `FAIL missing string getter` for `navBackToShopping`, `navCollapse`, `navExpand`, `navMyBusiness`, `navOwnerPosts`: the five requested above.
  - `ok strings: 34 uses checked against 1994 AppLocalizations members, 5 missing` · `ok l10n: app_localizations.dart unchanged from HEAD` · `ok 435 total`
  - Constructor and named parameters were checked by reading: `SharedPreferences` (a dependency), `AppLogger.warning(String, [error])`, `BorderDirectional` as a `BoxBorder`, and `EdgeInsetsDirectional.symmetric`.
- **Not verified:** analyze, and nothing was rendered. Risks are side-nav overflow at a raised text scale (labels wrap to 2 lines, the list scrolls), and desktop pages that read the window width some way other than `MediaQuery`.
- **Not built:** the prototype's theme switch (no live feature to keep); the side-nav width animation (instant, because the content `MediaQuery` would rebuild every kept page on every frame); a mobile owner strip at the top (it sits above the bottom bar instead, see Built).

## 2026-11-30 — `OrderCard` (store's /OrderPage) redesigned to the shopper's 2f card
- **Built:** `OrderCard` in `lib/ui/Notification/commerce_ui.dart` now matches `OrderCard2f`. It is a flat box (`surfaceContainerLow`, a 1px `AgoraTokens.hairlineOn` border, r16, no shadow) with a header, a hairline `Divider`, then the body.
  - **Header:** an `l.order` eyebrow (`label11`, `onSurfaceVariant`) over `#ref` in `AgoraTokens.numerals(title15)` with `textDirection: ltr`. The line is omitted when the reference is blank. The status takes a 3:2 slot (`Expanded`/`Flexible` + `Align(centerEnd)`), so a long pill ellipsises.
  - **Body:** a new private `_OrderThumb` (56×56 r13, `CachedNetworkImage` with `memCacheWidth: coverDecodeWidth` and `remoteImageWebRender`, glyph fallback on `surfaceContainerHighest`) shows at every width. Beside it sit product (`title15`, 2 lines), store (`body125`, `onSurfaceVariant`, 1 line) and price (`title15`, `onSurface`). The address box below keeps `surfaceContainer` (r12, directional padding).
  - **Buttons:** tonal primary (`primaryContainer`/`onPrimaryContainer`, `arrow_forward_rounded`) and outlined secondary, 48 high, `AgoraTokens.r12`, min width `AgoraTokens.minTarget`, labels 1 line with ellipsis. The two sit side by side when the inner width is >= 420. Below that they stack, so a 360 phone does not cut "Mark as preparing" (~143 px per half). A secondary on its own spans the row.
  - **Text:** all through `AgoraTokens.localized`, so Arabic gets no letterSpacing. There are no `withOpacity` colours and no hard-coded colours.
  - The built-in pill moved into a private `_BuiltInStatusPill`.
  - New constructor:
    ```dart
    const OrderCard({Key? key, required String orderNumber, required String status, Widget? statusPill, required String productName, required String storeName, required String priceLabel, required String address, required String imageUrl, String? primaryActionLabel, VoidCallback? onPrimaryAction, required String secondaryActionLabel, required VoidCallback onSecondaryAction})
    ```
  - **Deviation from the brief:** the slot is named `statusPill`, not `status`. `status` is already the required `String` that orders.dart passes, and that call had to compile unchanged.
  - The primary button is drawn only when the label (trimmed) is non-empty **and** the callback is non-null.
- **Fixed:** `_statusPresentation`.
  - `pending` (and a blank status) now reads `l.pending`. `processing` keeps `l.processing`.
  - `refunded`/`returned` now read `l.ordersStatusRefunded`/`l.ordersStatusReturned`. They are matched both as raw tokens and as the already-worded labels orders.dart's `_resolveStatus` hands over (exact match, ignoring an empty getter).
  - They take the closed look (error edge). That is what `OrderStatusPill` draws for them, since `isCancelled` covers `_closedWithoutDelivery` = cancelled/canceled/refunded/returned, so nothing changes visually when commerce switches to its pill.
  - Before, the worded labels fell to `default` with the plum in-flight tint.
- **Planned:** none
- **Needs from the lead:** none (no new strings; reuses `order`, `pending`, `processing`, `ordersStatusRefunded`, `ordersStatusReturned`, `productNotAvailable`, `storeUnavailable`, `noDeliveryAddressAdded` and existing status getters).
- **Needs from other teams:** commerce, `lib/ui/store/orders.dart`. It is the only constructor call (`OrderCard(` at :205; grep confirmed no other caller):
  - (a) pass `statusPill: OrderStatusPill(order: ShopperOrder.fromRow(orderData))`;
  - (b) pass `primaryActionLabel`/`onPrimaryAction` as null when there is no next rung, and drop the `openDetails` fallback;
  - (c) the busy guard can now pass `onPrimaryAction: null` while a write is in flight, which disables the button;
  - (d) the comments at ~:21-26 (`_orderCardStatuses`), ~:70-72 and ~:213-216 describing `OrderCard`'s required primary and default branch are now stale.
- **Needs from the CTO:** none
- **Files touched:**
  - `lib/ui/Notification/commerce_ui.dart`
  - `docs/engineering/teams/platform.md` (new Known issue 19; the lead's "known issue 8" has no row in this map, whose #8 is the MediaUploader prefs leak, so it is recorded as #19; plus the decode fan-in row and the stamp)
  - `docs/engineering/reports/platform.md`
- **Verified:**
  - `bash tool/team_verify.sh --team platform lib/ui/Notification/commerce_ui.dart` gave:
    ```
    ok lane every file is platform's
    ok 1 Dart file(s) parse
    ok invisible characters: 1/1 files add none
    ok strings: 20 uses checked against 2142 AppLocalizations members, 0 missing
    ok l10n: keys en 2168 -> 2178, ar 2212 -> 2222; Arabic characters 43529 -> 43695 (+166); parity en-only 11 -> 11, ar-only 55 -> 55
    ok owners 444 total
    PASS
    ```
    The l10n delta is another batch's uncommitted work in `app_localizations.dart`. This task did not touch that file.
  - `dart analyze lib/ui/Notification/commerce_ui.dart lib/ui/store/orders.dart` gave `No issues found!`.
  - **Width arithmetic:** at 360 the card's inner width is ~296. The header splits ~172/114 after the 10 gap. The body text column is 296-56-14 = 226.
  - **Not verified:** visual rendering, Arabic overflow on a device, and how the thumb looks next to a photo-less order.

## 2026-12-03 — lead — the deep-link stub is gone
- **Removed:** `lib/core/deep_links/data/mobile_deep_link_repository_app_links.dart` (a stub whose `launchUrl` threw `UnimplementedError`) and `use_app_links.dart` (`useAppLinks = false`). `deepLinkRepositorySelector` now returns the web or mobile repository with no dead branch.
- **Why not wire `app_links`:** Android already hands opened `https://myagoraz.com/...` links to GoRouter through `flutter_deeplinking_enabled` in the manifest, and GoRouter has `/product`, `/p` and `/table`. A second listener would navigate twice. `MobileDeepLinkRepository`'s comments now say so. Verified App Links still need the release key's SHA-256 in `assetlinks.json` (STATUS §1 item 9).
- **Verified:** `team_verify.sh` PASS; `dart analyze` on `lib/core/deep_links` and `main.dart`: 0 errors, 0 warnings (one existing info). **Not verified:** no device.
