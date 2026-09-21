# Team `platform` — Platform & Release
> Agent `eng-platform` · report `docs/engineering/reports/platform.md` · files: `bash tool/check_team_ownership.sh platform` (90 files, 12,134 lines) + android/ ios/ web/ firebase.json pubspec.yaml
> Last verified against the code: 2026-09-15 at commit d86f3b86 (`streams_providers.dart` rows re-verified at caa4b4ac plus the uncommitted error-contract pass, `reports/platform.md` 2026-09-15 "providers stop turning failures into empty"), plus the uncommitted resize-on-upload batch (`media_uploader.dart`, new `image_resize*.dart`, `app_config.dart`, `streams_providers.dart`; see `reports/platform.md`) and the uncommitted Crashlytics batch (new `services/crash_reporting*.dart`, `app_logger.dart`, `error_handler.dart`, `app_config.dart`, `pubspec.yaml`, Android Gradle and ProGuard; refreshed: App startup 3 and 5a, the AppLogger row, Services, Legacy Firebase packages, Release Android and iOS, Rule 11, Known issue 12, Dead code). The upload sections (Rules 5 and 9, Contracts, Dead code, Known issues 7 and 9) were refreshed in that batch; the rest of the body is as of 2026-09-14 (b77120a8). Plus fix pass C (2026-09-17, HEAD `8fed738a`): Web config facts share tags, the `manifest.json` icons note, Known issues 1, 3, 4 and 5 (`index.html` pointers now by anchor, not line). Plus fix pass D (2026-09-17, HEAD `4b1fd2e5`): the `manifest.json` icons note, the `index.html` keywords fact, Known issue 1, and the `enrichDiscoveryProducts` doc comment. Plus the Play-readiness pass (2026-09-21, HEAD `0b967ff3`): Release/Android APK-and-bundle, `app/build.gradle.kts`, Manifest, Rule 8 and Known issue 16 were rewritten against the code; the rest of the body is older.

> **Ownership changes 2026-09-14** (lead's OWNERS review; the file count above predates them, run the checker for today's):
> - **Gained:**
>   - `lib/ui/Notification/commerce_ui.dart` and `lib/helpers/change_notifiiers.dart`, from commerce
>   - `lib/ui/pages/explore/category_theme.dart` and `lib/ui/pages/explore/web/ranked_desktop_kit.dart`, from discovery
>   - `lib/helpers/firestore_utils.dart`, from storefront
>   - `lib/ui/Notification/global_event_overlay.dart`, from messaging
>   - the unassigned tests `test/widget_test.dart` and `test/core/utils/product_category_display_test.dart`
>
>   Their descriptions are in the previous owners' maps. Fold them into this map the next time a task touches them.
> - **Lost:**
>   - `lib/Data/firestore_service.dart`, to accounts
>   - `lib/services/network_handling_service.dart`, `lib/services/user_interaction_service.dart` and `lib/helpers/mobile_network_helper.dart`, to feed
>   - `lib/core/constants/store_categories.dart` and `lib/core/utils/store_type_resolver.dart`, to merchant
> - **Deferred until the code is split:** `lib/helpers/streams_providers.dart`, whose domain providers belong to storefront, commerce, messaging, discovery and merchant.

> **Fix pass 2026-09-14** (details in `reports/platform.md`; the body below predates it, and line numbers may have shifted):
> - Fixed: Search's 5000 EGP cap (`kDiscoveryPriceFullRange`, `discoveryMaxPriceFor` in `streams_providers.dart`); `discoveryProductsStreamProvider` now surfaces errors; `messageList` reads names from `public_profiles` (fallback `users`), and messaging refreshes it with `ref.invalidate(messageList)` after marking read; web icons and the canonical/share URLs (`https://myagoraz.com/`); `MediaUploader` no longer writes cache keys on a timer or asks for storage permission, and its messages are localised.
> - Still open: releasing `_webMemoryCache` (smaller since photos are resized before caching); Resize on upload was built 2026-09-15 (Rule 5). The missing `og:image` files were fixed in fix pass C, 2026-09-17 (`web/og-image.png`, see Web config facts).

## Mission
Own the foundation every screen stands on: generic widgets (`lib/Widgets/` minus carve-outs), generic helpers (`lib/helpers/` minus carve-outs), deep links, categories, `AppConfig`, the app-wide providers and the event bus. Also own the legacy Firebase layer and the internal admin dashboard, which are mostly dead, and the release path: `web/`, `android/`, `ios/`, `firebase.json`, `pubspec.yaml`, and the web and APK build and deploy procedures. We never add or remove a package without CTO approval (README rule 4), and deletions of dead files are the lead's call.

## App startup (shared, held by the lead: `lib/main.dart`)
1. `:41-73` FCM background handler (top-level, `@pragma('vm:entry-point')`): `FirebaseService.initialize()`, then `LocalNotificationService` (messaging).
2. `:78` everything runs in one `runZonedGuarded` zone (web zone-mismatch guard). `:81` binding, `:82` `FirebaseMessaging.onBackgroundMessage`, `:85` `setPathUrlStrategy()`, `:88` status bar style.
3. `ErrorHandler.initialize()`: `FlutterError.onError` (debug: `presentError`; release: `AppLogger.errorLocal` plus `CrashReporting.recordFlutterError(fatal: true)`), and `PlatformDispatcher.onError` (`errorLocal` plus `CrashReporting.recordError(fatal: true)`, returns `true`). Both no-op on Crashlytics until `CrashReporting.init()`. The `runZonedGuarded` handler reaches them through `FlutterError.reportError`.
4. `:101-108` `SupabaseClientManager.initialize` is awaited, and failure is only logged.
5. `:111-119` in parallel, with `eagerError: false`: `FirebaseService.initialize()`, `MobileNetworkHelper().initialize()` (30 s google.com probe, native only), `NetworkHandlingService().initialize()`, `LocalNotificationService().initialize()`.
5a. **Pending the lead's `main.dart` edit (reports/platform.md, 2026-09-15 Crashlytics):** `await CrashReporting.init()` right after that `Future.wait` (Crashlytics needs `Firebase.initializeApp`), and `CrashReporting.attachRouter(ref.read(routerProvider))` as a microtask in `MyApp`'s post-frame callback. Until then the Crashlytics code is compiled but never enabled.
6. `:125` `runApp(KeyboardVisibilityProvider(ProviderScope(MyApp)))`. `:131-145` on web, `LocalNotificationService().initialize()` is called again 500 ms after the first frame (idempotence not checked).
7. `MyApp` post-frame, `:183-201`: realtime bridge (backend); dev-only top-ranks writer, skipped on web; microtasks for `cacheState.loadRouteSates`, notification center and bridges, `initializeRankingsProvider`, `deepLinkServiceProvider`.
8. `build`: `languageProvider` `:214`, `themeProvider` `:215`, font family per locale `:244`/`:350`, `routerProvider` `:459`, locales en/ar `:466`, `ResponsiveBreakpoints` 450/800/1920 `:477-485` (not the 900 breakpoint screens use), offline banner from feed's `video_providers.isOnlineProvider` `:488`, schema banner `:513-543`, `GlobalEventOverlay` `:545`.
9. Shells: `router.dart:655-664` picks `MyTab`/`NaviBar` by `AgoraTokens.isWeb(context)`. Both are `IndexedStack` + `TickerMode` (`navigation_bar.dart:92,105`, `tab.dart:125,135`).

Other shared files, read-only for us: `design_tokens.dart` (AgoraTokens), `app_localizations.dart`, `repository_providers.dart` (imported by our `streams_providers.dart:14`).

## Building blocks other teams use
Fan-in is resolved by path from every `import`/`export`/conditional directive in 453 Dart files. "ext" counts importers outside platform, and "live" drops importers unreachable from `main.dart`.

| file: API | does | ext / live | by team (ext) |
|---|---|---|---|
| `helpers/localization_helper.dart`: `WidgetRef.l()`, `.lf()`, `.isArabic`, `.localizedStyle()`, `.eyebrow()`; `LocalizationHelper` | locale-aware strings; Arabic type via `AgoraTokens.arabic` | 120 / 105 | storefront 25, merchant 20, commerce 15, accounts 13, messaging 12, pos 10, discovery 8, feed 8, ranking 7, shared 2 |
| `helpers/app_logger.dart`: `AppLogger.debug/info/warning/error/wtf`, `errorLocal` | `logger` wrapper, debug-only `debug`. `error` and `wtf` also send a non-fatal Crashlytics report on Android/iOS outside debug (scrubbed, one per distinct report, 25 per session); `errorLocal` logs without reporting, for the global handlers | 71 / 63 | feed 18, accounts 9, commerce 9, messaging 7, ranking 7, merchant 6, backend 5, storefront 5, pos 3, shared 2 |
| `helpers/streams_providers.dart`: 32 providers and aliases since 2026-09-15 (`getUserOrders`, `getStoreOrders`, `orderDetailProvider`, `productRow`, `getStore`, `getStorePostsFamily`, `resolvedProfileStoreProvider`, the five `discovery*Provider` filters, `selectedCategoryProvider`, `authStateStraem`...), plus `enrichDiscoveryProducts`, `DiscoveryProducts`, `kDiscoveryProductLimit`, `discoveryMaxPriceFor` used by discovery's `search_providers.dart` | legacy domain providers over repositories | 59 / 50 | storefront 20, commerce 10, messaging 7, discovery 6, merchant 6, accounts 5, feed 2, shared 2, ranking 1 |
| `helpers/media_url_resolver.dart`: `resolveMediaUrl(value, bucketCandidates:)`, bucket lists | storage path or URL to public URL | 25 / 22 | accounts 6, commerce 6, storefront 5, discovery 3, feed 2, messaging 1, pos 1, ranking 1 |
| `Widgets/text_styles.dart`: `appBarColor`, `primaryColor`, `bodyLarge`... , `getLocalizedStyle` | pre-redesign colours and type | 15 / 10 | storefront 6, merchant 4, commerce 2, accounts 1, discovery 1, shared 1 (main) |
| `providers/language_provider.dart`: `languageProvider`, `currentLanguageProvider` | app locale, persisted in SharedPreferences `selected_language` | 14 / 14 | accounts 5, merchant 5, shared 2, feed 1, pos 1 |
| `config/app_config.dart`: `AppConfig.showMonthlyRankMovement` (18 reads), `enableTopRanksWriter`, `enableRankingDebugLabels`, `appName` | flags | 12 / 11 | merchant 3, storefront 3, discovery 2, shared 2, feed 1, ranking 1 |
| `Widgets/adaptive_appbar.dart`: `AdaptiveAppBar`, `AdaptiveSliverAppBar` | app bar | 11 / 11 | pos 5, accounts 2, commerce 2, merchant 1, ranking 1 |
| `services/event_bus/app_event_bus.dart`: `EventBus.emit/on<T>()`, `eventBusProvider`, 13 event classes | in-process bus fed by the realtime bridge | 11 / 11 | ranking 4, merchant 2, messaging 2, backend 1, feed 1, shared 1 |
| `helpers/snackbar_helper.dart`: `SnackBarHelper.show/success/error/info/warning` | themed snackbar with haptics | 10 / 10 | merchant 4, commerce 3, accounts 1, feed 1, pos 1 |
| `helpers/error_mapper.dart`: `ErrorMapper.mapFirebaseException`, `isRecoverable`, `getSuggestedAction` | exception to English message (Postgrest, Supabase auth, Firebase) | 10 / 8 | storefront 4, discovery 3, accounts 2, merchant 1 |
| `Widgets/state_builders.dart`: `AsyncValueBuilder`, `AsyncValueSliverBuilder`, `DefaultErrorWidget`, `ErrorRetryWidget`, `EmptyState`, `LoadingShimmer`, `CardShimmer` | AsyncValue plumbing | 11 / 8 | storefront 5, discovery 3, accounts 1, commerce 1, merchant 1 |
| `Widgets/empty_states.dart`: `EmptyStates.emptyCart/noOrders*/noProducts/noSearchResults/noFeedPosts/feedLoadFailed/noStores/genericEmpty`, `EmptyState` | canned empty screens | 11 / 8 | storefront 8, accounts 1, feed 1, merchant 1 |
| `Widgets/card.dart`: `CloudCard` | tappable card | 11 / 7 | storefront 3, commerce 2, merchant 2, accounts 1, feed 1, messaging 1, pos 1 |
| `compat/firestore_adapter.dart`: `FirebaseFirestore` shim, `QuerySnapshot`, `Timestamp`, `toQuerySnapshotAdapter` | Firestore-shaped API over Supabase | 8 / 5 | accounts 3, ranking 2, commerce 1, feed 1, storefront 1 |
| `helpers/text_normalizer.dart`: `TextNormalizer.toTitleCase/normalizeFor*` | category text casing | 5 / 4 | merchant 2, commerce 1, discovery 1, feed 1 |
| `helpers/media_uploader.dart`: `MediaUploader` widget (`maxImageEdge`, default `kUploadMaxEdge` 1600); `MediaUploaderHelper.uploadToSupabaseStorage`, `deleteFromSupabaseStorage`, `clearCache` | pick, resize, cache, upload media | 4 / 4 | merchant 3 (`product.dart`, `edit_product_fileds.dart`, `add_business_from.dart`, which onboarding `store_setup_screen.dart` renders), feed 1 (`post_from.dart`) |
| `helpers/remote_image_decode.dart`: `coverDecodeWidth`, `remoteImageWebRender` | decode photos at box size | 4 / 4 | accounts 1 (you_page), commerce 1 (`AdaptiveRemoteImage`), discovery 1 (`StorefrontFrontage`, `StoreLogoMark`), feed 1 (enhanced_feed) |
| `core/utils/store_type_resolver.dart`: `resolveProductType`, `ProductType` | category to delivery/in-store | 5 / 4 | merchant 4, storefront 1 |
| `Data/firestore_service.dart`: `FirestoreService.changeUser`, `updateUserProfile`, `toggleStore` | Supabase-backed legacy facade | 4 / 3 | accounts 4 |
| `Widgets/shimmer_loading.dart`: `ThemedShimmer`, `Shimmer*` | skeletons | 5 / 3 | storefront 3, commerce 1, feed 1 |
| `Widgets/button.dart`: `CloudButton` | stateful button | 5 / 3 | merchant 2, accounts 1, commerce 1, storefront 1 |
| `core/deep_links/.../deep_link_service.dart`: `deepLinkServiceProvider`, `generateProductLink/StoreLink/TableLink` | inbound parse/route; outbound URLs | 3 / 3 | storefront 2, shared 1 |
| `services/network_handling_service.dart`: `NetworkHandlingService`, `isOnlineProvider`, `AdaptiveVideoQuality` | connectivity + video pause/resume | 4 / 3 | feed 3, shared 1 |
| Smaller: `providers/validator_provider.dart` (commerce 1, merchant 3), `providers/theme_provider.dart` (accounts 2, main), `services/user_interaction_service.dart` (feed 2, main), `helpers/error_handler.dart` (accounts 2, main), `Widgets/coming_soon.dart` (accounts 1, storefront 2), `core/constants/store_categories.dart` (merchant 2), `Widgets/spacing.dart` (commerce 1, feed 1), `helpers/mobile_network_helper.dart` (feed 1, main), `core/utils/product_category_display.dart` (storefront 3), `Widgets/text_filed.dart` (merchant 1), `Widgets/guidance_bar.dart` (accounts 1), `providers/cache_provider.dart` and `providers/deep_link.dart` (commerce `change_notifiiers.dart` only), `helpers/privacy_policy.dart` (router), `providers/system_provider.dart`, `scroll_behavior.dart`, `services/firebase_service.dart` (main only). |

## Map of the code
- **Widgets:**
  - Live: `adaptive_appbar`, `button`, `card`, `coming_soon` (also `Exption`, `PostOption`, `ClowdSliverAppBar`), `empty_states`, `guidance_bar`, `shimmer_loading`, `spacing` (`AppSpacing`, `AppRadius`, `AppIconSize`, `AppDuration`, `AppCurves`), `state_builders`, `text_filed` (`MyTextfiled`), `text_styles`.
  - Dead: `grid_delegate`, `modern_background`, `responsive_grid`, `size_box`.
- **Helpers, live:** `app_logger`, `error_handler`, `error_mapper`, `error_action_mapper` (used by `state_builders`), `localization_helper`, `media_uploader`, `image_resize` (conditional export of `image_resize_stub` / `image_resize_web` on `dart.library.js_interop`, plus pure `image_resize_rules`: `uploadResizeTarget`, `webResizableFormat`, `nativeCropFormat`, `uploadFileNameFor`, `kUploadMaxEdge`, `kUploadMaxEdgeLogo`, `kUploadJpegQuality`), `media_url_resolver`, `mobile_network_helper`, `privacy_policy` (`/Privacy`, HTML widget), `remote_image_decode`, `snackbar_helper`, `streams_providers`, `text_normalizer`.
- **Helpers, dead:** `async_error_handler`, `firestore_result`, `global_utils`, `network_status` (+ `_stub`, `_web`), `responsive` (`ResponsiveHelper`), `responive` (size constants), `web_image_uploader`. All but `async_error_handler` and `responive` were re-proven with zero importers on 2026-09-15 and their deletion is with the lead (the shell delete was refused).
- **Providers:**
  - Live: `language_provider`, `theme_provider` (SharedPreferences `theme_mode`), `system_provider` (`supabaseSchemaReadyProvider`), `cache_provider` (`CacheProvider` route/filter bag, SharedPreferences via cache_manager), `deep_link` (`ClowdLink` legacy share-link adapter), `validator_provider` (`ValidatorProvider` form state).
  - Dead: `error_state_provider`, `features_provider` (favourites, notifications, chat, tables, likes, leaderboard: all superseded), `navigation_state_provider`.
- **Services:** `event_bus/app_event_bus`, `firebase_service` (idempotent `Firebase.initializeApp`), `network_handling_service`, `user_interaction_service` (web autoplay gate, marked from `main.dart:224-229`), `logger_service` (dead duplicate `AppLogger`; zero importers, deletion requested).
- **Crash reporting** (`services/crash_reporting.dart`): conditional export of `crash_reporting_stub.dart` (web: every method a no-op) or `crash_reporting_native.dart` on `dart.library.io` (Firebase Crashlytics, and only on Android/iOS at run time). API: `init()`, `recordFlutterError`, `recordError`, `recordLoggedError`, `attachRouter(GoRouter)`, `isEnabled`. Collection follows `AppConfig.enableCrashlytics`, which is now `!kDebugMode`, not `kReleaseMode`: profile builds report too. Custom key `route` = GoRouter `currentConfiguration.fullPath` (the template, e.g. `/product/:id`). User identifier = the Supabase auth uuid, or empty. The pure `crash_reporting_rules.dart` holds `scrubForCrashReport` (masks emails, 10+ digit runs, JWTs, bearer tokens, `qr=`/`token=`-style parameters), `crashUserIdentifier`, `crashRouteKey`, `NonFatalBudget`. The native file must not import `app_logger.dart` (AppLogger calls it).
- **Deep links** (`lib/core/deep_links/`):
  - `domain/models/deep_link.dart`: product / profile / store / table / unsupported.
  - `application/deep_link_parser.dart`: `/product/:id`, `/p/:id`, `/profile/:id`, `/store/:id`, `/table/:id?storeId`, `/cloudehub/menu?storeId&tableId&qr`, legacy `?ProductId&docsId`. Auth callbacks are passed through.
  - `application/providers/deep_link_service.dart`: repository selector `:17-47`, handler `:84-116`, URL generators on `https://myagoraz.com` `:118-146`.
  - `application/providers/link_router_provider.dart`: `clowdGo`/`clowdReplace`. The table branch primes pos's `currentTableProvider`/`currentStoreProvider`.
  - `data/`: `web_deep_link_repository` conditional export to `_browser` (`dart:html` popstate) or `_stub`; `mobile_deep_link_repository` (inbound null/empty, outbound `url_launcher`); `mobile_deep_link_repository_app_links` (stub); `use_app_links.dart` `useAppLinks = false`.
- **Categories:** `core/constants/store_categories.dart` (`deliverableCategories`, `inStoreCategories`), `core/utils/store_type_resolver.dart`, `core/utils/product_category_display.dart`.
- **Config:** `config/app_config.dart`, `firebase_options.dart` (FlutterFire generated, web/android/ios/macos/windows), `scroll_behavior.dart` (mouse drag).
- **Legacy Firebase:** `Data/firestore_service.dart`, `compat/*` (4), `core/providers/firebase_providers.dart`, `helpers/firestore_result.dart`, `web_image_uploader.dart`.
- **Admin** (`lib/admin/`, 12 files, all unreachable): `pages/admin_dashboard_page.dart` (Overview/Orders/Users rail), `data/firestore_stats_repository.dart` (real Firestore), `providers/*` (Firebase auth + `admins` collection check), `widgets/*` (fl_chart, csv/pdf/printing export), `app_theme.dart`.
- **Sharing** (`lib/features/sharing/`, unreachable): `qr_code_service.dart` (qr_flutter + share_plus), `share_button.dart`, `qr_scanner_screen.dart` (all commented out; `mobile_scanner` is not in pubspec).
- **Other:** `ui/Notification/language_selector.dart` (`LanguageSelector`, `LanguageToggleButton`) is dead.

## Legacy Firebase
Packages (pubspec.lock): firebase_core 4.5.0 (web 3.5.0), firebase_auth 6.2.0, cloud_firestore 6.1.3, firebase_storage 13.1.0, firebase_messaging 16.1.2 (cloud_functions 6.0.7 removed 2026-09-15). `firebase_crashlytics: 5.0.8` was added to `pubspec.yaml` on 2026-09-15 (CTO feature 17), pinned exactly: it is the last release on `firebase_core ^4.5.0`, and 5.1.0+ need `^4.6.0`+. It is not in the lock until the lead's pub get.
- **firebase_crashlytics:** live on Android/iOS through `services/crash_reporting.dart` only. Never import it anywhere else, or the web build pulls it in.
- **firebase_core:** live. `FirebaseService.initialize()` at `main.dart:113` and in the FCM background handler.
- **firebase_messaging:** live, and the only real Firebase product in use. Imported by `main.dart:3,82` and messaging's `providers/notification_provider.dart:1419-1438`. `helpers/notification_permissions.dart` is unreachable.
- **cloud_firestore:** 6 live importers, but every live use is a type, never a query: `DocumentSnapshot` (feed `video_prefetch_service.dart`, storefront `firestore_utils.dart`), `Timestamp` (pos `systems/models.dart`, ranking `Models/review.dart`), `FirebaseException` (ours `error_mapper.dart:1,883`; storefront `product_row.dart`). Every file that calls `FirebaseFirestore.instance` is unreachable (admin, `firebase_providers.dart`, `user_data_provider.dart`, `top_ranks_writer.dart`, `discover_top_ranks_provider.dart`, `top_stores_repository.dart`).
- **firebase_auth:** live only as types and a dead fallback. `error_mapper.dart:2,887` checks the type, and pos reads `FirebaseAuth.instance.currentUser` after Supabase at `systems/In_store_cart.dart:103,107` and `systems/optimize_widgets.dart:231-233`. Nothing signs into Firebase, so that fallback is always null.
- **firebase_storage:** live in feed's `cdn_integration_service.dart:19`, `video_cache_service.dart:77` and `video_prefetch_service.dart:89` (`refFromURL`). In our lane only the dead `helpers/web_image_uploader.dart` still imports it: `MediaUploaderHelper.uploadToFirebaseStorage` (no caller) was removed on 2026-09-15. Every real upload goes to Supabase (`uploadToSupabaseStorage`).
- **cloud_functions:** removed from `pubspec.yaml` on 2026-09-15 (no importer). `firebase.json`'s `functions` block and `index.html`'s `firebase-functions-compat.js` are unrelated to the Dart package.
- **The `compat/` shims are not the packages.** `firestore_adapter.dart` is live and runs `Supabase.from(table).select()` (`:92-117`) or `.insert()` (`:123-131`), mapping `User`/`ChangeUser` to `users` and `Stores` to `stores`. The auth, core and storage adapters are dead.
- **`Data/firestore_service.dart`** is not Firebase at all: it is a Supabase facade for role change and profile update (metadata merge `:174-199`). Its review, cart and favourite methods are no-op stubs (`:67-77`, `:109-141`).
- **Web page:** `web/index.html` (the `<!-- Firebase SDK -->` block near the end of `<body>`) hand-loads six Firebase JS SDK 9.23.0 compat scripts and calls `firebase.initializeApp` itself. See Known issues 3.

## Release
**Toolchain.** Flutter 3.44.6 stable, Dart 3.12.2 (`C:\src\flutter\bin\cache\flutter.version.json`). The repo pins neither: `pubspec.yaml:21` allows `sdk >=3.0.0 <4.0.0`, and `.metadata` records only the create revision. App version `1.0.0+1` (`pubspec.yaml:18`). `analysis_options.yaml:13-27` silences unused_*, deprecated_member_use and use_build_context_synchronously.

**Web build and deploy** (runbook detail in CLAUDE.md, Environment gotchas):
1. Close idle agent sessions; dart2js dies silently under memory pressure.
2. `flutter build web --release`, detached with `Start-Process` (10-22 min). Watch `build/web/main.dart.js` mtime and dart CPU for a stall.
3. `firebase deploy --only hosting --project myagoraz`. `.firebaserc` has default `myagoraz`. `--only hosting` is required: `firebase.json:27-29` declares `functions` with source `functions`, and no `functions/` directory exists.
4. Verify: the live `main.dart.js` byte count and SHA-256 must match local. Re-check after a few seconds, because the CDN briefly serves the old release.
   - 2026-09-14 probe: `https://myagoraz.web.app/main.dart.js` and `https://myagoraz.com/main.dart.js` both answer 6,651,364 bytes, matching local `build/web/main.dart.js`, with `Cache-Control: no-cache`.

**Web config facts.**
- `firebase.json`:
  - `:3` public `build/web`
  - `:6` ignores `**/.*`, so a `.well-known/` folder would not deploy
  - `:9-14` rewrites `**` to `/index.html`, so a missing asset answers 200 text/html
  - `:15-25` `no-cache` on every path
- `web/index.html`:
  - `:12` `<html lang="ar" dir="ltr">` must stay ltr (CLAUDE.md)
  - Share tags: `og:image` and `twitter:image` both point at `https://myagoraz.com/og-image.png` (absolute; crawlers do not resolve relative URLs), which is `web/og-image.png`, 1200x630, the Agora mark from `icons/web-app-manifest-512x512.png` on its own navy. Keep share images at the `web/` root, not `web/assets/`: `build/web/assets/` is Flutter's asset bundle. Crawlers do not run JS, so these static tags are the share card; `SeoNavigatorObserver` (lead's `router.dart`) rewrites title, description, `og:title`, `og:url` and canonical on navigation but never `og:image`, and storefront's product `detail_page.dart` sets `og:image` to the product photo. Title and description copy follow `MARKETING_BRIEF.md` §8 (no best-price, trusted-store, personalised-feed, exclusive-offer, ranking or tracking claims). The generator script is gitignored (`build/maintenance/node/make_share_card.js`; its text is in `reports/platform.md`, 2026-09-17).
  - `meta keywords`: Agora and local Egyptian brands, local stores, Egypt, marketplace, in English and Arabic only (fix pass D). No price comparison, deals, city or old-name terms (`MARKETING_BRIEF.md` §8).
  - `<!-- Google Maps API -->` script: Maps JS with the web key, loaded synchronously
  - `firebaseConfig.apiKey`: the same key
  - last `<script>`: `flutter_bootstrap.js`
- Renderer: nothing in the repo pins one. The last build's `build/web/flutter_bootstrap.js` records `"renderer":"canvaskit"` and `"compileTarget":"dart2js"`.
- `web/manifest.json`: standalone, portrait, colours `#66b6d2`. Icons `icons/Icon-192.png`, `Icon-512.png` (full-bleed mark) and `Icon-maskable-192.png`, `Icon-maskable-512.png` (the mark at 80% of the canvas on its own navy `rgb(1,21,33)`, so its ring sits inside the 80% safe zone), all opaque, regenerated 2026-09-17 from `icons/web-app-manifest-512x512.png` by the gitignored `build/maintenance/node/make_pwa_icons.js` (text in `reports/platform.md`, fix pass D). `index.html` uses `Icon-192.png` as the apple-touch icon, `favicon.ico` (16/32/48, Agora mark) and `icons/favicon-96x96.png`. `web/favicon.svg` (3.8 MB) and `icons/web-app-manifest-192x192.png` are referenced by nothing.

**Android APK and app bundle.** `flutter build apk --release` (sideload) or `flutter build appbundle --release` (Play; output `build/app/outputs/bundle/release/app-release.aab`), detached. Never build either while a web build is running (memory). A minified release build **needs network**: the Crashlytics plugin uploads the R8 mapping file. `android/key.properties` (gitignored, absent) takes `storeFile`, `storePassword`, `keyAlias`, `keyPassword`; without it release is debug-signed.
- **Plugins** (`android/settings.gradle.kts`): AGP 8.9.1, google-services 4.4.2 (was 4.4.0; Crashlytics plugin v3 needs 4.4.1+), `com.google.firebase.crashlytics` 3.0.8 (needs Gradle 8+, AGP 8.1+, a JDK 17+ Gradle JVM), Kotlin 2.1.10. `app/build.gradle.kts` applies google-services and then crashlytics. For minified release builds the Crashlytics plugin uploads the R8 mapping file during the build, so that build needs network. `proguard-rules.pro` keeps `SourceFile,LineNumberTable` and `Exception` subclasses for readable traces.
- **Gradle:** 8.11.1 (`gradle/wrapper/gradle-wrapper.properties:3`). `gradle.properties:1` sets `-Xmx4G`; also jetifier on, R8 on, `android.newDsl=false`, `android.builtInKotlin=false` (uncommitted).
- **JDK:** Microsoft OpenJDK 21, set in `%APPDATA%\.flutter_settings` (`jdk-dir`, verified). Android Studio's bundled Java 25 cannot run Gradle 8.11.1 (CLAUDE.md).
- **`app/build.gradle.kts`:**
  - namespace and applicationId `com.believers.myagoraz`. **Permanent once uploaded to Play** — Play binds a package name to a listing for ever. It still carries the old company name; the CTO must confirm it before the first upload (2026-09-21 report).
  - Java 11 target with desugaring, `coreLibraryDesugaring` `desugar_jdk_libs:2.1.4`
  - `compileSdk = 36`, `minSdk = 24`, `targetSdk = 36` are **pinned literals since 2026-09-21** (Rule 8). Only `versionCode`/`versionName` still come from `flutter.*`, i.e. from `pubspec.yaml` `version: 1.0.0+1`.
  - `MAPS_API_KEY` from `local.properties` or the environment. `local.properties` has none, so Android map tiles will not draw: the Maps SDK still creates the platform view and reports success, so `near_me_page.dart`'s `_mapTimedOut` guard never fires and the band renders grey tiles with pins. The app does not crash; the list below the map is unaffected.
- **Signing:** `android/key.properties` does not exist. The uncommitted `:61-83` signs release with the debug key when it is absent: sideloadable, not uploadable to Play.
- **Shrinking and ABIs:** R8 minify and resource shrink on (`:85-91`, `proguard-rules.pro` keeps Firebase). `packaging.jniLibs` (`:97-106`) keeps arm64-v8a and excludes armeabi-v7a, x86 and x86_64, so no 32-bit phones and no x86_64 emulator.
- **Manifest** (`AndroidManifest.xml`), line numbers shifted by the 2026-09-21 pass:
  - **Six declared permissions**, down from nine: `INTERNET`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `WAKE_LOCK`, `VIBRATE`, `POST_NOTIFICATIONS`. `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE` and `RECEIVE_BOOT_COMPLETED` were removed for Play (2026-09-21); a block comment in the file records the evidence for each. **Do not re-add them.**
  - **Permissions that arrive by merge, not from this file:** `WAKE_LOCK`, `POST_NOTIFICATIONS`, `ACCESS_NETWORK_STATE` (firebase_messaging, connectivity_plus), `VIBRATE`, `POST_NOTIFICATIONS` (flutter_local_notifications), `ACCESS_FINE/COARSE_LOCATION` (location 8.0.1), and `WRITE_EXTERNAL_STORAGE` from **video_compress 3.1.4**, from which AGP implies `READ_EXTERNAL_STORAGE`. The last two are unused (video_compress writes app-scoped) and are the only remaining permission tidy-up; the `tools:node="replace"` + `maxSdkVersion="28"` recipe is in the 2026-09-21 report, unapplied because it needs a real build to prove.
  - **`location` 8.0.1's `FlutterLocationService`** (`foregroundServiceType="location"`) merges into the app. `LocationPlugin.java:52` binds it with `BIND_AUTO_CREATE`, so it must stay: `tools:node="remove"` on it would break "Use my location". It is never foregrounded, because `enableBackgroundMode()` has no caller in `lib/`.
  - `android:label="Agora"` (was `myagoraz`, 2026-09-21). Matches `AppConfig.appName`, `web/manifest.json` `short_name` and iOS `CFBundleDisplayName`/`CFBundleName`.
  - **Pointers below are by anchor, not line** (the 2026-09-21 comment block moved everything down by ~30):
    - `<meta-data android:name="flutter_deeplinking_enabled" ...>`
    - the `<!-- App Links: https://myagoraz.com -->` intent filter, with `autoVerify`
    - the `<!-- Fallback for Firebase / page.link short links (no auto-verify) -->` intent filter, `myagoraz.page.link`
    - the `<!-- Custom scheme (used by legacy callers) -->` intent filter, and the `<!-- App-owned OAuth callback for Supabase Google sign-in -->` one, `com.believers.myagoraz` with host `auth-callback`
  - uCrop activity; FCM service and channel `high_importance_channel`

**iOS.** Never built from this checkout: there is no `ios/Podfile`. Bundle id `com.believers.myagoraz` (`project.pbxproj:300`). `IPHONEOS_DEPLOYMENT_TARGET = 11.0` (`project.pbxproj:277,355,404`) and `Flutter/AppFrameworkInfo.plist` MinimumOSVersion 11.0. `Runner.entitlements:7` `applinks:myagoraz.com`; URL scheme at `Info.plist:57-59`; `GoogleService-Info.plist` present. **Crashlytics on iOS, not yet done:** a Podfile with `platform :ios, '15.0'` (Firebase iOS SDK 12.x needs iOS 15, so the 11.0 target is already too low for `firebase_core` 4.5.0), `DEBUG_INFORMATION_FORMAT = dwarf-with-dsym` for Release, and the Runner run-script phase `"${PODS_ROOT}/FirebaseCrashlytics/run"` with input files `${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Resources/DWARF/${TARGET_NAME}` and `$(TARGET_BUILD_DIR)/$(INFOPLIST_PATH)` (`flutterfire configure` adds it).

## Contracts
### We depend on
- **shared:** `design_tokens.dart` (`localization_helper.dart:4`), `app_localizations.dart` (widgets, error handler, uploader), `router.dart` (`clowdGo`/`clowdReplace`/`productLocation`/`profileLocation` in `link_router_provider.dart:5`), `repository_providers.dart` (`streams_providers.dart:14`).
- **backend:** `SupabaseClientManager` (uploader, `firestore_service`, `global_utils`, `system_provider`, `firestore_adapter`), `SupabaseStorageService.uploadProfileImage` (`firestore_service.dart:162`), `auth_redirect_config.dart` from accounts (`deep_link_parser.dart:1`).
- **Upward dependencies of a "generic" file.** `streams_providers.dart` imports commerce `providers/cart_checkout_provider.dart` and `helpers/change_notifiiers.dart`, accounts `providers/auth_provider.dart` (`:16`), and storefront/feed models (`:9-11`). `link_router_provider.dart:6` imports pos `systems/providers.dart`. `Data/firestore_service.dart:3-13` imports accounts and feed repositories.
- **Packages:** logger, shared_preferences, cache_manager, connectivity_plus, http, file_picker, image_cropper, video_compress, permission_handler, path_provider, cached_network_image_platform_interface, url_launcher, flutter_widget_from_html_core, shimmer, go_router, flutter_riverpod.
- **CTO:** keys (Maps on Android, Geocoding on web), release keystore, Firebase project `myagoraz`, domain DNS.

### Others depend on us (changing these needs a note in the report)
- Every signature in the fan-in table, above all `WidgetRef.l/localizedStyle`, `AppLogger`, `resolveMediaUrl`, and the provider names in `streams_providers.dart`.
- **Failure contract of `streams_providers.dart`** (2026-09-15; every team reading it builds on this). A failed fetch is an `AsyncError`, and "not found", signed out or no store stays empty or null, because the repositories answer an empty or non-UUID id, and a missing row, without throwing.
  - **Rethrow:** `getProductDetailById`, `getProductsFamily`, `resolvedProfileStoreProvider`, `getStorePostsFamily`, `productRow`, `getStoreOrders` (also passes on `resolvedProfileStoreProvider`'s error), `orderDetailProvider`, `allProductsStreamProvider`. `getStores`, `getUserOrders`, `getCart`, `getFavorites`, `getFavoriteStores`, `messageList` never caught.
  - **Still swallow, pending a watcher diff** (reports/platform.md): `getStore` (lead's `router.dart` gates, merchant's `product.dart` `.value`, `profile_radio.dart`), `getStoreProductCategories` (merchant's `edit_product_fileds.dart`, `product_type.dart`), `getUserPost` (merchant's `profile/profile_feed.dart`). When they land, replace the catch with log plus `rethrow`.
  - **Kept on purpose:** `selectedStoreStream` answers a failure with null, which means "unknown" (commerce's `productStoreRefusesOrders`; its other readers use `.valueOrNull`). `_publicProfileById` falls back to `users` when the `public_profiles` view is missing (unmigrated database).
  - **Riverpod 2.6.1 trap:** `AsyncValue.value` rethrows on an `AsyncError` with no previous value (`riverpod-2.6.1/lib/src/common.dart:493`); `.valueOrNull` does not. Before making a provider rethrow, grep its readers for `.value`.
- **Wire values in `messageList` rows:** `'Store unavailable'`, `'Customer'` and `'Started a conversation'` are matched exactly by messaging's `chat_sections.dart` (`_conversationNamePlaceholders`), which draws localised text. Do not translate them in the provider.
- `EmptyStates.noProducts`: the second line (`readyToStartSelling`, seller copy) renders only when `showAddProductButton` is true.
- `AppConfig.showMonthlyRankMovement` must stay `false` (founder decision M-15; 18 reads across discovery, storefront, merchant, ranking).
- **Event classes and their positional fields** (`app_event_bus.dart:14-124`): emitted by backend's realtime bridge, consumed by ranking, merchant, feed, messaging and `streams_providers`.
- **Storage object layout** written through `MediaUploaderHelper` (backend asked for this):
  - `store-images`: `stores/<storeId>/store_image.<ext>`, `upsert: true` (`add_business_from.dart:452-455,632-637`)
  - `post-media`: `<storeId>/<postId>/<epochms>_<name>` (`post_from.dart:368-374`)
  - `product-images`: no prefix. `objectPath` is never passed, so the key is `<epochms>_<name>` at the bucket root (`edit_product_fileds.dart:1420-1423`, `product.dart:757-760`)
  - `profile-images`: `<userId>/<file>`, via backend's `storage_service.dart:33`
  - Keys go through `_sanitizeFileName`. Public URLs come from `getPublicUrl`.
  - Storage sets the object's content type from the key's extension (storage_client 2.4.1 `fetch.dart`, `lookupMimeType(path)`), so the extension must match the bytes.
- `MediaUploader` callback contract: `onMediaSelected(localPath, fileName, isVideo)`; on web `localPath` is a `mem_media_*` key into `_webMemoryCache`; `onCleared`. **`fileName` follows the bytes since 2026-09-15:** an opaque PNG resized on web arrives as `.jpg`, and on Android/iOS every non-PNG crop arrives as `.jpg`. Hosts must build object keys from this name, not the picked file's (all four do today).
- **Deep link URL shapes** (parser and generators). QR codes printed for tables encode `/cloudehub/menu?...` or `/table/:id?storeId`, and changing either breaks printed codes.
- Hosting behaviour: the `no-cache` header and SPA rewrite (`firebase.json`), and `dir="ltr"` (`index.html:12`).
- The `LanguageProvider` SharedPreferences key `selected_language` and `theme_mode`.

## Rules and traps
1. **Always `firebase deploy --only hosting`.** A bare deploy trips over the missing `functions/` (`firebase.json:27-29`).
2. **A missing web asset is a silent 200.** The SPA rewrite (`firebase.json:9-14`) serves `index.html` for any bad path. Probe asset URLs for `content-type`, not status.
3. **`web/index.html:12` stays `dir="ltr"`,** in Arabic too. RTL double-shifts platform views (CLAUDE.md).
4. **Remote photos:** `memCacheWidth` alone does nothing on web. Pair `coverDecodeWidth` with `imageRenderMethodForWeb: remoteImageWebRender` (`remote_image_decode.dart:35-36,53-63`). Feed's `media_display_widget.dart:125` still sets only `memCacheWidth: 800`.
5. **`MediaUploader` resizes photos before caching them (2026-09-15), with no package.** Longest edge capped at `maxImageEdge` (1600), never upscaled, videos untouched.
   - **Web** (`_processWebImage` → `_resizeForWebUpload` → `image_resize_web.dart`): `createImageBitmap(blob, {imageOrientation: 'from-image'})`, falling back to a decoded `<img>`; canvas `drawImage` with `imageSmoothingQuality: 'high'`; `toBlob`. JPEG and PNG only (GIF, WebP, HEIC untouched). JPEG stays JPEG at 0.82; PNG stays PNG if any pixel is transparent, else becomes JPEG named `.jpg`. Written in `dart:js_interop_unsafe`, like `address_geocoder_web.dart`, because the language version (3.0) predates the extension types `package:web` needs.
   - **Android/iOS** (`_cropImage`): the existing `image_cropper` call gets `maxWidth`/`maxHeight` (uCrop `withMaxResultSize`), quality 82, and PNG output for PNG sources (it used to write JPEG under a `.png` name).
   - **Failure is safe:** a throw or a 20 s stall is logged (`AppLogger.warning`) and the original bytes are cached. On native the resize is part of the crop call, so a crop failure is still the old "couldn't prepare this image".
   - The 20 MB web pick limit is checked on the original, before resizing.
   - Sizing math is the pure `image_resize_rules.dart`; copy it out and `dart run` it to check (31 assertions in `reports/platform.md`, 2026-09-15).
   - Existing objects are not resized by the app. The one-off `tool/resize_existing_photos.mjs` (2026-09-17, not yet run) shrinks them in place: same path, upsert, JPEG stays JPEG and PNG stays PNG (unlike the app, which renames an opaque PNG to `.jpg`).
6. **Class-name clashes; resolve by path:**
   - `EmptyState` at `empty_states.dart:698` and `state_builders.dart:281`. Four live files import both (`user_profile.dart`, `product_row.dart`, `profile_feed.dart`, `profile_page.dart`), so writing `EmptyState(` there is an ambiguous-import error. Use `EmptyStates.*` or `hide`.
   - `AppLogger` at `helpers/app_logger.dart:4` (`info/warning/...`) and dead `services/logger_service.dart:3` (`d/i/w/e`).
   - `isOnlineProvider` at `network_handling_service.dart:422` and feed's `video_optimization_providers.dart:108`; `main.dart:488` uses the latter.
   - `SupabaseUserCompat` at `streams_providers.dart:42` and `compat/firebase_auth_adapter.dart:19`.
   - `orderDetailProvider` in `streams_providers.dart` (a one-row list, read by commerce's `order_detail.dart` and `order_fulfilment.dart`) and in `providers/order_cart_provider.dart` (imported by `delivery_cart.dart`, `product_grid.dart`, `checkout.dart`, `checkout_data.dart`). Check the import before changing either.
   - Basenames: `helpers/responsive.dart` (0 importers) and `helpers/responive.dart` (1, unreachable). A grep for "responsive" hits `responsive_framework`, not these.
7. **`compat/firestore_adapter.dart` shadows real Firebase names** (`FirebaseFirestore`, `FirebaseException`, `Timestamp`, `QuerySnapshot`). A file importing it and `cloud_firestore` gets ambiguous names. `orderBy` and `limit` are silently ignored (`:86-90`), so every call is an unbounded select.
8. **Android SDK levels no longer float** (2026-09-21, Play readiness). `compileSdk = 36`, `minSdk = 24`, `targetSdk = 36` are now literals in `build.gradle.kts`, not `flutter.compileSdkVersion` / `flutter.minSdkVersion` / `flutter.targetSdkVersion`. They are the same numbers Flutter 3.44.6 supplies, so no build changed; the point is that a `flutter upgrade` can no longer move the compile and target level of a signed, uploaded artifact with no diff in this repo. **After a Flutter upgrade, revisit them deliberately.** `versionCode`/`versionName` still come from `flutter.*`, i.e. from `pubspec.yaml`.
9. **Uploads only go to Supabase.** `uploadToFirebaseStorage` was removed (2026-09-15); do not bring it back: nothing is signed into Firebase, and the bucket is not the app's.
10. **`dart:html`** in `web_deep_link_repository_browser.dart:2` (live) and `network_status_web.dart` (dead) blocks a future `--wasm` build.
11. **Crash reporting is Android/iOS only, and only after `CrashReporting.init()`.** `PlatformDispatcher.onError` still returns `true` (the app keeps running), but uncaught errors are now sent to Crashlytics as fatal and `AppLogger.error`/`wtf` as non-fatal. The web has none. Rules: import only `services/crash_reporting.dart`; send no personal data (text goes through `scrubForCrashReport`, the user identifier is the Supabase uuid only, the route key is the template); a global handler logs with `AppLogger.errorLocal`, or the error is reported twice.
12. **Locale and theme start at defaults** (`language_provider.dart:10` 'en', `theme_provider.dart:8` system) and switch after SharedPreferences loads. An Arabic user's first frame can be English.
13. **Ranking writes are server-only.** `enableTopRanksWriter` was removed from `app_config.dart` on 2026-09-15 (its writer files were deleted by ranking), and the file's comments now point at the pg_cron jobs `refresh_top_ranks` and `capture_monthly_ranking_snapshot`.
14. **Deep links on native do not go through our service.** `MobileDeepLinkRepository` returns null and an empty stream (`mobile_deep_link_repository.dart:19-30`, `useAppLinks = false` at `use_app_links.dart:7`). Inbound Android links reach GoRouter through the `flutter_deeplinking_enabled` meta-data in `AndroidManifest.xml`. `app_links` 6.4.1 is in `pubspec.lock` only transitively.

## Dead code
**Zero importers, by path (21):**
- `Widgets/`: `modern_background.dart`, `responsive_grid.dart`, `size_box.dart`
- `admin/`: `app_theme.dart`, `pages/admin_dashboard_page.dart`, `providers/auth_admin_provider.dart`, `widgets/line_chart_widget.dart`
- `compat/`: `firebase_auth_adapter.dart`, `firebase_core_adapter.dart`, `firebase_storage_adapter.dart`
- `features/sharing/`: `presentation/screens/qr_scanner_screen.dart`, `presentation/widgets/share_button.dart`
- `helpers/`: `firestore_result.dart`, `global_utils.dart`, `network_status.dart`, `responsive.dart`, `web_image_uploader.dart`
- `providers/`: `error_state_provider.dart`, `features_provider.dart`, `navigation_state_provider.dart`
- `ui/Notification/language_selector.dart`

**Imported, but no path from `main.dart` (16):**
- `Widgets/grid_delegate.dart` (only `StoerViews/stores.dart`)
- the other 8 `admin/` files (`data/firestore_stats_repository`, `providers/date_filter`, `order_stats`, `user_stats`, `widgets/bar_chart`, `export_buttons`, `kpi_card`, `time_filter_bar`), imported only by each other. No route in `router.dart` opens `AdminDashboardPage`, so all 12 admin files are unreachable, and `fl_chart`, `csv`, `pdf` and `printing` have no other importer. That matches CLAUDE.md's "fl_chart is now imported by no reachable screen".
- `core/providers/firebase_providers.dart` (storefront `product_repository_provider.dart`, unreachable)
- `features/sharing/application/qr_code_service.dart` (`share_button`)
- `helpers/async_error_handler.dart` and `services/logger_service.dart`: **zero importers since 2026-09-15** (their importers were deleted); deletion requested from the lead, whose shell may run it
- `helpers/network_status_stub.dart`, `network_status_web.dart`
- `helpers/responive.dart` (`profile/info_cloumn.dart`, unreachable)

**Dead members in live files:**
- `media_uploader.dart`: the widget fields `storageFolder` and `updateUpload` are never read (`storageFolder` is `required`, so removing it needs merchant and feed call-site edits). `uploadToFirebaseStorage`, `_pickAndCacheVideo`, `_aggressiveCleanup` and `_extractTimestampFromKey` were removed on 2026-09-15.
- `AppConfig`: 18 of 24 members have no reader (`baseUrl` points at non-existent `api.myagoraz.com`). `enableTopRanksWriter` was removed on 2026-09-15.
- `streams_providers.dart`: `getPosts` was removed on 2026-09-15. On the same day 23 unread providers were deleted, with `MapBounds` and `NearbyStoreQuery`: `storeProvider`, `getUserInfo`, `getchangeUser`, `getProductSuggtion`, `getStoreView`, `storeMap`, `storeSearchProvider`, `storeMapFiltered`, `nearbyStoresMapProvider`, `storeMapFilteredLegacy`, `productRowView`, `storeOrdersForStoreProvider`, `getCategroise`, `getProductDetail`, `getUserPostView`, `getMessages`, `reviewstream`, `getCheckOut`, `getLikes`, `offersForMyStoreProvider`, `offersByProductProvider`, `discoveryProductsStreamProvider`, `getRandomProduct`. `getProductDetail`'s last references (storefront `StoerViews/stores.dart` `_handleStoreTap`, merchant `profile/product_row.dart` `_ProductTypeGrid`) must go in the same commit. `getUserPost` is watched only by the `/Profile` legacy files (`profile_feed.dart`, dead `post.dart`); when those are deleted it becomes unwatched too.
- `cache_provider.dart:46-47`: `lat`/`lng` getters assign and return a hard-coded Cairo point, and no reader was found.

**Pubspec entries.** The 19 with no `package:` importer in `lib/`, `test/`, `web/`, `android/` or `ios/` were removed on 2026-09-15 (see `reports/platform.md`): cloud_functions, sign_in_button, flutter_image_compress, provider, bottom_navy_bar, font_awesome_flutter, board_datetime_picker, internet_connection_checker_plus, google_maps_flutter_web (still resolved transitively as `google_maps_flutter`'s `default_package`), geoflutterfire_plus, geolocator, flutter_native_splash, responsive_builder, sn_progress_dialog, simple_progress_indicators, maps_toolkit, cupertino_icons, card_swiper, sizer. Still in pubspec with only dead importers:
- `fl_chart`, `csv`, `pdf`, `printing`, `rxdart`: imported only by the 12 unreachable `lib/admin/` files. Delete `lib/admin/`, then remove all five.
- `google_sign_in`: imported only by accounts' dead `helpers/web_google_signin.dart`.
- `chewie` (`pubspec.yaml`, `chewie: ^1.7.5`): no importer in `lib/`, `test/`, `web/`, `android/`, `ios/`, including conditional imports (2026-09-15). Removal proposed to the lead; `provider` may then leave the lock too (nothing imports it).

## Known issues
| # | issue | where | kind | status |
|---|---|---|---|---|
| 1 | Web icons return `index.html`. `icons/icon-192.png`, `icon-512.png`, `icon-*-maskable.png`, `favicon-32x32/16x16.png` and `icon-152/167/180.png` are requested, but the files are `Icon-192.png`, `Icon-maskable-192.png`, `favicon-96x96.png`. Live probe: `icons/icon-192.png` answers 200 text/html (7,501 B), `icons/Icon-192.png` answers 200 image/png. No PWA install icon, no apple-touch icon, no PNG favicons. | `web/index.html` apple-touch-icon and favicon links, `web/manifest.json` `icons` | bug | **fixed in repo, not deployed**: every href now names an existing file (checked 2026-09-17), and the four manifest icons show the Agora mark instead of Flutter's logo (fix pass D). Re-probe `content-type` live after the next deploy |
| 2 | App Links and Universal Links cannot verify: live `myagoraz.com/.well-known/assetlinks.json` is `[]` and the AASA has empty `details`, and `firebase.json:6` would not deploy a `.well-known/` folder. `myagoraz.page.link` targets Firebase Dynamic Links, which Google has discontinued. | `AndroidManifest.xml`, the `<!-- App Links: ... -->` and `<!-- Fallback for Firebase / page.link ... -->` intent filters; `Runner.entitlements:7` | bug (native builds) | open, verified live; native not shipped. The `assetlinks.json` fingerprint needs the release keystore, so it is blocked on the CTO |
| 3 | Two Firebase JS SDK generations on one page. `index.html` loads 9.23.0 compat, but `firebase_core_web` 3.5.0 early-outs only when `window.firebase_core` exists (`firebase_core_web.dart` `_initializeCore`), so it also injects 12.9.0 modules. Six render-blocking scripts plus a second `initializeApp`. | `web/index.html` `<!-- Firebase SDK -->` block | risk (load time) | open, reasoned from plugin source, not measured |
| 4 | Google Analytics ships with placeholder ID `G-XXXXXXXXXX` | `web/index.html` `gtag` block | bug | open |
| 5 | Host identity: canonical, og:url, twitter:url, og:image, robots and sitemap all say `myagoraz.com` (fixed 2026-09-14 and 2026-09-17), but the same build is also served at `myagoraz.web.app`. `og:site_name` is `Agora` and `author` `MyAgoraz`; `twitter:creator` is `@AgoraEgypt`, a handle nobody has confirmed exists. | `web/index.html` share tags, `web/robots.txt`, `web/sitemap.xml` | risk (SEO) | open: handle needs CTO confirmation |
| 6 | Android video posting likely always fails: `_processMobileVideo` requires `Permission.storage`, which the manifest does not declare and Android 13+ never grants. The only caller is `post_from.dart:212`. | `media_uploader.dart:202-206` | bug (likely) | open, not device-tested |
| 7 | Store and product photos were uploaded at camera size (4608x3456 seen live, per CLAUDE.md) | `media_uploader.dart` `_processWebImage`, `_cropImage` | bug (perf) | fixed 2026-09-15 for new uploads (Rule 5); not yet built or device-tested. Existing objects keep their size |
| 8 | Each `MediaUploader` init, dispose and 6-hourly tick writes 10 new SharedPreferences keys `media_<ts>_old` = '', with a new timestamp every time, so the keys grow without bound. `ReadCache.getString` returns null for a missing key rather than throwing (cache_manager 1.0.0+4 `read_cache_service.dart:5-10`), so the write always runs. | `media_uploader.dart:98-107,431-458` | bug | open |
| 9 | Web picks stay in `_webMemoryCache` for the session unless a caller runs `clearCache`. Only `add_business_from.dart:668` and `post_from.dart:408` do, not the product forms. Up to 100 MB per video; a photo is now its resized bytes (typically well under 1 MB), or the original of up to 20 MB when resizing failed or was skipped. | `media_uploader.dart` `MediaUploaderHelper` | risk (memory) | open, reduced 2026-09-15 |
| 10 | `MediaUploader` feedback is English-only snackbars and labels (`:131,139,172,192,205,228,297,317,328,369,379`) | `media_uploader.dart` | bug (l10n) | open |
| 11 | `product-images` keys have no store or product prefix, which blocks a path-scoped storage policy (backend Known issue 4) | `edit_product_fileds.dart:1420`, `product.dart:757` (merchant) | risk (security) | open |
| 12 | Uncaught errors were swallowed in release, with no crash reporting | `error_handler.dart` `initialize` | risk | built 2026-09-15 for Android/iOS (Rule 11); live once the lead applies the `main.dart` diff, runs pub get and builds the APK. The web stays without crash reporting |
| 13 | `firestore_adapter` ignores `orderBy` and `limit` (unbounded reads for 5 live callers) | `compat/firestore_adapter.dart:86-90` | risk | open |
| 14 | `error_mapper.dart` keeps `cloud_firestore` and `firebase_auth` on the live path for two type checks | `error_mapper.dart:1-2,883-889` | risk (bundle) | open |
| 15 | iOS target 11.0 and no Podfile; iOS has never been built here | `ios/Runner.xcodeproj/project.pbxproj:277` | risk | open |
| 16 | Before any Play upload: **no release keystore** (release builds fall back to the debug signing config, which Play refuses), the permanent `applicationId` is unconfirmed, `MAPS_API_KEY` is unset so Near me shows grey tiles, and the 16 KB `.so` alignment of the `.aab` is unchecked | `build.gradle.kts` signing block, `android/key.properties` (absent) | risk | **partly closed 2026-09-21**: `ACCESS_BACKGROUND_LOCATION`, `FOREGROUND_SERVICE` and `RECEIVE_BOOT_COMPLETED` removed, label set to Agora, SDK levels pinned. The keystore is the remaining hard blocker; the rest needs the CTO (2026-09-21 report) |
| 17 | `LocalNotificationService().initialize()` is called twice on web; whether the second call is a no-op is up to messaging's class, not read here | `main.dart:116,138` (shared) | risk | report to lead |

## Where to start for common changes
- **Storage maintenance (one-off Node tools, outside OWNERS scope):** `tool/sweep_orphaned_post_media.mjs` (post-media files no `posts` row references; dry run, then `--delete`) and `tool/resize_existing_photos.mjs` (photos over 1600 px in store-images, product-images and post-media; dry run, then `--apply`). Run steps are in each header; both take `--self-check`. Outputs, the `sharp` install and originals live under the gitignored `build/maintenance/`. The sweep assumes only `posts` references post-media: if another table ever stores those URLs, add it to the sweep first.
- **Deploy web:** follow Release. Verify the byte count and hash live, and probe any new static asset for `content-type`.
- **A new generic widget:** check the fan-in table first (`EmptyStates`, `AsyncValueBuilder`, `SnackBarHelper` probably exist). New visual work belongs in `AgoraTokens` (lead), not `text_styles.dart`.
- **Localised text in a widget:** `ref.l((l) => l.key)` plus `ref.localizedStyle(...)`. The key itself is a Needs-from-the-lead entry.
- **Photo decode:** `remote_image_decode.dart`, then `CachedNetworkImage(memCacheWidth: coverDecodeWidth(...), imageRenderMethodForWeb: remoteImageWebRender)`.
- **Uploads:** `MediaUploader` (pick and resize) plus `MediaUploaderHelper.uploadToSupabaseStorage(bucketName, objectPath)`. Keep the path layout in Contracts, and tell backend before changing it. A different size cap is `maxImageEdge:` at the call site; the format and sizing rules are in `image_resize_rules.dart`.
- **A new deep link:** add to `deep_link.dart` (model), `deep_link_parser.dart`, then `link_router_provider.dart`; add the route in `router.dart` (lead) and a generator in `deep_link_service.dart`.
- **A new flag:** `app_config.dart`. Say whether it is ledger-bound.
- **An Android build setting:** `android/app/build.gradle.kts`. SDK levels are inherited; the JDK is set in `.flutter_settings`.
- **A package change:** proposed to the CTO first (README rule 4), then `pubspec.yaml`, and the lead runs pub get.
- **Firebase removal work:** start from Legacy Firebase. The live blockers are `error_mapper.dart`, pos's two `FirebaseAuth` fallbacks, feed's three storage services, and FCM in messaging (keep).
