# Accountable lifecycle

An admission stays in the history after its authority is spent. For each anchor, the model permits at most one admission and at most one terminal record, either completion or recovery. An admission can remain pending indefinitely.

[Lean source](AccountableLifecycle.lean) · [Local compiler output and SHA-256](AccountableLifecycle-check.txt)

## What changes at each step

Start with empty lineage, every anchor fresh and no halt. Every step appends one event.

| Event | Required phase | Next phase | Local operational state |
| --- | --- | --- | --- |
| Admit | Fresh | Admitted with gate | Unchanged |
| Refuse | Any, gate returns none | Unchanged | Unchanged |
| Complete | Admitted with matching completion evidence | Consumed | Apply operation |
| Uncertain | Admitted | Uncertain with same gate | Unchanged, halt on this anchor |
| Recover | Uncertain on the halted anchor with matching recovery evidence | Consumed | Apply observed outcome and clear halt |

A halt blocks admission, completion and further dispatch. Refusals can still be logged. An unknown external outcome gives no assurance that the external world stayed unchanged.

## Proof obligations

`oneAdmissionOneConsequence_init` establishes the initial invariant. `accountableStep_preserves_invariant` and `accountableReach_preserves_invariant` preserve it over one step and any finite chain. `complete_requires_unique_prior_unconsumed_admit` uses the pre-completion history to place the admission before the appended completion and exclude prior consumption.

The event guard identifies the necessary conditions for an appended event. Four theorems rule out duplicate admission, a second completion, recovery on B while halted on A, and completion on any anchor during a halt.

## Reproduce

Use the repository's Lean 4.11.0 toolchain. From the repository root run

```sh
cd SISU
lean --version
sha256sum AccountableLifecycle.lean
lean -DwarningAsError=true AccountableLifecycle.lean
```

Compare the source digest and all ten axiom reports with the saved output. Expect exit code 0. Run this file explicitly because the default Lake library targets SISU.Reaction.

## Assurance boundary

This standalone model shares the SISU.Reaction namespace with [the settlement model](Reaction.lean). It does not connect the two transition relations. Gate and evidence checks are supplied assumptions. The model leaves the undetermined event without a transition and records only the anchor on refusal. Runtime witness authenticity, durable receipts, concurrent dispatch, external exactly-once effects and correspondence with deployed code remain unverified.

## Python replay and Lean conformance

Run `sh SISU/Conformance/Lifecycle/run.sh` from the repository root. The [replay guide](Conformance/Lifecycle/README.md) covers 16 shared scenarios and seven Python schema failures. A valid history can end halted. Neither replay validity nor a settled history grants execution authority. See the [local run transcript](Conformance/Lifecycle/results.txt).
