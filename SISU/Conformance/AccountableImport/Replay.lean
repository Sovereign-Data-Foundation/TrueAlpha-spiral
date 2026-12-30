import AccountableImportLifecycle
namespace TAS.AccountableImport
private def member (a : Anchor) : (xs : List Anchor) → Decidable (a ∈ xs)
  | [] => isFalse (fun h => nomatch h)
  | b :: bs =>
    if h : a = b then isTrue (h ▸ List.Mem.head _)
    else match member a bs with
      | isTrue p => isTrue (.tail _ p)
      | isFalse n => isFalse (fun m => by
        cases m with
        | head => exact h rfl
        | tail _ p => exact n p)

local instance (priority := high) (a : Anchor) (xs : List Anchor) :
    Decidable (a ∈ xs) := member a xs

def advance (s : State) (e : Event) : Option State :=
  let log := s.lineage ++ [e]
  match e with
  | .admit a =>
    if s.halted = none ∧ countAdmit s.lineage a = 0 ∧ a ∉ s.pending then
      some ⟨log, a :: s.pending, none⟩ else none
  | .complete a | .refuse a _ =>
    if s.halted = none ∧ a ∈ s.pending ∧ countAdmit s.lineage a = 1 ∧
        countTerminal s.lineage a = 0 then
      some ⟨log, s.pending.erase a, none⟩ else none
  | .quarantine a _ =>
    if s.halted = none ∧ a ∈ s.pending ∧ countAdmit s.lineage a = 1 ∧
        countTerminal s.lineage a = 0 then
      some ⟨log, s.pending.erase a, some a⟩ else none
  | .reconcile a =>
    if s.halted = some a then some ⟨log, s.pending, none⟩ else none

private theorem chosen {P : Prop} [Decidable P] {u t : State}
    (h : (if P then some u else none) = some t) : P ∧ u = t := by
  by_cases hp : P
  · rw [if_pos hp] at h
    cases h
    exact ⟨hp, rfl⟩
  · rw [if_neg hp] at h
    cases h

theorem advance_iff {s t : State} {e : Event} :
    advance s e = some t ↔ ImportStep s e t := by
  constructor
  · intro h
    cases e <;> dsimp only [advance] at h
    all_goals
      obtain ⟨guard, rfl⟩ := chosen h
      first
      | exact ImportStep.admit guard.1 guard.2.1 guard.2.2
      | exact ImportStep.reconcile guard
      | (constructor <;> first | exact guard.1 | exact guard.2.1 | exact guard.2.2.1 | exact guard.2.2.2)
  · intro st
    cases st <;> dsimp only [advance] <;> rw [if_pos] <;>
      first | assumption | (repeat' first | assumption | constructor)

theorem reject_iff {s : State} {e : Event} :
    advance s e = none ↔ ¬ ∃ t, ImportStep s e t := by
  constructor
  · rintro h ⟨t, st⟩
    have eq := advance_iff.mpr st
    rw [h] at eq
    contradiction
  · intro h
    cases eq : advance s e with
    | none => rfl
    | some t => exact False.elim (h ⟨t, advance_iff.mp eq⟩)

def replay (s : State) : List Event → State × Option Event
  | [] => (s, none)
  | e :: es =>
    match advance s e with
    | some t => replay t es
    | none => (s, some e)

inductive Trace : State → List Event → State → Prop where
  | nil (s) : Trace s [] s
  | cons {s t u e es} : ImportStep s e t → Trace t es u → Trace s (e :: es) u

theorem replay_iff {s t : State} {es : List Event} :
    replay s es = (t, none) ↔ Trace s es t := by
  constructor
  · induction es generalizing s with
    | nil =>
      intro h
      change (s, (none : Option Event)) = (t, none) at h
      cases h
      exact .nil _
    | cons e es ih =>
      rw [replay]
      cases eq : advance s e with
      | none => intro h; cases h
      | some u => intro h; exact .cons (advance_iff.mp eq) (ih h)
  · intro path
    induction path with
    | nil => rfl
    | cons st _ ih => rw [replay, advance_iff.mpr st]; exact ih

theorem first_failure {s t : State} {es : List Event} {e : Event} :
    replay s es = (t, some e) ↔
    ∃ pre post, es = pre ++ e :: post ∧ Trace s pre t ∧ ¬ ∃ u, ImportStep t e u := by
  constructor
  · induction es generalizing s with
    | nil => intro h; cases h
    | cons x xs ih =>
      rw [replay]
      cases eq : advance s x with
      | none =>
        intro h
        cases h
        exact ⟨[], xs, rfl, .nil _, reject_iff.mp eq⟩
      | some u =>
        intro h
        obtain ⟨p,q,hp,tr,bad⟩ := ih h
        exact ⟨x::p,q,congrArg (List.cons x) hp,.cons (advance_iff.mp eq) tr,bad⟩
  · rintro ⟨p,q,rfl,tr,bad⟩
    induction tr with
    | nil => change replay _ (e :: q) = _; rw [replay, reject_iff.mpr bad]
    | cons st _ ih =>
      rw [List.cons_append, replay, advance_iff.mpr st]
      exact ih bad

private theorem right_nil (l : List Event) : l ++ [] = l := by
  induction l with
  | nil => rfl
  | cons x _ ih => exact congrArg (List.cons x) ih

private theorem regroup (l : List Event) (e : Event) (r : List Event) :
    (l ++ [e]) ++ r = l ++ (e :: r) := by
  induction l with
  | nil => rfl
  | cons x _ ih => exact congrArg (List.cons x) ih

theorem trace_lineage {s t : State} {es : List Event} (tr : Trace s es t) :
    t.lineage = s.lineage ++ es := by
  induction tr with
  | nil => exact (right_nil _).symm
  | cons st _ ih =>
    rw [ih]
    cases st <;> exact regroup _ _ _

#print axioms trace_lineage
#print axioms advance_iff
#print axioms reject_iff
#print axioms replay_iff
#print axioms first_failure
end TAS.AccountableImport
#print axioms TAS.AccountableImport.advance
