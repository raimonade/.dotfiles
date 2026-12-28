#!/usr/bin/env bats
# Standalone TraceDecay component: detects standalone vs retired Rust CLI and
# delegates install/update to the upstream release installer.

setup() {
    load "../../tests/test-helpers"
    load_dot_for_test
    CALLS="${DOT_TEST_TMP}/calls"
    : > "$CALLS"
}

teardown() {
    cleanup_dot_test
}

@test "standalone detection succeeds only when --list-operations exits 0" {
    __command_exists() { [[ "$1" == "tracedecay" ]]; }
    tracedecay() { [[ "$1" == "--list-operations" ]] && echo '{"operations":[]}'; }
    __tracedecay_standalone_installed

    # Legacy Rust CLI exits non-zero on --list-operations.
    tracedecay() { return 2; }
    assert_fails __tracedecay_standalone_installed

    __command_exists() { return 1; }
    assert_fails __tracedecay_standalone_installed
}

@test "install skips when standalone TraceDecay is already installed" {
    __tracedecay_standalone_installed() { return 0; }
    __run_remote_installer() { echo "installer $*" >> "$CALLS"; }
    run component_tracedecay_install
    [ "$status" -eq 0 ]
    [ ! -s "$CALLS" ]
}

@test "install requires node and invokes the upstream installer when missing" {
    __tracedecay_standalone_installed() { return 1; }
    __command_exists() { [[ "$1" == "node" ]]; }
    __run_remote_installer() { echo "$*" >> "$CALLS"; return 0; }
    run component_tracedecay_install
    [ "$status" -eq 0 ]
    [ "$(cat "$CALLS")" = "${TRACEDECAY_INSTALL_URL} bash" ]

    __command_exists() { return 1; }
    run component_tracedecay_install
    [ "$status" -eq 1 ]
    [[ "$output" == *"Node.js 26+"* ]]
}

@test "update always runs the upstream installer when node is present" {
    __command_exists() { [[ "$1" == "node" ]]; }
    __run_remote_installer() { echo "$*" >> "$CALLS"; return 0; }
    run component_tracedecay_update
    [ "$status" -eq 0 ]
    [ "$(cat "$CALLS")" = "${TRACEDECAY_INSTALL_URL} bash" ]
}
