"""Structural replay only. A legal event is not evidence of authority."""
import json
import subprocess
from pathlib import Path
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

ENGINE = Path(__file__).resolve().parent / "build" / "replay"


class EngineError(RuntimeError):
    """Infrastructure failure. No authorization or replay result is available."""


def verify_log(events):
    history = []

    def finish(error=None):
        # Replay the well-typed prefix first. An earlier illegal step takes
        # precedence over a later malformed row.

        try:
            wire = " ".join(f"{r or k}:{a}" for k, a, r in history)
            proc = subprocess.run([str(ENGINE)], input=wire+'\n', text=True,
                                  capture_output=True, check=True, timeout=30)
            code, size, halt, *pending = proc.stdout.split()
            n = int(size)
            if code not in ('ok','spent','halted','latch_mismatch','not_pending'):
                raise ValueError
            if not 0 <= n <= len(history) or (code == 'ok') != (n == len(history)):
                raise ValueError
            return Result(tuple(history[:n]), tuple(map(int, pending)),
                          None if halt == '-' else int(halt),
                          error if code == 'ok' else code)
        except (OSError, ValueError, subprocess.SubprocessError) as exc:
            raise EngineError("Lean replay unavailable or invalid") from exc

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
        history.append((k, a, r))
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
