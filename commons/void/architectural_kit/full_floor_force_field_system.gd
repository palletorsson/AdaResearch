extends Node3D
## Stage 7/7 Building-Integrated Full-Floor Kinetic Vector Force Field System (F048 Vectors_Act1_WhatAVectorIs)
##
## Turns the entire 42x18m Void Tower deck into a REAL physical vector intensity field for the player
## (Desktop via `ada_museum_carry`, VR via `ForceFieldFloorXRProvider`, and dropped RigidBody3D props)
## while isolating TWO reachable Raised Brutalist Concrete Sanctuary Plinths strictly OUTSIDE the force field:
##   1. Spawn-Side Reachable Force Steering Plinth at (-8.5, +6.2) — ~2.5 m from floor spawn (-6.0, +4.5),
##      raised +0.16 m on smooth 16-degree walkable ramps with zero-force calm concrete deck, rotating 3D
##      compass arrow, waist-high steering console overlooking the whole 42x18m deck, and live telemetry.
##   2. West Master Stage 7/7 Floor-to-Ceiling Brutalist Control Pier at (-19.0, -1.0) — also elevated onto
##      its own +0.16 m calm zero-force concrete sanctuary plinth with beveled walk-up ramps and full
##      mode/direction/gain/jump/tile controls synced live with the Spawn-Side Steering Plinth.
##
## Both calm plinths stay at 0.00 m/s^2 so the visitor can step up, stand completely still, rotate the
## floor force across 360 degrees (8 compass headings, 45-degree steps), invert (-F/+F), or switch
## vector laws (LAMINAR FLOW, VORTEX SHAFTS, RADIAL PULSE, JUMP CONVERGE), then step back onto the
## tiled deck to ride the new physical force!

const Ledger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")
const Geo := preload("res://commons/void/architectural_kit/arch_geometry.gd")
const PointerButton := preload("res://commons/interactables/interactable_area_button_pointer.gd")
const HardwareSupply := preload("res://commons/void/hardware_supply.gd")
const TileForceShader := preload("res://commons/void/architectural_kit/floor_tile_force_field.gdshader")
const XR_FLOOR_PROVIDER_PATH := "res://commons/void/architectural_kit/force_field_floor_xr_provider.gd"
const Envelope3D := preload("res://commons/void/architectural_kit/architectural_3d_envelope.gd")

const FIELD_MODES: Array[String] = ["LAMINAR_EAST", "VORTEX_SHAFTS", "RADIAL_PULSE", "JUMP_CONVERGE"]
const COMPASS_NAMES: Array[String] = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const ORIGIN_SHIFT_M := 1.0

# Physical player carry speeds (m/s) — player walk speed in player_rules.gd is 3.0 m/s:
#   1.0x -> 2.25 m/s (strong, immediate real drift; still fightable upstream at 0.75 m/s)
#   2.0x -> 3.85 m/s (intense river surge; tack along perimeter or surf vortex onto calm plinths)
const BASE_FIELD_SPEED_MPS := 2.25
const SURGE_FIELD_SPEED_MPS := 3.85

# Raised Calm Sanctuary Plinth dimensions (floor-local space of F048!)
const PLINTH_H := 0.16
const RAMP_RUN := 0.56
const SPAWN_PLINTH_CENTER := Vector2(-8.5, 6.2)
const SPAWN_PLINTH_HALF := Vector2(1.80, 1.40) # 3.60m x 2.80m calm deck -> x [-10.3,-6.7], z [4.8,7.6]
const WEST_PLINTH_LOCAL_CENTER := Vector2(0.32, 0.72) # clear of [-16.5, 2.4] vector_translation_demo handles
const WEST_PLINTH_LOCAL_HALF := Vector2(1.88, 1.32) # 3.76m wide x 2.64m deep calm concrete sanctuary deck

var _floor_index := 48
var _built := false
var _deck_root: Node3D = null
var _floor_mesh_mi: MeshInstance3D = null
var _floor_shader_mat: ShaderMaterial = null
var _envelope: Node3D = null
var _grounded_root: Node3D = null
var _spawn_plinth_root: Node3D = null

var _arch_pattern := "SERGELS_CHROMATIC"
var _tile_period_m := 4.0
var _rotated_90 := false
var _field_mode := "LAMINAR_EAST"
var _field_angle_deg := 0.0
var _visual_heading_deg := 0.0
var _field_strength := 1.0
var _field_invert := false
var _drift_enabled := true
var _launch_speed := 9.8

var _compass_needles: Array[Node3D] = []
var _sanctuary_trim_mats: Array[StandardMaterial3D] = []
var _mode_bezels: Dictionary = {} # mkey -> Array[MeshInstance3D]
var _status_labels: Array[Label3D] = []
var _spec_labels: Array[Label3D] = []
var _player_zone_labels: Array[Label3D] = []
var _strength_lbls: Array[Label3D] = []
var _jump_lbls: Array[Label3D] = []
var _drift_lbls: Array[Label3D] = []
var _invert_lbls: Array[Label3D] = []
var _heading_lbls: Array[Label3D] = []

var _time := 0.0
var _pulse_boost := 0.0
var _step_cooldown := 0.0
var _grounded_count := 0
var _button_count := 0
var _supply_connected := false
var _player_zone_state := "OFF_DECK"
var _last_applied_speed := 0.0
var _carried_hvel: Dictionary = {}
var _node_added_connected := false


func apply_grid_config(config: Dictionary) -> void:
	if config.has("floor_index"):
		_floor_index = int(config["floor_index"])
	if config.has("default_field_mode"):
		var m := str(config["default_field_mode"])
		if m in FIELD_MODES:
			_field_mode = m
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
	_grounded_root = null
	_spawn_plinth_root = null
	_compass_needles.clear()
	_sanctuary_trim_mats.clear()
	_mode_bezels.clear()
	_status_labels.clear()
	_spec_labels.clear()
	_player_zone_labels.clear()
	_strength_lbls.clear()
	_jump_lbls.clear()
	_drift_lbls.clear()
	_invert_lbls.clear()
	_heading_lbls.clear()
	_grounded_count = 0
	_button_count = 0
	_supply_connected = false

	var ctx := _find_content_and_building_floor()
	var st := Ledger.state_for_floor(_floor_index)
	_arch_pattern = str(st.get("full_floor_pattern", "SERGELS_CHROMATIC"))
	if not (_arch_pattern in Ledger.available_pattern_names()):
		_arch_pattern = "SERGELS_CHROMATIC"
	_tile_period_m = float(st.get("full_floor_period_m", 4.0))
	if not (_tile_period_m == 2.0 or _tile_period_m == 4.0):
		_tile_period_m = 4.0
	_rotated_90 = bool(st.get("full_floor_rotated_90", false))
	_field_mode = str(st.get("force_field_mode", _field_mode))
	if not (_field_mode in FIELD_MODES):
		_field_mode = "LAMINAR_EAST"
	_field_angle_deg = fposmod(float(st.get("force_field_angle_deg", 0.0)), 360.0)
	_field_strength = clampf(float(st.get("force_field_strength", 1.0)), 0.0, 2.0)
	_field_invert = bool(st.get("force_field_invert", false))
	_visual_heading_deg = effective_heading_deg()
	_launch_speed = clampf(float(st.get("force_launch_speed", 9.8)), 7.5, 14.5)

	var host_floor: Node3D = ctx.get("floor_node", null)
	_deck_root = Node3D.new()
	_deck_root.name = "FullFloorForceFieldDeck"
	if host_floor != null:
		host_floor.add_child(_deck_root)
	else:
		add_child(_deck_root)

	# 1. Inherited GCD-locked 42x18m shaft-cut pavement where EVERY floor tile IS the live force pointer!
	#    Zero floating 3D arrows or bolted-on pucks: the architectural pavement itself pivots & pulses.
	_build_full_floor_pavement(0.018)

	# 1B. Full 3D Architectural Envelope (14 illuminated ceiling coffers, 12 real column skins, beam coves, pointed arches!)
	_envelope = Envelope3D.new()
	_envelope.name = "Force3DEnvelope"
	_deck_root.add_child(_envelope)
	_envelope.setup(_floor_index, ctx.get("spec", {}), st)

	# 2A. Reachable Spawn-Side Calm Concrete Control Plinth (-8.5, +6.2) — OUTSIDE the force field!
	_build_spawn_steering_plinth()

	# 2B. Stage 7/7 West Floor-to-Ceiling Brutalist Force Control Pier on its own Calm Concrete Sanctuary Plinth!
	_build_integrated_force_pier()

	# 3. Automatic AABB-centered concrete grounding for legacy floating exhibits on F048
	call_deferred("_ground_floating_force_exhibits")
	var content_floor: Node3D = ctx.get("content_floor", null)
	if content_floor != null and content_floor.get_parent() != null and content_floor.get_parent().has_signal("artifact_built"):
		var fc := content_floor.get_parent()
		if not fc.is_connected("artifact_built", Callable(self, "_on_floor_artifact_built")):
			fc.connect("artifact_built", Callable(self, "_on_floor_artifact_built"))

	_sync_floor_tile_shader()
	_update_compass_needles()
	_persist_state()
	_refresh_status()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_time += dt
	if _pulse_boost > 0.0:
		_pulse_boost = maxf(0.0, _pulse_boost - dt * 1.4)
	if _step_cooldown > 0.0:
		_step_cooldown = maxf(0.0, _step_cooldown - dt)
	var target_rad := deg_to_rad(effective_heading_deg())
	var cur_rad := deg_to_rad(_visual_heading_deg)
	_visual_heading_deg = fposmod(rad_to_deg(lerp_angle(cur_rad, target_rad, clampf(dt * 12.0, 0.0, 1.0))), 360.0)
	_sync_floor_tile_shader()
	_update_compass_needles()
	_update_player_telemetry()


func _physics_process(delta: float) -> void:
	# Push unfrozen RigidBody3D props sitting on the active force deck (strictly outside calm plinths!)
	if not _drift_enabled or _field_strength <= 0.05 or not is_instance_valid(_deck_root):
		return
	var content_floor := get_parent()
	if content_floor == null:
		return
	for n in content_floor.find_children("*", "RigidBody3D", true, false):
		var rb := n as RigidBody3D
		if rb == null or rb.freeze:
			continue
		if not _point_inside(rb.global_position):
			continue
		var fvel := sample_world_field_velocity(rb.global_position)
		rb.linear_velocity.x = lerpf(rb.linear_velocity.x, fvel.x * 1.15, clampf(3.2 * delta, 0.0, 1.0))
		rb.linear_velocity.z = lerpf(rb.linear_velocity.z, fvel.z * 1.15, clampf(3.2 * delta, 0.0, 1.0))


# --- Sanctuary Plinth Isolation & Real Player Carry Contract -----------------

func _west_plinth_floor_bounds() -> Dictionary:
	# Transform West Master Pier sanctuary deck bounds into _deck_root floor-local XZ
	if not is_instance_valid(_deck_root):
		return {"min_x": -20.1, "max_x": -16.4, "min_z": -3.25, "max_z": 1.25}
	var corners: Array[Vector3] = [
		Vector3(WEST_PLINTH_LOCAL_CENTER.x - WEST_PLINTH_LOCAL_HALF.x, 0.0, WEST_PLINTH_LOCAL_CENTER.y - WEST_PLINTH_LOCAL_HALF.y),
		Vector3(WEST_PLINTH_LOCAL_CENTER.x + WEST_PLINTH_LOCAL_HALF.x, 0.0, WEST_PLINTH_LOCAL_CENTER.y - WEST_PLINTH_LOCAL_HALF.y),
		Vector3(WEST_PLINTH_LOCAL_CENTER.x - WEST_PLINTH_LOCAL_HALF.x, 0.0, WEST_PLINTH_LOCAL_CENTER.y + WEST_PLINTH_LOCAL_HALF.y),
		Vector3(WEST_PLINTH_LOCAL_CENTER.x + WEST_PLINTH_LOCAL_HALF.x, 0.0, WEST_PLINTH_LOCAL_CENTER.y + WEST_PLINTH_LOCAL_HALF.y),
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
	return {"min_x": min_x - 0.15, "max_x": max_x + 0.15, "min_z": min_z - 0.15, "max_z": max_z + 0.15}


func classify_floor_point(world_pos: Vector3) -> String:
	if not is_instance_valid(_deck_root):
		return "OFF_DECK"
	var lp := _deck_root.to_local(world_pos)
	if lp.y < -0.25 or lp.y > 2.35:
		return "OFF_DECK"
	if absf(lp.x) > 20.6 or absf(lp.z) > 8.75:
		return "OFF_DECK"
	# Shaft A & Shaft B openings — never pull a player sideways while dropping down a shaft
	if absf(lp.z) < 3.05 and ((lp.x > -13.05 and lp.x < -6.95) or (lp.x > 6.95 and lp.x < 13.05)):
		return "SHAFT_OPENING"
	# Sanctuary Plinth A: Spawn-side reachable concrete steering plinth
	var margin := 0.14
	if absf(lp.x - SPAWN_PLINTH_CENTER.x) <= SPAWN_PLINTH_HALF.x + margin \
			and absf(lp.z - SPAWN_PLINTH_CENTER.y) <= SPAWN_PLINTH_HALF.y + margin:
		return "CALM_PLINTH_SPAWN"
	# Sanctuary Plinth B: West Master Pier raised concrete sanctuary deck
	var wb := _west_plinth_floor_bounds()
	if lp.x >= float(wb["min_x"]) and lp.x <= float(wb["max_x"]) \
			and lp.z >= float(wb["min_z"]) and lp.z <= float(wb["max_z"]):
		return "CALM_PLINTH_WEST"
	return "ACTIVE_FIELD"


func is_on_calm_plinth(world_pos: Vector3) -> bool:
	var zone := classify_floor_point(world_pos)
	return zone == "CALM_PLINTH_SPAWN" or zone == "CALM_PLINTH_WEST"


## Contract for `ada_museum_carry` (walker.gd) and `ForceFieldFloorXRProvider` (VR).
## Returns true ONLY on the active tiled force floor; returns FALSE on BOTH calm control plinths!
func _point_inside(world_pos: Vector3) -> bool:
	if not _drift_enabled or _field_strength <= 0.05 or not is_instance_valid(_deck_root):
		return false
	return classify_floor_point(world_pos) == "ACTIVE_FIELD"


func _field_speed_mps() -> float:
	if not _drift_enabled or _field_strength <= 0.05:
		return 0.0
	if _field_strength <= 1.05:
		return BASE_FIELD_SPEED_MPS * _field_strength
	return lerpf(BASE_FIELD_SPEED_MPS, SURGE_FIELD_SPEED_MPS, clampf(_field_strength - 1.0, 0.0, 1.0))


func sample_world_field_velocity(world_pos: Vector3) -> Vector3:
	if not _point_inside(world_pos):
		return Vector3.ZERO
	var lp := _deck_root.to_local(world_pos)
	var fv := sample_field(Vector2(lp.x, lp.z))
	var spd := _field_speed_mps()
	# Slight perimeter edge softening along the extreme North/South kerb (|z| > 7.95 m)
	# so even at 2.0x Surge a visitor can always tack along the rim to reach a calm control plinth.
	var rim_scale := 0.55 if absf(lp.z) > 7.95 else 1.0
	var local_v := Vector3(fv.x, 0.0, fv.y) * spd * rim_scale
	return _deck_root.global_transform.basis * local_v


func carry_velocity(body: CharacterBody3D, delta: float, incoming: Vector3) -> Vector3:
	if not _point_inside(body.global_position):
		return incoming
	var fvel := sample_world_field_velocity(body.global_position)
	var body_scale: float = float(body.get_meta("ada_body_scale", 1.0))
	var player_drive := Vector3.ZERO
	if body.has_method("movement_input"):
		var axes: Vector2 = body.call("movement_input")
		player_drive = body.basis * Vector3(axes.x, 0.0, axes.y).limit_length() * (3.0 * body_scale)
	# Retain post-slide horizontal velocity across frames (identical to force_field_zone.gd)
	# so walker.gd's 30/s ground traction cannot wash out real upstream force resistance!
	var id := body.get_instance_id()
	var prev_h: Vector3 = _carried_hvel.get(id, Vector3(incoming.x, 0.0, incoming.z))
	var target_h := Vector3(player_drive.x + fvel.x, 0.0, player_drive.z + fvel.z)
	var accel_rate := 10.0 if player_drive.length() > 0.1 else 4.8
	var next_h := prev_h.lerp(target_h, clampf(accel_rate * delta, 0.0, 1.0))
	_last_applied_speed = fvel.length()
	return Vector3(next_h.x, incoming.y, next_h.z)


func record_carry(body: CharacterBody3D) -> void:
	_carried_hvel[body.get_instance_id()] = Vector3(body.velocity.x, 0.0, body.velocity.z)


func release_carry(body: CharacterBody3D) -> void:
	_carried_hvel.erase(body.get_instance_id())


# --- Vector Field Math F(x, z) with Full 360-Degree Compass Steering ---------

func effective_heading_deg() -> float:
	return fposmod(_field_angle_deg + (180.0 if _field_invert else 0.0), 360.0)


func heading_compass_label() -> String:
	var h := effective_heading_deg()
	var idx := int(round(h / 45.0)) % 8
	return "%s (%d°)" % [COMPASS_NAMES[idx], int(round(h))]


func sample_field(p: Vector2) -> Vector2:
	var rad := deg_to_rad(_field_angle_deg)
	var ca := cos(rad)
	var sa := sin(rad)
	var v := Vector2.RIGHT
	match _field_mode:
		"LAMINAR_EAST":
			# Uniform 360-degree steerable directional stream across the full 42x18m deck!
			var dir := Vector2(ca, sa)
			var perp := Vector2(-sa, ca)
			var along := p.dot(dir)
			var gentle_wave := 0.16 * sin(along * 0.28 - _time * 2.4)
			v = (dir + perp * gentle_wave).normalized()
		"VORTEX_SHAFTS":
			# Twin counter-rotating topological curl vortices centered on Shaft A (-10, 0) & Shaft B (+10, 0)
			# Rotating _field_angle_deg spirals or reverses the twin vortices!
			var da := p - Vector2(-10.0, 0.0)
			var db := p - Vector2(10.0, 0.0)
			var ra := maxf(2.2, da.length())
			var rb := maxf(2.2, db.length())
			var curl_a := Vector2(-da.y, da.x) / (ra * ra) * 14.0
			var curl_b := Vector2(db.y, -db.x) / (rb * rb) * 14.0
			var base := curl_a + curl_b
			v = Vector2(base.x * ca - base.y * sa, base.x * sa + base.y * ca)
			if v.length() > 0.001:
				v = v.normalized() * clampf(v.length(), 0.55, 1.28)
		"RADIAL_PULSE":
			# Radial gradient from world center (0, 0), spiral-rotated by compass angle
			var r := p.length()
			var dir_r := p / maxf(0.5, r)
			var rot_r := Vector2(dir_r.x * ca - dir_r.y * sa, dir_r.x * sa + dir_r.y * ca)
			var pulse := 0.78 + 0.34 * sin(r * 0.65 - _time * 3.0)
			v = rot_r * pulse
		"JUMP_CONVERGE":
			# Convergent funnel curving every floor vector straight into F048's East Force Jump Pad (+17, +0.95)
			var target := Vector2(17.0, 0.95)
			var d := target - p
			var dn := d.normalized()
			var deflect := sin(rad) * 0.35
			v = (dn + Vector2(-dn.y, dn.x) * deflect).normalized() * (0.90 + 0.28 * clampf(1.0 - d.length() / 36.0, 0.0, 1.0))
	if _field_invert:
		v = -v
	return v


# --- 1. Inherited GCD-Locked 42x18m Floor Pavement ---------------------------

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
	_floor_shader_mat.shader = TileForceShader
	_apply_tile_palette_to_shader()
	_sync_floor_tile_shader()

	_floor_mesh_mi = MeshInstance3D.new()
	_floor_mesh_mi.name = "ForceFieldGCDFloor"
	_floor_mesh_mi.mesh = st.commit()
	_floor_mesh_mi.material_override = _floor_shader_mat
	_deck_root.add_child(_floor_mesh_mi)


func _apply_tile_palette_to_shader() -> void:
	if _floor_shader_mat == null:
		return
	var st := Ledger.state_for_floor(_floor_index)
	st["full_floor_pattern"] = _arch_pattern
	Ledger.apply_pattern_config_to_shader(_floor_shader_mat, st)
	if is_instance_valid(_envelope):
		_envelope.apply_state(st)


func _on_tower_pattern_config_changed(st: Dictionary) -> void:
	if not is_inside_tree():
		return
	var eff := Ledger.state_for_floor(_floor_index)
	var next_pat := str(eff.get("full_floor_pattern", st.get("full_floor_pattern", _arch_pattern)))
	if not next_pat.is_empty():
		_arch_pattern = next_pat
	_apply_tile_palette_to_shader()
	if is_instance_valid(_envelope):
		_envelope.apply_state(eff)
	_refresh_status()


func _sync_floor_tile_shader() -> void:
	if _floor_shader_mat == null:
		return
	var mode_id := 0
	match _field_mode:
		"LAMINAR_EAST": mode_id = 0
		"VORTEX_SHAFTS": mode_id = 1
		"RADIAL_PULSE": mode_id = 2
		"JUMP_CONVERGE": mode_id = 3
	_floor_shader_mat.set_shader_parameter("field_mode", mode_id)
	_floor_shader_mat.set_shader_parameter("field_angle_rad", deg_to_rad(_visual_heading_deg))
	_floor_shader_mat.set_shader_parameter("field_invert_sign", -1.0 if _field_invert else 1.0)
	_floor_shader_mat.set_shader_parameter("field_strength", _field_strength)
	_floor_shader_mat.set_shader_parameter("drift_active", 1.0 if _drift_enabled else 0.0)
	_floor_shader_mat.set_shader_parameter("pulse_boost", _pulse_boost)


func _update_compass_needles() -> void:
	# Point every 3D compass arrow toward the exact world force heading!
	var world_rad := deg_to_rad(effective_heading_deg())
	var world_dir := Vector3(cos(world_rad), 0.0, sin(world_rad))
	for needle in _compass_needles:
		if not is_instance_valid(needle):
			continue
		var parent_n := needle.get_parent() as Node3D
		if parent_n == null:
			continue
		var local_dir := parent_n.global_transform.basis.inverse() * world_dir
		needle.rotation.y = atan2(local_dir.x, local_dir.z)


func _update_player_telemetry() -> void:
	var zone := "OFF_DECK"
	var spd := 0.0
	var bodies := get_tree().get_nodes_in_group("player_body")
	for b in bodies:
		if b is Node3D:
			zone = classify_floor_point((b as Node3D).global_position)
			if zone == "ACTIVE_FIELD":
				spd = sample_world_field_velocity((b as Node3D).global_position).length()
			break
	if zone == _player_zone_state and absf(spd - _last_applied_speed) < 0.08:
		return
	_player_zone_state = zone
	_last_applied_speed = spd
	var on_plinth := (zone == "CALM_PLINTH_SPAWN" or zone == "CALM_PLINTH_WEST")
	var txt := ""
	var col := Color(0.95, 0.90, 0.72)
	if on_plinth:
		txt = "STATUS: ON CALM PLINTH (0.0 m/s²) · SAFE TO STEER · STEP OFF TO RIDE FIELD"
		col = Color(0.62, 1.0, 0.76)
	elif zone == "ACTIVE_FIELD":
		txt = "STATUS: PLAYER IN ACTIVE FORCE FIELD (%.2f m/s %s) · WALK UP PLINTH TO STEER" % [spd, heading_compass_label()]
		col = Color(1.0, 0.56, 0.76)
	else:
		txt = "STATUS: CALM ZERO-FORCE PLINTH READY · REAL FLOOR FORCE %.2f m/s (%s)" % [_field_speed_mps(), heading_compass_label()]
		col = Color(0.96, 0.92, 0.78)
	for lb in _player_zone_labels:
		if is_instance_valid(lb):
			lb.text = txt
			lb.modulate = col
	for mat in _sanctuary_trim_mats:
		if is_instance_valid(mat):
			mat.emission = Color(0.55, 1.0, 0.76) if on_plinth else Color(1.0, 0.92, 0.72)
			mat.emission_energy_multiplier = 2.4 if on_plinth else 1.55


# --- Shared Walkable Sanctuary Plinth & Ramp Geometry Helpers ----------------

func _build_ramp_wedge(parent: Node3D, title: String, pos: Vector3, yaw_deg: float, width: float, run: float, height: float, mat: Material) -> Node3D:
	## Smooth walkable concrete wedge rising from local +Z (y=0) up to local Z=0 (y=height).
	var root := Node3D.new()
	root.name = title
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var hw := width * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Top sloped face: from (-hw, height, 0) & (+hw, height, 0) down to (-hw, 0, run) & (+hw, 0, run)
	var tl := Vector3(-hw, height, 0.0)
	var tr := Vector3(hw, height, 0.0)
	var br := Vector3(hw, 0.0, run)
	var bl := Vector3(-hw, 0.0, run)
	var bkl := Vector3(-hw, 0.0, 0.0)
	var bkr := Vector3(hw, 0.0, 0.0)

	# Helper to add CW-facing triangles
	var add_tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var n := (c - a).cross(b - a).normalized()
		st.set_normal(n)
		st.set_uv(Vector2(a.x, a.z)); st.add_vertex(a)
		st.set_uv(Vector2(b.x, b.z)); st.add_vertex(b)
		st.set_uv(Vector2(c.x, c.z)); st.add_vertex(c)

	# Sloped top face (+Y/+Z normal)
	add_tri.call(tl, tr, br)
	add_tri.call(tl, br, bl)
	# Back vertical face (-Z normal)
	add_tri.call(tr, tl, bkl)
	add_tri.call(tr, bkl, bkr)
	# Left triangular cheek (-X normal)
	add_tri.call(tl, bl, bkl)
	# Right triangular cheek (+X normal)
	add_tri.call(tr, bkr, br)

	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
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
	## Cast-concrete calm zero-force sanctuary island raised PLINTH_H (0.16 m) above the tiled force floor,
	## complete with smooth 16-deg walkable concrete ramps, steel kerbing, corner bollards, and glowing
	## calm-zone threshold trim!
	var island := Node3D.new()
	island.name = title
	island.position = at
	parent.add_child(island)

	var calm_concrete := Ledger.brutalist_concrete_material(Color(0.88, 0.87, 0.84))
	var ramp_concrete := Ledger.brutalist_concrete_material(Color(0.76, 0.75, 0.72))
	var steel := Ledger.dark_steel_material()
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(1.0, 0.94, 0.78)
	trim_mat.emission_enabled = true
	trim_mat.emission = Color(1.0, 0.92, 0.72)
	trim_mat.emission_energy_multiplier = 1.55
	trim_mat.roughness = 0.25
	_sanctuary_trim_mats.append(trim_mat)

	var hw := width * 0.5
	var hd := depth * 0.5

	# Main monolithic calm concrete deck (un-tiled architectural concrete -> unmistakable calm refuge!)
	Geo.build_box(island, "CalmConcreteDeck", Vector3(0.0, PLINTH_H * 0.5, 0.0), Vector3(width, PLINTH_H, depth), calm_concrete, true)
	# Steel perimeter kerbing + luminous calm threshold border flush around the top edge
	Geo.build_box(island, "KerbN", Vector3(0.0, PLINTH_H - 0.012, -hd + 0.045), Vector3(width, 0.032, 0.09), steel, false)
	Geo.build_box(island, "KerbS", Vector3(0.0, PLINTH_H - 0.012,  hd - 0.045), Vector3(width, 0.032, 0.09), steel, false)
	Geo.build_box(island, "KerbW", Vector3(-hw + 0.045, PLINTH_H - 0.012, 0.0), Vector3(0.09, 0.032, depth), steel, false)
	Geo.build_box(island, "KerbE", Vector3( hw - 0.045, PLINTH_H - 0.012, 0.0), Vector3(0.09, 0.032, depth), steel, false)

	Geo.build_box(island, "CalmStripN", Vector3(0.0, PLINTH_H + 0.008, -hd + 0.11), Vector3(width - 0.22, 0.014, 0.045), trim_mat, false)
	Geo.build_box(island, "CalmStripS", Vector3(0.0, PLINTH_H + 0.008,  hd - 0.11), Vector3(width - 0.22, 0.014, 0.045), trim_mat, false)
	Geo.build_box(island, "CalmStripW", Vector3(-hw + 0.11, PLINTH_H + 0.008, 0.0), Vector3(0.045, 0.014, depth - 0.22), trim_mat, false)
	Geo.build_box(island, "CalmStripE", Vector3( hw - 0.11, PLINTH_H + 0.008, 0.0), Vector3(0.045, 0.014, depth - 0.22), trim_mat, false)

	# 4 low architectural brutalist corner bollards with calm cap beacons
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bx: float = sx * (hw - 0.14)
			var bz: float = sz * (hd - 0.14)
			Geo.build_box(island, "Bollard_%d_%d" % [int(sx), int(sz)], Vector3(bx, PLINTH_H + 0.26, bz), Vector3(0.16, 0.52, 0.16), steel, true)
			Geo.build_box(island, "BollardBeacon_%d_%d" % [int(sx), int(sz)], Vector3(bx, PLINTH_H + 0.535, bz), Vector3(0.12, 0.035, 0.12), trim_mat, false)

	# Smooth walkable 16-degree cast-concrete ramps on every open side!
	if open_south:
		_build_ramp_wedge(island, "RampSouth", Vector3(0.0, 0.0, hd), 0.0, width - 0.36, RAMP_RUN, PLINTH_H, ramp_concrete)
	if open_north:
		_build_ramp_wedge(island, "RampNorth", Vector3(0.0, 0.0, -hd), 180.0, width - 0.36, RAMP_RUN, PLINTH_H, ramp_concrete)
	if open_east:
		_build_ramp_wedge(island, "RampEast", Vector3(hw, 0.0, 0.0), 90.0, depth - 0.36, RAMP_RUN, PLINTH_H, ramp_concrete)
	if open_west:
		_build_ramp_wedge(island, "RampWest", Vector3(-hw, 0.0, 0.0), -90.0, depth - 0.36, RAMP_RUN, PLINTH_H, ramp_concrete)

	return island


func _build_3d_compass_rose(parent: Node3D, at: Vector3, scale_factor: float = 1.0) -> Node3D:
	## Rotating 3D architectural compass indicator mounted on each control plinth so the visitor
	## sees the exact world direction of the floor force before stepping off the calm island!
	var root := Node3D.new()
	root.name = "LiveCompassRose"
	root.position = at
	root.scale = Vector3.ONE * scale_factor
	parent.add_child(root)

	var steel := Ledger.dark_steel_material()
	var pink := Ledger.ada_pink_glow_material(2.5)
	var cyan := StandardMaterial3D.new()
	cyan.albedo_color = Color(0.24, 0.88, 0.96)
	cyan.emission_enabled = true
	cyan.emission = Color(0.24, 0.88, 0.96)
	cyan.emission_energy_multiplier = 1.9
	cyan.roughness = 0.25

	# Dark-steel compass dish + raised cardinal ticks (N / E / S / W)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.34
	cyl.bottom_radius = 0.36
	cyl.height = 0.045
	cyl.radial_segments = 24
	disc.mesh = cyl
	disc.material_override = steel
	root.add_child(disc)

	for ci in range(8):
		var a := float(ci) * PI * 0.25
		var r := 0.295
		var tick_sz := Vector3(0.025, 0.024, 0.065) if (ci % 2 == 0) else Vector3(0.018, 0.018, 0.038)
		var tick := Geo.build_box(root, "Tick_%d" % ci, Vector3(cos(a) * r, 0.032, sin(a) * r), tick_sz, cyan if (ci % 2 == 0) else steel, false)
		tick.rotation.y = -a + PI * 0.5

	# Rotating 3D pointer arrow (+Z local points toward active world force direction!)
	var needle := Node3D.new()
	needle.name = "CompassNeedlePivot"
	needle.position = Vector3(0.0, 0.075, 0.0)
	root.add_child(needle)

	Geo.build_box(needle, "NeedleShaft", Vector3(0.0, 0.0, -0.02), Vector3(0.045, 0.032, 0.36), steel, false)
	var head := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.088
	cone.height = 0.20
	cone.radial_segments = 4
	head.mesh = cone
	head.material_override = pink
	head.position = Vector3(0.0, 0.0, 0.22)
	head.rotation_degrees.x = 90.0
	needle.add_child(head)

	var tail := Geo.build_box(needle, "NeedleTail", Vector3(0.0, 0.0, -0.22), Vector3(0.07, 0.028, 0.07), cyan, false)
	tail.rotation_degrees.y = 45.0

	_compass_needles.append(needle)
	return root


func _build_steering_desk_controls(desk: Node3D, include_tile_and_jump: bool) -> void:
	## Shared tactile desktop/VR PointerButton control deck used on BOTH calm plinths so every
	## control stays visually identical and 100% synced!
	var steel := Ledger.dark_steel_material()

	# Row 1: 4 Vector Field Mode Plates (+ optional 5th Inherited Floor Tile plate on West Master Pier)
	var mode_cards: Array[Array] = [
		["LAMINAR_EAST",  "LAMINAR ->", Color(0.24, 0.84, 0.94)],
		["VORTEX_SHAFTS", "VORTEX O",   Color(0.96, 0.25, 0.54)],
		["RADIAL_PULSE",  "RADIAL *",   Color(0.95, 0.65, 0.22)],
		["JUMP_CONVERGE", "CONVERGE",   Color(0.62, 0.38, 0.96)],
	]
	var x_min := -1.02 if include_tile_and_jump else -0.78
	var x_max := 0.51 if include_tile_and_jump else 0.78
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
		mlb.pixel_size = 0.00155
		mlb.font_size = 28
		mlb.outline_size = 4
		mlb.modulate = Color(0.98, 0.97, 0.94)
		desk.add_child(mlb)
		_attach_pointer_button(desk, cap_node, Vector3(bx, 0.035, -0.15), Vector3(0.42, 0.07, 0.30), func() -> void: set_field_mode(mkey))

	if include_tile_and_jump:
		var tbx := 1.02
		Geo.build_box(desk, "TileBezel", Vector3(tbx, 0.012, -0.15), Vector3(0.44, 0.026, 0.32), steel, false)
		var tpm := Ledger.full_floor_pavement_material(_arch_pattern, 2.0, false).duplicate() as StandardMaterial3D
		tpm.uv1_world_triplanar = false
		tpm.uv1_triplanar = true
		tpm.uv1_scale = Vector3(3.2, 3.2, 3.2)
		tpm.uv1_offset = Vector3(0.5, 0.5, 0.5)
		var tcap := Geo.build_box(desk, "TileSwatchBtn", Vector3(tbx, 0.030, -0.15), Vector3(0.38, 0.016, 0.26), tpm, false)
		var tlb := Label3D.new()
		tlb.text = "FLOOR TILE"
		tlb.position = Vector3(tbx, 0.044, 0.068)
		tlb.rotation_degrees.x = -90.0
		tlb.pixel_size = 0.00145
		tlb.font_size = 26
		tlb.outline_size = 4
		tlb.modulate = Color(0.98, 0.97, 0.94)
		desk.add_child(tlb)
		_attach_pointer_button(desk, tcap, Vector3(tbx, 0.035, -0.15), Vector3(0.42, 0.07, 0.30), func() -> void: cycle_inherited_floor())

	# Row 2: Direct 360-degree Direction Steering + Gain + Master Floor Force Toggle!
	var util_btns: Array[Array] = []
	if include_tile_and_jump:
		util_btns = [
			["TURN_CCW", "TURN -45°",   -1.08, Color(0.18, 0.58, 0.70), func() -> void: rotate_field_direction(-45.0)],
			["TURN_CW",  "TURN +45°",   -0.65, Color(0.18, 0.58, 0.70), func() -> void: rotate_field_direction(45.0)],
			["INVERT",   "DIR E (0°)",  -0.22, Color(0.76, 0.42, 0.16), func() -> void: toggle_invert()],
			["STRENGTH", "GAIN 1.0x",    0.22, Color(0.24, 0.27, 0.32), func() -> void: cycle_strength()],
			["JUMP",     "JUMP 9.8",     0.65, Color(0.24, 0.27, 0.32), func() -> void: cycle_jump_boost()],
			["DRIFT",    "FORCE ON",     1.08, Color(0.68, 0.18, 0.40), func() -> void: toggle_drift()],
		]
	else:
		util_btns = [
			["TURN_CCW", "TURN -45°",   -0.84, Color(0.18, 0.58, 0.70), func() -> void: rotate_field_direction(-45.0)],
			["TURN_CW",  "TURN +45°",   -0.42, Color(0.18, 0.58, 0.70), func() -> void: rotate_field_direction(45.0)],
			["INVERT",   "INVERT 180°",  0.00, Color(0.76, 0.42, 0.16), func() -> void: toggle_invert()],
			["STRENGTH", "GAIN 1.0x",    0.42, Color(0.24, 0.27, 0.32), func() -> void: cycle_strength()],
			["DRIFT",    "FORCE ON",     0.84, Color(0.68, 0.18, 0.40), func() -> void: toggle_drift()],
		]

	var btn_w := 0.38 if include_tile_and_jump else 0.37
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
		ulb.pixel_size = 0.00125
		ulb.font_size = 24
		ulb.outline_size = 4
		ulb.modulate = Color.WHITE
		bn.add_child(ulb)
		if ukey == "STRENGTH": _strength_lbls.append(ulb)
		elif ukey == "JUMP": _jump_lbls.append(ulb)
		elif ukey == "DRIFT": _drift_lbls.append(ulb)
		elif ukey == "INVERT": _invert_lbls.append(ulb)
		_attach_pointer_button(desk, bn, Vector3(ux, 0.032, 0.23), Vector3(btn_w + 0.03, 0.07, 0.17), cb)


# --- 3A. Reachable Spawn-Side Calm Concrete Steering Plinth (-8.5, +6.2) -----

func _build_spawn_steering_plinth() -> void:
	## Raised calm zero-force concrete island placed ~2.5 m from floor spawn (-6.0, +4.5).
	## The waist-high brutalist steering pedestal sits near the NORTH edge of the calm plinth
	## facing SOUTH (+Z), so the visitor steps up onto the calm concrete deck and stands looking
	## NORTH over the low console & rotating 3D compass straight across the entire 42x18m force field!
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.60, 0.59, 0.575))
	var steel := Ledger.dark_steel_material()
	var timber := Ledger.scaffold_timber_material()

	_spawn_plinth_root = _build_sanctuary_deck_island(
		_deck_root,
		"SpawnCalmSteeringPlinth",
		Vector3(SPAWN_PLINTH_CENTER.x, 0.0, SPAWN_PLINTH_CENTER.y),
		SPAWN_PLINTH_HALF.x * 2.0,
		SPAWN_PLINTH_HALF.y * 2.0,
		true, true, true, true
	)

	# Waist-high monolithic brutalist console pedestal along the North half (z = -0.82) facing South (+Z)
	# Low open profile (top y = 1.48m) preserves unobstructed sightlines across the entire vector deck!
	var pedestal := Node3D.new()
	pedestal.name = "SteeringConsolePedestal"
	pedestal.position = Vector3(0.0, PLINTH_H, -0.78)
	_spawn_plinth_root.add_child(pedestal)

	Geo.build_box(pedestal, "PedestalShoe", Vector3(0.0, 0.035, 0.0), Vector3(2.44, 0.07, 0.68), steel, true)
	Geo.build_box(pedestal, "PedestalBody", Vector3(0.0, 0.52, -0.04), Vector3(2.26, 0.96, 0.50), concrete, true)
	Geo.build_box(pedestal, "PedestalReveal", Vector3(0.0, 0.96, -0.04), Vector3(2.34, 0.08, 0.56), deep, false)

	# Angled open-sightline telemetry header above the desk (angled cleanly toward visitor, zero wall block!)
	var plaque_bg := StandardMaterial3D.new()
	plaque_bg.albedo_color = Color(0.065, 0.072, 0.088)
	plaque_bg.roughness = 0.90
	plaque_bg.metallic_specular = 0.06
	var header := Node3D.new()
	header.name = "TelemetryPlaque"
	header.position = Vector3(0.0, 1.32, -0.18)
	header.rotation_degrees.x = -14.0
	pedestal.add_child(header)
	Geo.build_box(header, "HeaderFrame", Vector3(0.0, 0.0, -0.025), Vector3(2.30, 0.44, 0.05), steel, false)
	Geo.build_box(header, "HeaderFace", Vector3(0.0, 0.0, 0.005), Vector3(2.22, 0.37, 0.012), plaque_bg, false)

	var st_lbl := Label3D.new()
	st_lbl.position = Vector3(0.0, 0.085, 0.018)
	st_lbl.pixel_size = 0.00145
	st_lbl.font_size = 28
	st_lbl.outline_size = 4
	st_lbl.modulate = Color(0.98, 0.97, 0.94)
	header.add_child(st_lbl)
	_status_labels.append(st_lbl)

	var sp_lbl := Label3D.new()
	sp_lbl.position = Vector3(0.0, -0.045, 0.018)
	sp_lbl.pixel_size = 0.00125
	sp_lbl.font_size = 24
	sp_lbl.outline_size = 4
	sp_lbl.modulate = Color(0.38, 0.92, 0.98)
	header.add_child(sp_lbl)
	_spec_labels.append(sp_lbl)

	var pz_lbl := Label3D.new()
	pz_lbl.position = Vector3(0.0, -0.135, 0.018)
	pz_lbl.pixel_size = 0.00118
	pz_lbl.font_size = 22
	pz_lbl.outline_size = 4
	pz_lbl.modulate = Color(0.62, 1.0, 0.76)
	header.add_child(pz_lbl)
	_player_zone_labels.append(pz_lbl)

	# Outward-facing matte dark-steel sign plate on the North back of the pedestal (high contrast from floor spawn!)
	Geo.build_box(pedestal, "NorthSignPlate", Vector3(0.0, 0.66, -0.305), Vector3(2.12, 0.44, 0.03), plaque_bg, false)
	Geo.build_box(pedestal, "NorthSignFrame", Vector3(0.0, 0.66, -0.292), Vector3(2.18, 0.50, 0.02), steel, false)
	var north_sign := Label3D.new()
	north_sign.text = "CALM FORCE PLINTH  ·  ZERO FORCE ZONE\nWALK UP RAMP TO STEER FLOOR DIRECTION"
	north_sign.position = Vector3(0.0, 0.66, -0.326)
	north_sign.rotation_degrees.y = 180.0
	north_sign.pixel_size = 0.00165
	north_sign.font_size = 28
	north_sign.outline_size = 4
	north_sign.modulate = Color(1.0, 0.95, 0.80)
	pedestal.add_child(north_sign)

	# Rotating 3D Luminous Compass Rose mounted cleanly on top of the right-hand pedestal turret!
	Geo.build_box(pedestal, "CompassTurret", Vector3(1.42, 0.56, -0.04), Vector3(0.46, 1.12, 0.46), deep, true)
	_build_3d_compass_rose(pedestal, Vector3(1.42, 1.16, -0.04), 0.95)
	var hlbl := Label3D.new()
	hlbl.text = "E (0°)"
	hlbl.position = Vector3(1.42, 0.94, 0.21)
	hlbl.pixel_size = 0.0016
	hlbl.font_size = 28
	hlbl.outline_size = 4
	hlbl.modulate = Color(1.0, 0.80, 0.90)
	pedestal.add_child(hlbl)
	_heading_lbls.append(hlbl)

	# Warm calm task light washing the steering desk
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.95, 0.55)
	lamp.light_color = Color(1.0, 0.95, 0.86)
	lamp.light_energy = 1.45
	lamp.omni_range = 4.6
	pedestal.add_child(lamp)

	# Cantilevered +32 deg tactile steering desk facing +Z (visitor stands on calm plinth looking North over desk!)
	var desk := Node3D.new()
	desk.name = "SpawnSteeringDesk"
	desk.position = Vector3(0.0, 0.98, 0.22)
	desk.rotation_degrees.x = 32.0
	pedestal.add_child(desk)
	Geo.build_box(desk, "DeskSlab", Vector3(0.0, -0.04, 0.0), Vector3(2.26, 0.08, 0.74), steel, true)
	Geo.build_box(desk, "TimberLip", Vector3(0.0, -0.015, 0.38), Vector3(2.26, 0.09, 0.05), timber, false)
	_build_steering_desk_controls(desk, false)

	# Calm architectural concrete standing mat (ZERO accidental foot-triggers while standing or walking onto the plinth!)
	Geo.build_box(_spawn_plinth_root, "CalmStandingInlay", Vector3(0.0, PLINTH_H + 0.006, 0.44), Vector3(2.38, 0.012, 0.86), deep, false)
	var deck_stencil := Label3D.new()
	deck_stencil.text = "ZERO-FORCE CALM CONCRETE PLINTH  ·  0.0 m/s²  ·  USE CONSOLE BUTTONS TO STEER FLOOR"
	deck_stencil.position = Vector3(0.0, PLINTH_H + 0.018, 0.44)
	deck_stencil.rotation_degrees.x = -90.0
	deck_stencil.pixel_size = 0.00145
	deck_stencil.font_size = 24
	deck_stencil.outline_size = 4
	deck_stencil.modulate = Color(0.96, 0.95, 0.90)
	_spawn_plinth_root.add_child(deck_stencil)


# --- 3B. Stage 7/7 West Floor-to-Ceiling Brutalist Force Control Pier --------

func _build_integrated_force_pier() -> void:
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.62, 0.61, 0.59))
	var steel := Ledger.dark_steel_material()
	var timber := Ledger.scaffold_timber_material()
	var pink := Ledger.ada_pink_glow_material(2.2)

	# Elevate the entire West Master Pier station onto its own +0.16 m Calm Zero-Force Concrete Sanctuary Plinth!
	_build_sanctuary_deck_island(
		self,
		"WestCalmSanctuaryPlinth",
		Vector3(WEST_PLINTH_LOCAL_CENTER.x, 0.0, WEST_PLINTH_LOCAL_CENTER.y),
		WEST_PLINTH_LOCAL_HALF.x * 2.0,
		WEST_PLINTH_LOCAL_HALF.y * 2.0,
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

	# Matte recessed dark-steel display bay (Stage 7/7!)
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

	# 7 glowing Ada-pink progression pills (1 FLR -> 7 FRC)
	var stage_names: Array[String] = ["1 FLR", "2 ROT", "3 PNL", "4 CEIL", "5 TMP", "6 CLTH", "7 FRC"]
	for si in range(7):
		var sx := lerpf(-1.08, 1.08, float(si) / 6.0)
		Geo.build_box(self, "StageLED_%d" % si, Vector3(sx, py + 2.67, -0.145), Vector3(0.31, 0.058, 0.02), pink, false)
		var slb := Label3D.new()
		slb.text = stage_names[si]
		slb.position = Vector3(sx, py + 2.54, -0.14)
		slb.pixel_size = 0.00145
		slb.font_size = 24
		slb.outline_size = 4
		slb.modulate = Color(1.0, 0.78, 0.88)
		add_child(slb)

	var st_lbl := Label3D.new()
	st_lbl.position = Vector3(0.0, py + 2.22, -0.145)
	st_lbl.pixel_size = 0.0020
	st_lbl.font_size = 30
	st_lbl.outline_size = 5
	st_lbl.modulate = Color(0.98, 0.97, 0.94)
	add_child(st_lbl)
	_status_labels.append(st_lbl)

	var sp_lbl := Label3D.new()
	sp_lbl.position = Vector3(0.0, py + 1.90, -0.145)
	sp_lbl.pixel_size = 0.00165
	sp_lbl.font_size = 25
	sp_lbl.outline_size = 4
	sp_lbl.modulate = Color(0.38, 0.92, 0.98)
	add_child(sp_lbl)
	_spec_labels.append(sp_lbl)

	var pz_lbl := Label3D.new()
	pz_lbl.position = Vector3(0.0, py + 1.72, -0.145)
	pz_lbl.pixel_size = 0.00145
	pz_lbl.font_size = 22
	pz_lbl.outline_size = 4
	pz_lbl.modulate = Color(0.62, 1.0, 0.76)
	add_child(pz_lbl)
	_player_zone_labels.append(pz_lbl)

	# Rotating 3D compass turret beside the West Pier desk
	Geo.build_box(self, "WestCompassTurret", Vector3(1.80, py + 0.56, 0.42), Vector3(0.42, 1.12, 0.42), deep, true)
	_build_3d_compass_rose(self, Vector3(1.80, py + 1.16, 0.42), 0.90)
	var wh_lbl := Label3D.new()
	wh_lbl.text = "E (0°)"
	wh_lbl.position = Vector3(1.80, py + 0.94, 0.65)
	wh_lbl.pixel_size = 0.0016
	wh_lbl.font_size = 28
	wh_lbl.outline_size = 4
	wh_lbl.modulate = Color(1.0, 0.80, 0.90)
	add_child(wh_lbl)
	_heading_lbls.append(wh_lbl)

	# Cantilevered +32 deg drafting desk facing East across the entire 42x18m vector field!
	var desk := Node3D.new()
	desk.name = "ForceDraftingDesk"
	desk.position = Vector3(0.0, py + 1.08, 0.24)
	desk.rotation_degrees.x = 32.0
	add_child(desk)
	Geo.build_box(desk, "DeskSlab", Vector3(0.0, -0.04, 0.0), Vector3(2.68, 0.08, 0.76), steel, true)
	Geo.build_box(desk, "TimberLip", Vector3(0.0, -0.015, 0.39), Vector3(2.68, 0.09, 0.05), timber, false)
	for sx in [-1.15, 1.15]:
		Geo.build_box(self, "DeskBracket_%d" % int(sx), Vector3(sx, py + 0.82, 0.24), Vector3(0.08, 0.36, 0.44), steel, false)
	_build_steering_desk_controls(desk, true)

	# Calm architectural concrete standing mat directly in front of the West Master Pier (zero accidental foot-triggers!)
	Geo.build_box(self, "WestCalmStandingInlay", Vector3(0.0, py + 0.006, 1.30), Vector3(2.54, 0.012, 0.84), deep, false)
	var west_stencil := Label3D.new()
	west_stencil.text = "CALM SANCTUARY PLINTH  ·  ZERO FORCE ZONE (0.0 m/s²)  ·  STEER FIELD FROM CONSOLE"
	west_stencil.position = Vector3(0.0, py + 0.018, 1.30)
	west_stencil.rotation_degrees.x = -90.0
	west_stencil.pixel_size = 0.00145
	west_stencil.font_size = 24
	west_stencil.outline_size = 4
	west_stencil.modulate = Color(0.96, 0.95, 0.90)
	add_child(west_stencil)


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
	lb.pixel_size = 0.00155
	lb.font_size = 25
	lb.modulate = Color.WHITE
	lb.outline_size = 5
	parent.add_child(lb)
	var area := Area3D.new()
	area.position = at + Vector3(0.0, 0.55, 0.0)
	area.collision_layer = 0
	area.collision_mask = 524288 | 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.76, 1.1, 0.58)
	cs.shape = bs
	area.add_child(cs)
	parent.add_child(area)
	area.body_entered.connect(func(b: Node) -> void:
		if b is CharacterBody3D and _step_cooldown <= 0.0:
			_step_cooldown = 0.40
			cb.call()
	)


# --- 4. Automatic AABB-Centered Concrete Grounding on F048 -------------------

func _on_floor_artifact_built(idx: int, _added: Array) -> void:
	if idx == _floor_index and is_inside_tree():
		call_deferred("_ground_floating_force_exhibits")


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


func _ground_floating_force_exhibits() -> void:
	var ctx := _find_content_and_building_floor()
	var content_floor: Node3D = ctx.get("content_floor", null)
	if content_floor == null or not is_instance_valid(_deck_root):
		return
	if is_instance_valid(_grounded_root):
		_grounded_root.queue_free()
	_grounded_root = Node3D.new()
	_grounded_root.name = "GroundedForceMounts"
	_deck_root.add_child(_grounded_root)
	_grounded_count = 0

	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.60, 0.59, 0.575))
	var steel := Ledger.dark_steel_material()

	for child in content_floor.get_children():
		if not (child is Node3D):
			continue
		var n3 := child as Node3D
		var cname := str(child.name).to_lower()
		if "force_field_" in cname or "arch_" in cname or "sequence-descent" in cname \
				or "wall_" in cname or "conduit" in cname or "supply" in cname or "socket_" in cname \
				or "timeline" in cname or "lessonscore" in cname or "plinth" in cname or "hanger" in cname:
			continue
		var aabb := _measure_floor_local_aabb(n3, content_floor)
		var center := aabb.get_center()
		var min_y := aabb.position.y
		if absf(center.z) < 3.15 and ((center.x > -13.15 and center.x < -6.85) or (center.x > 6.85 and center.x < 13.15)):
			continue
		if min_y > 0.28 and min_y < 2.45:
			var h := maxf(0.24, min_y + 0.01)
			var foot_w := clampf(minf(aabb.size.x, aabb.size.z) * 0.72, 0.64, 1.05)
			var mount := Node3D.new()
			mount.name = "Mount_%s" % child.name
			mount.position = Vector3(center.x, 0.0, center.z)
			mount.rotation.y = n3.rotation.y
			_grounded_root.add_child(mount)
			Geo.build_box(mount, "PlinthShoe", Vector3(0.0, 0.035, 0.0), Vector3(foot_w + 0.24, 0.07, foot_w + 0.24), steel, true)
			Geo.build_box(mount, "PlinthFoot", Vector3(0.0, 0.10, 0.0), Vector3(foot_w + 0.12, 0.08, foot_w + 0.12), deep, true)
			Geo.build_box(mount, "PlinthBody", Vector3(0.0, h * 0.5, 0.0), Vector3(foot_w, h, foot_w), concrete, true)
			Geo.build_box(mount, "PlinthCap", Vector3(0.0, h - 0.025, 0.0), Vector3(foot_w + 0.10, 0.05, foot_w + 0.10), steel, false)
			_grounded_count += 1
	_refresh_status()


# --- Public Controls, Persistence & Diagnostics ------------------------------

func _persist_state() -> void:
	Ledger.record_floor_visit(_floor_index, {
		"force_field_mode": _field_mode,
		"force_field_angle_deg": _field_angle_deg,
		"force_field_strength": _field_strength,
		"force_field_invert": _field_invert,
		"force_launch_speed": _launch_speed,
	})


func _refresh_status() -> void:
	var heading := heading_compass_label()
	var mode_title := "LAMINAR FLOW" if _field_mode == "LAMINAR_EAST" else _field_mode
	var spd := _field_speed_mps()
	for lb in _status_labels:
		if is_instance_valid(lb):
			lb.text = "F048 · KINETIC FLOOR FORCE (%s · %s)" % [mode_title, heading]
	for lb in _spec_labels:
		if is_instance_valid(lb):
			lb.text = "REAL PUSH: %.2f m/s · GAIN %.1fx · JUMP %.1f · TILE POINTERS (%s) · 2 CALM PLINTHS" % [spd, _field_strength, _launch_speed, _arch_pattern]
	for lb in _strength_lbls:
		if is_instance_valid(lb):
			lb.text = "GAIN %.1fx" % _field_strength
	for lb in _jump_lbls:
		if is_instance_valid(lb):
			lb.text = "JUMP %.1f" % _launch_speed
	for lb in _drift_lbls:
		if is_instance_valid(lb):
			lb.text = "FORCE ON" if _drift_enabled else "FORCE OFF"
	for lb in _invert_lbls:
		if is_instance_valid(lb):
			lb.text = "INVERT -F" if _field_invert else "INVERT +F"
	for lb in _heading_lbls:
		if is_instance_valid(lb):
			lb.text = heading

	var active_pink := Ledger.ada_pink_glow_material(2.4)
	var idle_steel := Ledger.dark_steel_material()
	for mkey in _mode_bezels.keys():
		var arr: Array = _mode_bezels[mkey]
		for mi in arr:
			if is_instance_valid(mi):
				(mi as MeshInstance3D).material_override = active_pink if str(mkey) == _field_mode else idle_steel
	_player_zone_state = "__DIRTY__"
	_update_player_telemetry()


func set_field_mode(explicit_mode: String = "") -> Dictionary:
	if explicit_mode in FIELD_MODES:
		_field_mode = explicit_mode
	else:
		var idx := FIELD_MODES.find(_field_mode)
		_field_mode = FIELD_MODES[(idx + 1) % FIELD_MODES.size()]
	_pulse_boost = 0.85
	_persist_state()
	_sync_floor_tile_shader()
	_update_compass_needles()
	_refresh_status()
	return get_diagnostics()


func set_field_angle_deg(angle_deg: float) -> Dictionary:
	_field_angle_deg = fposmod(angle_deg, 360.0)
	_pulse_boost = 0.85
	_persist_state()
	_sync_floor_tile_shader()
	_update_compass_needles()
	_refresh_status()
	return get_diagnostics()


func rotate_field_direction(delta_deg: float) -> Dictionary:
	return set_field_angle_deg(_field_angle_deg + delta_deg)


func cycle_strength() -> Dictionary:
	_field_strength = 0.0 if _field_strength >= 1.8 else (_field_strength + 1.0)
	_persist_state()
	_sync_floor_tile_shader()
	_refresh_status()
	return get_diagnostics()


func cycle_jump_boost() -> Dictionary:
	_launch_speed = 9.8 if _launch_speed >= 12.8 else (_launch_speed + 1.6)
	_persist_state()
	_refresh_status()
	return get_diagnostics()


func toggle_drift() -> Dictionary:
	_drift_enabled = not _drift_enabled
	_sync_floor_tile_shader()
	_refresh_status()
	return get_diagnostics()


func toggle_invert() -> Dictionary:
	_field_invert = not _field_invert
	_pulse_boost = 0.85
	_persist_state()
	_sync_floor_tile_shader()
	_update_compass_needles()
	_refresh_status()
	return get_diagnostics()


func trigger_field_surge() -> Dictionary:
	_pulse_boost = 1.6
	_sync_floor_tile_shader()
	_refresh_status()
	return get_diagnostics()


func cycle_inherited_floor() -> Dictionary:
	var idx := Ledger.FULL_FLOOR_PATTERNS.find(_arch_pattern)
	_arch_pattern = Ledger.FULL_FLOOR_PATTERNS[(idx + 1) % Ledger.FULL_FLOOR_PATTERNS.size()]
	_apply_tile_palette_to_shader()
	_persist_state()
	_refresh_status()
	return get_diagnostics()


func get_diagnostics() -> Dictionary:
	return {
		"floor_index": _floor_index,
		"inherited_floor_pattern": _arch_pattern,
		"envelope_3d": _envelope.get_diagnostics() if is_instance_valid(_envelope) else {},
		"tile_pointer_shader": _floor_shader_mat != null,
		"floating_arrows": 0,
		"tile_unit_m": clampf(_tile_period_m * 0.5, 1.0, 2.0),
		"field_mode": _field_mode,
		"field_angle_deg": _field_angle_deg,
		"effective_heading_deg": effective_heading_deg(),
		"heading_compass": heading_compass_label(),
		"field_strength": _field_strength,
		"real_push_speed_mps": _field_speed_mps(),
		"field_invert": _field_invert,
		"drift_enabled": _drift_enabled,
		"launch_speed": _launch_speed,
		"compass_roses": _compass_needles.size(),
		"calm_sanctuary_plinths": 2,
		"spawn_plinth_center": [SPAWN_PLINTH_CENTER.x, SPAWN_PLINTH_CENTER.y],
		"grounded_floating_exhibits": _grounded_count,
		"pointer_buttons": _button_count,
		"supply_connected": _supply_connected,
		"player_zone_state": _player_zone_state,
		"in_carry_group": is_in_group("ada_museum_carry"),
		"in_xr_force_group": is_in_group("ada_force_floor_field"),
	}
