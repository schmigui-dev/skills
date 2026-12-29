# mission-control

Hand off the work, not the accountability, now with a crew.

As agents get better, their output looks finished and is usually right, and that's exactly what makes it easy to stop thinking. You read the last answer carefully, skim the next, and approve the one after that. Then someone asks about a line and you can't explain it. That's *cognitive surrender*: the agent's output quietly becomes yours without anyone checking it.

It gets worse once there's more than one agent. A crew of agents produces more work, faster, across more files, and every hand-off is one more place to stop paying attention. Two agents edit the same file. One guesses an answer that was yours to give. "Tests pass" turns up in a report with no output behind it.

mission-control runs agent work like a space mission. You're the Flight Director: you brief, make the calls, and give the go/no-go. The Captain plans the flight and runs the crew. Every hand-off is a point where you stay in charge, and the plugin makes that cheap. It replaces `no-surrender`: all five of its commands are here, plus exploring, orchestrating, layered verification, parking and the launch decision.

v1 is software-first: git, tests, commits and worktrees are the worked examples. The steps are written in neutral words, so other kinds of work can be added later.

## Install

```text
/plugin marketplace add schmigui-dev/skills
/plugin install mission-control@schmigui
```

Commands are namespaced as `/mission-control:<command>`. Not sure where to start? `/mission-control:help`.

## Cast

| Role | Who | Does |
| --- | --- | --- |
| **Flight Director** | you | briefs, makes the calls, gives go/no-go, owns the outcome |
| **Captain** | the main agent session | plans the flight, assigns the crew, merges, runs the final verify, briefs you. With `/captain` it keeps that role for the whole project: every mission, session, PR and worktree |
| **Crew** | worker agents | do one assignment each and check their own work. Roles: *researcher*, *engineer*, *reviewer*, *comms* (changelog), or others the Captain names |

## Phases and commands

**Pre-flight** (decide what and why) → **flight** (do it) → **landing** (prove it) → **go/no-go** (decide whether it ships). `park` and `parked` work in any phase.

| Phase | Command | Does |
| --- | --- | --- |
| Pre-flight | `/explore [idea]` | For big or fuzzy ideas. When it hits a fact nobody knows, offers to research it (a findings mission) instead of guessing. Turns a fuzzy idea into a direction: what to build, why, and what not to build. Gets you describing first, challenges you with at least one strong alternative (including "don't build it"), and never writes code. Ends by offering `brief`. |
| Pre-flight | `/brief "task" \| <ticket>` *(also "make a brief")* | **The fast lane.** One playback: goal, constraints, out of scope, acceptance conditions (each with how it's proved) and decisions (what the agent may choose, what it must ask you), plus every gap to close before work starts, each with a suggested answer. Answer a gap, or say "you decide" and the agent designs it. See [The brief](#the-brief). Takes an `explore` direction (without re-asking it) or a ticket link. |
| Pre-flight | `/blindspots [task]` | The deep sweep, for big or risky missions. Sweeps security, data, deploy, failure modes, cost, users, integrations, and more for gaps specific to your project. Returns them as questions for you, plus the strongest counterargument. |
| Flight | `/execute [task]` *(also natural language)* | The Captain splits the work into crew assignments (who owns which files, what each brings back, how each checks its own work) and shows you the flight plan before touching any code. Runs edits in parallel only when they own different files, and the crew as subagents or as separate sessions in git worktrees. |
| Landing | `/verify [what / how]` *(also natural language)* | Layered verification: each crew member's self-check, then a fresh reviewer who wrote none of the work, then the Captain's final checks: the brief's **gate checks** (the acceptance conditions with a check that runs here). The verdict comes from those only; post-merge/manual checks (a real client, prod, a human) are listed under "Not checked" and go into the PR as a checklist. Reports evidence with real output. |
| Landing | `/verify deploy [#PR]` *(also "did the deploy go well?")* | After the merge: did the deploy ship, does the change work there (the brief's post-merge checks, run read-only against the deployed environment), and are there new errors in the logs since. Uses a short per-project recipe in `config.md` (how to see the deploy, the URL, which logs and error tools), drafted from the repo the first time and confirmed by you. Never writes to the deployed environment. A snapshot right after the deploy, not monitoring. `close` notes when it wasn't run. |
| Landing | `/evidence` | Shows the exact checks run and their real output first, then what each check proved and **didn't** prove, a verdict, and only then a one-line summary. |
| Go/no-go | `/decisions` | Lists every choice you never made: invented values, defaults, interpretations, scope cuts, assumptions, plus the questions the crew parked. Anything that needs your call comes first; what you handed over with "you decide" is listed as settled. |
| Go/no-go | `/quiz [scope] [n=5] [hard]` | Writes a short report on the change, then quizzes you one question at a time and grades strictly. Ship only on a perfect score. |
| Go/no-go | `/go-no-go [launch]` *(also "go-no-go", "launch it")* | The launch briefing: verdict, what needs your call, what changed, how it's split into commits, the version bump and changelog entry, a recommendation, and what the Captain will do on "launch" at the current autonomy level. |
| Any | `/park "note"` | Parks an idea or question without derailing the work. Replies `parked #N` and carries on. |
| Any | `/parked [oldest] [crew] [mission <id>]` | Lists what's parked, yours and the crew's, and picks one to discuss. |
| Any | `/start "task" [branch]` *(also "start X in a worktree")* | The quick way into one self-contained task: fetches, cuts a branch from the up-to-date default branch into its own worktree (`../<repo>-<branch>`), leaves a task note the Captain shows, runs the project's install, and lists gitignored config (`.env`, `.dev.vars`) it didn't copy, asking first since they may hold secrets. Never touches your checkout. While working, says once, in a line, if the task grew into something risky (→ `/brief`), and at the end if it assumed things (→ `/decisions`). Big or risky work: `/brief` instead. |
| Any | `/resume [words]` *(also "where was I?")* | Gets you back into work you lost track of. Finds the mission, `/start` task or worktree from a keyword or description (no id), or the worktree you're in, and rebuilds it from what was saved: brief, state, crew reports, commits, worktree, PR, parked questions, old sessions. Four lines: where we were, done, open, next step. Read-only until you say go. |
| Any | `/help [what you want]` *(also "how do I start?", "what now?")* | Not sure which command? Recommends one, with why and one or two alternatives, from what you ask and where you are (current mission and its status, worktree, PR, parked items). Without a question: the short map of commands with "you are here" and the next step. Only recommends, never runs anything. |
| Any | `/close [branch \| mission]` *(also "we're done, close it")* | Closes a finished task or mission. Checks nothing is left behind: uncommitted files, unpushed commits, no PR, PR still open or closed unmerged, mission not launched. All clear: removes the worktree, local branch and task note. Anything left: warns with what fixes it and changes nothing. Never discards work. |
| Any | `/abort "reason" [branch \| mission]` *(also "drop this")* | Abandons a task or mission on purpose. Shows what would be lost, and on your yes stashes uncommitted files, records the branch tip, removes the worktree and branch, and logs the reason in `.mission-control/aborted.md` (and the mission's `state.md`) with how to recover. Offers to close the PR with the reason, to delete the remote branch (only on a plain yes), to park it instead if it's "later", and to save a real lesson to memory. |
| Any | `/captain [status \| cleanup]` *(also "you're the captain")* | Makes this session the Captain of the whole project for the rest of the session, not just one mission. Opens with a fleet report (missions, Claude Desktop sessions, PRs with CI and review, worktrees), a proposed order of next moves, and cleanup candidates. Then hands new work out by size (here, its own worktree session, or a mission), checks for file overlap first, and on `cleanup` removes finished worktrees and their local branches only after you pick them from the list. Never merges, pushes or force-deletes. |
| Any | `/board [all]` | Read-only kanban of every mission in the project: blocked (needs your call), in flight, PR open, landed, planning, launched. One line per mission and per crew member, with PR state, CI and review from `gh`, and Claude Desktop session state when available. |

Command names in the table are short for `/mission-control:<command>`.

`execute` and `verify` also run from plain language. "Send one agent to research the payment flow and another to look at the tests" starts `execute`. "Add the endpoint and make sure the tests pass and it returns 404 for unknown ids" does the work, then runs `verify` with your words as the definition of verified. A sentence that only uses "check" loosely ("check out this file and explain it") doesn't trigger it. Every other command can also be started by Claude when your request fits it ("what's parked?", "park this", "show the board"), or by a manager session for its sub-sessions. `brief` and `go-no-go` start only on an explicit ask ("make a brief", "go-no-go", "launch it"), never on Claude's own initiative, and `go-no-go` keeps its gates.

**Questions come in one batch**, numbered, most important first: answer some, skip the rest (skipped low-risk ones get a marked guess), or say "you decide". **Output is terse**: after the first playback, later turns show only what changed, and your CLAUDE.md concision preferences win.

Every command that proposes something (a direction, a brief, a flight plan, a verify plan, a briefing) ends with **"Tell me what's wrong."**, never "looks good?". A critique question makes you judge. An approval question invites a rubber stamp.

**Mission records** live in your repo, so your team sees the mission history, like specs:

```text
docs/missions/<id>/
  brief.md          what and why: goal, scope, acceptance conditions, who decided what
  state.md          what happened: status, verdict, PR, decisions (needs your call), crew table
```

`execute` writes them in your main checkout (never in a worktree) and keeps them current. `go-no-go` commits them on "launch", as the last commit on the branch the PR comes from. Edits after that, like `pr: #N` and `status: launched`, are an ordinary docs change for you to commit. Set `records-dir:` in `config.md` to keep them somewhere other than `docs/missions`.

**Scratch** lives in a project-local `.mission-control/` folder at the repo root, created only when a command first needs it:

```text
.mission-control/
  config.md         autonomy, crew-command, records-dir, and the ## Deploy recipe
  parked.md         the parking lot
  missions/<id>/    crew assignments and reports
  tasks/<branch>.md one note per /start task: what, branch, worktree, session
  aborted.md        one line per /abort: date, branch, reason, how to recover
```

It's all local working state: the first time it creates the folder, `scripts/mc-init.sh` adds `.mission-control/` to the repo's `.gitignore` (once, and says so; that one-line change is yours to commit). Remove the line if you want `config.md` committed. Missions from older versions, with `brief.md` and `state.md` only in `.mission-control/missions/<id>/`, are still found there, and `go-no-go` copies them into `docs/missions/` at launch. Mission state is always saved, so `go-no-go` works across sessions.

## The brief

```markdown
## Brief: Expenses CSV export

**Goal:** the accountant downloads the expenses for a date range as a CSV file
**Constraints:** `;` as separator, comma decimals (89,90). No new dependencies
**Out of scope:** any UI, other formats like xlsx

**Acceptance conditions**
1. GET /expenses.csv?from=2026-10-01&to=2026-10-31 downloads expenses-2026-10.csv → new test: the export route
2. Amounts use comma decimals → new test: 89.90 is written as 89,90
3. The file opens in the accountant's import tool → manual
4. Nothing else breaks → `npm test`

**Decisions**
- Up to you: how it's built
- Ask me: anything that changes what the accountant gets

**Gaps to close**
1. [blocks] No expenses in the range: empty file or error? → I'd return the headers only
2. [blocks] Who can export? → I'd say admins only
3. Limit the date range? → I'd set no limit

Ready to execute: no, 2 blocking gaps
Answer, or say "you decide" for any of them.
```

- **Acceptance conditions** say how each one is proved. `/verify` runs the ones with a check; the `manual` ones go into the PR as a checklist.
- **Gaps** are what the code, docs and ticket don't answer. `[blocks]` means a wrong guess would be risky, or costly to redo, so `/execute` waits for it.
- **Not sure? Say "you decide"**, for one gap or for the rest. The agent picks, the safest and easiest to undo if it's risky, and records the choice and why under **Decisions**, so you can veto it before work starts. `/go-no-go` lists it again as settled. It covers design choices, not permission to delete data, spend money or deploy.
- **Ask me** choices made without asking block the launch until you answer.
- **Deliverable**, **Autonomy** and **Tracker** lines appear only when they apply.

Briefs in the older format (**Done means**, **Verified means**) still work.

## Autonomy

How far the Captain may go after you say "launch". Inside the mission, at any level, the Captain and crew may create the mission branch, crew branches and worktrees and commit on them. That's internal working state. Autonomy controls only what reaches **your branch** and **the remote**.

| Level | Captain does after "launch" | Leaves to you |
| --- | --- | --- |
| `recommend` | nothing on your branch or the remote. Proposes commits. Worktree mode is off | everything |
| `commit` **(default)** | organizes local commits on your branch (merging the mission branch, if there is one). On your default branch it recommends `push` instead of merging into it | push, PR, merge, deploy |
| `push` | pushes the mission branch `mc/<mission-id>` as-is and opens a PR from it. Never merges into your local branch | merge, deploy |
| `merge` | + merges the PR | deploy |
| `deploy` | + releases with the project's documented deploy command, writes the changelog and version | nothing (you're still briefed after) |

Set it per repo in `.mission-control/config.md` (`autonomy: push`), e.g. with:

```bash
bash plugins/mission-control/scripts/mc-init.sh --autonomy push
```

or per mission with an **Autonomy** line in the brief. The brief wins, then `config.md`, then the default `commit`. For a PR + squash flow, use `push`.

```markdown
# mission-control config

autonomy: commit
records-dir: docs/missions
crew-command: claude -p --add-dir /path/to/your/repo --allowedTools "Bash(npm test *),Bash(git add *),Bash(git commit *),Bash(PARKED_FILE=* bash *park.sh add *)" --permission-mode acceptEdits
```

(See [Crew sessions](#crew-sessions) for what that command allows and why.)

**Gates, by risk.** At every level from `commit` up, local commits included, the Captain acts only when:

- the verify verdict is **verified** (from the gate checks), or you said **"launch anyway"** (recorded in `state.md`),
- there are **no risky open items** (security, data, money, deploy, public APIs, anything hard to reverse, or a choice the brief says to ask you about), and
- there are **no risky parked crew questions**. Low-risk ones are accepted as assumed, listed under "Accepted (low risk)" in the briefing, and marked resolved.

If any gate fails, the Captain makes no commits and no merge, whatever the level. It stops and tells you what's blocking. At `recommend` nothing is executed anyway.

**Your local default branch is never touched below `deploy`.** At `push` and `merge` the Captain pushes `mc/<mission-id>` as-is and opens the PR from it (manual checks from the brief go into the PR body as an unchecked checklist). At `commit` on the default branch it leaves the work on `mc/<mission-id>` and recommends `push`.

**Never inferred**, at any level: force-push, history rewrites, deleting remote branches, and a production deploy without a documented deploy command. Those need an explicit instruction from you in the session.

## Findings missions

Not every mission ships code. Research, product discovery, a feasibility check, comparing options: the brief's **Deliverable** is `findings` instead of `code` (the brief proposes it when the task is to find something out).

- `explore` asks "what do I want?", a conversation with you. A findings mission asks "what is true?": researcher crew dig through docs, the code, data and other products, and every claim carries a source.
- The result is `findings.md` in the mission record (`docs/missions/<id>/`): question, answer, findings with sources, unknowns, options, recommendation.
- `verify` sends a fresh reviewer to re-open every source. `go-no-go` asks **adopt, park, discard, or dig deeper?**: adopt → a `brief` to build it, from the findings; park → a parking-lot note pointing at them; discard → the reason goes on record, so the dead end isn't walked again. The record is committed like any mission's.
- They feed each other: when `explore` hits a fact nobody knows, it offers to research it instead of guessing, and its direction can list **To research**; findings come back as the starting point for `explore` or `brief`. A parked note that needs facts can become research too.

## Crew table and board

Each mission's `state.md` ends with a `## Crew` table that the Captain keeps current, through `scripts/crew.sh`:

```markdown
## Crew

| crew | mode | where | branch | pr | status |
|---|---|---|---|---|---|
| researcher-1 | subagent | - | - | - | done |
| engineer-1 | worktree | /work/shop-mc-2026-11-05-saved-carts--engineer-1 | mc/2026-11-05-saved-carts--engineer-1 | - | running |
| engineer-2 | desktop-session | local_ab12cd | mc/2026-11-05-saved-carts--engineer-2 | #42 | blocked |
```

`execute` adds a row per assignment (`planned`), and moves it to `running`, `blocked`, `done`, `merged` or `failed` as the crew works. `verify` sends back a `done` row without pasted self-check output. `go-no-go` records the mission's PR (`pr: #N`) and marks the crew `merged` on launch. `desktop-session` is for a crew member you or the Captain started as a separate Claude Desktop session: it's recorded, but `execute` doesn't start Desktop sessions itself yet.

`/mission-control:board` reads all of it and adds live PR state (`gh`) and, in Claude Desktop, linked session state. It changes nothing.

Want one session to run the whole project? Start it with `/mission-control:captain`: the same data as the board, plus worktrees and the next moves in order, and it stays in that role for the session.

Not yet: a live board (an Artifact that updates itself), and one board across projects (e.g. through the corteza backend `parking-lot` uses).

## Trackers

Tracker use is set **per mission**, in the brief's **Tracker** line, in your own words: "read the epic from <link>", "write a ticket for each assignment", "update statuses and link the PR when done". Without that line, the mission touches no tracker.

- `brief` can start from a ticket link and draft the **Acceptance conditions** from its acceptance criteria.
- `execute` lists the tickets it would create in the flight plan, and creates them only after you answer.
- `go-no-go` shows the exact status updates and links in the briefing, and posts them on "launch".

The plugin ships no integrations. It uses whatever connector the agent already has for the tool you name (an MCP server for Notion, Linear or Jira, or a CLI like `gh`). A write instruction in the brief is the permission for that mission, and every write is shown before it's posted. With no connector, reads fall back to you pasting the ticket, and writes become ready-to-paste drafts.

## Parking

`/mission-control:park "note"` saves an idea or question to `.mission-control/parked.md` in the project, not to a global file. The crew writes to the same parking lot. When a crew member hits a question the brief doesn't cover and it isn't risky, it **parks** the question instead of guessing, takes the most reversible option, records the assumption, and keeps going. A risky question (security, data, money, deploy, anything hard to reverse) stops the crew member instead.

Crew notes are tagged with the crew member and mission:

```text
- #3 · 2026-11-05 · [crew:engineer-1 · mission:2026-11-05-saved-carts] Should guest carts expire? — assumed: 30 days
```

`decisions` and `go-no-go` show the current mission's risky crew questions under "needs your call", and an open one blocks launch. Low-risk ones are accepted as assumed and listed. `/mission-control:parked crew` lists them on their own.

This parking lot is separate from the `parking-lot` plugin's. You can install both.

## Crew sessions

By default the crew runs as subagents in your session. For big assignments, or ones that touch areas other crew members are changing in parallel, the Captain can run a crew member as a separate agent session in its own git worktree:

- **Mission branch** `mc/<mission-id>`, in its own mission worktree at `../<repo>-mc-<mission-id>`.
- **Crew branch** `mc/<mission-id>--<crew-id>`, in a crew worktree at `../<repo>-mc-<mission-id>--<crew-id>`.
- In a mission that mixes the two, subagent crew members also work in the mission worktree, and the Captain commits their work on the mission branch, so there's one combined result.
- Crew branches merge into the mission branch inside the mission worktree. Your checkout is never switched. Your branch only changes on "launch".

Worktree sessions start with `crew-command` from `.mission-control/config.md`, run in the background in the crew's worktree. Any agent CLI works (`claude -p`, `codex exec`, Cursor's agent CLI). A working example for Claude Code, for a project tested with `npm test`:

```text
crew-command: claude -p --add-dir <main repo path> --allowedTools "Bash(npm test *),Bash(git add *),Bash(git commit *),Bash(PARKED_FILE=* bash *park.sh add *)" --permission-mode acceptEdits
```

A crew member needs to:

- **edit files** in its worktree: `--permission-mode acceptEdits` auto-approves edits, but not shell commands;
- **run Bash** for its tests (`npm test`), for git (`git add`, `git commit` on its own branch) and for `park.sh` (parking questions): `--allowedTools` allows exactly those commands. Swap in your project's own test command, and add any setup it needs (e.g. `Bash(npm install *)`);
- **write to the main repo's `.mission-control/`** for its report and parked questions: `--add-dir`.

`--add-dir` and `--allowedTools` take several values, so keep a single-value flag such as `--permission-mode acceptEdits` last: the Captain appends the prompt after the command, and a list flag at the end would swallow it. You can grant the same permissions in the project's Claude Code settings instead of flags. Which way, and how much to allow, is your call. Check the rule syntax against your agent CLI's docs.

**Permissions are your job.** The plugin runs `crew-command` exactly as written and never adds permission flags, least of all bypass flags. If a crew session fails on permissions, the Captain shows you the log and the exact command to run yourself. With no `crew-command` set, it prints the command for you to run in a new terminal and waits.

Worktree mode is off at `recommend` autonomy.

## Coming from no-surrender

mission-control replaces `no-surrender`. Uninstall it and install this:

```text
/plugin uninstall no-surrender@schmigui
/plugin install mission-control@schmigui
```

| no-surrender | mission-control |
| --- | --- |
| `/no-surrender:brief` | `/mission-control:brief` (now also takes a ticket or an `explore` direction, and has **Autonomy** and **Tracker** fields) |
| `/no-surrender:blindspots` | `/mission-control:blindspots` |
| `/no-surrender:evidence` | `/mission-control:evidence` |
| `/no-surrender:decisions` | `/mission-control:decisions` (now also lists parked crew questions) |
| `/no-surrender:quiz` | `/mission-control:quiz` |
| Stop guard hook | removed: use `/mission-control:evidence` and `/mission-control:decisions` when you want them |

## A typical mission

Fast lane (most tasks):

```text
/mission-control:brief "saved carts"            # brief + gaps to close; answer or "you decide"
/mission-control:execute                        # flight plan → "Tell me what's wrong." → go
... crew works, parks what it can't decide ...
/mission-control:verify                         # self-checks, fresh reviewer, gate checks
/mission-control:go-no-go                       # the briefing; answer the risky calls
launch                                          # the Captain acts up to the autonomy level
```

Full flow (big or fuzzy missions):

```text
/mission-control:explore "saved carts"          # what, why, and what not to build
/mission-control:brief                          # takes the direction as given, no re-asking
/mission-control:blindspots                     # every lens: guest carts? existing sessions?
/mission-control:execute                        # flight plan → "Tell me what's wrong." → go
... crew works, parks what it can't decide ...
/mission-control:verify                         # self-checks, fresh reviewer, final checks
/mission-control:go-no-go                       # the briefing; answer the open calls
launch                                          # the Captain acts up to the autonomy level; the record lands in docs/missions/<id>/
```

Not every task needs all of it. A one-line fix needs none of it, and a risky change may want `/mission-control:quiz` before launch. Match the depth to how costly being wrong would be.

## Why

The best way to get good work out of an agent is to tell it what you care about. When you don't, it fills the gaps for you, and confidently. With a crew, it fills them in parallel. These commands are built on the ideas in *Critical thinking when agents do the work*, and on the loop of brief → execute → verify → decide → ship:

- Form a hypothesis before you ask (if you have one).
- Define "verified" upfront, because afterward you'll rationalize any outcome.
- A green check proves one thing. Ask what it didn't prove.
- Read what the agent decided for you, not just what it produced.
- Parallelize only what's independent. Collisions cost more than parallelism saves.
- A question the agent can't answer belongs to you. Park it, don't guess it.
- If you can't explain it, even with the agent's help, you've surrendered it.

## Evals

Behavior tests live in [`evals/`](evals), run with `claude plugin eval`.

## License

MIT
