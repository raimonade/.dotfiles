# Exploring & Comparing Directions in Paper

Load [ds-canvas.md](ds-canvas.md), [ds-versioning.md](ds-versioning.md), and [comparisons.md](comparisons.md). Optional reference gathering: [references.md](references.md) and [figma.md](figma.md).

## Workflow

1. Query `paper-ds.json` with `jq` for the subject's baseline, revisions, and `themes`; read current source and Paper artwork. Checkpoint observed state before mutating if either drifted.
2. State the decision in one sentence and pick the matching comparison from [comparisons.md](comparisons.md) (open structural alternatives, Current/Proposed, state matrix, content stress, themes, widths, context, or optional slot).
3. Pin real labels, data shapes, counts, and surrounding product UI. Keep content identical across structural alternatives; vary content only for explicit state or stress checks.
4. Use real component instances (`paper:components/`), supported roles, scale steps, and shipped themes. Flag any new prop/token as a proposal in chat rather than inventing APIs silently.
5. For open exploration, show **3–6 genuinely distinct ideas** (two ideas differing only in color/spacing count as one). For Current/Proposed, With/Without, or state checks, draw only the actual conditions.
6. Clone the user's current `TEMPLATE` sheet frame ([template.md](template.md)), preserving their spacing, logo slot, and optional parts; remove unused optional slots (`Optional Logo`, `Optional Trade-off`, `Optional Notes`). Never overwrite a previous round.
7. Include the real baseline first for revisions. Verify screenshots against pinned content; keep critique/findings in chat, never on the sheet.
8. Record drafts, parent baseline, source, tokens, and evidence in the manifest. Nothing becomes canonical merely because it was recommended.

## Stage Formats by Subject

| Subject | Template | Stage Size | Structural Axes (Open Exploration) | Key Checks |
| --- | --- | --- | --- | --- |
| **Component** (badge, tile, toast, input, menu) | `Sheet Component` | 3 across, `320×200` per theme, real pixel size centered (never scale to fill) | Primary figure placement/size; secondary data carrier; bounding (card/rule/field/none); color role | Stage surface must contrast with component (`raised` on `surface`); include longest real value; add 2-state strip only when states change the decision |
| **Block** (section of components: pricing, settings card, empty state, list) | `Sheet Block` | 2 across, `480×320` (or real container width) per theme; stub surroundings with flat `surface` + hairlines (no competing chrome) | Change ≤ 2 axes per option: part order, grouping, primary action placement, upfront vs behind click, density | Compose from real components; check muted text in dark theme; add narrow-width stage if container resizes |
| **Page** (full screen or flow step) | `Sheet Page` | 3 across, `480×600+` (`fit-content`); for wide product UI use `1120px` wide with light/dark in separate rows | What the page leads with (name options for their lead), column/tab division, first user action, what is hidden | Pin one concrete user scenario in the context line; clone shell (sidebar/header) once into all options; options must look distinct at thumbnail size and answer the scenario's first question in the top third |
