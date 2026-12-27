#!/usr/bin/env bats
# Unit tests for home/.local/bin/log-friction and the friction rollup in home/.local/bin/cos-status.

setup() {
    REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"
    LOG_FRICTION="${REPO_ROOT}/home/.local/bin/log-friction"
    COS_STATUS="${REPO_ROOT}/home/.local/bin/cos-status"
    TMP_ROOT="$(mktemp -d)"
    export ORCH_ROOT="${TMP_ROOT}/orch"
    export T3_BIN="${TMP_ROOT}/missing-t3"
    export VAULT_ROOT="${TMP_ROOT}/missing-vault"
    export REPO_SPOTWISE="${TMP_ROOT}/missing-repo"
}

teardown() {
    rm -rf "${TMP_ROOT}"
}

@test "log-friction creates header once and appends sanitized rows" {
    run "$LOG_FRICTION" spotwise-ui pr-drain flaky-test $'pnpm test\tfailed\nwith retry' "12m + 2 retries"
    [ "$status" -eq 0 ]
    [ "$output" = "${ORCH_ROOT}/spotwise-ui/friction.tsv" ]

    run "$LOG_FRICTION" spotwise-ui pr-drain broken-script "=cmd" "+5m"
    [ "$status" -eq 0 ]

    run "$LOG_FRICTION" spotwise-ui pr-drain stale-doc "@mention" "-3m"
    [ "$status" -eq 0 ]

    line_count="$(wc -l < "${ORCH_ROOT}/spotwise-ui/friction.tsv" | tr -d ' ')"
    [ "$line_count" -eq 4 ]

    header="$(head -n 1 "${ORCH_ROOT}/spotwise-ui/friction.tsv")"
    [ "$header" = $'ts\tprogram\tcategory\twhat_and_repro\tcost' ]

    row1="$(sed -n '2p' "${ORCH_ROOT}/spotwise-ui/friction.tsv")"
    [[ "$row1" == *$'\tpr-drain\tflaky-test\tpnpm test failed with retry\t12m + 2 retries' ]]

    row2="$(sed -n '3p' "${ORCH_ROOT}/spotwise-ui/friction.tsv")"
    [[ "$row2" == *$'\tpr-drain\tbroken-script\t'\''=cmd\t'\''+5m' ]]

    row3="$(sed -n '4p' "${ORCH_ROOT}/spotwise-ui/friction.tsv")"
    [[ "$row3" == *$'\tpr-drain\tstale-doc\t'\''@mention\t'\''-3m' ]]
}

@test "log-friction rejects path traversal, unknown categories, and empty cells" {
    for bad_repo in "../escape" "a/b" "." ".." "bad space"; do
        run "$LOG_FRICTION" "$bad_repo" prog flaky-test "repro" "5m"
        [ "$status" -eq 2 ]
    done

    run "$LOG_FRICTION" spotwise-ui prog not-a-category "repro" "5m"
    [ "$status" -eq 2 ]

    run "$LOG_FRICTION" spotwise-ui "   " flaky-test "repro" "5m"
    [ "$status" -eq 2 ]

    run "$LOG_FRICTION" spotwise-ui prog flaky-test
    [ "$status" -eq 2 ]

    [ ! -e "${ORCH_ROOT}" ]
}

@test "cos-status reports 0 logged when no friction files exist" {
    run "$COS_STATUS"
    [ "$status" -eq 0 ]
    [[ "$output" == *"--- Friction (last 7 days) ---"* ]]
    [[ "$output" == *"  0 logged"* ]]
}

@test "cos-status clusters repeating 7d friction and ignores stale or malformed rows" {
    run "$LOG_FRICTION" spotwise-ui desk-a flaky-test "vitest timeout in pricing" "10m"
    [ "$status" -eq 0 ]
    run "$LOG_FRICTION" spotwise-ui desk-b flaky-test "vitest timeout in pricing again" "15m"
    [ "$status" -eq 0 ]
    run "$LOG_FRICTION" meteor-ui desk-c broken-script "pnpm check failed on clean tree" "4m"
    [ "$status" -eq 0 ]

    # Inject one stale (>7d) row and one malformed row.
    printf '2020-01-01T00:00:00Z\told\tci-flake\tancient failure\t30m\n' >> "${ORCH_ROOT}/spotwise-ui/friction.tsv"
    printf 'broken-line-without-tabs\n' >> "${ORCH_ROOT}/spotwise-ui/friction.tsv"

    run "$COS_STATUS"
    [ "$status" -eq 0 ]
    [[ "$output" == *"3 logged across 2 repo(s) | 1 repeating cluster(s)"* ]]
    [[ "$output" == *"[REPEAT x2] spotwise-ui/flaky-test: vitest timeout in pricing again (15m)"* ]]
    [[ "$output" == *"[1x] meteor-ui/broken-script: pnpm check failed on clean tree (4m)"* ]]
    [[ "$output" != *"ancient failure"* ]]
}
