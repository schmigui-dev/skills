# mission-control conventions

Shared by every skill. Each skill also restates, in one line, the parts it relies on, so it still works if this file isn't read.

## Cast

A space mission. Flavor in headings, never cute filler.

| Role | Who | Does |
|---|---|---|
| Flight Director | the human | briefs, makes the calls, gives go/no-go, owns the outcome |
| Captain | the root orchestrator (the main agent session, one per project) | plans the flight, assigns the crew, merges, runs final verify, briefs the Flight Director. `captain` makes the role session-wide: every mission, session, PR and worktree in the project |
| Crew | worker agents | do one assignment each and self-verify. Roles: researcher, engineer, reviewer, comms (changelog). The Captain may name others. |

Phases: pre-flight (`explore`, `brief`, `blindspots`), flight (`execute`), landing (`verify`, `evidence`, and after the merge `verify deploy`), go/no-go (`decisions`, `quiz`, `go-no-go`). `park`, `parked`, `board`, `captain`, `start`, `resume`, `close`, `abort` and `help` work throughout.

## 1. Playback

Any skill that proposes something (an explore direction, a brief, a flight plan, a verify plan, a go/no-go briefing) shows it in plain words, marks inferences `(my guess)`, and ends with **"Tell me what's wrong."** (or "...or missing"). Never "looks good?", "ok?", "shall I proceed?". A reply like "fine" or "go" counts as approval. Approval is never assumed.

Why: a critique question makes the human judge, while an approval question invites a rubber stamp.

## 2. Batch questions

Ask every open question together, in one message, numbered, most important first. The user can answer some and skip the rest: a skipped question that isn't risky is decided by you, marked `(my guess)`, and recorded for `decisions`. The user can also hand any question over with "you decide" (section 11). Never drip questions one per turn, and never re-ask what the user (or an earlier playback, e.g. an explore direction) already answered. Exception: `quiz`, which is a test, asks one at a time.

## 3. Stop on risky gaps

**Risky** means: security, data, money, deploy, public APIs, or anything hard to reverse. Never guess these silently: ask (in the batch), and decide one yourself only when the user says "you decide" (section 11). Smaller uncovered choices are either decided and recorded for `decisions`, or parked (crew). Only risky items, and choices the brief lists under **Ask me**, ever block a launch (`execute`, `go-no-go`); low-risk ones are accepted and listed, not gated. A choice the user handed over is settled: it's listed, never gated.

## 4. Evidence over claims

Only report checks actually run in this session after the latest change, with verbatim output.

## 5. Depth matches stakes

Skip steps that the cost of being wrong doesn't justify, and say which ones were skipped.

## 6. Terse by default

Playbacks are short. After the first full playback (a brief, a flight plan, a briefing), later turns show only what changed (a diff of fields or items), not the whole thing again. No restating the user's words back, no preamble, no recap of earlier turns. Respect the user's own concision preferences (CLAUDE.md, e.g. "be extremely concise"): they override any longer format here, except the required headings and closing phrases. Keep the closing phrase (`Tell me what's wrong.` etc.) but cut the text around it.

## 7. Autonomy

How far the Captain may go with the user's branch and the remote: `recommend`, `commit` (default), `push`, `merge`, `deploy`. Set it per repo with `autonomy: <level>` in `.mission-control/config.md` (`bash scripts/mc-init.sh --autonomy push` writes it); a brief's **Autonomy** overrides it for one mission. At `push` and above the mission branch `mc/<id>` is pushed as-is and the PR opened from it: the user's local default branch is never touched.

## 8. Crew table

Each mission's `state.md` (section 9) ends with a `## Crew` table, one row per crew member: `| crew | mode | where | branch | pr | status |`. mode is `subagent`, `worktree` or `desktop-session`; where is the worktree path or Desktop session id (`-` for a subagent); pr is `-` or `#N`; status is `planned`, `running`, `blocked`, `done`, `merged` or `failed`. Only change it with `scripts/crew.sh set <state.md> <crew-id> key=value…`, never by hand, so `/mission-control:board` can read it.

## 9. Mission records

A mission's record is two files in the project repo: `brief.md` (what and why: goal, scope, acceptance conditions, who decided what) and `state.md` (what happened: status, decisions, crew, PR, verdict), in `<root>/<records-dir>/<id>/`, where `<root>` is the main checkout and `records-dir` is `records-dir:` in `.mission-control/config.md` (plain `key: value`, like `autonomy:`), default `docs/missions`. They're committed with the mission's PR, so teammates see the mission history. Everything else stays scratch in the gitignored `.mission-control/`: `config.md`, `parked.md`, and each mission's `missions/<id>/assignments/` and `reports/`.

- **Finding missions:** `bash scripts/mc-init.sh --missions` prints every mission folder (absolute, one per line, sorted by id); `--records` prints `<root>/<records-dir>`. Both work from inside a worktree and create nothing. Never glob for `state.md` yourself. A mission from before this layout, whose `state.md` is only in `.mission-control/missions/<id>/`, is still listed from there (an id in records-dir wins). Read and update it where it is; `go-no-go` copies it into records-dir at launch.
- **One live copy, in the main checkout, until launch.** The Captain writes and updates `brief.md` and `state.md` only in `<root>/<records-dir>/<id>/`, never in a mission or crew worktree, whatever the mode. Until launch they're untracked files there. They're the mission's own files: leave `<records-dir>/<id>/` out of `## Pre-existing changes` and out of the mission's diff. (List pre-existing changes with `git status --porcelain --untracked-files=all`, so a new `docs/` folder holding only the record isn't listed as a whole.)
- **Committed at launch, on the branch that carries the mission's commits.** `go-no-go` commits the record as the last launch commit, after the mission's own commits and before any push, with `status: launched` already set; at `push` and above it adds `pr: #N` in one more commit on `mc/<id>` once the PR is open, so the PR carries the whole record.
  - When the mission's commits are made in the main checkout (subagent mode; worktree mode at `commit` on a non-default branch, after merging `mc/<id>`), the record is committed right there and the live copy simply becomes tracked.
  - When they stay on `mc/<id>` in the mission worktree (worktree or mixed mode at `push` and above, or at `commit` on the default branch), the record is copied into the worktree and committed on `mc/<id>`; once it's final, the main checkout's untracked copy moves to `.mission-control/missions/<id>/`. Left in place, it would make the later merge or pull of `mc/<id>` fail, since git won't overwrite untracked files; from `.mission-control/` it's still listed until the merged record arrives.
  - The record is never in a worktree before launch, so crew merges into `mc/<id>` never touch it.
- **After launch:** a note added once the PR is merged (e.g. a close-out) is an ordinary docs change in the project.

## 10. Findings missions

A mission delivers **code** (a PR; the default) or **findings** (a document: research, product discovery, a feasibility check; no code). The brief's **Deliverable** says which, and `state.md` records it as `deliverable: code | findings` (right after `autonomy:`; missing means `code`).

- `explore` answers "what do I want?" (a conversation with the user). A findings mission answers "what is true?" (facts from outside the conversation: docs, the codebase, data, other products), delegated, sourced and recorded. They feed each other: `explore` sends a factual unknown to research instead of guessing, and findings come back as input to `explore` or `brief`.
- **Crew:** researchers only, read-only, as subagents (`mode: subagents`, `mission-branch: none`). No code changes; a throwaway spike is a separate `/mission-control:start` task.
- **The deliverable:** `findings.md` in the mission's record folder, next to `brief.md` and `state.md`, written by the Captain from the crew's reports:

  ```markdown
  # Findings: <title>

  **Question(s):** <from the brief's Acceptance conditions>
  **Answer:** <a few lines, plain words>

  ## Findings
  - <claim> · source: <file:line | URL | command and its output>

  ## Unknowns
  - <what couldn't be established, and how to find out>

  ## Options
  - <option> · for: <…> · against: <…>

  ## Recommendation
  <adopt | park | discard>, because <reason>.
  ```

- **Verified** means every claim has a source a fresh reviewer re-opened and found to say what's claimed, and every question is answered or listed under **Unknowns**.
- **The decision** is made at `go-no-go`, and it's the outcome, recorded as `outcome: adopt | park | discard` in `state.md` (after `pr:`): **adopt** → a `brief` to build it, with `findings.md` as input; **park** → a parking-lot note pointing at `findings.md`; **discard** → `reason:` in `state.md`, so the dead end is on record. "Dig deeper" iterates. On launch the record (`brief.md`, `state.md`, `findings.md`) is committed like any mission record (section 9); there's no version or changelog.

## 11. The brief: format and gaps

`brief` writes it, `execute` saves it as `brief.md`, and every later skill reads these fields:

| Field | Holds | Read by |
|---|---|---|
| **Goal**, **Constraints**, **Out of scope** | what to build, within what, and what not | the plan, the reviewer |
| **Acceptance conditions** | numbered results, each ending in `→ <how it's proved>` | `verify`, `evidence`, `go-no-go` |
| **Decisions** | `Up to you` (the agent chooses freely), `Ask me` (the agent must ask first), `You` (answered by the user), `Agent` (chosen by the agent, with why) | `execute`, `decisions`, `go-no-go` |
| **Gaps to close** | open questions with a suggested answer; `[blocks]` marks the blocking ones | `execute` |
| **Deliverable**, **Autonomy**, **Tracker** | only when they apply; missing means `code`, the `config.md` or default level, no tracker | sections 7 and 10, `go-no-go` |

- **Gate checks** are the acceptance conditions with a check that runs in the session. **Post-merge / manual checks** are the ones marked `manual`. The verdict comes from the gate checks only.
- **A blocking gap** is one where a wrong guess would be risky (section 3) or would change what the user gets in a way that's costly to redo. Nothing executes until each is answered or handed over.
- **"You decide"** hands a gap to the agent. It picks (for a risky gap, the safest option that's easiest to undo; for a fact, after looking it up), records an `Agent` line with why, and shows it before work starts, so the user can veto it. From then on it's settled: never re-asked, never a gate, always listed at `go-no-go`. **During or after the flight** it works the same for any open question, except that you show the choice in one line and carry on without waiting (nothing launches before go/no-go anyway): add the `Agent` line to the mission's `brief.md`, and close the `state.md` item as `- [x] <item> · <source> → you decide: <choice>`.
- **It covers design, not permission to act.** Deleting real data, spending money, deploying to production or contacting other people still needs an explicit yes at that moment, and the autonomy level still applies.
- **`Ask me`** choices are treated like risky ones: stop and ask; made without asking, they block the launch.
- **Older briefs** have **Done means** and **Verified means** (gate checks, and post-merge / manual checks) instead of Acceptance conditions, and no Decisions. Read them as they are; don't rewrite them.
