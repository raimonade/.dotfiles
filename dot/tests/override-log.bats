#!/usr/bin/env bats
# Unit tests for home/.local/bin/log-override and the overrides rollup in home/.local/bin/cos-status.

setup() {
    REPO_ROOT="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)"
    LOG_OVERRIDE="${REPO_ROOT}/home/.local/bin/log-override"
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

@test "log-override creates header once and appends sanitized rows" {
    run "$LOG_OVERRIDE" spotwise-ui brands-ui pr-send-back $'PR #12:\tBrands table' $'use shadow\nnot border'
    [ "$status" -eq 0 ]
    [ "$output" = "${ORCH_ROOT}/spotwise-ui/overrides.tsv" ]

    run "$LOG_OVERRIDE" spotwise-ui brands-ui decision-override "=question" "+choice"
    [ "$status" -eq 0 ]

    run "$LOG_OVERRIDE" spotwise-ui brands-ui manual "@note" "-pick"
    [ "$status" -eq 0 ]

    line_count="$(wc -l < "${ORCH_ROOT}/spotwise-ui/overrides.tsv" | tr -d ' ')"
    [ "$line_count" -eq 4 ]

    header="$(head -n 1 "${ORCH_ROOT}/spotwise-ui/overrides.tsv")"
    [ "$header" = $'ts\tprogram\tsource\tsummary\toverride' ]

    row1="$(sed -n '2p' "${ORCH_ROOT}/spotwise-ui/overrides.tsv")"
    [[ "$row1" == *$'\tbrands-ui\tpr-send-back\tPR #12: Brands table\tuse shadow not border' ]]

    row2="$(sed -n '3p' "${ORCH_ROOT}/spotwise-ui/overrides.tsv")"
    [[ "$row2" == *$'\tbrands-ui\tdecision-override\t\'=question\t\'+choice' ]]

    row3="$(sed -n '4p' "${ORCH_ROOT}/spotwise-ui/overrides.tsv")"
    [[ "$row3" == *$'\tbrands-ui\tmanual\t\'@note\t\'-pick' ]]
}

@test "log-override rejects path traversal, unknown sources, and empty cells" {
    for bad_repo in "../escape" "a/b" "." ".." "bad space"; do
        run "$LOG_OVERRIDE" "$bad_repo" prog pr-send-back "summary" "note"
        [ "$status" -eq 2 ]
    done

    run "$LOG_OVERRIDE" spotwise-ui prog bad-source "summary" "note"
    [ "$status" -eq 2 ]

    run "$LOG_OVERRIDE" spotwise-ui "   " pr-send-back "summary" "note"
    [ "$status" -eq 2 ]

    run "$LOG_OVERRIDE" spotwise-ui prog pr-send-back "summary"
    [ "$status" -eq 2 ]

    [ ! -e "${ORCH_ROOT}" ]
}

@test "cos-status reports 0 logged when no override files exist" {
    run "$COS_STATUS"
    [ "$status" -eq 0 ]
    [[ "$output" == *"--- Overrides (last 7 days) ---"* ]]
    [[ "$output" == *"  0 logged"* ]]
}

@test "cos-status clusters repeating 7d overrides and ignores stale or malformed rows" {
    run "$LOG_OVERRIDE" spotwise-ui brands-ui pr-send-back "PR #101: Brands card" "remove border stripe"
    [ "$status" -eq 0 ]
    run "$LOG_OVERRIDE" spotwise-ui brands-ui decision-override "Default sort order?" "picked newest first"
    [ "$status" -eq 0 ]
    run "$LOG_OVERRIDE" meteor-ui onboarding manual "Empty state copy" "shorter one-liner"
    [ "$status" -eq 0 ]

    printf '2020-01-01T00:00:00Z\told\tpr-send-back\tancient pr\tancient note\n' >> "${ORCH_ROOT}/spotwise-ui/overrides.tsv"
    printf 'malformed-line\n' >> "${ORCH_ROOT}/spotwise-ui/overrides.tsv"

    run "$COS_STATUS"
    [ "$status" -eq 0 ]
    [[ "$output" == *"3 logged across 2 repo(s) | 1 repeating cluster(s)"* ]]
    [[ "$output" == *"[REPEAT x2] spotwise-ui/brands-ui (decision-override): Default sort order? -> picked newest first"* ]]
    [[ "$output" == *"[1x] meteor-ui/onboarding (manual): Empty state copy -> shorter one-liner"* ]]
    [[ "$output" != *"ancient note"* ]]
}
