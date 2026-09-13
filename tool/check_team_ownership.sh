#!/usr/bin/env bash
# Checks docs/engineering/OWNERS against the tree.
#
#   bash tool/check_team_ownership.sh            # summary + problems
#   bash tool/check_team_ownership.sh <team>     # also list that team's files
#   bash tool/check_team_ownership.sh --stale    # also: how old each team map is
#
# Every Dart file under lib/ and test/, and every SQL file under supabase/, must
# resolve to exactly one team. A pattern ending in "/" owns that directory;
# any other pattern is one exact path. The longest matching pattern wins, so
# a file can be carved out of a directory another team owns. Fails when a file
# is unowned, a pattern matches nothing, or a pattern is listed twice.
#
# --stale reads the "Last verified ... at commit <sha>" stamp in each
# docs/engineering/teams/<team>.md and counts the commits and files that have
# moved under that team since. A map with moved files may cite line numbers
# that no longer hold: trust its symbol names, re-check its line numbers.
set -euo pipefail
cd "$(dirname "$0")/.."

mode="${1:-}"
status=0
git ls-files -co --exclude-standard -- lib test supabase \
  | grep -E '^(lib/.*\.dart|test/.*\.dart|supabase/.*\.sql)$' \
  | awk -v show="$mode" '
    NR == FNR {
      sub(/\r$/, "")
      if ($0 ~ /^[[:space:]]*(#|$)/) next
      team = $NF
      pat = $0
      sub(/[[:space:]]+[^[:space:]]+[[:space:]]*$/, "", pat)
      sub(/^[[:space:]]+/, "", pat)
      if (pat in owner) { printf "DUPLICATE pattern: %s\n", pat; bad = 1 }
      owner[pat] = team; hits[pat] = 0; order[++n] = pat
      next
    }
    {
      best = ""
      for (p in owner) {
        if ((p == $0 || (substr(p, length(p)) == "/" && index($0, p) == 1)) && length(p) > length(best)) best = p
      }
      if (best == "") { printf "UNOWNED: %s\n", $0; bad = 1; next }
      hits[best]++; count[owner[best]]++; total++
      if (owner[best] == show) mine[++m] = $0
    }
    END {
      for (i = 1; i <= n; i++) if (hits[order[i]] == 0) { printf "MATCHES NOTHING: %s\n", order[i]; bad = 1 }
      for (t in count) printf "%5d  %s\n", count[t], t | "sort -k2"
      close("sort -k2")
      printf "%5d  total\n", total
      for (i = 1; i <= m; i++) print "  " mine[i]
      exit bad
    }
  ' docs/engineering/OWNERS - || status=$?

if [[ "$mode" == "--stale" ]]; then
  echo
  echo "Team maps: moved since the map's stamp (commits touching the team's files / files changed / uncommitted now)"
  echo "Not a failure. It is the refresh queue: refresh the most-moved map first, then move its stamp."
  for map in docs/engineering/teams/*.md; do
    team=$(basename "$map" .md)
    sha=$(grep -m1 -oE 'Last verified[^`]*at commit `?[0-9a-f]{7,40}' "$map" | grep -oE '[0-9a-f]{7,40}$' || true)
    mapfile -t files < <(bash "$0" "$team" 2>/dev/null | sed -n 's/^  \([a-z]\)/\1/p')
    if [[ -z "$sha" ]]; then
      printf "%-11s NO STAMP: add 'Last verified against the code: <date> at commit <sha>' to line 3\n" "$team"
      continue
    fi
    commits=$(git rev-list --count "$sha"..HEAD -- "${files[@]}")
    changed=$(git diff --name-only "$sha" HEAD -- "${files[@]}" | wc -l)
    dirty=$(git status --porcelain -- "${files[@]}" | wc -l)
    verdict="fresh"
    [[ $commits -gt 0 || $dirty -gt 0 ]] && verdict="re-check line numbers in the moved files"
    printf "%-11s %s  %3d commits  %3d files  %3d uncommitted  %s\n" "$team" "$sha" "$commits" "$changed" "$dirty" "$verdict"
  done
fi

exit $status
