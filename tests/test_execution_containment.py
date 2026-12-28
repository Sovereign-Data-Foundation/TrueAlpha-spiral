"""Containment regressions: effects stop before extension points are entered."""
import asyncio
import json
import shutil
from pathlib import Path
from unittest.mock import Mock

import pytest
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

from protected_execution import EXECUTION_FREEZE_REASON, ProtectedExecutionFrozen
from production_runtime import VerificationRuntime
from sdf_admissibility_daemon import AdmissibilityDaemon, SQLiteDecisionLedger
from tas_admissibility import admit_or_refuse
from tas0x.agent import TAS0XAgent
from tas_financial_state import FinancialMachine
from core.runtime.sovereign_runtime import SovereignRuntime
from scripts.check_protected_writers import ROOT, check


def test_admission_cannot_enter_caller_callbacks():
    callback = Mock(side_effect=AssertionError("effect callback entered"))
    with pytest.raises(ProtectedExecutionFrozen, match=EXECUTION_FREEZE_REASON):
        admit_or_refuse(proposal={}, envelope=None, state_root="0" * 64,
                        authority_scope=frozenset(), current_context="ctx",
                        seen_nonces=set(), invariant_check=callback,
                        apply_transition=callback, trusted_authority_keys={})
    callback.assert_not_called()


@pytest.mark.parametrize("method", ["benchmark.execute", "tx.submit_raw", "tx.commit"])
def test_rpc_effect_methods_remain_frozen(method):
    key = Ed25519PrivateKey.generate().public_key().public_bytes_raw()
    runtime = VerificationRuntime(key)
    before = (runtime.version, dict(runtime.state))
    result, error = asyncio.run(runtime.dispatch(method, {}))
    assert result is None
    assert error == ("ERR_EXECUTION_FROZEN", EXECUTION_FREEZE_REASON)
    assert (runtime.version, runtime.state) == before


def test_runtime_and_agent_direct_calls_stop_before_accessing_state():
    for cls, method, args in [
        (SovereignRuntime, "execute_action", (None,)),
        (TAS0XAgent, "step", ("request",)),
        (TAS0XAgent, "_compare_and_commit", (None, {}, "0" * 64)),
        (FinancialMachine, "release", (None, b"")),
    ]:
        obj = object.__new__(cls)
        with pytest.raises(ProtectedExecutionFrozen):
            getattr(obj, method)(*args)
    with pytest.raises(ProtectedExecutionFrozen):
        object.__new__(FinancialMachine).provision([], cvp_allocations=[])


def test_daemon_emits_refusal_and_never_resolves_authority():
    daemon = object.__new__(AdmissibilityDaemon)
    daemon.authority_resolver = Mock(side_effect=AssertionError("called"))
    daemon._persist_refusal = Mock(return_value={"decision": "REFUSED"})
    envelope = {"candidate_hash": "test"}
    assert daemon.evaluate(envelope, current_time="invalid") == {"decision": "REFUSED"}
    daemon._persist_refusal.assert_called_once_with(envelope, [EXECUTION_FREEZE_REASON])
    daemon.authority_resolver.assert_not_called()


def test_runtime_snapshots_do_not_expose_protected_dictionary():
    genesis = {"value": 0, "nested": {"x": 1}}
    runtime = SovereignRuntime(b"", b"", genesis)
    genesis["nested"]["x"] = 999
    snapshot = runtime.state
    snapshot["nested"]["x"] = 100
    assert runtime.state == {"value": 0, "nested": {"x": 1}}
    key = Ed25519PrivateKey.generate().public_key().public_bytes_raw()
    rpc = VerificationRuntime(key)
    rpc.state["value"] = 123
    assert rpc.state == {"value": 0}


def test_daemon_ledger_preserves_evidence_but_blocks_state_lineage(tmp_path):
    ledger = SQLiteDecisionLedger(tmp_path / "evidence.db")
    params = dict(replay_key="one", authorization_hash="auth", receipt_hash="refusal",
                  receipt={"decision": "REFUSED"}, expected_state_parent_hash=None)
    evidence = ledger.append_decision_once(**params, advances_state_lineage=False)
    assert evidence.state_sequence == 0
    assert evidence.evidence_sequence == 1
    assert evidence.state_head_hash == "sha256:genesis"
    with pytest.raises(ProtectedExecutionFrozen):
        ledger.append_decision_once(**{**params, "replay_key": "two"}, advances_state_lineage=True)


def test_ast_inventory_covers_current_sources():
    manifest = json.loads((ROOT / "docs/assurance/protected-writer-inventory.json").read_text())
    assert check(ROOT, manifest["sources"]) == []


def test_ast_detects_removed_guard_and_new_writer(tmp_path):
    copy = tmp_path / "source"
    shutil.copytree(ROOT, copy, ignore=shutil.ignore_patterns(".git", ".lake", "__pycache__", ".pytest_cache"))
    manifest = json.loads((copy / "docs/assurance/protected-writer-inventory.json").read_text())
    path = copy / "tas_admissibility.py"
    path.write_text(path.read_text().replace("    require_protected_execution()\n", "", 1))
    (copy / "rogue_runtime.py").write_text("def write(state):\n    state['balance'] = 100\n")
    errors = check(copy, manifest["sources"])
    assert any("unguarded entrypoint" in e for e in errors)
    assert any("rogue_runtime.py" in e for e in errors)
