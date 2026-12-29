# groundwork

Start projects and tasks the same way every time: a short guided conversation, then work that is proven to run.

The agent asks one thing at a time and always suggests an answer. You accept, edit or add.

## Install

```text
/plugin marketplace add schmigui-dev/skills
/plugin install groundwork@schmigui
```

## Usage

| Command | Does |
|---|---|
| `/groundwork:kickoff <project>` | Once per project. Agrees the vision, tech stack, technical rules and GitHub repo, then creates the docs and a bare app that starts. No features. |
| `/groundwork:task <goal>` | Once per task. Opens a new worktree, agrees the scope and definition of done, closes gaps, checks product decisions, then builds and verifies. |

## What kickoff creates

```text
AGENTS.md           very light: commands and where the docs live
CLAUDE.md           imports AGENTS.md
VISION.md           what the product is, for whom and why
docs/rules/         technical rules, including the stack
docs/decisions/     product decisions, empty at first
<bare app>
```

## Decisions

Product decisions are numbered (`0001-roles-permissions.md`) and are either `active` or `superseded by NNNN`. When a task would change one, the agent tells you first. If you accept, it adds a new decision and updates the old one's status. The old text stays, so you keep the why.

## Safety

- Builds nothing until you approve the final summary.
- Always asks which GitHub account to use when several are logged in, suggests private repos, and never force-pushes.
- Every task gets its own worktree from the latest default branch. Your current checkout is left alone.
- `task` asks before it commits, pushes or opens a PR.
- Both run only when you type them. Claude never invokes them on its own.
