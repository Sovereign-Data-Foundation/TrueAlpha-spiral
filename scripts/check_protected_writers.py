"""AST containment check plus a review inventory of production Python sources.

This detects source drift and specified unguarded entrypoints. It is not a
whole-program alias analysis, a sandbox, or a proof of complete mediation.
"""
from __future__ import annotations

import ast
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ENTRYPOINTS = {
    "tas_admissibility.py": ["admit_or_refuse"],
    "tas0x/agent.py": ["TAS0XAgent.step", "TAS0XAgent._compare_and_commit"],
    "core/runtime/sovereign_runtime.py": ["SovereignRuntime.execute_action"],
    "tas_pythonetics/src/core/runtime/sovereign_runtime.py": ["SovereignRuntime.execute_action"],
    "tas_financial_state.py": ["FinancialMachine.provision", "FinancialMachine.release"],
}


def functions(tree):
    for node in tree.body:
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            yield node.name, node
        elif isinstance(node, ast.ClassDef):
            for child in node.body:
                if isinstance(child, (ast.FunctionDef, ast.AsyncFunctionDef)):
                    yield node.name + "." + child.name, child


def statements(fn):
    body = fn.body
    if body and isinstance(body[0], ast.Expr) and isinstance(body[0].value, ast.Constant) and isinstance(body[0].value.value, str):
        body = body[1:]
    return body


def sources(root):
    return {p.relative_to(root).as_posix(): p for p in root.rglob("*.py")
            if not any(part in {"tests", ".venv", ".git", ".lake", "__pycache__"} for part in p.relative_to(root).parts)
            and not p.name.startswith("test_")}


def inventory(root):
    result = {}
    for path, file in sources(root).items():
        raw = file.read_bytes()
        tree = ast.parse(raw, filename=path)
        sinks = []
        for node in ast.walk(tree):
            if isinstance(node, (ast.Assign, ast.AnnAssign, ast.AugAssign)):
                targets = node.targets if isinstance(node, ast.Assign) else [node.target]
                if any(isinstance(t, (ast.Subscript, ast.Attribute)) for t in targets):
                    sinks.append({"line": node.lineno, "kind": "attribute_or_subscript_write"})
            elif isinstance(node, ast.Call):
                name = ast.unparse(node.func)
                if name.endswith((".execute", ".executemany", ".executescript", ".commit", ".append", ".update")) or name == "apply_transition":
                    sinks.append({"line": node.lineno, "kind": name})
        result[path] = {"sha256": hashlib.sha256(raw).hexdigest(), "writer_candidates": sinks}
    return result


def check(root, expected):
    errors = []
    actual = inventory(root)
    for path in sorted(set(actual) | set(expected)):
        if actual.get(path) != expected.get(path):
            errors.append("source/writer inventory drift: " + path)
    for path, names in ENTRYPOINTS.items():
        tree = ast.parse((root / path).read_text())
        imported = any(isinstance(n, ast.ImportFrom) and n.module == "protected_execution" and
                       any(a.name == "require_protected_execution" and a.asname is None for a in n.names) for n in tree.body)
        if not imported:
            errors.append("missing canonical stop import: " + path)
        found = dict(functions(tree))
        for name in names:
            body = statements(found[name]) if name in found else []
            if not body or ast.dump(body[0]) != ast.dump(ast.parse("require_protected_execution()").body[0]):
                errors.append("unguarded entrypoint: " + path + ":" + name)
    stop = dict(functions(ast.parse((root / "protected_execution.py").read_text())))["require_protected_execution"]
    if ast.dump(ast.Module(body=statements(stop), type_ignores=[])) != ast.dump(ast.parse("raise ProtectedExecutionFrozen(EXECUTION_FREEZE_REASON)")):
        errors.append("execution stop is not unconditional")
    # Other transport entrypoints retain evidence-only behavior while effects stop.
    rpc = (root / "production_runtime.py").read_text()
    if 'if method in {"benchmark.execute", "tx.submit_raw", "tx.commit"}:\n            return None, ("ERR_EXECUTION_FROZEN", EXECUTION_FREEZE_REASON)' not in rpc:
        errors.append("RPC effect freeze missing")
    daemon = (root / "sdf_admissibility_daemon.py").read_text()
    if 'if advances_state_lineage:\n            require_protected_execution()' not in daemon:
        errors.append("daemon direct ledger guard missing")
    fn = dict(functions(ast.parse(daemon)))["AdmissibilityDaemon.evaluate"]
    if ast.dump(statements(fn)[0]) != ast.dump(ast.parse('return self._persist_refusal(envelope, [EXECUTION_FREEZE_REASON])').body[0]):
        errors.append("daemon can still issue an admission")
    return errors


if __name__ == "__main__":
    manifest = json.loads((ROOT / "docs/assurance/protected-writer-inventory.json").read_text())
    errors = check(ROOT, manifest["sources"])
    print("\n".join(errors) if errors else "PASS: inventoried source and guarded entrypoints match")
    sys.exit(bool(errors))
