#!/usr/bin/env bash
# Checks docs/engineering/OWNERS against the tree.
#
#   bash tool/check_team_ownership.sh            # summary + problems
#   bash tool/check_team_ownership.sh <team>     # also list that team's files
#
# Every Dart file under lib/ and test/, and every SQL file under supabase/, must
# resolve to exactly one team. A pattern ending in "/" owns that directory;
# any other pattern is one exact path. The longest matching pattern wins, so
# a file can be carved out of a directory another team owns. Fails when a file
# is unowned, a pattern matches nothing, or a pattern is listed twice.
set -euo pipefail
cd "$(dirname "$0")/.."

git ls-files -co --exclude-standard -- lib test supabase \
  | grep -E '^(lib/.*\.dart|test/.*\.dart|supabase/.*\.sql)$' \
  | awk -v show="${1:-}" '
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
  ' docs/engineering/OWNERS -
