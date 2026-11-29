# Changelog

## Unreleased

- Build the WM TSX consumers with published Ziran `f065682d` and Kryon
  `55a24a22`. Recognize the Task Manager PID column and resized action control
  separately in the private GUI integration test.
  Check preinstall bundles against ZX revision 29 and the existing hosted
  surface close and GPU bindings.

- Build the maintained About, Directory Browser, Log Window and Memory ports
  with the published Ziran toolchain, using the package's declared module
  roots instead of adding duplicate source paths. Apply the same build fix
  to the shared Tcl/Tk runner and remaining Tcl/Tk recipes. Wait for the
  fixture's own task label in the Log Window integration test.
  Refresh all 18 preinstall bundle sizes and digests and identify the
  maintained upstream repositories.

- Create and retain portable GPU targets in the Dis window host before painting,
  and rebind resized targets without routing GPU frames through CPU uploads.

- Build a dedicated Dis sleeper for the Task Manager integration test and
  recognize the current guest title bar and menu positions.

- Compose the fallback desktop panel dock, task buttons and cascading menus in
  TSX, retaining native menu discovery, keyboard navigation and host painting.

- Compose Edit and Brutus menus, dialogs and text areas in TSX, retaining native
  file operations, syntax spans, SGML formatting and search behavior.

- Compose Calendar's clock, date grid, event marks, schedule editor and dialogs
  in TSX, retaining native date rules, schedule storage and time setting.

- Compose SamTerm's toolbars, file tabs, split text panes, scrollbars and popup
  menus in TSX, retaining native sam wire protocol, rasp buffers and editing.

- Compose Readmail's connection form, header list and message panes in TSX,
  retaining native POP3/APOP authentication, navigation and mailbox operations.
- Compose Telnet's toolbar, connection form, transcript and edit popup in TSX,
  retaining native TCP transport, option negotiation and terminal editing.

- Compose Sendmail's toolbar, connection form, message headers and body in TSX,
  retaining native SMTP delivery, reply headers and mailbox saving.

- Compose Unicode Browser's navigation, character lists, glyph table, search
  fields and inspector in TSX, retaining native Unicode data and font handling.

- Compose Reversi's player menus, level fields, status and board in TSX while
  preserving the native minimax engine, legal moves and last-move replay.

- Synchronize native CPU drawing with retained portable GPU targets before
  reads, masked draws and later partial GPU updates. Preserve RGBA/BGRA/XRGB
  transfer semantics, validate resized readback bounds and expose the native
  `CloseHost` capability for deterministic portable window teardown.

- Compose Polyhedra's controls, solid menu and animated canvas runs in TSX,
  preserving native geometry, shading, rotation and pointer input.

- Compose Tetris's board, next-piece preview, score panel and high-score table
  in TSX while keeping native gameplay, keyboard input and score persistence.

- Compose Bounce's toolbar, canvas, drawn lines and moving balls, and Mine
  Sweeper's board, status and restart menu in TSX while preserving native game
  rules and pointer input.

- Add retained OpenGL frame presentation and XRGB32 screen fills/window
  composition to the Linux/i386 X11 emulator, with synchronized CPU image readback,
  automatic hardware selection, explicit software-OpenGL testing, required-GPU
  mode and the existing X11 host. Accelerate all twelve unmasked Draw operators
  and expose typed portable GPU paint capabilities with per-window retained
  targets, atomic commits, direct texture composition and deterministic release.
  Preserve native masked/image-format software drawing. Correct framebuffer copy
  row bounds and include the right and bottom screen edges.

- Compose Connect's player menus, skill fields and status, and Snake's score
  labels and screen layout in TSX, preserving native game rules and board drawing.

- Compose Audio Player, AVI Player, Fractal Browser and the Collide toolbar in
  TSX. Preserve native audio streaming, AVI decoding, fractal calculations and
  simulation drawing, with existing controls and pointer behavior.

- Move File Chooser, Dis Module Manager and the VT toolbar layout and event
  wiring into TSX, preserving native browsing, parsing and terminal rendering. Compose
  nested chooser scroll regions through TSX callbacks, bind caller-owned edit
  state directly and reserve plain Tab in the path field for path completion.

- Compose Counter, Stopwatch, Colors, Date and Image Viewer through Kryon's
  public TSX widgets, with application state in Ziran modules, and build their
  installed ZX bundles from those TSX entries. Pin a TSX-capable compiler and
  matching Kryon package in the UI manifest and lockfile. Route remaining
  bundled applications through the public TSX widget boundary and bind field
  edits without keeping borrowed input views live across updates. Return success
  when file chooser selection or cancellation closes its pending frame.

- Port the filesystem prototype reader to the shared Ziran `fsproto` SDK module,
  preserving quoting, environment substitution, inherited paths, mode flags,
  sorted wildcards and diagnostics. Return owned results, identify missing
  environment variables, and remove the replaced Limbo interface and Dis binary.

- Replace the Limbo QuickTime metadata reader with shared `quicktime` and
  `quicktime_input` Ziran SDK modules. Keep movie and track fields, fix buffered
  short reads, bound atom traversal, and remove the old interface and Dis binary.

- Replace the serial, keyboard and Mind Path infrared readers with shared Ziran
  `ir`/`ir_input` SDK modules and ship `irtest.zx` with `-s` and `-m` modes.
  Preserve button translations and serial setup, finish at EOF, and remove
  the replaced Limbo sources, interface and Dis binaries.

- Share Tetris and Snake score files through `appl/lib/scoretable.zi`, preserving
  tied ranks, Limbo integer parsing, whitespace normalization and the best ten
  entries. Remove the replaced Limbo score table and Dis binary.

- Share RIFF/AVI metadata, palette and frame parsing through `appl/lib/riff.zi`,
  use it in the ZX AVI Player, and remove the unused Limbo RIFF library and Dis binary.

- Run fresh package-built ZX windows with Ziran’s readable `alias__module` capability names, while retaining support for installed bundles with older hashed names. Refresh the window-manager lockfile and preserve child diagnostics in the private graphics probe.

- Export the TaijiOS guest SDK as a Ziran package so Rill and Explorer can build against its public desktop, filesystem, window, catalog and surface modules.

- Rename the guest install tree from `dis/` to `zx/`: the guest now runs programs from `/zx` (`/zx/wm/wm.zx`, `/zx/lib/...`, `/zx/emuinit.dis`). The emulator's boot module, ZX command resolver and `/zx/lib` module root, both `mkroot` scripts, every `DISBIN=$ROOT/zx...` mkfile, the `module/*.m` `PATH` constants, `appl` sources, the desktop catalog generator, `tools/install-desktop.sh`, `lib/` setup files, tests, man pages and plans now name `/zx`. Legacy `.dis` modules still install there until their ZX ports land. Paths that keep the old name: `acme/dis` (Acme's own helper directory), the `dis(2)`/`dis(6)` manual pages about the Dis VM, and the `build/dis-*` test fixture directories. Older entries below keep the `/dis` paths they had when they shipped. Rebuild the emulator and reinstall guest programs after updating; launchers and roots built before this change still point at `/dis`.

- Ship Sam (`sam.zx`) only as ZX and remove its Limbo sources (`appl/wm/sam.b`, `samstub.b`, `samstub.m`, `samterm.m`, `samtk.b`, `samtk.m`). It keeps the Plan 9 `sam -R` binary wire protocol over `#C` (`/cmd/clone`), rasp section buffer (`Section` holes/splits/line scans), split `~~sam~~` command and work flayers, Button-2 Edit menu (`cut`, `paste`, `snarf`, `look`, `send` / `/<pattern>`), Button-3 File menu (`new`, `zerox`, `close`, `write`, sorted file list with zerox cycling), proportional scrollbars, double-click `Tdclick`, `/chan/snarf` sync, `samterm.log` tracing, and an interactive offline local mode when host `sam -R` is absent.

- Ship VT (Virtual Terminal), RT (Dis Module Manager), and Brutus only as ZX and remove their Dis versions. VT keeps the dynamically resizable 16-color VT100/ANSI emulator, Raw/Echo/Reverse toggles, and interactive `/dis/sh.zx -n` over guest pipes; RT keeps pure-Ziran `.dis` binary parsing, full 176-opcode disassembly, `.s` export, and lossless runtime flag/stack-extent rewriting; Brutus keeps SGML (`<SGML>\n`) and plain-text editing, all 33 font/size and structural tags, Hebrew RTL keyboard remapping, extension insertion (`excerpt`, `image`, `mod`, `table`), command-bar search/line jumps, `/chan/snarf` integration, and dirty confirmation (retaining `dis/wm/brutus/*.dis` for `appl/cmd/cook.b`).

- Ship Readmail and Telnet only as ZX and remove their Dis versions. Readmail keeps POP3 over `taijios_dial` with APOP MD5 challenge-response (`taijios_keyring`) and USER/PASS login, `STAT`/`RETR`/`DELE`/`TOP` headers browser, Prev/Next navigation, Reply/Forward launching `/dis/wm/sendmail.zx`, and Save via `/dis/wm/filename.zx`; Telnet keeps TCP dialing, RFC854 IAC option negotiation (`Binary`, `Echo`, `SGA`, `Term` `"dumb"`, `Line Mode`, `AYT`), CR/LF mapping, Hold mode, `^H`/`^W`/`^U`/`^D` editing, and Cut/Paste/Snarf/Send with `/chan/snarf`.

- Ship Sendmail only as ZX and remove its Dis version. It keeps Connect/Disconnect over `taijios_dial` (SMTP `HELO`, `MAIL FROM`, `RCPT TO`, CC list, `DATA`, `Subject`, `QUIT`), No CC, New, Save via `/dis/wm/filename.zx`, reply header prefill from Readmail, and `/usr/<user>/mail/{smtpserver,domain}` defaults.

- Ship AVI Player and WmPlay only as ZX and remove their Dis versions. AVI Player keeps File (via `/dis/wm/filename.zx`), Stop, Pause, Play, and 8-bit uncompressed and BI_RLE8 RIFF/AVI decoding; WmPlay keeps Inferno audio header validation (`rate` magic, `\n\n` terminator, 4-byte alignment), `/dev/audioctl` setup, `/dev/audio` streaming and file selection.

- Ship Unibrowse (Unicode Browser) only as ZX and remove its Dis version. It keeps By Category (`/lib/unidata/blocks.txt`), By number (hex lookup), Symbol wordsearch (`/lib/unidata/index2.txt`), Font information (with font chooser), the 3 by 8 glyph table with Next/Prev paging, and the Character Inspector (`/lib/unidata/unidata2.txt`, 22 category names, Snarf and Paste).

- Ship Edit only as ZX and remove its Dis version. It keeps File (New, Open... via the ZX File Chooser, Save, Save As..., Exit with dirty-discard confirmation), Edit (Cut, Copy, Paste synced with `/chan/snarf` and button-2 popup), Search (Find..., Replace with..., Find Again, Find and Replace, Find and Replace All), and Options (Limbo keyword/comment syntax highlighting with auto-indent, and configurable Indent).

- Ship Reversi only as ZX and remove its Dis version. It keeps the 8 by 8 board, ring-weight and corner-line alpha-beta minimax at full default level 6, Black and White Human/Machine menus, level entries, last move replay, and `-a`, `-p` and `-s` flags; the model replays a complete 63-1 game recorded from the Dis version and matches its minimax evaluations and leaf counts.

- Ship Mand (Fractals) only as ZX and remove its Dis version. It keeps the 60-bit fixed-point Mandelbrot and Julia sets, the 256-entry RGB colour cube (`[R [G [B]]]`), the Green's-theorem contour-crawl Fill toggle, the Depth divisor entry, button-1 drag-rectangle zoom, button-2 Julia selection, and button-3 view-stack zoom-out.

- Ship Collide only as ZX and remove its Dis version. It keeps the cube, sphere and ellipsoid surrounds (`-c`, `-s`, `-e`), flat mode (`-f`), orthographic and perspective projections (`-o`, `-p`), object counts (`-b`, `-v`), pairwise equal-mass elastic collisions, depth-sorted rendering, and the zoomin, stop, zoomout, slow, objects and fast buttons.

- Ship Connect only as ZX and remove its Dis version. It keeps the 7 by 6 board with its incremental line values, the machine's minimax with its alpha-beta and tie-breaks, the Human and Machine menus, the level entries and a click's column. The model replays a game the Dis printed move by move with the same values, and the search runs in slices between frames where the Dis's process thought through one turn. Black's default level is 3, not the Dis's 8, because the ZX host runs the search about seventy times slower than the Dis interpreter; the entry still takes 0 to 10.

- Ship Bounce only as ZX and remove its Dis version. It keeps the toolbar's ball buttons and count label, lines drawn from either pointer button's press to its release, and the random balls with their speeds and colours; the model replays ten bounces recorded from the Dis rules, stopping where the Dis's own int-truncation boundary check turns on the host's last-bit rounding.

- Remove the MPEG Player, a stale pre-4e Dis binary that fails at load and whose source no longer compiles.

- Ship the File Chooser only as ZX and remove its Dis version. It keeps the Miller columns, the glob patterns, the path and filter rows, the Tab expansion to the browsed path, double-click acceptance and the chosen path on standard output.

- Ship Coffee and Man only as ZX and remove their Dis versions. The Tcl/Tk apps keep the six-cup Coffee animation with Stop/Go and the three sliders, and the manual browser's lookup, search and history.

- Ship Calendar only as ZX and remove its Dis version. It keeps the month grid, the coloured marks, the schedule records with Del and Save, the Set Time dialog and the recorded window sizes.

- Ship Polyhedra only as ZX and remove its Dis version. It keeps the solids, the thirteen greys, the z-buffered concave faces and the controls, and turns at about 1 to 2 frames a second under the ZX engine.

- Add emu -x, which ends the emulator when its boot program ends, even while servers it started keep running.

- Give ZX programs pctl's FORKENV, NEWNS, NODEVS and NEWPGRP and the process id, so ZX shells keep their variables apart.

- Remove the QuickTime Player, a stale Dis binary that failed to load and whose source no longer built.

- Ship Mine Sweeper and Tetris only as ZX and remove their Dis versions.

- Bring the ZX image viewer to the Dis viewer's features: animated GIFs, X bitmaps and PIC pictures, several files at once, files plumbed to the view port with -i, Save as an Inferno image, and -f.

- Add /dis/alphabet.zx, Alphabet in Ziran: the typed evaluator, its rewriter and the builtins of "load alphabet", with the modules of the root typeset. The Dis alphabet stays until the ZX shell runs it as its builtin.

- Ship Snake only as ZX and remove its Dis version.

- Open Inferno images and GIF pictures in the ZX image viewer, and remove the Dis viewer.

- Ship the Directory Browser only as ZX and remove its Dis version.

- Report RSA keys from taijios_keyring as the Limbo Keyring does, including a negative private exponent, and accept 0 rounds and key sizes from 8 bits.

- Let ZX commands run from the Dis shell start, wait for and kill children, and let ZX programs change their current directory.

- Ship System Log only as ZX and remove its Dis version.

- Ship Memory Monitor only as ZX and remove its Dis version.

- Ship About Inferno only as ZX and remove its Dis version.

- Give ZX programs the Keyring cryptography: digests, HMAC, AES-CBC, big integers, and RSA, DSA and ElGamal keys and signatures.

- Let ZX programs dial, announce and listen on the guest network, export part of their namespace, and serve a file2chan file.

- Let ZX programs create pipes, mount 9P servers, bind and unmount names, fork their namespace, start children on chosen streams, and poll any handle without waiting.

- Ship Clock and Stopwatch only as ZX and remove their Dis versions.

- Open the Rill desktop without loading Dis when the emulator starts without a command and the ZX window manager is installed, start command names from their ZX bundles, and hide catalog entries that need Dis there.

- Exit the ZX desktop cleanly after closing a window whose application was still drawing.

- Let System Log and other ZX windows poll stdin under the native window manager, so all installed ZX app bundles run without Dis.

- List and end running ZX processes in Task Manager when the guest runs without Dis.

- Let a ZX guest stop a running child with `taijios_process.Kill`, using Ziran's run stop requests, including a child blocked in a device read or window wait.

- Draw native title bars for ZX windows under the Rill desktop, with move, maximize, restore, hide and close, and keep windows below the panel when it changes size.

- Give each game and demo a distinct transparent icon, classify Brutus as an editor, and remove the repeated TaijiOS prefix from catalog descriptions.

- Start the installed Rill desktop by default and give the emulator a 128 MiB main memory pool so multiple guest apps can run together.

- Run the panel, window placement and chrome, Task Manager, Explorer, Clock, Stopwatch, and Counter through ZX while keeping compatible Dis fallbacks.
- Port Colours to ZX with the 256-color Draw palette, resizable cells, and sampling within the guest display.
- Open the existing ZX About Inferno and Memory Monitor from the System menu when installed.
- Port the Date window to ZX with the guest timezone and live second updates.
- Keep the desktop responsive when closing ZX windows that never read stdin.
- Use the Ziran window placement service in the desktop and remove Winplace Dis.
- Let the Linux emulator boot directly into a console ZX bundle without loading Dis.
- Add Ziran layer compositing and a combined pointer and keyboard stream for direct ZX guests.
- Run console ZX child commands with inherited guest streams and no Dis scheduler.
- Launch and collect concurrent native ZX children while keeping guest device descriptors private.
- Add Ziran workspace, focus, window stacking, and pointer capture for the native compositor.
- Add an opt-in Ziran window manager that runs multiple existing ZX GUI apps directly on Linux without Dis.
- Let Rill start under the Ziran window manager, launch ZX catalog entries, and control native windows and workspaces.
- Support app-requested window resizing, custom cursors, and guest pixel sampling during a drag on the native ZX desktop.
- Lock TaijiOS Tcl and Tk to the canonical source packages so each ZX application can select the Tk features it uses.

- Avoid redundant pointer-motion events on stationary ZX button presses and releases.

- Cache registry menu names, localized names and visible entries on reload, and index desktop IDs without changing override order.

- Upload packed RGB strips directly from portable software surfaces without
  converting every pixel to RGBA inside the guest.
- Consume opted-in read-only packed RGB slices synchronously without expanding
  each pixel into a host value, while retaining ordinary slice fallback.
- Expose millisecond Unix time separately from monotonic deadlines so portable
  guests can align visible clock updates with wall-clock boundaries.

- Decode large admitted images in bounded cooperative ZX segments with finite work, time and cancellation limits.

- Add a ZX PNG/JPEG image viewer with transparency, fit/zoom controls, scrolling, bounded input, and catalog MIME associations.

- Forward the Rill desktop console to host output without creating a Log window or task.

- Render guest title bars with built-in Sweet-Dark colors, round theme controls, centered ellipsized titles, and distinct inactive states.

- Add a freedesktop application catalog, desktop-entry parser, locale and action support, command expansion, and icon-theme lookup for Rill.
- Register guest applications with consistent PNG icons, keeping command tools out of the graphical menu, and supply themed home, drive, trash, clipboard and volume icons.
- Provide a user desktop installer and TaijiOS icons at standard hicolor sizes, and publish the logo through the emulator's X11 window icon.

- Store each desktop entry's localized Name in a fixed inline buffer instead of
  a borrowed slice, so app registry records stay valid across reloads and
  guests never read freed registry memory for localized menu names.

- Drop stale SYSMODULES references to modules removed upstream: `db.m` and its
  family in `appl/lib`, `dict.m` in the ppp and nppp build rules, and
  `powerman.m`/`watchvars.m` in `appl/lib`, unblocking `wmsrv.install` and the
  ppp installs.

- Fix `appl/cmd` ZX bundle rules: register each source root once for `tclsh`
  and the Tcl/Tk apps instead of passing the same directory as both `--root`
  and `--module-path`, and give the disk commands per-target host binds
  matching their actual imports so `format`, `ftl`, `kfscmd`, `mbr`, `mkext`
  and `mkfs` bundle again.

- Compose the wm Clock with the public TSX Box and Shape components
  (`appl/wm/clock.tsx` replaces the `clock.zi` that reached into
  package-private draw functions); the local-time and radial clock math stays
  native.
