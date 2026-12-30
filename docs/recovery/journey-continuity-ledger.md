# TAS journey continuity ledger

This ledger tracks recovery of TAS artifacts without treating a remembered claim,
recorded path, digest, screenshot, or similarly named implementation as proof that
the underlying artifact is present. Its purpose is to preserve human agency: a
reviewer should be able to distinguish intent, production, demonstration, and
current custody before deciding whether to admit or supersede work.

## Evidence states

Each milestone must use one of these states:

| State | Meaning |
| --- | --- |
| `reported` | A record says that the artifact or event existed; the artifact has not been inspected here. |
| `located` | A candidate artifact is accessible, but its identity or provenance has not been established. |
| `verified` | The artifact is accessible and its stated identity and relevant checks have been independently reproduced. |
| `missing` | A record identifies an expected artifact, but it is not available in the examined location. |
| `superseded` | A later artifact explicitly replaces it, with the relationship and decision recorded. |

A digest is an identity check only when the bytes it identifies are available for
recomputation. A screenshot demonstrates what was displayed, not the existence or
contents of a source artifact. A shared concept or module name is a recovery lead,
not evidence that two packages share lineage.

The calculator recovery uses the recorded SHA-256
`c594297b326c81f26b0fc36f20b8f0014a56ee761c314a4311f4d283455bce9d`
as its identity anchor. The bounded candidate search and checkout digests are in
the [`sovereign_calc` artifact recovery search](./sovereign-calc-artifact-search.md).

## Current milestone register

| Milestone | Intended | Produced or reported | Demonstrated | Current location and state | Unresolved connection |
| --- | --- | --- | --- | --- | --- |
| Foundational purpose | Protect human authority through inspectable execution and accountable consequences. | Multiple repository documents express the architecture. | The canonical workspace identifies the active documentation and implementation areas. | [`README.md`](../../README.md), [`WORKSPACE.md`](../../WORKSPACE.md); `located`, not a determination of which historical artifact was the original authority. | Designate the authoritative normative statement and record which documents it supersedes. |
| Technical development | Express authority as gates, receipts, lineage, refusal, and recovery. | Runtime, schemas, tests, and specifications are present in this checkout. | Existing tests may demonstrate individual claims when run and recorded; mere presence is not verification. | [`core/`](../../core), [`schemas/`](../../schemas), [`tests/`](../../tests), and [`tas_pythonetics/`](../../tas_pythonetics); `located`. | Map implementations to specifications and record explicit supersession relationships. |
| Calculator package, October 5–6 | Preserve an executable calculator package for later work. | Prior records reportedly contain a sealed archive name, source filenames, and the recorded SHA-256 identity anchor. | A bounded filesystem and public-checkout search found no candidate archive bytes and no digest match. | Expected `sovereign_calc` archive: `missing` in the [examined scope](./sovereign-calc-artifact-search.md). | Recover the archive from its recorded custodian, recompute its digest, and inventory its contents. |
| October 8 assignment | Add a witness gate, atomic admission, resilience tests, and a new seal. | The assignment was requested; the retrieved response reportedly states that source access failed and no changes were made. | The response demonstrates non-completion, not implementation. | **Requested, not implemented**; source package: `missing`. | Reconnect the assignment to a verified calculator source snapshot before reissuing it. |
| Current Cloud task | Inspect or modify the task's source in its execution environment. | Screenshots reportedly show failed file access. | The screenshots demonstrate the observed failure only. | Task environment and source contents: `reported`, not independently verified here. | Capture environment identity, requested paths, access errors, and source custody. |
| TAS runtime recovery lead | Determine whether available sovereignty modules descend from or replace the calculator package. | Runtime and SentientLock-related modules exist in this checkout. | Their names and concepts overlap with the journey, but no calculator lineage is established. | [`tas_pythonetics/`](../../tas_pythonetics) and [`API_REFERENCE.md`](../../API_REFERENCE.md); `located`. | Compare provenance, APIs, commits, and content only after the calculator bytes are recovered. |

The first concrete break is therefore the handoff between the **reported sealed
calculator package** and **calculator source available to the October 8
assignment**. Until the archived bytes are recovered and matched, later TAS
runtime modules must not be labeled as that package or its successor.

## Recovery procedure

For every milestone, answer and cite evidence for four questions:

1. **What was intended?** Link the request, specification, or human authorization.
2. **What was produced?** Inventory exact filenames, versions, and byte digests.
3. **What was demonstrated?** Record commands, outputs, tests, dates, and the
   environment in which they ran.
4. **Where is it now?** Name the custodian, repository and commit or immutable
   object location, access status, and retention policy.

Then:

1. Preserve the original bytes read-only before modifying anything.
2. Compute a modern digest (SHA-256 or stronger) over the recovered artifact and
   compare it with the recorded digest using the same historical algorithm.
3. Extract archives into a quarantined directory; inventory paths and hashes
   before executing code.
4. Establish provenance from records and content. Do not infer lineage from
   matching terminology alone.
5. Run the smallest relevant checks in an isolated environment and retain their
   complete output as evidence.
6. Record relationships as `duplicates`, `derived from`, `supersedes`, or
   `unrelated`; include the human decision and supporting evidence.
7. Update this ledger without erasing unresolved gaps. Evidence can advance a
   state, but an unsupported narrative cannot.

## Recovery record template

```text
Milestone:
Intent authority:
Artifact name and version:
Original path or custodian:
Recovered location:
Recorded digest (algorithm/value):
Recomputed digest (algorithm/value):
Source repository and commit, if any:
Author and license:
Demonstration commands and environment:
Evidence locations:
Relationship to existing TAS artifacts:
State: reported | located | verified | missing | superseded
Open questions:
Human reviewer and decision date:
```

This is compounding veracity applied to project continuity: every verified link
strengthens the chain, while every missing link remains explicit and inspectable.
