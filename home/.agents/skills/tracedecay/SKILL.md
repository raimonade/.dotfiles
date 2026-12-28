---
name: tracedecay
description: Local setup for standalone TraceDecay (CLI, MCP, Pi extension, and T3 Code plugin) for structural code queries without a daemon. Load before calling TraceDecay CLI/MCP tools when `t3_project_code_query` is unavailable or you need source/range/survey reads.
---

# TraceDecay (local setup)

Standalone TraceDecay (`v1.0.0-beta.142+`, `~/.local/bin/tracedecay`) reads any Git checkout directly through its local native Node addon—**no daemon, no `tracedecay init`, and no per-worktree disk copies**. Its shared in-memory word index deduplicates unchanged files across worktrees, is never written to disk, and frees memory after 15 idle minutes.

Check availability once if unsure: `tracedecay --list-operations` (exit 0 lists all supported flags and exact JSON schemas). If `tracedecay` is absent or errors, fall back to `rg` and direct file reads; do not install or reinstall unasked.

## Transport by host

- **T3 Code (`tracedecay/workspace` plugin):** prefer `t3_project_code_query` (pass the thread ID for its registered worktree). It runs the same in-memory engine against your branch's checkout, including `packages/`.
- **Pi:** native `tracedecay_*` tools from `~/.pi/agent/extensions/tracedecay-standalone.ts`:
  - `tracedecay_project_code` (`--project-code`): `status`, `freshness`, `search`, `symbols`, `callers`, `callees`, `references`, `impact`, `tests`, `dead-code`, `path`
  - `tracedecay_code_source` (`--source`): exact symbol source body
  - `tracedecay_source_range` (`--source-range`): bounded line range
  - `tracedecay_survey` (`--survey`): repository overview / directory survey
- **Claude Code:** user MCP server `tracedecay` (`tracedecay . --mcp`, `TRACEDECAY_MCP_ANSWERS=text`) exposing `tracedecay_project_code`, `tracedecay_code_source`, `tracedecay_file_impact`, and `tracedecay_survey`.
- **Antigravity / Gemini & Shell:** invoke the CLI directly at the checkout root (linked worktrees work directly—no main-checkout rerouting):
  ```sh
  tracedecay . --project-code '{"operation":"search","text":"foo"}'
  tracedecay . --project-code '{"operation":"callers","symbol":{"filePath":"src/a.ts","name":"foo"}}'
  tracedecay . --project-code '{"operation":"tests","symbol":{"filePath":"src/a.ts","name":"foo"}}'
  tracedecay . --source '{"symbol":{"filePath":"src/a.ts","name":"foo"}}'
  tracedecay . --source-range '{"path":"src/a.ts","startLine":1,"endLine":40}'
  tracedecay . --survey '{"directory":"","offset":0,"branches":false}'
  tracedecay . src/a.ts foo
  ```

## Checking evidence

Always inspect `coverage` and `freshness` in the answer. On large repositories, a partial sample can omit callers; reaching tests are static candidates until you run the test itself.
