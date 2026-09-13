# Team `feed` -- Feed & Media
> Agent `eng-feed` | report `docs/engineering/reports/feed.md` | files: `bash tool/check_team_ownership.sh feed` (39 files, all Dart, ~14,250 lines; 12 of them dead, see Dead code)
> Last verified against the code: 2026-09-14 at commit `b77120a8`. Two lane files had uncommitted changes, and this map describes the working tree: `lib/ui/categroise/views/enhanced_feed.dart` (reel and image-viewer strings moved to l10n keys, `Positioned` -> `PositionedDirectional`; the getters it uses are also uncommitted in `app_localizations.dart`) and `lib/ui/pages/feed/feed_desktop_page.dart` (rail category lines through `localizedCategoryTitle`). Both parse (`dart format --output=none`).

> **Ownership changes 2026-09-14** (lead's OWNERS review; the file count above predates them, run the checker for today's):
> - **Gained from platform:** `lib/services/network_handling_service.dart`, `lib/services/user_interaction_service.dart` and `lib/helpers/mobile_network_helper.dart`. They handle video pause and resume on network loss and the web autoplay gate. Their current description is in `teams/platform.md`.
> - **Gained:** `test/post_likes_state_test.dart`.
> - **Deferred until the code is moved:** `storeRankIndexProvider`, `StoreRankChipData` and `sortPostsByStoreRank` go to ranking.

> **Fix pass 2026-09-14** (details in `reports/feed.md`; the body below predates it, and line numbers may have shifted):
> - Fixed: the composer awaits `savePost()` and keeps the post on failure; closing reels no longer disposes the controller manager, preloader or state sync service (it releases only its own controllers); reels load the tapped video on open (services are eager `final` fields); `RobustVideoPlayer` and `VideoLoadingIndicator` are no longer keep-alive.
> - New known issues: the preload branch returns a disposed controller (`optimized_video_controller_manager.dart:96-99`); the sync and network services leak a listener per register.

## Mission
Own the feed (spec 2a phone, 4d desktop), the post composer (`/AddPost`), likes on posts, following stores, and every piece of video and media playback. The feed is how a store talks to shoppers between rankings; following is In build under M-15 and goes Live only after a signed-in test.

## Entry points
| Route / trigger | File | Phone composition | Desktop composition |
|---|---|---|---|
| Feed tab, index 1 in both shells (`navigation_bar.dart:63`, `tab.dart:97`) | `lib/ui/pages/shopping_feed.dart` `ShoppingFeed` | width < `webFeedTwoColumnMin` (`:47`): 424 frame (`:57-66`) = `_FeedHeader` (search, bell) + `_FeedTabs` chips + `FeedPostList(variant: stream)` | >= two-column min: `FeedDesktopPage` (`feed/feed_desktop_page.dart:39`), rail + 620 card column; right rail only >= `webFeedThreeColumnMin` (`shopping_feed.dart:49`) |
| Tap a post video / image | `enhanced_feed.dart:200` / `:224` | `Navigator.push` `EnhancedReelsFeedScreen` (`:786`) / `ImageFullScreenViewer` (`:2078`) | same |
| "Shop this post", share | `post_actions_row.dart:122`, `:163` | `/p/<storeId>`; `/p/:userId` resolves owner id first, then store id (`streams_providers.dart:134-145`) | same |
| `/AddPost` (`router.dart:1018`), pushed from `dashboard_actions.dart:72`, `dashboard_desktop_page.dart:263` (merchant) | `lib/Widgets/Froms/post_from.dart` `AddPost` | `MerchantFormFrame` (merchant's parts) | same frame |
| Post rows elsewhere | `EnhancedFeedPost` | storefront `profile_feed.dart:49`, `profile_feed_view.dart:60` | storefront `store_profile_desktop_catalogue.dart:784` (card) |
| Follow chip elsewhere | `FollowStoreButton` | storefront `store_profile_header.dart:209`; desktop rail `feed_desktop_page.dart:742` | storefront reimplements it at `store_profile_desktop_card.dart:518-560` |

## The live media stack
**Feed card (live):** `FeedPostList` (`feed_post_list.dart:60-80`) -> `EnhancedFeedPost._buildVideo` (`enhanced_feed.dart:436`) -> `VisibilityDetector` (`:440`) -> `RobustVideoPlayer` (`:449`, `services/robust_video_player.dart:17`) -> `OptimizedVideoControllerManager().getController` (`optimized_video_controller_manager.dart:88`), which returns, in order: a controller preloaded by `EnhancedVideoPreloader` (`:96-117`); the cached one if unused; a **transient** second instance if the cached one is already on screen (`:127-132`, one `VideoPlayer` per controller); or a new `VideoPlayerController.networkUrl` (`:182`). On failure the player bypasses the manager with a fresh controller (`robust_video_player.dart:421-428`). Images: `CachedNetworkImage` decoded at the box (`enhanced_feed.dart:381-390`, `:507-516`).
**Reels screen (live, pushed):** `EnhancedReelsFeedScreen` keeps its own `controllers` map (`:807`) but gets controllers from the same singleton manager (`:1100`), after `CDNIntegrationService.getAdaptiveQualityUrl` (`:1094`); it also drives `VideoStateSyncService`, `NetworkHandlingService`, `VideoPrefetchService` (only `initialize()`), `EnhancedVideoPreloader`. Renders `VideoPlayer` directly in `EnhancedReelItem` (`:1771-1785`).
**Full-screen image (live):** `ImageFullScreenViewer`, `Image.network` with no decode cap (`:2155`), fine for a full-screen view.

| File | Status | Notes |
|---|---|---|
| `services/robust_video_player.dart` | live, the feed's player | keep-alive, web autoplay handling, retries |
| `services/optimized_video_controller_manager.dart` | live | singleton; web autoplay helpers `:14-49`; cap 5 cached (`:65`) |
| `services/enhanced_video_preloader.dart` | live | singleton; up to 3 initialised, muted controllers (`:24`, `:80-120`) |
| `services/video_cache_service.dart` | live, a no-op | `getVideoPath` returns the URL (`:129-137`); skips init on web (`:29`) |
| `services/cdn_integration_service.dart` | live in reels, a no-op with a cost | Firebase Storage `ref()` on a Supabase URL, falls back to input (`:46-68`) after an ipapi.co lookup (`:124-160`) |
| `services/video_state_sync_service.dart` | live in reels only | own `VideoPlaybackState` class (`:309`) |
| `services/video_prefetch_service.dart` | imported by reels, effectively dead | only `initialize()` is called; body is Firestore `DocumentSnapshot` code (`:33`, `:52`) |
| `providers/video_optimization_providers.dart` | live for 6 providers | `isMutedProvider` `:55`, `videoPausedProvider` `:58`, `currentVideoIndexProvider` `:44`, `isOnlineProvider` `:108` (also `main.dart:488`), `networkQualityProvider` `:102`, `networkHandlingServiceProvider` `:29`; the other 30 have no reader |
| `Widgets/video_loading_indicators.dart` | live | `VideoLoadingIndicator` placeholder, keep-alive, 1.5 s rotating English status (`:43`, `:130-160`) |
| `services/optimized_video_player.dart` | file imported, widget dead | imported by `video_optimization_providers.dart:10` for types behind the unwatched `optimizedVideoControllerProvider` (`:74`); the only `OptimizedVideoPlayer(` call is `ui/pages/profile/post.dart:29`, itself unimported |
| `services/performance_optimized_video_player.dart`, `services/video_index_optimizer.dart`, `helpers/viedo_reels.dart`, `helpers/video_integration_helper.dart`, `Widgets/media_display_widget.dart` | dead | see Dead code |

## Map of the code
**Feed screens (2a / 4d)**
- `ui/pages/shopping_feed.dart` -- `ShoppingFeed` width switch; `_FeedHeader` (`:77`, unread dot from messaging's `notificationUnreadCountProvider`); `_FeedTabs` (`:129`, labels resolved in build, not `itemBuilder`, `:152-158`); `_TabChip`.
- `ui/pages/feed/feed_desktop_page.dart` -- 4d: `_FeedLeftRail` (`:104`, tabs + `_FollowedStoresList` `:294`), post column, `_FeedRightRail` (`:390`: `_MovementPanel` behind `AppConfig.showMonthlyRankMovement` `:399`, else `_OpenBoardLink` -> `/Ranked`; `_NewStoresPanel` `:642` with follow chips); `_StoreAvatar` monogram fallback (`:855`).
- `ui/pages/feed/feed_post_list.dart` -- `FeedPostList` (one list for both compositions), three Following empty states (`:98-129`), `_PostCard` r20 (`:139`), `FeedFollowingEmpty`.
- `ui/pages/feed/feed_rail_providers.dart` -- `followedStoresProvider` (`:23`), `newStoresProvider` (`:58`).
- `ui/pages/feed/feed_icon_button.dart` -- 34 r10 icon button with optional dot.
- `ui/categroise/views/enhanced_feed.dart` -- `EnhancedFeedPost` (`:73`, header / media / caption / actions; double-tap like `:162`; visibility play-pause `:123-157`); `_ExpandableCaption` (`:689`, TextPainter-measured "more"); `_DurationChip`; `EnhancedReelsFeedScreen` (`:786`); `EnhancedReelItem` (`:1653`); `VideoProgressBar` (`:2045`); `ImageFullScreenViewer` (`:2078`).
- `ui/categroise/views/post_actions_row.dart` -- `PostActionsRow` (heart + count, share, "Shop this post"), top-level `sharePost` (`:163`) used by all three surfaces.

**Composer**
- `Widgets/Froms/post_from.dart` -- `AddPost`; `MediaUploader` with `onCleared` (`:231-237`); `_handlePost` (`:334`): upload to bucket `post-media` at `storeId/postId/file` (`:367-382`), then `postNotifire` setters and `savePost()` (`:393-405`).
- `providers/shoppingfeed_pro.dart` -- `ShoppingFeedManager` ChangeNotifier (`:13`), `createPost` (`:76`) builds `ShoppingFeedModel`, inserts, invalidates `getPosts` and `feedPostsProvider` (`:114-119`); `shoppingFeedManagerProvider` (`:150`), aliased as `postNotifire` in commerce's `change_notifiiers.dart:74`.

**Data and state**
- `providers/feed_providers.dart` -- `FeedTab`, `feedTabProvider`, `StoreRankChipData`, `storeRankIndexProvider`, `feedPostsProvider`, `sortPostsByStoreRank` (pure, stable: unranked stores keep newest-first order after every ranked one, `:154-184`).
  - `storeRankIndexProvider` (`:42-94`, proposed to move to ranking): streams every `top_ranks` row and **derives** rank rather than reading `top_ranks.rank` (`:28-34`); groups rows by `category.toLowerCase()` (`:55`), sorts each group by `ranking_score` desc with no tie-break (`:65-66`), rank = index + 1; a category rank beats the global `All` rank, and between two category ranks the lower wins (`:79-86`); `All` rows carry `category: null`, so the chip shows the number alone (`:72-73`). One provider, deliberately not a family, so the feed opens one `top_ranks` subscription instead of one per store scrolled past (`:36-38`). A store with no row is absent from the map and gets no chip. Errors are logged and the stream continues (`:91-93`).
- `providers/store_follows_provider.dart` -- `StoreFollowsState` (remote set + optimistic overrides + `isHydrated`), `StoreFollowsNotifier`, `FollowAttempt`, selector providers.
- `providers/post_likes_provider.dart` -- `PostLikesState`, `PostLikesNotifier`, `LikeAttempt`, `isPostLikedProvider`. Covered by `test/post_likes_state_test.dart` (cannot run here: apostrophe in path).
- `services/supabase/database/repositories/shopping_feed_repository.dart` -- `createPost`, `getFeedPosts` (newest first, limit 50), `getPostsForStores` (`inFilter`), `deletePost` (no caller).
- `.../repositories/like_repository.dart` -- post and review likes on `likes`; only `likePost`, `unlikePost`, `getPostLikeCount`, `getUserLikedPosts` are called.
- `.../repositories/follow_repository.dart` -- `observeFollows` (server-filtered stream), `follow` (swallows 23505), `unfollow`; `getFollowedStoreIds` and `getFollowerCount` have no callers.
- `Models/shopping_feed_model.dart` -- `fromMap` resolves media through `resolveMediaUrl` with `postMediaBuckets` (`:94-110`); compatibility getters `postImage` (first photo), `postVideo`, `postId`, `userpostId` (`:122-129`).

## Write paths
**Like (card heart)** `PostActionsRow` heart `onTap` (`post_actions_row.dart:61`) -> `_EnhancedFeedPostState._toggleLike` (`enhanced_feed.dart:173`) -> `PostLikesNotifier.toggle` (`post_likes_provider.dart:111`) -> `_apply` paints override + count delta (`:131-137`) -> `LikeRepository.likePost` (`like_repository.dart:15`: select existing `:24`, insert into `likes` `{id, user_id, post_id, type:'post', created_at}` `:46`) or `unlikePost` (delete by user/post/type `:64`) -> commit liked set (`post_likes_provider.dart:160-170`) -> `_refreshCount` -> `getPostLikeCount` (count on `likes`, `like_repository.dart:151`). Server: trigger `likes_sync_post_count` recomputes `posts.likes_count` (`20260907_wire_post_likes.sql:68-120`), unique `likes_user_post_uniq` (`:56-57`), RLS insert/delete `auth.uid() = user_id` (`20260314_init_schema.sql:559-562`).
- Double-tap: `enhanced_feed.dart:162` -> `PostLikesNotifier.like` (idempotent, `post_likes_provider.dart:120`). Reel heart: `enhanced_feed.dart:1389-1404` -> `toggle`. Image viewer: `:2313-2328` -> `toggle`.
- Signed out: `LikeAttempt.requiresSignIn` -> `/SignInPage` (`enhanced_feed.dart:183-186`). Hydrate once per user: `getUserLikedPosts` (`post_likes_provider.dart:97-108`); the notifier is rebuilt when `currentUserIdProvider` changes (`:211-216`).

**Follow** `FollowStoreButton._toggle` (`follow_store_button.dart:113`) or storefront's `_FollowAction._toggle` (`store_profile_desktop_card.dart:541`) -> `StoreFollowsNotifier.toggle` (`store_follows_provider.dart:141`) -> `_apply`: drop if pending (`:153`), set override (`:155`) -> `FollowRepository.follow` (`follow_repository.dart:59`, insert `store_follows {user_id, store_id}` `:64`, 23505 swallowed `:70`) or `unfollow` (delete `:86`) -> commit remote set (`store_follows_provider.dart:169-180`). Read side: `bindUser` on `supabaseUserStreamProvider` (`:215-219`) -> `observeFollows(userId)` realtime `.eq('user_id')` (`follow_repository.dart:27-31`). Server: `20260908_add_store_follows.sql` (UNIQUE `:37`, RLS read-all / insert+delete own `:55-69`, realtime publication `:81-89`).

**Post** `AddPost._handlePost` (`post_from.dart:334`) -> `MediaUploaderHelper.uploadToSupabaseStorage` (bucket `post-media`, `:371-382`) -> `postNotifire.change*` (`:393-404`) -> `ShoppingFeedManager.savePost` (`shoppingfeed_pro.dart:64`) -> `createPost` (`:76`) -> `ShoppingFeedRepository.createPost` (insert `posts`, `shopping_feed_repository.dart:18`). Refresh: `_ref.invalidate(feedPostsProvider)` (`shoppingfeed_pro.dart:119`) and realtime `PostCreatedEvent` (`supabase_realtime_service.dart:80`) -> `feedPostsProvider` self-invalidates (`feed_providers.dart:104-111`).

## Providers
| Name | Type | Source | Watched by |
|---|---|---|---|
| `feedTabProvider` | `StateProvider<FeedTab>` | local | `shopping_feed.dart:33,134`, `feed_desktop_page.dart:49,110` |
| `feedPostsProvider` | `FutureProvider.autoDispose.family<List<ShoppingFeedModel>, FeedTab>` | For you: `getFeedPosts()`; Following: `getPostsForStores(followKey)` after hydration; Top ranked: `getFeedPosts()` sorted by `storeRankIndexProvider`; invalidates on post events | `feed_post_list.dart:35`; invalidated `shoppingfeed_pro.dart:119` |
| `storeRankIndexProvider` | `StreamProvider.autoDispose<Map<String, StoreRankChipData>>` | `rankingRepositoryProvider.getRankingStream(table: 'top_ranks')`, all rows | `store_rank_chip.dart:45` (ranking), `feed_providers.dart:134` |
| `storeFollowsProvider` | `StateNotifierProvider<StoreFollowsNotifier, StoreFollowsState>` | `store_follows` realtime + optimistic writes | `feed_post_list.dart:101`, `feed_desktop_page.dart:299,652`, `feed_providers.dart:124`, `feed_rail_providers.dart:25`; toggled by `follow_store_button.dart:115`, `store_profile_desktop_card.dart:543` |
| `followedStoreIdsProvider` | `Provider<Set<String>>` | select | `feed_desktop_page.dart:650` |
| `isStoreFollowedProvider` / `isStoreFollowPendingProvider` | `Provider.family<bool, String>` | select | `follow_store_button.dart:40-41`, `store_profile_desktop_card.dart:527-528` |
| `followedStoreCountProvider` | `Provider<int?>` (null unless signed in and hydrated) | select | `shopping_feed.dart:137`, `feed_desktop_page.dart:113` |
| `followedStoresProvider` / `newStoresProvider` | `FutureProvider.autoDispose<List<StoreModel>>` | `StoreRepository.getStoresByIds` / `getNewStores(limit: 8)` (storefront's repo) | `feed_desktop_page.dart:312` / `:647` |
| `postLikesProvider` | `StateNotifierProvider<PostLikesNotifier, PostLikesState>` | `likes` via `LikeRepository`, rebuilt per user | `post_actions_row.dart:46`, `enhanced_feed.dart:168,175,1391,1690,2310` |
| `isPostLikedProvider` | `Provider.family<bool, String>` | select | nobody |
| `shoppingFeedManagerProvider` (= `postNotifire`) | `ChangeNotifierProvider` | composer state | `post_from.dart:138,337` |
| `isMutedProvider` | `StateProvider<bool>` default `kIsWeb` | local | `robust_video_player.dart:204,759`, `enhanced_feed.dart:1143,1378,1638,1736` |
| `videoPausedProvider`, `currentVideoIndexProvider` | `StateProvider` | local, global to the app | reels only (`enhanced_feed.dart:957-1737`) |
| `isOnlineProvider`, `networkQualityProvider` | `Provider` over `NetworkHandlingService` (platform) | connectivity | `enhanced_feed.dart:241,1096,1337`, `main.dart:488` |
| `videoPlaybackStateProvider` (`enhanced_feed.dart:40`) | `StateProvider<VideoPlaybackState?>` | never written | `enhanced_feed.dart:935` |
| `getPosts` (platform file `streams_providers.dart:570`) | `FutureProvider.autoDispose` | `getFeedPosts()`, errors -> `[]` | dead `integrated_content_main_screen.dart:395` only; invalidated `shoppingfeed_pro.dart:114` |

## Data
| Object | Kind | Touched by |
|---|---|---|
| `posts` (`store_id`, `user_id`, `content`, `photos`, `video_url`, `category`, `store_name`, `store_profile`, `likes_count`) | table | `ShoppingFeedRepository.createPost`, `getFeedPosts`, `getPostsForStores`, `deletePost` (uncalled); also storefront's `getStorePostsFamily` (`streams_providers.dart:607-625`). RLS: see Known issues 1 |
| `likes` (`type` post/review) | table | `LikeRepository.likePost`, `unlikePost`, `getPostLikeCount`, `getUserLikedPosts`. Trigger `likes_sync_post_count` -> `posts.likes_count` |
| `store_follows` | table, realtime | `FollowRepository.observeFollows`, `follow`, `unfollow`; also `FirestoreService.toggleStore` (platform, no callers, `firestore_service.dart:87-97`) |
| `top_ranks` | table, realtime (ranking) | read-only: `storeRankIndexProvider` |
| `stores` | table (storefront repo) | `getStoresByIds`, `getNewStores` for the desktop rails |
| `post-media` | storage bucket | `MediaUploaderHelper.uploadToSupabaseStorage` from `post_from.dart:371`; public read, authenticated insert, owner update/delete (`20260317_create_posts_bucket.sql:1-21`) |
| ipapi.co, Firebase Storage | external | `CDNIntegrationService.detectUserRegion` / `getOptimizedVideoUrl`, per reel video |

## Contracts
### We depend on
- ranking: `RankingRepository.getRankingStream` (`ranking_repository.dart:15`); `StoreRankChip` (`store_rank_chip.dart`) in the card header (`enhanced_feed.dart:336`); `monthlyMoversProvider` (flag-gated, `feed_desktop_page.dart:433`).
- storefront: `StoreRepository.getStoresByIds` (`store_repository.dart:63`), `getNewStores` (`:95`); `/p/:userId` resolving a store id (`streams_providers.dart:134-145`, platform file).
- discovery: `openStorefront` (`explore/components/storefront.dart:34`), `localizedCategoryTitle` (`category_theme.dart`).
- accounts: `supabaseUserStreamProvider`, `currentUserIdProvider` (`supabase_auth_providers.dart:12`), `appStoreStreamProvider` (`auth_provider.dart:49`).
- merchant: `merchant_form_parts.dart` (composer chrome), `productPro` refresh (`post_from.dart:415`), the two `/AddPost` buttons.
- commerce: `postNotifire`, `validatorProvider`, `cacheState` (`change_notifiiers.dart:66-74`).
- messaging: `notificationUnreadCountProvider`.
- platform: `MediaUploader` / `MediaUploaderHelper` (`onCleared`, `media_uploader.dart:39`), `remote_image_decode.dart`, `media_url_resolver.dart` (`postMediaBuckets`), `UserInteractionService` (+ the global tap/pan tracker `main.dart:222-229`), `NetworkHandlingService`, `MobileNetworkHelper`, `EmptyStates`, `AppConfig.showMonthlyRankMovement`, event bus.
- backend: `likes` / `store_follows` / `posts` tables, RLS, the likes trigger, realtime publication and `PostCreatedEvent` emission (`supabase_realtime_service.dart:80-82`), `SupabaseDBService`.
- lead (shared): shells keep Feed in an `IndexedStack` with `TickerMode` (`navigation_bar.dart:92-106`, `tab.dart:125-139`); `router.dart:984`, `:1018`; `repository_providers.dart:68,74,82`; l10n; tokens.

### Others depend on us   (changing these needs a note in the report)
- `EnhancedFeedPost({post, allPosts, currentIndex, variant, showDivider})` and `FeedPostVariant`: storefront (`profile_feed.dart:49`, `profile_feed_view.dart:60`, `store_profile_desktop_catalogue.dart:784`). Tapping a video there also opens our reels screen.
- `FollowStoreButton({storeId, compact})`: storefront `store_profile_header.dart:209`.
- `storeFollowsProvider`, `isStoreFollowedProvider`, `isStoreFollowPendingProvider`, `FollowAttempt`: storefront `store_profile_desktop_card.dart:518-560`.
- `storeRankIndexProvider`, `StoreRankChipData` (`feed_providers.dart:21-94`): ranking's `store_rank_chip.dart:45`, therefore every chip on feed, search and favourites. Proposed to move to ranking; if it moves, `feedPostsProvider`'s Top ranked branch and `sortPostsByStoreRank` become our dependency on ranking.
- `ShoppingFeedRepository.getFeedPosts({storeId})` and `ShoppingFeedModel`: `streams_providers.dart:588,625,698` (platform, used by storefront), `profile_feed.dart`.
- `isOnlineProvider`: `main.dart:488`. `FollowRepository`: `firestore_service.dart:22`.

## Rules and traps
- **How a hidden feed pauses.** `TickerMode(enabled: false)` does not pause a `VideoPlayerController`. What does: the unselected `IndexedStack` child is not painted, so its layer detaches, `visibility_detector` reports zero (`render_visibility_detector.dart:174-176`, package 0.4.0+2) and `_onVisibilityChanged` pauses (`enhanced_feed.dart:140-142`). The same path pauses a card scrolled off screen or covered by a pushed route. App background: `RobustVideoPlayer.didChangeAppLifecycleState` (`robust_video_player.dart:495-502`); reels `:884-891`. Callbacks fire only on a change of visibility (`render_visibility_detector.dart:72-78`), after `updateInterval` 500 ms.
- **Web autoplay contract** (memory note `web-video-autoplay-policy`): start muted until a gesture (`initialAutoplayVolume` `optimized_video_controller_manager.dart:14`, `_syncVolume` `robust_video_player.dart:201-207`); `play()` does not throw on web, so the rejection is handled in the listener (`:257-271`) and ignored once a gesture exists, because `NotAllowedError` stays latched; match `notallowederror` (`optimized_video_controller_manager.dart:23-29`). Both `isMutedProvider`s default to `kIsWeb` (`video_optimization_providers.dart:55`, dead `integrated_content_main_screen.dart:40`). `video_player_web` ignores `httpHeaders`, so web gets one fast retry (`robust_video_player.dart:333-338`).
- **All video services are process singletons** (`factory => _instance`). A screen must never call `OptimizedVideoControllerManager().dispose()` or `clearAll()`: the feed cards share it (Known issues 3). A controller may be rendered by one `VideoPlayer` at a time (`optimized_video_controller_manager.dart:124-132`). `RobustVideoPlayer` owns and releases its controller; `EnhancedFeedPost` only listens (`enhanced_feed.dart:111-121`).
- **Name clashes; import with a prefix** (`enhanced_feed.dart:23-24` uses `as video_providers`): `videoPlaybackStateProvider` x3 (`enhanced_feed.dart:40`, `video_optimization_providers.dart:47`, dead `integrated_content_main_screen.dart:33`) over three `VideoPlaybackState` classes (`enhanced_feed.dart:43`, `video_optimization_providers.dart:279`, `video_state_sync_service.dart:309`); `optimizedVideoControllerProvider` x2 (`video_optimization_providers.dart:74`, `optimized_video_player.dart:501`); `videoPrefetchServiceProvider` / `videoCacheStatsProvider` (`video_prefetch_service.dart:201,206`); `cdnIntegrationServiceProvider` (`cdn_integration_service.dart:293`); `networkHandlingServiceProvider` / `networkStatusProvider` / `networkQualityProvider` (`network_handling_service.dart:404-420`).
- **Lower-case `widgets/` imports**: `enhanced_feed.dart:33` and `robust_video_player.dart:12` import `../widgets/video_loading_indicators.dart`; the folder is `Widgets/`. Works on Windows, breaks on a case-sensitive filesystem, and gives the same file two library URIs.
- **`StoreFollowsState` has no `==`.** Watch a derived key through `select` (`feed_providers.dart:118-125`, `feed_rail_providers.dart:19-25`), or every optimistic tap refetches. Unhydrated-empty is "loading", not "follows nobody" (`store_follows_provider.dart:16-20`, `feed_post_list.dart:103-109`); a stream error still marks hydrated (`store_follows_provider.dart:121-126`).
- **Likes:** double-tap is `like()`, never `toggle()` (`post_likes_provider.dart:115-123`); the count delta is held until `_refreshCount` returns (`:152-159`). Never write `posts.likes_count` from Dart: the trigger owns it (`shopping_feed_repository.dart:93-100`).
- **`store_follows` is world-readable**: its stream must stay filtered server-side (`follow_repository.dart:21-31`).
- **Open a post's store by store id, not `posts.user_id`** (`post_actions_row.dart:145-154`); the reel overlay is the exception (`enhanced_feed.dart:1896`).
- **Ledger:** no comment controls, there is no comments backend (`post_actions_row.dart:19-22`, `enhanced_feed.dart:1857-1859`, `:2337-2341`); no "last hour" movement copy (`feed_desktop_page.dart:414-421`); movers only behind the flag (`:399`); following is In build (M-15), so no copy may promise what a follow does beyond filtering this feed.
- **Width comes from the constraints the page is given**, not `MediaQuery` (`shopping_feed.dart:23-26`); the phone composition is clamped to 424, not stretched.
- **Resolve `ref.l` in `build`**, never inside `itemBuilder` / `LayoutBuilder` / image builders (`shopping_feed.dart:152-158`, `enhanced_feed.dart:1740-1743`, `:2137-2141`).
- **Photos decoded at their box** with `coverDecodeWidth` + `remoteImageWebRender`; category names only through `localizedCategoryTitle` as rendered text.
- **`analysis_options.yaml:14-18` ignores `unused_import`, `unused_element`, `unused_field`**: analyze will never show dead code here; the import graph is the only check.

## Dead code
No importer at all (by path, `lib/` and `test/`):
- `lib/Models/comment_model.dart`, `lib/Models/like_model.dart` (both Firestore `Timestamp`)
- `lib/Widgets/like_button.dart` (actually a Firestore `FeedDataManager`; the only `chewie` user; `:10` imports `../../helpers/app_logger.dart`, which resolves outside `lib/`)
- `lib/Widgets/media_display_widget.dart`
- `lib/helpers/viedo_reels.dart`
- `lib/providers/comment_provider.dart` (0 bytes), `lib/providers/like_provider.dart` (self-declared stubs; its note about commented blocks in `shopping_feed.dart` is stale)
- `lib/services/performance_optimized_video_player.dart`, `lib/services/video_index_optimizer.dart`
- `lib/ui/Notification/feed_states.dart`
- `lib/ui/categroise/views/integrated_content_main_screen.dart`

Imported only by a dead file: `lib/helpers/video_integration_helper.dart` (<- `integrated_content_main_screen.dart`).

Dead inside live files: `OptimizedVideoPlayer` and both `optimizedVideoControllerProvider`s; 30 of 36 providers in `video_optimization_providers.dart`; `VideoPrefetchService` beyond `initialize()`; `VideoCacheService.getOptimizedFirebaseUrl`; `CDNIntegrationService.preWarmCDNCache`; `OptimizedVideoControllerManager.pauseAllControllers` / `resumeController`; `EnhancedReelItem.buildAndroidOptimizedVideoPlayer` (`enhanced_feed.dart:2001`); `isPostLikedProvider`; `LikeRepository` review-like methods, `getPostLikes`, `onPostLikesChange` (an unfiltered `likes` stream, `:296-316`), `getUserLikeActivity`; `FollowRepository.getFollowedStoreIds`, `getFollowerCount`; `ShoppingFeedRepository.deletePost`, `_fromMap`, `_getPostData`; `ShoppingFeedManager.getFeedPosts`; `FirestoreService.toggleStore` (platform).

## Known issues
| # | Issue | Where | Status |
|---|---|---|---|
| 1 | risk (security): any signed-in user can insert a post as anyone, and update or delete any post. `20260317` replaces UPDATE/DELETE with `TO authenticated USING (true)` and adds INSERT `WITH CHECK (true)`, which ORs with init's `posts_write_auth`. No later migration touches `posts` policies | `20260317_add_posts_policies.sql:18-36`, `20260314_init_schema.sql:565-566` | open, backend + CTO; applied state not probed |
| 2 | bug: composer reports "Post created" and pops without awaiting the insert; `createPost` returns false on failure and the result is discarded | `post_from.dart:405`, `:412-417`; `shoppingfeed_pro.dart:121-124` | open |
| 3 | bug: closing reels calls `controllerManager.dispose()` on the singleton, which disposes every cached controller, including those the feed cards behind the route are still rendering (`RobustVideoPlayer` builds `VideoPlayer(_controller!)`) | `enhanced_feed.dart:1321` -> `optimized_video_controller_manager.dart:420-425`, `:383-417`; `robust_video_player.dart:645` | open, from reading; not run |
| 4 | bug: reels never load the tapped video. `setupPageController` registers `initializeInitialVideo` as a post-frame callback (`:864` -> `:925`) before the callback that assigns the `late` services (`:867-869`), so `cdnService` (`:1094`) throws `LateInitializationError`, swallowed at `:1163`. Plays only after a swipe. `currentVideoIndexProvider` is also never reset on open, so `isActive` (`:1374`) and the play check (`:1155-1157`) use the previous visit's index | `enhanced_feed.dart` as cited | open, from reading; not run |
| 5 | bug (suspected): the first video on screen does not autoplay. `_isVideoVisible` starts false (`:102`) -> `autoPlay: false` (`:453`); the first visibility report returns early while the controller is null (`:124`); the detector fires again only on a change | `enhanced_feed.dart`; `render_visibility_detector.dart:72-78` | not run |
| 6 | risk (memory, budget phones): every `RobustVideoPlayer` and every `VideoLoadingIndicator` is keep-alive inside a `ListView.builder`, so scrolled-past players keep initialised controllers; each >60% visibility event also asks the preloader for 3 more; the manager's cap of 5 does not bound controllers in use | `robust_video_player.dart:63-64`, `video_loading_indicators.dart:37,50`, `feed_post_list.dart:60`, `enhanced_feed.dart:130-134`, `optimized_video_controller_manager.dart:127-132` | open, not measured |
| 7 | risk (privacy, speed): each reel video init calls ipapi.co (the shopper's IP to a third party, up to 5 s timeout on web) and Firebase Storage `ref()` on a Supabase URL, then falls back to the original URL | `cdn_integration_service.dart:124-160`, `:185-191`, `:46-68` | open |
| 8 | bug: `RobustVideoPlayer` never reads `loadingWidget` / `errorWidget`, so the feed's localised failure surface never renders; English strings show instead, in Arabic too | params `robust_video_player.dart:23-24`; strings `:551`, `:560`, `:590`, `:601`, `:614`, `:628`, `:717`; `video_loading_indicators.dart:43`, `:131-136`; `enhanced_feed.dart:2258` (viewer hint, contains a non-ASCII bullet, and promises a double-tap reset that has no handler) | open |
| 9 | bug: like race. `likePost` does select-then-insert and does not swallow a unique violation (follow does), so a double-tap race against `likes_user_post_uniq` rolls back a like that was saved and shows an error | `like_repository.dart:24-53` vs `follow_repository.dart:70-73` | open |
| 10 | bug: reels arrows, keyboard and prefetch index `widget.posts`, while the `PageView` holds `_videoOnlyPosts` | `enhanced_feed.dart:958-966`, `:1442`, `:1536` vs `:1363` | open |
| 11 | bug: reel resume is dead: the local `videoPlaybackStateProvider` is never written | `enhanced_feed.dart:40`, `:935`, `:1147-1152` | open |
| 12 | bug: reel overlay prints a "Follow" label that is not a control (tap opens the profile by `posts.user_id`) | `enhanced_feed.dart:1892-1938` | open; ledger (M-15) |
| 13 | bug: the card meta line prints the post's raw category (English in Arabic); relative times are singular-only | `enhanced_feed.dart:403-404`, `:410-424` | open |
| 14 | bug: desktop rail avatars decode full camera photos (no `memCacheWidth`, no `remoteImageWebRender`) | `feed_desktop_page.dart:897-904` | open |
| 15 | risk: native video is not fitted: `VideoPlayer` sized to the video's pixels inside the box, no `FittedBox`, so a native texture stretches to the clamped box. Web `<video>` is 100% x 100% and letterboxes | `robust_video_player.dart:639-653`; `video_player_web-2.4.0/lib/video_player_web.dart:89-91` | not verified visually |
| 16 | risk: Top ranked refetches 50 posts on every `top_ranks` emission (`ref.watch` after an `await`), and the chip index streams every `top_ranks` row; pg_cron rewrites them every 15 min | `feed_providers.dart:132-136`, `ranking_repository.dart:20-27` | open, not measured |
| 17 | risk: feed capped at 50 newest posts, no pagination; "For you" is plain chronological | `shopping_feed_repository.dart:36`, `:69`; `feed_providers.dart:138-139` | open |
| 18 | risk: no delete or edit path for a post (`deletePost` uncalled); storage path uuid (`post_from.dart:367`) differs from `posts.id` (`shoppingfeed_pro.dart:100`) | as cited | open |
| 19 | bug: composer reads `appStoreStreamProvider` with `ref.read(...).value`; before the stream emits it throws an English "Store profile not found" into the snackbar | `post_from.dart:339`, `:360-363`, `:422` | open |
| 20 | stale comments: movers "still unapplied" (`feed_desktop_page.dart:423-425`); `top_ranks.rank` "only written by the dev writer" (`feed_providers.dart:30-35`, pg_cron writes it now); `like_provider.dart:12-14` | as cited | open |
| 21 | following and post likes have not been tested signed in (M-15) | CLAUDE.md | open, CTO |

## Where to start for common changes
- **Feed layout or a post card:** `enhanced_feed.dart` `EnhancedFeedPost` (both variants), `post_actions_row.dart`; list and empty states in `feed_post_list.dart`; check storefront's three callers.
- **Tabs or what a tab shows:** `feed_providers.dart` `feedPostsProvider`; repository queries in `shopping_feed_repository.dart`; the chips in `shopping_feed.dart` and the rail in `feed_desktop_page.dart` must stay in step.
- **Desktop rails:** `feed_desktop_page.dart` + `feed_rail_providers.dart`.
- **Likes:** `post_likes_provider.dart` (state rules) -> `like_repository.dart`; the count is the backend trigger's.
- **Follows:** `store_follows_provider.dart` -> `follow_repository.dart`; tell storefront (`store_profile_desktop_card.dart:518`).
- **Video playback on the feed:** `robust_video_player.dart` + `optimized_video_controller_manager.dart`; play/pause rules in `enhanced_feed.dart:123-157`. Reels: `EnhancedReelsFeedScreen`. Re-read the web autoplay memory note first.
- **Composer:** `post_from.dart` (UI and upload), `shoppingfeed_pro.dart` (insert); the frame parts are merchant's.
- **Rank chip on a card:** display is ranking's `store_rank_chip.dart`; the index is `storeRankIndexProvider` here.
- **Any new visible string:** ask the lead (en map, ar map, getter).
