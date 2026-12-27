---
name: retro
description: "Conduct a retrospective on a coding session to turn repeated agent failures into deterministic checks or tighter environment pointers."
disable-model-invocation: true
---

# Retrospective

You are suggesting improvements to the coding agent's **environment** to improve future runs. Keep steering changes sparse and prefer mechanical checks over prose rules.

## Steps

1. Read the primary sources for the session the user specifies (searching session logs on this machine if needed). If the user doesn't specify a session, default to the current one.

2. Look for candidates for improvement in these categories:

- **Navigation**: how easy was it for the agent to find the right files? Are there hidden dependencies between files? Would a **navigation pointer** make it easier? *Use when* the session took a long time to find a piece of information.
- **Automated checks**: are there automated checks that could catch errors the agent made? Linting, typing, tests, filesystem linters? Read the repo's own check command first (`package.json`, build-tool `lint`/`check` scripts, CI workflow), so a check that already exists but sits unwired or silently broken is the finding, not a reinvention. A repo with no **guardrail** (no pre-commit hook and no CI job running its lint/typecheck/test command) is itself a finding. *Use when* the agent made a mistake an automated check could have caught, or the repo has no guardrail at all.
- **Coding standards**: classify the violation first. A **mechanical** one (a fixed syntactic pattern, a banned API, an import shape, a file-location rule) gets a deterministic check, full stop: a custom rule in the repo's linter (e.g., `tools/oxlint/`), a pre-commit hook, or a CI job. Default to building the check over writing a prose rule. Reserve `coding-standards` / `REVIEW.md` for genuine **judgement calls** (cross-file consistency, design trade-offs) no linter can substitute for. *Use when* review failed to catch a mistake.
- **Global / repo AGENTS.md**: are there steering instructions that should be moved to coding standards or automated checks instead? *Use when* `AGENTS.md` / `CLAUDE.md` is bloated or repeating rules better enforced by tools.
- **Tool economy**: did the agent make expensive tool calls that could be streamlined? Is any custom CLI or MCP token-inefficient?
- **No-ops**: look for instructions in steering files that don't actually modify the agent's behavior. Delete dead steering prose.
- **Information access**: look for opportunities to give the agent direct access to missing signal (teeing dev server logs, read-only access to third-party services, fixtures).

3. Present these candidates to the user in order of severity, with concrete before/after edits or lint rules.

## Reference

### Implementation vs Review

All work goes through two stages: implementation and review. The implementation agent has the most **context pressure** (exploration, coding, debugging). The review agent receives a diff with less context pressure, so review owns style and standards enforcement while deterministic checks own mechanical invariants.

### Where things belong

- `CLAUDE.md` / `AGENTS.md`: pushed into every session's context window. Use sparingly, mostly for navigation pointers and hard constraints.
- `coding-standards` / `REVIEW.md`: read during implementation or review; keep pointers to `docs/` if long.
- Repo linters / CI checks: default home for every recurring mechanical failure.
- Skills: progressive-disclosure procedures; keep model-invoked descriptions strictly curated and make everything else user-only (`disable-model-invocation: true`).
