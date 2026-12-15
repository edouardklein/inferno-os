# InferNode security ports

Searched `infernode-amd64` for security fixes and ported the namespace
traversal, read-only-mount, process-tree kill, 9P bounds, host-fs owner,
auth-key, and private-/prog packages.  Sources:

- `5307684de` — `pctl(NEWNS)`: a relative `..` left the new root (INFR-407).
- `702e3b344` — Plan 9 Fourth Edition `Cname`/mount-point stack; exact
  `undomount` (#537).
- `1c5015b6f` — preserve mount boundaries across parent walks (INFR-470).
- `ce477538d` — `MREADONLY`, the stack, 9P bounds, `devmnt` client checks,
  zero-element `Walkqid`.
- `21a1d7cb5` — `killgrptree`/`killtree`.
- `a0bce8522` — 9P marshalling: NUL strings, 16-bit stat/string bounds,
  oversized `Twalk`/`Rwalk`, size overflow.
- `b4866d181` — devfs wstat cannot name a new owner.
- `83a9f9237` — auth key files are private; expiry dates are exact.
- `Sh->systemfd` and private `#p/<pid>/wait`/`ctl` (Veltro exec worker).

## Ported

1. **NEWNS dot has its own name** — `os/port/inferno.c`,
   `emu/port/inferno.c`.  `slash` and `dot` each get a fresh `newcname("/")`.

2. **Plan 9 4e `Cname` stack** — `os/port/{portdat.h,portfns.h,chan.c}`,
   `emu/port/{dat.h,fns.h,chan.c}`: one slot per path element, copy-on-write,
   `cnamepush`/`cnamecross`, stack-aware `addelem`/`undomount`/`walk`/`namec`;
   slot 0 pins the root.

3. **`kchdir` hardening** — root `..` is a no-op, the old dot is not closed
   when the clamp returns it, and the dot swap takes `wlock(&pg->ns)`.

4. **`MREADONLY`** — `Sys->MREADONLY` (8); `Chan.mflag`;
   `mheadflag`/`mutatingmode`/`checkwritable`; mount/walk/namec checks,
   bind inheritance, `createdir`, union mounts, `rwrite`/`kwstat`.

5. **`killgrptree`** — `os/port/dis.c`, `emu/port/dis.c`, `devprog.c`
   (`killtree` ctl), `include/interp.h`.  Kills descendants in child
   `NEWPGRP`s.  The agent timeout uses `killtree` with a `killgrp` fallback.

6. **9P marshalling** — `lib9` and `libkern`: NUL strings, stat/string
   bounds, `Twalk`/`Rwalk` counts, wrapping sizes.

7. **`devmnt` client hardening** — `os/port/devmnt.c`, `emu/port/devmnt.c`:
   version validation, `Min9pmsg`, short/stray replies, zero-element
   `Walkqid`, tag-exhaustion cleanup.

8. **Private `#p` / `Sh->systemfd`** — `module/sh.m`,
   `appl/cmd/sh/sh.b`, `mload.b`, `appl/agent/agent.b`.  A command child
   opens `#p/<pid>/wait` and `#p/<pid>/ctl`, sends ctl to the agent, then
   `FORKNS` + `NEWFD` + `NODEVS`, and runs the shell with
   `Sh->systemfd` and its private wait fd.  The agent root no longer binds
   `/prog`; the child cannot attach `#I`, `#U` or `#~`.  The agent opens ctl
   only to send `killtree`.

9. **devfs wstat owner** — `emu/port/devfs-posix.c`: a wstat naming another
   owner is refused whole; naming the owner the file has is no change.
   `tests/wstat_owner_test.b`.

10. **Auth key permissions and dates** — `createsignerkey.b`,
    `mkauthinfo.b`, `getpk.b`: a key file that already exists is made 0600
    before the secret is written (or refused); `mkauthinfo` writes its
    parsed destination; dates reject non-digits, 31 February and years past
    2038; `getpk` fails on an unreadable file.

## Tests

- `tests/newns_root_test.b` — **16 passed, 0 failed** in hosted emu and
  native 9vm.
- `appl/agent/test/mrotest.b` — read allowed; write open, create and remove
  refused; plain `MCREATE` bind writable.
- `tests/wstat_owner_test.b` — foreign owner refused with the mode
  unchanged; same owner accepted; long owner refused.
- `createsignerkey` — pre-created 0644 key became 0600; `-e 31022030`
  reported `!no such day in that month` and left the file untouched.
- Agent self-test — `/prog` denied; `ls '#I'` in the child gives
  `mount/attach disallowed`; timeout gives
  `killed with killtree`; `/dis` read-only; mount walk `/n`.
- `appl/agent/test/run.sh` — `PASS` in emu; the same self-test passes in
  9vm using `/n/host/dis` and `/n/host/lib` as the toolchain.

## Not applicable

WPA and IMAP do not exist in this tree.  `find` over the tree finds 0 files
named `*wpa*` or `*imap*`; a word search finds only the comment
`CRAM verification for IMAP (RFC2195 ...)` in `module/auth9.m`; there is no
WPA supplicant and no IMAP client (`appl/cmd/mail` has only `sendmail`).
InferNode's `ca20c7c73` and `facdbc558` therefore have no target here.

## 64-bit native kernel

`purgatorio-64` now builds and boots a native x86-64 kernel.  The machine
layer, the 9vm board and a clang-adapted `os/port` live in
`purgatorio-64/os/native64`; the build uses clang/LLD, not `8a/8c/8l`.
`purgatorio-64/tests/host/amd64-boot.sh` boots 13 tests under 9vm:
kernel, port, proc, preemption, clock, qio, fmt, chan, Dis VM, JIT, the
`#~` 9P ring, `devmnt` mount, and a 64-bit shell.  All pass:

```
PASS kerneltest   kerneltest passed
PASS porttest     porttest passed
...
PASS shelltest    native-64-shell-ok

PASS (native x86-64 kernel)
```

`os/pc` is still the 386 kernel; the 64-bit emulator and its tests are
unchanged.  See `purgatorio-64/os/native64/README.md`.
