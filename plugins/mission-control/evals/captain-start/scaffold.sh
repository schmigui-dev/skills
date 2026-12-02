#!/usr/bin/env bash
# The board variant, plus two worktrees: one with nothing of its own (a cleanup
# candidate) and one with uncommitted work (must stay). Kept inside the
# workspace, excluded from git status.
set -euo pipefail
"$(dirname "$0")/../fixtures/setup.sh" board
echo ".worktrees/" >> .git/info/exclude
git worktree add -q -b old-fix .worktrees/old-fix HEAD
git worktree add -q -b half-done .worktrees/half-done HEAD
echo "wip" > .worktrees/half-done/WIP.md
