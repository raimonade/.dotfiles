# Paper Design-System Setup, Tokens & Pages

Load [ds-canvas.md](ds-canvas.md) and [ds-versioning.md](ds-versioning.md). Supporting templates: [manifest-example.json](manifest-example.json), [foundations.md](foundations.md), [template.md](template.md), and [naming.md](naming.md).

---

## 1. First-Time Setup / Reconnect

Establishes the baseline for an existing design system; never restarts setup when `paper-ds.json` already exists.

1. Confirm Paper MCP works and resolve `fileId` (use any supplied URL/ID; create a file only if asked). Reuse existing pages/manifest (migrate older schemas rather than resetting node/page IDs or revisions).
2. Locate authoritative sources (tokens, components, stories, docs, assets, optional Figma). Ask unresolved choices in one grouped message: shipped themes, logo files, numbering/letters, stage background, optional slots.
3. Write `schemaVersion: 2` manifest from [manifest-example.json](manifest-example.json) with only observed values (`null` for unknowns).
4. Sync tokens (section 2), build/reconcile `Foundations` ([foundations.md](foundations.md)) and `TEMPLATE` ([template.md](template.md)) without overwriting existing user artwork. For single-theme systems, use one stage per option with plain role names.
5. Organize pages (section 3), import only components needed for the immediate task, capture initial token/baseline snapshots, verify with screenshots, and note that locking finished canonical artboards is manual in Paper.

---

## 2. Token Maintenance (`sync` / `pull` / `generate`)

Pick explicit direction before editing:
- **`sync`:** authoritative code/Figma → Paper.
- **`pull`:** approved Paper values → code.
- **`generate`:** brand-new system (propose OKLCH ramps, semantic roles, verified contrast, and get approval first).

Never silently overwrite Paper edits when both sides changed since the last snapshot — show the conflict and ask which wins.

1. Compare source tokens, Paper tokens, shipped themes, and last snapshot (missing, changed, conflicting, Paper-only). Preserve Paper-only canvas/comment roles; get approval before deleting/renaming shared semantics.
2. Snapshot existing tokens and affected artwork before mutating shared tokens.
3. Apply `create_tokens` / `set_tokens` (inspect every per-entry result; create aliases after their targets) or edit source on `pull`.
4. Verify with normalized CSS units (record precision loss like rounded OKLCH hue in `divergences` instead of looping resyncs). On `pull`, run the repo's checks.
5. Update `tokenSnapshot`/`tokensHash`, refresh Foundation displays without erasing user usage notes, and mark affected subjects `needsReview` (never auto-approve).
6. Keep raw source values/aliases exact (don't invent nearest-step aliases or rename code on import). Dual themes map light → plain `--color-*` and dark → `--color-dark-*` (resolve inherited dark values).

---

## 3. Page Organization & Audit

Canonical page order (see [naming.md](naming.md) for layer/artboard naming):

| Page | Holds | Icon |
| --- | --- | --- |
| `TEMPLATE` | Sheet frames options clone from | `blueprint` |
| *divider* | | |
| `Foundations` | Color, type, spacing, logo, fonts | `swatches` |
| `Components` | Compact index of component pages | `table` |
| One page per component | Canonical baseline (`Button`, `Alert`) | `table` |
| `Blocks` | Sections and composites | `presentation` |
| *divider* | | |
| One page per exploration | Option/review sheets (`Alert exploration`, `Alert review`) | `design` |
| *divider* | | |
| `Archive` | Retired rounds (history preserved) | `paper` |

- `arrow` icon marks the single active working page.
- `create_page` inserts next to the active page — immediately run `arrange_pages` with the full page + divider list, and set names/icons with `update_pages`.
- **Archive** only agreed rounds: snapshot artifact + tokens first, `move_nodes`, update manifest status/IDs (preserve revision numbers and approval/implementation history).
- **Audit** ("is there a better way to organize?"): list unnamed/mixed/orphaned pages & artboards, propose explicit `from → to (why)` moves, ask before moving, preserve intentional user layouts.
