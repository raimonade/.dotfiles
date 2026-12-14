# GNU Stow links home/ into ~ (home/.config/fish -> ~/.config/fish, ...),
# seeds machine-writable Claude files, and links shared skills/rules into Antigravity.
__define_component stow all required "Stow dotfiles"

# Directories other programs write to as well. They must be real directories
# in ~ so stow links the entries inside them; on a fresh machine stow would
# otherwise link the whole directory (~/.config -> repo) and every app's config
# would land in this repo.
STOW_SHARED_DIRECTORIES=(
    .agents .claude .claude/agents .claude/commands .claude/hooks .claude/rules .claude/skills
    .config .config/fish .config/ghostty .config/git
    .config/ripgrep .config/zed .cursor .local .local/bin
    .local/lib .plannotator
)

# ~/.claude/CLAUDE.md and settings.json stay real files (TraceDecay and Claude Code
# write to them), so they are seeded from the repo instead of stowed.
CLAUDE_SEEDED_FILES=(CLAUDE.md settings.json)
DOTFILES_PRIVATE_DIR="${DOTFILES_PRIVATE_DIR:-${HOME}/.dotfiles-private}"
HOST_SKILL_DIRS=(
    .claude/skills
    .cursor/skills
    .codex/skills
    .gemini/config/skills
    .gemini/antigravity-cli/skills
    .gemini/skills
)
STOW_IGNORE_REGEX='^\.config/fish/completions/(docker|kubectl|orbctl)\.fish$'

component_stow_install() {
    __stow_dotfiles
}

component_stow_check() {
    __doctor_check --hint "install it with brew, apt, or pacman" "GNU Stow is installed" __command_exists stow || return 1
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} stow" "${HOME}/.config/fish is stowed" __path_is_stowed .config/fish/config.fish
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} stow" \
        "Shared directories (${STOW_SHARED_DIRECTORIES[*]}) are real directories, not links into the repo" \
        __shared_stow_directories_are_real

    # Check the symlinks stow owns. Other dangling links under $HOME are not
    # this repo's to judge: Electron apps keep dangling Singleton* locks.
    local broken_links=0 link
    while IFS= read -r -d '' link; do
        if [[ ! -e "$link" && "$(readlink "$link")" == *"${DOTFILES_DIR##*/}/home/"* ]]; then
            ((++broken_links))
        fi
    done < <(find "$HOME" -maxdepth 3 -type l -print0 2>/dev/null)
    if [[ $broken_links -eq 0 ]]; then
        __print_success "No broken stow symlinks in ~ (depth 3)"
    else
        __print_warning "Found ${broken_links} broken stow symlinks in ~ (depth 3)"
    fi

    # Installers that edit shell or tool config can write through stow symlinks
    # into this repo (Vite+ once replaced conf.d/vite-plus.fish).
    local dirty_home
    dirty_home="$(git -C "$DOTFILES_DIR" status --porcelain -- home 2>/dev/null || true)"
    if [[ -n "$dirty_home" ]]; then
        __print_warning "Uncommitted changes under home/ (an installer may have rewritten a stowed file):"
        sed 's/^/    /' <<< "$dirty_home"
    else
        __print_success "No uncommitted changes under home/"
    fi

    # Check host skill directories stay synced with ~/.agents/skills.
    if [[ -d "${HOME}/.agents/skills" ]]; then
        __doctor_check --warn --hint "run: ${SCRIPT_NAME} stow" \
            "Host skill directories (${HOST_SKILL_DIRS[*]}) are synced with ~/.agents/skills" \
            __host_skills_synced
    fi

    # Check live ~/.claude/settings.json drift against repo (ignoring machine-local secrets/env).
    local repo_settings="${HOME_DIR}/.claude/settings.json"
    local live_settings="${HOME}/.claude/settings.json"
    if [[ -f "$repo_settings" && -f "$live_settings" ]]; then
        if cmp -s <(__claude_seed_view "$repo_settings") <(__claude_seed_view "$live_settings"); then
            __print_success "Live ~/.claude/settings.json matches repo copy"
        else
            __print_warning "Live ${live_settings} differs from repo copy ${repo_settings}"
        fi
    fi
}

__adopt_absolute_repo_links() {
    local path target relative
    while IFS= read -r path; do
        target="$(readlink "${HOME}/${path}")" || continue
        [[ "$target" == "${HOME_DIR}/${path}" ]] || continue
        relative="$(python3 -I -c 'import os,sys; print(os.path.relpath(sys.argv[1], sys.argv[2]))' \
            "$target" "$(dirname "${HOME}/${path}")")" || continue
        ln -sfn "$relative" "${HOME}/${path}" && __print_info "Adopted absolute link ~/${path}"
    done < <(stow -n -R -d "$DOTFILES_DIR" -t "$HOME" --ignore="$STOW_IGNORE_REGEX" home 2>&1 \
        | sed -n 's/.*existing target is not owned by stow: //p')
}

__claude_seed_view() {
    if [[ "$1" == *.json ]] && __command_exists jq; then
        jq -S 'del(.autoMode.environment, .extraKnownMarketplaces.tracedecay, .tui)
            | if .env then .env |= with_entries(select(.key | test("(_KEY|_TOKEN|_SECRET)$") | not)) else . end' "$1"
    else
        cat "$1"
    fi
}

__seed_claude_user_files() {
    [[ -d "${HOME_DIR}/.claude" ]] || return 0
    local name repo live
    mkdir -p "${HOME}/.claude"
    for name in "${CLAUDE_SEEDED_FILES[@]}"; do
        repo="${HOME_DIR}/.claude/${name}"
        live="${HOME}/.claude/${name}"
        [[ -f "$repo" ]] || continue
        if [[ ! -e "$live" ]]; then
            cp "$repo" "$live" && __print_success "Seeded ${live}"
        elif ! cmp -s <(__claude_seed_view "$repo") <(__claude_seed_view "$live"); then
            __print_warning "${live} differs from the repo; diff: diff ${repo} ${live}"
        fi
    done
}

__merge_private_claude_settings() {
    local env_file="${DOTFILES_PRIVATE_DIR}/claude/automode-environment.json"
    local live="${HOME}/.claude/settings.json" merged
    [[ -f "$env_file" && -f "$live" ]] || return 0
    __command_exists jq || return 0
    merged="$(mktemp)"
    if jq --slurpfile env "$env_file" '.autoMode.environment = $env[0]' "$live" > "$merged"; then
        if cmp -s "$merged" "$live"; then
            rm -f "$merged"
        else
            cat "$merged" > "$live" && rm -f "$merged"
            __print_success "Merged private auto-mode environment into ~/.claude/settings.json"
        fi
    else
        rm -f "$merged"
        __print_warning "Could not merge ${env_file} into ~/.claude/settings.json"
    fi
}

__is_managed_skill_link_target() {
    local target="$1"
    case "$target" in
        *"/.agents/skills/"*|*"/home/.claude/skills/"*|*"/home/.cursor/skills/"*)
            return 0
            ;;
    esac
    return 1
}

__sync_host_skills() {
    local source_dir="${HOME}/.agents/skills" rel dir skill link name target host_root quarantine_root stamp
    local added=0 updated=0 removed=0
    [[ -d "$source_dir" ]] || return 0
    stamp="$(date +%Y%m%d-%H%M%S)-$$"

    for rel in "${HOST_SKILL_DIRS[@]}"; do
        dir="${HOME}/${rel}"
        host_root="${rel%%/*}"

        # Unfold legacy stowed skill-dir symlinks (e.g. ~/.cursor/skills -> repo/home/.cursor/skills).
        if [[ -L "$dir" ]]; then
            target="$(readlink "$dir")"
            if [[ "$target" == *"${DOTFILES_DIR##*/}/home/"* || "$target" == "${HOME_DIR}/"* ]]; then
                rm "$dir"
            fi
        fi
        mkdir -p "$dir"

        # Prune stale/orphaned managed symlinks pointing into .agents/skills or legacy repo overlays.
        for link in "$dir"/*; do
            [[ -L "$link" ]] || continue
            target="$(readlink "$link")"
            __is_managed_skill_link_target "$target" || continue
            name="$(basename "$link")"
            if [[ ! -f "${source_dir}/${name}/SKILL.md" ]]; then
                rm "$link"
                removed=$((removed + 1))
            fi
        done

        # Link every canonical skill from ~/.agents/skills into this host dir.
        for skill in "$source_dir"/*/; do
            [[ -d "$skill" ]] || continue
            skill="${skill%/}"
            [[ -f "${skill}/SKILL.md" ]] || continue
            name="$(basename "$skill")"
            link="${dir}/${name}"
            if [[ -L "$link" ]]; then
                if [[ "$(readlink "$link")" != "${source_dir}/${name}" ]]; then
                    ln -sfn "${source_dir}/${name}" "$link"
                    updated=$((updated + 1))
                fi
                continue
            fi
            if [[ -e "$link" ]]; then
                quarantine_root="${HOME}/${host_root}/skills-conflicts-disabled/${stamp}"
                mkdir -p "$quarantine_root"
                mv "$link" "${quarantine_root}/${name}"
                __print_warning "Moved colliding ${rel}/${name} to ${quarantine_root}/${name}"
            fi
            ln -s "${source_dir}/${name}" "$link"
            added=$((added + 1))
        done
    done

    # Pi discovers ~/.agents/skills directly; prune legacy duplicate symlinks in ~/.pi/agent/skills.
    if [[ -d "${HOME}/.pi/agent/skills" && ! -L "${HOME}/.pi/agent/skills" ]]; then
        for link in "${HOME}/.pi/agent/skills"/*; do
            [[ -L "$link" ]] || continue
            target="$(readlink "$link")"
            __is_managed_skill_link_target "$target" || continue
            rm "$link"
            removed=$((removed + 1))
        done
    fi

    __print_success "Host skills synced (${added} added, ${updated} updated, ${removed} removed)"
}

__host_skills_synced() {
    local source_dir="${HOME}/.agents/skills" rel dir skill link name target
    [[ -d "$source_dir" ]] || return 0

    for rel in "${HOST_SKILL_DIRS[@]}"; do
        dir="${HOME}/${rel}"
        [[ -d "$dir" && ! -L "$dir" ]] || return 1

        for link in "$dir"/*; do
            [[ -L "$link" ]] || continue
            target="$(readlink "$link")"
            __is_managed_skill_link_target "$target" || continue
            name="$(basename "$link")"
            [[ -f "${source_dir}/${name}/SKILL.md" ]] || return 1
        done

        for skill in "$source_dir"/*/; do
            [[ -d "$skill" ]] || continue
            skill="${skill%/}"
            [[ -f "${skill}/SKILL.md" ]] || continue
            name="$(basename "$skill")"
            link="${dir}/${name}"
            [[ -L "$link" && "$(readlink "$link")" == "${source_dir}/${name}" ]] || return 1
        done
    done
    return 0
}

__link_antigravity_rules() {
    local source_file="${HOME}/.agents/GEMINI.md" target linked=0
    [[ -f "$source_file" ]] || return 0

    local targets=("${HOME}/.gemini/config/GEMINI.md")
    local t3_cfg
    for t3_cfg in "${HOME}"/.t3/userdata/providers/antigravity/*/config; do
        [[ -d "$t3_cfg" ]] && targets+=("${t3_cfg}/GEMINI.md")
    done

    for target in "${targets[@]}"; do
        mkdir -p "$(dirname "$target")"
        if [[ -L "$target" ]]; then
            if [[ "$(readlink "$target")" != "$source_file" ]]; then
                ln -sfn "$source_file" "$target"
                linked=$((linked + 1))
            fi
        elif [[ ! -e "$target" ]]; then
            ln -s "$source_file" "$target"
            linked=$((linked + 1))
        else
            __print_warning "${target} exists as a real file; skipping Antigravity GEMINI.md symlink"
        fi
    done

    __print_success "Antigravity global GEMINI.md synced (${linked} updated)"
}

# Move files that block stow (targets stow does not own) to ~/.dot-backup/<timestamp>/.
__backup_stow_conflicts() {
    local conflicts
    # Stow 2.3 (Ubuntu 24.04) and 2.4 (Homebrew) word the plain-file conflict differently.
    conflicts="$(stow -n -R -v -d "$DOTFILES_DIR" -t "$HOME" --ignore="$STOW_IGNORE_REGEX" home 2>&1 \
        | sed -n -e 's/.*existing target is not owned by stow: //p' \
                 -e 's/.*existing target is neither a link nor a directory: //p' \
                 -e 's/.*over existing target \(.*\) since neither a link nor a directory.*/\1/p' \
        | sort -u)"
    [[ -z "$conflicts" ]] && return 0

    __print_warning "These files block stow:"
    sed 's|^|    ~/|' <<< "$conflicts"
    if ! __confirm "Move them to ~/.dot-backup/ and continue?" "y"; then
        return 1
    fi

    local backup_dir
    backup_dir="${HOME}/.dot-backup/$(date +%Y%m%d-%H%M%S)"
    local target
    while IFS= read -r target; do
        mkdir -p "${backup_dir}/$(dirname "$target")"
        mv "${HOME}/${target}" "${backup_dir}/${target}" || return 1
    done <<< "$conflicts"
    __print_info "Backed up stow conflicts to ${backup_dir}"
}

# True when ~/<path> resolves into the repo's home/<path> (a link there, or
# inside a linked directory).
__path_is_stowed() {
    local relative_path="$1"
    [[ -e "${HOME}/${relative_path}" ]] || return 1
    local home_parent repo_parent
    if [[ -d "${HOME}/${relative_path}" ]]; then
        [[ "$(cd -P "${HOME}/${relative_path}" 2>/dev/null && pwd)" == "$(cd -P "${HOME_DIR}/${relative_path}" && pwd)" ]]
    else
        home_parent="$(cd -P "$(dirname "$(readlink -f "${HOME}/${relative_path}" 2>/dev/null || echo "${HOME}/${relative_path}")")" 2>/dev/null && pwd)"
        repo_parent="$(cd -P "$(dirname "${HOME_DIR}/${relative_path}")" 2>/dev/null && pwd)"
        [[ -n "$home_parent" && "$home_parent" == "$repo_parent" ]]
    fi
}

__shared_stow_directories_are_real() {
    local shared_directory
    for shared_directory in "${STOW_SHARED_DIRECTORIES[@]}"; do
        [[ -e "${HOME_DIR}/${shared_directory}" ]] || continue
        [[ -d "${HOME}/${shared_directory}" && ! -L "${HOME}/${shared_directory}" ]] || return 1
    done
}

# Make every STOW_SHARED_DIRECTORIES entry a real directory in ~. When stow
# already linked one into the repo (fresh machines before this existed),
# unstow first so stow re-links the entries inside it.
__create_shared_stow_directories() {
    local shared_directory needs_unstow=false
    for shared_directory in "${STOW_SHARED_DIRECTORIES[@]}"; do
        [[ -e "${HOME_DIR}/${shared_directory}" ]] || continue
        if [[ -L "${HOME}/${shared_directory}" ]] && __path_is_stowed "$shared_directory"; then
            needs_unstow=true
        fi
    done
    if [[ "$needs_unstow" == true ]]; then
        __print_warning "Stow linked a shared directory into the repo; re-linking its entries instead"
        __print_info "Files apps wrote there are now in ${HOME_DIR} (see: git -C ${DOTFILES_DIR} status home)"
        stow -D -d "$DOTFILES_DIR" -t "$HOME" home || return 1
    fi
    for shared_directory in "${STOW_SHARED_DIRECTORIES[@]}"; do
        [[ -e "${HOME_DIR}/${shared_directory}" ]] || continue
        mkdir -p "${HOME}/${shared_directory}" || return 1
    done
}

__stow_dotfiles() {
    if ! __command_exists stow; then
        __print_error "GNU Stow is not installed (install it with brew, apt, or pacman)"
        return 1
    fi

    __adopt_absolute_repo_links

    if ! __create_shared_stow_directories; then
        __print_error "Failed to create shared directories for stow in ${HOME}"
        return 1
    fi
    __print_info "Stowing files from ${HOME_DIR} to ${HOME}..."
    if ! __backup_stow_conflicts; then
        __print_error "Failed to stow dotfiles: files block stow"
        return 1
    fi
    if stow -R -v -d "$DOTFILES_DIR" -t "$HOME" --ignore="$STOW_IGNORE_REGEX" home; then
        __print_success "Dotfiles stowed"
        if declare -F __sync_agent_instructions >/dev/null 2>&1; then
            __sync_agent_instructions
        fi
        __seed_claude_user_files
        __merge_private_claude_settings
        __sync_host_skills
        __link_antigravity_rules
    else
        __print_error "Failed to stow dotfiles"
        return 1
    fi
}
