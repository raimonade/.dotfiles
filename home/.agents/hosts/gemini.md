# Global agent instructions (Gemini / Antigravity)

Personal defaults; a local repo `AGENTS.md` / `GEMINI.md` wins. On demand: `~/.agents/POLICY.md` (how much to build), `~/.agents/CONDUCT.md` (how to work), `~/.agents/EXECUTOR.md` (third-party integrations via `executor`).

## TraceDecay

- In T3 Code, prefer `t3_project_code_query` (backed by the TraceDecay plugin: shared in-memory index, deduplicated across worktrees, includes `packages/`).
- Outside T3 Code (or for `--source`, `--source-range`, `--survey`), run `tracedecay . --project-code '<json>'` (`tracedecay` skill) before broad `rg` or whole-file reads. Skip it for files you can already name.
