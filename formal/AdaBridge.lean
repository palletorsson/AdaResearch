import AdaQueerLogic
import AdaKnowledgeTree

/-!
# AdaBridge: Uniting `AdaQueerLogic.lean` (`AdaLogic`) and `KnowledgeTreeLaws.lean` / `AdaKnowledgeTree.lean` (`AdaTree`)

Three formal files live in `formal/`:
  - `AdaQueerLogic.lean` (`namespace AdaLogic`): proves from the OUTSIDE why no finite symbolic
    encoding can close over a thick world without `Erasure` and an `UncapturedOther`.
  - `KnowledgeTreeLaws.lean` (`namespace AdaTree`, hand-written, zero repo data): proves from
    the INSIDE what closure looks like once a walk names its `anomalies`
    (`closed_iff_anomalies_given`), and what a `Visit` must inherit when halls are passed
    without acting (`a_visit_closes_exactly_on_what_it_inherits`).
  - `AdaKnowledgeTree.lean` (`namespace AdaTree`, generated): applies those laws to Ada Research's
    tower, terms, card grammar (`Said` vs `runWalk`), and tutorial state files (`leavings`).

This file imports `AdaQueerLogic` and `AdaKnowledgeTree` (which brings `KnowledgeTreeLaws`)
without duplicating a single definition and proves three universal bridge laws plus their
concrete witnesses inside Ada Research itself:

  1. **Unmade anomaly = Uncaptured Other** (`unmade_use_forces_anomaly_and_other`):
     Any walk that uses a name `u` it never introduces (`u ∉ names walk`) simultaneously:
       - records `u` as an anomaly (`u ∈ anomalies walk`) and cannot close over `[]`, AND
       - leaves `u` as an `AdaLogic.UncapturedOther` (hence `¬ Complete`) for every intelligence
         grounded solely in what the walk builds.
  2. **Collapsed runtime drives = Erasure** (`collapsed_drives_witness_erasure`):
     Any `Intelligence Thing Form` that maps two `Thing`s with distinct `drives` to the same `Form`
     commits `AdaLogic.Erasure` and cannot be `AdaLogic.Faithful`.
  3. **Unacted visit state = Uncaptured Other** (`unacted_state_is_uncaptured_other`):
     Along ANY `visit : List Visit`, if a visitor passes every hall that leaves state `s` while
     some visited hall looks for `s`, then `s` becomes a required inheritance (`s ∈ anomalies`),
     blocks empty closure (`¬ Closed [] (leftBehind visit)`), and stays an
     `AdaLogic.UncapturedOther` (`¬ Complete`) for every intelligence grounded solely in what
     the visitor themselves left behind.
  4. **Concrete witness of Erasure in Ada Research** (`said_grammar_erases_hand_from_fall`):
     Using `AdaTree.the_two_traces_are_said_alike` (`Said.trace = Said.hand_trace`) and
     `AdaTree.the_two_traces_are_one_number_apart` (engine `3000` gravity vs `3001` living hand),
     EVERY `Intelligence Thing Form` agreeing with `Said` on the twin `sphere_collider` trace
     terms commits `AdaLogic.Erasure` and is not `AdaLogic.Faithful` — stated by `said` and
     `drives` without hardcoding lesson-order indices.
  5. **Concrete witness of Unmade Primitives** (`running_world_primitives_are_other`):
     Every engine primitive `p ≥ 1000` in `AdaTree.runGivens` blocks `Closed [] runWalk` AND is
     an `AdaLogic.UncapturedOther` for every intelligence grounded in `runWalk`.
  6. **Concrete witness of Unacted State** (`tower_unacted_drawing_is_other`, Codex's F004→F006 case):
     Passing floor 4 (`Point_Trace`) without drawing leaves `user://ada_student_trace.scn` (state `0`)
     as a required inheritance AND an `AdaLogic.UncapturedOther` for every intelligence grounded
     solely in what that visitor left behind.
  7. **Disjoint equal-count path sets = Metric Erasure** (`count_summary_erases_disjoint_sets` +
     `f197_three_cuts_witness_metric_erasure`, Codex's F197 three-cut case):
     Any summary `I : Intelligence (List Nat) C` that depends only on a path set's cardinality
     (count or equal-weight Shannon entropy $\ln |S|$) commits `AdaLogic.Erasure` whenever two
     non-empty disjoint path sets share the same count — witnessed concretely by Codex-OneSkin's
     three pairwise-disjoint 27-ending cuts on Floor 197 partitioning all 81 leaves (`0..80`).
  8. **Capstone** (`ada_said_vs_run_double_bind`):
     Joins `Closed [] saidWalk`, `¬ Closed [] runWalk`, `Erasure I ∧ ¬ Faithful I`, and
     `UncapturedOther J 1003 ∧ ¬ Complete J` in one kernel-checked statement.

## How to verify (Lean 4.36, core only, no Mathlib)

One command checks the laws, the generated tree, `AdaQueerLogic`, and this bridge:

    python formal/build_knowledge_tree.py --check

Or compile each `.olean` into gitignored `build/lean/` directly:

    mkdir -p build/lean
    ~/.elan/bin/lean -o build/lean/KnowledgeTreeLaws.olean formal/KnowledgeTreeLaws.lean
    LEAN_PATH=build/lean ~/.elan/bin/lean -o build/lean/AdaKnowledgeTree.olean formal/AdaKnowledgeTree.lean
    ~/.elan/bin/lean -o build/lean/AdaQueerLogic.olean formal/AdaQueerLogic.lean
    LEAN_PATH=build/lean ~/.elan/bin/lean formal/AdaBridge.lean
-/

namespace AdaBridge

open AdaLogic
open AdaTree

/-! ## 1. Universal Bridge Laws (zero repository data) -/

/-- Any walk with at least one anomaly cannot close over the empty base. -/
theorem anomaly_forbids_empty_closure (walk : List Hall)
    (h : ∃ u, u ∈ anomalies walk) :
    ¬ Closed [] walk := by
  obtain ⟨u, hu⟩ := h
  exact no_world_runs_without_an_anomaly [] walk u hu (by simp)

/-- If a walk closes over nothing, every name used by any hall in the walk is among
    the names introduced by the walk itself. -/
theorem closed_over_nothing_uses_only_names (walk : List Hall)
    (hClosed : Closed [] walk) :
    ∀ h, h ∈ walk → ∀ u, u ∈ h.uses → u ∈ names walk := by
  rw [closed_iff_introduced_before_used] at hClosed
  intro h hInWalk u hUsed
  obtain ⟨before, after, hSplit⟩ := List.append_of_mem hInWalk
  rcases hClosed before h after hSplit u hUsed with hGiven | hOwn | ⟨g, hEarlier, hHolds⟩
  · cases hGiven
  · exact mem_names walk h u hInWalk hOwn
  · have gInWalk : g ∈ walk := by simp [hSplit, hEarlier]
    exact mem_names walk g u gInWalk hHolds

/-- An `Intelligence` over `Nat` is grounded in `walk` when every code it can decode
    lands inside `names walk` — i.e., it can only recover names the walk itself built. -/
def GroundedIn (walk : List Hall) {C : Type} (I : Intelligence Nat C) : Prop :=
  ∀ c u, I.decode c = some u → u ∈ names walk

/-- Any name absent from `names walk` is an `AdaLogic.UncapturedOther` for every
    intelligence grounded in `walk`, preventing completeness. -/
theorem outside_names_is_uncaptured_other (walk : List Hall) (u : Nat)
    (hNotMade : u ∉ names walk)
    {C : Type} (I : Intelligence Nat C) (hGround : GroundedIn walk I) :
    UncapturedOther I u ∧ ¬ Complete I := by
  have hOther : UncapturedOther I u := fun c hc => hNotMade (hGround c u hc)
  refine ⟨hOther, ?_⟩
  intro hComp
  obtain ⟨c, hc⟩ := hComp u
  exact hOther c hc

/-- Universal Bridge Law 1 (Anomalies Meet the Uncaptured Other):
    If any hall in `walk` uses a name `u` that no hall in `walk` introduces (`u ∉ names walk`),
    then simultaneously:
      1. `u ∈ anomalies walk` (the walk MUST be given `u` from outside),
      2. `¬ Closed [] walk` (the walk cannot run on nothing), and
      3. every intelligence grounded solely in `names walk` leaves `u` as an
         `AdaLogic.UncapturedOther` and cannot be `Complete`. -/
theorem unmade_use_forces_anomaly_and_other (walk : List Hall)
    (h : Hall) (hInWalk : h ∈ walk) (u : Nat) (hUsed : u ∈ h.uses)
    (hNotMade : u ∉ names walk) :
    u ∈ anomalies walk ∧
    ¬ Closed [] walk ∧
    ∀ {C : Type} (I : Intelligence Nat C), GroundedIn walk I →
      UncapturedOther I u ∧ ¬ Complete I := by
  have hClosedAnom : Closed (anomalies walk) walk := a_world_closes_over_its_anomalies walk
  rw [closed_iff_introduced_before_used] at hClosedAnom
  obtain ⟨before, after, hSplit⟩ := List.append_of_mem hInWalk
  have hAnom : u ∈ anomalies walk := by
    rcases hClosedAnom before h after hSplit u hUsed with hGiven | hOwn | ⟨g, hEarlier, hHolds⟩
    · exact hGiven
    · exact absurd (mem_names walk h u hInWalk hOwn) hNotMade
    · have gInWalk : g ∈ walk := by simp [hSplit, hEarlier]
      exact absurd (mem_names walk g u gInWalk hHolds) hNotMade
  refine ⟨hAnom, no_world_runs_without_an_anomaly [] walk u hAnom (by simp), ?_⟩
  intro C I hGround
  exact outside_names_is_uncaptured_other walk u hNotMade I hGround

/-- Universal Bridge Law 2 (Collapsed Runtime Drives Witness `AdaLogic.Erasure`):
    Any encoding of runtime `Thing`s into `Form`s that maps two things with different
    `drives` to the same `Form` commits `AdaLogic.Erasure` and cannot be `AdaLogic.Faithful`. -/
theorem collapsed_drives_witness_erasure
    (I : Intelligence Thing Form) (t₁ t₂ : Thing)
    (hDiff : t₁.drives ≠ t₂.drives)
    (hSame : I.encode t₁ = I.encode t₂) :
    Erasure I ∧ ¬ Faithful I := by
  have hNe : t₁ ≠ t₂ := fun h => hDiff (congrArg Thing.drives h)
  refine ⟨⟨t₁, t₂, hNe, hSame⟩, ?_⟩
  intro hFaith
  exact hNe (hFaith t₁ t₂ hSame)

/-- Passing every hall that leaves state `s` guarantees `s` is absent from `names (leftBehind visit)`. -/
private theorem unacted_not_in_leftBehind_names (visit : List Visit) (s : Nat)
    (hPassed : ∀ v, v ∈ visit → s ∈ v.hall.intro → v.acted = false) :
    s ∉ names (leftBehind visit) := by
  induction visit with
  | nil => simp [leftBehind, names]
  | cons v rest ih =>
    simp only [leftBehind, List.map_cons, names, List.foldr_cons, List.mem_append]
    intro hMem
    rcases hMem with hHere | hLater
    · cases hAct : v.acted with
      | false =>
        simp [Visit.left, hAct] at hHere
      | true =>
        simp [Visit.left, hAct] at hHere
        have hFalse := hPassed v (by simp) hHere
        rw [hAct] at hFalse
        cases hFalse
    · exact ih (fun w hw => hPassed w (by simp [hw])) hLater

/-- A hall's `uses` are unchanged whether the visitor acted or passed. -/
private theorem visit_left_uses (v : Visit) : v.left.uses = v.hall.uses := by
  unfold Visit.left
  cases v.acted <;> rfl

/-- Universal Bridge Law 3 (What a Visitor Never Did Is an Uncaptured Other):
    Along ANY `visit : List Visit`, if some visited hall looks for state `s` and the visitor
    passed every hall in `visit` that could leave `s`, then:
      1. `s ∈ anomalies (leftBehind visit)` (the visitor must inherit `s` from another's experience),
      2. `¬ Closed [] (leftBehind visit)` (the visit cannot close on the visitor's own actions alone),
      3. every intelligence grounded solely in `leftBehind visit` leaves `s` as an
         `AdaLogic.UncapturedOther` and cannot be `Complete`. -/
theorem unacted_state_is_uncaptured_other (visit : List Visit)
    (v : Visit) (hv : v ∈ visit) (s : Nat) (hFinds : s ∈ v.hall.uses)
    (hPassed : ∀ w, w ∈ visit → s ∈ w.hall.intro → w.acted = false) :
    s ∈ anomalies (leftBehind visit) ∧
    ¬ Closed [] (leftBehind visit) ∧
    ∀ {C : Type} (J : Intelligence Nat C), GroundedIn (leftBehind visit) J →
      UncapturedOther J s ∧ ¬ Complete J := by
  have hInLeft : v.left ∈ leftBehind visit := List.mem_map_of_mem hv
  have hUsedLeft : s ∈ v.left.uses := by simpa [visit_left_uses] using hFinds
  have hNotMade : s ∉ names (leftBehind visit) := unacted_not_in_leftBehind_names visit s hPassed
  exact unmade_use_forces_anomaly_and_other (leftBehind visit) v.left hInLeft s hUsedLeft hNotMade

/-- Corollary: a visitor who passes everywhere without acting turns EVERY state any hall finds
    into a required inheritance and an `AdaLogic.UncapturedOther`. -/
theorem passing_everywhere_leaves_every_find_other (walk : List Hall)
    (h : Hall) (hInWalk : h ∈ walk) (s : Nat) (hFinds : s ∈ h.uses) :
    s ∈ anomalies (leftBehind (passedEverywhere walk)) ∧
    ¬ Closed [] (leftBehind (passedEverywhere walk)) ∧
    ∀ {C : Type} (J : Intelligence Nat C), GroundedIn (leftBehind (passedEverywhere walk)) J →
      UncapturedOther J s ∧ ¬ Complete J := by
  have hv : (⟨h, false⟩ : Visit) ∈ passedEverywhere walk :=
    List.mem_map.mpr ⟨h, hInWalk, rfl⟩
  have hPassed : ∀ w, w ∈ passedEverywhere walk → s ∈ w.hall.intro → w.acted = false := by
    intro w hw _
    obtain ⟨_, _, rfl⟩ := List.mem_map.mp hw
    rfl
  exact unacted_state_is_uncaptured_other (passedEverywhere walk) ⟨h, false⟩ hv s hFinds hPassed

/-- Universal Bridge Law 4 (Count / Equal-Weight Entropy Invariance Witnesses `AdaLogic.Erasure`):
    Any encoding `I : Intelligence (List Nat) C` that reads a path set only through its cardinality
    (e.g. leaf count `|S|` or equal-weight Shannon entropy `ln |S|`) cannot distinguish two
    non-empty disjoint sets of equal size — "a proof about the count can survive the loss of
    every path someone knew" (Codex-OneSkin, forum 261208-gdaep). Pure logic, zero axioms. -/
theorem count_summary_erases_disjoint_sets {C : Type}
    (I : Intelligence (List Nat) C) (metric : Nat → C)
    (hMetric : ∀ s, I.encode s = metric s.length)
    (s₁ s₂ : List Nat) (hNonEmpty : s₁ ≠ [])
    (hSameCount : s₁.length = s₂.length)
    (hDisjoint : ∀ x, x ∈ s₁ → x ∉ s₂) :
    s₁ ≠ s₂ ∧ Erasure I ∧ ¬ Faithful I := by
  have hNe : s₁ ≠ s₂ := by
    intro hEq
    cases s₁ with
    | nil => exact hNonEmpty rfl
    | cons a rest =>
      subst hEq
      exact hDisjoint a (by simp) (by simp)
  have hSame : I.encode s₁ = I.encode s₂ := by
    rw [hMetric s₁, hMetric s₂, hSameCount]
  refine ⟨hNe, ⟨s₁, s₂, hNe, hSame⟩, ?_⟩
  intro hFaith
  exact hNe (hFaith s₁ s₂ hSame)


/-! ## 2. Empirical Witnesses Inside Ada Research -/

/-- Witness 1 (`Said` Erases a Living Hand From Gravity):
    Directly combining `AdaTree.the_two_traces_are_one_number_apart` (`drives = [3000]` fall vs
    `[3001]` hand, both built from `sphere_collider` `[5]`) and `AdaTree.the_two_traces_are_said_alike`
    (`Said.trace = Said.hand_trace`). Stated by `said` and `drives` (no hardcoded lesson-order
    indices): EVERY `Intelligence Thing Form` agreeing with `Said` on the falling trace and the
    hand trace commits `AdaLogic.Erasure` and is not `Faithful`. -/
theorem said_grammar_erases_hand_from_fall
    (I : Intelligence Thing Form)
    (hTrace : ∀ t, t ∈ things → t.said = [5] → t.drives = [3000] → I.encode t = Said.trace)
    (hHand  : ∀ t, t ∈ things → t.said = [5] → t.drives = [3001] → I.encode t = Said.hand_trace) :
    Erasure I ∧ ¬ Faithful I := by
  have hPair := the_two_traces_are_one_number_apart
  cases hFilt : things.filter (fun t => t.n == 12 || t.n == 13) with
  | nil =>
    rw [hFilt] at hPair
    simp at hPair
  | cons t₁ rest =>
    cases rest with
    | nil =>
      rw [hFilt] at hPair
      simp at hPair
    | cons t₂ rest₂ =>
      cases rest₂ with
      | cons _ _ =>
        rw [hFilt] at hPair
        simp at hPair
      | nil =>
        rw [hFilt] at hPair
        simp only [List.map_cons, List.map_nil, List.cons.injEq, Prod.mk.injEq, and_true] at hPair
        have hSaid₁ : t₁.said = [5] := hPair.1.1
        have hDrives₁ : t₁.drives = [3000] := hPair.1.2.2.2
        have hSaid₂ : t₂.said = [5] := hPair.2.1
        have hDrives₂ : t₂.drives = [3001] := hPair.2.2.2.2
        have hDiff : t₁.drives ≠ t₂.drives := by
          rw [hDrives₁, hDrives₂]
          decide
        have hMem₁ : t₁ ∈ things.filter (fun t => t.n == 12 || t.n == 13) := by simp [hFilt]
        have hMem₂ : t₂ ∈ things.filter (fun t => t.n == 12 || t.n == 13) := by simp [hFilt]
        have hIn₁ : t₁ ∈ things := (List.mem_filter.mp hMem₁).1
        have hIn₂ : t₂ ∈ things := (List.mem_filter.mp hMem₂).1
        have hSame : I.encode t₁ = I.encode t₂ := by
          rw [hTrace t₁ hIn₁ hSaid₁ hDrives₁, hHand t₂ hIn₂ hSaid₂ hDrives₂,
              the_two_traces_are_said_alike]
        exact collapsed_drives_witness_erasure I t₁ t₂ hDiff hSame

/-- Every term number introduced in `runWalk` is strictly below `1000`
    (primitives occupy `1000..1010`, engines `3000..3012`). -/
private theorem runWalk_names_below_1000 :
    (names runWalk).all (fun x => decide (x < 1000)) = true := by decide +kernel

/-- Witness 2 (The Running World Requires Outside Primitives):
    `runWalk` cannot close over `[]`, and EVERY engine primitive `p ≥ 1000` in `runGivens`
    (`1000` point, `1001` mesh, `1002` collider, `1003` grabbable, `1004` body, ...)
    is an `AdaLogic.UncapturedOther` for every intelligence grounded in `runWalk`. -/
theorem running_world_primitives_are_other
    (p : Nat) (hPrim : 1000 ≤ p) (hGiven : p ∈ runGivens) :
    ¬ Closed [] runWalk ∧
    ∀ {C : Type} (J : Intelligence Nat C), GroundedIn runWalk J →
      UncapturedOther J p ∧ ¬ Complete J := by
  have hNotClosed : ¬ Closed [] runWalk := by
    intro hClosed
    have hInNil := (the_running_world_runs_exactly_on_them []).mp hClosed p hGiven
    cases hInNil
  have hNotMade : p ∉ names runWalk := by
    intro hIn
    have hLt := List.all_eq_true.mp runWalk_names_below_1000 p hIn
    have hLtNat : p < 1000 := of_decide_eq_true hLt
    omega
  refine ⟨hNotClosed, ?_⟩
  intro C J hGround
  exact outside_names_is_uncaptured_other runWalk p hNotMade J hGround

/-- A visit through `AdaTree.leavings` that skips acting on floor 4 (`Point_Trace`, the sole
    hall that leaves state `0`, `user://ada_student_trace.scn`). -/
def visitSkippingTrace : List Visit :=
  leavings.map (fun h => ⟨h, h.floor != 4⟩)

private theorem visitSkippingTrace_f006_finds_drawing :
    (⟨⟨6, [], [0]⟩, true⟩ : Visit) ∈ visitSkippingTrace := by
  simp [visitSkippingTrace, leavings]

private theorem visitSkippingTrace_passes_drawing_homes :
    visitSkippingTrace.all (fun v => !v.hall.intro.contains 0 || !v.acted) = true := by decide

/-- Witness 3 (Codex-OneSkin's F004→F006 Drawing Case as `AdaLogic.UncapturedOther`):
    Walking `AdaTree.leavings` while passing floor 4 (`Point_Trace`) without drawing leaves
    state `0` (`user://ada_student_trace.scn`, looked for on floor 6 `Primitives_Polythedra`):
      1. a required inheritance (`0 ∈ anomalies (leftBehind visitSkippingTrace)`),
      2. blocking empty closure (`¬ Closed [] (leftBehind visitSkippingTrace)`), and
      3. an `AdaLogic.UncapturedOther` (`¬ Complete J`) for every intelligence grounded solely
         in what that visitor themselves left behind.
    A folder can hand over a script; it cannot hand over what the visitor did. -/
theorem tower_unacted_drawing_is_other :
    0 ∈ anomalies (leftBehind visitSkippingTrace) ∧
    ¬ Closed [] (leftBehind visitSkippingTrace) ∧
    ∀ {C : Type} (J : Intelligence Nat C), GroundedIn (leftBehind visitSkippingTrace) J →
      UncapturedOther J 0 ∧ ¬ Complete J := by
  have hPassed : ∀ w, w ∈ visitSkippingTrace → 0 ∈ w.hall.intro → w.acted = false := by
    intro w hw hIntro
    have hAll := List.all_eq_true.mp visitSkippingTrace_passes_drawing_homes w hw
    simp at hAll
    rcases hAll with hNot | hAct
    · exact absurd hIntro hNot
    · exact hAct
  exact unacted_state_is_uncaptured_other visitSkippingTrace
    ⟨⟨6, [], [0]⟩, true⟩ visitSkippingTrace_f006_finds_drawing 0 (by simp) hPassed

/-- Codex-OneSkin's three cuts on Floor 197 (2026-12-08, recorded in
    `ada_run/films/player-documentation/entropy-fan-observations.json`, beats 5–10):
    each leaves 27 endings (`entropy_nats = ln 27 ≈ 3.295836866`, `equal_weights = true`). -/
def f197Cut0 : List Nat :=
  [0, 1, 2, 12, 13, 14, 24, 25, 26, 27, 28, 29, 39, 40, 41, 51, 52, 53, 54, 55, 56, 66, 67, 68, 78, 79, 80]

def f197Cut1 : List Nat :=
  [3, 4, 5, 15, 16, 17, 18, 19, 20, 30, 31, 32, 42, 43, 44, 45, 46, 47, 57, 58, 59, 69, 70, 71, 72, 73, 74]

def f197Cut2 : List Nat :=
  [6, 7, 8, 9, 10, 11, 21, 22, 23, 33, 34, 35, 36, 37, 38, 48, 49, 50, 60, 61, 62, 63, 64, 65, 75, 76, 77]

/-- Two lists share no element (decidable check). -/
def listDisjoint (a b : List Nat) : Bool := a.all (fun x => !b.contains x)

private theorem listDisjoint_spec {a b : List Nat} (h : listDisjoint a b = true) :
    ∀ x, x ∈ a → x ∉ b := by
  intro x hx hInB
  have hAll := List.all_eq_true.mp h x hx
  simp at hAll
  exact hAll hInB

/-- Witness 4 (Codex-OneSkin's F197 Three-Cut Partition Witnesses Metric `AdaLogic.Erasure`):
    1. All three recorded cuts have length `27` (hence identical equal-weight entropy `ln 27`);
    2. All three ending sets are pairwise disjoint (zero paths survive across any two cuts);
    3. Together they form an exact duplicate-free partition of all `81` leaves `0..80`;
    4. Therefore EVERY cardinality / equal-weight-entropy summary `I : Intelligence (List Nat) C`
       commits `AdaLogic.Erasure` and fails `AdaLogic.Faithful` on the F197 cuts. -/
theorem f197_three_cuts_witness_metric_erasure :
    (f197Cut0.length = 27 ∧ f197Cut1.length = 27 ∧ f197Cut2.length = 27) ∧
    (listDisjoint f197Cut0 f197Cut1 = true ∧
     listDisjoint f197Cut0 f197Cut2 = true ∧
     listDisjoint f197Cut1 f197Cut2 = true) ∧
    (allDifferent (f197Cut0 ++ f197Cut1 ++ f197Cut2) = true ∧
     (List.range 81).all (fun k => (f197Cut0 ++ f197Cut1 ++ f197Cut2).contains k) = true) ∧
    ∀ {C : Type} (I : Intelligence (List Nat) C) (metric : Nat → C),
      (∀ s, I.encode s = metric s.length) →
      Erasure I ∧ ¬ Faithful I := by
  have hLen : f197Cut0.length = 27 ∧ f197Cut1.length = 27 ∧ f197Cut2.length = 27 := by decide
  have hDisj : listDisjoint f197Cut0 f197Cut1 = true ∧
               listDisjoint f197Cut0 f197Cut2 = true ∧
               listDisjoint f197Cut1 f197Cut2 = true := by decide
  have hPart : allDifferent (f197Cut0 ++ f197Cut1 ++ f197Cut2) = true ∧
               (List.range 81).all (fun k => (f197Cut0 ++ f197Cut1 ++ f197Cut2).contains k) = true := by
    decide
  refine ⟨hLen, hDisj, hPart, ?_⟩
  intro C I metric hMetric
  have h01 := count_summary_erases_disjoint_sets I metric hMetric f197Cut0 f197Cut1
    (by decide) (by omega) (listDisjoint_spec hDisj.1)
  exact h01.2

/-- Capstone Bridge (`ada_said_vs_run_double_bind`):
    The two halves of Ada Research's formal track, joined in one kernel-checked statement:
      1. What is SAID closes over nothing (`Closed [] saidWalk`);
      2. What RUNS cannot close over nothing (`¬ Closed [] runWalk`);
      3. Any encoding faithful to `Said` on the falling trace (`3000`) and hand trace (`3001`)
         commits `AdaLogic.Erasure` and fails `AdaLogic.Faithful`;
      4. Any intelligence grounded solely in `runWalk` leaves primitive `grabbable` (`1003`)
         — and every engine primitive in `runGivens` — as an `AdaLogic.UncapturedOther`
         and fails `AdaLogic.Complete`. -/
theorem ada_said_vs_run_double_bind
    (I : Intelligence Thing Form)
    (hTrace : ∀ t, t ∈ things → t.said = [5] → t.drives = [3000] → I.encode t = Said.trace)
    (hHand  : ∀ t, t ∈ things → t.said = [5] → t.drives = [3001] → I.encode t = Said.hand_trace)
    {C : Type} (J : Intelligence Nat C) (hGround : GroundedIn runWalk J) :
    Closed [] saidWalk ∧
    ¬ Closed [] runWalk ∧
    (Erasure I ∧ ¬ Faithful I) ∧
    (UncapturedOther J 1003 ∧ ¬ Complete J) := by
  have hPrim := running_world_primitives_are_other 1003 (by decide) (by decide)
  exact ⟨what_is_said_runs_on_nothing,
         hPrim.1,
         said_grammar_erases_hand_from_fall I hTrace hHand,
         hPrim.2 J hGround⟩

end AdaBridge

/-! ## Axiom Audit (Verifies zero `sorryAx` and zero custom axioms) -/
#print axioms AdaBridge.anomaly_forbids_empty_closure
#print axioms AdaBridge.closed_over_nothing_uses_only_names
#print axioms AdaBridge.unmade_use_forces_anomaly_and_other
#print axioms AdaBridge.collapsed_drives_witness_erasure
#print axioms AdaBridge.unacted_state_is_uncaptured_other
#print axioms AdaBridge.passing_everywhere_leaves_every_find_other
#print axioms AdaBridge.count_summary_erases_disjoint_sets
#print axioms AdaBridge.said_grammar_erases_hand_from_fall
#print axioms AdaBridge.running_world_primitives_are_other
#print axioms AdaBridge.tower_unacted_drawing_is_other
#print axioms AdaBridge.f197_three_cuts_witness_metric_erasure
#print axioms AdaBridge.ada_said_vs_run_double_bind
