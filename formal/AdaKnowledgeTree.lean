/-!
# Ada Research as a dependent knowledge tree

Written by `formal/build_knowledge_tree.py` from the repository as it stands; do not edit by hand.
Check it: `lean formal/AdaKnowledgeTree.lean` (Lean 4 core only, no Mathlib).

The principle (Palle, 2026-12-08): a thing is introduced and placed before it is used. A world that runs
at all already uses things nothing in it introduced. Those are the GIVENS below.

0. THE LAWS, proved for every walk before any data is read. `closed_iff_introduced_before_used`: the check
   this file runs decides exactly the principle. `a_track_that_keeps_its_sources_closes` and
   `a_closing_track_keeps_the_one_home`: a track is the least walk that closes and contains its hall.
1. THE TOWER. A hall holds the files its tutorial prints, the `class_name` they declare, the files a linked
   shared-code page hands it (12), and the files it says it carries. It uses each carried file as held by
   the hall its text names ("Carried unchanged from [Hall]: `file`", 157 such statements), and whatever its
   printed scripts preload, load or extend that it does not hold. A name is a name in a hall.
2. THE TRACKS. The three university tracks, and for every hall the shortest walk that leads to it, each
   twice: by hand (the student wrote every carried file) and with the study folders (a carried file may
   be taken from a folder under `doc/book/studies/` when the hall's own text names one that holds it).
3. THE CONCEPTS. The introduction table, its declared exceptions, and the works that stand early.
4. THE AUTHORED TREE OF WORKS, checked against its own insertion floors.

214 halls, 713 names, 14 of them given.
-/

namespace AdaTree

/-- One hall: its floor, the names it holds, the names it uses from outside itself. -/
structure Hall where
  floor  : Nat
  intro  : List Nat
  uses   : List Nat

/-- Walk the halls in order, holding what has been introduced so far. `none` when every use was met;
    otherwise the first floor and name where something is used that nothing held has introduced. -/
def firstGap (held : List Nat) : List Hall → Option (Nat × Nat)
  | [] => none
  | h :: rest =>
    match h.uses.find? (fun f => !(h.intro ++ held).contains f) with
    | some f => some (h.floor, f)
    | none => firstGap (h.intro ++ held) rest

/-- A walk closes over its givens when no use comes before its introduction. -/
def Closed (base : List Nat) (walk : List Hall) : Prop := firstGap base walk = none

instance (base : List Nat) (walk : List Hall) : Decidable (Closed base walk) := by
  unfold Closed; infer_instance

/-! ## The laws, before any data -/

/-- If the first hall uses a name it does not itself introduce, no walk that starts there closes over
    nothing. For a world to start, something is already given. -/
theorem a_first_use_forces_a_given (h : Hall) (rest : List Hall) (f : Nat)
    (used : f ∈ h.uses) (notOwn : f ∉ h.intro) : ¬ Closed [] (h :: rest) := by
  unfold Closed firstGap
  cases found : h.uses.find? (fun g => !(h.intro ++ ([] : List Nat)).contains g) with
  | some g => simp
  | none =>
    have none_missing := List.find?_eq_none.mp found f used
    simp [notOwn] at none_missing

/-- The principle, said without any procedure: wherever a hall stands in a walk, each name it uses is given,
    or its own, or held by a hall before it. -/
def IntroducedBeforeUsed (base : List Nat) (walk : List Hall) : Prop :=
  ∀ (before : List Hall) (h : Hall) (after : List Hall), walk = before ++ h :: after →
    ∀ u, u ∈ h.uses → u ∈ base ∨ u ∈ h.intro ∨ ∃ g, g ∈ before ∧ u ∈ g.intro

/-- One step of the walk. -/
theorem closed_cons (base : List Nat) (h : Hall) (rest : List Hall) :
    Closed base (h :: rest) ↔ (∀ u, u ∈ h.uses → u ∈ h.intro ++ base) ∧ Closed (h.intro ++ base) rest := by
  unfold Closed
  rw [firstGap]
  cases found : h.uses.find? (fun f => !(h.intro ++ base).contains f) with
  | some f =>
    have isUsed := List.mem_of_find?_eq_some found
    have notHeld := List.find?_some found
    simp at notHeld
    constructor
    · intro impossible; cases impossible
    · intro both
      have held := both.1 f isUsed
      simp at held
      rcases held with a | b
      · exact absurd a notHeld.1
      · exact absurd b notHeld.2
  | none =>
    have allHeld := List.find?_eq_none.mp found
    simp at allHeld
    constructor
    · intro closed
      refine ⟨fun u used => ?_, closed⟩
      have rest' := allHeld u used
      by_cases own : u ∈ h.intro
      · simp [own]
      · simp [rest' own]
    · intro both
      exact both.2

/-- `firstGap` is a procedure. This says what it decides: a walk closes exactly when the principle holds in it.
    So every `Closed` statement below is a statement of the principle, not only the result of a run. -/
theorem closed_iff_introduced_before_used (walk : List Hall) :
    ∀ base : List Nat, Closed base walk ↔ IntroducedBeforeUsed base walk := by
  induction walk with
  | nil =>
    intro base
    constructor
    · intro _ before h after split
      cases before <;> cases split
    · intro _
      rfl
  | cons a rest ih =>
    intro base
    rw [closed_cons, ih]
    constructor
    · intro both before h after split u used
      cases before with
      | nil =>
        cases split
        have held := both.1 u used
        simp at held
        rcases held with own | given
        · exact Or.inr (Or.inl own)
        · exact Or.inl given
      | cons b before' =>
        cases split
        rcases both.2 before' h after rfl u used with held | own | ⟨g, earlier, holds⟩
        · simp at held
          rcases held with fromFirst | given
          · exact Or.inr (Or.inr ⟨a, by simp, fromFirst⟩)
          · exact Or.inl given
        · exact Or.inr (Or.inl own)
        · exact Or.inr (Or.inr ⟨g, by simp [earlier], holds⟩)
    · intro principle
      constructor
      · intro u used
        rcases principle [] a rest rfl u used with given | own | ⟨g, none, _⟩
        · simp [given]
        · simp [own]
        · cases none
      · intro before h after split u used
        rcases principle (a :: before) h after (by simp [split]) u used with given | own | ⟨g, earlier, holds⟩
        · exact Or.inl (by simp [given])
        · exact Or.inr (Or.inl own)
        · simp at earlier
          rcases earlier with isFirst | inBefore
          · subst isFirst
            exact Or.inl (by simp [holds])
          · exact Or.inr (Or.inr ⟨g, inBefore, holds⟩)

/-- More givens never break a walk. -/
theorem more_givens_never_break_a_walk (base more : List Nat) (walk : List Hall)
    (wider : ∀ x, x ∈ base → x ∈ more) (closed : Closed base walk) : Closed more walk := by
  rw [closed_iff_introduced_before_used] at closed ⊢
  intro before h after split u used
  rcases closed before h after split u used with given | own | earlier
  · exact Or.inl (wider u given)
  · exact Or.inr (Or.inl own)
  · exact Or.inr (Or.inr earlier)

/-- A walk that closes contains, for every name one of its halls uses and neither holds nor is given,
    a hall that holds it. -/
theorem a_closed_walk_holds_what_it_uses (base : List Nat) (walk : List Hall) (closed : Closed base walk)
    (h : Hall) (inWalk : h ∈ walk) (u : Nat) (used : u ∈ h.uses) (notGiven : u ∉ base) (notOwn : u ∉ h.intro) :
    ∃ g, g ∈ walk ∧ u ∈ g.intro := by
  rw [closed_iff_introduced_before_used] at closed
  obtain ⟨before, after, split⟩ := List.append_of_mem inWalk
  rcases closed before h after split u used with given | own | ⟨g, earlier, holds⟩
  · exact absurd given notGiven
  · exact absurd own notOwn
  · exact ⟨g, by simp [split, earlier], holds⟩

/-- The law of the track: keep, with every hall you keep, each hall that holds a name it uses, and the
    shorter walk closes too. -/
theorem a_track_that_keeps_its_sources_closes (base : List Nat) (walk : List Hall) (keep : Hall → Bool)
    (closed : Closed base walk)
    (sources : ∀ h, h ∈ walk → keep h = true → ∀ u, u ∈ h.uses → u ∉ base → u ∉ h.intro →
      ∀ g, g ∈ walk → u ∈ g.intro → keep g = true) :
    Closed base (walk.filter keep) := by
  rw [closed_iff_introduced_before_used] at closed ⊢
  intro before h after split u used
  obtain ⟨l₁, l₂, whole, left, right⟩ := List.filter_eq_append_iff.mp split
  obtain ⟨m₁, m₂, tail, dropped, kept, _⟩ := List.filter_eq_cons_iff.mp right
  have full : walk = (l₁ ++ m₁) ++ h :: m₂ := by simp [whole, tail]
  by_cases given : u ∈ base
  · exact Or.inl given
  by_cases own : u ∈ h.intro
  · exact Or.inr (Or.inl own)
  rcases closed (l₁ ++ m₁) h m₂ full u used with g1 | o1 | ⟨g, earlier, holds⟩
  · exact absurd g1 given
  · exact absurd o1 own
  · have hInWalk : h ∈ walk := by simp [full]
    have gInWalk : g ∈ walk := by
      rw [full]; simp at earlier ⊢; rcases earlier with a | b
      · exact Or.inl a
      · exact Or.inr (Or.inl b)
    have gKept := sources h hInWalk kept u used given own g gInWalk holds
    simp at earlier
    rcases earlier with inLeft | inDropped
    · refine Or.inr (Or.inr ⟨g, ?_, holds⟩)
      rw [← left]
      simp [inLeft, gKept]
    · exact absurd gKept (dropped g inDropped)

/-- No name twice. -/
def allDifferent : List Nat → Bool
  | [] => true
  | a :: rest => !rest.contains a && allDifferent rest

/-- Every name held anywhere in a walk, hall after hall. -/
def names (walk : List Hall) : List Nat := walk.foldr (fun h acc => h.intro ++ acc) []

/-- Names that are all different stay apart when the list is cut in two. -/
theorem allDifferent_append (xs ys : List Nat) (different : allDifferent (xs ++ ys) = true) :
    (∀ x, x ∈ xs → x ∉ ys) ∧ allDifferent ys = true := by
  induction xs with
  | nil => exact ⟨fun _ inNil => (by cases inNil), different⟩
  | cons a rest ih =>
    simp [allDifferent] at different
    obtain ⟨apart, tail⟩ := ih different.2
    refine ⟨fun x inXs => ?_, tail⟩
    simp at inXs
    rcases inXs with isHead | inRest
    · subst isHead; exact different.1.2
    · exact apart x inRest

/-- What a hall of the walk holds is among the names of the walk. -/
theorem mem_names (walk : List Hall) (g : Hall) (u : Nat) (inWalk : g ∈ walk) (holds : u ∈ g.intro) :
    u ∈ names walk := by
  induction walk with
  | nil => cases inWalk
  | cons a rest ih =>
    simp [names] at inWalk ⊢
    rcases inWalk with isHead | inRest
    · subst isHead; exact Or.inl holds
    · exact Or.inr (by simpa [names] using ih inRest)

/-- If all the names of a walk are different, each name has one home. -/
theorem one_home_of_allDifferent (walk : List Hall) (different : allDifferent (names walk) = true) :
    ∀ g g', g ∈ walk → g' ∈ walk → ∀ u, u ∈ g.intro → u ∈ g'.intro → g = g' := by
  induction walk with
  | nil => intro g _ inNil; cases inNil
  | cons a rest ih =>
    have parts := allDifferent_append a.intro (names rest) (by simpa [names] using different)
    intro g g' inWalk inWalk' u holds holds'
    simp at inWalk inWalk'
    rcases inWalk with isHead | inRest <;> rcases inWalk' with isHead' | inRest'
    · rw [isHead, isHead']
    · subst isHead
      exact absurd (mem_names rest g' u inRest' holds') (parts.1 u holds)
    · subst isHead'
      exact absurd (mem_names rest g u inRest holds) (parts.1 u holds')
    · exact ih parts.2 g g' inRest inRest' u holds holds'

/-- When every name has one home, a shorter walk that closes cannot leave that home out. Together with the
    law before it: the track is the least walk that closes and contains its hall. -/
theorem a_closing_track_keeps_the_one_home (base : List Nat) (walk : List Hall) (keep : Hall → Bool)
    (oneHome : ∀ g g', g ∈ walk → g' ∈ walk → ∀ u, u ∈ g.intro → u ∈ g'.intro → g = g')
    (closed : Closed base (walk.filter keep))
    (h : Hall) (inWalk : h ∈ walk) (kept : keep h = true)
    (u : Nat) (used : u ∈ h.uses) (notGiven : u ∉ base) (notOwn : u ∉ h.intro)
    (home : Hall) (homeInWalk : home ∈ walk) (holds : u ∈ home.intro) : keep home = true := by
  have inTrack : h ∈ walk.filter keep := List.mem_filter.mpr ⟨inWalk, kept⟩
  obtain ⟨g, gInTrack, gHolds⟩ :=
    a_closed_walk_holds_what_it_uses base (walk.filter keep) closed h inTrack u used notGiven notOwn
  obtain ⟨gInWalk, gKept⟩ := List.mem_filter.mp gInTrack
  have same := oneHome g home gInWalk homeInWalk u gHolds holds
  rw [← same]; exact gKept

/-- Fewer uses never break a walk: take uses away from its halls, leave what they hold, and it still closes. -/
theorem fewer_uses_never_break_a_walk (walk : List Hall) (lighter : Hall → Hall)
    (sameIntro : ∀ h, (lighter h).intro = h.intro) (fewer : ∀ h u, u ∈ (lighter h).uses → u ∈ h.uses) :
    ∀ base : List Nat, Closed base walk → Closed base (walk.map lighter) := by
  induction walk with
  | nil => intro base closed; exact closed
  | cons a rest ih =>
    intro base closed
    rw [List.map_cons, closed_cons, sameIntro]
    rw [closed_cons] at closed
    exact ⟨fun u used => closed.1 u (fewer a u used), ih (a.intro ++ base) closed.2⟩

/-! ## The givens

ENGINE: classes the first line of a script extends; no hall can print them
    47  Node3D   (first used on floor 0, Point_Zero)
    44  MeshInstance3D   (first used on floor 3, Point_Lines)
    48  RefCounted   (first used on floor 4, Point_Trace)
    45  Node   (first used on floor 37, Color_Paint)
    51  StaticBody3D   (first used on floor 38, Color_Walls)
    46  Node2D   (first used on floor 59, FormFinding_Descent)
    50  SoftBody3D   (first used on floor 139, SoftBodies_Soft_Body_Deformation)
    49  SceneTree   (first used on floor 203, CriticalAlgorithms_Algorithmic_Bias_Visualization)
    42  CharacterBody3D   (first used on floor 213, Primitives_Prefab_Test)

REPOSITORY: reached in the project, printed in no tutorial
    52  XRToolsPickable   (first used on floor 3, Point_Lines)
   564  res://commons/interactables/push_button.tscn   (first used on floor 108, Shader_10_ReactionDiffusion)
   562  res://algorithms/emergentsystems/ecosystemsimulation/ecosystem.gd   (first used on floor 170, SwarmIntelligence_Swarm_Intelligence_Algorithms)
   563  res://commons/audio/rack_templates/RackTemplates.gd   (first used on floor 179, ML_Evolution)

OUTSIDE: named by a path the text does not print (handed out with a lesson folder)
    43  JetBrainsMono-Medium.ttf   (first used on floor 10, Primitives_Profiles)

-/

/-- The givens: every name some hall loads and no hall prints. -/
def givens : List Nat := [47, 52, 44, 48, 43, 45, 51, 46, 564, 50, 562, 563, 49, 42]

def f000 : Hall := ⟨0, [160], [47]⟩  -- Point_Zero
def f001 : Hall := ⟨1, [390], [47]⟩  -- Point_One
def f002 : Hall := ⟨2, [391], [47]⟩  -- Point_Coordinates
def f003 : Hall := ⟨3, [484, 282, 318], [52, 47, 44]⟩  -- Point_Lines
def f004 : Hall := ⟨4, [672, 673, 488, 320], [484, 318, 47, 48]⟩  -- Point_Trace
def f005 : Hall := ⟨5, [276, 189, 493, 321, 674], [484, 318, 673, 47]⟩  -- Point_Triangle_Context
def f006 : Hall := ⟨6, [277, 322, 675, 190], [318, 673, 189, 47]⟩  -- Primitives_Polythedra
def f007 : Hall := ⟨7, [278, 164, 325, 191], [318, 189, 47]⟩  -- Point_Animatedcube
def f008 : Hall := ⟨8, [279, 333, 192], [318, 189, 47]⟩  -- Primitives_Ignorance
def f009 : Hall := ⟨9, [280, 140, 150], [47, 48]⟩  -- Primitives_Columns
def f010 : Hall := ⟨10, [252, 539], [43, 47, 48]⟩  -- Primitives_Profiles
def f011 : Hall := ⟨11, [253, 284, 139], [318, 140, 47]⟩  -- Primitives_Portals
def f012 : Hall := ⟨12, [254, 408, 287, 188, 163], [484, 318, 189, 164, 47]⟩  -- Primitives_Melencolia
def f013 : Hall := ⟨13, [105, 255], [44, 47]⟩  -- Trans_Pre
def f014 : Hall := ⟨14, [256, 106], [105, 47]⟩  -- Trans_Introduction
def f015 : Hall := ⟨15, [257, 107], [105, 47]⟩  -- Trans_Translation
def f016 : Hall := ⟨16, [258, 108], [105, 47]⟩  -- Trans_Rotation
def f017 : Hall := ⟨17, [695, 109], [105, 47]⟩  -- Trans_Carousel
def f018 : Hall := ⟨18, [691, 110], [105, 47]⟩  -- Trans_BooleanTunnel
def f019 : Hall := ⟨19, [570, 111], [105, 47]⟩  -- Trans_RotationArray
def f020 : Hall := ⟨20, [662, 112], [105, 47]⟩  -- Trans_SymmetrySpin
def f021 : Hall := ⟨21, [259, 113], [105, 47]⟩  -- Trans_Scale
def f022 : Hall := ⟨22, [260, 114], [105, 47]⟩  -- Trans_Body
def f023 : Hall := ⟨23, [261, 115], [105, 47]⟩  -- Trans_Pit
def f024 : Hall := ⟨24, [262, 116], [105, 47]⟩  -- Trans_Playground
def f025 : Hall := ⟨25, [554], [47]⟩  -- Logic_Event
def f026 : Hall := ⟨26, [263], [47]⟩  -- Array
def f027 : Hall := ⟨27, [264], [47]⟩  -- Tutorial_3D
def f028 : Hall := ⟨28, [379, 265], [48, 47]⟩  -- Tutorial_Tiling_Floor
def f029 : Hall := ⟨29, [266], [47]⟩  -- Tutorial_Tiling_Walls
def f030 : Hall := ⟨30, [267, 144], [47, 48]⟩  -- Tutorial_Disco
def f031 : Hall := ⟨31, [268], [47]⟩  -- Color_Context_Placed
def f032 : Hall := ⟨32, [269], [47]⟩  -- Color_Flashlight
def f033 : Hall := ⟨33, [270, 485, 319], [47, 52, 44]⟩  -- Color_Nails
def f034 : Hall := ⟨34, [271, 54], [47, 44]⟩  -- Color_Rainbow
def f035 : Hall := ⟨35, [272, 486], [47, 52]⟩  -- Color_Pillar
def f036 : Hall := ⟨36, [273, 371, 221, 157], [47, 48]⟩  -- Color_Grid_Pallet
def f037 : Hall := ⟨37, [274, 123, 158, 487], [47, 44, 45, 52]⟩  -- Color_Paint
def f038 : Hall := ⟨38, [275, 377, 372, 159], [47, 51, 48]⟩  -- Color_Walls
def f039 : Hall := ⟨39, [543], [47]⟩  -- Color_Optics_Glitch
def f040 : Hall := ⟨40, [336], [47]⟩  -- PatternFullSpace
def f041 : Hall := ⟨41, [368], [47]⟩  -- Pattern_Playground
def f042 : Hall := ⟨42, [8, 373, 222, 489], [47, 48, 52]⟩  -- Tutorial_Pattern
def f043 : Hall := ⟨43, [12, 374, 223, 490], [47, 48, 52]⟩  -- Array_Patterns
def f044 : Hall := ⟨44, [17, 13, 375, 224, 491], [47, 48, 52]⟩  -- Symmetry_Seventeen
def f045 : Hall := ⟨45, [233], [47]⟩  -- Pattern_Machines
def f046 : Hall := ⟨46, [20, 376, 225, 492], [47, 48, 52]⟩  -- Pattern_Temple
def f047 : Hall := ⟨47, [656, 203], [48, 47]⟩  -- Cloth_Factory
def f048 : Hall := ⟨48, [2, 697, 637], [47]⟩  -- Vectors_Act1_WhatAVectorIs
def f049 : Hall := ⟨49, [4, 638], []⟩  -- VFM_05_Launch
def f050 : Hall := ⟨50, [7, 639], []⟩  -- VFM_03_Motion
def f051 : Hall := ⟨51, [11, 703, 640], [47]⟩  -- Vectors_Act3_FieldsAndMotion
def f052 : Hall := ⟨52, [16, 178, 641], [47]⟩  -- Vectors_Act4a_KineticForces
def f053 : Hall := ⟨53, [21, 610, 642], [47]⟩  -- Vectors_Act4b_Oscillation
def f054 : Hall := ⟨54, [24, 380, 643], [47]⟩  -- Change_Choreography
def f055 : Hall := ⟨55, [26, 351, 644], [47]⟩  -- VFM_07_Gravity
def f056 : Hall := ⟨56, [31, 658, 645], [47]⟩  -- VFM_09_Legs
def f057 : Hall := ⟨57, [32, 240, 646], [47]⟩  -- VFM_08_Arena
def f058 : Hall := ⟨58, [669, 36, 211, 647], []⟩  -- Vectors_Act5_ForceAsPlace
def f059 : Hall := ⟨59, [172, 171], [46, 47]⟩  -- FormFinding_Descent
def f060 : Hall := ⟨60, [234, 553], [46]⟩  -- FormFinding_Catenary
def f061 : Hall := ⟨61, [611], [46]⟩  -- FormFinding_Relaxation
def f062 : Hall := ⟨62, [244], [46]⟩  -- FormFinding_Equilibrium
def f063 : Hall := ⟨63, [696], [46]⟩  -- FormFinding_Annealing
def f064 : Hall := ⟨64, [117], [46]⟩  -- FormFinding_Forge
def f065 : Hall := ⟨65, [0], [47]⟩  -- WaveFunctions_Intro
def f066 : Hall := ⟨66, [5], [47]⟩  -- WaveFunctions_Pendulum
def f067 : Hall := ⟨67, [9, 494], [47, 52]⟩  -- WaveFunctions_Sine_Space
def f068 : Hall := ⟨68, [10, 495, 323], [47, 52, 44]⟩  -- WaveFunctions_Unit_Circle
def f069 : Hall := ⟨69, [18, 496, 324], [47, 52, 44]⟩  -- WaveFunctions_3D_Wave_Propagation
def f070 : Hall := ⟨70, [19, 497, 326], [47, 52, 44]⟩  -- WaveFunctions_Effect_Sound
def f071 : Hall := ⟨71, [25, 498, 327], [47, 52, 44]⟩  -- Wavefunctions_Bernini
def f072 : Hall := ⟨72, [27, 360, 499, 328], [47, 48, 52, 44]⟩  -- WaveFunctions_John_Cage
def f073 : Hall := ⟨73, [30, 568, 500, 329], [47, 48, 52, 44]⟩  -- WaveFunctions_AirMusic
def f074 : Hall := ⟨74, [34, 330], [47, 44]⟩  -- Wavefunctions_Sky_Stairs
def f075 : Hall := ⟨75, [37, 501, 331], [47, 52, 44]⟩  -- WaveFunctions_TrigWalkingPath
def f076 : Hall := ⟨76, [39, 502, 332], [47, 52, 44]⟩  -- WaveFunctions_Synthesis_Lab
def f077 : Hall := ⟨77, [175], [47]⟩  -- Random_Definition
def f078 : Hall := ⟨78, [127], [47]⟩  -- Random_Entropies
def f079 : Hall := ⟨79, [152], [48]⟩  -- Random_Entropy
def f080 : Hall := ⟨80, [6, 503], [47, 52]⟩  -- Random_Remove
def f081 : Hall := ⟨81, [14, 504], [47, 52]⟩  -- Randomness_10_PRINT_Algorithm
def f082 : Hall := ⟨82, [15, 505], [47, 52]⟩  -- Random_Cubes
def f083 : Hall := ⟨83, [22, 506], [47, 52]⟩  -- Random_Rotate_Random_XYZ
def f084 : Hall := ⟨84, [23, 507, 334], [47, 52, 44]⟩  -- Random_Walk
def f085 : Hall := ⟨85, [28, 508], [47, 52]⟩  -- Random_Gaussian
def f086 : Hall := ⟨86, [29, 509], [47, 52]⟩  -- Random_Mushrooms
def f087 : Hall := ⟨87, [33, 510], [47, 52]⟩  -- Random_Space_Geometry
def f088 : Hall := ⟨88, [35, 511], [47, 52]⟩  -- Randomness_Examples_of_Randomness
def f089 : Hall := ⟨89, [38, 512], [47, 52]⟩  -- Random_Pheromone
def f090 : Hall := ⟨90, [40, 513], [47, 52]⟩  -- Random_Space
def f091 : Hall := ⟨91, [704, 41, 514], [48, 47, 52]⟩  -- Random_Game
def f092 : Hall := ⟨92, [1, 515], [47, 52]⟩  -- Random_Noise_Types
def f093 : Hall := ⟨93, [3, 594, 516], [47, 44, 52]⟩  -- Noise_Columns
def f094 : Hall := ⟨94, [367, 545], [47]⟩  -- Noise_One
def f095 : Hall := ⟨95, [335, 668], [47]⟩  -- Noise_Voxel
def f096 : Hall := ⟨96, [605, 364], [47]⟩  -- Noise_6_Wall
def f097 : Hall := ⟨97, [104, 705], [47]⟩  -- Noise_Inside_Noise
def f098 : Hall := ⟨98, [352, 702], [47]⟩  -- Noise_Cellular
def f099 : Hall := ⟨99, [692, 176], [47]⟩  -- Noise_Box
def f100 : Hall := ⟨100, [578, 576], [47]⟩  -- Noise_Space_10
def f101 : Hall := ⟨101, [693, 694], [47]⟩  -- Noise_Perlin_Simplex
def f102 : Hall := ⟨102, [204], [47]⟩  -- Lab_Path
def f103 : Hall := ⟨103, [137, 595, 392], [47, 52]⟩  -- Shader_01_Shaping
def f104 : Hall := ⟨104, [138, 596, 393], [47, 52]⟩  -- Shader_05_Patterns
def f105 : Hall := ⟨105, [556, 555, 597, 394], [48, 47, 52]⟩  -- Shader_11_QueerRubber
def f106 : Hall := ⟨106, [706, 598, 395], [47, 52]⟩  -- Shader_09_FBM
def f107 : Hall := ⟨107, [548, 599, 396], [47, 52]⟩  -- Shader_12_PinkExtravaganza
def f108 : Hall := ⟨108, [201, 196, 549, 600, 397], [45, 564, 47, 52]⟩  -- Shader_10_ReactionDiffusion
def f109 : Hall := ⟨109, [580, 398], [47, 52]⟩  -- CA_Introduction
def f110 : Hall := ⟨110, [701, 399], [47, 52]⟩  -- CA_ElementaryRules
def f111 : Hall := ⟨111, [239, 400], [47, 52]⟩  -- CA_GameOfLife
def f112 : Hall := ⟨112, [281, 401], [47, 52]⟩  -- CA_BeyondBinary
def f113 : Hall := ⟨113, [535, 402], [47, 52]⟩  -- CA_ExpandingSpace
def f114 : Hall := ⟨114, [197, 186, 403], [48, 47, 52]⟩  -- CA_SoftRules
def f115 : Hall := ⟨115, [538, 151, 404], [48, 47, 52]⟩  -- CA_AgentsCircuits
def f116 : Hall := ⟨116, [370, 174, 405], [48, 47, 52]⟩  -- CA_EdgeOfChaos
def f117 : Hall := ⟨117, [210, 285], [47, 44]⟩  -- Fractal_Recursion
def f118 : Hall := ⟨118, [685, 406, 286], [47, 52, 44]⟩  -- Fractal_RecursiveTrees
def f119 : Hall := ⟨119, [122, 407], [47, 52]⟩  -- Fractal_CantorSet
def f120 : Hall := ⟨120, [245, 409, 288], [47, 52, 44]⟩  -- Fractal_KochSierpinski
def f121 : Hall := ⟨121, [343, 410], [47, 52]⟩  -- Fractal_MengerSponge
def f122 : Hall := ⟨122, [657, 411], [47, 52]⟩  -- Fractal_GoldenSpiral
def f123 : Hall := ⟨123, [546, 412], [47, 52]⟩  -- Fractal_Synthesis
def f124 : Hall := ⟨124, [216, 590, 413, 289], [48, 47, 52, 44]⟩  -- LSystems_Grammar_Lab
def f125 : Hall := ⟨125, [217, 226, 414, 290], [48, 47, 52, 44]⟩  -- LSystems_Growth
def f126 : Hall := ⟨126, [218, 544, 415, 291], [48, 47, 52, 44]⟩  -- LSystems_Grammars_And_Curves
def f127 : Hall := ⟨127, [219, 208, 55, 416], [48, 47, 52]⟩  -- LSystems_Architecture
def f128 : Hall := ⟨128, [607, 153, 220, 417, 292], [48, 47, 52, 44]⟩  -- LSystems_Competition
def f129 : Hall := ⟨129, [173, 337, 418, 293], [48, 47, 52, 44]⟩  -- LSystems_Living
def f130 : Hall := ⟨130, [193, 195, 419], [48, 47, 52]⟩  -- LSystems_Shape_Grammars
def f131 : Hall := ⟨131, [601, 56, 420], [48, 47, 52]⟩  -- Assemblage_Same_Desire
def f132 : Hall := ⟨132, [185, 589, 421], [48, 47, 52]⟩  -- PG_Genetic_Evolution
def f133 : Hall := ⟨133, [227, 148, 422], [48, 47, 52]⟩  -- PG_Space_Colonization
def f134 : Hall := ⟨134, [228, 118, 423], [48, 47, 52]⟩  -- PG_Branching_Growth
def f135 : Hall := ⟨135, [540, 248, 424], [48, 47, 52]⟩  -- PG_Percolation_Network
def f136 : Hall := ⟨136, [124, 125, 425], [48, 47, 52]⟩  -- PG_Caves_Mazes
def f137 : Hall := ⟨137, [582, 194, 586, 426], [48, 47, 52]⟩  -- PG_Sculpted_Forms
def f138 : Hall := ⟨138, [552, 378, 427], [48, 47, 52]⟩  -- PG_Mirrored_Patterns
def f139 : Hall := ⟨139, [712, 615, 428], [50, 47, 52]⟩  -- SoftBodies_Soft_Body_Deformation
def f140 : Hall := ⟨140, [231, 616, 429], [50, 47, 52]⟩  -- SoftBodies_Cloth_Physics
def f141 : Hall := ⟨141, [617, 232, 430], [47, 50, 52]⟩  -- SoftBodies_Carusell
def f142 : Hall := ⟨142, [536, 618, 431], [50, 47, 52]⟩  -- SoftBodies_Obsticals
def f143 : Hall := ⟨143, [619, 537, 432], [47, 50, 52]⟩  -- SoftBodies_Obsticals_Part2
def f144 : Hall := ⟨144, [620, 698, 433, 608], [47, 48, 52]⟩  -- SoftBodies_Playground_of_Joy
def f145 : Hall := ⟨145, [621, 699, 434, 609], [47, 48, 52]⟩  -- SoftBodies_Affect_Theory_Visualization
def f146 : Hall := ⟨146, [198, 542, 435], [48, 47, 52]⟩  -- ProceduralGeneration_Reaction_Diffusion_Systems
def f147 : Hall := ⟨147, [547, 436], [47, 52]⟩  -- Topology_Entropy_Morphogenesis
def f148 : Hall := ⟨148, [365, 584], [45, 47]⟩  -- ISO_Introduction
def f149 : Hall := ⟨149, [339, 338], [45, 47]⟩  -- ISO_LookupTable
def f150 : Hall := ⟨150, [166, 165], [45, 47]⟩  -- ISO_ShapesGallery
def f151 : Hall := ⟨151, [229, 230], [45, 47]⟩  -- ISO_TorusGyroid
def f152 : Hall := ⟨152, [121, 585], [45, 47]⟩  -- ISO_Sculpting
def f153 : Hall := ⟨153, [167, 369], [45, 47]⟩  -- ISO_FlatTerrain
def f154 : Hall := ⟨154, [366, 247], [45, 47]⟩  -- ISO_PortalLandscape
def f155 : Hall := ⟨155, [389, 388], [45, 47]⟩  -- ISO_Caves
def f156 : Hall := ⟨156, [126, 202], [45, 47]⟩  -- ISO_CaveGeneration
def f157 : Hall := ⟨157, [359, 119], [45, 47]⟩  -- ISO_AnimatedNoise
def f158 : Hall := ⟨158, [344, 345], [45, 47]⟩  -- ISO_Metaballs
def f159 : Hall := ⟨159, [200, 587], [45, 47]⟩  -- ISO_ImplicitModeling
def f160 : Hall := ⟨160, [566, 565], [45, 47]⟩  -- ISO_RhizomeBody
def f161 : Hall := ⟨161, [103, 667], [45, 47]⟩  -- Boolean_Verbs
def f162 : Hall := ⟨162, [242, 162], [47]⟩  -- Boolean_Gallery
def f163 : Hall := ⟨163, [155, 602], [45, 47]⟩  -- Boolean_Works
def f164 : Hall := ⟨164, [676, 622, 437], [48, 564, 47, 52]⟩  -- SwarmIntelligence_PhysarumColony
def f165 : Hall := ⟨165, [199, 623, 438], [48, 564, 47, 52]⟩  -- SwarmIntelligence_FlowFields
def f166 : Hall := ⟨166, [205, 624, 439], [48, 564, 47, 52]⟩  -- SwarmIntelligence_Boids_Algorithm
def f167 : Hall := ⟨167, [209, 440, 625], [48, 52, 564, 47]⟩  -- SwarmIntelligence_Agent_Based_Modeling_ABM
def f168 : Hall := ⟨168, [149, 441, 626], [48, 52, 564, 47]⟩  -- SwarmIntelligence_Ant_Colony_Optimization
def f169 : Hall := ⟨169, [661, 442, 627], [48, 52, 564, 47]⟩  -- SwarmIntelligence_Particle_Swarm_Optimization
def f170 : Hall := ⟨170, [53, 363, 443, 628], [48, 562, 52, 564, 47]⟩  -- SwarmIntelligence_Swarm_Intelligence_Algorithms
def f171 : Hall := ⟨171, [677, 629, 444], [48, 47, 52]⟩  -- GT_Foundations
def f172 : Hall := ⟨172, [249, 630, 678, 445], [48, 47, 52]⟩  -- GT_Layout
def f173 : Hall := ⟨173, [571, 707, 631, 679, 446], [564, 47, 48, 52]⟩  -- GT_Pathfinding
def f174 : Hall := ⟨174, [250, 632, 447, 680, 572], [47, 52, 48]⟩  -- GT_Network_Analysis
def f175 : Hall := ⟨175, [541, 633, 251, 357, 573, 681, 448], [47, 48, 52]⟩  -- GT_Connectivity
def f176 : Hall := ⟨176, [686, 634, 682, 449], [48, 47, 52]⟩  -- GT_Spanning_Trees
def f177 : Hall := ⟨177, [207, 635, 450, 683, 574], [48, 47, 52]⟩  -- GT_Flow
def f178 : Hall := ⟨178, [340, 636, 451, 575, 684], [48, 47, 52]⟩  -- GT_Matching
def f179 : Hall := ⟨179, [517, 181, 452], [451, 48, 563, 47]⟩  -- ML_Evolution
def f180 : Hall := ⟨180, [283, 215, 453], [452, 48, 563, 47]⟩  -- ML_Gradient_Landscape
def f181 : Hall := ⟨181, [145, 146, 454], [453, 48, 563, 47]⟩  -- ML_Classification
def f182 : Hall := ⟨182, [671, 358, 455], [454, 48, 563, 47]⟩  -- ML_Neural_Networks
def f183 : Hall := ⟨183, [456, 521, 525], [52, 48, 563, 47]⟩  -- ML_Perception
def f184 : Hall := ⟨184, [348, 385, 591, 457, 522, 526], [456, 521, 525, 48]⟩  -- ML_Sequence_Memory
def f185 : Hall := ⟨185, [383, 212, 458, 523, 527, 349, 386, 592], [457, 522, 526, 348, 385, 591, 48]⟩  -- ML_Generative
def f186 : Hall := ⟨186, [382, 663, 459, 524, 528, 350, 387, 593, 384, 213], [458, 523, 527, 349, 386, 592, 383, 212, 48]⟩  -- ML_Synthesis
def f187 : Hall := ⟨187, [689, 184, 460, 294], [48, 564, 47, 52, 44]⟩  -- Euclid_Parallel
def f188 : Hall := ⟨188, [660, 659, 690, 461, 295], [564, 47, 48, 52, 44]⟩  -- NonEuclidean_Spaces
def f189 : Hall := ⟨189, [341, 77, 581, 462, 296], [460, 294, 48, 564, 47]⟩  -- Russell_Paradox
def f190 : Hall := ⟨190, [169, 687, 214, 78, 463, 297], [77, 462, 296, 48]⟩  -- Godel_Incompleteness
def f191 : Hall := ⟨191, [235, 182, 79, 464, 298], [77, 462, 296, 48]⟩  -- Escher_Impossible
def f192 : Hall := ⟨192, [708, 120, 80, 465, 299], [77, 462, 296, 48]⟩  -- Brouwer_Intuitionism
def f193 : Hall := ⟨193, [557, 206, 81, 466, 300], [77, 462, 296, 48]⟩  -- Florensky_Paraconsistent
def f194 : Hall := ⟨194, [141, 664, 82, 467, 301, 342, 170, 688, 236, 709, 558], [77, 462, 296, 341, 169, 687, 235, 708, 557, 48]⟩  -- Crisis_Synthesis
def f195 : Hall := ⟨195, [74, 243, 76, 83, 302, 468], [77, 294, 460, 48]⟩  -- QFEP_Introduction
def f196 : Hall := ⟨196, [531, 187, 532, 84, 303, 469], [77, 294, 460, 48]⟩  -- QFEP_F_Term
def f197 : Hall := ⟨197, [529, 179, 530, 85, 304, 470], [77, 294, 460, 48]⟩  -- QFEP_E_Term
def f198 : Hall := ⟨198, [550, 246, 551, 86, 305, 471, 75], [77, 294, 460, 74, 48]⟩  -- QFEP_Lambda_Spectrum
def f199 : Hall := ⟨199, [603, 381, 128, 87, 306, 472], [77, 294, 460, 48]⟩  -- QFEP_Phi_Term
def f200 : Hall := ⟨200, [670, 613, 180, 612, 88, 307, 473], [77, 294, 460, 48]⟩  -- QFEP_Edge_Of_Chaos
def f201 : Hall := ⟨201, [579, 241, 583, 577, 89, 308, 474], [77, 294, 460, 48]⟩  -- QFEP_Sandbox
def f202 : Hall := ⟨202, [347, 665, 346, 90, 309, 475], [77, 294, 460, 48]⟩  -- QFEP_Synthesis
def f203 : Hall := ⟨203, [648, 66, 129, 177, 99, 59, 91, 310, 476, 559], [77, 294, 460, 557, 48, 49]⟩  -- CriticalAlgorithms_Algorithmic_Bias_Visualization
def f204 : Hall := ⟨204, [588, 183, 62, 67, 130, 649, 92, 311, 477], [66, 129, 648, 77, 294, 460, 48]⟩  -- CriticalAlgorithms_Applied_Ethics
def f205 : Hall := ⟨205, [142, 154, 61, 68, 131, 650, 93, 312, 478, 560], [66, 129, 648, 77, 294, 460, 557, 48]⟩  -- SpeculativeComputation_Paraconsistent_Engineering
def f206 : Hall := ⟨206, [700, 604, 64, 69, 132, 651, 94, 313, 479, 143, 561], [66, 129, 648, 77, 294, 460, 142, 557, 48]⟩  -- SpeculativeComputation_Situated_Computation
def f207 : Hall := ⟨207, [156, 147, 60, 70, 133, 652, 95, 314, 480], [66, 129, 648, 77, 294, 460, 48]⟩  -- SpeculativeComputation_Collective_Knowledge
def f208 : Hall := ⟨208, [353, 567, 63, 71, 134, 653, 96, 315, 481], [66, 129, 648, 77, 294, 460, 48]⟩  -- SpeculativeComputation_Rhizome_Network
def f209 : Hall := ⟨209, [100, 518, 361, 57, 58, 72, 135, 654, 97, 316, 482, 354], [66, 129, 648, 77, 294, 460, 353, 48]⟩  -- AdvancedLaboratory_Lab_Equipment_Simulation
def f210 : Hall := ⟨210, [666, 65, 73, 136, 655, 101, 362, 519, 355, 98, 317, 483], [66, 129, 648, 100, 361, 518, 353, 77, 294, 460]⟩  -- PostCrisis_Synthesis
def f211 : Hall := ⟨211, [237, 569, 520, 102, 356], [519, 101, 355, 48, 46]⟩  -- Playground_PrincipalPlaces
def f212 : Hall := ⟨212, [533, 614, 238], [237, 48, 47]⟩  -- Primitives_Prefab_Library
def f213 : Hall := ⟨213, [711, 710, 161, 168, 606, 534], [533, 42, 48, 47]⟩  -- Primitives_Prefab_Test

/-- The tower: all 214 halls from the roof down. -/
def tower : List Hall := [
  f000, f001, f002, f003, f004, f005, f006, f007, f008, f009, f010, f011, f012, f013, f014, f015, f016, f017, f018,
  f019, f020, f021, f022, f023, f024, f025, f026, f027, f028, f029, f030, f031, f032, f033, f034, f035, f036, f037,
  f038, f039, f040, f041, f042, f043, f044, f045, f046, f047, f048, f049, f050, f051, f052, f053, f054, f055, f056,
  f057, f058, f059, f060, f061, f062, f063, f064, f065, f066, f067, f068, f069, f070, f071, f072, f073, f074, f075,
  f076, f077, f078, f079, f080, f081, f082, f083, f084, f085, f086, f087, f088, f089, f090, f091, f092, f093, f094,
  f095, f096, f097, f098, f099, f100, f101, f102, f103, f104, f105, f106, f107, f108, f109, f110, f111, f112, f113,
  f114, f115, f116, f117, f118, f119, f120, f121, f122, f123, f124, f125, f126, f127, f128, f129, f130, f131, f132,
  f133, f134, f135, f136, f137, f138, f139, f140, f141, f142, f143, f144, f145, f146, f147, f148, f149, f150, f151,
  f152, f153, f154, f155, f156, f157, f158, f159, f160, f161, f162, f163, f164, f165, f166, f167, f168, f169, f170,
  f171, f172, f173, f174, f175, f176, f177, f178, f179, f180, f181, f182, f183, f184, f185, f186, f187, f188, f189,
  f190, f191, f192, f193, f194, f195, f196, f197, f198, f199, f200, f201, f202, f203, f204, f205, f206, f207, f208,
  f209, f210, f211, f212, f213
]

/-! ## The tower -/

set_option maxRecDepth 100000 in
/-- Over its givens the tower closes: every carry names a hall above it that holds the file, and no hall
    loads a file another hall prints without saying where it comes from. -/
theorem tower_closes_over_its_givens : Closed givens tower := by decide +kernel

set_option maxRecDepth 100000 in
/-- Over nothing the tower fails on floor 0 (Point_Zero), at `Node3D`. The world was already running. -/
theorem tower_does_not_close_over_nothing : firstGap [] tower = some (0, 47) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Every name is held by one hall only. So when a walk needs a name there is one hall that can give it,
    and a track that cannot be shortened by one hall is the shortest there is. -/
theorem every_name_has_one_home : allDifferent (names tower) = true := by decide +kernel

/-! ### The laws, in this tower

The statements above were computed. These three follow from them by the laws, and they speak of EVERY
choice of halls, not of the tracks this file happens to list. -/

/-- The principle holds in the tower, said without the procedure. -/
theorem in_the_tower_everything_is_introduced_before_it_is_used : IntroducedBeforeUsed givens tower :=
  (closed_iff_introduced_before_used tower givens).mp tower_closes_over_its_givens

/-- Choose any halls of the tower. If with each hall you keep every hall that holds a name it uses, the
    walk closes. -/
theorem in_the_tower_a_track_that_keeps_its_sources_closes (keep : Hall → Bool)
    (sources : ∀ h, h ∈ tower → keep h = true → ∀ u, u ∈ h.uses → u ∉ givens → u ∉ h.intro →
      ∀ g, g ∈ tower → u ∈ g.intro → keep g = true) :
    Closed givens (tower.filter keep) :=
  a_track_that_keeps_its_sources_closes givens tower keep tower_closes_over_its_givens sources

/-- Choose any halls of the tower so that the walk closes. Then for every hall you kept and every name
    it uses, you kept the one hall that holds it. No closing track is shorter than the one listed. -/
theorem in_the_tower_no_closing_track_skips_a_home (keep : Hall → Bool)
    (closed : Closed givens (tower.filter keep))
    (h : Hall) (inTower : h ∈ tower) (kept : keep h = true)
    (u : Nat) (used : u ∈ h.uses) (notGiven : u ∉ givens) (notOwn : u ∉ h.intro)
    (home : Hall) (homeInTower : home ∈ tower) (holds : u ∈ home.intro) : keep home = true :=
  a_closing_track_keeps_the_one_home givens tower keep
    (one_home_of_allDifferent tower every_name_has_one_home) closed h inTower kept u used notGiven notOwn
    home homeInTower holds

/-- ⟨floor, name⟩: a carried file of which the hall's own text names a copy in a study folder. -/
def supplied : List (Nat × Nat) := [
  (179, 451), (180, 452), (181, 453), (182, 454), (184, 456), (184, 521), (184, 525), (185, 457), (185, 522),
  (185, 526), (185, 348), (185, 385), (185, 591), (186, 458), (186, 523), (186, 527), (186, 349), (186, 386),
  (186, 592), (186, 383), (186, 212), (195, 77), (195, 294), (195, 460), (196, 77), (196, 294), (196, 460),
  (197, 77), (197, 294), (197, 460), (198, 77), (198, 294), (198, 460), (198, 74), (199, 77), (199, 294), (199, 460),
  (200, 77), (200, 294), (200, 460), (201, 77), (201, 294), (201, 460), (202, 77), (202, 294), (202, 460), (203, 77),
  (203, 294), (203, 460), (203, 557), (204, 66), (204, 129), (204, 648), (204, 77), (204, 294), (204, 460),
  (205, 66), (205, 129), (205, 648), (205, 77), (205, 294), (205, 460), (205, 557), (206, 66), (206, 129),
  (206, 648), (206, 77), (206, 294), (206, 460), (206, 142), (206, 557), (207, 66), (207, 129), (207, 648),
  (207, 77), (207, 294), (207, 460), (208, 66), (208, 129), (208, 648), (208, 77), (208, 294), (208, 460), (209, 66),
  (209, 129), (209, 648), (209, 77), (209, 294), (209, 460), (209, 353), (210, 66), (210, 129), (210, 648),
  (210, 100), (210, 361), (210, 518), (210, 353), (210, 77), (210, 294), (210, 460)
]

/-- The same hall for a student who takes the supplied copies: those uses fall away. -/
def lighten (h : Hall) : Hall :=
  ⟨h.floor, h.intro, h.uses.filter (fun u => !supplied.contains (h.floor, u))⟩

def withFolders (walk : List Hall) : List Hall := walk.map lighten

/-- Nothing to compute: taking supplied copies only takes uses away, and fewer uses never break a walk. -/
theorem the_tower_closes_with_the_study_folders : Closed givens (withFolders tower) :=
  fewer_uses_never_break_a_walk tower lighten (fun _ => rfl)
    (fun _ _ inLight => (List.mem_filter.mp inLight).1) givens tower_closes_over_its_givens

/-! ## The university tracks: a student who takes only these halls, in this order -/

def trackA : List Hall := [f000, f002, f026, f048, f050, f052, f053, f067, f084, f085, f096, f101, f110, f111, f120, f124, f166, f182]

set_option maxRecDepth 100000 in
/-- TrackA, by hand, does not close: floor 182 (ML_Neural_Networks) uses `point_body.gd` as held on floor 181 (ML_Classification), which the track skips. -/
theorem trackA_first_gap_by_hand : firstGap givens trackA = some (182, 454) := by decide +kernel

set_option maxRecDepth 100000 in
theorem trackA_closes_with_folders : Closed givens (withFolders trackA) := by decide +kernel

def trackB : List Hall := [f003, f006, f026, f027, f043, f059, f060, f061, f063, f120, f124, f127, f136, f140, f149, f151, f163]

set_option maxRecDepth 100000 in
/-- TrackB, by hand, does not close: floor 6 (Primitives_Polythedra) uses `trace_archive.gd` as held on floor 4 (Point_Trace), which the track skips. -/
theorem trackB_first_gap_by_hand : firstGap givens trackB = some (6, 673) := by decide +kernel

set_option maxRecDepth 100000 in
/-- TrackB, with the study folders, does not close: floor 6 (Primitives_Polythedra) uses `trace_archive.gd` as held on floor 4 (Point_Trace), which the track skips. -/
theorem trackB_first_gap_with_folders : firstGap givens (withFolders trackB) = some (6, 673) := by decide +kernel

/-- With floors 4 (Point_Trace), 5 (Point_Triangle_Context) taken before, TrackB closes with the study folders. -/
def trackBRepaired : List Hall := [f003, f004, f005, f006, f026, f027, f043, f059, f060, f061, f063, f120, f124, f127, f136, f140, f149, f151, f163]

set_option maxRecDepth 100000 in
theorem trackB_repaired_closes_with_folders : Closed givens (withFolders trackBRepaired) := by decide +kernel

def trackC : List Hall := [f001, f043, f050, f076, f081, f120, f145, f166, f182, f189, f190, f195, f203, f204]

set_option maxRecDepth 100000 in
/-- TrackC, by hand, does not close: floor 182 (ML_Neural_Networks) uses `point_body.gd` as held on floor 181 (ML_Classification), which the track skips. -/
theorem trackC_first_gap_by_hand : firstGap givens trackC = some (182, 454) := by decide +kernel

set_option maxRecDepth 100000 in
/-- TrackC, with the study folders, does not close: floor 189 (Russell_Paradox) uses `point_body.gd` as held on floor 187 (Euclid_Parallel), which the track skips. -/
theorem trackC_first_gap_with_folders : firstGap givens (withFolders trackC) = some (189, 460) := by decide +kernel

/-- With floor 187 (Euclid_Parallel) taken before, TrackC closes with the study folders. -/
def trackCRepaired : List Hall := [f001, f043, f050, f076, f081, f120, f145, f166, f182, f187, f189, f190, f195, f203, f204]

set_option maxRecDepth 100000 in
theorem trackC_repaired_closes_with_folders : Closed givens (withFolders trackCRepaired) := by decide +kernel

/-! ## A track for every hall

For one hall: the halls to take first, itself last. Lean checks that each track closes and that no hall
in it can be left out. By `in_the_tower_no_closing_track_skips_a_home` no closing track is shorter.
-/

/-- The halls on these floors, in tower order. -/
def walkOf (floors : List Nat) : List Hall := tower.filter (fun h => floors.contains h.floor)

/-- By hand: halls that need no other hall first (164). -/
def aloneByHand : List Nat := [
  0, 1, 2, 3, 9, 10, 13, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47,
  48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76,
  77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103,
  104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126,
  127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141, 142, 143, 144, 145, 146, 147, 148, 149,
  150, 151, 152, 153, 154, 155, 156, 157, 158, 159, 160, 161, 162, 163, 164, 165, 166, 167, 168, 169, 170, 171, 172,
  173, 174, 175, 176, 177, 178, 183, 187, 188
]

/-- By hand: every other hall (50), with the floors to take, itself last. The longest is floor 213 (Primitives_Prefab_Test): 10 halls. -/
def tracksByHand : List (Nat × List Nat) := [
  (4, [3, 4]),  -- Point_Trace
  (5, [3, 4, 5]),  -- Point_Triangle_Context
  (6, [3, 4, 5, 6]),  -- Primitives_Polythedra
  (7, [3, 4, 5, 7]),  -- Point_Animatedcube
  (8, [3, 4, 5, 8]),  -- Primitives_Ignorance
  (11, [3, 9, 11]),  -- Primitives_Portals
  (12, [3, 4, 5, 7, 12]),  -- Primitives_Melencolia
  (14, [13, 14]),  -- Trans_Introduction
  (15, [13, 15]),  -- Trans_Translation
  (16, [13, 16]),  -- Trans_Rotation
  (17, [13, 17]),  -- Trans_Carousel
  (18, [13, 18]),  -- Trans_BooleanTunnel
  (19, [13, 19]),  -- Trans_RotationArray
  (20, [13, 20]),  -- Trans_SymmetrySpin
  (21, [13, 21]),  -- Trans_Scale
  (22, [13, 22]),  -- Trans_Body
  (23, [13, 23]),  -- Trans_Pit
  (24, [13, 24]),  -- Trans_Playground
  (179, [178, 179]),  -- ML_Evolution
  (180, [178, 179, 180]),  -- ML_Gradient_Landscape
  (181, [178, 179, 180, 181]),  -- ML_Classification
  (182, [178, 179, 180, 181, 182]),  -- ML_Neural_Networks
  (184, [183, 184]),  -- ML_Sequence_Memory
  (185, [183, 184, 185]),  -- ML_Generative
  (186, [183, 184, 185, 186]),  -- ML_Synthesis
  (189, [187, 189]),  -- Russell_Paradox
  (190, [187, 189, 190]),  -- Godel_Incompleteness
  (191, [187, 189, 191]),  -- Escher_Impossible
  (192, [187, 189, 192]),  -- Brouwer_Intuitionism
  (193, [187, 189, 193]),  -- Florensky_Paraconsistent
  (194, [187, 189, 190, 191, 192, 193, 194]),  -- Crisis_Synthesis
  (195, [187, 189, 195]),  -- QFEP_Introduction
  (196, [187, 189, 196]),  -- QFEP_F_Term
  (197, [187, 189, 197]),  -- QFEP_E_Term
  (198, [187, 189, 195, 198]),  -- QFEP_Lambda_Spectrum
  (199, [187, 189, 199]),  -- QFEP_Phi_Term
  (200, [187, 189, 200]),  -- QFEP_Edge_Of_Chaos
  (201, [187, 189, 201]),  -- QFEP_Sandbox
  (202, [187, 189, 202]),  -- QFEP_Synthesis
  (203, [187, 189, 193, 203]),  -- CriticalAlgorithms_Algorithmic_Bias_Visualization
  (204, [187, 189, 193, 203, 204]),  -- CriticalAlgorithms_Applied_Ethics
  (205, [187, 189, 193, 203, 205]),  -- SpeculativeComputation_Paraconsistent_Engineering
  (206, [187, 189, 193, 203, 205, 206]),  -- SpeculativeComputation_Situated_Computation
  (207, [187, 189, 193, 203, 207]),  -- SpeculativeComputation_Collective_Knowledge
  (208, [187, 189, 193, 203, 208]),  -- SpeculativeComputation_Rhizome_Network
  (209, [187, 189, 193, 203, 208, 209]),  -- AdvancedLaboratory_Lab_Equipment_Simulation
  (210, [187, 189, 193, 203, 208, 209, 210]),  -- PostCrisis_Synthesis
  (211, [187, 189, 193, 203, 208, 209, 210, 211]),  -- Playground_PrincipalPlaces
  (212, [187, 189, 193, 203, 208, 209, 210, 211, 212]),  -- Primitives_Prefab_Library
  (213, [187, 189, 193, 203, 208, 209, 210, 211, 212, 213])  -- Primitives_Prefab_Test
]

set_option maxRecDepth 100000 in
theorem alone_by_hand_stand_alone :
    aloneByHand.all (fun f => (firstGap givens (walkOf [f])).isNone) = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem every_track_closes_by_hand :
    tracksByHand.all (fun t => (firstGap givens (walkOf t.2)).isNone) = true := by decide +kernel

set_option maxRecDepth 100000 in
/-- Take any one hall out of a track, other than the hall it leads to, and it no longer closes. -/
theorem no_hall_can_be_left_out_by_hand :
    tracksByHand.all (fun t => t.2.all (fun g =>
      g == t.1 || (firstGap givens (walkOf (t.2.erase g))).isSome)) = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem every_hall_is_counted_by_hand :
    tower.all (fun h => aloneByHand.contains h.floor || tracksByHand.any (fun t => t.1 == h.floor)) = true := by
  decide +kernel

/-- With the study folders: halls that need no other hall first (187). -/
def aloneWithFolders : List Nat := [
  0, 1, 2, 3, 9, 10, 13, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47,
  48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76,
  77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103,
  104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126,
  127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141, 142, 143, 144, 145, 146, 147, 148, 149,
  150, 151, 152, 153, 154, 155, 156, 157, 158, 159, 160, 161, 162, 163, 164, 165, 166, 167, 168, 169, 170, 171, 172,
  173, 174, 175, 176, 177, 178, 179, 180, 181, 182, 183, 184, 185, 186, 187, 188, 195, 196, 197, 198, 199, 200, 201,
  202, 203, 204, 205, 206, 207, 208, 209, 210
]

/-- With the study folders: every other hall (27), with the floors to take, itself last. The longest is floor 194 (Crisis_Synthesis): 7 halls. -/
def tracksWithFolders : List (Nat × List Nat) := [
  (4, [3, 4]),  -- Point_Trace
  (5, [3, 4, 5]),  -- Point_Triangle_Context
  (6, [3, 4, 5, 6]),  -- Primitives_Polythedra
  (7, [3, 4, 5, 7]),  -- Point_Animatedcube
  (8, [3, 4, 5, 8]),  -- Primitives_Ignorance
  (11, [3, 9, 11]),  -- Primitives_Portals
  (12, [3, 4, 5, 7, 12]),  -- Primitives_Melencolia
  (14, [13, 14]),  -- Trans_Introduction
  (15, [13, 15]),  -- Trans_Translation
  (16, [13, 16]),  -- Trans_Rotation
  (17, [13, 17]),  -- Trans_Carousel
  (18, [13, 18]),  -- Trans_BooleanTunnel
  (19, [13, 19]),  -- Trans_RotationArray
  (20, [13, 20]),  -- Trans_SymmetrySpin
  (21, [13, 21]),  -- Trans_Scale
  (22, [13, 22]),  -- Trans_Body
  (23, [13, 23]),  -- Trans_Pit
  (24, [13, 24]),  -- Trans_Playground
  (189, [187, 189]),  -- Russell_Paradox
  (190, [187, 189, 190]),  -- Godel_Incompleteness
  (191, [187, 189, 191]),  -- Escher_Impossible
  (192, [187, 189, 192]),  -- Brouwer_Intuitionism
  (193, [187, 189, 193]),  -- Florensky_Paraconsistent
  (194, [187, 189, 190, 191, 192, 193, 194]),  -- Crisis_Synthesis
  (211, [210, 211]),  -- Playground_PrincipalPlaces
  (212, [210, 211, 212]),  -- Primitives_Prefab_Library
  (213, [210, 211, 212, 213])  -- Primitives_Prefab_Test
]

set_option maxRecDepth 100000 in
theorem alone_with_folders_stand_alone :
    aloneWithFolders.all (fun f => (firstGap givens (withFolders (walkOf [f]))).isNone) = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem every_track_closes_with_folders :
    tracksWithFolders.all (fun t => (firstGap givens (withFolders (walkOf t.2))).isNone) = true := by decide +kernel

set_option maxRecDepth 100000 in
/-- Take any one hall out of a track, other than the hall it leads to, and it no longer closes. -/
theorem no_hall_can_be_left_out_with_folders :
    tracksWithFolders.all (fun t => t.2.all (fun g =>
      g == t.1 || (firstGap givens (withFolders (walkOf (t.2.erase g)))).isSome)) = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem every_hall_is_counted_with_folders :
    tower.all (fun h => aloneWithFolders.contains h.floor || tracksWithFolders.any (fun t => t.1 == h.floor)) = true := by
  decide +kernel

/-! ## The stations

A tutorial station (`tutorial_plinth` in `commons/void/rooms.json`) stands on a floor and names one file on
its plaque. 22 stations stand on 14 floors today. Read as introductions: does each stand where its file
is printed, and does a visitor who takes only the floors with a station, from the roof down, meet
everything before it is used?

Against Track A of the syllabus: no station on floor 2 (Point_Coordinates), floor 52 (Vectors_Act4a_KineticForces), floor 53 (Vectors_Act4b_Oscillation), floor 85 (Random_Gaussian), floor 101 (Noise_Perlin_Simplex); a station outside the track on floor 3 (Point_Lines).
-/

/-- ⟨floor, name⟩: every station, with the file its plaque names as held on its own floor. -/
def stations : List (Nat × Nat) := [
  (0, 160),  -- tutorial-f000-counter, counter.gd
  (3, 282),  -- tutorial-f003-lines, line.gd
  (26, 263),  -- tutorial-f026-row, lesson.gd
  (26, 263),  -- tutorial-f026-grid, lesson.gd
  (48, 2),  -- tutorial-f048-direction, 01_vectors.gd
  (48, 2),  -- tutorial-f048-addition, 01_vectors.gd
  (48, 2),  -- tutorial-f048-projection, 01_vectors.gd
  (50, 7),  -- tutorial-f050-mass, 03_mass.gd
  (50, 7),  -- tutorial-f050-trolley, 03_mass.gd
  (67, 9),  -- tutorial-f067-tray, 03_sine_surface.gd
  (67, 9),  -- tutorial-f067-corridor, 03_sine_surface.gd
  (84, 23),  -- tutorial-f084-terrarium, 07_a_point_keeps_steps.gd
  (96, 605),  -- tutorial-f096-six-steps, six_terms.gd
  (96, 605),  -- tutorial-f096-room, six_terms.gd
  (110, 701),  -- tutorial-f110-ca, volume.gd
  (111, 239),  -- tutorial-f111-history, history.gd
  (120, 245),  -- tutorial-f120-koch, koch.gd
  (120, 245),  -- tutorial-f120-wall, koch.gd
  (124, 216),  -- tutorial-f124-grammar, grammar.gd
  (124, 590),  -- tutorial-f124-flora, sentence.gd
  (166, 205),  -- tutorial-f166-lens, flock.gd
  (182, 671)  -- tutorial-f182-network, tiny_network.gd
]

/-- Names a hall holds without printing them: carried, or handed by a shared-code page. -/
def heldNotPrinted : List Nat := [
  488, 320, 493, 321, 674, 322, 675, 190, 325, 191, 333, 192, 284, 139, 408, 287, 188, 163, 106, 107, 108, 109, 110,
  111, 112, 113, 114, 115, 116, 637, 638, 639, 640, 641, 642, 643, 644, 645, 646, 211, 647, 452, 453, 454, 455, 457,
  522, 526, 458, 523, 527, 349, 386, 592, 459, 524, 528, 350, 387, 593, 384, 213, 462, 296, 78, 463, 297, 79, 464,
  298, 80, 465, 299, 81, 466, 300, 82, 467, 301, 342, 170, 688, 236, 709, 558, 83, 302, 468, 84, 303, 469, 85, 304,
  470, 86, 305, 471, 75, 87, 306, 472, 88, 307, 473, 89, 308, 474, 90, 309, 475, 91, 310, 476, 559, 67, 130, 649, 92,
  311, 477, 68, 131, 650, 93, 312, 478, 560, 69, 132, 651, 94, 313, 479, 143, 561, 70, 133, 652, 95, 314, 480, 71,
  134, 653, 96, 315, 481, 72, 135, 654, 97, 316, 482, 354, 73, 136, 655, 101, 362, 519, 355, 98, 317, 483, 520, 102,
  356, 238, 534
]

set_option maxRecDepth 100000 in
/-- Every station stands on the floor whose tutorial prints the file it names: it is an introduction,
    not a second showing of something carried in. -/
theorem every_station_stands_where_its_file_is_printed :
    stations.all (fun s => (walkOf [s.1]).any (fun h => h.intro.contains s.2) && !heldNotPrinted.contains s.2)
      = true := by decide +kernel

/-- The floors that have a station, roof first. -/
def stationFloors : List Nat := [0, 3, 26, 48, 50, 67, 84, 96, 110, 111, 120, 124, 166, 182]

set_option maxRecDepth 100000 in
/-- The station walk, by hand, does not close: floor 182 (ML_Neural_Networks) uses `point_body.gd` as held on floor 181 (ML_Classification). -/
theorem the_station_walk_first_gap_by_hand : firstGap givens (walkOf stationFloors) = some (182, 454) := by decide +kernel

set_option maxRecDepth 100000 in
/-- The station walk, with the study folders, closes. -/
theorem the_station_walk_closes_with_folders : Closed givens (withFolders (walkOf stationFloors)) := by decide +kernel

/-- The station floors together with every floor their tracks need: 178 (GT_Matching), 179 (ML_Evolution), 180 (ML_Gradient_Landscape), 181 (ML_Classification) added.
    By `in_the_tower_no_closing_track_skips_a_home` no walk through all the stations that closes by hand
    is shorter. -/
def stationFloorsCompleted : List Nat := [0, 3, 26, 48, 50, 67, 84, 96, 110, 111, 120, 124, 166, 178, 179, 180, 181, 182]

set_option maxRecDepth 100000 in
theorem the_completed_station_walk_closes_by_hand : Closed givens (walkOf stationFloorsCompleted) := by
  decide +kernel

/-! ## The concepts: the introduction table and its declared exceptions

`commons/data/ontological_introduction_table.json` names 33 concepts, each with the floor that introduces it,
and 12 declared exceptions ("waivers"), each with a concept, a span of floors, the works it names and a
reason. Its principle: a concept used above the floor that introduces it is stripped, moved, or declared.

An exception is not a given. A given holds on every floor. An exception holds for named works on named
floors and carries its reason, so it has to be checked against the floor file, not only against the table.

The uses below are counted TODAY, from `commons/void/rooms.json`, by the rule the audit itself applies
(`tools/build_runner_manifest.py`, imported by the generator): a work has the level of its catalog kind,
a floor has the level of its chapter, and a work stands early when its level is above its floor's.
That is a rule of levels (ten of them), coarser than the table's 33 concepts. And it only sees a work
whose kind has a level: 772 placed works have one, 960 have none and are not judged here at all.
-/

/-- One introduction: the concept (its row in the table), its floor, its level, its chapter. -/
structure Intro where
  concept : Nat
  floor   : Nat
  level   : Nat
  chapter : Nat

def intros : List Intro := [
  ⟨0, 0, 1, 1⟩,  -- luminance_presence, Point_Zero
  ⟨1, 1, 1, 1⟩,  -- point_0d, Point_One
  ⟨2, 2, 1, 1⟩,  -- coordinates_xyz, Point_Coordinates
  ⟨3, 3, 1, 1⟩,  -- line_1d, Point_Lines
  ⟨4, 4, 1, 1⟩,  -- trace_memory, Point_Trace
  ⟨5, 5, 2, 1⟩,  -- face_2d, Point_Triangle_Context
  ⟨6, 6, 2, 1⟩,  -- solid_3d, Primitives_Polythedra
  ⟨7, 15, 3, 2⟩,  -- translation, Trans_Translation
  ⟨8, 16, 3, 2⟩,  -- rotation, Trans_Rotation
  ⟨9, 21, 3, 2⟩,  -- scale_matrix, Trans_Scale
  ⟨10, 25, 4, 3⟩,  -- logic_condition, Logic_Event
  ⟨11, 26, 4, 4⟩,  -- array_indexing, Array
  ⟨12, 28, 4, 4⟩,  -- tiling_clock, Tutorial_Tiling_Floor
  ⟨13, 31, 5, 5⟩,  -- color_chroma, Color_Context_Placed
  ⟨14, 39, 5, 6⟩,  -- pattern_symmetry, Color_Optics_Glitch
  ⟨15, 48, 6, 7⟩,  -- vectors_forces, Vectors_Act1_WhatAVectorIs
  ⟨16, 59, 6, 8⟩,  -- form_finding, FormFinding_Descent
  ⟨17, 65, 6, 9⟩,  -- wavefunctions, WaveFunctions_Intro
  ⟨18, 77, 7, 10⟩,  -- randomness, Random_Definition
  ⟨19, 92, 7, 11⟩,  -- noise_fields, Random_Noise_Types
  ⟨20, 103, 7, 12⟩,  -- shaders, Shader_01_Shaping
  ⟨21, 109, 8, 13⟩,  -- cellular_automata, CA_Introduction
  ⟨22, 117, 8, 14⟩,  -- fractals, Fractal_Recursion
  ⟨23, 124, 8, 15⟩,  -- l_systems, LSystems_Grammar_Lab
  ⟨24, 132, 8, 16⟩,  -- procedural_generation, PG_Genetic_Evolution
  ⟨25, 139, 9, 17⟩,  -- soft_bodies, SoftBodies_Soft_Body_Deformation
  ⟨26, 148, 9, 18⟩,  -- isosurfaces_mc, ISO_Introduction
  ⟨27, 161, 9, 19⟩,  -- boolean_csg, Boolean_Verbs
  ⟨28, 164, 9, 20⟩,  -- swarm_intelligence, SwarmIntelligence_PhysarumColony
  ⟨29, 171, 9, 21⟩,  -- graph_theory, GT_Foundations
  ⟨30, 179, 10, 22⟩,  -- machine_learning, ML_Evolution
  ⟨31, 187, 10, 23⟩,  -- foundations_crisis, Euclid_Parallel
  ⟨32, 195, 10, 24⟩  -- qfep_formula, QFEP_Introduction
]

/-- Further down the table is further down the tower, and never a lower level or an earlier chapter. -/
def risesFrom (prev : Intro) : List Intro → Bool
  | [] => true
  | b :: rest =>
    Nat.blt prev.floor b.floor && Nat.ble prev.level b.level && Nat.ble prev.chapter b.chapter && risesFrom b rest

def rises : List Intro → Bool
  | [] => true
  | a :: rest => risesFrom a rest

theorem the_gate_rises : rises intros = true := by decide +kernel

/-- The level of each floor, from its chapter, roof first. -/
def levels : List Nat := [
  1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 5, 5, 5,
  5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6,
  6, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 8, 8, 8, 8, 8,
  8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9,
  9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 10, 10, 10, 10, 10, 10, 10, 10,
  10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 2, 2
]

def pick {α : Type} : List α → Nat → Option α
  | [], _ => none
  | a :: _, 0 => some a
  | _ :: rest, n + 1 => pick rest n

def levelOf (floor : Nat) : Nat := (pick levels floor).getD 0

def neverFallsFrom (prev : Nat) : List Nat → Bool
  | [] => true
  | b :: rest => Nat.ble prev b && neverFallsFrom b rest

def nowhereFalls : List Nat → Bool
  | [] => true
  | a :: rest => neverFallsFrom a rest

/-- From the roof to floor 211 the level never falls. Floor 212 (Primitives_Prefab_Library) is level 2 and stands under
    floor 211 (Playground_PrincipalPlaces), level 10: the halls appended at the foot of the tower are out of order, and the
    tower runs with that. -/
theorem the_levels_rise_to_floor_211 : nowhereFalls (levels.take 212) = true := by decide +kernel

theorem the_appended_halls_fall_back :
    levelOf 211 = 10 ∧ levelOf 212 = 2 ∧ nowhereFalls levels = false := by decide +kernel

/-- A declared exception: the concept it excuses, the floors it holds on, the works it names. -/
structure Waiver where
  concept    : Nat
  lo         : Nat
  hi         : Nat
  works      : List Nat
  structural : Bool   -- the audit applies only these to placed works; the others are rules of colour and stillness

/-- A placed work: its floor, the work, the level of its kind. -/
structure Use where
  floor : Nat
  work  : Nat
  level : Nat

def introFloor (concept : Nat) : Nat := ((intros.find? (fun i => i.concept == concept)).map (·.floor)).getD 0

/-- An exception is sound when it ends before its concept is introduced. -/
def Waiver.sound (x : Waiver) : Bool := Nat.blt x.hi (introFloor x.concept)

def Waiver.covers (x : Waiver) (u : Use) : Bool :=
  x.structural && Nat.ble x.lo u.floor && Nat.ble u.floor x.hi && x.works.contains u.work

/-! ### The law, before any data -/

/-- A sound exception is only ever spent above the introduction: it cannot excuse a use that needed
    no excuse. -/
theorem a_sound_exception_is_spent_before_the_introduction (x : Waiver) (u : Use)
    (sound : x.sound = true) (covers : x.covers u = true) : u.floor < introFloor x.concept := by
  simp [Waiver.sound, Waiver.covers, Nat.blt_eq, Nat.ble_eq] at sound covers
  omega

def waivers : List Waiver := [
  ⟨13, 0, 30, [], false⟩,  -- W01_LUMINANCE_BEFORE_COLOR
  ⟨13, 0, 30, [235, 166, 679, 678, 362, 692, 690, 691, 644, 645, 646, 647, 648, 686, 675], false⟩,  -- W02_SINGLE_RED_SIGNAL_BEFORE_COLOR
  ⟨7, 0, 14, [], false⟩,  -- W03_STATIC_PLACEMENT_BEFORE_TRANSLATION
  ⟨18, 0, 76, [229], true⟩,  -- W04_GPU_SCATTER_IN_SPHERE_FIELD
  ⟨15, 2, 47, [5, 713], true⟩,  -- W05_COORDINATE_AXES_BEFORE_VECTORS
  ⟨17, 3, 64, [410], true⟩,  -- W06_MODULOR_SCALE_GAUGE_BEFORE_WAVES
  ⟨17, 0, 64, [29], true⟩,  -- W07_AMBIENT_AUDIO_RACK_BEFORE_WAVES
  ⟨27, 18, 18, [672], true⟩,  -- W08_BOOLEAN_TUNNEL_OMEN_IN_TRANSFORMATION
  ⟨20, 39, 102, [704, 203], true⟩,  -- W09_PATTERN_CLOTH_SHADERS_BEFORE_SHADER_CHAPTER
  ⟨25, 59, 64, [380, 668, 280, 183, 386, 569, 302], true⟩,  -- W10_FORM_FINDING_RELAXATION_BEFORE_SOFT_BODIES
  ⟨24, 77, 102, [630, 513, 516, 497, 506, 468, 508, 498, 25, 86, 564, 458, 185, 192, 163, 9], true⟩,  -- W11_RANDOMNESS_PROCEDURAL_GENERATORS
  ⟨19, 59, 59, [673], true⟩  -- W12_VOID_DESCENT_PERLIN_IN_FORM_FINDING
]

theorem every_exception_ends_before_its_concept_begins : waivers.all Waiver.sound = true := by decide +kernel

/-- Every placed work whose kind has a level: ⟨floor, work, level⟩. -/
def uses : List Use := [
  ⟨1, 471, 1⟩, ⟨2, 5, 6⟩, ⟨2, 235, 1⟩, ⟨2, 116, 1⟩, ⟨2, 166, 1⟩, ⟨2, 229, 1⟩, ⟨2, 29, 6⟩, ⟨3, 46, 1⟩, ⟨3, 318, 1⟩,
  ⟨3, 701, 1⟩, ⟨3, 410, 6⟩, ⟨3, 300, 1⟩, ⟨3, 365, 1⟩, ⟨3, 598, 1⟩, ⟨3, 703, 1⟩, ⟨3, 663, 1⟩, ⟨3, 628, 1⟩,
  ⟨3, 627, 1⟩, ⟨3, 363, 1⟩, ⟨4, 315, 1⟩, ⟨4, 229, 1⟩, ⟨4, 410, 6⟩, ⟨4, 545, 8⟩, ⟨4, 470, 1⟩, ⟨5, 659, 1⟩,
  ⟨6, 700, 1⟩, ⟨7, 221, 1⟩, ⟨7, 220, 1⟩, ⟨7, 229, 1⟩, ⟨7, 150, 1⟩, ⟨7, 615, 1⟩, ⟨8, 535, 1⟩, ⟨8, 100, 1⟩,
  ⟨8, 478, 1⟩, ⟨8, 268, 1⟩, ⟨8, 267, 1⟩, ⟨8, 224, 1⟩, ⟨8, 634, 1⟩, ⟨8, 547, 1⟩, ⟨8, 712, 1⟩, ⟨11, 229, 1⟩,
  ⟨12, 397, 1⟩, ⟨12, 179, 1⟩, ⟨15, 616, 6⟩, ⟨16, 624, 3⟩, ⟨16, 414, 3⟩, ⟨18, 672, 9⟩, ⟨21, 435, 3⟩, ⟨21, 58, 3⟩,
  ⟨21, 79, 3⟩, ⟨23, 656, 3⟩, ⟨25, 383, 3⟩, ⟨25, 385, 3⟩, ⟨25, 384, 3⟩, ⟨26, 483, 1⟩, ⟨27, 55, 4⟩, ⟨27, 608, 1⟩,
  ⟨28, 652, 4⟩, ⟨29, 652, 4⟩, ⟨29, 702, 4⟩, ⟨30, 158, 4⟩, ⟨30, 617, 1⟩, ⟨30, 477, 4⟩, ⟨31, 122, 5⟩, ⟨32, 431, 5⟩,
  ⟨32, 15, 5⟩, ⟨32, 155, 5⟩, ⟨32, 664, 5⟩, ⟨32, 111, 5⟩, ⟨32, 110, 5⟩, ⟨32, 226, 5⟩, ⟨33, 126, 5⟩, ⟨33, 83, 5⟩,
  ⟨34, 492, 5⟩, ⟨34, 215, 5⟩, ⟨34, 121, 5⟩, ⟨34, 494, 5⟩, ⟨35, 670, 5⟩, ⟨35, 467, 5⟩, ⟨35, 293, 5⟩, ⟨35, 30, 5⟩,
  ⟨35, 124, 5⟩, ⟨36, 610, 5⟩, ⟨36, 312, 5⟩, ⟨37, 44, 5⟩, ⟨38, 493, 6⟩, ⟨38, 119, 5⟩, ⟨38, 622, 5⟩, ⟨38, 125, 5⟩,
  ⟨38, 303, 5⟩, ⟨38, 558, 9⟩, ⟨38, 556, 9⟩, ⟨38, 557, 9⟩, ⟨39, 28, 5⟩, ⟨39, 120, 5⟩, ⟨39, 612, 5⟩, ⟨39, 322, 5⟩,
  ⟨39, 301, 5⟩, ⟨39, 584, 5⟩, ⟨39, 585, 5⟩, ⟨39, 123, 5⟩, ⟨39, 299, 5⟩, ⟨39, 298, 5⟩, ⟨39, 127, 5⟩, ⟨39, 406, 5⟩,
  ⟨39, 636, 5⟩, ⟨39, 290, 5⟩, ⟨39, 42, 5⟩, ⟨39, 419, 5⟩, ⟨39, 128, 5⟩, ⟨39, 26, 5⟩, ⟨39, 620, 5⟩, ⟨39, 159, 5⟩,
  ⟨39, 112, 5⟩, ⟨39, 432, 5⟩, ⟨42, 445, 1⟩, ⟨42, 451, 1⟩, ⟨42, 450, 1⟩, ⟨42, 452, 1⟩, ⟨42, 482, 1⟩, ⟨43, 447, 1⟩,
  ⟨43, 698, 1⟩, ⟨43, 204, 1⟩, ⟨43, 450, 1⟩, ⟨43, 651, 1⟩, ⟨43, 451, 1⟩, ⟨43, 453, 8⟩, ⟨43, 448, 1⟩, ⟨43, 449, 1⟩,
  ⟨44, 705, 5⟩, ⟨44, 704, 7⟩, ⟨44, 697, 1⟩, ⟨44, 452, 1⟩, ⟨44, 650, 1⟩, ⟨44, 444, 5⟩, ⟨45, 443, 5⟩, ⟨46, 446, 5⟩,
  ⟨47, 203, 7⟩, ⟨47, 286, 5⟩, ⟨47, 339, 5⟩, ⟨47, 655, 5⟩, ⟨47, 643, 5⟩, ⟨49, 358, 6⟩, ⟨49, 85, 6⟩, ⟨49, 261, 6⟩,
  ⟨49, 263, 6⟩, ⟨49, 101, 6⟩, ⟨49, 256, 6⟩, ⟨49, 323, 6⟩, ⟨49, 219, 6⟩, ⟨50, 249, 6⟩, ⟨50, 258, 6⟩, ⟨50, 251, 6⟩,
  ⟨50, 241, 6⟩, ⟨51, 259, 6⟩, ⟨51, 35, 6⟩, ⟨51, 710, 6⟩, ⟨51, 264, 6⟩, ⟨51, 309, 6⟩, ⟨52, 247, 6⟩, ⟨52, 245, 6⟩,
  ⟨52, 669, 6⟩, ⟨52, 106, 6⟩, ⟨53, 253, 6⟩, ⟨53, 455, 6⟩, ⟨53, 255, 6⟩, ⟨53, 243, 6⟩, ⟨53, 614, 6⟩, ⟨54, 262, 6⟩,
  ⟨55, 250, 6⟩, ⟨55, 248, 6⟩, ⟨55, 257, 6⟩, ⟨55, 246, 6⟩, ⟨55, 434, 6⟩, ⟨56, 254, 6⟩, ⟨57, 242, 6⟩, ⟨57, 260, 6⟩,
  ⟨57, 252, 6⟩, ⟨57, 412, 6⟩, ⟨57, 424, 6⟩, ⟨58, 279, 6⟩, ⟨58, 238, 6⟩, ⟨58, 667, 6⟩, ⟨58, 240, 6⟩, ⟨58, 182, 6⟩,
  ⟨58, 237, 6⟩, ⟨58, 244, 6⟩, ⟨59, 673, 7⟩, ⟨60, 95, 6⟩, ⟨60, 102, 2⟩, ⟨60, 319, 2⟩, ⟨60, 359, 1⟩, ⟨61, 380, 9⟩,
  ⟨61, 668, 9⟩, ⟨61, 280, 9⟩, ⟨62, 96, 6⟩, ⟨62, 278, 8⟩, ⟨62, 633, 1⟩, ⟨63, 183, 9⟩, ⟨63, 386, 9⟩, ⟨63, 327, 1⟩,
  ⟨64, 569, 9⟩, ⟨64, 302, 9⟩, ⟨64, 65, 6⟩, ⟨64, 234, 6⟩, ⟨64, 281, 6⟩, ⟨65, 596, 6⟩, ⟨65, 561, 6⟩, ⟨65, 597, 6⟩,
  ⟨65, 654, 6⟩, ⟨65, 466, 6⟩, ⟨65, 60, 6⟩, ⟨66, 18, 6⟩, ⟨66, 269, 6⟩, ⟨66, 565, 6⟩, ⟨66, 353, 6⟩, ⟨66, 34, 6⟩,
  ⟨66, 36, 6⟩, ⟨66, 1, 6⟩, ⟨67, 591, 6⟩, ⟨67, 595, 6⟩, ⟨67, 594, 6⟩, ⟨67, 619, 6⟩, ⟨68, 666, 6⟩, ⟨68, 27, 6⟩,
  ⟨68, 17, 6⟩, ⟨69, 136, 6⟩, ⟨69, 352, 6⟩, ⟨69, 708, 6⟩, ⟨70, 1, 6⟩, ⟨70, 23, 6⟩, ⟨70, 317, 6⟩, ⟨70, 653, 6⟩,
  ⟨70, 6, 6⟩, ⟨70, 12, 6⟩, ⟨70, 707, 6⟩, ⟨70, 13, 6⟩, ⟨70, 34, 6⟩, ⟨70, 19, 6⟩, ⟨70, 22, 6⟩, ⟨70, 21, 6⟩,
  ⟨70, 491, 6⟩, ⟨70, 95, 6⟩, ⟨70, 353, 6⟩, ⟨71, 7, 6⟩, ⟨71, 61, 6⟩, ⟨72, 171, 6⟩, ⟨72, 344, 6⟩, ⟨72, 551, 6⟩,
  ⟨73, 536, 6⟩, ⟨73, 43, 6⟩, ⟨73, 353, 6⟩, ⟨73, 20, 6⟩, ⟨73, 31, 6⟩, ⟨73, 1, 6⟩, ⟨74, 590, 6⟩, ⟨74, 382, 6⟩,
  ⟨74, 616, 6⟩, ⟨74, 593, 6⟩, ⟨74, 599, 6⟩, ⟨75, 59, 6⟩, ⟨75, 592, 6⟩, ⟨75, 366, 6⟩, ⟨75, 32, 6⟩, ⟨75, 706, 6⟩,
  ⟨76, 41, 6⟩, ⟨76, 43, 6⟩, ⟨76, 552, 6⟩, ⟨76, 366, 6⟩, ⟨76, 314, 6⟩, ⟨76, 321, 6⟩, ⟨76, 178, 6⟩, ⟨76, 64, 6⟩,
  ⟨76, 45, 6⟩, ⟨76, 524, 6⟩, ⟨76, 565, 6⟩, ⟨76, 613, 6⟩, ⟨76, 33, 6⟩, ⟨76, 29, 6⟩, ⟨76, 462, 8⟩, ⟨76, 109, 6⟩,
  ⟨76, 404, 6⟩, ⟨76, 56, 6⟩, ⟨76, 165, 6⟩, ⟨76, 108, 6⟩, ⟨76, 416, 6⟩, ⟨77, 685, 7⟩, ⟨77, 510, 7⟩, ⟨77, 480, 7⟩,
  ⟨77, 502, 7⟩, ⟨77, 600, 7⟩, ⟨77, 684, 7⟩, ⟨77, 683, 7⟩, ⟨77, 500, 7⟩, ⟨77, 515, 7⟩, ⟨77, 507, 7⟩, ⟨77, 504, 7⟩,
  ⟨77, 501, 7⟩, ⟨79, 582, 7⟩, ⟨79, 190, 7⟩, ⟨79, 189, 7⟩, ⟨79, 475, 7⟩, ⟨79, 193, 7⟩, ⟨79, 187, 7⟩, ⟨79, 316, 7⟩,
  ⟨79, 185, 8⟩, ⟨79, 192, 8⟩, ⟨80, 534, 1⟩, ⟨80, 553, 7⟩, ⟨80, 508, 8⟩, ⟨81, 534, 1⟩, ⟨81, 631, 7⟩, ⟨81, 630, 8⟩,
  ⟨81, 130, 7⟩, ⟨81, 635, 7⟩, ⟨82, 503, 7⟩, ⟨82, 498, 8⟩, ⟨83, 316, 7⟩, ⟨83, 24, 1⟩, ⟨83, 25, 8⟩, ⟨84, 513, 8⟩,
  ⟨84, 516, 8⟩, ⟨84, 514, 7⟩, ⟨84, 497, 8⟩, ⟨84, 506, 8⟩, ⟨84, 468, 8⟩, ⟨84, 512, 1⟩, ⟨84, 133, 7⟩, ⟨85, 163, 8⟩,
  ⟨85, 9, 8⟩, ⟨85, 284, 7⟩, ⟨85, 283, 7⟩, ⟨85, 162, 7⟩, ⟨85, 157, 7⟩, ⟨85, 134, 7⟩, ⟨85, 438, 7⟩, ⟨85, 117, 7⟩,
  ⟨86, 86, 8⟩, ⟨86, 588, 7⟩, ⟨86, 137, 7⟩, ⟨87, 564, 8⟩, ⟨87, 458, 8⟩, ⟨87, 194, 8⟩, ⟨87, 153, 8⟩, ⟨87, 511, 1⟩,
  ⟨87, 562, 8⟩, ⟨87, 505, 7⟩, ⟨88, 472, 8⟩, ⟨88, 413, 7⟩, ⟨88, 202, 8⟩, ⟨88, 607, 7⟩, ⟨90, 425, 8⟩, ⟨90, 711, 8⟩,
  ⟨90, 509, 7⟩, ⟨90, 582, 7⟩, ⟨90, 517, 7⟩, ⟨91, 508, 8⟩, ⟨91, 496, 8⟩, ⟨91, 164, 7⟩, ⟨91, 699, 7⟩, ⟨91, 318, 1⟩,
  ⟨92, 518, 1⟩, ⟨92, 682, 8⟩, ⟨92, 37, 8⟩, ⟨92, 16, 8⟩, ⟨92, 289, 8⟩, ⟨92, 532, 7⟩, ⟨93, 14, 8⟩, ⟨94, 428, 8⟩,
  ⟨95, 696, 8⟩, ⟨95, 460, 8⟩, ⟨96, 578, 8⟩, ⟨97, 427, 8⟩, ⟨98, 105, 8⟩, ⟨98, 103, 8⟩, ⟨98, 694, 8⟩, ⟨99, 78, 8⟩,
  ⟨99, 76, 8⟩, ⟨100, 426, 8⟩, ⟨101, 459, 8⟩, ⟨101, 457, 8⟩, ⟨101, 589, 8⟩, ⟨103, 570, 7⟩, ⟨103, 580, 7⟩,
  ⟨104, 571, 7⟩, ⟨104, 579, 7⟩, ⟨104, 310, 7⟩, ⟨104, 216, 7⟩, ⟨104, 97, 7⟩, ⟨104, 688, 3⟩, ⟨104, 687, 3⟩,
  ⟨104, 282, 3⟩, ⟨105, 61, 6⟩, ⟨105, 574, 7⟩, ⟨105, 577, 7⟩, ⟨105, 217, 7⟩, ⟨106, 572, 7⟩, ⟨107, 61, 6⟩,
  ⟨107, 575, 7⟩, ⟨107, 576, 7⟩, ⟨108, 581, 7⟩, ⟨108, 573, 7⟩, ⟨108, 662, 7⟩, ⟨109, 461, 8⟩, ⟨109, 91, 8⟩,
  ⟨109, 356, 8⟩, ⟨109, 364, 8⟩, ⟨109, 93, 8⟩, ⟨109, 549, 8⟩, ⟨110, 621, 8⟩, ⟨111, 87, 8⟩, ⟨111, 89, 8⟩,
  ⟨111, 407, 8⟩, ⟨112, 285, 8⟩, ⟨112, 411, 8⟩, ⟨112, 320, 8⟩, ⟨112, 90, 8⟩, ⟨113, 156, 8⟩, ⟨113, 139, 8⟩,
  ⟨113, 88, 8⟩, ⟨113, 104, 8⟩, ⟨114, 639, 8⟩, ⟨114, 138, 8⟩, ⟨114, 357, 8⟩, ⟨114, 94, 8⟩, ⟨114, 550, 8⟩,
  ⟨115, 91, 8⟩, ⟨115, 586, 8⟩, ⟨116, 567, 8⟩, ⟨116, 92, 8⟩, ⟨116, 160, 8⟩, ⟨116, 693, 8⟩, ⟨117, 277, 8⟩,
  ⟨117, 197, 8⟩, ⟨117, 152, 8⟩, ⟨117, 527, 8⟩, ⟨117, 529, 8⟩, ⟨117, 151, 8⟩, ⟨117, 205, 8⟩, ⟨118, 531, 8⟩,
  ⟨118, 530, 8⟩, ⟨118, 368, 1⟩, ⟨118, 274, 8⟩, ⟨118, 330, 8⟩, ⟨118, 149, 8⟩, ⟨118, 674, 8⟩, ⟨118, 408, 10⟩,
  ⟨119, 98, 8⟩, ⟨119, 199, 8⟩, ⟨119, 198, 8⟩, ⟨119, 271, 8⟩, ⟨119, 618, 8⟩, ⟨120, 272, 8⟩, ⟨120, 587, 8⟩,
  ⟨120, 525, 8⟩, ⟨120, 77, 8⟩, ⟨120, 148, 8⟩, ⟨120, 147, 8⟩, ⟨120, 586, 8⟩, ⟨120, 348, 8⟩, ⟨120, 346, 8⟩,
  ⟨120, 349, 8⟩, ⟨120, 350, 8⟩, ⟨120, 351, 8⟩, ⟨121, 213, 8⟩, ⟨121, 399, 8⟩, ⟨121, 398, 8⟩, ⟨122, 206, 8⟩,
  ⟨122, 292, 8⟩, ⟨122, 641, 8⟩, ⟨122, 207, 8⟩, ⟨122, 543, 8⟩, ⟨122, 544, 8⟩, ⟨123, 275, 8⟩, ⟨123, 709, 8⟩,
  ⟨123, 98, 8⟩, ⟨123, 530, 8⟩, ⟨123, 276, 8⟩, ⟨123, 347, 8⟩, ⟨123, 587, 8⟩, ⟨123, 271, 8⟩, ⟨123, 543, 8⟩,
  ⟨123, 206, 8⟩, ⟨124, 372, 8⟩, ⟨124, 401, 8⟩, ⟨124, 304, 8⟩, ⟨124, 374, 8⟩, ⟨124, 273, 8⟩, ⟨124, 373, 8⟩,
  ⟨125, 439, 8⟩, ⟨125, 4, 8⟩, ⟨125, 0, 8⟩, ⟨125, 374, 8⟩, ⟨125, 409, 8⟩, ⟨125, 375, 8⟩, ⟨126, 638, 8⟩, ⟨126, 3, 8⟩,
  ⟨126, 609, 8⟩, ⟨126, 11, 8⟩, ⟨126, 361, 8⟩, ⟨127, 371, 8⟩, ⟨127, 168, 8⟩, ⟨127, 2, 8⟩, ⟨127, 305, 8⟩,
  ⟨127, 554, 9⟩, ⟨127, 559, 9⟩, ⟨127, 81, 8⟩, ⟨128, 8, 8⟩, ⟨128, 80, 8⟩, ⟨128, 306, 8⟩, ⟨129, 288, 8⟩, ⟨129, 374, 8⟩,
  ⟨129, 80, 8⟩, ⟨129, 375, 8⟩, ⟨130, 266, 8⟩, ⟨130, 265, 8⟩, ⟨131, 632, 7⟩, ⟨131, 311, 8⟩, ⟨131, 444, 5⟩,
  ⟨131, 167, 8⟩, ⟨131, 376, 5⟩, ⟨134, 437, 10⟩, ⟨138, 538, 10⟩, ⟨138, 453, 8⟩, ⟨139, 342, 9⟩, ⟨139, 340, 6⟩,
  ⟨139, 343, 6⟩, ⟨139, 456, 6⟩, ⟨139, 212, 9⟩, ⟨139, 341, 9⟩, ⟨140, 115, 6⟩, ⟨140, 114, 6⟩, ⟨140, 555, 9⟩,
  ⟨140, 558, 9⟩, ⟨140, 113, 9⟩, ⟨141, 227, 9⟩, ⟨141, 115, 6⟩, ⟨141, 537, 6⟩, ⟨142, 606, 6⟩, ⟨142, 82, 6⟩,
  ⟨142, 225, 6⟩, ⟨143, 606, 6⟩, ⟨143, 601, 9⟩, ⟨144, 548, 6⟩, ⟨144, 280, 9⟩, ⟨144, 604, 9⟩, ⟨144, 602, 9⟩,
  ⟨144, 603, 9⟩, ⟨144, 605, 9⟩, ⟨145, 177, 6⟩, ⟨146, 661, 8⟩, ⟨146, 521, 8⟩, ⟨146, 522, 8⟩, ⟨146, 520, 8⟩,
  ⟨146, 640, 9⟩, ⟨148, 677, 9⟩, ⟨148, 695, 8⟩, ⟨149, 676, 9⟩, ⟨149, 208, 8⟩, ⟨149, 642, 9⟩, ⟨149, 388, 8⟩,
  ⟨149, 402, 8⟩, ⟨150, 336, 9⟩, ⟨150, 394, 8⟩, ⟨150, 396, 8⟩, ⟨150, 393, 8⟩, ⟨150, 313, 8⟩, ⟨151, 332, 9⟩,
  ⟨151, 396, 8⟩, ⟨151, 10, 9⟩, ⟨151, 695, 8⟩, ⟨152, 335, 9⟩, ⟨152, 393, 8⟩, ⟨152, 270, 8⟩, ⟨153, 338, 9⟩,
  ⟨153, 389, 8⟩, ⟨153, 391, 8⟩, ⟨153, 395, 8⟩, ⟨154, 334, 9⟩, ⟨154, 379, 9⟩, ⟨155, 331, 9⟩, ⟨155, 392, 8⟩,
  ⟨155, 390, 8⟩, ⟨155, 489, 8⟩, ⟨155, 539, 8⟩, ⟨155, 519, 8⟩, ⟨156, 337, 9⟩, ⟨156, 377, 9⟩, ⟨156, 378, 9⟩,
  ⟨157, 337, 9⟩, ⟨157, 47, 8⟩, ⟨157, 387, 8⟩, ⟨158, 333, 9⟩, ⟨158, 214, 9⟩, ⟨158, 402, 8⟩, ⟨158, 519, 8⟩,
  ⟨158, 417, 8⟩, ⟨158, 403, 9⟩, ⟨159, 326, 9⟩, ⟨161, 146, 9⟩, ⟨161, 145, 9⟩, ⟨161, 144, 9⟩, ⟨161, 637, 9⟩,
  ⟨161, 71, 9⟩, ⟨162, 144, 9⟩, ⟨162, 146, 9⟩, ⟨162, 145, 9⟩, ⟨162, 623, 9⟩, ⟨162, 118, 9⟩, ⟨162, 533, 8⟩,
  ⟨162, 210, 9⟩, ⟨163, 143, 9⟩, ⟨163, 623, 9⟩, ⟨163, 611, 6⟩, ⟨163, 526, 8⟩, ⟨163, 142, 9⟩, ⟨163, 70, 9⟩,
  ⟨163, 563, 8⟩, ⟨163, 72, 9⟩, ⟨163, 74, 9⟩, ⟨163, 118, 9⟩, ⟨163, 211, 9⟩, ⟨163, 528, 9⟩, ⟨164, 49, 9⟩,
  ⟨164, 689, 9⟩, ⟨164, 465, 9⟩, ⟨165, 231, 9⟩, ⟨165, 52, 9⟩, ⟨165, 232, 9⟩, ⟨165, 230, 9⟩, ⟨166, 69, 9⟩,
  ⟨166, 66, 8⟩, ⟨166, 169, 9⟩, ⟨166, 222, 9⟩, ⟨166, 68, 9⟩, ⟨166, 67, 9⟩, ⟨167, 38, 9⟩, ⟨167, 51, 9⟩, ⟨167, 367, 9⟩,
  ⟨167, 418, 9⟩, ⟨167, 50, 9⟩, ⟨168, 53, 9⟩, ⟨168, 54, 9⟩, ⟨169, 441, 9⟩, ⟨169, 649, 9⟩, ⟨169, 223, 9⟩,
  ⟨169, 568, 8⟩, ⟨170, 473, 9⟩, ⟨171, 665, 9⟩, ⟨172, 239, 9⟩, ⟨173, 325, 9⟩, ⟨173, 442, 9⟩, ⟨175, 629, 9⟩,
  ⟨176, 415, 9⟩, ⟨177, 307, 9⟩, ⟨177, 484, 9⟩, ⟨178, 381, 9⟩, ⟨178, 176, 9⟩, ⟨178, 40, 9⟩, ⟨179, 680, 10⟩,
  ⟨179, 429, 10⟩, ⟨179, 196, 10⟩, ⟨180, 681, 10⟩, ⟨180, 369, 10⟩, ⟨181, 184, 10⟩, ⟨181, 626, 10⟩, ⟨181, 625, 10⟩,
  ⟨181, 499, 10⟩, ⟨182, 421, 10⟩, ⟨182, 422, 10⟩, ⟨182, 218, 10⟩, ⟨182, 420, 10⟩, ⟨182, 423, 10⟩, ⟨183, 131, 10⟩,
  ⟨183, 135, 10⟩, ⟨183, 671, 10⟩, ⟨184, 370, 10⟩, ⟨184, 657, 10⟩, ⟨185, 287, 10⟩, ⟨186, 48, 10⟩, ⟨186, 345, 10⟩,
  ⟨186, 201, 10⟩, ⟨188, 430, 2⟩, ⟨188, 154, 2⟩, ⟨188, 180, 2⟩, ⟨188, 324, 2⟩, ⟨188, 541, 2⟩, ⟨189, 566, 10⟩,
  ⟨189, 57, 10⟩, ⟨189, 360, 10⟩, ⟨190, 291, 10⟩, ⟨190, 479, 10⟩, ⟨190, 481, 10⟩, ⟨190, 329, 10⟩, ⟨191, 469, 9⟩,
  ⟨191, 328, 10⟩, ⟨191, 195, 10⟩, ⟨192, 132, 10⟩, ⟨193, 75, 10⟩, ⟨194, 355, 10⟩, ⟨194, 464, 10⟩, ⟨194, 487, 10⟩,
  ⟨195, 295, 10⟩, ⟨195, 355, 10⟩, ⟨195, 464, 10⟩, ⟨195, 485, 10⟩, ⟨195, 433, 10⟩, ⟨195, 487, 10⟩, ⟨195, 294, 10⟩,
  ⟨195, 296, 10⟩, ⟨196, 355, 10⟩, ⟨196, 583, 10⟩, ⟨196, 140, 10⟩, ⟨197, 405, 10⟩, ⟨197, 188, 10⟩, ⟨197, 474, 10⟩,
  ⟨197, 495, 10⟩, ⟨197, 440, 10⟩, ⟨197, 355, 10⟩, ⟨198, 486, 1⟩, ⟨198, 141, 10⟩, ⟨198, 175, 10⟩, ⟨198, 436, 10⟩,
  ⟨198, 107, 10⟩, ⟨198, 463, 10⟩, ⟨198, 63, 10⟩, ⟨198, 161, 10⟩, ⟨198, 129, 10⟩, ⟨199, 542, 10⟩, ⟨199, 233, 10⟩,
  ⟨199, 464, 10⟩, ⟨199, 476, 10⟩, ⟨199, 658, 10⟩, ⟨199, 354, 10⟩, ⟨200, 181, 10⟩, ⟨200, 660, 10⟩, ⟨200, 172, 10⟩,
  ⟨200, 355, 10⟩, ⟨200, 170, 9⟩, ⟨200, 174, 10⟩, ⟨201, 355, 10⟩, ⟨201, 464, 10⟩, ⟨201, 488, 10⟩, ⟨201, 523, 10⟩,
  ⟨201, 487, 10⟩, ⟨202, 295, 10⟩, ⟨202, 487, 10⟩, ⟨202, 490, 8⟩, ⟨202, 186, 10⟩, ⟨202, 191, 10⟩, ⟨202, 308, 1⟩,
  ⟨202, 294, 10⟩, ⟨202, 296, 10⟩, ⟨202, 297, 10⟩, ⟨203, 62, 8⟩, ⟨203, 209, 9⟩, ⟨204, 200, 10⟩, ⟨204, 546, 10⟩,
  ⟨205, 400, 10⟩, ⟨205, 583, 10⟩, ⟨205, 99, 10⟩, ⟨206, 236, 9⟩, ⟨207, 454, 10⟩, ⟨208, 540, 10⟩, ⟨208, 539, 8⟩,
  ⟨209, 228, 9⟩, ⟨209, 73, 9⟩, ⟨209, 84, 9⟩, ⟨210, 173, 10⟩, ⟨210, 487, 10⟩, ⟨210, 39, 10⟩, ⟨212, 560, 1⟩
]

def early (u : Use) : Bool := Nat.blt (levelOf u.floor) u.level
def excused (u : Use) : Bool := waivers.any (fun x => x.covers u)

set_option maxRecDepth 100000 in
theorem works_that_stand_early : (uses.filter early).length = 73 := by decide +kernel

set_option maxRecDepth 100000 in
theorem early_and_excused : (uses.filter (fun u => early u && excused u)).length = 32 := by decide +kernel

/-! The 41 early works no declared exception covers, by floor:

  floor   4  Point_Trace                          room_grammar                       kind procedural, level 8 on a level 1 floor
  floor  15  Trans_Translation                    stair_caster                       kind wavefunctions, level 6 on a level 3 floor
  floor  38  Color_Walls                          rainbow_hallway                    kind waves, level 6 on a level 5 floor
  floor  38  Color_Walls                          scaffold_net_tied                  kind soft_bodies, level 9 on a level 5 floor
  floor  38  Color_Walls                          scaffold_net_orange                kind soft_bodies, level 9 on a level 5 floor
  floor  38  Color_Walls                          scaffold_net_overlap               kind soft_bodies, level 9 on a level 5 floor
  floor  43  Array_Patterns                       pattern_tunnel_machine             kind procedural, level 8 on a level 5 floor
  floor  62  FormFinding_Equilibrium              fractal_truss_tower                kind fractals, level 8 on a level 6 floor
  floor  76  WaveFunctions_Synthesis_Lab          petri_dish_worms                   kind emergence, level 8 on a level 6 floor
  floor  87  Random_Space_Geometry                env_one                            kind procedural, level 8 on a level 7 floor
  floor  87  Random_Space_Geometry                curl_noise_particles               kind procedural, level 8 on a level 7 floor
  floor  87  Random_Space_Geometry                sculpt_one                         kind procedural, level 8 on a level 7 floor
  floor  88  Randomness_Examples_of_Randomness    pollock_painting_in_3d             kind procedural, level 8 on a level 7 floor
  floor  88  Randomness_Examples_of_Randomness    extreme_randomness                 kind procedural, level 8 on a level 7 floor
  floor  90  Random_Space                         noise_mixer                        kind procedural, level 8 on a level 7 floor
  floor  90  Random_Space                         worley_noise                       kind procedural, level 8 on a level 7 floor
  floor  91  Random_Game                          random_doors                       kind procedural, level 8 on a level 7 floor
  floor  92  Random_Noise_Types                   void_noise_spacing                 kind emergence, level 8 on a level 7 floor
  floor  92  Random_Noise_Types                   WhiteNoiseGallery                  kind procedural, level 8 on a level 7 floor
  floor  92  Random_Noise_Types                   NoiseColors3D                      kind procedural, level 8 on a level 7 floor
  floor  92  Random_Noise_Types                   geometry_noise                     kind procedural, level 8 on a level 7 floor
  floor  93  Noise_Columns                        MeltingBerniniScene                kind procedural, level 8 on a level 7 floor
  floor  94  Noise_One                            noisetorus                         kind procedural, level 8 on a level 7 floor
  floor  95  Noise_Voxel                          voxelnoise                         kind procedural, level 8 on a level 7 floor
  floor  95  Noise_Voxel                          perlin_terrain_sculptor            kind procedural, level 8 on a level 7 floor
  floor  96  Noise_6_Wall                         shader_noise_space                 kind procedural, level 8 on a level 7 floor
  floor  97  Noise_Inside_Noise                   noisesphere                        kind procedural, level 8 on a level 7 floor
  floor  98  Noise_Cellular                       cellular_womb_space                kind procedural, level 8 on a level 7 floor
  floor  98  Noise_Cellular                       cellular_atrium_space              kind procedural, level 8 on a level 7 floor
  floor  98  Noise_Cellular                       voronoi_strands                    kind procedural, level 8 on a level 7 floor
  floor  99  Noise_Box                            box_shell_space                    kind procedural, level 8 on a level 7 floor
  floor  99  Noise_Box                            box_atrium_space                   kind procedural, level 8 on a level 7 floor
  floor 100  Noise_Space_10                       noise_space                        kind procedural, level 8 on a level 7 floor
  floor 101  Noise_Perlin_Simplex                 perlin_noise_terrain               kind procedural, level 8 on a level 7 floor
  floor 101  Noise_Perlin_Simplex                 perlin_noise                       kind procedural, level 8 on a level 7 floor
  floor 101  Noise_Perlin_Simplex                 simplex_noise                      kind procedural, level 8 on a level 7 floor
  floor 118  Fractal_RecursiveTrees               mobius_world                       kind non_euclidean, level 10 on a level 8 floor
  floor 127  LSystems_Architecture                scaffold_net_frame                 kind soft_bodies, level 9 on a level 8 floor
  floor 127  LSystems_Architecture                scaffold_net_tower                 kind soft_bodies, level 9 on a level 8 floor
  floor 134  PG_Branching_Growth                  organic_space                      kind non_euclidean, level 10 on a level 8 floor
  floor 138  PG_Mirrored_Patterns                 rhizomatic_maze_space              kind non_euclidean, level 10 on a level 8 floor
-/

set_option maxRecDepth 100000 in
/-- The declared exceptions do not cover the tower: these ⟨floor, work⟩ stand early and undeclared. -/
theorem the_exceptions_do_not_cover_the_tower :
    (uses.filter (fun u => early u && !excused u)).map (fun u => (u.floor, u.work)) = [
      (4, 545), (15, 616), (38, 493), (38, 558), (38, 556), (38, 557), (43, 453), (62, 278), (76, 462), (87, 194),
      (87, 153), (87, 562), (88, 472), (88, 202), (90, 425), (90, 711), (91, 496), (92, 682), (92, 37), (92, 16),
      (92, 289), (93, 14), (94, 428), (95, 696), (95, 460), (96, 578), (97, 427), (98, 105), (98, 103), (98, 694),
      (99, 78), (99, 76), (100, 426), (101, 459), (101, 457), (101, 589), (118, 408), (127, 554), (127, 559),
      (134, 437), (138, 538)
    ] := by decide +kernel

/-- Exceptions that excuse no work standing in the tower today: W04_GPU_SCATTER_IN_SPHERE_FIELD. -/
theorem exceptions_spent_on_nothing :
    [3].all (fun i => match pick waivers i with
      | some x => !(uses.any (fun u => early u && x.covers u))
      | none => false) = true := by decide +kernel

/-- The same walk as for the names, with levels in place of names: a floor introduces its level when it
    is the first of that level, and uses the levels of the works on it. Over nothing it breaks on
    floor 2 (Point_Coordinates), which holds a work of level 6. Exceptions cannot mend a walk: they are not givens. -/
def levelWalk : List Hall := [
  ⟨0, [1], []⟩, ⟨1, [], [1]⟩, ⟨2, [], [1, 6]⟩, ⟨3, [], [1, 6]⟩, ⟨4, [], [1, 6, 8]⟩, ⟨5, [2], [1]⟩, ⟨6, [], [1]⟩,
  ⟨7, [], [1]⟩, ⟨8, [], [1]⟩, ⟨9, [], []⟩, ⟨10, [], []⟩, ⟨11, [], [1]⟩, ⟨12, [], [1]⟩, ⟨13, [3], []⟩, ⟨14, [], []⟩,
  ⟨15, [], [6]⟩, ⟨16, [], [3]⟩, ⟨17, [], []⟩, ⟨18, [], [9]⟩, ⟨19, [], []⟩, ⟨20, [], []⟩, ⟨21, [], [3]⟩, ⟨22, [], []⟩,
  ⟨23, [], [3]⟩, ⟨24, [], []⟩, ⟨25, [4], [3]⟩, ⟨26, [], [1]⟩, ⟨27, [], [1, 4]⟩, ⟨28, [], [4]⟩, ⟨29, [], [4]⟩,
  ⟨30, [], [1, 4]⟩, ⟨31, [5], [5]⟩, ⟨32, [], [5]⟩, ⟨33, [], [5]⟩, ⟨34, [], [5]⟩, ⟨35, [], [5]⟩, ⟨36, [], [5]⟩,
  ⟨37, [], [5]⟩, ⟨38, [], [5, 6, 9]⟩, ⟨39, [], [5]⟩, ⟨40, [], []⟩, ⟨41, [], []⟩, ⟨42, [], [1]⟩, ⟨43, [], [1, 8]⟩,
  ⟨44, [], [1, 5, 7]⟩, ⟨45, [], [5]⟩, ⟨46, [], [5]⟩, ⟨47, [], [5, 7]⟩, ⟨48, [6], []⟩, ⟨49, [], [6]⟩, ⟨50, [], [6]⟩,
  ⟨51, [], [6]⟩, ⟨52, [], [6]⟩, ⟨53, [], [6]⟩, ⟨54, [], [6]⟩, ⟨55, [], [6]⟩, ⟨56, [], [6]⟩, ⟨57, [], [6]⟩,
  ⟨58, [], [6]⟩, ⟨59, [], [7]⟩, ⟨60, [], [1, 2, 6]⟩, ⟨61, [], [9]⟩, ⟨62, [], [1, 6, 8]⟩, ⟨63, [], [1, 9]⟩,
  ⟨64, [], [6, 9]⟩, ⟨65, [], [6]⟩, ⟨66, [], [6]⟩, ⟨67, [], [6]⟩, ⟨68, [], [6]⟩, ⟨69, [], [6]⟩, ⟨70, [], [6]⟩,
  ⟨71, [], [6]⟩, ⟨72, [], [6]⟩, ⟨73, [], [6]⟩, ⟨74, [], [6]⟩, ⟨75, [], [6]⟩, ⟨76, [], [6, 8]⟩, ⟨77, [7], [7]⟩,
  ⟨78, [], []⟩, ⟨79, [], [7, 8]⟩, ⟨80, [], [1, 7, 8]⟩, ⟨81, [], [1, 7, 8]⟩, ⟨82, [], [7, 8]⟩, ⟨83, [], [1, 7, 8]⟩,
  ⟨84, [], [1, 7, 8]⟩, ⟨85, [], [7, 8]⟩, ⟨86, [], [7, 8]⟩, ⟨87, [], [1, 7, 8]⟩, ⟨88, [], [7, 8]⟩, ⟨89, [], []⟩,
  ⟨90, [], [7, 8]⟩, ⟨91, [], [1, 7, 8]⟩, ⟨92, [], [1, 7, 8]⟩, ⟨93, [], [8]⟩, ⟨94, [], [8]⟩, ⟨95, [], [8]⟩,
  ⟨96, [], [8]⟩, ⟨97, [], [8]⟩, ⟨98, [], [8]⟩, ⟨99, [], [8]⟩, ⟨100, [], [8]⟩, ⟨101, [], [8]⟩, ⟨102, [], []⟩,
  ⟨103, [], [7]⟩, ⟨104, [], [3, 7]⟩, ⟨105, [], [6, 7]⟩, ⟨106, [], [7]⟩, ⟨107, [], [6, 7]⟩, ⟨108, [], [7]⟩,
  ⟨109, [8], [8]⟩, ⟨110, [], [8]⟩, ⟨111, [], [8]⟩, ⟨112, [], [8]⟩, ⟨113, [], [8]⟩, ⟨114, [], [8]⟩, ⟨115, [], [8]⟩,
  ⟨116, [], [8]⟩, ⟨117, [], [8]⟩, ⟨118, [], [1, 8, 10]⟩, ⟨119, [], [8]⟩, ⟨120, [], [8]⟩, ⟨121, [], [8]⟩,
  ⟨122, [], [8]⟩, ⟨123, [], [8]⟩, ⟨124, [], [8]⟩, ⟨125, [], [8]⟩, ⟨126, [], [8]⟩, ⟨127, [], [8, 9]⟩, ⟨128, [], [8]⟩,
  ⟨129, [], [8]⟩, ⟨130, [], [8]⟩, ⟨131, [], [5, 7, 8]⟩, ⟨132, [], []⟩, ⟨133, [], []⟩, ⟨134, [], [10]⟩, ⟨135, [], []⟩,
  ⟨136, [], []⟩, ⟨137, [], []⟩, ⟨138, [], [8, 10]⟩, ⟨139, [9], [6, 9]⟩, ⟨140, [], [6, 9]⟩, ⟨141, [], [6, 9]⟩,
  ⟨142, [], [6]⟩, ⟨143, [], [6, 9]⟩, ⟨144, [], [6, 9]⟩, ⟨145, [], [6]⟩, ⟨146, [], [8, 9]⟩, ⟨147, [], []⟩,
  ⟨148, [], [8, 9]⟩, ⟨149, [], [8, 9]⟩, ⟨150, [], [8, 9]⟩, ⟨151, [], [8, 9]⟩, ⟨152, [], [8, 9]⟩, ⟨153, [], [8, 9]⟩,
  ⟨154, [], [9]⟩, ⟨155, [], [8, 9]⟩, ⟨156, [], [9]⟩, ⟨157, [], [8, 9]⟩, ⟨158, [], [8, 9]⟩, ⟨159, [], [9]⟩,
  ⟨160, [], []⟩, ⟨161, [], [9]⟩, ⟨162, [], [8, 9]⟩, ⟨163, [], [6, 8, 9]⟩, ⟨164, [], [9]⟩, ⟨165, [], [9]⟩,
  ⟨166, [], [8, 9]⟩, ⟨167, [], [9]⟩, ⟨168, [], [9]⟩, ⟨169, [], [8, 9]⟩, ⟨170, [], [9]⟩, ⟨171, [], [9]⟩,
  ⟨172, [], [9]⟩, ⟨173, [], [9]⟩, ⟨174, [], []⟩, ⟨175, [], [9]⟩, ⟨176, [], [9]⟩, ⟨177, [], [9]⟩, ⟨178, [], [9]⟩,
  ⟨179, [10], [10]⟩, ⟨180, [], [10]⟩, ⟨181, [], [10]⟩, ⟨182, [], [10]⟩, ⟨183, [], [10]⟩, ⟨184, [], [10]⟩,
  ⟨185, [], [10]⟩, ⟨186, [], [10]⟩, ⟨187, [], []⟩, ⟨188, [], [2]⟩, ⟨189, [], [10]⟩, ⟨190, [], [10]⟩,
  ⟨191, [], [9, 10]⟩, ⟨192, [], [10]⟩, ⟨193, [], [10]⟩, ⟨194, [], [10]⟩, ⟨195, [], [10]⟩, ⟨196, [], [10]⟩,
  ⟨197, [], [10]⟩, ⟨198, [], [1, 10]⟩, ⟨199, [], [10]⟩, ⟨200, [], [9, 10]⟩, ⟨201, [], [10]⟩, ⟨202, [], [1, 8, 10]⟩,
  ⟨203, [], [8, 9]⟩, ⟨204, [], [10]⟩, ⟨205, [], [10]⟩, ⟨206, [], [9]⟩, ⟨207, [], [10]⟩, ⟨208, [], [8, 10]⟩,
  ⟨209, [], [9]⟩, ⟨210, [], [10]⟩, ⟨211, [], []⟩, ⟨212, [], [1]⟩, ⟨213, [], []⟩
]

set_option maxRecDepth 100000 in
theorem the_level_walk_first_breaks : firstGap [] levelWalk = some (2, 6) := by decide +kernel

/-! ## The authored tree of works

`commons/void/capacity-artifacts.json` (updated 2026-10-28): 354 works, of which 268 are inserted in a hall of
today's tower (25 halls, floors 0 to 65), and 411 develop / combine edges. Its own rule: an edge is an
editorial choice, not proof of code inheritance. Here a hall introduces the works inserted in it and uses
the works its own are developed from or combined out of; the 151 associate edges run sideways and are
not read. The tree is checked against its own insertion floors, not against where works stand today.

LATE: used on a floor above the one that inserts it
    36  construction_cube   (inserted on floor 7, Point_Animatedcube; used on floor 6, Primitives_Polythedra)

UNPLACED: a source of an edge that is inserted in no hall
    50  grab_trihedron   (first used on floor 6, Primitives_Polythedra)
   152  tetrahedron_blocker   (first used on floor 8, Primitives_Ignorance)
   151  tc   (first used on floor 15, Trans_Translation)
    78  pallet_hand_kit   (first used on floor 25, Logic_Event)
   121  row_3_x   (first used on floor 26, Array)

-/

def worksTree : List Hall := [
  ⟨0, [48],
     []⟩,  -- Point_Zero
  ⟨1, [101],
     [48]⟩,  -- Point_One
  ⟨2, [100],
     [101]⟩,  -- Point_Coordinates
  ⟨3, [55, 53, 54, 264, 38, 266, 51, 156, 157, 158, 52, 2, 259, 56, 150, 148, 149, 147, 130, 131, 87, 85],
     [100]⟩,  -- Point_Lines
  ⟨4, [40, 99, 263, 160, 162, 161, 255],
     [48, 100, 101, 156, 150]⟩,  -- Point_Trace
  ⟨5, [41, 258, 120, 37, 146, 153, 154, 155, 262, 8, 3, 257, 122, 123, 126, 80, 270, 267],
     [40, 55, 162, 130, 131]⟩,  -- Point_Triangle_Context
  ⟨6, [272, 0, 1, 119, 35, 163, 79, 124, 125, 89, 86, 265, 49],
     [50, 36, 130, 131]⟩,  -- Primitives_Polythedra
  ⟨7, [102, 268, 36, 62, 63, 64, 61, 66, 144, 269, 39, 9, 46, 271, 82, 83, 88],
     [50, 272, 263, 101, 160, 146, 257]⟩,  -- Point_Animatedcube
  ⟨8, [95, 143, 98, 93, 97, 94, 96, 136, 137, 138, 139, 140, 141, 142, 5],
     [152, 36, 101, 162]⟩,  -- Primitives_Ignorance
  ⟨9, [10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 84, 47, 77, 81],
     [36, 143]⟩,  -- Primitives_Columns
  ⟨10, [261, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 7, 59, 260],
     [263, 272, 36, 153]⟩,  -- Primitives_Profiles
  ⟨11, [104, 105, 103],
     [112]⟩,  -- Primitives_Portals
  ⟨12, [45, 44, 42, 43, 74, 72, 71, 73, 70, 75],
     [37, 36, 272, 153, 158, 156, 130, 131, 122, 124, 125, 123, 126]⟩,  -- Primitives_Melencolia
  ⟨13, [176, 173, 179, 177, 178, 174, 175, 169, 170, 171, 172, 166, 167, 164, 165, 168],
     [36, 157]⟩,  -- Trans_Pre
  ⟨14, [235, 222, 223, 180, 253],
     [268, 36]⟩,  -- Trans_Introduction
  ⟨15, [230, 231, 229, 233, 228, 232, 234, 224, 225, 227, 226, 76, 145, 4, 92, 91, 256, 242, 247, 251, 252, 248, 250, 249, 246, 244, 243, 238, 236, 239, 240, 245, 237, 254, 135],
     [36, 272, 153, 72, 157, 162, 158, 38, 151]⟩,  -- Trans_Translation
  ⟨16, [183, 184, 181, 185, 186, 189, 188, 187, 192, 182, 190, 193, 191, 241],
     [36, 157]⟩,  -- Trans_Rotation
  ⟨21, [202, 194, 199, 197, 198, 196, 200, 195, 201],
     [36, 157]⟩,  -- Trans_Scale
  ⟨22, [207, 204, 205, 203, 206, 208],
     [36]⟩,  -- Trans_Body
  ⟨23, [216, 218, 217, 211, 209, 220, 219, 212, 210, 214, 215, 213, 221],
     [36, 157]⟩,  -- Trans_Pit
  ⟨24, [128, 129, 127],
     [75]⟩,  -- Trans_Playground
  ⟨25, [67, 69, 68, 58, 57],
     [66, 261, 78]⟩,  -- Logic_Event
  ⟨26, [60],
     [121]⟩,  -- Array
  ⟨48, [65],
     []⟩,  -- Vectors_Act1_WhatAVectorIs
  ⟨65, [133, 132, 134, 159, 90, 6],
     [157, 36, 153]⟩  -- WaveFunctions_Intro
]

def worksGivens : List Nat := [36, 50, 152, 151, 78, 121]

set_option maxRecDepth 100000 in
/-- Over nothing the works tree first breaks on floor 6 (Primitives_Polythedra), at `grab_trihedron`. -/
theorem the_works_tree_first_breaks : firstGap [] worksTree = some (6, 50) := by decide +kernel

set_option maxRecDepth 100000 in
/-- With the 1 late and 5 unplaced works given, it closes. -/
theorem the_works_tree_closes_over_its_givens : Closed worksGivens worksTree := by decide +kernel

/-! ## What each statement rests on -/

#print axioms a_first_use_forces_a_given
#print axioms closed_iff_introduced_before_used
#print axioms more_givens_never_break_a_walk
#print axioms a_closed_walk_holds_what_it_uses
#print axioms a_track_that_keeps_its_sources_closes
#print axioms one_home_of_allDifferent
#print axioms a_closing_track_keeps_the_one_home
#print axioms fewer_uses_never_break_a_walk
#print axioms tower_closes_over_its_givens
#print axioms tower_does_not_close_over_nothing
#print axioms every_name_has_one_home
#print axioms in_the_tower_everything_is_introduced_before_it_is_used
#print axioms in_the_tower_a_track_that_keeps_its_sources_closes
#print axioms in_the_tower_no_closing_track_skips_a_home
#print axioms the_tower_closes_with_the_study_folders
#print axioms trackA_first_gap_by_hand
#print axioms trackA_closes_with_folders
#print axioms trackB_first_gap_by_hand
#print axioms trackB_first_gap_with_folders
#print axioms trackB_repaired_closes_with_folders
#print axioms trackC_first_gap_by_hand
#print axioms trackC_first_gap_with_folders
#print axioms trackC_repaired_closes_with_folders
#print axioms alone_by_hand_stand_alone
#print axioms every_track_closes_by_hand
#print axioms no_hall_can_be_left_out_by_hand
#print axioms every_hall_is_counted_by_hand
#print axioms alone_with_folders_stand_alone
#print axioms every_track_closes_with_folders
#print axioms no_hall_can_be_left_out_with_folders
#print axioms every_hall_is_counted_with_folders
#print axioms every_station_stands_where_its_file_is_printed
#print axioms the_station_walk_first_gap_by_hand
#print axioms the_station_walk_closes_with_folders
#print axioms the_completed_station_walk_closes_by_hand
#print axioms the_levels_rise_to_floor_211
#print axioms the_appended_halls_fall_back
#print axioms the_gate_rises
#print axioms a_sound_exception_is_spent_before_the_introduction
#print axioms every_exception_ends_before_its_concept_begins
#print axioms works_that_stand_early
#print axioms early_and_excused
#print axioms the_exceptions_do_not_cover_the_tower
#print axioms exceptions_spent_on_nothing
#print axioms the_level_walk_first_breaks
#print axioms the_works_tree_first_breaks
#print axioms the_works_tree_closes_over_its_givens

end AdaTree
