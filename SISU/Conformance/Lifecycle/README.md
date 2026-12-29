# Accountable lifecycle replay

Run `sh run.sh` here with Python 3.12, Lean 4.11.0 and sha256sum on PATH. No pip downloads or Mathlib required. Use the bundled trusted test fixtures only for proof generation. The test generator writes Lean source. Use verify_json for untrusted event data.

The original Lean file comes from [SDF PR 125, merged source](https://github.com/Sovereign-Data-Foundation/TrueAlpha-spiral/blob/be73de042ba5d7f43d16fd045ed7798f90f1cd82/SISU/AccountableLifecycle.lean). The Python module revises the supplied draft. The runner uses the repository copy of the model and checks generated Vectors.lean against the committed copy in a temporary directory.

## Interpret the result

Call verify_json(text, admit_gate, valid_completion, valid_recovery). Use verify_log for already parsed lists, where duplicate JSON keys can no longer be detected. Invalid JSON rejects the whole document. Invalid events return the accepted prefix with a zero-based refusal index. A logged refuse event is a legal ledger entry when the gate returns None. Checker errors are separate and do not append events.

ok means every event was legal. settled additionally requires no halt and no outstanding admissions. Even an empty log satisfies both. Neither flag authorizes execution. Always inspect state.halt. Use trusted, deterministic, side-effect-free validators fixed for the replay. The string comparisons in check.py are test fixtures only.

## Coverage

16 typed scenarios share JSON expectations across Python and generated Lean propositions. Each accepted event has an AccountableStep construction. Each rejected final event has a proof excluding every successor appending that event. Both check final phases for A and B and the halt anchor. Python additionally checks refusal codes, seven schema failures and callback/input boundaries. Lean uses Unit for local operational state. The proof examples cover these fixtures only.

This checker replays phase, halt and lineage in memory. It does not authenticate log completeness, prove general refinement, implement operational effects, persist receipts, verify signatures or provide concurrency control. Full history checks after each event take quadratic time. Bound input sizes before use.
