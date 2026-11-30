# Team `ranking` -- Ranking & Reviews
> Agent `eng-ranking` | report `docs/engineering/reports/ranking.md` | files: `bash tool/check_team_ownership.sh ranking` (33 files after the 2026-11-30 deletions: 27 Dart, 4 SQL, 2 tests)
> Last verified against the code: 2026-09-16 at commit `aac60765`, plus the uncommitted live-ranking batch (feature 3 + 19): new `20260916_live_ranking_trigger.sql`, rewritten `realtime_ranking_providers.dart` and `realtime_ranking_service.dart`, five dead files deleted. Reviews sections re-checked 2026-11-30 (owner replies, ownership provider, two dead files deleted), uncommitted.

> Deferred until the code is moved: `storeRankIndexProvider`, `StoreRankChipData` and `sortPostsByStoreRank`, out of feed's `feed_providers.dart` (feed agrees); `rankConfidence` and `ratingIsAtFullStrength`, out of discovery's `ranked_formatting.dart`.

## Mission
Own the number the product is organised around: the ranking formula (Dart and SQL), how reviews are written, read, reacted to and aggregated, what a rank chip or review screen may say about the score, and monthly snapshots/movers. Screens 2c, 2d, 4g are ours; the Ranked board itself (1a/3a) is `discovery`'s and consumes our providers.

## Entry points
| Route / trigger | File | What the user sees |
|---|---|---|
| `/store/:storeId/reviews` (name `storeReviews`, `router.dart`) | `lib/ui/reviews/store_reviews_page.dart` | Below 900 px: 2c, `ReviewsListPage` in a 424 frame with a docked "Write a review" CTA. At >= 900: 4g, `StoreReviewsDesktop` (fixed 396 score column + list). CTA hidden for this store's owner (who gets Reply on each review instead) and while ownership is unknown (`storeOwnershipProvider`). |
| Pushed from: `store_action_pills.dart` (2b), `store_profile_desktop_card.dart` (4b), `product_text_view.dart`, `profile_textrow.dart`, `ranked_desktop_hero.dart` (3a), `dashboard_desktop_nav.dart`, `dashboard_desktop_orders.dart` (3c) | | |
| `WriteReviewSheet.show(context, storeId:)` | `lib/ui/reviews/write_review_sheet.dart` | 2d: three-step modal sheet (rating, text, preview). Refuses the store's owner with a `reviewOwnerCannotReview` snackbar instead of opening. Opened from 2c/4g CTA, `orders_sections.dart` (2f), `account_desktop_orders.dart` (4f). |
| `/earned` (name `Earned`), `/store/:storeId/earned` (name `StoreEarned`) -- routes added by the lead; `openEarned(context, {storeId})` | `lib/ui/reviews/earned_page.dart` | "How a place is earned" (redesign `earned.html`). `EarnedPage(storeId: null)`: lead line, five steps, an example behind a disclosure, what doesn't count. With a store: header (name, rank pill from `storeRankIndexProvider`, Open link), score card (from `storeReviewsProvider` + `computeReviewAggregates`, Write a review), "What the score is made of" from `calculateExplainability` (no sentiment term). Phone clamped to 424; desktop 768 column / 396 card + terms. |
| `StoreRankChip(storeId:)` | `lib/Widgets/store_rank_chip.dart` | `#3 FASHION` chip on feed cards, search product cards (`dense`), favourites. Renders nothing when unranked. |
| `rankingStreamProvider(category)` | `lib/providers/realtime_ranking_providers.dart` | Not a screen: feeds the Ranked board, Near me, store profile standing, dashboards (see Providers). |
| A review is inserted, edited or deleted, or a Helpful reaction changes | DB triggers `reviews_live_ranking_{insert,update,delete}` (`20260916_live_ranking_trigger.sql`) | The store's `top_ranks` rows are rescored and its categories re-ranked in the same transaction; realtime pushes the rows to every open board. |

## The formula
One SQL copy scores the board; one Dart copy feeds breakdown screens. They must stay term-for-term identical.

| Term | SQL `public.ranking_score` (20260916) | Dart `RealtimeRankingService.calculateExplainability` | Notes |
|---|---|---|---|
| base rating | `LEAST(5, GREATEST(0, avg))`; avg = `AVG(reviews.rating)` | `averageRating.clamp(0,5)` | `reviews.rating` is `NOT NULL CHECK 1..5` |
| confidence | `LEAST(1, log(n+1))` (base-10) | `min(1, log(n+1)/ln10)` | Saturates at n = 9 |
| helpfulnessBoost | `LEAST(0.3, SUM(GREATEST(likes_count,0)) / GREATEST(1,n))` | `min(0.3, max(0,helpful) / max(1,n))` | `likes_count` = helpful `review_reactions`, by `sync_review_helpful_count` |
| freshnessBoost | `LEAST(0.2, COUNT(created_at >= now()-30d) / GREATEST(1,n))` | `min(0.2, last30 / max(1,n))` | SQL uses `created_at`; merchant's `dashboardStandingFrom` still counts `editedAt` (Known issue 6) |
| sentimentModifier | `ranking_sentiment_modifier(mean)`: +w if mean > 0.1, -w if < -0.1, else 0; w = `ranking_sentiment_weight()` | `sentimentModifierFor(label)`, w = `sentimentWeight` | **w = 0.0 in both** (2026-09-16, accuracy check). mean = AVG over reviews with non-blank `comment` of `metadata.sentiment.score` clamped -1..1, 0 where absent; NULL when no text. Dart mirror of the aggregate: `overallSentimentFromStored`. `SentimentService.overallSentiment` re-analyses text instead (same thresholds, different treatment of old rows). |
| clamp | `LEAST(5, GREATEST(0, ...))` | `clamp(0,5)` | |
| rank | `ranking_rerank`: `ROW_NUMBER() PARTITION BY lower(category) ORDER BY ranking_score DESC NULLS LAST, store_id`; writes only rows whose rank changed | board: sort `rankingScore` desc, then `id` asc, position = index+1 | Equal to `top_ranks.rank` on single-partition boards; alias-merged boards and 'All' fallbacks have no single server rank |
| last_rank / rank_updated_at | rank before the most recent move; stamped only on a move | not read | Nothing in Dart reads `rank`, `last_rank` or `rank_updated_at` |

**Who writes `top_ranks`** (all SECURITY DEFINER, owner postgres, `search_path = public, pg_temp`; no client write policy since `20260914_restrict_ranking_writes.sql`):
- `ranking_on_reviews_change()` -- statement-level trigger function on `reviews` (three triggers, transition tables `new_rows`/`old_rows`). Collects distinct touched `store_id`s (UPDATE: only rows whose `store_id`, `rating`, `likes_count`, `created_at`, `comment` or `metadata->sentiment` changed; both old and new store), then under `pg_advisory_xact_lock(hashtext('public.top_ranks'))` calls `ranking_upsert_stores(ids)` and `ranking_rerank(categories of those stores)`. Any error is caught and logged as WARNING; the review write never fails because of ranking.
- `refresh_top_ranks()` -- pg_cron `*/15`, the backstop: same lock, `ranking_upsert_stores(NULL)`, stale-row DELETE (exact category compare), `ranking_rerank(NULL)`.
- Helpful votes need no trigger of their own: `review_reactions` -> `sync_review_helpful_count` UPDATEs `reviews.likes_count` -> the reviews UPDATE trigger.
- Not covered live: a store changing category, name, photo or `is_active` (cron within 15 min).

**What the board shows.** `rankingStreamProvider` streams all `top_ranks` rows and shows `ranking_score`, `average_rating`, `review_count`, `helpful_count`, `reviews_last_30_days`, `updated_at` from the row. It fetches `stores` details (name, city, coordinates, hours) once per store and again on `StoreUpdatedEvent`; it never reads reviews. Emissions after the first are coalesced for 300 ms (`_rankingEmitCoalesce`). On an unmigrated database the rows move every 15 minutes.

**In-session movement.** `lastRanks` = ranks of the last emission that changed the order; `movedFrom` = each moved store's rank before that change. An emission that changes no rank (cron restamp, a review that moves nobody) keeps the previous arrows. `previousRank = movedFrom[id] ?? lastRanks-before[id]`; `rankDelta = previousRank - currentRank`. Lost when the provider is disposed.

`calculateExplainability` is the source for the merchant dashboard panels and the "9 reviews" claim on onboarding/role selection. `calculateRankingScore` delegates to it and currently has no caller.

## Map of the code
**Formula and scoring**
- `lib/ui/reviews/realtime_ranking_service.dart` -- `sentimentWeight` (0.0), `sentimentThreshold` (0.1), `calculateRankingScore`, `sentimentModifierFor`, `overallSentimentFromStored`, `calculateExplainability`, `calculateRankDirection`.
- `lib/ui/reviews/sentiment_service.dart` -- lexicon analyser EN/AR (MSA + Egyptian), pure Dart: `analyzeSync`, `overallSentiment`, `displayPhrase`, `_normalize` (curly apostrophe, then discovery's `foldForSearch`, then elongation). Order inside `analyzeSync`: phrases (`_phraseRaw`: fixed idioms, negatable phrases, `عمري ما` as negator, consumed oaths, sarcasm markers) -> comparative idiom (`_comparativeIdiomLength`: "مفيش أحسن من كده", "couldn't be happier") -> negators -> contrast markers (`_isContrastAt`) -> word lookup (`_lookup`: direct hit, then `_arabicStem` prefix/suffix only onto a lexicon word, then Egyptian `ما…ش`, then English `-ly`). Mixed reviews: `_beforeContrastWeight` 0.5 / `_afterContrastWeight` 1.25. Sarcasm: marker + negative evidence (a negative hit or a `_waitWordsRaw` duration) drops the positives. `ما` is not a general negator. Idioms emit no key phrase; Arabic matches emit the stem. Runs at review write (`ui ReviewRepository.addReview` stores `metadata.sentiment` = `{score, label, keyPhrases}`) and for mention chips. **Any lexicon or rule change leaves stored scores stale: run `tool/rescore_review_sentiment.dart`.** Accuracy: reports 2026-09-16 and 2026-09-17.
- `lib/ui/reviews/sentiment_result.dart` -- `SentimentResult` (moved out of `Models/review.dart`, which re-exports it) so the analyser has no Flutter/Firebase import and runs under `dart run`.
- `tool/rescore_review_sentiment.dart` (outside OWNERS scope; ranking wrote it) -- reads every review (anon key, keyset paging, or `--input` JSON), re-analyses with the shipped analyser, prints label and store-label changes, and writes SQL files to `build/rescore_sentiment/` for the CTO: one UPDATE per file (one trigger run), guarded by `r.comment = v.comment`, replaces only `metadata->sentiment`, skips rows already current. `--include-unscored` fills pre-2026-09-07 rows (CTO decision). Run steps in the file header.
- `supabase/migrations/20260916_live_ranking_trigger.sql` -- block 0 opening checks (requires 20260912 and 20260914 restrict applied), `reviews_store_id_idx`, `ranking_sentiment_weight`, `ranking_sentiment_modifier`, `ranking_score`, `ranking_upsert_stores`, `ranking_rerank`, `refresh_top_ranks` (replaced), `ranking_on_reviews_change` + 3 triggers, owner/grant block, closing assertions, first run, read-only checks in the footer.
- `supabase/migrations/20260912_refresh_top_ranks.sql` -- original `refresh_top_ranks()` and the pg_cron schedule (`refresh_top_ranks`, `*/15 * * * *`). Its function body is superseded by 20260916; the schedule is not re-created there.

**Live ranking stream**
- `lib/providers/realtime_ranking_providers.dart` -- `RankedStoreWithMovement`, `rankingStreamProvider` (closures: `syncStoreDetails`, `boardCategoryKey`, `chosenDocsForCategory`, `emitNow`, `scheduleEmit`). Nothing else lives here since 2026-09-16.
- `lib/services/supabase/database/repositories/ranking_repository.dart` -- `getRankingStream` (whole table, `category` ignored), `getStoreDetailsBatch`, `captureMonthlySnapshot` (once per session), `getMonthlyMovers`. The rest of the file is a leaderboard API over `rankings`/`leaderboards` (see Dead code).

**Monthly snapshots / movers** (hidden: `AppConfig.showMonthlyRankMovement == false`)
- `supabase/migrations/20260907_add_monthly_movers.sql` -- table `ranking_snapshots`, `capture_monthly_ranking_snapshot()` (granted anon/authenticated), original `get_monthly_movers`.
- `supabase/migrations/20260908_fix_movers_category_case.sql` -- `get_monthly_movers(p_category, p_limit, p_min_stores=5)` with `lower()` matching.
- `lib/ui/pages/explore/monthly_movers_provider.dart` -- `MonthlyMover`, `monthlyMoversProvider`, fires capture fire-and-forget.

**Reviews: data**
- `lib/services/supabase/database/repositories/review_repository.dart` -- Supabase CRUD: `createReview` (UUID validation, `metadata.display_name/photo_url/sentiment`, never sends `is_verified`), `getUserReviewForStore`, `getStoreReviews` (no limit), `updateReview` (merges metadata only when sentiment passed), `addReviewReaction` upsert on `review_id,user_id`, `watchReviewReactions`, `addReviewLike` (writes `review_likes`, not counted).
- `lib/ui/reviews/review_repository.dart` -- UI-facing wrapper (same class name `ReviewRepository`): `watchStoreReviews` realtime stream + author hydration via `public_profiles`, `addReview` = insert-or-update with sentiment persisted, `addReaction`/`removeReaction`, `getStoreReviewsOnce`. Owner replies (2026-11-30): `ReviewReply`, `ReviewRepliesSnapshot` (`available` + `byReviewId`), `kMaxReplyLength` 1000 (runes), `isMissingRepliesTable` (PGRST205 / 42P01 / 404 / 'could not find the table'), `getStoreReplies` (one plain select `store_id = eq.X`, any failure -> unavailable), `upsertReply` (onConflict `review_id`, `.select()`, empty = refused), `deleteReply` (`.select()`, empty = refused).
- `lib/providers/review_providers.dart` -- providers for the review screens + `ReviewActionNotifier` (`submitReview`, self-review pre-check `_ownsStore`, emits `ReviewCreatedEvent`). Ownership: `StoreOwnership` (unknown/owner/notOwner), `storeOwnedByUser(store, userId)` (the one comparison), `storeOwnershipProvider(storeId)`. Replies: `storeReviewRepliesProvider(storeId)`.
- `lib/providers/store_review_provider.dart` -- older grab-bag of store/review FutureProviders; only `storeDetailProvider` and `userReviewsProvider` are watched.
- `lib/Models/review.dart` -- `Review.fromMap`: `is_verified`, `metadata.sentiment` -> `SentimentResult`, `likes_count` -> `helpfulCount`, `updated_at` -> `editedAt`. Still imports `cloud_firestore` for `Timestamp`.
- `lib/Models/review_reaction.dart` -- `ReviewReaction.fromMap` (`reaction_type`).

**Reviews: screens (2c, 2d, 4g)**
- `lib/ui/reviews/store_reviews_page.dart` -- shell, breakpoint switch, CTA shown only when `storeOwnershipProvider` is `notOwner`.
- `lib/ui/reviews/reviews_list.dart` -- `ReviewsListPage` (2c), `kReviewSorts`, `sortReviews`, `filterReviewsByStar`, `ReviewSortMenu`, `ReviewsEmptyFilterState`, `ReviewsListMessage`.
- `lib/ui/reviews/store_reviews_overview.dart` -- `StoreReviewsOverview` score anatomy card; `_Mentions` note uses `reviewsMentionsNote`.
- `lib/ui/reviews/review_aggregates.dart` -- pure `computeReviewAggregates`: average, star breakdown, `last30Days`, `helpfulVotes`, top-4 mentions; `earnsFreshnessBonus`, `earnsHelpfulBonus`.
- `lib/ui/reviews/review_item.dart` -- one review row, reactions Helpful/Love/Funny with optimistic state (`_toggleReaction`), helpful rank hint. `_ReviewReplySection` (draws nothing unless a reply exists or the viewer owns the store and replies are available), `_ReplyInset`, `_OwnerReplyActions` (Reply / Edit reply / Delete reply, text buttons, delete confirmed), `_ReplyComposer` (sheet; save failure shown inline). Used by 2c and 4g alike.
- `lib/ui/reviews/web/store_reviews_desktop.dart` -- 4g split layout.
- `lib/ui/reviews/write_review_sheet.dart` -- 2d; `kMaxReviewLength 500`, `kMinReviewLength 5`; `reviewToneNote` under the textarea and on the preview step.

**How a place is earned**
- `lib/ui/reviews/earned_page.dart` -- `EarnedPage`, `openEarned`. The one home for the explanation; other screens link to it with `openEarned`. Copy rule: no wording/sentiment claim while the weight is 0; per-store figures are that store's own terms, never caps as promises.

**Rank display**
- `lib/Widgets/store_rank_chip.dart` -- watches `storeRankIndexProvider` (owned by `feed`). Since the 2026-11-22 redesign both variants are the rank pill (`primaryContainer` / `onPrimaryContainer`, pill radius); `dense` changes size only.

**Redesign colour roles (2026-11-22), used across 2c/2d/4g:** cards `surfaceContainerLow` + 1px `outlineVariant`, r16, flat; insets and bar rails `surfaceContainer`; stars `tertiary` (the prototype's `--star`); the one filled button per surface (`Write a review` dock/column CTA, the sheet's Next/Submit) `primary` / `onPrimary`; reactions, filter pill, active star menu `primaryContainer` with `primary` ink; controls `outline` edge; muted text `onSurfaceVariant`. The phone dock is a flat bar (no fade).

## Providers
| Name | Type | Source | Watched by |
|---|---|---|---|
| `rankingStreamProvider` | `StreamProvider.autoDispose.family<List<RankedStoreWithMovement>, String category>` | `top_ranks` realtime stream (all rows) + `stores` batch details; `StoreUpdatedEvent` | `ranked_board.dart`, `discover_page.dart`, `stores_grid.dart`, `top_ranks_section.dart`, `monthly_movers_section.dart`, `ranked_desktop_page.dart`, `near_me_data.dart`, `near_me_no_location.dart`, `store_profile_data.dart`, `dashboard_desktop_data.dart`; invalidated by `near_me_page.dart`, Retry buttons |
| `monthlyMoversProvider` | `FutureProvider.autoDispose.family<List<MonthlyMover>, String>` | RPC `capture_monthly_ranking_snapshot` then `get_monthly_movers` | `monthly_movers_section.dart`, `ranked_desktop_rail.dart`, `feed_desktop_page.dart`; all behind `showMonthlyRankMovement` (false) |
| `storeReviewsProvider` (review_providers.dart) | `StreamProvider.family<List<Review>, String storeId>`, **not autoDispose** | `reviews` realtime stream `.eq(store_id)` + author hydration; self-invalidates on `ReviewCreatedEvent` for this store or any `reviews` change | `reviews_list.dart`, `store_reviews_desktop.dart`, `store_profile_data.dart`, `store_profile_desktop_card.dart` (storefront), `dashboard_data.dart`, `dashboard_desktop_orders.dart` (merchant) |
| `reviewReactionsProvider` | `StreamProvider.family<List<ReviewReaction>, (String storeId, String reviewId)>`, not autoDispose | `review_reactions` realtime `.eq(review_id)` | `review_item.dart` |
| `reviewSortProvider` | `StateProvider.family<String, String>` default `'helpful'` | local | `reviews_list.dart`, `store_reviews_desktop.dart` |
| `reviewStarFilterProvider` | `StateProvider.family<int?, String>` | local | same |
| `storeOwnershipProvider` | `Provider.autoDispose.family<StoreOwnership, String storeId>` | `currentUserIdProvider` + `selectedStoreStream(storeId)` | `store_reviews_page.dart`, `earned_page.dart`, `review_item.dart`; read in `WriteReviewSheet.show` |
| `storeReviewRepliesProvider` | `FutureProvider.autoDispose.family<ReviewRepliesSnapshot, String storeId>` | `review_replies` select by store; invalidated after an upsert/delete | `review_item.dart` |
| `reviewActionProvider` | `StateNotifierProvider<ReviewActionNotifier, AsyncValue<void>>` | ui `ReviewRepository.addReview` | `write_review_sheet.dart` |
| `reviewRepositoryProvider` (review_providers.dart) | `Provider<ReviewRepository>` (ui wrapper) | -- | `review_item.dart`, `write_review_sheet.dart`. **Different object** from `repository_providers.dart`'s Supabase repo |
| `storeDetailProvider` | `FutureProvider.family.autoDispose<StoreModel?, String>` | `StoreRepository.getStoreById`, invalidated on `StoreUpdatedEvent` | `write_review_sheet.dart` |
| `userReviewsProvider` | `FutureProvider.family.autoDispose<List<Map>, String userId>` | `reviews` by user | `you_data.dart` (accounts) |
| `storeRankingProvider` (review_providers.dart) | `FutureProvider.family<double, String>` | unshipped six-factor score | nobody |
| `reviewManagerProvider` (review_provider.dart) | `Provider<ReviewManager>` | Supabase review repo + `users` | nobody (file unimported) |
| `nearbyStoresProvider`, `searchStoresProvider`, `createStoreProvider`, `updateStoreProvider`, `storeStreamProvider`, `storeRatingProvider`, `storeReviewsProvider` (futures), `productReviewsProvider`, `productAverageRatingProvider`, `createReviewProvider`, `updateReviewProvider`, `deleteReviewProvider`, `reviewStreamProvider` (all `store_review_provider.dart`) | various | various | nobody |

## Data
| Object | Kind | Touched by |
|---|---|---|
| `top_ranks` (UNIQUE store_id, category; in `supabase_realtime`) | table | read: `RankingRepository.getRankingStream`; `storeRankIndexProvider` (feed). write: only the SECURITY DEFINER functions above. RLS: `top_ranks_read_all` SELECT only (after `20260914_restrict_ranking_writes.sql`) |
| `reviews` (`rating`, `comment`, `likes_count`, `title`, `is_verified`, `metadata`) | table | `ReviewRepository` create/select/update/delete; `watchStoreReviews` stream; triggers `reviews_live_ranking_*` (statement-level, 20260916), `tr_update_store_stats`, `reviews_reject_self`, `reviews_set_verified`; index `reviews_store_id_idx` (20260916) |
| `reviews.metadata.sentiment` | jsonb `{score -1..1, label, keyPhrases}` | written by ui `addReview` since 2026-09-07; read by `Review.fromMap`, `ranking_upsert_stores` (score only) |
| `review_reactions` (PK review_id, user_id) | table | `addReviewReaction` / `removeReviewReaction` / `watchReviewReactions`; trigger `review_reactions_sync_helpful` recounts `reviews.likes_count` |
| `review_replies` (PK review_id -> reviews, store_id, author_id, body 1..1000, created_at, updated_at; `20261130_review_replies.sql`, **not applied**) | table | ui `ReviewRepository.getStoreReplies` / `upsertReply` / `deleteReply`. Read by anyone; written by the store's owner only. Never read by the ranking |
| `review_likes` | table | only uncalled `likeReview`; not counted |
| `tr_update_store_stats` | trigger on reviews (row) | rewrites `stores.rating/review_count/updated_at` on every review write (`20260317_fix_top_ranks_and_rls.sql`), which fires `StoreUpdatedEvent` |
| `ranking_snapshots` | table | only via `capture_monthly_ranking_snapshot()` |
| `refresh_top_ranks()`, `ranking_upsert_stores(uuid[])`, `ranking_rerank(text[])` | functions | cron / trigger only; EXECUTE revoked from PUBLIC, anon, authenticated (service_role keeps `refresh_top_ranks`) |
| `ranking_score(...)`, `ranking_sentiment_modifier(double)`, `ranking_sentiment_weight()` | pure SQL functions | the writers; `ranking_sentiment_weight()` is the one-line switch for the wording term |
| `capture_monthly_ranking_snapshot()` | RPC | `RankingRepository.captureMonthlySnapshot`; daily cron `10 0 * * *` per CLAUDE.md -- **not in any migration file** |
| `get_monthly_movers(p_category, p_limit, p_min_stores)` | RPC | `RankingRepository.getMonthlyMovers` |
| `stores` | table (commerce/merchant) | `getStoreDetailsBatch`, `StoreRepository.getStoreById` |

## Contracts
### We depend on
- `feed`: `storeRankIndexProvider` / `StoreRankChipData` (`feed_providers.dart`) for the rank chip.
- `discovery`: `foldForSearch` from `lib/helpers/search_text.dart` (the analyser's Arabic folding; a change there changes sentiment scores); `latinScore`, `latinInt`, `localeInt` from `ranked_formatting.dart`; the category string passed to `rankingStreamProvider` comes from `normalizeDiscoverCategory` (`category_theme.dart`, platform).
- `platform`: `AppConfig` flags, `AppLogger`, event bus, `SupabaseDBService`, `StoreRepository` (storefront), `UserRepository`, `currentUserIdProvider`.
- `backend`: RLS on `reviews`/`review_reactions`, realtime publication, the helpful and review-integrity triggers, pg_cron jobs.
- lead (shared): `app_localizations.dart` strings, `design_tokens.dart`, `router.dart`, `repository_providers.dart` (`rankingRepositoryProvider`, `reviewRepositoryProvider`, `storeRepositoryProvider`).

### Others depend on us   (changing these needs a note in the report)
- `RankedStoreWithMovement` fields and `rankingStreamProvider(category)` semantics ('All' matched by identity; order score desc then store id; movement = last order change this session): discovery, storefront, merchant, near me.
- `RealtimeRankingService.calculateExplainability` map keys (`baseRating`, `confidence`, `weightedRating`, `helpfulnessBoost`, `freshnessBoost`, `sentimentModifier`, `rankingScore`): `dashboard_data.dart` (merchant), `onboarding_scaffold.dart`, `role_selection_screen.dart` (accounts).
- Caps 0.3 / 0.2 are **duplicated**: `ranked_desktop_hero.dart` (discovery), `dashboard_data.dart` (merchant).
- `storeReviewsProvider` (Stream of `Review`) and `Review` fields: storefront, merchant.
- `computeReviewAggregates` / `ReviewAggregates`: `store_profile_desktop_card.dart`.
- `WriteReviewSheet.show(context, storeId:)`: commerce order screens.
- `StoreRankChip(storeId:, dense:)`: feed, discovery, accounts.
- `monthlyMoversProvider` / `MonthlyMover`: discovery, feed (flag-gated).
- `userReviewsProvider` (raw maps with `likes_count`): `you_data.dart`.
- `top_ranks` column shape: `storeRankIndexProvider` (feed), `get_monthly_movers`.

## Rules and traps
- **Ledger:** no monthly movement copy while `showMonthlyRankMovement` is false; in-session movement is allowed. No verified-purchase claim about rank. "Helpful votes lift this store's rank, up to +0.30" only where `earnsHelpfulBonus`. "Freshness bonus earned" only where `earnsFreshnessBonus`. **No copy may say wording moves the score while `sentimentWeight` / `ranking_sentiment_weight()` is 0.**
- **The formula lives in two languages.** Change `public.ranking_score` (new migration, `CREATE OR REPLACE`) and `calculateExplainability` in one batch, plus the duplicated caps in `ranked_desktop_hero.dart` and `dashboard_data.dart`, `MARKETING_BRIEF.md` section 3 and CLAUDE.md. The trigger and the cron share `ranking_score`, so one SQL change covers both.
- **Turning the wording term on** is `CREATE OR REPLACE FUNCTION public.ranking_sentiment_weight() ... SELECT 0.05` (snippet in the migration header) + `RealtimeRankingService.sentimentWeight = 0.05` + the copy variant, together. The lexicon fix (done 2026-09-17) must come first, then stored `metadata.sentiment` scores must be re-analysed with `tool/rescore_review_sentiment.dart` and the SQL applied, because the server reads stored scores only. Stored scores are client-written (a reviewer can PATCH their own `metadata`): Known issue 18.
- Every function that writes `top_ranks` must be SECURITY DEFINER owned by postgres: no client role has a write policy, and the cron has no JWT. `20260914_restrict_ranking_writes.sql` and 20260916 block 5 both abort on an invoker writer.
- The review trigger swallows its own errors (WARNING). A broken formula therefore shows up as a board that only moves every 15 minutes, not as failed reviews. Check `updated_at` of a store's rows right after a review.
- Trigger and cron serialise on `pg_advisory_xact_lock(hashtext('public.top_ranks'))`. Any new `top_ranks` writer must take the same lock.
- **Two `storeReviewsProvider`s** (`review_providers.dart` stream of `Review`; `store_review_provider.dart` future of maps) and **two `reviewRepositoryProvider`s** (`review_providers.dart` vs `repository_providers.dart`). `write_review_sheet.dart` uses `show storeDetailProvider` for this reason.
- **Two classes named `ReviewRepository`** (`lib/ui/reviews/review_repository.dart`, `lib/services/.../review_repository.dart`). Resolve imports by path.
- **Two `storeStreamProvider`s**: `store_review_provider.dart` (unused) vs `lib/systems/providers.dart` (pos).
- `'All'` is matched by identity (case-sensitive) in `chosenDocsForCategory`; other boards match on `boardCategoryKey`.
- `emitNow()` rebuilds every `RankedStoreWithMovement` field by field: a new field not copied there resets to its default on every emission.
- Invalidating a derived provider does not refetch; invalidate `rankingStreamProvider(category)` itself.
- `capture_monthly_ranking_snapshot()` runs at most once per app session from the client and not at all while movers are hidden.
- Numerals (ratings, counts, ranks) stay Western via `AgoraTokens.numerals` / `latinInt`; mention chips print lexicon spellings via `SentimentService.displayPhrase`.
- `SupabaseDBService.select` has no default limit; `getStoreReviews` pulls a store's whole review set.
- The ownership checker lists files with `git ls-files -co`, so a deleted but unstaged file shows as UNOWNED until the deletion is staged.

## Dead code
No importer at all (by path, `lib/` and `test/`):
- `lib/Models/review_like.dart`, `lib/ui/pages/review_page.dart`, `lib/ui/reviews/reviews_style.dart`, `lib/ui/reviews/skeletons.dart`, `lib/providers/review_provider.dart`. (`reviews_widget.dart` and `review_form.dart` deleted 2026-11-30.)

Reachable only from the files above:
- `lib/Models/review_model.dart` <- `review_provider.dart` (also `test/review_model_test.dart`).

Deleted 2026-09-16: `supabase_top_ranks_writer.dart`, `services/top_ranks_writer.dart`, `ui/reviews/top_stores_repository.dart`, `Models/top_rank.dart`, `ui/Notification/realtime_ranking_list.dart`, and the providers only they used (`storeRankingCalculatorProvider`, `initializeRankingsProvider`, `storeRankStateProvider`, `refreshRankingProvider`, `previousRankingStateProvider`, `rankingDiffStreamProvider`, `RankingListDiff`, `PositionSwapEvent`), plus `RealtimeRankingService.isSignificantChange`.

Dead inside live files: `ranking_repository.dart` leaderboard API (its only callers are four `features_provider.dart` providers with no watchers); the unwatched providers in the table above; `ReviewActionNotifier.editReview` (empty body) and `likeReview` (no callers); ui `ReviewRepository.canSubmitReview`, `_wrapLegacyMap`; `RealtimeRankingService.calculateRankingScore` (no caller, kept as the documented mirror).

## Known issues
| # | Issue | Where | Status |
|---|---|---|---|
| 1 | Wording term is wired but weighted 0. Lexicon fixed 2026-09-17 (review-level AR 89.6% vs EN 92.9% on 109 self-written reviews); stored scores not yet re-analysed; a 2:1 happy store sits at mean ~0.08-0.13 in both languages, right on the 0.1 threshold | `sentiment_service.dart`; `ranking_sentiment_weight()` | open: backfill, live-sample check, then CTO decision |
| 18 | `reviews.metadata.sentiment.score` is written by the reviewer's device and nothing server-side checks it: a reviewer can PATCH any score onto their own review (noted by backend in `20260917_guard_derived_counts.sql`). Bounded ±w per store, but one review can decide a store with few text reviews | `reviews_update_own` policy | open, matters only when w > 0 |
| 3 | Every cron tick still restamps every `top_ranks` row (`updated_at`), so each open board gets one realtime event per row; coalesced to one emission client-side | `ranking_upsert_stores` | open, accepted (liveness check relies on it) |
| 4 | A helpful vote cascades: `reviews` UPDATE -> `tr_update_store_stats` -> `stores` UPDATE -> `StoreUpdatedEvent`, which makes every open board refetch that store's details | `realtime_ranking_providers.dart` `subEvents`, `20260317_fix_top_ranks_and_rls.sql` | open, smaller since 2026-09-16 (one store read, no reviews) |
| 6 | Freshness timestamps: SQL `created_at`; merchant dashboard `editedAt`; 2c/4g `createdAt` | `dashboard_data.dart` `dashboardStandingFrom` | open, merchant |
| 8 | `capture_monthly_ranking_snapshot` ranks per exact category, `get_monthly_movers` per `lower(category)` | `20260907_add_monthly_movers.sql` vs `20260908_...` | latent (movers hidden) |
| 10 | `storeReviewsProvider` and `reviewReactionsProvider` are not autoDispose; any review change invalidates every open store's stream | `review_providers.dart` | open |
| 13 | The daily snapshot cron job is in no migration | CLAUDE.md vs `supabase/migrations/` | CTO to confirm `cron.job` |
| 15 | Helpful votes counting has not been tested signed-in | CLAUDE.md | open, CTO |
| 16 | Store edits (category, name, photo, `is_active`) are not live on the board; cron within 15 minutes | 20260916 trigger scope | open, by design |
| 17 | The live trigger has never run: SQL parsed only | `20260916_live_ranking_trigger.sql` | CTO applies, then read-only checks + signed-in test |

## Where to start for common changes
- **Change the formula:** `public.ranking_score` in a new migration + `calculateExplainability`, then the duplicated caps (`ranked_desktop_hero.dart`, `dashboard_data.dart`), the strings `reviewHelpfulLiftsRank` / `reviewToneNote` / `reviewsMentionsNote`, `MARKETING_BRIEF.md` section 3 and CLAUDE.md.
- **Change the lexicon:** `sentiment_service.dart`; measure with the harness described in reports 2026-09-17 (`dart run` imports the shipped file by path); then `tool/rescore_review_sentiment.dart` so stored scores follow.
- **Turn the wording term on:** run `tool/rescore_review_sentiment.dart` and apply its SQL, check a live Arabic sample, decide Known issue 18, then the weight switch (Rules and traps) and the copy.
- **Change what triggers a live rescore:** `ranking_on_reviews_change` (column list in the UPDATE branch) and its three triggers.
- **Change board order or movement:** `emitNow` in `realtime_ranking_providers.dart` (keep the sort equal to `ranking_rerank`'s ORDER BY); check discovery's `rankDelta`/`previousRank` consumers (`ranked_desktop_rail.dart`, `rank_ladder.dart`, `top_ranks_section.dart`, `storefront.dart`).
- **Fix a category board filter:** `chosenDocsForCategory` + `boardCategoryKey`; coordinate the key contract with discovery.
- **Change what a review row shows or how reactions work:** `review_item.dart`, `review_repository.dart`, `review_reaction.dart`; the helpful count comes from the backend trigger.
- **Change sorting/filtering on 2c/4g:** `reviews_list.dart` `kReviewSorts`, `sortReviews`, `reviewSortProvider` default.
- **Change the write flow or validation:** `write_review_sheet.dart` and `ReviewActionNotifier.submitReview` / ui `ReviewRepository.addReview`.
- **Score anatomy / mentions:** `review_aggregates.dart` (pure), rendered by `store_reviews_overview.dart`; also consumed by 4b.
- **Rank chip:** `store_rank_chip.dart` for display; the rank itself comes from `feed_providers.dart` (feed).
- **Monthly movers:** `monthly_movers_provider.dart`, `ranking_repository.dart`, SQL in the two movers migrations; gated by `app_config.dart`.
- **Any new visible string:** request it from the lead (en map, ar map, getter); plurals via `_countPhrase`.
