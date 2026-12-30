import Replay
open TAS.AccountableImport

def decode (wire : String) : Option Event := do
  let [tag, value] := wire.splitOn ":" | none
  let a ← value.toNat?
  match tag with
  | "admit" => some (.admit a)
  | "complete" => some (.complete a)
  | "reconcile" => some (.reconcile a)
  | "dynamicImportDetected" => some (.refuse a .dynamicImportDetected)
  | "nonCanonicalPreimage" => some (.refuse a .nonCanonicalPreimage)
  | "untrustedAuthorityKey" => some (.refuse a .untrustedAuthorityKey)
  | "replayOrNonceMismatch" => some (.refuse a .replayOrNonceMismatch)
  | "workerFaultIsolated" => some (.quarantine a .workerFaultIsolated)
  | "digestMismatchPostBuild" => some (.quarantine a .digestMismatchPostBuild)
  | "indeterminateOutcome" => some (.quarantine a .indeterminateOutcome)
  | _ => none

def diagnostic (s : State) : Option Event → String
  | none => "ok"
  | some (.reconcile _) => "latch_mismatch"
  | some e => if s.halted.isSome then "halted" else
      match e with
      | .admit _ => "spent"
      | _ => "not_pending"

def main : IO UInt32 := do
  let input ← (← IO.getStdin).getLine
  let raw := input.trim
  let tokens := if raw.isEmpty then [] else raw.splitOn " "
  let some es := tokens.mapM decode | return 2
  let (s, bad) := replay {} es
  let halt := (s.halted.map toString).getD "-"
  IO.println (String.intercalate " " ([diagnostic s bad, toString s.lineage.length, halt] ++
    s.pending.map toString))
  return 0
