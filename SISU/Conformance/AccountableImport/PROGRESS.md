# Accountable import evidence record

Recorded December 30, 2026 against [main at be73de0](https://github.com/Sovereign-Data-Foundation/TrueAlpha-spiral/tree/be73de042ba5d7f43d16fd045ed7798f90f1cd82). This is a standalone replay experiment under TAS.AccountableImport. No production importer, CI configuration or Lake target changes.

## Lineage of the work

1. [PR #125](https://github.com/Sovereign-Data-Foundation/TrueAlpha-spiral/pull/125) established the [SISU lifecycle](../../AccountableLifecycle.md). [PR #126](https://github.com/Sovereign-Data-Foundation/TrueAlpha-spiral/pull/126) proposed a separate Python replay checker and shared vectors. It was open at the time of this record. Its [review](https://github.com/Sovereign-Data-Foundation/TrueAlpha-spiral/pull/126#pullrequestreview-6548777117) raised JSON constant and lineage checks. This record does not resolve those threads.
2. On December 29 the import variant introduced terminal refusal, quarantine and exact-anchor reconciliation. The initial package paired [the model](AccountableImportLifecycle.lean) with a [Python reference](original_checker.py). Five model results had empty axiom reports and three Python tests passed. They did not establish cross-language equivalence.
3. The verified package preserved the model and reference source, added [executable replay and proofs](Replay.lean), and routed the [Python API](import_checker.py) through the [Lean driver](Main.lean). The reference is used only for comparisons. The current run adds evidence for the same sources.

## What a transition means

| Event | Required condition | Effect |
|---|---|---|
| admit | Unhalted, fresh anchor absent from pending | Add to pending |
| complete | Unhalted, pending, one admission and no terminal event | Consume anchor |
| refuse | Same as complete, with a closed refusal reason | Consume anchor without completion |
| quarantine | Same as complete, with a closed quarantine reason | Consume anchor and halt all anchors |
| reconcile | Exact match to the latched anchor | Clear the halt and leave pending unchanged |

Every accepted event extends lineage. Unlike a gate denial in the earlier lifecycle, an import refusal follows admission. A rejected replay step appends nothing. Quarantine remains in lineage after reconciliation. An anchor may stay pending indefinitely. A fresh anchor can still represent the same content.

## Reproduce and interpret

From this directory run `sha256sum -c SHA256SUMS` and `sh check.sh`. See [instructions and theorem map](README.md) and [local transcript](results.txt). On December 30 Lean 4.11.0 and Python 3.12.16 completed the run with exit status 0. Ten theorems and the executable advance definition reported no axioms. Seven tests passed. Runtime durations vary.

The [comparison suite](test_bridge.py) checked 1,070 one-step extensions from every legal prefix over two anchors, using one reason per reason class. Other cases exercise all reason tags, large anchors, error precedence and a missing engine. The [original tests](test_import.py) also cover invalid schemas and duplicate keys.

The driver returns the accepted length, pending order, halt and diagnostic. Python reconstructs lineage from the input prefix. Comparing that tuple cannot independently detect a wire decoder substituting a reason with identical state effects. The lineage theorem applies to the decoded Lean events. Future assurance work should compare independently emitted full events and test nonstandard JSON constants explicitly. The Python adapter, compiler and deployed effects remain outside the proof.

## Historical package identifiers

SHA-256 of the original archives, for readers who hold those copies. The repository stores source and a fresh transcript. SHA256SUMS covers the files here.

| Archive | SHA-256 |
|---|---|
| AccountableImportLifecycle.zip | 0ebfec68ca6b366c4dbcf6d80ead3ff3df451cd6a386b86cc6e92a4141efc44d |
| AccountableImportVerified.zip | def2b5090ddd3951844c6ab1f022b1540b00913c2f13d8952f7595354ee12baa |
