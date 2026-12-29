import AccountableLifecycle
open SISU.Reaction
abbrev L := AccountableState Unit String String String String
def gate (a : String) : Option String :=
  if a = "A" ∨ a = "B" then some "gate-1" else none
def comp (a g w : String) := w = "wit:" ++ a ++ ":" ++ g
def recov (a g o : String) := o = "obs:" ++ a ++ ":" ++ g
abbrev Step := AccountableStep (S := Unit) id (fun s _ => s) gate comp recov
def start : L := ⟨(), [], fun _ => .fresh, none⟩

def s0_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s0_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
example (t : L) (h : t.lineage = s0_0.lineage ++ [.admit "A" "gate-1"]) : ¬ Step s0_0 t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, s0_0]
  all_goals subst_vars <;> contradiction

example : s0_0.halt = none := by decide
example : s0_0.phase "A" = .admitted "gate-1" := by decide
example : s0_0.phase "B" = .fresh := by decide
def s1_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s1_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s1_1 : L := ⟨(), s1_0.lineage ++ [.complete "A" "wit:A:gate-1"], updatePhase s1_0.phase "A" (.consumed), none⟩
example : Step s1_0 s1_1 := AccountableStep.dispatchCompleted s1_0 "A" "gate-1" "wit:A:gate-1" (by decide) (by decide) (by rfl)
example (t : L) (h : t.lineage = s1_1.lineage ++ [.complete "A" "wit:A:gate-1"]) : ¬ Step s1_1 t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, s1_0, s1_1]
  all_goals subst_vars <;> contradiction

example : s1_1.halt = none := by decide
example : s1_1.phase "A" = .consumed := by decide
example : s1_1.phase "B" = .fresh := by decide
def s2_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s2_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s2_1 : L := ⟨(), s2_0.lineage ++ [.admit "B" "gate-1"], updatePhase s2_0.phase "B" (.admitted "gate-1"), none⟩
example : Step s2_0 s2_1 := AccountableStep.admitNotStarted s2_0 "B" "gate-1" (by decide) (by decide) (by decide)
def s2_2 : L := ⟨(), s2_1.lineage ++ [.uncertain "A"], updatePhase s2_1.phase "A" (.uncertain "gate-1"), some "A"⟩
example : Step s2_1 s2_2 := AccountableStep.dispatchUnknown s2_1 "A" "gate-1" (by decide) (by decide)
example (t : L) (h : t.lineage = s2_2.lineage ++ [.recovery "B" "obs:B:gate-1"]) : ¬ Step s2_2 t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, s2_0, s2_1, s2_2]
  all_goals subst_vars <;> contradiction

example : s2_2.halt = some "A" := by decide
example : s2_2.phase "A" = .uncertain "gate-1" := by decide
example : s2_2.phase "B" = .admitted "gate-1" := by decide
def s3_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s3_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s3_1 : L := ⟨(), s3_0.lineage ++ [.uncertain "A"], updatePhase s3_0.phase "A" (.uncertain "gate-1"), some "A"⟩
example : Step s3_0 s3_1 := AccountableStep.dispatchUnknown s3_0 "A" "gate-1" (by decide) (by decide)
example (t : L) (h : t.lineage = s3_1.lineage ++ [.complete "A" "wit:A:gate-1"]) : ¬ Step s3_1 t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, s3_0, s3_1]
  all_goals subst_vars <;> contradiction

example : s3_1.halt = some "A" := by decide
example : s3_1.phase "A" = .uncertain "gate-1" := by decide
example : s3_1.phase "B" = .fresh := by decide
def s4_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s4_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s4_1 : L := ⟨(), s4_0.lineage ++ [.uncertain "A"], updatePhase s4_0.phase "A" (.uncertain "gate-1"), some "A"⟩
example : Step s4_0 s4_1 := AccountableStep.dispatchUnknown s4_0 "A" "gate-1" (by decide) (by decide)
def s4_2 : L := ⟨(), s4_1.lineage ++ [.recovery "A" "obs:A:gate-1"], updatePhase s4_1.phase "A" (.consumed), none⟩
example : Step s4_1 s4_2 := AccountableStep.reconcileUnknown s4_1 "A" "gate-1" "obs:A:gate-1" (by decide) (by decide) (by rfl)
example : s4_2.halt = none := by decide
example : s4_2.phase "A" = .consumed := by decide
example : s4_2.phase "B" = .fresh := by decide
def s5_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s5_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s5_1 : L := ⟨(), s5_0.lineage ++ [.complete "A" "wit:A:gate-1"], updatePhase s5_0.phase "A" (.consumed), none⟩
example : Step s5_0 s5_1 := AccountableStep.dispatchCompleted s5_0 "A" "gate-1" "wit:A:gate-1" (by decide) (by decide) (by rfl)
example : s5_1.halt = none := by decide
example : s5_1.phase "A" = .consumed := by decide
example : s5_1.phase "B" = .fresh := by decide
def s6_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s6_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
example : s6_0.halt = none := by decide
example : s6_0.phase "A" = .admitted "gate-1" := by decide
example : s6_0.phase "B" = .fresh := by decide
def s7_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s7_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s7_1 : L := ⟨(), s7_0.lineage ++ [.uncertain "A"], updatePhase s7_0.phase "A" (.uncertain "gate-1"), some "A"⟩
example : Step s7_0 s7_1 := AccountableStep.dispatchUnknown s7_0 "A" "gate-1" (by decide) (by decide)
example : s7_1.halt = some "A" := by decide
example : s7_1.phase "A" = .uncertain "gate-1" := by decide
example : s7_1.phase "B" = .fresh := by decide
def s8_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s8_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s8_1 : L := ⟨(), s8_0.lineage ++ [.uncertain "A"], updatePhase s8_0.phase "A" (.uncertain "gate-1"), some "A"⟩
example : Step s8_0 s8_1 := AccountableStep.dispatchUnknown s8_0 "A" "gate-1" (by decide) (by decide)
def s8_2 : L := ⟨(), s8_1.lineage ++ [.refuse "X"], s8_1.phase, s8_1.halt⟩
example : Step s8_1 s8_2 := AccountableStep.refuseNotStarted s8_1 "X" (by decide)
example : s8_2.halt = some "A" := by decide
example : s8_2.phase "A" = .uncertain "gate-1" := by decide
example : s8_2.phase "B" = .fresh := by decide
def s9_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s9_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
example (t : L) (h : t.lineage = s9_0.lineage ++ [.complete "A" "bad"]) : ¬ Step s9_0 t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, s9_0]
  all_goals subst_vars <;> contradiction

example : s9_0.halt = none := by decide
example : s9_0.phase "A" = .admitted "gate-1" := by decide
example : s9_0.phase "B" = .fresh := by decide
def s10_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s10_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s10_1 : L := ⟨(), s10_0.lineage ++ [.uncertain "A"], updatePhase s10_0.phase "A" (.uncertain "gate-1"), some "A"⟩
example : Step s10_0 s10_1 := AccountableStep.dispatchUnknown s10_0 "A" "gate-1" (by decide) (by decide)
example (t : L) (h : t.lineage = s10_1.lineage ++ [.recovery "A" "bad"]) : ¬ Step s10_1 t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, s10_0, s10_1]
  all_goals subst_vars <;> contradiction

example : s10_1.halt = some "A" := by decide
example : s10_1.phase "A" = .uncertain "gate-1" := by decide
example : s10_1.phase "B" = .fresh := by decide
example (t : L) (h : t.lineage = start.lineage ++ [.admit "A" "bad"]) : ¬ Step start t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, id]
  all_goals subst_vars <;> contradiction

example : start.halt = none := by decide
example : start.phase "A" = .fresh := by decide
example : start.phase "B" = .fresh := by decide
example (t : L) (h : t.lineage = start.lineage ++ [.refuse "A"]) : ¬ Step start t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, id]
  all_goals subst_vars <;> contradiction

example : start.halt = none := by decide
example : start.phase "A" = .fresh := by decide
example : start.phase "B" = .fresh := by decide
def s13_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s13_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s13_1 : L := ⟨(), s13_0.lineage ++ [.uncertain "A"], updatePhase s13_0.phase "A" (.uncertain "gate-1"), some "A"⟩
example : Step s13_0 s13_1 := AccountableStep.dispatchUnknown s13_0 "A" "gate-1" (by decide) (by decide)
def s13_2 : L := ⟨(), s13_1.lineage ++ [.recovery "A" "obs:A:gate-1"], updatePhase s13_1.phase "A" (.consumed), none⟩
example : Step s13_1 s13_2 := AccountableStep.reconcileUnknown s13_1 "A" "gate-1" "obs:A:gate-1" (by decide) (by decide) (by rfl)
example (t : L) (h : t.lineage = s13_2.lineage ++ [.admit "A" "gate-1"]) : ¬ Step s13_2 t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, s13_0, s13_1, s13_2]
  all_goals subst_vars <;> contradiction

example : s13_2.halt = none := by decide
example : s13_2.phase "A" = .consumed := by decide
example : s13_2.phase "B" = .fresh := by decide
def s14_0 : L := ⟨(), start.lineage ++ [.admit "A" "gate-1"], updatePhase start.phase "A" (.admitted "gate-1"), none⟩
example : Step start s14_0 := AccountableStep.admitNotStarted start "A" "gate-1" (by decide) (by decide) (by decide)
def s14_1 : L := ⟨(), s14_0.lineage ++ [.uncertain "A"], updatePhase s14_0.phase "A" (.uncertain "gate-1"), some "A"⟩
example : Step s14_0 s14_1 := AccountableStep.dispatchUnknown s14_0 "A" "gate-1" (by decide) (by decide)
example (t : L) (h : t.lineage = s14_1.lineage ++ [.admit "B" "gate-1"]) : ¬ Step s14_1 t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, s14_0, s14_1]
  all_goals subst_vars <;> contradiction

example : s14_1.halt = some "A" := by decide
example : s14_1.phase "A" = .uncertain "gate-1" := by decide
example : s14_1.phase "B" = .fresh := by decide
example (t : L) (h : t.lineage = start.lineage ++ [.uncertain "A"]) : ¬ Step start t := by
  intro step
  cases step <;> have eq := (List.cons.inj (List.append_cancel_left h)).1 <;> cases eq
  all_goals simp_all [gate, comp, recov, updatePhase, start, id]
  all_goals subst_vars <;> contradiction

example : start.halt = none := by decide
example : start.phase "A" = .fresh := by decide
example : start.phase "B" = .fresh := by decide
