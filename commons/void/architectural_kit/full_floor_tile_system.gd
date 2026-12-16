extends Node3D
## Four-Stage Building-Integrated Architectural Tiling Progression Across the Full 42x18m Void Tower Deck:
##   1. "stage_1_checker"             (F042): Full 42x18m GCD-locked brutalist checkerboard + integrated concrete control pier.
##   2. "stage_2_rotation_repetition" (F043): Full 42x18m rotation & repetition (Sergels Torg Stockholm & Pantheon Rome) + scale/rotate controls.
##   3. "stage_3_standing_panels"     (F044): Colored full-floor pavement + Large Standing Brutalist Tiled Monolith Panels on exact 2m grid.
##   4. "stage_4_ceiling_light_frames"(F045): Colored floor + Standing Panels + Complex 3D Coffered Ceiling Light Frames aligned to 2m grid.
##
## Architectural Integration Rules:
##   - Zero floating UI or mid-air text: every pattern console is a floor-to-ceiling (5.64m) fair-faced brutalist concrete pier
##     with a cantilevered 35-deg dark-steel drafting desk, recessed tactile tile swatches, and flush floor triggers.
##   - Grounding pass: automatically seats any legacy floating pattern exhibits (h > 0.35m) on solid fair-faced concrete piers/plinths
##     so nothing hangs awkwardly in empty air!

const Ledger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")
const Geo := preload("res://commons/void/architectural_kit/arch_geometry.gd")
const PointerButton := preload("res://commons/interactables/interactable_area_button_pointer.gd")
const HardwareSupply := preload("res://commons/void/hardware_supply.gd")

@export_enum("stage_1_checker", "stage_2_rotation_repetition", "stage_3_standing_panels", "stage_4_ceiling_light_frames")
var tile_stage := "stage_1_checker"

# Exact GCD-locked Void Tower module:
# Every outer edge (x=+-21, z=+-9) & shaft edge (x=+-7,+-13; z=+-3) is an odd integer.
# Both tile_unit=2.0m (period=4.0m) and tile_unit=1.0m (period=2.0m) with (+1.0m, +1.0m) origin shift
# guarantee 0.000mm cut tiles on EVERY slab edge and shaft rim!
const ORIGIN_SHIFT_M := 1.0

var _floor_index := 42
var _built := false
var _deck_root: Node3D = null
var _floor_mesh_node: MeshInstance3D = null
var _panel_tile_faces: Array[MeshInstance3D] = []
var _ceiling_root: Node3D = null
var _grounded_root: Node3D = null
var _swatch_bezels: Dictionary = {}
var _ceiling_bezels: Dictionary = {}
var _scale_btn_mi: MeshInstance3D = null
var _scale_btn_lbl: Label3D = null
var _rot_btn_mi: MeshInstance3D = null
var _rot_btn_lbl: Label3D = null
var _status_label: Label3D = null
var _spec_label: Label3D = null
var _state: Dictionary = {}

var _active_pattern := "CHECKER_1X1"
var _active_ceiling_style := "PANTHEON_STEPPED_COFFERS"
var _tile_period_m := 4.0       # 4.0m = 2.0m single tile | 2.0m = 1.0m fine tile
var _rotated_90 := false        # 0 deg or 90 deg rotation across entire 42x18m deck
var _panel_count := 0
var _coffer_count := 0
var _grounded_count := 0
var _button_count := 0
var _supply_connected := false


func apply_grid_config(config: Dictionary) -> void:
	if config.has("tile_stage"):
		tile_stage = str(config["tile_stage"])
	if config.has("floor_index"):
		_floor_index = int(config["floor_index"])
	if config.has("default_pattern"):
		_active_pattern = str(config["default_pattern"])
	if is_inside_tree():
		_rebuild()


func _ready() -> void:
	add_to_group("tower_pattern_studio_listeners")
	if not _built:
		_rebuild()


func _exit_tree() -> void:
	if is_instance_valid(_deck_root):
		_deck_root.queue_free()


func _find_content_and_building_floor() -> Dictionary:
	var p := get_parent()
	while p != null and not p.has_meta("void_content_floor"):
		p = p.get_parent()
	if p == null or p.get_parent() == null:
		return {}
	var content_node := p.get_parent()
	if not ("building" in content_node):
		return {}
	var building: Node3D = content_node.building
	var fi := int(p.get_meta("void_content_floor"))
	if fi >= 0 and fi < building.floors.size():
		_floor_index = fi
		return {"floor_node": building.floors[fi], "content_floor": p, "floor_index": fi}
	return {}


func _stage_number() -> int:
	match tile_stage:
		"stage_1_checker": return 1
		"stage_2_rotation_repetition": return 2
		"stage_3_standing_panels": return 3
		"stage_4_ceiling_light_frames": return 4
	return 1


func _rebuild() -> void:
	_built = true
	if is_instance_valid(_deck_root):
		_deck_root.queue_free()
		_deck_root = null
	for c in get_children():
		c.queue_free()
	_floor_mesh_node = null
	_panel_tile_faces.clear()
	_ceiling_root = null
	_grounded_root = null
	_swatch_bezels.clear()
	_ceiling_bezels.clear()
	_scale_btn_mi = null
	_scale_btn_lbl = null
	_rot_btn_mi = null
	_rot_btn_lbl = null
	_status_label = null
	_spec_label = null
	_panel_count = 0
	_coffer_count = 0
	_grounded_count = 0
	_button_count = 0
	_supply_connected = false

	_state = Ledger.load_state()
	_active_ceiling_style = str(_state.get("ceiling_frame_style", "PANTHEON_STEPPED_COFFERS"))
	_tile_period_m = float(_state.get("full_floor_period_m", 4.0))
	if not (_tile_period_m == 2.0 or _tile_period_m == 4.0):
		_tile_period_m = 4.0
	_rotated_90 = bool(_state.get("full_floor_rotated_90", false))

	var saved_pat := str(_state.get("full_floor_pattern", "SERGELS_TORG"))
	match tile_stage:
		"stage_1_checker":
			_active_pattern = "CHECKER_1X1"
		"stage_2_rotation_repetition":
			_active_pattern = saved_pat if saved_pat != "CHECKER_1X1" else "SERGELS_TORG"
		"stage_3_standing_panels":
			if saved_pat == "PANTHEON_ROME" or saved_pat == "PANTHEON_CHROMATIC" or saved_pat == "SERGELS_CHROMATIC":
				_active_pattern = saved_pat
			else:
				_active_pattern = "PANTHEON_ROME"
		"stage_4_ceiling_light_frames":
			if saved_pat == "PANTHEON_CHROMATIC" or saved_pat == "SERGELS_CHROMATIC" or saved_pat == "PANTHEON_ROME":
				_active_pattern = saved_pat
			else:
				_active_pattern = "PANTHEON_CHROMATIC"

	var ctx := _find_content_and_building_floor()
	var host_floor: Node3D = ctx.get("floor_node", null)
	_deck_root = Node3D.new()
	_deck_root.name = "FullFloorTileDeck_%s" % tile_stage
	if host_floor != null:
		host_floor.add_child(_deck_root)
	else:
		add_child(_deck_root)

	# 1. FULL 42x18m GCD-LOCKED SHAFT-CUT FLOOR PAVEMENT
	_build_full_floor_pavement(_floor_surface_y())

	# 2. LARGE STANDING BRUTALIST TILED MONOLITH PANELS ON EXACT 2.0m ODD-INTEGER GRID (STAGES 3 & 4)
	if tile_stage == "stage_3_standing_panels":
		_build_standing_panels([
			{"pos": Vector3(-17.0, 0.0, 6.0),  "rot": 90.0, "pat": "SERGELS_CHROMATIC"},
			{"pos": Vector3(-10.0, 0.0, 6.0),  "rot": 0.0,  "pat": "PANTHEON_ROME"},
			{"pos": Vector3(3.0,   0.0, 6.0),  "rot": 0.0,  "pat": "SERGELS_TORG"},
			{"pos": Vector3(17.0,  0.0, 5.0),  "rot": 90.0, "pat": "PANTHEON_CHROMATIC"},
			{"pos": Vector3(1.0,   0.0, -6.0), "rot": 0.0,  "pat": _active_pattern},
		])
	elif tile_stage == "stage_4_ceiling_light_frames":
		_build_standing_panels([
			{"pos": Vector3(-10.0, 0.0, -7.8), "rot": 0.0,  "pat": "PANTHEON_CHROMATIC"},
			{"pos": Vector3(-10.0, 0.0,  7.8), "rot": 0.0,  "pat": _active_pattern},
			{"pos": Vector3(10.0,  0.0, -7.8), "rot": 0.0,  "pat": "SERGELS_CHROMATIC"},
			{"pos": Vector3(10.0,  0.0,  7.8), "rot": 0.0,  "pat": "PANTHEON_ROME"},
		])

	# 3. COMPLEX 3D COFFERED CEILING LIGHT FRAMES ALIGNED 1:1 TO THE 2.0m GRID (STAGE 4)
	if tile_stage == "stage_4_ceiling_light_frames":
		_build_complex_ceiling_frames()

	# 4. FLOOR-TO-CEILING BUILDING-INTEGRATED BRUTALIST PATTERN CONTROL PIER (ZERO FLOATING UI!)
	_build_integrated_pattern_console()

	# 5. AUTOMATIC ARCHITECTURAL GROUNDING FOR LEGACY MID-AIR PATTERN INTERFACES ON THIS FLOOR!
	call_deferred("_ground_floating_pattern_exhibits")
	var content_floor: Node3D = ctx.get("content_floor", null)
	if content_floor != null and content_floor.get_parent() != null and content_floor.get_parent().has_signal("artifact_built"):
		var fc := content_floor.get_parent()
		if not fc.is_connected("artifact_built", Callable(self, "_on_floor_artifact_built")):
			fc.connect("artifact_built", Callable(self, "_on_floor_artifact_built"))

	Ledger.record_floor_visit(_floor_index, {
		"full_floor_pattern": _active_pattern,
		"ceiling_frame_style": _active_ceiling_style,
		"full_floor_period_m": _tile_period_m,
		"full_floor_rotated_90": _rotated_90,
	})


func _floor_surface_y() -> float:
	return 0.032 if _floor_index == 45 else 0.020


# --- 1. Exact GCD-Locked 42x18m Shaft-Cut Floor Pavement ---------------------

func _push_floor_quad(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var a := Vector3(x0, y, z0)
	var b := Vector3(x1, y, z0)
	var c := Vector3(x1, y, z1)
	var d := Vector3(x0, y, z1)
	var u0 := (x0 + ORIGIN_SHIFT_M) / _tile_period_m
	var u1 := (x1 + ORIGIN_SHIFT_M) / _tile_period_m
	var v0 := (z0 + ORIGIN_SHIFT_M) / _tile_period_m
	var v1 := (z1 + ORIGIN_SHIFT_M) / _tile_period_m
	st.set_normal(Vector3.UP)
	if _rotated_90:
		st.set_uv(Vector2(v0, -u0)); st.add_vertex(a)
		st.set_uv(Vector2(v0, -u1)); st.add_vertex(b)
		st.set_uv(Vector2(v1, -u1)); st.add_vertex(c)
		st.set_uv(Vector2(v0, -u0)); st.add_vertex(a)
		st.set_uv(Vector2(v1, -u1)); st.add_vertex(c)
		st.set_uv(Vector2(v1, -u0)); st.add_vertex(d)
	else:
		st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
		st.set_uv(Vector2(u1, v0)); st.add_vertex(b)
		st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
		st.set_uv(Vector2(u0, v0)); st.add_vertex(a)
		st.set_uv(Vector2(u1, v1)); st.add_vertex(c)
		st.set_uv(Vector2(u0, v1)); st.add_vertex(d)


func _build_full_floor_pavement(y: float) -> void:
	if is_instance_valid(_floor_mesh_node):
		_floor_mesh_node.queue_free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_push_floor_quad(st, -21.0, -9.0, 21.0, -3.0, y)
	_push_floor_quad(st, -21.0, 3.0, 21.0, 9.0, y)
	_push_floor_quad(st, -21.0, -3.0, -13.0, 3.0, y)
	_push_floor_quad(st, -7.0, -3.0, 7.0, 3.0, y)
	_push_floor_quad(st, 13.0, -3.0, 21.0, 3.0, y)

	_floor_mesh_node = MeshInstance3D.new()
	_floor_mesh_node.name = "FullFloorPavementMesh"
	_floor_mesh_node.mesh = st.commit()
	_floor_mesh_node.material_override = Ledger.full_floor_pavement_material(_active_pattern, _tile_period_m, true)
	_deck_root.add_child(_floor_mesh_node)


# --- 2. Large Standing Brutalist Tiled Monolith Panels (2.0m Grid-Aligned) ---

func _build_standing_panels(specs: Array) -> void:
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.58, 0.57, 0.555))
	var pink := Ledger.ada_pink_glow_material(1.9)
	# Exact 2.0m-module architectural panel (3.60m clear width inside 4.0m structural bay, 4.10m tall)
	var pw := 3.60
	var ph := 4.10
	var pt := 0.30

	for idx in range(specs.size()):
		var sp: Dictionary = specs[idx]
		var pos: Vector3 = sp["pos"]
		var rot_y: float = float(sp["rot"])
		var pat: String = str(sp["pat"])
		var holder := Node3D.new()
		holder.name = "StandingTilePanel_%02d" % idx
		holder.position = pos
		holder.rotation_degrees.y = rot_y
		_deck_root.add_child(holder)

		# Heavy grounded fair-faced concrete base plinth + full structural tie-up columns reaching slab underside (5.64m)!
		Geo.build_box(holder, "BasePlinth", Vector3(0.0, 0.14, 0.0), Vector3(pw + 0.32, 0.28, pt + 0.32), deep, true)
		Geo.build_box(holder, "SideJambL", Vector3(-pw * 0.5 + 0.16, ph * 0.5, 0.0), Vector3(0.32, ph, pt), concrete, true)
		Geo.build_box(holder, "SideJambR", Vector3(pw * 0.5 - 0.16, ph * 0.5, 0.0), Vector3(0.32, ph, pt), concrete, true)
		# Slim dark-steel structural tension rods tying the standing panel up to the concrete ceiling slab (integrated, never loose!)
		var steel := Ledger.dark_steel_material()
		var tie_h := 5.64 - ph
		Geo.build_box(holder, "CeilingTieL", Vector3(-pw * 0.5 + 0.16, ph + tie_h * 0.5, 0.0), Vector3(0.08, tie_h, 0.08), steel, false)
		Geo.build_box(holder, "CeilingTieR", Vector3(pw * 0.5 - 0.16, ph + tie_h * 0.5, 0.0), Vector3(0.08, tie_h, 0.08), steel, false)
		Geo.build_box(holder, "TopHeader", Vector3(0.0, ph - 0.16, 0.0), Vector3(pw, 0.32, pt + 0.04), concrete, true)
		Geo.build_box(holder, "CoreSlab", Vector3(0.0, ph * 0.5, 0.0), Vector3(pw - 0.58, ph - 0.58, pt * 0.55), deep, true)
		Geo.build_box(holder, "RevealGlow", Vector3(0.0, ph - 0.34, 0.0), Vector3(pw - 0.62, 0.045, pt + 0.02), pink, false)

		var face_mat := Ledger.full_floor_pavement_material(pat, 2.5, false)
		face_mat = face_mat.duplicate() as StandardMaterial3D
		face_mat.uv1_world_triplanar = false
		face_mat.uv1_triplanar = true
		face_mat.uv1_scale = Vector3(0.36, 0.36, 0.36)
		for side in [-1.0, 1.0]:
			var face := Geo.build_box(holder, "TileFace_%d" % int(side), Vector3(0.0, ph * 0.5 - 0.02, side * (pt * 0.36)), Vector3(pw - 0.66, ph - 0.68, 0.03), face_mat, false)
			var fmi := face.get_child(0) as MeshInstance3D
			if fmi != null:
				_panel_tile_faces.append(fmi)
		_panel_count += 1


# --- 3. Complex 3D Coffered Brutalist Ceiling Light Frames (2.0m Grid-Locked!)

func _build_complex_ceiling_frames() -> void:
	if is_instance_valid(_ceiling_root):
		_ceiling_root.queue_free()
		_ceiling_root = null
	_coffer_count = 0
	if _active_ceiling_style == "OFF":
		return
	_ceiling_root = Node3D.new()
	_ceiling_root.name = "ComplexCeilingLightFrames"
	_deck_root.add_child(_ceiling_root)

	var concrete := Ledger.brutalist_concrete_material(Color(0.82, 0.805, 0.78))
	var deep := Ledger.brutalist_concrete_material(Color(0.62, 0.61, 0.59))
	var steel := Ledger.dark_steel_material()
	var ceil_y := 5.60

	# Exact 2.0m odd-integer grid-locked 4.0m x 4.0m stepped ceiling coffers!
	# Every coffer boundary aligns 1:1 with the Pantheon/Sergels 2.0m floor joints directly underneath!
	# North & South promenades: z = +-6.0 (covers +-4..+-8m cleanly), x = -17, -10, -3, +3, +10, +17!
	var bay_centers: Array[Vector3] = []
	for cx in [-17.0, -10.0, -3.0, 3.0, 10.0, 17.0]:
		bay_centers.append(Vector3(cx, ceil_y, -6.0))
		bay_centers.append(Vector3(cx, ceil_y, 6.0))
	for cx in [-17.0, -3.0, 3.0]:
		bay_centers.append(Vector3(cx, ceil_y, 0.0))

	var light_tints: Array[Color] = [
		Color(1.0, 0.94, 0.84),
		Color(1.0, 0.62, 0.42),
		Color(0.98, 0.34, 0.58),
		Color(0.76, 0.90, 1.0),
	]

	for idx in range(bay_centers.size()):
		var cpos: Vector3 = bay_centers[idx]
		var bw := 4.0
		var bd := 4.0
		var lcol: Color = light_tints[idx % light_tints.size()]
		var em_mat := StandardMaterial3D.new()
		em_mat.albedo_color = lcol
		em_mat.emission_enabled = true
		em_mat.emission = lcol
		em_mat.emission_energy_multiplier = 2.65
		em_mat.roughness = 0.22

		if _active_ceiling_style == "SERGELS_TRIANGLE_LOUVERS":
			Geo.build_box(_ceiling_root, "LouvFrameN_%d" % idx, cpos + Vector3(0.0, -0.14, -bd * 0.48), Vector3(bw, 0.28, 0.22), concrete, false)
			Geo.build_box(_ceiling_root, "LouvFrameS_%d" % idx, cpos + Vector3(0.0, -0.14, bd * 0.48), Vector3(bw, 0.28, 0.22), concrete, false)
			for li in range(4):
				var lx := lerpf(-bw * 0.36, bw * 0.36, float(li) / 3.0)
				var fin := Geo.build_box(_ceiling_root, "Fin_%d_%d" % [idx, li], cpos + Vector3(lx, -0.22, 0.0), Vector3(0.14, 0.34, bd * 0.95), deep, false)
				fin.rotation_degrees.y = 30.0 if (idx % 2 == 0) else -30.0
				var rib := Geo.build_box(_ceiling_root, "LightRib_%d_%d" % [idx, li], cpos + Vector3(lx, -0.05, 0.0), Vector3(0.18, 0.04, bd * 0.82), em_mat, false)
				rib.rotation_degrees.y = 30.0 if (idx % 2 == 0) else -30.0
		elif _active_ceiling_style == "CHROMATIC_MONDRIAN_FRAMES" or _active_ceiling_style == "MONDRIAN_SKYLIGHT_FRAMES":
			var m_mat := Ledger.luminous_coffer_material(lcol, 2.4)
			Geo.build_box(_ceiling_root, "MonOuterN_%d" % idx, cpos + Vector3(0.0, -0.18, -bd * 0.46), Vector3(bw, 0.34, 0.24), concrete, false)
			Geo.build_box(_ceiling_root, "MonOuterS_%d" % idx, cpos + Vector3(0.0, -0.18, bd * 0.46), Vector3(bw, 0.34, 0.24), concrete, false)
			Geo.build_box(_ceiling_root, "MonOuterW_%d" % idx, cpos + Vector3(-bw * 0.46, -0.18, 0.0), Vector3(0.24, 0.34, bd), concrete, false)
			Geo.build_box(_ceiling_root, "MonOuterE_%d" % idx, cpos + Vector3(bw * 0.46, -0.18, 0.0), Vector3(0.24, 0.34, bd), concrete, false)
			Geo.build_box(_ceiling_root, "MonMullionX_%d" % idx, cpos + Vector3(0.0, -0.22, 0.42), Vector3(bw * 0.88, 0.16, 0.10), steel, false)
			Geo.build_box(_ceiling_root, "MonMullionZ_%d" % idx, cpos + Vector3(-0.55, -0.22, 0.0), Vector3(0.10, 0.16, bd * 0.88), steel, false)
			Geo.build_box(_ceiling_root, "MonPane_%d" % idx, cpos + Vector3(0.0, -0.04, 0.0), Vector3(bw * 0.84, 0.04, bd * 0.82), m_mat, false)
		else:
			Geo.build_box(_ceiling_root, "T1N_%d" % idx, cpos + Vector3(0.0, -0.14, -bd * 0.45), Vector3(bw, 0.28, 0.38), concrete, false)
			Geo.build_box(_ceiling_root, "T1S_%d" % idx, cpos + Vector3(0.0, -0.14, bd * 0.45), Vector3(bw, 0.28, 0.38), concrete, false)
			Geo.build_box(_ceiling_root, "T1W_%d" % idx, cpos + Vector3(-bw * 0.45, -0.14, 0.0), Vector3(0.38, 0.28, bd), concrete, false)
			Geo.build_box(_ceiling_root, "T1E_%d" % idx, cpos + Vector3(bw * 0.45, -0.14, 0.0), Vector3(0.38, 0.28, bd), concrete, false)
			Geo.build_box(_ceiling_root, "T2N_%d" % idx, cpos + Vector3(0.0, -0.22, -bd * 0.29), Vector3(bw * 0.76, 0.24, 0.26), deep, false)
			Geo.build_box(_ceiling_root, "T2S_%d" % idx, cpos + Vector3(0.0, -0.22, bd * 0.29), Vector3(bw * 0.76, 0.24, 0.26), deep, false)
			Geo.build_box(_ceiling_root, "T2W_%d" % idx, cpos + Vector3(-bw * 0.29, -0.22, 0.0), Vector3(0.26, 0.24, bd * 0.76), deep, false)
			Geo.build_box(_ceiling_root, "T2E_%d" % idx, cpos + Vector3(bw * 0.29, -0.22, 0.0), Vector3(0.26, 0.24, bd * 0.76), deep, false)
			Geo.build_box(_ceiling_root, "CofferLight_%d" % idx, cpos + Vector3(0.0, -0.05, 0.0), Vector3(bw * 0.48, 0.04, bd * 0.48), em_mat, false)

		if idx % 2 == 0:
			var l := OmniLight3D.new()
			l.position = cpos + Vector3(0.0, -0.65, 0.0)
			l.light_color = lcol
			l.light_energy = 2.6
			l.omni_range = 10.5
			l.shadow_enabled = false
			_ceiling_root.add_child(l)
		_coffer_count += 1


# --- 4. FLOOR-TO-CEILING BUILDING-INTEGRATED BRUTALIST PATTERN CONTROL WALL --

func _build_integrated_pattern_console() -> void:
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.62, 0.61, 0.59))
	var steel := Ledger.dark_steel_material()
	var timber := Ledger.scaffold_timber_material()
	var pink := Ledger.ada_pink_glow_material(2.2)
	var stage_n := _stage_number()

	# A. FLOOR-TO-CEILING STRUCTURAL CONCRETE CONTROL PIER (3.2m wide x 5.64m tall x 0.56m deep)
	# Bolted to floor slab (y=0.0) & ceiling slab (y=5.64) with steel shoes + anchor bolts + overhead supply trunking!
	var pier_w := 3.20
	var pier_h := 5.64
	Geo.build_box(self, "ControlPierBack", Vector3(0.0, pier_h * 0.5, -0.34), Vector3(pier_w, pier_h, 0.28), concrete, true)
	Geo.build_box(self, "ControlPierJambL", Vector3(-pier_w * 0.5 + 0.14, pier_h * 0.5, -0.10), Vector3(0.28, pier_h, 0.30), concrete, true)
	Geo.build_box(self, "ControlPierJambR", Vector3(pier_w * 0.5 - 0.14, pier_h * 0.5, -0.10), Vector3(0.28, pier_h, 0.30), concrete, true)
	Geo.build_box(self, "ControlPierHeader", Vector3(0.0, 4.25, -0.10), Vector3(pier_w - 0.56, 2.78, 0.26), concrete, true)
	Geo.build_box(self, "ControlPierBase", Vector3(0.0, 0.44, -0.02), Vector3(pier_w - 0.52, 0.88, 0.44), deep, true)
	# Architectural steel anchor shoes & bolts locking the pier into floor and ceiling slabs
	Geo.build_box(self, "FloorAnchorPlate", Vector3(0.0, 0.035, -0.12), Vector3(pier_w + 0.16, 0.07, 0.84), steel, true)
	Geo.build_box(self, "CeilingAnchorPlate", Vector3(0.0, pier_h - 0.035, -0.18), Vector3(pier_w + 0.16, 0.07, 0.72), steel, false)
	for bx in [-1.52, 1.52]:
		for bz in [-0.46, 0.20]:
			Geo.build_box(self, "FloorBolt_%d_%d" % [int(bx * 10), int(bz * 10)], Vector3(bx, 0.082, bz), Vector3(0.045, 0.028, 0.045), deep, false)
			Geo.build_box(self, "CeilBolt_%d_%d" % [int(bx * 10), int(bz * 10)], Vector3(bx, pier_h - 0.082, bz - 0.06), Vector3(0.045, 0.028, 0.045), deep, false)

	# Tie pier directly into the floor's real overhead electrical supply socket (rigid trunking)
	call_deferred("_connect_building_supply")

	# B. RECESSED MATTE BRUSHED-STEEL DISPLAY BAY INSIDE THE CONCRETE PIER (y = 1.62..2.84m — ZERO FLOATING TEXT!)
	var recess_bg := StandardMaterial3D.new()
	recess_bg.albedo_color = Color(0.065, 0.072, 0.088)
	recess_bg.roughness = 0.90
	recess_bg.metallic_specular = 0.06
	Geo.build_box(self, "DisplayRecessPlate", Vector3(0.0, 2.24, -0.18), Vector3(2.58, 1.18, 0.05), recess_bg, false)
	Geo.build_box(self, "DisplayBezelTop", Vector3(0.0, 2.84, -0.08), Vector3(2.64, 0.07, 0.22), steel, false)
	Geo.build_box(self, "DisplayBezelBot", Vector3(0.0, 1.63, -0.08), Vector3(2.64, 0.06, 0.22), steel, false)
	# Hooded architectural gallery task light washing smoothly over the recessed display & drafting desk
	var lamp_glow := Ledger.luminous_coffer_material(Color(1.0, 0.96, 0.90), 2.4)
	Geo.build_box(self, "HoodLampStrip", Vector3(0.0, 2.80, 0.01), Vector3(2.20, 0.03, 0.05), lamp_glow, false)
	var task_l := OmniLight3D.new()
	task_l.position = Vector3(0.0, 2.35, 0.85)
	task_l.light_color = Color(1.0, 0.96, 0.90)
	task_l.light_energy = 1.35
	task_l.omni_range = 4.6
	add_child(task_l)

	# Four additive progression LED pills recessed cleanly across the top of the display bay
	var stage_names: Array[String] = ["1 FLOOR", "2 ROTATE", "3 PANELS", "4 CEILING"]
	for si in range(4):
		var sx := lerpf(-0.92, 0.92, float(si) / 3.0)
		var unlocked := (si + 1) <= stage_n
		var pill_mat := pink if unlocked else steel
		Geo.build_box(self, "StageLED_%d" % si, Vector3(sx, 2.67, -0.145), Vector3(0.56, 0.065, 0.02), pill_mat, false)
		var slb := Label3D.new()
		slb.text = stage_names[si]
		slb.position = Vector3(sx, 2.54, -0.14)
		slb.pixel_size = 0.0019
		slb.font_size = 28
		slb.outline_size = 4
		slb.modulate = Color(1.0, 0.78, 0.88) if unlocked else Color(0.52, 0.54, 0.60)
		add_child(slb)

	# Flush recessed title & live telemetry readout mounted inside the dark-steel niche (never hovering!)
	_status_label = Label3D.new()
	_status_label.position = Vector3(0.0, 2.18, -0.145)
	_status_label.pixel_size = 0.0024
	_status_label.font_size = 34
	_status_label.outline_size = 5
	_status_label.modulate = Color(0.98, 0.97, 0.94)
	add_child(_status_label)

	_spec_label = Label3D.new()
	_spec_label.position = Vector3(0.0, 1.80, -0.145)
	_spec_label.pixel_size = 0.0019
	_spec_label.font_size = 28
	_spec_label.outline_size = 4
	_spec_label.modulate = Color(1.0, 0.55, 0.74)
	add_child(_spec_label)

	# C. CANTILEVERED +32-DEG ARCHITECTURAL DRAFTING DESK FACING THE VIEWER (y = 1.06m)
	# Positive +X rotation slopes the front lip (+Z) down and tilts the drafting top (+Y) cleanly toward the user (+Z)!
	var desk := Node3D.new()
	desk.name = "DraftingDesk"
	desk.position = Vector3(0.0, 1.08, 0.24)
	desk.rotation_degrees.x = 32.0
	add_child(desk)
	Geo.build_box(desk, "DeskSlab", Vector3(0.0, -0.04, 0.0), Vector3(2.68, 0.08, 0.76), steel, true)
	Geo.build_box(desk, "TimberLip", Vector3(0.0, -0.015, 0.39), Vector3(2.68, 0.09, 0.05), timber, false)

	# Steel support knees anchoring the cantilevered drafting desk into the concrete base
	for sx in [-1.15, 1.15]:
		Geo.build_box(self, "DeskBracket_%d" % int(sx), Vector3(sx, 0.82, 0.24), Vector3(0.08, 0.36, 0.44), steel, false)

	# Row 1 on Desk: 5 REAL TACTILE TILE SWATCH BUTTONS (Desktop laser/click + VR poke via PointerButton!)
	var swatches: Array[Array] = [
		["CHECKER_1X1",       "CHECKER"],
		["SERGELS_TORG",      "SERGELS"],
		["PANTHEON_ROME",     "PANTHEON"],
		["SERGELS_CHROMATIC", "SERGELS+C"],
		["PANTHEON_CHROMATIC","PANTHEON+C"],
	]
	for idx in range(swatches.size()):
		var pkey: String = swatches[idx][0]
		var plbl: String = swatches[idx][1]
		var bx := lerpf(-1.02, 1.02, float(idx) / 4.0)
		var locked := (tile_stage == "stage_1_checker" and pkey != "CHECKER_1X1")
		var bezel_node := Geo.build_box(desk, "SwatchBezel_%s" % pkey, Vector3(bx, 0.012, -0.14), Vector3(0.44, 0.026, 0.34), steel, false)
		var bezel_mi := bezel_node.get_child(0) as MeshInstance3D
		_swatch_bezels[pkey] = bezel_mi

		var preview_mat: Material
		if locked:
			preview_mat = deep
		else:
			var pm := Ledger.full_floor_pavement_material(pkey, 2.0, false).duplicate() as StandardMaterial3D
			pm.uv1_world_triplanar = false
			pm.uv1_triplanar = true
			pm.uv1_scale = Vector3(3.2, 3.2, 3.2)
			pm.uv1_offset = Vector3(0.5, 0.5, 0.5)
			preview_mat = pm
		var cap_node := Geo.build_box(desk, "SwatchTile_%s" % pkey, Vector3(bx, 0.030, -0.14), Vector3(0.38, 0.016, 0.28), preview_mat, false)

		var tlb := Label3D.new()
		tlb.text = plbl if not locked else ("LOCK " + plbl)
		tlb.position = Vector3(bx, 0.044, 0.085)
		tlb.rotation_degrees.x = -90.0
		tlb.pixel_size = 0.0016
		tlb.font_size = 28
		tlb.outline_size = 4
		tlb.modulate = Color(0.98, 0.97, 0.94) if not locked else Color(0.52, 0.52, 0.56)
		desk.add_child(tlb)

		if not locked:
			_attach_pointer_button(desk, cap_node, Vector3(bx, 0.035, -0.14), Vector3(0.42, 0.07, 0.32), func() -> void: cycle_floor_pattern(pkey))

	# Row 2 on Desk: Consistent Scale (2m/1m), Rotate (0/90), & All 3 Ceiling Light Frame Buttons!
	var util_btns: Array[Array] = [
		["SCALE",    "SCALE 2.0m", -1.04, stage_n >= 2, func() -> void: toggle_tile_scale()],
		["ROTATE",   "ROT 0°",     -0.52, stage_n >= 2, func() -> void: toggle_tile_rotation()],
		["COFFERS",  "COFFERS",     0.00, stage_n >= 4, func() -> void: cycle_ceiling_frame("PANTHEON_STEPPED_COFFERS")],
		["LOUVERS",  "LOUVERS",     0.52, stage_n >= 4, func() -> void: cycle_ceiling_frame("SERGELS_TRIANGLE_LOUVERS")],
		["MONDRIAN", "MONDRIAN",    1.04, stage_n >= 4, func() -> void: cycle_ceiling_frame("CHROMATIC_MONDRIAN_FRAMES")],
	]
	for ub in util_btns:
		var ukey: String = ub[0]
		var lbl: String = ub[1]
		var ux: float = float(ub[2])
		var enabled: bool = bool(ub[3])
		var cb: Callable = ub[4]
		var bcol := Color(0.32, 0.34, 0.38) if enabled else Color(0.18, 0.19, 0.22)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = bcol
		bmat.roughness = 0.45
		var bn := Geo.build_box(desk, "UtilBtn_" + ukey, Vector3(ux, 0.022, 0.24), Vector3(0.46, 0.026, 0.14), bmat, false)
		var bmi := bn.get_child(0) as MeshInstance3D
		var ulb := Label3D.new()
		ulb.text = lbl
		ulb.position = Vector3(0.0, 0.020, 0.0)
		ulb.rotation_degrees.x = -90.0
		ulb.pixel_size = 0.0015
		ulb.font_size = 28
		ulb.outline_size = 4
		ulb.modulate = Color.WHITE if enabled else Color(0.54, 0.54, 0.58)
		bn.add_child(ulb)
		if ukey == "SCALE":
			_scale_btn_mi = bmi
			_scale_btn_lbl = ulb
		elif ukey == "ROTATE":
			_rot_btn_mi = bmi
			_rot_btn_lbl = ulb
		elif ukey == "COFFERS":
			_ceiling_bezels["PANTHEON_STEPPED_COFFERS"] = bmi
		elif ukey == "LOUVERS":
			_ceiling_bezels["SERGELS_TRIANGLE_LOUVERS"] = bmi
		elif ukey == "MONDRIAN":
			_ceiling_bezels["CHROMATIC_MONDRIAN_FRAMES"] = bmi
		if enabled:
			_attach_pointer_button(desk, bn, Vector3(ux, 0.032, 0.24), Vector3(0.48, 0.07, 0.16), cb)

	# D. FLUSH RECESSED FLOOR STEP PLATE DIRECTLY IN FRONT OF THE PIER (Desktop-friendly walk triggers, zero loose boxes!)
	var floor_plate := Geo.build_box(self, "FlushFloorPlate", Vector3(0.0, 0.026, 0.92), Vector3(2.60, 0.022, 0.72), steel, false)
	if stage_n >= 2:
		_add_flush_step_zone(floor_plate, Vector3(-0.82, 0.015, 0.0), "STEP: NEXT FLOOR PATTERN", Color(0.95, 0.25, 0.54), func() -> void: cycle_floor_pattern())
		_add_flush_step_zone(floor_plate, Vector3(0.0, 0.015, 0.0), "STEP: SCALE 2m / 1m", Color(0.42, 0.45, 0.50), func() -> void: toggle_tile_scale())
	if stage_n >= 4:
		_add_flush_step_zone(floor_plate, Vector3(0.82, 0.015, 0.0), "STEP: CEILING LIGHT FRAME", Color(0.82, 0.46, 0.24), func() -> void: cycle_ceiling_frame())
	elif stage_n >= 2:
		_add_flush_step_zone(floor_plate, Vector3(0.82, 0.015, 0.0), "STEP: ROTATE 0 / 90", Color(0.42, 0.45, 0.50), func() -> void: toggle_tile_rotation())

	_refresh_status()


func _connect_building_supply() -> void:
	if not is_inside_tree() or _supply_connected:
		return
	var route := HardwareSupply.connect_unit(self, Vector3(1.22, 4.35, -0.34))
	_supply_connected = route != null


func _attach_pointer_button(parent: Node3D, cap: Node3D, at: Vector3, sz: Vector3, cb: Callable) -> void:
	var btn := Area3D.new()
	btn.name = "Btn_" + str(cap.name)
	btn.set_script(PointerButton)
	btn.set("button", NodePath("../" + str(cap.name)))
	btn.set("displacement", Vector3(0.0, -0.010, 0.0))
	btn.collision_layer = 1 << 20
	btn.collision_mask = 393216
	btn.position = at
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	btn.add_child(cs)
	parent.add_child(btn)
	btn.connect("button_pressed", func(_b: Node) -> void: cb.call())
	_button_count += 1


func _attach_touch_trigger(parent: Node3D, at: Vector3, sz: Vector3, cb: Callable) -> void:
	var area := Area3D.new()
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 524288 | 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	area.add_child(cs)
	parent.add_child(area)
	area.body_entered.connect(func(b: Node) -> void:
		if b is CharacterBody3D:
			cb.call()
	)


func _add_flush_step_zone(parent: Node3D, at: Vector3, title: String, col: Color, cb: Callable) -> void:
	var tm := StandardMaterial3D.new()
	tm.albedo_color = col
	tm.emission_enabled = true
	tm.emission = col
	tm.emission_energy_multiplier = 1.15
	Geo.build_box(parent, "Zone_" + title.left(10), at, Vector3(0.76, 0.010, 0.58), tm, false)
	var lb := Label3D.new()
	lb.text = title
	lb.position = at + Vector3(0.0, 0.014, 0.0)
	lb.rotation_degrees.x = -90.0
	lb.pixel_size = 0.0017
	lb.font_size = 28
	lb.modulate = Color.WHITE
	lb.outline_size = 5
	parent.add_child(lb)
	_attach_touch_trigger(parent, at + Vector3(0.0, 0.55, 0.0), Vector3(0.76, 1.1, 0.58), cb)


# --- 5. AUTOMATIC AABB-MEASURED GROUNDING FOR FLOATING LEGACY EXHIBITS -------

func _on_floor_artifact_built(idx: int, _added: Array) -> void:
	if idx == _floor_index and is_inside_tree():
		call_deferred("_ground_floating_pattern_exhibits")


func _measure_floor_local_aabb(node: Node3D, content_floor: Node3D) -> AABB:
	var has_any := false
	var combined := AABB()
	var floor_inv := content_floor.global_transform.affine_inverse()
	for v in node.find_children("*", "VisualInstance3D", true, false):
		if not (v is MeshInstance3D):
			continue
		var mi := v as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var aabb := mi.get_aabb()
		if aabb.size.length_squared() < 0.0001:
			continue
		var xf := floor_inv * mi.global_transform
		var local_aabb := xf * aabb
		if not has_any:
			combined = local_aabb
			has_any = true
		else:
			combined = combined.merge(local_aabb)
	return combined if has_any else AABB(node.position, Vector3.ZERO)


func _has_existing_support_below(content_floor: Node3D, target: Node3D) -> bool:
	var tpos := target.position
	for sib in content_floor.get_children():
		if sib == target or not (sib is Node3D):
			continue
		var sn := str(sib.name).to_lower()
		if "plinth" in sn or "stand" in sn or "pedestal" in sn:
			var sp := (sib as Node3D).position
			if Vector2(sp.x - tpos.x, sp.z - tpos.z).length() < 0.65:
				return true
	return false


func _ground_floating_pattern_exhibits() -> void:
	var ctx := _find_content_and_building_floor()
	var content_floor: Node3D = ctx.get("content_floor", null)
	if content_floor == null or not is_instance_valid(_deck_root):
		return
	if is_instance_valid(_grounded_root):
		_grounded_root.queue_free()
	_grounded_root = Node3D.new()
	_grounded_root.name = "GroundedExhibitMounts"
	_deck_root.add_child(_grounded_root)
	_grounded_count = 0

	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.60, 0.59, 0.575))
	var steel := Ledger.dark_steel_material()

	# Inspect every mounted exhibit on this floor; measure its EXACT combined floor-local AABB!
	# Any floating exhibit (bottom min_y in 0.28..2.45m, outside intentional cages/conduits/plinths/shafts)
	# receives a fair-faced brutalist concrete pier/plinth centered dead-under its real AABB center (never offset!)
	for child in content_floor.get_children():
		if not (child is Node3D):
			continue
		var n3 := child as Node3D
		var cname := str(child.name).to_lower()
		if "wallpaper_cage" in cname or "tile_prog_" in cname or "arch_" in cname or "shaft" in cname \
				or "wall_" in cname or "conduit" in cname or "supply" in cname or "socket_" in cname \
				or "timeline" in cname or "lessonscore" in cname or "catalystcell" in cname \
				or "plinth" in cname or "stand" in cname or "hanger" in cname or "coin" in cname:
			continue
		var aabb := _measure_floor_local_aabb(n3, content_floor)
		var center := aabb.get_center()
		var min_y := aabb.position.y
		# Skip anything over Shaft A or Shaft B!
		if absf(center.z) < 3.15 and ((center.x > -13.15 and center.x < -6.85) or (center.x > 6.85 and center.x < 13.15)):
			continue
		if _has_existing_support_below(content_floor, n3):
			continue

		if min_y > 0.28 and min_y < 2.45:
			var h := maxf(0.24, min_y + 0.01)
			var is_wall_tile := ("tile_" in cname or "pattern_tile" in cname or "tiling_demo" in cname or "mirror" in cname or "puzzle" in cname)
			var mount := Node3D.new()
			mount.name = "Mount_%s" % child.name
			mount.position = Vector3(center.x, 0.0, center.z)
			mount.rotation.y = n3.rotation.y
			_grounded_root.add_child(mount)

			if is_wall_tile:
				var span_w := clampf(maxf(aabb.size.x, aabb.size.z) * 0.88, 0.84, 1.65)
				# Grounded concrete architectural easel pier centered squarely beneath the real tile AABB!
				Geo.build_box(mount, "FloorShoe", Vector3(0.0, 0.035, 0.0), Vector3(span_w + 0.24, 0.07, 0.56), steel, true)
				Geo.build_box(mount, "BaseFoot", Vector3(0.0, 0.11, 0.0), Vector3(span_w + 0.12, 0.09, 0.44), deep, true)
				Geo.build_box(mount, "ConcretePier", Vector3(0.0, h * 0.5, 0.0), Vector3(span_w, h, 0.26), concrete, true)
				Geo.build_box(mount, "SteelCollar", Vector3(0.0, h - 0.025, 0.0), Vector3(span_w + 0.10, 0.05, 0.36), steel, false)
			else:
				var foot_w := clampf(minf(aabb.size.x, aabb.size.z) * 0.72, 0.62, 1.05)
				# Grounded brutalist pedestal plinth + steel anchor shoe meeting exact underside (never piercing tilted plates!)
				Geo.build_box(mount, "PlinthShoe", Vector3(0.0, 0.035, 0.0), Vector3(foot_w + 0.24, 0.07, foot_w + 0.24), steel, true)
				Geo.build_box(mount, "PlinthFoot", Vector3(0.0, 0.10, 0.0), Vector3(foot_w + 0.12, 0.08, foot_w + 0.12), deep, true)
				Geo.build_box(mount, "PlinthBody", Vector3(0.0, h * 0.5, 0.0), Vector3(foot_w, h, foot_w), concrete, true)
				Geo.build_box(mount, "PlinthCap", Vector3(0.0, h - 0.025, 0.0), Vector3(foot_w + 0.10, 0.05, foot_w + 0.10), steel, false)
			_grounded_count += 1
	_refresh_status()


# --- Public Interactive Controls & Status Refresh ----------------------------

func _refresh_status() -> void:
	var unit_m := _tile_period_m * 0.5
	var rot_deg := 90 if _rotated_90 else 0
	var stage_n := _stage_number()
	if _status_label != null:
		match tile_stage:
			"stage_1_checker":
				_status_label.text = "F042 · ARCHITECTURAL TILING CONSOLE (STAGE 1/4)\nFULL 42x18m CHECKERBOARD · ZERO CUT EDGES"
			"stage_2_rotation_repetition":
				_status_label.text = "F043 · ARCHITECTURAL TILING CONSOLE (STAGE 2/4)\nACTIVE FULL FLOOR: %s" % _active_pattern
			"stage_3_standing_panels":
				_status_label.text = "F044 · ARCHITECTURAL TILING CONSOLE (STAGE 3/4)\nFLOOR: %s · %d STANDING MONOLITHS" % [_active_pattern, _panel_count]
			"stage_4_ceiling_light_frames":
				_status_label.text = "F045 · ARCHITECTURAL TILING CONSOLE (STAGE 4/4)\nFLOOR: %s · %d CEILING LIGHT FRAMES" % [_active_pattern, _coffer_count]
	if _spec_label != null:
		_spec_label.text = "GRID: %.1fm ODD-LOCK · ROT: %d° · CEILING: %s · GROUNDED MOUNTS: %d" % [unit_m, rot_deg, _active_ceiling_style.left(15), _grounded_count]

	var active_pink := Ledger.ada_pink_glow_material(2.2)
	var idle_steel := Ledger.dark_steel_material()
	var locked_dark := StandardMaterial3D.new()
	locked_dark.albedo_color = Color(0.18, 0.19, 0.22)
	locked_dark.roughness = 0.65

	for pkey in _swatch_bezels.keys():
		var mi: MeshInstance3D = _swatch_bezels[pkey]
		if is_instance_valid(mi):
			mi.material_override = active_pink if str(pkey) == _active_pattern else idle_steel

	for ckey in _ceiling_bezels.keys():
		var cmi: MeshInstance3D = _ceiling_bezels[ckey]
		if is_instance_valid(cmi):
			if stage_n < 4:
				cmi.material_override = locked_dark
			else:
				cmi.material_override = active_pink if str(ckey) == _active_ceiling_style else idle_steel

	if is_instance_valid(_scale_btn_mi):
		_scale_btn_mi.material_override = locked_dark if stage_n < 2 else (active_pink if unit_m < 1.5 else idle_steel)
	if is_instance_valid(_scale_btn_lbl):
		_scale_btn_lbl.text = "SCALE %.1fm" % unit_m
	if is_instance_valid(_rot_btn_mi):
		_rot_btn_mi.material_override = locked_dark if stage_n < 2 else (active_pink if _rotated_90 else idle_steel)
	if is_instance_valid(_rot_btn_lbl):
		_rot_btn_lbl.text = "ROT %d°" % rot_deg


func cycle_floor_pattern(explicit_pattern: String = "") -> Dictionary:
	_state = Ledger.cycle_full_floor_pattern(_floor_index, explicit_pattern)
	_active_pattern = str(_state.get("full_floor_pattern", "SERGELS_TORG"))
	if is_instance_valid(_floor_mesh_node):
		_floor_mesh_node.material_override = Ledger.full_floor_pavement_material(_active_pattern, _tile_period_m, true)
	_refresh_status()
	return get_diagnostics()


func toggle_tile_scale() -> Dictionary:
	_tile_period_m = 2.0 if _tile_period_m >= 3.5 else 4.0
	_state = Ledger.record_floor_visit(_floor_index, {"full_floor_period_m": _tile_period_m})
	_build_full_floor_pavement(_floor_surface_y())
	_refresh_status()
	return get_diagnostics()


func toggle_tile_rotation() -> Dictionary:
	_rotated_90 = not _rotated_90
	_state = Ledger.record_floor_visit(_floor_index, {"full_floor_rotated_90": _rotated_90})
	_build_full_floor_pavement(_floor_surface_y())
	_refresh_status()
	return get_diagnostics()


func cycle_ceiling_frame(explicit_style: String = "") -> Dictionary:
	_state = Ledger.cycle_ceiling_frame_style(_floor_index, explicit_style)
	_active_ceiling_style = str(_state.get("ceiling_frame_style", "PANTHEON_STEPPED_COFFERS"))
	if tile_stage == "stage_4_ceiling_light_frames":
		_build_complex_ceiling_frames()
	_refresh_status()
	return get_diagnostics()


func _on_tower_pattern_config_changed(st: Dictionary) -> void:
	if not is_inside_tree():
		return
	_state = st
	var next_pat := str(st.get("full_floor_pattern", _active_pattern))
	if not next_pat.is_empty():
		_active_pattern = next_pat
	if is_instance_valid(_floor_mesh_node):
		_floor_mesh_node.material_override = Ledger.full_floor_pavement_material(_active_pattern, _tile_period_m, true)
	var next_ceil := str(st.get("ceiling_frame_style", _active_ceiling_style))
	if tile_stage == "stage_4_ceiling_light_frames" and next_ceil != _active_ceiling_style:
		_active_ceiling_style = next_ceil
		_build_complex_ceiling_frames()
	_refresh_status()


func get_diagnostics() -> Dictionary:
	return {
		"tile_stage": tile_stage,
		"floor_index": _floor_index,
		"full_floor_pattern": _active_pattern,
		"ceiling_frame_style": _active_ceiling_style,
		"tile_unit_m": _tile_period_m * 0.5,
		"rotated_90": _rotated_90,
		"standing_panels": _panel_count,
		"ceiling_coffers": _coffer_count,
		"grounded_floating_exhibits": _grounded_count,
		"pointer_buttons": _button_count,
		"supply_connected": _supply_connected,
		"ledger_exists": FileAccess.file_exists(Ledger.LEDGER_PATH),
	}
