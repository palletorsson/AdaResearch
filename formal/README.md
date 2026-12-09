# Ada Research Formal Logic (`formal/`)

Machine-checked Lean 4 formalisations of the mathematical core beneath Ada Research's **Substrate–Entropy–QFEP** framework (`AdaLogic`).

## Quick Verification (2 seconds, zero external libraries)

```powershell
& "$env:USERPROFILE\.elan\bin\lean.exe" formal/AdaQueerLogic.lean
```

Exit code `0` with zero `sorryAx` confirms that every theorem in [`AdaQueerLogic.lean`](AdaQueerLogic.lean) is checked directly by the Lean 4 kernel using only Lean's standard core `Init` library (no Mathlib download required).

## What Is Proved in [`AdaQueerLogic.lean`](AdaQueerLogic.lean)

| Theorem | Formal Claim | Core Axioms |
|---|---|---|
| `pigeonhole` | Any encoding `Fin n → Fin m` with `m < n` collides on two distinct states | `propext, Quot.sound` |
| `thick_world_double_bind` | Under finite entropic ceiling (`m < n`), **both** `Erasure` and an `UncapturedOther` are simultaneously unavoidable | `propext, Classical.choice, Quot.sound` |
| `pocket_of_the_unknown_always_exists` | Cantor diagonalisation over `Code → (Code → Bool)`: no encoding exhausts a thick space of distinctions | `propext` (constructive) |
| `breaking_pocket_generates_new_other` | Extending `Code` to `Option Code` to break open one pocket immediately produces a new Other outside it | `propext` (constructive) |
| `wall_forces_crossings_while_volume_allows_zero` | For every complete graph $K_n$ (`n ≥ 5`), Euler's planar bound (`3n - 6`) strictly forces crossings on a 2D Wall while 3D Volume admits `0` | `propext, Classical.choice, Quot.sound` |
| `lewitt_118_concrete_bounds` | $K_8$: `28` edges vs. `18` planar limit (`10` excess); $K_{50}$: `1,225` edges vs. `144` planar limit (`1,081` excess) | **None** (pure kernel computation) |
| `walk_substrate_shifts_entropy_and_isotropy` | 2D Grid (`4` dirs, `2 H : 2 V`) vs. 3D Voxel Grid (`6` dirs, `4 H : 2 V`) strictly shifts branching and breaks 1:1 isotropy | **None** (pure kernel computation) |
| `qfep_oscillation_never_exhausts_other` | Along *any* infinite sequence of finite-budget reorientations (`F <-> Q`) in a thicker world (`m < n`), an Other persists at every step `t` | `propext, Classical.choice, Quot.sound` |
| `same_world_different_substrates_kinship` | Two partial beings (`agentA`, `agentB`) on the same 5-state world with equal budget `Fin 2` each capture distinctions the other collapses, while state `4` remains Other to both | `propext, Classical.choice, Quot.sound` |

## What Lean Does *Not* Claim to Prove

Following [`doc/book/afterword-qfep.md`](../doc/book/afterword-qfep.md), Lean proves structural consequences of **thickness**, **short encoding**, and **substrate difference**. It does not deduce love, care, or political solidarity as a mathematical theorem — it proves the exact logical horizon where finite models run out and ethical choice begins.

## Bridge Across Both Tracks ([`AdaBridge.lean`](AdaBridge.lean))

[`AdaBridge.lean`](AdaBridge.lean) imports [`AdaQueerLogic.lean`](AdaQueerLogic.lean) (`AdaLogic`) and [`AdaKnowledgeTree.lean`](AdaKnowledgeTree.lean) (which brings [`KnowledgeTreeLaws.lean`](KnowledgeTreeLaws.lean), `AdaTree`) with zero duplicated definitions and proves 12 kernel-checked theorems:

- `unmade_use_forces_anomaly_and_other` — any walk using a name `u ∉ names walk` forces `u ∈ anomalies walk`, blocks `Closed [] walk`, and leaves `u` as an `AdaLogic.UncapturedOther` (`¬ Complete`) for every intelligence grounded in `walk`.
- `collapsed_drives_witness_erasure` — pure logic (`no axioms`): any `Intelligence Thing Form` mapping two runtime `Thing`s with distinct `drives` to the same `Form` commits `AdaLogic.Erasure` and fails `Faithful`.
- `unacted_state_is_uncaptured_other` & `passing_everywhere_leaves_every_find_other` — along any `Visit`, passing every hall that leaves state `s` while a visited hall looks for `s` forces `s ∈ anomalies (leftBehind visit)` (required inheritance), blocks `Closed [] (leftBehind visit)`, and leaves `s` as an `AdaLogic.UncapturedOther` (`¬ Complete`) for every intelligence grounded solely in what the visitor themselves left behind.
- `count_summary_erases_disjoint_sets` — constructive (`[propext]` only): any `Intelligence (List Nat) C` summarizing a path set solely through its cardinality (count or equal-weight Shannon entropy $\ln |S|$) commits `AdaLogic.Erasure` and fails `Faithful` whenever two non-empty disjoint path sets share the same count.
- `said_grammar_erases_hand_from_fall` — constructive (`[propext]` only, no hardcoded lesson indices): combining `AdaTree.the_two_traces_are_said_alike` and `AdaTree.the_two_traces_are_one_number_apart`, every `Intelligence Thing Form` agreeing with `Said` on the falling trace (`drives = [3000]`) and hand trace (`drives = [3001]`) commits `AdaLogic.Erasure`.
- `running_world_primitives_are_other` — every engine primitive `p ≥ 1000` in `AdaTree.runGivens` blocks `Closed [] runWalk` and is an `AdaLogic.UncapturedOther` for every intelligence grounded in `runWalk`.
- `tower_unacted_drawing_is_other` — Codex-OneSkin's F004→F006 drawing case: walking `AdaTree.leavings` while passing floor 4 (`Point_Trace`) without drawing leaves `user://ada_student_trace.scn` (state `0`, found on floor 6 `Primitives_Polythedra`) as a required inheritance AND an `AdaLogic.UncapturedOther` (`¬ Complete`).
- `f197_three_cuts_witness_metric_erasure` — Codex-OneSkin's F197 three-cut observation (`entropy-fan-observations.json`, beats 5–10): all three recorded cuts have length `27` (identical equal-weight entropy $\ln 27$), are pairwise disjoint, partition all `81` leaves `0..80`, and therefore witness `AdaLogic.Erasure` for every cardinality/equal-weight-entropy summary.
- `ada_said_vs_run_double_bind` — joins `Closed [] saidWalk`, `¬ Closed [] runWalk`, `Erasure I ∧ ¬ Faithful I`, and `UncapturedOther J 1003 ∧ ¬ Complete J` in one statement.

One command checks all four Lean files (`KnowledgeTreeLaws`, `AdaKnowledgeTree`, `AdaQueerLogic`, `AdaBridge`):

```powershell
python formal/build_knowledge_tree.py --check
```

Or run `lean` directly into gitignored `build/lean/`:

```powershell
$lean = "$env:USERPROFILE\.elan\bin\lean.exe"
New-Item -ItemType Directory -Force -Path build/lean | Out-Null
& $lean -o build/lean/KnowledgeTreeLaws.olean formal/KnowledgeTreeLaws.lean
$env:LEAN_PATH = "build/lean"
& $lean -o build/lean/AdaKnowledgeTree.olean formal/AdaKnowledgeTree.lean
& $lean -o build/lean/AdaQueerLogic.olean formal/AdaQueerLogic.lean
& $lean -o build/lean/AdaBridge.olean formal/AdaBridge.lean
```

## Verification Receipt

See [`verification-receipt.json`](verification-receipt.json) for the live Lean 4.36.0 check output and SHA-256 hash.
