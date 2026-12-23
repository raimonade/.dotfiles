---
name: paper
description: Work with Paper (paper.design) files through the Paper MCP. Covers where new work goes, how to reuse components, and copying components, tokens or artboards from one Paper file to another. Use before creating, cloning, reading or drawing in a Paper file, and when the user mentions Paper or an app.paper.design link.
---

# Paper

The server's own guides explain drawing. This skill adds what they leave out: where work goes, what cannot cross files, and how to copy the parts you need. For design-system work, also load `paper-ds-canvas` and the matching `paper-ds-*` skill. Where those say `write_html`, use `write_jsx`; Paper has deprecated the former.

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

Show a change to an existing page on a copy of that page, never on a simplified redraw. Ask the user to capture the live page with Paper's browser extension if there is no capture yet, `duplicate_nodes` it, and rearrange the real layers. Build every control you add or move from the file's components: list them with `get_basic_info` and read the closest match, including group components such as a filter bar, before drawing anything. Captured layers may stay for content you do not change. Never invent controls. Check the capture against the running page first: it can drop gaps between inline text, thicken hover-only or scaled lines, and shift alignment in flex and table cells.

Do not clone a file to borrow its components. The clone carries every page, and its components stop following the original.

Adding a page to the system file changes no component. Updating a component changes every instance in the file, so ask before doing that during an exploration.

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

- A new file has no tokens. A component that uses a missing token is rejected, so create tokens first.
- `create_tokens` reports errors per token while the call succeeds. Create an alias after the token it points to.
- `create_page` puts the page after the one the user is viewing. Move it with `arrange_pages`, which needs the complete page list, dividers included.
- `get_jsx` leaves out an artboard's width and height. Read them with `get_computed_styles`.
- Writing `get_jsx` output back drops instance overrides.
- A component prop typed as text takes plain text only. Markup passed to `update_props` or `set_text_content` shows as raw code, and elements passed in JSX are dropped for the default label without an error. Screenshot after setting labels.

## Finish

Call `finish_working_on_nodes`, link the page, and name what you changed without node IDs. Before archiving a file, even one you created, look for frames you did not make: the user may be working in it. Archive scratch files you created; archiving can be undone with `unarchive_resources`.
