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

## 2026-09-16 — Live ranking: review trigger rescores top_ranks, board reads server scores, wording term wired at weight 0
- **Built:**
  - **`supabase/migrations/20260916_live_ranking_trigger.sql`** (not applied). Three statement-level triggers on `reviews` (AFTER INSERT / UPDATE / DELETE, transition tables, one function `ranking_on_reviews_change`) rescore only the stores a statement touched and re-rank only their categories, in the same transaction; realtime pushes the rows, so movement shows within about a second instead of up to 15 minutes. Why statement-level: one rescore per store per statement, where row-level would re-rank the 'All' board once per row on any bulk UPDATE (e.g. the `likes_count` backfill in `20260910_wire_review_helpful.sql`). Star ratings are `reviews.rating` (no separate table). Helpful votes arrive through the existing cascade (`review_reactions` -> `sync_review_helpful_count` UPDATEs `reviews.likes_count` -> the UPDATE trigger), so no second trigger on `review_reactions` (it would rescore twice per vote); block 0 warns if that sync trigger is missing. An UPDATE that changes none of `store_id`, `rating`, `likes_count`, `created_at`, `comment`, `metadata->sentiment` rescores nothing.
  - One formula for both paths: `ranking_score(...)`, `ranking_sentiment_modifier(mean)`, `ranking_sentiment_weight()`. Writers `ranking_upsert_stores(uuid[])` (NULL = all) and `ranking_rerank(text[])` (window over `top_ranks` rows of the given `lower(category)` keys, writes only rows whose rank changed, stamps `rank_updated_at` only then; `updated_at` stamped on every rescored row as before). `refresh_top_ranks()` is replaced to use them; the `*/15` job is unchanged and stays the backstop (full rebuild + stale-row delete).
  - Safety: all writers SECURITY DEFINER, owner postgres, `search_path = public, pg_temp`; trigger errors are caught and logged as WARNING, so a ranking bug can never block a review write; trigger and cron serialise on one advisory xact lock (no deadlock over the 'All' board); opening checks refuse to run before `20260912_refresh_top_ranks.sql` and `20260914_restrict_ranking_writes.sql`; closing block re-runs the restrict migration's invoker-writer assertion and fails if `top_ranks` has any non-SELECT policy; EXECUTE on `refresh_top_ranks`/`ranking_upsert_stores`/`ranking_rerank` revoked from PUBLIC, anon, authenticated. Index `reviews_store_id_idx` added (no migration indexed `reviews(store_id)`). Eleven read-only checks and one signed-in test are in the file's footer.
  - **Sentiment term (feature 19), wired, weight 0.00.** Definition, matching Dart: Dart's `SentimentService.overallSentiment` averages per-review scores over non-blank texts, > 0.1 positive, < -0.1 negative, else neutral, null if no text; `calculateRankingScore` maps positive/negative/other to +w/-w/0. SQL: mean = AVG over the store's reviews with non-blank `comment` of `metadata.sentiment.score` clamped to -1..1 (in NUMERIC, so a bad stored value cannot overflow and abort the cron), 0 where the row has no numeric score (reviews before 2026-09-07); NULL when no text -> 0. Modifier = +w if mean > 0.1, -w if < -0.1, else 0; clamp 0-5 as today. One stated divergence: Dart re-analyses text; the server reads stored scores, so an old review counts 0 per the CTO rule. Dart mirror: `RealtimeRankingService.overallSentimentFromStored`. The weight is `ranking_sentiment_weight()` = 0.0 and `RealtimeRankingService.sentimentWeight` = 0.0; turning it on is a one-statement `CREATE OR REPLACE` (snippet in the migration header) plus the Dart constant.
  - **Board reads `top_ranks` directly** (`lib/providers/realtime_ranking_providers.dart`). No per-store review refetch, no client scoring, no `ReviewCreatedEvent`/`GenericTableChangeEvent` listeners; score, rating, count, helpful, last-30 and `updated_at` come from the row. Store details are still fetched once per store (and on `StoreUpdatedEvent`). Emissions after the first are coalesced for 300 ms, so a cron tick or a category re-rank is one board update. Order = `ranking_score` desc then `store_id` asc, the server's `ORDER BY`, so on a single-partition board the position equals `top_ranks.rank`. Not ordered by `row.rank` on purpose: alias-merged boards ('Restaurants' + 'Local & Flavor') and 'All' fallbacks combine rows from different rank partitions, whose rank sequences collide. In-session movement is kept and made sturdier: arrows show the rank before the last update that changed the order, and an update that moves nobody (cron restamp) no longer clears them. `AppConfig.showMonthlyRankMovement` untouched (false). Unmigrated database: rows move every 15 minutes (cron), which the board shows as-is.
  - `lib/ui/reviews/realtime_ranking_service.dart`: `calculateRankingScore` delegates to `calculateExplainability` (one copy); negative helpful/last-30 inputs clamped to 0 like the SQL; `sentimentWeight`, `sentimentThreshold`, `sentimentModifierFor`, `overallSentimentFromStored` added; `isSignificantChange` (dead) removed. Explainability map keys unchanged.
- **Fixed:**
  - The board mixed client and server scores in one sort and refetched up to 24 stores' full review sets on every `top_ranks` change (map issues 3 and 7): cause, the client recompute that predated the server job; fixed by reading server rows only.
  - Freshness on the board counted `updated_at` (an edited old review became fresh); now the server's `created_at` count is shown.
  - `refresh_top_ranks()` was left EXECUTE-able by anon and authenticated (20260912 revoked PUBLIC only, while Supabase grants those roles directly), so any shopper could fire a full recompute over RPC; revoked in 20260916.
  - `refresh_top_ranks()` rewrote every row's `last_rank`/`rank` every tick; now only rows whose rank moved (fewer realtime events). `last_rank` now means "rank before the most recent move" (nothing reads it).
  - The 30-day cutoff used `timezone('utc', now())` (a timestamp without zone, correct only in a UTC session); now `now()`.
  - Dead code deleted (README rule 11, each proven unimported by path): `lib/services/supabase/realtime/supabase_top_ranks_writer.dart`, `lib/services/top_ranks_writer.dart`, `lib/ui/reviews/top_stores_repository.dart` (imported only by the previous file), `lib/Models/top_rank.dart`, `lib/ui/Notification/realtime_ranking_list.dart`; and the providers only they used: `storeRankingCalculatorProvider`, `initializeRankingsProvider`, `storeRankStateProvider`, `refreshRankingProvider`/`RefreshRankingNotifier`/`RefreshRankingState`, `previousRankingStateProvider`, `rankingDiffStreamProvider`, `RankingListDiff`, `PositionSwapEvent`. OWNERS entries removed; the new migration added.
- **Sentiment accuracy check** (classifier `SentimentService.analyzeSync`, copied unchanged to a temp dir and run with `dart run`; 22 English + 22 Arabic realistic reviews, self-written and self-labelled; no live rows could be sampled):

  | Set | Correct | Polarity flips (pos<->neg) | Polar read as neutral | Neutral read as polar |
  |---|---|---|---|---|
  | English (22) | 18 (82%) | 1: "I wouldn't recommend this place" -> positive (`wouldn't` is not a negator) | 3: sarcasm x2 ("Oh great, ... three days late"; "Thanks a lot" after an hour's wait), "Not the worst, but not worth the hype" | 0 |
  | Arabic (22) | 12 (55%; ~64% if the two debatable mixed golds are relabelled) | 0 | 8: "تجربة جميلة والناس محترمين" (جميلة/محترمين not matched: suffix forms), "ولا أروع من كده" and "مفيش أحسن من كده" (idioms), sarcasm "يا سلام على السرعة...", "المقاس مش مظبوط", "نصابين", "مش بطال" (Egyptian "not bad"), "الطلب وصل في معاده" | 2: "مش وحش بس الأسعار غالية شوية" (غالية not matched), "كويس بس مش أحسن حاجة" |

  | Store-level (what the modifier reads) | English | Arabic |
  |---|---|---|
  | all-positive reviews | mean 0.375 -> positive | mean 0.120 -> positive (just over 0.1) |
  | all-negative reviews | mean -0.165 -> negative | mean -0.194 -> negative |
  | 2 happy : 1 unhappy | mean 0.167 -> **positive (+w)** | mean 0.022 -> **neutral (0)** |

  Negation that works: "not bad", "not good", "never disappointed", "مش حلو", "مش لذيذ". What fails is Arabic recall (no clitic `و`/suffix `ة`,`ين` handling, missing Egyptian forms بطال/مظبوط/أحسن/نصابين/اتأخر) and sarcasm in both languages. **Recommendation: ship the term at 0 until fixed.** At 0.05 an Arabic-reviewed store that is 2:1 happy forgoes a bonus that the same English-reviewed store earns: a language-dependent handicap in the public ranking, on a board where ±0.05 decides close pairs. Errors are rarely sign flips, so the term is safe to enable once Arabic recall is raised and stored scores are re-analysed.
- **Planned:**
  - **proposed — needs CTO approval:** raise Arabic recall in `sentiment_service.dart` (strip a leading `و`/`ف`/`ب`, fold `ة`/`ات`/`ين` endings before lookup, add بطال/مظبوط/أحسن/أروع/نصاب/اتأخر/محترمين-type forms, add `wouldn't`/`shouldn't`/`couldn't` negators), re-run the 44-review set plus live Arabic rows (migration check 10), then a one-off re-analysis of stored `metadata.sentiment` (Dart job or Edge function; the SQL cannot run the lexicon), then the weight switch and copy.
  - Delete the remaining dead review files (`review_page.dart`, `reviews_widget.dart`, `review_form.dart`, `reviews_style.dart`, `skeletons.dart`, `review_provider.dart`, `review_like.dart`, `review_model.dart` + its test) in a review-area pass.
  - After the migration is live: measure realtime events per cron tick and whether the 300 ms coalesce is enough.
- **Needs from the lead:**
  - OWNERS already edited under rule 11 (removed `realtime_ranking_list.dart`, `top_ranks_writer.dart`, `supabase_top_ranks_writer.dart`, `top_rank.dart`; added `supabase/migrations/20260916_live_ranking_trigger.sql ranking`). Stage the five deletions: `check_team_ownership.sh` reads `git ls-files -co`, so an unstaged deletion shows as UNOWNED.
  - `app_localizations.dart` comment above `rankedMovingNowWindow` ("measured against the previous emission"): now "against the last update that changed the order"; the string "on the last update" stays true. The comment above `reviewToneNote` ("the board's client recompute does too") is stale: nothing recomputes in the client now, and the server term is wired at weight 0.
  - `lib/main.dart` comment near `refresh_top_ranks` ("The client `SupabaseTopRanksWriter` is retired"): the file is now deleted.
  - **Copy (CTO signs off; paste only the variant matching the weight):**

    Variant A, weight 0 (recommended now): no change; the live strings already say wording does not count and stay true.

    Variant B, weight 0.05 (only after the lexicon fix and the weight switch, same batch):

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `reviewToneNote` | get | At least 5 characters. Your stars count towards the store's score, and your wording counts a little too. | خمسة أحرف على الأقل. نجومك تُحتسب في نتيجة المتجر، وصياغة كلامك تُحتسب قليلًا أيضًا. | `write_review_sheet.dart` (step 2 note under the textarea, replaced by `_textError`; step 3 preview note) |
    | `reviewsMentionsNote` | get | Read from review wording in English and Arabic. Wording moves the score only a little, enough to separate two close stores. | مستخلصة من صياغة التقييمات بالعربية والإنجليزية. للصياغة أثر بسيط في النتيجة، يكفي للترجيح بين متجرين متقاربين فقط. | `store_reviews_overview.dart` (`_Mentions` note, when `metrics.explainsMentions`; 2c and 4g) |

    No digits in either, so no U+200E marks are needed.
  - **`MARKETING_BRIEF.md` (flagged; do not edit until the CTO decides).** Replace the §3 paragraph pair starting "**Sentiment is now a live ranking factor** (changed 2026-09-07)" through "it's a lexicon, not a model." with, for weight 0:

    > **Review wording does not affect rank.** The ranking server can apply a bounded ±0.05 wording modifier, read from the sentiment each review stores when it is written (a bilingual English/Arabic keyword lexicon with negation handling, not a model). It is switched off (weight 0) since 2026-09-16: tested on English and Egyptian-Arabic reviews, the lexicon read Arabic reviews as neutral far more often than English ones, which would have given English-reviewed stores an edge. Do not claim wording, tone or "sentiment" moves rank.

    or, for weight 0.05:

    > **Review wording counts a little.** The server adds a bounded ±0.05 modifier from the sentiment each review stores when written (English/Arabic keyword lexicon with negation handling; reviews before 2026-09-07 count as neutral). On a 0–5 scale it separates close stores and nothing more. "Review wording is taken into account" is fair; "AI analyses your reviews" is not.

    Same decision also fixes: the §3 "live writer `supabase_top_ranks_writer.dart:109`" sentence (file deleted; scores are written by `public.ranking_score` via the review trigger and the 15-minute job), the §3 helpfulness "not applied yet" correction (applied 2026-09-12), the features bullet "contributes a small ±0.05 ranking modifier", the ⚠️ "Sentiment wording ... *is* a live ranking factor" caveat, and the 🚨 "no ranking scores are written in a production build" caveat (false since pg_cron; with the trigger the board is live within seconds).
  - **CLAUDE.md, "The ranking — what is actually true" (proposed text, lead's file):** replace the `⚠️ No production scorer applies sentimentModifier` paragraph and the first and fourth bullets with:

    > The formula lives in SQL as `public.ranking_score` (`20260916_live_ranking_trigger.sql`), used by both writers, and in Dart as `RealtimeRankingService.calculateExplainability` (breakdown screens only). Keep them identical.
    >
    > **⚠️ The wording term is wired but weighted 0.** `sentimentModifier` = ±w when a store's mean stored `reviews.metadata.sentiment.score` (blank text excluded, missing = 0) is beyond ±0.1; w = `public.ranking_sentiment_weight()` = `RealtimeRankingService.sentimentWeight` = 0.0, because the lexicon under-reads Arabic (ranking report 2026-09-16). No copy may say wording counts while w is 0.
    >
    > - **Scores are written server-side, live.** Three statement-level triggers on `reviews` rescore the touched store and re-rank its categories in the review's transaction (helpful votes arrive through `likes_count`). `pg_cron` job `refresh_top_ranks` (`*/15 * * * *`) is the backstop full rebuild. `updated_at` is stamped on every rescored row and `rank_updated_at` only when a rank changes; watch `updated_at` to tell whether the job is alive. A trigger failure is logged as a WARNING and never blocks the review.
    > - The board reads `top_ranks` rows directly and does no per-store work; order is score desc then store id, the server's order.
- **Needs from other teams:**
  - discovery -> no code change needed; `RankedStoreWithMovement` fields and `rankingStreamProvider(category)` signature are unchanged. Behaviour notes: (1) exact score ties now order by store id instead of review count (matches the server); (2) `rankDelta`/`previousRank` now persist until the order changes again, instead of clearing on every emission; (3) scores on the board move when the server rescores (instantly after the migration, every 15 min before). Stale comments: `ranked_desktop_rail.dart` header ("`previousRanks` is overwritten on every emit"), `storefront.dart` above the movement pill ("against the previous emission"), `ranked_formatting.dart` and `ranked_desktop_hero.dart` headers citing `calculateRankingScore` as the board's scorer (the board's scorer is now `public.ranking_score`).
  - merchant -> `lib/ui/store/components/dashboard_data.dart` `dashboardStandingFrom`: count freshness from `review.createdAt` (the server counts `created_at`; the comment claiming it matches `buildMetrics` is stale, `buildMetrics` is deleted). Exact diff:
    ```
    -    final stamp = review.editedAt ?? review.createdAt;
    +    final stamp = review.createdAt;
    ```
    and, **optional now, required only in the batch that raises the weight** (a no-op at weight 0; not urgent):
    ```
       final terms = RealtimeRankingService.calculateExplainability(
         averageRating: averageRating,
         reviewCount: reviews.length,
         helpfulCount: helpfulCount,
         reviewsLast30Days: reviewsLast30Days,
    +    overallSentiment: RealtimeRankingService.overallSentimentFromStored(
    +      reviews.map((r) => (text: r.text, storedScore: r.sentiment?.score)),
    +    ),
       );
    ```
    Stale comments: `dashboard_data.dart` header ("`rankingStreamProvider` recomputes `ranking_score` client-side"), `dash_bord.dart` header, `dashboard_desktop_climb.dart` header (sentiment "has no pending fix": it is now wired at weight 0).
  - feed -> `lib/providers/feed_providers.dart` doc comment above `storeRankIndexProvider` names `SupabaseTopRanksWriter._assignRanks` as the rank writer; the file is deleted and ranks come from `ranking_rerank`.
  - platform -> `lib/config/app_config.dart` `enableTopRanksWriter` and its comments: no consumer since the writer was deleted; remove.
  - backend -> optional review of `20260916_live_ranking_trigger.sql` before the CTO applies it (it replaces `refresh_top_ranks()`, adds `reviews_store_id_idx` and three triggers on `reviews`).
- **Needs from the CTO:**
  - **Apply `supabase/migrations/20260916_live_ranking_trigger.sql`**, after `20260914_restrict_ranking_writes.sql` (block 0 aborts if `top_ranks_write_auth` still exists) and after `20260912_refresh_top_ranks.sql` (applied). Position in the queue: after the seven `20260914_*` and `20260915_pos_submit_order.sql`; it does not depend on the other `20260916_*` files (none touches `reviews`, `top_ranks` or these functions). The app works before and after.
  - Then run the read-only checks in the migration footer (definer/owner, grants, 3 triggers, SELECT-only policy, both `cron.job` rows, ranks 1..n per category, `updated_at` liveness, weight = 0, stored-sentiment coverage, a sample of live Arabic reviews) and the signed-in test: write or edit a review and see that store's `top_ranks.updated_at` seconds old; mark a review Helpful and see `helpful_count` move.
  - **Decide the wording weight:** recommendation 0 (as shipped) until the Arabic lexicon fix is approved and done. Copy variant A (no change) goes with 0; variant B only with 0.05.
  - Approve the proposed lexicon fix + stored-score re-analysis (Planned).
- **Files touched:**
  - added `supabase/migrations/20260916_live_ranking_trigger.sql`
  - rewritten `lib/providers/realtime_ranking_providers.dart`, `lib/ui/reviews/realtime_ranking_service.dart`
  - deleted `lib/services/supabase/realtime/supabase_top_ranks_writer.dart`, `lib/services/top_ranks_writer.dart`, `lib/ui/reviews/top_stores_repository.dart`, `lib/Models/top_rank.dart`, `lib/ui/Notification/realtime_ranking_list.dart`
  - `docs/engineering/OWNERS`, `docs/engineering/teams/ranking.md`, `docs/engineering/reports/ranking.md`
- **Verified:**
  - Gate `bash tool/team_verify.sh --team ranking lib/providers/realtime_ranking_providers.dart lib/ui/reviews/realtime_ranking_service.dart supabase/migrations/20260916_live_ranking_trigger.sql` (deleted paths left out, since a missing file cannot be parsed):
    ```
    == 3 file(s) for ranking
    == lane
      ok    every file is ranking's
    == parse
      ok    2 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 3/3 files add none
      ok    strings: 0 uses checked against 1552 AppLocalizations members, 0 missing
      ok    l10n: keys en 1564 -> 1568, ar 1608 -> 1612; Arabic characters 30451 -> 30620 (+169); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      FAIL  UNOWNED: lib/Models/comment_model.dart
      FAIL  UNOWNED: lib/Models/like_model.dart
      FAIL  UNOWNED: lib/Models/top_rank.dart
    FAIL
    ```
    The owners FAIL is not an ownership gap: the checker lists `git ls-files -co`, which still includes tracked files deleted in the working tree. `top_rank.dart` is this batch's unstaged deletion; `comment_model.dart` and `like_model.dart` are another team's unstaged deletions (git status shows them `D`). The l10n line (+4 keys, +169 Arabic characters) is another session's uncommitted `app_localizations.dart` edit; this batch did not touch that file.
  - `bash tool/check_team_ownership.sh`: exit 0, ranking 34 files; same three UNOWNED lines for the same reason.
  - SQL parsed with `@libpg-query/parser` 17 (`check.mjs`, negative control rejected): `PASS — SQL, 20 statements`, all PL/pgSQL function bodies and DO blocks 1-3 parsed. Re-run after the last edit.
  - The grant block's `FOREACH v_fn IN ARRAY ARRAY[...] LOOP` checked on its own with `parsePlPgSQL`: parsed as `PLpgSQL_stmt_foreach_a`; three broken variants (`FOREACHX`, missing `END LOOP`, `IN ARRA`) all rejected, so the parser really checks this construct.
  - Read through: a store with no reviews gets one LEFT JOIN row with `r.id IS NULL`, which the `FILTER (WHERE r.id IS NOT NULL AND ...)` excludes, so `AVG` is NULL and the modifier is 0 (like `overallSentiment` returning null). `refresh_top_ranks()` captures `v_rows` from `ranking_upsert_stores` before the DELETE and the re-rank, so it still returns the upsert's row count, as 20260912 did.
  - Dart formula run standalone (`dart run`, temp copy of `realtime_ranking_service.dart`): 24 score cases × labels equal the pre-change formula at weight 0 (to 1e-12); `overallSentimentFromStored` cases (empty, blank-only, old rows count 0, positive, negative, clamping, exactly 0.1 = neutral) all pass.
  - Leftover grep for every removed provider, class and deleted file: only comments remain, in `app_config.dart`, `main.dart`, `feed_providers.dart` (other lanes, listed above).
  - New commits since the brief (`2c078633`, `aac60765`, package removal) touch no ranking file. No other `20260916_*` migration touches `reviews`, `top_ranks` or these function names.
- **Not verified:**
  - The SQL has never executed: trigger firing with transition tables, the advisory lock, SECURITY DEFINER ownership, the first-run rebuild, and whether a helpful vote reaches the trigger in production. Covered by the footer checks and signed-in test after the CTO applies it.
  - The provider's movement and coalescing logic was not run (it lives inside a Riverpod closure; `flutter test` cannot load here). No `flutter analyze`; type errors would only show in the lead's batch analyze.
  - Accuracy figures are from 44 self-written reviews, not live data. Visual rendering of the board, 2c, 2d and 4g not checked.

## 2026-09-17 — Arabic sentiment lexicon fixed (weight stays 0); stored-score re-score tool
- **Built:**
  - **`lib/ui/reviews/sentiment_service.dart` rewritten.** The public API is unchanged: `analyze`, `analyzeSync`, `overallSentiment`, `displayPhrase`. `analyzeSync` works in this order:
    1. **Normalise:** curly apostrophe to straight, then discovery's `foldForSearch`, then collapse elongation. The apostrophe step is kept on purpose: `foldForSearch` does not do it, and every contraction negator depends on it.
    2. **Phrases first**, longest first:
       - Idioms with a built-in negator are not negated again: "مش ولا بد", "قليل الذوق", "على الفاضي", "can't complain".
       - Negatable phrases ("زي الصورة", "آخر مرة") flip after مش.
       - "عمري ما" acts as a negator.
       - Oaths ("والله العظيم", "إن شاء الله"), "مش بس" and "not only" are consumed without a score.
    3. **Comparative idiom:** a negator, at most one filler word, a comparative, then a word starting with من reads as praise ("ولا أروع من كده", "مفيش أحسن من كده"). The English form is can't/couldn't + comparative ("couldn't be happier").
    4. **Words:** a direct hit wins. Only then does `_arabicStem` strip a leading و/ف/ب/ل/ال, an ending ين/ون/ات/ها/هم/ة, or both, and only onto a lexicon word, so stripping never invents a match. `ما…ش` inside one token ("ماعجبنيش") counts as the word negated. English `-ly` falls back to the adjective.
    5. **Negators added:**
       - English: wouldn't, shouldn't, couldn't, aren't, weren't, doesn't, haven't, hasn't, hadn't, ain't, cannot, none, nobody.
       - Arabic: لم, لن, ليست, محدش, مكنش, مبقاش.
       - **`ما` stays out as a general negator:** it also means "what", and "ما شاء الله" is praise. Egyptian ما…ش and "عمري ما" cover its negating uses.
    6. **Negation exceptions:** "waste" and "bother" stay negative when negated ("don't waste your money"). Buy/come/هشتري/هتعامل verbs count only with "again/back/تاني" within 3 tokens, so "مش هتعامل معاهم تاني" and "won't be coming back" read negative.
    7. **Mixed rule:** in "X بس/لكن/but/however Y", hits before the last contrast marker count ×0.5 and hits after it ×1.25, only when both clauses have a hit.
       - The clause before the marker is the concession; the clause after is the verdict.
       - A 1:1 positive-then-negative review scores −0.21, and negative-then-positive scores +0.125.
       - Two hits against one still follow the majority.
    8. **Sarcasm:** a marker counts only with negative evidence (a negative hit, or a waiting time such as أسبوعين or hours). The markers are "يا سلام", "oh great", "just great", "thanks a lot", "yeah right", "great job" and "well done". When one counts, the positives are dropped and the marker scores one negative hit. "برافو" and "wow" are too often sincere to be markers.
    9. **Vocabulary:** about 90 Arabic and 30 English entries added (بطال, مظبوط, أحسن, أروع, نصاب, اتأخر, تحفة, فريش, بايت, مضروب, اتلغى, استنيت, …).
    10. **Key phrases:** Arabic matches emit the stem ("محترمين" → "محترم"), and idioms emit nothing. Mention chips stay single lexicon words with real spellings.
  - **`lib/ui/reviews/sentiment_result.dart`** (new): `SentimentResult`, moved out of `lib/Models/review.dart`, which imports and re-exports it (no importer changes). The analyser now has no Flutter or Firebase import, so the harness and the tool run the shipped file itself.
  - **`tool/rescore_review_sentiment.dart`** (new): the re-score path, described below.
  - `test/sentiment_service_test.dart`: five new groups (affixes, idioms and negation, contractions, mixed, sarcasm). They cannot load here; every case was replayed with `dart run`.
- **Fixed:**
  - **What was wrong:** Arabic read as neutral far more often than English, and "I wouldn't recommend" read positive.
  - **Cause:** no affix handling, missing Egyptian vocabulary and idioms, and an incomplete negator list.
  - **Fix:** the analyser above. The mention comments in `review_aggregates.dart` and `store_reviews_overview.dart` now describe stems, and that idioms emit nothing.
- **Accuracy:**
  - **How it was run:** `dart run` in `%TEMP%\sentiment_eval2`. `after/run.dart` imports the repo file by path. `before/` is the pre-change file, identical to HEAD's apart from its import line (`diff --strip-trailing-cr`).
  - **Sets:** the held-out set is 65 new reviews (45 Arabic, 20 English), frozen in `heldout.dart` before any code changed. The old 44 keep their 2026-09-16 golds.

  | Set | Before | After | Remaining misses (after) |
  |---|---|---|---|
  | Old 44, English (22) | 18 (81.8%), 1 flip, 3 polar→neutral | **21 (95.5%)**, 0 flips | "Food was delicious but delivery was slow" (gold neutral → negative, mixed rule) |
  | Old 44, Arabic (22) | 12 (54.5%), 8 polar→neutral, 2 neutral→polar | **18 (81.8%)**, 0 flips | "الطلب وصل في معاده" (→ neutral). Three neutral-gold mixed reviews now read negative: "مش وحش بس الأسعار غالية شوية", "كويس بس مش أحسن حاجة", "ممتاز بس التوصيل متأخر يومين" |
  | Held-out, English (20) | 11 (55.0%), 2 flips, 7 polar→neutral | **18 (90.0%)**, 0 flips | "Packaging was damaged but the product itself is fine" (→ negative); "I ordered a blue dress and received a green one" (no evaluative word) |
  | Held-out, Arabic (45) | 9 (20.0%), 2 flips, 32 polar→neutral | **42 (93.3%)**, 0 flips | "مش وحش، يعني عادي" (→ positive); "برافو عليكم بجد، ثلاث أسابيع ومفيش أوردر" (sarcasm with no marker); "المنتج جيد لكن السعر مرتفع" (gold neutral → negative) |
  | **All English (42)** | 29 (69.0%) | **39 (92.9%)** | |
  | **All Arabic (67)** | 21 (31.3%) | **60 (89.6%)** | Gap to English is 3.3 points (was 37.7). English did not drop on either set |

  - **Against the target** (Arabic within 10 points of English):
    - **Combined and held-out:** met. The combined gap is 3.3 points; on the held-out set Arabic is 3.3 points *ahead*.
    - **Old 44 alone:** not met. The gap is **13.7 points** (EN 95.5 vs AR 81.8).
    - **Why:** three of the four Arabic misses there are the neutral-gold mixed reviews, which the verdict-clause rule now reads as polar. The weights were not re-tuned to hide this: (1,1) closes that gap only by making the contrast rule do nothing.

  - **Mixed-weight grid** (before/after clause weights → all English / all Arabic):

    | Weights (before, after) | All English | All Arabic |
    |---|---|---|
    | (1, 1), (1, 1.2), (0.75, 1) | 90.5% | 91.0% |
    | (0.5, 1) | 92.9% | 86.6% |
    | (0.5, 1.25), (0.5, 1.5) | 92.9% | 89.6% |

    Weighting the verdict clause wins the held-out mixed reviews and loses the old set's neutral-gold ones. The brief asked for the verdict clause, so 0.5/1.25 ships.
  - **Store level:** the mean of per-review scores against the ±0.1 threshold, which is what the modifier reads. A 2:1 store is every positive-gold review twice plus every negative-gold review once.

  | Store | Before EN | Before AR | After EN | After AR |
  |---|---|---|---|---|
  | Old 44, all positive | 0.375 pos | 0.120 pos | 0.375 pos | 0.320 pos |
  | Old 44, all negative | −0.165 neg | −0.194 neg | −0.371 neg | −0.417 neg |
  | **Old 44, 2:1 happy** | **0.167 pos** | **0.022 neutral** | **0.088 neutral** | **0.091 neutral** |
  | Held-out, all positive | 0.144 pos | 0.028 neutral | 0.347 pos | 0.273 pos |
  | Held-out, all negative | −0.044 neutral | −0.015 neutral | −0.251 neg | −0.311 neg |
  | **Held-out, 2:1 happy** | 0.076 neutral | 0.013 neutral | **0.132 pos** | **0.078 neutral** |

  - **What the store table shows:**
    - **One-sided stores:** the language gap is closed.
    - **2:1 stores:** these now sit **on the 0.1 threshold in both languages**. A negative hit weighs 0.25 against 0.2 for a positive, and negative reviews now get more hits.
    - **Equal hit weights (measured, not shipped):** 0.2/0.2 leaves every review-level figure unchanged and makes all four 2:1 stores positive (EN 0.117 and 0.154, AR 0.117 and 0.101).
  - **Honesty caveat:** the held-out set was written before the code, but by the lexicon's author, with the brief's failure list and general Egyptian vocabulary in mind. Several words later added as general vocabulary appear in it (تحفة, بايت, مضروب, اتلغى, قليل الذوق). Held-out figures are therefore optimistic. The independent check is live reviews labelled by someone else.
- **Re-score plan (built): anon read plus generated SQL, no secret.**
  - **(a), owner re-analysis on the dashboard, is not viable.** `reviews_update_own` (`20260314_init_schema.sql`) lets only a review's author update it. Making it work needs a SECURITY DEFINER RPC that accepts client-computed scores for other people's reviews, which would let an owner write sentiment onto their own store's reviews. Coverage would also depend on owners visiting the dashboard.
  - **(b), a service-key PATCH script, works but costs more:** a secret on the lead's machine, and one ranking trigger run per review.
  - **Chosen: (b) without the secret.**
    - **Read:** reviews are world-readable (`reviews_select_all USING (true)`), so the script reads with the app's public anon key. It writes nothing itself.
    - **Analyse:** each review goes through the shipped analyser.
    - **Emit:** SQL files, one `UPDATE … FROM (VALUES …)` per file, so the statement-level trigger runs once per file.
    - **Guard:** `r.comment = v.comment` per row, so a review edited since the read keeps its own fresh score.
    - **Scope:** only `metadata->'sentiment'` is replaced (`jsonb_set`); the rest of `metadata` is kept.
    - **Idempotent:** rows already current are left out, so a second run emits nothing.
    - **Escaping:** the SQL sets `standard_conforming_strings = on`.
  - **Cost:** the CTO pastes the files, and the review text appears in them. That text is public anyway, and the files sit in gitignored `build/`.
  - **Run steps (lead, after this batch is committed):**
    1. Generate the files. In Git Bash at the repo root: `SUPABASE_URL=https://asafsxkxrogbzjkmajxq.supabase.co SUPABASE_ANON_KEY=<anonKey from lib/config/supabase_config.dart> /c/src/flutter/bin/dart.bat run tool/rescore_review_sentiment.dart`.
       - **Output:** a summary (read, blank, unscored left, already current, to update, label transitions, **stores whose wording label changes**), and `build/rescore_sentiment/rescore_sentiment_NNN_of_MMM.sql`.
    2. **Fallbacks for step 1:**
       - **If `dart run` fails resolving packages** (pub get needs symlinks here): copy `tool/rescore_review_sentiment.dart`, `lib/ui/reviews/sentiment_service.dart`, `lib/ui/reviews/sentiment_result.dart` and `lib/helpers/search_text.dart` into a temp dir with the same relative paths, and run it there. That is how it was verified.
       - **If the anon read is refused:** run `SELECT json_agg(json_build_object('id',id,'store_id',store_id,'comment',comment,'metadata',metadata)) FROM public.reviews;` in the SQL editor, save it as `rows.json`, and pass `--input rows.json`.
    3. Put the summary in STATUS. The CTO decides `--include-unscored` (reviews from before 2026-09-07 have no stored score and count 0 today); if yes, re-run with the flag.
    4. The CTO runs each `.sql` in the SQL editor, in order. Each returns `expected | updated`, and the two should match; fewer means reviews were edited in between, so re-run step 1.
    5. **Verify:**
       - Step 1 now prints "Nothing to write".
       - Footer check 9 of migration 20260916 shows the stored-score count.
       - The touched stores' `top_ranks.updated_at` is seconds old, and their `ranking_score` is **unchanged** (w = 0).
- **Recommendation on the weight: keep 0 for now.** Switch it on only after all of these:
  1. The re-score is applied and step 5 passes.
  2. **Independent live check:** about 50 live reviews with text (the check 10 sample), labelled by an Arabic reader who has not seen the lexicon. Arabic must be within 10 points of English, with no positive↔negative flips.
  3. The CTO decides Known issue 18: a reviewer can PATCH any `metadata.sentiment.score` onto their own review (noted by backend in `20260917_guard_derived_counts.sql`). The effect is bounded at ±w per store, but one review decides a store with few text reviews.
  4. The CTO decides whether a 2:1 store should earn +w. Today that is a coin toss at the threshold in both languages; equal hit weights would make it positive.

  Then ship the weight, copy variant B and `MARKETING_BRIEF.md` in one batch (report 2026-09-16). Errors are still almost never sign flips: 0 of 109 after, 5 before.
- **Planned:**
  - **proposed — needs CTO approval:** equal hit weights of 0.2/0.2 (lexicon-internal, no SQL; measured above).
  - After the live sample, fold its misses into the lexicon, then re-run the three sets and the tool.
  - Dead review files: left untouched, per the brief.
- **Needs from the lead:**
  - No strings, tokens or routes.
  - **OWNERS:** `lib/ui/reviews/sentiment_result.dart` is covered by `lib/ui/reviews/ ranking` (the checker passes). `tool/rescore_review_sentiment.dart` is outside OWNERS scope; record it if `tool/` gets owners.
  - **Re-score:** run the steps above and put the summary in STATUS.
  - **Batch analyze:** `flutter analyze` should cover `lib/Models/review.dart`. Its new import and `export '../ui/reviews/sentiment_result.dart'` could not be compiled with `dart run`, because the file imports `cloud_firestore`.
  - **CLAUDE.md**, "The ranking — what is actually true": proposed addition after the wording-term paragraph: "A lexicon change leaves stored scores stale: re-score with `tool/rescore_review_sentiment.dart` (it emits SQL for the SQL editor; no service key)."
- **Needs from other teams:**
  - discovery → `lib/helpers/search_text.dart`: `foldForSearch` now also decides sentiment matching. Tell ranking before changing what it folds, because stored scores would then need a re-score.
  - backend → Known issue 18, for a proposal if the CTO wants the stored scores checked server-side. Nothing is needed while w = 0.
- **Needs from the CTO:**
  - Apply the re-score SQL once it is generated (run steps 3–5), and decide `--include-unscored`.
  - Arrange the independent live-sample labelling.
  - Decide issue 18 and the 2:1 / equal-weights question before any weight change.
  - The weight stays 0: `ranking_sentiment_weight()` and `RealtimeRankingService.sentimentWeight` are untouched.
- **Files touched:**
  - `lib/ui/reviews/sentiment_service.dart`
  - `lib/ui/reviews/sentiment_result.dart` (new)
  - `lib/Models/review.dart`
  - `lib/ui/reviews/review_aggregates.dart` (comment)
  - `lib/ui/reviews/store_reviews_overview.dart` (comment)
  - `test/sentiment_service_test.dart`
  - `tool/rescore_review_sentiment.dart` (new)
  - `docs/engineering/teams/ranking.md`
  - `docs/engineering/reports/ranking.md`
- **Verified:**
  - Gate `bash tool/team_verify.sh --team ranking lib/ui/reviews/sentiment_service.dart lib/ui/reviews/sentiment_result.dart lib/Models/review.dart lib/ui/reviews/review_aggregates.dart lib/ui/reviews/store_reviews_overview.dart test/sentiment_service_test.dart tool/rescore_review_sentiment.dart`:
    ```
    == 7 file(s) for ranking
    == lane
      ok    every file is ranking's
    == parse
      ok    7 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 7/7 files add none
      ok    strings: 9 uses checked against 1608 AppLocalizations members, 0 missing
      ok    l10n: keys en 1625 -> 1628, ar 1669 -> 1672; Arabic characters 32015 -> 32214 (+199); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    395  total
    PASS
    ```
    The l10n line is another session's uncommitted `app_localizations.dart` edit; this batch did not touch that file.
  - **The shipped analyser under `dart run`**, imported by path:
    - All 20 existing unit-test expectations pass, including the curly-apostrophe contractions.
    - 4 new contraction cases and 24 new-group cases pass.
    - `overallSentiment` null/pos/neg/neutral cases pass.
    - `displayPhrase` prints "محترم", "مش عجبني" and "وحشة".
  - **The tool, in a temp mirror, on fixture rows:**
    - It skips blank comments and invalid ids.
    - It leaves unscored rows alone unless `--include-unscored` is passed, and leaves out rows already current.
    - `--chunk 2` splits the output into two files.
    - Bad arguments exit 64; missing env exits 1.
  - **Generated SQL, parsed with `@libpg-query/parser` 17:**
    - All four files parse.
    - The comment `x'); DROP TABLE reviews; --` stays one string constant; the unescaped controls were rejected.
    - A comment with backslashes, a backslash-quote and a newline round-trips exactly into the parsed constant, so the `r.comment = v.comment` guard matches.
  - Gate on the docs (`bash tool/team_verify.sh --team ranking docs/engineering/teams/ranking.md docs/engineering/reports/ranking.md`): `lane ok`, `parse ok (no Dart files)`, `invisible characters: 2/2 files add none`, `owners ok 395 total`, `PASS`.
  - Shipped constants confirmed by grep: `_positiveWeight = 0.2`, `_negativeWeight = 0.25`, `_beforeContrastWeight = 0.5`, `_afterContrastWeight = 1.25`, `sentimentWeight = 0.0`.
- **Not verified:**
  - The tool against the live database: no read was made, and the SQL has never executed.
  - The `lib/Models/review.dart` re-export: not compiled; left to the batch analyze.
  - Accuracy is from 109 self-written reviews, not live data.
  - No analyze, build or test was run.
  - **Visible until the re-score lands:** `computeReviewAggregates` prefers a row's stored `keyPhrases`. The mention chips on 2c/4g (and on storefront's 4b) keep showing old-lexicon words for rows scored before this change, next to stems from rows analysed fresh. This is harmless and clears when the re-score SQL is applied; no code change.

## 2026-11-22 — Redesign screens pass
- **Built:** the review screens (2c phone, 4g desktop, 2d write sheet) and the rank chip now use the redesign's colour roles from the theme. Every element, its order and all behaviour stay as they were: Helpful/Love/Funny reactions with optimistic state, the helpful hint only where `earnsHelpfulBonus` holds, the freshness line only where `earnsFreshnessBonus` holds, bar-tap star filter, sort menu, mentions with `reviewsMentionsNote` on 4g, owner-only CTA hide, the three-step sheet and its validation. Copy is unchanged, so nothing claims that wording counts (w = 0), and monthly movers stay untouched and hidden.
  - Cards: `surfaceContainerLow` with a 1px `outlineVariant` rule at r16, flat. This covers the overview card, the 4g review cards and the sheet surface.
  - Stars use `tertiary` (the prototype's `--star`), replacing `accentOn` in the overview and review rows and `tierGold` in the sheet.
  - Breakdown bars: a `surfaceContainer` rail with a line, filled in `primary`. A filtered-out row fades to 35%, and the active row's numeral and count turn `primary`.
  - The one filled plum button per surface is `primary`/`onPrimary`: the 2c dock, the 4g column CTA, and the sheet's Next/Submit (spinner included). These used to be fixed `AgoraTokens.accent` with navy ink, which was light plum on paper.
  - The 2c dock is now a flat card-surface bar with a 1px top rule. The bottom fade gradient was removed, since gradients are for photo scrims only.
  - Reactions follow `.ma-helpful`: an outlined stadium on the card surface, and when pressed a `primaryContainer` fill with a `primary` edge and ink. They were a filled accent before.
  - Filter pill, active star menu, Verified tag: `primaryContainer` with `primary` ink.
  - Sort and star menus follow `.ma-select`: an `outline` edge at r12. The sheet inputs get an `outline` ring, with a `primary` focus ring.
  - Muted text is `onSurfaceVariant`. "More" is underlined `primary`.
  - `StoreRankChip`, both variants, is the rank pill: `primaryContainer`/`onPrimaryContainer`, pill radius. Before, `dense` was an opaque accent fill.
- **Fixed:** none (restyle only).
- **Planned:**
  - **No "How a place is earned" screen exists.** There is no route and no general explainer page. The closest live surfaces are:
    - discovery's `_WhyRankExplainer` card on the phone board (`lib/ui/pages/explore/discover_page.dart`, not ranking's) and the 3a rail's earns copy;
    - for one business, `/store/:storeId/reviews` (`StoreReviewsOverview`, the score anatomy that `earned.html?for=business` is modelled on).
  - **Proposed — needs CTO approval:**
    - two routes in `router.dart`: `/earned` (general: lead line, five steps, an example behind a disclosure, the "doesn't count" chips) and `/store/:storeId/earned` (header with rank pill; `StoreReviewsOverview` without the bars as the card; "What the score is made of" rows built from `calculateExplainability`: the rating weight as a confidence meter, the recent-activity bonus, the helpful bonus, and "Nobody can pay for a place").
    - ranking would build both as new files under `lib/ui/reviews/` (OWNERS entries needed). The strings would come from `docs/design/redesign/shared/copy.js` `earned.*` and `earned.html` `ea.*`. They are not requested yet, because nothing uses them.
    - every per-row "How it earned its place" link (storefront, feed, discovery) would then point there.
  - The "What the score is made of" terms were deliberately NOT added to 2c/4g, because one feature gets one home (BRIEF 1c.3).
  - **Prototype details not built, and why:**
    - The active breakdown row's `primaryContainer` fill (`.rv-bar[aria-pressed]`) was left out so the row heights stay unchanged. The active row is shown instead by its `primary` numeral and count and by the other bars fading.
    - The star glyph beside each breakdown numeral (`.ma-breakdown__label`) was left out, because the 12 px numeral column has no room for it. A later layout pass could add it.
    - The phone sort control uses the `.ma-select` style (an outlined control) rather than review.html's tinted `.rv-pill`, because `ReviewSortMenu` is shared by 2c and 4g. The tint stays for the "Showing N-star reviews" filter pill.
    - The general explainer and the per-business `earned` view have no screen (see above).
- **Needs from the lead:**
  - No strings, tokens or routes for this batch.
  - The route this task asks about is not needed yet. The proposed `/earned` and `/store/:storeId/earned` are described under Planned, pending CTO approval and a screen.
  - `team_verify.sh --team ranking --list` includes `lib/ui/reviews/reviews_style.dart`. Its change (`ReviewsColors.background` hex) is the lead's own palette edit, not this pass. Stage it deliberately or leave it out of ranking's commit.
- **Needs from other teams:** none. No signature changed (`StoreReviewsOverview`, `ReviewsOverviewMetrics`, `StoreRankChip`, `WriteReviewSheet.show`, `ReviewItem`, `ReviewSortMenu` all keep their parameters). For information:
  - discovery's `_WhyRankExplainer` still uses `surfaceContainerHighest.withOpacity(0.4)`; the redesign card would be `surfaceContainerLow` plus an `outlineVariant` rule.
  - storefront's 4b consumes `StoreReviewsOverview`/`computeReviewAggregates` and inherits the new card look.
- **Needs from the CTO:** a decision on the proposed `/earned` and `/store/:storeId/earned` routes.
- **Files touched:**
  - `lib/ui/reviews/store_reviews_overview.dart`
  - `lib/ui/reviews/store_reviews_page.dart`
  - `lib/ui/reviews/reviews_list.dart`
  - `lib/ui/reviews/review_item.dart`
  - `lib/ui/reviews/web/store_reviews_desktop.dart`
  - `lib/ui/reviews/write_review_sheet.dart`
  - `lib/Widgets/store_rank_chip.dart`
  - `docs/engineering/teams/ranking.md`
  - `docs/engineering/reports/ranking.md`
  - Not touched:
    - `lib/ui/pages/review_page.dart` and `lib/ui/reviews/reviews_style.dart` are dead (no importer; `/ReviewPage` renders `ProfileView`). `reviews_style.dart` also carries the lead's uncommitted hex change.
    - `review_form.dart` (dead) still uses `AgoraTokens.accent`.
    - Movement arrows and movers UI belong to discovery.
- **Verified:** `bash tool/team_verify.sh --team ranking <the 7 Dart files + map + report>`:
  ```
  ok    every file is ranking's
  ok    7 Dart file(s) parse
  ok    invisible characters: 9/9 files add none
  ok    strings: 79 uses checked against 1921 AppLocalizations members, 0 missing
  ok    l10n: app_localizations.dart unchanged from HEAD
  ok    428  total
  PASS
  ```
  With no file arguments (the lead's form): `8 file(s) for ranking`, the same ok lines (`8 Dart file(s) parse`, `invisible characters: 8/8 files add none`), then `PASS`. The 8th file is `reviews_style.dart` (see Needs from the lead).
  No raw hex was added. Each widget that now reads `Theme.of(context)` was checked for a `const` parent, and the three `const` constructors that became theme-dependent (`Icon` x2, the spinner `SizedBox`) were un-consted. CRLF line endings were preserved.
  **Not verified:** analyze, build and rendering. Expected layout change: reaction buttons are now stadium-shaped with a 1px border, and the 2c dock bar is opaque, so taps on it no longer fall through to the review underneath. The list's bottom padding still equals the dock height.

## 2026-11-22 — How a place is earned: `EarnedPage` (redesign earned.html)
- **Built:** `lib/ui/reviews/earned_page.dart`. This builds what the previous entry proposed, which the lead approved.
  - **`EarnedPage({super.key, this.storeId})`** is a `ConsumerWidget`. Its app bar has a back arrow: it pops, or calls `context.go('/')` when it cannot pop.
    - **Phone and desktop:** below 900 the page is clamped to the 424 mobile frame. From 900 up, the general view is one 768 column, and the business view is a 396 card column beside the terms (1152 cap).
    - **`storeId == null`, the general explainer:**
      - The lead line.
      - "How it works": five numbered steps in one card. Step 2's second line is "One five-star review can't buy the top spot."
      - "See an example" behind a closed disclosure: Business A and Business B with the same five stars, one review against many. The weight bars use the formula's own confidence for 1 and 12 reviews, and the caption says it is an illustration.
      - "What doesn't count" as chips: ads, payment, price, distance, orders, followers, engagement.
    - **`storeId` set, one business:**
      - **Header:** "How {business} earned its place", the rank pill `#n in {category}` (from `storeRankIndexProvider`, shown only when ranked), and an "Open {business}" link (`openStorefront`, which is discovery's).
      - **Score card:** from `storeReviewsProvider` and `computeReviewAggregates`. It shows the name, average, stars, review count, the last-30-days line, and "freshness bonus earned" only where it is earned.
        - **Write a review** is the page's one filled primary and is hidden only from this store's owner.
        - **No reviews yet:** an empty state with the same write button.
      - **"What the score is made of":** this store's own terms from `calculateExplainability`.
        - The rating weight as a meter from "Few reviews" to "Many reviews", labelled "at full strength" from 9 reviews and "still building" below that. A "Only a few reviews so far" callout appears below 9.
        - The recent-reviews term and the helpful-votes term, each with its real value (`+0.xx`) and a note.
        - The sentiment term is not passed and not shown (weight 0).
      - **Footer:** "Nobody can pay for a place", then the links "Read the reviews" and "How places are earned, in general".
    - **States:** loading shows a spinner under the header. An error shows `ReviewsListMessage` with Retry.
  - **`void openEarned(BuildContext context, {String? storeId})`** pushes `/earned` or `/store/<id>/earned`.
- **Fixed:** none.
- **Planned:**
  - Point other teams' "How it earned its place" links at `openEarned` (storefront 2b/4b, feed cards, discovery's board hero and `_WhyRankExplainer`). Those files belong to those teams; see Needs from other teams.
  - Not built from the prototype:
    - the walk-through hint (`data-flow-step`), which is a prototype-only device;
    - general mode's "See it for one business" link, because there is no business in context on `/earned`.
- **Needs from the lead:**
  - Routes, as you described: `/earned` (name `Earned`) → `EarnedPage()`, and `/store/:storeId/earned` (name `StoreEarned`) → `EarnedPage(storeId: state.pathParameters['storeId'])`. Both public.
  - OWNERS: `lib/ui/reviews/earned_page.dart` → ranking. The gate already reports `ok 429 total`, so the existing `lib/ui/reviews/` rule may cover it. Please confirm.
  - Strings (49 getters, all `get` unless parameters are shown; Egyptian Arabic from `copy.js` `earned.*` and `earned.html` `ea.*`):

| getter | kind | en | ar | used at |
|---|---|---|---|---|
| earnedTitle | get | How a place is earned | المرتبة بتتكسب إزاي | app bar; business header fallback |
| earnedAnswer | get | On MyAgora, a business is seen because of what its customers say. | على MyAgora، المكان بيبان باللي زباينه بيقولوه عنه. | general lead |
| earnedStepsTitle | get | How it works | بيشتغل إزاي | general |
| earnedStep1Title | get | Customers rate and review | الزباين بيقيّموا ويكتبوا مراجعات | step 1 |
| earnedStep1Body | get | A business’s place in its category comes only from its customers’ ratings and reviews. | مرتبة المكان في قسمه جاية بس من تقييم ومراجعات زباينه. | step 1 |
| earnedStep2Title | get | More reviews, more weight | مراجعات أكتر، وزن أكبر | step 2 |
| earnedOneReview | get | One five-star review can’t buy the top spot. | مراجعة واحدة بخمس نجوم مش هتشتري المرتبة الأولى. | step 2; weight term note |
| earnedStep3Title | get | Recent and helpful reviews add a little | المراجعات الجديدة والمفيدة بتزوّد شوية | step 3 |
| earnedStep4Title | get | Nobody can pay for a place | محدش يقدر يشتري مرتبة | step 4; business footer |
| earnedStep4Body | get | Not the business, not anyone. Money doesn’t enter it. | لا المكان ولا أي حد. الفلوس مالهاش دخل. | step 4 |
| earnedStep5Title | get | Open to everyone | مكشوف لكل الناس | step 5 |
| earnedStep5Body | get | Every business page shows how its place was built. | صفحة كل مكان بتوري مرتبته اتبنت إزاي. | step 5 (see Needs from other teams) |
| earnedSeeExample | get | See an example | شوف مثال | disclosure |
| earnedExampleA | get | Business A | المكان أ | example |
| earnedExampleB | get | Business B | المكان ب | example |
| earnedExampleSameRating | get | Same rating | نفس التقييم | example (screen reader) |
| earnedExampleReviews | get | Reviews | المراجعات | example ("Reviews: One review") |
| earnedExampleOneReview | get | One review | مراجعة واحدة | example |
| earnedExampleManyReviews | get | Many reviews | مراجعات كتير | example |
| earnedExampleLess | get | Counts for less, for now | بيتحسب أقل دلوقتي | example |
| earnedExampleMore | get | Counts for more | بيتحسب أكتر | example |
| earnedExampleCaption | get | An illustration, not real figures. | ده توضيح، مش أرقام حقيقية. | example |
| earnedForWeight | get | How much the rating counts | التقييم بيتحسب قد إيه | example; weight term |
| earnedNotCountTitle | get | What doesn’t count | اللي مش بيتحسب | general |
| earnedNotCountAds | get | Ads | الإعلانات | chips |
| earnedNotCountPayment | get | Payment of any kind | أي فلوس بتتدفع | chips |
| earnedNotCountPrice | get | Price | السعر | chips |
| earnedNotCountDistance | get | Distance | المسافة | chips |
| earnedNotCountOrders | get | Orders | الطلبات | chips |
| earnedNotCountFollowers | get | Social media followers | المتابعين على السوشيال ميديا | chips |
| earnedNotCountEngagement | get | Likes, views or engagement | اللايكات والمشاهدات والتفاعل | chips |
| earnedForTitle | (business) | How {business} earned its place | {business} وصل لمرتبته إزاي | business header |
| earnedRankIn | (rank, category) — int, String | #{n} in {cat} | المرتبة #{n} في {cat} | rank pill; `{n}` Western digits |
| earnedOpenBusiness | (business) | Open {business} | افتح {business} | header link |
| earnedMadeOf | get | What the score is made of | النتيجة متكوّنة من إيه | terms title |
| earnedFull | get | Rating counts at full strength | التقييم بيتحسب بوزنه كامل | weight term |
| earnedBuilding | get | Rating still building | التقييم لسه بيتبني | weight term |
| earnedScaleFew | get | Few reviews | مراجعات قليلة | weight meter |
| earnedScaleMany | get | Many reviews | مراجعات كتير | weight meter |
| earnedFewTitle | get | Only a few reviews so far | لسه المراجعات قليلة | callout (< 9 reviews) |
| earnedFewBody | get | So its rating counts for less for now. | فتقييمه بيتحسب أقل دلوقتي. | callout |
| earnedForRecent | get | Recent reviews | المراجعات الجديدة | recent term |
| earnedActivityBonus | get | activity bonus | زيادة المراجعات الجديدة | recent term value label |
| earnedRecentNote | get | Reviews from the last 30 days add a little. Old reviews never expire; a quiet business just misses the extra. | المراجعات اللي اتكتبت في آخر 30 يوم بتزوّد شوية. المراجعات القديمة عمرها ما بتنتهي، والمكان الهادي بس بيفوّت الزيادة. | recent term |
| earnedForHelpful | get | Helpful votes | تصويتات مفيدة | helpful term |
| earnedHelpfulBonus | get | helpful bonus | زيادة التصويت المفيد | helpful term value label |
| earnedHelpfulNote | get | Reviews other customers mark helpful add a little. | المراجعات اللي زباين تانيين علّموا عليها إنها مفيدة بتزوّد شوية. | helpful term |
| earnedReadReviews | get | Read the reviews | اقرا المراجعات | links |
| earnedGeneralLink | get | How places are earned, in general | المرتبة بتتكسب إزاي عمومًا | links |

  - Reused existing getters: `back`, `writeReview`, `noReviewsYet`, `reviewsBeTheFirst`, `rankedReviewCount`, `reviewsInLastThirtyDays`, `reviewsFreshnessBonusEarned`, `errorPrefix`.
  - In `earnedRankIn`'s Arabic, `#{n}` sits inside RTL text. If it renders as `3#`, the existing U+200E treatment used in the ranking copy may be needed; that is the lead's call.
- **Needs from other teams:**
  - storefront, feed and discovery: point "How it earned its place" links at `openEarned(context, storeId: ...)`, importing `lib/ui/reviews/earned_page.dart`.
  - Until storefront links its business page to the per-store view, step 5's "Every business page shows how its place was built" is only half true. Either add that link in this batch, or hold `earnedStep5Body` back.
  - I call discovery's `openStorefront` (`storefront.dart`) and `localizedCategoryTitle`, read-only.
- **Needs from the CTO:** none. The routes are already approved via the lead.
- **Files touched:**
  - `lib/ui/reviews/earned_page.dart` (new)
  - `docs/engineering/teams/ranking.md`
  - `docs/engineering/reports/ranking.md`
- **Verified:** `bash tool/team_verify.sh --team ranking lib/ui/reviews/earned_page.dart`: `ok every file is ranking's`, `ok 1 Dart file(s) parse`, `ok invisible characters: 1/1 files add none`, `ok l10n: app_localizations.dart unchanged from HEAD`, `ok 429 total`. The only FAILs are the 49 missing getters requested above (`strings: 64 uses checked ..., 49 missing`; every row of the table), so the result is `FAIL` until you add them. No raw hex. CRLF.
  **Not verified:** analyze (types, records `(String, String?)` on SDK >=3.0, imports), build and rendering.

## 2026-11-30 — Owners reply to reviews of their store instead of writing one
- **Built:**
  - **Ownership, answered once.** `StoreOwnership` (unknown / owner / notOwner), `storeOwnedByUser(store, userId)` and `storeOwnershipProvider(storeId)` in `lib/providers/review_providers.dart`. The provider compares the trimmed `stores.owner_id` with `currentUserIdProvider`, using the `selectedStoreStream(storeId)` row the screens already watch. Signed out is notOwner, so the sheet's sign-in prompt still works. An open store row is unknown. A failed read or missing row is notOwner (fail open; the `reviews_reject_self` trigger is the real rule). I did not use `orderOwnStoreIdProvider`: it reads only an owner's first store. `ReviewActionNotifier._ownsStore` now uses the same helper.
  - **Write CTA hidden for the owner, and while ownership is unknown, so it never flashes.** Covers the 2c dock and the 4g column button (`store_reviews_page.dart`, which hands `canWrite` to `StoreReviewsDesktop`), and the Earned page score card (`earned_page.dart`). Where it is hidden there is no gap: the 2c list padding shrinks to the inset.
  - **`WriteReviewSheet.show` refuses the owner** with a `reviewOwnerCannotReview` snackbar instead of opening. It uses the screen's cached store row when one is alive (`container.exists`). Otherwise it does one `getStoreById` with an 8 s timeout, and opens the sheet if that fails. Signed-out users open the sheet at once. Its signature is unchanged (`Future<void>`).
  - **Owner replies** (data in `lib/ui/reviews/review_repository.dart`; providers and UI listed in their own bullets below):
    - `ReviewReply` and `ReviewRepliesSnapshot` (`available`, `byReviewId`).
    - `getStoreReplies`: one plain select, `review_replies?store_id=eq.X`. It is not embedded in the reviews select, and not a realtime channel.
    - `upsertReply`: `onConflict: 'review_id'`, then `.select()`. An empty result counts as refused, because a non-owner UPDATE changes 0 rows with no error.
    - `deleteReply`: `.select()`, and empty counts as refused.
    - `kMaxReplyLength` 1000, counted in runes because the server checks `char_length`. Dart `trim()` is the real empty guard, since the server's btrim strips only spaces.
  - **Provider** `storeReviewRepliesProvider(storeId)` (autoDispose family), invalidated after a save or delete. It replaces the dead "Watch replies" comment.
  - **UI**, in `review_item.dart`, so 2c and 4g both get it with no constructor change:
    - `_ReviewReplySection` sits under the reactions.
    - A reply shows as a quiet inset: `surfaceContainer`, a 2px primary rule on the start edge via `BorderDirectional` (so it is on the right in Arabic), the label `reviewReplyFromBusiness`, then the body.
    - The store's owner, and only when replies are available, gets text buttons: `reviewReply`, or `reviewReplyEdit` + `reviewReplyDelete`. Delete is confirmed in a dialog (`cancel` / `delete`); success shows `reviewReplyDeleted`, failure `reviewReplySaveFailed`.
    - The composer is a bottom sheet:
      - hint `reviewReplyHint` and note `reviewReplyPublicNote`
      - a 1000 limit, trimmed
      - `reviewReplySend` disabled while the text is empty or saving, with a spinner while saving
      - a failed save shows `reviewReplySaveFailed` **inline in the sheet**, not as a snackbar, because a snackbar lands on the page under the modal and is hidden by it.
    - All text goes through `ref.localizedStyle`, with no letterSpacing.
  - **Replies never touch the score.** The formula, the SQL and `realtime_ranking_service.dart` are unchanged, and no copy claims replies count (the note says the reverse).
  - **What each viewer sees:**
    - **Shopper:** the write CTA as before, plus any business reply under a review.
    - **Owner, on their own store:** no write CTA anywhere in this lane, and Reply / Edit / Delete on each review once `review_replies` exists. Before the migration they see neither, which is the honest state.
- **Fixed:**
  - The 2c/4g and Earned ownership checks returned "can write" while the store row was still loading, so the owner saw the CTA appear and then vanish. They now wait.
  - `WriteReviewSheet.show` had no owner guard, so any entry point opened the sheet and the owner learned of the rule only on submit.
- **Planned:**
  - Live replies: the table is in the realtime publication, and a DELETE event carries only `review_id`. Today replies load once per screen visit and refresh after the owner's own write.
  - **Proposed, needs CTO approval:** an owner can still vote Helpful on reviews of their own store, which feeds `helpfulnessBoost`. That is a ranking-integrity item for Data & Ranking Integrity, not fixed here.
- **Needs from the lead:**
  - OWNERS: none (no new files; `lib/ui/reviews/` is a directory entry). Two files were deleted: `lib/ui/reviews/reviews_widget.dart` (no importer) and `lib/ui/reviews/review_form.dart` (imported only by `reviews_widget.dart`). Both were proven dead by path under rule 11. Please stage the deletions.
  - Strings: none. All ten are yours from today, plus the existing `cancel` and `delete`.
- **Needs from other teams:**
  - backend: apply `20261130_review_replies.sql` when the CTO approves. The client already matches the schema and error contract you sent.
  - merchant / storefront: replies show only where rows are drawn by `ReviewItem`. Any review row that merchant (dashboard) or storefront (4b card) draws itself will not show replies; use `ReviewItem` or ask me for a public reply widget.
  - accounts: `orders_sections.dart` (~:1127-1147, ~:1664-1674) and `account_desktop_orders.dart` (~:889-905) hide "Write a review" with `orderOwnStoreIdProvider`, which knows only an owner's first store. For an owner of two stores, the second store's order cards still show the button. The new `WriteReviewSheet.show` guard catches the tap with the snackbar. Switching to `storeOwnershipProvider(order.storeId)` or `storeOwnedByUser` would hide it outright.
- **Needs from the CTO:** approve `20261130_review_replies.sql` (backend). Decide on owners voting Helpful on their own store's reviews (above).
- **Files touched:**
  - `lib/providers/review_providers.dart`
  - `lib/ui/reviews/review_repository.dart`
  - `lib/ui/reviews/review_item.dart`
  - `lib/ui/reviews/store_reviews_page.dart`
  - `lib/ui/reviews/earned_page.dart`
  - `lib/ui/reviews/write_review_sheet.dart`
  - deleted: `lib/ui/reviews/reviews_widget.dart`, `lib/ui/reviews/review_form.dart`
  - `docs/engineering/teams/ranking.md`, `docs/engineering/reports/ranking.md`
- **Verified:** see the lead's hand-back (gate and analyze lines).
  **Not verified:**
  - Rendering, RTL and the sheet with a keyboard up.
  - A live write against `review_replies` (not applied).
  - The 404 code path (inferred from how postgrest-dart builds a non-JSON error).
  - `maxLength` counts graphemes, so an emoji-heavy reply under 1000 graphemes but over 1000 code points leaves Send disabled with no message.
