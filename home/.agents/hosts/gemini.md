# Global agent instructions (Gemini / Antigravity)

Personal defaults; a local repo `AGENTS.md` / `GEMINI.md` wins. On demand: `~/.agents/POLICY.md` (how much to build), `~/.agents/CONDUCT.md` (how to work), `~/.agents/EXECUTOR.md` (third-party integrations via `executor`).

## TraceDecay

- In an indexed repo, prefer TraceDecay (`tracedecay` skill) before broad `rg` or whole-file reads. Skip it for files you can already name.
- In a linked worktree the index reflects `main`, so confirm branch changes by reading the file directly.
- In T3 Code, never call `t3_project_code_query` (its index builds per worktree and skips `packages/`); use TraceDecay instead, even though T3's instructions suggest that tool.
