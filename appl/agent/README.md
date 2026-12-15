# agent — isolated LLM agents in Purgatorio

`agent` is a Limbo harness that runs OpenAI-compatible chat models against a
private copy of a working directory.  Every agent instance gets its own
Purgatorio name space, made with `pctl(NEWNS)`: its root contains only the
copied tree (`/work`), the model service (`/n/llm`), a private `/tmp`, and a
toolchain (`/dis`, `/lib`) so the shell can run (read-only in the 9vm image).
There is no `/net`, `/n/host` or `..` path out.

The model connection is a 9P file tree served by `llm9p`, a small C program on
the host.  The guest never needs TLS or a network stack: `llm9p` uses libcurl
(and therefore OpenSSL) for HTTPS and libixp for 9P.  In 9vm the guest reaches
it through the `#~/ns` relay, so this works without a TAP device or root.

```
       Limbo (guest)                          host
  ┌─────────────────────┐            ┌──────────────────────┐
  │ agent supervisor    │            │ llm9p                │
  │  copy srcdir        │            │  libixp    9P server │
  │  export /work ──────┼── 9P ─────▶│  libcurl   HTTPS     │
  │  spawn runner       │            │  cJSON               │
  │   pctl(NEWNS)       │            └──────────┬───────────┘
  │   mount /work (9P)  │                       │
  │   mount /n/llm ─────┼── 9P ────────────────┘
  │   NODEVS, NEWFD     │                       │
  │   tool loop         │            api.openai.com / llama.cpp
  └─────────────────────┘
```

## Build

In the Purgatorio tree:

```sh
cd appl/lib && mk install         # builds and installs /dis/lib/llm9p.dis
cd ../agent && mk install         # builds and installs /dis/agent.dis
make -C host                      # builds the host bridge (libixp + libcurl)
```

`appl/agent` is in `appl/mkfile`, and `llm9p.dis` is in `appl/lib/mkfile`, so a
normal tree build picks both up.  `os/pc/pc` embeds `/dis/agent.dis` and
`/dis/lib/llm9p.dis` in the kernel root, so build and install the app before
rebuilding `os/pc`.  The host bridge needs `libixp` (default
`../../../../libixp`, override `IXP=`) and libcurl headers (multiarch path,
override `CURLINC=`).

## Run the bridge

Local llama.cpp / Ollama / vLLM:

```sh
appl/agent/host/llm9p -l tcp!127.0.0.1!15642 \
    -b http://127.0.0.1:8081/v1 -m my-model
```

OpenAI:

```sh
OPENAI_API_KEY=... appl/agent/host/llm9p -l unix!/tmp/llm9p.sock \
    -b https://api.openai.com/v1 -m gpt-4o-mini
```

The service also has `--mock`, which answers the first turn with a `write`
tool call and the second with a final message; it is what the smoke test uses.

## Run an agent

```sh
agent -s /n/host/project -t 'Fix the failing test' \
      -n fix1 -l tcp!127.0.0.1!15642 -m my-model

# or use a service already mounted at /n/llm
agent -s /n/host/project -t 'Fix the failing test' -n fix2 -l /n/llm
```

Or several agents from a config:

```
llm unix!/tmp/llm9p.sock
model gpt-4o-mini
state /tmp/agents
steps 24

[agent alpha]
source /n/host/project-a
task Add a README.

[agent beta]
source /n/host/project-b
task Fix the build.
```

Each agent ends with its final message on standard output.  Its state lives in
`<state>/<name>/`: `work` (the copy), `transcript.jsonl`, `manifest.before` and
`result`.  `-o outdir` copies the resulting tree out.

## Isolation

`agent -S` performs a self test inside the new namespace.  On the native
Purgatorio kernel under 9vm it prints:

```
selftest: namespace root listing:
  /dev
  /dis
  /env
  /fd
  /lib
  /n
  /prog
  /tmp
  /work
  /net                     denied ('/net' file does not exist)
  /net/tcp                 denied ('/net' file does not exist)
  /prog                    denied ('/prog' file does not exist)
  /n/host                  denied ('/n/host' does not exist)
  /work/../../etc/passwd   denied ('/work/../../etc' directory entry not found)
selftest: write /work/PROBE ok
selftest exec: status: 0
--- stdout ---
shell-ok
/work
PROBE
file.txt
sub

selftest child #I: status: errors
--- stderr ---
ls: #I: mount/attach disallowed
selftest edit: replaced 2 occurrence(s) in EDIT.txt
selftest edited: gamma beta gamma
```

The write goes through the supervisor's 9P export, not the host filesystem.

## Verified

* `emu` + mock bridge: two turns, `write` tool call, `notes/MOCK.txt`
  created (a nested path, which exercises path cleaning and parent creation).
* `emu` + local `bonsai-9b-mtp` over `/v1/chat/completions`: two turns,
  `write` tool call, `hello.txt` containing `hi`.
* 9vm native Purgatorio + `#~/ns`: two turns, `write` tool call,
  `notes/MOCK.txt` created in the guest, `ns 9ring relayed 13 request(s)`.
* Two agents from one config: `alpha` had only `a.txt`+`MOCK.txt`, `beta`
  only `b.txt`+`MOCK.txt`; `-o` collected them separately.
* Guest-mounted service: `mount -A '#~/ns' /n/llm` in 9vm, then
  `agent -l /n/llm` with the local `bonsai-9b-mtp` model; the supervisor
  re-exported `/n/llm` into the agent namespace and `hello.txt` contained
  `hi`.
* `exec` + `edit` in the self test: `echo shell-ok; pwd; ls` returned status
  0 with `shell-ok` and `/work`, and `edit` replaced both occurrences of
  `alpha` with `gamma`.
* Real local model: a task asking it to edit `main.txt` and then `cat` it
  produced `tool edit: replaced 1 occurrence(s)` and `tool exec: status: 0`,
  with `main.txt` containing `goodbye`.
* Timed kill: `exec` of `sleep 5` with `timeout:1` returned
  `timeout after 1s (process group N killed)` in both emu and 9vm.
* Read-only toolchain: `/dis is read-only` and
  `MREADONLY enforced (write denied)` in the self test; `mrotest` on the
  native kernel denies write-open, create and remove while allowing reads.

## Kernel changes for read-only `/dis`

InferNode adds a `MREADONLY` mount flag (`Sys->MREADONLY`, 8) and uses it when
it narrows `/dis`.  Purgatorio had no such flag, so this tree now has the
equivalent: the mount records the flag, channels carry it through
`walk`/`cclone`/`namec`, and `open` for write, `create`, `remove`, `wstat` and
`write` are refused through such a mount (`bindmount`, `chan.c`, `sysfile.c`
in `os/port` and `emu/port`).  `mrotest.b` in this directory binds a writable
directory read-only and checks read/write/create/remove.

InferNode also restricts `/dis` to an allowlist (`lib/`, `veltro/`, the shell
and granted tools).  Here `/dis` stays whole because arbitrary builds need
`limbo`, `mk` and their data; it is read-only instead.

## 9vm

Build the kernel as usual, then give 9vm the relay socket:

```sh
llm9p -l unix!/tmp/llm9p.sock -b http://127.0.0.1:8081/v1 -m my-model &

9vm -c "bootargs=local!#9/0 nobootprompt=local console=0" \
    -disk /tmp/9vm-inferno/root.img \
    -ns unix!/tmp/llm9p.sock \
    -r /path/to/purgatorio \
    /tmp/9vm-inferno/ipc.elf
```

In the guest:

```sh
/dis/agent.dis -s /n/host/project -t 'Fix the build' -n fix1 -l ns
```

`-l ns` opens `#~/ns`; `-s /n/host/...` copies through 9vm's host 9P mount.
If the image's `/dis` is read-only and does not carry the app yet, run
`/n/host/dis/agent.dis`; it falls back to `/n/host/dis/lib/llm9p.dis` for the
client module.

## This machine: Arc Pro B50

`B50.md` records the local setup: llama.cpp with SYCL on the Intel Arc Pro
B50 at `127.0.0.1:8081`, `llm9p` on a unix socket, and 9vm booting the
agent with `-ns`.  `b50-agent.sh SOURCE 'task' NAME` runs one end to end
and copies the result to `tmp/agents-out/NAME`.

## Output view

`view` shows agent state in a tview-limbo interface: a list of agents and a
live result/transcript pane (refreshed once a second).  The library is
vendored as `appl/lib/tview.b` + `module/tview.m` (MIT, see
`appl/lib/tview-LICENSE`); `mk install` builds `/dis/lib/tview.dis` and
`/dis/view.dis`.

```sh
view -d /tmp/agents            # TUI; needs a Draw context / wm
view -d /tmp/agents -n fix1    # preselect an agent
view -d /tmp/agents -t         # headless: print result + transcript
```

Without a window, or when Wmlib cannot load, `view` prints the same text on
standard output.

## Tools

`read`, `write`, `edit`, `list`, `stat`, `remove`, `search`, `exec`.
Paths are relative to `/work`; absolute paths and `..` are refused.

`exec` runs `sh -c` in a child process with cwd `/work`, capturing stdout,
stderr and status.  It becomes a process-group leader; if the call's
`timeout` (seconds, default 120, max 3600) expires, the group is killed with
`killgrp` and the partial output is returned.  `edit` replaces exact text in a
file, preserving its mode.

The shell has `/dis` and `/lib` (mounted from the supervisor with
`MREADONLY`), `/dev/null`, `/fd` and `/env`; it still has no `/net` and no
`/prog`.

A command child opens its own `#p/<pid>/wait` and `#p/<pid>/ctl` before it
restricts itself, then `FORKNS` + `NEWFD` + `NODEVS`, and runs the shell with
`Sh->systemfd` and the private wait fd.  The agent opens the child's ctl only
to send `killtree` at the deadline.  Thus the agent root does not expose
`/prog`, and the child cannot attach `#I`, `#U` or `#~`.  The agent process
itself still carries the fixed file tools; only the command child is the
command execution boundary.

## Limitations

* The state directory must be writable by the guest.  On a read-only root,
  put it on a writable mount.
* `-o` copies the whole tree back; it does not merge deletions.
* `exec` runs with the agent's `/prog`, so it can signal other processes in
  the same Inferno instance.  Give each agent its own emu/9vm when agents do
  not trust each other.  InferNode avoids exposing `/prog` by opening private
  `#p/<pid>/wait` and `ctl` fds before `NODEVS` and using its `Sh->systemfd`;
  Purgatorio's shell does not have that entry point yet.
* The read-only mounts need the `MREADONLY` kernel flag.  It is ported here
  (see "Kernel changes"); an old kernel silently ignores it.
* `NODEVS` blocks the network devices (`#I`, `#U`, `#~`) and there is no
  `/net` in the root.  It deliberately leaves `#p`, `#e`, `#s` and `#D`
  attachable, per `pctl(2)`; `NEWENV` empties the environment, but `#s` still
  exposes any service posted in the srv namespace.  By default nothing there
  exports a network stack.  If that matters, add a kernel `NOSRV` flag or do
  not post network-exporting services.
* `llm9p` allows only localhost plus `--allow-host` targets.  Pass
  `--allow-any` only on a trusted host.
