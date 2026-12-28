#!/usr/bin/env bats
# Unit tests for home/.claude/hooks/auto-approve-policy.py.

setup() {
    HOOK="$(cd "${BATS_TEST_DIRNAME}/../.." && pwd)/home/.claude/hooks/auto-approve-policy.py"
}

run_hook() {
    python3 "$HOOK" <<< "$1"
}

@test "allows routine git push and gh pr merge" {
    run run_hook '{"tool_name":"Bash","tool_input":{"command":"git push -u origin feat/clean"}}'
    [ "$status" -eq 0 ]
    [[ "$output" == *'"behavior": "allow"'* ]]

    run run_hook '{"tool_name":"Bash","tool_input":{"command":"gh pr merge 42 --squash"}}'
    [ "$status" -eq 0 ]
    [[ "$output" == *'"behavior": "allow"'* ]]
}

@test "prompts on force-push main, git reset --hard, and destructive SQL" {
    for cmd in \
        "git push --force origin main" \
        "git reset --hard HEAD~1" \
        "psql \$DB -c 'DROP TABLE users'" \
        "cat .env" \
        "cat apps/api/.env.local" \
        "cat .env.example.local" \
        "cat .env.example apps/api/.env.production" \
        "gh repo delete foo/bar"; do
        run run_hook "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"${cmd}\"}}"
        [ "$status" -eq 0 ]
        [ -z "$output" ]
    done
}

@test "allows harmless template env files like .env.example without relaxing real .env guards" {
    for cmd in \
        "cat .env.example" \
        "rg -n SW_AUTH apps/api/.env.example apps/api/src/env.ts" \
        "grep -n API_PORT apps/api/.env.sample" \
        "diff -u .env.template .env.schema"; do
        run run_hook "{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":\"${cmd}\"}}"
        [ "$status" -eq 0 ]
        [[ "$output" == *'"behavior": "allow"'* ]]
    done

    run run_hook '{"tool_name":"Read","tool_input":{"file_path":"apps/api/.env.example"}}'
    [ "$status" -eq 0 ]
    [[ "$output" == *'"behavior": "allow"'* ]]

    run run_hook '{"tool_name":"Read","tool_input":{"file_path":"apps/api/.env.local"}}'
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}

@test "allows coding MCPs but prompts on email send and destructive MCP verbs" {
    run run_hook '{"tool_name":"mcp__tracedecay__tracedecay_project_code","tool_input":{"operation":"search","query":"foo"}}'
    [ "$status" -eq 0 ]
    [[ "$output" == *'"behavior": "allow"'* ]]

    run run_hook '{"tool_name":"mcp__gmail__send_message","tool_input":{"to":"a@b.com"}}'
    [ "$status" -eq 0 ]
    [ -z "$output" ]

    run run_hook '{"tool_name":"mcp__executor__call","tool_input":{"calls":{"path":"tools.spotwise.sendEmail","input":{}}}}'
    [ "$status" -eq 0 ]
    [ -z "$output" ]
}
