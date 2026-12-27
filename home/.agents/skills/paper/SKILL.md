---
name: paper
description: Work with Paper (paper.design) files and design systems through the Paper MCP. Covers file placement, component-only building, cross-file copying, and design-system lifecycle (setup, tokens, options, iteration, review, landing). Use before creating, cloning, reading, or drawing in Paper, or when the user mentions Paper or an app.paper.design link.
---

# Paper

The server's own guides explain drawing. This skill adds what they leave out: where work goes, component-only rules, cross-file copying, MCP traps, and the design-system lifecycle (references below).

## Before the first write

1. Read `get_guide({ topic: "paper-mcp-instructions" })` once per session, `components/using` before placing instances, and `components/creating` before writing a component.
2. Resolve the file ID from the user's link or `list_resources`. Do not type it from memory: IDs look alike, and a wrong one opens a real file. Check the file name at the top of every reply.
3. Read before you draw. The user may have edited the file since you last saw it. They cannot undo your changes.

## Where new work goes

Components and tokens belong to one file. There is no shared library: importing another file's component ID fails, and `duplicate_nodes` cannot reach another file.

| The work | Where |
| --- | --- |
| Explorations that use a design system | A new page in the system file, named like its neighbours (for example `Explore · Save bar`) |
| Work the user wants kept separate | A new empty file, plus the components it needs, copied with the script below |
| A full snapshot or a throwaway evaluation | `create_file` with `cloneFileId`, after saying that it copies every page |

## Build with components only

1. List the file's components with `get_basic_info` and read the closest matches, group and shell components included (page shell, sidebar, filter bar, table), before writing any JSX.
2. Build the whole view from instances (`write_jsx` + `paper:components/`). Plain layers are only for what goes in a slot: an icon, a styled label, a spacer.
3. When a component does not fit, work in this order: another prop, slot or variant; another component; then fix the component at its source. Compare with its code, make the change additive with the old look as the default, apply it in the system file and any copy in use, and confirm that artboards already using it look the same. If the code has the same gap, fix the code too.
4. Never draw around a gap, and never accept a worse result because a component lacks an option.

When changing an existing page, ask for a capture of the live page from Paper's browser extension. Use it as the reference to match, not as layers to design with. Check it against the running page: a capture can drop gaps between inline text, thicken scaled lines, and shift alignment. Never invent controls the page does not have.

Do not clone a file to borrow its components. The clone carries every page, and its components stop following the original.

Adding a page to the system file changes no component. Changing how a component looks by default changes every instance in the file, so ask first. An additive option does not need asking.

## Design-system lifecycle (load on demand)

For projects maintaining a `paper-ds.json` manifest (e.g. `design/paper/paper-ds.json`), **query `paper-ds.json` with `jq` — never read the whole file into context** (it can exceed 700 KB). Load [references/ds-canvas.md](references/ds-canvas.md) before writing to a design-system file, [references/ds-versioning.md](references/ds-versioning.md) when updating revisions, and the matching playbook:

| Request | Reference |
| --- | --- |
| Canvas drawing rules, dark-mode tokens, artboard placement, Paper limits | [references/ds-canvas.md](references/ds-canvas.md) |
| Manifest schema & revision checkpoints (`schemaVersion: 2`) | [references/ds-versioning.md](references/ds-versioning.md) |
| Explore / compare directions (component, block, or page option sheets) | [references/ds-explore.md](references/ds-explore.md) |
| Iterate on selected nodes, review in context, or land approved design/code | [references/ds-change.md](references/ds-change.md) |
| First-time setup, sync/pull tokens, or organize/audit pages | [references/ds-setup.md](references/ds-setup.md) |

Core DS invariants:
- Re-read source and Paper before every round; preserve user canvas edits as new input.
- Keep baseline, proposed draft, approval, and implementation strictly separate. A recommendation or selection is not approval, and approval is not implementation.
- Keep critique, findings, and comments in chat — never drawn on option or review sheets.

## Copy between files

`scripts/paper-copy.mjs` copies components with the components and tokens they depend on, and artboards with their instances. It needs Paper Desktop open. It only adds; it never updates or deletes.

```bash
node ~/.agents/skills/paper/scripts/paper-copy.mjs --from <fileId> --to <fileId> --components Button,Input
node ~/.agents/skills/paper/scripts/paper-copy.mjs --from <fileId> --to <fileId> --artboards <id>,<id> --page <pageId>
```

1. Run it without `--apply` and read the plan. A component or token that already has the same name in the target is reused, even when it differs; the plan warns about differences.
2. Run it again with `--apply`. Running the artboard copy twice makes two copies.
3. Screenshot the original and the copy, and compare them.

Not copied: overrides on instances (the plan warns), comments, artboard positions, and artboards without content. Images are untested. A copy does not follow later changes to its source.

## Scripting Paper

Paper Desktop serves MCP over HTTP at `http://127.0.0.1:29979/mcp`, so a script can do bulk reads and copies without passing the contents through the conversation. Tool names there have no `paper_` prefix. `get_basic_info` on a design-system file can be 70 KB or more, so save it to a file and print what you need. The first text part of each reply is the file header; the result is the last one.

## Traps

- The first screenshot of an artboard can differ from later ones. Before calling a component change a regression, take the screenshot again.
- A new file has no tokens. A component that uses a missing token is rejected, so create tokens first.
- `create_tokens` reports errors per token while the call succeeds. Create an alias after the token it points to.
- `create_page` puts the page after the one the user is viewing. Move it with `arrange_pages`, which needs the complete page list, dividers included.
- `get_jsx` leaves out an artboard's width and height. Read them with `get_computed_styles`.
- Writing `get_jsx` output back drops instance overrides.
- A component prop typed as text takes plain text only. Markup passed to `update_props` or `set_text_content` shows as raw code, and elements passed in JSX are dropped for the default label without an error. Screenshot after setting labels.

## Finish

Call `finish_working_on_nodes`, link the page, and name what you changed without node IDs. Before archiving a file, even one you created, look for frames you did not make: the user may be working in it. Archive scratch files you created; archiving can be undone with `unarchive_resources`.
