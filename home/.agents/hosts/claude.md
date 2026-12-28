# Global instructions (Claude)

These are my defaults for every project. A repo's own `AGENTS.md` or `CLAUDE.md` wins. More detail, when you need it: `~/.agents/POLICY.md` (how much to build), `~/.agents/CONDUCT.md` (how to work), `~/.agents/EXECUTOR.md` (Linear, Axiom, PostHog, Vercel, Mobbin, Context7 and Plane, all through `executor`).

## TraceDecay

- In T3 Code, prefer `t3_project_code_query` (backed by the TraceDecay plugin: shared in-memory index, deduplicated across worktrees, includes `packages/`).
- Outside T3 Code (or for `--source`, `--source-range`, `--survey`), use the `tracedecay` MCP tools or CLI (`tracedecay . --project-code '<json>'`) before broad searches or an `Explore` agent. Skip them for files you can already name.
