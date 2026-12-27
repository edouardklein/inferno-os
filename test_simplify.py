import unittest
from simplify import simplify, display_times
from datetime import datetime, timezone


class SimplificationTests(unittest.TestCase):
    def test_merge_and_contained_head(self):
        # A, fork, X, Y, merge, B all belong to one count.
        dag = dict(root=[], a=['root'], fork=['a'], x=['fork'], y=['fork'],
                   merge=['x', 'y'], b=['merge'], tip=['b'])
        tips, fixed, _, members, edges = simplify(dag, ['fork', 'y', 'tip', 'tip'])
        self.assertEqual(tips, {'tip'})
        self.assertEqual(fixed, {'root', 'tip'})
        self.assertEqual(len(members['a']), 6)
        self.assertEqual(edges, {('root', 'a'), ('a', 'tip')})

    def test_nested_merges(self):
        dag = dict(root=[], fork=['root'], x=['fork'], y=['fork'], z=['y'],
                   w=['y'], inner=['w', 'z'], outer=['inner', 'x'], tip=['outer'])
        _, _, _, members, _ = simplify(dag, ['inner', 'tip'])
        self.assertEqual(set(members['fork']), set(dag) - {'root', 'tip'})

    def test_surviving_fork_after_partial_merge(self):
        dag = dict(root=[], fork=['root'], x=['fork'], y=['fork'],
                   merge=['x', 'y'], tip=['merge'], side=['y'])
        tips, fixed, _, _, _ = simplify(dag, ['tip', 'y', 'side'])
        self.assertEqual(tips, {'tip', 'side'})
        self.assertIn('y', fixed)

    def test_disconnected_roots(self):
        dag = dict(a=[], b=[], c=['a'], d=['b'])
        tips, fixed, _, _, edges = simplify(dag, ['a', 'c', 'd'])
        self.assertEqual(tips, {'c', 'd'})
        self.assertEqual(fixed, set(dag))
        self.assertEqual(edges, {('a', 'c'), ('b', 'd')})

    def test_merge_uses_latest_adjusted_parent(self):
        dag = dict(a=[], b=[], c=['b'], d=['a','c'], e=['d'])
        recorded = dict(a=2, b=9, c=3, d=6, e=11)
        times = display_times(dag, recorded)
        self.assertEqual(times, dict(a=2, b=9, c=10, d=11, e=11))
        self.assertEqual(recorded['d'], 6)

    def test_march_release(self):
        ids = ['54bc8ff236','37da2899f4','46439007cf','74a4d8c26d']
        dag = {h: ids[max(i-1,0):i] for i,h in enumerate(ids)}
        dag.update(router=[ids[-1]], official=[ids[-1]])
        recorded = dict.fromkeys(ids,1166823575)
        recorded.update(router=1160244640, official=1166833812)
        times = display_times(dag, recorded)
        self.assertEqual(datetime.fromtimestamp(times[ids[-1]], timezone.utc).date().isoformat(), '2006-03-03')
        for child in ('router','official'):
            self.assertEqual(times[child],recorded[child])

    def test_explicit_master_landmark(self):
        dag = dict(root=[], master=['root'], fork=['master'])
        tips, fixed, *_ = simplify(dag, ['master','fork'], {'master'})
        self.assertEqual(tips, {'fork'})
        self.assertIn('master', fixed)


if __name__ == '__main__':
    unittest.main()
