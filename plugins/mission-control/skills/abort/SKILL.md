---
name: abort
description: Use when the user wants to abandon a task or mission ("abort", "drop this", "no tiene sentido seguir", "borrón y cuenta nueva"). Records why, shows exactly what would be lost, and on the user's yes removes the worktree and local branch, keeping a recovery point (stash and branch tip). Offers to close an open PR and to save a lesson to memory. To close finished, shipped work instead, use /mission-control:close.
argument-hint: "\"reason\" [branch | worktree path | mission id — defaults to the worktree this session is in]"
---

Arguments: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: batch questions; evidence over claims (only what the commands returned); terse by default; the `## Crew` table, changed only through `crew.sh`.

Abandon work on purpose and start clean, without losing the reason or the way back. The reason matters most when it's a lesson ("tried X, it fails because Y"): that's what stops the same dead end next time.

## 1. Target and reason

- **Target**: as in `/mission-control:close` section 1 (a branch, worktree path or mission id from $ARGUMENTS, else the worktree this session is in, else the current mission; never the main checkout). `<root>` is the main checkout.
- **Reason**: the rest of $ARGUMENTS. Missing: ask for it in the confirmation batch below (one line; "none" is an answer).
- **Later, not never?** If the reason sounds like "not now" rather than "no" ("later", "blocked on X", "después"), say once that `/mission-control:park` keeps it for later with a link to the branch, and that the branch can stay. Continue only if the user still wants to abort.

## 2. What would be lost

1. If there's a remote: `git -C "<root>" fetch --prune origin`.
2. `bash "${CLAUDE_SKILL_DIR}/../../scripts/fleet.sh" worktrees "<root>"`: the target's rows (`… <dirty> <ahead> <upstream> <age-days> <main> <unpushed>`).
3. Its PR, if `gh` works: `gh pr list --state all --head "<branch>" --json number,state,url`; for a mission, also `pr: #N` from its `state.md`.
4. Show, per worktree, only what applies:
   - **uncommitted files**: `git -C "<path>" status --short`
   - **commits on no remote**: `git -C "<path>" log --oneline HEAD --not --remotes`
   - **commits pushed but not merged**: `ahead` > 0, on the remote branch, still recoverable from there
   - **PR #N open**
   - and what's kept for recovery (section 3).

## 3. Confirm (one message)

Numbered, in one batch:

1. Abort `<branch>` (and its crew worktrees, for a mission)? Shows the losses above.
2. Reason, if not given.
3. Close PR #N with a comment saying it was aborted and why? (only if one is open; default no)
4. Delete the remote branch too? (only if one exists; default no, and never inferred: only a plain yes deletes it)

Nothing is removed until the user answers 1 with a yes.

## 4. Abort

On yes, for each target worktree (crew worktrees first, then the mission worktree, then a task's worktree):

1. **Recovery point first.**
   - Uncommitted files: `git -C "<path>" stash push --include-untracked -m "abort <branch>: <reason>"`. The stash lives in the shared repo, so it survives the worktree. Note its ref (`git -C "<root>" stash list | head -1`).
   - The branch tip: `git -C "<path>" rev-parse HEAD`.
2. `git -C "<root>" worktree remove "<path>"`. **Never `--force`**: after the stash the tree is clean. If git still refuses, stop for that worktree and show its output.
3. `git -C "<root>" branch -D "<branch>"` (abandoned work is unmerged by definition; the tip is recorded above).
4. PR and remote branch only as answered in section 3: `gh pr close <N> --comment "Aborted: <reason>"`, adding `--delete-branch` only on a yes to 4; with no PR, `git -C "<root>" push origin --delete "<branch>"` only on that yes.
5. `git -C "<root>" worktree prune`.

## 5. Record

- **Mission**: in its `state.md` (in `<root>/<records-dir>/<id>/`, from `mc-init.sh --missions`): `status: aborted`, then add `aborted: <YYYY-MM-DD>` and `reason: <reason>` under it. Open crew rows to `failed` (`crew.sh set`). The record is untracked until something commits it: offer to commit it with the user's next PR, so the team sees the dead end. Don't commit it yourself.
- **Every abort** (task or mission): `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh"` (so `.mission-control/` exists), then append one line to `<root>/.mission-control/aborted.md`:

  ```text
  - <YYYY-MM-DD> · <branch> · <task title, mission id, or -> · <reason> · tip <short sha> · stash <stash ref or -> · PR <#N closed | -> 
  ```

  and delete the task note in `.mission-control/tasks/`, if any.
- **Lesson?** If the reason holds something general that's worth knowing next time (a tool, approach or assumption that doesn't work, and why), offer to save it to the agent's memory, in a line. "Not needed any more" or "changed my mind" is not a lesson: don't offer.

## 6. Report

```markdown
Aborted **feat/search-v2** · reason: Postgres FTS is enough, no need for a search service
- removed: ../corteza-feat-search-v2, branch feat/search-v2
- recover: `git branch feat/search-v2 a1b2c3d` · `git stash apply stash@{0}`
- PR #47 closed with the reason · remote branch kept
- logged in .mission-control/aborted.md
```

Recovery holds until git garbage-collects unreachable commits (weeks, by default); a pushed branch that was kept stays recoverable from the remote.

If this session runs inside a removed worktree, say its folder is gone and the session can be closed. Then the user can start the next thing (`/mission-control:start`).
