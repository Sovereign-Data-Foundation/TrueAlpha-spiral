"""Replay the lineage, phase and halt projection of SISU.AccountableStep."""
from __future__ import annotations
from dataclasses import dataclass, field
from enum import StrEnum
from types import MappingProxyType
from typing import Callable, Mapping
import json


class AnchorPhase(StrEnum):
    FRESH = "fresh"
    ADMITTED = "admitted"
    UNCERTAIN = "uncertain"
    CONSUMED = "consumed"


class EventKind(StrEnum):
    ADMIT = "admit"
    REFUSE = "refuse"
    COMPLETE = "complete"
    UNCERTAIN = "uncertain"
    RECOVERY = "recovery"


@dataclass(frozen=True, slots=True)
class AnchorRecord:
    phase: AnchorPhase = AnchorPhase.FRESH
    gate: str | None = None


@dataclass(frozen=True, slots=True)
class LifecycleEvent:
    kind: EventKind
    anchor: str
    gate: str | None = None
    witness: str | None = None
    observed: str | None = None


@dataclass(frozen=True, slots=True)
class Refusal:
    index: int
    event: LifecycleEvent | None
    code: str
    reason: str


@dataclass(frozen=True, slots=True)
class AccountableState:
    lineage: tuple[LifecycleEvent, ...] = ()
    phases: Mapping[str, AnchorRecord] = field(default_factory=dict)
    halt: str | None = None

    def __post_init__(self):
        object.__setattr__(self, "phases", MappingProxyType(dict(self.phases)))

    def phase_of(self, anchor):
        return self.phases.get(anchor, AnchorRecord())


@dataclass(frozen=True, slots=True)
class ReplayResult:
    ok: bool  # Valid prefix, never an execution grant
    state: AccountableState
    refusal: Refusal | None = None

    @property
    def settled(self):
        return self.ok and self.state.halt is None and all(
            r.phase is AnchorPhase.CONSUMED for r in self.state.phases.values())


AdmitGateFn = Callable[[str], str | None]
ValidCompletionFn = ValidRecoveryFn = Callable[[str, str, str], bool]
P, K = AnchorPhase, EventKind
FIELDS = {K.ADMIT: "gate", K.COMPLETE: "witness", K.RECOVERY: "observed",
          K.REFUSE: None, K.UNCERTAIN: None}


def parse_event(raw):
    if type(raw) is not dict or any(type(k) is not str for k in raw):
        raise ValueError("expected object with string keys")
    if any(type(v) is not str or not v for v in raw.values()):
        raise ValueError("fields must be nonempty strings")
    for v in raw.values():
        v.encode("utf-8")
    kind = K(raw.get("kind"))
    extra = FIELDS[kind]
    if set(raw) != ({"kind", "anchor"} | ({extra} if extra else set())):
        raise ValueError("missing or unexpected field")
    return LifecycleEvent(kind, raw["anchor"], **({extra: raw[extra]} if extra else {}))


def check_invariant(state):
    admissions, terminals = {}, {}
    for e in state.lineage:
        if e.kind is K.ADMIT:
            admissions.setdefault(e.anchor, []).append(e.gate)
        elif e.kind in (K.COMPLETE, K.RECOVERY):
            terminals[e.anchor] = terminals.get(e.anchor, 0) + 1
    for a in sorted(set(state.phases) | admissions.keys() | terminals.keys()):
        r = state.phase_of(a)
        gates, count = admissions.get(a, []), terminals.get(a, 0)
        if r.phase is P.FRESH:
            valid = not gates and not count
        elif r.phase is P.CONSUMED:
            valid = len(gates) == count == 1
        else:
            valid = (r.phase is P.ADMITTED or r.phase is P.UNCERTAIN) and gates == [r.gate] and not count
        if not valid:
            return f"phase mismatch for {a!r}"
    if state.halt is not None and state.phase_of(state.halt).phase is not P.UNCERTAIN:
        return "halt without uncertain phase"
    return None


def step_accountable(state, event, index, admit_gate, valid_completion, valid_recovery):
    """Internal step on a parsed event and a state reached by verify_log."""
    def reject(code, reason):
        return state, Refusal(index, event, code, reason)

    if type(event) is not LifecycleEvent or type(event.kind) is not K:
        return reject("MALFORMED_EVENT", "unknown event")
    try:
        parse_event({"kind": event.kind.value, "anchor": event.anchor, **{
            k: getattr(event, k) for k in ("gate", "witness", "observed")
            if getattr(event, k) is not None}})
    except ValueError as exc:
        return reject("MALFORMED_EVENT", str(exc))
    a, k, halt = event.anchor, event.kind, state.halt
    r = state.phase_of(a)
    phases = dict(state.phases)
    if halt is not None and k not in (K.REFUSE, K.RECOVERY):
        return reject("HALTED", f"unresolved anchor {halt!r}")
    try:
        if k is K.ADMIT or k is K.REFUSE:
            if k is K.ADMIT and r.phase is not P.FRESH:
                return reject("DUPLICATE_OR_REUSED_ANCHOR", r.phase.value)
            gate = admit_gate(a)
            if gate is not None and (type(gate) is not str or not gate):
                return reject("INVALID_GATE_RESULT", "expected nonempty str or None")
            if k is K.REFUSE:
                if gate is not None:
                    return reject("UNEXPECTED_REFUSE", "gate available")
            elif gate != event.gate:
                return reject("GATE_MISMATCH", "gate rejected")
            else:
                phases[a] = AnchorRecord(P.ADMITTED, gate)
        elif k is K.RECOVERY:
            if halt != a:
                return reject("WRONG_HALT_ANCHOR", f"halt is {halt!r}")
            if r.phase is not P.UNCERTAIN or r.gate is None:
                return reject("NOT_UNCERTAIN", "missing uncertain gate")
            if valid_recovery(a, r.gate, event.observed) is not True:
                return reject("INVALID_RECOVERY_WITNESS", "observation rejected")
            phases[a], halt = AnchorRecord(P.CONSUMED), None
        else:
            if r.phase is not P.ADMITTED or r.gate is None:
                return reject("NOT_ADMITTED", r.phase.value)
            if k is K.UNCERTAIN:
                phases[a], halt = AnchorRecord(P.UNCERTAIN, r.gate), a
            elif valid_completion(a, r.gate, event.witness) is not True:
                return reject("INVALID_COMPLETION_WITNESS", "witness rejected")
            else:
                phases[a] = AnchorRecord(P.CONSUMED)
    except Exception as exc:
        return reject("VALIDATOR_ERROR", type(exc).__name__)
    nxt = AccountableState(state.lineage + (event,), phases, halt)
    error = check_invariant(nxt)
    return reject("INVARIANT_VIOLATION", error) if error else (nxt, None)


def verify_log(raw_events, admit_gate, valid_completion, valid_recovery):
    state = AccountableState()
    if type(raw_events) is not list:
        return ReplayResult(False, state, Refusal(0, None, "INVALID_LOG", "expected list"))
    snapshot = tuple(e.copy() if type(e) is dict else e for e in raw_events)
    for i, raw in enumerate(snapshot):
        try:
            event = parse_event(raw)
        except ValueError as exc:
            return ReplayResult(False, state, Refusal(i, None, "MALFORMED_EVENT", str(exc)))
        state, failure = step_accountable(state, event, i, admit_gate, valid_completion, valid_recovery)
        if failure:
            return ReplayResult(False, state, failure)
    return ReplayResult(True, state)


def verify_json(text, admit_gate, valid_completion, valid_recovery):
    def reject_constant(token):
        raise ValueError(f"invalid JSON constant: {token}")

    def unique(pairs):
        obj = dict(pairs)
        if len(obj) != len(pairs):
            raise ValueError("duplicate JSON key")
        return obj
    try:
        data = json.loads(text, object_pairs_hook=unique, parse_constant=reject_constant)
    except (ValueError, TypeError, RecursionError) as exc:
        return ReplayResult(False, AccountableState(), Refusal(0, None, "INVALID_JSON", str(exc)))
    return verify_log(data, admit_gate, valid_completion, valid_recovery)
