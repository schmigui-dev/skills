# Verify a deploy

`/mission-control:verify deploy [#PR | mission | branch]`: did **this** deploy go well, right after it went out? Three questions:

1. **Did it ship?** The deploy of the merged commit finished and succeeded.
2. **Does what we changed work there?** The post-merge checks (the brief's **Acceptance conditions** marked `manual`, or the PR's unchecked `- [ ]` checklist), now against the deployed environment.
3. **Did we break something else?** No new errors in the logs since the deploy.

A snapshot just after the deploy, not monitoring: something that degrades hours later is for the project's alerts. Say so once in the report.

**Read-only, always.** Read logs, request pages and endpoints, look in a browser. Never write to the deployed environment: no creating or changing data, no form submits, no flags, no migrations, no redeploys, no rollbacks. A check that would need a write is **manual**. This is the "never run unsafe checks" rule of section 1, applied to a live system.

## 1. What deployed

- **The PR**: from $ARGUMENTS (`#N`), else the current mission's `pr:`, else the PR of the branch this session is on (`gh pr view --json number`), else ask which (one question). It must be merged: `gh pr view <N> --json state,mergedAt,mergeCommit,body,url`. Not merged yet: say so and stop (`verify deploy` runs after the merge).
- **The merged commit**: `mergeCommit.oid`. **The deploy time**: when the deploy run finished (step 3), else `mergedAt`.
- **What to check**: the brief's **Acceptance conditions** marked `manual` (a mission: `<mf>/brief.md`; an older brief lists them as **Post-merge / manual checks**), plus the PR body's unchecked `- [ ]` items, without duplicates. A `/mission-control:start` task has no brief: use the PR's checklist; with none, ask once `what should I check after the deploy?` ("nothing" is an answer: then only questions 1 and 3).

## 2. The project's deploy recipe

How to look at a deploy differs per project (Cloudflare, Vercel, Fly, Datadog, Sentry, plain logs), so the plugin ships no integrations. Each project keeps a short recipe in `.mission-control/config.md`, under a `## Deploy` heading, as plain `key: value` lines (other keys in the file are unaffected):

```markdown
## Deploy

deploy-signal: GitHub Actions workflow "Deploy" on the merged commit
url: https://example.app
logs: wrangler tail example-worker --format json   (look for status >= 500 and exceptions)
errors: Sentry MCP, project example, issues first seen after the deploy time
pages: /files, /settings
```

- `deploy-signal`: how to know the deploy finished (default when missing: a CI run on the merged commit whose workflow name says deploy or release, from `gh run list --commit <sha> --json workflowName,status,conclusion,url,updatedAt`).
- `url`: the deployed environment (prod, or staging if that's where merges go).
- `logs`, `errors`: read-only commands or connectors to look for problems since the deploy time. Any CLI or MCP the agent has.
- `pages`: pages or endpoints worth opening after any deploy.

**No recipe yet:** draft one from what the repo shows (`wrangler.toml`/`wrangler.jsonc` → Cloudflare Workers logs; `vercel.json` → Vercel; `fly.toml` → Fly; Sentry or Datadog config; `.github/workflows/*` with deploy steps; the README's deploy section) and what tools this session has. Show it as a playback, every command marked read-only, ending with `Tell me what's wrong.` Save it (append the `## Deploy` section to `config.md`, created by `bash "${CLAUDE_SKILL_DIR}/../../scripts/mc-init.sh"`) only after the user answers. A line you can't fill: leave it out; its checks become manual.

**Every run:** before running a recipe command, check it reads only (it tails, lists, queries, fetches). One that could write is skipped and reported as **not run**, with why.

## 3. Check

1. **Did it ship?** Find the deploy run with `deploy-signal`. Still running: wait for it with whatever background or notification mechanism the host has (else poll every minute or so, never in a tight loop), up to 20 minutes, then report it as **not finished** and stop. Failed: that's the verdict (**deploy failed**), with the run's URL and the last lines of its failing step (`gh run view <id> --log-failed | tail -n 40`); skip the rest.
2. **Does it work there?** For each post-merge check, one of:
   - **runnable read-only** (request an endpoint, open a page in the browser and look, read a value): run it against `url`, show the real output or what the page showed;
   - **manual** (needs a real client, a device, a sign-in only the user has, a write, a human eye): list it for the user.
3. **Anything broken?** Run the recipe's `logs` and `errors` for the window since the deploy time. Report new errors (count, the top few with a line each), and whether they're related to the changed files or endpoints. Errors that were already happening before the deploy (seen before the deploy time, when the tool can show that) are listed apart, not counted against this deploy.

## 4. Report

```markdown
## Deploy check: <PR title> · #N

**Deployed:** <commit short sha> · <run name> ✓ <time> · <url>
### Works there
- ✓ <check>: <what it showed>
- ✗ <check>: <what it showed>
### Errors since the deploy
- <none | N new: top ones, one line each · related? yes/no>
### For you (manual)
- [ ] <check>
### Not run
- <check or recipe line>: <why>

**Verdict:** <deploy verified | deploy verified, manual checks left | issues found | deploy failed | not finished>
Snapshot right after the deploy, not monitoring.
```

- **Record it**: a mission: `deploy: <verdict>` in `state.md`, after `pr:` (or after `outcome:` if present), keeping every other line; a `/mission-control:start` task: a `deploy: <verdict>` line in its task note. Otherwise, nothing to write.
- **The PR checklist**: offer, in one line, to tick the items that passed in the PR body (`gh pr edit <N> --body-file …`). Only on the user's yes.
- **Manual checks**: when the user says which passed, update the verdict and the record.
- **Issues found or deploy failed**: lay out the options and let the user pick, never act on your own: **fix forward** (`/mission-control:start "fix <issue>"`), **revert** (a revert PR; the user decides, and a revert is a deploy too), or **note it and move on** (parked with `/mission-control:park`, the PR linked).
