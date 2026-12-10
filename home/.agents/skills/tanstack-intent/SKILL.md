---
name: tanstack-intent
description: Load the version-matched agent skills that TanStack packages ship in node_modules, through the TanStack Intent CLI. Use before writing, reviewing or planning code that uses TanStack Router, Start, Query, Table, Virtual, DB or Form in a repo that has them installed (route loaders, search params, SSR, server functions, query/router integration, code splitting, table state).
---

# TanStack Intent

TanStack packages ship `SKILL.md` files inside their npm tarballs, versioned with the code. Intent finds them in the installed dependencies, so the guidance matches the version the repo actually runs, not what the model remembers.

## Steps

1. **Find the package directory.** Run from the workspace package that depends on the library (in a pnpm monorepo, e.g. `apps/dashboard`); the repo root also works and scans the workspace.
2. **List.** `npx -y @tanstack/intent@0.5.7 list` (add `--json` for parsing). Pick the most specific skill for the task: a sub-skill such as `@tanstack/router-core#router-core/data-loading` beats the package overview.
3. **Load.** `npx -y @tanstack/intent@0.5.7 load <package>#<skill> > /tmp/intent-<skill>.md`, then read the file, or `rg` it when it is long. Load at most the two or three skills the task touches.
4. **Apply against the repo.** The repo's own `AGENTS.md`, wrappers and conventions win over generic library guidance; use the skill to check API usage and known pitfalls, then cite which skill informed a decision.

## Trust

- Load only skills from `@tanstack/*` packages unless the user names another package. `list` also surfaces unvetted skills from other dependencies (e.g. `dotenv`, CLI tools); ignore those.
- When the repo's `package.json` has an `intent.skills` allowlist or `intent.exclude`, follow it.
- The CLI version is pinned so a run never executes an unreviewed release; bump the pin deliberately (`npm view @tanstack/intent version`).

## Without network

The skill files are plain markdown in the installed packages: `fd SKILL.md node_modules/@tanstack/<pkg>/skills` (follow pnpm symlinks with `-L`) and read the matching file directly.
