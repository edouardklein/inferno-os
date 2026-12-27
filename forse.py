"""Reconstruct the archived Forse subset as a full Inferno branch."""
from build import files, git, replay, tree

NAME = 'forks/inferno-os/inferno-os/forse'
BASE = '51efa06e29946f7dc354b7a8df2e295959de4465'
SOURCE = 'b50e399d6959269c3001ffd8b8d7f3c1c70c25a3'


def reconstruct(refs, mapping):
    history = git('rev-list', '--reverse', SOURCE).split()
    snapshots = git('log', '--reverse', '--format=%T', SOURCE)
    mirrors = {h for k,h in refs.items() if k.endswith('/forse')}
    assert refs['origin/forse'] == SOURCE
    for tip in mirrors:
        assert git('log', '--reverse', '--format=%T', tip) == snapshots

    upstream = files(BASE)
    parent = BASE
    previous = {}
    for h in history:
        subset = files(h)
        assert previous.keys() <= subset.keys()
        if h.startswith('d8150d9215'):
            assert len(subset) == 331 and subset.items() <= upstream.items()
        note = (
            'Reconstructed from inferno-os/inferno-os:forse. The original branch\n'
            'has no recorded parent on master. Base inferred from all 331 paths,\n'
            'blobs and modes at d8150d9215 matching the 20090320 snapshot.\n'
            'Only the archived subset was overlaid. Redundant imports and the\n'
            'closing commit are retained as empty commits.\n'
            f'Inferred-base: {BASE}'
        )
        t = tree(BASE, subset)
        assert files(t) == upstream | subset
        parent = replay(h, t, [parent], note)
        mapping[h] = parent
        previous = subset

    for tip in mirrors:
        for original, canonical in zip(git('rev-list','--reverse',tip).split(), history):
            mapping[original] = mapping[canonical]
    return parent
