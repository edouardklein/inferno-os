# Reconstructing Inferno

## Reading the graph

The 354 selected branches span 21,798 distinct reachable commits. There are five roots. Official Inferno starts at 54bc8ff236, a directory skeleton from December 2006. The four independent histories are [Caerwyn’s labs](explore.html#forks/caerwynj/inferno-lab/master) and David Boddie’s [packager](explore.html#forks/dboddie/limbo-packager/master), [Limbo programs](explore.html#forks/dboddie/limbo-programs/master) and [Qt bridge](explore.html#forks/dboddie/limbo-qt-bridge/master). All four remain visible. The [19 integrated components](COMPONENTS.md) have installation bases on mainline. These edges describe reconstructed installations. Only the RE2 patch identifies a specific revision.

The [Dried Dung and Acme SAC reconstruction](GOOGLE-CODE.md#dried-dung) uses the March 3 release as an approximate parent. [bhgv’s Android port](#bhgv-android-and-clutter3d) and the [Purgatorio family](#purgatorio) descend from the April 20, 2017 mainline snapshot. See the [Google Code archive](GOOGLE-CODE.md) and [follow-up sweep](SWEEP.md) for source coverage.

The graph covers 351 branches and 21,594 commits. It labels 221 independent tips and highlights the official master as a reference. The other 130 tips, including master, are exact Git ancestors of other displayed histories. The three [Wonderland](#wonderland) branches are available in the catalog only. A visible tip may contain cherry-picked changes that already reached upstream.

Boxes mark the official master, selective import endpoints, roots, independent tips and splits where no single child leads to all the same surviving tips. A completed fork and its merge count together with the surrounding commits between those boxes. Each commit counts once. An ellipse uses the highest AI classification in the group. Hover for the breakdown. Ellipses include merge commits and may contain just one commit. A group can have more than one incoming edge. [Group membership](groups.json) gives the actual hashes. The graph runs left to right in topological order.

For display, the first four import stages occupy the first four seconds of March 3, 2006. These seconds are synthetic. The release subject and CHANGES identify the March snapshot. Its Git import took place in December. Assigning the whole sequence to March keeps Miller’s October work between the release and the December continuation. For all other commits, a timestamp earlier than the latest adjusted parent becomes that parent’s time plus one second. Ties remain ties. Original timestamps appear in tooltips for adjusted commits. Git objects retain their original dates. The 2017 commit e09f600591 has a 2019 parent even in upstream Git.

[Tree anchors](anchors.json) link parallel imports by complete tree identity, including modes. The official tree has priority. Otherwise the historical families precede smaller imports. The matching pass prefers nearby timestamps, allows later snapshot imports on earlier identical trees and skips cyclic substitutions. The first-parent root classifies an import. A correspondence is evidence of a shared snapshot, not proof of who copied whom. Divergent children retain authorship and timestamps with replacement parents and provenance trailers. Rewritten signed objects do not retain their signatures. [Mapping](mapping.json) and original remote refs identify the originals. Openmoko's September 2008 import matches 30f20c6596.

## Archive Edition

Caerwyn Jones described [Archive Edition](https://ipn.caerwyn.com/2012/12/lab-110-inferno-archive-edition.html) as a way to store portable viewers alongside family media. The [Google Code Mercurial archive](https://storage.googleapis.com/google-code-archive-source/v2/code.google.com/caerwynj-inferno-ae/source-archive.zip) resolves the missing parents in [jayduhon’s GitHub export](https://github.com/jayduhon/caerwynj-inferno-ae). The curated name remains `forks/jayduhon/caerwynj-inferno-ae/master` to identify the export. Jayduhon added the README in 2015.

Mercurial revision 549 (9b031eed076a) has parent 547 (30728b7b868e), the October 14, 2012 snapshot 1c7490b243. Revision 554 (4455ad1fc046) merges 553 with 550 (1cd72aba2b67), upstream 4c570e7afc. Both upstream snapshots and all nine AE changesets match their Git counterparts in paths, bytes and modes after excluding Mercurial's .hgtags. The replay keeps the ten original Git trees, the upstream merge, and Git authors and timestamps. See [ae.py](ae.py) for the original changeset IDs and [the Google Code investigation](GOOGLE-CODE.md) for Acme SAC.

### Selective import from Acme SAC

The [dashed blue arrow](explorer.html#acme-sac-to-ae) connects Acme SAC `91895b1ef0` (December 1, 2012) to Archive Edition `ad5416b9e5` (December 7). The destination commit explicitly credits Acme SAC. Its sole recorded parent is `dcc78b1330`. The explorer excludes the arrow from ancestry tracing. The actual upstream merge follows at `648653adf2`.

The source revision is inferred. It was the latest recorded Acme SAC snapshot when Caerwyn imported the editor. Of 51 changed paths at the destination, 45 match that snapshot byte for byte at the same path. A further match is `acme/plumbing` from `usr/inferno/lib/plumbing`. Several files were already identical in earlier revisions, so this evidence cannot identify the precise checkout.

The two earlier AE commits `1f7900604e` and `dcc78b1330` also share 14 of 23 and 31 of 32 changed files respectively with that snapshot. The graph marks only the explicitly credited import. Select **Selective import** in either offline explorer to zoom to the two commits.

## Mercurial imports

The [alignment report](metadata-alignment.json) lists 827 equivalent commits, all differing only in the root `.hgtags` file, and 208 replayed descendants across 15 branches. The scan compares paths, modes and contents while ignoring regular files named `.hgignore`, `.hgtags`, `.hg_archival.txt`, `.gitignore` or `.gitattributes`. Matches require the same author timestamp, subject and equivalent parents, with one manually checked exception for the Ananta snapshot. A separate Git diff checks every match. No nonempty normalized tree recurs across the four OS families checked before adding the independent components.

- **Ananta and Windows NT.** Charles Forsyth's 1c0b8cfc55 and official 8823998c50 have the same timestamp on April 20, 2017, subject and files except for the extra tag file in the former. The import omits earlier parents. Madlambda's 2018 snapshot 350fda8fd9 already matched 1c0b8cfc55 exactly. Both lines now descend from 8823998c50, with 80 commits for Ananta and two for NT amd64.
- **Purgatorio and 9ferno.** The first 124 events agree through June 3, 2021, when 1f6de2fe38 and c07799d19f both deleted /dis/engridden. The larger 9ferno family supplies the shared history. These IDs refer to the alignment before grafting. Their shared commit is now `771d1b2808`. The next ignore-file edits differ, so both survive. The seven Henesy and kiljoy001 branches share 108 replayed commits in total. The choice of representative does not establish which project came first.
- **Phone and Raspberry Pi work.** Doublec's four branches account for 608 further matches and 16 replayed commits, including Hellaphone. Yshurik's Raspberry Pi master adds 94 matches and two replayed commits. Both lines include the upstream snapshot a9a2bdd7c7.

Every replayed descendant keeps its full tree, author, committer, timestamps and parent order. The first descendant may therefore appear to add the tag file. Only two branch tips lose that file compared with their raw sources, madlambda/inferno-os/master and doublec/inferno/inferno. The original snapshots remain accessible via the remote-tracking refs.

## bhgv Android and Clutter3D

The [Android project](https://github.com/bhgv/Inferno-OS_Android) supplies the missing history before [the standalone port](explorer.html#forks/bhgv/Inferno-OS-bhgv/master). The IDs in this section refer to source commits. [mapping.json](mapping.json) translates them to the graph. The [source inventory](bhgv.json) pins six previous tips and four app heads.

* **January 26, 2018.** The first Android checkout `4b3a7fd403` contains 9,974 entries identical in path, mode and bytes to official `8823998c50` under `inferno-os/`. It has the April 20, 2017 changes in all five Linux assembly files and predates the next five Limbo file changes by content. This parent is inferred. The first 30 commits project that directory to the repository root. Four events affecting only the wrapper have empty diffs here.
* **February 26 to March 1.** The final embedded revision `4abd27fc04` changed `emu/port/devgui.c`. Its exact version appears at the standalone root `b786f20bba`, which explicitly describes the split. The two trees share 9,888 entries exactly. The standalone tree changes 19 files and one mode, adds 195 paths and omits 1,207, mostly compiled .dis and .sbl files. The replay keeps all 1,309 standalone snapshots and seven merges, including their parent order.
* **June 2.** Android commit `2ee5bf39e2` replaced the embedded system with a copy matching `72f4c783ff` except for 20 omitted object files. The replay resumes the complete Android Studio tree here. The wrapper appears all at once because earlier commits were projected. All 65 Android events from this point retain their complete original trees. The [ARM GUI tip](explorer.html#forks/bhgv/Inferno-OS_Android/experiment-arm64-gui) contains both other Android app heads.
* **July 6.** The [Clutter3D alpha](https://github.com/bhgv/Inferno-OS_Android-Clutter3d/commit/2a616b264f0045a3ba00ce77aa1930ca905956ea) records the exact core dependency `4f791e70fb` as a gitlink without .gitmodules. That pin supplies the reconstructed parent. The original parent `288a8c4c0b` ends 17 generic Android-Clutter build commits retained locally. All 15 bhgv commits appear on the [Clutter3D branch](explorer.html#forks/bhgv/Inferno-OS_Android-Clutter3d/master). Each embeds the pinned tree at `inferno-os/` so ordinary checkouts include the source. On November 2, 2026, `284c5ecc83` updates the pin to `1b66f1e52a`. That dependency update adds no Git merge.

The [replay script](bhgv.py) keeps authors, committers, timestamps and messages, appending notes at five reconstruction boundaries. The full app histories are under `refs/imports/bhgv/`. The previous six tips remain under `refs/backups/bhgv/` after local migration. The separate graphics engine already has mainline ancestry and is unchanged. The Clutter3D checkout includes bundled build dependencies and a 49,675,499-byte install archive. Review third-party redistribution terms before publication.

## Purgatorio

[Henesy’s Purgatorio](explorer.html#forks/henesy/purgatorio/front), [9ferno](explorer.html#forks/9mirrors/9ferno/master) and [Caerwyn’s inferno64](explorer.html#forks/caerwynj/inferno64/main) share the inferred mainline parent `8823998c50`. The original repository starts with `79008d44c0` on November 4, 2018. Henesy split the initial upload into nine commits, ending at `c2464050e6`. The first holds only 32 files.

**Evidence for the April 20, 2017 source.** All 7,310 entries in the first five stages match the archived Mercurial snapshot `62ae0f75aa71` at the same paths and modes. That snapshot differs from the official Git version only by `.hgtags`. The completed import contains all five Linux assembly edits made in `8823998c50` and retains the earlier versions of all five files changed in the next May 14 series. No surviving parent record establishes the exact checkout.

At stage nine, 10,111 files match official Git exactly. Seven shared paths differ, comprising four Linux binaries, `mkconfig`, the PC kernel configuration and the PCnet driver. The import adds 25 files including `.hgtags`. All 68 omitted upstream paths returned unchanged by `fcccaf74c5` in the detached history.

**Replay.** [The graft](purgatorio.py) runs after reconciling duplicate Mercurial exports. The first eight commits overlay each partial upload on mainline. The ninth restores the archived snapshot exactly, so the apparent deletions there reflect the import boundary. The first and ninth messages include reconstruction notes. All other messages, every author and committer identity and timestamp, and the order of parents at 37 merges survive. The new first and ninth commits are `5f654278fc` and `4211c303c1`.

All 80 branch tip trees are unchanged. The [old tips](purgatorio-heads.json) are retained locally under `refs/backups/purgatorio/<branch>` when migrating an existing collection. [The mapping](mapping.json) translates detached IDs to curated IDs. Twelve old commits carry signatures over their original contents. Those signatures remain on the originals and are omitted from the rewritten copies.

## Forse

The official partial branch starts independently on March 25, 2009. In d8150d9215 all 331 paths, file modes and contents agree with 51efa06e29, the March 20 master snapshot. This is strong evidence for the reconstruction, but the original branch records no parent. The 20 remote heads have three distinct commit IDs and the same sequence of ten trees.

The curated branch `forks/inferno-os/inferno-os/forse` overlays each snapshot on that base. Five setup commits and the final close are empty on the full tree. Four others change the emulator's Chan device representation and add an experimental SSH implementation. The March 30 CHANGES entry says that SSH needed additional keyring changes. Compare the 71 changed files with `git diff 51efa06e29 forks/inferno-os/inferno-os/forse`. The unmodified partial history remains at `origin/forse`.

## Wonderland

The [first README](https://github.com/kabbi/wonderland/blob/41aab1303c/README.md) attributes the initial snapshot to the Google Code Inferno Mercurial repository and mentions conversion problems. The October 7, 2012 import d7ed736e3a has no recorded upstream parent.

The likely base is **ec1969577f**, the September 5 master snapshot. CHANGES ends on August 20 in both snapshots. The September commit removed two entries from emu/port/devip.c without changing CHANGES. Wonderland has the exact September file. The next master commit was December 5. Across all 9,462 upstream paths, 9,407 match in content and mode, 46 differ and nine are missing. The import adds 918 paths, including 824 under fonts. Review the additional fonts and their licenses before redistribution.

The curated branches under `forks/kabbi/wonderland/` retain all 204 commits, including 15 merges. The replay attaches the entire initial tree to the inferred parent. It preserves local changes, generated files and deletions. The original source heads remain under `kabbi-wonderland/`. The graph omits master, programs and vk by request. To inspect the work after the import, compare the reconstructed import with a tip using `git diff 2e68456351 forks/kabbi/wonderland/master`.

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
