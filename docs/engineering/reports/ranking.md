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
