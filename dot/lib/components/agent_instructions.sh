# Global agent instruction blocks shared across home/.claude/CLAUDE.md,
# home/.pi/agent/AGENTS.md, and home/.agents/GEMINI.md, plus the live
# ~/.claude/CLAUDE.md copy check.
__define_component agent_instructions all optional "Agent instruction blocks"

AGENT_INSTRUCTION_BLOCKS=(
    engineering-decision-policy
    agent-conduct-essentials
    skills-essentials
    token-economy
    long-running-commands
)

__agent_instruction_block() {
    sed -n "/<!-- BEGIN ${2} /,/<!-- END ${2} -->/p" "$1"
}

component_agent_instructions_install() {
    local claude="${HOME_DIR}/.claude/CLAUDE.md"
    local live_claude="${HOME}/.claude/CLAUDE.md"
    if [[ -f "$claude" && ! -e "$live_claude" ]]; then
        mkdir -p "${HOME}/.claude"
        cp "$claude" "$live_claude" && __print_success "Seeded ~/.claude/CLAUDE.md"
    fi
    component_agent_instructions_check
}

component_agent_instructions_update() {
    component_agent_instructions_check
}

component_agent_instructions_check() {
    local claude="${HOME_DIR}/.claude/CLAUDE.md"
    local pi="${HOME_DIR}/.pi/agent/AGENTS.md"
    local gemini="${HOME_DIR}/.agents/GEMINI.md"
    local live_claude="${HOME}/.claude/CLAUDE.md"
    local block

    for block in "${AGENT_INSTRUCTION_BLOCKS[@]}"; do
        if [[ -f "$claude" && -f "$pi" && -f "$gemini" ]] \
            && [[ -n "$(__agent_instruction_block "$claude" "$block")" ]] \
            && cmp -s <(__agent_instruction_block "$claude" "$block") <(__agent_instruction_block "$pi" "$block") \
            && cmp -s <(__agent_instruction_block "$claude" "$block") <(__agent_instruction_block "$gemini" "$block"); then
            __print_success "Agent instruction block in sync: ${block}"
        else
            __print_warning "Agent instruction block '${block}' is missing or differs across ${claude}, ${pi}, and ${gemini}"
        fi
    done

    if [[ -f "$live_claude" && -f "$claude" ]]; then
        if cmp -s "$claude" "$live_claude"; then
            __print_success "Live ~/.claude/CLAUDE.md matches repo copy"
        else
            __print_warning "Live ${live_claude} differs from repo copy ${claude} (sync manually after editing)"
        fi
    fi
}
