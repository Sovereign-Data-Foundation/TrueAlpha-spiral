# Canonical containment profile

Protected execution and automated PR creation are frozen pending reconciliation. Read CANONICAL_BASE.json and docs/assurance/containment-status.md before changing code. Do not run Jules or open automated PRs while reconciled is false. Run scripts/pr_preflight.py against the pinned base and write its no-op/refusal record outside the checkout. It never authorizes a PR during this freeze.

Do not import the divergent parent wholesale. Preserve repository, commit, blob, author/license and conflict decisions for each intake.

Run python scripts/check_protected_writers.py and python -m pytest -q tests/test_execution_containment.py tests/test_pr_preflight.py. Also run the repository suite with PYTHONPATH=tas_pythonetics/src:tas-recursion-conversion:. and report failures without suppressing them. An updated source inventory needs review; it is not proof of complete mediation.
