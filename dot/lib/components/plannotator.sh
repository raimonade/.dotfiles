# Plannotator: interactive plan/code review UI and Inbox (~/.local/bin/plannotator).
__define_component plannotator all optional "Plannotator"

PLANNOTATOR_INSTALL_URL="https://plannotator.ai/install.sh"

component_plannotator_install() {
    if __command_exists plannotator; then
        __print_success "Plannotator is already installed"
        return 0
    fi
    __print_info "Installing Plannotator..."
    if __run_remote_installer "$PLANNOTATOR_INSTALL_URL" sh; then
        export PATH="${HOME}/.local/bin:${PATH}"
        __print_success "Plannotator installed (run 'plannotator inbox' once to connect agents)"
    else
        __print_error "Failed to install Plannotator"
        return 1
    fi
}

component_plannotator_update() {
    if ! __command_exists plannotator; then
        component_plannotator_install
        return
    fi
    __print_info "Updating Plannotator..."
    if plannotator update || __run_remote_installer "$PLANNOTATOR_INSTALL_URL" sh; then
        __print_success "Plannotator is up to date"
    else
        __print_warning "Plannotator update failed"
    fi
}

component_plannotator_check() {
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only plannotator" "Plannotator is installed" __command_exists plannotator
}
