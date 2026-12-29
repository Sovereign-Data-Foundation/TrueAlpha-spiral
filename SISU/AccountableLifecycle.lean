/- Lean 4.11.0, implicit Init only. Validators are parameters.
   Counts bound ledger events. No external effects or durability are modeled. -/
namespace SISU.Reaction

inductive AnchorPhase (G : Type) where
  | fresh
  | admitted (gate : G)
  | uncertain (gate : G)
  | consumed
  deriving DecidableEq, Repr

inductive Event (A G W O : Type) where
  | admit (anchor : A) (gate : G)
  | refuse (anchor : A)
  | undetermined (anchor : A)
  | complete (anchor : A) (witness : W)
  | uncertain (anchor : A)
  | recovery (anchor : A) (observed : O)
  deriving DecidableEq, Repr

structure AccountableState (S A G W O : Type) where
  operational : S
  lineage : List (Event A G W O)
  phase : A → AnchorPhase G
  halt : Option A

variable {S A G W O : Type} [DecidableEq A]

def isAdmitOf (a : A) : Event A G W O → Bool
  | .admit b _ => decide (b = a)
  | _ => false

def isTerminalOf (a : A) : Event A G W O → Bool
  | .complete b _ | .recovery b _ => decide (b = a)
  | _ => false

def updatePhase (f : A → AnchorPhase G) (target : A) (next : AnchorPhase G) :=
  fun a => if a = target then next else f a

local notation "St" => AccountableState S A G W O
variable (applyOp : S → S) (applyObserved : S → O → S)
  (admitGate : A → Option G) (validCompletion : A → G → W → Prop)
  (validRecovery : A → G → O → Prop)

inductive AccountableStep (applyOp : S → S) (applyObserved : S → O → S)
    (admitGate : A → Option G) (validCompletion : A → G → W → Prop)
    (validRecovery : A → G → O → Prop) : St → St → Prop where
  | admitNotStarted (s : St) (a : A) (g : G)
      (hRun : s.halt = none) (hFresh : s.phase a = .fresh)
      (hGate : admitGate a = some g) :
      AccountableStep applyOp applyObserved admitGate validCompletion validRecovery s
        { s with lineage := s.lineage ++ [.admit a g]
                 phase := updatePhase s.phase a (.admitted g) }
  | refuseNotStarted (s : St) (a : A) (hGate : admitGate a = none) :
      AccountableStep applyOp applyObserved admitGate validCompletion validRecovery s
        { s with lineage := s.lineage ++ [.refuse a] }
  | dispatchCompleted (s : St) (a : A) (g : G) (w : W)
      (hRun : s.halt = none) (hAdm : s.phase a = .admitted g)
      (hValid : validCompletion a g w) :
      AccountableStep applyOp applyObserved admitGate validCompletion validRecovery s
        ⟨applyOp s.operational, s.lineage ++ [.complete a w],
          updatePhase s.phase a .consumed, none⟩
  | dispatchUnknown (s : St) (a : A) (g : G)
      (hRun : s.halt = none) (hAdm : s.phase a = .admitted g) :
      AccountableStep applyOp applyObserved admitGate validCompletion validRecovery s
        ⟨s.operational, s.lineage ++ [.uncertain a],
          updatePhase s.phase a (.uncertain g), some a⟩
  | reconcileUnknown (s : St) (a : A) (g : G) (obs : O)
      (hHalt : s.halt = some a) (hUnc : s.phase a = .uncertain g)
      (hValid : validRecovery a g obs) :
      AccountableStep applyOp applyObserved admitGate validCompletion validRecovery s
        ⟨applyObserved s.operational obs, s.lineage ++ [.recovery a obs],
          updatePhase s.phase a .consumed, none⟩

def PhaseSync (xs : List (Event A G W O)) (a : A) : AnchorPhase G → Prop
  | .fresh => xs.countP (isAdmitOf a) = 0 ∧ xs.countP (isTerminalOf a) = 0
  | .admitted g | .uncertain g =>
    xs.countP (isAdmitOf a) = 1 ∧ .admit a g ∈ xs ∧ xs.countP (isTerminalOf a) = 0
  | .consumed => xs.countP (isAdmitOf a) = 1 ∧ xs.countP (isTerminalOf a) = 1

structure OneAdmissionOneConsequence (s : St) : Prop where
  phaseSync : ∀ a, PhaseSync s.lineage a (s.phase a)
  haltBound : ∀ a, s.halt = some a → ∃ g, s.phase a = .uncertain g

theorem oneAdmissionOneConsequence_init (s0 : S) :
    OneAdmissionOneConsequence (⟨s0, [], fun _ => .fresh, none⟩ : St) :=
  ⟨fun _ => ⟨rfl,rfl⟩, fun _ h => by cases h⟩

private theorem snoc {α : Type} (p : α → Bool) (xs : List α) (e : α) :
    (xs ++ [e]).countP p = xs.countP p + (if p e then 1 else 0) := by
  suffices aux : ∀ n, List.countP.go p (xs ++ [e]) n =
      List.countP.go p xs n + (if p e then 1 else 0) from aux 0
  induction xs with
  | nil =>
    intro n
    rw [List.nil_append, List.countP.go, List.countP.go]
    cases p e <;> rfl
  | cons x xs ih =>
    intro n
    rw [List.cons_append, List.countP.go, List.countP.go]
    cases p x
    · exact ih n
    · exact ih (n+1)

private theorem lastMem {α : Type} (xs : List α) (e : α) : e ∈ xs ++ [e] := by
  induction xs with
  | nil => exact .head _
  | cons _ _ ih => exact .tail _ ih

private theorem retain {α : Type} {xs : List α} {x : α} (ys : List α) (h : x ∈ xs) :
    x ∈ xs ++ ys := by
  induction h with
  | head => exact .head _
  | tail _ _ ih => exact .tail _ ih

private theorem unchanged {xs : List (Event A G W O)} {x : A} {q : AnchorPhase G}
    (h : PhaseSync xs x q) (e : Event A G W O)
    (ha : isAdmitOf x e = false) (ht : isTerminalOf x e = false) :
    PhaseSync (xs ++ [e]) x q := by
  cases q <;> rw [PhaseSync, snoc, snoc, ha, ht] <;> rw [PhaseSync] at h
  · exact h
  · exact ⟨h.1, retain _ h.2.1, h.2.2⟩
  · exact ⟨h.1, retain _ h.2.1, h.2.2⟩
  · exact h

local notation "Step" => AccountableStep applyOp applyObserved admitGate validCompletion validRecovery
variable {applyOp applyObserved admitGate validCompletion validRecovery}
variable {s t : AccountableState S A G W O}

private theorem same (f : A → AnchorPhase G) (a : A) (q : AnchorPhase G) :
    updatePhase f a q a = q := if_pos rfl

private theorem different (f : A → AnchorPhase G) {a x : A} (q : AnchorPhase G) (h : x ≠ a) :
    updatePhase f a q x = f x := if_neg h

theorem accountableStep_preserves_invariant (inv : OneAdmissionOneConsequence s)
    (step : Step s t) : OneAdmissionOneConsequence t := by
  cases step with
  | refuseNotStarted a _ =>
    exact ⟨fun x => unchanged (inv.phaseSync x) (.refuse a) rfl rfl, inv.haltBound⟩
  | admitNotStarted a g hr hp _ =>
    constructor
    · intro x
      cases (inferInstance : Decidable (x = a)) with
      | isTrue he =>
        subst x
        have h := inv.phaseSync a
        rw [hp] at h
        rw [PhaseSync] at h
        dsimp only
        rw [same]
        simp only [PhaseSync, snoc, h.1, h.2]
        have yes : decide (a = a) = true := decide_eq_true rfl
        rw [show isAdmitOf a (Event.admit a g : Event A G W O) = true from yes]
        exact ⟨rfl, lastMem _ _, rfl⟩
      | isFalse he =>
        dsimp only
        rw [different _ _ he]
        apply unchanged (inv.phaseSync x) <;> first | rfl | exact decide_eq_false (Ne.symm he)
    · intro x hh
      exact nomatch hr.symm.trans hh
  | dispatchCompleted a g w hr hp _ =>
    constructor
    · intro x
      cases (inferInstance : Decidable (x = a)) with
      | isTrue he =>
        subst x
        have h := inv.phaseSync a
        rw [hp] at h
        rw [PhaseSync] at h
        dsimp only
        rw [same]
        simp only [PhaseSync, snoc, h.1, h.2.2]
        have yes : decide (a = a) = true := decide_eq_true rfl
        rw [show isTerminalOf a (Event.complete a w : Event A G W O) = true from yes]
        exact ⟨rfl, rfl⟩
      | isFalse he =>
        dsimp only
        rw [different _ _ he]
        apply unchanged (inv.phaseSync x) <;> first | rfl | exact decide_eq_false (Ne.symm he)
    · intro x hh
      cases hh
  | dispatchUnknown a g hr hp =>
    constructor
    · intro x
      cases (inferInstance : Decidable (x = a)) with
      | isTrue he =>
        subst x
        have h := inv.phaseSync a
        rw [hp] at h
        rw [PhaseSync] at h
        dsimp only
        rw [same]
        exact unchanged (q := .uncertain g) h _ rfl rfl
      | isFalse he =>
        dsimp only
        rw [different _ _ he]
        apply unchanged (inv.phaseSync x) <;> first | rfl | exact decide_eq_false (Ne.symm he)
    · intro x hh
      cases hh
      exact ⟨g, if_pos rfl⟩
  | reconcileUnknown a g obs hr hp _ =>
    constructor
    · intro x
      cases (inferInstance : Decidable (x = a)) with
      | isTrue he =>
        subst x
        have h := inv.phaseSync a
        rw [hp] at h
        rw [PhaseSync] at h
        dsimp only
        rw [same]
        simp only [PhaseSync, snoc, h.1, h.2.2]
        have yes : decide (a = a) = true := decide_eq_true rfl
        rw [show isTerminalOf a (Event.recovery a obs : Event A G W O) = true from yes]
        exact ⟨rfl, rfl⟩
      | isFalse he =>
        dsimp only
        rw [different _ _ he]
        apply unchanged (inv.phaseSync x) <;> first | rfl | exact decide_eq_false (Ne.symm he)
    · intro x hh
      cases hh

inductive AccountableReach (applyOp : S → S) (applyObserved : S → O → S)
    (admitGate : A → Option G) (validCompletion : A → G → W → Prop)
    (validRecovery : A → G → O → Prop) : St → St → Prop where
  | refl (s : St) :
      AccountableReach applyOp applyObserved admitGate validCompletion validRecovery s s
  | tail {u v z : St} :
      AccountableReach applyOp applyObserved admitGate validCompletion validRecovery u v →
      AccountableStep applyOp applyObserved admitGate validCompletion validRecovery v z →
      AccountableReach applyOp applyObserved admitGate validCompletion validRecovery u z

theorem accountableReach_preserves_invariant (inv : OneAdmissionOneConsequence s)
    (reach : AccountableReach applyOp applyObserved admitGate validCompletion validRecovery s t) :
    OneAdmissionOneConsequence t := by
  induction reach with
  | refl => exact inv
  | tail _ step ih => exact accountableStep_preserves_invariant ih step

theorem admission_before_append {E G : Type} {xs : List E}
    {admit : G → E} (h : ∃ g, admit g ∈ xs) :
    ∃ g i, ∃ hi : i < xs.length, xs[i]'hi = admit g := by
  obtain ⟨g, hg⟩ := h
  exact ⟨g, List.getElem_of_mem hg⟩

theorem complete_requires_unique_prior_unconsumed_admit {a : A} {g : G}
    (inv : OneAdmissionOneConsequence s) (ha : s.phase a = .admitted g) :
    s.lineage.countP (isAdmitOf a) = 1 ∧
    (∃ g' i, ∃ hi : i < s.lineage.length, s.lineage[i]'hi = .admit a g') ∧
    s.lineage.countP (isTerminalOf a) = 0 := by
  have h := inv.phaseSync a
  rw [ha, PhaseSync] at h
  exact ⟨h.1, admission_before_append (admit := Event.admit a) ⟨g,h.2.1⟩, h.2.2⟩

/-- Necessary conditions for the exact event appended by any legal step. -/
theorem event_guard {e : Event A G W O} (step : Step s t)
    (he : t.lineage = s.lineage ++ [e]) :
    match e with
    | .admit a _ => s.phase a = .fresh
    | .complete a _ => s.halt = none ∧ ∃ g, s.phase a = .admitted g
    | .recovery a _ => s.halt = some a
    | _ => True := by
  cases step <;> have h := List.append_cancel_left he <;>
    have h' := (List.cons.inj h).1 <;> subst e
  · assumption
  · trivial
  · exact ⟨by assumption, _, by assumption⟩
  · trivial
  · assumption

variable {a b : A} {g g' : G} {w : W} {obs : O}

theorem no_duplicate_admission (ha : s.phase a = .admitted g)
    (he : t.lineage = s.lineage ++ [.admit a g']) : ¬ Step s t := by
  intro step
  have hf : s.phase a = .fresh := event_guard step he
  rw [ha] at hf
  cases hf

theorem no_second_completion (hc : s.phase a = .consumed)
    (he : t.lineage = s.lineage ++ [.complete a w]) : ¬ Step s t := by
  intro step
  obtain ⟨_, ha⟩ := (event_guard step he).2
  rw [hc] at ha
  cases ha

theorem no_wrong_recovery (hh : s.halt = some a) (hne : b ≠ a)
    (he : t.lineage = s.lineage ++ [.recovery b obs]) : ¬ Step s t := by
  intro step
  exact hne (Option.some.inj ((event_guard step he).symm.trans hh))

theorem no_completion_while_halted (hh : s.halt = some a)
    (he : t.lineage = s.lineage ++ [.complete b w]) : ¬ Step s t := by
  intro step
  have h := (event_guard step he).1
  rw [hh] at h
  cases h
#print axioms oneAdmissionOneConsequence_init
#print axioms accountableStep_preserves_invariant
#print axioms accountableReach_preserves_invariant
#print axioms admission_before_append
#print axioms complete_requires_unique_prior_unconsumed_admit
#print axioms event_guard
#print axioms no_duplicate_admission
#print axioms no_second_completion
#print axioms no_wrong_recovery
#print axioms no_completion_while_halted
end SISU.Reaction
