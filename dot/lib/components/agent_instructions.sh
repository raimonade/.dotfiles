# Global agent instructions: single canonical base (home/.agents/BASE.md) plus
# small host stubs (home/.agents/hosts/{claude,gemini,pi}.md), rendered into
# home/.claude/CLAUDE.md, home/.agents/GEMINI.md, and home/.pi/agent/AGENTS.md.
__define_component agent_instructions all optional "Agent instruction blocks"

AGENT_INSTRUCTION_TARGETS=(
    "claude:.claude/CLAUDE.md"
    "gemini:.agents/GEMINI.md"
    "pi:.pi/agent/AGENTS.md"
)

__agent_instructions_base() {
    printf '%s\n' "${HOME_DIR}/.agents/BASE.md"
}

__agent_instructions_host_stub() {
    printf '%s\n' "${HOME_DIR}/.agents/hosts/${1}.md"
}

__agent_instructions_render() {
    local host="$1"
    local base stub
    base="$(__agent_instructions_base)"
    stub="$(__agent_instructions_host_stub "$host")"
    [[ -f "$base" && -f "$stub" ]] || return 1

    printf '<!-- GENERATED from home/.agents/BASE.md + home/.agents/hosts/%s.md — edit those, then run `dot stow`. -->\n\n' "$host"
    cat "$stub"
    printf '\n'
    # Strip the leading source-comment line from BASE.md so the generated file stays clean.
    sed '1{/^<!-- Canonical base/d;}; 2{/^$/d;}' "$base"
}

__sync_agent_instructions() {
    local base entry host rel dest rendered updated=0
    base="$(__agent_instructions_base)"
    [[ -f "$base" ]] || return 0

    for entry in "${AGENT_INSTRUCTION_TARGETS[@]}"; do
        host="${entry%%:*}"
        rel="${entry#*:}"
        dest="${HOME_DIR}/${rel}"
        rendered="$(__agent_instructions_render "$host")" || continue
        mkdir -p "$(dirname "$dest")"
        if [[ ! -f "$dest" ]] || ! cmp -s <(printf '%s\n' "$rendered") "$dest"; then
            printf '%s\n' "$rendered" > "$dest"
            updated=$((updated + 1))
        fi
    done

    local claude="${HOME_DIR}/.claude/CLAUDE.md"
    local live_claude="${HOME}/.claude/CLAUDE.md"
    if [[ -f "$claude" ]]; then
        mkdir -p "${HOME}/.claude"
        if [[ ! -e "$live_claude" ]] || ! cmp -s "$claude" "$live_claude"; then
            cp "$claude" "$live_claude"
            __print_success "Synced ${live_claude} from rendered repo copy"
        fi
    fi

    if [[ $updated -gt 0 ]]; then
        __print_success "Rendered ${updated} global agent instruction file(s) from BASE.md"
    fi
}

component_agent_instructions_install() {
    __sync_agent_instructions
    component_agent_instructions_check
}

component_agent_instructions_update() {
    __sync_agent_instructions
    component_agent_instructions_check
}

component_agent_instructions_check() {
    local base entry host rel dest rendered
    base="$(__agent_instructions_base)"
    if [[ ! -f "$base" ]]; then
        __print_warning "Missing canonical base instructions: ${base}"
        return 0
    fi

    for entry in "${AGENT_INSTRUCTION_TARGETS[@]}"; do
        host="${entry%%:*}"
        rel="${entry#*:}"
        dest="${HOME_DIR}/${rel}"
        if ! rendered="$(__agent_instructions_render "$host")"; then
            __print_warning "Missing host stub for '${host}' ($(__agent_instructions_host_stub "$host"))"
            continue
        fi
        if [[ -f "$dest" ]] && cmp -s <(printf '%s\n' "$rendered") "$dest"; then
            __print_success "Agent instructions in sync: ${rel}"
        else
            __print_warning "Agent instructions out of date: ${rel} (run: ${SCRIPT_NAME} stow)"
        fi
    done

    local claude="${HOME_DIR}/.claude/CLAUDE.md"
    local live_claude="${HOME}/.claude/CLAUDE.md"
    if [[ -f "$live_claude" && -f "$claude" ]]; then
        if cmp -s "$claude" "$live_claude"; then
            __print_success "Live ~/.claude/CLAUDE.md matches repo copy"
        else
            __print_warning "Live ${live_claude} differs from repo copy ${claude} (run: ${SCRIPT_NAME} init --only agent_instructions)"
        fi
    fi
}
