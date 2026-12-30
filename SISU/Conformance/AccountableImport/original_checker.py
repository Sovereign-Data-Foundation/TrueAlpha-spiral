"""Structural replay only. A legal event is not evidence of authority."""
import json
from dataclasses import dataclass

REFUSALS = ('dynamicImportDetected', 'nonCanonicalPreimage',
            'untrustedAuthorityKey', 'replayOrNonceMismatch')
QUARANTINES = ('workerFaultIsolated', 'digestMismatchPostBuild',
               'indeterminateOutcome')
REASONS = {'refuse': REFUSALS, 'quarantine': QUARANTINES}

@dataclass(frozen=True)
class Result:
    lineage: tuple
    pending: tuple
    halted: int | None
    error: str | None

    @property
    def ok(self):
        return self.error is None

    @property
    def settled(self):
        return self.ok and not self.pending and self.halted is None

    @property
    def rejected_index(self):
        return None if self.ok else len(self.lineage)

def verify_log(events):
    history, pending, seen, halt = [], [], set(), None

    def finish(error=None):
        return Result(tuple(history), tuple(pending), halt, error)

    if type(events) is not list:
        return finish('schema')
    for row in events:
        if type(row) is not dict or any(type(k) is not str for k in row):
            return finish('schema')
        k, a, r = row.get('kind'), row.get('anchor'), row.get('reason')
        if type(k) is not str or type(a) is not int or a < 0:
            return finish('schema')
        if k in REASONS:
            if set(row) != {'kind','anchor','reason'} or type(r) is not str or r not in REASONS[k]:
                return finish('reason')
        elif k not in ('admit','complete','reconcile') or set(row) != {'kind','anchor'}:
            return finish('schema')
        if k == 'reconcile':
            if halt != a:
                return finish('latch_mismatch')
            halt = None
        elif halt is not None:
            return finish('halted')
        elif k == 'admit':
            if a in seen:
                return finish('spent')
            seen.add(a)
            pending.insert(0, a)
        else:
            if a not in pending:
                return finish('not_pending')
            pending.remove(a)
            if k == 'quarantine':
                halt = a
        history.append((k,a,r))
    return finish()

def verify_json(text):
    def unique(pairs):
        obj = dict(pairs)
        if len(obj) != len(pairs):
            raise ValueError
        return obj

    def invalid(_):
        raise ValueError

    try:
        if type(text) is not str:
            raise ValueError
        events = json.loads(text, object_pairs_hook=unique, parse_constant=invalid)
    except (ValueError, RecursionError):
        return Result((), (), None, 'invalid_json')
    return verify_log(events)
