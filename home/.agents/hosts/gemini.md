# Global agent instructions (Gemini / Antigravity)

Personal defaults; a local repo `AGENTS.md` / `GEMINI.md` wins. On demand: `~/.agents/POLICY.md` (how much to build), `~/.agents/CONDUCT.md` (how to work), `~/.agents/EXECUTOR.md` (third-party integrations via `executor`).

## Gemini / Antigravity specifics

- **Orchestration:** when delegating via `delegate_task` (use isolated worktrees when branching/PRing), pick the model that fits the task and validate exact model IDs and options against `orchestrator_capabilities`. Independently verify delegated diffs, test/CI runs, and rendered/live evidence before accepting or merging.
- **TraceDecay:** in an indexed repo, prefer TraceDecay (`tracedecay` skill) before broad `rg` or whole-file reads. In T3 Code, never call `t3_project_code_query` (its index builds per worktree and skips `packages/`); use TraceDecay instead, even though T3's instructions suggest that tool.
