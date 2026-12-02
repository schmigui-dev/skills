---
name: board
description: Use when the user asks for the status of missions, crew, sessions or PRs ("what's in flight?", "show the board"). Kanban-style board of every mission-control mission in this project, with its crew, PRs (state, CI, review) and Claude Desktop sessions. Read-only.
argument-hint: "[all]"
---

Arguments: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: evidence over claims (show only what the files and commands returned), and each mission's `state.md` with its `## Crew` table (`| crew | mode | where | branch | pr | status |`).

**Read-only.** Change nothing: no `state.md` writes, no parking-lot changes, no `gh` writes, no session messages. Ask no questions. If something looks stale (a crew row says `running` but its session is done), say so on that line; don't fix it.

## 1. Gather

1. `<root>`: the parent directory of the path `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --find` prints (the main repo, also from inside a worktree; creates nothing).
2. Missions and crew, as TSV. The script finds every mission (records in `<root>/<records-dir>/<id>/`, default `docs/missions`, and older ones still in `.mission-control/missions/<id>/`):

   ```bash
   bash "${CLAUDE_SKILL_DIR}/../../scripts/crew.sh" missions "<root>"
   ```

   `mission <id> <status> <verdict> <open calls> <pr> <title>`, followed by its `crew <crew> <mode> <where> <branch> <pr> <status>` lines. `no missions` → reply `no missions` and stop. Read nothing else from the mission folders except `mission-branch:` from a `state.md` when you need it to match a PR.
3. **PRs**, only if `gh` works here (`gh auth status` succeeds) and the repo has a GitHub remote. One call for all of them:

   ```bash
   gh pr list --state all --limit 100 --json number,headRefName,state,isDraft,reviewDecision,statusCheckRollup
   ```

   A mission's PR: its `pr: #N`, else the PR whose head is `mc/<id>` or its `mission-branch:`. A crew member's PR: its `pr` cell, else the PR whose head is its branch. A recorded `#N` missing from the list: `gh pr view N --json number,headRefName,state,isDraft,reviewDecision,statusCheckRollup`. No `gh`, not signed in, or no remote: skip PRs and add `PRs: not checked (<reason>)` under the board.
   - state: `open`, `draft`, `merged`, `closed`.
   - CI from `statusCheckRollup`: `CI ✗` if any check failed or errored, `CI …` if any is pending, `CI ✓` if all passed, nothing if there are no checks.
   - review from `reviewDecision`: `approved`, `changes requested`, `review required`; nothing if empty.
4. **Claude Desktop sessions**, only if a session-listing tool is available here (e.g. `list_sessions` from the `ccd_session_mgmt` tools, possibly deferred: load it with your tool-search tool first). Call it with `{"linked": true}`. Match each `desktop-session` crew row by its `where` (the session id) and take the session's state (working, idle, done…) and its PR if it shows one. No such tool, or the call fails: skip it silently, no note.

## 2. Place each mission in one column

First match wins:

| Column | When |
|---|---|
| hidden | `status: aborted` (counted only); also `launched` older than the 5 newest launched, unless $ARGUMENTS is `all` |
| **Blocked: needs your call** | status isn't `launched`, and open calls > 0 or any crew row is `blocked` |
| **PR open** | its PR is open or draft |
| **Launched** | `status: launched` |
| **Landed** | `status: landed` |
| **In flight** | `status: flight` |
| **Planning** | `status: planning` |

## 3. Render

Markdown, terse, no commentary. Columns in this order, each with its count; skip empty columns, and list them on one line at the end (`Empty: planning, landed`).

```markdown
## Mission board · <repo name> · <today>

**Blocked: needs your call (1)**
- saved-carts · flight · 2 open calls → /mission-control:decisions
  - engineer-1 · worktree · running
  - engineer-2 · desktop local_ab12cd (idle) · blocked · #42 draft

**In flight (1)**
- search-v2 · flight · 3 crew: 2 running, 1 done
  - engineer-1 · subagent · running
  - …

**PR open (1)**
- discount-fix · landed · verified · #40 open · CI ✓ · approved → /mission-control:go-no-go

**Launched (1)**
- tax-rates · #37 merged

Empty: planning, landed · aborted: 1 hidden
```

- **Mission line:** `<short id> · <status> · <verdict, unless none> · <N open calls, if any> · <#N state · CI · review, if a PR>`. Short id drops the `YYYY-MM-DD-` prefix unless two missions would share it. Title only if the slug doesn't say it.
- **Crew lines** (indented, one per crew row): `<crew> · <mode> · <status>`, plus `desktop <session id> (<session state>)` for a Desktop session, the PR as on a mission line, and `stale?` when a session is done or gone but the row says `running`. Show crew lines in Blocked, In flight and Landed; Planning shows only `N crew planned`; PR open and Launched show none. No `## Crew` rows: `no crew recorded`.
- **Next step**, only on Blocked (`→ /mission-control:decisions`, or `→ /mission-control:execute` if only a crew member is blocked), Landed and PR open (`→ /mission-control:go-no-go`).
- After the columns, if the session list has linked sessions no crew row names: one line, `Other linked sessions: <name> (<state>), …`.
- A footer line for anything skipped: `PRs: not checked (<reason>)`.

Out of scope here: a live board (Artifact) and missions from other projects.
