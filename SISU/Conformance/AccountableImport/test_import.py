import unittest
from import_checker import REFUSALS, QUARANTINES, verify_log, verify_json

def event(k,a,r=None):
    row = dict(kind=k, anchor=a)
    if r is not None:
        row['reason'] = r
    return row

class Tests(unittest.TestCase):
    def test_all_reasons(self):
        for k, reasons in [('refuse',REFUSALS),('quarantine',QUARANTINES)]:
            for r in reasons:
                rows = [event('admit',0),event(k,0,r)]
                if k == 'quarantine':
                    self.assertEqual(verify_log(rows).halted,0)
                    rows.append(event('reconcile',0))
                rows.extend([event('admit',1),event('complete',1)])
                self.assertTrue(verify_log(rows).settled)
                for retry in ['admit','complete']:
                    self.assertEqual(verify_log(rows+[event(retry,0)]).rejected_index,len(rows))

    def test_schema(self):
        for a in [True,False,-1,0.0,'0',None]:
            self.assertFalse(verify_log([event('admit',a)]).ok)
        for row in [event('refuse',0),event('refuse',0,'raw log'),
                    event('quarantine',0,REFUSALS[0]),dict(event('complete',0),log='x')]:
            self.assertFalse(verify_log([event('admit',0),row]).ok)
        self.assertFalse(verify_json('[{"kind":"admit","anchor":0,"anchor":1}]').ok)

    def test_prefixes(self):
        # Independent oracle recomputes the guards from accepted history.
        def walk(rows, depth):
            before = verify_log(rows)
            for a in (0,1):
                kinds = [x['kind'] for x in rows if x['anchor']==a]
                halt = rows[-1]['anchor'] if rows and rows[-1]['kind']=='quarantine' else None
                for k,r in [('admit',None),('complete',None),('refuse',REFUSALS[0]),
                            ('quarantine',QUARANTINES[0]),('reconcile',None)]:
                    seq = rows+[event(k,a,r)]
                    out = verify_log(seq)
                    legal = halt==a if k=='reconcile' else halt is None and (
                        kinds==[] if k=='admit' else kinds==['admit'])
                    self.assertEqual(out.ok,legal,seq)
                    if not legal:
                        self.assertEqual((out.lineage,out.pending,out.halted),
                                         (before.lineage,before.pending,before.halted))
                    else:
                        self.assertEqual(out.halted,a if k=='quarantine' else None)
                        pending = tuple(x['anchor'] for x in reversed(seq) if x['kind']=='admit'
                            and sum(y['anchor']==x['anchor'] for y in seq)==1)
                        self.assertEqual(out.pending,pending)
                        if depth>1:
                            walk(seq,depth-1)
        walk([],7)
