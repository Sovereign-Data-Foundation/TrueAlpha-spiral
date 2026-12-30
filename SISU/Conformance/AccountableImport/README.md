# Accountable import replay • verified transition core

[Progress, scope and package hashes](PROGRESS.md) · [Local transcript](results.txt)
Run `sh check.sh` in this directory with Lean 4.11.0 (lean and leanc),
a POSIX shell and Python 3.12. No Mathlib or pip packages. To build only,
run `sh build.sh`. The driver requires build/replay at runtime. Each call
starts a fresh process. The original stand-alone Python implementation is
preserved as original_checker.py solely for comparison.

```python
from import_checker import verify_log
result = verify_log([
    {"kind":"admit","anchor":7},
    {"kind":"quarantine","anchor":7,"reason":"indeterminateOutcome"},
    {"kind":"reconcile","anchor":7},
    {"kind":"complete","anchor":7},
])
assert result.rejected_index == 3 and result.error == "not_pending"
assert result.halted is None and len(result.lineage) == 3
```

## Evidence

AccountableImportLifecycle.lean is unchanged from AccountableImportLifecycle.zip.
Replay.lean implements the exact decision function called by Main.lean.
For arbitrary typed events, states and finite lists, Lean checks the following.

| Theorem | Meaning |
|---|---|
| advance_iff | A returned successor is exactly a permitted ImportStep, in both directions. |
| reject_iff | Rejection occurs exactly when no legal successor exists. |
| replay_iff | Successful replay to a given state is equivalent to a legal trace to that state. |
| first_failure | A failed replay retains a legal prefix and stops on the first event with no legal successor. |
| trace_lineage | The final history is the initial history followed by exactly the accepted events. |

For replay from the empty state, trace_lineage makes the returned history length
the zero-based index of the first failure. The proof concerns the mathematical
functions. See results.txt for the axiom audit and runtime tests.

## Boundary

Python validates rows and converts them to typed tokens. The Lean driver parses
them, calls replay, and reports a diagnostic, history length, latch and pending
list. Python returns the original prefix. A schema error after a legal prefix
preserves it. Earlier illegal steps take precedence. verify_json rejects a
malformed JSON document or duplicate keys as a whole. A logged refusal can be
legal. Neither ok nor settled authorizes publication. A missing binary,
timeout or engine failure raises EngineError. Stop on this exception.

The Python interpreter, JSON and wire codecs, diagnostic labels, subprocess,
compiler, binary integrity and operating system are outside the formal proof.
Tests compare these paths with the original checker. No universal theorem
about the original Python source is claimed. Two-anchor enumeration uses one
representative reason per reason class. Separate tests exercise every tag.
No claim is made about durable storage, log authenticity or fresh-anchor reuse.
Bound inputs before deployment. Replay can take quadratic time, subprocesses
have a 30-second timeout, and Python decimal conversion limits apply.
