/-!
# TileFoldBendLaws: Curvature Regimes, Integer Quantization, and Object Ontology

Self-contained Core Lean 4 (zero Mathlib, zero external `.olean`, zero `sorry`).

## Core Thesis

Ontologically, **TILE**, **FOLD**, and **BEND** are the three phases of how geometry meets space
without tearing, governed by one exact integer quantity — **angle defect / discrete Gaussian curvature**:

1. **Three-Phase Regular Polygon Law (`Δ(p, q) = 4 - (p - 2)(q - 2)`)**:
   - `Δ > 0` (**FOLD**, $K > 0$): exactly **5** Platonic folds (`exactly_five_platonic_folds`).
   - `Δ = 0` (**TILE**, $K = 0$): exactly **3** flat regular tilings (`exactly_three_flat_tilings`).
   - `Δ < 0` (**HYPERBOLIC BEND**, $K < 0$): **infinitely many** crochet/saddle surfaces (`infinitely_many_hyperbolic_bends`).
2. **Signed Integers (`ℤ`) from Fold (+), Tile (0), and Hyperbolic Bend (−)**:
   - For equilateral triangles meeting `k` around a vertex, `defect6 k := 6 - k : Int`:
     `TILE` (`k = 6`) is `0`, `FOLD` (`k < 6`) is positive (`+1, +2, +3`), and `HYPERBOLIC BEND` (`k > 6`) is negative (`-1, -2, ...`).
   - Folding and hyperbolic bending are physical additive inverses (`fold_and_bend_cancel_to_tile`).
   - **Every integer `z : Int`** is realized as the exact total curvature defect of a mesh built solely
     from `{5 (fold), 6 (tile), 7 (bend)}` vertices (`every_integer_is_a_fold_tile_bend_mesh`), and
     gluing meshes corresponds to integer addition (`totalDefect_append`).
3. **Discrete Gauss–Bonnet (`discrete_gauss_bonnet`)**:
   - For any closed triangulated surface `(V, E, F)` with `∑ deg = 2E` and `2E = 3F`,
     `totalDefect degs = 6 * (V - E + F) = 6 * χ ∈ 6ℤ`.
   - Continuous bending cannot escape integer quantization:
     - Genus-0 closed bodies (`χ = 2`, total defect `+12`) MUST fold (`sphere_requires_fold`).
     - Genus-1 tori / portals (`χ = 0`, total defect `0`) MUST balance any outer fold with an inner hyperbolic saddle (`torus_balances_fold_and_bend`).
     - Genus `≥ 2` surfaces (`χ < 0`) MUST bend hyperbolically (`higher_genus_requires_hyperbolic_bend`).
4. **Crystallographic Restriction (`F044 Symmetry_Seventeen`)**:
   - Using the exact integer Chebyshev trace recurrence `C_k(2 cos θ) = 2 cos(kθ)`, a 2D flat tiling
     rotation has an integer lattice trace `t ∈ {-2, -1, 0, 1, 2}` iff its order is in `{1, 2, 3, 4, 6}`
     (`crystallographic_restriction`, `pentagon_cannot_tile_flat`).
5. **Ada Research Object Capability Matrix (`EntityClass`)**:
   - Formalizes which entity classes can tile, fold, bend extrinsically (`K = 0`), or bend intrinsically (`K ≠ 0`).

Check with Lean 4 core:
    lean formal/TileFoldBendLaws.lean
-/

namespace AdaTileFoldBend

/-! ## 1. The Three-Phase Angle-Defect Classification of `(p, q)` -/

inductive CurvatureRegime where
  | fold           -- K > 0: deficit (< 360°), closes into +1 dimension
  | tile           -- K = 0: flat (= 360°), fills its own dimension
  | bendHyperbolic -- K < 0: excess (> 360°), ruffles into hyperbolic saddles
  deriving Repr, DecidableEq

/-- Exact integer curvature discriminant `Δ(p, q) = 4 - (p - 2)(q - 2)`.
    Since `2π - q · π(p - 2)/p = (π / p) · Δ(p, q)`, its sign equals the sign of the angle defect. -/
def deltaPQ (p q : Nat) : Int :=
  4 - ((p : Int) - 2) * ((q : Int) - 2)

def classifyPQ (p q : Nat) : CurvatureRegime :=
  let d := deltaPQ p q
  if d > 0 then .fold
  else if d = 0 then .tile
  else .bendHyperbolic

/-- Helper: positive natural products equal to 4. -/
private theorem mul_eq_four_iff {a b : Nat} (ha : 1 ≤ a) (hb : 1 ≤ b) :
    a * b = 4 ↔ (a = 1 ∧ b = 4) ∨ (a = 2 ∧ b = 2) ∨ (a = 4 ∧ b = 1) := by
  constructor
  · intro h
    have ha4 : a ≤ 4 := by
      have : a * 1 ≤ a * b := Nat.mul_le_mul_left a hb
      omega
    match a with
    | 0 => omega
    | 1 => left; omega
    | 2 => right; left; omega
    | 3 => omega
    | 4 => right; right; omega
    | _ + 5 => omega
  · rintro (⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩) <;> rfl

/-- Helper: positive natural products strictly less than 4. -/
private theorem mul_lt_four_iff {a b : Nat} (ha : 1 ≤ a) (hb : 1 ≤ b) :
    a * b < 4 ↔
      (a = 1 ∧ b = 1) ∨ (a = 1 ∧ b = 2) ∨ (a = 1 ∧ b = 3) ∨
      (a = 2 ∧ b = 1) ∨ (a = 3 ∧ b = 1) := by
  constructor
  · intro h
    have ha3 : a ≤ 3 := by
      have : a * 1 ≤ a * b := Nat.mul_le_mul_left a hb
      omega
    match a with
    | 0 => omega
    | 1 =>
      have hb3 : b ≤ 3 := by omega
      match b with
      | 0 => omega
      | 1 => left; exact ⟨rfl, rfl⟩
      | 2 => right; left; exact ⟨rfl, rfl⟩
      | 3 => right; right; left; exact ⟨rfl, rfl⟩
      | _ + 4 => omega
    | 2 =>
      have hb1 : b = 1 := by omega
      right; right; right; left; exact ⟨rfl, hb1⟩
    | 3 =>
      have hb1 : b = 1 := by omega
      right; right; right; right; exact ⟨rfl, hb1⟩
    | _ + 4 => omega
  · rintro (⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩ | ⟨rfl, rfl⟩) <;> decide

/-- Law 1 (Flat Regular Tilings): Among all regular `p`-gons (`p ≥ 3`) meeting `q` per vertex (`q ≥ 3`),
    EXACTLY THREE tile flat Euclidean 2D space (`Δ = 0`): Triangles `(3,6)`, Squares `(4,4)`, Hexagons `(6,3)`. -/
theorem exactly_three_flat_tilings {p q : Nat} (hp : 3 ≤ p) (hq : 3 ≤ q) :
    (p - 2) * (q - 2) = 4 ↔ (p = 3 ∧ q = 6) ∨ (p = 4 ∧ q = 4) ∨ (p = 6 ∧ q = 3) := by
  have h1 : 1 ≤ p - 2 := by omega
  have h2 : 1 ≤ q - 2 := by omega
  rw [mul_eq_four_iff h1 h2]
  omega

/-- Law 2 (Platonic Folds): Among all regular `p`-gons (`p ≥ 3`) meeting `q` per vertex (`q ≥ 3`),
    EXACTLY FIVE fold into closed convex solids (`Δ > 0`):
    Tetrahedron `(3,3)`, Octahedron `(3,4)`, Icosahedron `(3,5)`, Cube `(4,3)`, Dodecahedron `(5,3)`. -/
theorem exactly_five_platonic_folds {p q : Nat} (hp : 3 ≤ p) (hq : 3 ≤ q) :
    (p - 2) * (q - 2) < 4 ↔
      (p = 3 ∧ q = 3) ∨ (p = 3 ∧ q = 4) ∨ (p = 3 ∧ q = 5) ∨
      (p = 4 ∧ q = 3) ∨ (p = 5 ∧ q = 3) := by
  have h1 : 1 ≤ p - 2 := by omega
  have h2 : 1 ≤ q - 2 := by omega
  rw [mul_lt_four_iff h1 h2]
  omega

/-- Law 3 (Hyperbolic Bending is Infinite): For every `n : Nat`, `(3, 7 + n)` has strictly negative
    curvature discriminant `Δ < 0` — there are infinitely many hyperbolic tilings/crochet surfaces. -/
theorem infinitely_many_hyperbolic_bends (n : Nat) :
    deltaPQ 3 (7 + n) < 0 ∧ classifyPQ 3 (7 + n) = .bendHyperbolic := by
  have hneg : deltaPQ 3 (7 + n) < 0 := by unfold deltaPQ; omega
  have hgt : ¬ (deltaPQ 3 (7 + n) > 0) := by omega
  have heq : ¬ (deltaPQ 3 (7 + n) = 0) := by omega
  exact ⟨hneg, by simp [classifyPQ, hgt, heq]⟩


/-! ## 2. Signed Integers (`ℤ`) Emerge from FOLD (+), TILE (0), and HYPERBOLIC BEND (−) -/

/-- The signed curvature quantum at a vertex where `k` equilateral triangles meet:
    `6 - k ∈ ℤ` (in units of `π/3 = 60°`).
    - `k = 6` (TILE)            ↦ `0`
    - `k = 5, 4, 3` (FOLD)      ↦ `+1, +2, +3`
    - `k = 7, 8, 9, ...` (BEND) ↦ `-1, -2, -3, ...` -/
def defect6 (k : Nat) : Int :=
  6 - (k : Int)

/-- Total discrete Gaussian curvature (in `π/3` units) across a mesh of vertices with degrees `degs`. -/
def totalDefect : List Nat → Int
  | []      => 0
  | k :: ks => defect6 k + totalDefect ks

theorem tile_is_zero : defect6 6 = 0 := rfl

theorem fold_is_positive {k : Nat} (hk : k < 6) : 0 < defect6 k := by
  unfold defect6; omega

theorem hyperbolic_bend_is_negative {k : Nat} (hk : 6 < k) : defect6 k < 0 := by
  unfold defect6; omega

/-- Physical additive inverse: a fold of deficit `n` (`6 - n` triangles) and a hyperbolic saddle
    of excess `n` (`6 + n` triangles) cancel identically to flat tiling (`0`). -/
theorem fold_and_bend_cancel_to_tile {n : Nat} (hn : n ≤ 6) :
    defect6 (6 - n) + defect6 (6 + n) = 0 := by
  unfold defect6; omega

/-- Gluing two vertex sets corresponds to integer addition of their total curvature defects. -/
theorem totalDefect_append (a b : List Nat) :
    totalDefect (a ++ b) = totalDefect a + totalDefect b := by
  induction a with
  | nil => simp [totalDefect]
  | cons k ks ih => simp [totalDefect, ih, Int.add_assoc]

/-- Build a canonical mesh realising `+n` from `n` fold vertices (`k = 5`). -/
def foldChain : Nat → List Nat
  | 0     => []
  | n + 1 => 5 :: foldChain n

/-- Build a canonical mesh realising `-n` from `n` hyperbolic bend vertices (`k = 7`). -/
def bendChain : Nat → List Nat
  | 0     => []
  | n + 1 => 7 :: bendChain n

theorem totalDefect_foldChain (n : Nat) : totalDefect (foldChain n) = (n : Int) := by
  induction n with
  | zero => rfl
  | succ m ih =>
    simp only [foldChain, totalDefect, defect6, ih]
    omega

theorem totalDefect_bendChain (n : Nat) : totalDefect (bendChain n) = -(n : Int) := by
  induction n with
  | zero => rfl
  | succ m ih =>
    simp only [bendChain, totalDefect, defect6, ih]
    omega

theorem foldChain_only_five (n : Nat) : ∀ k ∈ foldChain n, k = 5 := by
  induction n with
  | zero => intro k hk; cases hk
  | succ m ih =>
    intro k hk
    cases hk with
    | head => rfl
    | tail _ hm => exact ih k hm

theorem bendChain_only_seven (n : Nat) : ∀ k ∈ bendChain n, k = 7 := by
  induction n with
  | zero => intro k hk; cases hk
  | succ m ih =>
    intro k hk
    cases hk with
    | head => rfl
    | tail _ hm => exact ih k hm

/-- Law 4 (Realizing ALL of `ℤ` via Tile · Fold · Bend):
    Every integer `z : Int` (positive, zero, or negative) is the exact total curvature defect
    of a finite triangular mesh built purely from `{5 (fold +1), 6 (tile 0), 7 (bend -1)}` vertices. -/
theorem every_integer_is_a_fold_tile_bend_mesh (z : Int) :
    ∃ degs : List Nat, (∀ k ∈ degs, k = 5 ∨ k = 6 ∨ k = 7) ∧ totalDefect degs = z := by
  cases z with
  | ofNat n =>
    cases n with
    | zero =>
      refine ⟨[6], ?_, rfl⟩
      intro k hk
      cases hk with
      | head => right; left; rfl
      | tail _ h => cases h
    | succ m =>
      refine ⟨foldChain (m + 1), ?_, ?_⟩
      · intro k hk; left; exact foldChain_only_five (m + 1) k hk
      · exact totalDefect_foldChain (m + 1)
  | negSucc m =>
    refine ⟨bendChain (m + 1), ?_, ?_⟩
    · intro k hk; right; right; exact bendChain_only_seven (m + 1) k hk
    · rw [totalDefect_bendChain (m + 1)]
      omega


/-! ## 3. Discrete Gauss–Bonnet: Continuous Bending Quantizes into Exact Integers -/

def degSum : List Nat → Nat
  | []      => 0
  | k :: ks => k + degSum ks

/-- Closed triangulated surface: `V = degs.length` vertices, `E` edges, `F` triangular faces,
    satisfying handshaking (`∑ deg = 2E`) and triangulation (`2E = 3F`). -/
structure TriangulatedSurface where
  degs         : List Nat
  E            : Nat
  F            : Nat
  hHandshaking : degSum degs = 2 * E
  hTriangular  : 2 * E = 3 * F

/-- Euler characteristic `χ = V - E + F ∈ ℤ`. -/
def eulerChar (S : TriangulatedSurface) : Int :=
  (S.degs.length : Int) - (S.E : Int) + (S.F : Int)

private theorem totalDefect_eq_six_mul_len_sub_sum (degs : List Nat) :
    totalDefect degs = 6 * (degs.length : Int) - (degSum degs : Int) := by
  induction degs with
  | nil => rfl
  | cons k ks ih =>
    simp only [totalDefect, defect6, List.length_cons, degSum, ih]
    omega

/-- Law 5 (Discrete Gauss–Bonnet / Descartes Theorem):
    On ANY closed triangulated surface, regardless of how it is bent or deformed in 3D,
    the sum of vertex curvature defects is locked to an EXACT integer multiple of 6:
    `∑ (6 - deg v) = 6 · (V - E + F) = 6 · χ`. -/
theorem discrete_gauss_bonnet (S : TriangulatedSurface) :
    totalDefect S.degs = 6 * eulerChar S := by
  rw [totalDefect_eq_six_mul_len_sub_sum]
  unfold eulerChar
  have h1 : (degSum S.degs : Int) = 2 * (S.E : Int) := by exact_mod_cast S.hHandshaking
  have h2 : 2 * (S.E : Int) = 3 * (S.F : Int) := by exact_mod_cast S.hTriangular
  omega

private theorem totalDefect_le_zero_of_all_ge_six {degs : List Nat}
    (h : ∀ k ∈ degs, 6 ≤ k) : totalDefect degs ≤ 0 := by
  induction degs with
  | nil => simp [totalDefect]
  | cons k ks ih =>
    have hk : 6 ≤ k := h k (List.mem_cons_self ..)
    have hks : totalDefect ks ≤ 0 := ih (fun x hx => h x (List.mem_cons_of_mem k hx))
    simp only [totalDefect, defect6]
    omega

private theorem totalDefect_ge_zero_of_all_le_six {degs : List Nat}
    (h : ∀ k ∈ degs, k ≤ 6) : 0 ≤ totalDefect degs := by
  induction degs with
  | nil => simp [totalDefect]
  | cons k ks ih =>
    have hk : k ≤ 6 := h k (List.mem_cons_self ..)
    have hks : 0 ≤ totalDefect ks := ih (fun x hx => h x (List.mem_cons_of_mem k hx))
    simp only [totalDefect, defect6]
    omega

private theorem totalDefect_pos_of_all_le_six_and_one_lt {degs : List Nat}
    (hle : ∀ k ∈ degs, k ≤ 6) {k₀ : Nat} (hmem : k₀ ∈ degs) (hlt : k₀ < 6) :
    0 < totalDefect degs := by
  induction degs with
  | nil => cases hmem
  | cons k ks ih =>
    cases hmem with
    | head =>
      have hks : 0 ≤ totalDefect ks := totalDefect_ge_zero_of_all_le_six (fun x hx => hle x (List.mem_cons_of_mem k₀ hx))
      simp only [totalDefect, defect6]
      omega
    | tail _ hm =>
      have hk : k ≤ 6 := hle k (List.mem_cons_self ..)
      have hks : 0 < totalDefect ks := ih (fun x hx => hle x (List.mem_cons_of_mem k hx)) hm
      simp only [totalDefect, defect6]
      omega

/-- Law 6 (Closed Genus-0 Bodies MUST Fold):
    Any closed triangulated surface with `χ > 0` (tetrahedron, cube, icosahedron, sphere)
    MUST contain at least one folded vertex (`deg < 6`). You cannot close a sphere from flat tiles alone. -/
theorem sphere_requires_fold (S : TriangulatedSurface) (hpos : 0 < eulerChar S) :
    ∃ k ∈ S.degs, k < 6 := by
  by_cases hex : ∃ k ∈ S.degs, k < 6
  · exact hex
  · exfalso
    have hall : ∀ k ∈ S.degs, 6 ≤ k := by
      intro k hk
      by_cases hlt : k < 6
      · exact False.elim (hex ⟨k, hk, hlt⟩)
      · omega
    have hle : totalDefect S.degs ≤ 0 := totalDefect_le_zero_of_all_ge_six hall
    have hgb := discrete_gauss_bonnet S
    omega

/-- Law 7 (Higher-Genus Surfaces `g ≥ 2` MUST Bend Hyperbolically):
    Any closed triangulated surface with `χ < 0` (e.g. a double-portal surface `g = 2`, `χ = -2`)
    MUST contain at least one hyperbolic saddle vertex (`deg > 6`). -/
theorem higher_genus_requires_hyperbolic_bend (S : TriangulatedSurface) (hneg : eulerChar S < 0) :
    ∃ k ∈ S.degs, 6 < k := by
  by_cases hex : ∃ k ∈ S.degs, 6 < k
  · exact hex
  · exfalso
    have hall : ∀ k ∈ S.degs, k ≤ 6 := by
      intro k hk
      by_cases hgt : 6 < k
      · exact False.elim (hex ⟨k, hk, hgt⟩)
      · omega
    have hge : 0 ≤ totalDefect S.degs := totalDefect_ge_zero_of_all_le_six hall
    have hgb := discrete_gauss_bonnet S
    omega

/-- Law 8 (Torus / Portal Loop Balance Law — `F011 Portals` & `F188`):
    On a closed genus-1 torus (`χ = 0`), if any vertex folds positively (`deg < 6`, outside rim),
    there MUST exist a hyperbolic saddle vertex (`deg > 6`, inside hole) to cancel total defect to `0`. -/
theorem torus_balances_fold_and_bend (S : TriangulatedSurface) (htorus : eulerChar S = 0)
    (hfold : ∃ k ∈ S.degs, k < 6) :
    ∃ k' ∈ S.degs, 6 < k' := by
  by_cases hex : ∃ k' ∈ S.degs, 6 < k'
  · exact hex
  · exfalso
    have hall : ∀ k ∈ S.degs, k ≤ 6 := by
      intro k hk
      by_cases hgt : 6 < k
      · exact False.elim (hex ⟨k, hk, hgt⟩)
      · omega
    rcases hfold with ⟨k₀, hmem, hlt⟩
    have hpos : 0 < totalDefect S.degs := totalDefect_pos_of_all_le_six_and_one_lt hall hmem hlt
    have hgb := discrete_gauss_bonnet S
    omega

/-! ### Concrete Ada Research Shape Witnesses (All Kernel-Verified!) -/

def adaTetrahedron : TriangulatedSurface := ⟨[3, 3, 3, 3], 6, 4, rfl, rfl⟩
def adaOctahedron  : TriangulatedSurface := ⟨[4, 4, 4, 4, 4, 4], 12, 8, rfl, rfl⟩
def adaIcosahedron : TriangulatedSurface := ⟨List.replicate 12 5, 30, 20, rfl, rfl⟩
/-- `F007` Cube triangulated across its 6 square faces: 8 vertices (4 of deg 4, 4 of deg 5), 18 edges, 12 faces. -/
def adaCube        : TriangulatedSurface := ⟨[4, 4, 4, 4, 5, 5, 5, 5], 18, 12, rfl, rfl⟩
/-- `F011` Portal Torus (flat hexagonal lattice torus): 9 vertices of deg 6, 27 edges, 18 faces (`χ = 0`). -/
def adaFlatTorus   : TriangulatedSurface := ⟨List.replicate 9 6, 27, 18, rfl, rfl⟩
/-- `F011` Bent Portal Torus: 4 outer folded vertices (`5`) balanced by 4 inner hyperbolic saddles (`7`) + 1 flat (`6`). -/
def adaBentTorus   : TriangulatedSurface := ⟨[5, 5, 5, 5, 6, 7, 7, 7, 7], 27, 18, rfl, rfl⟩
/-- Genus-2 Double Portal (`χ = -2`): 12 hyperbolic saddle vertices (`7`), total defect `-12`. -/
def adaDoublePortal : TriangulatedSurface := ⟨List.replicate 12 7, 42, 28, rfl, rfl⟩

theorem ada_shapes_quantized_curvatures :
    (eulerChar adaTetrahedron, totalDefect adaTetrahedron.degs) = (2, 12) ∧
    (eulerChar adaOctahedron,  totalDefect adaOctahedron.degs)  = (2, 12) ∧
    (eulerChar adaIcosahedron, totalDefect adaIcosahedron.degs) = (2, 12) ∧
    (eulerChar adaCube,        totalDefect adaCube.degs)        = (2, 12) ∧
    (eulerChar adaFlatTorus,   totalDefect adaFlatTorus.degs)   = (0, 0)  ∧
    (eulerChar adaBentTorus,   totalDefect adaBentTorus.degs)   = (0, 0)  ∧
    (eulerChar adaDoublePortal, totalDefect adaDoublePortal.degs) = (-2, -12) := by
  decide


/-! ## 4. Crystallographic Restriction (`F044 Symmetry_Seventeen`): Tiling Selects Integers -/

/-- Exact integer Chebyshev sequence `C_k(t)` satisfying `C_k(2 cos θ) = 2 cos(kθ)`.
    A 2D rotation preserves a tiling lattice iff its matrix trace `t = 2 cos θ` is an INTEGER in `[-2, 2]`. -/
def cheb2 (t : Int) : Nat → Int
  | 0     => 2
  | 1     => t
  | k + 2 => t * cheb2 t (k + 1) - cheb2 t k

/-- Smallest positive rotation order `n ∈ [1..12]` with `2 cos(nθ) = 2` for integer trace `t`. -/
def latticeOrder (t : Int) : Nat :=
  match [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12].find? (fun n => cheb2 t n == 2) with
  | some n => n
  | none   => 0

/-- Law 9 (Crystallographic Restriction Theorem — `F044 Symmetry_Seventeen`):
    Across ALL five possible integer traces `t ∈ {-2, -1, 0, 1, 2}` of a 2D rotation matrix,
    the resulting lattice rotational symmetries are EXACTLY `{2, 3, 4, 6, 1}` — NEVER 5, 7, 8, 9, 10, 11, or 12. -/
theorem crystallographic_restriction :
    ([-2, -1, 0, 1, 2] : List Int).map latticeOrder = [2, 3, 4, 6, 1] := by
  decide

theorem pentagon_and_heptagon_cannot_tile_flat :
    ∀ t ∈ ([-2, -1, 0, 1, 2] : List Int), latticeOrder t ≠ 5 ∧ latticeOrder t ≠ 7 := by
  decide


/-! ## 5. Ada Research Ontological Capability Matrix -/

inductive EntityClass where
  | point0D           -- F001 point
  | line1D            -- F003 line / tape / cable
  | rigidSurface2D    -- F005 triangle / quad / inextensible sheet
  | elasticSurface2D  -- F047 / F140 cloth / crocheted hyperbolic sheet
  | convexSolid3D     -- F006-F007 closed convex polyhedron (Cauchy-rigid)
  | openOrSoftSolid3D -- F011 portal / F139 soft_cube / F148 SDF
  | manifold6D        -- F195-F210 PrefabManifold6D / Folded Shtuka
  deriving Repr, DecidableEq

structure Capabilities where
  tile          : Bool
  fold          : Bool
  bendExtrinsic : Bool  -- K = 0 developable / 1D curve bending (sweep, roll, catenary)
  bendIntrinsic : Bool  -- K ≠ 0 metric-changing bending (elastic ties, crochet excess, SDF)
  deriving Repr, DecidableEq

def capabilitiesOf : EntityClass → Capabilities
  | .point0D           => ⟨false, false, false, false⟩
  | .line1D            => ⟨true,  true,  true,  false⟩
  | .rigidSurface2D    => ⟨true,  true,  true,  false⟩
  | .elasticSurface2D  => ⟨true,  true,  true,  true⟩
  | .convexSolid3D     => ⟨false, false, false, false⟩ -- generic regular solid: locked by Cauchy rigidity
  | .openOrSoftSolid3D => ⟨false, true,  true,  true⟩
  | .manifold6D        => ⟨true,  true,  true,  true⟩

/-- Gauss's Theorema Egregium reflected in the ontology: a rigid 2D sheet can fold and bend
    extrinsically (`K = 0`, cylinder/cone/veil), but CANNOT bend intrinsically (`K ≠ 0`, sphere/saddle). -/
theorem rigid_sheet_extrinsic_not_intrinsic :
    (capabilitiesOf .rigidSurface2D).fold = true ∧
    (capabilitiesOf .rigidSurface2D).bendExtrinsic = true ∧
    (capabilitiesOf .rigidSurface2D).bendIntrinsic = false := by
  decide

/-- Cauchy rigidity reflected in the ontology: closing a convex 3D solid locks folding until
    you either cut an aperture (`F011 Portals`), replace faces with spring ties (`F139 soft_cube`),
    or lift into higher dimensions (`F210 manifold6D`). -/
theorem closed_solid_locked_until_opened_or_lifted :
    (capabilitiesOf .convexSolid3D).fold = false ∧
    (capabilitiesOf .openOrSoftSolid3D).fold = true ∧
    (capabilitiesOf .manifold6D).fold = true := by
  decide

#print axioms exactly_three_flat_tilings
#print axioms exactly_five_platonic_folds
#print axioms infinitely_many_hyperbolic_bends
#print axioms every_integer_is_a_fold_tile_bend_mesh
#print axioms discrete_gauss_bonnet
#print axioms sphere_requires_fold
#print axioms higher_genus_requires_hyperbolic_bend
#print axioms torus_balances_fold_and_bend
#print axioms crystallographic_restriction

end AdaTileFoldBend
