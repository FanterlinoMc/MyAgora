# Team `ranking` -- reports

Append-only. One entry per task, newest entry at the bottom.

## 2026-09-13 -- Team formed: state of the lane
- **Built:** none -- baseline
- **Fixed:** none -- baseline
- **Planned:** (map: `docs/engineering/teams/ranking.md`, issue numbers refer to its Known issues table)
  1. `bug` -- Copy claims review wording moves the score by up to +/-0.05 (`reviewToneNote` on 2d, `reviewsMentionsNote` on 4g, `app_localizations.dart:565-567`, `:1548-1549`), but no production scorer applies sentiment: the client recompute omits it (`realtime_ranking_providers.dart:269-274`) and the SQL omits it by design (`20260912_refresh_top_ranks.sql:27-40`). Only the dev-only native writer passes it. Either the copy changes or item 12 is approved. Until then it is an unsourced claim.
  2. `bug` -- Category boards filter `top_ranks.category` exactly on the server (`ranking_repository.dart:23-24`), which defeats the client's lowercase match (`realtime_ranking_providers.dart:162-164`) and discovery's aliases (`category_theme.dart:98-111`). Fix inside `getRankingStream`/`chosenDocsForCategory` after confirming the key contract with discovery.
  3. `risk` -- Cut the client metric fan-out. The server now writes scores every 15 minutes, and every cron tick updates every `top_ranks` row twice, so each open board re-emits and refetches up to 24 stores' full review sets (`realtime_ranking_providers.dart:444-466`, `:398-440`). Proposal: the board reads `ranking_score`, `helpful_count`, `reviews_last_30_days` from the row it already streams. This also removes issues 6 and 7 from the board (mixed client/server scores, `updated_at` freshness). It is a speed fix, and CLAUDE.md already names it as the next one.
  4. `bug` -- Freshness is counted from three different timestamps (issue 6). Standardise on `created_at` in `buildMetrics`, and ask merchant to do the same in `dashboard_data.dart:240`.
  5. `bug` -- Review rows are stamped with `DateTime.now().toIso8601String()`, which carries no UTC offset (`review_repository.dart:67-68`, `:202`). First confirm on one live row, then send UTC or let the column defaults apply.
  6. `risk` -- `storeReviewsProvider` and `reviewReactionsProvider` are not autoDispose, and the first invalidates on any review change for any store (`review_providers.dart:14-26`, `:31-38`). Make both autoDispose and narrow the invalidation. Storefront and merchant watch the first, so they get a note.
  7. `risk` -- Review author hydration reads the `users` table (ui `review_repository.dart:183` -> `user_repository.dart:55-62`), which `20260912_protect_user_contact.sql` limits to the caller's own row. Read `public_profiles` first and fall back to the table, as `favorite_repository` does.
  8. `risk` -- Delete the 12 dead files and the dead providers and methods listed in the map's Dead code section. The name clashes they create (two `storeReviewsProvider`s, two `reviewRepositoryProvider`s, two `storeStreamProvider`s) are a real trap.
  9. `risk` -- Retire `SupabaseTopRanksWriter`. It is now a second writer competing with pg_cron on dev native builds, with sentiment and raw-category ranks (`supabase_top_ranks_writer.dart:112-123`, `:190`). Needs `main.dart`.
  10. `risk` -- Correct stale comments in lane files that still say the helpful migration is unapplied, or that nothing writes scores: `review_item.dart:21-23`, `realtime_ranking_providers.dart:50-52`, `top_ranks_writer.dart:6-10`, and the header of `20260912_refresh_top_ranks.sql` (`:4-12`, `:42-47`, via backend).
  11. `bug` (latent, movers hidden) -- `capture_monthly_ranking_snapshot` ranks per exact category (`20260907_add_monthly_movers.sql:79`), while `get_monthly_movers` ranks per `lower(category)` (`20260908_fix_movers_category_case.sql:75`). Needs a backend migration before movers are switched on.
  12. `proposed feature -- needs CTO approval` -- Reinstate the sentiment term server-side from the score `addReview` already persists in `reviews.metadata.sentiment` (since 2026-09-07), as the SQL header itself recommends (`20260912_refresh_top_ranks.sql:38-40`). Rows older than that carry no stored sentiment.
- **Needs from the lead:**
  - After the CTO's sentiment decision, edit `reviewToneNote` (en `app_localizations.dart:565`, ar `:2329`) and `reviewsMentionsNote` (en `:1548`, ar `:3382`) so they stop claiming a score effect, unless item 12 is approved.
  - `lib/main.dart:185-193`: stop starting `SupabaseTopRanksWriter` (item 9). `:200`: drop the read of the no-op `initializeRankingsProvider` when item 8 lands.
  - OWNERS: `test/review_model_test.dart` and `test/sentiment_service_test.dart` have no owner (OWNERS has no `test/` entries) and test ranking files; assign them to `ranking`.
  - OWNERS: consider carving `storeRankIndexProvider`, `StoreRankChipData` and `sortPostsByStoreRank` out of `lib/providers/feed_providers.dart:42+` into a ranking-owned file. They derive rank from `top_ranks` with their own category-rank-wins rule, and our `store_rank_chip.dart` consumes them, so today a ranking-policy change means editing a feed file.
  - CLAUDE.md, "The ranking -- what is actually true": the `sentimentModifier` term is presented as shipped, and "server scores differ by at most +/-0.05" implies the client applies it. Neither live path applies it. Also record that the board overrides server scores with a client recompute, so `top_ranks.rank` never reaches the board.
  - `MARKETING_BRIEF.md`: `:61-65` names `supabase_top_ranks_writer.dart` as "the live writer", but it is dev-only and non-web. The `:101-112` correction ("helpfulness term is inert") went stale when the migration was applied. `:126-133` ("Sentiment is now a live ranking factor") is false in production.
- **Needs from other teams:**
  - backend -> `supabase/migrations/20260317_fix_top_ranks_and_rls.sql:33-36`: `top_ranks_write_auth` lets any authenticated user insert, update or delete ranking rows over REST. Restrict writes to `service_role`, in a new migration. `refresh_top_ranks()` is SECURITY DEFINER and is unaffected.
  - backend -> new migration: `capture_monthly_ranking_snapshot` with `PARTITION BY lower(category)` (item 11), and the daily `capture_monthly_ranking_snapshot` cron job, which exists only as SQL handed to the CTO and is in no migration file.
  - backend -> `20260912_refresh_top_ranks.sql:219-233`: the rank UPDATE rewrites every row every run, with no change filter. Consider `WHERE t.rank IS DISTINCT FROM r.rnk` to cut realtime traffic. Trade-off: `last_rank` would then mean "the previous different rank". Keep the upsert's `updated_at` stamp, which CLAUDE.md uses as the liveness check.
  - discovery -> confirm which category string `rankingStreamProvider` should match: `normalizeDiscoverCategory` aliases, such as `restaurants` -> `Local & Flavor`, or the raw `top_ranks.category`. Note that `ranked_desktop_hero.dart:49-54` duplicates the 0.3/0.2 caps.
  - merchant -> `lib/ui/store/components/dashboard_data.dart:240` counts freshness from `editedAt`, and `:170-172` duplicates the caps. Align once item 4 is decided.
  - feed -> if the carve-out above is declined, keep `storeRankIndexProvider`'s category grouping lowercase, in step with the SQL.
  - platform -> `lib/config/app_config.dart:30-37` ("KNOWN GAP: nothing writes ranking scores in a production build") is stale since pg_cron.
- **Needs from the CTO:**
  - Decide sentiment: change the two strings (item 1), or approve item 12.
  - Confirm in `cron.job` that both `refresh_top_ranks` (`*/15 * * * *`) and `capture_monthly_ranking_snapshot` (`10 0 * * *`) exist and have run. The second cannot be confirmed from the repo.
  - Signed-in test: mark a review Helpful, then check `reviews.likes_count` and, after the next tick, `top_ranks.helpful_count`. This is still untested (CLAUDE.md).
  - Compare one freshly written review's `created_at` with the real time, to confirm or clear item 5.
  - Approve the backend `top_ranks` write-policy change above. It affects the ranking's integrity.
- **Files touched:** `docs/engineering/teams/ranking.md`, `docs/engineering/reports/ranking.md`
- **Verified:**
  - Ran `bash tool/check_team_ownership.sh ranking`: 35 files, exit 0. Read all 35 in full.
  - Built the import graph by grepping `import`/`export` lines for every basename in `lib/` and `test/`, then resolving by path. 9 files have no importer, and 3 more are reachable only from those 9.
  - Found every provider's watchers by grepping its name.
  - Compared the formula term by term across `realtime_ranking_service.dart`, `buildMetrics`, `SupabaseTopRanksWriter` and `refresh_top_ranks()`.
  - Grepped migrations for `top_ranks`, `review_reactions`, `review_likes` and `reviews` policies, triggers, realtime publication and cron. No migration contains the snapshot cron job.
  - Checked `git status`: only `lib/Widgets/store_rank_chip.dart` is modified in the lane, and `AgoraTokens.localized` exists at `design_tokens.dart:1077`.
  - Ran `dart format --output=none --set-exit-if-changed` on `store_rank_chip.dart`, `realtime_ranking_providers.dart` and `write_review_sheet.dart`. All three parse. The exit code 1 comes from `--set-exit-if-changed`: those files have pre-existing style drift. It is not a parse failure, and nothing was written.
- **Not verified:**
  - Anything live: that the cron jobs exist, realtime emission counts and the real cost of the fan-out, the actual category casing in `top_ranks` rows, the stored offset of review timestamps, and how the `users` RLS change affects author names.
  - Visual rendering of 2c, 2d and 4g.
  - No analyze, build or test was run.

## 2026-09-14 - Fix pass batch 2: category boards, review authors, stream errors, writer retired, UTC review timestamps
- **Built:** none
- **Fixed:**
  - **Category boards matched the category exactly on the server** (`getRankingStream` `.eq`), so the app's lowercase match and discovery's aliases never applied. The stream no longer filters on the server (it stays live, signature unchanged); boards match in Dart on `boardCategoryKey` = `normalizeDiscoverCategory(x).toLowerCase()` for both the requested board and each row, and keep one row per store (highest score). `'All'` is unchanged. Callers pass either discovery's pill keys or a store's raw first category (store profile, dashboard); both now resolve to the same board.
  - **Review authors were read from `users`**, which the contact-privacy migration closes to other readers. `_hydrateReviewAuthors` does one batched `public_profiles` read, falling back to `users` only if the view read throws.
  - **A failed `top_ranks` subscription never reached the board.** The listen forwards errors (`controller.addError`), so discovery's new Retry state works.
  - **`SupabaseTopRanksWriter` retired.** `main.dart` no longer starts or stops it or reads `initializeRankingsProvider`; four now-unused imports removed. The file stays with a RETIRED header. (This batch held `main.dart` for this change.)
  - **Review timestamps had no UTC offset.** Create and update send `DateTime.now().toUtc().toIso8601String()` (no trigger sets `updated_at`). New rows only.
  - Stale comments corrected in `review_item.dart`, `realtime_ranking_providers.dart`, `top_ranks_writer.dart`, `ranking_repository.dart`.
  - (Lead, same pass) `reviewToneNote` and `reviewsMentionsNote` no longer claim wording moves the score, in both languages.
- **Planned:** `risk` every board now wakes on any `top_ranks` change and refetches up to 16 stores - coalesce emissions. **Proposed - needs CTO approval:** cut the client metric fan-out so the board reads the server's scores (changes what the board shows). Dead code now unreferenced: `initializeRankingsProvider`, `supabase_top_ranks_writer.dart`. Stale header comments in `20260912_refresh_top_ranks.sql:4-12,42-47`.
- **Needs from the lead:** map corrections for `teams/ranking.md` (entry point, trap on category filtering, providers, data table, dead code, line shifts).
- **Needs from other teams:** discovery, storefront, merchant -> category boards merge alias and case variants, so some boards grow and rank numbers can change on Ranked, the store profile standing and the dashboard caption. storefront (`store_profile_data.dart:36-37`), platform (`app_config.dart:29-38,56`, `enableTopRanksWriter` has no consumer), feed (`feed_providers.dart:31`) -> stale comments.
- **Needs from the CTO:** apply `20260914_restrict_ranking_writes.sql`; read-only checks `select count(*) from top_ranks;` and the PostgREST Max rows setting (a stream's first load is capped by it); signed-in tests that other people's review names appear on 2c/4g and a new review's `created_at` matches real time.
- **Files touched:** `providers/realtime_ranking_providers.dart`, `ranking_repository.dart`, `ui/reviews/review_repository.dart`, `services/.../review_repository.dart`, `main.dart`, `supabase_top_ranks_writer.dart`, `top_ranks_writer.dart`, `ui/reviews/review_item.dart`
- **Verified:** team parse check (8 files) and invisible-character scan clean; greps for leftovers in `main.dart`; no `updated_at` trigger on `reviews`. **Not verified:** live `top_ranks` size, `public_profiles` answers, stored timestamp offsets, rendering; analyze runs at batch end.
