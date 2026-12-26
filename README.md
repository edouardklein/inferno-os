# Inferno development history

Start with the [branch guide](FORKS.md) or download [the interactive graph](explore.html) and open it locally. Search by owner, branch, description or tip hash. Select a line of development and use the wheel to zoom, drag to move and click a node to trace its ancestry. Disable **Ancestry only** for the whole graph. The [SVG](inferno-forks.svg) and [Graphviz source](inferno-forks.dot) are also available.

- [Historical evidence and caveats](HISTORY.md)
- [Pruning and AI attribution](PRUNING.md)
- [Source inventory](SOURCES.md)
- [Bitbucket comparison](dboddie.tsv)
- [External dependency references](gitlinks.tsv)

For a first tour, inspect octopus for distributed desktops, inferno-ds and inferno-kirkwood for native ARM systems, inferno-wrt54g for a small hosted system, forks/henesy/purgatorio/front for Purgatorio and forks/caerwynj/inferno64/main for 64-bit development. Compare an individual fork with master using Git's merge-base where one exists. Dates and descriptions are historical clues. The original source notices and licenses apply separately to each tree.

## Reproduction

Run from the root of a fresh full official clone, with this directory alongside it as ../inferno-history. Supply o.zip at the clone root, the Shithub clone at tmp/purgatorio, and the original 9ferno remote at b548687a8e. Use Python 3.11 or later, Git, curl and Graphviz. Keep original copies of the inventories before refreshing. The fetch script follows live heads, so future runs may discover different versions. The scripts are intended for this collection and assume its original remote names.

    D=../inferno-history
    mkdir -p "$D/cache"
    python3 "$D/fetch.py"
    python3 "$D/audit.py"
    python3 "$D/archive.py"
    python3 "$D/build.py"
    python3 "$D/join.py"
    python3 "$D/curate.py"
    python3 "$D/check.py"
    python3 "$D/preflight.py"
    python3 "$D/docs.py"
    guix shell graphviz -- python3 "$D/view.py"
    python3 "$D/catalog.py"

Existing branch names with different objects stop curation. Review changed mappings and work in a separate clone when updating. The orphan fork-catalog branch contains the guide and reproducible tooling. No generated documents are added to master.

## Publication

The allowlist in publish.json includes official master. The publisher adds fork-catalog, defaults to dry run and requests an atomic, non-forced push. Pass a remote or URL to preview. A divergent destination master will block the transaction. Review that branch and any destination protections first. Never mirror the collecting clone. Raw sources can include credentials, binary distributions and unrelated history.

    python3 ../inferno-history/publish.py DESTINATION

Only an explicit --apply requests transfer. Review licensing, notices and third-party binaries before public redistribution. Static size, key-marker and gitlink checks do not constitute a legal or security review.
