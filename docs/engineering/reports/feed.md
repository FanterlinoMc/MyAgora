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

## 2026-09-15 — Feature 12: the feed loads beyond the newest 50
- **Built:**
  - **Keyset paging for For you and Following**, in both compositions (2a phone and 4d desktop share `FeedPostList`). `ShoppingFeedRepository.getFeedPage` and `getPostsForStoresPage` order by `created_at desc, id desc` and continue with `or=(created_at.lt."c",and(created_at.eq."c",id.lt."i"))`, so posts arriving meanwhile neither duplicate nor skip rows. The cursor (`FeedCursor`) is the last row's **raw** `created_at` string, not the parsed `DateTime`: on the web `DateTime` holds milliseconds while Postgres stores microseconds, and a rebuilt cursor would skip rows. A page shorter than its limit is the last (`FeedPage.isLastPage`). These are plain PostgREST filters, so no migration is needed and the feature works on an unmigrated database.
  - **`feedPostsProvider` is now `AsyncNotifierProvider.autoDispose.family<FeedPostsNotifier, FeedPostsState, FeedTab>`.** The first page is 50 (the same as before) and later pages are 30. Pages append de-duplicated by id. A generation counter bumped on every build and dispose drops a page that lands after a reset or dispose.
  - **List states** (`feed_post_list.dart`): the next page is requested (post-frame) when a row within 3 posts of the end, or the footer, is built. The footer row shows a spinner while a page is in flight. On failure it shows `feedLoadMoreFailed` plus Retry: the error is logged, kept on `FeedPostsState.loadMoreError`, and never swallowed. Once a later page comes back short it shows `feedEndOfFeed`. The end row is not shown when the first page is already the whole feed. Pull to refresh awaits `ref.refresh(feedPostsProvider(tab).future)` and restarts at page 1.
  - **Realtime and new posts:** Top ranked, and any tab before its first page arrives, still invalidate on a post event, as before. Once pages are loaded, page 1 is re-fetched (one request at a time, with one queued rerun, because like-count updates arrive in bursts) and merged. With one page loaded this is a plain replace, as before. Deeper in, it is the union by id re-sorted in server order, so new posts still appear on top without collapsing the pages below. Why the brief's "stays as today" had to bend here: the `likes_sync_post_count` trigger writes `posts.likes_count`, so **every like on any post is a `posts` UPDATE**, which emits `PostUpdatedEvent` and `GenericTableChangeEvent`. A literal invalidation would pull a shopper five pages deep back to 50 posts whenever anyone likes anything. How often the feed refetches is unchanged (the same events fetch the same 50 rows); only what happens to the result changed.
  - **Top ranked does not page, on purpose.** It re-sorts what it fetched by store rank, so an appended page would reorder the whole list under the shopper and restart the playing video. STATUS item 12 names only For you and Following.
  - **Videos.** Every row is keyed by post id on its outermost widget (the `Padding` in the card variant, where keying the inner widget would still match by position), with `findChildIndexCallback` over an id-to-index map built once per build. An append moves no existing row. A refresh that puts posts on top moves each row's element, with its `RobustVideoPlayer` State and controller, along with its post, and `didUpdateWidget` restarts only on a URL change, which a keyed row never gets. So the playing item is neither rebuilt from scratch nor restarted. Play-when-visible is untouched. The prefetch window is the same three URLs after the visible post, but `_onVisibilityChanged` now slices those three instead of mapping the whole, growing `allPosts` on every visibility event.
  - **How disposed controllers stay bounded as the list grows.** The bound is not the manager's cap of 5: `_disposeController` and `_cleanupOldestController` skip controllers in use. It is the ListView's built window. `RobustVideoPlayer.wantKeepAlive` is false, so a row that leaves the viewport plus cache extent is disposed, and its `dispose` releases the controller: a cached one drops to `usageCount` 0 and becomes LRU-evictable past 5 (the 1-minute timer also evicts after 2 idle minutes), and a transient one is disposed at once. The preloader holds at most 3. Live controllers are therefore the built rows, plus at most 5 idle, plus at most 3 preloaded, however many pages are loaded. Only the post models (JSON) grow with pages.
  - **Rule 11:** deleted the 12 dead files the map listed and removed their 11 `OWNERS` rows. `integrated_content_main_screen.dart` has no row of its own; the `lib/ui/categroise/` directory row covers it. Each deletion was re-proven by grepping `import`/`export`/`part` of its basename across `lib/` and `test/`. The only importer found was `video_integration_helper.dart`, imported by the dead `integrated_content_main_screen.dart`.
- **Fixed:** known issue 17 (feed capped at the newest 50, no pagination). `ShoppingFeedRepository.getPostsForStores` was removed; its only caller was `feedPostsProvider`.
  - Behaviour notes: (1) a change of the follow set now also discards the Following tab's appended pages (it restarts at page 1; the set it paged through changed). (2) A background page-1 refresh that fails after a post event is logged and keeps the list on screen, where before paging the invalidation would have replaced the list with the error state.
- **Planned:**
  - Device and web check: scroll through 3+ pages with a video playing, with a post created mid-scroll (not run).
  - **proposed — needs CTO approval:** page Top ranked server-side (rank order needs a join or an RPC on `top_ranks`), so it too goes past 50.
  - Known issue 6 remainder: the preloader is still asked on every >60% visibility event.
- **Needs from the lead:**
  - Strings (the code already calls both getters):

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `feedLoadMoreFailed` | get | Couldn't load more posts. | تعذر تحميل المزيد من المنشورات. | `lib/ui/pages/feed/feed_post_list.dart` `_FeedFooter.build` |
    | `feedEndOfFeed` | get | You've reached the end of the feed. | وصلت إلى نهاية المنشورات. | `lib/ui/pages/feed/feed_post_list.dart` `_FeedFooter.build` |

    The gate's strings check does not see `ref.l((l) => l.x)` closures ("0 uses checked"), so it did not FAIL on these two; analyze will, until they are added. Reused: `retry`, `loading` (spinner semantics). `allCaughtUp` was not reused: its Arabic `أنت متابع لكل شيء!` reads "you follow everything", which is wrong for this and brushes the M-15 following ledger (its one user is `empty_states.dart`, platform).
  - Stage the 12 deletions with the rest. Until they are staged, `check_team_ownership.sh` reports `UNOWNED: lib/Models/comment_model.dart` and `like_model.dart`, because `git ls-files -c` still lists deleted paths and those two now fall under no row. The other 10 fall under other teams' directory rows and inflate platform, backend and messaging counts.
  - `chewie` in `pubspec.yaml` now has no importer (its only user was the deleted `like_button.dart`). Removing a package is yours to decide (rule 4).
  - `CLAUDE.md` "Dead code exists…" names `integrated_content_main_screen.dart` (deleted), `viedo_reels.dart` (deleted), `media_display_widget.dart` (deleted). The memory note `web-video-autoplay-policy` describes a shadowing `isMutedProvider` in `integrated_content_main_screen.dart`, which is gone, so only the global one remains.
  - `lib/helpers/VIDEO_REELS_USAGE.md` and `lib/helpers/VIDEO_REELS_ARCHITECTURE.md` document the deleted `viedo_reels.dart` as live (no `OWNERS` scope covers `.md`); please delete them or assign them.
- **Needs from other teams:**
  - platform -> `lib/helpers/streams_providers.dart` `getPosts`: its only watcher was the deleted `integrated_content_main_screen.dart`, so it now has none. Delete it if you agree; feed would then drop the `_ref.invalidate(getPosts)` in `shoppingfeed_pro.dart`.
  - backend -> optional, not required: indexes `posts (created_at desc, id desc)` and `posts (store_id, created_at desc, id desc)` would keep keyset pages index-only as `posts` grows. The feature works without them.
- **Needs from the CTO:** none (no migration).
- **Files touched:**
  - `lib/services/supabase/database/repositories/shopping_feed_repository.dart`
  - `lib/providers/feed_providers.dart`
  - `lib/ui/pages/feed/feed_post_list.dart`
  - `lib/ui/categroise/views/enhanced_feed.dart` (prefetch window only)
  - `docs/engineering/OWNERS` (11 rows removed)
  - `docs/engineering/teams/feed.md`, `docs/engineering/reports/feed.md`
  - Deleted: `lib/Models/comment_model.dart`, `lib/Models/like_model.dart`, `lib/Widgets/like_button.dart`, `lib/Widgets/media_display_widget.dart`, `lib/helpers/viedo_reels.dart`, `lib/helpers/video_integration_helper.dart`, `lib/providers/comment_provider.dart`, `lib/providers/like_provider.dart`, `lib/services/performance_optimized_video_player.dart`, `lib/services/video_index_optimizer.dart`, `lib/ui/Notification/feed_states.dart`, `lib/ui/categroise/views/integrated_content_main_screen.dart`
- **Verified:**
  - `bash tool/team_verify.sh --team feed`:
    ```
    == lane
      ok    every file is feed's
    == parse
      ok    4 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 4/4 files add none
      ok    strings: 0 uses checked against 1552 AppLocalizations members, 0 missing
      ok    l10n: keys en 1564 -> 1568, ar 1608 -> 1612; Arabic characters 30451 -> 30620 (+169); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      FAIL  UNOWNED: lib/Models/comment_model.dart
      FAIL  UNOWNED: lib/Models/like_model.dart
      FAIL  UNOWNED: lib/Models/top_rank.dart
    ```
    The l10n line is another session's uncommitted edit to `app_localizations.dart`; feed did not touch it. The owners FAILs are unstaged-deletion artifacts: the first two are feed's deletions described above, and `lib/Models/top_rank.dart` (`git status`: ` D`) is another session's deletion, not a feed file. The checker's own awk program, fed `git ls-files -co` minus `git ls-files --deleted` (the tree once staged), exits 0: feed 31 files, no UNOWNED, no MATCHES NOTHING.
  - Package source: riverpod 2.6.1, where `AsyncNotifierProvider.autoDispose.family` is `call<NotifierT extends AutoDisposeFamilyAsyncNotifier<T, Arg>, T, Arg>`. postgrest 2.6.0, where `order` appends a second column to the same `order` param and `or` wraps the filter in `(...)` and goes through `Uri.replace(queryParameters:)`. A standalone `dart run` probe in a temp dir (no Flutter, nothing in the repo) of `Uri.replace(queryParameters:)` with the exact filter string printed `...123456%2B00%3A00%22...`, so the timestamp's `+` reaches PostgREST as `%2B`, not as a space.
  - Schema `20260314_init_schema.sql`: `posts.id UUID`, `created_at TIMESTAMPTZ NOT NULL`, so there are no null cursors, and Dart's lowercase-hex `compareTo` matches Postgres uuid order.
- **Not verified:** no analyze, so the new notifier, `ref.refresh(...future)` and the repository builder types are unchecked. The keyset request was not sent to the live PostgREST: if a later page repeats page 1 or comes back empty too early, suspect the `or` filter (quoting or the `+00:00` suffix) before the paging logic. Footer rendering, RTL and the footer under the 4d card column were not seen. That the playing video survives an append or a prepend on a device, and scroll-offset jumps when posts land on top (unchanged from before), were not checked. Following was not tested signed in (M-15).

## 2026-09-15 — Feature 13: owners delete and edit their own posts
- **Built:**
  - **The menu.** A three-dot `PopupMenuButton` (Edit caption, Delete) in `EnhancedFeedPost._buildHeader` (`enhanced_feed.dart`), shown only when `ownedStoreIdProvider == post.storeId`. It sits in the follow button's slot, at 40 wide, because following your own store means nothing and the header's fit arithmetic below 340 has no room for a fourth fixed child. Non-owners see the header exactly as before. Because every post surface draws `EnhancedFeedPost`, the menu appears on the phone feed (2a), the desktop feed (4d) and the storefront's post lists (`profile_feed_view.dart`, `store_profile_desktop_catalogue.dart`, `profile_feed.dart`) with no storefront edit. **There is no post detail page** (no `/post/:id` route, see `sharePost`), so none carries it. The reels screen and `ImageFullScreenViewer` are pushed viewers over a snapshot list and were left without it.
  - **Ownership, with no fetch per card.** `ownedStoreIdProvider` (`feed_providers.dart`) selects the store id out of accounts' existing `appStoreStreamProvider`, which streams the `stores` row whose `owner_id` is the signed-in uid (the same test the RLS policies apply). Watched as a `String?`, because `DocumentSnapshot` has no `==`. That provider keeps an owner's first store only, so posts of a second store get no menu.
  - **Delete.** Confirm dialog (`deletePost` title, `postDeleteConfirmBody`, `cancel` / `delete`) -> `PostOwnerActions.deletePost` (`shoppingfeed_pro.dart`) -> `ShoppingFeedRepository.deleteOwnPost`: `delete().eq('id').select('id')`, and an empty result throws `PostWriteRefused`. Only after the row delete succeeds: `FeedPostsNotifier.removePost` on every alive tab (`ref.exists`), with no reset to page 1; `invalidate(getStorePostsFamily)` and `getUserPost` for the storefront lists (these keep their data while refetching); the video's preloaded controller is released (`EnhancedVideoPreloader.removePreloadedController`, safe because the manager removes a controller from the preloader when it takes one); then unawaited `removePostMedia`. The removed row unmounts its card, and `RobustVideoPlayer.dispose` pauses the controller and releases it. On failure, the menu shows `postDeleteFailed` and the post stays; the error is logged. A progress indicator replaces the menu while a delete is in flight.
  - **Storage.** The object path cannot be built from the row: the composer uploads to `<storeId>/<its own uuid>/<ms>_<name>`, and `posts.id` is a different uuid (known issue 18). So `removePostMedia` reads each photo URL and the video URL back. A URL qualifies when it starts with this project's public prefix for a `postMediaBuckets` bucket (taken from `getPublicUrl('x')` minus the `x`), and the object is then percent-decoded and must sit under the post's `store_id` folder. Only such objects are removed, grouped per bucket. The store-folder check matters before migration 5: init's "Authenticated Delete" lets any signed-in account delete any object, and a post row pointing at another store's file must not become a way to delete it. Storage answers a refused or missing path with a shorter list, not an error (`storage_client-2.4.1` `remove`), so the count is compared and a shortfall is logged. Nothing is shown to the owner, because the post is already gone.
  - **Edit caption.** `_CaptionEditDialog` opens prefilled with the current caption. It applies the composer's only rule, at least 4 trimmed characters (`ValidatorProvider._minLength` via `validateDescription`; message `pleaseEnterDescription`). The composer has no maximum, so this has none. The rule is repeated in the dialog, not called, because `validatorProvider`'s `description` state is shared with the product forms. Unchanged text closes the dialog with no write. Save -> `PostOwnerActions.updateCaption` (normalised with `TextNormalizer.normalizeForStorage`, as the composer does) -> `updatePostCaption`: `update({'content': …}).eq('id').select()`, where 0 rows throws `PostWriteRefused` and the saved row is returned. It then calls `replacePost` on every alive tab: same index, same row key, so no refetch and no video restart. Then comes the storefront refetch, and `postCaptionSaved` after the dialog closes. A failure is shown inline (`postCaptionSaveFailed`), with the typed text kept for a retry. The dialog cannot be dismissed by tapping outside.
  - **Realtime.** The channel `public-db-changes` (`supabase_realtime_service.dart`) listens to `posts` **unfiltered**, so DELETE does arrive, but with the primary key only. Because a filtered channel would not deliver it, the local removal does not depend on it. `FeedPostsNotifier` now handles only `GenericTableChangeEvent('posts')`. Each realtime payload is also emitted as `PostCreatedEvent` / `PostUpdatedEvent`, and reacting to both fetched twice.
    - `delete` -> `removePost(id)`. This is idempotent, so the echo of the owner's own delete is a no-op.
    - `update` with a whole row -> `replacePost(fromMap(record))` in place, with no fetch. It replaces by id, so nothing is duplicated, and a post not loaded in that tab is ignored.
    - An insert, or an unusable payload, takes the previous refresh path.
    - `mergeFirstPage` alone could never remove a post deeper than page 1 (it unions by id), which is why removal is explicit. Every build, appended page and merged refresh is also filtered through a per-notifier `_deletedIds` (kept across `invalidateSelf` rebuilds, not across an autoDispose teardown, by which time the row is gone from the database anyway), so a request already in flight cannot restore a deleted post.
  - **Behaviour change:** a like on any post (the trigger's `posts` UPDATE) now updates that post in place from the realtime row instead of refetching page 1, and Top ranked no longer invalidates on an update or a delete.
- **Fixed:** known issue 18 (no delete or edit path for a post).
- **Planned:**
  - Signed-in run of feature 13 on web and a phone, with the steps below. None has been run.
    - Delete a photo post and a video post, one of them while its video plays, deep in page 2.
    - Confirm the files are gone from `post-media`.
    - Edit a caption while a video plays.
    - Delete and edit from a second session, to see the realtime path.
  - Once migrations 4 and 5 are applied, probe with a non-owner account: the menu is hidden, and a crafted delete must return 0 rows, which surfaces as `postDeleteFailed`.
  - **proposed — needs CTO approval:** remove orphaned `post-media` files (posts deleted before this change, and uploads whose save failed), as a one-off storage sweep.
- **Needs from the lead:**
  - Strings (the code already calls all six; they are the gate's six FAILs):

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `postEditCaption` | get | Edit caption | تعديل الوصف | `lib/ui/categroise/views/enhanced_feed.dart` `_PostOwnerMenuState.build` (menu item, dialog title) |
    | `postDeleteConfirmBody` | get | This removes the post and its photo or video from your store and the feed. It can't be undone. | سيُحذف المنشور وصورته أو الفيديو الخاص به من متجرك ومن الموجز. لا يمكن التراجع عن ذلك. | `enhanced_feed.dart` `_PostOwnerMenuState.build` (delete confirm dialog) |
    | `postDeleted` | get | Post deleted | تم حذف المنشور | `enhanced_feed.dart` `_PostOwnerMenuState.build` (snackbar) |
    | `postDeleteFailed` | get | Couldn't delete the post. Try again. | تعذّر حذف المنشور. حاول مرة أخرى. | `enhanced_feed.dart` `_PostOwnerMenuState.build` (snackbar) |
    | `postCaptionSaved` | get | Caption saved | تم حفظ الوصف | `enhanced_feed.dart` `_PostOwnerMenuState.build` (snackbar) |
    | `postCaptionSaveFailed` | get | Couldn't save the caption. Try again. | تعذّر حفظ الوصف. حاول مرة أخرى. | `enhanced_feed.dart` `_PostOwnerMenuState.build` (inline dialog error) |

    Reused, each confirmed in both maps: `moreOptions` (menu tooltip), `delete`, `deletePost` (dialog title), `cancel`, `save`, `pleaseEnterDescription` (the composer's own message for the same rule). `editPost` was not used: the menu edits only the caption.
  - No shared-file, token, route or `OWNERS` change (no new file).
- **Needs from other teams:**
  - platform -> `lib/helpers/streams_providers.dart` `getStorePostsFamily` / `getUserPost`: optional. Their rows are not keyed by post id, so after a delete the rows below the deleted one are matched by position and their video players restart. Keying each row `ValueKey(post.id)` (storefront's `profile_feed_view.dart`, `store_profile_desktop_catalogue.dart`, `profile/profile_feed.dart`) would fix that. The owner's edit does not reorder, so an edit causes no restart there.
  - accounts -> `lib/providers/auth_provider.dart` `appStoreStreamProvider`: note only. It is now watched by every post card (one shared subscription), so a signed-in shopper also opens its `stores` stream. It returns the owner's first store only.
- **Needs from the CTO:** apply migrations 4 (`20260914_scope_post_writes.sql`) and 5 (`20260914_scope_storage_objects.sql`) as already listed. The feature does not need them to work: they only take away other accounts' ability to do the same. The policy lines:
  - **Posts, after migration 4:**
    - update: `posts_update_author_or_store_owner`, `20260914_scope_post_writes.sql:67-83` (USING and WITH CHECK: `auth.uid() = user_id OR store_id IN (stores where owner_id = auth.uid()::text)`)
    - delete: `posts_delete_author_or_store_owner`, `:85-95`
  - **Storage, after migration 5:** `post_media_update_store_owner`, `20260914_scope_storage_objects.sql:155-177`, and `post_media_delete_store_owner`, `:179-192` (`owner = auth.uid()` OR first folder in the caller's stores; the composer's `<storeId>/…` path matches the second leg).
  - **Before the migrations:** posts update and delete `USING (true)` TO authenticated (`20260317_add_posts_policies.sql:23-33`), and storage "Authenticated Update/Delete" with no bucket condition (`20260314_init_schema.sql:670-676`), alongside the post-media owner policies (`20260317_create_posts_bucket.sql:15-21`). So before the migrations, an owner's delete and edit **succeed with 1 row**: no 42501 and no silent 0 rows. After them, a non-owner's attempt affects 0 rows, with no error, because row security filters an UPDATE or DELETE rather than rejecting it. The `.select()` result catches that, and the app shows a failure.
- **Files touched:**
  - `lib/services/supabase/database/repositories/shopping_feed_repository.dart`: `deleteOwnPost`, `updatePostCaption`, `removePostMedia`, `_postMediaObject`, `PostWriteRefused`. Removed the uncalled `deletePost`, whose `SupabaseDBService.delete` could not see 0 rows, and the dead `_fromMap` and `_getPostData`.
  - `lib/providers/feed_providers.dart`: `ownedStoreIdProvider`, `FeedPostsState.withoutPosts` / `withPost`, `FeedPostsNotifier.removePost` / `replacePost` / `_onPostRowEvent` / `_replaceFromRecord`, and `_deletedIds` filtering.
  - `lib/providers/shoppingfeed_pro.dart`: `PostOwnerActions`, `postOwnerActionsProvider`. The file was also edited on disk mid-task by another session, which removed the `getPosts` invalidation; that edit was kept.
  - `lib/ui/categroise/views/enhanced_feed.dart`: header swap, `_OwnerPostAction`, `_OwnerMenuCopy`, `_PostOwnerMenu`, `_OwnerMenuRow`, `_CaptionEditDialog`.
  - `docs/engineering/teams/feed.md`, `docs/engineering/reports/feed.md`
  - Deleted: none. Rule 11 has nothing to act on, because the map lists no whole dead file in this area; the 12 were deleted in feature 12.
- **Verified:**
  - `bash tool/team_verify.sh --team feed lib/providers/feed_providers.dart lib/providers/shoppingfeed_pro.dart lib/services/supabase/database/repositories/shopping_feed_repository.dart lib/ui/categroise/views/enhanced_feed.dart`:
    ```
    == lane
      ok    every file is feed's
    == parse
      ok    4 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 4/4 files add none
      FAIL  missing string getter `postCaptionSaveFailed`, used at lib/ui/categroise/views/enhanced_feed.dart:789
      FAIL  missing string getter `postCaptionSaved`, used at lib/ui/categroise/views/enhanced_feed.dart:788
      FAIL  missing string getter `postDeleteConfirmBody`, used at lib/ui/categroise/views/enhanced_feed.dart:783
      FAIL  missing string getter `postDeleteFailed`, used at lib/ui/categroise/views/enhanced_feed.dart:787
      FAIL  missing string getter `postDeleted`, used at lib/ui/categroise/views/enhanced_feed.dart:786
      FAIL  missing string getter `postEditCaption`, used at lib/ui/categroise/views/enhanced_feed.dart:780
      ok    strings: 12 uses checked against 1562 AppLocalizations members, 6 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    462  total
    FAIL
    ```
    The six FAILs are exactly the six strings requested above.
  - **Package source:**
    - `storage_client-2.4.1`: `remove(List<String>)` returns `Future<List<FileObject>>` built from the response list, and `getPublicUrl` is `Uri.parse('$url/object/public/$bucketId/$path')`, so the `x`-probe prefix is exact.
    - `riverpod-2.6.1`: `Ref.exists(ProviderBase)` exists.
    - `postgrest-2.6.0`: `select()` on a filter builder returns `PostgrestTransformBuilder<PostgrestList>`, so `rows.isEmpty` is typed.
    - Manager `getController` removes a preloaded controller from the preloader before using it (`optimized_video_controller_manager.dart:96-99`).
- **Not verified:**
  - No analyze, so types and imports are unchecked. The likeliest spots are the new imports in `enhanced_feed.dart` (feed_providers, shoppingfeed_pro, language_provider, app_localizations, text_normalizer) and `feed_providers.dart` -> `auth_provider.dart`.
  - Nothing was run signed in, including:
    - that `delete().select('id')` returns the row under the live policies
    - that realtime `update` rows parse (`created_at` format)
    - that storage removal succeeds for real uploaded paths
  - Not seen at all: the menu's rendering and position in RTL, the header below 340, the dialogs on a phone keyboard, and whether a playing video survives an in-place caption replace on a device.
  - Known limit, not a defect: a legacy post whose `posts.store_id` holds something other than its store's id (for example the owner id that `getStorePostsFamily`'s `(storeId, ownerId)` key and `_postStoreTarget` tolerate) does not match `ownedStoreIdProvider` and shows no menu. Its files would also fail the store-folder check, so they would be kept and logged.
  - Realtime payload facts from `realtime_client-2.7.0` `types.dart`: `PostgresChangeEvent` is `all, insert, update, delete`, so `eventType.name` is exactly `'delete'` / `'update'`. `oldRecord` is `payload['old']`. That a DELETE's old record carries the primary key under the default replica identity is Supabase's documented behaviour and was not observed here. If `id` were missing, the event would fall back to the page-1 refresh, and a post deleted in another session would then stay below page 1 until pull to refresh. The owner's own delete is unaffected, because it is local.

## 2026-09-17 — Wave B: server-side paging for the Top ranked feed tab
- **Built:** Top ranked now pages like the other tabs, with no migration.
  - `shopping_feed_repository.dart`: `TopRankedPlan`, `TopRankedPosition`, `TopRankedPage`, `getTopRankedPlan`, `getTopRankedPage`.
    - The plan is the order the tab walks. It has one step per store on the `All` board (`top_ranks` `category = 'All'`, ordered `ranking_score desc nulls last, store_id`). That is the exact `ROW_NUMBER()` that `ranking_rerank` writes into `rank`, so the order is right even where `rank` is still 0. After the board come the other stores the client can read (sorted ids, 100 per step), newest first, the way unranked stores sat last before. The tail has no `is_active` filter, so posts from inactive stores can appear at the end. The old `getFeedPosts()` did not filter them either.
    - Each page reads the steps in order, newest first inside each store, through the existing `getPostsForStoresPage` keyset. Stores not started yet are fetched 32 at a time. The group doubles after a short result, up to 64, and halves after a full one, down to 8. A result shorter than the limit holds all of that group's posts, so it is kept whole and stable-sorted by plan position, with the server's order kept inside each store. A full result keeps only the first store's rows, and that store then continues alone from the group's cursor. A page stops at the limit, or after 8 requests once it holds a post. An empty page never stops early, so the "no posts" state cannot show while posts exist further down.
  - `feed_providers.dart`:
    - The Top ranked build freezes the plan in `_rankedPlan`, then loads `firstRankedPage`. `loadMore` appends with `appendRankedPage`, and `hasMore` comes from the walk position, not the row count.
    - `FeedPostsState` gained `rankedAt`, carried through every copy.
    - The footer (loading, retry, end), de-duplication by id, keyed rows and `removePost` / `replacePost` are unchanged and work on this tab.
    - If the board can't be read or is empty, the tab pages newest first like For you instead of showing nothing.
- **Fixed:**
  - An appended page can no longer reorder loaded rows. The old tab sorted 50 posts by rank on the client, so it could not page. Now pages arrive already in the frozen order and are never re-sorted.
  - The Top ranked build no longer watches `storeRankIndexProvider`. It used to reload the tab on every `top_ranks` write (known issue 16), which with paging would also have reset the pages and restarted the playing video. A rank change now applies on pull to refresh or retry.
  - Post events on this tab never go through `mergeFirstPage`, which re-sorts newest first:
    - With one page loaded, an insert reloads that page in the same plan order (`_keepRankedPlanOnce`). `StoreCreatedEvent` takes a fresh plan.
    - With more pages loaded, the change is logged and appears on refresh.
    - Deletes and edits still apply in place.
  - Deleted the unused `sortPostsByStoreRank`, which had no callers in `lib/` or `test/`.
- **Planned:**
  - Run the tab on a device: scroll past page 1 while a video plays, then pull to refresh.
  - Optional later, **proposed — needs CTO approval**: a `feed_top_ranked_page` RPC would do the walk in one request per page. It is not needed for correctness (see below).
- **Needs from the lead:** none. No strings: the list's footer strings (`feedLoadMoreFailed`, `retry`, `feedEndOfFeed`) are reused, and `feed_post_list.dart` changed only in a comment.
- **Needs from other teams:**
  - ranking → `docs/engineering/teams/ranking.md` line 5 (and the OWNERS suggestion in `reports/ranking.md`): drop `sortPostsByStoreRank` from the code deferred to move. It was deleted today, and only `storeRankIndexProvider` and `StoreRankChipData` are left to move.
  - ranking → `feed_providers.dart` `storeRankIndexProvider` (still ours until it moves). The chip works out rank from score with no `store_id` tie-break, so between stores with equal scores a chip number can differ from the tab order and from `top_ranks.rank`. Worth reading `rank`, or adding the tie-break, when it moves.
- **Needs from the CTO:** none. No migration.
- **Files touched:**
  - `lib/services/supabase/database/repositories/shopping_feed_repository.dart`
  - `lib/providers/feed_providers.dart`
  - `lib/ui/pages/feed/feed_post_list.dart` (comment only)
  - `docs/engineering/teams/feed.md`, `docs/engineering/reports/feed.md`
  - Deleted files: none
- **Verified:**
  - `bash tool/team_verify.sh --team feed lib/providers/feed_providers.dart lib/services/supabase/database/repositories/shopping_feed_repository.dart lib/ui/pages/feed/feed_post_list.dart`:
    ```
    == lane
      ok    every file is feed's
    == parse
      ok    3 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 3/3 files add none
      ok    strings: 0 uses checked against 1608 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    399  total
    PASS
    ```
  - `postgrest-2.6.0` `order` defaults to `ascending: false`, so both orders pass it explicitly.
  - The plan order was checked against `ranking_rerank` in `20260916_live_ranking_trigger.sql`. `ranking_upsert_stores` gives every active store an `All` row, so the tail after the board is inactive stores and stores not scored yet.
- **Not verified:**
  - No analyze, so types are unchecked. Nothing was run on a device or against the live database.
  - Known limits:
    - Posts with a null `store_id` are not on Top ranked.
    - A store created after the plan was frozen shows only after refresh, unless a `StoreCreatedEvent` arrives while one page is loaded.
    - The plan reads at most 1000 board rows and 1000 stores (PostgREST max rows).
    - A tail step's `in` list is at most 100 ids.
  - Request cost, not measured:
    - The first page has no request cap while it is still empty. It has to be uncapped, because `feed_post_list.dart` shows the empty state and builds no footer when there are no posts. On a board of N stores that mostly have no posts, it costs about N/64 round trips, after ramping up from 32 (~300 ms each from Egypt), where the tab used to cost one request.
    - Once a page holds a post it stops after 8 requests. Stores with many posts each can force full-group fallbacks, which throw away rows.

## 2026-09-17 — Fix pass C: video listener leaks, the disposed preloaded controller, rank chip order
- **Built:** none (fixes only).
- **Fixed:**
  - **Listener leak on every reels visit (STATUS §3).** It had three causes:
    - `VideoStateSyncService.registerController` and `NetworkHandlingService.registerController` each added an anonymous closure to the controller, and `unregisterController` never removed it. The manager hands those cached controllers on to the feed, so one listener per video stayed on them for good, and piled up with each visit.
      - Each service now keeps the listener together with the controller it was added to (`_attachedListeners`).
      - Registering the same controller under the same id again adds nothing.
      - A reused id (`video_<index>`) with a new controller first detaches from the old one.
      - `unregisterController`, `clearAllState` and `NetworkHandlingService.dispose` remove the listener.
    - `NetworkHandlingService.initialize` runs at app start (`main.dart`) and again on every reels visit. Each run added one more `onConnectivityChanged` subscription and, off web, one more 15-second quality timer. It now cancels the old ones before starting.
    - The reels `initOptimizedController` `catch` released the controller but did not unregister it from either service or remove the screen's own listener. It now does all three.
  - **The preload path handed out a disposed controller (STATUS §3).** This is proven from the code: it happens every time, not only in a race, so no device check was needed before fixing it.
    - `OptimizedVideoControllerManager.getController` called `_preloader.removePreloadedController(url)`, which **disposes** the controller, and then set the volume on that same instance, started it and returned it.
    - In `video_player` 2.10.1, `dispose()` leaves `value` alone, so `value.isInitialized` stays true. `setVolume` and `play` return quietly on a disposed controller, and `RobustVideoPlayer` skips `initialize()` because the controller reads as initialised. The result: a preloaded video reached its `VideoPlayer` dead, with no error.
    - The preloader runs from feed cards (`EnhancedFeedPost._onVisibilityChanged` preloads the next 3), so feed cards were hit as well as reels.
    - The fix:
      - The new `EnhancedVideoPreloader.takePreloadedController` removes the controller from the preloader without disposing it, and the manager uses it.
      - `setLooping(looping)` is now applied on that path. The preloader always looped, and the caller's `looping` was ignored.
      - An idle cached controller for the URL is reused first, and a redundant preload of that URL is then disposed, so it cannot hold one of the preloader's 3 slots for good. A preloaded controller becomes the cached entry only when none exists; when the cached one is on screen, it is used as the concurrent copy and not tracked, so its release disposes it. A cached entry is never overwritten, which used to orphan it.
      - The wrapper is registered before any await.
    - Defensive guards:
      - `VideoControllerWrapper.disposed` is set by `_disposeController` and `clearAll`, and `getController` drops a wrapper marked disposed instead of returning it. Today a disposed wrapper is always removed from the map first, so this is a backstop.
      - `releaseController` never lets the usage count go below 0. A negative count would let an on-screen controller be handed out twice, or evicted.
      - `_disposeController` now also disposes a controller that never initialised. It used to drop it from the maps without disposing it, which leaked it.
      - A preload that finishes after `clearAll`, or for a URL that is already cached, is disposed rather than cached.
    - Adjacent leak on the same path, also proven from the code: `RobustVideoPlayer._initializePlayer` stored the manager's controller after the await without checking `mounted`. A card that scrolled away, or got a new URL, while the controller loaded kept it: its usage count stayed at 1, so it could never be evicted, and with autoPlay it could play with nothing on screen. It now pauses and releases the controller and returns.
  - **Rank chip vs board order (Wave B follow-up).** `storeRankIndexProvider` now maps its rows through the pure top-level `buildStoreRankIndex`:
    - A category group uses the stored `top_ranks.rank` when its ranks are exactly 1..n, each once.
    - Otherwise the whole group is ranked by `ranking_score` desc nulls last, then lower-cased `store_id`. That is the `ROW_NUMBER()` order in `ranking_rerank` (`20260916_live_ranking_trigger.sql`) and the Top ranked plan's order. Otherwise means rows still at 0, a gap left by a deleted store, or a realtime update caught half way through a re-rank.
    - Stored and derived ranks are never mixed within a group.
    - It is the same single subscription and the same `.select` watcher in `store_rank_chip.dart`, with no new query. The Top ranked tab still does not watch it, so a `top_ranks` write never reloads the tab.
    - The provider comment that said `rank` is "dev-only … stale or zero" is rewritten (known issue 20).
- **Planned:**
  - Device test for the CTO, on Android and in a phone browser:
    1. Scroll the feed slowly past 4+ video posts. Each preloaded video (the 2nd–4th after the one playing) should play when it scrolls into view, not stay black or frozen.
    2. Open reels from a video, swipe 3 videos, close, and repeat 5 times. Playback on the feed behind should stay smooth. In a debug build, `NetworkHandlingService`'s connectivity logs should print once per change, not once per visit.
    3. Fling the feed quickly past many videos, then stop. No audio from an off-screen video.
  - Still open, not touched: `RobustVideoPlayer` can reuse a cached controller that errored (`hasError`). The manager does not check it.
- **Needs from the lead:** none. No strings.
- **Needs from other teams:** ranking → when `storeRankIndexProvider` / `StoreRankChipData` move to ranking, take `buildStoreRankIndex` and `_compareBoardOrder` with them. `ranking_rerank`'s ORDER BY and `_compareBoardOrder` must change together.
- **Needs from the CTO:** the device test above. No migration.
- **Files touched:**
  - `lib/services/video_state_sync_service.dart`
  - `lib/services/network_handling_service.dart`
  - `lib/services/optimized_video_controller_manager.dart`
  - `lib/services/enhanced_video_preloader.dart`
  - `lib/services/robust_video_player.dart`
  - `lib/ui/categroise/views/enhanced_feed.dart` (the reels `initOptimizedController` catch only)
  - `lib/providers/feed_providers.dart` (`storeRankIndexProvider`, `buildStoreRankIndex`, `_compareBoardOrder`)
  - `docs/engineering/teams/feed.md`, `docs/engineering/reports/feed.md`
  - Deleted files: none. The map lists no whole dead file in this area.
- **Verified:**
  - `bash tool/team_verify.sh --team feed lib/providers/feed_providers.dart lib/services/enhanced_video_preloader.dart lib/services/network_handling_service.dart lib/services/optimized_video_controller_manager.dart lib/services/video_state_sync_service.dart lib/services/robust_video_player.dart lib/ui/categroise/views/enhanced_feed.dart`:
    ```
    == lane
      ok    every file is feed's
    == parse
      ok    7 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      ok    strings: 12 uses checked against 1620 AppLocalizations members, 0 missing
      ok    l10n: keys en 1637 -> 1640, ar 1681 -> 1684; Arabic characters 32554 -> 32633 (+79); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    394  total
    PASS
    ```
    The l10n line comes from other batches' uncommitted strings in `app_localizations.dart`: it moved between two runs of this gate while this task was working. This task did not touch that file.
  - `buildStoreRankIndex` and `_compareBoardOrder` were copied out of the edited file and run with `dart run` in a temp dir. 12 of 12 cases passed:
    - equal scores ordered by `store_id`, with an upper-case id lower-cased
    - a score of 0 before a null score
    - a stored 1..n permutation used as stored
    - stored and 0 ranks mixed in one group, derived for the whole group
    - duplicate stored ranks, derived
    - a gap, derived
    - a category rank beating the `All` rank
    - an empty `store_id` skipped
  - Package source, `video_player-2.10.1/lib/video_player.dart`: `dispose()` (:563-578) does not reset `value`; `setVolume`, `play` and `pause` return early on `_isDisposedOrNotInitialized`; `removeListener` (:815-818) is a no-op once disposed. The Dart SDK constraint is `>=3.0.0`, so the record type in `NetworkHandlingService` is allowed.
  - Grep: `registerController` / `unregisterController` are called only from `enhanced_feed.dart`. `storeRankIndexProvider`'s only watcher is `Widgets/store_rank_chip.dart:45`. Nothing calls `OptimizedVideoControllerManager.dispose` / `clearAll`.
- **Not verified:**
  - No analyze, so types and imports are unchecked.
  - Nothing was run on a device or in a browser: preloaded playback, reels open and close, fast flings.
  - The listener fix was checked by reading the code only. Listener counts were not measured.

## 2026-09-17 — Fix pass D: a video that failed once is no longer broken for the session
- **Built:** none
- **Fixed:**
  - `OptimizedVideoControllerManager.getController` handed out a cached controller whose `value.hasError` was true, so a video that failed once (a network blip) stayed broken until reload. Cause: the only hand-out check was the `disposed` flag. Now a real playback failure (`_hasPlaybackFailure`: `hasError`, excluding the web autoplay rejection, which video_player_web latches on a healthy controller) is checked once per call: an unused cached entry (usage 0) is disposed through `_disposeController` and dropped, then a preload is taken or a new controller created; an in-use one is left to its player and the request falls through to the existing on-screen path (an untracked preload or a transient copy). A taken preload with an error is disposed and never returned. Nothing is re-checked after creating, so a controller that fails again is returned as-is and the player's error UI and Retry take over, no loop.
  - `RobustVideoPlayer` Retry button: it called `_initializePlayer` while still holding the failed controller, never releasing it. Its cached entry stayed at usage 1 for good, so the manager could not replace it (the request always got a transient) and the old controller leaked. `_initializePlayer` now releases and unlistens a held controller first (a no-op from `initState` and the URL-change path, which hold none), so Retry gets a fresh cached controller. The automatic retries (`_initializePlayerWithFallback`) already release and create a fresh controller outside the manager; unchanged.
- **Planned:** none new; known issues 5, 6, 8 and 15 in the map remain open
- **Needs from the lead:** none
- **Needs from other teams:** none
- **Needs from the CTO:** none
- **Files touched:** `lib/services/optimized_video_controller_manager.dart`, `lib/services/robust_video_player.dart`, `docs/engineering/teams/feed.md`, `docs/engineering/reports/feed.md`
- **Verified:** `bash tool/team_verify.sh --team feed lib/services/optimized_video_controller_manager.dart lib/services/robust_video_player.dart docs/engineering/teams/feed.md`:
  ```
  ok    every file is feed's
  ok    2 Dart file(s) parse
  ok    invisible characters: 3/3 files add none
  ok    strings: 0 uses checked against 1620 AppLocalizations members, 0 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    394  total
  PASS
  ```
- **Not verified:** not run. No analyze, build or device test: a real network failure, the Retry button, and a failed preload were not reproduced. Whether a failed web `<video>` ever reports a non-autoplay error that recovers by itself (which this now replaces) is not measured.

## 2026-11-22 — Redesign screens pass
- **Built:** the Feed (2a phone, 4d desktop), the post card, and the composer's and owner menu's own colours, restyled to the redesign. Colours come from theme roles, cards are flat with 1px `outlineVariant` rules, and no card carries a filled plum button. The live layout, element order and every working feature are kept: likes, Follow, the Following tab, the bell, search, and the owner menu.
  - Tabs (`shopping_feed.dart` `_TabChip`; desktop `_RailNavItem`). The tab chips are pills on the card surface. The selected tab is `primaryContainer` with a `primary` rule and a semibold `primary` label. Chips are at least 44 tall and the strip is 52.
  - Tabs kept: For you · Following · Top ranked. **This is a call for the lead.** The brief says "For you · Top ranked, if the live feed has equivalent modes". Read literally, that means two tabs, since both modes exist. I kept Following because the prototype dropped it only along with Follow, Follow stays (CTO, today), and brief rule 2 says remove no working feature. Without the tab, Follow would only fill the desktop rail. Dropping it is a one-line change in `_FeedTabs` (`shopping_feed.dart`) and in `_FeedLeftRail` (`feed_desktop_page.dart`). Following copy is unchanged (M-15).
  - Post card, phone and desktop (`enhanced_feed.dart` `EnhancedFeedPost`):
    - **How it earned its place ›.** New `_HowEarnedLink` under the business line. It opens `/store/<storeId>/reviews`, the spec 2c score page. It appears only when `storeRankIndexProvider` holds the store, the same condition that shows the rank chip, and it reads from that one subscription.
    - **Avatar fallback.** When the store has no photo, the avatar is now the store's initial on its category tint (`categoryTintOf`).
    - **Category in the meta line.** It now goes through `localizedCategoryTitle` (known issue 13, half fixed).
    - **Colour swaps.** The stream divider is `outlineVariant`; it was the dark `hairline` and was all but invisible on the light page. Media, failure and offline placeholders are `surfaceContainer`. The duration chip is `inverseSurface`/`onInverseSurface`, the prototype's ink pill. Caption text is `onSurface`, and "more" is a semibold, underlined `primary` link.
  - Actions row (`post_actions_row.dart`, rewritten), in this order:
    - The heart and its count stay. Liked is `primary`, replacing the raw `0xFFE53935`.
    - **Share** is a quiet button with the word.
    - **Chat** is new. It goes through storefront's `openStoreChat`, so the feed opens the same room the store page does, and a signed-out tap goes to sign-in. It is hidden on the owner's own post and on a post with no store id.
    - **See what it offers** is an outlined secondary button that replaces the filled "Shop this post". It opens the same `/p/<storeId>`.
    - Layout: one line at 480 px and wider (the desktop card, offer at the end). Narrower, the row wraps, so no label ellipsizes or overflows on a 320 phone or in Arabic.
    - New param `showChat` (default true).
    - Share, Chat, the offer button and the how-earned link each carry their tap in `Semantics(onTap:)`, so screen readers can activate them.
  - Desktop rails (`feed_desktop_page.dart`):
    - `_RailPanel` is a `surfaceContainerLow` card, r16, `outlineVariant`.
    - `_StoreAvatar` falls back to a monogram on the category tint. It now decodes at the box (`coverDecodeWidth` + `remoteImageWebRender`), which fixes known issue 14.
    - `_RankTransition` is coloured `secondary`/`error`. Its old movement constants are illegible on light. It sits behind the monthly-movers flag, which is off.
  - `FollowStoreButton` is restyled: Follow is an outlined pill with a `primary` label; Following is a quiet `surfaceContainer` pill. Its behaviour is unchanged.
  - The unread dot (`feed_icon_button.dart`) is `primary`.
  - Composer (`post_from.dart`): the media panel's ready border is `primary`. It was `AgoraTokens.accent`, a pale pink on light. The frame and button are merchant's.
  - Caption dialog: Save is the theme's primary/onPrimary. In the Following empty state, the CTA is now the theme's primary (it was `accent`/`onAccent`).
  - Reels and image viewer, which are drawn on black in both themes:
    - The reel heart was `onSurface`, so it vanished in light. It is now white, and `accent` when liked.
    - The viewer's raw red heart and the offline `Colors.blue` button are now `accent`/`onAccent`.
- **Fixed:** the stream divider and the reel heart were invisible in the light theme, because dark-signage constants were used on a themed or black surface. The desktop rail avatars decoded full camera photos (known issue 14). The meta line printed the raw English category in Arabic (known issue 13, half fixed).
- **Planned:**
  - Fold the relative-time plurals (the rest of known issue 13) into `_countPhrase` once the lead adds plural keys.
  - Remove the reel overlay's non-control "Follow" label (known issue 12), which still does nothing.
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `feedHowEarned` | get | How it earned its place | وصل لمرتبته إزاي | `enhanced_feed.dart` `_HowEarnedLink` |
  | `feedSeeWhatItOffers` | get | See what it offers | شوف بيقدّم إيه | `post_actions_row.dart` `PostActionsRow` |

  **Both files fail to compile until these two getters exist.**
  - Commit this batch together with your uncommitted edit to `lib/ui/pages/explore/category_theme.dart`. It adds `categoryTintOf`, which `enhanced_feed.dart` and `feed_desktop_page.dart` now import; without it they do not compile.
  - `router.dart` `isPublicAppPath`: please make `/store/<id>/reviews` public, for example `path.startsWith('/store/') && path.endsWith('/reviews')`. It is read-only browsing like `/Ranked`. Until then a signed-out tap on "How it earned its place" goes to sign-in. The store page's Reviews pill behaves the same way today.
- **Needs from other teams:**
  - ranking → `lib/Widgets/store_rank_chip.dart` → restyle the chip as the redesign's rank pill.
    - Pill radius, `primaryContainer` fill, `primary` text (today it is a 16% `AgoraTokens.accent` tint at r9).
    - Show "#n in {category}", with the category through `localizedCategoryTitle`. Today it prints the raw `category.toUpperCase()`, which is English in Arabic.
    - It is used on feed, search and favourites cards, so the change belongs in that one widget, not a feed-local copy.
  - storefront → `profile_feed.dart`, `profile_feed_view.dart`, `store_profile_desktop_catalogue.dart`:
    - Their `EnhancedFeedPost` rows now show Chat, How it earned its place, and See what it offers. On the store's own page these repeat that page's Chat pill and Reviews pill, and the offer link points at the page itself.
    - Say whether you want an opt-out. Feed would add `EnhancedFeedPost.showStoreLinks` (default true) for you to pass false.
    - `FollowStoreButton` restyles your header chip too.
  - merchant → `merchant_form_parts.dart`: `MerchantPrimaryButton` and the selected chips still fill with `AgoraTokens.accent` (light plum) and navy content. On the light theme the composer's Post button should be `colorScheme.primary`/`onPrimary`.
- **Needs from the CTO:** none
- **Files touched:**
  - `lib/ui/pages/shopping_feed.dart`
  - `lib/ui/pages/feed/feed_post_list.dart`
  - `lib/ui/pages/feed/feed_desktop_page.dart`
  - `lib/ui/pages/feed/feed_icon_button.dart`
  - `lib/ui/categroise/views/enhanced_feed.dart`
  - `lib/ui/categroise/views/post_actions_row.dart`
  - `lib/Widgets/follow_store_button.dart`
  - `lib/Widgets/Froms/post_from.dart`
  - `docs/engineering/teams/feed.md`
  - `docs/engineering/reports/feed.md`
- **Not built, and why:**
  - **Prototype play button and Video badge:** the live feed autoplays muted when the post is visible, and tapping opens reels.
  - **Removing the bell:** the prototype drops it, but it is a working feature.
  - **The prototype's 3-line caption clamp:** the live 2-line clamp is kept.
  - **The top rule above the actions:** left out.
  - **Rank pill restyle:** ranking's file.
  - **Composer layout:** already matches the prototype (title + line, Photo or video with Required, What to say with preview, the Post button with a progress line). The frame belongs to merchant.
  - **Colours without a role:** none are left on the themed feed screens. The reels and image viewer are fixed-dark surfaces and still use `Colors.black`, `Colors.white`, `Colors.white70` and `Colors.grey`. They are left as they are, because no theme role is fixed-dark in both themes. Only the raw red, the blue and the vanishing heart were swapped, to `AgoraTokens.accent`/`onAccent` and white.
- **Verified:** `bash tool/team_verify.sh --team feed <the 8 Dart files> docs/engineering/teams/feed.md`:
  ```
  ok    every file is feed's
  ok    8 Dart file(s) parse
  ok    invisible characters: 9/9 files add none
  FAIL  missing string getter `feedHowEarned`, used at lib/ui/categroise/views/enhanced_feed.dart:1241
  FAIL  missing string getter `feedSeeWhatItOffers`, used at lib/ui/categroise/views/post_actions_row.dart:70
  ok    strings: 117 uses checked against 1921 AppLocalizations members, 2 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    428  total
  FAIL
  ```
  The two FAILs are the getters requested above.
- **Not verified:** no analyze, build or render. Width fit was checked by arithmetic only: the phone actions wrap below 480, and the header grows about 28 px when ranked. Chat from a post and the how-earned link were not run signed in or signed out.

## 2026-11-22 — `showStoreLinks` for the store's own Posts tab

- **Built:** `EnhancedFeedPost` takes `showStoreLinks` (default `true`). When it is `false`, the header leaves out `StoreRankChip`, `_HowEarnedLink` and `FollowStoreButton`; the owner's menu still shows on their own post. The actions row also leaves out Chat and "See what it offers". `PostActionsRow` takes a new `showOffer` (default `true`), and Chat uses the existing `showChat` (`showStoreLinks && !_watchIsOwnPost()`). Existing callers pass nothing, so they behave as before. Storefront will pass `false` on the store's Posts tab.
- **Files:**
  - `lib/ui/categroise/views/enhanced_feed.dart`
  - `lib/ui/categroise/views/post_actions_row.dart`
- **Verified:** `bash tool/team_verify.sh --team feed` on the two files:
  ```
  ok    every file is feed's
  ok    2 Dart file(s) parse
  ok    invisible characters: 2/2 files add none
  ok    strings: 41 uses checked against 2031 AppLocalizations members, 0 missing
  ok    437  total
  PASS
  ```
- **Not verified:** no analyze, build or render.

## 2026-12-01 — Add post: one plain column

- **Built:** `/AddPost` (`AddPost`) is now one plain column with the same colours and theme roles. Before: a header with a subtitle, a "Photo or video" section with its note, a bordered panel with a header and a "Required" marker, a "ready to post" line, the uploader's button, a "What to say" section with its note, the caption, a preview panel with an eyebrow and a not-published note, then the pinned Post. After, in order:
  1. Photo or video. While nothing is picked it is one large tap area, 168 px tall (the uploader's own button, made tall through an `outlinedButtonTheme` `minimumSize`, merged into the app's own outlined-button theme). Once a file is picked: a 220 px thumbnail, then the uploader's file row with Remove, then a normal-height "Change the file". A missing file after Post shows `pleaseSelectMedia` as an error line.
  2. The caption: `MerchantTextField`, 5 lines, labelled `postSectionWords`, with no hint. `enterDescription`'s Arabic says *product* description.
  3. No optional row. The form has no product link today, and adding one would be a new feature.
  4. The pinned Post button, with the progress line above it while posting.

  Removed: the subtitle (`postComposeSubtitle`), both `MerchantSection` titles and notes, `MerchantPanel` and `MerchantPanelHeader` with the Required marker, the `postMediaReady*` line (it is now the uploader's selected label), and `_buildPreview` with `postPreviewNote`. The data path did not change: `_handlePost`, both checks (a caption and a file are both still required, caption checked first), the upload path, the reuse on retry, `savePost`, `clearCache`, `productPro` and the pop, plus the uploader's arguments (100 MB, extensions, `onCleared`, key). `/OwnerPosts` pushes `/AddPost` (`owner_posts_page.dart:79`) and has no composer of its own, so nothing changes there.
- **Fixed:** the map (`teams/feed.md`). Its `post_from.dart` rows now point at symbols, not stale line numbers. Bug #2 is marked fixed: `_handlePost` has awaited `savePost()` since 2026-09-14. The stamp names this change.
- **Planned:** feed bug #19 (the English "Store profile not found" before the store stream emits) is still open.
- **Needs from the lead:** optional, not blocking. The button uses `post`, whose Arabic منشور is a noun ("a post"), not an action:
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | `postPublish` | get | Post | انشر | `post_from.dart` `_buildFooter` (replaces `l10n.post`) |
- **Needs from other teams:** platform → `lib/helpers/media_uploader.dart`: a public way to open the picker (a controller or a `builder` slot), or a flag that hides the built-in selection row. Then the composer could draw its own tile, with the thumbnail itself as the tap area, rather than resizing the uploader's button through the theme.
- **Needs from the CTO:** none
- **Files touched:** `lib/Widgets/Froms/post_from.dart` (`build` :120, `_buildMedia` :188, `_buildThumbnail` :282; header comment), `docs/engineering/teams/feed.md`, `docs/engineering/reports/feed.md`
- **Verified:**
  ```
  ok    every file is feed's
  ok    1 Dart file(s) parse
  ok    invisible characters: 1/1 files add none
  ok    strings: 18 uses checked against 2146 AppLocalizations members, 0 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    444  total
  PASS
  ```
  `dart analyze lib/Widgets/Froms/post_from.dart`: No issues found!
- **Not verified:** no render. These were reasoned, not seen: the theme's `minimumSize` reaching the uploader's `OutlinedButton` (its `styleFrom` leaves `minimumSize` unset, so the theme value should apply), fit at 320, 424 and desktop widths, RTL, and a pick, post and pop signed in.

## 2026-12-03 — lead — raw `print(` calls replaced
- `optimized_video_player.dart` (1) and `video_cache_service.dart` (5) log through `AppLogger.warning`; `enhanced_feed.dart` (1, already under `kDebugMode`) uses `debugPrint`. No raw `print(` remains in `lib/`.
- **Verified:** `team_verify.sh` PASS; `dart analyze` on the three files: 0 errors, 0 warnings.
