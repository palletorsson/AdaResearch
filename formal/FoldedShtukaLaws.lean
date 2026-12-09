import KnowledgeTreeLaws
import AdaQueerLogic

/-!
# FoldedShtukaLaws: Dimensional Unfolding Along a Dependent Knowledge Tree

Hand-written, zero repo data, core Lean 4 only (no Mathlib), zero `sorry`.
Imports `KnowledgeTreeLaws` (`AdaTree`) and `AdaQueerLogic` (`AdaLogic`) without
duplicating a single definition.

## Core Thesis

Instead of treating a 214-floor tower as unrelated rooms of props, model the entire
tower as **one folded higher-dimensional Shtuka** whose hidden dimensions (`ShtukaAxis`)
unfold one by one as a visitor descends through halls that introduce their prerequisites:

1. **No premature cut (`locked_axis_blocks_slice`)**:
   A higher-dimensional prefab slice is reachable only once every axis it turns has had
   all its prerequisite names introduced along the walk.
2. **Monotonic unfolding (`descent_preserves_unfolded`, `descent_monotone_dim`)**:
   Descending further along a walk never closes an already-unfolded dimension; the count
   of unfolded dimensions (`foldedDim`) is monotonically non-decreasing.
3. **Gate floors strictly open new dimensions (`gate_strictly_unfolds_dim`)**:
   Passing a gate hall that supplies the missing prerequisites of a previously folded
   axis strictly increases the Shtuka's unfolded dimensionality (`foldedDim` rises by ≥ 1).
4. **Dimensional collapse forces `AdaLogic.Erasure` (`projection_commits_erasure`)**:
   Any lower-dimensional projection that drops a hidden coordinate `h : H` with at least
   two distinct values (e.g. `4D Monolith` vs `5D Lattice`, or `Crystal` vs `Gyroid`)
   necessarily commits `AdaLogic.Erasure` and is `¬ AdaLogic.Faithful`.
5. **Folded Timeline Ladder (`tower_unfolding_ladder`)**:
   A concrete, kernel-checked witness of an 8-stage tower ladder unfolding strictly
   `0 < 1 < 2 < 3 < 4 < 5 < 6 < 7` dimensions from `F000` (Point) through `F003` (Plank),
   `F005` (Wedge/Column), `F011` (Arch/Crate), `F031` (Chromatic Gate), `F067` (Twist),
   `F148` (Isosurfaces / Marching Cubes), to `F210` (6D `wv` Rotation & Reversible Refold).

Check with Lean 4 core:
    $env:LEAN_PATH = "formal"; lean formal/FoldedShtukaLaws.lean
-/

namespace AdaShtuka

open AdaTree
open AdaLogic

/-! ## 1. Folded Axes and Dimensionality -/

/-- One geometric or structural dimension of the folded Shtuka, unlocked once every
    prerequisite name in `requires` is present in the visitor's held vocabulary. -/
structure ShtukaAxis where
  id       : Nat
  requires : List Nat
  deriving Repr, DecidableEq

/-- An axis is unfolded when all of its prerequisites are held. -/
def Unfolded (held : List Nat) (ax : ShtukaAxis) : Prop :=
  ∀ r, r ∈ ax.requires → r ∈ held

/-- Computable boolean mirror of `Unfolded`. -/
def isUnfolded (held : List Nat) (ax : ShtukaAxis) : Bool :=
  ax.requires.all (fun r => held.contains r)

theorem isUnfolded_eq_true_iff (held : List Nat) (ax : ShtukaAxis) :
    isUnfolded held ax = true ↔ Unfolded held ax := by
  unfold isUnfolded Unfolded
  simp [List.all_eq_true, List.contains_eq_mem]

instance (held : List Nat) (ax : ShtukaAxis) : Decidable (Unfolded held ax) :=
  decidable_of_iff (isUnfolded held ax = true) (isUnfolded_eq_true_iff held ax)

/-- The subset of axes currently unfolded under vocabulary `held`. -/
def unfoldedAxes (held : List Nat) (axes : List ShtukaAxis) : List ShtukaAxis :=
  axes.filter (isUnfolded held)

/-- The current unfolded dimensionality of the Shtuka at vocabulary `held`. -/
def foldedDim (held : List Nat) (axes : List ShtukaAxis) : Nat :=
  (unfoldedAxes held axes).length

/-- The vocabulary accumulated after descending `walk` from initial `base`
    (matching the exact left-fold order of `AdaTree.firstGap`). -/
def heldAfter (base : List Nat) : List Hall → List Nat
  | [] => base
  | h :: rest => heldAfter (h.intro ++ base) rest

/-! ## 2. Monotonicity and Strict Gate-Floor Unfolding -/

private theorem subset_filter_length_le {α : Type} (p q : α → Bool)
    (hsub : ∀ a, p a = true → q a = true) :
    ∀ xs : List α, (xs.filter p).length ≤ (xs.filter q).length
  | [] => Nat.le_refl 0
  | x :: xs => by
    have ih := subset_filter_length_le p q hsub xs
    by_cases hp : p x = true
    · have hq : q x = true := hsub x hp
      simp [List.filter, hp, hq]
      exact ih
    · have hpF : p x = false := Bool.eq_false_iff.mpr hp
      cases hq : q x
      · simp [List.filter, hpF, hq]; exact ih
      · simp [List.filter, hpF, hq]; exact Nat.le_succ_of_le ih

private theorem subset_filter_length_lt {α : Type} (p q : α → Bool)
    (hsub : ∀ a, p a = true → q a = true) :
    ∀ xs : List α, ∀ w, w ∈ xs → p w = false → q w = true →
      (xs.filter p).length < (xs.filter q).length
  | [], _, hw, _, _ => nomatch hw
  | x :: xs, w, hw, hpw, hqw => by
    cases hw with
    | head =>
      have hle := subset_filter_length_le p q hsub xs
      simp [List.filter, hpw, hqw]
      exact Nat.lt_succ_of_le hle
    | tail _ hmem =>
      have ih := subset_filter_length_lt p q hsub xs w hmem hpw hqw
      by_cases hp : p x = true
      · have hq : q x = true := hsub x hp
        simp [List.filter, hp, hq]
        exact ih
      · have hpF : p x = false := Bool.eq_false_iff.mpr hp
        cases hq : q x
        · simp [List.filter, hpF, hq]; exact ih
        · simp [List.filter, hpF, hq]; exact Nat.lt_succ_of_lt ih

/-- Law 1: If vocabulary `held₁` is contained in `held₂`, every axis unfolded at `held₁`
    remains unfolded at `held₂`. -/
theorem monotone_unfolded {held₁ held₂ : List Nat}
    (hsub : ∀ x, x ∈ held₁ → x ∈ held₂) (ax : ShtukaAxis) :
    Unfolded held₁ ax → Unfolded held₂ ax := by
  intro hunf r hr
  exact hsub r (hunf r hr)

/-- Law 2: Descending one more hall never closes an already-unfolded axis. -/
theorem descent_preserves_unfolded (held : List Nat) (h : Hall) (ax : ShtukaAxis) :
    Unfolded held ax → Unfolded (h.intro ++ held) ax :=
  monotone_unfolded (fun _ hx => List.mem_append_right h.intro hx) ax

/-- Law 3: Every name held before a walk is still held after descending `walk`. -/
theorem held_subset_heldAfter : ∀ (walk : List Hall) (base : List Nat) (x : Nat),
    x ∈ base → x ∈ heldAfter base walk
  | [], _, _, hx => hx
  | h :: rest, base, x, hx =>
    held_subset_heldAfter rest (h.intro ++ base) x (List.mem_append_right h.intro hx)

/-- Law 4: Descending any suffix of halls monotonically grows (never shrinks)
    the unfolded dimensionality of the Shtuka. -/
theorem descent_monotone_dim (base : List Nat) (walk : List Hall) (axes : List ShtukaAxis) :
    foldedDim base axes ≤ foldedDim (heldAfter base walk) axes := by
  unfold foldedDim unfoldedAxes
  apply subset_filter_length_le
  intro ax htrue
  rw [isUnfolded_eq_true_iff] at htrue ⊢
  exact monotone_unfolded (fun x hx => held_subset_heldAfter walk base x hx) ax htrue

/-- Law 5 (Gate Floor Theorem): Passing a gate hall `h` that supplies the missing
    prerequisites of a previously folded axis `ax ∈ axes` strictly increases the
    Shtuka's unfolded dimensionality. -/
theorem gate_strictly_unfolds_dim (held : List Nat) (h : Hall)
    (axes : List ShtukaAxis) (ax : ShtukaAxis)
    (hmem : ax ∈ axes)
    (hlocked : ¬ Unfolded held ax)
    (hunlocked : Unfolded (h.intro ++ held) ax) :
    foldedDim held axes < foldedDim (h.intro ++ held) axes := by
  unfold foldedDim unfoldedAxes
  have hp : isUnfolded held ax = false := by
    cases hc : isUnfolded held ax
    · rfl
    · exfalso; exact hlocked ((isUnfolded_eq_true_iff held ax).mp hc)
  have hq : isUnfolded (h.intro ++ held) ax = true :=
    (isUnfolded_eq_true_iff (h.intro ++ held) ax).mpr hunlocked
  apply subset_filter_length_lt (isUnfolded held) (isUnfolded (h.intro ++ held)) _ axes ax hmem hp hq
  intro a ha
  rw [isUnfolded_eq_true_iff] at ha ⊢
  exact descent_preserves_unfolded held h a ha

/-! ## 3. Reachable Prefab Slices -/

/-- A prefab slice drawn from the higher-dimensional Shtuka, naming the axes it turns. -/
structure PrefabSlice where
  name     : Nat
  usedAxes : List ShtukaAxis
  deriving Repr, DecidableEq

/-- A prefab slice is reachable at vocabulary `held` iff every axis it turns is unfolded. -/
def Reachable (held : List Nat) (s : PrefabSlice) : Prop :=
  ∀ ax, ax ∈ s.usedAxes → Unfolded held ax

/-- Law 6 (No Premature Slice): If any axis turned by a prefab requires a name `r`
    not yet present in `held`, that prefab slice is provably unreachable. -/
theorem locked_axis_blocks_slice (held : List Nat) (s : PrefabSlice)
    (ax : ShtukaAxis) (r : Nat)
    (hax : ax ∈ s.usedAxes) (hr : r ∈ ax.requires) (hmiss : r ∉ held) :
    ¬ Reachable held s := by
  intro hreach
  exact hmiss (hreach ax hax r hr)

/-- Law 7 (Reachability Persists Downward): Any prefab reachable on an upper floor
    remains reachable on every lower floor. -/
theorem descent_preserves_reachable (base : List Nat) (walk : List Hall) (s : PrefabSlice) :
    Reachable base s → Reachable (heldAfter base walk) s := by
  intro hreach ax hax
  exact monotone_unfolded (fun x hx => held_subset_heldAfter walk base x hx) ax (hreach ax hax)

/-! ## 4. Bridge to `AdaLogic`: Collapsing a Hidden Dimension Forces `Erasure` -/

/-- Law 8 (Projection Erasure Theorem): Model a higher-dimensional body as a product
    `V × H` of a visible lower-dimensional slice `V` and a hidden coordinate `H`
    (such as Axis 4 `w` or Axis 5 `v`). Whenever the hidden dimension has at least two
    distinct states `h₁ ≠ h₂`, ANY `Intelligence (V × H) C` whose encoder factors through
    the visible projection alone (`encode (v, h) = proj v`) commits `AdaLogic.Erasure`
    and cannot be `AdaLogic.Faithful`. -/
theorem projection_commits_erasure {V H C : Type}
    (I : Intelligence (V × H) C) (proj : V → C)
    (hproj : ∀ v h, I.encode (v, h) = proj v)
    (v₀ : V) (h₁ h₂ : H) (hne : h₁ ≠ h₂) :
    Erasure I ∧ ¬ Faithful I := by
  have hpne : (v₀, h₁) ≠ (v₀, h₂) := by
    intro heq
    exact hne (Prod.mk.inj heq).2
  have henc : I.encode (v₀, h₁) = I.encode (v₀, h₂) := by
    rw [hproj v₀ h₁, hproj v₀ h₂]
  refine ⟨⟨(v₀, h₁), (v₀, h₂), hpne, henc⟩, ?_⟩
  intro hfaith
  exact hpne (hfaith (v₀, h₁) (v₀, h₂) henc)

/-! ## 5. Concrete Kernel-Checked 8-Stage Void Tower Unfolding Witness -/

/-- Gate concepts along the Void Tower descent (abstract IDs matching the 7 architectural gates):
      1 = Point_Lines (F003, span/plank)
      2 = Triangle/Solids (F005-F008, wedge/column topology w)
      3 = Portals/Melencolia (F011-F012, open arch/crate aperture)
      4 = Chromatic Gate (F031, full materiality)
      5 = Waves/Symmetry (F067, helical Bernini twist)
      6 = Isosurfaces (F148, Marching Cubes Axis 5 v)
      7 = PostCrisis/QFEP (F193-F210, 6D wv rotation + reversible refold) -/
def axSpan     : ShtukaAxis := ⟨1, [1]⟩
def axTopoW    : ShtukaAxis := ⟨2, [1, 2]⟩
def axAperture : ShtukaAxis := ⟨3, [1, 2, 3]⟩
def axChroma   : ShtukaAxis := ⟨4, [4]⟩
def axTwist    : ShtukaAxis := ⟨5, [2, 5]⟩
def axImplicit : ShtukaAxis := ⟨6, [2, 3, 6]⟩
def axHiddenWV : ShtukaAxis := ⟨7, [5, 6, 7]⟩

def towerAxes : List ShtukaAxis :=
  [axSpan, axTopoW, axAperture, axChroma, axTwist, axImplicit, axHiddenWV]

def gateF000 : Hall := ⟨0,   [],  []⟩
def gateF003 : Hall := ⟨3,   [1], []⟩
def gateF005 : Hall := ⟨5,   [2], [1]⟩
def gateF011 : Hall := ⟨11,  [3], [1, 2]⟩
def gateF031 : Hall := ⟨31,  [4], []⟩
def gateF067 : Hall := ⟨67,  [5], [2]⟩
def gateF148 : Hall := ⟨148, [6], [2, 3]⟩
def gateF210 : Hall := ⟨210, [7], [5, 6]⟩

def gateWalk : List Hall :=
  [gateF000, gateF003, gateF005, gateF011, gateF031, gateF067, gateF148, gateF210]

/-- The gate descent itself is a `Closed` walk over empty givens (`[]`). -/
theorem gateWalk_is_closed : Closed [] gateWalk := by decide

/-- Strict dimensional unfolding ladder proved by the Lean 4 kernel:
    0D (F000) < 1 (F003) < 2 (F005) < 3 (F011) < 4 (F031) < 5 (F067) < 6 (F148) < 7 (F210). -/
theorem tower_unfolding_ladder :
    foldedDim (heldAfter [] [gateF000]) towerAxes = 0 ∧
    foldedDim (heldAfter [] [gateF000, gateF003]) towerAxes = 1 ∧
    foldedDim (heldAfter [] [gateF000, gateF003, gateF005]) towerAxes = 2 ∧
    foldedDim (heldAfter [] [gateF000, gateF003, gateF005, gateF011]) towerAxes = 3 ∧
    foldedDim (heldAfter [] [gateF000, gateF003, gateF005, gateF011, gateF031]) towerAxes = 4 ∧
    foldedDim (heldAfter [] [gateF000, gateF003, gateF005, gateF011, gateF031, gateF067]) towerAxes = 5 ∧
    foldedDim (heldAfter [] [gateF000, gateF003, gateF005, gateF011, gateF031, gateF067, gateF148]) towerAxes = 6 ∧
    foldedDim (heldAfter [] gateWalk) towerAxes = 7 := by
  decide

/-- Concrete check: a 6D Lattice Arch slice (requiring `axImplicit`) is provably locked
    at Floor 11 (`Melencolia`) and provably unlocked at Floor 148 (`Isosurfaces`). -/
def slice6DLatticeArch : PrefabSlice := ⟨601, [axAperture, axImplicit]⟩

theorem lattice_arch_locked_at_f011 :
    ¬ Reachable (heldAfter [] [gateF000, gateF003, gateF005, gateF011]) slice6DLatticeArch := by
  apply locked_axis_blocks_slice _ slice6DLatticeArch axImplicit 6
  · simp [slice6DLatticeArch]
  · simp [axImplicit]
  · decide

theorem lattice_arch_unlocked_at_f148 :
    Reachable (heldAfter [] [gateF000, gateF003, gateF005, gateF011, gateF031, gateF067, gateF148]) slice6DLatticeArch := by
  intro ax hax
  simp [slice6DLatticeArch] at hax
  rcases hax with rfl | rfl <;> decide

#print axioms descent_monotone_dim
#print axioms gate_strictly_unfolds_dim
#print axioms locked_axis_blocks_slice
#print axioms projection_commits_erasure
#print axioms tower_unfolding_ladder
#print axioms lattice_arch_locked_at_f011
#print axioms lattice_arch_unlocked_at_f148

end AdaShtuka
