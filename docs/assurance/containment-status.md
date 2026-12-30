# Protected-write containment status

DRAFT CONTAINMENT; RECONCILIATION BLOCKED. Base: fee06ae6782e648c4035311f137a18fac5b3bd9c. This is not a production assurance claim.

## Effect behavior

protected_execution.py always raises TAS_EXECUTION_FROZEN_PENDING_COMPLETE_MEDIATION, with no environment/CLI override. The legacy admission callback, TAS[0X] step and direct effect method, both SovereignRuntime copies, and financial provision/release stop before effects. RPC benchmark/submit/commit return ERR_EXECUTION_FROZEN; verification-only RPC remains available. The daemon records freeze refusals and blocks direct admitted-lineage writes. Runtime state snapshots are detached dictionaries.

This is availability-reducing containment, not integration of SQLiteLinearizer. No deployment or merge is implied. It does not prove physical effects or full interpreter isolation.

## AST/source checks

scripts/check_protected_writers.py checks seven guarded effect entrypoints plus RPC/daemon paths. All 61 non-test Python sources have digests and AST candidate-writer inventories. New/changed sources fail unless the reviewed inventory is updated. Bootstrap/evidence writes are included in inventory and are not all protected-state mutations.

The checker is not whole-program alias analysis, a sandbox, or complete-mediation proof. It assumes trusted imports/interpreter and no in-process monkeypatching. Native code, reflective writes, external adapters and arbitrary process access need separate controls. Editing the inventory does not authorize execution.

## Canonical freeze and reconciliation

CANONICAL_BASE.json pins the Foundation base and personal parent with reconciled=false. There are 153 parent-unique and 100 Foundation-unique commits. canonical-reconciliation.json records 526 differing non-sidecar paths after excluding .lake and Rust target artifacts, including 177 Python paths; every disposition is REVIEW_REQUIRED_NO_AUTOMATIC_IMPORT. Both source tree responses were untruncated. These differences are not 526 independent features.

scripts/pr_preflight.py compares exact Git trees and records NO_CONTENT_DELTA, DIRTY_WORKTREE, CANONICAL_BASE_MISMATCH or RECONCILIATION_FROZEN. Empty commits produce no-op records. All records set create_pr=false, are unsigned local artifacts, and the script exits nonzero. It does not open a PR.

Repository CI/instructions cannot disable a hosted Jules scheduler or stop an app token creating a PR directly. No hosted Jules task was run, inspected or disabled here. GitHub reported main branch protection disabled. Hosted-launcher settings and required-check administration remain separate work.

## PR triage

All 547 previously open PR changed-file lists in the annual creation-date cohort were inspected. Closed 131 after fresh live PR readback showed open/unmerged/zero changed files, reason NO_CONTENT_DELTA. Closed 3 more after exact blob matches against target main, reason ALREADY_PRESENT_IN_TARGET_MAIN. Original descriptions/discussion remain.

Retained: 53 path-selected enforcement/serialization/Lean/proof PRs, and 360 reconciliation-review PRs. Those 360 are not asserted superseded. Some target trees were unavailable; unproved matches were retained. Older open PRs outside the creation-date cohort were not closed.

## Validation / Layer A limitations

Pinned baseline: 292 passed, 1 failed because Unix sockets are disallowed here, and 1,128 subtests passed. Containment suite: 12 passed. The legacy full suite expects successful effects and is incompatible with the unconditional stop. Tests were not weakened or xfailed. This draft is not full-suite green or merge-ready.

Layer A records must distinguish SOURCE_REVIEWED, TESTED_CONTAINMENT, SPECIFICATION, PROTOTYPE, UNINTEGRATED and VERIFIED_RUNTIME. Nothing in this change receives VERIFIED_RUNTIME. Preserve PR #122's limits: admission/escrow/merge are not one authorized transition; Lean does not verify their cryptographic behavior; the 14-vector matrix remains incomplete. The original three-layer ledger is not established equivalent to later dual histories.

## Before lifting containment

1. Review source differences individually onto the pinned canonical branch with original identity/license.
2. Bind one immutable canonical proposal, authority/context/epoch, parent and nonce to the exact applied delta.
3. Atomically couple replay consumption, state mutation, durable receipt and head advancement. Bound external effects with durable uncertainty and reconciliation.
4. Test races, crashes at every phase, fresh-permit replay, mutable-candidate substitution, runtime/daemon/direct entrypoints.
5. Reconcile legacy tests with the integrated contract and pass full checks without a permission-granting test flag.
6. Verify hosted PR creation consumes preflight and cannot bypass it; configure required checks through authorized administration.

## Preservation instruction

Delete nothing. Preserve repositories, branches, commits, source files, prior PR content, discussions, and original evidence. The 134 closed PRs remain accessible and reopenable. No remote object was deleted or history rewritten. Keep main unchanged until review; this containment proposal remains isolated.

Full containment-profile run: 254 passed, 51 failed, 1,128 subtests passed. Fifty failures reflect the deliberately disabled execution contract; one is the environment socket restriction. No full-suite success is claimed.
