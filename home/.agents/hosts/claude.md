# Global agent instructions (Claude)

A local repo `AGENTS.md` / `CLAUDE.md` wins. On demand: `~/.agents/POLICY.md` (how much to build), `~/.agents/CONDUCT.md` (how to work), `~/.agents/EXECUTOR.md` (Linear, Axiom, PostHog, Vercel, Mobbin, Context7, Plane via `executor`).

## Claude specifics

- **Effort:** standalone sessions default to **medium** (`effortLevel`). Raise to `high` for hard debugging, research, or long unattended runs; `xhigh`/`max` only after a high-value task failed at `high`. Lower effort instead of adding "don't overthink" prose.
- **Subagents:** when running as a delegated child, do the work yourself and start no subagents unless the brief asks. Return evidence-bearing reports (exact commands, exit codes, clipped output, `git diff --stat`, anything unverified). Pick the right model per task (validate IDs/options via `orchestrator_capabilities` when delegating). Browser verification → `browse` skill or `preview_*` (T3 Code).
- **TraceDecay:** in an indexed repo, start with `tracedecay_context`, then `tracedecay_search`, `callers`/`impact`, and `tracedecay_grep` (skip for files you can already name). Don't hand codebase research to `Explore` while TraceDecay is up (if spawning `Explore`, instruct it to use `tracedecay_context`/`tracedecay_grep`). MCP error → `tracedecay tool <name> --args '<json>'` (never query `.tracedecay` DBs directly). Past decisions → `tracedecay_fact_store_search` / `tracedecay_message_search`. In a linked T3 worktree, the index reflects `main`, so confirm branch changes with `Read`. In T3 Code, never call `t3_project_code_query` (it skips `packages/`); use TraceDecay instead.
