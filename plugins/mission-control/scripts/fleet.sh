#!/usr/bin/env bash
# The project's git worktrees, for the Captain's fleet report and cleanup.
#
#   fleet.sh worktrees <project root> [base]
#       One tab-separated line per worktree:
#         worktree <path> <branch> <dirty> <ahead> <upstream> <age-days> <main> <unpushed>
#       path      absolute worktree path
#       branch    short branch name, or `(detached)`
#       dirty     number of changed or untracked files (0 = clean)
#       ahead     commits on HEAD not in <base> (0 = nothing of its own)
#       upstream  `none` (no upstream set), `ok`, or `gone` (its remote branch was deleted)
#       age-days  days since its last commit
#       main      `main` for the main checkout, `-` for the others
#       unpushed  commits on HEAD that are on no remote-tracking branch (0 = all
#                 pushed somewhere; a squash-merged branch whose remote was
#                 deleted counts its commits here: compare HEAD with the PR's
#                 head commit instead)
#       base defaults to origin/HEAD, else origin/main, else main, else master.
#       Read-only: changes nothing.
#   fleet.sh base <project root>
#       Print the base it would use.
#   fleet.sh new <project root> <branch> [base]
#       Create branch <branch> from <base> (default as above) in a new worktree
#       at <parent of root>/<repo>-<branch with / turned into ->, and print
#       that path. Refuses (exit 1, creates nothing) if the branch exists
#       locally or on origin, or the path exists. Never touches the checkout.
set -euo pipefail

die() { echo "fleet.sh: $*" >&2; exit 1; }

base_of() {
  local root=$1 b
  b=$(git -C "$root" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null || true)
  if [ -n "$b" ]; then echo "$b"; return; fi
  for b in origin/main main master; do
    git -C "$root" rev-parse -q --verify "$b^{commit}" >/dev/null 2>&1 && { echo "$b"; return; }
  done
  die "no base branch found (tried origin/HEAD, origin/main, main, master)"
}

cmd_worktrees() {
  [ $# -ge 1 ] && [ $# -le 2 ] || die "usage: worktrees <project root> [base]"
  local root=$1 base=${2:-} now path branch dirty ahead upstream age ts first=1 kind line unpushed
  [ -d "$root" ] || die "no such directory: $root"
  git -C "$root" rev-parse --git-dir >/dev/null 2>&1 || die "not a git repo: $root"
  [ -n "$base" ] || base=$(base_of "$root")
  now=$(date +%s)
  emit() {
    [ -n "$path" ] || return 0
    if [ ! -d "$path" ]; then
      printf 'worktree\t%s\t%s\tmissing\t-\t-\t-\t-\t-\n' "$path" "${branch:-(detached)}"
    else
      dirty=$(git -C "$path" status --porcelain --untracked-files=all 2>/dev/null | wc -l | tr -d ' ')
      ahead=$(git -C "$path" rev-list --count "$base..HEAD" 2>/dev/null || echo '?')
      upstream=none
      if [ -n "$branch" ]; then
        if git -C "$path" rev-parse -q --verify "$branch@{upstream}" >/dev/null 2>&1; then upstream=ok
        elif [ -n "$(git -C "$path" config "branch.$branch.merge" 2>/dev/null || true)" ]; then upstream=gone; fi
      fi
      ts=$(git -C "$path" log -1 --format=%ct 2>/dev/null || echo "$now")
      age=$(( (now - ts) / 86400 ))
      unpushed=$(git -C "$path" rev-list --count HEAD --not --remotes 2>/dev/null || echo '?')
      printf 'worktree\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$path" "${branch:-(detached)}" "$dirty" "$ahead" "$upstream" "$age" "$kind" "$unpushed"
    fi
  }
  path=''; branch=''
  while IFS= read -r line; do
    case "$line" in
      'worktree '*) emit; path=${line#worktree }; branch=''
        if [ "$first" = 1 ]; then kind=main; first=0; else kind=-; fi ;;
      'branch '*) branch=${line#branch refs/heads/} ;;
    esac
  done <<EOF
$(git -C "$root" worktree list --porcelain)
EOF
  emit
}

cmd_new() {
  [ $# -ge 2 ] && [ $# -le 3 ] || die "usage: new <project root> <branch> [base]"
  local root=$1 branch=$2 base=${3:-} path
  [ -d "$root" ] || die "no such directory: $root"
  git -C "$root" rev-parse --git-dir >/dev/null 2>&1 || die "not a git repo: $root"
  git -C "$root" check-ref-format --branch "$branch" >/dev/null 2>&1 || die "bad branch name: '$branch'"
  [ -n "$base" ] || base=$(base_of "$root")
  git -C "$root" rev-parse -q --verify "$base^{commit}" >/dev/null 2>&1 || die "no such base: $base"
  git -C "$root" rev-parse -q --verify "refs/heads/$branch" >/dev/null 2>&1 && die "branch exists: $branch"
  git -C "$root" rev-parse -q --verify "refs/remotes/origin/$branch" >/dev/null 2>&1 && die "branch exists on origin: $branch"
  root=$(cd "$root" && pwd -P)
  path="$(dirname "$root")/$(basename "$root")-$(printf '%s' "$branch" | tr '/' '-')"
  [ -e "$path" ] && die "path exists: $path"
  git -C "$root" worktree add -q --no-track -b "$branch" "$path" "$base" >&2 || die "git worktree add failed"
  echo "$path"
}

case "${1:-}" in
  worktrees) shift; cmd_worktrees "$@" ;;
  new) shift; cmd_new "$@" ;;
  base) shift; [ $# -eq 1 ] || die "usage: base <project root>"; base_of "$1" ;;
  *) die "usage: fleet.sh worktrees|base|new ..." ;;
esac
