# IBM Plex Mono font (configured in Ghostty and Rex). Installed via Homebrew
# cask on macOS, or checked in ~/.local/share/fonts on Linux.
__define_component font all optional "IBM Plex Mono font"

FONT_DISPLAY_NAME="IBM Plex Mono"
FONT_FILE_GLOB="IBMPlexMono*"
FONT_BREW_CASK="font-ibm-plex-mono"

component_font_install() {
    __install_font
}

component_font_update() {
    if __font_installed; then
        __print_success "${FONT_DISPLAY_NAME} is installed"
    else
        __print_warning "${FONT_DISPLAY_NAME} is not installed (run: ${SCRIPT_NAME} init --only font)"
    fi
}

component_font_check() {
    __doctor_check --warn --hint "run: ${SCRIPT_NAME} init --only font" "${FONT_DISPLAY_NAME} is installed" __font_installed
}

__font_install_dirs() {
    if [[ "$DOT_OS" == "linux" ]]; then
        printf '%s\n' "${HOME}/.local/share/fonts" "/usr/share/fonts"
    else
        printf '%s\n' "${HOME}/Library/Fonts" "/Library/Fonts"
    fi
}

__font_installed() {
    local font_dir
    while IFS= read -r font_dir; do
        if [[ -d "$font_dir" ]] && [[ -n "$(find "$font_dir" -maxdepth 3 -iname "$FONT_FILE_GLOB" -print -quit 2>/dev/null)" ]]; then
            return 0
        fi
    done < <(__font_install_dirs)
    return 1
}

__install_font() {
    if __font_installed; then
        __print_success "${FONT_DISPLAY_NAME} is already installed"
        return 0
    fi

    if [[ "$DOT_OS" == "darwin" ]] && __command_exists brew; then
        __print_info "Installing ${FONT_DISPLAY_NAME} via Homebrew..."
        if brew install --cask "$FONT_BREW_CASK"; then
            __print_success "${FONT_DISPLAY_NAME} installed"
            return 0
        fi
        __print_error "Failed to install ${FONT_DISPLAY_NAME}"
        return 1
    fi

    __print_warning "Install ${FONT_DISPLAY_NAME} into ~/.local/share/fonts (or your distro font package)"
    return 0
}
