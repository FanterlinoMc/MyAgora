#!/usr/bin/env bash
# The fast gate for a change: seconds to a minute, where flutter analyze takes
# 5-25 minutes. Read-only, so a team may run it on its own work.
#
#   bash tool/team_verify.sh [--team <team>] [files...]
#   bash tool/team_verify.sh --team <team> --list   # just print the files
#
# With no files, it checks every changed or untracked .dart/.sql file under
# lib/, test/ and supabase/; with --team, only those the team owns.
#
# Checks, in order:
#   lane       with --team: every file given is owned by that team (OWNERS)
#   parse      dart format --output=none on the Dart files (writes nothing)
#   strings    missing AppLocalizations getters; l10n parity and Arabic count
#   invisible  new invisible or bidi control characters
#   owners     the OWNERS checker still passes
#
# It does NOT replace flutter analyze: types, imports and unused code are only
# caught there. Run analyze once per batch, before the first commit.
set -uo pipefail
cd "$(dirname "$0")/.."

DART='C:/src/flutter/bin/dart.bat'
team=""
list=0
while [[ $# -gt 0 && "$1" == --* ]]; do
  case "$1" in
    --team) team="${2:-}"; shift 2 ;;
    --list) list=1; shift ;;
    --help|-h) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

owned_by() {
  bash tool/check_team_ownership.sh "$1" 2>/dev/null | sed -n 's/^  \([a-z]\)/\1/p'
}

files=("$@")
if [[ ${#files[@]} -eq 0 ]]; then
  mapfile -t files < <(
    git status --porcelain --untracked-files=all -- lib test supabase \
      | sed -E 's/^.{3}//; s/^.* -> //; s/^"(.*)"$/\1/' \
      | grep -E '\.(dart|sql)$' | sort -u
  )
  if [[ -n "$team" && ${#files[@]} -gt 0 ]]; then
    mapfile -t mine < <(owned_by "$team")
    mapfile -t files < <(comm -12 <(printf '%s\n' "${files[@]}" | sort) <(printf '%s\n' "${mine[@]}" | sort))
  fi
fi
files=("${files[@]//\\//}")

if [[ $list -eq 1 ]]; then
  [[ ${#files[@]} -gt 0 ]] && printf '%s\n' "${files[@]}"
  exit 0
fi

if [[ ${#files[@]} -eq 0 ]]; then
  echo "No changed files to check${team:+ for $team}."
  exit 0
fi

failed=0
echo "== ${#files[@]} file(s)${team:+ for $team}"

if [[ -n "$team" ]]; then
  echo "== lane"
  mapfile -t mine < <(owned_by "$team")
  outside=0
  for f in "${files[@]}"; do
    [[ "$f" =~ ^(lib|test)/.*\.dart$ || "$f" =~ ^supabase/.*\.sql$ ]] || continue
    if ! printf '%s\n' "${mine[@]}" | grep -qxF -- "$f"; then
      echo "  FAIL  $f is not $team's (fine only if the brief handed it over)"
      outside=1
    fi
  done
  [[ $outside -eq 0 ]] && echo "  ok    every file is $team's" || failed=1
fi

dart_files=()
for f in "${files[@]}"; do
  [[ "$f" == *.dart && -f "$f" ]] && dart_files+=("$f")
done
echo "== parse"
if [[ ${#dart_files[@]} -gt 0 ]]; then
  out=$("$DART" format --output=none "${dart_files[@]}" 2>&1)
  # Only a real parse failure: a file path containing "error" in dart format's
  # "Changed ..." lines must not fail the gate.
  if grep -qiE 'could not format' <<<"$out"; then
    grep -iE -A4 'could not format' <<<"$out" | sed 's/^/  /'
    echo "  FAIL  parse errors above"
    failed=1
  else
    echo "  ok    ${#dart_files[@]} Dart file(s) parse"
  fi
else
  echo "  ok    no Dart files"
fi

echo "== strings and invisible characters"
if command -v node >/dev/null 2>&1; then
  node tool/team_verify.mjs "${files[@]}" || failed=1
else
  echo "  SKIP  node not on PATH: strings and invisible characters NOT checked"
  failed=1
fi

echo "== owners"
if out=$(bash tool/check_team_ownership.sh 2>&1); then
  echo "  ok    $(tail -1 <<<"$out" | sed 's/^ *//')"
else
  grep -E '^(UNOWNED|MATCHES NOTHING|DUPLICATE)' <<<"$out" | sed 's/^/  FAIL  /'
  failed=1
fi

if [[ $failed -eq 0 ]]; then
  echo "PASS"
else
  echo "FAIL"
fi
exit $failed
