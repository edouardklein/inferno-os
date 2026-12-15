#!/bin/sh
#
# b50-agent.sh -- run a Purgatorio agent in 9vm against the local model
# served by llama.cpp on the Intel Arc Pro B50.
#
#   ./b50-agent.sh SOURCE TASK [NAME]
#
# SOURCE is a directory under this tree (or under $NINEVM_ROOT, when set
# to /).  It is copied into the agent's private /work, the task runs, and
# the resulting tree is copied to $OUTDIR.
#
# Environment:
#   LLM_BASE       OpenAI-compatible base URL   (http://127.0.0.1:8081/v1)
#   LLM_MODEL      model name                   (first from /v1/models)
#   LLM9P_SOCK     irc: 9P socket for llm9p      ($NINEVM_WORK/llm9p.sock)
#   NINEVM_WORK    image/ELF directory          (~/.local/share/9vm)
#   NINEVM_IMAGE   root image                   ($NINEVM_WORK/root.img)
#   NINEVM_ELF     kernel ELF                   ($NINEVM_WORK/ipc.elf)
#   NINEVM_ROOT    directory 9vm exports        (this tree)
#   OUTDIR         where the result tree goes   (<tree>/tmp/agents-out/NAME)
#   AGENT_TIMEOUT  seconds to wait for the agent (300)
#
set -eu

ROOT=$(cd "$(dirname "$0")/../.." && pwd)
NINEVM=${NINEVM:-$ROOT/../9vm/9vm}
WORK=${NINEVM_WORK:-$HOME/.local/share/9vm}
IMG=${NINEVM_IMAGE:-$WORK/root.img}
ELF=${NINEVM_ELF:-$WORK/ipc.elf}
SOCK=${LLM9P_SOCK:-$WORK/llm9p.sock}
BASE=${LLM_BASE:-http://127.0.0.1:8081/v1}
NROOT=${NINEVM_ROOT:-$ROOT}
TIMEOUT=${AGENT_TIMEOUT:-300}
STEPS=${AGENT_STEPS:-24}

usage() {
	sed -n '3,25p' "$0" | sed 's/^# \{0,1\}//'
	exit 2
}

[ $# -ge 2 ] || usage
src=$1
task=$2
name=${3:-b50-$$}

[ -x "$NINEVM" ] || { echo "9vm not found at $NINEVM" >&2; exit 1; }
[ -f "$IMG" ] || { echo "missing root image $IMG (see ../9vm/inferno/README.md)" >&2; exit 1; }
[ -f "$ELF" ] || { echo "missing kernel ELF $ELF (run ../9vm/inferno/mkelf.py)" >&2; exit 1; }
[ -d "$src" ] || { echo "no such source directory: $src" >&2; exit 1; }
[ -x "$ROOT/appl/agent/host/llm9p" ] || {
	echo "build the host bridge first: make -C $ROOT/appl/agent/host" >&2
	exit 1
}

# The model must be up; its name comes from the server unless given.
models=$(curl -sf --max-time 5 "$BASE/models" 2>/dev/null) || {
	echo "no OpenAI-compatible server at $BASE" >&2
	echo "start llama.cpp there (see appl/agent/B50.md)" >&2
	exit 1
}
if [ -z "${LLM_MODEL:-}" ]; then
	LLM_MODEL=$(printf '%s' "$models" |
		python3 -c 'import json,sys; print(json.load(sys.stdin)["data"][0]["id"])' 2>/dev/null || true)
fi
: "${LLM_MODEL:=bonsai-9b-mtp}"

# Guest paths.  With the default export the host tree appears at /n/host;
# with NINEVM_ROOT=/ the tree's own path is appended to /n/host.
case "$NROOT/" in
/*)
	;;
*)
	echo "NINEVM_ROOT must be absolute" >&2
	exit 1
	;;
esac
abssrc=$(cd "$src" && pwd)
outdir=${OUTDIR:-$ROOT/tmp/agents-out/$name}
mkdir -p "$outdir"

# 9vm refuses to export the host root itself; NINEVM_ROOT is a
# directory (this tree by default, or $HOME for home projects).
if [ "$NROOT" = "/" ]; then
	echo "9vm refuses to export / over 9P; use NINEVM_ROOT=\$HOME or a workspace directory" >&2
	exit 1
fi

# Path of $1 relative to $2; empty when they are the same directory.
relpath() {
	case "$1" in
	"$2")	printf '%s' "" ;;
	"$2"/*)	printf '%s' "${1#"$2"/}" ;;
	*)	return 1 ;;
	esac
}

rootrel=$(relpath "$ROOT" "$NROOT") || {
	echo "this tree ($ROOT) must be under NINEVM_ROOT ($NROOT)" >&2; exit 1; }
srcrel=$(relpath "$abssrc" "$NROOT") || {
	echo "source must be under NINEVM_ROOT ($NROOT)" >&2; exit 1; }
outrel=$(relpath "$outdir" "$NROOT") || {
	echo "OUTDIR must be under NINEVM_ROOT ($NROOT)" >&2; exit 1; }

srcg=/n/host${srcrel:+/$srcrel}
outg=/n/host${outrel:+/$outrel}
agentg=/n/host${rootrel:+/$rootrel}/dis/agent.dis
llmg=/n/host${rootrel:+/$rootrel}/dis/lib/llm9p.dis
stateg=/n/host${rootrel:+/$rootrel}/tmp/agents

# Start llm9p on a unix socket unless a bridge already serves it.
started=
if [ ! -S "$SOCK" ] || ! pgrep -f "llm9p .*$SOCK" >/dev/null 2>&1; then
	rm -f "$SOCK"
	"$ROOT/appl/agent/host/llm9p" -l "unix!$SOCK" -b "$BASE" \
		-m "$LLM_MODEL" -t 300 > "$WORK/llm9p.log" 2>&1 &
	bridge=$!
	started=1
	i=0
	while [ $i -lt 50 ]; do
		[ -S "$SOCK" ] && break
		sleep 0.1
		i=$((i+1))
	done
	[ -S "$SOCK" ] || { echo "llm9p did not create $SOCK (see $WORK/llm9p.log)" >&2; exit 1; }
fi
trap 'if [ -n "$started" ]; then kill $bridge 2>/dev/null || true; fi' EXIT INT TERM

# Quote the task for the guest shell: a quoted word is single quotes,
# and a single quote inside one is two quotes (sh(1)).
esc=$(printf '%s' "$task" | sed "s/'/''/g")
cmd="$agentg -s $srcg -t '$esc' -n $name -l ns -L $llmg -D $stateg -x $STEPS -o $outg"

fifo=$WORK/.b50-in.$$
rm -f "$fifo"
mkfifo "$fifo"
log=$WORK/agent-$name.log
: > "$log"

(
	exec 3>"$fifo"
	i=0
	while [ $i -lt 45 ]; do
		grep -q 'mounted 9ring host' "$log" 2>/dev/null && break
		sleep 1
		i=$((i+1))
	done
	sleep 1
	printf '%s\n' "$cmd" >&3
	i=0
	while [ $i -lt "$TIMEOUT" ]; do
		grep -q "^\[$name\]" "$log" 2>/dev/null && break
		sleep 1
		i=$((i+1))
	done
	printf 'echo halt > /dev/sysctl\n' >&3 2>/dev/null || true
) &
feed=$!

set +e
timeout $((TIMEOUT + 90)) "$NINEVM" \
	-c "bootargs=local!#9/0 nobootprompt=local console=0" \
	-disk "$IMG" -ns "unix!$SOCK" -r "$NROOT" "$ELF" \
	< "$fifo" > "$log" 2>&1
rc=$?
set -e

wait "$feed" 2>/dev/null || true
rm -f "$fifo"

line=$(grep -a "^\[$name\]" "$log" | tail -1 || true)
if [ -n "$line" ]; then
	echo "$line"
else
	echo "agent did not finish (9vm rc=$rc); last output:" >&2
	tail -25 "$log" >&2
	exit 1
fi

if [ -d "$outdir" ]; then
	echo "result: $outdir"
fi
