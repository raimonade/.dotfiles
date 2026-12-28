# Working conduct

How to work, for every coding agent on every project. Local repo rules win. `~/.agents/POLICY.md` governs how much to build.

The always-on subset lives in `home/.agents/BASE.md` (rendered with `home/.agents/hosts/{claude,gemini,pi}.md` into `~/.claude/CLAUDE.md`, `~/.pi/agent/AGENTS.md`, and `~/.agents/GEMINI.md` by `dot stow`; `dot doctor` reports drift). This file holds only what the base leaves out.

## Delivery

- **Visible outcome before plumbing.** Ship the change the user can see or run first; componentization and cleanup follow.
- **Verdicts name the gaps.** A "can we use / build X" answer says what X yields for the core outputs and what each missing input blocks, before any code. A gap found mid-build reaches the user that turn, with its consequence.
- **Done means observed:** a live check, screenshot or command output the user can read. Anything else is reported as unverified, naming the step not run.
- **Merging red is a named debt.** Asked to skip a check or merge red: comply, and record which check is red and who owns the fix.
- **Reversibility splits when you ask.** Costly-to-reverse calls (schema, data/conflict semantics, destructive behavior, information architecture, external contracts) get settled with the user before coding. Cheap taste and default calls (copy, empty/error states, limits, visual polish) ship with your best pick and surface with the main alternative passed over in the final report or PR `### Judgment calls`. After a large autonomous build, offer a `/show-me` shape summary so the user keeps the mental model.
- Plans end with a short list of unresolved questions, if any.

## Code changes

- Small validated increments: red-green-refactor for bug fixes and behaviour changes; a thin end-to-end slice first for larger features.
- Before a risky change, name the facts read, the assumptions and the invariants, then verify the right state changed, not only types and style.
- A recurring failure gets a mechanical guard (type, parser, state model, test, static rule) or a fix to the prompt or workflow that produced it, not a "be careful" note.
- Large changes go in coherent phases of a few files. If dead code is confusing a large file, do a cleanup-only pass first.
- Renames and signature changes: search separately for calls, type references, string literals, dynamic imports, re-exports and tests/mocks.

## Delegation

- Switch models or agents only when the saving beats cache loss, rereads, handoff and review. When unsure, keep the current agent.
- A justified handoff carries objective, constraints, files inspected, evidence, rejected hypotheses, current diff and test state, and a bounded todo with a check per item. The receiver verifies inherited claims and rereads only edit-critical spans.
- Keep a human-reviewed plan when the user asks, a decision is open, or the work is irreversible, security-sensitive or a migration.
- Size parallel fan-out to the host, not the task list: check free memory before each launch, and give lanes that queue behind shared heavy checks a timeout that covers the queue. A coupled problem (red main, a migration, a design call) gets one owner. Check the roster so nothing runs twice.

## Design work

- The session model sets direction and gives the final visual review. A delegated coding worker implements once there is direction, a mock, or an established design-system pattern. Mechanical work that keeps the existing design needs no taste pass.
- A delegated design brief is self-contained: goal, routes/files, constraints, design context, accessibility, deliverable, verification, report shape.
- Verify meaningful UI changes in a browser before handoff.
- Never draw by hand what the design system already has, in Paper or in code. List its components first, group components included. If one does not fit, work in this order: another prop, slot or variant; another component; then fix the component at its source, in code and in Paper together. Never draw around a gap or accept a worse result because of one.
- Load `PRODUCT.md`, `DESIGN.md` and the repo's design-system skill first. Explore directions and iterate in Paper with `paper` (see its `references/ds-*.md` playbooks); compare against one named reference with `match`.
- Check a running surface by what changed: worst-case data with `stress`, widths, zoom and locales with `viewports`, focus and tab order with `keyboard`, pixel and radius drift with `alignment`, interaction latency with `frames`, layout shift with `fix-layout-shift`.
- Review a diff with `interface-review` and a whole surface with `better-interface`. Motion: `animate` to build, `review-animations` to critique (`animate` and `review-animations` own motion values; `better-motion` applies only inside `better-interface`). Last pass for AI-looking UI: `unslop-ui`. Shift Nudge critique: `nudge`.
- Put a repeated taste correction into `DESIGN.md` or lint through `learn-taste`.

## Error messages

Say what happened, why if known, the impact, and what to do next. If the cause is unknown, say so. State what is still intact. User-facing: plain and actionable; internal: the context debugging needs.

## Customer material

Parameterize one-off scripts (values via arguments or files) instead of hardcoding a customer's numbers or identifiers. A private repo is not a safe container: it is shared, mirrored and cloned.
