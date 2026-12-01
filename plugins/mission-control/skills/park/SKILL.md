---
name: park
description: Use when the user says to park, shelve or save an idea or question for later ("park this", "later"). Parks it without derailing current work.
argument-hint: "\"the idea/question/thought\""
---

Park this note: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: the parking lot is project-local (`.mission-control/parked.md`) and is only ever written through `park.sh`.

This must cost the user nothing. Do NOT answer, discuss, or comment on the note. Do NOT interrupt or change the current task.

If $ARGUMENTS is empty, reply `nothing to park — usage: /mission-control:park "note"` and stop.

Otherwise run this one command, with the note verbatim between the heredoc markers. Do not read `.mission-control/parked.md` first. The script assigns the ID under a lock and appends the line.

```bash
bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" add <<'PARKED_NOTE'
<note verbatim>
PARKED_NOTE
```

Reply with exactly the script's output (`parked #N`), then resume whatever you were doing before (if mid-task, continue it). If the script fails, reply with its error and resume. Never edit the parked file yourself.
