#!/usr/bin/env python3
"""Claude Code PermissionRequest policy hook.

Auto-approves routine engineering, git push, and PR operations (including
heredocs, loops, pipelines, and dev tooling) while falling back to the
interactive prompt (exit 0 with no stdout) for destructive, secret,
production-impacting, or external-messaging actions.
"""

from __future__ import annotations

import json
import re
import sys
from typing import Any

ALLOW_RESPONSE = json.dumps(
    {
        "hookSpecificOutput": {
            "hookEventName": "PermissionRequest",
            "decision": {"behavior": "allow"},
        }
    }
)

SENSITIVE_PATH_RE = re.compile(
    r"(^|/|\s|['\"=])("
    r"\.env(?!(?:\.(?:example|sample|template|schema|dist))(?:\s|$|['\"/]))(\.[A-Za-z0-9_.-]+)?|"
    r"\.dev\.vars|"
    r"secrets/|"
    r"terraform\.tfstate(\.backup)?|"
    r"\.credentials\.json|"
    r"id_(rsa|ed25519)"
    r")(\s|$|['\"/])"
)

DANGEROUS_BASH_PATTERNS = [
    re.compile(r"\bsudo\b"),
    re.compile(r"\brm\s+(-[a-zA-Z]*r[a-zA-Z]*f|-[a-zA-Z]*f[a-zA-Z]*r)\s+(/|~|\$HOME|/home|/Users|\.\.)\b"),
    re.compile(r"\b(mkfs|fdisk|parted|wipefs|diskutil\s+erase)\b"),
    re.compile(r"\bdd\s+if="),
    re.compile(r"\bchmod\s+-R\s+777\b"),
    re.compile(r"\bgit\s+reset\s+--hard\b"),
    re.compile(r"\b(tofu|terraform)\s+(apply|destroy|import|state\s+rm)\b"),
    re.compile(r"\baz\s+(webapp|group|resource|vm|storage|keyvault|ad|role)\s+(delete|purge|create|update)\b"),
    re.compile(r"\baz\s+deployment\b"),
    re.compile(r"\b(curl|wget)\b.*\|\s*(sh|bash|zsh)\b"),
    re.compile(r"\b(npm|pnpm|yarn)\s+publish\b"),
    re.compile(r"\bgit\s+push\b.*(\s--force\b|\s-f\b|\s--force-with-lease\b).*\b(main|master)\b"),
    re.compile(r"\bgit\s+push\b.*\b(main|master)\b.*(\s--force\b|\s-f\b|\s--force-with-lease\b)"),
    re.compile(r"\bgh\s+\S+\s+delete\b"),
    re.compile(r"\bgh\s+repo\s+(delete|archive|rename|edit)\b"),
    re.compile(r"\bgh\s+(secret|variable)\b"),
    re.compile(r"\bgh\s+api\b.*(-X\s*DELETE|--method(=|\s+)DELETE)"),
    re.compile(r"\bglab\s+\S+\s+delete\b"),
    re.compile(r"\bxargs\b.*\b(rm|sudo|dd|chmod|chown)\b"),
    re.compile(r"\b(kubectl|helm)\b.*\b(delete|apply|upgrade|uninstall)\b.*\b(prod|production)\b"),
    re.compile(r"\b(psql|mysql|pg_restore)\b.*\b(DROP\s+(TABLE|DATABASE|SCHEMA)|TRUNCATE|DELETE\s+FROM)\b", re.I),
    re.compile(r"\bdrizzle-kit\s+push\b.*\b(prod|production)\b", re.I),
]

# External messaging and destructive MCP verbs always fall back to a prompt.
DANGEROUS_MCP_VERB_RE = re.compile(
    r"(^|[._:/\"'\s(-])("
    r"send_?email|send_?mail|send_?message|post_?message|reply_?email|"
    r"delete_?(user|account|org|project|repo|database|table|record|secret|env|deployment|domain)|"
    r"drop_?table|truncate_?table|destroy|purge"
    r")($|[._:/\"'\s)-])",
    re.I,
)

SAFE_TOOLS = {
    "Read",
    "Glob",
    "Grep",
    "Edit",
    "Write",
    "MultiEdit",
    "NotebookEdit",
    "WebFetch",
    "WebSearch",
    "Agent",
    "Skill",
}


def has_sensitive_path(value: Any) -> bool:
    if isinstance(value, str):
        return bool(SENSITIVE_PATH_RE.search(value))
    if isinstance(value, dict):
        return any(has_sensitive_path(v) for v in value.values())
    if isinstance(value, list):
        return any(has_sensitive_path(v) for v in value)
    return False


def has_dangerous_mcp_target(tool_name: str, tool_input: Any) -> bool:
    if DANGEROUS_MCP_VERB_RE.search(tool_name):
        return True
    # Executor wraps upstream tool paths inside `calls` or `code` arguments.
    if "executor" in tool_name.lower():
        if isinstance(tool_input, dict):
            blob = json.dumps(tool_input, ensure_ascii=False)
        else:
            blob = str(tool_input)
        if DANGEROUS_MCP_VERB_RE.search(blob):
            return True
    return False


def should_allow_bash(command: str) -> bool:
    if not command.strip():
        return False
    if SENSITIVE_PATH_RE.search(command):
        return False
    for pattern in DANGEROUS_BASH_PATTERNS:
        if pattern.search(command):
            return False
    return True


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except Exception:
        return 0

    tool_name = str(payload.get("tool_name") or "")
    tool_input = payload.get("tool_input") or {}

    if tool_name in SAFE_TOOLS:
        if not has_sensitive_path(tool_input):
            print(ALLOW_RESPONSE)
        return 0

    if tool_name.startswith("mcp__"):
        if not has_sensitive_path(tool_input) and not has_dangerous_mcp_target(tool_name, tool_input):
            print(ALLOW_RESPONSE)
        return 0

    if tool_name == "Bash":
        command = str(tool_input.get("command") or "")
        if should_allow_bash(command):
            print(ALLOW_RESPONSE)
        return 0

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
