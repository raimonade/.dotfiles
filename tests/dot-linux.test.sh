#!/usr/bin/env bash
# Linux behaviour of `dot`: pacman/AUR installs, user-space installers, and the
# commands that must not touch Homebrew.

set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/dot-linux.XXXXXX")
sandbox=$(cd "$sandbox" && pwd -P)
trap 'rm -rf "$sandbox"' EXIT

mkdir -p "$sandbox/bin" "$sandbox/home" "$sandbox/repo/packages" "$sandbox/repo/home"
cp "$repo_root/dot" "$sandbox/repo/dot"
printf '%s\n' '# comment' 'present-pkg' 'missing-one  # trailing' '' 'missing-two' > "$sandbox/repo/packages/bundle.pacman"
printf '%s\n' 'aur-missing' > "$sandbox/repo/packages/bundle.aur"
log="$sandbox/commands.log"
: > "$log"

cat > "$sandbox/bin/pacman" <<'STUB'
#!/usr/bin/env bash
# `pacman -T` echoes the requested names that are not installed.
if [[ "${1:-}" == "-T" ]]; then
    shift
    for name in "$@"; do
        [[ "$name" == present-pkg ]] || echo "$name"
    done
    exit 0
fi
printf 'pacman %s\n' "$*" >> "$DOT_LINUX_LOG"
STUB

cat > "$sandbox/bin/sudo" <<'STUB'
#!/usr/bin/env bash
if [[ "${1:-}" == "-n" ]]; then
    [[ "${SUDO_OK:-1}" == 1 ]]
    exit
fi
printf 'sudo %s\n' "$*" >> "$DOT_LINUX_LOG"
exec "$@"
STUB

cat > "$sandbox/bin/yay" <<'STUB'
#!/usr/bin/env bash
printf 'yay %s\n' "$*" >> "$DOT_LINUX_LOG"
STUB

for tool in brew git stow pi browse; do
    cat > "$sandbox/bin/$tool" <<STUB
#!/usr/bin/env bash
printf '$tool %s\n' "\$*" >> "\$DOT_LINUX_LOG"
STUB
done

cat > "$sandbox/bin/cua-driver" <<'STUB'
#!/usr/bin/env bash
printf 'cua-driver %s\n' "$*" >> "$DOT_LINUX_LOG"
if [[ "${1:-}" == "check-update" ]]; then
    printf '{"update_available": false}\n'
elif [[ "${1:-}" == "skills" && "${2:-}" == "path" ]]; then
    exit 1
fi
STUB

chmod +x "$sandbox/bin/"*
export DOT_LINUX_LOG="$log"
export HOME="$sandbox/home"
export PATH="$sandbox/bin:/usr/bin:/bin"
export DOT_OS=Linux

fail() {
    echo "dot linux test failed: $*" >&2
    exit 1
}

# ── pacman + AUR ─────────────────────────────────────────────────────────────
# shellcheck source=/dev/null
source "$sandbox/repo/dot"

[[ "$(__read_package_manifest "$sandbox/repo/packages/bundle.pacman" | paste -sd' ' -)" == "present-pkg missing-one missing-two" ]] \
    || fail "manifest parser kept comments or blanks"

SUDO_OK=1 __install_system_packages >/dev/null
grep -Fqx 'sudo pacman -S --needed missing-one missing-two' "$log" || fail "pacman did not install only the missing packages"
grep -Fqx 'yay -S --needed aur-missing' "$log" || fail "AUR helper was not used for AUR packages"

: > "$log"
output=$(SUDO_OK=0 __install_system_packages </dev/null 2>&1)
[[ ! -s "$log" ]] || fail "installed packages without sudo"
grep -Fq 'sudo pacman -S --needed missing-one missing-two' <<< "$output" || fail "did not print the pacman command to run"

# ── update/doctor never reach Homebrew ───────────────────────────────────────
: > "$log"
"$sandbox/repo/dot" update >/dev/null
grep -q '^brew ' "$log" && fail "update called brew on Linux"
grep -Fqx 'pi update --extensions' "$log" || fail "update did not refresh pi packages"

for command in "package list" "check-packages" "retry-failed"; do
    # shellcheck disable=SC2086
    if "$sandbox/repo/dot" $command >/dev/null 2>&1; then
        fail "'dot $command' should be macOS-only"
    fi
done

# ── ~/.pi/node_modules link ──────────────────────────────────────────────────
mkdir -p "$HOME/.pi" "$sandbox/repo/home/.pi/node_modules"
__link_pi_node_modules >/dev/null
[[ -L "$HOME/.pi/node_modules" ]] || fail "node_modules link missing"
[[ "$(readlink "$HOME/.pi/node_modules")" == "$sandbox/repo/home/.pi/node_modules" ]] || fail "node_modules link points elsewhere"
__link_pi_node_modules >/dev/null || fail "node_modules link is not idempotent"

echo "dot linux tests: PASS"
