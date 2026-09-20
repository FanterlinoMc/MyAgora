---
name: release-gate
description: The checks MyAgora runs between "the teams are done" and "it is live". Scopes the diff by team, runs the gate and one analyze, reviews the changed code for bugs, checks bilingual strings and RTL, proves every change survives an unmigrated database, orders the migrations, builds, and (only with the CTO's go-ahead) deploys and verifies. Use before any deploy, or to audit a pass that was built but not shipped.
---

# Release gate

Run this as the **team lead** session, from a clean-ish tree, with no team agents still
writing files. Work top to bottom: each step assumes the one before it passed. Stop and
report at the first failure instead of pushing through.

Read `CLAUDE.md` and `docs/engineering/README.md` first if this session has not already.

**Two standing rules this gate never breaks**
- **Commit, then ask.** Never push or deploy without the CTO's explicit go-ahead in this
  conversation. "Go ahead" for one release is not approval for the next.
- **Every app change must work on an unmigrated database.** A release must be safe to
  deploy before its migrations are applied, and safe to leave unapplied.

---

## 1. Scope the release

```bash
git status --short                      # must be clean apart from ignored junk
git log --oneline origin/building..HEAD # what ships
git diff --stat origin/building..HEAD
```

Group the changed files by team with `docs/engineering/OWNERS`, and read each team's
latest entry in `docs/engineering/reports/<team>.md`. Those entries name what was **not**
verified; those lines become the test list in step 9, not silent gaps.

Write down, in one line each: what a user sees change, and what is invisible until a
migration is applied.

## 2. Gate and ownership

```bash
bash tool/team_verify.sh <every changed Dart/SQL file>
bash tool/check_team_ownership.sh
```

The gate covers lane, parse, missing `AppLocalizations` getters, l10n parity, the Arabic
character count against HEAD, and new invisible characters. Every file must have exactly
one owner; a new file needs its `OWNERS` row in the same commit.

## 3. One analyze for the whole batch

```bash
flutter analyze lib/ > /tmp/an_release.log 2>&1
grep -E "^\s*(info|warning|error) - " /tmp/an_release.log | sed 's/^\s*//' | sort -u > /tmp/an_release.u
wc -l < /tmp/an_release.u                     # count UNIQUE lines, never the printed total
grep -E "^(warning|error)" /tmp/an_release.u  # must be empty
comm -13 <(sort -u /tmp/an_<previous>.u) /tmp/an_release.u   # new issues only
```

Judge by the diff against the last clean run, not the absolute number. Zero errors and
zero warnings is the bar; new infos need a reason.

## 4. Review the changed code for defects

Use `/code-review` on the diff. Then, for what it does not cover, invoke the skills that
match what changed:

| What changed | Use |
|---|---|
| Widgets, state, render paths | `ecc:flutter-review`, `flutter-fix-layout-issues` |
| Anything that swallows an error | `ecc:silent-failure-hunter` |
| RLS, policies, RPCs, storage rules | `security-review`, `ecc:database-reviewer` |
| A screen's layout, spacing, hierarchy | `better-layout`, `design:design-critique` |
| New or reworded user-facing copy | `design:ux-copy` |
| Focus order, labels, contrast, tap targets | `design:accessibility-review` |
| Animation or transitions | `review-animations`, `improve-animations` |

Two failure modes matter more than style here: **RenderFlex overflow**, which analyze
cannot see and nothing in this repo has visually verified, and **a failure shown as an
empty state**, which reads as "no results" to a shopper.

## 5. Bilingual strings and RTL

- Every new key exists in `'en'`, in `'ar'`, and as a getter: four occurrences in
  `app_localizations.dart`, not three.
- The Arabic character count moved by exactly what was added.
- Terms follow the glossary in `CLAUDE.md`: position المرتبة, score النتيجة, reviews
  المراجعات, ratings التقييم, board الترتيب, Feed المنشورات. The app calls itself
  **Agora**; MyAgoraz is the company and domain.
- Arabic copy goes through `AgoraTokens.arabic()` / `localizedStyle`; prices and rank
  numbers stay Western digits.
- No hand-flipped arrows, and no new bidi or invisible characters beyond the deliberate
  U+200E marks listed in `CLAUDE.md`.
- Claims: nothing may say review wording counts while its weight is 0, and nothing may
  promise live tracking or coverage `MARKETING_BRIEF.md` does not allow.

## 6. Prove the release survives an unmigrated database

For every new server call in the diff, name the fallback:
`PGRST202` / `PGRST203` / `42883` (function or parameters missing), `PGRST204` (column),
`PGRST205` (table), `42703` (computed column). A missing feature must hide itself or fall
back, never show an error or an empty list that reads as "nothing here".

Deploy order is the other half: a client that needs a migration ships **first**; a guard
that freezes what the old client writes is applied **after** its release is live.

## 7. Order the migrations

List every unapplied file with: what it unblocks, what degrades while it waits, and what
breaks if it is applied too early. Put them in an order and say which are safe now.

With the Supabase tools loaded, run each file's read-only checks yourself and report the
numbers. Apply a migration **only** with the CTO's go-ahead for that specific file, and
re-run its checks straight after. Without those tools, hand the CTO the list and the order.

## 8. Build

```powershell
$log = "$env:TEMP\build_release.log"
Start-Process flutter.bat -ArgumentList 'build','web','--release' `
  -WorkingDirectory (Get-Location).Path `
  -RedirectStandardOutput $log -RedirectStandardError "$log.err" -WindowStyle Hidden
```

10–22 minutes. Watch for `Built build` in the log, not a timeout. Build from committed
code, and check no agent edited a source file after the compile started; otherwise the
build and the commit disagree. Record the byte count and SHA-256 of
`build/web/main.dart.js`, and confirm any new static file (icons, share image) reached
`build/web/`.

## 9. Ask, then deploy

Report to the CTO: what ships, what is still unverified, which migrations to apply and
when, and the build's size and hash. **Then stop and ask.**

On "deploy":

```bash
git push origin building
firebase deploy --only hosting --project myagoraz
```

Verify the live `main.dart.js` matches the local byte count and SHA-256 on **both**
`myagoraz.web.app` and `myagoraz.com`. The CDN serves the old file for a few seconds, so
re-check rather than trusting the first download.

## 10. Record it

- `docs/engineering/STATUS.md`: header (live commit, size, hash), the migration list with
  what each one did and its check results, and §1.5 tests — every "not verified" line from
  step 1 becomes a numbered test the CTO can run.
- `CLAUDE.md`: the deploy state paragraph.
- Commit the records and push. Use `-F <file>` for the message; PowerShell mangles quoted
  arguments. Retry on `index.lock`, which background git holds now and then.

---

## Heavy sweep (optional)

Before a big release, or when several passes have stacked up unshipped, run the multi-agent
version: `.claude/workflows/release-sweep.js`. It fans the review dimensions out in
parallel and verifies each finding before reporting. It costs a lot of tokens, so it needs
the CTO to ask for it; the steps above are the everyday path.
