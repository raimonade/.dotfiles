#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
shim_bin="$repo_root/home/.local/lib/heavy-slot/bin"
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/heavy-slot.XXXXXX")
trap 'rm -rf "$sandbox"' EXIT
mkdir -p "$sandbox/real" "$sandbox/state"

# Stand-in for the real pnpm and vp: `pnpm <subcommand> <name> [seconds] [exit]` logs its start and
# end. TAG, SECS and CODE override name, seconds and exit for calls whose arguments are a real command
# line (`vp test run a.test.ts`). The `long` job records its pid so a test can reap it.
cat > "$sandbox/real/pnpm" <<'STUB'
#!/bin/sh
name=${TAG:-$2}
echo "start $name${HEAVY_SLOT_HELD:+ held}" >> "$LOG"
[ "$name" = long ] && { echo $$ > "$LOG.long.pid"; exec sleep 30; }
if [ -n "${TAG:-}" ]; then secs=${SECS:-0} code=${CODE:-0}; else secs=${3:-0} code=${4:-0}; fi
case "$secs" in *[!0-9.]*) ;; *) sleep "$secs" ;; esac
echo "end $name" >> "$LOG"
exit "$code"
STUB
chmod +x "$sandbox/real/pnpm"
cp "$sandbox/real/pnpm" "$sandbox/real/vp"

export PATH="$shim_bin:$sandbox/real:/usr/bin:/bin" XDG_STATE_HOME="$sandbox/state" LOG="$sandbox/log" HEAVY_SLOTS=1
unset HEAVY_SLOT HEAVY_SLOT_HELD HEAVY_SLOT_MIN_FREE_GB HEAVY_SLOT_LIGHT_SLOTS HEAVY_SLOT_LIGHT_MIN_FREE_GB \
  SPOTWISE_HEAVY_CHECK_SLOT_HELD TAG SECS CODE
fail() { echo "heavy-slot: FAIL: $*"; cat "$LOG"; exit 1; }
expect_log() { [ "$(cat "$LOG")" = "$1" ] || fail "$2"; : > "$LOG"; }
: > "$LOG"

# Heavy jobs queue; light, long-running and nested ones never wait behind a held slot.
pnpm test first 1.5 & first=$!
sleep 0.4
pnpm test second 0 2>/dev/null & second=$!
sleep 0.2
pnpm install light
pnpm test devserver --watch
HEAVY_SLOT_HELD=1 pnpm test nested
wait "$first" "$second"
expect_log "$(printf '%s\n' 'start first held' 'start light' 'end light' 'start devserver' 'end devserver' \
  'start nested held' 'end nested' 'end first' 'start second held' 'end second')" "queueing order"

pnpm test failing 0 7 && fail "exit status not propagated" || [ $? -eq 7 ] || fail "wrong exit status"
: > "$LOG"

# TERM to the shim reaches the job and frees the slot.
pnpm test long & long=$!
sleep 0.5
kill -TERM "$long"
wait "$long" && fail "terminated job reported success" || [ $? -eq 143 ] || fail "TERM not forwarded"
heavy-slot status | grep -qx 'heavy slot 1: free' || fail "slot still held after TERM"
: > "$LOG"

# Below the free-memory floor a second job waits even with a slot open; a lone job still runs.
HEAVY_SLOTS=2 HEAVY_SLOT_MIN_FREE_GB=100000 pnpm test lone 1 & lone=$!
sleep 0.4
HEAVY_SLOTS=2 HEAVY_SLOT_MIN_FREE_GB=100000 pnpm test gated 0 2>/dev/null
wait "$lone"
expect_log "$(printf '%s\n' 'start lone held' 'end lone' 'start gated held' 'end gated')" "memory gate"

# SIGKILL to the shim cannot run cleanup, yet the kernel drops its flock: the next job gets the slot.
pnpm test long & killed=$!
sleep 0.5
kill -KILL "$killed"
wait "$killed" 2>/dev/null || true
heavy-slot status | grep -qx 'heavy slot 1: free' || fail "slot stale after SIGKILL"
timeout 5 pnpm test after 0 || fail "job after SIGKILL did not get the slot"
kill "$(cat "$LOG.long.pid")" 2>/dev/null || true
expect_log "$(printf '%s\n' 'start long held' 'start after held' 'end after')" "stale lock after SIGKILL"

# 1-3 explicit test files take the light pool and overtake a queued heavy job; a directory, a fourth
# file, a flag value or a pnpm script stays heavy.
pnpm test first 2 & first=$!
sleep 0.4
TAG=dir vp test run src/ 2>/dev/null & dir=$!
sleep 0.3
TAG=one vp test run a.test.ts
TAG=three vp test a.test.ts b.spec.tsx c.postgres.test.mjs
TAG=execlight pnpm --filter=api exec vp test run --reporter=dot a.test.ts
TAG=dirlight pnpm -C apps/api exec vitest run a.test.ts
wait "$first" "$dir"
expect_log "$(printf '%s\n' 'start first held' 'start one held' 'end one' 'start three held' 'end three' \
  'start execlight held' 'end execlight' 'start dirlight held' 'end dirlight' 'end first' 'start dir held' 'end dir')" "light pool overtakes heavy queue"
set -f
for heavy in 'vp test run a.test.ts b.test.ts c.test.ts d.test.ts' 'vp test run --project api a.test.ts' \
  'vp test run' 'pnpm test a.test.ts' 'pnpm --filter api test -- a.test.ts' 'pnpm -r exec vp test run a.test.ts' \
  'pnpm --filter ./apps/* exec vp test run a.test.ts' 'pnpm -F api -F dashboard exec vitest run a.test.ts'; do
  pnpm test holder 1 & holder=$!
  sleep 0.3
  TAG=probe $heavy 2>/dev/null
  wait "$holder"
  expect_log "$(printf '%s\n' 'start holder held' 'end holder' 'start probe held' 'end probe')" "'$heavy' must stay heavy"
done
set +f

# The light pool queues against itself, gates on its own memory floor, and propagates exit status.
TAG=la SECS=1 HEAVY_SLOT_LIGHT_SLOTS=1 vp test run a.test.ts & la=$!
sleep 0.4
TAG=lb HEAVY_SLOT_LIGHT_SLOTS=1 vp test run b.test.ts 2>/dev/null
wait "$la"
expect_log "$(printf '%s\n' 'start la held' 'end la' 'start lb held' 'end lb')" "light pool contention"
TAG=lone SECS=1 HEAVY_SLOT_LIGHT_SLOTS=2 HEAVY_SLOT_LIGHT_MIN_FREE_GB=100000 vp test run a.test.ts & lone=$!
sleep 0.4
TAG=gated HEAVY_SLOT_LIGHT_SLOTS=2 HEAVY_SLOT_LIGHT_MIN_FREE_GB=100000 vp test run b.test.ts 2>/dev/null
wait "$lone"
expect_log "$(printf '%s\n' 'start lone held' 'end lone' 'start gated held' 'end gated')" "light memory gate"
TAG=lfail CODE=5 vp test run a.test.ts && fail "light exit status not propagated" || [ $? -eq 5 ] || fail "wrong light exit status"
: > "$LOG"

# A check script queues here unless it takes the project's own slot (Spotwise branches before #6402).
for repo in current legacy; do
  mkdir -p "$sandbox/$repo/scripts/static"
  : > "$sandbox/$repo/pnpm-workspace.yaml"
  echo '{"scripts":{"check:affected":"node scripts/static/check-affected.mjs"}}' > "$sandbox/$repo/package.json"
done
echo 'console.log("no repo slot")' > "$sandbox/current/scripts/static/check-affected.mjs"
echo 'import { acquireHeavyCheckSlot } from "../lib/heavy-check-slot.mjs";' > "$sandbox/legacy/scripts/static/check-affected.mjs"
pnpm test first 1.5 & first=$!
sleep 0.4
(cd "$sandbox/current" && TAG=current pnpm run check:affected 2>/dev/null) & current=$!
sleep 0.2
(cd "$sandbox/legacy" && TAG=legacy pnpm run check:affected)
wait "$first" "$current"
expect_log "$(printf '%s\n' 'start first held' 'start legacy' 'end legacy' 'end first' 'start current held' 'end current')" \
  "check script without a repo slot must queue"

# macOS memory: free + speculative + purgeable pages, not the inactive pages kern.memorystatus_level counts.
vm_stat_bytes=$(perl -e 'do $ARGV[0]; die $@ if $@; print vm_stat_available_bytes(join "", <STDIN>) // "undef"' \
  "$shim_bin/../heavy-slot" <<'VMSTAT'
Mach Virtual Memory Statistics: (page size of 16384 bytes)
Pages free:                                6400.
Pages active:                            900000.
Pages inactive:                          600000.
Pages speculative:                         1600.
Pages throttled:                              0.
Pages wired down:                        200000.
Pages purgeable:                            400.
VMSTAT
)
[ "$vm_stat_bytes" = 137625600 ] || fail "vm_stat available bytes: got $vm_stat_bytes"

echo 'heavy-slot: PASS (queueing, pass-through, nesting, exit status, TERM, SIGKILL stale lock, light pool, check-script admission, memory gates, vm_stat)'
