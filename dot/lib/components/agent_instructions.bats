#!/usr/bin/env bats
# Single-source agent instructions rendering and drift detection.

setup() {
    load "../../tests/test-helpers"
    load_dot_for_test

    DOTFILES_DIR="${DOT_TEST_TMP}/repo"
    HOME_DIR="${DOTFILES_DIR}/home"
    mkdir -p "${HOME_DIR}/.agents/hosts" "${HOME_DIR}/.claude" "${HOME_DIR}/.pi/agent"
    cat > "${HOME_DIR}/.agents/BASE.md" <<'EOF'
<!-- Canonical base -->

## Shared
Shared rule body.
EOF
    printf '# Claude stub\nClaude line.\n' > "${HOME_DIR}/.agents/hosts/claude.md"
    printf '# Gemini stub\nGemini line.\n' > "${HOME_DIR}/.agents/hosts/gemini.md"
    printf '# Pi stub\nPi line.\n' > "${HOME_DIR}/.agents/hosts/pi.md"
}

teardown() {
    cleanup_dot_test
}

@test "renders all three host files from BASE.md + stubs and syncs live CLAUDE.md" {
    run __sync_agent_instructions
    [ "$status" -eq 0 ]
    grep -q "Claude line." "${HOME_DIR}/.claude/CLAUDE.md"
    grep -q "Shared rule body." "${HOME_DIR}/.claude/CLAUDE.md"
    grep -q "Gemini line." "${HOME_DIR}/.agents/GEMINI.md"
    grep -q "Pi line." "${HOME_DIR}/.pi/agent/AGENTS.md"
    ! grep -q "Canonical base" "${HOME_DIR}/.claude/CLAUDE.md"
    cmp -s "${HOME_DIR}/.claude/CLAUDE.md" "${HOME}/.claude/CLAUDE.md"
}

@test "check reports drift when BASE.md changes before re-render" {
    __sync_agent_instructions
    run component_agent_instructions_check
    [ "$status" -eq 0 ]
    [[ "$output" != *"out of date"* ]]

    printf '\nExtra rule.\n' >> "${HOME_DIR}/.agents/BASE.md"
    run component_agent_instructions_check
    [ "$status" -eq 0 ]
    [[ "$output" == *"out of date: .claude/CLAUDE.md"* ]]
    [[ "$output" == *"out of date: .agents/GEMINI.md"* ]]
    [[ "$output" == *"out of date: .pi/agent/AGENTS.md"* ]]
}
