# MyAgoraz — working notes

Read this before touching the repo. It holds the rules and traps that are not
discoverable from the code. **The story behind them** (deploy logs, redesign
progress, how each bug was found) is in `docs/engineering/HISTORY.md`, a copy of
this file before it was cut down on 2026-09-14. Its headings are unchanged, so
older citations like "CLAUDE.md, <section>" grep there. Where the two disagree,
this file wins.

## What this project is

A marketplace for local Egyptian brands, organised around a **live ranking of
stores**. Bilingual English/Arabic with full RTL. Flutter, deployed to Firebase
Hosting (`myagoraz`), backed by Supabase (not Firestore, whatever old comments
say).

The 26-screen redesign (`docs/design/SCREEN_SPECS.txt`, `docs/design/screen-specs.pdf`,
rules in `docs/design/AGENT_BRIEF.md`) is complete at 25 screens (1b dropped),
plus the non-spec screens and the café POS suite. Search is spec `9a` and Near
me is `9b`/`8f` (vault `01-Departments/Design/`). Work now runs as fix and
feature passes through the engineering teams.

**Brand and Arabic terms (CTO, 2026-09-17):** the app calls itself **Agora**
(`AppConfig.appName`); MyAgoraz is the company, domain and store-listing name.
In Arabic a store's position is المرتبة, the score النتيجة, reviews المراجعات,
star ratings التقييم, the board الترتيب and the Feed المنشورات
(`docs/design/ARABIC_GLOSSARY_PROPOSAL.md`).

**Design rules:** designers and all screen work follow
`docs/design/DESIGN_GUIDELINES.md` (principles, the tokens in use, states, RTL,
voice and wording, what may be claimed, the bilingual glossary, and the handoff
checklist). `AgoraTokens` wins where the two disagree.

**Product scope for other departments:** `docs/PRODUCT_SCOPE.md` — what the app
does today, what is deliberately not built, and what may be claimed publicly.

**Deploy state:** the live build is from `fbbf87e8` (2026-12-03, pushed to `origin/building`): product groups are real records (up to 20 per store; a rename or delete carries the group's products; `20261202_store_product_groups.sql` applied by the CTO 2026-12-03 and verified: 14 groups, 45 of 45 products linked), plus `ebe4830f` (the deep-link stub, a duplicate provider, dead `saveCart` and the raw `print(` calls removed); `main.dart.js` 7,458,260 bytes, SHA-256 `63964b3d…` on both domains. Before it, `fe3b60fc` (2026-12-02): the product group is a required dropdown in Add and Edit product, `main.dart.js` 7,452,668 bytes, SHA-256 `bbf5c18e…` on both domains. Before it, `a0747fdb` (2026-12-01, not yet pushed): simpler Add post, Add product and Edit product layouts (one column, fields in fill-in order), `main.dart.js` 7,426,860 bytes, SHA-256 `d08b2690…` on both domains. Before it, `6df16448` (2026-12-01, pushed to `origin/building`): the owner operations pass (owner replies to reviews, orders reduce stock with served café rounds kept, "Hand to courier" marks a delivery delivered, owner navigation on every owner screen, redesigned checkout and store order list, "Available to order" switch), on top of the rest of the redesign; `main.dart.js` 7,426,181 bytes, SHA-256 `427dc951…` on both domains. Its migrations `20261130_review_replies.sql` and `20261130_orders_reduce_stock.sql` were applied by the CTO 2026-12-01 and verified. Earlier history: the build before the redesign was from `d3f40ab2` (2026-09-22, not yet pushed): the café loop pass (till on phones, status step, pay sheet, cancel with a reason, table setup) and the warm table editor, `main.dart.js` 7,112,504 bytes; its `20260922_pos_close_tab.sql` and the two 20260924 notification triggers were applied 2026-09-26, but the app that calls them is not deployed. Previous: `3e831953` (2026-09-21, pushed to
`origin/building`): the café suite, all thirteen surfaces of
`docs/design/CAFE_SUITE_SPEC.pdf` (plan and rulings in
`docs/engineering/CAFE_BUILD_PLAN.md`), on the warm café palette
(`lib/Widgets/cafe_palette.dart`, never the shopper navy), with the Arabic pass
done. **Its five migrations (20260920_*, 20260921_cafe_trade_read) are not
applied**, so rounds, options, zones, zone money, the median and the late rule
all degrade to silence rather than to a wrong figure. Nothing in the suite has
been rendered. Previous: `860e2e06` (2026-09-20, pushed to
`origin/building`): fix passes C and D (video playback and leaks, onboarding
return path, resumable store setup, Open now and exact category counts in Search,
Near me hours, Cairo DST past 2027, share card and Agora icons, dead code), plus
/release-gate and the release-sweep workflow. Migrations 13, 15, 17-21 were
applied 2026-09-20; 14 stopped itself and 16 still needs approval. Previous:
`7c71cdc8` (2026-09-17, pushed to
`origin/building`): Wave B (whole-pound fee, delivery needs a location, Open now
in Search, till status via `pos_set_order_status`, Top ranked paging, Hotels &
Travel; its migrations 20260918_* are not applied), on top of `185dd6f9`: Wave A (the Agora brand, sign-in copy, the Arabic glossary,
owners' /Profile to their Business tab, Cancelled filter, fill from weekly hours,
the Arabic lexicon, dead-code removal), on top of `db64da33`: the fix pass (STATUS §3 — closed-store Buy now,
status ladder, searches and shared providers surfacing failures, inactive
stores, café table numbers, product photos under the store folder, chat
notifications), on top of `8d9db025` (store form in three steps) and
`6ca6d2dd`, the feature pass: café orders with QR codes,
live ranking, shopper cancel, server-priced checkout, paged search, opening
hours, feed paging, owner post actions, store description, open-a-store, photo
resize and Crashlytics (Android). The web build took ~12 minutes and the APK
56 minutes (R8). What is waiting is listed in `docs/engineering/STATUS.md`.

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
- **Known open bugs** live in `STATUS.md` §3 and the team reports, not here.

---

## Environment gotchas — read before running anything

**`flutter build web --release` takes 10–22 minutes.** Backgrounded shells get
killed at session boundaries mid-build, leaving an empty log. Detach it:

```powershell
Start-Process flutter.bat -ArgumentList 'build','web','--release' `
  -WorkingDirectory (Get-Location).Path `
  -RedirectStandardOutput $log -RedirectStandardError "$log.err" -WindowStyle Hidden
```

Watch for `build/web/main.dart.js` changing mtime; that file is written last.

**⚠️ After removing a plugin package, delete `.dart_tool/flutter_build/`
before building.** The web build reuses a cached `web_plugin_registrant.dart`
(one dated 2026-09-05 survived until 2026-09-15) that still imports the removed
plugins, and dart2js fails with `Couldn't resolve the package '<plugin>_web'`.
`flutter pub get` does not clear it. The directory is a regenerated cache.
Ignore the `Unexpected wasm dry run failure` block at the top of the error log:
it is an advisory check, not the failure.

**`flutter pub get` exits 1 here** with "Building with plugins requires symlink
support" (Windows Developer Mode is off). `pubspec.lock`, `package_config.json`
and `.flutter-plugins-dependencies` are still written; check them, not the exit
code.

**⚠️ Under memory pressure the release build dies _silently_.** With agents
running and ~0.2 GB free, dart2js died mid-compile and wrote no error, while
the flutter_tools parent lived on at 0 CPU for hours with the log frozen at
`Compiling lib\main.dart for the Web...`. With idle sessions closed and
~1.5 GB free the same build took 10 minutes. Close idle agent sessions before
building (7.8 GB machine), and watch for a stall (no dart CPU growth for several
minutes) instead of trusting a long timeout. Building the APK and the web
release at the same time exhausts memory.

**Deploy:** `firebase deploy --only hosting --project myagoraz`. Verify that the
live `main.dart.js` matches the local file's byte count and SHA-256. Right after
a deploy the CDN serves the previous release for a few seconds, so re-check
rather than trusting the first download. `firebase.json` sends
`Cache-Control: no-cache` for every path, so phones pick up a release at once.

**`flutter analyze lib/` takes 5–25 minutes** here (longer in a fresh worktree,
where the *first* run fails on pub-get noise and the second succeeds). Baseline:
**0 errors, 0 warnings, 62 infos**. It exits 1 whenever any info exists, so read
the counts, not the exit code. Judge a change by *diff* against the baseline.

**⚠️ `flutter analyze` here emits some issues _twice_, at random.** One run
printed `123 issues found` for a tree that a later run scored at 69. Count
**unique** issue lines (`sort -u` on the `info -`/`warning -`/`error -` lines),
never the printed total.

**`dart format --output=none <files>` is the cheapest parse check** (seconds,
where analyze takes 20 minutes to reach the same conclusion; `tool/team_verify.sh`
runs it). `--output=none` writes nothing, so it is safe on a dirty tree. **Never
run bare `dart format`**: the repo is not format-clean. `dart` is **not on
`PATH`**; it is at `C:\src\flutter\bin\dart.bat`.

**`flutter test` cannot load any test in this checkout.** Flutter's generated
test listener does not escape the apostrophe in `Fanterlin's Projects`. Verify
pure-Dart logic by copying it to a temp dir and `dart run`-ing it standalone.
`flutter run -d chrome` is broken here too: build release and serve `build/web`.

**`hivecontrol workspace message-child <branch> <message>` truncates the
message at the first newline.** Send agent instructions as a **single line**.

**PowerShell re-tokenises native-exe arguments that contain double quotes.** A
long `-p '…"foo"…'` prompt arrives as a dozen arguments (`too many arguments …
got 12`; the count tracks the quoted phrases). For `git commit`/`merge`, write
the message to a file and pass `-F <file>`. `hivecontrol` has no such flag, so
strip them: `$p = ($p -replace '"', '')`. Single quotes pass through fine.

**⚠️ Backslash-u escapes in an agent's edit can land as the raw character.** A
Dart string meant to hold escaped bidi isolates (U+2066 / U+2069) reached the
file as the invisible characters, and an escaped NUL became a literal U+0000
byte. The analyzer flags the first (`text_direction_code_point_in_literal`) but
not the second, and a NUL byte can make git treat the file as binary. After any
agent batch, scan changed files for code points below U+0020 (other than tab,
CR, LF), U+200B–U+200F, U+202A–U+202E and U+2066–U+2069. `tool/team_verify.sh`
does this against HEAD. If you scan by hand, build the character set from
integers (`[char]0x2066`), not escapes in the command text, or the command is
refused. **Deliberate U+200E marks:** six around numbers in the Arabic ranking
copy (three lines, two marks each), plus one order reference each in
`lib/ui/store/web/dashboard_desktop_orders.dart` (~:277) and
`lib/ui/pages/User/web/account_desktop_orders.dart` (~:896).

**No `psql`, Supabase CLI or Docker.** SQL can be *parsed* with `libpg-query`
(via npm). **Since 2026-09-20 the Supabase MCP server is connected** (read and
write, project `asafsxkxrogbzjkmajxq`), so SQL can also be run and migrations
applied from a session that has those tools: read-only checks freely, and a
migration only with the CTO's go-ahead for that file. The tools load at session
start, so a newly added server needs a restart. The permission classifier
refuses a migration that rewrites the live checkout money functions; that one
needs explicit CTO approval or the dashboard SQL editor.

**⚠️ Never edit `lib/l10n/app_localizations.dart` or
`lib/Widgets/design_tokens.dart` with PowerShell `Get-Content` / `WriteAllLines`.**
Without an explicit encoding, `Get-Content` decodes UTF-8 as the system ANSI
codepage and the write re-encodes it, silently destroying every Arabic string
(this happened: 13,561 Arabic characters became mojibake). Use the Edit tool, or
`[System.IO.File]::ReadAllText/WriteAllText` with `UTF8Encoding($false)`, or a
Node script. For merges, `git merge-file` operates on bytes and is safe.

**`core.autocrlf` is true.** `.gitattributes` keeps `*.sh` and `*.mjs` LF, because
Git Bash cannot run a CRLF script.

**Timing Supabase from PowerShell:** ignore multi-second outliers
(`Invoke-WebRequest` opens a fresh connection per call) and read
`x-envoy-upstream-service-time`. From Egypt a round trip is ~250–400 ms.

**Measuring the live site:** headless Chrome over CDP (Node 22 has `WebSocket`)
with `Emulation.setCPUThrottlingRate` 4 reports requests per tab tap, long tasks
and frame gaps. It cannot show GPU memory pressure (SwiftShader), so a clean
result does not rule out jank on a budget phone.

---

## Localisation

`app_localizations.dart` is **hand-written**: no `.arb` files, no codegen. A new
string needs **three** edits:

1. an entry in the `'en'` map,
2. an entry in the `'ar'` map,
3. a getter.

Miss the Arabic entry and `_translate` returns `''`: a silent blank, never an
error. `tool/team_verify.sh` catches a new one-language key and a getter with no
member. **A correct key appears _four_ times in the file, not three** (en map,
ar map, and twice on the getter line), so a grep expecting three flags every
correct key. The cheap check is the Arabic character count before and after: it
must change by exactly what was added or removed.

Parity was bad before the teams and is still not clean: **11 keys sit in `'en'`
with no `'ar'`, and 56 in `'ar'` with no `'en'`** (2026-09-14). Each renders
blank to readers of the other language.

Arabic type goes through `AgoraTokens.arabic()` / `WidgetRef.localizedStyle`,
which keep the Latin size (the old −2px was dropped 2026-11-30) and clear
`letterSpacing` (positive tracking breaks cursive joins). The minimum tap
target `AgoraTokens.minTarget` is 44 (was 38). Prices and rank numerals stay Western digits via `AgoraTokens.numerals`.

### Resolving a conflict in `app_localizations.dart`

Two branches almost always conflict here, and this is the file the project has
already destroyed once.

1. **Check both sides for collisions first**: intersect the key and getter names
   each side added. In practice the conflict is two adjacent additions at one
   insertion point, so the resolution is "keep both blocks, in order".
2. **Delete only the conflict-marker lines**, by line number (`sed -i '<n>d'`) or
   a targeted Edit. **Never** read the whole file into a variable and write it
   back: that is where the ANSI re-encoding happens.
3. **Prove it with arithmetic.** The merged Arabic character count must equal
   *base + ours added + theirs added*, exactly.
4. Re-check no key is duplicated within either map and that parity did not get
   worse.

### Arabic rules

- **Search must fold Arabic.** One word is written several ways (hamza/madda on
  alef, ta marbuta as ha, alef maqsura as ya, optional short vowels). In Dart,
  match through `lib/helpers/search_text.dart` (`searchMatches`,
  `foldForSearch`). Server-side, `lib/helpers/search_pattern.dart` sends a
  folded character-class `imatch` inside `or=(...)` (live since the
  2026-09-14 deploy). **Always double-quote values in `or=`**: unquoted, a comma or
  parenthesis returned PGRST100, which the repositories turned into "no
  results". Don't fetch-and-filter products in Dart: that page is capped at 200
  rows, newest first.
- **Category names:** render through `localizedCategoryTitle`, but only as
  text. The value compared, stored in a provider or sent to Supabase stays as
  the database spells it. `'Hoteles & Travel'` becomes `'Hotels & Travel'` with
  `20260918_hotels_travel_and_descriptions.sql`; the app accepts both spellings.
- **Arrows:** `chevron_left/right`, `arrow_back/forward` and their `_rounded`
  variants declare `matchTextDirection`. Never swap them by hand for RTL.
- **Plurals:** `_countPhrase` (One/Two/Few/Many/Other keys, CLDR last-two-digits
  rule, Arabic only; a missing Arabic form falls back to Other).
  `AppLocalizations.deviceLanguage` is the app locale, despite its name.
- **Digits:** `NumberFormat` for `ar` gives Western digits, but intl's `ar` *date*
  symbols give Arabic-Indic. Order dates go through `latinDigits`
  (`search_text.dart`). Some `MaterialLocalizations` dates (POS, analytics) still
  print Arabic-Indic.
- ⚠️ **`DateFormat` with an explicit locale is SAFE here.** Several files
  claimed it would throw because `initializeDateFormatting` is never called. It
  would not: `GlobalMaterialLocalizations.delegate` (installed in `main.dart`)
  initialises date formatting for every locale it loads. `MaterialLocalizations`
  is still preferred, because it cannot drift from the rendered locale.

---

## The ranking — what is actually true

The formula is in `lib/ui/reviews/realtime_ranking_service.dart`:

```
rankingScore = (averageRating × confidence) + helpfulnessBoost + freshnessBoost
               + sentimentModifier          → clamped 0–5
confidence       = min(1, log₁₀(reviewCount + 1))   // saturates at ~9 reviews
helpfulnessBoost = min(0.3, helpfulCount ÷ reviewCount)
freshnessBoost   = min(0.2, reviewsLast30Days ÷ reviewCount)
sentimentModifier= ±0.05
```

The formula lives in SQL as `public.ranking_score`
(`20260916_live_ranking_trigger.sql`), used by both server writers, and in Dart
as `RealtimeRankingService.calculateExplainability` (breakdown screens only).
Keep them identical.

**⚠️ The wording term is wired but weighted 0.** `sentimentModifier` = ±w when a
store's mean stored `reviews.metadata.sentiment.score` is beyond ±0.1;
w = `public.ranking_sentiment_weight()` = `RealtimeRankingService.sentimentWeight`
= 0.0, because the lexicon under-reads Arabic (ranking report 2026-09-16). No
copy may say wording counts while w is 0. The Arabic lexicon was rebuilt on
2026-09-17 (`sentiment_service.dart`, 90% Arabic / 93% English on test reviews).
**A lexicon change leaves stored scores stale:** re-score with
`tool/rescore_review_sentiment.dart`, which reads with the anon key and writes
SQL for the CTO to apply.

- **Scores are written server-side.** Since migration 12 (applied 2026-09-15), statement-level
  triggers on `reviews` rescore the touched store and re-rank its categories in
  the review's transaction (helpful votes arrive via `likes_count`). The `pg_cron`
  job `refresh_top_ranks`, `*/15 * * * *`, `SELECT public.refresh_top_ranks();`,
  is the backstop. `updated_at` is stamped
  every run and `rank_updated_at` only when a rank changes, so watch `updated_at`
  to tell whether the job is alive. The dev-only client writer is retired.
- **Monthly snapshots** need their own job: `capture_monthly_ranking_snapshot`,
  daily at `10 0 * * *`. Confirm it exists in `cron.job` before relying on the
  history.
- `helpfulnessBoost` is wired (`20260910_wire_review_helpful.sql`). That a vote
  actually counts has not been tested signed-in.
- The board reads `top_ranks` rows directly and does no per-store work (since
  `23f08a5f`); order is score desc, then store id.
- **Do not trust `ENHANCED_RANKING_SYSTEM.md`**: it documents a file that does
  not exist. Nor the ~160 other root `*.md` reports.

`MARKETING_BRIEF.md` documents what may and may not be claimed publicly. Keep it
in sync when the ranking changes.

---

## Pending — user action required

The live list, in order, is `docs/engineering/STATUS.md` §1. In short: all
twelve migrations through `20260916_*` are applied (2026-09-15); add the
Supabase Auth redirect URLs; enable Crashlytics for the Android app; run the
read-only checks and the signed-in and device tests.

**Every app change must work on an unmigrated database.** Detect a missing
column, parameter or function (PGRST202 / PGRST203 / 42883) and retry without it
or fall back. **When an RPC gains parameters, drop the old signature first:**
PostgREST resolves by argument name, so an overload fails every call with
PGRST203. All migrations through `20260916_*` are applied (CTO, 2026-09-15).

**Keys:**
- **Enable the Geocoding API on the web Maps key** (Google Cloud console → APIs
  & Services, and allow it in the key's restrictions). Until then the geocoder
  answers `REQUEST_DENIED`, so a *typed* address can't be located on web, and
  checkout prices delivery there only through "Use my location".
  `package:geocoding` has no web implementation, which is why the web half is
  the Maps JS geocoder (`lib/services/geocoding/address_geocoder.dart`). No code
  change is needed once the API is on.
- **Android `MAPS_API_KEY`** is unset, so map tiles will not draw on Android.

**Building the APK on this machine:**
- **SDK:** Android Studio's SDK is at `%LOCALAPPDATA%\Android\Sdk` (platform 37,
  build-tools 36). Its command-line tools aren't installed, so
  `flutter doctor --android-licenses` fails, but the build does not need them.
- **⚠️ Java:** don't build with Android Studio's bundled Java 25; Gradle 8.11.1
  cannot run on it. Flutter points at Microsoft OpenJDK 21:
  `flutter config --jdk-dir "C:\Program Files\Microsoft\jdk-21.0.12.101-hotspot"`.
  Moving to Gradle 9 would also mean moving AGP 8.9.1 and Kotlin 2.1.10.
- Build with `flutter build apk --release`, detached like the web build. With no
  `android/key.properties`, release builds are signed with the debug key
  (`02ca69fe`): sideloadable, not uploadable to Play. `packaging.jniLibs` drops
  `armeabi-v7a`, so it won't run on 32-bit-only phones.

---

## App architecture traps

**The shell is chosen by width, never platform.** `kIsWeb` is true in a phone
browser. The shell uses `AgoraTokens.isWeb(context)`, the 900px breakpoint every
screen uses: `NaviBar` below it (`navigation_bar.dart`, four tabs) and `MyTab`
above it (`tab.dart`, five tabs). The web app opens on Ranked.

**Both shells are an `IndexedStack` with a visited set, never a `PageView`.** A
`PageView` tab tap built every tab in between (video feed, map). Leaving a tab
also disposed its `autoDispose` providers, which re-fetched the board on every
return. **Kept tabs are paused while hidden:** each is wrapped in
`TickerMode(enabled: selected)`, and `near_me_page.dart` releases the Google Map
when its tab is paused, because a hidden map kept fetching tiles.

**Remote photos must be decoded at their box.** Store photos are stored at camera
size (4608 × 3456, ~64 MB decoded) and drawn as 40–60 px tiles. Use
`coverDecodeWidth` and `remoteImageWebRender` from
`lib/helpers/remote_image_decode.dart` for every remote photo:
- **`memCacheWidth` alone does nothing on the web**: `cached_network_image`
  defaults to `ImageRenderMethodForWeb.HtmlImage`, which ignores it. Pair it with
  `HttpGet`.
- Flutter's own `NetworkImage` honours `ResizeImage` on the web as-is.
- Supabase image resizing is not enabled (`FeatureNotEnabled`).
- New uploads are scaled to 1600 px by `MediaUploader` (`image_resize*.dart`,
  since `9b902506`); photos stored before that are still camera size.

**⚠️ `web/index.html` must stay `<html dir="ltr">`, in Arabic too.** Flutter
draws RTL itself. The document direction reaches only platform views (Google Map,
web video), which Flutter positions with `position: absolute` plus a translate.
Under `dir="rtl"` the browser pins them to the right first, so the offset lands
twice: the map covered the Arabic Near me rail. Diagnose with
`getComputedStyle(flt-platform-view-slot).left` over CDP.

**A screen built as a pushed page does not become a tab for free.** A back arrow
whose fallback is `canPop() ? pop() : go('/')` does nothing at a shell, and
`canPop()` cannot tell a tab from a cold shared link. The caller decides:
`ProfileView.showBackButton`. The owner's "You / Business" tab is their
storefront (`OwnerStorefrontPage`), and pushing `/Account` from it uses
`AccountRoutePage`, which adds the back affordance.

**Invalidating a derived `Provider` refreshes nothing.** It re-runs the mapping
against the source stream's cached value. Invalidate the *stream* provider
(e.g. `appStoreStreamProvider`, not `dashboardStoreProvider`).

**Money and stock:**
- **The stock rule lives in two places.** The client uses `stock_count` and
  `quantity` the way the server functions do
  (`GREATEST(COALESCE(stock_count,0), COALESCE(quantity,0))`).
  `products.stock_count` is a non-null `DEFAULT 0`, so `stock_count ?? quantity`
  once refused every order. Change a stock or price rule on both sides
  (commerce + backend). Both product forms write `quantity` and `stock_count`
  from one field.
- `orders.total_price` is **goods only**. The delivery fee is
  `orders.delivery_fee` (5 EGP per straight-line km). Checkout sends the
  shopper's coordinates; once `20260916_checkout_server_fee_and_address.sql` is
  applied the server prices it, and before that the client's figure is used
  (parameter sets walked newest first on PGRST202/PGRST203/42883).
- There is one location store: `deliveryFeeNotifierProvider` is an alias of
  `deliveryFeeProvider`.
- A café order's second round merges with the lines already on the order and
  keeps each line's recorded subtotal (`createOrder(existingOrderId:)`). Every
  caller writes money through that one method.
- **Café orders go through `pos_submit_order`** (`20260915_pos_submit_order.sql`,
  since 2026-09-15). The client falls back to the old direct writes only on
  PGRST202/PGRST203/42883, while the function is not deployed, and never for
  an envelope with `success: false`. **A guest's order needs the table's QR
  token**, carried from the scanned link's `qr=` through menu, cart and order
  URLs, never read from the `tables` row. The store owner at the till is
  exempt. Guests read `public_tables`; `tables` is owner-only once the
  migration is applied.

**76 proven-dead files were deleted on 2026-09-17** (the admin dashboard, the
retired `/Profile` chain, old notification widgets and models), with the eight
packages only they used. Dead code that remains is marked in its headers
(e.g. ranking's old review files). Don't wire it.
When checking referrers, resolve imports by path, not basename: dead and live
files have shared names (role selection did).

**Web layouts are branches, not new screens.** Desktop compositions sit above
`AgoraTokens.webBreakpoint` (900) in the *same* files, and the mobile composition
below stays clamped to `AgoraTokens.mobileFrame.width` (424).

**Nothing in the redesign has been visually verified.** Screens were checked by
static analysis and width arithmetic only. RenderFlex overflow is the likeliest
defect, and `flutter analyze` cannot see it.

---

### Founder decisions, 2026-09-12

Recorded in the vault decision log as M-15 and M-16. Code follows them:

1. **900px breakpoint through alpha.** After alpha, phones are always mobile
   regardless of width.
2. **Order status may be shown; live tracking may not** (no tracking copy) until
   a connected courier app exists (M-16, `deliveries.driver_id` is the hook).
   Until then the **store**'s last step on a delivery is "Hand to courier",
   which writes `delivered` (CTO, 2026-12-01: "mark delivered at handoff"),
   and "Mark collected" on a pickup, via `marketplace_set_order_status`. The
   courier app handles everything after the hand-off.
3. **The score breakdown stays.** Following stays, and goes Live only after its
   signed-in test.
4. **"Monthly movers" is hidden until Phase 3** behind
   `AppConfig.showMonthlyRankMovement` (false). In-session movement still shows.
5. **Phone first-run screens carry the EN/ع switch** (the onboarding scaffold's
   head row and role selection's `_RailAndLanguageRow`).
6. **1b is dropped.** Its nine-reviews explainer lives on the phone board as
   `_WhyRankExplainer`.
7. Search shows no rank (results default to cheapest first). Near me's board
   is not city-scoped. ("No Open now" was lifted by feature 11: structured
   `stores.opening_hours`, Cairo time; free-text hours remain the fallback.)

---

## House rule that produced the good findings

*Render nothing you cannot source from real data.* Where a design showed a field
the schema lacked, substitute something true and report the gap: a monogram
instead of a fake logo, `working_hours` verbatim instead of a parsed "open
until", no fabricated map centre. Following that rule is what surfaced most of
the real bugs in this codebase.
