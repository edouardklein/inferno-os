#!/bin/sh
# Smoke test for agent + llm9p in hosted emu.
#
#   ./run.sh
#
# Builds the host bridge, starts it in mock mode, runs the namespace self
# test and a two-turn agent, and checks the files the tools wrote.

set -eu

ROOT=$(cd "$(dirname "$0")/../../.." && pwd)
HOST=$ROOT/appl/agent/host
EMU=$ROOT/Linux/386/bin/emu-g
PORT=${LLM9P_PORT:-15655}
bridge=
work=$ROOT/tmp/agent-test-$$
mkdir -p "$work/src"
printf 'seed\n' > "$work/src/seed.txt"

cleanup() {
	kill "$bridge" 2>/dev/null || true
	rm -r "$work" "$ROOT/tmp/agents/selftest-$$" "$ROOT/tmp/agents/run-$$" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

[ -x "$EMU" ] || { echo "missing $EMU" >&2; exit 1; }
[ -f "$ROOT/dis/agent.dis" ] || { echo "run mk install in appl/agent first" >&2; exit 1; }
[ -f "$ROOT/dis/lib/llm9p.dis" ] || { echo "run mk install in appl/lib first" >&2; exit 1; }

make -C "$HOST" >/dev/null
"$HOST/llm9p" -l tcp!127.0.0.1!$PORT --mock -v >"$work/llm9p.log" 2>&1 &
bridge=$!
sleep 1

echo "== namespace self test"
timeout 20 "$EMU" -r "$ROOT" /dis/agent.dis -S \
	-s /tmp/agent-test-$$/src -n selftest-$$ >"$work/selftest.out" 2>&1 || true
cat "$work/selftest.out"
grep -q 'namespace root listing' "$work/selftest.out"
grep -q '/n/host.*denied' "$work/selftest.out"
grep -q 'write /work/PROBE ok' "$work/selftest.out"
grep -q 'shell-ok' "$work/selftest.out"
grep -q 'gamma beta gamma' "$work/selftest.out"
grep -q 'MREADONLY enforced' "$work/selftest.out"
grep -q 'timeout after 1s' "$work/selftest.out"

echo "== two-turn tool call (mock model)"
timeout 30 "$EMU" -r "$ROOT" /dis/agent.dis \
	-s /tmp/agent-test-$$/src -t writenote -n run-$$ \
	-l tcp!127.0.0.1!$PORT >"$work/agent.out" 2>&1 || true
cat "$work/agent.out"
grep -q '\[run-'"$$"'\] mock: the tool ran' "$work/agent.out"
grep -q 'tool write: wrote' "$ROOT/tmp/agents/run-$$/transcript.jsonl"
cmp -s "$ROOT/tmp/agents/run-$$/work/notes/MOCK.txt" /dev/stdin <<'EOF'
written by the mock model
EOF

echo "PASS"
