"""Attach the complete Wonderland import to its likely Inferno snapshot."""
from build import files, git, replay

BASE = 'ec1969577fc04566d68ec6257fd3451f84c4de2f'
ROOT = 'd7ed736e3ab160cc3f7f07fa3e2b664e13c421a1'
PREFIX = 'forks/kabbi/wonderland/'
SOURCES = {PREFIX+b: 'kabbi-wonderland/'+b for b in ('master', 'programs', 'vk')}


def reconstruct(refs, mapping):
    upstream = files(BASE)
    imported = files(ROOT)
    assert len(upstream.items() & imported.items()) == 9407
    assert imported['emu/port/devip.c'] == upstream['emu/port/devip.c']
    assert imported['emu/port/devip.c'] != files(BASE+'^')['emu/port/devip.c']
    note = (
        'Wonderland imported Google Code Inferno without Mercurial history\n'
        '(README.md at 41aab1303c). The September 5 snapshot is inferred.\n'
        '9,407 entries match, including the devip.c change after August 20.\n'
        'The original import includes local changes and additional files.\n'
        f'Inferred-base: {BASE}'
    )
    tips = [refs[source] for source in SOURCES.values()]
    history = git('log','--topo-order','--reverse','--format=%H %T %P',*tips)
    copies = {}
    for line in history.splitlines():
        h, tree, *parents = line.split()
        assert bool(parents) == (h != ROOT)
        # Reuse the exact trees, including deletions. Shared commits are copied once.
        copies[h] = replay(h, tree, [copies[p] for p in parents] or [BASE],
                           note if h == ROOT else 'Replayed from kabbi/wonderland.')
    mapping.update(copies)
    return {name: copies[refs[source]] for name,source in SOURCES.items()}
