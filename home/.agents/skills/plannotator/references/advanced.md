# Plannotator Advanced Reference

## `plannotator review` flags
```bash
plannotator review [--git | --gitbutler] [--base <ref>] [--diff-type <type>] [--local | --no-local] [--patch-file <path | ->] [--no-git-remote-check] [--tailscale] [--gate] [--json] [DIRECTORY | PR_URL]
```
- `--diff-type`: `since-base`, `merge-base`, `branch`, `uncommitted`, `staged`, `unstaged`, `last-commit`, `local-vs-remote`, `all` (git-only; session-only).
- `--base <ref>`: compare target for stacked branches (git-only; errors with near-match names if unresolved).
- `--patch-file <path | ->`: static unified diff with no repo (incompatible with PR URL, `--base`, `--diff-type`, `--git*`, `--local`).
- PR URLs: GitHub (`gh`), GitLab (`glab`), Bitbucket Cloud (`PLANNOTATOR_BITBUCKET_TOKEN` + `PLANNOTATOR_BITBUCKET_EMAIL`), Forgejo/Gitea (`PLANNOTATOR_FORGEJO_TOKEN` + `PLANNOTATOR_FORGEJO_URL`). `--local` (default) checks out PR head in background; `--no-local` uses platform diff only.
- `--no-git-remote-check` (or `PLANNOTATOR_GIT_REMOTE_CHECK=0`): skips remote probes (useful with hardware-key SSH).
- `--tailscale`: publishes loopback over tailnet via `tailscale serve` (only when user asks for mobile/remote device access).

## Strict gates & exit codes (`annotate`)
```bash
plannotator annotate report.md --gate --json --require-approval --result-file /tmp/decision.json
```
Exit codes with strict flags: `0` = approved, `1` = not approved (annotated/dismissed; decision JSON still written), `2` = gate/startup failure (never treat as reviewer outcome), `128+n` = signal.

## Guided Reviews (`plannotator guide`)
- `guide list` / `guide export --id <id> [--out <file.html|-}]` / `guide export --guide <g.json> --patch <d.patch|-}` / `guide import --guide ... --patch ... [--pr <url>]`
- `guide share --id <id> [--public] [--ttl <7d|24h|30m|3600>] [--json]` (encrypted in URL fragment by default; `--public` for chat unfurls) / `guide unshare <id> --token <t>`

## Inbox, Board Cards & T3 (`plannotator inbox` / `card` / `t3`)
- Use `plannotator_inbox` tool if available, else `plannotator inbox mcp` or `plannotator inbox call <action> <json|->`. Run `plannotator inbox --help` before first use.
- Never run bare `plannotator inbox` just to send (use `plannotator inbox --open` only when asked to open it; never `stop`/`restart` unasked).
- One thread per work stream; never duplicate an open Inbox question with a blocking chat question tool; withdraw superseded questions via `supersedes`.
- Visual options inside `:::question`: `- [ ] A · Label — ![alt](path) meaning`. Proposed changes: `Where:` / `Before:` / `After:` lines (`plannotator inbox --help before-after`).
- Export thread decisions to a PR: `plannotator inbox export-decisions --thread <id> --pr <ref>`.
- Board cards (`plannotator card <create|move|say|link|ship|drop|list>`): only when Board is enabled in Settings; 2–5 word titles; ship when PR merges.
- T3 bridge: `plannotator t3 login --url <T3 MCP URL>` (run `plannotator t3 --help`).

## Other subcommands & env vars
- `plannotator data-dir`: authoritative path for plans/history/drafts/config (never hardcode `~/.plannotator`).
- `plannotator feedback --stdin <<'PLANNOTATOR_FEEDBACK_END' ...`: only when user asks and approves exact text.
- `plannotator theme <add|use|list|remove>`, `plannotator diagram <new|render>`, `plannotator update [--check]`, `plannotator uninstall`, `plannotator copilot-last` (Copilot CLI only).
- Env vars: `PLANNOTATOR_REMOTE=1|0`, `PLANNOTATOR_PORT`, `PLANNOTATOR_ORIGIN`, `PLANNOTATOR_AI=disabled`, `PLANNOTATOR_SHARE=disabled`, `PLANNOTATOR_DATA_DIR`, `PLANNOTATOR_BROWSER`, `PLANNOTATOR_UPDATE_CHECK=0`.
- Live external annotations HTTP API: `POST/PATCH/DELETE /api/external-annotations` and SSE `/api/external-annotations/stream` (follow exact contract from UI's "copy agent instructions").
