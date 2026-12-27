# Bitbucket and Google Code follow-up

The [explorer](explorer.html) adds 32 branches and 440 reachable commits. All 317 previous branch tips retain their hashes. Two previously visible lines now continue into new tips, the Google Code labs and Boddie's gunzip work. The [source inventory](SOURCES.md) describes the additions. [Pinned inputs](sweep.json) include duplicates kept locally under `refs/imports/sweep/`.

## Mercurial bundle

All 1,508 pairs of Mercurial nodes and Git object IDs agree with the supplied revision map. Of the 27 heads, ten contain missing history. The [crosswalk](sweep-crosswalk.tsv) records the disposition of each revision.

* 1,429 have a unique matching tree and author timestamp in the earlier collection, ignoring only the top-level `.hgtags`.
* 13 more have an exact Mercurial node ID in the [earlier imports](legacy-crosswalk.tsv). Some targets are archive-only.
* 66 were replayed, including nine merges. At all 12 transitions from existing history, the parent also matched by subject and a direct Git comparison showed no differences outside `.hgtags`. The table gives the initial base. [Ordered parents](sweep-replays.tsv) include the additional merge ancestry.

| Explorer branch | Replayed commits | Initial base | Contribution |
|---|---:|---|---|
| [aaomidi/inferno-os/poolalloc](explorer.html#forks/aaomidi/inferno-os/poolalloc) | 1 | fd29964f36 | Pool allocation flag parentheses |
| [cdddr/inferno-os/windows](explorer.html#forks/cdddr/inferno-os/windows) | 1 | a9a2bdd7c7 | Windows drawing and Acme cursors |
| [kimhg/inferno-os/freebsd](explorer.html#forks/kimhg/inferno-os/freebsd) | 1 | 8823998c50 | FreeBSD/386 support |
| [linuxuser27/inferno-os/norm2](explorer.html#forks/linuxuser27/inferno-os/norm2) | 1 | fe5b4c4a7f | norm2 via __ieee754_sqrt |
| [linuxuser27/inferno-os/stubs-alt](explorer.html#forks/linuxuser27/inferno-os/stubs-alt) | 1 | fd29964f36 | Alternate exception stub handling |
| [matthewsalim/inferno-os/amd64](explorer.html#forks/matthewsalim/inferno-os/amd64) | 8 | 8823998c50 | Linux amd64 experiment |
| [matthewsalim/inferno/android](explorer.html#forks/matthewsalim/inferno/android) | 1 | 1a8924b4ba | Moto E4 reflash work |
| [nbuwe/inferno-os-hg/devel](explorer.html#forks/nbuwe/inferno-os-hg/devel) | 24 | 8823998c50 | NetBSD PowerPC and alignment |
| [paul-anokhin/inferno-os/auth](explorer.html#forks/paul-anokhin/inferno-os/auth) | 3 | a9a2bdd7c7 | Signer selection and login namespace |
| [sunukun/inferno-os/macos](explorer.html#forks/sunukun/inferno-os/macos) | 25 | a9a2bdd7c7 | macOS x86-64 port |

Replay preserves the bundle's complete trees, author and committer fields, messages including Mercurial identifiers, and parent order. The first replay can reintroduce the tag file. Eight non-merge changes have earlier stable patch IDs, seven on NetBSD and one on macOS. Patch matching used Git with rename detection disabled. Retaining those changes keeps the original development sequence. Distinct commits can still implement the same fix.

For review, the alternate norm2 uses `__ieee754_sqrt` where upstream `2fd8fca57f` uses `sqrt`. The stub variant drops `m = nil;` in `limbo/typecheck.c` compared with aaron-stubs. The poolalloc change adds parentheses.

## Other recovered OS history

* [nbuwe's manual fix](explorer.html#forks/nbuwe/inferno-os-bitbucket/bugfix/man-wm-sh-name) brings three commits including two merges. The NetBSD/arm commit `e273317811` was already present.
* [Bitbucket PR 7](https://bitbucket.org/inferno-os/inferno-os/pull-requests/7) fixes GCC 10 linking. The source fork was unavailable. Applying the archived patch to `ed97654bd7` with the recorded metadata reproduced the exact advertised Git object `18f74a9cdc03f49cefa0313f081ce33a8e46022a`.
* [Bitbucket PR 17](https://bitbucket.org/inferno-os/inferno-os/pull-requests/17) supplies newer GCC fixes. Git served `06312b1fa0df` directly. Its ancestry includes `1acfc925c1` with Boddie's gunzip work.
* [Caerwyn's labs](explorer.html#forks/caerwynj/inferno-lab/master) continue the Google Code lab. The first ten snapshots, file modes, subjects and author times agree in order. The remaining 31 commits continue from that common tip.

## Components and scope

The original sweep imported eighteen independent histories. [Component integration](COMPONENTS.md) subsequently placed Owen and the fourteen Powerman packages on historical mainline bases. Boddie’s limbo-programs, limbo-packager and limbo-qt-bridge keep their original roots. Host-only Pi image scripts, editor support, external Python utilities, independent 9P implementations and unrelated runtimes are outside this collection.

The [component comparison](sweep-components.tsv) maps 290 Mercurial revisions from 19 archives to Git successors, including inferno-fb. Snapshots, author times and parent sequences agree throughout. No additional archive branches were needed.

## Earlier coverage

* [Kabbi's Java fork](https://github.com/kabbi/inferno-java) matches all 609 snapshots and author times on the Google Code Java default line after tag-file normalization, including the 70 Java changesets. Bitbucket java2dis matches all three J2D revisions. The browser-plugin snapshot differs from the SVN import only in 42 file modes.
* All 17 [Boddie Bitbucket](https://bitbucket.org/dboddie/inferno-os) heads match the previous Bitbucket fetch by name and hash, including a7000+, efikamx, Linux/spim, thumb2-fp and thumb2-fp-to-disinit. The [GitHub comparison](dboddie.tsv) measures a different gap. Bitbucket inferno64-os was also covered by existing ancestry.
* The six downloaded Google Code SVN dumps for inferno-ds, inferno-openmoko, inferno-scheme, inferno-bin, inferno-spki and inferno-plugin match the [previously imported checksums](legacy-sources.json). The SPKI Git snapshot and the Scheme snapshot under `appl/scheme` agree with SVN. See the [earlier import decisions](GOOGLE-CODE.md) for archive-only material.

## Reproduction

Follow the [build sequence](README.md#reproduction). The bundle is a separate input with SHA-256 `37644faf8d212a08e854faf157826e6c54eae5ef5a87f3befd1e73ebb51e2312`. The restore script checks pinned local refs and retrieves missing ones. Remote availability may change. The component comparison and stable patch matches are audit records from the original sweep.
