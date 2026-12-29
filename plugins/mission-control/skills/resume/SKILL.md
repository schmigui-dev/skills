---
name: resume
description: Use when the user comes back to work they lost track of ("where was I?", "¿en qué estaba?", "resume the cart thing", "retomá lo del carrito"). Finds the mission, /start task or worktree from a keyword or a description (no id needed), or from the worktree this session is in, and rebuilds where it stood from what was saved (brief, state, crew reports, commits, worktree, PR, parked questions, old sessions): where we were, what's done, what's open, the next step. Read-only.
argument-hint: "[keyword or description — e.g. \"carrito\", \"the login copy fix\"]"
---

Arguments: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: evidence over claims (only what files and commands returned; never fill a gap from memory of the old conversation); terse by default.

The old conversation is gone, but almost everything that mattered was saved. Find the work, rebuild the picture, point at the next step. **Read-only**: write nothing, start nothing, until the user says go.

## 1. Candidates

`<root>`: the parent of `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --find`. If there's a remote: `git -C "<root>" fetch --prune origin` (refs only).

Collect everything still in flight, one candidate per piece of work:

1. **Missions** not `launched` or `aborted`: `bash "${CLAUDE_SKILL_DIR}/../../scripts/crew.sh" missions "<root>"`. Title, id, status; `mission-branch:` and the goal line from its `brief.md` (folders from `mc-init.sh --missions`).
2. **Tasks** from `/mission-control:start`: `<root>/.mission-control/tasks/*.md` (`# Task:` title, `branch:`, `worktree:`, `started:`).
3. **Worktrees with work** that neither of the above names: from `bash "${CLAUDE_SKILL_DIR}/../../scripts/fleet.sh" worktrees "<root>"`, rows other than the main checkout with `dirty`, `ahead` or `unpushed` > 0. Title: the branch, plus its last commit subject.

Merge by branch (a task note and its worktree are one candidate; a mission and its mission worktree are one). For each, **last touched**: the newest of its last commit date, and the modification time of its `state.md` or task note.

## 2. Pick one

- **No words, and this session is inside a candidate's worktree** (`git rev-parse --show-toplevel` is its path): that one.
- **Words in $ARGUMENTS**: match them, case-insensitively, against each candidate's title, id or slug, branch, task text, brief goal, and its last few commit subjects (`git -C "<root>" log -5 --format=%s <branch>`). Rank by how many words match, then by last touched. Words in another language than the record are fine: match on meaning too (`carrito` ↔ `saved-carts`).
- **Exactly one candidate or one clear match**: take it.
- **Several**: a numbered list, most recently touched first, then ask which (one question):

  ```markdown
  1. **Saved carts** · mission · flight · touched 3 days ago
  2. **fix login copy** · task · feat/login-copy · 2 unpushed commits · 5 days ago
  ```

- **None**: say nothing matched, show the list as above (or `nothing in flight` → `/mission-control:start` or `/mission-control:brief`).

## 3. Rebuild

Read only what exists; skip the rest silently.

**A mission** (`<mf>` its record folder, `<mc>` = `<root>/.mission-control`):
- `brief.md`: goal, **Deliverable** (if it has one), **Acceptance conditions**, **Decisions**, and any gap still open (an older brief: **Done means**, **Verified means**).
- `findings.md`, for a findings mission: its answer and unknowns so far.
- `state.md`: status, verdict, `pr:`, `deploy:`, open `## Needs your call` items, the `## Crew` table.
- Crew reports: the newest few `<mc>/missions/<id>/reports/*.md`, their summary and blockers.
- Commits: `git -C "<root>" log --oneline <base>..<mission-branch>` (`base:` from `state.md`), or the crew branches' (`mc/<id>--*`).
- Worktrees: the mission's rows from `fleet.sh worktrees` (dirty, unpushed).
- PR: `gh pr view <N or branch> --json number,state,reviewDecision,statusCheckRollup`, if `gh` works.
- Parked crew questions for it: `- #N … [crew:… · mission:<id>]` lines in `<mc>/parked.md`.

**A task**: its note; `git -C "<root>" log --oneline <base>..<branch>` and `git -C "<root>" diff --stat <base>...<branch>`; its worktree row (dirty, unpushed); its PR.

**Old sessions**: if a session-listing tool is available (e.g. `list_sessions`, possibly deferred: load it first), find sessions whose folder is the worktree or whose id is in the task note's `session:` or a crew row's `where`. Note their state and title.

## 4. Report

```markdown
## Resuming: <title> · <mission | task> · <branch>

**Where we were** <status, in words> · last touched <N days ago>
**Done** <commits / crew members done, one line each, at most 5>
**Open** <needs your call · blocked crew · uncommitted or unpushed work · PR state · parked questions>
**Next** → <one step: a command or an action> — <why, one line>
```

- **Next** follows the state: open calls → answer them (`/mission-control:decisions`); crew blocked or not done → `/mission-control:execute` to continue; `landed` → `/mission-control:verify` or `/mission-control:go-no-go`; a task with uncommitted or unpushed work → commit and push, or keep going in the worktree; PR merged → `/mission-control:close`; going nowhere → `/mission-control:abort`.
- If an old session is still there, add one line: `Old session: <title> (<state>): reopen it to get its conversation back`.
- Then wait. On "go" (or the user's own next step), continue the work: for a mission, as `/mission-control:execute` with this mission as the current one; for a task, in its worktree (as `/mission-control:start` section 5 describes).
