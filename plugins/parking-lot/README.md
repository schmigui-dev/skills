# parking-lot

Park an idea or question in two seconds without derailing what you're doing. Come back to it later.

```text
/park "check if the retry logic also covers webhook timeouts"
parked #12
```

Claude doesn't answer or comment on the note. It saves it and goes back to the task.

## Install

```text
/plugin marketplace add schmigui-dev/skills
/plugin install parking-lot@schmigui
```

Commands are namespaced as `/parking-lot:<command>`.

## Commands

| Command | Does |
| --- | --- |
| `/park "note"` | Park a note. Replies `parked #N`. |
| `/parked [oldest]` | List notes, newest first, under a header naming the backend. Pick a number to discuss it. Offers to remove it when you're done. |
| `/unpark <id> [id...]` | Remove notes. |
| `/repark <id> "text"` | Replace a note, keeping its ID and date. |
| `/repark <id> add "x" at the end` | Edit a note in place. Also `prepend`, `replace "a" with "b"`, `remove "x"`, `insert "x" after "y"`. |
| `/mergepark <id> <id> [id...]` | Merge into the lowest ID. Notes are joined with ` \| `. |
| `/reindexpark` | Renumber notes 1..n, oldest first, to close gaps. |
| `/migratepark` | Move local notes to corteza or another MCP backend (see below). Asks first; each note is removed from the file only after the server saved it. |

All commands run only when you type them. Claude never invokes them on its own.

## Storage

Notes live in `~/.claude/parked.md`, one per line. It's plain Markdown, so you can edit it by hand.

```markdown
<!-- next-id: 4 -->
# Parked

- #1 · 2026-10-31 · max upload size for a Worker endpoint?
- #3 · 2026-10-31 · a glossary site for business terms
```

IDs are never reused until you run `/reindexpark`.

Every command that changes the list goes through `scripts/park.sh`, which takes a lock and writes atomically, so parallel sessions never share an ID or overwrite each other's notes. Set `PARKED_FILE` to use a different file.

To sync notes across machines, use the [MCP backend](#mcp-backend-optional).

## MCP backend (optional)

Notes can live in an MCP server instead of the local file, so they follow you across machines and
sessions. [corteza](https://corteza.dev) exposes the tools at `https://corteza.dev/mcp` and shows your
notes as Ideas in its dashboard; any server with the same tools works.

Set up corteza:

1. Sign in at [corteza.dev](https://corteza.dev) with your email. The first sign-in creates your
   account; finish onboarding so you have an Org to connect.
2. Add the server to Claude Code:

   ```bash
   claude mcp add --transport http corteza https://corteza.dev/mcp
   ```

3. Run `/mcp`, pick `corteza` and authenticate. A browser opens the corteza consent screen; pick the
   Org your notes go to and allow.
4. Switch the backend in `~/.claude/settings.json`:

   ```json
   { "env": { "PARKED_BACKEND": "corteza" } }
   ```

5. Optional: run `/migratepark` to move your existing local notes over.

The commands then call the server's `park_idea`, `list_ideas`, `get_idea`, `update_idea` and
`remove_idea` tools. Same commands, with two differences: `/mergepark` is emulated (update the lowest
ID, remove the rest) and `/reindexpark` does nothing, since the server never reuses IDs. Unset
`PARKED_BACKEND` to go back to `~/.claude/parked.md`. `/migratepark` keeps each note's text but gives
it a new ID, and its date becomes the day it's moved.

Details: [references/mcp-backend.md](references/mcp-backend.md).

## License

MIT
