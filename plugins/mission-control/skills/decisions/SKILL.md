---
name: decisions
description: List every decision and assumption the agent made that the user never specified (defaults, scope cuts, reinterpretations, invented values), plus the parked crew questions of the current mission, flagging the ones that need the user's call.
argument-hint: "[scope — defaults to this session's work]"
---

List the decisions behind: $ARGUMENTS (if empty, all work done in this session, and the current mission if there is one)

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: batch questions (all open ones in one message, numbered, most important first); risky choices (security, data, money, deploy, public APIs, anything hard to reverse) are never guessed silently and need the user's call, unless they already handed them over with "you decide" (conventions section 11).

Over a long session you make many small choices for the user. A summary that says "everything went well" hides them. Your job is to expose every choice the user didn't explicitly make, especially the places where you or the crew filled a gap by guessing.

## 0. Find the current mission

List the missions with `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --missions` (it works from inside a worktree and creates nothing): one mission folder per line, in the main repo `<root>`: `<root>/<records-dir>/<id>` (`records-dir:` in `.mission-control/config.md`, default `docs/missions`), or `<root>/.mission-control/missions/<id>` for a mission from before records moved into the repo. Nothing printed means no mission. Never glob for `state.md` or use `git rev-parse --show-toplevel` for this: inside a worktree it gives the worktree. Read each folder's `state.md`; the mission's files are in its folder, `<mf>`. The current mission is the most recent one whose `status:` isn't `launched` or `aborted`. If more than one qualifies, ask which (one question, naming each by id and title) and stop. If there's none, skip the mission parts below.

In a mission, read its `state.md` (`mode`, `base`, the paths under `## Pre-existing changes`, and the open `- [ ]` items under `## Needs your call`) and `brief.md`, and list the crew's parked questions for it:

```bash
bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" list --mission <mission-id> --crew-only
```

It prints one line per question, `- #N · <date> · [crew:<crew-id> · mission:<id>] <question> — assumed: <assumption>`, or `nothing parked`. Each is a gap a crew member hit, decided by taking the most reversible option, and kept going on.

## 1. Collect

Go through the conversation, the diff (`git diff`, plus `git diff --staged` and new files when in a repo; in a mission, from its `base:` commit: `git -C "<root>" diff <base>` in subagent mode, leaving out the `## Pre-existing changes` files and the mission's own record folder, or `git -C "<mission worktree>" diff <base>` in worktree or mixed mode), and any files you produced. Collect everything in these categories:

- **Invented:** values, names, config, endpoints, limits, copy, or behavior you made up because nothing specified them. **These matter most.** Be honest about them.
- **Defaults:** timeouts, sizes, sort orders, error handling, permissions, and anything else you picked a value for.
- **Interpretations:** where the request was ambiguous, or two requirements clashed, and you chose a reading.
- **Scope:** what you left out, deferred, simplified, or stubbed.
- **Approach:** design choices where a reasonable alternative existed.
- **Dependencies:** libraries, services, or APIs you added or relied on.
- **Assumptions:** facts about the system, environment, or users that you took as true without checking.
- **Crew questions:** every parked crew question of the current mission. A risky one needs the user's call; a low-risk one is listed under FYI as `accepted (low risk)` with the crew's assumption.

- **Handed over:** the `Agent` lines in the brief, choices the user gave you with "you decide". They're settled: list them under FYI as `you delegated this`, with the choice and why, never as needing a call. If the work departed from one, say so.

Leave out choices the user stated explicitly, and anything else already in the brief.

## 2. Report

Put **needs your call** first, then **FYI**. A decision needs the user's call only if it falls under the brief's **Ask me** and wasn't asked, or is risky: touches security, data, money, deploy, public APIs, or is hard to reverse (an invented value in one of those areas included). One the user already handed over (an `Agent` line) never does. Everything else, low-risk crew questions included, goes under **FYI** with its assumption: it's accepted unless the user objects. Open `- [ ]` items already in `state.md` are listed there too, as they stand.

```markdown
## Decisions: <short title>

### Needs your call
1. **<the decision in one line>** · <category> · `file:line`
   Why I chose it: <reason, or "guess — nothing specified">
   Alternative: <the most plausible other option>
   Undo cost: <easy | moderate | hard>
2. **Crew #N: <the question>** · crew question · <crew-id>
   Assumed: <the crew's assumption, verbatim>
   Alternative: <the most plausible other answer>
   Undo cost: <easy | moderate | hard>

### FYI
- **<decision>** · <category> · `file:line` · <why, in a few words>
```

Report every decision you found, without trimming the list to look tidy. If a category is empty, leave it out.

**Record them in the mission.** If there is a current mission, add each new "needs your call" item to `state.md` under `## Needs your call`, one line each, keeping every other line: `- [ ] <item> · crew #N` for a crew question, `- [ ] <item> · decisions` for the rest. Don't duplicate an item already there. Write the whole updated file with Bash (a heredoc).

## 3. Close the loop

Ask: `Confirm or change the "needs your call" items: what's wrong?` The user may answer several at once, in any order, and skip the rest. Apply any changes the user asks for. As each item is answered:
- in `state.md`, mark it `- [x] <item> · <source> → <the user's answer>`; for "you decide", choose, mark it `→ you decide: <choice>`, and add the `Agent` line to `brief.md`;
- a crew question: also remove it from the parking lot, `bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" remove <N>`. If the answer differs from the crew's assumption, the work needs changing: say which files, and offer to change them (or, in a mission, to send it back through `/mission-control:execute`).

For confirmed decisions that reflect a lasting preference, offer to record them (in CLAUDE.md, a test, or the brief) so they aren't guessed again.
