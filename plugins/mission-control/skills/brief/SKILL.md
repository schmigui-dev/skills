---
name: brief
description: Mission-control fast lane. Use only when the user explicitly asks for a brief ("make a brief", "brief this", "write a mission brief", /brief), or after an approved explore direction. In one playback it drafts the brief (scope, done, gate checks and manual checks), lists the risky blind spots, and asks every open question in one numbered batch. Accepts an idea, an explore direction, or a ticket link or path.
argument-hint: "\"what you want done\" | <ticket link or path>"
---

Build a brief for: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: playback marks inferences `(my guess)` and ends with "Tell me what's wrong." (never "looks good?", "ok?", "shall I proceed?"); batch questions (all open ones in one message, numbered, most important first; the user may skip some); stop and ask on risky gaps (security, data, money, deploy, public APIs, anything hard to reverse); terse by default (after the first playback, show only what changed).

The brief is the contract for this task. This is the **fast lane**: one playback with the draft brief, the risky blind spots, and every open question at once, so the user answers in one reply. For a big or fuzzy idea, the full flow still exists: `/mission-control:explore` → this → `/mission-control:blindspots` (every lens, deeper).

## 1. Draft from what you already know

If $ARGUMENTS is empty and the conversation holds no `/mission-control:explore` direction, ask `what do you want done?` and stop until they answer.

Work out what kind of input you got:

- **An explore direction** (from the conversation, or pasted): its Build / Why / Don't build map to Goal / why and Out of scope. Anything the direction or the explore conversation already settled goes in as given: **never ask it again**.
- **A ticket link or id**: read it through whatever connector you have for that tool (an MCP server, or a CLI such as `gh`). Acceptance criteria go into **Done means** and the checks, the description into **Goal / why**, and unanswered comments into the questions.
- **A local file path**: read the file directly and treat it as the ticket.
- **A ticket you can't reach** (no connector, or it fails): ask the user to paste the ticket text, then continue.
- **A research question** from `/mission-control:explore` ("research it?"): the question is the Goal, **Deliverable** is `findings`.
- **Findings** from an earlier findings mission (its `findings.md`, usually after the outcome **adopt**): its Answer, Options and Recommendation feed Goal / why and Constraints, its Unknowns become questions, and **Deliverable** is `code`.
- **Plain words**: the task as the user stated it.

Read whatever other context is cheap and relevant (the conversation, the files the task touches, CLAUDE.md, the project's test/lint/typecheck scripts) so you don't ask what you could look up. Draft every field you can fill honestly; mark inferences `(my guess)`.

## 2. Quick blind-spot sweep

Sweep the lenses in `${CLAUDE_SKILL_DIR}/../blindspots/SKILL.md` (section 2) against the code the task touches. Keep only **risky** ones specific to this project (security, data, money, deploy, public APIs, anything hard to reverse), at most 5. Each becomes a question in the batch. Low-risk gaps: decide them, mark `(my guess)`, don't ask. On a trivial task, skip the sweep and say so in one line.

## 3. Show it, with every question at once

```markdown
## Brief: <short title>

**Goal / why:** <the outcome and why it matters now>
**Who it's for:** <users, readers, or maintainers affected>
**Constraints:** <stack, conventions, deadlines, things that must not change>
**Autonomy:** <recommend|commit|push|merge|deploy, or "blank (config/default)">
**Tracker:** <what to read/write where, in the user's words, or "blank (no tracker)">
**Deliverable:** <code (a PR) | findings (a document, no code)>
**Out of scope:** <what not to touch or build>
**Done means:** <concrete, observable end state>
**Verified means:**
- **Gate checks** (run in this session; the verdict comes from these): <exact commands: tests, lint, typecheck, build, scripted browser checks>
- **Post-merge / manual checks** (need a real client, prod, or a human; go into the PR as a checklist, never block the verdict): <list, or "none">
**What I care about** *(optional)*: <only if the user said it>
**My hypothesis** *(optional)*: <only if the user said it>

### Risky blind spots
1. **<lens>: <the risk in one line>** · why here: <file:line or config>

### Questions
1. <most important open question; risky ones first>
2. ...
Optional: what you care about most, or your hypothesis, if you have one.
```

Rules:
- **All open questions go in that one numbered list.** No question elsewhere in the reply, no example answers. The user can answer some and skip the rest. A skipped question that's not risky: decide it, mark `(my guess)`, move on. A skipped risky one stays in **Questions** (never guessed).
- **What I care about** and **My hypothesis** are optional: offered once (the "Optional:" line), only on the first playback, never required, never re-asked, never a "needs your call" item, never a gate. If the user already gave them, put them in verbatim and drop the Optional line. If not given, omit the two lines.
- **Verified means** always has both parts. A check that needs something this session can't run (a real Claude Code client, a device, prod, a human eye) is a post-merge/manual check, not a gate check. A field left empty is written `none`.
- **Deliverable** is `code` unless the task is to find something out (research, discovery, "is X possible", "compare A and B", "why does Y happen") rather than change something: then `findings` `(my guess)`. For `findings`, **Done means** lists the questions to answer, and **Verified means** gate checks are: every claim cites a source a fresh reviewer re-opened, and every question is answered or listed as unknown (conventions section 10). Skip the blind-spot sweep for code risks; keep the ones about the research itself (sources that may be stale, access to data).
- **Autonomy** and **Tracker** always show as lines, filled only with what the user said. Precedence for autonomy: this field, then `autonomy:` in `.mission-control/config.md`, then `commit`. **Tracker** is the only permission to write to a tracker.
- If the user said "just guess the rest", guess every non-risky field `(my guess)`; risky gaps still stay as questions.

End with `Tell me what's wrong or missing.` A reply like "fine" or "go" counts as approval; answers to some questions plus "go" also count (the rest are guessed or, if risky, stay open). Never assume approval.

**Later turns are short:** show only the fields that changed and the questions still open, not the whole brief again (unless the user asks for it).

## 4. Follow the brief while you work

Once approved, keep to it for the rest of the task:

- A choice the brief doesn't cover **and** that's risky: **stop and ask**. Never invent an answer for these.
- Smaller choices: decide, keep going, and record them for `/mission-control:decisions`.
- An answer that belongs to the human but isn't risky enough to stop for: park it and keep going:

  ```bash
  bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" add <<'PARKED_NOTE'
  <the question>
  PARKED_NOTE
  ```
- If the work starts to contradict the brief (scope creep, a different approach, an assumption turning out false), say so before continuing.
- When finished, check against **Done means** and the gate checks, and suggest `/mission-control:evidence`.

## 5. Offer to launch

After approval, offer `/mission-control:execute` with this brief, in one line. If the task is small enough to do directly, say so and do it, still following section 4.

Don't save the brief to a file unless the user asks. On a mission, `/mission-control:execute` saves it as the mission record's `brief.md`, in the project repo at `<records-dir>/<id>/brief.md` (`records-dir:` in `.mission-control/config.md`, default `docs/missions`), and it's committed with the mission's PR for teammates to read. So write it to stand on its own: plain words, no references to this conversation.
