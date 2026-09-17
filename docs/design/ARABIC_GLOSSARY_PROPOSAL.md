# Arabic glossary — proposal (2026-09-17)

**Status:** approved by the CTO on 2026-09-17 and applied, with one change:
the Feed is **المنشورات**, not الموجز, so the six keys that said الموجز and the
two that said تدفق were reworded to avoid repeating the word. Arabic only: English,
`{placeholders}` and Western digits stay exactly as they are.

**Why:** one Arabic word was doing two jobs. "Rank" and the Ranked board were
both الترتيب; "Score" was التقييم, almost the same as "Reviews" (التقييمات) and
"rating"; "Feed" was the literal التغذية. The sort control currently reads
"الترتيب: الترتيب".

## The term set

| Concept | Arabic | Why |
|---|---|---|
| A store's **position** ("#3") | **المرتبة** | Reserved for the numeral; the board keeps its name |
| The **Ranked board / tab** | **الترتيب** (kept) | Already right across ~80 keys; also the generic "sort / order" |
| **Score** (0–5 computed) | **النتيجة** | Already used in `reviewToneNote` and `reviewsMentionsNote` |
| **Rating** (1–5 stars) | **التقييم** (kept) | Already the dominant word |
| **Review** (written) | **المراجعة / المراجعات** | Already used on the You page, dashboard, `productReviewsTile`, `signInCanReview` |
| **Feed** | **الموجز** | Already used correctly in 6 keys (`backToFeed`, `personalFeed`, …) |

## Keys that change (55)

**Score → النتيجة (5):** `dashboardScoreEyebrow`, `storeScoreEyebrow`, `storeScoreTileLabel`, `dashboardLiveBreakdown` (الدرجة → النتيجة), `dashboardGainNone` (verb becomes feminine: تتحرك النتيجة).

**Position → المرتبة (13):** `storeRankEyebrow`, `dashboardRankEyebrow` (مرتبتك), `roleStoreGetsRank` (pronoun فيه → فيها), `rankedSortPopularity`, `monthlyMoversSubtitle`, `favouritesStoresEmptyBody` (مرتبته), `searchFilterStanding`, `searchStandingUnavailable` (tanwin ترتيبًا → مرتبةً), `youReviewsBody`, `youReviewsBodyNoHelpful`, `youReviewsEmptyBody`, `reviewHelpfulLiftsRank`, `nearMeSheetEyebrow` (confirm on screen first).

**Reviews → المراجعات (32):** `reviews`, `writeReview`, `noReviewsYet`, `storeOwnersCannotWriteReviews`, `reviewTextLabel`, `submitReview`, `pleaseSignInToSubmitReview`, `reviewSubmitted`, `failedToSubmitReview`, `editReview`, `noReviewsFound`, `showingStarReviews` (needs ذات), `editYourReview`, `editingExistingReview` (verb and adjective rewritten), `reviewUpdated`, `youCannotReviewYourOwnStore`, `reviewTooLong`, `rankedEarnedByReviews`, `rankedReviewCountOne/Two/Few/Many/Other` (all five together; مراجعة is feminine: مراجعة واحدة, مراجعتان, {count} مراجعات, {count} مراجعة, {count} مراجعة), `rankedReviewsTileLabel`, `rankedReviewsAction`, `rankedBoardEmptyBody`, `rankedNoChallengersBody`, `newStoreReviewsSoFar`, `reviewsMentionedIn`, `reviewsStarBreakdown`, `reviewsSortTooltip`, `reviewsMentionsNote`.

**Feed → الموجز (5):** `feed`, `navFeed`, `postComposeSubtitle` (تدفق → موجز), `postSectionMediaNote` (التدفق → الموجز), `feedEndOfFeed`.

**Optional (2):** `searchStoreUnranked` (غير مصنّف → غير مُرتَّب); `accountBusinessCaption` (unresolved without seeing the screen).

**Checked, no change:** `reviewToneNote`, `reviewsMentionsNote` score wording; `dashboardRatingWeightNote` (its `{score}` is really the rating); all generic sort/order uses of الترتيب; posts-meaning keys that correctly say المنشورات; `agoraRatings`; `posMenuReviewOrder` (a POS verb).

**Riskiest item:** the five `rankedReviewCount*` plural forms must change together, with the gender change handled in each form.
