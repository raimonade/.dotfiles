# Paper Design-System Canvas Rules

Load before any design-system write to a Paper file, and whenever a screenshot comes back blank, artboards overlap, a node ID lookup returns the wrong ID, or dark mode needs to be drawn.

## Before the first write

1. Call `get_basic_info` with the target `fileId` and verify `file.id` on the response. A write to the wrong file cannot be undone.
2. Query `paper-ds.json` with `jq` (never read the full file into context — it can exceed 700 KB) and check [ds-versioning.md](ds-versioning.md). Missing manifest → [ds-setup.md](ds-setup.md); never restart setup on an existing system.
3. Call `get_font_family_info` for every family before writing text. A missing weight falls back silently and breaks every measurement after it.
4. Call `get_tokens` and compare `contentHash` with the manifest. A different hash means tokens changed outside your session; re-read before trusting names. Checkpoint existing artwork and user edits before overwriting. Never relabel a token-bound live frame as a frozen historical version.

## Writing

- One visual group per `write_jsx` call (`write_html` is deprecated). Small writes keep failures local while the user watches live.
- Flex only. No `margin`, `display: grid`, `display: inline`, or tables.
- Font sizes in `px` (never `< 12`), letter spacing in `em`, line height in `px`.
- Set `layer-name` on every structural element so later runs find nodes by name.
- Use tokens as `var(--name)` everywhere Paper accepts them (`color`, `padding`, `gap`, `border-radius`, `font-size`, `line-height`, `letter-spacing`). Never hardcode a value that exists as a token.
- Read new node IDs from `createdNodes[0].id` in the **last** content item of the response (the first item is the file header containing the file ID).
- Reuse real component instances (`paper:components/` imports in `write_jsx`) or `duplicate_nodes` for sheet templates.
- Fix small defects with `update_styles` or `set_text_content`; never delete and redraw for a minor fix.
- Always call `finish_working_on_nodes` when done.

## Dark mode

Paper tokens hold one value and frames cannot override a variable for children, so dual-theme systems split tokens:
- Light roles: `--color-ground`, `--color-ink`
- Dark roles: `--color-dark-ground`, `--color-dark-ink`

Query `themes` in `paper-ds.json` with `jq`:
- `["light", "dark"]`: show a light and dark stage side by side; never mix themes inside one frame.
- Single theme (`["light"]` or `["dark"]`): one stage per option using plain role names (`--color-ground`), never drawing an unshipped theme.

Reserve neon-pink `comment` / `comment-subtle` roles in Foundations only; never draw pins, comment cards, or findings on sheets, and never use them for product UI.

## Reading back & canvas text

- A screenshot right after a write can be blank or stale. Call `get_tree_summary`, then screenshot again (`setTimeout` is undefined in codemode). Screenshot at scale 1 (scale 2 only for small text).
- Paper's canvas is dark: text on an unfilled artboard uses `var(--color-canvas-text)` / `var(--color-canvas-muted)`.
- `create_artboard` ignores `backgroundColor: transparent` and fills white. For transparent overviews, call `update_styles` with `background: none`, then check `get_computed_styles`. Place overviews at 760px wide, no padding, `left: 0`, `≥ 80px` above the row.
- Artboard padding set at creation (`paddingInline`) can be immutable later; if wrong, create a new artboard, `move_nodes` children into it, and delete the old one.

## Placing artboards

- Set `left` and `top` explicitly in rows **80px apart** (`create_artboard` can overlap an old artboard after `move_nodes`). Compute row width from actual stage widths + resolved DS gaps and padding.
- A `fit-content` artboard reports `null` / `?` height — read height from screenshots.
- Never set an artboard's `top`/`height` while fixing a child (`find_nodes` by `position: absolute` includes the artboard). Select children by ID.
- `move_nodes` with `parentId: "root"` drops the frame's width and height — restore both immediately.

## What Paper cannot do (record in manifest `divergences` when relevant)

- `color-mix()` inside an SVG fill is flattened — resolve to a plain color first.
- SVG noise filters do not render — use a noise PNG via `paper-asset://`.
- Fonts load at launch — after installing a font, Paper must be quit and reopened.
- `paper-gen://` generates images only when explicitly asked.
- Never leak private working-file URLs/IDs into public docs or examples.
