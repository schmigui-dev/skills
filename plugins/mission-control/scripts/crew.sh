#!/usr/bin/env bash
# The `## Crew` table in a mission's state.md: one row per crew member.
#
#   crew.sh set <state.md> <crew-id> [mode=M] [where=W] [branch=B] [pr=P] [status=S]
#       Add or update the crew member's row (only the fields given change).
#       Creates the `## Crew` section, at the end of the file, if missing.
#       New rows default to mode=subagent, status=planned, the rest `-`.
#   crew.sh list <state.md>
#       Print each row as tab-separated: crew mode where branch pr status
#   crew.sh missions <project root>
#       For every mission `mc-init.sh --missions <project root>` lists (records
#       dir first, older .mission-control/missions/ ones too): one line
#         mission <id> <status> <verdict> <open calls> <pr> <title>
#       then its crew rows, each as
#         crew <crew> <mode> <where> <branch> <pr> <status>
#       All tab-separated. Prints `no missions` if there are none.
#
# mode:   subagent | worktree | desktop-session
# status: planned | running | blocked | done | merged | failed
# pr:     - | #N  (N alone is accepted and written as #N)
set -euo pipefail

die() { echo "crew.sh: $*" >&2; exit 1; }

HEADER='| crew | mode | where | branch | pr | status |'
SEP='|---|---|---|---|---|---|'

# Rows of the Crew table as TSV (6 fields).
rows() {
  awk '
    /^## / { inc = ($0 == "## Crew"); next }
    inc && /^\|/ {
      line = $0
      sub(/^\|[ ]*/, "", line); sub(/[ ]*\|[ ]*$/, "", line)
      n = split(line, c, /[ ]*\|[ ]*/)
      if (c[1] == "crew" || c[1] ~ /^-+$/) next
      out = c[1]; for (i = 2; i <= 6; i++) out = out "\t" (i <= n ? c[i] : "-")
      print out
    }' "$1"
}

cmd_set() {
  [ $# -ge 2 ] || die "usage: set <state.md> <crew-id> [key=value ...]"
  local file=$1 id=$2; shift 2
  [ -f "$file" ] || die "no such file: $file"
  case "$id" in ''|*'|'*|*[[:space:]]*) die "bad crew id: '$id'" ;; esac
  local mode='' where='' branch='' pr='' status='' kv k v
  for kv in "$@"; do
    case "$kv" in *=*) ;; *) die "expected key=value, got '$kv'" ;; esac
    k=${kv%%=*}; v=${kv#*=}
    case "$v" in ''|*'|'*|*$'\n'*|*$'\t'*) die "bad value for $k: '$v'" ;; esac
    case "$k" in
      mode) case "$v" in subagent|worktree|desktop-session) mode=$v ;;
              *) die "mode must be subagent, worktree or desktop-session" ;; esac ;;
      status) case "$v" in planned|running|blocked|done|merged|failed) status=$v ;;
              *) die "status must be planned, running, blocked, done, merged or failed" ;; esac ;;
      pr) case "$v" in -) pr=- ;; \#*[!0-9]*|\#) die "pr must be - or #N" ;; \#*) pr=$v ;;
              *[!0-9]*) die "pr must be - or #N" ;; *) pr="#$v" ;; esac ;;
      where) where=$v ;;
      branch) branch=$v ;;
      *) die "unknown key: $k" ;;
    esac
  done

  local tmp="$file.crew.$$"
  awk -v id="$id" -v mode="$mode" -v where="$where" -v branch="$branch" -v pr="$pr" \
      -v status="$status" -v header="$HEADER" -v sep="$SEP" '
    function row(c) { return "| " c[1] " | " c[2] " | " c[3] " | " c[4] " | " c[5] " | " c[6] " |" }
    function apply(c) {
      if (mode != "") c[2] = mode; if (where != "") c[3] = where; if (branch != "") c[4] = branch
      if (pr != "") c[5] = pr; if (status != "") c[6] = status
    }
    function newrow(   c) {
      c[1] = id; c[2] = "subagent"; c[3] = "-"; c[4] = "-"; c[5] = "-"; c[6] = "planned"
      apply(c); return row(c)
    }
    function flush() { if (inc && !done) { print newrow(); done = 1 } }
    /^## / {
      if (inc) { flush(); if (!blank) print "" }
      inc = ($0 == "## Crew"); if (inc) { seen = 1; print; print ""; print header; print sep; blank = 0; next }
      print; next
    }
    inc {
      if ($0 ~ /^\|/) {
        line = $0
        sub(/^\|[ ]*/, "", line); sub(/[ ]*\|[ ]*$/, "", line)
        n = split(line, c, /[ ]*\|[ ]*/)
        if (c[1] == "crew" || c[1] ~ /^-+$/) next
        for (i = n + 1; i <= 6; i++) c[i] = "-"
        if (c[1] == id) { apply(c); done = 1 }
        print row(c); next
      }
      if ($0 ~ /^[ ]*$/) next
      flush(); print; next
    }
    { print; blank = ($0 ~ /^[ ]*$/) }
    END {
      if (inc) flush()
      else if (!seen) { if (NR > 0 && !blank) print ""; print "## Crew"; print ""; print header; print sep; print newrow() }
    }' "$file" > "$tmp" && mv "$tmp" "$file" || { rm -f "$tmp"; die "failed to write $file"; }
}

cmd_list() {
  [ $# -eq 1 ] || die "usage: list <state.md>"
  [ -f "$1" ] || die "no such file: $1"
  rows "$1"
}

cmd_missions() {
  [ $# -eq 1 ] || die "usage: missions <project root>"
  local root=$1 dir f any=0 id status verdict open pr title dirs
  [ -d "$root" ] || die "no such directory: $root"
  # The .mission-control dir itself (what older skills passed) means its parent.
  [ "$(basename "$root")" = .mission-control ] && root=$(dirname "$root")
  dirs=$(bash "$(dirname "$0")/mc-init.sh" --missions "$root") || die "mc-init.sh --missions failed"
  while IFS= read -r dir; do
    [ -n "$dir" ] || continue
    f="$dir/state.md"
    any=1
    field() { sed -n "s/^$1:[ ]*//p" "$f" | head -1; }
    id=$(field id); status=$(field status); verdict=$(field verdict); pr=$(field pr)
    [ -n "$id" ] || id=$(basename "$(dirname "$f")")
    title=$(sed -n 's/^# Mission:[ ]*//p' "$f" | head -1)
    open=$(awk '/^## /{inc=($0=="## Needs your call");next} inc && /^- \[ \]/{n++} END{print n+0}' "$f")
    printf 'mission\t%s\t%s\t%s\t%s\t%s\t%s\n' "$id" "${status:--}" "${verdict:--}" "$open" "${pr:-none}" "${title:--}"
    rows "$f" | sed 's/^/crew\t/'
  done <<EOF
$dirs
EOF
  [ "$any" = 1 ] || echo "no missions"
}

case "${1:-}" in
  set) shift; cmd_set "$@" ;;
  list) shift; cmd_list "$@" ;;
  missions) shift; cmd_missions "$@" ;;
  *) die "usage: crew.sh set|list|missions ..." ;;
esac
