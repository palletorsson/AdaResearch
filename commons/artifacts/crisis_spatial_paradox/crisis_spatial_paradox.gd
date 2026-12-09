class_name CrisisSpatialParadox
extends Node3D
## FOUNDATIONS CRISIS SPATIAL SPINE (F184-F191) — Room-Scale Bodily Paradox Architecture for 8 Consecutive Storeys.
## Transforms the 8 Foundations Crisis floors from scattered tabletop plaques into immediate, unmistakable
## architectural experiences understood through Ada's walking body in 3 seconds — while preserving every
## existing exhibit, keeping open Shaft A (-10, 0) & Shaft B (+10, 0) 100% clear, and staying VR-batched
## (<= 8 draw calls per floor, 0 shadow-casting OmniLights, strictly below the 5.64m concrete slab).
##
## Modes:
##   - "euclid_parallel"          (F184): 32m twin parallel tracks + 9 obsidian arches that bend live across Euclid/Elliptic/Hyperbolic + live Measure Gate tracking Ada.
##   - "noneuclidean_spaces"      (F185): 36m warping curvature canopy (Plane 180° / Sphere 270° / Saddle 120°) + walkable geodesic triangle + live holonomy parallel-transport arrow.
##   - "russell_paradox"          (F186): Walk-in Set Enclosure R = {x | x ∉ x} whose glowing walls & floor membership snap-invert the instant Ada crosses the threshold!
##   - "godel_incompleteness"     (F187): 7 Proof Arches across the 32m promenade — walking to close the open arch seals it emerald and splits the NEXT arch open even higher!
##   - "escher_impossible"        (F188): 14m x 10m continuous ascending Penrose light-stair cloister with climbing pulses + toggleable hidden vertical shear seam reveal.
##   - "brouwer_intuitionism"     (F189): 34m Constructive Causeway over a dark ghost-void channel — solid luminous planks & balustrades build themselves directly under Ada's footsteps!
##   - "florensky_paraconsistent" (F190): Twin-Truth Split Sanctuary (West Cyan A vs East Amber ¬A) interwoven calmly overhead — or exploding into classical chaos at the center seam!
##   - "crisis_synthesis"         (F191): Seven colored Crisis Light-Ribs converging from perimeter exhibits into one suspended Convergence Crown above qfep_formula_3d.

const Bauhaus := preload("res://commons/artifacts/scaffold_workstation/bauhaus_kit.gd")
const ButtonScene: PackedScene = preload("res://commons/interactables/push_button.tscn")

const EUCLID_MODES: Array[String] = ["EUCLID (κ = 0 · NEVER MEET)", "ELLIPTIC (κ > 0 · CONVERGE & MEET)", "HYPERBOLIC (κ < 0 · DIVERGE APART)"]
const NONEUC_MODES: Array[String] = ["SPHERICAL DOME (Σ > 180° · +90° HOLONOMY)", "FLAT PLANE (Σ = 180° · 0° HOLONOMY)", "HYPERBOLIC SADDLE (Σ < 180° · −60° HOLONOMY)"]
const RUSSELL_MODES: Array[String] = ["LIVE PARADOX (CROSSING INVERTS R)", "FORCE INSIDE (x ∈ R → VIOLATES RULE)", "FORCE OUTSIDE (x ∉ R → CLAIMS YOU)"]
const GODEL_MODES: Array[String] = ["AUTO-TRACK WALKING PROOF", "ADD AXIOM (+1 · GAP MOVES UP)", "ADD AXIOM (+2 · STILL UNCLOSED)"]
const ESCHER_MODES: Array[String] = ["LOCAL TRUTH (EVERY STEP CLIMBS UP)", "GLOBAL SEAM (REVEAL THE +3.2M DROP)"]
const BROUWER_MODES: Array[String] = ["INTUITIONIST (WALK TO CONSTRUCT)", "CLASSICAL GHOST (UNBUILT CLAIM)", "RESET CAUSEWAY"]
const FLORENSKY_MODES: Array[String] = ["PARACONSISTENT (HOLD A AND ¬A CALMLY)", "CLASSICAL LOGIC (CONTRADICTION EXPLODES!)"]
const SYNTH_MODES: Array[String] = ["ALL 7 CRACKS → QFEP CONVERGENCE", "HIGHLIGHT LOGIC PARADOXES (186–190)", "HIGHLIGHT GEOMETRY CRACKS (184–185)"]

@export_enum(
	"euclid_parallel",
	"noneuclidean_spaces",
	"russell_paradox",
	"godel_incompleteness",
	"escher_impossible",
	"brouwer_intuitionism",
	"florensky_paraconsistent",
	"crisis_synthesis"
) var mode: String = "euclid_parallel"
@export var seed_val: int = 184

## Where the arrival lectern stands on the floor (x, z) and the yaw of its board in degrees. A floor's row can
## set it: config "lectern": [x, z, yaw]. The default is the middle of the west face of the building's column at
## (5, 7), the board turned to where the visitor lands (0, 7.8). In Brouwer's mode the causeway's south rail runs
## along z = 6.78 past that face, so there the default is 0.4 m further south.
const LECTERN_AT := Vector2(4.28, 7.0)
const LECTERN_AT_BROUWER := Vector2(4.28, 7.40)
const LECTERN_YAW := -90.0
var lectern_at: Vector2 = LECTERN_AT
var lectern_yaw: float = LECTERN_YAW
var _lectern_given: bool = false
## Euclid floor: x stations (of -16, -12, ... 16) whose measuring arch is left out. An arch spans the two rails,
## so from the south it is seen edge-on as one post: the arch at x = 0 stands on the landing's axis, in front of
## whatever a floor has placed between the rails there. A floor's row can set it: config "open_arches": [0].
var open_arches: Array = []

var _built: bool = false
var _time: float = 0.0
var _sub_mode: int = 0
var _status_lbl: Label3D = null
var _player_local: Vector3 = Vector3(0.0, 0.0, 7.6)
var _player_detected: bool = false
var _manual_player_override: bool = false
var _manual_player_pos: Vector3 = Vector3.ZERO
var _draw_call_estimate: int = 0

# F184 Euclid
var _f184_rails_mm: MultiMeshInstance3D = null
var _f184_arches_mm: MultiMeshInstance3D = null
var _f184_measure_gate: Node3D = null
var _f184_measure_lbl: Label3D = null
## Where the measure gate rests while the visitor is away from the rails. Seen from the south the gate is edge-on,
## one bright post: following a visitor who stands at the landing it stood on the axis in front of the plaque.
const F184_GATE_REST_X := 2.0
const F184_GATE_REACH := 1.0      # metres beyond a rail within which the gate glides with the visitor
var _f184_gate_x: float = F184_GATE_REST_X
var _f184_gap_m: float = 1.60

# F185 Non-Euclidean
var _f185_canopy_mm: MultiMeshInstance3D = null
var _f185_tri_mm: MultiMeshInstance3D = null
var _f185_arrow_node: Node3D = null
var _f185_holonomy_deg: float = 90.0
var _f185_angle_sum_deg: float = 270.0

# F186 Russell
var _f186_wall_mm: MultiMeshInstance3D = null
var _f186_floor_in: MeshInstance3D = null
var _f186_floor_out: MeshInstance3D = null
var _f186_banner_lbl: Label3D = null
var _f186_in_mat: StandardMaterial3D = null
var _f186_out_mat: StandardMaterial3D = null
var _f186_player_inside_geom: bool = false
var _f186_effective_state: String = "OUTSIDE"
var _f186_flip_count: int = 0
var _f186_last_geom_inside: bool = false

# F187 Gödel
var _f187_posts_mm: MultiMeshInstance3D = null
var _f187_lintels_mm: MultiMeshInstance3D = null
var _f187_gap_lbl: Label3D = null
var _f187_open_arch_idx: int = 3
var _f187_axiom_level: int = 0
var _f187_arch_xs: Array[float] = [-15.0, -10.0, -5.0, 0.0, 5.0, 10.0, 15.0]

# F188 Escher
var _f188_steps_mm: MultiMeshInstance3D = null
var _f188_pulses_mm: MultiMeshInstance3D = null
var _f188_seam_bar: MeshInstance3D = null
var _f188_seam_lbl: Label3D = null

# F189 Brouwer
var _f189_planks_mm: MultiMeshInstance3D = null
var _f189_ghosts_mm: MultiMeshInstance3D = null
var _f189_built_flags: Array[float] = []
var _f189_built_count: int = 0
const F189_N_PLANKS := 34

# F190 Florensky
var _f190_west_mm: MultiMeshInstance3D = null
var _f190_east_mm: MultiMeshInstance3D = null
var _f190_weave_mm: MultiMeshInstance3D = null
var _f190_center_lbl: Label3D = null
var _f190_exploding: bool = false

# F191 Synthesis
var _f191_ribs_mm: MultiMeshInstance3D = null
var _f191_crown: Node3D = null


func apply_grid_config(config: Dictionary) -> void:
	if config.has("mode"):
		mode = str(config.mode)
	if config.has("seed"):
		seed_val = int(config.seed)
	if config.has("lectern"):
		_place_lectern_from(config["lectern"])
	if config.has("open_arches") and config["open_arches"] is Array:
		open_arches = config["open_arches"]
	if is_inside_tree():
		_built = false
		_build_floor_paradox()


func set_probe_player_local(pos: Vector3) -> void:
	_manual_player_override = true
	_manual_player_pos = pos
	_player_local = pos
	_player_detected = true


func clear_probe_player_local() -> void:
	_manual_player_override = false


func cycle_mode() -> int:
	match mode:
		"euclid_parallel":
			_sub_mode = (_sub_mode + 1) % EUCLID_MODES.size()
		"noneuclidean_spaces":
			_sub_mode = (_sub_mode + 1) % NONEUC_MODES.size()
		"russell_paradox":
			_sub_mode = (_sub_mode + 1) % RUSSELL_MODES.size()
		"godel_incompleteness":
			_sub_mode = (_sub_mode + 1) % GODEL_MODES.size()
			_f187_axiom_level = _sub_mode
		"escher_impossible":
			_sub_mode = (_sub_mode + 1) % ESCHER_MODES.size()
		"brouwer_intuitionism":
			_sub_mode = (_sub_mode + 1) % BROUWER_MODES.size()
			if _sub_mode == 2:
				_reset_brouwer_causeway()
				_sub_mode = 0
		"florensky_paraconsistent":
			_sub_mode = (_sub_mode + 1) % FLORENSKY_MODES.size()
		"crisis_synthesis":
			_sub_mode = (_sub_mode + 1) % SYNTH_MODES.size()
	_refresh_lectern_label()
	if _built:
		_update_live(0.016)
	return _sub_mode


func get_telemetry() -> Dictionary:
	var base := {
		"mode": mode,
		"sub_mode": _sub_mode,
		"draw_calls_est": _draw_call_estimate,
		"player_local": [snappedf(_player_local.x, 0.02), snappedf(_player_local.z, 0.02)],
	}
	match mode:
		"euclid_parallel":
			base["axiom"] = EUCLID_MODES[_sub_mode]
			base["rail_gap_m"] = snappedf(_f184_gap_m, 0.02)
		"noneuclidean_spaces":
			base["geometry"] = NONEUC_MODES[_sub_mode]
			base["angle_sum_deg"] = snappedf(_f185_angle_sum_deg, 0.5)
			base["holonomy_deg"] = snappedf(_f185_holonomy_deg, 0.5)
		"russell_paradox":
			base["rule_mode"] = RUSSELL_MODES[_sub_mode]
			base["inside_geometry"] = _f186_player_inside_geom
			base["paradox_state"] = _f186_effective_state
			base["flip_count"] = _f186_flip_count
		"godel_incompleteness":
			base["open_arch_index"] = _f187_open_arch_idx
			base["axiom_level"] = _f187_axiom_level
		"escher_impossible":
			base["view"] = ESCHER_MODES[_sub_mode]
			base["seam_revealed"] = (_sub_mode == 1)
		"brouwer_intuitionism":
			base["view"] = BROUWER_MODES[_sub_mode]
			base["planks_built"] = _f189_built_count
			base["planks_total"] = F189_N_PLANKS
		"florensky_paraconsistent":
			base["logic"] = FLORENSKY_MODES[_sub_mode]
			base["exploding"] = _f190_exploding
		"crisis_synthesis":
			base["view"] = SYNTH_MODES[_sub_mode]
			base["cracks_converged"] = 7
	return base


func _ready() -> void:
	_build_floor_paradox()


func _build_floor_paradox() -> void:
	if _built:
		return
	_built = true
	for c in get_children():
		c.free()
	_draw_call_estimate = 0
	_f186_flip_count = 0
	_f186_last_geom_inside = false
	_f189_built_flags.clear()
	_f189_built_count = 0

	match mode:
		"euclid_parallel":
			_build_f184_euclid()
		"noneuclidean_spaces":
			_build_f185_noneuclidean()
		"russell_paradox":
			_build_f186_russell()
		"godel_incompleteness":
			_build_f187_godel()
		"escher_impossible":
			_build_f188_escher()
		"brouwer_intuitionism":
			_build_f189_brouwer()
		"florensky_paraconsistent":
			_build_f190_florensky()
		"crisis_synthesis":
			_build_f191_synthesis()

	_build_arrival_lectern()
	_update_live(0.016)


# ═══════════════════════════════════════════════════════════════════════════
# F184 · EUCLID_PARALLEL — 32m Bending Parallel Tracks + 9 Obsidian Arches + Live Measure Gate
# ═══════════════════════════════════════════════════════════════════════════
func _build_f184_euclid() -> void:
	var frame_mat := Bauhaus.mat("frame", "monochrome")
	var cyan_mat := _emissive_mat(Color("18e8f4"), 1.35)

	# 2 rails x 32 segments = 64 glowing floor rail segments (1 DC!)
	var seg_m := BoxMesh.new()
	seg_m.size = Vector3.ONE
	var r_mm := MultiMesh.new()
	r_mm.transform_format = MultiMesh.TRANSFORM_3D
	r_mm.use_colors = true
	r_mm.mesh = seg_m
	r_mm.instance_count = 64
	_f184_rails_mm = MultiMeshInstance3D.new()
	_f184_rails_mm.name = "MM_EuclidParallelRails"
	_f184_rails_mm.multimesh = r_mm
	_f184_rails_mm.material_override = _vertex_emissive_mat(0.95)
	_f184_rails_mm.extra_cull_margin = 24.0
	add_child(_f184_rails_mm)
	_draw_call_estimate += 1

	# 9 tall obsidian architectural measuring arches (each = 2 posts + 1 lintel = 27 boxes in 1 DC!)
	var a_mm := MultiMesh.new()
	a_mm.transform_format = MultiMesh.TRANSFORM_3D
	a_mm.use_colors = true
	a_mm.mesh = seg_m
	a_mm.instance_count = 27
	_f184_arches_mm = MultiMeshInstance3D.new()
	_f184_arches_mm.name = "MM_EuclidPortalArches"
	_f184_arches_mm.multimesh = a_mm
	_f184_arches_mm.material_override = _vertex_shaded_mat(0.28)
	_f184_arches_mm.extra_cull_margin = 24.0
	add_child(_f184_arches_mm)
	_draw_call_estimate += 1

	# Live Perpendicular Measure Gate gliding with Ada along X!
	_f184_measure_gate = Node3D.new()
	_f184_measure_gate.name = "PerpendicularMeasureGate"
	add_child(_f184_measure_gate)
	_add_box(_f184_measure_gate, Vector3(0.08, 3.85, 0.08), Vector3(0.0, 1.925, -0.9), cyan_mat)
	_add_box(_f184_measure_gate, Vector3(0.08, 3.85, 0.08), Vector3(0.0, 1.925, 0.9), cyan_mat)
	_add_box(_f184_measure_gate, Vector3(0.10, 0.10, 1.9), Vector3(0.0, 3.85, 0.0), frame_mat)
	_f184_measure_lbl = _add_stage_label(_f184_measure_gate, "GAP = 1.60 M · CONSTANT", Vector3(0.0, 4.22, 0.0), Color("8cf8ff"), 22)

	_add_stage_label(self, "TWO STRAIGHT WALKS  ·  DO THEY EVER MEET?", Vector3(0.0, 4.55, 5.1), Color("e8fbff"), 24)
	_add_soft_light(Vector3(0.0, 4.4, 5.0), Color("28e2ff"), 1.4, 18.0)
	_draw_call_estimate += 3


# ═══════════════════════════════════════════════════════════════════════════
# F185 · NONEUCLIDEAN_SPACES — 36m Warping Curvature Canopy + Walkable Geodesic Triangle + Holonomy Arrow
# ═══════════════════════════════════════════════════════════════════════════
func _build_f185_noneuclidean() -> void:
	var seg_m := BoxMesh.new()
	seg_m.size = Vector3.ONE

	# 1. Overhead 36m Curvature Canopy (5 transverse arches x 12 segments = 60 ribs in 1 DC!)
	var c_mm := MultiMesh.new()
	c_mm.transform_format = MultiMesh.TRANSFORM_3D
	c_mm.use_colors = true
	c_mm.mesh = seg_m
	c_mm.instance_count = 60
	_f185_canopy_mm = MultiMeshInstance3D.new()
	_f185_canopy_mm.name = "MM_CurvatureVaultCanopy"
	_f185_canopy_mm.multimesh = c_mm
	_f185_canopy_mm.material_override = _vertex_shaded_mat(0.25)
	_f185_canopy_mm.extra_cull_margin = 26.0
	add_child(_f185_canopy_mm)
	_draw_call_estimate += 1

	# 2. Walkable South-Center Geodesic Triangle (3 curved sides x 10 segments = 30 segments, 1 DC!)
	var t_mm := MultiMesh.new()
	t_mm.transform_format = MultiMesh.TRANSFORM_3D
	t_mm.use_colors = true
	t_mm.mesh = seg_m
	t_mm.instance_count = 30
	_f185_tri_mm = MultiMeshInstance3D.new()
	_f185_tri_mm.name = "MM_WalkableGeodesicTriangle"
	_f185_tri_mm.multimesh = t_mm
	_f185_tri_mm.material_override = _vertex_emissive_mat(0.95)
	add_child(_f185_tri_mm)
	_draw_call_estimate += 1

	# 3. Live Parallel-Transport Holonomy Arrow gliding beside Ada!
	_f185_arrow_node = Node3D.new()
	_f185_arrow_node.name = "ParallelTransportArrow"
	add_child(_f185_arrow_node)
	var gold_mat := _emissive_mat(Color("ffbe36"), 1.45)
	_add_box(_f185_arrow_node, Vector3(0.10, 0.10, 1.35), Vector3(0.0, 2.65, 0.0), gold_mat)
	var tip := _add_box(_f185_arrow_node, Vector3(0.32, 0.14, 0.32), Vector3(0.0, 2.65, -0.68), gold_mat)
	tip.rotation_degrees.y = 45.0
	_add_stage_label(_f185_arrow_node, "PARALLEL TRANSPORT", Vector3(0.0, 3.05, 0.0), Color("ffe28a"), 18)

	_add_stage_label(self, "CURVED SPACE  ·  WALK THREE STRAIGHT TURNS", Vector3(0.0, 4.75, 4.8), Color("ffecba"), 24)
	_add_soft_light(Vector3(0.0, 4.4, 4.8), Color("ffb642"), 1.5, 18.0)
	_draw_call_estimate += 3


# ═══════════════════════════════════════════════════════════════════════════
# F186 · RUSSELL_PARADOX — Walk-In Set Enclosure R = { x | x ∉ x } Whose Walls Snap-Invert On Entry!
# ═══════════════════════════════════════════════════════════════════════════
func _build_f186_russell() -> void:
	# Centered cleanly at (0.0, 0.0, +4.45) — 100% open between russell_paradox_workbench (0, 7) and diagonal_grid (0, 1.8)!
	var seg_m := BoxMesh.new()
	seg_m.size = Vector3.ONE

	# 16 luminous architectural enclosure blades forming a walkable open-door chamber (5.4m x 2.6m x 4.0m, 1 DC!)
	var w_mm := MultiMesh.new()
	w_mm.transform_format = MultiMesh.TRANSFORM_3D
	w_mm.use_colors = true
	w_mm.mesh = seg_m
	w_mm.instance_count = 16
	_f186_wall_mm = MultiMeshInstance3D.new()
	_f186_wall_mm.name = "MM_RussellSetChamber"
	_f186_wall_mm.multimesh = w_mm
	_f186_wall_mm.material_override = _vertex_shaded_mat(0.24)
	add_child(_f186_wall_mm)
	_draw_call_estimate += 1

	# Floor INSIDE plate vs OUTSIDE boundary ring
	_f186_in_mat = _emissive_mat(Color("18e6f0"), 1.25)
	_f186_in_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_f186_in_mat.albedo_color.a = 0.42
	_f186_floor_in = _add_box(self, Vector3(3.4, 0.025, 1.55), Vector3(0.0, 0.02, 4.75), _f186_in_mat)

	_f186_out_mat = _emissive_mat(Color("ff2e64"), 1.45)
	_f186_floor_out = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 2.15
	tm.outer_radius = 2.28
	tm.rings = 36
	_f186_floor_out.mesh = tm
	_f186_floor_out.material_override = _f186_out_mat
	_f186_floor_out.position = Vector3(0.0, 3.92, 4.75)
	add_child(_f186_floor_out)

	_f186_banner_lbl = _add_stage_label(self, "SET R: CONTAINS ONLY BODIES OUTSIDE IT  ·  STEP INSIDE", Vector3(0.0, 4.42, 4.75), Color("ff9eb8"), 22)

	# Glowing floor links to West (NULL / fence_beyond) & East (ERROR / in_and_out)
	var rail_m := _emissive_mat(Color("ff326e"), 1.30)
	_add_floor_rail(Vector3(-15.5, 0.02, 4.75), Vector3(-2.1, 0.02, 4.75), 0.08, rail_m)
	_add_floor_rail(Vector3(2.1, 0.02, 4.75), Vector3(15.5, 0.02, 4.75), 0.08, rail_m)
	_add_soft_light(Vector3(0.0, 4.2, 4.75), Color("ff3270"), 1.4, 16.0)
	_draw_call_estimate += 4


# ═══════════════════════════════════════════════════════════════════════════
# F187 · GODEL_INCOMPLETENESS — 7 Proof Arches Along 32m Promenade: Closing One Splits the Next Higher!
# ═══════════════════════════════════════════════════════════════════════════
func _build_f187_godel() -> void:
	var seg_m := BoxMesh.new()
	seg_m.size = Vector3.ONE

	# 7 Arches x 2 matte obsidian vertical posts = 14 posts (1 DC!)
	var p_mm := MultiMesh.new()
	p_mm.transform_format = MultiMesh.TRANSFORM_3D
	p_mm.use_colors = true
	p_mm.mesh = seg_m
	p_mm.instance_count = 14
	_f187_posts_mm = MultiMeshInstance3D.new()
	_f187_posts_mm.name = "MM_GodelArchPosts"
	_f187_posts_mm.multimesh = p_mm
	_f187_posts_mm.material_override = _vertex_shaded_mat(0.30)
	_f187_posts_mm.extra_cull_margin = 24.0
	add_child(_f187_posts_mm)
	_draw_call_estimate += 1

	# 7 Arches x 2 split lintel halves = 14 lintel beams (close flush in emerald OR split & rise upward in crimson! 1 DC!)
	var l_mm := MultiMesh.new()
	l_mm.transform_format = MultiMesh.TRANSFORM_3D
	l_mm.use_colors = true
	l_mm.mesh = seg_m
	l_mm.instance_count = 14
	_f187_lintels_mm = MultiMeshInstance3D.new()
	_f187_lintels_mm.name = "MM_GodelSplitLintels"
	_f187_lintels_mm.multimesh = l_mm
	_f187_lintels_mm.material_override = _vertex_emissive_mat(0.95)
	_f187_lintels_mm.extra_cull_margin = 24.0
	add_child(_f187_lintels_mm)
	_draw_call_estimate += 1

	for i in _f187_arch_xs.size():
		_add_stage_label(self, "G%d" % (i + 1), Vector3(_f187_arch_xs[i], 0.36, 6.2), Color("d6ffe8"), 20)

	_f187_gap_lbl = _add_stage_label(self, "UNCLOSABLE GAP  ·  WALK FORWARD TO WATCH IT MOVE UP", Vector3(0.0, 4.65, 5.0), Color("ff6484"), 22)
	_add_floor_rail(Vector3(-15.5, 0.02, 5.0), Vector3(15.5, 0.02, 5.0), 0.09, _emissive_mat(Color("22e89a"), 1.35))
	_add_soft_light(Vector3(0.0, 4.3, 5.0), Color("28e8a0"), 1.4, 18.0)
	_draw_call_estimate += 3


# ═══════════════════════════════════════════════════════════════════════════
# F188 · ESCHER_IMPOSSIBLE — 14m x 10m Continuous Ascending Penrose Light-Stair Cloister + Hidden Seam
# ═══════════════════════════════════════════════════════════════════════════
func _build_f188_escher() -> void:
	var seg_m := BoxMesh.new()
	seg_m.size = Vector3.ONE

	# 4 flights x 12 luminous ascending stair-treads around the open 13m x 9.6m court = 48 treads (1 DC!)
	var s_mm := MultiMesh.new()
	s_mm.transform_format = MultiMesh.TRANSFORM_3D
	s_mm.use_colors = true
	s_mm.mesh = seg_m
	s_mm.instance_count = 48
	_f188_steps_mm = MultiMeshInstance3D.new()
	_f188_steps_mm.name = "MM_EscherPerimeterFlights"
	_f188_steps_mm.multimesh = s_mm
	_f188_steps_mm.material_override = _vertex_shaded_mat(0.24)
	_f188_steps_mm.extra_cull_margin = 24.0
	add_child(_f188_steps_mm)
	_draw_call_estimate += 1

	# 16 endlessly climbing golden walker pulses racing clockwise around all 4 ascending flights (1 DC!)
	var p_mm := MultiMesh.new()
	p_mm.transform_format = MultiMesh.TRANSFORM_3D
	p_mm.use_colors = true
	p_mm.mesh = seg_m
	p_mm.instance_count = 16
	_f188_pulses_mm = MultiMeshInstance3D.new()
	_f188_pulses_mm.name = "MM_EscherClimbingPulses"
	_f188_pulses_mm.multimesh = p_mm
	_f188_pulses_mm.material_override = _vertex_emissive_mat(0.95)
	_f188_pulses_mm.extra_cull_margin = 24.0
	add_child(_f188_pulses_mm)
	_draw_call_estimate += 1

	# Hidden crimson vertical shear-drop seam at North-West corner (-6.5, y, -4.8) — revealed when toggled!
	_f188_seam_bar = _add_box(self, Vector3(0.24, 3.2, 0.24), Vector3(-6.5, 2.35, -4.8), _emissive_mat(Color("ff2454"), 1.65))
	_f188_seam_lbl = _add_stage_label(self, "EVERY STEP CLIMBS UP  ·  YET THE LOOP CLOSES", Vector3(0.0, 4.60, 4.8), Color("dceeff"), 24)
	_add_soft_light(Vector3(0.0, 4.4, 0.0), Color("88c8ff"), 1.5, 18.0)
	_draw_call_estimate += 3


# ═══════════════════════════════════════════════════════════════════════════
# F189 · BROUWER_INTUITIONISM — 34m Constructive Causeway: Planks Build Themselves Directly Underfoot!
# ═══════════════════════════════════════════════════════════════════════════
func _build_f189_brouwer() -> void:
	var seg_m := BoxMesh.new()
	seg_m.size = Vector3.ONE

	# 34 solid luminous constructive planks + 68 vertical side balustrade posts = 102 instances (1 DC!)
	var p_mm := MultiMesh.new()
	p_mm.transform_format = MultiMesh.TRANSFORM_3D
	p_mm.use_colors = true
	p_mm.mesh = seg_m
	p_mm.instance_count = F189_N_PLANKS * 3
	_f189_planks_mm = MultiMeshInstance3D.new()
	_f189_planks_mm.name = "MM_BrouwerConstructedPlanks"
	_f189_planks_mm.multimesh = p_mm
	_f189_planks_mm.material_override = _vertex_shaded_mat(0.26)
	_f189_planks_mm.extra_cull_margin = 26.0
	add_child(_f189_planks_mm)
	_draw_call_estimate += 1

	# 34 dim wireframe-like ghost outline rails showing where classical logic "claims" a bridge exists (1 DC!)
	var g_mm := MultiMesh.new()
	g_mm.transform_format = MultiMesh.TRANSFORM_3D
	g_mm.use_colors = true
	g_mm.mesh = seg_m
	g_mm.instance_count = F189_N_PLANKS
	_f189_ghosts_mm = MultiMeshInstance3D.new()
	_f189_ghosts_mm.name = "MM_BrouwerUnbuiltGhosts"
	_f189_ghosts_mm.multimesh = g_mm
	_f189_ghosts_mm.material_override = _vertex_emissive_mat(0.85)
	_f189_ghosts_mm.extra_cull_margin = 26.0
	add_child(_f189_ghosts_mm)
	_draw_call_estimate += 1

	_reset_brouwer_causeway()
	_add_stage_label(self, "NO BRIDGE EXISTS UNTIL YOU WALK IT INTO BEING", Vector3(0.0, 4.40, 5.8), Color("fff0c2"), 24)
	_add_soft_light(Vector3(0.0, 4.2, 5.8), Color("ffcf64"), 1.5, 18.0)
	_draw_call_estimate += 2


func _reset_brouwer_causeway() -> void:
	_f189_built_flags.clear()
	_f189_built_flags.resize(F189_N_PLANKS)
	for i in F189_N_PLANKS:
		# Seed 3 arrival threshold planks right beside South Spawn (x = -1..+1) so visitor sees the first step!
		var px: float = -16.5 + float(i) * 1.0
		_f189_built_flags[i] = 1.0 if absf(px) <= 1.2 else 0.0


# ═══════════════════════════════════════════════════════════════════════════
# F190 · FLORENSKY_PARACONSISTENT — Twin-Truth Split Sanctuary (West Cyan A | East Amber ¬A) + Calm Weave
# ═══════════════════════════════════════════════════════════════════════════
func _build_f190_florensky() -> void:
	var seg_m := BoxMesh.new()
	seg_m.size = Vector3.ONE

	# 1. West Nave (Statement A · Vertical Cobalt-Cyan Structural Ribs, 18 ribs in 1 DC!)
	var w_mm := MultiMesh.new()
	w_mm.transform_format = MultiMesh.TRANSFORM_3D
	w_mm.use_colors = true
	w_mm.mesh = seg_m
	w_mm.instance_count = 18
	_f190_west_mm = MultiMeshInstance3D.new()
	_f190_west_mm.name = "MM_FlorenskyWestA"
	_f190_west_mm.multimesh = w_mm
	_f190_west_mm.material_override = _vertex_shaded_mat(0.24)
	_f190_west_mm.extra_cull_margin = 24.0
	add_child(_f190_west_mm)
	_draw_call_estimate += 1

	# 2. East Nave (Statement ¬A · Horizontal Amber-Crimson Cantilever Ribs, 18 ribs in 1 DC!)
	var e_mm := MultiMesh.new()
	e_mm.transform_format = MultiMesh.TRANSFORM_3D
	e_mm.use_colors = true
	e_mm.mesh = seg_m
	e_mm.instance_count = 18
	_f190_east_mm = MultiMeshInstance3D.new()
	_f190_east_mm.name = "MM_FlorenskyEastNotA"
	_f190_east_mm.multimesh = e_mm
	_f190_east_mm.material_override = _vertex_shaded_mat(0.24)
	_f190_east_mm.extra_cull_margin = 24.0
	add_child(_f190_east_mm)
	_draw_call_estimate += 1

	# 3. Center Paraconsistent Interweave Vault (X = 0 · 20 interwoven violet-gold overhead cross-ribs, 1 DC!)
	var v_mm := MultiMesh.new()
	v_mm.transform_format = MultiMesh.TRANSFORM_3D
	v_mm.use_colors = true
	v_mm.mesh = seg_m
	v_mm.instance_count = 20
	_f190_weave_mm = MultiMeshInstance3D.new()
	_f190_weave_mm.name = "MM_FlorenskyInterweave"
	_f190_weave_mm.multimesh = v_mm
	_f190_weave_mm.material_override = _vertex_emissive_mat(0.95)
	add_child(_f190_weave_mm)
	_draw_call_estimate += 1

	_add_floor_rail(Vector3(-16.0, 0.02, 5.2), Vector3(-0.3, 0.02, 5.2), 0.12, _emissive_mat(Color("16c8ff"), 1.35))
	_add_floor_rail(Vector3(0.3, 0.02, 5.2), Vector3(16.0, 0.02, 5.2), 0.12, _emissive_mat(Color("ff6428"), 1.35))
	_add_stage_label(self, "A (TRUE)", Vector3(-8.5, 3.85, 5.2), Color("5ce2ff"), 26)
	_add_stage_label(self, "¬A (NOT TRUE)", Vector3(8.5, 3.85, 5.2), Color("ff9e5c"), 26)
	_f190_center_lbl = _add_stage_label(self, "A ∧ ¬A  ·  HELD TOGETHER WITHOUT EXPLOSION", Vector3(0.0, 4.65, 4.4), Color("e6c8ff"), 22)
	_add_soft_light(Vector3(-8.0, 4.2, 4.5), Color("22b8ff"), 1.4, 15.0)
	_add_soft_light(Vector3(8.0, 4.2, 4.5), Color("ff6c2c"), 1.4, 15.0)
	_draw_call_estimate += 3


# ═══════════════════════════════════════════════════════════════════════════
# F191 · CRISIS_SYNTHESIS — Seven Colored Crisis Light-Ribs Converging Above qfep_formula_3d
# ═══════════════════════════════════════════════════════════════════════════
func _build_f191_synthesis() -> void:
	var seg_m := BoxMesh.new()
	seg_m.size = Vector3.ONE

	# 7 colored parabolic light-ribs (x 10 segments = 70 instances) sweeping from all 7 crisis zones into Center Crown!
	var r_mm := MultiMesh.new()
	r_mm.transform_format = MultiMesh.TRANSFORM_3D
	r_mm.use_colors = true
	r_mm.mesh = seg_m
	r_mm.instance_count = 70
	_f191_ribs_mm = MultiMeshInstance3D.new()
	_f191_ribs_mm.name = "MM_SevenCrisisRibs"
	_f191_ribs_mm.multimesh = r_mm
	_f191_ribs_mm.material_override = _vertex_emissive_mat(0.95)
	_f191_ribs_mm.extra_cull_margin = 28.0
	add_child(_f191_ribs_mm)
	_draw_call_estimate += 1

	# Rotating Suspended Convergence Crown directly above qfep_formula_3d (0, 4.35, +4.6)
	_f191_crown = Node3D.new()
	_f191_crown.name = "CrisisConvergenceCrown"
	_f191_crown.position = Vector3(0.0, 4.35, 4.6)
	add_child(_f191_crown)
	var gold_m := _emissive_mat(Color("ffd048"), 1.45)
	var tm := TorusMesh.new()
	tm.inner_radius = 1.45
	tm.outer_radius = 1.56
	tm.rings = 32
	var r1 := MeshInstance3D.new()
	r1.mesh = tm
	r1.material_override = gold_m
	_f191_crown.add_child(r1)
	var r2 := MeshInstance3D.new()
	r2.mesh = tm
	r2.material_override = _emissive_mat(Color("24e8ff"), 1.35)
	r2.rotation_degrees = Vector3(32.0, 0.0, 22.0)
	r2.scale = Vector3.ONE * 0.72
	_f191_crown.add_child(r2)

	_add_stage_label(self, "SEVEN CRACKS IN CERTAINTY  →  F = E − λS − φΦ WAITS BELOW", Vector3(0.0, 4.92, 4.6), Color("fff2c4"), 22)
	_add_soft_light(Vector3(0.0, 4.3, 4.6), Color("ffd258"), 1.6, 18.0)
	_draw_call_estimate += 3


# ═══════════════════════════════════════════════════════════════════════════
# SHARED BAUHAUS ARRIVAL LECTERN
# It stood at (-4.45, 0, +6.65) yaw 26 until 2026-11-29: inside the building's column at (-5, 7) on all eight
# floors, in the Brouwer causeway's south rail, on the Florensky rib at (-4.38, 6.6), and out of sight from the
# landing behind the column or a cardboard plate. It stands at lectern_at / lectern_yaw now (see the top).
# ═══════════════════════════════════════════════════════════════════════════
func _place_lectern_from(given: Variant) -> void:
	var numbers: Array[float] = []
	if given is String:
		for piece in (given as String).split(",", false):
			numbers.append(float(piece))
	elif given is Array or given is PackedFloat64Array or given is PackedFloat32Array:
		for value in given:
			numbers.append(float(value))
	if numbers.size() < 2:
		return
	lectern_at = Vector2(numbers[0], numbers[1])
	lectern_yaw = numbers[2] if numbers.size() > 2 else LECTERN_YAW
	_lectern_given = true


func _build_arrival_lectern() -> void:
	var at: Vector2 = lectern_at
	if not _lectern_given and mode == "brouwer_intuitionism":
		at = LECTERN_AT_BROUWER
	var plinth := Node3D.new()
	plinth.name = "CrisisSpatialLectern"
	plinth.position = Vector3(at.x, 0.0, at.y)
	plinth.rotation_degrees.y = lectern_yaw
	add_child(plinth)

	var p_mat := Bauhaus.mat("frame", "monochrome")
	var base := _add_box(plinth, Vector3(0.92, 1.00, 0.44), Vector3(0.0, 0.50, 0.0), p_mat)
	base.name = "LecternPlinth"
	var board := _add_box(plinth, Vector3(1.04, 0.48, 0.03), Vector3(0.0, 1.31, -0.06), p_mat)
	board.name = "LecternBoard"
	board.rotation_degrees.x = -16.0

	_status_lbl = Label3D.new()
	_status_lbl.font_size = 26      # was 15: letters 2 cm tall, not readable from the landing 4 m away
	_status_lbl.pixel_size = 0.00130
	_status_lbl.modulate = Color("fafaf6")
	_status_lbl.outline_size = 0
	_status_lbl.position = Vector3(0.0, 0.0, 0.022)
	_status_lbl.width = 760
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	board.add_child(_status_lbl)
	_refresh_lectern_label()

	if ButtonScene != null:
		var btn: Node3D = ButtonScene.instantiate()
		btn.name = "CrisisAxiomButton"
		btn.position = Vector3(0.0, 1.02, 0.0)
		if btn.get("released_color") != null:
			btn.released_color = Color("ff3264") if mode in ["russell_paradox", "escher_impossible"] else Color("ffb838")
		if btn.has_signal("pressed"):
			btn.pressed.connect(func(): call_deferred("cycle_mode"))
		plinth.add_child(btn)


func _refresh_lectern_label() -> void:
	if _status_lbl == null:
		return
	match mode:
		"euclid_parallel":
			_status_lbl.text = "F184 · EUCLID'S FIFTH POSTULATE\n%s\nWALK BETWEEN THE 32M RAILS · BUTTON BENDS SPACE" % EUCLID_MODES[_sub_mode]
		"noneuclidean_spaces":
			_status_lbl.text = "F185 · NON-EUCLIDEAN CURVATURE\n%s\nWALK THE TRIANGLE · WATCH THE TRANSPORT ARROW TURN" % NONEUC_MODES[_sub_mode]
		"russell_paradox":
			_status_lbl.text = "F186 · RUSSELL'S PARADOX  R = { x | x ∉ x }\n%s\nSTEP INSIDE THE GLASS SET TO INVERT THE ROOM" % RUSSELL_MODES[_sub_mode]
		"godel_incompleteness":
			_status_lbl.text = "F187 · GÖDEL INCOMPLETENESS\n%s\nWALK TO CLOSE THE OPEN ARCH — THE GAP MOVES AHEAD" % GODEL_MODES[_sub_mode]
		"escher_impossible":
			_status_lbl.text = "F188 · ESCHER IMPOSSIBLE LOOP\n%s\nLOCAL STEPS ALWAYS CLIMB · BUTTON REVEALS SEAM" % ESCHER_MODES[_sub_mode]
		"brouwer_intuitionism":
			_status_lbl.text = "F189 · BROUWER INTUITIONISM\n%s\nWALK OUT OVER THE VOID — PLANKS BUILD UNDERFOOT" % BROUWER_MODES[_sub_mode]
		"florensky_paraconsistent":
			_status_lbl.text = "F190 · FLORENSKY PARACONSISTENT LOGIC\n%s\nSTAND AT X=0 WHERE A AND ¬A MEET" % FLORENSKY_MODES[_sub_mode]
		"crisis_synthesis":
			_status_lbl.text = "F191 · CRISIS SYNTHESIS\n%s\nALL 7 CRACKS CONVERGE ABOVE THE QFEP FORMULA" % SYNTH_MODES[_sub_mode]


# ═══════════════════════════════════════════════════════════════════════════
# LIVE PER-FRAME INTERACTION
# ═══════════════════════════════════════════════════════════════════════════
func _process(delta: float) -> void:
	if not _built:
		return
	_time += delta
	_poll_player_local()
	_update_live(delta)


func _poll_player_local() -> void:
	if _manual_player_override:
		_player_local = _manual_player_pos
		_player_detected = true
		return
	var health := get_tree().get_first_node_in_group("void_health")
	if health != null and health.get_parent() != null:
		var p_body: Node3D = health.get_parent().get("body") as Node3D
		if p_body != null:
			var lp: Vector3 = to_local(p_body.global_position)
			if absf(lp.y) < 4.5:
				_player_local = lp
				_player_detected = true
				return
	_player_detected = false


func _update_live(delta: float) -> void:
	match mode:
		"euclid_parallel":
			_tick_f184_euclid()
		"noneuclidean_spaces":
			_tick_f185_noneuclidean()
		"russell_paradox":
			_tick_f186_russell()
		"godel_incompleteness":
			_tick_f187_godel()
		"escher_impossible":
			_tick_f188_escher()
		"brouwer_intuitionism":
			_tick_f189_brouwer(delta)
		"florensky_paraconsistent":
			_tick_f190_florensky()
		"crisis_synthesis":
			_tick_f191_synthesis()


func _euclid_half_gap(x: float) -> float:
	var u: float = clampf(absf(x) / 16.0, 0.0, 1.0)
	if _sub_mode == 0:
		return 0.80  # Parallel: exact 1.60m gap across all 32m!
	elif _sub_mode == 1:
		# Elliptic: smoothly converges to 0.00m meeting points at x = ±14m!
		return maxf(0.04, 0.88 * cos(u * PI * 0.52))
	else:
		# Hyperbolic: flares outward exponentially toward the rainy edges!
		return 0.72 + 1.35 * (u * u)


func _tick_f184_euclid() -> void:
	var r_mm: MultiMesh = _f184_rails_mm.multimesh
	var rail_col := Color("1ce8f6") if _sub_mode == 0 else (Color("ffb838") if _sub_mode == 1 else Color("ff3292"))
	var slot := 0
	for side in [-1.0, 1.0]:
		for i in 32:
			var x0: float = -16.0 + float(i) * 1.0
			var x1: float = x0 + 1.0
			var z0: float = 5.0 + side * _euclid_half_gap(x0)
			var z1: float = 5.0 + side * _euclid_half_gap(x1)
			var p0 := Vector3(x0, 0.03, z0)
			var p1 := Vector3(x1, 0.03, z1)
			var dv: Vector3 = p1 - p0
			var ln: float = maxf(0.02, dv.length())
			r_mm.set_instance_transform(slot, Transform3D(Basis(Quaternion(Vector3.UP, dv / ln)) * Basis.from_scale(Vector3(0.11, ln, 0.05)), (p0 + p1) * 0.5))
			r_mm.set_instance_color(slot, rail_col)
			slot += 1

	# 9 Obsidian Arches matching exact rail separation at each X station!
	var a_mm: MultiMesh = _f184_arches_mm.multimesh
	var aslot := 0
	for k in 9:
		var ax: float = -16.0 + float(k) * 4.0
		var hg: float = maxf(0.32, _euclid_half_gap(ax))
		var h: float = 3.95
		var post_c := Color("1a1e28")
		var lint_c := rail_col.lerp(Color("222834"), 0.45)
		if _arch_left_out(ax):
			for part in 3:
				a_mm.set_instance_transform(aslot + part, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(ax, 0.0, 5.0)))
			aslot += 3
			continue
		a_mm.set_instance_transform(aslot, Transform3D(Basis.from_scale(Vector3(0.14, h, 0.16)), Vector3(ax, h * 0.5, 5.0 - hg)))
		a_mm.set_instance_color(aslot, post_c)
		a_mm.set_instance_transform(aslot + 1, Transform3D(Basis.from_scale(Vector3(0.14, h, 0.16)), Vector3(ax, h * 0.5, 5.0 + hg)))
		a_mm.set_instance_color(aslot + 1, post_c)
		a_mm.set_instance_transform(aslot + 2, Transform3D(Basis.from_scale(Vector3(0.16, 0.14, hg * 2.0 + 0.18)), Vector3(ax, h, 5.0)))
		a_mm.set_instance_color(aslot + 2, lint_c)
		aslot += 3

	var mx: float = sin(_time * 0.55) * 10.0
	if _player_detected:
		var at_x: float = clampf(_player_local.x, -14.5, 14.5)
		if absf(_player_local.z - 5.0) <= _euclid_half_gap(at_x) + F184_GATE_REACH:
			_f184_gate_x = at_x
		mx = _f184_gate_x
	var m_hg: float = _euclid_half_gap(mx)
	_f184_gap_m = m_hg * 2.0
	_f184_measure_gate.position = Vector3(mx, 0.0, 5.0)
	_f184_measure_gate.scale = Vector3(1.0, 1.0, maxf(0.25, m_hg / 0.90))
	var tag: String = "CONSTANT" if _sub_mode == 0 else ("CONVERGING" if _sub_mode == 1 else "DIVERGING")
	_f184_measure_lbl.text = "GAP = %.2f M · %s" % [_f184_gap_m, tag]


func _arch_left_out(ax: float) -> bool:
	for given in open_arches:
		if (given is float or given is int) and absf(float(given) - ax) < 0.5:
			return true
	return false


func _tick_f185_noneuclidean() -> void:
	# _sub_mode: 0 = Spherical Dome (+1), 1 = Flat Plane (0), 2 = Hyperbolic Saddle (-1)
	var curv: float = 1.0 if _sub_mode == 0 else (0.0 if _sub_mode == 1 else -1.0)
	_f185_angle_sum_deg = 270.0 if _sub_mode == 0 else (180.0 if _sub_mode == 1 else 120.0)
	_f185_holonomy_deg = 90.0 if _sub_mode == 0 else (0.0 if _sub_mode == 1 else -60.0)
	var base_c := Color("ffae32") if _sub_mode == 0 else (Color("22e8f6") if _sub_mode == 1 else Color("ff3298"))

	# 1. Overhead 36m Curvature Canopy (5 transverse arches x 12 segments)
	var c_mm: MultiMesh = _f185_canopy_mm.multimesh
	var slot := 0
	var zs := [-5.8, -3.4, 3.4, 5.2, 6.8]
	for zi in 5:
		var z_val: float = zs[zi]
		for seg in 12:
			var u0: float = float(seg) / 12.0
			var u1: float = float(seg + 1) / 12.0
			var x0: float = lerpf(-17.5, 17.5, u0)
			var x1: float = lerpf(-17.5, 17.5, u1)
			var n0: float = (x0 / 17.5)
			var n1: float = (x1 / 17.5)
			var zn: float = z_val / 7.0
			var y0: float = clampf(4.25 + curv * (0.65 * (1.0 - n0 * n0) - 0.55 * zn * zn) if curv > 0.0 else (4.25 if curv == 0.0 else 4.05 + 0.72 * (n0 * n0 - zn * zn)), 2.95, 5.10)
			var y1: float = clampf(4.25 + curv * (0.65 * (1.0 - n1 * n1) - 0.55 * zn * zn) if curv > 0.0 else (4.25 if curv == 0.0 else 4.05 + 0.72 * (n1 * n1 - zn * zn)), 2.95, 5.10)
			var p0 := Vector3(x0, y0, z_val)
			var p1 := Vector3(x1, y1, z_val)
			var dv: Vector3 = p1 - p0
			var ln: float = maxf(0.05, dv.length())
			c_mm.set_instance_transform(slot, Transform3D(Basis(Quaternion(Vector3.UP, dv / ln)) * Basis.from_scale(Vector3(0.14, ln, 0.14)), (p0 + p1) * 0.5))
			c_mm.set_instance_color(slot, base_c.lerp(Color("1c2230"), 0.25))
			slot += 1

	# 2. Walkable Geodesic Triangle in South-Center open court: corners A(-3.2, 6.4), B(+3.2, 6.4), C(0.0, 2.2)
	var verts := [Vector3(-3.2, 0.035, 6.4), Vector3(3.2, 0.035, 6.4), Vector3(0.0, 0.035, 2.2)]
	var center := Vector3(0.0, 0.035, 5.0)
	var t_mm: MultiMesh = _f185_tri_mm.multimesh
	var tslot := 0
	for edge in 3:
		var va: Vector3 = verts[edge]
		var vb: Vector3 = verts[(edge + 1) % 3]
		var mid: Vector3 = (va + vb) * 0.5
		var out_n: Vector3 = (mid - center).normalized()
		var bulge: float = curv * 1.15
		for s in 10:
			var u0: float = float(s) / 10.0
			var u1: float = float(s + 1) / 10.0
			var p0: Vector3 = va.lerp(vb, u0) + out_n * (sin(u0 * PI) * bulge)
			var p1: Vector3 = va.lerp(vb, u1) + out_n * (sin(u1 * PI) * bulge)
			var dv: Vector3 = p1 - p0
			var ln: float = maxf(0.02, dv.length())
			t_mm.set_instance_transform(tslot, Transform3D(Basis(Quaternion(Vector3.UP, dv / ln)) * Basis.from_scale(Vector3(0.14, ln, 0.05)), (p0 + p1) * 0.5))
			t_mm.set_instance_color(tslot, base_c)
			tslot += 1

	# 3. Live Parallel-Transport Holonomy Arrow following Ada's walk around the triangle!
	var ap: Vector3 = Vector3(_player_local.x, 0.0, _player_local.z) if _player_detected else Vector3(0.0, 0.0, 4.8)
	var ang_around: float = atan2(ap.z - 5.0, ap.x)
	var frac: float = fposmod(ang_around / TAU + 0.5, 1.0)
	_f185_arrow_node.position = Vector3(clampf(ap.x, -4.5, 4.5), 0.0, clampf(ap.z, 2.0, 7.0))
	_f185_arrow_node.rotation.y = deg_to_rad(_f185_holonomy_deg * frac)


func _tick_f186_russell() -> void:
	# Chamber bounds: X in [-2.05, +2.05], Z in [3.95, 5.55] (still encloses probe test point (0, 0, 4.45))
	_f186_player_inside_geom = _player_detected and absf(_player_local.x) <= 2.05 and _player_local.z >= 3.95 and _player_local.z <= 5.55
	if _f186_player_inside_geom != _f186_last_geom_inside:
		_f186_flip_count += 1
		_f186_last_geom_inside = _f186_player_inside_geom

	# THE PARADOX FLIP:
	# Stepping INSIDE geom -> Chamber claims you VIOLATE R and inverts outward ("INVERTED: OUTSIDE")!
	# Standing OUTSIDE geom -> Chamber claims you BELONG TO R and pulls inward ("CLAIMED: INSIDE")!
	var inverted: bool = _f186_player_inside_geom if _sub_mode == 0 else (_sub_mode == 1)
	_f186_effective_state = "CONTRADICTION_INVERTED_OUTSIDE" if inverted else "CLAIMED_INSIDE"

	var col_wall := Color("ff2858") if inverted else Color("18e6f0")
	var w_mm: MultiMesh = _f186_wall_mm.multimesh
	var flare: float = 0.55 if inverted else 0.0
	var tilt: float = deg_to_rad(14.0 if inverted else -4.0)
	var slot := 0
	# 16 vertical architectural wall blades ringing the walk-in set chamber (leaving crisp 3.5m front & back doorways!)
	for side_z in [-1.0, 1.0]:
		for bx in [-2.05, -1.78, 1.78, 2.05]:
			var pos := Vector3(bx * (1.0 + flare * 0.25), 2.0, 4.75 + side_z * (0.78 + flare))
			var rot := Basis(Vector3.RIGHT, side_z * tilt)
			w_mm.set_instance_transform(slot, Transform3D(rot * Basis.from_scale(Vector3(0.22, 4.0, 0.10)), pos))
			w_mm.set_instance_color(slot, col_wall.lerp(Color("161a24"), 0.28))
			slot += 1
	for side_x in [-1.0, 1.0]:
		for bz in [-0.66, -0.22, 0.22, 0.66]:
			var pos := Vector3(side_x * (2.05 + flare), 2.0, 4.75 + bz * (1.0 + flare * 0.25))
			var rot := Basis(Vector3.FORWARD, -side_x * tilt)
			w_mm.set_instance_transform(slot, Transform3D(rot * Basis.from_scale(Vector3(0.10, 4.0, 0.22)), pos))
			w_mm.set_instance_color(slot, col_wall.lerp(Color("161a24"), 0.28))
			slot += 1

	if _f186_in_mat != null:
		var ci := Color("ff2858") if inverted else Color("18e6f0")
		_f186_in_mat.albedo_color = Color(ci.r, ci.g, ci.b, 0.48)
		_f186_in_mat.emission = ci
	if _f186_out_mat != null:
		var co := Color("18e6f0") if inverted else Color("ff2858")
		_f186_out_mat.albedo_color = co
		_f186_out_mat.emission = co
	var ring_sc: float = 1.18 + 0.08 * sin(_time * 4.5) if inverted else 0.92
	_f186_floor_out.scale = Vector3(ring_sc, 1.0, ring_sc)
	_f186_banner_lbl.text = "YOU STEPPED IN (x ∈ R) → VIOLATES R → FLIPPED OUTSIDE!" if inverted else "YOU ARE OUTSIDE (x ∉ R) → BELONGS IN R → STEP INSIDE!"


func _tick_f187_godel() -> void:
	# Determine which proof arch is the currently unclosable Gödel gap: ALWAYS stays 1 step ahead of Ada!
	var nearest := 0
	var best_d := 1e9
	if _player_detected:
		for i in _f187_arch_xs.size():
			var d: float = absf(_player_local.x - _f187_arch_xs[i])
			if d < best_d:
				best_d = d
				nearest = i
	else:
		nearest = 2
	_f187_open_arch_idx = mini(_f187_arch_xs.size() - 1, maxi(nearest + 1, 2 + _f187_axiom_level))

	var p_mm: MultiMesh = _f187_posts_mm.multimesh
	var l_mm: MultiMesh = _f187_lintels_mm.multimesh
	for i in _f187_arch_xs.size():
		var ax: float = _f187_arch_xs[i]
		var is_open: bool = (i == _f187_open_arch_idx)
		var is_proven: bool = (i < _f187_open_arch_idx)
		var post_h: float = 3.75 + float(i) * 0.14
		var p_col := Color("1a2228") if not is_open else Color("3a1220")
		p_mm.set_instance_transform(i * 2, Transform3D(Basis.from_scale(Vector3(0.18, post_h, 0.22)), Vector3(ax, post_h * 0.5, 3.65)))
		p_mm.set_instance_color(i * 2, p_col)
		p_mm.set_instance_transform(i * 2 + 1, Transform3D(Basis.from_scale(Vector3(0.18, post_h, 0.22)), Vector3(ax, post_h * 0.5, 6.35)))
		p_mm.set_instance_color(i * 2 + 1, p_col)

		var l_col := Color("ff285c") if is_open else (Color("24e898") if is_proven else Color("4a566a"))
		var split_z: float = (0.58 + 0.12 * sin(_time * 3.2)) if is_open else 0.0
		var lift_y: float = (0.48 + float(_f187_axiom_level) * 0.15) if is_open else 0.0
		var tilt: float = deg_to_rad(18.0) if is_open else 0.0
		l_mm.set_instance_transform(i * 2, Transform3D(Basis(Vector3.RIGHT, -tilt) * Basis.from_scale(Vector3(0.16, 0.16, 1.32)), Vector3(ax, post_h + lift_y, 4.32 - split_z)))
		l_mm.set_instance_color(i * 2, l_col)
		l_mm.set_instance_transform(i * 2 + 1, Transform3D(Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3(0.16, 0.16, 1.32)), Vector3(ax, post_h + lift_y, 5.68 + split_z)))
		l_mm.set_instance_color(i * 2 + 1, l_col)

	_f187_gap_lbl.position = Vector3(_f187_arch_xs[_f187_open_arch_idx], 4.82, 5.0)
	_f187_gap_lbl.text = "ARCH G%d CANNOT BE CLOSED INSIDE THIS SYSTEM" % (_f187_open_arch_idx + 1)


func _tick_f188_escher() -> void:
	# 4 continuous ascending light-stair flights ringing X = ±6.5, Z = ±4.8
	var corners := [
		Vector3(-6.5, 0.0, -4.8),
		Vector3( 6.5, 0.0, -4.8),
		Vector3( 6.5, 0.0,  4.8),
		Vector3(-6.5, 0.0,  4.8),
	]
	var reveal_seam: bool = (_sub_mode == 1)
	var s_mm: MultiMesh = _f188_steps_mm.multimesh
	var slot := 0
	for fl in 4:
		var ca: Vector3 = corners[fl]
		var cb: Vector3 = corners[(fl + 1) % 4]
		for st in 12:
			var u: float = (float(st) + 0.5) / 12.0
			var p: Vector3 = ca.lerp(cb, u)
			# In local illusion mode every flight climbs smoothly 1.1m -> 3.9m; when seam revealed, the true continuous 0.7 -> 4.3m helical climb exposes the giant drop at NW corner!
			var y: float = lerpf(0.75 + float(fl) * 0.85, 0.75 + float(fl + 1) * 0.85, u) if reveal_seam else (2.15 + u * 1.45)
			var is_horiz: bool = (fl == 0 or fl == 2)
			var sz := Vector3(0.92, 0.18, 0.85) if is_horiz else Vector3(0.85, 0.18, 0.72)
			var col := Color("7ad4ff").lerp(Color("ff3278") if reveal_seam else Color("ffda68"), u)
			s_mm.set_instance_transform(slot, Transform3D(Basis.from_scale(sz), Vector3(p.x, y, p.z)))
			s_mm.set_instance_color(slot, col)
			slot += 1

	# 16 endlessly climbing golden pulses racing clockwise around the perimeter!
	var p_mm: MultiMesh = _f188_pulses_mm.multimesh
	for k in 16:
		var phase: float = fposmod(_time * 0.16 + float(k) / 16.0, 1.0)
		var f_tot: float = phase * 4.0
		var fl: int = int(floor(f_tot)) % 4
		var u: float = f_tot - floor(f_tot)
		var p: Vector3 = corners[fl].lerp(corners[(fl + 1) % 4], u)
		var y: float = (lerpf(0.75 + float(fl) * 0.85, 0.75 + float(fl + 1) * 0.85, u) if reveal_seam else (2.15 + u * 1.45)) + 0.28
		p_mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(0.32, 0.32, 0.32)), Vector3(p.x, y, p.z)))
		p_mm.set_instance_color(k, Color("ff325c") if reveal_seam else Color("ffde58"))

	if _f188_seam_bar != null:
		_f188_seam_bar.visible = reveal_seam
	if _f188_seam_lbl != null:
		_f188_seam_lbl.text = "GLOBAL SEAM REVEALED: +3.4 M VERTICAL DROP AT NW CORNER" if reveal_seam else "EVERY STEP CLIMBS UP  ·  YET THE LOOP CLOSES"


func _tick_f189_brouwer(delta: float) -> void:
	# Construct planks whenever Ada walks within 2.3m along the 34m South Causeway (Z = +5.8)!
	var classical_ghost_only: bool = (_sub_mode == 1)
	if not classical_ghost_only and _player_detected and _player_local.z >= 3.2 and _player_local.z <= 8.2:
		for i in F189_N_PLANKS:
			var px: float = -16.5 + float(i) * 1.0
			if absf(px - _player_local.x) <= 2.35:
				_f189_built_flags[i] = minf(1.0, _f189_built_flags[i] + delta * 4.5)

	var p_mm: MultiMesh = _f189_planks_mm.multimesh
	var g_mm: MultiMesh = _f189_ghosts_mm.multimesh
	_f189_built_count = 0
	for i in F189_N_PLANKS:
		var px: float = -16.5 + float(i) * 1.0
		var b: float = 0.0 if classical_ghost_only else _f189_built_flags[i]
		if b >= 0.5:
			_f189_built_count += 1
		# Solid constructed plank + 2 side balustrade posts rise smoothly from below!
		if b > 0.02:
			var y_off: float = lerpf(-0.45, 0.06, b)
			var col := Color("f0e8d6").lerp(Color("ffbe36"), 0.35)
			p_mm.set_instance_transform(i * 3, Transform3D(Basis.from_scale(Vector3(0.88, 0.10, 1.95)), Vector3(px, y_off, 5.8)))
			p_mm.set_instance_color(i * 3, col)
			p_mm.set_instance_transform(i * 3 + 1, Transform3D(Basis.from_scale(Vector3(0.08, 1.05 * b, 0.08)), Vector3(px, 0.52 * b, 4.82)))
			p_mm.set_instance_color(i * 3 + 1, Color("1a1e26"))
			p_mm.set_instance_transform(i * 3 + 2, Transform3D(Basis.from_scale(Vector3(0.08, 1.05 * b, 0.08)), Vector3(px, 0.52 * b, 6.78)))
			p_mm.set_instance_color(i * 3 + 2, Color("1a1e26"))
			g_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0.0, -50.0, 0.0)))
			g_mm.set_instance_color(i, Color.BLACK)
		else:
			for k in 3:
				p_mm.set_instance_transform(i * 3 + k, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0.0, -50.0, 0.0)))
				p_mm.set_instance_color(i * 3 + k, Color.BLACK)
			# Dim dashed ghost strip showing unconstructed classical void!
			var pulse: float = 0.35 + 0.25 * sin(_time * 2.2 + float(i) * 0.45)
			g_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.32, 0.02, 1.85)), Vector3(px, 0.025, 5.8)))
			g_mm.set_instance_color(i, Color("2e3852").lerp(Color("6c88c4"), pulse))


## The building's columns of the south row stand at x = 5 and x = 14 (z = 7), 0.9 m square. An east fin of the
## z = 6.6 row whose plan meets one is slid east until 20 cm of air shows between them: the fins float, so one
## that only just misses a column reads as a mistake. Fins 5 and 15 ran through those two columns (at 2.2 m and
## 3.7 m up) until 2026-11-29.
const F190_COLUMN_XS: Array[float] = [5.0, 14.0]
const F190_FIN_CLEAR := 1.03      # half a column (0.45) + half a fin (0.375) + 20 cm of air

func _f190_fin_x(ex: float, ez: float) -> float:
	if ez < 6.0:
		return ex      # the z = 3.6 row passes no column
	for column_x in F190_COLUMN_XS:
		if absf(ex - column_x) < F190_FIN_CLEAR:
			return column_x + F190_FIN_CLEAR
	return ex


func _tick_f190_florensky() -> void:
	# Classical explosion triggers when _sub_mode == 1 AND Ada approaches the contradiction seam (|x| < 2.4m)!
	var at_seam: bool = (not _player_detected) or absf(_player_local.x) < 2.6
	_f190_exploding = (_sub_mode == 1 and at_seam)
	var jitter_amp: float = 0.35 if _f190_exploding else 0.0

	var w_mm: MultiMesh = _f190_west_mm.multimesh
	var e_mm: MultiMesh = _f190_east_mm.multimesh
	for i in 18:
		var u: float = float(i) / 17.0
		var wx: float = lerpf(-16.0, -0.8, u)
		var wz: float = 3.6 if i % 2 == 0 else 6.6
		var ez: float = 3.6 if i % 2 == 0 else 6.6
		var ex: float = _f190_fin_x(lerpf(0.8, 16.0, u), ez)
		var jw := Vector3(sin(_time * 29.0 + float(i)), cos(_time * 23.0 + float(i)), sin(_time * 19.0)) * jitter_amp
		var je := Vector3(cos(_time * 27.0 + float(i)), sin(_time * 31.0 + float(i)), cos(_time * 17.0)) * jitter_amp
		var cw := Color("ff2048") if _f190_exploding else Color("18c8ff")
		var ce := Color("ff2048") if _f190_exploding else Color("ff6a28")
		# West A = Vertical Cool Cobalt-Cyan Structural Columns
		w_mm.set_instance_transform(i, Transform3D(Basis(Vector3.FORWARD, jitter_amp * sin(_time * 18.0 + float(i))) * Basis.from_scale(Vector3(0.18, 4.15, 0.18)), Vector3(wx, 2.08, wz) + jw))
		w_mm.set_instance_color(i, cw)
		# East ¬A = Horizontal Warm Amber-Crimson Cantilever Fins
		e_mm.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, jitter_amp * cos(_time * 18.0 + float(i))) * Basis.from_scale(Vector3(0.75, 0.16, 1.45)), Vector3(ex, 1.4 + float(i % 4) * 0.78, ez) + je))
		e_mm.set_instance_color(i, ce)

	# Center Interweave Vault (20 crossed violet-gold ribs calmly holding A and ¬A together!)
	var v_mm: MultiMesh = _f190_weave_mm.multimesh
	for k in 20:
		var u: float = float(k) / 19.0
		var pz: float = lerpf(-5.8, 6.8, u)
		var sgn: float = 1.0 if k % 2 == 0 else -1.0
		var rot := Basis(Vector3.UP, deg_to_rad(32.0 * sgn + (sin(_time * 24.0 + float(k)) * 28.0 if _f190_exploding else 0.0)))
		var col := Color("ff2048") if _f190_exploding else (Color("18c8ff").lerp(Color("c668ff"), 0.55) if k % 2 == 0 else Color("ff7a36").lerp(Color("ffd058"), 0.45))
		v_mm.set_instance_transform(k, Transform3D(rot * Basis.from_scale(Vector3(3.6, 0.08, 0.12)), Vector3(0.0, 4.15 + 0.14 * sgn, pz)))
		v_mm.set_instance_color(k, col)

	if _f190_center_lbl != null:
		_f190_center_lbl.text = "CLASSICAL EXPLOSION! (EX FALSO QUODLIBET — EVERYTHING BREAKS)" if _f190_exploding else "A ∧ ¬A  ·  HELD TOGETHER WITHOUT EXPLOSION"


func _tick_f191_synthesis() -> void:
	# 7 colored Crisis Light-Ribs sweeping from the 7 milestone positions into the Convergence Crown at (0, 4.35, +4.6)
	var sources := [
		{"p": Vector3(-16.5, 1.6,  4.6), "c": Color("18e8f4"), "grp": 2}, # F184 Euclid Cyan
		{"p": Vector3(-10.4, 1.6,  6.2), "c": Color("ffb838"), "grp": 2}, # F185 Non-Euclidean Gold
		{"p": Vector3( -7.4, 1.6,  6.6), "c": Color("ff285c"), "grp": 1}, # F186 Russell Crimson
		{"p": Vector3(-16.5, 1.6, -1.4), "c": Color("24e898"), "grp": 1}, # F187 Gödel Emerald
		{"p": Vector3(  8.8, 1.6,  6.2), "c": Color("82d4ff"), "grp": 1}, # F188 Escher Silver-Blue
		{"p": Vector3( 11.8, 1.6,  6.4), "c": Color("ffe498"), "grp": 1}, # F189 Brouwer Ivory
		{"p": Vector3( 16.6, 1.6,  3.2), "c": Color("c868ff"), "grp": 1}, # F190 Florensky Violet
	]
	var dst := Vector3(0.0, 4.35, 4.6)
	var r_mm: MultiMesh = _f191_ribs_mm.multimesh
	var slot := 0
	for i in 7:
		var src: Vector3 = sources[i].p
		var col: Color = sources[i].c
		var dim: float = 1.0 if (_sub_mode == 0 or int(sources[i].grp) == _sub_mode) else 0.22
		for s in 10:
			var u0: float = float(s) / 10.0
			var u1: float = float(s + 1) / 10.0
			var p0: Vector3 = src.lerp(dst, u0) + Vector3(0.0, sin(u0 * PI) * 1.15, 0.0)
			var p1: Vector3 = src.lerp(dst, u1) + Vector3(0.0, sin(u1 * PI) * 1.15, 0.0)
			var dv: Vector3 = p1 - p0
			var ln: float = maxf(0.02, dv.length())
			r_mm.set_instance_transform(slot, Transform3D(Basis(Quaternion(Vector3.UP, dv / ln)) * Basis.from_scale(Vector3(0.065, ln, 0.065)), (p0 + p1) * 0.5))
			r_mm.set_instance_color(slot, col * dim)
			slot += 1

	if _f191_crown != null:
		_f191_crown.rotation.y = _time * 0.65


# ═══════════════════════════════════════════════════════════════════════════
# CLEAN MATERIAL & GEOMETRY HELPERS (Rich PBR + Unclipped Luminous Ribbons)
# ═══════════════════════════════════════════════════════════════════════════
func _emissive_mat(col: Color, energy: float = 1.35) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.roughness = 0.22
	return m


func _vertex_emissive_mat(gain: float = 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(gain, gain, gain, 1.0)
	return m


func _vertex_shaded_mat(rough: float = 0.28) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = rough
	m.metallic = 0.20
	return m


func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _add_floor_rail(a: Vector3, b: Vector3, width: float, mat: Material) -> void:
	var dv: Vector3 = b - a
	var ln: float = maxf(0.05, dv.length())
	var mi := _add_box(self, Vector3(width, 0.018, ln), (a + b) * 0.5, mat)
	mi.rotation.y = atan2(dv.x, dv.z)


func _add_stage_label(parent: Node3D, txt: String, pos: Vector3, col: Color, fsize: int = 22) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.font_size = fsize
	lbl.pixel_size = 0.0042
	lbl.modulate = col
	lbl.outline_size = 6
	lbl.outline_modulate = Color("0c0e14")
	lbl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	lbl.position = pos
	parent.add_child(lbl)
	return lbl


func _add_soft_light(pos: Vector3, col: Color, energy: float, rng_m: float) -> void:
	var ol := OmniLight3D.new()
	ol.position = pos
	ol.light_color = col
	ol.light_energy = energy
	ol.omni_range = rng_m
	ol.shadow_enabled = false
	add_child(ol)
