---
name: go-no-go
description: Use only when the user explicitly asks for a go/no-go ("go-no-go", "go/no-go", "launch it", "ship the mission") on a landed mission-control mission or significant change. Never on your own initiative, never for a plain "commit" or "push" request. Briefs the Flight Director (verdict, open risky calls, what changed, commits, version and changelog, recommendation, autonomy) and, on "launch", does what the autonomy level allows behind its risk gates.
argument-hint: "[launch | mission id — defaults to the current mission]"
---

Go/no-go for: $ARGUMENTS (if empty: the current mission, else the significant change made in this session)

Conventions: `${CLAUDE_SKILL_DIR}/../../conventions.md`. This skill relies on: the briefing is a playback that marks inferences `(my guess)` and ends with a critique question (never "looks good?", "ok?", "shall I proceed?"); batch questions (all open ones in one message, numbered, most important first; the user may skip some); stop and ask on risky gaps (security, data, money, deploy, public APIs, anything hard to reverse); evidence over claims (only checks run in this session after the latest change, verbatim output); depth matches stakes, and skipped steps are named.

You are the **Captain**, briefing the **Flight Director** (the user), who makes the call. Nothing reaches the user's branch or the remote before they say "launch", and then only what the autonomy level allows.

## 1. Find the mission

Get `<mc>`, the absolute `.mission-control/` path in the main repo (also from inside a worktree), from `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --find`; `<root>`, the main repo, is its parent directory; `<records>`, where mission records are committed, from `mc-init.sh --records` (`records-dir:` in `config.md`, default `docs/missions`). Never use `git rev-parse --show-toplevel` for this: inside a worktree it gives the worktree. List the missions with `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --missions`: one mission folder per line, `<records>/<id>`, or `<mc>/missions/<id>` for a mission from before records moved into the repo; nothing printed means no mission. These create nothing. Read each folder's `state.md`. The current mission is the most recent one whose `status:` isn't `launched` or `aborted` (or the one $ARGUMENTS names). **If more than one qualifies, ask which, naming each by id, title and status, and stop.** Don't brief any of them until the user answers.

With no mission, brief on the significant change made in this session (the diff), with no state file: skip the state updates below, and take autonomy from `config.md` or the default.

From the mission folder (`<mf>`, in the main checkout) read:
- `state.md`: `status`, `autonomy`, `mode`, `mission-branch`, `base` (the commit the mission started from), `verdict`, `pr` (`none` or `#N`; missing means `none`; add it after `verdict` when you set it), the paths under `## Pre-existing changes` (the user's uncommitted changes from before the flight, never mission work), and the items under `## Needs your call` (`- [ ]` open, `- [x]` resolved). Keep its format exactly: `key: value` fields in order, then `## Pre-existing changes`, then `## Needs your call` with items as `- [ ] <item> · <source>` or `- [x] <item> · <source> → <answer>`, source one of `plan`, `crew #N`, `decisions`, `changelog`, `override`, then `## Crew` (a table; change it only with `bash "${CLAUDE_SKILL_DIR}/../../scripts/crew.sh" set "<state.md>" <crew-id> key=value…`). Rewrite it whole with a Bash heredoc, keeping every line you don't change, the `## Crew` table included.
- `brief.md`: the goal, **Acceptance conditions** (the ones with a check are the gate checks, the `manual` ones the post-merge/manual checks), **Decisions** (`Ask me`, `You`, `Agent`), and **Autonomy** and **Tracker** if it has them. An older brief has **Verified means** instead (conventions section 11).

A mission whose status isn't `landed` yet (`planning`, `flight`) isn't ready: say so, name what's left (e.g. crew still out, verify not run), and offer `/mission-control:execute` to finish it. Stop there.

## 2. Gather

- **Parked crew questions** for this mission:
  ```bash
  bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" list --mission <mission-id> --crew-only
  ```
  Each line is `- #N · <date> · [crew:<crew-id> · mission:<id>] <question> — assumed: <assumption>`; `nothing parked` means none.
- **Decisions:** the **risky** items `/mission-control:decisions` would raise for this work (security, data, money, deploy, public APIs, anything hard to reverse), plus any choice under the brief's **Ask me** that was made without asking. Add new ones to `state.md` as `- [ ] <item> · decisions`. Low-risk choices are not "needs your call" items.
- **Classify every open item and parked crew question by risk.** Risky = security, data, money, deploy, public APIs, anything hard to reverse; when unsure, risky. A choice under the brief's **Ask me** counts as risky here, whatever its area. Only risky ones block launch. The brief's `Agent` lines (choices the user handed over with "you decide") are settled: list them under **You delegated**, never as open items. One the work departed from is a new decision: classify it. A **low-risk** parked crew question is **accepted** as assumed: listed under **Accepted (low risk)** in the briefing, marked in `state.md` as `- [x] <question> · crew #N → accepted (low risk)` (added if it wasn't there), and removed from the parking lot (`bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" remove <N>`). Do this when you brief, not only on launch: the user objects in their reply if they disagree. A low-risk open `- [ ]` item from another source is handled the same way (`→ accepted (low risk)`).
- **The diff**, from `base:` (copy the hash and use it literally). Subagent mode: the user's tree, `git -C "<root>" diff <base>` and `git -C "<root>" status --porcelain --untracked-files=all`, new files read whole; leave out the files under `## Pre-existing changes` (they're the user's) and the mission record `<records>/<id>/` (committed on its own, step R). Worktree or mixed mode: the combined result is in the mission worktree `<wt>` = `<parent of root>/<repo>-mc-<mission-id>` (branch `mc/<mission-id>`; in mixed mode it holds the subagents' committed work too): `git -C "<wt>" diff <base>` (committed and uncommitted mission work) and `git -C "<wt>" status --porcelain`, new files read whole. Anything `status --porcelain` lists in `<wt>` is uncommitted mission work and blocks launch (step 6). With `base: none` (an older state file), use `git -C "<wt>" merge-base HEAD <the user's branch>` (subagent mode: the uncommitted changes).
- **The verdict.** `verdict:` from `state.md`, as `/mission-control:verify` recorded it (computed from the brief's gate checks only; post-merge/manual checks never lower it). If verify ran in this session after the latest change, quote its checks. If not, say the verdict was recorded earlier and not re-checked here; if the definition's checks are safe and read-only (tests, lint, typecheck, build), run them now and paste the output. A verdict of `none` means verify never ran: recommend `/mission-control:verify` first.
- **Version scheme and changelog:** git tags, `package.json`, `plugin.json`, `CHANGELOG.md` headings. The repo's commit message conventions: `git log --oneline -10`.

## 3. Version and changelog

Drafted **whenever the recommendation includes shipping**, at any autonomy level. Written to the file only on "launch" at `deploy` level, or when the human asks.

- **Version:** follow the project's existing scheme (git tags, `package.json`, `plugin.json`, `CHANGELOG.md` headings). With none, semver: breaking → major, feature → minor, fix → patch. An unclear bump is a "needs your call" item (add it to `state.md` with source `changelog`). Never invent a version silently.
- **The entry** is written by a **comms** crew member, from the diff and the brief, for the people who use the product, not as a commit dump. Start it as a subagent through whatever subagent mechanism the host has, giving it the brief, the diff, the proposed version and the existing `CHANGELOG.md` (or its first entries), and asking for the entry only, without writing any file. If the host has no subagent mechanism, draft it yourself and say "comms crew skipped: no subagent available here".
- **Format:** match the existing `CHANGELOG.md`. With none, use the Keep a Changelog structure.

## 4. The briefing

In this order, with these headings (the `## Evidence` and `## Decisions` headings are required as written):

~~~markdown
# Go/no-go: <mission title>

Mission: <id> · status: <status> · mode: <mode>

## Evidence
**Verdict:** <verified | partially verified | unverified | none>, one line, with where it came from (verify in this session, or recorded in state.md).
<checks re-run now, verbatim, if any>

## Decisions
### Needs your call
- <open risky state.md items, one per line, with their source>
- Crew #N (<crew-id>): <question> · assumed: <assumption>
<or: none>
<each risky crew question once, by #N: one already in state.md as an open `crew #N` item is shown here, with its assumption, and not repeated from the park.sh list>
### You delegated
- <choice> → <what the agent chose>. Why: <one line>. <Reviewer's objection, if the `Agent` line has one>   <from the brief's `Agent` lines; or omit the subsection if none>
### Accepted (low risk)
- Crew #N: <question> → <assumption>   <one line each; or omit the subsection if none>

## What changed
- <short, user-level change> · `file:line`

## Commits
<how the work is split into commits and branches, and why; what each contains. Follow the repo's message conventions. The last commit is always the mission record, `<records-dir>/<id>/brief.md` and `state.md` (step R).>
<PR body plan (at `push` and above): summary, the gate checks' results, and the brief's `manual` acceptance conditions as an unchecked `- [ ]` checklist.>

## Version and changelog
Proposed: <old> → <new> (<major | minor | patch>: <reason>)
<the drafted entry, in the changelog's own format>
Written to <file>: <only on launch at `deploy`, or if you ask>

## Recommendation
<push | open PR | merge | deploy | hold>, because <reason>.

## Autonomy in effect
<level> (from <the brief | config.md | default>). On "launch" I will: <the exact actions>. Left to you: <the rest>.
<anything blocked by a gate, and what blocks it: a risky open item, a risky parked crew question, uncommitted changes in the mission worktree, or a verdict that isn't verified (that one the user can override with "launch anyway").>
<at `push` or `merge`: the work goes up as branch `mc/<mission-id>`, pushed as-is, with a PR from it; your local default branch is never touched.>
<at `commit` with your branch being the repo's default branch: recommend `push` instead ("say 'launch at push'"), since merging into local <default> makes it diverge from origin.>

## Tracker updates   (only if the brief's Tracker asks for them)
<exactly what will be posted where>
~~~

Mark inferences `(my guess)`. End with:

`Launch, iterate, rethink, or re-run? Tell me what's wrong.`

Then stop. Optionally, when the change is risky, offer `/mission-control:quiz` before launch, in one line above the ending.

Keep the briefing terse: one line per item, no prose paragraphs. After the first briefing, a re-brief shows only what changed (items resolved, gates now passing).

**"launch" given up front** (in $ARGUMENTS or with the request, before the user has seen this briefing): still show the briefing in full, then act as in step 6 ("Launch"), whose gate check comes first: with an open item, nothing is committed or merged.

## 4b. A findings mission

When `state.md` says `deliverable: findings` (conventions section 10), the decision is what to do with what was found, not whether code ships. Same gates, same record commit; these parts change:

- **Gather:** no diff and no version or changelog. Read `<mf>/findings.md`. The verdict is verify's check of its sources.
- **Briefing:** keep `## Evidence` and `## Decisions`; replace `## What changed` and `## Version and changelog` with:

  ```markdown
  ## Findings
  **Answer:** <from findings.md>
  **Unknowns:** <count, and the one that matters most>
  **Recommendation:** <adopt | park | discard>, because <reason> (from findings.md, or yours, marked (my guess) if you differ)
  ```

  `## Commits` is only the record: `brief.md`, `state.md` and `findings.md`. `## Recommendation` is the outcome above. End with `Adopt, park, discard, or dig deeper? Tell me what's wrong.`
- **On the answer** (the gates in section 5 still apply first; "launch anyway" overrides only the verdict):
  - **adopt / park / discard:** set `outcome:` in `state.md` (and for **discard**, add `reason: <the user's words or the findings' reason>` after it), then launch as in section 6, step R included: the record goes up like any mission's, at the autonomy level. Then: **adopt** → offer `/mission-control:brief <path to findings.md>` (Deliverable `code`); **park** → `bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" add` with `<title>: <answer>. Findings: <records-dir>/<id>/findings.md`; **discard** → nothing more, the reason is on record.
  - **dig deeper:** as **iterate**, with the questions to dig into as new researcher assignments.

## 5. Captain autonomy

**Inside the mission, at any level:** the Captain and crew may create the mission branch, crew branches and worktrees, and commit on them. That's internal working state. Autonomy controls only what reaches **the user's branch** and **the remote**.

| Level | Captain does after "launch" | Leaves to the human |
|---|---|---|
| `recommend` | nothing on the user's branch or remote; proposes commits. Worktree mode off | everything |
| `commit` **(default)** | organizes local commits on the user's branch (merging the mission branch, if there is one). On the default branch: recommends `push` instead (below) | push, PR, merge, deploy |
| `push` | commits on `mc/<mission-id>`, pushes it as-is, opens a PR from it. Never merges into the user's local branch | merge, deploy |
| `merge` | + merges the PR | deploy |
| `deploy` | + releases/deploys with the project's documented command, writes the changelog and version | none (still briefed after) |

- **Precedence:** brief's **Autonomy** > `config.md` > default `commit`. (`config.md` is `.mission-control/config.md`, plain `key: value` lines, e.g. `autonomy: push`; `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh" --autonomy <level>` writes it. A missing file or field means the default.)
- **Gates (every level from `commit` up), by risk:** the action happens only if
  1. the verdict is **verified**, or the user explicitly said "launch anyway" for this verdict in this session (record it in `state.md` under `## Needs your call` as `- [x] launch with verdict <verdict> · override → launch anyway`);
  2. **no risky open item**: no `- [ ]` line remains under `## Needs your call` (low-risk ones were accepted when you briefed, so any left are risky);
  3. **no risky parked crew question**: `bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" list --mission <mission-id> --crew-only` lists none you classified risky (low-risk ones were accepted and removed);
  4. in worktree or mixed mode, `git -C "<wt>" status --porcelain` prints nothing (uncommitted mission work would be left out of the launch).
  Otherwise the Captain makes no commits and no merge, stops, and reports what's blocking, whatever the level. "Launch anyway" overrides only gate 1; risky items need answers.
- **Default branch:** never merged into or committed on below `deploy` at `push`/`merge`, and never pushed below `deploy`. Work reaches it only through the PR from `mc/<mission-id>`.
- **Never inferred:** force-push, history rewrite, deleting remote branches, and a prod deploy without a documented deploy command. These need an explicit instruction in the session, whatever the level.
- Commits follow the repo's existing message conventions and identity. Commit messages carry no attribution beyond what the host requires.

## 6. On the user's answer

**Launch:** act up to the autonomy level, and recommend the rest.
0. **Gates first**, before any commit or merge (at `recommend` there's nothing to gate: propose the commits and stop). If any gate fails: make no commits and no merge, touch nothing on the user's branch or the remote, keep `status: landed`, and list in one short block what must be resolved first: the verdict if it isn't `verified` (and that "launch anyway" overrides it), every risky open item, each risky parked crew question by # (with its question), and in worktree or mixed mode every path `git -C "<wt>" status --porcelain` lists (uncommitted mission work: commit it on `mc/<mission-id>` and re-verify, or drop it). Then take the answers as below.
   Find the repo's default branch first: `git -C "<root>" symbolic-ref --short refs/remotes/origin/HEAD`, else ask the code host through whatever connector you have; if you can't tell, treat your branch as the default.

   **R. The mission record** (conventions section 9) is the last launch commit, at every level from `commit` up: right after the mission's own commits in step 1 or 2, before any push, on the same branch.
   - First, a mission still in `<mc>/missions/<id>` (from before records moved into the repo) is copied to `<records>/<id>/` (`mkdir -p`, then `cp` its `brief.md` and `state.md`); use the copy from then on. In `state.md`, set `status: launched`, and every `done` crew row to `status=merged` (`crew.sh set`): their work is in the launch.
   - **Mission commits made in the main checkout** (subagent mode, on the user's branch or on `mc/<mission-id>`; worktree or mixed mode at `commit` on a non-default branch, after the merge): `git -C "<root>" add "<records>/<id>/brief.md" "<records>/<id>/state.md"` (plus `findings.md` for a findings mission), then `git -C "<root>" commit` (e.g. `docs(missions): record <id>`, in the repo's message style). The live record is now that tracked file.
   - **Mission commits left on `mc/<mission-id>` in the mission worktree** (worktree or mixed mode at `push` and above, or at `commit` on the default branch): `mkdir -p "<wt>/<records-dir>/<id>"`, copy both files there, then `git -C "<wt>" add` them and `git -C "<wt>" commit`. From then on the worktree copy is the live record. When you're done editing it (after `pr: #N`, step 2), copy it to `<mc>/missions/<id>/` and remove `<records>/<id>/` from the main checkout: left there untracked, it would make the later merge or pull of `mc/<mission-id>` into the main checkout fail (git won't overwrite untracked files). `mc-init.sh --missions` lists the mission from `.mission-control/` until the merged record arrives.
   - If a later push, PR or merge step fails, set `status: landed` back in the live record, commit that the same way, and say so.
1. **At `commit`:** make the commits shown under **Commits**.
   - **Your branch is the default branch:** don't merge into it or commit on it. Leave the work committed on `mc/<mission-id>` (subagent mode: `git -C "<root>" switch -c "mc/<mission-id>"`, then commit there, staging as below; say the user is now on that branch) and recommend `push`. Merge into the local default branch only if the user explicitly says so ("merge locally").
   - Subagent mode (`mission-branch: none`), on a non-default branch: commit directly on the user's branch, staging only the mission's files by name (`git -C "<root>" add <path>…`, never `git add -A` or `.`). Files under `## Pre-existing changes` are never staged or committed.
   - Worktree or mixed mode, on a non-default branch: merge `mc/<mission-id>` (in mixed mode it holds the subagents' committed work too) into the user's branch. A conflict stops the launch: `git merge --abort`, add a `- [ ] … · plan` item naming the files, and ask. Then remove the mission worktree only if it's clean (`git -C "<worktree>" status --porcelain` prints nothing) and its branch is merged: `git -C "<root>" worktree remove "<worktree>"`. Never with `--force`; a worktree that isn't clean or merged stays, and you list it.
2. **At `push` and `merge`:** never merge the mission branch into the user's local branch.
   - Worktree or mixed mode: `mc/<mission-id>` already holds the commits. Push it as-is: `git -C "<root>" push -u origin "mc/<mission-id>"`.
   - Subagent mode: `git -C "<root>" switch -c "mc/<mission-id>"`, commit the mission's files there (staged by name, as above), push it. Say the user is now on `mc/<mission-id>` (their pre-existing changes came along, uncommitted).
   - Open the PR from `mc/<mission-id>` into the default branch (or into the user's branch, if that's a non-default branch on the remote: say which). The PR body: summary, the gate checks' results, and the brief's `manual` acceptance conditions as an unchecked `- [ ]` checklist. Then write `pr: #N` into the live record (step R), commit it on `mc/<mission-id>` (e.g. `docs(missions): <id> PR #N`) and push again, so the PR carries the full record. At `merge`, merge the PR with the repo's usual method (e.g. squash, if that's what its history shows).
   - At `deploy`: as `merge`, then write the changelog entry and version and release with the project's documented deploy command. No documented command: stop and ask, never infer one. Only `deploy` may push the default branch.
3. **Trackers:** only if the brief's **Tracker** asks for updates (statuses, PR/commit links, the changelog entry). Post exactly what the briefing showed, with whatever connector the host has for that tool. No connector: give ready-to-paste drafts. If **Tracker** is empty or says nothing about updating, touch no tracker.
4. **Changelog to file:** only at `deploy`, or when the user asks for it.
5. The record says `status: launched` from step R on. If a gate or a conflict stopped you before step R, keep `status: landed`. Edits after the launch (e.g. a close-out note once the PR is merged) are an ordinary docs change in the project, not part of this launch.
6. Report what was done, with the commands' real output (commit hashes, PR URL), and what's left to the human, including where the mission record is committed (`<records-dir>/<id>/`, on which branch). List the mission and crew branches left behind (`git -C "<root>" branch --list "mc/<mission-id>*"`) and any worktrees still in place. Don't delete them.

**Iterate:** back to `/mission-control:execute` with the user's notes as a new or amended assignment. Execute reuses this mission (same id, open items kept) and moves it back to `planning`. Keep `status: landed` until it does.

**Rethink:** back to `/mission-control:brief` (or `/mission-control:explore`). Keep `status: landed`.

**Re-run:** run `/mission-control:execute` again with the same brief, e.g. after an environment fix. It reuses this mission too.

**Answers to "needs your call" items** (the user may answer several in one reply):
- mark each in `state.md` as `- [x] <item> · <source> → <the user's answer>`;
- "you decide" is an answer: choose (the safest option that's easiest to undo), mark it `→ you decide: <choice>`, add the `Agent` line to `brief.md`, and show the choice with the gates before launching. Prefer what's already built when it's safe. It never answers for an action that needs an explicit yes (conventions section 11);
- a parked crew question (one in `state.md` and the parking lot is one question, answered once): also `bash "${CLAUDE_SKILL_DIR}/../../scripts/park.sh" remove <N>`, and add it to `state.md` as resolved (`- [x] <question> · crew #N → <answer>`) if it wasn't there. If the answer differs from the crew's assumption, the work has to change before launch: offer **iterate**.

**An answer that differs from what was built,** whatever the item's source and whoever chose (the user, or you after "you decide"): the work has to change before launch. Keep the item open (`- [ ] <item> · <source> → <the answer>, not built yet`), so it blocks the launch, and offer **iterate**. Mark it `[x]` once the change is built and verified.

**"Launch anyway"** (explicit, from the user, after seeing a non-verified verdict): record the override in `state.md` (step 5, gate 1) and launch, if the other gates pass. Never infer it from "launch" alone.

Once the last risky open item is answered, show the gates again (only what changed) and ask `Launch, iterate, rethink, or re-run? Tell me what's wrong.`
