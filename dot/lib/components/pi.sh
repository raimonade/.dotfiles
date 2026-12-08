# pi, the coding agent, installed locally inside home/.pi (with ~/.local/bin/pi
# linked to home/.pi/node_modules/.bin/pi).
__define_component pi all required "pi"

__link_pi_node_modules() {
    local repo_nm="${HOME_DIR}/.pi/node_modules"
    local live_nm="${HOME}/.pi/node_modules"
    [[ -d "$repo_nm" && -d "${HOME}/.pi" && ! -L "${HOME}/.pi" ]] || return 0
    if [[ -L "$live_nm" && "$(readlink "$live_nm")" == "$repo_nm" ]]; then
        return 0
    fi
    if [[ -e "$live_nm" && ! -L "$live_nm" ]]; then
        __print_warning "${live_nm} is a real directory; skipping link to ${repo_nm}"
        return 0
    fi
    ln -sfn "$repo_nm" "$live_nm"
    __print_success "Linked ~/.pi/node_modules to the dotfiles pi install"
}

component_pi_install() {
    local pi_bin="${HOME_DIR}/.pi/node_modules/.bin/pi"

    if [[ -x "$pi_bin" ]]; then
        __print_success "pi is already installed"
        __link_pi_node_modules
        return 0
    fi

    __print_info "Installing pi..."
    if npm install --prefix "${HOME_DIR}/.pi"; then
        __print_success "pi installed"
        __link_pi_node_modules
    else
        __print_error "Failed to install pi"
        return 1
    fi
}

component_pi_update() {
    if ! __command_exists pi; then
        component_pi_install
        return
    fi
    __print_info "Updating pi and configured packages..."
    if [[ -x "${HOME_DIR}/.pi/node_modules/.bin/pi" ]]; then
        (cd "${HOME_DIR}/.pi" \
            && npm update @earendil-works/pi-coding-agent @earendil-works/pi-ai @earendil-works/pi-tui) \
            || { __print_error "Failed to update the pi runtime"; return 1; }
    fi
    if (cd "$DOTFILES_DIR" && pi update --extensions); then
        __print_success "pi and configured packages updated"
    else
        __print_error "Failed to update pi packages"
        return 1
    fi
}

component_pi_check() {
    __doctor_check --hint "run: ${SCRIPT_NAME} init --only pi" "pi is installed" __command_exists pi
}
