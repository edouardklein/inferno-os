# Inferno OS: Linux/amd64 port

English | [日本語](README.ja.md)

This is a fork of [inferno-os/inferno-os](https://github.com/inferno-os/inferno-os)
that makes the hosted `emu` run on 64-bit Linux (amd64), with the interpreter,
a new JIT compiler (`libinterp/comp-amd64.c`), the X11 window manager and the
debugger.

The original README is [`../README.md`](../README.md) and is unchanged.
This page is shown by GitHub instead of it, only because it lives in `.github/`.

## Branches

| Branch | Contents |
| --- | --- |
| `amd64-port` | The port. Start here. |
| `upstream-fixes` | Bug fixes for upstream Inferno itself, based on upstream master, independent of the port. |
| `master` | Upstream master as of the fork point. |

See [`../NOTES.amd64-port`](../NOTES.amd64-port) for things that cannot be
seen from the tree alone (for example, the binaries removed because their
source no longer exists).

## Build

Requires gcc, libc headers and the X11 development files
(Debian/Ubuntu: `gcc libc6-dev libx11-dev libxext-dev`).

```sh
git clone --recurse-submodules -b amd64-port https://github.com/nobuyuki/inferno-os.git inferno-os
cd inferno-os
```

`libfreetype/libfreetype` is a git submodule; if you cloned without
`--recurse-submodules`, run `git submodule update --init`.

Edit the `ROOT=` line in `mkconfig` to the absolute path of this directory
(upstream's default is `/usr/inferno`), then:

```sh
export PATH=$PWD/Linux/amd64/bin:$PATH
./makemk.sh            # bootstraps mk
mk install             # emu, libraries, tools
cd appl && mk install  # 64-bit .dis files into dis64/ and acme64/
```

## Run

```sh
emu -c1 -g1600x1000 wm/wm     # JIT on, graphical
emu -c0 /dis/sh.dis           # interpreter only
```

`emu-g` is the build without graphics. `emu` does not exit on end of
input on stdin, so end scripts with `shutdown -h`.

## Things to know

- **64-bit `.dis` files.** A Dis word is 64 bits wide here, so 64-bit
  `.dis` files differ from the 32-bit ones in the tree (different magic).
  They are build output, not committed: `dis64/` and `acme64/` are
  gitignored and are bound over `/dis` and `/acme` by the 64-bit `emu`.
  The tracked `dis/` is the unchanged 32-bit tree. Run `cd appl && mk install`
  after building, or `emu` will have no programs to start.
- **Limbo `int` is still 32 bits**, sign-extended in its word.
- **C `long` is 32 bits.** The C code is compiled with `long` defined as
  `int` (Plan 9's own amd64 model); see `Linux/amd64/include/lib9.h` and
  `mkfiles/chklong`.
- **Native kernels** (`os/pc` and the like) were not ported to amd64. The
  cross compilers in `utils/` build on an amd64 host and give the same output
  as on a 386 host; a 32-bit kernel built there needs `limbo -W 32`.

## Scope

The aim of this port is preservation: programs that ran on 32-bit hosted
Inferno should run, with the same results, on current 64-bit Linux. It was
checked mainly by running the same commands on a 32-bit baseline and on this
`emu` and comparing the output, with the JIT both on and off. It is not
performance work, and only Linux/amd64 is covered.

## License

As upstream; see [`../NOTICE`](../NOTICE).
