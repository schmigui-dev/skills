---
name: task
description: Take one standalone task from goal to verified work, in its own new worktree. Agrees the scope, definition of done and gaps in a short guided conversation, flags product decisions the task would change, then builds and verifies.
disable-model-invocation: true
argument-hint: "[the goal of the task]"
---

Start a task: $ARGUMENTS

One task, one goal, one worktree. Agree on what "done" means, build it, prove it.

## How to talk

- One step at a time, always with your suggestion. The user accepts, edits or adds.
- Skip whatever they already answered. Never ask what the code or docs can tell you.
- Keep messages short, and use the user's language.
- **Small task** (a fix or tweak with an obvious result): put steps 3 to 6 in one short message with a single go-ahead.

## 1. Goal

If the goal is missing, ask for it and stop. If it holds several independent goals, say so, suggest which to do first, and continue with the one they pick.

## 2. New worktree

Every task starts in a new worktree, before you read or change anything:

1. Fetch, and find the default branch (`origin/HEAD`, usually `main`).
2. Create a worktree on a new branch from the **latest remote default branch**, named after the goal (`feat/export-csv`). Use the harness's worktree tool if there is one (such as `EnterWorktree`), else `git worktree add --no-track -b <branch> .claude/worktrees/<name> origin/<default>`. Check that it starts from that latest commit. If the worktree folder shows as untracked in the original checkout, add it to `.git/info/exclude`.
3. Work only there. Install dependencies if the project needs them.

- Uncommitted changes in the original checkout stay there. If the task seems to need them, ask.
- If the session was just opened in a fresh worktree of its own (clean, no commits beyond the default branch), use that one.
- With no remote, branch from the local default branch. If this isn't a git repo, or has no commits, say so and suggest `/groundwork:kickoff`.

Say which branch you're on, in one line.

## 3. Read, then suggest the scope

Read `AGENTS.md`, `VISION.md`, the relevant `docs/rules/`, the decisions with `status: active` in `docs/decisions/`, and the code involved. If some don't exist, carry on without them.

Then suggest:

- **Goal**: one line, with the input and the expected output
- **In scope**
- **Not in scope**: what someone might wrongly assume is included

## 4. Definition of done

Suggest a short list of results someone can observe, each with how it will be verified: a command, a test, or a check in the running app. Include the empty and error cases that matter. Mark what only the user can check as `you check`.

## 5. Gaps

Raise only the questions that would change the result, each with a suggested way to close it. If there are none, skip this step. Never settle silently anything that touches security, money, real data or something hard to undo.

## 6. Decisions

Compare the task with the active decisions.

- **It changes one**: say which, what it says now and what it would become, and ask whether to accept.
  - Yes: the new decision supersedes the old one.
  - No: adjust the task to fit the current decision, and show what changed.
- **It makes a product choice that no decision covers**: offer to record it. Skip technical choices (those belong in `docs/rules/`) and small details.

Write no decision the user hasn't accepted.

## 7. Go-ahead

Show the final task on one screen: goal, in scope, not in scope, done when (with how to verify), and decisions to add or supersede. Ask for a go-ahead, and build nothing before it. Don't save it as a file.

## 8. Build

Follow the project's rules and stay in scope. Note unrelated problems for the report instead of fixing them. If something turns out to contradict the agreed task or an active decision, stop and ask.

Write the accepted decisions in the same change as the code, in the format of `docs/decisions/README.md` (if it's missing: frontmatter with `status: active`, then a title, date, decision and why). Take the next free number. When superseding:

- New file: `status: active` and `supersedes: 0002`. Restate whatever still holds from the old one.
- Old file: change only its status, to `superseded by 0007`.

## 9. Verify

Run every check in the definition of done, plus the project's own tests and checks. For anything with an interface, use the running app too. Fix what fails and run it again. Never drop or weaken a check to make it pass.

## 10. Report

Go through the definition of done line by line: passed, failed, or `you check`, with the evidence. Then the decisions added or superseded, and anything you noticed but left alone.

Ask whether to commit, push and open a PR. The PR description carries the goal, scope and definition of done. Before committing a decision, fetch again: if another branch has taken its number, renumber yours and every reference to it.

Leave the worktree in place until the work is merged or the user drops the task. Then offer to remove it, and never remove one with uncommitted or unmerged work without a clear yes.
