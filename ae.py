"""Reconstruct the initial checkout of Caerwyn Jones's Archive Edition."""
from build import git, replay

NAME = 'forks/jayduhon/caerwynj-inferno-ae/master'
SOURCE = 'jayduhon-caerwynj-inferno-ae/master'
BASE = '1c7490b243a975be5eb65a45f402cc7f93e6a28d'
ROOT = '932674fefbe315599579626bee1a1786dabf468f'
UPSTREAM = '4c570e7afcbfd8f6e672fc5594fb08d76626b473'


# First-parent changesets from Google Code, excluding the later GitHub README.
HG = (
    '9b031eed076af924a8c86185a690f85525e8f1c6',
    '86b11c6934d29a42fd058759f2317a8b320fffec',
    '875734569d43606c5700074fdcd088fb5591de7f',
    'ac6ccc1681d937cee80eb57a129d10f39c8756d8',
    '4455ad1fc046509cb0092b76ef2740b6a274df8e',
    '7672f515dd06e2f54b58e984aa680b3958eca8c3',
    'b1fc9f13ab306725e19cd42b98e32e6a0c4a8caa',
    'be4718bbc16cc28c55a0b2c06bc6a7ad64ef7f38',
    '723d5113eac9ac0724c37cdaa89b539450e37da1',
)


def reconstruct(refs, mapping):
    rows = git('log','--first-parent','--reverse','--format=%H %T %P',refs[SOURCE]).splitlines()
    assert rows[0].split()[0] == ROOT
    assert set(git('diff','--name-only',BASE,ROOT).splitlines()) == {
        '.hgignore','mkconfig','emu/Nt/emu.c','emu/Nt/emu.root.c','emu/Nt/emu.root.h',
        'emu/Nt/errstr.h','emu/Nt/srv.h','emu/Nt/srvm.h','libinterp/cryptmod.h',
        'libinterp/ipintsmod.h','libinterp/keyringif.h'}
    base_note = (
        'Google Code records the 2012-10-14 Inferno parent omitted by the Git export.\n'
        'Only .hgignore, nine generated files and the NT mkconfig differ.\n'
        'The December 7 merge applies exactly the next three upstream changes.\n'
        'Mercurial parent 30728b7b868e4fa46aec6bb024a41c4018913ac0 matches\n'
        'the upstream Git tree except for .hgtags.\n'
        f'Restored-base: {BASE}'
    )
    copies = {}
    assert len(rows)==len(HG)+1
    for i,row in enumerate(rows):
        h,tree,*ps = row.split()
        parents = [copies[ps[0]]] if ps else [BASE]
        note = 'Replayed from the Google Code export of Caerwyn Jones’s Inferno Archive Edition.'
        if len(ps)>1:
            assert len(ps)==2 and mapping[ps[1]]==UPSTREAM
            assert git('diff',ps[0],h)==git('diff',BASE,UPSTREAM)
            parents.append(UPSTREAM)
            note += '\nOriginal second parent aligned by identical tree: '+ps[1]
        if not ps:
            note = base_note
        if i<len(HG):
            note += '\nGoogle-Code-Hg: caerwynj-inferno-ae '+HG[i]
        copies[h] = replay(h,tree,parents,note)
    mapping.update(copies)
    return copies[refs[SOURCE]]
