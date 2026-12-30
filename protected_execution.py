"""Containment while the canonical atomic execution boundary is reconciled.

This is an unconditional stop, not an admission verifier or an integrated
linearizer. Evidence-only writes may continue. There is deliberately no
environment variable, CLI switch, or caller-supplied permit to enable effects.
"""

EXECUTION_FREEZE_REASON = "TAS_EXECUTION_FROZEN_PENDING_COMPLETE_MEDIATION"


class ProtectedExecutionFrozen(RuntimeError):
    """No protected operation was entered through this call."""


def require_protected_execution() -> None:
    """Always deny until a reviewed integrated boundary replaces this stop."""
    raise ProtectedExecutionFrozen(EXECUTION_FREEZE_REASON)
