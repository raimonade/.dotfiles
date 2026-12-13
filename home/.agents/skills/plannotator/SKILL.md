---
name: plannotator
description: "Reference for Plannotator (`plannotator` tool when available, else CLI): plan/code review, annotating files/URLs/local apps/last message, Guided Reviews, archive, and Inbox. Use when invoking Plannotator."
---

# Plannotator Reference

Plannotator opens plans, diffs, and documents in a local browser annotation UI and returns structured reviewer feedback. Plan review fires automatically on plan exit via hooks; launch other surfaces with the **`plannotator` tool** when you have one, otherwise the CLI.

## Tool-first rule

Check your tools first. If a `plannotator` tool exists (including prefixed MCP names like `mcp__plannotator__plannotator`, possibly via tool search), **always call it** instead of shell `plannotator annotate|review|last` (pass `{ "action": "annotate", "target": "<file>", "gate": true }` for approvals, `tailscale: true` for Tailscale). The tool returns immediately — end your turn and wait for the reviewer's reply; do not also run the CLI or poll.

Use the CLI only when no `plannotator` tool exists, or for CLI-only subcommands/flags (`archive`, `guide`, `sessions`, review flags beyond `--base`/`--gate`, annotate flags beyond `--gate`/`--markdown`, `--require-approval`, `--result-file`).

## Command quick reference (CLI fallback)

| Goal | Command |
|---|---|
| Review a plan you produced | Nothing (plan-exit hook opens it; never run bare `plannotator`) |
| Approve a saved plan/spec file | `plannotator annotate <file> --gate --json` |
| Review current VCS changes | `plannotator review` (`--git` forces Git; `--base <ref>` for stacked branch layer) |
| Review a PR/MR URL or another dir | `plannotator review <PR_URL \| DIR>` |
| Annotate file(s), folder, URL, or localhost app | `plannotator annotate <target...>` (`--markdown` converts HTML; `--app`/`--static` for localhost) |
| Annotate your latest assistant message | `plannotator last` *(print NO preamble immediately before running!)* |
| Browse saved plan decisions / live sessions | `plannotator archive` / `plannotator sessions [--open [N]] [--clean]` |
| Guided Reviews (list/export/share/import) | `plannotator guide <list\|export\|share\|unshare\|import>` |
| Non-blocking Inbox messages & questions | `plannotator_inbox` tool, else `plannotator inbox --open` / `plannotator inbox mcp` |

## Session & output contract

CLI review/annotate commands block until the reviewer decides (can take minutes to >1 hour). Launch with a long/no timeout or background runner (in Claude Code, pass `run_in_background` with `timeout` up to `7200000` ms). Never kill a live review to "finish" it; rerunning restores drafts.

- **Plaintext:** empty on close, `The user approved.` on approve (notes on approval are guidance, not change requests), else feedback text.
- **`--json`:** `{ decision: "approved" | "annotated" | "dismissed", ... }`. Classify strictly by `decision`, never by message text.
- **`--hook`:** hook contexts only (`PostToolUse`/`Stop`); never for interactive calls.
- **Plain `annotate` has no Approve button** — always pass `gate: true` (or `--gate --json`) when asking for approval on a saved file.
- **Supported annotate targets (≤2 MB):** `.md/.mdx/.txt`, plain configs (`.yaml/.json/.toml/.ini/.csv/.log/.xml/.env.example`), Mermaid/Graphviz (`.mmd/.mermaid/.dot/.gv`), `.adoc`, `.tex`, `.html`, `https://` URLs, `http://localhost:PORT/`, folders, or multiple file paths. Source-code files belong to `plannotator review`, not `annotate`.

## Asking questions (`:::question`)

Put decisions only the reviewer can make in a `:::question` (`:::question-multi`, `:::question-text`) block:

```markdown
:::question
Where should we keep the losing edit on a sync conflict?

Local storage avoids server work; server storage needs a retention policy.

- [ ] Local only, purged after 30 days — cheap
- [ ] Server-side per user — survives reinstall

Recommended: Local only, purged after 30 days
:::
```

- First line = question; next 1–3 terse plain sentences = context/impact/why (no jargon); add `![alt](path)` for visuals.
- Choices: `- [ ] label` (optional `— why`) in natural order; `Recommended: <label>` marks yours without reordering. Mark settled items `- [x]`. Limit to ~8 per round.

## Do not

- Do not run `annotate`/`review`/`last` via shell when a `plannotator` tool exists.
- Do not run bare `plannotator` interactively or `improve-context` directly.
- Do not guess flags (`plannotator <cmd> --help` is safe and non-launching).
- Do not annotate source-code files (use `review`) or `.env` files unless explicitly named by the user.
- Do not use `--require-approval` unless a human is actively present to unblock it.

## Advanced reference

For `plannotator review` flags (`--diff-type`, `--patch-file`, `--no-git-remote-check`, Bitbucket/Forgejo), strict exit codes (`--require-approval`, `--result-file`), `guide`, `inbox` / `card` / `t3` workflows, `data-dir`, `feedback`, env vars, and live external-annotation HTTP API, read [references/advanced.md](references/advanced.md).
