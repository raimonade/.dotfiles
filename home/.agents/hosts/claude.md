# Global instructions (Claude)

These are my defaults for every project. A repo's own `AGENTS.md` or `CLAUDE.md` wins. More detail, when you need it: `~/.agents/POLICY.md` (how much to build), `~/.agents/CONDUCT.md` (how to work), `~/.agents/EXECUTOR.md` (Linear, Axiom, PostHog, Vercel, Mobbin, Context7 and Plane, all through `executor`).

## TraceDecay

- In an indexed repo, explore code with the TraceDecay tools before broad searches or an `Explore` agent. Skip them for files you can already name.
- In a linked worktree the index reflects `main`, so confirm branch changes with `Read`.
- If its MCP server errors, run `tracedecay tool <name> --args '<json>'`.
- In T3 Code, use TraceDecay instead of `t3_project_code_query`, which skips `packages/`.
