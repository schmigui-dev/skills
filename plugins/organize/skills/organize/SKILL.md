---
name: organize
description: Organize a folder or rename a file. For a folder, reads everything inside (files and subfolders) and proposes a structure and lowercase names; for a file, reads it and proposes a name. Fixes every link and path that pointed to what moved. Changes nothing without approval and never deletes.
disable-model-invocation: true
argument-hint: "<folder or file>"
---

Organize: $ARGUMENTS

`$ARGUMENTS` is one path. If it's missing, ask for it and stop. If it doesn't exist, say so and stop.

- **Folder** → folder mode: understand everything inside, propose a structure and names, apply on approval.
- **File** → file mode: understand the file, propose a name, rename on approval.

Moving a file isn't cosmetic. Notes link to each other, a `CLAUDE.md` or README describes the layout, code imports paths. Your job is to understand the content first, propose, change things only once the user approves, and leave no broken reference behind.

Talk to the user in their language. Keep file and folder names in the language the content already uses: don't translate names unless asked.

## Naming convention

Every name is **lowercase ASCII**, with one separator between words:

- `-` (kebab-case): `factura-luz-marzo.pdf`. **The default.**
- `_` (snake_case): `factura_luz_marzo.pdf`

Always offer both and let the user pick. If they don't care, use `-`. If the folder already records a convention (a `CLAUDE.md` or README says "kebab-case", or one separator clearly dominates), recommend that one, and still offer the other.

Rules for a name:
- Strip accents and special letters: `á`→`a`, `ñ`→`n`, `ü`→`u`. No spaces, no other punctuation, no repeated or trailing separators. Extensions lowercase (`.PDF`→`.pdf`).
- Short and descriptive: what it is, not where it came from (`scan0001.pdf` → `dni-frente.pdf`).
- **Dates** that matter (invoices, certificates, letters, statements) go first as `YYYY-MM-DD` or `YYYY-MM`, taken from the document's own date, not the file's modification time: `2026-03-factura-personal.pdf`.
- **Order prefixes** already in use (`00-overview.md`, `01-checklist.md`) are kept.
- Two files can't end up with the same name: disambiguate with a word, not `-2`.

Leave alone (report them, don't rename): names that tools or code require (`README.md`, `CLAUDE.md`, `AGENTS.md`, `LICENSE`, `Makefile`, `Dockerfile`, `package.json` and other manifests, files a config or build refers to by name), dotfiles and dot-folders, and everything inside `.git`, `node_modules`, `vendor` and caches. Skip `.DS_Store` and similar system files entirely.

## Folder mode

### 1. Scan

List the whole tree recursively, skipping what "leave alone" excludes. Note each file's path, type, size and date.

Read for any `CLAUDE.md`, `AGENTS.md`, README or index note first: it may record the folder's purpose, its layout and its naming rules, and you will have to update it after moving things.

### 2. Read everything

Open every file, subfolders included, and work out what each one is:

- Text, Markdown, code, CSV, JSON: read it.
- PDF: extract the text; for scans, look at the pages.
- Images: look at them.
- Word, Excel, PowerPoint: extract the text.
- Large files: read enough to tell what it is (first pages, headers, a sample of rows).

A file you can't read: say so, judge it by its name, type and place, and never invent its content.

On a very large folder (hundreds of files), say how many there are and ask whether to go through it whole or subfolder by subfolder.

Also collect the **references** between files: Markdown links, wikilinks (`[[...]]`), paths in `CLAUDE.md`/README trees, code imports, paths in config files.

### 3. Propose (before touching anything)

Group by what the content is about (a project, a procedure, a topic), not by file type, unless the folder is clearly an archive by type or date. Keep what already works: don't reshuffle a structure that only needs renames.

```markdown
## Organize: <folder> (<N> files, <D> folders)

**What this folder is:** <one or two lines>

**Now:**
<tree>

**Proposed:**
<tree>

| Now | Proposed | Why |
|---|---|---|
| `Scan 0001.PDF` | `docs/dni-frente.pdf` | front of the ID card |
| `aire-mza/` | `mendoza/` | ... |

**References to update:** `CLAUDE.md:22` (tree), `matrimonio/00-overview.md:23` ([[../aire-mza/00-overview]]), ... (every `CLAUDE.md`, `AGENTS.md` and README that mentions what moves, in this folder or a parent)
**Left alone:** `CLAUDE.md`, `.git/`, ...
**To `_to_delete/`** (suggested, nothing is deleted): `old-copy.pdf` (same content as `dni-frente.pdf`), ...
**Couldn't read:** ...

**Questions:**
1. Separator: `-` (default) or `_`?
2. <anything unclear about what a file is or where it belongs>
```

Then stop and wait for answers. The user may approve all of it, part of it, or change names: apply exactly what they approve.

### 4. Apply on approval

- Create new folders first, then move and rename files, then rename folders (deepest first), so no path changes under a pending move.
- **Never overwrite.** If a target name exists, stop on that item and ask.
- **Never delete.** Anything to remove goes to `_to_delete/` at the top of the folder, keeping its relative path, and the user deletes it themselves. Folders left empty go there too, or stay and get reported.
- Inside a git repository, use `git mv` so history follows. Don't commit unless asked.
- On a case-insensitive file system (macOS, Windows), a change that only differs in case (`Notes.md` → `notes.md`) goes through a temporary name.

### 5. Fix references

For every old path and old name, search the folder (and the project root, if the folder is inside a repo or a notes workspace with its own `CLAUDE.md`) and update each reference to the new path:

- Markdown links and wikilinks, written relative to the file that contains them.
- `CLAUDE.md`, `AGENTS.md`, README and index notes, whenever they exist: the layout tree, every path or folder name they mention, and any description of a file or folder that moved or was renamed. Check the ones inside the folder **and** the ones in parent folders up to the project root, since a parent's `CLAUDE.md` often describes this folder. If the user picked a separator different from the one these files record as the convention, update that convention line too.
- Imports and paths in code and config.

Edit in place, changing only the path, never retyping the file.

### 6. Verify

- Search again for every old path and name: zero hits, or list each leftover and why it stays.
- Show the final tree.
- Report in a few lines: what moved, what was renamed, which references changed, what went to `_to_delete/`.

## File mode

1. **Read the file** (same rules as folder mode, step 2) and look at its folder: sibling names show the local convention, and dates or prefixes already in use.
2. **Propose a name** following the naming rules: one recommendation and, when useful, one or two alternatives, each with `-` and `_` variants where it matters. Say in one line what the file is, so the user sees why the name fits. Ask which separator (`-` by default). Then stop and wait.
3. **On approval**: rename in place (with `git mv` inside a repo), never overwriting.
4. **Fix references** to the old name (folder mode, step 5), searching the file's folder and the project root.
5. **Verify**: search for the old name again and report what changed.
