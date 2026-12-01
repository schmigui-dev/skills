#!/usr/bin/env bash
# Creates <project root>/.mission-control/ (with its .gitignore) if missing and
# prints its absolute path on stdout. Idempotent. In a git repo it also adds
# `.mission-control/` to the repo's .gitignore if no line there covers it.
# Notes go to stderr, so stdout stays just the path.
#
#   mc-init.sh [--find] [--autonomy LEVEL] [dir]
#     dir: else the main worktree of the current git repo (also from inside a
#          linked worktree), else the current directory
#     --find: only print the path; create nothing (for skills that just read missions)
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

find=0
autonomy=
while [ $# -gt 0 ]; do
  case "$1" in
    --find) find=1; shift ;;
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
if [ "$find" = 1 ]; then echo "$mc"; exit 0; fi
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
