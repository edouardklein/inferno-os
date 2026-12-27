"""Condense a parent-first Git DAG to the history of independent heads."""

from collections import defaultdict
from datetime import datetime, timezone


def simplify(parents, heads, keep=()):
    children = defaultdict(list)
    for h, ps in parents.items():
        for p in ps:
            children[p].append(h)

    # Every commit in this DAG is reachable from at least one selected head.
    tips = {h for h in heads if not children[h]}
    reachable = defaultdict(int)
    for i, h in enumerate(sorted(tips)):
        reachable[h] = 1 << i
    for h in reversed(parents):
        for p in parents[h]:
            reachable[p] |= reachable[h]

    # If one child still leads to all the same tips, the other routes
    # rejoin it or feed an already represented continuation.
    fixed = {
        h for h, ps in parents.items()
        if not ps or h in tips or h in keep or all(reachable[c] != reachable[h] for c in children[h])
    }

    def boundaries(order, neighbors):
        nearest = {}
        for h in order:
            nearest[h] = (frozenset([h]) if h in fixed else
                          frozenset().union(*(nearest[q] for q in neighbors[h])))
        return nearest

    # Both arms of a completed fork, including nested merges, have the same
    # bounding events. Group the whole interval irrespective of parent order.
    left = boundaries(parents, parents)
    right = boundaries(reversed(parents), children)
    groups = {}
    units = {}
    members = defaultdict(list)
    for h in parents:
        u = h if h in fixed else groups.setdefault((left[h], right[h]), h)
        units[h] = u
        members[u].append(h)
    edges = {(units[p], units[h]) for h, ps in parents.items()
             for p in ps if units[p] != units[h]}
    return tips, fixed, units, members, edges


def display_times(parents, recorded):
    # Synthetic seconds order the three import stages after the initial skeleton.
    march = int(datetime(2006, 3, 3, tzinfo=timezone.utc).timestamp())
    stages = ['54bc8ff236', '37da2899f4', '46439007cf', '74a4d8c26d']
    times = {}
    for h, ps in parents.items():
        t = march + stages.index(h[:10]) if h[:10] in stages else recorded[h]
        latest = max((times[p] for p in ps), default=t)
        times[h] = latest + 1 if t < latest else t
    return times
