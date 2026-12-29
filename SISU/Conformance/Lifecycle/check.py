"""Generate Lean propositions from the same typed examples used for Python."""
from dataclasses import asdict
import json
import unittest
from pathlib import Path
from accountable_lifecycle_checker import verify_log, verify_json

vectors = json.loads(Path('vectors.json').read_text())
gate = {'A':'gate-1','B':'gate-1'}.get
def comp(a,g,w): return w == f'wit:{a}:{g}'
def rec(a,g,o): return o == f'obs:{a}:{g}'

class Tests(unittest.TestCase):
    def test_vectors(self):
        for v in vectors:
            with self.subTest(name=v['name']):
                result = verify_json(json.dumps(v['events']),gate,comp,rec)
                self.assertEqual(result.ok, v['error'] is None)
                if v['error']:
                    self.assertEqual(result.refusal.code,v['error'])
                    self.assertEqual(result.refusal.index,len(v['events'])-1)
                expected = v['events'][:-1] if v['error'] else v['events']
                actual = [
                    {key: value for key, value in asdict(event).items() if value is not None}
                    for event in result.state.lineage
                ]
                self.assertEqual(actual, expected)
                self.assertEqual(result.state.halt,v['halt'])
                self.assertEqual({a:r.phase.value for a,r in result.state.phases.items()},v['phases'])
                self.assertEqual(result.settled,result.ok and all(p=='consumed' for p in v['phases'].values()))

    def test_nonstandard_constants_reject_whole_document(self):
        for token in ('NaN', 'Infinity', '-Infinity'):
            with self.subTest(token=token):
                calls = []
                text = '[{"kind":"refuse","anchor":"X"},' + token + ']'
                result = verify_json(text, calls.append, comp, rec)
                self.assertFalse(result.ok)
                self.assertEqual(result.refusal.code, "INVALID_JSON")
                self.assertEqual(result.refusal.index, 0)
                self.assertEqual(result.state.lineage, ())
                self.assertEqual(dict(result.state.phases), {})
                self.assertIsNone(result.state.halt)
                self.assertEqual(calls, [])

    def test_boundaries(self):
        events=vectors[5]['events']
        def crash(*args): raise RuntimeError()
        for cb,code in [(crash,'VALIDATOR_ERROR'),(lambda *_:1,'INVALID_COMPLETION_WITNESS')]:
            r=verify_log(events+[{}],gate,cb,rec)
            self.assertEqual((r.refusal.index,r.refusal.code),(1,code))
            with self.assertRaises(TypeError):
                r.state.phases['A']=None
        self.assertEqual(verify_json('[{"kind":"admit","kind":"refuse","anchor":"X"}]',gate,comp,rec).refusal.code,'INVALID_JSON')
        self.assertEqual(verify_log(events,lambda _:True,comp,rec).refusal.code,'INVALID_GATE_RESULT')
        self.assertFalse(verify_log(vectors[4]['events'],gate,comp,lambda *_:1).ok)

def generate():
    lines = ['''import AccountableLifecycle
open SISU.Reaction
abbrev L := AccountableState Unit String String String String
def gate (a : String) : Option String :=
  if a = "A" ∨ a = "B" then some "gate-1" else none
def comp (a g w : String) := w = "wit:" ++ a ++ ":" ++ g
def recov (a g o : String) := o = "obs:" ++ a ++ ":" ++ g
abbrev Step := AccountableStep (S := Unit) id (fun s _ => s) gate comp recov
def start : L := ⟨(), [], fun _ => .fresh, none⟩
''']
    for i,v in enumerate(vectors):
        if v['wire']: continue
        prev='start'
        for j,e in enumerate(v['events']):
            k=e['kind']
            a=json.dumps(e['anchor'])
            extra=''.join(' '+json.dumps(e[x]) for x in ('gate','witness','observed') if x in e)
            ev=f'.{k} {a}{extra}'
            nxt=f's{i}_{j}'
            if v['error'] and j==len(v['events'])-1:
                lines.append(f'''example (t : L) (h : t.lineage = {prev}.lineage ++ [{ev}]) : ¬ Step {prev} t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, {", ".join(f"s{i}_{n}" for n in range(j)) or "id"}]
  all_goals subst_vars <;> contradiction
''')
                break
            phase={'admit':'.admitted "gate-1"', 'uncertain':'.uncertain "gate-1"'}.get(k,'.consumed')
            ph=f'updatePhase {prev}.phase {a} ({phase})' if k!='refuse' else prev+'.phase'
            halt=prev+'.halt' if k=='refuse' else ('some '+a if k=='uncertain' else 'none')
            ctor={'admit':f'admitNotStarted _ {a}{extra} (by decide) (by decide) (by decide)',
                  'refuse':f'refuseNotStarted _ {a} (by decide)',
                  'uncertain':f'dispatchUnknown _ {a} "gate-1" (by decide) (by decide)',
                  'complete':f'dispatchCompleted _ {a} "gate-1"{extra} (by decide) (by decide) (by rfl)',
                  'recovery':f'reconcileUnknown _ {a} "gate-1"{extra} (by decide) (by decide) (by rfl)'}[k]
            lines.append(f'''def {nxt} : L := ⟨(), {prev}.lineage ++ [{ev}], {ph}, {halt}⟩
example : Step {prev} {nxt} := AccountableStep.{ctor}'''.replace('Started _ ',f'Started {prev} ').replace('Unknown _ ',f'Unknown {prev} ').replace('Completed _ ',f'Completed {prev} '))
            prev=nxt
        halt='none' if not v['halt'] else 'some '+json.dumps(v['halt'])
        lines.append(f'example : {prev}.halt = {halt} := by decide')
        for anchor in 'AB':
            p=v['phases'].get(anchor,'fresh')
            suffix=' "gate-1"' if p in ('admitted','uncertain') else ''
            lines.append(f'example : {prev}.phase "{anchor}" = .{p}{suffix} := by decide')
    Path('Vectors.lean').write_text('\n'.join(lines)+'\n')

if __name__ == '__main__':
    generate()
    unittest.main()
