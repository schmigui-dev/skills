#!/usr/bin/env bash
# Creates <project root>/.mission-control/ (with its .gitignore) if missing and
# prints its absolute path on stdout. Idempotent. In a git repo it also adds
# `.mission-control/` to the repo's .gitignore if no line there covers it.
# Notes go to stderr, so stdout stays just the path.
#
#   mc-init.sh [--find|--records|--missions] [--autonomy LEVEL] [dir]
#     dir: else the main worktree of the current git repo (also from inside a
#          linked worktree), else the current directory
#     --find: only print the path; create nothing (for skills that just read missions)
#     --records: print the absolute records dir, <root>/<records-dir>, where each
#          mission's brief.md and state.md live (committed with its PR).
#          records-dir is `records-dir:` in .mission-control/config.md, default
#          docs/missions. Creates nothing.
#     --missions: print every mission folder (one holding a state.md), absolute,
#          one per line, sorted by id: <records>/<id>, plus older missions still
#          only in .mission-control/missions/<id> (an id in <records> wins).
#          Prints nothing if there are none. Creates nothing.
#     --autonomy LEVEL: write `autonomy: LEVEL` to .mission-control/config.md
#          (creating it, or replacing its autonomy line). LEVEL: recommend|commit|push|merge|deploy
set -euo pipefail

# The main worktree: the directory holding the repo's common .git dir. From a
# linked worktree (a mission or crew worktree), `--show-toplevel` would give the
# linked worktree, where .mission-control/ doesn't exist.
main_worktree() {
  local common
  common="$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" ||
    common="$(git rev-parse --git-common-dir 2>/dev/null)" || return 1
  # git older than 2.31 has no --path-format and may print a path relative to cwd.
  case "$common" in /*) ;; *) common="$(pwd)/$common" ;; esac
  [ -d "$common" ] || return 1
  common="$(cd "$common" && pwd -P)"
  # Only a normal `<worktree>/.git` layout; submodules, bare repos and custom
  # GIT_DIRs fall back to the toplevel.
  [ "$(basename "$common")" = .git ] || return 1
  dirname "$common"
}

mode=init
autonomy=
while [ $# -gt 0 ]; do
  case "$1" in
    --find) mode=find; shift ;;
    --records) mode=records; shift ;;
    --missions) mode=missions; shift ;;
    --autonomy)
      [ $# -ge 2 ] || { echo "mc-init.sh: --autonomy needs a level" >&2; exit 1; }
      case "$2" in recommend|commit|push|merge|deploy) autonomy=$2 ;;
        *) echo "mc-init.sh: autonomy must be recommend, commit, push, merge or deploy" >&2; exit 1 ;; esac
      shift 2 ;;
    *) break ;;
  esac
done

if [ $# -ge 1 ] && [ -n "$1" ]; then
  root="$1"
else
  root="$(main_worktree || git rev-parse --show-toplevel 2>/dev/null || pwd)"
fi
root="$(cd "$root" && pwd -P)"

mc="$root/.mission-control"

# records-dir from config.md (plain `key: value` lines), relative to the root.
records_dir() {
  local v=''
  [ -f "$mc/config.md" ] &&
    v="$(sed -n 's/^records-dir:[[:space:]]*//p' "$mc/config.md" | head -1 | tr -d '\r' | sed 's/[[:space:]]*$//')"
  v="${v%/}"; v="${v#./}"
  [ -n "$v" ] || v=docs/missions
  case "$v" in /*) echo "$v" ;; *) echo "$root/$v" ;; esac
}

case "$mode" in
  find) echo "$mc"; exit 0 ;;
  records) records_dir; exit 0 ;;
  missions)
    records="$(records_dir)"
    {
      for f in "$records"/*/state.md; do
        if [ -f "$f" ]; then printf '%s\t%s\n' "$(basename "$(dirname "$f")")" "$(dirname "$f")"; fi
      done
      for f in "$mc"/missions/*/state.md; do
        [ -f "$f" ] || continue
        id="$(basename "$(dirname "$f")")"
        if [ ! -f "$records/$id/state.md" ]; then printf '%s\t%s\n' "$id" "$(dirname "$f")"; fi
      done
    } | LC_ALL=C sort | cut -f2-
    exit 0 ;;
esac
mkdir -p "$mc"
[ -f "$mc/.gitignore" ] || printf '*\n!.gitignore\n!config.md\n' > "$mc/.gitignore"

# The repo's own .gitignore: add .mission-control/ once, only inside a git repo.
if git -C "$root" rev-parse --git-dir >/dev/null 2>&1; then
  gi="$root/.gitignore"
  if ! { [ -f "$gi" ] && grep -qxE '/?\.mission-control/?(\*\*?)?' "$gi"; }; then
    # Keep the file ending in a newline before appending.
    if [ -s "$gi" ] && [ -n "$(tail -c 1 "$gi")" ]; then printf '\n' >> "$gi"; fi
    printf '.mission-control/\n' >> "$gi"
    echo "mc-init: added .mission-control/ to $gi" >&2
  fi
fi

if [ -n "$autonomy" ]; then
  cfg="$mc/config.md"
  if [ -f "$cfg" ] && grep -q '^autonomy:' "$cfg"; then
    tmp="$(mktemp "$mc/.config.XXXXXX")"
    awk -v a="$autonomy" '/^autonomy:/{print "autonomy: " a; next} {print}' "$cfg" > "$tmp" && mv "$tmp" "$cfg"
  elif [ -f "$cfg" ]; then
    printf 'autonomy: %s\n' "$autonomy" >> "$cfg"
  else
    printf '# mission-control config (plain key: value lines)\n\nautonomy: %s\n' "$autonomy" > "$cfg"
  fi
  echo "mc-init: autonomy: $autonomy in $cfg" >&2
fi
echo "$mc"
