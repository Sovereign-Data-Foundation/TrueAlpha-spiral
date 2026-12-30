namespace TAS.AccountableImport
abbrev Anchor := Nat
inductive RefusalReason where
  | dynamicImportDetected | nonCanonicalPreimage | untrustedAuthorityKey | replayOrNonceMismatch
  deriving DecidableEq, Repr
inductive QuarantineReason where
  | workerFaultIsolated | digestMismatchPostBuild | indeterminateOutcome
  deriving DecidableEq, Repr
inductive Event where
  | admit (a : Anchor)
  | complete (a : Anchor)
  | refuse (a : Anchor) (r : RefusalReason)
  | quarantine (a : Anchor) (r : QuarantineReason)
  | reconcile (a : Anchor)
  deriving DecidableEq, Repr
structure State where
  lineage : List Event := []
  pending : List Anchor := []
  halted : Option Anchor := none
  deriving Repr

def isAdmit (a : Anchor) : Event → Bool
  | .admit x => x == a
  | _ => false
def countAdmit (xs : List Event) (a : Anchor) := xs.countP (isAdmit a)
def isTerminal (a : Anchor) : Event → Bool
  | .complete x => x == a
  | .refuse x _ => x == a
  | .quarantine x _ => x == a
  | _ => false
def countTerminal (xs : List Event) (a : Anchor) := xs.countP (isTerminal a)
def isComplete (a : Anchor) : Event → Bool
  | .complete x => x == a
  | _ => false
def countComplete (xs : List Event) (a : Anchor) := xs.countP (isComplete a)

inductive ImportStep : State → Event → State → Prop where
  | admit {s : State} {a : Anchor}
      (hNotHalted : s.halted = none)
      (hFresh : countAdmit s.lineage a = 0) (hNotPend : a ∉ s.pending) :
      ImportStep s (.admit a)
        { lineage := s.lineage ++ [.admit a], pending := a :: s.pending, halted := none }
  | complete {s : State} {a : Anchor}
      (hNotHalted : s.halted = none)
      (hPend : a ∈ s.pending) (hAdmitted : countAdmit s.lineage a = 1)
      (hUnused : countTerminal s.lineage a = 0) :
      ImportStep s (.complete a)
        { lineage := s.lineage ++ [.complete a], pending := s.pending.erase a, halted := none }
  | refuse {s : State} {a : Anchor} {r : RefusalReason}
      (hNotHalted : s.halted = none)
      (hPend : a ∈ s.pending) (hAdmitted : countAdmit s.lineage a = 1)
      (hUnused : countTerminal s.lineage a = 0) :
      ImportStep s (.refuse a r)
        { lineage := s.lineage ++ [.refuse a r], pending := s.pending.erase a, halted := none }
  | quarantine {s : State} {a : Anchor} {r : QuarantineReason}
      (hNotHalted : s.halted = none)
      (hPend : a ∈ s.pending) (hAdmitted : countAdmit s.lineage a = 1)
      (hUnused : countTerminal s.lineage a = 0) :
      ImportStep s (.quarantine a r)
        { lineage := s.lineage ++ [.quarantine a r], pending := s.pending.erase a, halted := some a }
  | reconcile {s : State} {a : Anchor}
      (hLatch : s.halted = some a) :
      ImportStep s (.reconcile a)
        { lineage := s.lineage ++ [.reconcile a], pending := s.pending, halted := none }

structure ImportInvariant (s : State) : Prop where
  admitAtMostOne : ∀ a, countAdmit s.lineage a ≤ 1
  terminalAtMostOne : ∀ a, countTerminal s.lineage a ≤ 1
  completeHasAdmit : ∀ a, countComplete s.lineage a ≤ countAdmit s.lineage a
  terminalHasAdmit : ∀ a, countTerminal s.lineage a ≤ countAdmit s.lineage a
  completeHasTerminal : ∀ a, countComplete s.lineage a ≤ countTerminal s.lineage a

-- Direct accumulator proof keeps the axiom report empty.
private theorem snoc (p : Event → Bool) (xs : List Event) (e : Event) (n : Nat) :
    List.countP.go p (xs ++ [e]) n =
    List.countP.go p xs n + (bif p e then 1 else 0) := by
  induction xs generalizing n with
  | nil =>
    change (bif p e then n+1 else n) = n + (bif p e then 1 else 0)
    cases p e <;> rfl
  | cons x xs ih =>
    change (bif p x then List.countP.go p (xs ++ [e]) (n+1) else List.countP.go p (xs ++ [e]) n) =
      (bif p x then List.countP.go p xs (n+1) else List.countP.go p xs n) + _
    cases p x <;> apply ih

private theorem inc (p : Event → Bool) (xs : List Event) (e : Event) :
    (xs ++ [e]).countP p = xs.countP p + (bif p e then 1 else 0) :=
  snoc p xs e 0

theorem init_invariant : ImportInvariant {} :=
  ⟨fun _ => Nat.zero_le _, fun _ => Nat.zero_le _, fun _ => Nat.le_refl 0,
   fun _ => Nat.le_refl 0, fun _ => Nat.le_refl 0⟩

theorem importStep_preserves_invariant {s t : State} {e : Event}
    (inv : ImportInvariant s) (step : ImportStep s e t) : ImportInvariant t := by
  cases step
  case' admit a _ fresh _ => skip
  case' complete a _ _ admitted unused => skip
  case' refuse a r _ _ admitted unused => skip
  case' quarantine a r _ _ admitted unused => skip
  case' reconcile a _ => skip
  all_goals constructor <;> intro x <;>
    have h1 := inv.admitAtMostOne x <;>
    have h2 := inv.terminalHasAdmit x <;>
    have h3 := inv.completeHasTerminal x <;>
    dsimp only [countAdmit, countTerminal, countComplete] at h1 h2 h3 ⊢ <;>
    (repeat rw [inc]) <;> dsimp only [isAdmit, isComplete, isTerminal] <;>
    first
    | assumption
    | exact Nat.le_trans h3 h2
    | exact Nat.le_trans h2 h1
    | exact Nat.le_trans h2 (Nat.le_add_right _ _)
    | exact Nat.le_trans h3 (Nat.le_add_right _ _)
    | exact Nat.le_trans (Nat.le_trans h3 h2) (Nat.le_add_right _ _)
    | exact Nat.add_le_add_right h3 _
    | (cases h : a == x <;> first
        | assumption
        | exact Nat.le_trans h3 h2
        | exact Nat.le_trans h2 h1
        | (have hx := Nat.eq_of_beq_eq_true h; subst x
           first
           | (unfold countAdmit at fresh; rw [fresh]; exact Nat.le_refl _)
           | (unfold countTerminal at unused; rw [unused]; exact Nat.le_refl _)
           | (unfold countTerminal at unused; unfold countAdmit at admitted; rw [unused, admitted]; exact Nat.le_refl _)
           | (unfold countTerminal at unused; unfold countAdmit at admitted; rw [unused] at h3
              rw [Nat.eq_zero_of_le_zero h3, admitted]; exact Nat.le_refl _)))


inductive Steps : State → State → Prop where
  | refl (s) : Steps s s
  | next {s t u e} : Steps s t → ImportStep t e u → Steps s u

theorem reachable {s} (path : Steps {} s) : ImportInvariant s := by
  induction path with
  | refl => exact init_invariant
  | next _ st ih => exact importStep_preserves_invariant ih st

theorem grows {s t} (path : Steps s t) (p : Event → Bool) :
    s.lineage.countP p ≤ t.lineage.countP p := by
  induction path with
  | refl => exact Nat.le_refl _
  | next _ st ih =>
    cases st <;> rw [inc] <;> exact Nat.le_trans ih (Nat.le_add_right _ _)

theorem spent {s t u v a e} (st : ImportStep s e t)
    (terminal : isTerminal a e = true) (path : Steps t u) :
    (¬ ImportStep u (.admit a) v) ∧ (¬ ImportStep u (.complete a) v) := by
  have positive : 1 ≤ countTerminal t.lineage a := by
    unfold countTerminal
    cases st <;> rw [inc, terminal] <;> exact Nat.succ_le_succ (Nat.zero_le _)
  have prior : 1 ≤ countAdmit s.lineage a := by
    cases st <;> dsimp only [isTerminal] at terminal <;> try contradiction
    all_goals
      rename_i admitted _
      have hx := Nat.eq_of_beq_eq_true terminal
      subst a
      exact Nat.le_of_eq admitted.symm
  constructor
  · intro bad
    cases bad with
    | admit _ fresh _ =>
      have h := Nat.le_trans prior (grows (Steps.next (Steps.refl s) st) (isAdmit a))
      have z := Nat.le_trans h (grows path (isAdmit a))
      unfold countAdmit at fresh
      rw [fresh] at z
      exact Nat.not_succ_le_zero 0 z
  · intro bad
    cases bad with
    | complete _ _ _ unused =>
      have z := Nat.le_trans positive (grows path (isTerminal a))
      unfold countTerminal at unused
      rw [unused] at z
      exact Nat.not_succ_le_zero 0 z

theorem latch {s t a e} (halt : s.halted = some a) (st : ImportStep s e t) :
    e = .reconcile a := by
  cases st <;> rw [halt] at * <;> try contradiction
  rename_i same
  exact congrArg Event.reconcile (Option.some.inj same).symm

#print axioms init_invariant
#print axioms importStep_preserves_invariant
#print axioms reachable
#print axioms spent
#print axioms latch
end TAS.AccountableImport
