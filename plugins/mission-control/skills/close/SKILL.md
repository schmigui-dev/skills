---
name: close
description: Use when the user is done with a task or mission and wants it closed ("close this", "we're done, clean up", "cerrá la tarea"). Checks nothing is left behind (uncommitted files, unpushed commits, no PR, PR still open or closed unmerged) and warns; when it's all shipped, removes the worktree, local branch and task note. Never discards work. To abandon work instead, use /mission-control:abort.
argument-hint: "[branch | worktree path | mission id — defaults to the worktree this session is in]"
---

Arguments: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: evidence over claims (only what the commands returned); terse by default; the `## Crew` table, changed only through `crew.sh`.

Close a finished task or mission: check it really shipped, then tidy up. **Close never loses work**: no `--force`, no discarding. Work the user wants to throw away goes through `/mission-control:abort`.

## 1. Target

- `<root>`: the parent of the path `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --find` prints (the main checkout).
- Which work, from $ARGUMENTS, else the worktree this session is in (`git rev-parse --show-toplevel` differs from `<root>`), else the current mission (latest `state.md` from `mc-init.sh --missions` whose `status:` isn't `launched` or `aborted`):
  - a **branch** or **worktree path**: that worktree; plus its task note `<root>/.mission-control/tasks/<branch, / as ->.md`, if any; plus the mission whose `mission-branch:` it is, if any.
  - a **mission id**: that mission, its mission worktree and its crew worktrees (`## Crew` rows with mode `worktree`, and `git -C "<root>" branch --list "mc/<id>*"`).
- Nothing found, or the session is in the main checkout with no argument and no current mission: list the worktrees (`fleet.sh worktrees`, below) by branch and ask which one. Never close the main checkout.

## 2. Check

1. If there's a remote: `git -C "<root>" fetch --prune origin`.
2. `bash "${CLAUDE_SKILL_DIR}/../../scripts/fleet.sh" worktrees "<root>"`: the target's rows, `worktree <path> <branch> <dirty> <ahead> <upstream> <age-days> <main> <unpushed>`.
3. Its PR, if `gh` works here: `gh pr list --state all --head "<branch>" --json number,state,headRefOid,mergedAt,reviewDecision,statusCheckRollup,url`; for a mission, also its `pr: #N`. No `gh`: say `PR: not checked (<reason>)`, and treat the PR as unknown.
4. For each target worktree, these are **left behind**, each a warning:

| Warning | When |
|---|---|
| uncommitted files | `dirty` > 0 (list them: `git -C "<path>" status --short`) |
| unpushed commits | the branch's PR is merged but local `HEAD` isn't its `headRefOid` and isn't in the default branch (commits made after the last push); or there's no merged PR and `unpushed` > 0 (list them: `git -C "<path>" log --oneline HEAD --not --remotes`) |
| no PR | `ahead` > 0 and no PR for the branch |
| PR open | PR `open` or draft: show `#N`, CI and review |
| PR closed, not merged | PR `closed` without `mergedAt` |
| mission not launched | a mission whose `status:` isn't `launched` |

A branch with `ahead` 0 and nothing dirty (nothing of its own) has no warnings: it's clear to close.

**Deploy not checked** is a note, not a warning: it never stops the close. Show it when the PR is merged, the project deploys on merge (a `## Deploy` section in `.mission-control/config.md`, or post-merge checks in the brief or the PR's `- [ ]` checklist), and the record (`deploy:` in the mission's `state.md`, or in the task note) is missing or isn't a verified verdict: `deploy not checked → /mission-control:verify deploy #N` (or the recorded verdict, e.g. `deploy: issues found`).

## 3. Close

**No warnings**: remove it right away, no question.

1. For each target worktree (crew worktrees first, then the mission worktree, then a task's worktree):
   - `git -C "<root>" worktree remove "<path>"`. **Never `--force`.** If git refuses, stop for that worktree and show its output.
   - Its local branch: `git -C "<root>" branch -d "<branch>"`; when git refuses only because the PR was squash-merged and `HEAD` is the merged PR's `headRefOid`, `git -C "<root>" branch -D "<branch>"` (the work is in the default branch). Never delete a remote branch.
2. Its task note, if any: delete it.
3. A mission: its crew rows to `merged` where they aren't (`crew.sh set`). Its record stays as it is.
4. `git -C "<root>" worktree prune`.
5. If this session runs inside a removed worktree, say the session's folder is gone and it can be closed. In Claude Desktop, offer to archive sessions tied to the removed worktrees, on the user's yes.

**Warnings**: change nothing. Show them, one line each, with what fixes each one (`commit and push`, `open the PR`, `merge #N`, `/mission-control:go-no-go`) and end with one question: fix it first, or `/mission-control:abort` to drop it. "Close anyway" removes only what close can remove without losing work: a worktree with no uncommitted files, and a branch with no unpushed commits. Everything else stays, listed.

## 4. Report

```markdown
Closed **feat/login-copy** · #44 merged
- removed: ../corteza-feat-login-copy, branch feat/login-copy, task note
- note: deploy not checked → /mission-control:verify deploy #44
```

or

```markdown
Not closed **feat/login-copy**
- 2 unpushed commits: a1b2c3 fix copy, d4e5f6 tests → push them
- #44 open · CI ✓ · review required → merge it
```

with the commands' real output for anything that failed.
