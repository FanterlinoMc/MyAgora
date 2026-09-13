# CLAUDE.md as it stood on 2026-09-14 (archive)

> **History, not instructions.** This is a byte-for-byte copy of `CLAUDE.md` at
> commit `ee7d73dc`, kept when that file was cut down to its rules and traps
> so it costs less context in every session. Section headings are unchanged,
> so a citation such as "CLAUDE.md, Founder decisions" still greps to its
> section here. **Where this disagrees with `CLAUDE.md`, `CLAUDE.md` wins.**
> Nothing below is maintained.
>
> Corrected after this snapshot was taken (the text below is wrong on these):
> - `lib/helpers/search_pattern.dart` and the `imatch` search were committed
>   in `0ffb9e8b`. They are not deployed (the live build is `b77120a8`).
> - The Android debug-key signing fallback was committed in `02ca69fe`.
> - The wall display and `/ManageTables` notification panel no longer gate on
>   `currentStoreProvider` alone (`b25785da`, not deployed).
> - The two ±0.05 review strings were reworded in `bfff7480`.

---

# MyAgoraz — working notes

Read this before touching the repo. It records what a previous session
learned the hard way; most of it is not discoverable from the code.

## What this project is

A marketplace for local Egyptian brands, organised around a **live ranking of
stores**. Bilingual English/Arabic with full RTL. Flutter, deployed to Firebase
Hosting (`myagoraz`), backed by Supabase.

Current work: implementing a 26-screen redesign from
`docs/design/SCREEN_SPECS.txt` (extracted text) and `docs/design/screen-specs.pdf`.
Rules for that work are in `docs/design/AGENT_BRIEF.md`.

## Engineering teams — start here instead of scanning the code

Since 2026-09-13 the codebase is split into **eleven teams**, each owning part
of the tree, keeping a map of it, and reporting what it built, fixed and
plans. The full org, rules and report format are in `docs/engineering/README.md`.

- **CTO** = the founder. **Team lead** = the primary session in this repo: it
  scopes a request to teams, briefs them, verifies, commits, and keeps
  `docs/engineering/STATUS.md` (the CTO's one-page view) current.
- **Teams** are subagents `eng-<team>` (`.claude/agents/`): `discovery` ·
  `ranking` · `feed` · `storefront` · `merchant` · `commerce` · `accounts` ·
  `messaging` · `pos` · `backend` · `platform`.
- **Who owns a file:** `docs/engineering/OWNERS`. List a team's files, and
  prove every file has exactly one owner, with
  `bash tool/check_team_ownership.sh [team]`. Run it after adding, moving or
  deleting files, and add new files to `OWNERS` in the same commit.
- **Before changing an area, read its map** (`docs/engineering/teams/<team>.md`),
  then open only the files the task needs. After the change, append to
  `docs/engineering/reports/<team>.md`.
- **Size the task before spawning anyone** (README "Sizing a task"). A fix of
  up to ~3 files that the map locates is done by the lead directly. Pass
  `model: sonnet` for strings, restyles, map refreshes and audits.
- **Gate every change with `bash tool/team_verify.sh [--team <team>] [files]`**
  (about a minute): lane, parse, missing `AppLocalizations` getters, l10n
  parity and Arabic count against HEAD, and new invisible characters. It does
  not replace one `flutter analyze` per batch. Map freshness:
  `bash tool/check_team_ownership.sh --stale`.
- **Shared files are held by the team lead**: `app_localizations.dart`,
  `design_tokens.dart`, `router.dart`, `navigation_bar.dart`, `tab.dart`,
  `main.dart`, `repository_providers.dart`.

---

## Environment gotchas — read before running anything

**`flutter build web --release` takes ~18 minutes.** Backgrounded shells get
killed at session boundaries mid-build, leaving an empty log. Detach it:

```powershell
Start-Process flutter.bat -ArgumentList 'build','web','--release' `
  -WorkingDirectory (Get-Location).Path `
  -RedirectStandardOutput $log -RedirectStandardError "$log.err" -WindowStyle Hidden
```

Watch for `build/web/main.dart.js` changing mtime; that file is written last.

**⚠️ Under memory pressure the release build dies _silently_.** Twice on
2026-09-11, with agents running and ~0.2 GB free, the dart2js compiler died
mid-compile and wrote no error. The flutter_tools parent process lived on at
0 CPU for five hours with the log frozen at `Compiling lib\main.dart for the
Web...`. With the agent sessions closed and ~1.5 GB free, the same build
finished in **10 minutes**. So: close idle agent sessions before building, and
watch for a stall (no dart CPU growth for several minutes) instead of trusting
a long timeout. The deploy is `firebase deploy --only hosting --project myagoraz`.
To verify it, check that live `main.dart.js` matches the local file's byte count.

**`flutter analyze lib/` takes 5–25 minutes** here (longer in a fresh worktree,
where the *first* run fails on pub-get noise and the second succeeds). Baseline:
**0 errors, 0 warnings, 62 infos** (69 before the 2026-09-12 dead-code
deletion). It exits 1 whenever any info exists, so read the counts, not the
exit code. Judge a change by *diff* against the
baseline, not by the number — it varies between worktrees.

**⚠️ `flutter analyze` here emits some issues _twice_, at random.** One run
printed `123 issues found` for a tree that a later run scored at 69. Count
**unique** issue lines (`sort -u` on the `info -`/`warning -`/`error -` lines),
never the printed total, or a clean tree will look like a 54-issue regression.

**`dart format --output=none lib` is the cheapest first move on any inherited
or unfamiliar worktree.** It finds parse errors in ~15 seconds, where analyze
takes 20 minutes to reach the same conclusion. This is not hypothetical: ~1,500
lines of rewritten checkout reached integration having never parsed at all —
`ShowOrderSummary.build` opened six nested widgets and closed four — so nothing
in it had ever been type-checked and every comment it carried was unverified.
`--output=none` writes nothing, so it is safe on a dirty tree. Note `dart` is
**not on `PATH`**; it is at `C:\src\flutter\bin\dart.bat`.

**`flutter test` cannot load any test in this checkout.** Flutter's generated
test listener does not escape the apostrophe in `Fanterlin's Projects`. Verify
pure-Dart logic by copying it to a temp dir and `dart run`-ing it standalone.

**`hivecontrol workspace message-child <branch> <message>` truncates the
message at the first newline.** A multi-paragraph instruction arrives as one
sentence and the agent silently works from the fragment. Send agent
instructions as a **single line**.

**PowerShell re-tokenises native-exe arguments that contain double quotes.** One
long `-p '…"foo"…'` prompt arrives as a dozen separate arguments and the command
fails with `too many arguments … Expected 1 argument but got 12` — the count
tracks how many quoted phrases were in the text, which is the tell. For
`git commit`/`merge` write the message to a file with
`[System.IO.File]::WriteAllText` and pass `-F <file>`. `hivecontrol` has no
equivalent flag, so strip them instead: `$p = ($p -replace '"', '')` before the
call. Single quotes and apostrophes pass through fine; only `"` breaks.

**⚠️ Backslash-u escapes in an agent's edit can land as the raw character.**
On 2026-09-13 a Dart string meant to hold the escapes for the bidi isolates
(U+2066 / U+2069) reached the file as the invisible characters themselves, and
a split marker meant as an escaped NUL became a literal U+0000 byte. The
analyzer flags the first (`text_direction_code_point_in_literal`) but not the
second, and a NUL byte can make git treat the file as binary. After any
agent batch, scan the changed files for code points below U+0020 (other than
tab, CR, LF) and for U+200B–U+200F, U+202A–U+202E and U+2066–U+2069. Build
the scan's character set from integers (`[char]0x2066`), not escapes in the
command text: the same decoding turns the scanner's own pattern into raw
control characters, and the command is then refused. The six U+200E marks
around numbers in the Arabic ranking copy (three lines, two marks each) are
deliberate, and so are two more, each keeping an order reference one token in
Arabic: `lib/ui/store/web/dashboard_desktop_orders.dart:277` and
`lib/ui/pages/User/web/account_desktop_orders.dart:896` (since `6bc8046f`).
(There were eight until 2026-09-14, when the Arabic `reviewsMentionsNote` lost
its ±0.05 claim and the two marks with it.)

**No `psql`, Supabase CLI or Docker.** SQL can be *parsed* (`libpg-query` via
npm) but never executed. Migrations are applied by the user in the Supabase
dashboard SQL editor.

**⚠️ Never edit `lib/l10n/app_localizations.dart` or
`lib/Widgets/design_tokens.dart` with PowerShell `Get-Content` / `WriteAllLines`.**
Without an explicit encoding, `Get-Content` decodes UTF-8 as the system ANSI
codepage and the write re-encodes it — silently destroying every Arabic string
(this happened; 13,561 Arabic characters became mojibake). Use the Edit tool, or
`[System.IO.File]::ReadAllText/WriteAllText` with an explicit
`UTF8Encoding($false)`. For merges, `git merge-file` operates on bytes and is
safe.

---

## Localisation

`app_localizations.dart` is **hand-written** — no `.arb` files, no codegen. A new
string needs **three** edits:

1. an entry in the `'en'` map,
2. an entry in the `'ar'` map,
3. a getter.

Miss the Arabic entry and `_translate` returns `''` — a silent blank, never an
error. Several shipped keys had exactly this bug.

**Counting occurrences to verify this: a correct key appears _four_ times, not
three.** The getter is `String get foo => _translate('foo');`, which mentions
the name twice on one line — so it is en map + ar map + getter name + getter
string. A grep that expects three will flag every correctly-formed key in the
file. (Keys that are also *used* inside this file count higher still.) The
cheap check is a diff of the Arabic character count before and after: it must
go **up**, never down.

Arabic type goes through `AgoraTokens.arabic()` / `WidgetRef.localizedStyle`,
which drop 2px and clear `letterSpacing` (positive tracking breaks Arabic
cursive joins). Prices and rank numerals stay Western digits via
`AgoraTokens.numerals`.

### Resolving a conflict in `app_localizations.dart`

Every screen appends its block to the same three places, so two branches almost
always conflict here, and this is the file the project has already destroyed
once. The recipe:

1. **Check both sides for collisions first.** List the key names and getter
   names each side added and intersect them. In practice there is no overlap —
   the conflict is two *adjacent* additions at one insertion point, not two
   edits to the same line — so the resolution is "keep both blocks, in order".
2. **Delete only the conflict-marker lines**, addressed by line number
   (`sed -i '<n>d;<n>d;<n>d'`, or a targeted Edit that removes the marker and
   nothing else). **Never** read the whole file into a variable and write it
   back: that read-modify-write is exactly where the ANSI re-encoding happens.
3. **Prove it afterwards with arithmetic.** The merged file's Arabic character
   count must equal *base + what ours added + what theirs added*. Not "about
   right" — exactly. Worked example from the 3b/2e merge: base 15,130, ours
   +185, theirs +517, merged file 15,832.
4. Then re-check no key is duplicated within either map, and that en/ar parity
   did not get worse.

Parity is bad and was bad before this work: **28 keys sit in `'en'` with no
`'ar'`, and 89 sit in `'ar'` with no `'en'`.** Each one renders as an empty
string to readers of the other language. Two of them (`userNotAuthenticated`,
`orderPlacedSuccessfully`) were on the checkout screen and were fixed by 2e.
The rest are still there and are worth a dedicated pass — they are shipped
bugs, not cosmetic.

---

## The ranking — what is actually true

The shipped formula is in `lib/ui/reviews/realtime_ranking_service.dart`:

```
rankingScore = (averageRating × confidence) + helpfulnessBoost + freshnessBoost
               + sentimentModifier          → clamped 0–5
confidence       = min(1, log₁₀(reviewCount + 1))   // saturates at ~9 reviews
helpfulnessBoost = min(0.3, helpfulCount ÷ reviewCount)
freshnessBoost   = min(0.2, reviewsLast30Days ÷ reviewCount)
sentimentModifier= ±0.05
```

**⚠️ No production scorer applies `sentimentModifier`** (checked 2026-09-14).
The board's own recomputation calls `calculateRankingScore` without it
(`realtime_ranking_providers.dart:269-274`), and the server SQL leaves it out.
Only the dev-only native writer passes it. Two review strings still tell
shoppers that wording moves the score by ±0.05 (`reviewToneNote`,
`reviewsMentionsNote`). Whether to change the strings or add sentiment to the
SQL is a CTO decision, tracked in `docs/engineering/STATUS.md`. The ranking
team also reports that the board overrides server scores with its own
recomputation for the up to 24 stores it shows (`docs/engineering/teams/ranking.md`).

**Do not trust `ENHANCED_RANKING_SYSTEM.md`** — it documents
`lib/services/ranking_service.dart`, which does not exist. Several other files
are dead and marked as such in their headers.

What writes it (all live since 2026-09-12):

- **Scores are written server-side by `pg_cron`**: job `refresh_top_ranks`,
  `*/15 * * * *`, `SELECT public.refresh_top_ranks();`. Confirmed running
  (`top_ranks.updated_at` moved 20:39:56Z → 21:30:00Z with no client open).
  `updated_at` is stamped every run; `rank_updated_at` only when a rank
  changes, so watch `updated_at` to tell whether the job is alive.
  `AppConfig.enableTopRanksWriter` is still dev-only and no longer needed.
- **`helpfulnessBoost` is live**: `20260910_wire_review_helpful.sql` is
  applied. Whether a vote actually counts has not been tested signed-in.
- **Monthly snapshots need their own schedule.** `capture_monthly_ranking_snapshot()`
  (idempotent per calendar month) was only ever called by the client, from
  `monthlyMoversProvider`. With movers hidden (M-15) nothing would call it,
  so job `capture_monthly_ranking_snapshot` runs it daily at `10 0 * * *`.
  The SQL was handed to the user on 2026-09-13; confirm the job exists in
  `cron.job` before relying on the history.

`MARKETING_BRIEF.md` documents what may and may not be claimed publicly. Keep it
in sync when the ranking changes.

---

## Pending — user action required

**✅ All ten migrations below were applied by the user on 2026-09-12**, and
checked from outside with read-only anon REST probes: `users` returns 0 rows
to anon, `public_profiles` answers, and `store_follows`, `ranking_snapshots`,
`orders.delivery_fee` and `reviews.title` exist. **Not provable from outside:**
that following saves, helpful votes count and post likes stick. Those need a
signed-in test, and following does not go Live (M-15) until it passes. The
notes below are kept for what each migration does.

Six migrations, in `supabase/migrations/`, in this order:

```
20260907_add_monthly_movers.sql
20260907_wire_post_likes.sql
20260907_improve_reviews.sql
20260908_add_store_follows.sql
20260908_fix_movers_category_case.sql
20260910_wire_review_helpful.sql
```

Apply via the Supabase SQL editor, then run `supabase/verify_20260907.sql`.
Until then: the feed's Following tab, monthly movement, and the helpfulness
ranking term all sit in honest empty states.

**Four more, written 2026-09-12**, independent of the six above and of each
other. Apply in this order:

```
20260912_protect_user_contact.sql    # 🔒 apply this one first
20260912_add_order_delivery_fee.sql
20260912_order_status_ladder.sql
20260912_refresh_top_ranks.sql
```

- **`protect_user_contact`** closes a live privacy hole: `users_select_all
  (USING true)` let any caller read every shopper's phone and email, and
  checkout writes both there. Replaced by own-row + the store owner of an order
  that user placed, plus a `public_profiles` view (name and photo public,
  contact null). One app read needed pairing with it — `favorite_repository`
  tries the view and falls back to the table, so it works either side of the
  migration.
- **`add_order_delivery_fee`** adds `orders.delivery_fee` / `delivery_distance_km`
  and extends both checkout RPCs. It **drops the old RPC signatures first** —
  adding parameters creates an overload and PostgREST resolves by argument
  name, so the deployed app's six-name call would match both and fail every
  checkout with PGRST203. **This supersedes the user's earlier "Option A, no
  migration on the payments path" decision** — the app works unmigrated either
  way, so applying it is the decision.
- **`order_status_ladder`** adds `marketplace_set_order_status`.
  `orders.status` always allowed `out_for_delivery`/`delivered`; nothing ever
  wrote them.
- **`refresh_top_ranks`** puts the shipped ranking formula in SQL so scores are
  written server-side instead of by whichever dev machine last ran the dev-only
  writer. **The sentiment term is omitted** (it is a Dart lexicon), so server
  scores differ by at most ±0.05. `pg_cron` is used only if already installed;
  otherwise the file prints the SQL to schedule by hand — **without a schedule
  the board still never updates.**

All the app code shipped with these degrades gracefully while they are
unapplied: a missing column, parameter or function is detected (PGRST202 /
PGRST203 / 42883) and the app retries without it or falls back.

Also outstanding: Android `MAPS_API_KEY` (unset — map tiles will not draw on
Android; web has a key), and `.claude/settings.json` for agent auto-accept.

**Building the APK on this machine.** Setup as of 2026-09-13:

- **SDK:** Android Studio is installed, with its SDK at
  `%LOCALAPPDATA%\Android\Sdk` (platform 37, build-tools 36). Its setup did
  not install the SDK command-line tools, so `flutter doctor --android-licenses`
  fails with "sdkmanager not found". Add them in Android Studio → SDK Manager →
  SDK Tools. The build does not need them: the `android-sdk-license` file was
  already written during setup.
- **⚠️ Java:** don't build with Android Studio's bundled Java. It is Java 25,
  and this project's Gradle 8.11.1 cannot run on it. Microsoft OpenJDK 21 is
  installed via winget, and Flutter points at it:
  `flutter config --jdk-dir "C:\Program Files\Microsoft\jdk-21.0.12.101-hotspot"`.
  Upgrading Gradle to 9.x would also mean moving AGP 8.9.1 and Kotlin 2.1.10.

Build with `flutter build apk --release`, detached like the web build.

There is no `android/key.properties`, and `build.gradle.kts` used to throw
while configuring the build without it, even for debug. It now signs release
builds with the debug key when the file is absent. **That change is not
committed:** as of 2026-09-14 it exists only in the working tree
(`android/app/build.gradle.kts`, `android/gradle.properties`), and HEAD still
fails without the file. That APK can be sideloaded
but not uploaded to Play. `packaging.jniLibs` drops `armeabi-v7a`, so the APK
does not run on a 32-bit-only phone. Building the APK and the web release at
the same time will exhaust memory on this 7.8 GB machine.

**Enable the Geocoding API for the web Maps key** (Google Cloud console →
APIs & Services → enable "Geocoding API", and allow it in the key's API
restrictions). Tested on the live site 2026-09-11: every geocoder request
answers `REQUEST_DENIED: The webpage is not allowed to use the geocoder`.
Until it is enabled, a *typed* address can never be located on web, so checkout
can price delivery there only through "Use my location" (browser geolocation,
no geocoder), and it tells the shopper so. `package:geocoding` has no web
implementation at all, which is why the web half is the Maps JS geocoder —
see `lib/services/geocoding/address_geocoder.dart`. No code change is needed
once the API is on.

---

## Redesign progress — 25 of 26 screens, all deployed

**Deployed** (last deploy 2026-09-13 from `b77120a8`: Arabic search folding
on Near me, `dir="ltr"` map fix, map band pills, Ranked without the category
card, the store orders status button and the other dead-button fixes; live
`main.dart.js` is 6,651,364 bytes and its SHA-256 matches the local build.
That build compiled in 1,294 s at ~0.4 GB free. The deploy before it,
`40c02ba7`, shipped Search 9a, Near me 9b/8f, paused hidden tabs, photos
decoded at their box, no-cache hosting, and Near me's fallback printing
Ranked's rating. Right after
`firebase deploy` the CDN served the previous release for a few seconds, so
re-check the hash rather than trusting the first download. The Search/Near me
build itself compiled in 819 s, after the idle Claude sessions were stopped at
0.18 GB free): mobile 1a Ranked · 1c Search ·
1d Product detail · 1e Near me · 2a Feed · 2b Store profile · 2c Reviews ·
2d Write a review · 2e Cart & checkout · 2f Orders · 2g You · 2h Business
dashboard · 2i Role selection; desktop 3a Ranked · 3b Search · 3c Business
dashboard · 4a Product detail · 4b Store profile · 4c Checkout · 4d Feed ·
4e Near me · 4f Account/orders · 4g Store reviews · 4h Role selection. Also
live: the web-geocoding / checkout-label fix (`be4b7d75`); dart2js compiled
the JS-interop geocoder without complaint.

**1b is dropped** (founder, 2026-09-12): it was an alternative Ranked
treatment of a surface 1a already ships. Its one useful idea, the
nine-reviews explainer, now sits on the phone board as `_WhyRankExplainer`
in `discover_page.dart`. The redesign is complete at 25 screens.

**Search and Near me were replaced on 2026-09-13** by the design team's specs
(vault `01-Departments/Design/`): Search `9a` supersedes 1c/3b, and Near me
`9b` (located) plus `8f` (no location) supersede 1e/4e. Both apply to phone
and desktop; colours use the new `…On(context)` roles in `design_tokens.dart`,
which map the spec's dark names onto this file's without duplicating
"surface" or "muted". Deliberate departures from the specs:

- **Search:** rank is gone (no "Best ranked", promoted strip, standing filter
  or rank lines) and results default to cheapest first. The discount badge
  needs `original_price`, which no form writes. `{area}` is the store's `city`.
- **Near me:**
  - no "Open now" chip (hours are free text, and the spec bans "open")
  - "RANKED IN CAIRO" became "RANKED" (the board is not Cairo-scoped)
  - "The board gets local" became "Same location, used everywhere"
  - "Type an address instead" is hidden on web until the Geocoding API is on
  - the fallback score comes from `rankingStreamProvider('All')`, because
    `storeRankIndexProvider` has no score (**1f** is not a screen: it is 1a
rendered in Arabic, an acceptance criterion for 1a — see AGENT_BRIEF §5.)

### Screens the app has that the DESIGN NEVER COVERED

> **Stale since 2026-09-12.** The table and the "Not started" line below
> predate the redesign of these screens. All four are now on the onboarding
> scaffold; see "The non-spec screens — done 2026-09-12" further down. The
> section is kept for the history.

The spec is 29 pages and exactly 26 screens, 1a–1f, 2a–2i, 3a–3c, 4a–4h. It
contains **no sign-in, sign-up, password, splash or profile-setup screen** —
searching it for "sign in / login / password / auth / OTP" returns nothing.
Those screens exist in the app, work, and use **none** of the design system:

| screen | file | AgoraTokens uses |
|---|---|---|
| Sign in | `Widgets/Froms/sign_in_page.dart` (381 lines) | **0** (raw `Colors.white`) |
| Business setup | `features/stores/store_setup/store_setup_screen.dart` → `AddBusiness` | **0** |
| Customer setup | `features/customers/customer_setup/customer_setup_screen.dart` | **0** |
| Auth callback | `ui/auth/auth_callback_page.dart` | **0** |

(For contrast, the redesigned role selection is 184.) They are the visible seam
in the product: a new user meets sign-in *before* anything redesigned. Bringing
them into the system is real work with no spec to follow — the natural direction
is 2i/4h's onboarding language (`AgoraTokens.onboardingCanvas` #020817 and
`onboardingPanel` #04101F). **Not started; the user has been told.**

The old duplicates under `ui/pages/` were deleted in `024623fb`. The live
role selection is `features/roles/role_selection_screen.dart`, which the
router imports. **Beware the name clash when checking referrers:** the dead
and live files had the same basename, so a name grep "finds" a referrer that
is really the other file. Resolve imports by path.

### The shell used to be chosen by PLATFORM, not width (fixed 2026-09-12)

`router.dart` built `kIsWeb ? MyTab() : NaviBar()`. **`kIsWeb` is true in a
phone browser**, so every phone visitor to myagoraz.web.app got the five-tab
desktop shell (Agora Hub · Explore · Feed · Nearby · Discover, labels
hard-coded English), and `NaviBar` — the redesign's four-tab mobile shell
(Ranked · Feed · Near me · You) — only ever rendered in a native build, which
is not shipped. Every screen *inside* the shell branched correctly on width, so
this was invisible in screen-by-screen review. It is now
`AgoraTokens.isWeb(context)`, the same 900 breakpoint the screens use.

**Both shells must be an `IndexedStack` with a visited set, never a
`PageView`.** The phone shell was a `PageView` driven by `animateToPage` until
2026-09-13, and the founder found the phone "super slow when navigating". A tab
tap swept through every tab in between, building the video feed and the map
just to pass them. Leaving a tab also disposed it, and with it the `autoDispose`
`rankingStreamProvider`. Every return to Ranked re-opened the stream and
re-fetched up to 24 stores' details and reviews (`realtime_ranking_providers.dart`
`refreshMetricsForStores`). Hidden feed videos still pause: posts are
`ListView` items with their own repaint boundaries, so an unpainted tab detaches
their layers and `visibility_detector` reports them hidden.

That client-side fan-out is itself now redundant, because the server writes the
same scores every 15 minutes, minus the ±0.05 sentiment term. It still runs
whenever the ranking stream emits. Cutting it is the next speed fix, if Ranked
itself is slow.

When timing Supabase from PowerShell, ignore multi-second outliers:
`Invoke-WebRequest` opens a fresh connection per call. Read
`x-envoy-upstream-service-time` for server time. From Egypt a round trip is
~250–400 ms.

**Kept tabs are paused while hidden.** Keeping every visited tab mounted made
switching instant, but on the founder's budget Android the app stuttered
"even on still screens". A headless probe caught the hidden Near me Google Map
fetching 16 tiles per window behind the other tabs. Both shells now wrap each
kept tab in `TickerMode(enabled: selected)`, and `near_me_page.dart` treats a
paused tab as `_MapSlot.none`, which releases the map. Returning to Near me
builds the map again (~1–2 s on a throttled CPU); that is the trade.

### Remote photos must be decoded at their box (2026-09-13)

Store photos are stored exactly as the camera took them. `MediaUploader` does
not resize on any platform and skips cropping on the web, so a live store photo
is 4608 × 3456 (2.9 MB, ~64 MB decoded) and is drawn as a 40–60 px tile. Only
profile photos are capped (512 px, `user_profile_form.dart`).

- **`memCacheWidth` alone does nothing on the web.** `cached_network_image`
  defaults to `ImageRenderMethodForWeb.HtmlImage`, whose loader ignores the
  decode size. Pair it with `ImageRenderMethodForWeb.HttpGet`. Both live in
  `lib/helpers/remote_image_decode.dart` (`coverDecodeWidth`,
  `remoteImageWebRender`); use them for every remote photo.
- Flutter's own `NetworkImage` honours `ResizeImage` on the web as-is.
- Applied so far: `StorefrontFrontage` and `StoreLogoMark` (every store photo on
  Ranked, Near me and Search), `AdaptiveRemoteImage`, the feed's post image and
  avatars, and the You avatar. `media_display_widget.dart` already had
  `memCacheWidth: 800` but was still on `HtmlImage`. (Nothing imports that
  file: it is dead. The live post surfaces are `EnhancedFeedPost` and
  `ImageFullScreenViewer`.)
- **Not yet decoded at their box (2026-09-14):** product photos on the store
  profile grid and the desktop product detail (`store_products_grid.dart:223`,
  no decode width). Also reported by the team maps and not yet checked: the
  dashboard logo tiles, the product manager grid, and the desktop feed rail
  avatars.
- **Supabase image resizing is not available:** `/storage/v1/render/image/`
  answers `FeatureNotEnabled` for this project.
- **Open:** resize on upload in `MediaUploader`, so new store photos stop
  arriving at camera size. Existing photos stay large until re-uploaded.

**Measuring the live site.** Headless Chrome driven over CDP (Node 22 has
`WebSocket` built in) with `Emulation.setCPUThrottlingRate` 4 reports network
requests per tab tap, long tasks and frame gaps; scripts were in
`%TEMP%\myagora_tabprobe\`. It cannot show GPU memory pressure (SwiftShader), so
a clean idle/scroll result does not rule out jank on a budget phone.

**⚠️ `web/index.html` must stay `<html dir="ltr">`, in Arabic too.** Flutter
draws RTL itself. The document direction reaches only the DOM elements Flutter
places over its canvas: platform views such as the Google Map and web video.
Flutter positions them with `position: absolute` plus a translate and no
`left`. Under `dir="rtl"` the browser first pins that box to the right edge, so
the translate lands twice. Until 2026-09-13 the file said `dir="rtl"`, which
caused three visible bugs:

- the desktop Near me map started at 904 px instead of 452, leaving a blank
  column beside the rail
- the phone band's map sat shifted inside its frame
- in Arabic, the map covered the mirrored rail entirely, so the Near me search
  field and shop list could not be reached ("Arabic search not working")

Diagnosed by reading `getComputedStyle(flt-platform-view-slot).left` over CDP,
which was `452px` under RTL and `0px` under LTR.

**Arabic text matching needs folding.** One word is written several ways: alef
with or without hamza or madda, ta marbuta as ha, alef maqsura as ya, optional
short vowels. On the live site "اورجينال" found the shop and "أورجينال" found
nothing. Near me now matches through `lib/helpers/search_text.dart`
(`searchMatches`).

**Server-side search folds Arabic through `imatch`, with no migration**
(2026-09-13). **⚠️ Not committed and not deployed as of 2026-09-14.**
`lib/helpers/search_pattern.dart` is untracked, and the repository edits that
call it were made at 16:04, after the 07:47 build that is live. The live site
still searches products and stores with `ilike`. `lib/helpers/search_pattern.dart` folds the query, turns each
letter with variants into a character class, allows optional marks after every
character, and sends it as a double-quoted `imatch` inside `or=(...)`. The
product, discovery and store repository searches all use it. Checked against
the live project with the anon key: the hamza, bare and diacritic spellings each
find the store, and `ilike` finds nothing for the hamza one. **Always quote
values in `or=`**: unquoted, a comma or parenthesis in a shopper's query
returned PGRST100, and the repositories' `catch` turned it into "no results".
Search 9a's store half, which matches in Dart, uses `foldForSearch` too.
Don't "fetch and filter in Dart" for products: that page is capped at 200
rows, newest first.

**Arabic display rules learned in the same pass:**
- **Category names:** show them through `localizedCategoryTitle`, but only as
  rendered text. The value compared, stored in a provider or sent to
  Supabase stays as the database spells it (Near me chips, Search facets).
  `categoryLabel('Restaurants')` and `localizedCategoryTitle` disagree
  (المطاعم vs Local & Flavor). Meta lines now use the latter, so "Restaurants"
  reads "Local & Flavor" in English too.
- **Arrows:** `chevron_left/right`, `arrow_back/forward` and their
  `_rounded` variants declare `matchTextDirection`. Never swap them by hand for
  RTL: nine screens did, so their arrows pointed the wrong way in Arabic.
- **Plurals:** use `_countPhrase` in `app_localizations.dart`
  (One/Two/Few/Many/Other keys, CLDR last-two-digits rule, Arabic only).
  `AppLocalizations.deviceLanguage` is the app locale, despite its name.
  Converted: the Ranked, Near me and Search counts. Still singular-only: POS,
  analytics, `minutesAgo`/`hoursAgo`/`daysAgo`, and the multi-count summaries.
- **Digits:** `NumberFormat` for `ar` gives Western digits, but intl's `ar`
  *date* symbols give Arabic-Indic. Order dates go through `latinDigits`
  (`search_text.dart`). Other `MaterialLocalizations` dates (account orders,
  POS, analytics) still print Arabic-Indic beside Western counts.
- Still English in Arabic: city names (no localiser), the monthly movers'
  'Unknown store' (movers are hidden), `/NotificationTest`, 57 keys that
  have Arabic but no English, and 12 unused keys that have English but no
  Arabic.

**Ranked, and buttons that did nothing (2026-09-13).**

Ranked page:
- The phone Ranked page no longer has the category header card
  (`category_header.dart` is deleted). It repeated the pinned category chips,
  and its pills looked tappable but weren't.
- "Every store" (`stores_grid.dart`) now has its own localised header (title,
  count, one "Sort: …" button), and its cards print the board's rating, not
  `rankingScore`.
- The desktop Ranked page's Sort and service dropdowns were written to
  providers nothing on desktop read. The same grid now renders under the
  desktop board, with a one-line note that the controls apply to that list,
  not to the ranked board.

Dead controls found by an audit and fixed:
- **Comment buttons** in the reel rail and the full-screen image viewer are
  removed, because there is no comments backend.
- **The image viewer's ⋮** is removed; the bar already has Share.
- **The owner's `/OrderPage` "Track Order"** was a coming-soon snackbar
  whose label the ledger bans. It now advances the recorded status through
  `applyStoreOrderStatus`, and only for the store's owner.
- **The edit-product preview** is `IgnorePointer`.
- **The crash screen's button** goes home.
- **Dead files carry the same patterns**
  (`integrated_content_main_screen.dart`, `viedo_reels.dart`, `profile/post.dart`).
  Don't wire them; nothing reaches them.

**Hosting cache.** `firebase.json` sends `Cache-Control: no-cache` for every
path. Before 2026-09-13 Firebase's default `max-age=3600` let a phone keep the
previous `main.dart.js` for up to an hour after a deploy, so "the fix didn't
work" could mean "the phone never got it".

The 4a–4f batch was built by five **in-process subagents in one working tree**
(no DevSwarm workspaces, no worktrees): Edit-only on the shared l10n and token
files, no analyze/build/commit by the agents, the parent type-checking each
screen as it reported and committing once at the end. It worked cleanly — one
type error across five screens — and is the pattern to reuse.

### The non-spec screens — done 2026-09-12, all deployed

Everything the app has that the design never covered is now in the system:
sign in · auth callback · shopper setup · store setup (the onboarding four,
on `lib/features/onboarding/onboarding_scaffold.dart`) · the **web top bar** ·
cart · notifications · chat list · conversation · favourites · settings · edit
profile · add product · edit product · post composer · catalogue groups.

**The coffee-shop POS suite is done too** (2026-09-12): the table floor and
wall display, the table editor and the table a guest lands on, the menu / cart
/ order flow, and the café analytics — ~7,300 lines that had **zero** design
tokens and **zero** localisation, now ~330 bilingual strings. Barista-facing
screens follow 2h/3c; the **wall display follows the dark signage surfaces**,
because it is read across a room by customers. The unreachable
`order_history_page.dart` and `pos/pos_settings.dart` were deleted in `024623fb`.

**These screens are Supabase, not Firestore.** Their own comments said
otherwise; the orphaned `systems/firestore_structure_v2.dart` is deleted.

**Three POS data-path defects — FIXED 2026-09-12 (`7641b835`), deployed:**

1. **The wall display had never worked on the route an owner takes to it.**
   `allActiveOrdersProvider` read `currentStoreProvider`, written only by a
   deep link and by the in-store menu behind a table QR — never by the TV
   toggle on `/ManageTables`. It now falls back to
   `getCurrentUsersPrimaryStoreId()` (the same `owner_id = auth.uid()`
   resolution the floor grid uses). The provider still wins when set: on the
   customer paths it is the store the guest scanned into, which need not be one
   this account owns.
   **⚠️ Only half fixed (checked 2026-09-14).** The provider falls back, but
   `WallDisplayMode.build` still shows "no store open" whenever
   `currentStoreProvider` is null (`wall_display.dart:235,254-258`), so the
   owner's TV toggle still lands on an empty screen. The notification panel on
   `/ManageTables` gates the same way. Tracked in `docs/engineering/reports/pos.md`.
2. **A second round undercharged the table.** `createOrder(existingOrderId:)`
   rewrote `orders.items` / `total_price` from the *current cart alone* and
   re-inserted every `order_items` row, while the cart is emptied after each
   send. It now reads the order's existing lines back off the row
   (`_cartItemsFromOrderRow`) and merges them with the cart by product **and**
   customisations (`_mergeOrderLines`): the same drink twice becomes one line
   of two, a large and a small stay separate, and a line's **recorded
   subtotal** is kept rather than recomputed, so a price change since does not
   reprice what the table already ordered. The button says "Add to order #x".
3. **An order belonging to another table is refused.** `currentOrderProvider`
   is session-wide and nothing cleared it. `createOrder` now checks the
   attached order is *this table's* and still open, and starts a new order when
   it is not — the guard sits in the service because every caller writes money
   through that one method. The cart also clears the provider when it opens
   with no order in the URL.

   Verified by 15 standalone assertions on the merge arithmetic (`dart run`,
   since `flutter test` cannot load a test here).

Also reported: the table page redirects unconditionally (a guest scanning a QR
for a table that does not exist is pushed into its menu anyway), and no table
field can be cleared (`updateField` merges with `??`, `updateTable` writes only
non-null columns) while the fields say "Optional".

**Café analytics were wrong three ways, now fixed at source**
(`analytics_repository.dart`): cancelled orders counted as revenue (no status
filter at all), "today" was bucketed in UTC against a local clock (in Cairo
everything before 03:00 fell out of today — the reason `dashboard_data.dart`
derives its own count), and the peak hour was the UTC hour, tie-broken by map
order so it changed between loads. Both charts also drew **every bar under the
wrong date** (bars in insertion order, labels sorted) on a sparse axis that hid
quiet days. `fl_chart` is now imported by no reachable screen.

⚠️ **`DateFormat` with an explicit locale is SAFE here.** Several files briefly
claimed it would throw because `initializeDateFormatting` is never called. It
would not: `GlobalMaterialLocalizations.delegate` (installed in `main.dart`)
calls `initializeDateFormattingCustom` for every locale it loads
(`flutter_localizations/lib/src/utils/date_localizations.dart:22`).
`MaterialLocalizations` is still preferred — it cannot drift from the locale the
tree is rendering in — but the reason matters.

**Bugs this batch found in shipped code** (all fixed; each would have survived
a pure restyle):

- **🛒 The cart refused every order.** `cart_repository._availableStock` was
  `stock_count ?? quantity ?? 0`, and `products.stock_count` is
  `INTEGER DEFAULT 0` — a NON-NULL zero, so `??` never read `quantity`. Every
  line got `isCheckoutBlocked`, which is what disables Place order on 2e. Both
  server functions use `GREATEST(COALESCE(stock_count,0),COALESCE(quantity,0))`
  and had already admitted the item, so the client was refusing orders the
  database would have taken. **If a stock rule is ever changed again, change it
  in both places.**
- **Stock is now written.** One field writes `quantity` *and* `stock_count`;
  the `stock_count > 0` guard in `ProductModel.toInsertMap` is gone (safe:
  `toInsertMap` feeds only `createProduct`/`updateProduct`, whose only live
  callers are the two product forms; `ProductManager.saveProduct` has no
  callers). "Sold out" and "never recorded" are finally different.
- **Every non-All tab in the product manager was empty** — it compared
  `product.productType` (DELIVERY/IN_STORE) against the store's free-text
  catalogue groups.
- **Arabic typed backwards in the chat composer** (`TextDirection.ltr` pinned
  on the field), and bubbles clipped the wrong corner in Arabic (absolute
  instead of directional radii).
- **Editing a profile erased `users.metadata`** — `updateUserProfile` replaced
  the column and the edit screen passes none, so `profile_completed` went with
  it. It merges now.
- **`MediaUploader` could not report a cleared photo**, so the post composer
  submitted a removed file's cache path.
- Favourites hearts could render hollow on saved stores (two subscriptions,
  list arrives first) and a tap then wrote a duplicate add.
- A returning owner could not save catalogue groups; the editor had no
  validation and would publish a 0 price.

**Product changes worth knowing:** the web app now lands on **Ranked** (no
route reached that tab before), and the **notification settings page was
removed** — six switches over a notifier that persists nothing and preferences
nothing reads. Reversible. The route and its entry points are gone, but
`lib/ui/Notification/notification_settings_screen.dart` is still on disk,
imported by nothing.

The orphans this batch left (`UserAccountScreen`, both product dropdowns,
`EmptyStates.emptyFavorites`, `favorites_provider.dart`) were deleted in
`024623fb`.

### The owner's account destination is their storefront (2026-09-12)

`OwnerStorefrontPage` is the "You / Business" tab in both shells
(`navigation_bar.dart:55`, `tab.dart:104`). An owner lands on their own
storefront; a shopper gets `YouPage` unchanged. Two traps came out of that and
are now fixed — both are the same shape, so expect more of it:

- **A screen built as a pushed page does not become a tab for free.** 2b's
  cover carries a back arrow whose fallback is `canPop() ? pop() : go('/')`.
  At a shell `canPop()` is false, so the arrow navigated to the location
  already showing: a prominent control that did nothing. `canPop()` cannot
  tell a tab from a cold shared `/p/:id` link — both report false — so the
  caller decides. `ProfileView.showBackButton` threads to both compositions
  and `OwnerStorefrontPage` passes false.
- **Invalidating a derived `Provider` refreshes nothing.**
  `dashboardStoreProvider` is a plain `Provider` over `appStoreStreamProvider`;
  invalidating it re-runs the mapping against the stream's cached last value.
  Invalidate the *stream* provider. `ProfileView.onRefreshStore` exists because
  the page's own `resolvedProfileStoreProvider` is not where a supplied store
  came from either. (4b has no pull-to-refresh at all — the row is live there
  regardless, `stores` streamed by `owner_id`.)

Pushing `/Account` from the storefront uses `AccountRoutePage`, not `YouPage`
bare: the tab carries no back affordance of its own, and the wrapper adds one.

### Found by the 4a–4f batch, not fixed

- ~~🔒 Every user's name and phone are world-readable.~~ **Closed** by
  `20260912_protect_user_contact.sql`, applied 2026-09-12; anon now reads 0
  `users` rows.
- **Order status: who advances it is decided (M-16).** The **store** marks
  out-for-delivery and delivered now, via `marketplace_set_order_status`
  (applied). Later a **connected courier app** takes it over
  (`deliveries.driver_id` is the hook). The screens may show order *status*,
  but **live tracking is banned** from copy until that app exists (M-15).
- ~~**`/OrderDetail`** is English-only with a hard-coded `deliveryFee = 0.0`~~.
  Fixed in `5e951734`: it is localised, and the old label and fee survive only
  in its header comment.
- ~~**2f's receipt sheet** has no goods-only note~~. Fixed: it captions the
  total with `dashboardGoodsOnly` (`orders_sections.dart:1203`).
- **`_enrichOrders`** writes English placeholders ('Store unavailable',
  'Product not available') into order rows, which 2f and 4f show as names.
- **`order_repository.dart`** returns hard-coded English failure messages that
  `_placeOrder` shows before its localised fallback.
- ~~`l10n.error` has no English entry~~. This note was wrong: the entry is at
  `app_localizations.dart:240` in the `'en'` map.
- ~~**Two location stores**~~ **Fixed in `ba7feb78`.** `deliveryFeeNotifierProvider`
  is now an alias of `deliveryFeeProvider` (`helpers/change_notifiiers.dart:226`),
  so one location serves checkout, Near me, the boards, store profile and product
  detail. Checkout's `clearLocation` clears it everywhere, by design.
- Category names are English-only (Arabic chips read "Coffee Shops 6").
- ~~No route opens the web shell's Ranked tab~~. Stale: the web shell opens on
  Ranked (`tab.dart:81`).
- ~~`stock_count` is never written~~. Stale: both product forms write
  `quantity` and `stock_count` from one field (`Widgets/Froms/product.dart:811-812`,
  `edit_product_fileds.dart:1450-1451`).

### Founder decisions, 2026-09-12

Recorded in the vault decision log as M-15 and M-16. Code follows them:

1. **900px breakpoint: keep it through alpha.** Follow 900 everywhere. After
   alpha, phones are always mobile regardless of width.
2. **`orders` has a delivery-fee column now** (`delivery_fee`,
   `delivery_distance_km`, applied).
3. **D-10 ledger conflicts:**
   - the score breakdown stays
   - following stays, and goes Live only after its signed-in test
   - **"Monthly movers" is hidden until Phase 3** behind
     `AppConfig.showMonthlyRankMovement` (false); in-session movement still
     shows
   - order status may be shown; tracking may not
4. **A connected delivery app is planned** (M-16) and will own
   delivered/out-for-delivery later. It is in the vault's proposed features.
5. **Phone first-run screens carry the EN/ع switch**: the onboarding
   scaffold's head row and role selection's `_RailAndLanguageRow`.
6. **Dead code deleted** (`024623fb`, fourteen files). Full analyze after the
   batch: 0 errors, 0 warnings, **62** infos. That is the new baseline.

Web screens are *not* new screens. The mobile redesign already renders on web
today: those agents deliberately clamped their layouts to
`AgoraTokens.mobileFrame.width` (424) and left a note saying 3a–4h is where the
desktop composition belongs. A web-screen agent adds a desktop branch above
`AgoraTokens.webBreakpoint` (900) to the *same* files and leaves the mobile
composition below it untouched. 3a is the worked example.

Design tokens live in `lib/Widgets/design_tokens.dart` (`AgoraTokens`) and are
the single source of truth. The app shell is `lib/Widgets/navigation_bar.dart`
(mobile, four tabs) and `lib/Widgets/tab.dart` (web, five tabs) — screen work
should not edit either.

**Nothing in the redesign has been visually verified.** Every screen was checked
by static analysis and width arithmetic only; no agent can run the app.
RenderFlex overflow is the likeliest defect and `flutter analyze` cannot see it.

---

## House rule that produced the good findings

*Render nothing you cannot source from real data.* Where a design showed a field
the schema lacked, the agents substituted something true and reported the gap —
a monogram instead of a fake logo, `product_type` instead of an invented delivery
window, `working_hours` verbatim instead of a parsed "open until", month-over-month
movement instead of a session-only delta, and a deleted fabricated Cairo map
centre. Following that rule is what surfaced most of the real bugs in this
codebase.
