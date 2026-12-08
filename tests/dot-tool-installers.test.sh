#!/usr/bin/env bash

set -euo pipefail

test_root=$(mktemp -d)
trap 'rm -rf "$test_root"' EXIT

mkdir -p "$test_root/repo/home/.agents/skills/cua-driver" "$test_root/pack" "$test_root/bin"
cp dot "$test_root/repo/dot"
printf '# local\n' > "$test_root/repo/home/.agents/skills/cua-driver/LOCAL.md"
printf -- '---\nname: cua-driver\nmetadata:\n  version: 0.73.6\n---\n\n# cua-driver\n\nBody.\n' > "$test_root/pack/SKILL.md"

cat > "$test_root/bin/cua-driver" <<EOF
#!/usr/bin/env bash
printf 'cua-driver %s\n' "\$*" >> "\$TOOL_CALLS"
case "\${1:-}" in
    --version) echo "cua-driver 0.73.6" ;;
    skills)
        if [[ "\${2:-}" == "path" ]]; then
            echo "$test_root/pack"
        fi
        ;;
esac
EOF

chmod +x "$test_root/bin/cua-driver"
export PATH="$test_root/bin:$PATH"
export TOOL_CALLS="$test_root/tool-calls.log"

# shellcheck source=/dev/null
source "$test_root/repo/dot"

__install_cua_driver

grep -Fqx 'cua-driver telemetry disable' "$TOOL_CALLS"
grep -Fqx 'cua-driver skills update --all-platforms' "$TOOL_CALLS"
grep -Fq '## Dotfiles integration — read first' "$test_root/repo/home/.agents/skills/cua-driver/SKILL.md"
[[ -f "$test_root/repo/home/.agents/skills/cua-driver/LOCAL.md" ]]
__cua_driver_skill_matches_binary

echo 'dot tool installer tests passed'
