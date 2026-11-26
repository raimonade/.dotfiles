# DOTFILES

**Generated:** 2026-06-22T00:00:00Z
**Commit:** upstream-sync

macOS and Arch/CachyOS dev env via GNU Stow. Ghostty + Herdr + Fish + Zed + Git worktrees + pi. Workflow follows dmmulroy upstream with Zed substituted for Neovim.

## PRIORITY CHECK — REX CONFIG API AUDIT (WEEKLY)

**Last audit: 2026-11-21**

At the start of every session, compare this date with today. If it is **7 or
more days old**, do this audit **before** the user's task (tell the user you
are doing it, keep it short):

1. Check whether Rex now offers settings in a file or Lua API instead of
   macOS defaults: read https://www.superlogical.com/rex/docs/llms.txt (new
   pages under Customize/References), `customize/config.md`,
   `reference/lua.md`, and search
   `https://www.superlogical.com/rex/docs/search.json?q=settings` (also
   `theme`, `font`).
2. Diff the app's settings keys against `home/.config/rex/macos-defaults.conf`:
   `strings "/Applications/Rex Beta.app/Contents/MacOS/Rex" | grep '^Workspace\.' | sort -u`
   Flag renamed/removed keys we write, and new keys that map to Ghostty options.
3. If a file/Lua API now exists: migrate `macos-defaults.conf` and the theme
   import into it, and remove `__apply_rex_app_settings`/`__import_rex_theme`
   from `dot`. If only keys changed: update `macos-defaults.conf`.
4. Update **Last audit** above to today's date (even if nothing changed) and
   mention the result to the user.

## STRUCTURE

```
.dotfiles/
├── dot                 # CLI: init/update/doctor/stow/package (bash)
├── home/.agents/       # Shared agent policy and canonical skills
│   └── skills/         # Skills discovered by Pi, Claude, Cursor, and other agents
├── home/.claude/       # Stowed to ~/.claude/
│   ├── agents/         # Subagents: browser-verify, impeccable-*
│   ├── commands/       # Harness-specific slash commands
│   └── skills/         # Thin compatibility links to shared skills
├── home/.cursor/       # Folded into existing ~/.cursor/ by Stow
│   └── skills/         # Thin compatibility links so Cursor/Grok sees the shared catalog
├── home/.config/       # Stowed to ~/.config/
│   ├── fish/           # Shell (AGENTS.md)
│   ├── zed/            # Primary editor; includes blocking CLI adapter
│   ├── herdr/          # Primary workspace/tab/pane manager
│   ├── rex/            # Rex multiplexer (init.lua -> raimonade/, ported from herdr; AGENTS.md)
│   ├── git/            # Git config
│   ├── ghostty/        # Terminal; launch Herdr explicitly per upstream
│   └── starship.toml   # Prompt
├── home/.pi/           # Pi agent workspace (AGENTS.md)
│   └── agent/            # Pi extensions and saved chains; runtime skills stay untracked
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
| Herdr workspace/binding | `home/.config/herdr/config.toml` |
| Rex config | `home/.config/rex/raimonade/` (`init.lua` bootstraps; keys in `keymaps.lua`; then `rex config check && rex config reload`) |
| Rex app settings | `home/.config/rex/macos-defaults.conf` (`dot update` writes defaults; relaunch Rex) |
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
- Upstream helpers use `WT_DIR`, a `.bare` root, or sibling directories; Herdr's native worktrees are separate
- Git abbrs: ~180 oh-my-zsh style from jhillyerd/plugin-git. Fisher installs it from `fish_plugins` (`dot init`/`dot update` run `fisher update`); its files are gitignored. Personal abbrs go in `conf.d/git_abbreviations.fish`
- Private helpers: prefix `__` (e.g., `__git.default_branch`)
- VCS: Git worktrees for normal project flow
- Pi extensions: TypeScript, npm workspaces under `home/.pi/`
- Shared skills: canonical under `home/.agents/skills/`; Pi discovers that tree directly; Claude and Cursor get thin symlinks under `home/.claude/skills/` and `home/.cursor/skills/`; `dot stow` links each shared skill into Antigravity's `~/.gemini/config/skills/` and `~/.gemini/antigravity-cli/skills/` (real dirs, outside the repo)

## ANTI-PATTERNS

- Edit `~/.config/*` directly (changes lost on stow)
- Casks in `bundle.work` (use base bundle)
- Hardcode paths (use `$DOTFILES_DIR`, `$HOME`)
- Nested git repos in stowed dirs (creates symlink issues)
- node_modules in stowed dirs (Pi extensions exception — gitignored)
- Copy shared skill contents into host-specific directories; Claude and Cursor compatibility entries are symlinks only. `dot stow` quarantines colliding real copies under `~/.{claude,cursor}/skills-conflicts-disabled/` before restowing.
- Track generated Pi runtime directories (`home/.pi/agent/skills`, `home/.pi/ephemeral`, nested `home/.pi/.pi`)

## COMMANDS

```bash
dot init              # Full setup (brew, stow, Herdr plugins, Pi, CUA Driver, ssh, font, fish)
dot update            # Pull + brew upgrade + restow + Herdr/Pi updates
dot doctor            # Health check
dot stow              # Resymlink only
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
| Herdr | `config.toml` + `plugins.txt` | Workspaces, native worktrees, agent state, and managed plugins |
| Ghostty | `config` | Terminal; run `herdr` from the desired project directory |
| Zed wait adapter | `zed-wait.sh` | Blocking editor command for Git and terminal tools |
| Git | `config` | SSH signing, rebase-oriented workflow |
| Starship | `starship.toml` | 2s timeout for slower shims, custom.scm after dir |
| Pi | `settings.json` | Zenbones theme and configured extensions/skills |

## UNIQUE STYLES

- Herdr prefix: `C-;`; workspaces group repo worktrees and agent state
- Herdr splits: `\` right, `Enter` down; pane movement stays prefix-scoped because Zed is external
- `wt*` remains the unmodified dmmulroy upstream Git worktree command family
- Zed project opening is explicit via `code .`; it is not patched into upstream helpers
- git: `fomo` = fetch origin main + rebase
- Dark themes across tools; Herdr/Zed use Catppuccin variants and Ghostty uses Whimsy

## NOTES

- `dot update` handles WARP VPN brew API issues automatically
- Start the upstream workspace flow with `cd <repo> && herdr`; Ghostty does not add local launch automation
- Herdr Annotate provides terminal comments and Plannotator TUI review; Computer MCP uses CUA Driver
- Starship `command_timeout = 2000` because some node shims are slow
- `secrets.fish` is gitignored — contains env tokens for work services
- `.pi/agent/*` mostly gitignored; extensions and customization files are selectively unignored, while generated Pi skill links stay untracked
