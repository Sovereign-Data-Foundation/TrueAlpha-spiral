import json
import unittest
from unittest.mock import patch
from dataclasses import astuple
import import_checker as live
import original_checker as old
from test_import import event


class Bridge(unittest.TestCase):
    def compare(self, log):
        x, y = live.verify_log(log), old.verify_log(log)
        self.assertEqual(astuple(x), astuple(y), log)
        self.assertEqual((x.ok, x.settled, x.rejected_index),
                         (y.ok, y.settled, y.rejected_index))

    def test_all_two_anchor_prefixes(self):
        alphabet = [event(k,a,r) for a in (0,1) for k,r in
                    [('admit',None),('complete',None),('reconcile',None),
                     ('refuse',old.REFUSALS[0]),('quarantine',old.QUARANTINES[0])]]
        stack = [[]]
        count = 0
        while stack:
            prefix = stack.pop()
            for row in alphabet:
                log = prefix + [row]
                self.compare(log)
                count += 1
                if old.verify_log(log).ok:
                    stack.append(log)
        print(f"Compared {count} one-step extensions of legal two-anchor prefixes",flush=True)

    def test_tags_and_large_anchors(self):
        for a in (0,2**64,2**256+17):
            for k, tags in [('refuse',old.REFUSALS),('quarantine',old.QUARANTINES)]:
                for r in tags:
                    log = [event('admit',a),event(k,a,r)]
                    self.compare(log)
                    self.compare(log+[event('reconcile',a),event('admit',a)])
                    self.assertEqual(astuple(live.verify_json(json.dumps(log))),
                                     astuple(old.verify_log(log)))

    def test_first_failure(self):
        for suffix in ([{}],[event('admit',2)],[event('reconcile',1)]):
            self.compare([event('admit',1),event('admit',1)]+suffix)
        self.compare([event('admit',1),{}])
        self.compare([event('admit',i) for i in range(100)] +
                     [event('complete',i) for i in range(0,100,2)])

    def test_no_fallback(self):
        with patch.object(live,'ENGINE',live.ENGINE.with_name('missing-engine')):
            with self.assertRaises(live.EngineError):
                live.verify_log([event('admit',0)])
