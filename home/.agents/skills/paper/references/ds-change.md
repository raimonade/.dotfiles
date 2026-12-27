# Iterating, Reviewing & Landing Paper Designs

Load [ds-canvas.md](ds-canvas.md) and [ds-versioning.md](ds-versioning.md). Query `paper-ds.json` with `jq` (never read it whole).

---

## 1. Iterate on Selected Nodes

Start from what the user selected and edited on canvas, not the original prompt.

1. Read every named node (`get_node_info`, `get_tree_summary`, `get_jsx`, screenshot) and compare against the last checkpoint. User edits are new input, never damage to normalize away.
2. Restate the bounded change in one sentence ("keep these two" means refine only those two — don't regenerate rejected options).
3. Checkpoint starting artwork. Clone into a new round when preserving comparison history; edit working drafts in place only when explicitly asked. **Never edit canonical, approved, or locked artwork in place.**
4. Apply targeted edits (`update_styles`, `set_text_content`, `move_nodes`, real component instances). Label unsupported API/token changes as proposals in chat.
5. Use the smallest comparison from [comparisons.md](comparisons.md) (Current/Proposed for spacing, content stress for long errors). Verify survivors in real surrounding context, shipped themes, and real container widths (grow stages rather than shrinking the subject).
6. Record the new draft revision and parent lineage. Don't archive rejected options until the user chooses or asks to clean up.

---

## 2. Review One Subject in Context

Verify a single design/revision without inventing alternatives unless asked.

1. Read exact selected nodes, source, and revision. If source and Paper disagree, clarify which design is under review; checkpoint unrecorded user edits first (reviewing an unchanged revision allocates no new revision).
2. Reuse an existing display or clone `Sheet Review` (Focus, relevant States, In context; drop empty sections and unshipped themes). Reflow at real container widths (never show a 320px screenshot as 200px).
3. Check scale values, semantic roles, contrast, content stress, states, optional slots, and neighbor fit. Run real product checks for behavior (Paper screenshots cannot prove keyboard/focus/loading behavior).
4. Record the examined revision, token snapshot, evidence, and unresolved findings in the subject's `reviews` (clear `needsReview` only when all checks pass under current tokens/source).
5. Report concise findings (`location`, `problem`, `fix`) and what was not tested **in chat** (never draw comments/pins on the sheet; never modify native Paper comment threads without explicit permission).

---

## 3. Land an Approved Decision

Closes the loop from exploration to canonical Paper and (when explicitly asked) code.

1. Confirm the exact approved revision and whether the user asked for **design adoption only** or **implementation too**. Never turn "looks promising" or "keep these two" into approval.
2. Capture the previous canonical artwork and token snapshot. If artwork, source, or tokens materially changed since approval, checkpoint a new draft, mark `needsReview: true`, and get fresh approval — never transfer approval to different artwork.
3. Promote approved artwork to its canonical component/block/page location (`Components` remains an index). Update `node`, `currentRevision`, page mappings, and usage notes from actual approved behavior (never document nonexistent props). Protected `Foundations` / `TEMPLATE` edits need explicit permission.
4. **Design-only adoption:** stop at status `approved`, leave `implementedRevision` unchanged, and report remaining code drift.
5. **Implementation (when asked):** read values with `get_jsx` + `get_computed_styles` (screenshots verify fidelity, not source values). Implement using existing codebase components and APIs (not generated div trees), scoped to the approved subject. Ask before widening component APIs, adding dependencies, or changing global semantic tokens.
6. Run the repo's checks and visually compare the running app against the approved Paper revision (same content, states, themes, widths). Refresh canonical Paper instances from verified implementation if needed, and mark `implemented` / advance `implementedRevision` only after verification passes.
7. Archive retired rounds only with agreement (keeping history; never move revision counters backward). Commits, pushes, PRs, and native comment changes require their own authorization.
