extends Node3D
## Stage 10/10 Crowning Full-Tower Synthesis Deck & Live Pattern Studio (F213 Primitives_Prefab_Test)
##
## Unites the entire 214-floor metabolic chain (F042 Tiles -> F046 Temple -> F047 Cloth -> F048 Forces ->
## F066 Waves -> F080 Randomness -> F105 Shaders -> F170 Swarm -> F213 Final Study Room) onto one
## effortlessly configurable frameless pattern deck:
##   1. Master Frameless Synthesis Shader (`floor_tile_synthesis_field.gdshader`) reading directly from
##      human-editable `commons/void/architectural_kit/pattern_presets.json` + live Ledger knobs:
##        - 4 Master Geometries : UNIFIED_SHTUKA, SERGELS_FLOW, MORESQUE_STAR (8-pt Alhambra Girih), VORONOI_WAVE
##        - 6 Editable Palettes : SERGELS_CHROMATIC, SERGELS_TORG, PANTHEON_CHROMATIC, PANTHEON_ROME,
##                                CHECKER_1X1, MORESQUE_EMERALD (+ any custom palette added to JSON!)
##        - 4 Luminous Accents  : ADA_PINK_CYAN, GOLD_CRIMSON, MONOCHROME_STONE, EMERALD_AMBER
##        - Live Pattern Scale  : 1.0m (Fine) / 2.0m (Architectural) / 4.0m (Grand)
##        - Pattern-in-Pattern  : 0% (Pure Macro) / 65% (Nested) / 100% (Deep Recursive)
##        - Glow Intensity      : 0.0 (Pure Matte Stone) / 1.0 (Balanced) / 1.6 (Vivid Luminous)
##   2. TWO Zero-Drift Calm Concrete Sanctuary Plinths strictly clear of F213's existing exhibits:
##        - Arrival Pattern Studio Plinth at (-1.8, +6.2): waist-high direct pattern configurator right in front
##          of arrival overlooking the White Block pagoda & floor deck!
##        - Stage 10/10 South-East Master Synthesis Pier at (+10.0, +6.0, facing=180): full floor-to-ceiling
##          brutalist concrete pier with ALL 10 glowing progression pills (1 FLR -> 10 ALL), spinning 3D Shtuka
##          Astrolabe turret, HardwareSupply trunking, 10-layer additive Study Room stepper, & .world.json export!
##   3. Keeps F213 calm by default for prefab building (with optional toggleable Shtuka floor drift), while
##      persisting every pattern configuration change to user://tower_architecture_kit.json so F048, F066,
##      F080, and F213's Study Room (`arch_study_room_builder_f213`) stay 100% synchronized!

const Ledger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")
const Geo := preload("res://commons/void/architectural_kit/arch_geometry.gd")
const PointerButton := preload("res://commons/interactables/interactable_area_button_pointer.gd")
const HardwareSupply := preload("res://commons/void/hardware_supply.gd")
const SynthesisFloorShader := preload("res://commons/void/architectural_kit/floor_tile_synthesis_field.gdshader")
const XR_FLOOR_PROVIDER_PATH := "res://commons/void/architectural_kit/force_field_floor_xr_provider.gd"
const Envelope3D := preload("res://commons/void/architectural_kit/architectural_3d_envelope.gd")

const SYNTHESIS_MODES: Array[String] = ["UNIFIED_SHTUKA", "SERGELS_FLOW", "MORESQUE_STAR", "VORONOI_WAVE"]

# Raised Calm Zero-Drift Concrete Plinths placed strictly clear of all F213 exhibits & columns
const PLINTH_H := 0.16
const RAMP_RUN := 0.50
const STUDIO_PLINTH_CENTER := Vector2(-2.90, 5.45) # Clear of white-block (+3.4), red pagoda (-1.2..+1.2), and col (-5,7)
const STUDIO_PLINTH_HALF := Vector2(1.42, 1.02)  # 2.84m x 2.04m calm concrete deck
const MASTER_PLINTH_LOCAL_CENTER := Vector2(0.0, 0.72) # pier-local at [+10,+6], facing=180 -> world x [8.1,11.9], z [4.03,6.53]
const MASTER_PLINTH_LOCAL_HALF := Vector2(1.90, 1.25)

var _floor_index := 213
var _built := false
var _deck_root: Node3D = null
var _floor_mesh_mi: MeshInstance3D = null
var _floor_shader_mat: ShaderMaterial = null
var _studio_plinth_root: Node3D = null
var _envelope: Node3D = null
var _building_spec: Dictionary = {}

var _synthesis_mode := "UNIFIED_SHTUKA"
var _arch_pattern := "SERGELS_CHROMATIC"
var _accent_scheme := "ADA_PINK_CYAN"
var _ceiling_style := "MONDRIAN_SKYLIGHT_FRAMES"
var _arches_enabled := true
var _curtains_enabled := true
var _pattern_scale_m := 2.0
var _nested_depth := 0.65
var _glow_intensity := 1.0
var _pattern_angle_deg := 0.0
var _arch_seed := 42
var _expression_level := 10
var _drift_enabled := false # Calm by default on F213 Prefab Test; optional toggleable Shtuka surf!
var _applying_broadcast := false

var _astrolabes: Array[Node3D] = []
var _sanctuary_trim_mats: Array[StandardMaterial3D] = []
var _mode_bezels: Dictionary = {}
var _swatch_meshes: Array[MeshInstance3D] = []
var _status_labels: Array[Label3D] = []
var _spec_labels: Array[Label3D] = []
var _config_labels: Array[Label3D] = []
var _palette_lbls: Array[Label3D] = []
var _accent_lbls: Array[Label3D] = []
var _scale_lbls: Array[Label3D] = []
var _nested_lbls: Array[Label3D] = []
var _glow_lbls: Array[Label3D] = []
var _layer_lbls: Array[Label3D] = []
var _export_lbls: Array[Label3D] = []

var _time := 0.0
var _pulse_boost := 0.0
var _synced_study_bays := 0
var _last_export_bytes := 0
var _button_count := 0
var _supply_connected := false
var _carried_hvel: Dictionary = {}
var _node_added_connected := false


func apply_grid_config(config: Dictionary) -> void:
	if config.has("floor_index"):
		_floor_index = int(config["floor_index"])
	if config.has("default_synthesis_mode"):
		var m := str(config["default_synthesis_mode"])
		if m in SYNTHESIS_MODES:
			_synthesis_mode = m
	if is_inside_tree():
		_rebuild()


func _ready() -> void:
	add_to_group("ada_museum_carry")
	add_to_group("ada_force_floor_field")
	add_to_group("tower_pattern_studio_listeners")
	if not _node_added_connected and get_tree() != null:
		get_tree().node_added.connect(_on_tree_node_added)
		_node_added_connected = true
	call_deferred("_install_xr_floor_provider")
	if not _built:
		_rebuild()


func _exit_tree() -> void:
	if _node_added_connected and get_tree() != null and get_tree().node_added.is_connected(_on_tree_node_added):
		get_tree().node_added.disconnect(_on_tree_node_added)
	_node_added_connected = false
	if is_instance_valid(_deck_root):
		_deck_root.queue_free()


func _on_tree_node_added(node: Node) -> void:
	if node is CharacterBody3D and "_movement_providers" in node:
		call_deferred("_install_xr_floor_provider")


func _install_xr_floor_provider() -> void:
	if not is_inside_tree():
		return
	var provider_script := load(XR_FLOOR_PROVIDER_PATH)
	if provider_script == null:
		return
	for body in get_tree().get_nodes_in_group("player_body"):
		if not (body is CharacterBody3D and "_movement_providers" in body):
			continue
		if body.get_node_or_null("ForceFieldFloorAdapter") != null:
			continue
		var adapter: Node = provider_script.new()
		adapter.name = "ForceFieldFloorAdapter"
		adapter.set("receiver", body)
		body.add_child(adapter)
		var providers: Array = body.get("_movement_providers")
		if adapter not in providers:
			providers.append(adapter)
		if body.has_method("sort_by_order"):
			providers.sort_custom(Callable(body, "sort_by_order"))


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
		var sp: Variant = building.get("spec")
		return {"floor_node": building.floors[fi], "content_floor": p, "floor_index": fi, "spec": sp if typeof(sp) == TYPE_DICTIONARY else {}}
	return {}


func _rebuild() -> void:
	_built = true
	if is_instance_valid(_deck_root):
		_deck_root.queue_free()
		_deck_root = null
	for c in get_children():
		c.queue_free()
	_floor_mesh_mi = null
	_floor_shader_mat = null
	_studio_plinth_root = null
	_envelope = null
	_astrolabes.clear()
	_sanctuary_trim_mats.clear()
	_mode_bezels.clear()
	_swatch_meshes.clear()
	_status_labels.clear()
	_spec_labels.clear()
	_config_labels.clear()
	_palette_lbls.clear()
	_accent_lbls.clear()
	_scale_lbls.clear()
	_nested_lbls.clear()
	_glow_lbls.clear()
	_layer_lbls.clear()
	_export_lbls.clear()
	_button_count = 0
	_supply_connected = false

	var ctx := _find_content_and_building_floor()
	var st := Ledger.state_for_floor(_floor_index)
	var avail_pats := Ledger.available_pattern_names()
	_arch_pattern = str(st.get("full_floor_pattern", "SERGELS_CHROMATIC"))
	if not (_arch_pattern in avail_pats) and not avail_pats.is_empty():
		_arch_pattern = avail_pats[0]
	var avail_acc := Ledger.available_accent_schemes()
	_accent_scheme = str(st.get("pattern_accent_scheme", "ADA_PINK_CYAN"))
	if not (_accent_scheme in avail_acc) and not avail_acc.is_empty():
		_accent_scheme = avail_acc[0]
	_pattern_scale_m = clampf(float(st.get("pattern_scale_m", 2.0)), 0.75, 4.5)
	_nested_depth = clampf(float(st.get("pattern_nested_depth", 0.65)), 0.0, 1.0)
	_glow_intensity = clampf(float(st.get("pattern_glow_intensity", 1.0)), 0.0, 2.0)
	_synthesis_mode = str(st.get("synthesis_mode", _synthesis_mode))
	if not (_synthesis_mode in SYNTHESIS_MODES):
		_synthesis_mode = "UNIFIED_SHTUKA"
	_ceiling_style = str(st.get("ceiling_frame_style", "MONDRIAN_SKYLIGHT_FRAMES"))
	if not (_ceiling_style in Ledger.CEILING_ENVELOPE_STYLES):
		_ceiling_style = "MONDRIAN_SKYLIGHT_FRAMES"
	_arches_enabled = bool(st.get("arch_portals_enabled", true))
	_curtains_enabled = bool(st.get("curtains_enabled", true))
	_pattern_angle_deg = fposmod(float(st.get("force_field_angle_deg", 0.0)), 360.0)
	_arch_seed = int(st.get("arch_seed", 42))
	_expression_level = clampi(int(st.get("expression_level", 10)), 1, Ledger.EXPRESSION_LAYERS.size())

	var host_floor: Node3D = ctx.get("floor_node", null)
	_building_spec = ctx.get("spec", {})
	_deck_root = Node3D.new()
	_deck_root.name = "FullFloorSynthesisDeck"
	if host_floor != null:
		host_floor.add_child(_deck_root)
	else:
		add_child(_deck_root)

	# 1. Full 42x18m shaft-cut frameless synthesis floor slab (y=0.012m -> sits cleanly beneath F213's taped bays!)
	_build_synthesis_floor_slab(0.012)

	# 1B. Shared Full 3D Architectural Envelope (14 Ceiling Light Coffers + Real Columns + Beam Fascias + Pointed Arches!)
	_envelope = Envelope3D.new()
	_envelope.name = "Synthesis3DEnvelope"
	_deck_root.add_child(_envelope)
	_envelope.setup(_floor_index, _building_spec, _current_pattern_state_dict())

	# 2A. Arrival Pattern Configurator Calm Plinth (-2.90, +5.45): instant 1-click access to EVERY pattern knob!
	_build_arrival_pattern_studio_plinth()

	# 2B. Stage 10/10 South-East Master Synthesis Pier (+10.0, +6.0, facing=180): 10/10 pills + study export!
	_build_master_synthesis_pier()

	call_deferred("_sync_study_bays")
	var content_floor: Node3D = ctx.get("content_floor", null)
	if content_floor != null and content_floor.get_parent() != null and content_floor.get_parent().has_signal("artifact_built"):
		var fc := content_floor.get_parent()
		if not fc.is_connected("artifact_built", Callable(self, "_on_floor_artifact_built")):
			fc.connect("artifact_built", Callable(self, "_on_floor_artifact_built"))

	_sync_synthesis_shader()
	Ledger.record_floor_visit(_floor_index)
	_refresh_status()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_time += dt
	if _pulse_boost > 0.0:
		_pulse_boost = maxf(0.0, _pulse_boost - dt * 1.4)
	for ast in _astrolabes:
		if is_instance_valid(ast):
			ast.rotation.y += dt * 0.72
			var ring := ast.get_node_or_null("InnerRing") as Node3D
			if ring != null:
				ring.rotation.x += dt * 1.05
	_sync_synthesis_shader()


# --- Calm Plinth Isolation & Optional Shtuka Drift Contract ------------------

func _master_plinth_floor_bounds() -> Dictionary:
	if not is_instance_valid(_deck_root):
		return {"min_x": 7.9, "max_x": 12.1, "min_z": 3.9, "max_z": 6.7}
	var corners: Array[Vector3] = [
		Vector3(MASTER_PLINTH_LOCAL_CENTER.x - MASTER_PLINTH_LOCAL_HALF.x, 0.0, MASTER_PLINTH_LOCAL_CENTER.y - MASTER_PLINTH_LOCAL_HALF.y),
		Vector3(MASTER_PLINTH_LOCAL_CENTER.x + MASTER_PLINTH_LOCAL_HALF.x, 0.0, MASTER_PLINTH_LOCAL_CENTER.y - MASTER_PLINTH_LOCAL_HALF.y),
		Vector3(MASTER_PLINTH_LOCAL_CENTER.x - MASTER_PLINTH_LOCAL_HALF.x, 0.0, MASTER_PLINTH_LOCAL_CENTER.y + MASTER_PLINTH_LOCAL_HALF.y),
		Vector3(MASTER_PLINTH_LOCAL_CENTER.x + MASTER_PLINTH_LOCAL_HALF.x, 0.0, MASTER_PLINTH_LOCAL_CENTER.y + MASTER_PLINTH_LOCAL_HALF.y),
	]
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for c in corners:
		var fl := _deck_root.to_local(to_global(c))
		min_x = minf(min_x, fl.x)
		max_x = maxf(max_x, fl.x)
		min_z = minf(min_z, fl.z)
		max_z = maxf(max_z, fl.z)
	return {"min_x": min_x - 0.14, "max_x": max_x + 0.14, "min_z": min_z - 0.14, "max_z": max_z + 0.14}


func classify_floor_point(world_pos: Vector3) -> String:
	if not is_instance_valid(_deck_root):
		return "OFF_DECK"
	var lp := _deck_root.to_local(world_pos)
	if lp.y < -0.25 or lp.y > 2.35 or absf(lp.x) > 20.6 or absf(lp.z) > 8.75:
		return "OFF_DECK"
	if absf(lp.z) < 3.05 and ((lp.x > -13.05 and lp.x < -6.95) or (lp.x > 6.95 and lp.x < 13.05)):
		return "SHAFT_OPENING"
	var margin := 0.14
	if absf(lp.x - STUDIO_PLINTH_CENTER.x) <= STUDIO_PLINTH_HALF.x + margin \
			and absf(lp.z - STUDIO_PLINTH_CENTER.y) <= STUDIO_PLINTH_HALF.y + margin:
		return "CALM_PLINTH_STUDIO"
	var mb := _master_plinth_floor_bounds()
	if lp.x >= float(mb["min_x"]) and lp.x <= float(mb["max_x"]) \
			and lp.z >= float(mb["min_z"]) and lp.z <= float(mb["max_z"]):
		return "CALM_PLINTH_MASTER"
	return "SYNTHESIS_DECK"


func _point_inside(world_pos: Vector3) -> bool:
	if not _drift_enabled or not is_instance_valid(_deck_root):
		return false
	return classify_floor_point(world_pos) == "SYNTHESIS_DECK"


func sample_world_field_velocity(world_pos: Vector3) -> Vector3:
	if not _point_inside(world_pos):
		return Vector3.ZERO
	var lp := _deck_root.to_local(world_pos)
	var p := Vector2(lp.x, lp.z)
	var da := p - Vector2(-10.0, 0.0)
	var db := p - Vector2( 10.0, 0.0)
	var ra := maxf(2.2, da.length())
	var rb := maxf(2.2, db.length())
	var curl := Vector2(-da.y, da.x) / (ra * ra) * 14.0 + Vector2(db.y, -db.x) / (rb * rb) * 14.0
	var dir := curl.normalized() if curl.length_squared() > 0.001 else Vector2.RIGHT
	return _deck_root.global_transform.basis * Vector3(dir.x, 0.0, dir.y) * 1.75


func carry_velocity(body: CharacterBody3D, delta: float, incoming: Vector3) -> Vector3:
	if not _point_inside(body.global_position):
		return incoming
	var svel := sample_world_field_velocity(body.global_position)
	var body_scale: float = float(body.get_meta("ada_body_scale", 1.0))
	var player_drive := Vector3.ZERO
	if body.has_method("movement_input"):
		var axes: Vector2 = body.call("movement_input")
		player_drive = body.basis * Vector3(axes.x, 0.0, axes.y).limit_length() * (3.0 * body_scale)
	var id := body.get_instance_id()
	var prev_h: Vector3 = _carried_hvel.get(id, Vector3(incoming.x, 0.0, incoming.z))
	var target_h := Vector3(player_drive.x + svel.x, 0.0, player_drive.z + svel.z)
	var next_h := prev_h.lerp(target_h, clampf((10.0 if player_drive.length() > 0.1 else 4.8) * delta, 0.0, 1.0))
	return Vector3(next_h.x, incoming.y, next_h.z)


func record_carry(body: CharacterBody3D) -> void:
	_carried_hvel[body.get_instance_id()] = Vector3(body.velocity.x, 0.0, body.velocity.z)


func release_carry(body: CharacterBody3D) -> void:
	_carried_hvel.erase(body.get_instance_id())


# --- 1. Full 42x18m Shaft-Cut Frameless Synthesis Floor ----------------------

func _push_floor_quad(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var a := Vector3(x0, y, z0)
	var b := Vector3(x1, y, z0)
	var c := Vector3(x1, y, z1)
	var d := Vector3(x0, y, z1)
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(x0, z0)); st.add_vertex(a)
	st.set_uv(Vector2(x1, z0)); st.add_vertex(b)
	st.set_uv(Vector2(x1, z1)); st.add_vertex(c)
	st.set_uv(Vector2(x0, z0)); st.add_vertex(a)
	st.set_uv(Vector2(x1, z1)); st.add_vertex(c)
	st.set_uv(Vector2(x0, z1)); st.add_vertex(d)


func _build_synthesis_floor_slab(y: float) -> void:
	if is_instance_valid(_floor_mesh_mi):
		_floor_mesh_mi.queue_free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_push_floor_quad(st, -21.0, -9.0, 21.0, -3.0, y)
	_push_floor_quad(st, -21.0,  3.0, 21.0,  9.0, y)
	_push_floor_quad(st, -21.0, -3.0, -13.0, 3.0, y)
	_push_floor_quad(st,  -7.0, -3.0,   7.0, 3.0, y)
	_push_floor_quad(st,  13.0, -3.0,  21.0, 3.0, y)

	_floor_shader_mat = ShaderMaterial.new()
	_floor_shader_mat.shader = SynthesisFloorShader
	_sync_synthesis_shader()

	_floor_mesh_mi = MeshInstance3D.new()
	_floor_mesh_mi.name = "SynthesisMasterFloor"
	_floor_mesh_mi.mesh = st.commit()
	_floor_mesh_mi.material_override = _floor_shader_mat
	_deck_root.add_child(_floor_mesh_mi)


func _current_pattern_state_dict() -> Dictionary:
	return {
		"full_floor_pattern": _arch_pattern,
		"pattern_accent_scheme": _accent_scheme,
		"ceiling_frame_style": _ceiling_style,
		"arch_portals_enabled": _arches_enabled,
		"curtains_enabled": _curtains_enabled,
		"pattern_scale_m": _pattern_scale_m,
		"pattern_nested_depth": _nested_depth,
		"pattern_glow_intensity": _glow_intensity,
	}


func _sync_synthesis_shader() -> void:
	if _floor_shader_mat == null:
		return
	var mid := 0
	match _synthesis_mode:
		"UNIFIED_SHTUKA": mid = 0
		"SERGELS_FLOW":   mid = 1
		"MORESQUE_STAR":  mid = 2
		"VORONOI_WAVE":   mid = 3
	var st_now := _current_pattern_state_dict()
	Ledger.apply_pattern_config_to_shader(_floor_shader_mat, st_now)
	_floor_shader_mat.set_shader_parameter("synthesis_mode", mid)
	_floor_shader_mat.set_shader_parameter("arch_seed", float(_arch_seed))
	_floor_shader_mat.set_shader_parameter("pattern_angle_rad", deg_to_rad(_pattern_angle_deg))
	_floor_shader_mat.set_shader_parameter("pulse_boost", _pulse_boost)
	if is_instance_valid(_envelope):
		_envelope.apply_state(st_now)


# --- Shared Calm Concrete Sanctuary Plinth & Astrolabe Builders --------------

func _build_ramp_wedge(parent: Node3D, title: String, pos: Vector3, yaw_deg: float, width: float, run: float, height: float, mat: Material) -> Node3D:
	var root := Node3D.new()
	root.name = title
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var hw := width * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tl := Vector3(-hw, height, 0.0)
	var tr := Vector3(hw, height, 0.0)
	var br := Vector3(hw, 0.0, run)
	var bl := Vector3(-hw, 0.0, run)
	var bkl := Vector3(-hw, 0.0, 0.0)
	var bkr := Vector3(hw, 0.0, 0.0)

	var add_tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var n := (c - a).cross(b - a).normalized()
		st.set_normal(n)
		st.set_uv(Vector2(a.x, a.z)); st.add_vertex(a)
		st.set_uv(Vector2(b.x, b.z)); st.add_vertex(b)
		st.set_uv(Vector2(c.x, c.z)); st.add_vertex(c)

	add_tri.call(tl, tr, br)
	add_tri.call(tl, br, bl)
	add_tri.call(tr, tl, bkl)
	add_tri.call(tr, bkl, bkr)
	add_tri.call(tl, bl, bkl)
	add_tri.call(tr, bkr, br)

	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = st.commit()
	mi.material_override = mat
	root.add_child(mi)
	mi.create_trimesh_collision()
	return root


func _build_sanctuary_deck_island(
	parent: Node3D,
	title: String,
	at: Vector3,
	width: float,
	depth: float,
	open_north: bool,
	open_south: bool,
	open_east: bool,
	open_west: bool
) -> Node3D:
	var island := Node3D.new()
	island.name = title
	island.position = at
	parent.add_child(island)

	var calm_concrete := Ledger.brutalist_concrete_material(Color(0.88, 0.87, 0.84))
	var ramp_concrete := Ledger.brutalist_concrete_material(Color(0.76, 0.75, 0.72))
	var steel := Ledger.dark_steel_material()
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.64, 1.0, 0.80)
	trim_mat.emission_enabled = true
	trim_mat.emission = Color(0.55, 0.98, 0.76)
	trim_mat.emission_energy_multiplier = 1.65
	trim_mat.roughness = 0.25
	_sanctuary_trim_mats.append(trim_mat)

	var hw := width * 0.5
	var hd := depth * 0.5

	Geo.build_box(island, "CalmConcreteDeck", Vector3(0.0, PLINTH_H * 0.5, 0.0), Vector3(width, PLINTH_H, depth), calm_concrete, true)
	Geo.build_box(island, "KerbN", Vector3(0.0, PLINTH_H - 0.012, -hd + 0.045), Vector3(width, 0.032, 0.09), steel, false)
	Geo.build_box(island, "KerbS", Vector3(0.0, PLINTH_H - 0.012,  hd - 0.045), Vector3(width, 0.032, 0.09), steel, false)
	Geo.build_box(island, "KerbW", Vector3(-hw + 0.045, PLINTH_H - 0.012, 0.0), Vector3(0.09, 0.032, depth), steel, false)
	Geo.build_box(island, "KerbE", Vector3( hw - 0.045, PLINTH_H - 0.012, 0.0), Vector3(0.09, 0.032, depth), steel, false)

	Geo.build_box(island, "CalmStripN", Vector3(0.0, PLINTH_H + 0.008, -hd + 0.11), Vector3(width - 0.22, 0.014, 0.045), trim_mat, false)
	Geo.build_box(island, "CalmStripS", Vector3(0.0, PLINTH_H + 0.008,  hd - 0.11), Vector3(width - 0.22, 0.014, 0.045), trim_mat, false)
	Geo.build_box(island, "CalmStripW", Vector3(-hw + 0.11, PLINTH_H + 0.008, 0.0), Vector3(0.045, 0.014, depth - 0.22), trim_mat, false)
	Geo.build_box(island, "CalmStripE", Vector3( hw - 0.11, PLINTH_H + 0.008, 0.0), Vector3(0.045, 0.014, depth - 0.22), trim_mat, false)

	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bx: float = sx * (hw - 0.14)
			var bz: float = sz * (hd - 0.14)
			Geo.build_box(island, "Bollard_%d_%d" % [int(sx), int(sz)], Vector3(bx, PLINTH_H + 0.26, bz), Vector3(0.15, 0.52, 0.15), steel, true)
			Geo.build_box(island, "BollardBeacon_%d_%d" % [int(sx), int(sz)], Vector3(bx, PLINTH_H + 0.535, bz), Vector3(0.11, 0.035, 0.11), trim_mat, false)

	if open_south:
		_build_ramp_wedge(island, "RampSouth", Vector3(0.0, 0.0, hd), 0.0, width - 0.36, RAMP_RUN, PLINTH_H, ramp_concrete)
	if open_north:
		_build_ramp_wedge(island, "RampNorth", Vector3(0.0, 0.0, -hd), 180.0, width - 0.36, RAMP_RUN, PLINTH_H, ramp_concrete)
	if open_east:
		_build_ramp_wedge(island, "RampEast", Vector3(hw, 0.0, 0.0), 90.0, depth - 0.36, RAMP_RUN, PLINTH_H, ramp_concrete)
	if open_west:
		_build_ramp_wedge(island, "RampWest", Vector3(-hw, 0.0, 0.0), -90.0, depth - 0.36, RAMP_RUN, PLINTH_H, ramp_concrete)

	return island


func _build_shtuka_astrolabe(parent: Node3D, at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "ShtukaAstrolabe"
	root.position = at
	parent.add_child(root)

	var steel := Ledger.dark_steel_material()
	var pink := Ledger.ada_pink_glow_material(2.4)
	var cyan := StandardMaterial3D.new()
	cyan.albedo_color = Color(0.24, 0.88, 0.96)
	cyan.emission_enabled = true
	cyan.emission = Color(0.24, 0.88, 0.96)
	cyan.emission_energy_multiplier = 2.0
	cyan.roughness = 0.25

	var base_mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.25
	cyl.bottom_radius = 0.28
	cyl.height = 0.04
	base_mi.mesh = cyl
	base_mi.material_override = steel
	root.add_child(base_mi)

	var spin := Node3D.new()
	spin.name = "SpinRoot"
	spin.position = Vector3(0.0, 0.28, 0.0)
	root.add_child(spin)

	var outer_t := MeshInstance3D.new()
	var tm1 := TorusMesh.new()
	tm1.inner_radius = 0.19
	tm1.outer_radius = 0.23
	outer_t.mesh = tm1
	outer_t.material_override = cyan
	outer_t.rotation_degrees.x = 90.0
	spin.add_child(outer_t)

	var inner_r := Node3D.new()
	inner_r.name = "InnerRing"
	spin.add_child(inner_r)
	var inner_t := MeshInstance3D.new()
	var tm2 := TorusMesh.new()
	tm2.inner_radius = 0.12
	tm2.outer_radius = 0.155
	inner_t.mesh = tm2
	inner_t.material_override = pink
	inner_r.add_child(inner_t)
	Geo.build_box(inner_r, "CoreOcta", Vector3.ZERO, Vector3(0.11, 0.11, 0.11), Ledger.luminous_coffer_material(Color(1.0, 0.94, 0.76), 2.5), false)

	_astrolabes.append(spin)
	return root


func _build_pattern_studio_desk(desk: Node3D, is_master_pier: bool) -> void:
	## Direct, effortless live pattern configurator:
	##   Row 1: 4 Master Pattern Geometries (+ Live Palette Swatch on Master Pier)
	##   Row 2: PALETTE | ACCENT | SCALE (1/2/4m) | NESTED (0/65/100%) | GLOW (0/1/1.6) [+ LAYER / EXPORT on Master Pier]
	var steel := Ledger.dark_steel_material()
	var mode_cards: Array[Array] = [
		["UNIFIED_SHTUKA", "SHTUKA ALL", Color(0.96, 0.25, 0.54)],
		["SERGELS_FLOW",   "SERGELS",    Color(0.24, 0.84, 0.94)],
		["MORESQUE_STAR",  "MORESQUE *", Color(0.22, 0.82, 0.56)],
		["VORONOI_WAVE",   "VORONOI",    Color(0.98, 0.68, 0.22)],
	]
	var x_min := -1.02 if is_master_pier else -0.78
	var x_max := 0.51 if is_master_pier else 0.78
	for idx in range(mode_cards.size()):
		var mkey: String = mode_cards[idx][0]
		var mlbl: String = mode_cards[idx][1]
		var mcol: Color = mode_cards[idx][2]
		var bx := lerpf(x_min, x_max, float(idx) / 3.0)
		var bezel_node := Geo.build_box(desk, "ModeBezel_%s" % mkey, Vector3(bx, 0.012, -0.15), Vector3(0.44, 0.026, 0.32), steel, false)
		var bmi := bezel_node.get_child(0) as MeshInstance3D
		if bmi != null:
			if not _mode_bezels.has(mkey):
				_mode_bezels[mkey] = []
			(_mode_bezels[mkey] as Array).append(bmi)
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = mcol
		cmat.emission_enabled = true
		cmat.emission = mcol
		cmat.emission_energy_multiplier = 0.78
		cmat.roughness = 0.35
		var cap_node := Geo.build_box(desk, "ModePlate_%s" % mkey, Vector3(bx, 0.030, -0.15), Vector3(0.38, 0.016, 0.26), cmat, false)
		var mlb := Label3D.new()
		mlb.text = mlbl
		mlb.position = Vector3(bx, 0.044, 0.068)
		mlb.rotation_degrees.x = -90.0
		mlb.pixel_size = 0.00145
		mlb.font_size = 26
		mlb.outline_size = 4
		mlb.modulate = Color(0.98, 0.97, 0.94)
		desk.add_child(mlb)
		_attach_pointer_button(desk, cap_node, Vector3(bx, 0.035, -0.15), Vector3(0.42, 0.07, 0.30), func() -> void: set_synthesis_mode(mkey))

	if is_master_pier:
		var tbx := 1.02
		Geo.build_box(desk, "TileBezel", Vector3(tbx, 0.012, -0.15), Vector3(0.44, 0.026, 0.32), steel, false)
		var tcap := Geo.build_box(desk, "TileSwatchBtn", Vector3(tbx, 0.030, -0.15), Vector3(0.38, 0.016, 0.26), _make_swatch_mat(), false)
		var tmi := tcap.get_child(0) as MeshInstance3D
		if tmi != null:
			_swatch_meshes.append(tmi)
		var tlb := Label3D.new()
		tlb.text = "PALETTE"
		tlb.position = Vector3(tbx, 0.044, 0.068)
		tlb.rotation_degrees.x = -90.0
		tlb.pixel_size = 0.00145
		tlb.font_size = 26
		tlb.outline_size = 4
		tlb.modulate = Color(0.98, 0.97, 0.94)
		desk.add_child(tlb)
		_attach_pointer_button(desk, tcap, Vector3(tbx, 0.035, -0.15), Vector3(0.42, 0.07, 0.30), func() -> void: cycle_palette())

	# Row 2: Direct Live Pattern Configurator Knobs!
	var util_btns: Array[Array] = []
	if is_master_pier:
		util_btns = [
			["ACCENT", "ACCENT",     -1.08, Color(0.76, 0.22, 0.48), func() -> void: cycle_accent_scheme()],
			["SCALE",  "SCALE 2m",   -0.65, Color(0.18, 0.56, 0.68), func() -> void: cycle_pattern_scale()],
			["NESTED", "NEST 65%",   -0.22, Color(0.22, 0.62, 0.42), func() -> void: cycle_nested_depth()],
			["GLOW",   "GLOW 1.0x",   0.22, Color(0.78, 0.52, 0.16), func() -> void: cycle_glow_intensity()],
			["LAYER",  "LAYERS 10",   0.65, Color(0.32, 0.34, 0.42), func() -> void: step_expression_layer()],
			["EXPORT", "EXPORT JSON", 1.08, Color(0.20, 0.72, 0.52), func() -> void: export_study_world()],
		]
	else:
		util_btns = [
			["PALETTE", "PALETTE",   -0.84, Color(0.22, 0.62, 0.42), func() -> void: cycle_palette()],
			["ACCENT",  "ACCENT",    -0.42, Color(0.76, 0.22, 0.48), func() -> void: cycle_accent_scheme()],
			["SCALE",   "SCALE 2m",   0.00, Color(0.18, 0.56, 0.68), func() -> void: cycle_pattern_scale()],
			["NESTED",  "NEST 65%",   0.42, Color(0.32, 0.34, 0.42), func() -> void: cycle_nested_depth()],
			["GLOW",    "GLOW 1.0x",  0.84, Color(0.78, 0.52, 0.16), func() -> void: cycle_glow_intensity()],
		]

	var btn_w := 0.38 if is_master_pier else 0.37
	for ub in util_btns:
		var ukey: String = ub[0]
		var lbl: String = ub[1]
		var ux: float = float(ub[2])
		var ucol: Color = ub[3]
		var cb: Callable = ub[4]
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = ucol
		bmat.emission_enabled = true
		bmat.emission = ucol
		bmat.emission_energy_multiplier = 0.45
		bmat.roughness = 0.42
		var bn := Geo.build_box(desk, "UtilBtn_" + ukey, Vector3(ux, 0.022, 0.23), Vector3(btn_w, 0.026, 0.15), bmat, false)
		var ulb := Label3D.new()
		ulb.text = lbl
		ulb.position = Vector3(0.0, 0.020, 0.0)
		ulb.rotation_degrees.x = -90.0
		ulb.pixel_size = 0.0012
		ulb.font_size = 23
		ulb.outline_size = 4
		ulb.modulate = Color.WHITE
		bn.add_child(ulb)
		if ukey == "PALETTE": _palette_lbls.append(ulb)
		elif ukey == "ACCENT": _accent_lbls.append(ulb)
		elif ukey == "SCALE": _scale_lbls.append(ulb)
		elif ukey == "NESTED": _nested_lbls.append(ulb)
		elif ukey == "GLOW": _glow_lbls.append(ulb)
		elif ukey == "LAYER": _layer_lbls.append(ulb)
		elif ukey == "EXPORT": _export_lbls.append(ulb)
		_attach_pointer_button(desk, bn, Vector3(ux, 0.032, 0.23), Vector3(btn_w + 0.03, 0.07, 0.17), cb)


func _make_swatch_mat() -> StandardMaterial3D:
	var tpm := Ledger.full_floor_pavement_material(_arch_pattern, 2.0, false).duplicate() as StandardMaterial3D
	tpm.uv1_world_triplanar = false
	tpm.uv1_triplanar = true
	tpm.uv1_scale = Vector3(3.2, 3.2, 3.2)
	tpm.uv1_offset = Vector3(0.5, 0.5, 0.5)
	return tpm


# --- 2A. Arrival Live Pattern Configurator Plinth (-1.8, +6.2) ---------------

func _build_arrival_pattern_studio_plinth() -> void:
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.60, 0.59, 0.575))
	var steel := Ledger.dark_steel_material()
	var timber := Ledger.scaffold_timber_material()

	_studio_plinth_root = _build_sanctuary_deck_island(
		_deck_root,
		"ArrivalPatternStudioPlinth",
		Vector3(STUDIO_PLINTH_CENTER.x, 0.0, STUDIO_PLINTH_CENTER.y),
		STUDIO_PLINTH_HALF.x * 2.0,
		STUDIO_PLINTH_HALF.y * 2.0,
		true, true, true, true
	)

	var pedestal := Node3D.new()
	pedestal.name = "PatternStudioPedestal"
	pedestal.position = Vector3(0.0, PLINTH_H, -0.52)
	_studio_plinth_root.add_child(pedestal)

	Geo.build_box(pedestal, "PedestalShoe", Vector3(0.0, 0.035, 0.0), Vector3(2.38, 0.07, 0.64), steel, true)
	Geo.build_box(pedestal, "PedestalBody", Vector3(0.0, 0.52, -0.04), Vector3(2.22, 0.96, 0.48), concrete, true)
	Geo.build_box(pedestal, "PedestalReveal", Vector3(0.0, 0.96, -0.04), Vector3(2.30, 0.08, 0.54), deep, false)

	var plaque_bg := StandardMaterial3D.new()
	plaque_bg.albedo_color = Color(0.065, 0.072, 0.088)
	plaque_bg.roughness = 0.90
	plaque_bg.metallic_specular = 0.06
	var header := Node3D.new()
	header.name = "TelemetryPlaque"
	header.position = Vector3(0.0, 1.32, -0.18)
	header.rotation_degrees.x = -14.0
	pedestal.add_child(header)
	Geo.build_box(header, "HeaderFrame", Vector3(0.0, 0.0, -0.025), Vector3(2.28, 0.46, 0.05), steel, false)
	Geo.build_box(header, "HeaderFace", Vector3(0.0, 0.0, 0.005), Vector3(2.20, 0.39, 0.012), plaque_bg, false)

	var st_lbl := Label3D.new()
	st_lbl.position = Vector3(0.0, 0.095, 0.018)
	st_lbl.pixel_size = 0.00142
	st_lbl.font_size = 27
	st_lbl.outline_size = 4
	st_lbl.modulate = Color(0.98, 0.97, 0.94)
	header.add_child(st_lbl)
	_status_labels.append(st_lbl)

	var sp_lbl := Label3D.new()
	sp_lbl.position = Vector3(0.0, -0.030, 0.018)
	sp_lbl.pixel_size = 0.0012
	sp_lbl.font_size = 24
	sp_lbl.outline_size = 4
	sp_lbl.modulate = Color(0.38, 0.92, 0.98)
	header.add_child(sp_lbl)
	_spec_labels.append(sp_lbl)

	var cf_lbl := Label3D.new()
	cf_lbl.position = Vector3(0.0, -0.130, 0.018)
	cf_lbl.pixel_size = 0.00115
	cf_lbl.font_size = 22
	cf_lbl.outline_size = 4
	cf_lbl.modulate = Color(0.62, 1.0, 0.76)
	header.add_child(cf_lbl)
	_config_labels.append(cf_lbl)

	# Outward-facing dark-steel sign visible from arrival
	Geo.build_box(pedestal, "NorthSignPlate", Vector3(0.0, 0.66, -0.295), Vector3(2.08, 0.44, 0.03), plaque_bg, false)
	Geo.build_box(pedestal, "NorthSignFrame", Vector3(0.0, 0.66, -0.282), Vector3(2.14, 0.50, 0.02), steel, false)
	var north_sign := Label3D.new()
	north_sign.text = "LIVE PATTERN CONFIGURATOR PLINTH\nPALETTE · ACCENT · SCALE · NESTING · GLOW"
	north_sign.position = Vector3(0.0, 0.66, -0.316)
	north_sign.rotation_degrees.y = 180.0
	north_sign.pixel_size = 0.00155
	north_sign.font_size = 26
	north_sign.outline_size = 4
	north_sign.modulate = Color(0.76, 1.0, 0.86)
	pedestal.add_child(north_sign)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.95, 0.55)
	lamp.light_color = Color(1.0, 0.96, 0.88)
	lamp.light_energy = 1.4
	lamp.omni_range = 4.6
	pedestal.add_child(lamp)

	var desk := Node3D.new()
	desk.name = "StudioPatternDesk"
	desk.position = Vector3(0.0, 0.98, 0.22)
	desk.rotation_degrees.x = 32.0
	pedestal.add_child(desk)
	Geo.build_box(desk, "DeskSlab", Vector3(0.0, -0.04, 0.0), Vector3(2.24, 0.08, 0.74), steel, true)
	Geo.build_box(desk, "TimberLip", Vector3(0.0, -0.015, 0.38), Vector3(2.24, 0.09, 0.05), timber, false)
	_build_pattern_studio_desk(desk, false)

	Geo.build_box(_studio_plinth_root, "CalmStandingInlay", Vector3(0.0, PLINTH_H + 0.006, 0.42), Vector3(2.14, 0.012, 0.66), deep, false)
	var stencil := Label3D.new()
	stencil.text = "PATTERN STUDIO PLINTH · EDITS PERSIST ACROSS F048, F066, F080 & F213"
	stencil.position = Vector3(0.0, PLINTH_H + 0.018, 0.42)
	stencil.rotation_degrees.x = -90.0
	stencil.pixel_size = 0.00135
	stencil.font_size = 23
	stencil.outline_size = 4
	stencil.modulate = Color(0.96, 0.95, 0.90)
	_studio_plinth_root.add_child(stencil)


# --- 2B. Stage 10/10 Floor-to-Ceiling Master Synthesis Pier (+10.0, +6.0) ----

func _build_master_synthesis_pier() -> void:
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.62, 0.61, 0.59))
	var steel := Ledger.dark_steel_material()
	var timber := Ledger.scaffold_timber_material()
	var pink := Ledger.ada_pink_glow_material(2.2)

	_build_sanctuary_deck_island(
		self,
		"MasterSynthesisPlinth",
		Vector3(MASTER_PLINTH_LOCAL_CENTER.x, 0.0, MASTER_PLINTH_LOCAL_CENTER.y),
		MASTER_PLINTH_LOCAL_HALF.x * 2.0,
		MASTER_PLINTH_LOCAL_HALF.y * 2.0,
		false, true, true, true
	)

	var py := PLINTH_H
	var pier_w := 3.20
	var pier_h := 5.64
	Geo.build_box(self, "ControlPierBack", Vector3(0.0, pier_h * 0.5, -0.34), Vector3(pier_w, pier_h, 0.28), concrete, true)
	Geo.build_box(self, "ControlPierJambL", Vector3(-pier_w * 0.5 + 0.14, pier_h * 0.5, -0.10), Vector3(0.28, pier_h, 0.30), concrete, true)
	Geo.build_box(self, "ControlPierJambR", Vector3(pier_w * 0.5 - 0.14, pier_h * 0.5, -0.10), Vector3(0.28, pier_h, 0.30), concrete, true)
	Geo.build_box(self, "ControlPierHeader", Vector3(0.0, 4.32, -0.10), Vector3(pier_w - 0.56, 2.64, 0.26), concrete, true)
	Geo.build_box(self, "ControlPierBase", Vector3(0.0, py + 0.44, -0.02), Vector3(pier_w - 0.52, 0.88, 0.44), deep, true)
	Geo.build_box(self, "FloorAnchorPlate", Vector3(0.0, py + 0.035, -0.12), Vector3(pier_w + 0.16, 0.07, 0.84), steel, true)
	Geo.build_box(self, "CeilingAnchorPlate", Vector3(0.0, pier_h - 0.035, -0.18), Vector3(pier_w + 0.16, 0.07, 0.72), steel, false)
	for bx in [-1.52, 1.52]:
		for bz in [-0.46, 0.20]:
			Geo.build_box(self, "FBolt_%d_%d" % [int(bx * 10), int(bz * 10)], Vector3(bx, py + 0.082, bz), Vector3(0.045, 0.028, 0.045), deep, false)
	call_deferred("_connect_building_supply")

	var recess_bg := StandardMaterial3D.new()
	recess_bg.albedo_color = Color(0.065, 0.072, 0.088)
	recess_bg.roughness = 0.90
	recess_bg.metallic_specular = 0.06
	Geo.build_box(self, "DisplayRecessPlate", Vector3(0.0, py + 2.24, -0.18), Vector3(2.58, 1.18, 0.05), recess_bg, false)
	Geo.build_box(self, "DisplayBezelTop", Vector3(0.0, py + 2.84, -0.08), Vector3(2.64, 0.07, 0.22), steel, false)
	Geo.build_box(self, "DisplayBezelBot", Vector3(0.0, py + 1.63, -0.08), Vector3(2.64, 0.06, 0.22), steel, false)
	Geo.build_box(self, "HoodLampStrip", Vector3(0.0, py + 2.80, 0.01), Vector3(2.20, 0.03, 0.05), Ledger.luminous_coffer_material(Color(1.0, 0.96, 0.90), 2.4), false)
	var task_l := OmniLight3D.new()
	task_l.position = Vector3(0.0, py + 2.35, 0.85)
	task_l.light_color = Color(1.0, 0.96, 0.90)
	task_l.light_energy = 1.45
	task_l.omni_range = 4.8
	add_child(task_l)

	# ALL 10 glowing Ada-pink progression pills (1 FLR -> 10 ALL!)
	var stage_names: Array[String] = ["1 FLR", "2 ROT", "3 PNL", "4 CEIL", "5 TMP", "6 CLTH", "7 FRC", "8 WAV", "9 RND", "10 ALL"]
	for si in range(10):
		var sx := lerpf(-1.15, 1.15, float(si) / 9.0)
		Geo.build_box(self, "StageLED_%d" % si, Vector3(sx, py + 2.67, -0.145), Vector3(0.20, 0.050, 0.02), pink, false)
		var slb := Label3D.new()
		slb.text = stage_names[si]
		slb.position = Vector3(sx, py + 2.54, -0.14)
		slb.pixel_size = 0.00112
		slb.font_size = 20
		slb.outline_size = 4
		slb.modulate = Color(1.0, 0.78, 0.88)
		add_child(slb)

	var st_lbl := Label3D.new()
	st_lbl.position = Vector3(0.0, py + 2.22, -0.145)
	st_lbl.pixel_size = 0.00195
	st_lbl.font_size = 29
	st_lbl.outline_size = 5
	st_lbl.modulate = Color(0.98, 0.97, 0.94)
	add_child(st_lbl)
	_status_labels.append(st_lbl)

	var sp_lbl := Label3D.new()
	sp_lbl.position = Vector3(0.0, py + 1.92, -0.145)
	sp_lbl.pixel_size = 0.0015
	sp_lbl.font_size = 24
	sp_lbl.outline_size = 4
	sp_lbl.modulate = Color(0.38, 0.92, 0.98)
	add_child(sp_lbl)
	_spec_labels.append(sp_lbl)

	var cf_lbl := Label3D.new()
	cf_lbl.position = Vector3(0.0, py + 1.72, -0.145)
	cf_lbl.pixel_size = 0.00138
	cf_lbl.font_size = 22
	cf_lbl.outline_size = 4
	cf_lbl.modulate = Color(0.62, 1.0, 0.76)
	add_child(cf_lbl)
	_config_labels.append(cf_lbl)

	# Spinning 3D Shtuka Synthesis Astrolabe on the right-hand turret!
	Geo.build_box(self, "AstrolabeTurret", Vector3(1.68, py + 0.56, 0.42), Vector3(0.40, 1.12, 0.40), deep, true)
	_build_shtuka_astrolabe(self, Vector3(1.68, py + 1.16, 0.42))

	var desk := Node3D.new()
	desk.name = "SynthesisMasterDesk"
	desk.position = Vector3(0.0, py + 1.08, 0.24)
	desk.rotation_degrees.x = 32.0
	add_child(desk)
	Geo.build_box(desk, "DeskSlab", Vector3(0.0, -0.04, 0.0), Vector3(2.68, 0.08, 0.76), steel, true)
	Geo.build_box(desk, "TimberLip", Vector3(0.0, -0.015, 0.39), Vector3(2.68, 0.09, 0.05), timber, false)
	for sx: float in [-1.15, 1.15]:
		Geo.build_box(self, "DeskBracket_%d" % int(sx), Vector3(sx, py + 0.70, 0.10), Vector3(0.08, 0.34, 0.28), steel, false)
	_build_pattern_studio_desk(desk, true)

	Geo.build_box(self, "MasterCalmInlay", Vector3(0.0, py + 0.006, 1.24), Vector3(2.46, 0.012, 0.80), deep, false)
	var m_stencil := Label3D.new()
	m_stencil.text = "STAGE 10/10 TOWER SYNTHESIS PIER · CONFIGURE PATTERNS & EXPORT STUDY WORLD"
	m_stencil.position = Vector3(0.0, py + 0.018, 1.24)
	m_stencil.rotation_degrees.x = -90.0
	m_stencil.pixel_size = 0.00138
	m_stencil.font_size = 23
	m_stencil.outline_size = 4
	m_stencil.modulate = Color(0.96, 0.95, 0.90)
	add_child(m_stencil)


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


# --- Live Study Bay Sync, Persistence & Pattern Configuration API ------------

func _on_floor_artifact_built(idx: int, _added: Array) -> void:
	if idx == _floor_index and is_inside_tree():
		call_deferred("_sync_study_bays")


func _sync_study_bays() -> void:
	_synced_study_bays = 0
	if not is_inside_tree():
		return
	for bay in get_tree().get_nodes_in_group("synthesis_study_bays"):
		if bay.has_method("sync_synthesis_from_ledger"):
			bay.call("sync_synthesis_from_ledger")
			_synced_study_bays += 1
	_refresh_status()


func _persist_state() -> void:
	if _applying_broadcast:
		return
	_applying_broadcast = true
	Ledger.record_pattern_patch(_floor_index, {
		"full_floor_pattern": _arch_pattern,
		"pattern_accent_scheme": _accent_scheme,
		"ceiling_frame_style": _ceiling_style,
		"arch_portals_enabled": _arches_enabled,
		"curtains_enabled": _curtains_enabled,
		"pattern_scale_m": _pattern_scale_m,
		"pattern_nested_depth": _nested_depth,
		"pattern_glow_intensity": _glow_intensity,
		"synthesis_mode": _synthesis_mode,
		"expression_level": _expression_level,
	}, get_tree() if is_inside_tree() else null)
	_applying_broadcast = false


func _on_tower_pattern_config_changed(st: Dictionary) -> void:
	if _applying_broadcast or not is_inside_tree():
		return
	_applying_broadcast = true
	var eff := Ledger.state_for_floor(_floor_index)
	var avail_pats := Ledger.available_pattern_names()
	var next_pat := str(eff.get("full_floor_pattern", st.get("full_floor_pattern", _arch_pattern)))
	if next_pat in avail_pats:
		_arch_pattern = next_pat
	var avail_acc := Ledger.available_accent_schemes()
	var next_acc := str(eff.get("pattern_accent_scheme", st.get("pattern_accent_scheme", _accent_scheme)))
	if next_acc in avail_acc:
		_accent_scheme = next_acc
	_pattern_scale_m = clampf(float(eff.get("pattern_scale_m", _pattern_scale_m)), 0.75, 4.5)
	_nested_depth = clampf(float(eff.get("pattern_nested_depth", _nested_depth)), 0.0, 1.0)
	_glow_intensity = clampf(float(eff.get("pattern_glow_intensity", _glow_intensity)), 0.0, 2.0)
	var next_mode := str(eff.get("synthesis_mode", _synthesis_mode))
	if next_mode in SYNTHESIS_MODES:
		_synthesis_mode = next_mode
	var next_ceil := str(eff.get("ceiling_frame_style", _ceiling_style))
	if next_ceil in Ledger.CEILING_ENVELOPE_STYLES:
		_ceiling_style = next_ceil
	_arches_enabled = bool(eff.get("arch_portals_enabled", _arches_enabled))
	_curtains_enabled = bool(eff.get("curtains_enabled", _curtains_enabled))
	_pulse_boost = 0.85
	_sync_synthesis_shader()
	_sync_study_bays()
	_refresh_status()
	_applying_broadcast = false


func cycle_ceiling_style(explicit_style: String = "") -> Dictionary:
	if not explicit_style.is_empty() and explicit_style in Ledger.CEILING_ENVELOPE_STYLES:
		_ceiling_style = explicit_style
	else:
		_ceiling_style = str(Ledger.cycle_next_value(_ceiling_style, Ledger.CEILING_ENVELOPE_STYLES))
	_pulse_boost = 0.85
	_sync_synthesis_shader()
	Ledger.record_floor_visit(_floor_index)
	_refresh_status()
	return get_diagnostics()


func toggle_arch_portals(explicit_on: Variant = null) -> Dictionary:
	_arches_enabled = (not _arches_enabled) if explicit_on == null else bool(explicit_on)
	_pulse_boost = 0.85
	_sync_synthesis_shader()
	Ledger.record_floor_visit(_floor_index)
	_refresh_status()
	return get_diagnostics()


func _refresh_status() -> void:
	for lb in _status_labels:
		if is_instance_valid(lb):
			lb.text = "F213 · STAGE 10/10 PATTERN SYNTHESIS (%s)" % _synthesis_mode
	for lb in _spec_labels:
		if is_instance_valid(lb):
			lb.text = "PALETTE: %s · ACCENT: %s · SCALE: %.1fm · NEST: %d%% · GLOW: %.1fx" % [
				_arch_pattern, _accent_scheme, _pattern_scale_m, int(round(_nested_depth * 100.0)), _glow_intensity
			]
	for lb in _config_labels:
		if is_instance_valid(lb):
			var exp_str := ("%dB EXPORTED" % _last_export_bytes) if _last_export_bytes > 0 else "READY TO EXPORT"
			lb.text = "PRESETS: pattern_presets.json · STUDY LAYERS: %d/10 (SYNC %d) · %s" % [_expression_level, _synced_study_bays, exp_str]
	for lb in _palette_lbls:
		if is_instance_valid(lb):
			lb.text = _arch_pattern.left(9)
	for lb in _accent_lbls:
		if is_instance_valid(lb):
			lb.text = _accent_scheme.left(9)
	for lb in _scale_lbls:
		if is_instance_valid(lb):
			lb.text = "SCALE %.0fm" % _pattern_scale_m
	for lb in _nested_lbls:
		if is_instance_valid(lb):
			lb.text = "NEST %d%%" % int(round(_nested_depth * 100.0))
	for lb in _glow_lbls:
		if is_instance_valid(lb):
			lb.text = "MATTE 0x" if _glow_intensity <= 0.05 else ("GLOW %.1fx" % _glow_intensity)
	for lb in _layer_lbls:
		if is_instance_valid(lb):
			lb.text = "LAYER %d/10" % _expression_level
	for lb in _export_lbls:
		if is_instance_valid(lb):
			lb.text = "EXPORTED!" if _last_export_bytes > 0 else "EXPORT JSON"

	var smat := _make_swatch_mat()
	for mi in _swatch_meshes:
		if is_instance_valid(mi):
			mi.material_override = smat

	var active_pink := Ledger.ada_pink_glow_material(2.4)
	var idle_steel := Ledger.dark_steel_material()
	for mkey in _mode_bezels.keys():
		var arr: Array = _mode_bezels[mkey]
		for mi in arr:
			if is_instance_valid(mi):
				(mi as MeshInstance3D).material_override = active_pink if str(mkey) == _synthesis_mode else idle_steel


func set_synthesis_mode(explicit_mode: String = "") -> Dictionary:
	if explicit_mode in SYNTHESIS_MODES:
		_synthesis_mode = explicit_mode
	else:
		var idx := SYNTHESIS_MODES.find(_synthesis_mode)
		_synthesis_mode = SYNTHESIS_MODES[(idx + 1) % SYNTHESIS_MODES.size()]
	_pulse_boost = 0.9
	_persist_state()
	_sync_synthesis_shader()
	_refresh_status()
	return get_diagnostics()


func cycle_palette(explicit_palette: String = "") -> Dictionary:
	var avail := Ledger.available_pattern_names()
	if not explicit_palette.is_empty() and explicit_palette in avail:
		_arch_pattern = explicit_palette
	else:
		_arch_pattern = str(Ledger.cycle_next_value(_arch_pattern, avail))
	_pulse_boost = 0.85
	_persist_state()
	_sync_synthesis_shader()
	_sync_study_bays()
	_refresh_status()
	return get_diagnostics()


func cycle_accent_scheme(explicit_accent: String = "") -> Dictionary:
	var avail := Ledger.available_accent_schemes()
	if not explicit_accent.is_empty() and explicit_accent in avail:
		_accent_scheme = explicit_accent
	else:
		_accent_scheme = str(Ledger.cycle_next_value(_accent_scheme, avail))
	_pulse_boost = 0.85
	_persist_state()
	_sync_synthesis_shader()
	_refresh_status()
	return get_diagnostics()


func cycle_pattern_scale(explicit_scale: float = -1.0) -> Dictionary:
	if explicit_scale > 0.0:
		_pattern_scale_m = explicit_scale
	else:
		_pattern_scale_m = float(Ledger.cycle_next_value(_pattern_scale_m, Ledger.PATTERN_SCALES_M))
	_pulse_boost = 0.75
	_persist_state()
	_sync_synthesis_shader()
	_refresh_status()
	return get_diagnostics()


func cycle_nested_depth(explicit_depth: float = -1.0) -> Dictionary:
	if explicit_depth >= 0.0:
		_nested_depth = clampf(explicit_depth, 0.0, 1.0)
	else:
		_nested_depth = float(Ledger.cycle_next_value(_nested_depth, Ledger.PATTERN_NESTED_DEPTHS))
	_pulse_boost = 0.75
	_persist_state()
	_sync_synthesis_shader()
	_refresh_status()
	return get_diagnostics()


func cycle_glow_intensity(explicit_glow: float = -1.0) -> Dictionary:
	if explicit_glow >= 0.0:
		_glow_intensity = clampf(explicit_glow, 0.0, 2.0)
	else:
		_glow_intensity = float(Ledger.cycle_next_value(_glow_intensity, Ledger.PATTERN_GLOW_LEVELS))
	_pulse_boost = 0.75
	_persist_state()
	_sync_synthesis_shader()
	_refresh_status()
	return get_diagnostics()


func reload_pattern_presets() -> Dictionary:
	Ledger.load_pattern_presets(true)
	_sync_synthesis_shader()
	_refresh_status()
	return get_diagnostics()


func step_expression_layer() -> Dictionary:
	_expression_level = 1 if _expression_level >= Ledger.EXPRESSION_LAYERS.size() else (_expression_level + 1)
	_persist_state()
	_sync_study_bays()
	_refresh_status()
	return get_diagnostics()


func export_study_world() -> Dictionary:
	_persist_state()
	var res := Ledger.export_study_room_world({
		"assembled_at_floor": _floor_index,
		"pattern_config": _current_pattern_state_dict(),
		"synthesis_mode": _synthesis_mode,
	})
	_last_export_bytes = int(res.get("bytes", 0))
	_pulse_boost = 1.2
	_refresh_status()
	return res


func get_diagnostics() -> Dictionary:
	var env_d: Dictionary = _envelope.call("get_diagnostics") if is_instance_valid(_envelope) else {}
	return {
		"floor_index": _floor_index,
		"synthesis_mode": _synthesis_mode,
		"full_floor_pattern": _arch_pattern,
		"pattern_accent_scheme": _accent_scheme,
		"ceiling_frame_style": _ceiling_style,
		"ceiling_coffer_count": int(env_d.get("ceiling_coffer_count", 0)),
		"column_skins_count": int(env_d.get("column_skins_count", 0)),
		"arch_portals_enabled": _arches_enabled,
		"arch_portal_count": int(env_d.get("arch_portal_count", 0)),
		"envelope_3d": env_d,
		"pattern_scale_m": _pattern_scale_m,
		"pattern_nested_depth": _nested_depth,
		"pattern_glow_intensity": _glow_intensity,
		"available_palettes": Ledger.available_pattern_names(),
		"available_accents": Ledger.available_accent_schemes(),
		"expression_level": _expression_level,
		"synced_study_bays": _synced_study_bays,
		"last_export_bytes": _last_export_bytes,
		"study_world_exists": FileAccess.file_exists(Ledger.STUDY_WORLD_PATH),
		"calm_sanctuary_plinths": 2,
		"pointer_buttons": _button_count,
		"supply_connected": _supply_connected,
		"synthesis_floor_shader": _floor_shader_mat != null,
	}
