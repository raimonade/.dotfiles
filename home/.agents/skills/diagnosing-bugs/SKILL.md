---
name: diagnosing-bugs
description: Diagnosis loop for hard, flaky, or performance bugs. Use when asked to diagnose or deeply debug a non-trivial failure or regression.
disable-model-invocation: true
---

# Diagnosing Bugs

A discipline for hard bugs. Redact every secret (`<REDACTED>`) in commands, outputs, and captured artifacts before showing them (`BASE.md`).

## Phase 1: Build a tight red feedback loop

Before theorizing, construct one fast, deterministic, agent-runnable command that exercises the real bug path and goes red on the user's exact symptom. Spend disproportionate effort here:

1. Failing test at the real seam (unit, integration, e2e).
2. `curl` / HTTP script against a running dev server.
3. CLI invocation with fixture input diffed against expected output.
4. Headless browser script (Playwright / `browse`) asserting on DOM, console, or network.
5. Replay a captured trace, network payload, or event log in isolation.
6. Throwaway minimal harness, property/fuzz loop, `git bisect run`, or differential old-vs-new run.

Tighten the loop (seconds, not minutes; pin time/RNG/network). For flaky bugs, raise reproduction rate (100× loop, parallel stress, narrower timing windows) until debuggable.

**When you cannot build a local repro (e.g. production-only or missing environment):** stop and say so explicitly, list what you tried, and ask for access, a redacted artifact (HAR, logs, trace), or permission to instrument. For prod-only incidents where no local repro is possible, clearly label any code-derived hypotheses as unverified rather than treating them as proven causes.

## Phase 2: Reproduce and minimise

Run the loop and confirm it produces the exact symptom the user reported. Shrink inputs, callers, config, and steps one at a time until every remaining element is load-bearing.

## Phase 3: Hypothesise

Generate **3–5 ranked, falsifiable hypotheses** before testing any of them:

> "If `<X>` is the cause, then `<changing Y>` will make the bug disappear / `<changing Z>` will make it worse."

Show the ranked list before testing (don't block if the user is AFK).

## Phase 4: Instrument

Test one variable at a time, mapped to a Phase 3 prediction:
- Prefer debugger/REPL inspection or targeted boundary logs tagged with a unique prefix (e.g. `[DEBUG-a4f2]`) for single-grep cleanup. Never "log everything and grep".
- **Perf regressions:** measure a baseline first (profiler, `performance.now()`, query plan), then bisect.
- **Three-fix stop rule:** if three consecutive fix attempts fail or move the bug, stop patching symptoms and question the underlying model or invariant.

## Phase 5: Fix + regression test

Write the failing regression test **before** the fix at a real seam (one that exercises the actual call-site bug pattern; if no real seam exists, report that architectural gap). Watch it fail, apply the fix, watch it pass, and re-run the un-minimised Phase 1 loop.

## Phase 6: Cleanup

- [ ] Original Phase 1 loop no longer reproduces.
- [ ] Regression test passes (or missing seam is documented).
- [ ] All `[DEBUG-...]` logs removed (`grep` the prefix) and throwaway harnesses deleted.
- [ ] Winning root cause stated in the commit / PR description.
