# Reconstructing Inferno

## Reading the graph

The 309 selected branch tips span 21,614 distinct reachable commits. Nine roots remain. Inferno's official master begins with 54bc8ff236, a directory skeleton from December 2006. The Forse drafts, Acme SAC, Wonderland, Android, Ananta's imported baseline, the AE import, 9ferno and Purgatorio have separate surviving origins. Common code and similar messages alone cannot date a split. The Purgatorio and 9ferno roots have the same timestamp and subject but contain 31 and 32 files respectively.

Boxes mark roots, tips and splits between surviving branch histories. A split is where different sets of selected tips continue. Merged task work with the same downstream audience is counted together. Ellipses include merge commits and may contain just one commit. A group can have more than one incoming edge. [Group membership](groups.json) gives the actual hashes. Horizontal positions use UTC commit times and group medians. A leftward edge reflects a clock inversion or grouped history. The 2017 commit e09f600591 has a 2019 parent even in upstream Git.

[Tree anchors](anchors.json) link parallel imports by complete tree identity, including modes. The official tree has priority. Otherwise the historical families precede smaller imports. The matching pass prefers nearby timestamps, allows later snapshot imports on earlier identical trees and skips cyclic substitutions. The first-parent root classifies an import. A correspondence is evidence of a shared snapshot, not proof of who copied whom. Divergent children retain authorship and timestamps with replacement parents and provenance trailers. Rewritten signed objects do not retain their signatures. [Mapping](mapping.json) and original remote refs identify the originals. Openmoko's September 2008 import matches 30f20c6596. The independent 2018 madlambda copy matches 1c0b8cfc55.

## David Boddie's repositories

Bitbucket advertises 17 branches, GitHub 26. Of 197 Bitbucket commit IDs absent from GitHub ancestry, 193 have nonempty non-merge patches. Stable patch IDs match 98 against GitHub and leave 95 unmatched. Four have no patch ID. See [the comparison](dboddie.tsv). A rebased or split change can escape that comparison. Explore Linux/spim, a7000+, efikamx, nanonote and the Thumb2 work in the Bitbucket namespace.

## Octopus

The [project page](https://lsub.org/octopus/) links the distribution and identifies the companion Plan 9 software. The [2007 tree](https://9p.io/sources/contrib/nemo/octopus/) was decoded from the HTML source server under usr/octopus. Two files, port/x/regx.m and port/x/samcmd.m, decoded one byte longer than listed. The archive index records the bytes used. The March Op and April Omero source and binary packages overlay that snapshot. These are surviving distributions. File modification times alone cannot recover intervening commits.

The second edition at octopus^ contains exactly the 9,264 paths and contents from the supplied ZIP, including packaging files. dspearson d37c56aa reproduces them all. The reference to 20060303 in README.gcode describes the series. CHANGES ends on 20081107 and 7,136 paths match 48063faf, compared with 5,956 for 74a4d8c2. The April 16 module requirement in INSTALL is earlier evidence for synchronization. Merge parents are reconstructed. No relationship between dspearson and Ballesteros is assumed.

All 667 paths in fjballest 18003ff5 and octopus.tgz agree with the ZIP. Git and tar preserve executable bits lost by the ZIP. The last synthetic supplement adds three documentation paths from Plan9-Archive and keeps 40 Plan 9 files beneath usr/octopus/plan9-companion. The later GitHub imports do not establish later development.

## Hardware and partial trees

Branch | Upstream candidate | Scope
---|---|---
inferno-ds | 5f2c52f9 | 117 commits under os/ds, with dsinit.b copied to os/init when present
inferno-kirkwood | 8d8ff66e | 100 commits under os/kirkwood, with sheevainit.b copied to os/init
inferno-gec6410 and tutorial | 8328c5aa | Board files under os/gec6410. Shared port/devcons.c goes to os/port. The README cites Raspberry Pi work without establishing a particular parent.
inferno-fb | 4d5741c9 | October 2011 patch context. emu/Linux-fb/distribution preserves supporting documentation and patches. The separate optional 2008 libtk.patch was not applied to the 2011 tree.
inferno-bls | 3e3756a1 | Eight commits touching appl, module, man and os. Archive README renamed README.bls.md.
inferno-wrt54g | 74a4d8c2 | Linux little-endian MIPS hosted build. October 2006 gzip predates December import of the March release. March 2009 runtime kept in Linux/spim/wrt54g for provenance.
inferno-plan9-arm | b6b4a404 | Five files from Miller's Plan9-arm distribution
inferno-n800 | December 2008 | Miller's single X11 file at emu/port/win-x11a.c
inferno-devtls | d7b29f49 | Two device variants preserved in order for comparison. Earlier standalone source and final integrated code occur together in f9a68ee9a. The order is speculative.

The TLS upstream copy includes a private key, generated certificate and an unconfigured portable gitlink. These were omitted from the curated branch throughout its ancestry. The README names LibreSSL, while the implementation references OpenSSL interfaces. Dependency compatibility and security have not been established. The raw remote is for local research only.

All base choices for standalone ports are inferences from dates, paths and contextual matches. This collection preserves source history. It does not certify that historical toolchains, binaries or hardware work today.
