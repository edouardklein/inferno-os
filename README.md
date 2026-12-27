# Inferno development history

Start with the [branch guide](FORKS.md) or download [the interactive graph](explore.html) and open it locally. Search by owner, branch, description or tip hash. Select a line of development and use the wheel to zoom, drag to move and click a node to trace its ancestry. The viewer opens on 221 independent tips and the official master, highlighted in green along its first-parent line. Choose **All 221 tips + master** to return to the overview.

The [neutral explorer](explorer-neutral.html) keeps the official mainline green and uses blue for all forks. It omits AI classifications from the legend and group tooltips. Download the [neutral SVG](inferno-forks-neutral.svg) or [Graphviz source](inferno-forks-neutral.dot).

Use **Selective import** to zoom to the [Acme SAC → Archive Edition transfer](explorer.html#acme-sac-to-ae). The dashed blue arrow marks copied code. **Ancestry only** follows Git parents and hides that arrow. See the [evidence for the inferred source](HISTORY.md#selective-import-from-acme-sac).

Graphviz `dot` places parents to the left of their descendants. Both explorer.html and explore.html work offline. Catalog links for contained branches center on their commit or the group containing it. The [SVG](inferno-forks.svg) and [Graphviz source](inferno-forks.dot) are also available.

- [Integrated components and four independent projects](COMPONENTS.md)
- [Historical evidence and caveats](HISTORY.md)
- [bhgv Android and Clutter3D](HISTORY.md#bhgv-android-and-clutter3d)
- [Purgatorio, 9ferno and inferno64 ancestry](HISTORY.md#purgatorio)
- [Dried Dung and the approximate Acme SAC fork point](GOOGLE-CODE.md#dried-dung)
- [Google Code imports and Acme SAC history](GOOGLE-CODE.md)
- [Bitbucket and Google Code follow-up](SWEEP.md)
- [Pruning and AI attribution](PRUNING.md)
- [Source inventory](SOURCES.md)
- [Bitbucket comparison](dboddie.tsv)
- [External dependency references](gitlinks.tsv)

For a first tour, inspect octopus for distributed desktops, inferno-ds and inferno-kirkwood for native ARM systems, inferno-wrt54g for a small hosted system, forks/henesy/purgatorio/front for Purgatorio and forks/caerwynj/inferno64/main for 64-bit development. Compare an individual fork with master using Git's merge-base where one exists. Dates and descriptions are historical clues. The original source notices and licenses apply separately to each tree.

## Source remotes

[provenance.json](provenance.json) records every curated tip, its reconstruction method and its sources. The first source is primary. Additional records identify aliases, verified mirrors and archival evidence. Git tips are original hashes. Mercurial and Subversion records distinguish the native revision from the raw converted Git tip. The [commit map](mapping.json) and historical notes explain the replays.

From the root of a central clone, extract the script and manifest from the same catalog revision. Review the URLs and preview the changes.

    mkdir -p .git/inferno-sources
    git show origin/fork-catalog:restore-remotes.py > .git/inferno-sources/restore-remotes.py
    git show origin/fork-catalog:provenance.json > .git/inferno-sources/provenance.json
    python3 .git/inferno-sources/restore-remotes.py --dry-run

Remove `--dry-run` to add all listed Git sources with the prefix `source-`. This preserves the central clone's `origin`. Repeated runs reuse matching remotes. A conflicting URL or fetch rule stops installation. Archive links and pull requests remain evidence only.

    python3 .git/inferno-sources/restore-remotes.py --only caerwynj-inferno64 --fetch

Repeat `--only KEY` to select several entries from `remotes`. The key `origin` denotes official Inferno. Fetching contacts live servers, which may have changed or disappeared. Fetch failures are reported after trying the remaining sources. No historical pins are updated.

Optional `--track` sets upstreams only for existing local direct branches without an upstream when both tips still equal the recorded hash. It never creates branches or tracks replayed histories. A preview uses locally available refs. Without flags the script adds remotes only.

## Reproduction

Run from the root of a fresh full official clone, with this directory inside it as ./inferno-history. Place the separately supplied inferno-hg.bundle under inferno-history/mercurial-new-finds/. Supply o.zip at the clone root, the Shithub clone at tmp/purgatorio, and the original 9ferno remote at b548687a8e. Use Python 3.11 or later, Git, curl, Perl 5 and Graphviz. The component replay uses Perl for five pinned versions of the CJSON and RE2 installers in temporary directories. Keep original copies of the inventories before refreshing. The fetch script follows live heads, so future runs may discover different versions. The scripts are intended for this collection and assume its original remote names.

    D=./inferno-history
    mkdir -p "$D/cache"
    python3 "$D/fetch.py"
    python3 "$D/audit.py"
    python3 "$D/archive.py"
    python3 "$D/build.py"
    python3 "$D/join.py"
    guix shell mercurial python subversion -- python3 "$D/legacy_fetch.py"
    guix shell mercurial python subversion -- python3 "$D/legacy_import.py"
    python3 "$D/legacy.py"
    python3 "$D/sweep.py"
    python3 "$D/bhgv.py"
    python3 "$D/curate.py"
    python3 "$D/check.py"
    python3 "$D/preflight.py"
    python3 "$D/docs.py"
    guix shell graphviz -- python3 "$D/view.py"
    python3 "$D/catalog.py"

Curation accepts the known pre-replay tips for reconstructed branches and stops on unexpected local changes. See the [Mercurial import notes](HISTORY.md#mercurial-imports) for the two tag-file differences. Review changed mappings and work in a separate clone when updating. The orphan fork-catalog branch contains the guide and reproducible tooling. No generated documents are added to master.

## Publication

The allowlist in publish.json includes official master. The publisher adds fork-catalog, defaults to dry run and requests an atomic, non-forced push. Pass a remote or URL to preview. A divergent destination master will block the transaction. Review that branch and any destination protections first. Never mirror the collecting clone. Raw sources can include credentials, binary distributions and unrelated history.

    python3 ./inferno-history/publish.py DESTINATION

Only an explicit --apply requests transfer. Review licensing, notices and third-party binaries before public redistribution. Static size, key-marker and gitlink checks do not constitute a legal or security review.
