---
name: kickoff
description: Set up a new project through a short guided conversation. Covers the vision, tech stack and technical rules, then creates light docs and a bare app that starts, and connects it to GitHub. Builds no features.
disable-model-invocation: true
argument-hint: "[what the project is, in your own words]"
---

Kick off a new project: $ARGUMENTS

The result is a bare project: folders, configuration, tech stack, light docs, and an app that starts but does nothing useful yet. **No features, and no product rules.**

## How to talk

- Ask one question at a time, always with a suggested answer. The user accepts, edits or adds.
- Skip whatever they already answered. Never ask what you can find on disk.
- Keep messages short, and use the user's language.
- If they bring up a feature or product rule ("admins can refund"), don't discuss it. Note it for the end.

## 1. Goal

If the goal is missing, ask what the project is and why it should exist, then stop until they answer.

Look at the current folder. If it already holds a project, say what you found and ask whether to set up here, use another folder, or stop. Never overwrite an existing file without a yes.

## 2. Vision

Ask only for what a general vision still lacks, such as who it's for or what problem it solves. Two questions at most. It should stay true for a long time, so leave out features, dates and product rules.

## 3. Tech stack

Suggest one complete stack that fits the goal, with one line of why. Follow any stack preference in the user's instructions. Choose the simplest one that does the job. Check current versions instead of relying on memory.

## 4. Technical rules

Suggest a short list covering testing, code style and structure. Include only rules that would change how an agent writes code here; skip generic advice.

## 5. GitHub

Ask, with suggestions:

- New repo, or connect an existing one?
- Which account or org? List the logged-in accounts (`gh auth status`). Always ask when there are several; never assume the active one. If the user's instructions say which to use, suggest that.
- Repo name and visibility. Suggest private.

If `gh` is missing or not logged in, say so and offer to finish setup locally.

## 6. Show the plan and wait

On one screen: the folder, the stack, the rules, the files to create, and the repo (account, name, visibility, commit email). Ask for a go-ahead. That yes covers everything listed, including creating the repo and pushing. Create nothing before it.

## 7. Create

Use the stack's official generator where there is one, and remove its demo content.

```text
AGENTS.md
CLAUDE.md            one line: @AGENTS.md
VISION.md
docs/rules/          one file per topic
docs/decisions/README.md
<bare app>
```

- **`AGENTS.md`**: very light, a map and not a manual. What the project is in one line; the commands to install, start, test and check; where the docs live; and "Before a change, read `VISION.md`, the relevant `docs/rules/` and the active decisions in `docs/decisions/`."
- **`VISION.md`**: what it is, who it's for, why it exists. Under a page.
- **`docs/rules/`**: technical only. The stack goes here (`stack.md`), then the rules from step 4.
- **`docs/decisions/`**: product decisions only. Create just the README below, and no decisions: they come from tasks.
- **`.gitignore`**: must cover dependencies, build output, `.env` files and `.claude/worktrees/`.

`docs/decisions/README.md`:

````markdown
# Product decisions

One file per decision, numbered in order: `0001-roles-permissions.md`.

```markdown
---
status: active
---
# 0001: Roles and permissions

**Date:** YYYY-MM-DD
**Decision:** what we chose
**Why:** the reason
```

- `status` is `active` or `superseded by NNNN`. Only active decisions apply.
- To change a decision, add a new one with `supersedes: NNNN` under its status, and update the old one's status. Never rewrite the old text.
- The new decision restates whatever still holds from the old one.
````

## 8. Prove it works

Install, start the app and get a real response from it: load the page, call the endpoint or run the command. Then run the tests and checks. Include one small test, so the test command proves something. Fix what fails, and stop any server you started.

## 9. Push to GitHub

1. `git init` with `main` as the branch, unless it's already a repo.
2. Set `user.name` and `user.email` for this repo only, matching the chosen account.
3. Check the staged files for secrets and `.env` files. If you find any, stop and say so.
4. Commit.
5. Create the repo under the chosen account, or connect the existing one, and push. If several accounts are logged in, make sure both `gh` and the remote use the chosen one. If you had to switch the active `gh` account, switch it back afterwards.
6. Confirm that the remote `main` matches the local commit.

If the existing repo already has content, stop and ask. Never force-push.

## 10. Report

Briefly: what was created, the command that starts the app, what you ran to prove it works, and the repo link. Report anything that failed or was skipped. List the features and product rules noted along the way as topics for `/groundwork:task`. Then stop: build no feature.
