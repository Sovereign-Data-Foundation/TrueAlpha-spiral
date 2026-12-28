import subprocess

from scripts.pr_preflight import evaluate


def run(root, *args):
    return subprocess.check_output(["git", "-C", str(root), *args], text=True).strip()


def repository(tmp_path):
    root = tmp_path / "repo"
    root.mkdir()
    run(root, "init")
    run(root, "config", "user.name", "Containment Test")
    run(root, "config", "user.email", "test@example.invalid")
    (root / "value").write_text("one")
    run(root, "add", "value")
    run(root, "commit", "-m", "base")
    return root, run(root, "rev-parse", "HEAD")


def test_empty_commit_produces_noop_record_not_pr(tmp_path):
    root, base = repository(tmp_path)
    run(root, "commit", "--allow-empty", "-m", "no content")
    result = evaluate(root, base, "HEAD", base)
    assert result["reason"] == "NO_CONTENT_DELTA"
    assert result["base_tree"] == result["head_tree"]
    assert result["create_pr"] is False


def test_nonzero_delta_stays_frozen_and_wrong_base_fails(tmp_path):
    root, base = repository(tmp_path)
    (root / "value").write_text("two")
    run(root, "add", "value")
    run(root, "commit", "-m", "change")
    assert evaluate(root, base, "HEAD", base)["reason"] == "RECONCILIATION_FROZEN"
    assert evaluate(root, "HEAD", "HEAD", base)["reason"] == "CANONICAL_BASE_MISMATCH"
    (root / "untracked").write_text("pending")
    assert evaluate(root, base, "HEAD", base)["reason"] == "DIRTY_WORKTREE"
