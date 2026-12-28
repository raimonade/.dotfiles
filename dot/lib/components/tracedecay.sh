# Standalone TraceDecay (daemonless Node 26+ CLI, MCP server, and LSP backed
# by a native Rust Node addon). Installed into ~/.local/lib/tracedecay with
# ~/.local/bin/tracedecay linked to it via the upstream release installer.
__define_component tracedecay all optional "TraceDecay"

TRACEDECAY_INSTALL_URL="https://raw.githubusercontent.com/ScriptedAlchemy/tracedecay/master/install.sh"

__tracedecay_standalone_installed() {
    __command_exists tracedecay && tracedecay --list-operations >/dev/null 2>&1
}

__tracedecay_run_installer() {
    TRACEDECAY_VERSION="${TRACEDECAY_VERSION:-latest}" \
        __run_remote_installer "$TRACEDECAY_INSTALL_URL" bash
}

component_tracedecay_install() {
    if __tracedecay_standalone_installed; then
        __print_success "TraceDecay standalone is already installed"
        return 0
    fi

    if ! __command_exists node; then
        __print_error "Node.js 26+ is required for TraceDecay (run: ${SCRIPT_NAME} init --only vite_plus)"
        return 1
    fi

    __print_info "Installing standalone TraceDecay..."
    if __tracedecay_run_installer; then
        hash -r 2>/dev/null || true
        __print_success "TraceDecay standalone installed"
    else
        __print_error "Failed to install TraceDecay standalone"
        return 1
    fi
}

component_tracedecay_update() {
    if ! __command_exists node; then
        __print_error "Node.js 26+ is required for TraceDecay (run: ${SCRIPT_NAME} init --only vite_plus)"
        return 1
    fi

    __print_info "Updating standalone TraceDecay..."
    if __tracedecay_run_installer; then
        hash -r 2>/dev/null || true
        __print_success "TraceDecay standalone updated"
    else
        __print_error "Failed to update TraceDecay standalone"
        return 1
    fi
}

component_tracedecay_check() {
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only tracedecay" \
        "TraceDecay standalone is installed" __tracedecay_standalone_installed
}
