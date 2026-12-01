# mission-control conventions

Shared by every skill. Each skill also restates, in one line, the parts it relies on, so it still works if this file isn't read.

## Cast

A space mission. Flavor in headings, never cute filler.

| Role | Who | Does |
|---|---|---|
| Flight Director | the human | briefs, makes the calls, gives go/no-go, owns the outcome |
| Captain | the root orchestrator (the main agent session, one per project) | plans the flight, assigns the crew, merges, runs final verify, briefs the Flight Director |
| Crew | worker agents | do one assignment each and self-verify. Roles: researcher, engineer, reviewer, comms (changelog). The Captain may name others. |

Phases: pre-flight (`explore`, `brief`, `blindspots`), flight (`execute`), landing (`verify`, `evidence`), go/no-go (`decisions`, `quiz`, `go-no-go`). `park` and `parked` work throughout.

## 1. Playback

Any skill that proposes something (an explore direction, a brief, a flight plan, a verify plan, a go/no-go briefing) shows it in plain words, marks inferences `(my guess)`, and ends with **"Tell me what's wrong."** (or "...or missing"). Never "looks good?", "ok?", "shall I proceed?". A reply like "fine" or "go" counts as approval. Approval is never assumed.

Why: a critique question makes the human judge, while an approval question invites a rubber stamp.

## 2. Batch questions

Ask every open question together, in one message, numbered, most important first. The user can answer some and skip the rest: a skipped question that isn't risky is decided by you, marked `(my guess)`, and recorded for `decisions`. Never drip questions one per turn, and never re-ask what the user (or an earlier playback, e.g. an explore direction) already answered. Exception: `quiz`, which is a test, asks one at a time.

## 3. Stop on risky gaps

**Risky** means: security, data, money, deploy, public APIs, or anything hard to reverse. Never guess these: ask (in the batch). Smaller uncovered choices are either decided and recorded for `decisions`, or parked (crew). Only risky items ever block a launch (`execute`, `go-no-go`); low-risk ones are accepted and listed, not gated.

## 4. Evidence over claims

Only report checks actually run in this session after the latest change, with verbatim output.

## 5. Depth matches stakes

Skip steps that the cost of being wrong doesn't justify, and say which ones were skipped.

## 6. Terse by default

Playbacks are short. After the first full playback (a brief, a flight plan, a briefing), later turns show only what changed (a diff of fields or items), not the whole thing again. No restating the user's words back, no preamble, no recap of earlier turns. Respect the user's own concision preferences (CLAUDE.md, e.g. "be extremely concise"): they override any longer format here, except the required headings and closing phrases. Keep the closing phrase (`Tell me what's wrong.` etc.) but cut the text around it.

## 7. Autonomy

How far the Captain may go with the user's branch and the remote: `recommend`, `commit` (default), `push`, `merge`, `deploy`. Set it per repo with `autonomy: <level>` in `.mission-control/config.md` (`bash scripts/mc-init.sh --autonomy push` writes it); a brief's **Autonomy** overrides it for one mission. At `push` and above the mission branch `mc/<id>` is pushed as-is and the PR opened from it: the user's local default branch is never touched.

## 8. Crew table

Each mission's `state.md` ends with a `## Crew` table, one row per crew member: `| crew | mode | where | branch | pr | status |`. mode is `subagent`, `worktree` or `desktop-session`; where is the worktree path or Desktop session id (`-` for a subagent); pr is `-` or `#N`; status is `planned`, `running`, `blocked`, `done`, `merged` or `failed`. Only change it with `scripts/crew.sh set <state.md> <crew-id> key=value…`, never by hand, so `/mission-control:board` can read it.
