# organize

Organize a folder or rename a file, without breaking links.

Point it at a messy folder and it reads everything inside first: every file, every subfolder, PDFs, images, notes. Then it proposes a structure and clean names, and waits. Once you approve, it moves and renames, fixes every link and path that pointed to the old names (wikilinks, Markdown links, the layout in `CLAUDE.md`, imports), and checks that nothing still points to the old names.

## Install

```text
/plugin marketplace add schmigui-dev/skills
/plugin install organize@schmigui
```

## Usage

| Command | Does |
|---|---|
| `/organize <folder>` | Scans and reads the whole folder, proposes a structure and names, applies what you approve, fixes references, verifies. |
| `/organize <file>` | Reads the file and proposes a name that says what it is. Renames on approval and fixes references to it. |

## Names

Lowercase ASCII, with one separator between words. You choose:

- `-` kebab-case: `2026-03-factura-personal.pdf` (the default)
- `_` snake_case: `2026_03_factura_personal.pdf`

Accents and `ñ` are stripped, document dates go first as `YYYY-MM-DD`, order prefixes like `00-overview.md` stay, and names that tools require (`README.md`, `CLAUDE.md`, `package.json`…) are left alone.

## Safety

- Changes nothing until you approve the proposal.
- Never deletes: anything to remove goes to `_to_delete/` for you to delete yourself.
- Never overwrites an existing file.
- Uses `git mv` inside a repo and doesn't commit.
- Runs only when you type it. Claude never invokes it on its own.
