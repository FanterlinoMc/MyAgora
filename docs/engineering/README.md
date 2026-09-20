# Engineering — teams

The codebase is ~450 Dart files and 29 migrations. No one should read all of it
to change one screen. Engineering is split into **eleven teams**, each owning one
part of the tree, each keeping its own map of that part, and each reporting what
it built, fixed and plans.

> A team here is a lane of the codebase staffed by Claude Code agent sessions.
> It is tooling, not headcount. This matches the vault's
> `01-Departments/Engineering/Internal Structure.md`, whose eight lanes these
> teams refine.

## Roles

| Role | Who | Decides | Does not |
|---|---|---|---|
| **CTO** | The founder (the vault's "Engineering owner") | Priorities; new features; applying migrations; enabling cloud APIs and keys; whether a release deploys | Get asked to read code to know what happened: `STATUS.md` is written for them |
| **Team lead** | The primary Claude Code session in this repo (the vault's "integration lead") | How big a request is and who does it; the brief for each team; who holds a shared file during a batch; the team map | Deploy or run SQL unless the CTO asks; build a new feature the CTO has not approved |
| **Team** | A subagent, `eng-<team>` in `.claude/agents/`, spawned by the lead with a brief | How to build inside its brief and its files | Edit another team's files; analyze, build, test, commit or deploy |

## The teams

| Team | Owns (summary) | Map | Report | Vault lane |
|---|---|---|---|---|
| `discovery` | Ranked board, Search, Near me | [teams/discovery.md](teams/discovery.md) | [reports/discovery.md](reports/discovery.md) | E1 |
| `ranking` | The formula (Dart and SQL), reviews, rank display, monthly snapshots | [teams/ranking.md](teams/ranking.md) | [reports/ranking.md](reports/ranking.md) | E5 |
| `feed` | Feed, posts, likes, follows, video playback | [teams/feed.md](teams/feed.md) | [reports/feed.md](reports/feed.md) | E1 |
| `storefront` | Store profile and product detail, as a shopper sees them | [teams/storefront.md](teams/storefront.md) | [reports/storefront.md](reports/storefront.md) | E1 |
| `merchant` | Business dashboard, the owner's storefront tab, product and store forms, catalogue groups | [teams/merchant.md](teams/merchant.md) | [reports/merchant.md](reports/merchant.md) | E1 |
| `commerce` | Cart, checkout, delivery fee and location, orders (shopper and store side) | [teams/commerce.md](teams/commerce.md) | [reports/commerce.md](reports/commerce.md) | E2 |
| `accounts` | Sign-in, onboarding, roles, You/account, settings, favourites | [teams/accounts.md](teams/accounts.md) | [reports/accounts.md](reports/accounts.md) | E1 |
| `messaging` | Chat and notifications | [teams/messaging.md](teams/messaging.md) | [reports/messaging.md](reports/messaging.md) | E1 |
| `pos` | The café suite: tables, QR menu, in-store orders, wall display, café analytics | [teams/pos.md](teams/pos.md) | [reports/pos.md](reports/pos.md) | E3 |
| `backend` | Migrations and access rules, the Supabase client, realtime, storage | [teams/backend.md](teams/backend.md) | [reports/backend.md](reports/backend.md) | E4 + E7 |
| `platform` | Generic widgets and helpers, deep links, config, legacy Firebase, admin, release and build | [teams/platform.md](teams/platform.md) | [reports/platform.md](reports/platform.md) | E1 (foundation) + E6 |

Quality and verification (vault lane E8) is the team lead's job, not a team's.

**The file-level truth is [`OWNERS`](OWNERS)**, not this table. To list a team's files:

```
bash tool/check_team_ownership.sh <team>
```

It also fails if any file is unowned or any entry matches nothing. Run it after
every batch that adds, moves or deletes files.

### Why the lines fall where they do

- **Vertical, not layered.** A repository belongs to the team whose screens use
  it (`order_repository.dart` is commerce's, not backend's), so a normal change
  stays inside one team. Backend owns the SQL, the client and the access rules,
  because the migration protocol is one discipline.
- **Shopper-facing vs owner-facing.** `storefront` is what a shopper sees of a
  store. `merchant` is what the owner uses to run it. The café's own tools are
  `pos`.
- **Carve-outs follow meaning, not folders.** `realtime_ranking_service.dart`
  sits in `lib/ui/reviews/` and is ranking's. `near_me_page.dart` sits outside
  `near_me/` and is discovery's. The store's order screens sit in `lib/ui/store/`
  and are commerce's.

## Shared files — held by the team lead

Every parallel batch collides in these, so the lead holds them and hands one to
a single team per batch, in its brief:

- `lib/l10n/app_localizations.dart`: hand-written, **anchored edits only**. A
  new string needs three edits (en map, ar map, getter). Never PowerShell
  `Get-Content`/`Set-Content`: that once destroyed 13,561 Arabic characters.
- `lib/Widgets/design_tokens.dart`: anchored edits only.
- `lib/helpers/router.dart`, `lib/Widgets/navigation_bar.dart`, `lib/Widgets/tab.dart`,
  `lib/main.dart`
- `lib/providers/repository_providers.dart`

When a team needs a string, a token or a route it has not been handed, it lists
the exact change under **Needs from the lead** in its report, in the shape given
under Reporting, so the lead can add it without reading the team's diff.

## Sizing a task: the cheapest way that works

Most of the time and tokens go on reading. Use the smallest unit that can do
the job:

| Size | Who | When |
|---|---|---|
| **Direct** | The lead, no agent | One team's area, up to ~3 files, and the map or one grep names the place. Read that map section and the files, edit, run the gate, commit. |
| **One team** | One `eng-<team>` | The change needs the area's context, or more files than that |
| **Batch** | Up to four teams at once | Independent work across teams. More than four at once risks this machine's memory |
| **Question** | `Explore`, or a team told "do not edit" | Finding or explaining something, with no change |

**Model.** The lead passes `model` when it spawns a team:

- `sonnet` for strings and copy, restyles, map refreshes, audits, read-only
  questions and mechanical renames.
- The default (the lead's own model) for the money path (commerce), sign-in and
  roles (accounts), SQL and access rules (backend), video lifecycles and
  concurrency (feed, pos), and any task whose last attempt failed.

**Brief.** At most ~15 lines, in this order: the goal; the map section and the
symbols to start from; what must not change; the strings, tokens or routes
handed over (if the lead has already added the strings, name the getters); and
"done when". Don't paste file contents into a brief: the team reads the files
itself.

**Strings first.** If the lead already knows the strings a task needs, it adds
them before spawning. That turns a round trip into zero.

## The gate: `tool/team_verify.sh`

A read-only check that takes about a minute, where `flutter analyze` takes 5–25.

```
bash tool/team_verify.sh --team <team> [files]   # no files: the team's changed files
bash tool/team_verify.sh --team <team> --list    # just list them, e.g. to stage
```

| Check | Catches |
|---|---|
| lane | A file this team does not own (fine only for a shared file its brief handed over) |
| parse | Unbalanced brackets and other syntax errors (`dart format --output=none`) |
| strings | A missing getter, wherever the file reaches `AppLocalizations` through `l10n.`, `AppLocalizations.of(context)!.`, or a variable or parameter bound or typed as `AppLocalizations` in that file. An object passed in any other way is not checked. Also, when `app_localizations.dart` changed: a new key in only one language, a duplicate key, a getter whose key is in neither map, and the Arabic character count before and after |
| invisible | New control or bidi characters (CLAUDE.md), compared with HEAD |
| owners | The OWNERS check |

It does **not** catch type errors, wrong arguments, bad imports or anything
visual. Those still need analyze, and the app itself.

- **A team** runs the gate on its files before returning, fixes every FAIL, and
  pastes the result lines under **Verified**. The one FAIL it leaves is a
  missing string it has requested under **Needs from the lead**: that list and
  the gate's list must match.
- **The lead**, when a batch returns:
  1. adds all requested strings in one pass
  2. runs `flutter analyze lib/` once, on the whole tree
  3. for each team: runs the gate (PASS), stages the gate's `--list` plus that
     team's map and report, and commits

  Commit messages say the analyze ran on the batch tree, not on each commit.

## How a piece of work moves

```
CTO request
  → lead sizes it (above): direct, one team, a batch, or a question
  → lead adds the strings it already knows, then writes a short brief per team
  → teams build in parallel, at most four at once
  → each team runs the gate, appends its report and returns the entry
  → lead adds the requested strings in one pass, then one flutter analyze
  → per team: gate PASS → stage --list + map + report → one commit
  → lead updates STATUS.md
  → CTO reads STATUS.md: approves deploys, migrations, proposed features
  → Wednesday Build & Ledger: lead runs `check_team_ownership.sh --stale`,
    queues map refreshes, and rolls STATUS.md into the vault
    (Engineering.md, changelog); the ledger moves only through ledger-move
```

## The café suite

Thirteen surfaces for café table service and the till, specified in
`docs/design/CAFE_SUITE_SPEC.pdf` (text copy beside it for grepping). The engineering
plan — phases, owners, the rulings already made, and the two questions still open — is
`docs/engineering/CAFE_BUILD_PLAN.md`. Read both before touching `lib/systems/`.

## Before a deploy: the release gate

The lead runs **`/release-gate`** (`.claude/skills/release-gate/SKILL.md`) between
"the teams are done" and "it is live": it scopes the diff by team, runs the gate and one
analyze, reviews the changed code for defects, checks the bilingual strings and RTL,
proves every change survives an unmigrated database, orders the migrations, builds, and
only then asks the CTO to deploy. It ends by writing the STATUS entry, including a test
for every line a team left unverified.

For a big release, or when several passes have stacked up unshipped, the heavier
`.claude/workflows/release-sweep.js` reviews the diff across seven dimensions in parallel
and re-checks each finding before reporting. It costs a lot of tokens, so the CTO asks for
it; the slash command is the everyday path.

## Reporting

Two levels, so the CTO reads one page and the detail is still there:

1. **Team report**: `reports/<team>.md`, append-only, newest entry at the bottom.
   One entry per task, in this exact shape. It is the vault changelog's shape,
   plus the sections the CTO asked for:

   ```markdown
   ## YYYY-MM-DD — <one-line title>
   - **Built:** new capability, with the files
   - **Fixed:** what was wrong, what caused it, how it is fixed
   - **Planned:** what this team intends to do next, and why. A new feature is
     marked **proposed — needs CTO approval**
   - **Needs from the lead:** tokens, routes, shared-file edits, OWNERS entries,
     and strings as a table, one row per getter, ready to paste:
     | getter | kind | en | ar | used at |
     `kind` is `get`; `(name, …)` for parameters, written `{name}` in the text;
     or `plural`, which needs `One` and `Other` in English and
     `One`/`Two`/`Few`/`Many`/`Other` in Arabic, with `{count}`
   - **Needs from other teams:** team → file → what, and why
   - **Needs from the CTO:** a migration to apply, a key to enable, a decision
   - **Files touched:** every path
   - **Verified:** the gate's result lines, plus anything else (arithmetic, a
     probe). **Not verified:** what could not be checked, such as visual
     rendering
   ```

   Sections with nothing in them are written as `none`, not omitted, so a
   missing section never reads as a forgotten one. The team's final message is
   this entry and nothing else.

2. **`STATUS.md`**: one page, owned by the lead, rewritten after every batch. For
   each team: last shipped, in progress, planned, blocked. At the top: what
   needs the CTO, and what is built but not deployed.

## Keeping maps true

A stale map costs more than no map: a team trusts a wrong line number, opens the
wrong code and scans for the right one.

- **Point at code by symbol, not line number:** `_placeOrder` in
  `checkout.dart`, not `checkout.dart:287-415`. A symbol survives edits; a line
  range does not. Line numbers already in a map are hints: grep the symbol.
- **Fix the body, not a dated note on top.** When a task changes how an area is
  built, edit the map's own section. Then move the stamp on line 3 to the commit
  the map now matches: `> Last verified against the code: <date> at commit <sha>.`
- **Check freshness with `bash tool/check_team_ownership.sh --stale`.** It
  prints, for each team, the commits and files that have moved since the stamp.
  At the Wednesday roll-up the lead gives the most-moved map a refresh task
  (`sonnet`). The refresh folds any dated notes into the body.

## Rules every team follows

1. **Start from your team map, not a scan.** Read `teams/<team>.md`, then open
   only the files the task needs. If the map was wrong or is now stale, fix the
   map in the same task, as described under Keeping maps true.
2. **Edit only your own files.** Another team's file is read-only: report the
   defect or the change you need. Never fix it "while you're there".
3. **Shared files only when your brief hands you one**, with anchored edits.
4. **Never run** `flutter analyze`, `flutter build`, `flutter test`,
   `flutter run`, `git commit/push/merge/reset/checkout`, `firebase deploy`, or
   SQL against any database. Never add or remove a package. The one check a team
   runs is the gate: `bash tool/team_verify.sh --team <team> <changed files>`.
5. **Keep behaviour on money and sign-in paths exactly as it is** unless the
   brief says to change it. Restyle presentation only.
6. **Render nothing you cannot source from real data.** Where the design shows a
   field the schema lacks, substitute something true and report the gap.
7. **The ledger binds app strings.** No live-tracking copy, no monthly movers
   while `AppConfig.showMonthlyRankMovement` is false, no "following" claims
   beyond what the ledger allows (CLAUDE.md, Founder decisions).
8. **Every app change works on an unmigrated database.** A schema change is
   backend's: write the need under **Needs from other teams → backend**.
9. **A new feature is proposed, not built**, until the CTO approves it. Bug
   fixes, and screens already in the spec, do not need approval.
10. **Arabic is not optional.** Every visible string ships in both maps. Arrows
    use `matchTextDirection`, and plurals go through `_countPhrase`.
11. **Delete your area's dead files as you go** (CTO, 2026-09-15). When a task
    touches an area, delete the dead files your map lists for it in the same
    batch. First prove each is dead: resolve imports by path, not basename,
    because dead and live files share names. Remove its `OWNERS` entry if one
    names it, and list every deleted path under **Files touched**. Never
    delete a file another team owns; report it instead.
12. **Never change git state in the shared tree** (2026-09-17). Teams work in
    one working copy at the same time as other teams and the lead. Do not run
    `git stash`, `checkout`, `restore`, `reset`, `add` or `commit`: a stash
    used to isolate one team's files un-staged the lead's 76 deletions. If the
    gate shows l10n or owners noise from another batch, say so in the report
    instead. Read-only git (`status`, `diff`, `log`, `show`) is fine.

## Docs a team may trust

- `CLAUDE.md` (repo root): the runbook. It outranks every other doc on
  technical detail.
- `docs/engineering/**`: this folder, except `HISTORY.md`, which is an archive
  of how things were found. Where it disagrees with `CLAUDE.md`, `CLAUDE.md` wins.
- `docs/design/AGENT_BRIEF.md`, `docs/design/SCREEN_SPECS.txt`
- `supabase/migrations/*.sql`: the schema as applied.

**Do not trust the ~160 `*.md` files in the repo root** (`ENHANCED_RANKING_SYSTEM.md`,
`APP_LIFECYCLE_*.md`, `*_FIX*.md`, …). They are historical reports from earlier
sessions. Several describe files that do not exist or behaviour since changed.

## Changing the team map

Only the lead changes it: edit `OWNERS`, run the checker until it passes, move
the affected sections between team maps, and say so in both teams' reports. A new
file goes into `OWNERS` in the same commit that adds it.
