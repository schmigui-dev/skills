---
name: start
description: Use when the user wants to start working on a task in a fresh worktree ("start X", "new worktree for X", "arrancá X en un worktree"). Creates a branch from the up-to-date default branch in its own git worktree, leaves a task note the Captain can see, runs the project's setup, and says where to work. No brief, no crew: for a single self-contained task. Big or risky work goes to /mission-control:brief instead.
argument-hint: "\"what you want to work on\" [branch-name]"
---

Arguments: $ARGUMENTS

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: stop on risky gaps; evidence over claims (report the commands' real output); terse by default.

The fast way into work: one task, one branch, one worktree. No playback, no questions unless something is risky or missing.

## 1. Task and branch

- The task is $ARGUMENTS without a trailing branch name. No task: ask `what are you starting?` and stop.
- **Too big for this?** If the task is clearly several pieces of work, risky (security, data, money, deploy, public APIs) or vague, say so in one line and offer `/mission-control:brief` instead. Start anyway if the user said to.
- **Branch name**: the one the user gave, if any, else make one: a short kebab-case slug of the task (2 to 4 words). If the repo's branches use type prefixes (`git -C "<root>" branch -a --format='%(refname:short)' | head -50`: most look like `feat/…`, `fix/…`, `docs/…`), add the fitting one. Follow the project's own branch rules if CLAUDE.md or CONTRIBUTING.md has any.

## 2. Create the worktree

1. `<root>`: the parent of the path `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --find` prints (the main checkout, also from inside a worktree).
2. If the repo has a remote: `git -C "<root>" fetch --prune origin`, so the branch starts from the current default branch, not a stale local one.
3. Create it:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/../../scripts/fleet.sh" new "<root>" "<branch>"
   ```

   It cuts `<branch>` from the default branch (`origin/HEAD`, else `origin/main`, `main`, `master`) into `<parent>/<repo>-<branch, / as ->`, prints that path (below, `<wt>`) and never touches the user's checkout. It refuses if the branch exists locally or on origin, or the path exists: then add `-2` (or the next free number) to the branch and try once more, and say so.

   The user's uncommitted work in the main checkout is not carried over. If `git -C "<root>" status --porcelain` shows any, say so in one line.

## 3. Task note

Write `<root>/.mission-control/tasks/<branch, / as ->.md` (run `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh"` first so `.mission-control/` exists and stays gitignored), with a Bash heredoc:

```markdown
# Task: <the task, in the user's words>

started: <YYYY-MM-DD>
branch: <branch>
worktree: <wt>
base: <base and its short sha>
session: <session id if known, else ->
```

`/mission-control:captain` reads these to name worktrees by task. A mission never uses this folder: its record stays in `docs/missions/`.

## 4. Set up

- **Dependencies**: if the project documents an install step (README, CONTRIBUTING, CLAUDE.md) or has an obvious one (a lockfile: `pnpm-lock.yaml` → `pnpm install`, `package-lock.json` → `npm ci`, `uv.lock` → `uv sync`…), run it in `<wt>`. Report pass or fail in one line; a failure doesn't undo the worktree.
- **Local config and secrets**: list gitignored config files in `<root>` that `<wt>` lacks (`.env*`, `.dev.vars*`, `*.local.*` and the like, at the top level and next to each package manifest). Don't copy them unasked: name them and ask once whether to copy them. They may hold secrets.

## 5. Where to work

Say which applies, in one line:

- **This session is the Captain** (`/mission-control:captain` is active): don't work here. In Claude Desktop, start a new session in `<wt>` with a short brief (the task, what done means, the project's checks, and the two rules of section 7, in a sentence) and put its id in the task note's `session:` line; elsewhere, print `cd "<wt>" && claude`.
- **Otherwise**: if the host can move this session into an existing folder or worktree, offer it; else work here on `<wt>` with absolute paths (never edit files in `<root>`), or the user opens a new session there with `cd "<wt>" && claude`.

## 6. Report

```markdown
Started **<branch>** · `<wt>`
- base: origin/main @ <sha>
- setup: pnpm install ✓
- not copied: .dev.vars (copy it?)
- working: here / new session <id> / `cd "<wt>" && claude`
```

When the work is done, the project's normal flow takes over (commit, PR). `/mission-control:close` removes the worktree once its PR is merged (`/mission-control:captain cleanup` for several at once).

## 7. While working (whoever does the task)

Two quiet hints, so the user knows the way up exists. Each at most once, one line, never blocking, never repeated:

- **It grew.** When the task turns out bigger or riskier than a quick task (it touches auth, permissions, payments, data or migrations, a public API, a deploy, or it splits into several independent parts), say it in one line when you notice, and keep going unless the user stops you: `Heads-up: this now touches <what>. To stop and plan it: /mission-control:brief`.
- **It assumed.** At the end, if you made choices the user didn't ask for (invented values, defaults, cases left out), one line: `I assumed <N> things: /mission-control:decisions`. Nothing assumed: say nothing.

In the user's language. No other mission-control suggestions during the task.
