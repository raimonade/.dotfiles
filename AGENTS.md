# DOTFILES

macOS and Arch/CachyOS dev env via GNU Stow. Ghostty + Rex + Fish + Zed + Git worktrees + pi. Workflow follows dmmulroy upstream with Zed substituted for Neovim.

## STRUCTURE

```
.dotfiles/
├── dot/                # CLI (dot/README.md): bin/dot, lib/components/<name>.sh, commands/, tests/
├── home/.agents/       # Shared agent policy and canonical skills
│   └── skills/         # Skills discovered by Pi, Claude, Cursor, and Antigravity/Gemini
├── home/.claude/       # Stowed to ~/.claude/
│   ├── agents/         # Subagents: browser-verify, impeccable-*
│   ├── commands/       # Harness-specific slash commands
│   └── skills/         # Thin compatibility links to shared skills
├── home/.cursor/       # Folded into existing ~/.cursor/ by Stow
│   └── skills/         # Thin compatibility links so Cursor/Grok sees the shared catalog
├── home/.config/       # Stowed to ~/.config/
│   ├── fish/           # Shell (AGENTS.md)
│   ├── zed/            # Primary editor; includes blocking CLI adapter
│   ├── rex/            # Rex multiplexer (init.lua -> raimonade/; AGENTS.md)
│   ├── git/            # Git config
│   ├── ghostty/        # Terminal fallback
│   ├── macos/          # defaults.conf (active rai-mbp snapshot) + defaults.reference.conf (upstream opt-in preset)
│   └── starship.toml   # Prompt
├── home/.pi/           # Pi agent workspace (AGENTS.md)
│   └── agent/            # Pi extensions and saved chains; runtime skills and settings.json stay untracked
├── home/.local/bin/    # Scripts stowed to ~/.local/bin (on PATH)
│   ├── agent-repos     # Agent repository helper
│   └── task-loop       # Autonomous PRD impl loop
├── packages/
│   ├── bundle          # Base Brewfile (macOS)
│   ├── bundle.work     # Work additions (formulas only)
│   ├── bundle.pacman   # Linux: official-repo packages
│   └── bundle.aur      # Linux: AUR packages
└── docs/
```

## WHERE TO LOOK

| Task | Location |
|------|----------|
| Add package | macOS: `dot package add <name>` or edit `packages/bundle`; Linux: edit `packages/bundle.pacman` / `bundle.aur` |
| Shell alias/abbr | `home/.config/fish/conf.d/aliases.fish` |
| Shell function | `home/.config/fish/functions/` |
| Git alias | `home/.config/git/config` `[alias]` section |
| Zed settings | `home/.config/zed/settings.json` |
| Rex config | `home/.config/rex/raimonade/` (`init.lua` bootstraps; keys in `keymaps.lua`; then `rex config check && rex config reload`) |
| Rex app settings | `home/.config/rex/macos-defaults.conf` (`dot update` writes defaults; relaunch Rex) |
| macOS settings | `home/.config/macos/defaults.conf` (`macos_defaults` component; opt-in upstream preset in `defaults.reference.conf`) |
| Dot CLI components | `dot/lib/components/<name>.sh` (`dot components`; `dot/tests/run-tests` runs shellcheck + bats) |
| Upstream worktree helpers | `home/.config/fish/functions/{wt,wtd,wtcd,wtl,wtp,wtr}.fish` |
| Starship prompt | `home/.config/starship.toml` |
| Git config | `home/.config/git/config` |
| Claude compatibility skill | `home/.claude/skills/<name>` |
| Cursor compatibility skill | `home/.cursor/skills/<name>` |
| Claude command | `home/.claude/commands/<name>.md` |
| Claude agent | `home/.claude/agents/<name>.md` |
| Claude settings | `home/.claude/settings.json` |
| Pi extension | `home/.pi/agent/extensions/<name>/` |
| Pi saved workflow | `home/.pi/agent/chains/<name>.chain.json` |
| Shared agent skill | `home/.agents/skills/<name>/SKILL.md` |
| Pi settings | `home/.pi/agent/settings.json` |

## CONVENTIONS

- Stow layout: `home/` mirrors `~`, stow creates symlinks
- Fish: `conf.d/` auto-sourced, `functions/` lazy-loaded
- Zed substitutes for upstream Neovim: `$EDITOR`, `$VISUAL`, Git editing, and shell editor commands
- Git worktree helpers stay byte-for-byte aligned with `dmmulroy/.dotfiles` upstream
- Upstream helpers use `WT_DIR`, a `.bare` root, or sibling directories
- Git abbrs: ~180 oh-my-zsh style from jhillyerd/plugin-git. Fisher installs it from `fish_plugins` (`dot init`/`dot update` run `fisher update`); its files are gitignored. Personal abbrs go in `conf.d/git_abbreviations.fish`
- Private helpers: prefix `__` (e.g., `__git.default_branch`)
- VCS: Git worktrees for normal project flow
- Pi extensions: TypeScript, npm workspaces under `home/.pi/`
- Shared skills: canonical under `home/.agents/skills/`; Pi discovers that tree directly; `dot stow` (`__sync_host_skills`) links every shared skill into `~/.claude/skills/`, `~/.cursor/skills/`, `~/.codex/skills/`, `~/.gemini/config/skills/`, `~/.gemini/antigravity-cli/skills/`, and `~/.gemini/skills/`, pruning stale links and quarantining colliding real copies under `~/.<host>/skills-conflicts-disabled/`.

## ANTI-PATTERNS

- Edit `~/.config/*` directly (changes lost on stow)
- Casks in `bundle.work` (use base bundle)
- Hardcode paths (use `$DOTFILES_DIR`, `$HOME`)
- Nested git repos in stowed dirs (creates symlink issues)
- node_modules in stowed dirs (Pi extensions exception — gitignored)
- Copy shared skill contents into host-specific directories; `dot stow` links them from `~/.agents/skills/` and quarantines colliding real copies under `~/.<host>/skills-conflicts-disabled/`.
- Track generated Pi runtime directories (`home/.pi/agent/skills`, `home/.pi/ephemeral`, nested `home/.pi/.pi`)

## COMMANDS

```bash
dot init              # Full setup (every component in dot components)
dot update            # Pull + update every component (--only/--skip/--dry-run)
dot doctor            # Health check across all components
dot components        # List managed components in run order
dot stow              # Resymlink + Antigravity sync
dot/tests/run-tests   # shellcheck + bats unit tests for dot/
dot package add X     # Add + install package
dot benchmark-shell   # Fish startup perf
dot gen-ssh-key       # Generate ed25519 key by email domain
wt <branch> [base]    # Upstream: create branch + Git worktree
wtcd <directory>      # Upstream: change to sibling/configured worktree
wtd <remote-branch>   # Upstream: detached remote review worktree
wtr <directory>       # Upstream: remove worktree and delete branch
```

## KEY CONFIGS

| Tool | Entry | Notes |
|------|-------|-------|
| Fish | `config.fish` | Terminal editor + lazy workflow functions |
| Zed | `settings.json` | Primary graphical project editor |
| Rex | `raimonade/init.lua` | Terminal multiplexer (`C-;` prefix) |
| Ghostty | `config` | Terminal fallback |
| Zed wait adapter | `zed-wait.sh` | Blocking editor command for Git and terminal tools |
| Git | `config` | SSH signing, rebase-oriented workflow |
| Starship | `starship.toml` | 2s timeout for slower shims, custom.scm after dir |
| Pi | `settings.json` | Zenbones theme and configured extensions/skills |

## UNIQUE STYLES

- Rex prefix: `C-;`; splits: `\` right, `Enter` down
- `wt*` remains the unmodified dmmulroy upstream Git worktree command family
- Zed project opening is explicit via `code .`; it is not patched into upstream helpers
- git: `fomo` = fetch origin main + rebase
- Dark themes across tools; Rex/Zed use Catppuccin variants and Ghostty uses Zenbones

## NOTES

- `dot update` handles WARP VPN brew API issues automatically
- Computer MCP uses CUA Driver; Helium web automation uses `browse`
- Starship `command_timeout = 2000` because some node shims are slow
- `secrets.fish` is gitignored — contains env tokens for work services
- `.pi/agent/*` mostly gitignored; extensions and customization files are selectively unignored, while generated Pi skill links stay untracked
- Global agent instructions (`home/.claude/CLAUDE.md`, `home/.pi/agent/AGENTS.md`, `home/.agents/GEMINI.md`) are rendered from `home/.agents/BASE.md` + `home/.agents/hosts/{claude,gemini,pi}.md` by `dot stow` (which also syncs the copied live `~/.claude/CLAUDE.md`) and verified by `dot doctor`.
- Remote and local skill model-invoked allowlist lives in `home/.agents/skill-policy.json` (`modelInvoked`; every other skill gets `disable-model-invocation: true`), reapplied automatically by `dot init/update --only remote_skills` and checked by `dot doctor`.
- Periodic Rex config API check: inspect `strings "/Applications/Rex.app/Contents/MacOS/Rex" | grep '^Workspace\.' | sort -u` against `home/.config/rex/macos-defaults.conf` when updating Rex.
