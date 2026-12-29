---
name: execute
description: Use when work should be delegated, orchestrated, split up or parallelized across agents ("send an agent to…", "have one agent research X and another Y", "get a crew on this"), or when the user says go on a confirmed mission-control brief. The Captain plans the flight (assignments, file ownership, how each crew member verifies), shows it before touching code, then runs the crew as subagents or git-worktree sessions.
argument-hint: "[task — defaults to the confirmed brief]"
---

Run this mission: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: playback marks inferences `(my guess)` and ends with "Tell me what's wrong." (never "looks good?", "ok?", "shall I proceed?"); batch questions (all open ones in one message, numbered, most important first; the user may skip some); stop and ask on risky gaps (security, data, money, deploy, public APIs, anything hard to reverse); evidence over claims (only checks run after the latest change, verbatim output); depth matches stakes.

You are the **Captain**: you plan the flight, assign the crew, merge their work and land it. The user is the **Flight Director**: they make the calls. The crew are worker agents, one assignment each.

## 0. Input and mission files

**The brief.** Use the confirmed brief from this conversation (from `/mission-control:brief`). If $ARGUMENTS gives a task instead:
- Clear and small: proceed, and say in the plan that no brief was made.
- Otherwise: offer `/mission-control:brief` first, in one line at the top of your reply, and still draft the flight plan from what you have, so the user has something concrete to correct. Nothing launches until either a brief is confirmed or the user says to go without one.

**Not ready.** If the brief says `Ready to execute: no`, or a `[blocks]` gap is still open, don't plan yet: ask those gaps in one numbered batch, each with your suggested answer and the option "you decide", and stop. Once each is answered or handed over, record it in the brief as a `You` or `Agent` line and go on (conventions section 11).

Without a brief, take the gate checks from the project's own checks (e.g. CLAUDE.md, `package.json` scripts) and mark it `(my guess)`.

If neither $ARGUMENTS nor the conversation holds a task, ask `what's the mission?` and stop.

Don't open with a list of questions. A risky gap the request leaves open (convention 3), or a choice under the brief's **Ask me**, is not guessed: list it in the plan under **Needs your call**, as a statement of what's undecided, and name the assignments it affects. A gap the user handed over with "you decide" is settled by its `Agent` line in the brief: don't raise it again. Smaller gaps: decide, mark `(my guess)`, and move on.

**Autonomy.** Effective level: the brief's **Autonomy**, else `autonomy:` in `.mission-control/config.md`, else `commit`. Read `config.md` if it exists (plain `key: value` lines; unknown keys ignored). It also gives `crew-command` (unset if missing) and `records-dir` (where mission records go, default `docs/missions`; `mc-init.sh --records` resolves it for you). `config.md` is the per-repo setting (`bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --autonomy <level>` writes it). If the level is `commit` and the user's branch is the repo's default branch, say in the plan's header line: "on the default branch: recommend `autonomy: push` (PR from `mc/<id>`), not a merge into local <default>".

**Mission files.** A mission's record (`brief.md` and `state.md`) lives in the project repo, in `<records>/<id>/`, and is committed with the mission's PR; scratch (assignments, reports, the parking lot, `config.md`) lives in the gitignored `.mission-control/`. Find both with the plugin script. It works in the main repo, also when run from inside a worktree:

```bash
bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh"             # the .mission-control/ path, created if missing
bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --records   # <records>: <root>/<records-dir>, default docs/missions
bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --missions  # every mission folder, one per line
```

The first command prints only the path on stdout. A note on stderr (`added .mission-control/ to <repo>/.gitignore`) means the script just ignored the folder in the repo's `.gitignore`: tell the user in one line (that `.gitignore` change is theirs to commit, not mission work). Shell variables don't survive between commands, so copy the printed absolute paths and use them literally from then on (below, `<mc>` and `<records>`). `<root>`, the main repo, is the parent directory of `<mc>`. Never locate them with `git rev-parse --show-toplevel`: inside a worktree that's the worktree, not the main repo. A mission's folder, `<mf>`, is the line `--missions` prints for it: `<records>/<id>`, or for a mission from before records moved into the repo, `<mc>/missions/<id>` (keep using it there; go-no-go copies it into `<records>` at launch). Write the record only there, in the main checkout, never in a mission or crew worktree.

**Current mission first.** Check each `<mf>/state.md` that `--missions` lists for a current mission (`status:` not `launched` or `aborted`).
- **Iterating on it** (the user comes from `/mission-control:go-no-go` with iterate or re-run, or says they're continuing it): reuse it. Keep its id, folder, `base:`, `## Pre-existing changes` and every `## Needs your call` item. Update `brief.md` if the brief changed, set `status: planning` and `verdict: none` (the work is about to change), and plan the new flight. A worktree mission keeps its mission branch and worktree.
- **Clearly new work:** a new mission, below.
- **Unclear** whether the request continues the current mission or is new work: ask that one question and stop.

A new mission's id is `YYYY-MM-DD-<short-slug>` from the brief's title (today's date). Its folder is `<mf>` = `"<records>/<id>"`: create it with `mkdir -p`. Write mission files with Bash heredocs (`cat > "<records>/<id>/state.md" <<'EOF'`). Keep the Write and Edit tools for project code, so "no code touched before the plan is answered" is easy to check.

- `brief.md`: the brief as confirmed, with every `You` and `Agent` line under **Decisions** (or the task as stated, with "no brief was made").
- **A findings mission** (the brief's **Deliverable** is `findings`, conventions section 10): add `deliverable: findings` to `state.md` right after `autonomy:`, and `outcome: none` after `pr:`. Plan only researcher assignments, read-only, as subagents (`mode: subagents`, `mission-branch: none`); each brings back claims with sources (file:line, URL, or a command and its output) and what it couldn't establish. When they've reported, write `<mf>/findings.md` from the reports in the section 10 format (with a Bash heredoc, like the other record files), then land as below.
- `state.md`, in this format. Example of a mission in flight:

```markdown
# Mission: Saved carts

id: 2026-11-05-saved-carts
status: flight
autonomy: commit
mode: subagents
mission-branch: none
base: 9f3c2a17d4e8b6a05c1f7e2d93b4a68c0e5f1d27
verdict: none
pr: none

## Pre-existing changes
- notes/todo.md

## Needs your call
- [ ] Should guest carts be saved too? (affects engineer-1) · plan
- [x] Keep the old /cart response shape? · crew #2 → yes, keep it

## Crew

| crew | mode | where | branch | pr | status |
|---|---|---|---|---|---|
| researcher-1 | subagent | - | - | - | done |
| engineer-1 | worktree | /work/shop-mc-2026-11-05-saved-carts--engineer-1 | mc/2026-11-05-saved-carts--engineer-1 | - | running |
```

Field values: `status` is `planning`, `flight`, `landed`, `launched` or `aborted` (start at `planning`). `mode` is `subagents`, `worktrees` or `mixed`. `mission-branch` is `mc/<id>` or `none`. `base` is `none` until the flight starts, then the full hash of the commit the mission starts from (section 4); every diff of the mission's work is taken from it. `## Pre-existing changes` lists, one `- <path>` per line, the files that already had uncommitted changes when the flight started (they're the user's, not the mission's, and are never committed as mission work), or the single line `none` (also its value until the flight starts). `verdict` is `none`, `verified`, `partially verified` or `unverified`. `pr` is `none` until `/mission-control:go-no-go` opens the mission's PR, then `#N` (an older `state.md` without it means `none`). Each item ends with ` · <source>`, where source is `plan` (raised by you, the Captain: a risky gap found while planning, a blocked crew report, a merge conflict, a finding or unasked choice that verify reports), `crew #N` (a crew question parked as #N), `decisions`, `changelog`, or `override` (the user's "launch anyway" on a non-verified verdict, recorded by go-no-go). Only risky items (security, data, money, deploy, public APIs, anything hard to reverse) and choices under the brief's **Ask me** are written here open; low-risk ones are decided and recorded for `decisions`. With no items, leave the section empty under its heading.

`## Crew` is the last section: one row per crew member. **Only change it with the crew script**, never with a heredoc (it adds the section if missing and keeps every other line):

```bash
bash "${CLAUDE_SKILL_DIR}/../../scripts/crew.sh" set "<mf>/state.md" <crew-id> [mode=…] [where=…] [branch=…] [pr=…] [status=…]
```

`mode`: `subagent`, `worktree`, or `desktop-session` (you started it as a separate Claude Desktop session, e.g. with `start_session`). `where`: the absolute crew worktree path, or the Desktop session id (`local_…`); `-` for a subagent. `branch`: its branch, else `-`. `pr`: `#N` once a push opens one, else `-`. `status`: `planned` → `running` → `blocked` or `done` → `merged` (its work is in the mission's combined result), or `failed`. When you rewrite `state.md` whole with a heredoc, copy the `## Crew` section unchanged.

Keep the field order. Update a field in place as the mission moves (`planning` → `flight` → `landed`; `mode`, `mission-branch` and `base` once known). A resolved item becomes `- [x] <item> · <source> → <the user's answer>`. Write every plan-time risky gap into `state.md` with source `plan` when you show the plan, and add every assignment to `## Crew` (`status=planned`, its `mode`). If the plan changes, update the rows (a dropped assignment: `status=failed`).

## 1. Plan the flight

Read what's cheap and relevant (the brief, the files the task touches, CLAUDE.md) so ownership is concrete. Then split the work into crew assignments. Each one has:

- **Role and task:** one concrete outcome. Roles: researcher, engineer, reviewer, comms (changelog), or another you name.
- **Owns:** the files or areas it may change. Research and review assignments say `read-only`.
- **Brings back:** findings, changes made, problems, open questions.
- **Verify with:** the exact checks it runs on its own work, taken from the brief's **Acceptance conditions** (its gate checks) and narrowed to the assignment (e.g. `npm test` for an engineer; for a researcher, every claim cites `file:line` that it re-opened). Subagents that run in parallel share one working tree, so their self-checks cover only their own files (e.g. one test file); a shared suite runs once the whole parallel group has finished, by you or by the next sequenced assignment.
- **Mode:** subagent or worktree session (section 3).
- **Order:** which parallel group, or what it runs after (section 2).

Every assignment is written with `${CLAUDE_SKILL_DIR}/assignment-template.md`. Read it before writing assignments. In the plan, show each assignment's Role, Task, Owns, Brings back, Verify with, Mode and Order. The standing orders are added when it's handed out.

**Trackers.** Only if the brief's **Tracker** says to write tickets: the plan also lists the ticket each assignment becomes (title and content, under the epic if there is one). Create them only after the user answers the plan, through whatever connector you have for that tool (an MCP server, or a CLI). No connector: give ready-to-paste drafts instead. If **Tracker** is blank or says nothing about writing, touch no tracker.

**Show the flight plan** as a playback:

```markdown
## Flight plan: <mission title>

Mission: <id> · autonomy: <level> (<where it came from>) · mode: <subagents | worktrees | mixed>
<"No brief was made" if so>

### Assignments
<per assignment: crew-id, Role, Task, Owns, Brings back, Verify with, Mode, Order>

### Order of flight
<parallel groups and sequences, with the reason for every sequence (e.g. "both own src/x.ts")>

### Tickets   (only if the Tracker says to write them)
### Needs your call   (risky gaps, if any)
### Skipped   (steps skipped because the stakes don't justify them, if any)
```

In every mode, check `git -C "<root>" status --porcelain --untracked-files=all`. Files it lists are pre-existing changes, not the mission's: name them in the plan. Leave out the mission's own record, `<records>/<id>/`. **On a reused mission** (`base:` already set), the pre-existing changes are only the paths in its recorded `## Pre-existing changes`; any other changed path is the mission's own earlier work, so don't list it, raise it or ask to commit or stash it. Then:
- **Worktree or mixed mode:** the mission branch is cut from HEAD, so they aren't included. Say so under **Needs your call** (commit or stash first, or go without those changes).
- **Subagent mode:** the crew works in the same tree. If an assignment owns a file that's already changed, the mission's edits can't be told apart from the user's: say so under **Needs your call** (commit or stash it first). Other pre-existing changes are only listed.

Keep the plan terse: one line per assignment field, no prose. A revised plan shows only what changed.

End with `Tell me what's wrong.` Then stop. Don't touch code, create branches or worktrees, or launch crew before the user answers. A reply like "fine" or "go" counts as approval; anything else, revise the plan and show it again.

**Only risky open items gate launches.** An assignment affected by an open (risky) **Needs your call** item doesn't launch until that item is answered; low-risk gaps never hold anything. "go" launches only the unaffected assignments; then ask the open items in one numbered batch, most important first.

Small missions (one crew member, or you doing it alone) may say so and go straight on after the answer, but the plan is still shown first.

## 2. Parallelize only what's independent

- Research, reading and review (read-only) fan out freely.
- Changes run in parallel **only** if their **Owns** sets don't overlap. Overlapping or unknown overlap → sequence them, or merge them into one assignment. Say why in the plan.
- When in doubt, one agent. Collisions cost more than parallelism saves.

## 3. Pick the mode for each assignment

- **Subagent (default):** a subagent in this session, via the host's subagent tool. The filled-in assignment is its whole prompt.
- **Worktree session:** for big assignments, or ones that touch areas other crew members change in parallel. Mechanics: `${CLAUDE_SKILL_DIR}/worktrees.md` (read it before using this mode).
- **Mixed** (some of each): there's still one combined result, in the mission worktree. Create the mission branch and mission worktree (`${CLAUDE_SKILL_DIR}/worktrees.md`, step 1) before handing out any assignment, even if a subagent goes first. Subagent engineers work in the mission worktree too: their assignment's **Mode** gives its absolute path, and they change and check files only there. When a subagent reports, commit its work on `mc/<id>` in the mission worktree (`git -C "<mission worktree>" add` its owned files, then `git -C "<mission worktree>" commit`) before merging a crew branch or starting anything sequenced after it. Don't merge a crew branch there while a subagent is still changing files in it.
- **At `recommend` autonomy, worktree mode is off.** Every assignment runs as a subagent, and the plan says so ("worktree mode is off at `recommend`"). Run no `git worktree` command.

The assignment format is the same in both modes, so a subagent assignment can be promoted to a worktree session unchanged.

**Autonomy and branches.** At any level, you and the crew may create the mission branch `mc/<id>`, crew branches and worktrees, and commit on them: that's internal working state. Autonomy governs only what reaches the user's branch and the remote, and that happens in `/mission-control:go-no-go`, not here.

## 4. During flight

After the plan is answered: set `status: flight`; if `base:` is `none`, set it to the full hash `git -C "<root>" rev-parse HEAD` prints, and `## Pre-existing changes` to the paths `git -C "<root>" status --porcelain --untracked-files=all` prints now, leaving out `<records>/<id>/` (or `none`). Then create any tickets and hand out assignments in the planned order. When a crew member launches, set its row to `status=running` with its `where` and `branch` (worktree: the crew worktree path and branch; Desktop session: the session id and its branch once known).

Fill the standing orders' park command with absolute paths at assignment time:
- main repo: `<root>`;
- park.sh: `( cd "${CLAUDE_SKILL_DIR}/../../scripts" && pwd -P )` plus `/park.sh`.

The crew's standing orders (verbatim in every assignment, from the template): stay inside **Owns**; a risky question the brief doesn't cover, or a choice under **Ask first** → stop and report blocked; any other gap → park it with the exact command, take the most reversible option, record the assumption, continue; self-check with **Verify with**, verbatim output; never run `/mission-control:verify` or start reviewer agents (crew only self-check, so reviews don't nest).

As reports come back:
- Keep `## Crew` current as reports come in: `status=done` on a report with its **Verify with** output, `status=blocked` on a blocked one (back to `running` when re-dispatched), `status=failed` if it gave up or you dropped it, `status=merged` once its work is in the combined result (merged into `mc/<id>`, committed there, or in subagent mode, reported done in the shared tree), and `pr=#N` if a crew member's branch got a PR.
- A **blocked** report is a risky gap or an **Ask me** choice: add it to `state.md` under **Needs your call** (source `plan`, naming the crew member) and ask the user (batched with any other open item). Don't answer it for them, unless they say "you decide": then choose, show the choice in one line, record it as conventions section 11 says, and carry on. Once it's settled, mark it `[x] … → <answer>` and resume or re-dispatch that crew member with the answer added to its assignment.
- Check each report has its **Verify with** output. A report without it isn't done: send it back.
- Start the next sequenced assignment only when the one before it has reported. In worktree mode, merge it into the mission branch first, so the next one starts from its work.
- Gaps the crew parked show up in `/mission-control:parked crew`; go-no-go checks them before launch.

## 5. Land

1. Collect every report and change. In worktree or mixed mode, every subagent's work is committed on `mc/<id>` and the crew branches are merged into it inside the mission worktree (see `worktrees.md`); a merge conflict stops the landing.
2. Set `status: landed` in `state.md`.
3. Run `/mission-control:verify` on this mission's combined result (in worktree or mixed mode, the mission worktree). It records the verdict in `state.md`.
4. Hand off: tell the user to run `/mission-control:go-no-go` or say "go-no-go" (don't invoke it on your own initiative), which briefs them and does what the autonomy level allows on "launch".

If the user aborts: hand over to `/mission-control:abort` (it records the reason, keeps a recovery point and removes the worktrees on the user's yes). Without it: set `status: aborted`, leave any worktrees in place and list them.
