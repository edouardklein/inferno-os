# Google Code imports and Acme SAC history

The [revision crosswalk](legacy-crosswalk.tsv) covers 4,137 source revisions from [16 pinned archives](legacy-sources.json). Three Openmoko moves each touched two lines of development, giving 4,140 rows. A dash in the curated column marks events retained only locally. Different source revisions can point to the same curated snapshot. Use the project and source ID together when looking up a change.

## What reached the graph

- **Acme SAC** branches from the March 2006 Inferno release through [Dried Dung](#dried-dung) and retains four historical merges. Both modern branches and the independent [Floren](https://github.com/floren/acme-sac) and [MrSparc](https://github.com/MrSparc/acme-sac) continuations descend from the December 2012 tip. [Jaeschrich](https://github.com/jaeschrich/acme-sac) adds a README only and remains local.
- **Java on Dis** adds 70 changesets after 551 shared with upstream, attached at bd2d0217cb. Mercurial tracks .hgtags, so it appears in the first replayed snapshot. Caerwyn's lab collection retains its independent root. [J2D, Scheme, SPKI and the browser plugin](COMPONENTS.md) are replayed as installations on historical Inferno trees. The crosswalk gives the final integrated commit IDs.
- **Noah Evans's Inferno** recovers eight missing merge parents and corrects five reversed parent pairs in the master lineage. Mercurial contains two separate SVN imports whose empty roots have identical Git metadata. The second uses its source ID in the placeholder address to distinguish the histories. The raw auth merge at revision 390 joins identical copies. The curated graph already shares that code.
- **Openmoko** developed three lines under SVN tags before moving them to branches. Revision 111 imports inferno-os-r363. All file bytes match 35da2feea7, with 119 mode changes. The replay starts there and preserves the tag edits and copy parents. The empty tag setup, tag deletions, trunk setup, an empty SVN test and wiki edits remain local.
- **Existing work** includes Archive Edition, Raspberry Pi, Kirkwood, DS and BLS. The crosswalk maps their changes to the existing Git histories, including the reconstructed port layouts. DS has 117 trunk and 75 wiki revisions. The official archive's final migration notice, the plugin release tag and the setup and wiki history of inferno-bin remain local. The separate emulator downloads are outside the SVN repository. Google Code lists inferno-android without archived source.

## Evidence for Acme SAC

[Caerwyn's current repository](https://github.com/caerwynj/acme-sac) contains 21 distinct commits across two branches. The 17 shared commits end at 5e6ffeb95d. Master adds 5daf7dab6b for Raspberry Pi OS in February 2024. The arm64 branch adds e7777a136a, d44bd783cb and ddf6131133 in September 2023. All three are patch-distinct from master. Keep both lines. Earlier work covers packaging, the Linux bootstrap, mmap and the September 2023 move out of the sys directory.

The [Google Code archive](https://storage.googleapis.com/google-code-archive-source/v2/code.google.com/acme-sac/source-archive.zip) contains a complete Mercurial store. Its SHA-256 is `7ab9079a60d8f6c0b1e3169a63db116462668c490f07741e5389fa1494ffbab3`. Mercurial verified 272 changesets, 5,737 file revisions and 3,956 file paths. Revisions 0–193 preserve Subversion conversion identifiers, ending at trunk revision 209. One root, four merges and one head survive. Dates run from August 4, 2006 to December 30, 2012.

Revision 0 is an empty directory skeleton. Revision 1 introduces MapReduce experiments. Revision 2 names Caerwyn's earlier Dried Dung tree as the Acme SAC baseline. In the [Inferno Programmer's Notebook archive](https://storage.googleapis.com/google-code-archive-source/v2/code.google.com/inferno-lab/source-archive.zip), read files 58/post and 59/post. Lab 59 describes the March 2006 prototype as combining a February 27 emulator and Caerwyn's own system. The archive includes gui.b, wm.b and devwmsz.c from that experiment. Lab 58 points to a network file service for Dried Dung. I found no full snapshot there in the archived lab files.

Of the 953 paths at revision 2, 669 have identical bytes at the same path in official Inferno 74a4d8c26d (March 3), 197 differ and 87 are absent upstream. The snapshot is partial. The reconstruction isolates the selection of shared files in a separate commit. The count of 87 includes ten MapReduce files.

## Dried Dung

[Acme SAC](explorer.html#forks/caerwynj/acme-sac/master) now shares a Git merge base with master at `74a4d8c26d`. **This parent is an approximation.** The 20060303 release is the closest complete local snapshot. Its December SVN import explains why its commit time falls after the reconstructed children. The exact upstream revision of the application files is unknown.

The [2006 notebook](https://ipn.caerwyn.com/2006/) dates Lab 58 to March 13 and Lab 59 to March 26. The prototype combined Dried Dung with the February 27 emulator. The August 29 import at `0e79735739` confirms this in `sys/include/version.h`. Of its 703 files under `sys/`, stripping that prefix gives 662 byte-identical matches, 34 changed files and seven extra paths relative to March 3. On December 10, `e988ccad5d` explicitly incorporated March 3 X11 fixes. Do not infer from Git ancestry that the February emulator already included those fixes.

| Commit | Evidence and scope |
|---|---|
| `6733978438` | Synthetic selection of the 866 upstream paths shared with the August 4 import. Omitted paths measure the scope of the archive. They do not establish which files Caerwyn removed. |
| `813395fb2e` | Synthetic application of the three surviving Lab 59 files, with `gui.b` under `appl/acme`, `wm.b` under `appl/wm` and `devwmsz.c` under `sys/emu/port`. The two synthetic commits use noon UTC on the publication days. The files may have evolved since publication. |
| `89891ebc0b`, `71a6ef4cd5` | Original directory setup and MapReduce experiment over the prototype. These are the only two changed trees in the previously detached series. |
| [dried-dung](explorer.html#dried-dung) · `da741ceec9` | Exact 953-file snapshot from Acme SAC Hg r2, August 4, including MapReduce. This partial import omits the emulator. The resize device reappears with the system sources on August 29. |

The branch is an ancestor of all four Acme SAC tips, so its explorer link locates the containing group. The raw archive and [revision mapping](legacy-crosswalk.tsv) retain the original evidence. On migration, the old four tips are kept under `refs/backups/dried-dung/forks/`. The reconstruction preserves the messages, identities, dates and parent order of all 296 existing commits and every tree from r2 onward.

To review the application and module changes without the selection step or MapReduce, run

    git diff dried-dung~4 dried-dung -- appl module

## Reconstructing Acme SAC

The [export crosswalk](acme-sac-crosswalk.tsv) identifies the missing first parents of 228 and 239 (226 and 238) and second parents of 244 and 249 (243 and 247). The corrected Git export retains the existing Git identities. The raw conversion preserves the Mercurial version of each identity. The graft changes the curated commit IDs throughout Acme SAC. The Git export IDs in the crosswalk identify the original source objects.

The first 2016 Git commit overlays .gitattributes and .gitignore on the restored tip. The following commit uses the exact Git import tree. It drops .hgignore, normalizes CRLF in four files and clears 35 executable bits. All 3,239 common files agree after line-ending normalization. No intermediate edits were inferred. Both final Git trees are unchanged.

## Importing another source

Run the import commands in [README](README.md#reproduction) from the Inferno root. Use a new key in the [manifest](legacy-sources.json) for each frozen source. Set vcs to hg or svn, url to a download URL or local archive path, and description to a short label. The first download records its SHA-256. Keep the cached archive for offline use. Live repositories can use input set to repository with an Hg clone URL, a local Hg path, an SVN repository root URL or a local svnadmin repository. Pin and preserve that snapshot before repeating the build. Fresh clones can have different archive bytes.

Use standalone for independent trees. The fork strategy maps shared Mercurial node IDs to the official archive. A fork with an unrelated root requires an explicit reviewed base. Use existing only with a project reconciliation rule in legacy.py. The current SVN reader handles standard trunk, branches, tags and wiki layouts with fulltext dumps. Mercurial archive paths begin with the project key followed by .hg/. Validate other layouts before import. CVS has no reader yet.

Raw heads live at refs/imports/{hg,svn}/google-code/PROJECT/HEAD. Git continuations live under refs/imports/git/OWNER/acme-sac/master. The cache for each project contains the verified repository, bare conversion and index.json with original identities, exact SVN timestamps and properties, copy records, Mercurial extras and Git IDs. Git stores whole seconds. A missing email uses history.invalid. Git cannot represent empty directories directly. The SVN importer follows branch copies and preserves path changes. It does not infer merges from copied individual files.

Rebuild a single cached project with legacy_import.py PROJECT under the same Guix shell. Then run legacy.py, curate.py and the verification and rendering commands. Review the crosswalk and publication allowlist before publishing. Previously installed curated tips that changed are saved under refs/backups/legacy/. Raw imports and backups are excluded from publication.
