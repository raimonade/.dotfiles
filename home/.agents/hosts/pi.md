# Global agent instructions (Pi)

Personal defaults; a local repo `AGENTS.md` wins. On demand: `~/.agents/POLICY.md` (how much to build), `~/.agents/CONDUCT.md` (how to work), `~/.agents/EXECUTOR.md` (third-party integrations via `executor`). Pi workspace layout: `~/.pi/AGENTS.md`.

## Pi specifics

- **Models & subagents:** a Pi subagent `model` is always an exact id from `~/.pi/agent/settings.json` (never guessed). `reviewer` and `scout` are read-only; lanes needing a shell or file writes go to `worker` or `delegate`. Put lane briefs >2 KB in a file and pass its path (workflow args cap at 16 KiB).
- **TraceDecay:** in T3 Code, prefer `t3_project_code_query` (backed by the TraceDecay plugin: shared in-memory index, deduplicated across worktrees, includes `packages/`). Outside T3 Code, explore with `tracedecay_project_code`, `tracedecay_code_source`, `tracedecay_source_range`, and `tracedecay_survey` before `rg` or whole-file reads. Skip them for named files or prose. Details: `tracedecay` skill.
