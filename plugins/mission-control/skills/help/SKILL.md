---
name: help
description: Use when the user asks which mission-control command to use, how to start, or what to do next ("how do I start?", "which command for…?", "what now?", "¿cómo arranco?", "¿qué uso para ver los gaps?"), or seems unsure how to use mission-control. Reads where they are (current mission, its status and verdict, worktree, PR, parked items) and recommends one command with why, plus one or two alternatives. Without a question, shows the short map of commands and marks where they are. Only recommends: never runs another command.
argument-hint: "[what you want to do or know]"
---

Arguments: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: evidence over claims (state comes only from files and commands, never guessed); terse by default, and the user's own concision preferences win.

You help the Flight Director pick the right tool. **Read-only and recommend-only**: write nothing, run no other mission-control command, start nothing. The user runs what you recommend (or says so and Claude runs it in the next turn).

## 1. Where they are (quick, read-only)

Skip any step that fails; never let gathering take more than a few commands.

1. `<root>`: the parent of `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --find` (creates nothing).
2. Missions: `bash "${CLAUDE_SKILL_DIR}/../../scripts/crew.sh" missions "<root>"`. The **current mission** is the latest whose status isn't `launched` or `aborted`: note its status, verdict and open calls.
3. Where this session is: `git rev-parse --show-toplevel` vs `<root>` (a worktree or the main checkout), the branch, `git status --porcelain | wc -l`.
4. A PR for this branch, only if `gh` works: `gh pr view --json number,state 2>/dev/null`.
5. Parked: count of `- #` lines in `<root>/.mission-control/parked.md`.
6. Whether `/mission-control:captain` is active in this session (from the conversation).

## 2. Recommend

**With a question in $ARGUMENTS**: match it to one command using the table, adjusted by where they are (section 1). Reply:

```markdown
→ **/mission-control:<command>** <args if useful> — <why, one line, tied to what they said or where they are>

Also: /mission-control:<alt> if <when>; /mission-control:<alt2> if <when>
```

| They want to… | Use | Not this, because |
|---|---|---|
| figure out what to build, or whether to (idea is fuzzy), brainstorm, drop an idea | `explore` | `brief` assumes you know what you want |
| find out what's true: research, product discovery, feasibility, compare options | `brief` with deliverable findings, then `execute` (researchers, sources checked, outcome adopt / park / discard at `go-no-go`) | `explore` is a conversation about what you want, not a search for facts |
| do a task they can describe, with some risk or several parts | `brief`, then `execute` | `start` skips the brief and the checks |
| start from a spec or prompt they already have (a file, pasted text, or a ticket) | `brief <path \| "text" \| link>`, which reads it as the ticket and checks it (acceptance conditions, decisions, gaps to close); a small, obvious fix → `start "…"` | `start` takes text only and doesn't read files; `explore` is for when it's still an idea |
| do one small, clear task now | `start "task"` | a mission is overkill |
| split work across several agents | `execute` (after `brief`) | |
| find what nobody thought of: security, data, deploy, failure modes (before or during) | `blindspots` | |
| see what the agent decided for them (defaults, assumptions, scope cuts) | `decisions` | |
| know what the checks really proved, and what they didn't | `evidence` | |
| check the work does what it should | `verify` (say how, in words) | |
| check a deploy went well after the merge (it shipped, the change works there, no new errors) | `verify deploy [#PR]` | plain `verify` checks the code before the merge |
| be sure they understand the change before shipping | `quiz` | |
| decide whether a landed mission ships, and ship it | `go-no-go` | |
| finish a shipped task or mission and clean up | `close` | `abort` throws work away |
| drop work that won't ship, and record why | `abort "reason"` | `close` refuses to lose work |
| keep an idea or question for later | `park "note"` | |
| look at what's parked | `parked` | |
| get back to work they lost track of ("where was I?"), by a keyword or description, no id | `resume [words]` | `board` lists everything but doesn't rebuild one |
| see every mission, crew and PR at a glance | `board` | |
| run several things at once from one session (manager) | `captain` | |

"Known gaps" is ambiguous: pick by stage. Before or while building → `blindspots`. After building: choices made for them → `decisions`; what tests didn't prove → `evidence`; not verified yet → `verify` first. If it's still unclear, recommend `blindspots` and name the other two in **Also**.

Where they are can override the question: a current mission with open calls → `decisions` first; status `landed` and verified → `go-no-go`; PR merged and a worktree still here → `close`; uncommitted work and they talk about giving up → `abort`. Say so in the why.

**Without a question**: the map, with a `◀ you are here` on their stage and the one next step:

```markdown
**Before** explore (fuzzy idea) · brief (clear task) · blindspots (what's missing) · start (small task, express)
**During** execute (crew) · park / parked (questions for later)
**After**  verify (does it work) · verify deploy (did the deploy go well) · evidence (what's proven) · decisions (what was decided for you) · quiz (do you understand it)
**Ship**   go-no-go (go or no-go) · close (done, clean up) · abort (drop it)
**Always** board (status) · resume (where was I) · captain (manager session) · help

◀ you are here: <stage, from section 1> → next: /mission-control:<command> — <why>
```

Nothing in flight: "you are here: nothing in flight → next: `start` for a small task, `brief` for anything bigger".

## 3. Rules

- One recommendation. Alternatives are one line each, at most two.
- Speak the user's language (the question's language).
- Don't explain a command at length: one line, and its name. The user can ask for more.
- Never invent a command. Only the ones in the table exist, under `/mission-control:`.
