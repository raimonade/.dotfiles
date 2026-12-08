# CachyOS ships a base fish config (prompt helpers, aliases, completions).
# Layer the dotfiles on top of it when it is installed.
if test -r /usr/share/cachyos-fish-config/cachyos-config.fish
    source /usr/share/cachyos-fish-config/cachyos-config.fish
end

# Disable greeting
set fish_greeting

# Zed editor variables are configured in conf.d/zed.fish.
# Keep manpages terminal-native rather than opening a GUI editor.
set -gx MANPAGER 'less -R'

# ripgrep reads no config file unless this points at one
set -gx RIPGREP_CONFIG_PATH "$HOME/.config/ripgrep/config"

# Add dotfiles directory to PATH for 'dot' command
fish_add_path ~/.dotfiles

# Rex puts its server's rex CLI first on PATH, but startup files reorder PATH.
# Keep it first so rex matches the running server (must stay last).
# Skip system dirs: the Linux server package puts rex in /usr/bin, and moving
# that first would shadow ~/.local/bin.
if set -q REX_BIN_DIR; and not contains -- $REX_BIN_DIR /usr/bin /bin /usr/local/bin /usr/sbin /sbin
    fish_add_path --path --prepend --move $REX_BIN_DIR
end
