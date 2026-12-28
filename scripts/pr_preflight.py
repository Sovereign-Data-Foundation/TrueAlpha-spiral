"""Emit an unsigned local run record; never open a PR during reconciliation."""
from __future__ import annotations

import argparse
import hashlib
import json
import subprocess
from pathlib import Path


def git(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args], text=True).strip()


def evaluate(root, base, head, pinned_base):
    base_sha = git(root, "rev-parse", "--verify", base + "^{commit}")
    head_sha = git(root, "rev-parse", "--verify", head + "^{commit}")
    base_tree = git(root, "rev-parse", base_sha + "^{tree}")
    head_tree = git(root, "rev-parse", head_sha + "^{tree}")
    dirty = bool(git(root, "status", "--porcelain", "--untracked-files=all"))
    reason = "DIRTY_WORKTREE" if dirty else "CANONICAL_BASE_MISMATCH" if base_sha != pinned_base else "NO_CONTENT_DELTA" if base_tree == head_tree else "RECONCILIATION_FROZEN"
    body = {"schema": "tas.pr-preflight.v1", "base": base_sha, "head": head_sha,
            "base_tree": base_tree, "head_tree": head_tree, "reason": reason,
            "create_pr": False, "assurance": "UNSIGNED_LOCAL_RUN_RECORD"}
    raw = json.dumps(body, sort_keys=True, separators=(",", ":")).encode()
    return {**body, "record_sha256": hashlib.sha256(b"TAS-PR-PREFLIGHT-V1\0" + raw).hexdigest()}


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--repo", type=Path, required=True)
    p.add_argument("--base", required=True)
    p.add_argument("--head", required=True)
    p.add_argument("--pin", required=True)
    p.add_argument("--record", type=Path, required=True)
    a = p.parse_args()
    if a.record.resolve().is_relative_to(a.repo.resolve()):
        p.error("run records must be outside the working tree")
    record = evaluate(a.repo, a.base, a.head, a.pin)
    a.record.write_text(json.dumps(record, indent=2) + "\n")
    print(record["reason"])
    raise SystemExit(3)  # never a successful PR-creation signal during freeze
