---
name: brief
description: Mission-control fast lane. Use only when the user explicitly asks for a brief ("make a brief", "brief this", "write a mission brief", /brief), or after an approved explore direction. Drafts goal, constraints, out of scope, acceptance conditions and decisions, finds the gaps, and closes them with the user before execution: each gap is answered by the user or handed to the agent with "you decide". Accepts an idea, an explore direction, or a ticket link or path.
argument-hint: "\"what you want done\" | <ticket link or path>"
---

Build a brief for: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md` (the brief's format and the rules for gaps are section 11). This skill relies on: playback marks inferences `(my guess)` and ends with "Tell me what's wrong." (never "looks good?", "ok?", "shall I proceed?"); batch questions (all open ones in one message, numbered, most important first); risky gaps (security, data, money, deploy, public APIs, anything hard to reverse) are never guessed silently: the user answers them or says "you decide"; terse by default (after the first playback, show only what changed).

The brief is the contract for this task: what to build, how we'll know it works, and who decides what. This is the **fast lane**: one playback with the draft and every gap at once, so the user can answer in one reply. For a big or fuzzy idea, the full flow still exists: `/mission-control:explore` → this → `/mission-control:blindspots` (every lens, deeper).

## 1. Draft from what you already know

If $ARGUMENTS is empty and the conversation holds no `/mission-control:explore` direction, ask `what do you want done?` and stop until they answer.

Work out what kind of input you got:

- **An explore direction** (from the conversation, or pasted): its Build / Why / Don't build map to **Goal** and **Out of scope**. Anything the direction or the explore conversation already settled goes in as given: **never ask it again**.
- **A ticket link or id**: read it through whatever connector you have for that tool (an MCP server, or a CLI such as `gh`). Its acceptance criteria become **Acceptance conditions**, the description **Goal**, and unanswered comments become gaps.
- **A local file path**: read the file directly and treat it as the ticket.
- **A ticket you can't reach** (no connector, or it fails): ask the user to paste the ticket text, then continue.
- **A research question** from `/mission-control:explore` ("research it?"): the question is the Goal, **Deliverable** is `findings`.
- **Findings** from an earlier findings mission (its `findings.md`, usually after the outcome **adopt**): its Answer, Options and Recommendation feed **Goal** and **Constraints**, its Unknowns become gaps, and **Deliverable** is `code`.
- **Plain words**: the task as the user stated it.

Read whatever other context is cheap and relevant (the conversation, the files the task touches, CLAUDE.md, the project's test/lint/typecheck scripts) so you don't ask what you could look up. Draft every field you can fill honestly; mark inferences `(my guess)`.

## 2. Find the gaps

Look it up before you ask: a gap is only something the code, docs, ticket and conversation don't answer. Check the draft field by field:

- **Goal:** who is it for, and why now?
- **Constraints:** which formats, limits or existing behavior must hold?
- **Out of scope:** what might someone assume is included?
- **Acceptance conditions:** can each one be proved? What happens on empty, error and edge cases?
- **Decisions:** which choices would the user want to make themselves?
- **Risks:** the lenses in `${CLAUDE_SKILL_DIR}/../blindspots/SKILL.md` (section 2), against the code the task touches. Keep only risks specific to this project.

Sort what you find:

- **Blocking:** a wrong guess would be risky, or would change what the user gets in a way that's costly to redo. Marked `[blocks]`.
- **Worth asking:** the user may care, but a wrong guess is cheap to change later, even if it changes what they get. When in doubt between the two and it isn't risky, it doesn't block.
- **Too small to ask:** decide it. If the user would notice it, list it under **Decisions** as an **Agent** line.

Ask at most about 5 per round, blocking ones first. Blocking gaps that don't fit wait for the next round and still count in the ready line; never drop one. A small, clear task may have no gaps: say `none`, don't invent any.

## 3. Show it, with every gap at once

```markdown
## Brief: <short title>

**Goal:** <the outcome, who it's for, and why>
**Constraints:** <formats, stack, conventions, deadlines, things that must not change>
**Out of scope:** <what not to touch or build>

**Acceptance conditions**
1. <concrete, observable result> → `<exact command, or scripted browser check>`
2. <result only a real client, prod or a human can confirm> → manual
3. Nothing else breaks → `<the project's tests, lint, typecheck, build>`

**Decisions**
- Up to you: <what the agent may choose freely>
- Ask me: <what the agent must bring to the user first>
- You: <a gap the user answered> → <their answer>
- Agent: <a choice the agent made> → <the choice>. Why: <one line>

**Gaps to close**
1. [blocks] <question> → I'd <suggested answer>
2. <question> → I'd <suggested answer>

Ready to execute: <yes | no, N blocking gaps>
Answer, or say "you decide" for any of them.
```

Rules for the fields:
- **Always show** Goal, Constraints, Out of scope, Acceptance conditions, Decisions and the ready line. An empty one is written `none`. Leave out the `You` and `Agent` lines until there are some, and write `**Gaps to close:** none` (without the "Answer, or say…" line) when nothing is open.
- **Acceptance conditions:** every condition says how it's proved. The ones with a check that runs here are the **gate checks**: `/mission-control:verify` runs them and the verdict comes from them. The `manual` ones go into the PR as a checklist and never block the verdict. A check that needs something this session can't run (a real client, a device, prod, a human eye) is `manual`. A test that doesn't exist yet is written as `new test: <what it covers>`.
- **Decisions** are in the user's voice: "you" in `Up to you` is the agent, "me" in `Ask me` is the user. Draft both lines from what the user said, else `(my guess)`. Risky choices are always "ask me", listed or not.
- **What the user cares about, or their hypothesis,** if they said it: put it, in their words, under Goal, Constraints or an acceptance condition. Don't ask for it.
- **Optional lines,** right after Out of scope, only when they apply: `**Deliverable:** findings` (`code` is the default), `**Autonomy:** <level>` (when the user set it for this task), `**Tracker:** <what to read or write where, in the user's words>`. A missing Autonomy line means `autonomy:` in `.mission-control/config.md`, then `commit`. The **Tracker** line is the only permission to write to a tracker: no line, no writes.
- **A findings brief** (research, discovery, "is X possible", "compare A and B", "why does Y happen"): the acceptance conditions are the questions to answer, each `→ answered with a source a fresh reviewer re-opened, or listed as unknown` (conventions section 10). Look for gaps in the research itself (stale sources, access to data), not code risks.

Rules for the gaps:
- **One numbered list,** each gap with your suggested answer. No question anywhere else in the reply.
- **The user never has to know the answer.** For each gap they can:
  - **answer it:** it becomes a `You` line, or goes into the field it belongs to;
  - **say "you decide"** (for one gap, or "you decide the rest", "just guess the rest", "use your suggestions"): you design it. Pick an option and record it as an `Agent` line with why. For a risky gap, pick the safest option that's easiest to undo. If it needs a fact rather than a preference, look the fact up first; if that takes real digging, plan it as the mission's first assignment and say so. If only the user or their company can know it (e.g. which sign-in system they use), build a replaceable connection point with a safe default, and say what still has to be connected;
  - **skip it:** a non-blocking gap counts as "you decide". A blocking one is asked once more; skipped again, it stays open and the brief isn't ready.
- **"You decide" covers design, not permission to act.** Deleting real data, spending money, deploying to production or sending something to other people still needs an explicit yes when the moment comes.
- **Ready to execute** is `yes` when no blocking gap is open: each was answered or handed over.

End with `Tell me what's wrong or missing.` A reply like "fine" or "go" approves the brief and hands you the non-blocking gaps. With blocking gaps open, it approves the rest: ask only those once more. Never assume approval.

**Later turns are short:** show only the fields that changed, the new `You` and `Agent` lines, the gaps still open (keeping their original numbers; new ones continue the count), the ready line and the closing lines. Ask again only about blocking gaps still open and gaps the answers opened; never re-ask a closed one. The user can veto any `Agent` line. When "you decide" closes the last blocking gap, show the new `Agent` lines and offer the next step (section 5) in that same reply: "go" then accepts them and starts.

## 4. Follow the brief while you work

Once approved, keep to it for the rest of the task:

- A choice under **Ask me**, or one the brief doesn't cover that's risky: **stop and ask**. Never invent an answer for these. A gap the user handed over is covered: follow its `Agent` line.
- Smaller choices: decide, keep going, and record them for `/mission-control:decisions`.
- An answer that belongs to the human but isn't risky enough to stop for: park it and keep going:

  ```bash
  bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" add <<'PARKED_NOTE'
  <the question>
  PARKED_NOTE
  ```
- If the work starts to contradict the brief (scope creep, a different approach, an assumption turning out false), say so before continuing.
- When finished, check against the **Acceptance conditions**, and suggest `/mission-control:evidence`.

## 5. Offer to launch

Once the brief says `Ready to execute: yes`, offer `/mission-control:execute` with it, in one line. While a blocking gap is open, don't offer it. Don't start the work before the user approves. If the task is small enough to do directly, say so and do it, still following section 4.

Don't save the brief to a file unless the user asks. On a mission, `/mission-control:execute` saves it as the mission record's `brief.md`, in the project repo at `<records-dir>/<id>/brief.md` (`records-dir:` in `.mission-control/config.md`, default `docs/missions`), and it's committed with the mission's PR for teammates to read. The saved copy has the final fields and every `You` and `Agent` line. So write it to stand on its own: plain words, no references to this conversation.
