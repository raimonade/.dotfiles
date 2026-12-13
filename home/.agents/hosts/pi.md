# Global agent instructions (Pi)

Personal defaults; a local repo `AGENTS.md` wins. On demand: `~/.agents/POLICY.md` (how much to build), `~/.agents/CONDUCT.md` (how to work), `~/.agents/EXECUTOR.md` (third-party integrations via `executor`). Pi workspace layout: `~/.pi/AGENTS.md`.

## Pi specifics

- **Models & subagents:** a Pi subagent `model` is always an exact id from `~/.pi/agent/settings.json` (never guessed). `reviewer` and `scout` are read-only; lanes needing a shell or file writes go to `worker` or `delegate`. Put lane briefs >2 KB in a file and pass its path (workflow args cap at 16 KiB).
- **TraceDecay:** in an indexed repo, explore with `tracedecay_*` before `rg` or whole-file reads (`context`, `search`/`find_exact_symbol`, `grep`, `source_outline` → `source_body`, `callers`/`impact`, `affected`/`test_map`). Named files, prose, unindexed files, or daemon down → plain tools (don't restart daemon unasked). In a linked T3 worktree, the index reflects `main`, so confirm branch changes with `read`. Details: `tracedecay` skill. In T3 Code, never call `t3_project_code_query` (it skips `packages/`); use TraceDecay instead.
