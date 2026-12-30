# `sovereign_calc` artifact recovery search

## Identity anchor and decision rule

The recorded SHA-256 identity anchor for the sealed calculator archive is:

```text
c594297b326c81f26b0fc36f20b8f0014a56ee761c314a4311f4d283455bce9d
```

Only archive bytes whose SHA-256 equals that value qualify as the **recovered
original**. A repository name, source resemblance, commit hash, generated tree
archive, manifest, or narrative seal cannot substitute for that byte match.

The three possible artifact classifications are deliberately non-interchangeable:

| Classification | Required evidence |
| --- | --- |
| **Recovered original** | The candidate archive itself is available and `sha256sum` returns the identity anchor above. |
| **Related implementation** | File- or behavior-level similarities to recovered or otherwise evidenced `sovereign_calc` source are documented, but the candidate is not the matching archive. |
| **Reconstruction** | New source is explicitly identified as new work and has its own tests, revision, and package digest. |

`Unclassified lead` below is a search result, not a fourth artifact
classification. It means the available evidence is insufficient to assign any of
the three classifications. In particular, source similarity cannot be established
against source that is not available.

## Search scope and method

This search was performed on 2026-10-10 against:

1. all ordinary files under `/workspace`, excluding Git object storage;
2. the canonical checkout at its pre-search baseline revision;
3. the default-branch checkout of each public TAS implementation lead already
   listed in the repository intake inventory.

For every checkout, the recorded snapshot digest is the SHA-256 of
`git archive --format=tar <revision>`. It identifies the exact tree examined; it
is **not** compared as if it were the missing archive's digest. Searches examined
tracked paths and working-tree text for `sovereign_calc`, calculator references,
the identity anchor, and common archive extensions. The filesystem-wide pass
hashed each accessible ordinary file under `/workspace` with SHA-256.

This scope does not include private repositories, cloud-drive or chat
attachments, deleted remote objects, non-default remote branch contents, or
machines outside this environment. Absence here is therefore explicit and
bounded, not proof that the archive no longer exists anywhere.

## Candidate and checkout record

| Location | Revision examined | Snapshot SHA-256 | Relationship to `sovereign_calc` | Supporting evidence | Search result |
| --- | --- | --- | --- | --- | --- |
| `/workspace/TrueAlpha-spiral` (canonical checkout) | `abd0c5c8fcf78c9f0027f1deab6183b60ce4e90d` | `c53a830a80280da4f9047f3f6450dd2aafb7f2634176dc491c38ab391b262bd8` | Unknown; no calculator package or identity-anchor match was found. | The tree contains runtime, admission, receipt, and SentientLock modules, but no `sovereign_calc` path. Its concepts make it a lead only; names do not establish lineage. | **Unclassified lead** |
| [`TrueAlpha-spiral/sealed`](https://github.com/TrueAlpha-spiral/sealed) | `a22e21c0824ed06ebec17bd312cfc2ad0b841a5d` | `e567137584b9f32fb33a46207af937c56c2b2c9c24b37054d02acfa9e60ac11f` | No package relationship established. | The examined tree has only `LICENSE` and `README.md`; the README is a narrative certification, not calculator archive bytes. | **Unclassified lead** |
| [`TrueAlpha-spiral/TrueAlpha-spiral`](https://github.com/TrueAlpha-spiral/TrueAlpha-spiral) | `0eb6dbad55652b9e5b3aec8ee55ad1701aca59c8` | `888ab78a1196225a83d2b14eb2c34b912aa8cb227b90a749fa20ed64e186ad81` | Unknown; broader TAS parent checkout, not identified as the calculator package. | It contains admission and SentientLock implementations but no matching archive or `sovereign_calc` path in the examined tree. | **Unclassified lead** |
| [`Sovereign-Data-Foundation/TASHUMANSIG001-1-`](https://github.com/Sovereign-Data-Foundation/TASHUMANSIG001-1-) | `be110e8b1c598a8bc301423b01df9da84dd379c5` | `9e3f26b7b7f5aa846b6a8b0a5b23888b9b282d0ff0f3dc9691559da0587fd4da` | Unknown; witness/gateway implementation lead. | Witness, receipt, manifest, and runtime files are present, but no matching archive or evidenced calculator source relationship was found. | **Unclassified lead** |
| [`Sovereign-Data-Foundation/truealphaspiral-ethent`](https://github.com/Sovereign-Data-Foundation/truealphaspiral-ethent) | `cf2fc5daf9e2940ca2e8da3b4254e70a25964df3` | `3168724fcf31726fb0d07031e0c8ff7ab008c3fce655b34370c0c50b2ad17052` | Unknown; runtime implementation lead. | Admission, receipt, WakeChain, and runtime files are present, but no matching archive or `sovereign_calc` path was found. | **Unclassified lead** |
| [`TrueAlpha-spiral/truealphaspiral-ethent`](https://github.com/TrueAlpha-spiral/truealphaspiral-ethent) | `c2c5960860e00ff6f840f6900f95ad0d34da8b3e` | `96ffb44bac17d9fd2c8e250d08e1fb4f232e9c6ae6a0d9dd54a15dfa15c043f0` | Unknown; fork of a runtime implementation lead. | Runtime and WakeChain files are present, but no matching archive or evidenced calculator source relationship was found. | **Unclassified lead** |
| [`Sovereign-Data-Foundation/3a7…-truealpha-spiral.py`](https://github.com/Sovereign-Data-Foundation/3a7bd3e2360f7c3b7436f8d7c1b92eb4e3e53d54a17d3f5eae17eb4a69b1f04d-truealpha-spiral.py) | `d16117cb4ef700eeb02adfc7515e45a58c51fdc3` | `8e3fe11c15e3cf27123db2a2727e960ae63d6378696aa8809b469c0136254e7c` | Unknown; pilot implementation lead. | The 14-file default tree includes a SentientLock test but no matching archive or `sovereign_calc` path. | **Unclassified lead** |
| [`TrueAlpha-spiral/3a7…-truealpha-spiral.py`](https://github.com/TrueAlpha-spiral/3a7bd3e2360f7c3b7436f8d7c1b92eb4e3e53d54a17d3f5eae17eb4a69b1f04d-truealpha-spiral.py) | `0d079d5bd0743e6309c72ec8e996a88070d23dd6` | `e47f5fa741df5cffc318dea8d86099a1aa37769454155ea72008371e61340f2c` | Unknown; fork of the pilot implementation lead. | The 30-file default tree includes a SentientLock implementation and tests but no matching archive or `sovereign_calc` path. | **Unclassified lead** |

None of the snapshot digests equals the identity anchor. More importantly, none
of the examined locations supplied candidate archive bytes to test against the
anchor. No candidate is therefore classified as recovered original, related
implementation, or reconstruction.

## Current disposition

The sealed calculator archive is **not recovered in the examined scope**. The
October witness-gate, atomic-admission, resilience-test, and resealing assignment
remains **requested, not implemented** in this conversation. Existing runtime
modules must not be substituted for the calculator kernel or described as its
successor unless later evidence establishes that relationship.

The next recovery pass should obtain the recorded archive filename and original
custodian or storage URI, then hash the bytes in place before extraction:

```bash
sha256sum -- /path/to/candidate-archive
```

If and only if the output matches the identity anchor, preserve a read-only copy,
record its custody metadata, inventory it without execution, and begin a
file-level comparison with the implementation leads above. If no custodian can
produce the bytes, retain this absence finding and authorize any future calculator
work explicitly as a reconstruction with a new name, tests, and digest.
