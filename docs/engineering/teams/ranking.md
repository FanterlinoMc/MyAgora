# Team `ranking` -- Ranking & Reviews
> Agent `eng-ranking` | report `docs/engineering/reports/ranking.md` | files: `bash tool/check_team_ownership.sh ranking` (35 files: 32 Dart, 3 SQL)
> Last verified against the code: 2026-09-13 at commit `b77120a8`. One lane file had uncommitted changes: `lib/Widgets/store_rank_chip.dart` (category eyebrow now goes through `AgoraTokens.localized`, which exists at `design_tokens.dart:1077`; the file parses).

> **Ownership changes 2026-09-14** (lead's OWNERS review; the file count above predates them, run the checker for today's):
> - **Gained:** `test/review_model_test.dart` and `test/sentiment_service_test.dart`.
> - **Deferred until the code is moved:** `storeRankIndexProvider`, `StoreRankChipData` and `sortPostsByStoreRank`, out of feed's `feed_providers.dart` (feed agrees); `rankConfidence` and `ratingIsAtFullStrength`, out of discovery's `ranked_formatting.dart`.

> **Fix pass 2026-09-14** (details in `reports/ranking.md`; the body below predates it, and line numbers may have shifted):
> - Changed: `getRankingStream` no longer filters on the server; boards match in Dart on `boardCategoryKey` (`normalizeDiscoverCategory(x).toLowerCase()`) and keep one row per store. Every board now streams all `top_ranks` rows. Review authors come from `public_profiles` (fallback `users`). The `top_ranks` listen forwards errors. `SupabaseTopRanksWriter` is retired and no longer started by `main.dart`; `initializeRankingsProvider` has no reader. Review timestamps are sent in UTC.
> - Copy: `reviewToneNote` and `reviewsMentionsNote` no longer claim wording moves the score (the formula has no sentiment term in production).

## Mission
Own the number the product is organised around: the ranking formula (Dart and SQL), how reviews are written, read, reacted to and aggregated, what a rank chip or review screen may say about the score, and monthly snapshots/movers. Screens 2c, 2d, 4g are ours; the Ranked board itself (1a/3a) is `discovery`'s and consumes our providers.

## Entry points
| Route / trigger | File | What the user sees |
|---|---|---|
| `/store/:storeId/reviews` (name `storeReviews`, `router.dart:745-751`) | `lib/ui/reviews/store_reviews_page.dart` | Below 900 px: 2c, `ReviewsListPage` in a 424 frame with a docked "Write a review" CTA. At >= 900 (`:69`): 4g, `StoreReviewsDesktop` (fixed 396 score column + list). CTA hidden only for this store's owner (`:183-188`). |
| Pushed from: `store_action_pills.dart:52` (2b), `store_profile_desktop_card.dart:703` (4b), `product_text_view.dart:336`, `profile_textrow.dart:209`, `ranked_desktop_hero.dart:376` (3a), `dashboard_desktop_nav.dart:85`, `dashboard_desktop_orders.dart:526` (3c) | | |
| `WriteReviewSheet.show(context, storeId:)` | `lib/ui/reviews/write_review_sheet.dart:52` | 2d: three-step modal sheet (rating, text, preview). Opened from 2c/4g CTA, `orders_sections.dart:898` (2f), `account_desktop_orders.dart:1047` (4f). Same widget on phone and desktop. |
| `StoreRankChip(storeId:)` | `lib/Widgets/store_rank_chip.dart` | `#3 FASHION` chip on feed cards (`enhanced_feed.dart:37`), search product cards (`dense`, `product_card.dart:11`), favourites (`favorite.dart:81`). Renders nothing when unranked. |
| `rankingStreamProvider(category)` | `lib/providers/realtime_ranking_providers.dart:129` | Not a screen: feeds the Ranked board, Near me, store profile standing, dashboards (see Providers). |
| App start | `main.dart:185-193`, `:200` | Dev-only, non-web: starts `SupabaseTopRanksWriter`. Always: reads the no-op `initializeRankingsProvider`. |

## The formula
Three implementations are live or semi-live. None of them applies the sentiment term in production.

| Term | Dart scorer `realtime_ranking_service.dart` | SQL `20260912_refresh_top_ranks.sql` (pg_cron, every 15 min) | Where they differ |
|---|---|---|---|
| base rating | `averageRating.clamp(0,5)` `:25` | `LEAST(5, GREATEST(0, AVG(r.rating)))` `:86`, `:106-107` | Client average (`realtime_ranking_providers.dart:246`, `:268`) counts a null rating as 0; SQL `AVG` skips nulls. Moot: `reviews.rating` is `NOT NULL CHECK 1..5`. |
| confidence | `min(1, log(n+1)/ln10)` `:29` | `LEAST(1, log((n+1)::NUMERIC))` `:108-109` (base-10 in PG) | Same. Saturates at n = 9. |
| helpfulnessBoost | `min(0.3, helpful / max(1,n))` `:33-36` | `LEAST(0.3, SUM(GREATEST(likes_count,0)) / GREATEST(1,n))` `:88`, `:111-112` | Client reads `likes_count ?? helpful_count ?? helpfulCount` (`providers:247-251`), no negative clamp. `likes_count` = count of `review_reactions.reaction_type = 'helpful'` (trigger `20260910_wire_review_helpful.sql:49-112`). |
| freshnessBoost | `min(0.2, last30 / max(1,n))` `:40-43` | `COUNT FILTER (created_at >= now()-30d)` `:90-92`, `:113-114` | **Client counts `updated_at ?? created_at`** (`providers:253-258`): editing an old review makes it fresh. SQL and the dev writer (`supabase_top_ranks_writer.dart:103-105`) use `created_at`. 2c/4g aggregates use `createdAt` (`review_aggregates.dart:116`); the merchant dashboard uses `editedAt` (`dashboard_data.dart:240`). |
| sentimentModifier | +0.05 / 0 / -0.05 from `overallSentiment` `:46-60` | Absent by design `:27-40` | **Client `buildMetrics` never passes `overallSentiment`** (`providers:269-274`). Only the dev writer does (`supabase_top_ranks_writer.dart:112-123`), gated by `app_config.dart:38` + `main.dart:185`. So no production path applies it. |
| clamp | `clamp(0,5)` `:69` | `LEAST(5, GREATEST(0, ...))` `:104` | Same. |
| rank | client: sort by score desc, tie `reviewCount` desc, rank = index+1 (`providers:347-357`) | `ROW_NUMBER() PARTITION BY lower(category) ORDER BY ranking_score DESC, store_id` `:210-216` | Tie-break differs. Dev writer groups by raw category, no tie-break (`supabase_top_ranks_writer.dart:190`, `:196`). |
| last_rank / rank_updated_at | client: in-memory `previousRanks` per provider instance (`:391`), lost on autoDispose | `last_rank` = previous rank (0 -> self) `:223-226`; `rank_updated_at` only on change `:228-231` | Dev writer stamps `rank_updated_at` every pass (`:210`). |
| scope | stores present in `top_ranks` | `stores.is_active` only `:95`; explodes comma list + `All` `:118-129`; deletes stale rows `:178-197` (exact-case compare) | Dev writer never deletes stale rows. |

**What the board actually shows.** `rankingStreamProvider` streams `top_ranks`, then for up to 24 (`All`) / 16 stores recomputes the score client-side from `reviews` and *overrides* the stored `ranking_score` (`effectiveRankingScore` `:170-172`, `emit` `:300-306`), and recomputes rank itself. So `top_ranks.rank`, `last_rank` and `rank_updated_at` never reach the board; they feed only `get_monthly_movers` and nothing in Dart (the feed chip re-derives rank from `ranking_score`, `feed_providers.dart:65-71`). The 24/16 are taken from an **unsorted** list (`chosenDocsForCategory` `:174-225`, `take` `:461-465`), so on a larger board some rows carry client scores and others server scores in one sort.

`calculateExplainability` (`:74-119`) returns the same terms as a map; it is the source for the dashboard panels and the "9 reviews" claim on onboarding.

## Map of the code
**Formula and scoring**
- `lib/ui/reviews/realtime_ranking_service.dart` -- `RealtimeRankingService.calculateRankingScore`, `calculateExplainability`, `calculateRankDirection` (used `providers:358`), `isSignificantChange` (no callers).
- `lib/ui/reviews/sentiment_service.dart` -- lexicon analyser EN/AR with negation: `analyzeSync` `:100`, `overallSentiment` `:151`, `displayPhrase` `:191`, `_normalize` `:211`. Feeds review metadata and mention chips, not the live score.
- `supabase/migrations/20260912_refresh_top_ranks.sql` -- `public.refresh_top_ranks()` SECURITY DEFINER, owner postgres, EXECUTE to `service_role` only; schedules `refresh_top_ranks` `*/15 * * * *` if pg_cron exists (`:288-310`).
- `lib/services/supabase/realtime/supabase_top_ranks_writer.dart` -- dev-only client writer: `_recalculateAll` every 30 min (`:43`), per-store debounce 5 s on `ReviewCreatedEvent`/`StoreUpdatedEvent`, upsert `onConflict: store_id,category` (`:138-150`), `_assignRanks` (`:178`), self-disables on RLS error (`:226-247`).

**Live ranking stream**
- `lib/providers/realtime_ranking_providers.dart` -- `RankedStoreWithMovement` (`:17`, fields incl. `helpfulCount`, `reviewsLast30Days`, `currentRank`, `rankDelta`, `rankDirection`), `rankingStreamProvider` (`:129`), plus legacy providers listed below.
- `lib/services/supabase/database/repositories/ranking_repository.dart` -- `getRankingStream` (`:15`), `getStoreDetailsBatch` (`:33`), `captureMonthlySnapshot` (`:66`, once per session via static `_snapshotAttemptedThisSession` `:64`), `getMonthlyMovers` (`:92`). Lines `:117-491` are a leaderboard API over `rankings`/`leaderboards` (see Dead code).

**Monthly snapshots / movers** (hidden: `AppConfig.showMonthlyRankMovement == false`, `app_config.dart:63`)
- `supabase/migrations/20260907_add_monthly_movers.sql` -- table `ranking_snapshots` (UNIQUE store_id, category, period_month; read-all RLS, no write policy), `capture_monthly_ranking_snapshot()` (`:61-90`, granted anon/authenticated), original `get_monthly_movers`.
- `supabase/migrations/20260908_fix_movers_category_case.sql` -- replaces `get_monthly_movers(p_category, p_limit, p_min_stores=5)` with `lower()` matching.
- `lib/ui/pages/explore/monthly_movers_provider.dart` -- `MonthlyMover` (`:8`), `monthlyMoversProvider` (`:82`), fires capture fire-and-forget (`:89`).

**Reviews: data**
- `lib/services/supabase/database/repositories/review_repository.dart` -- Supabase CRUD: `createReview` (`:11`, UUID validation, `metadata.display_name/photo_url/sentiment`, never sends `is_verified`), `getUserReviewForStore` (`:86`), `getStoreReviews` (`:118`, no limit), `updateReview` (`:180`, merges metadata only when sentiment passed), `addReviewReaction` upsert on `review_id,user_id` (`:297`), `watchReviewReactions` (`:320`), `addReviewLike` (`:275`, writes `review_likes`, which the ranking does not count).
- `lib/ui/reviews/review_repository.dart` -- UI-facing wrapper (same class name `ReviewRepository`): `watchStoreReviews` realtime stream + author hydration (`:18`, `:167`), `addReview` = insert-or-update with sentiment persisted (`:49-88`), `addReaction`/`removeReaction`, `getStoreReviewsOnce`.
- `lib/providers/review_providers.dart` -- providers for the review screens + `ReviewActionNotifier` (`submitReview` `:67`, self-review pre-check `_ownsStore` `:112`, emits `ReviewCreatedEvent` `:91-93`).
- `lib/providers/store_review_provider.dart` -- older grab-bag of store/review FutureProviders; only `storeDetailProvider` (`:53`) and `userReviewsProvider` (`:291`) are watched.
- `lib/Models/review.dart` -- `Review.fromMap` (`:80`): `is_verified` (`:102`), `metadata.sentiment` (`:117-124`), `likes_count` -> `helpfulCount` (`:132-139`), `updated_at` -> `editedAt` (`:155`); `SentimentResult` (`:272`). Still imports `cloud_firestore` for `Timestamp`.
- `lib/Models/review_reaction.dart` -- `ReviewReaction.fromMap` (`reaction_type`).

**Reviews: screens (2c, 2d, 4g)**
- `lib/ui/reviews/store_reviews_page.dart` -- shell, breakpoint switch, owner-only CTA hide.
- `lib/ui/reviews/reviews_list.dart` -- `ReviewsListPage` (2c), `kReviewSorts = helpful/newest/lowest` (`:35`), `sortReviews` (`:197`), `filterReviewsByStar`, `ReviewSortMenu`, `ReviewsEmptyFilterState`, `ReviewsListMessage` (shared with 4g).
- `lib/ui/reviews/store_reviews_overview.dart` -- `StoreReviewsOverview` score anatomy card, `ReviewsOverviewMetrics.mobile/desktop`; re-exports `review_aggregates.dart`.
- `lib/ui/reviews/review_aggregates.dart` -- pure `computeReviewAggregates` (`:88`): average, star breakdown, `last30Days`, `helpfulVotes`, top-4 mentions; `earnsFreshnessBonus` (`:54`), `earnsHelpfulBonus` (`:65`).
- `lib/ui/reviews/review_item.dart` -- one review row: header, verified badge, measured "more", reactions Helpful/Love/Funny with optimistic state (`_toggleReaction` `:144`), helpful rank hint (`:494-556`).
- `lib/ui/reviews/web/store_reviews_desktop.dart` -- 4g split layout, `_Toolbar`, `_StarFilterMenu`, `_ReviewCard`.
- `lib/ui/reviews/write_review_sheet.dart` -- 2d; `kMaxReviewLength 500`, `kMinReviewLength 5`; preloads existing review (`:135`); maps trigger/unique errors to strings (`:841`).

**Rank display**
- `lib/Widgets/store_rank_chip.dart` -- watches `storeRankIndexProvider` (owned by `feed`, `feed_providers.dart:42`).

## Providers
| Name | Type | Source | Watched by |
|---|---|---|---|
| `rankingStreamProvider` | `StreamProvider.autoDispose.family<List<RankedStoreWithMovement>, String category>` | `top_ranks` realtime stream (all rows for `All`, `.eq('category')` otherwise) + `stores` batch + per-store `reviews` refetch; event bus | `ranked_board.dart:24`, `discover_page.dart:56,316`, `stores_grid.dart:53`, `top_ranks_section.dart:22`, `monthly_movers_section.dart:28`, `ranked_desktop_page.dart:67`, `near_me_data.dart:185`, `near_me_no_location.dart:324`, `store_profile_data.dart:63,79`, `dashboard_desktop_data.dart:33`; invalidated by `near_me_page.dart:369` |
| `monthlyMoversProvider` | `FutureProvider.autoDispose.family<List<MonthlyMover>, String>` | RPC `capture_monthly_ranking_snapshot` then `get_monthly_movers` | `monthly_movers_section.dart:27`, `ranked_desktop_rail.dart:358`, `feed_desktop_page.dart:433`; all behind `showMonthlyRankMovement` (false), so unwatched |
| `storeReviewsProvider` (review_providers.dart:14) | `StreamProvider.family<List<Review>, String storeId>`, **not autoDispose** | `reviews` realtime stream `.eq(store_id)` + author hydration; self-invalidates on `ReviewCreatedEvent` for this store **or any `reviews` change** (`:18-20`) | `reviews_list.dart:63`, `store_reviews_desktop.dart:86`, `store_profile_data.dart:153` (storefront), `store_profile_desktop_card.dart:72` (storefront), `dashboard_data.dart:210`, `dashboard_desktop_orders.dart:500` (merchant) |
| `reviewReactionsProvider` | `StreamProvider.family<List<ReviewReaction>, (String storeId, String reviewId)>`, not autoDispose | `review_reactions` realtime `.eq(review_id)` | `review_item.dart:469` (one per rendered review) |
| `reviewSortProvider` | `StateProvider.family<String, String>` default `'helpful'` | local | `reviews_list.dart:96`, `store_reviews_desktop.dart:208` |
| `reviewStarFilterProvider` | `StateProvider.family<int?, String>` | local | `reviews_list.dart:97`, `store_reviews_desktop.dart:209` |
| `reviewActionProvider` | `StateNotifierProvider<ReviewActionNotifier, AsyncValue<void>>` | ui `ReviewRepository.addReview` | `write_review_sheet.dart:886` |
| `reviewRepositoryProvider` (review_providers.dart:11) | `Provider<ReviewRepository>` (ui wrapper) | -- | `review_item.dart:156`, `write_review_sheet.dart:143`. **Different object** from `repository_providers.dart:44` (Supabase repo), used by `realtime_ranking_providers.dart:409` |
| `storeDetailProvider` | `FutureProvider.family.autoDispose<StoreModel?, String>` | `StoreRepository.getStoreById`, invalidated on `StoreUpdatedEvent` | `write_review_sheet.dart:231` |
| `userReviewsProvider` | `FutureProvider.family.autoDispose<List<Map>, String userId>` | `reviews` by user | `you_data.dart:107` (accounts) |
| `initializeRankingsProvider` | `FutureProvider.autoDispose<void>` | logs only | `main.dart:200` |
| `storeRankingCalculatorProvider` (`realtime_ranking_providers.dart:13`) | `Provider<RealtimeRankingService>` | an instance of an all-static class | nobody |
| `storeRankStateProvider` (`:509`) | `StreamProvider.autoDispose.family<RankedStoreWithMovement?, String storeId>` | filters `rankingStreamProvider('All')` | nobody |
| `rankingDiffStreamProvider` (`:689`) | `StreamProvider.family<RankingListDiff, String>`, not autoDispose | diff of `rankingStreamProvider` emissions; writes `previousRankingStateProvider` while building (`:696-698`) | dead `realtime_ranking_list.dart:35` only |
| `refreshRankingProvider` (`:584`) | `StateNotifierProvider<RefreshRankingNotifier, RefreshRankingState>` | invalidates `rankingStreamProvider(category)`, 2 s throttle | dead `realtime_ranking_list.dart:36` only |
| `previousRankingStateProvider` (`:684`) | `StateNotifierProvider<PreviousRankingNotifier, Map<String, List<RankedStoreWithMovement>>>` | local | `rankingDiffStreamProvider` only |
| `storeRankingProvider` (`review_providers.dart:165`) | `FutureProvider.family<double, String>` | unshipped six-factor score over `getStoreReviewsOnce` | nobody |
| `reviewManagerProvider` (`review_provider.dart:69`) | `Provider<ReviewManager>` | Supabase review repo + `users` | nobody (file unimported) |
| `nearbyStoresProvider` (`store_review_provider.dart:32`) | `FutureProvider.family.autoDispose<List<StoreModel>, NearbyStoresParams>` | `StoreRepository.getStoresNearby` | nobody |
| `searchStoresProvider` (`:70`) | `FutureProvider.family.autoDispose<List<StoreModel>, String>` | `StoreRepository.searchStores` | nobody |
| `createStoreProvider` (`:79`) / `updateStoreProvider` (`:102`) | `FutureProvider.family<void, Create/UpdateStoreParams>`, not autoDispose | store insert / update | nobody |
| `storeStreamProvider` (`:123`) | `StreamProvider.family.autoDispose<StoreModel?, String>` | `getStoreById` polled every 15 s (`_periodicStream` `:7-13`) | nobody (the pos one of the same name is used) |
| `storeRatingProvider` (`:132`) | `FutureProvider.family.autoDispose<double, String>` | `getStoreAverageRating` | nobody (only invalidated `:253`) |
| `storeReviewsProvider` (`:200`) | `FutureProvider.family.autoDispose<List<Map>, String>` | `getStoreReviews` raw maps | nobody |
| `productReviewsProvider` (`:217`) / `productAverageRatingProvider` (`:300`) | `FutureProvider.family.autoDispose` | product reviews / average | nobody |
| `createReviewProvider` (`:226`), `updateReviewProvider` (`:262`), `deleteReviewProvider` (`:275`) | `FutureProvider.family`, not autoDispose | review insert (emits `ReviewCreatedEvent`) / update / delete | nobody |
| `reviewStreamProvider` (`:282`) | `StreamProvider.family.autoDispose<List<Map>, String>` | `getStoreReviews` polled every 15 s | nobody |

## Data
| Object | Kind | Touched by |
|---|---|---|
| `top_ranks` (UNIQUE store_id, category; in `supabase_realtime`) | table | read: `RankingRepository.getRankingStream`; `storeRankIndexProvider` (feed). write: `refresh_top_ranks()` (cron), `SupabaseTopRanksWriter` (dev). RLS `top_ranks_write_auth` = any authenticated user, ALL (`20260317_fix_top_ranks_and_rls.sql:33-36`) |
| `reviews` (`likes_count`, `title`, `is_verified`, `metadata`) | table | `ReviewRepository` create/select/update/delete; `watchStoreReviews` stream; realtime service emits `ReviewCreatedEvent` on insert + `GenericTableChangeEvent` always (`supabase_realtime_service.dart:55-58`, `:88`) |
| `review_reactions` (PK review_id, user_id) | table | `addReviewReaction` / `removeReviewReaction` / `watchReviewReactions`; trigger `review_reactions_sync_helpful` recounts `reviews.likes_count` |
| `review_likes` | table | `addReviewLike` / `removeReviewLike` -- only reachable from uncalled `likeReview`; not counted by the ranking |
| `reviews_user_store_uniq`, `reviews_reject_self`, `reviews_set_verified` | index / triggers | `20260907_improve_reviews.sql:54`, `:96`, `:135`; surfaced by `write_review_sheet.dart:841-853` |
| `tr_update_store_stats` | trigger on reviews | rewrites `stores.rating/review_count/updated_at` on every review write (`20260317_fix_top_ranks_and_rls.sql:77-102`), which fires `StoreUpdatedEvent` |
| `ranking_snapshots` | table | only via `capture_monthly_ranking_snapshot()` |
| `refresh_top_ranks()` | RPC | pg_cron job `refresh_top_ranks`; no Dart caller |
| `capture_monthly_ranking_snapshot()` | RPC | `RankingRepository.captureMonthlySnapshot`; daily cron job `10 0 * * *` per CLAUDE.md -- **not in any migration file** |
| `get_monthly_movers(p_category, p_limit, p_min_stores)` | RPC | `RankingRepository.getMonthlyMovers` (never passes `p_min_stores`) |
| `stores` | table (commerce/merchant) | `getStoreDetailsBatch`, `StoreRepository.getStoreById` |
| `users` | table (accounts) | `_hydrateReviewAuthors` via `UserRepository.getUserById` |

## Contracts
### We depend on
- `feed`: `storeRankIndexProvider` / `StoreRankChipData` (`feed_providers.dart:42-90`) for the rank chip.
- `discovery`: `latinScore`, `latinInt`, `localeInt` from `ranked_formatting.dart` (4 review files); the category string passed to `rankingStreamProvider` comes from `normalizeDiscoverCategory` (`category_theme.dart:92-112`, aliases e.g. `restaurants` -> `Local & Flavor`).
- `platform`: `AppConfig` flags, `AppLogger`, event bus, `SupabaseDBService`, `StoreRepository` (commerce), `UserRepository`, `currentUserIdProvider`.
- `backend`: RLS on `top_ranks`/`reviews`/`review_reactions`, realtime publication, the helpful and review-integrity triggers, pg_cron jobs.
- lead (shared): `app_localizations.dart` strings, `design_tokens.dart`, `router.dart:745`, `repository_providers.dart` (`rankingRepositoryProvider`, `reviewRepositoryProvider`, `storeRepositoryProvider`), `main.dart:185-200`.

### Others depend on us   (changing these needs a note in the report)
- `RankedStoreWithMovement` fields and `rankingStreamProvider(category)` semantics (`'All'` matched by identity, rank recomputed client-side): 19 importers, discovery/storefront/merchant/near me.
- `RealtimeRankingService.calculateExplainability` map keys (`baseRating`, `confidence`, `weightedRating`, `helpfulnessBoost`, `freshnessBoost`, `rankingScore`): `dashboard_data.dart:248` (merchant), `onboarding_scaffold.dart:91`, `role_selection_screen.dart:145` (accounts; derive "9 reviews").
- Caps 0.3 / 0.2 are **duplicated**: `ranked_desktop_hero.dart:49-54` (discovery), `dashboard_data.dart:170-172` (merchant). Change the formula and these silently disagree.
- `storeReviewsProvider` (Stream of `Review`) and `Review` fields: storefront (`store_profile_data.dart:153`, `store_profile_desktop_card.dart:72`), merchant (`dashboard_data.dart:210`, `dashboard_desktop_orders.dart:500`, `dashboard_desktop_data.dart`).
- `computeReviewAggregates` / `ReviewAggregates`: `store_profile_desktop_card.dart:77`.
- `WriteReviewSheet.show(context, storeId:)`: commerce order screens.
- `StoreRankChip(storeId:, dense:)`: feed, discovery, accounts.
- `monthlyMoversProvider` / `MonthlyMover`: discovery, feed (flag-gated).
- `userReviewsProvider` (raw maps with `likes_count`): `you_data.dart:107`.
- `top_ranks` column shape: `storeRankIndexProvider` (feed), `get_monthly_movers`.

## Rules and traps
- **Ledger:** no monthly movement copy while `showMonthlyRankMovement` is false (`app_config.dart:63`); in-session movement is allowed. No verified-purchase claim about rank (the formula has no such term; `review_providers.dart:149-164`). "Helpful votes lift this store's rank, up to +0.30" only where `earnsHelpfulBonus` (`reviews_list.dart:165`, `store_reviews_desktop.dart:281`). "Freshness bonus earned" only where `earnsFreshnessBonus`. The +/-0.05 wording copy (`app_localizations.dart:565-567`, `:1548-1549`) is currently **not true in production** (see Known issues).
- **Two `storeReviewsProvider`s** (`review_providers.dart:14` stream of `Review`; `store_review_provider.dart:200` future of maps) and **two `reviewRepositoryProvider`s** (`review_providers.dart:11` vs `repository_providers.dart:44`). Importing both files makes the name ambiguous; `write_review_sheet.dart:16` uses `show storeDetailProvider` for this reason.
- **Two classes named `ReviewRepository`** (`lib/ui/reviews/review_repository.dart`, `lib/services/.../review_repository.dart`); the UI one imports the other `as supabase` (`:9-10`). Resolve imports by path.
- **Two `storeStreamProvider`s**: `store_review_provider.dart:123` (unused) vs `lib/systems/providers.dart:18` (pos).
- `'All'` is case-sensitive in the stream (`realtime_ranking_providers.dart:178`, `ranking_repository.dart:23`); other categories are filtered **exact** on the server (`ranking_repository.dart:24`) even though the client then compares lowercase (`providers:162-164`).
- `emit()` rebuilds every `RankedStoreWithMovement` field by field (`providers:360-388`): a new field not copied there resets to its default on every emission.
- Invalidating a derived provider does not refetch; invalidate `rankingStreamProvider(category)` itself.
- The formula lives in two languages: if it changes, change `realtime_ranking_service.dart`, `20260912_refresh_top_ranks.sql` (through a new backend migration), and the two duplicated caps, in one batch.
- `refresh_top_ranks()` must stay SECURITY DEFINER owned by postgres: cron has no JWT and `top_ranks_write_auth` would silently filter every write (`:49-55`).
- `capture_monthly_ranking_snapshot()` runs at most once per app session from the client (`ranking_repository.dart:64-68`) and not at all while movers are hidden.
- Numerals (ratings, counts, ranks) stay Western via `AgoraTokens.numerals` / `latinInt`; mention chips print lexicon spellings via `SentimentService.displayPhrase`.
- `SupabaseDBService.select` has no default limit; `getStoreReviews` pulls a store's whole review set.

## Dead code
No importer at all (by path, `lib/` and `test/`):
- `lib/Models/review_like.dart`, `lib/Models/top_rank.dart` (Firestore), `lib/services/top_ranks_writer.dart` (Firestore), `lib/ui/pages/review_page.dart`, `lib/ui/reviews/reviews_style.dart`, `lib/ui/reviews/skeletons.dart`, `lib/ui/reviews/reviews_widget.dart`, `lib/ui/Notification/realtime_ranking_list.dart`, `lib/providers/review_provider.dart`.

Reachable only from the files above:
- `lib/ui/reviews/review_form.dart` <- `reviews_widget.dart`; `lib/Models/review_model.dart` <- `review_provider.dart`; `lib/ui/reviews/top_stores_repository.dart` <- `top_ranks_writer.dart`.

Dead inside live files: `ranking_repository.dart:117-491` (leaderboards; its only callers are four `features_provider.dart` providers with no watchers); the unwatched providers in the table above; `RankingListDiff`/`PositionSwapEvent`/`_calculateRankingDiff` (`realtime_ranking_providers.dart:590-718`); `ReviewActionNotifier.editReview` (empty body `:124-137`) and `likeReview` (`:139`, no callers); ui `ReviewRepository.canSubmitReview` (`:122`), `_wrapLegacyMap` (`:161`); `RealtimeRankingService.isSignificantChange`.

## Known issues
| # | Issue | Where | Status |
|---|---|---|---|
| 1 | bug: Copy says review wording nudges the score by up to +/-0.05, but no production scorer applies sentiment | `app_localizations.dart:565-567`, `:1548-1549` vs `realtime_ranking_providers.dart:269-274`, `20260912_refresh_top_ranks.sql:27-40` | open, needs decision |
| 2 | bug: Category boards filter `top_ranks.category` exactly on the server, defeating the client's lowercase match and discovery's aliases (a store stored as `Restaurants` never appears under `Local & Flavor`) | `ranking_repository.dart:23-24` | open, not checked against live rows |
| 3 | risk: Client metric fan-out now fires on every cron tick: `refresh_top_ranks` updates every row twice (`:156-165`, `:219-233`, rank UPDATE has no change filter), each realtime change re-emits the stream, each emission refetches up to 24 stores' full review sets (`providers:444-466`, `:398-440`) | as cited | open, not measured |
| 4 | risk: A helpful vote cascades: `reviews` UPDATE (trigger) -> `GenericTableChangeEvent` refresh, and `tr_update_store_stats` -> `stores` UPDATE -> `StoreUpdatedEvent` forced store refetch, on every open client | `providers:471-487`, `20260317_fix_top_ranks_and_rls.sql:77-102` | open |
| 5 | risk: Any signed-in user can insert/update/delete `top_ranks` rows through REST | `20260317_fix_top_ranks_and_rls.sql:33-36` | open, backend |
| 6 | bug: Freshness uses 3 different timestamps (SQL/dev writer `created_at`, client and dashboard `updated_at`, 2c/4g `createdAt`), so 2c's "N in the last 30 days" can disagree with the board and dashboard | `providers:253-258`, `review_aggregates.dart:116`, `dashboard_data.dart:240`, SQL `:91` | open |
| 7 | bug: Client scores and server scores mixed in one sort; which 24/16 stores get client scores is row order, not rank | `providers:461-465`, `:174-225` | open |
| 8 | bug: `capture_monthly_ranking_snapshot` ranks per exact category, while `get_monthly_movers` and `refresh_top_ranks` rank per `lower(category)` -> wrong deltas when stores spell a category differently | `20260907_add_monthly_movers.sql:79` vs `20260908_fix_movers_category_case.sql:75` | latent (movers hidden) |
| 9 | bug: Review timestamps written from the device clock without a UTC offset (`DateTime.now().toIso8601String()`), so Postgres stores Cairo local time as UTC, likely 2-3 h in the future ("just now" for hours) | `review_repository.dart:67-68`, `:202` | open, not verified live |
| 10 | risk: `storeReviewsProvider` and `reviewReactionsProvider` are not autoDispose: every store page and review row visited keeps a realtime channel for the session, and any review change anywhere invalidates every open store's stream | `review_providers.dart:14-26`, `:31-38` | open |
| 11 | risk: Author hydration reads other users' rows from `users` (`user_repository.dart:55-62`), which `20260912_protect_user_contact.sql` limits to own row; reviews without `metadata.display_name` likely show "User" | ui `review_repository.dart:167-212` | open, not verified |
| 12 | risk: Dev writer still runs on dev native builds, writing sentiment-adjusted scores and raw-category ranks that the cron then overwrites | `supabase_top_ranks_writer.dart:112-123`, `:190`, `main.dart:185` | open |
| 13 | risk: The daily snapshot cron job is in no migration; with movers hidden nothing else captures | CLAUDE.md vs `supabase/migrations/` | CTO to confirm `cron.job` |
| 14 | Stale comments: "not applied yet" / "nothing writes it" | `review_item.dart:21-23`, `realtime_ranking_providers.dart:50-52`, `20260912_refresh_top_ranks.sql:4-12`, `:42-47`, `top_ranks_writer.dart:6-10` (calls the dev writer "live") | open |
| 15 | Helpful votes counting has not been tested signed-in | CLAUDE.md | open, CTO |

## Where to start for common changes
- **Change the formula:** `realtime_ranking_service.dart` (both methods), then ask backend for a `CREATE OR REPLACE refresh_top_ranks()` migration, then the duplicated caps in `ranked_desktop_hero.dart:49-54` and `dashboard_data.dart:170-172`, the "9 reviews" derivations (self-updating), the strings `reviewHelpfulLiftsRank` / `reviewToneNote` / `reviewsMentionsNote`, `MARKETING_BRIEF.md` section 3 and CLAUDE.md.
- **Make the board read server scores (cut the fan-out):** `rankingStreamProvider` in `realtime_ranking_providers.dart:398-491`; keep `emit()`'s field copy complete; check discovery/storefront consumers of `rankDelta`.
- **Fix a category board filter:** `RankingRepository.getRankingStream` (`:15-30`) together with `chosenDocsForCategory` (`providers:174`); coordinate the key contract with discovery.
- **Change what a review row shows or how reactions work:** `review_item.dart` (row), `review_repository.dart` (Supabase), `review_reaction.dart`; the helpful count comes from the backend trigger, not from Dart.
- **Change sorting/filtering on 2c/4g:** `reviews_list.dart` `kReviewSorts`, `sortReviews`, `reviewSortProvider` default; both compositions share them.
- **Change the write flow or validation:** `write_review_sheet.dart` (UI and error mapping) and `ReviewActionNotifier.submitReview` / ui `ReviewRepository.addReview` (insert-or-update, sentiment persist).
- **Score anatomy / mentions:** `review_aggregates.dart` (pure), rendered by `store_reviews_overview.dart`; also consumed by 4b.
- **Rank chip:** `store_rank_chip.dart` for display; the rank itself comes from `feed_providers.dart:42` (feed).
- **Monthly movers:** `monthly_movers_provider.dart`, `ranking_repository.dart:66-114`, SQL in the two movers migrations; turning on is gated by `app_config.dart:46-62`.
- **Any new visible string:** request it from the lead (en map, ar map, getter); plurals via `_countPhrase`.
