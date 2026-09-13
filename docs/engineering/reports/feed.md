# Team `feed` -- reports

Append-only. One entry per task, newest entry at the bottom.

## 2026-09-14 -- Team formed: state of the lane
- **Built:** none -- baseline
- **Fixed:** none -- baseline
- **Planned:** (map: `docs/engineering/teams/feed.md`; issue numbers refer to its Known issues table)
  1. `bug` -- Composer false success (issue 2): await `savePost()` in `post_from.dart:405`, show the success snackbar and pop only when it returns true, keep the form on failure. Money-free, but a merchant currently believes a lost post was published.
  2. `bug` -- Reels close disposes the shared controller manager (issue 3): drop `controllerManager.dispose()` from `cleanupResources` (`enhanced_feed.dart:1321`) and release only the controllers this screen took (it already does, `:1282-1287`); same for `videoPreloader.dispose()` and `stateSyncService.dispose()`, which are singletons too.
  3. `bug` -- Reels never load the tapped video (issue 4): assign the services before `initializeInitialVideo` runs (move the service block ahead of `setupPageController`, or await `initializeServices()` inside the one post-frame callback), and set `currentVideoIndexProvider` to `_initialVideoIndex` on open.
  4. `bug` -- First on-screen video does not autoplay (issue 5, suspected): in `_attachController` re-apply the last known visibility (keep `_lastVisibleFraction` from `_onVisibilityChanged` even while the controller is null) and play if visible. Verify on the live site first.
  5. `risk` -- Video memory on budget phones (issue 6): turn off `wantKeepAlive` in `RobustVideoPlayer` and `VideoLoadingIndicator` for feed use (visibility already pauses), release the controller when a card is disposed, and preload only when the card is the one playing. Measure with the CDP probe CLAUDE.md describes before and after.
  6. `risk` -- Remove the CDN and prefetch calls from the reel path (issue 7): no ipapi.co request, no Firebase Storage lookup; the URL is already a public Supabase URL. Removes a third-party IP leak and up to 5 s of delay on web.
  7. `bug` -- Localise the video surfaces (issue 8): let `RobustVideoPlayer` honour `loadingWidget` / `errorWidget`, and move its remaining strings, the `VideoLoadingIndicator` status lines and the image viewer hint to l10n (keys under Needs from the lead). Also drop the viewer's double-tap claim or add the handler.
  8. `bug` -- Like race (issue 9): treat a unique violation in `LikeRepository.likePost` as success, as `FollowRepository.follow` does, and drop the pre-select.
  9. `bug` -- Reels index mismatch and dead resume (issues 10, 11): use `_videoOnlyPosts` in `buildArrowNavigation`, `navigateToIndex`, `prefetchNearbyVideos`; delete the never-written local `videoPlaybackStateProvider` path.
  10. `bug` -- Reel overlay "Follow" label that does nothing (issue 12): replace with `FollowStoreButton` or remove; open the store by store id like the card does.
  11. `bug` -- Arabic on the card (issue 13): meta-line category through `localizedCategoryTitle`; relative times through `_countPhrase` when the lead hands the plural keys.
  12. `bug` -- Desktop rail avatars (issue 14): `coverDecodeWidth` + `remoteImageWebRender` in `_StoreAvatar` (`feed_desktop_page.dart:897`).
  13. `bug` -- Composer store lookup (issue 19): await `appStoreStreamProvider.future` instead of reading `.value`, and use a localised message.
  14. `risk` -- Native video fit (issue 15): wrap the player in `FittedBox(fit: BoxFit.cover)` as the comment at `robust_video_player.dart:639-641` already says it does. Needs a device check.
  15. `risk` -- Top ranked refetch (issue 16): fetch posts once and sort in a derived provider over the rank index, so a ranking tick re-sorts without a network call.
  16. `risk` -- Delete the 12 dead files and the dead members listed in the map, including the two clashing `isMutedProvider` / `videoPlaybackStateProvider` copies and the Firestore-only prefetch body; fix the lower-case `../widgets/` imports (`enhanced_feed.dart:33`, `robust_video_player.dart:12`) in the same batch.
  17. `risk` -- Stale comments (issue 20).
  18. `proposed feature -- needs CTO approval` -- Feed pagination beyond the newest 50 posts (issue 17).
  19. `proposed feature -- needs CTO approval` -- Let a store owner delete (and later edit) their own post; today there is no path (issue 18). Depends on backend's RLS fix.
- **Needs from the lead:**
  - Strings (en + ar + getter) for item 7: tap-to-play title and subtitle (`robust_video_player.dart:551`, `:560`), "Video failed to load" (`:590`), "Retrying (n/m)" (`:601`, needs a count phrase), "Tap for full screen" (`:717`), "Loading video" (`:628`, or reuse `loadingOptimizedVideo`), the four rotating statuses (`video_loading_indicators.dart:131-136`), and the image viewer hint (`enhanced_feed.dart:2258`). "Retry" can reuse `retry`.
  - Plural keys for item 11 (minutes / hours / days ago through `_countPhrase`), or a go-ahead to use existing ones.
  - OWNERS: `test/post_likes_state_test.dart` has no owner; it tests `post_likes_provider.dart`, so assign it to `feed`.
  - OWNERS / carve-out: ranking asked to move `storeRankIndexProvider`, `StoreRankChipData` and `sortPostsByStoreRank` (`feed_providers.dart:16-94`, `:154-184`) to a ranking-owned file. Feed agrees for the first two; `sortPostsByStoreRank` can go with them if `feedPostsProvider` may import it.
  - OWNERS: `lib/ui/pages/profile/post.dart` (storefront) is unimported and is the only caller of our `OptimizedVideoPlayer`; delete both in one batch.
  - CLAUDE.md, "Remote photos must be decoded at their box": `media_display_widget.dart` is listed as a photo surface ("already had memCacheWidth: 800 but was still on HtmlImage"), but nothing imports it. The live post surfaces are `EnhancedFeedPost` and `ImageFullScreenViewer`; the desktop rail `_StoreAvatar` is still undecoded.
  - The uncommitted edits in `enhanced_feed.dart` and `feed_desktop_page.dart` depend on uncommitted getters in `app_localizations.dart` (`youAreOffline`, `offlineConnectMessage`, `retryConnection`, `backToFeed`, `originalAudio`, `loadingOptimizedVideo`, `videoFailedToPlay`; each key counts 4). They must be committed together.
- **Needs from other teams:**
  - backend -> new migration for `posts` RLS (issue 1): drop "Allow authenticated users to insert posts", "Allow users to update their own posts", "Allow users to delete their own posts"; recreate INSERT / UPDATE / DELETE scoped to the post's author or its store's owner (`posts.user_id` is a `users.id` UUID; `stores.owner_id` is TEXT). Same shape as the `users_select_all` hole closed on 2026-09-12. The composer inserts `user_id = auth user`, so an author check keeps it working.
  - backend -> confirm `post-media` bucket policies still match `storeId/postId/file` uploads (`20260317_create_posts_bucket.sql:11-21`: insert any authenticated, update/delete by `owner`).
  - storefront -> `store_profile_desktop_card.dart:518-560` reimplements `FollowStoreButton` on our providers; any change to `FollowAttempt` or the providers needs you. `EnhancedFeedPost`'s constructor is a contract with `profile_feed.dart`, `profile_feed_view.dart`, `store_profile_desktop_catalogue.dart`.
  - ranking -> accept the carve-out above. Until then feed keeps the index's category grouping lower-case (`feed_providers.dart:55`), matching the SQL.
  - platform -> `FirestoreService.toggleStore` (`firestore_service.dart:87-97`) wraps our `FollowRepository` and has no callers; `getPosts` (`streams_providers.dart:570`) is watched only by the dead `integrated_content_main_screen.dart`; `network_handling_service.dart:404-420` redeclares three provider names that `video_optimization_providers.dart` also declares.
  - commerce -> `change_notifiiers.dart:74` aliases our `shoppingFeedManagerProvider` as `postNotifire`, and the composer depends on your `validatorProvider`; please leave both names in place until feed moves the composer off them.
- **Needs from the CTO:**
  - Apply backend's `posts` RLS migration once written (issue 1). Until then any signed-in shopper can edit or delete any store's post.
  - Signed-in test (M-15): follow a store, reload, confirm the Following tab and the count persist and a second device sees it; like a post, reload, confirm the heart and `posts.likes_count`. Following does not go Live until this passes.
  - Decide items 18 and 19 (pagination, owner post delete).
- **Files touched:** `docs/engineering/teams/feed.md`, `docs/engineering/reports/feed.md`
- **Verified:**
  - Ran `bash tool/check_team_ownership.sh feed`: 39 files. Read in full: the feed screens, rails, providers, repositories, models, composer, `shoppingfeed_pro.dart`, all 2,357 lines of `enhanced_feed.dart`, `robust_video_player.dart`, `optimized_video_controller_manager.dart`, `video_optimization_providers.dart`. Skimmed the other video services by public API and lifecycle.
  - Import graph: grepped `import` / `export` lines for every lane basename in `lib/` and `test/`, resolved by path. 11 files have no importer; 1 is reachable only from those.
  - Provider watchers and method callers by name grep; the 30 unwatched video providers by per-name grep.
  - Traced feed -> `RobustVideoPlayer` -> manager -> preloader; traced reels init order and dispose by reading.
  - Read `visibility_detector` 0.4.0+2 (`render_visibility_detector.dart:67-81`, `:137-176`) and `video_player_web` 2.4.0 (`video_player_web.dart:89-91`) in the pub cache.
  - Migrations: `20260907_wire_post_likes.sql`, `20260908_add_store_follows.sql`, `20260314_init_schema.sql:557-566`, `20260317_add_posts_policies.sql`, `20260317_create_posts_bucket.sql`; grepped all migrations for later `posts` policies (none).
  - `git status` / `git diff`: two lane files modified (see the map header). `dart format --output=none` on `enhanced_feed.dart`, `feed_desktop_page.dart`, `post_from.dart`, `feed_providers.dart`: all parse ("Changed" means style drift only; nothing written).
  - l10n: every key the feed files use counts 4 in `app_localizations.dart`.
- **Not verified:**
  - Nothing was run: issues 3, 4, 5, 6, 15 and 16 come from reading code and package source, not from a device or the live site.
  - Whether the `posts` policies in the repo are what is applied; no anon or signed-in probe was made.
  - Following and likes signed in (M-15).
  - Visual rendering of 2a, 4d, reels and the composer; RTL layout of the reel overlay.
  - No analyze, build or test was run.

## 2026-09-14 - Fix pass batch 1: lost posts, reels closing and opening, video memory
- **Built:** none
- **Fixed:**
  - **A failed post was silently lost.** `post.savePost()` was not awaited and its `false` result was discarded, and the cached media was cleared first. The composer now awaits it; on failure it shows the existing error strings and keeps caption, media and screen. Cache clear, reset, refresh and pop run only on success. A retry reuses the already-uploaded URL, so no second copy lands in `post-media`.
  - **Closing reels disposed shared singletons.** `cleanupResources` disposed the controller manager (and every cached controller the feed underneath was using), the preloader and the state sync service. It now releases only this screen's controllers through `disposeController(index)` and disposes no singleton. Listeners are now actually removed.
  - **Reels did not load the tapped video until a swipe.** The first-video callback ran before the `late` services were assigned (swallowed `LateInitializationError`), and the index provider kept the previous visit's index. Services are now eager `final` fields, and one post-frame callback sets the index, initialises services, then loads the tapped video.
  - **Video memory on budget phones.** `RobustVideoPlayer` and `VideoLoadingIndicator` were keep-alive, so every video scrolled past stayed initialised. Both are no longer keep-alive, and the player pauses before release.
- **Planned:**
  - `bug` (found, not fixed): the preload branch hands out a disposed controller (`optimized_video_controller_manager.dart:96-99`, `enhanced_video_preloader.dart:140-150`). Needs a device check before enabling a path that has never worked.
  - `bug` prefetch, arrows and keyboard index `widget.posts` while the index is a video-only index; `bug` seek-restore reads a never-written provider.
  - `risk` the sync and network services leak one listener per register; `risk` preload churn on every visibility event.
- **Needs from the lead:** optional string `postNotPublishedRetry` to replace the composed failure message.
- **Needs from other teams:** none (storefront informed: `EnhancedFeedPost` now releases far-scrolled controllers).
- **Needs from the CTO:** none
- **Files touched:** `Widgets/Froms/post_from.dart`, `ui/categroise/views/enhanced_feed.dart`, `services/robust_video_player.dart`, `Widgets/video_loading_indicators.dart`
- **Verified:** team parse check and invisible-character scan clean; `video_player` 2.10.1 dispose/removeListener semantics read. Lead reviewed the composer and cleanup diffs and confirmed `disposeController` makes no `setState` or provider call during dispose. **Not verified:** scroll-back cost, autoplay of the tapped video on web and Android; analyze runs at batch end.
