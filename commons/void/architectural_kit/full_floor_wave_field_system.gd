extends Node3D
## Stage 8/8 Building-Integrated Full-Floor Undulating Wave Interference System (F066 WaveFunctions_Pendulum)
##
## Eliminates all bolted-on resonator pillars and square frames so the 42x18m shaft-cut concrete slab
## ITSELF becomes a frameless, undulating pattern-inside-pattern wave interference medium:
##   1. Subdivided 0.50 m shaft-cut deck mesh driven by `floor_tile_wave_field.gdshader`:
##        - Physically undulates in 3D along psi(x, z, t) with analytic Vulkan normals
##        - Smoothly damps to 0.000 m at Shaft A & B rims, perimeter beams, and BOTH Calm Plinths
##        - Preserves an unbroken interlocking Sergels/Pantheon pattern-inside-pattern mapped onto each
##          wave law's natural geometry (Confocal Elliptic-Hyperbolic Double-Slit, 360-deg Traveling
##          Chevron Swells, Standing Eigenmode Lattice, and Luminous Golden Chladni Nodal Filaments).
##   2. REAL player wave surfing physics (Desktop via `ada_museum_carry` + VR via `ForceFieldFloorXRProvider`):
##        - TRAVELING_ESCALATOR : surfs the visitor along the 360-deg wave heading (surging on crests!)
##        - DOUBLE_SLIT_SHAFTS  : constructive interference crests surf outward; destructive nodal hyperbolas stay calm!
##        - STANDING / CHLADNI  : acoustic radiation gradient gently gathers the visitor onto quiet nodal lines!
##   3. TWO raised (+0.16 m) Zero-Wave Calm Concrete Sanctuary Plinths strictly OUTSIDE the wave field (0.0000 m/s^2):
##        - Spawn-Side Reachable Wave Steering Plinth at (-9.5, +6.2) (~3.5 m from arrival, unobstructed sightlines!)
##        - West Master Stage 8/8 Floor-to-Ceiling Brutalist Pier at (-19.0, -1.0) on its own calm concrete plinth
##      Both stay 100% synced with live 3D compass roses, 22 tactile PointerButtons, HardwareSupply trunking,
##      and live synchronization into F066's 22-step Wave Escalator (`arch_wave_escalator_f066`)!

const Ledger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")
const Geo := preload("res://commons/void/architectural_kit/arch_geometry.gd")
const PointerButton := preload("res://commons/interactables/interactable_area_button_pointer.gd")
const HardwareSupply := preload("res://commons/void/hardware_supply.gd")
const WaveFloorShader := preload("res://commons/void/architectural_kit/floor_tile_wave_field.gdshader")
const XR_FLOOR_PROVIDER_PATH := "res://commons/void/architectural_kit/force_field_floor_xr_provider.gd"
const Envelope3D := preload("res://commons/void/architectural_kit/architectural_3d_envelope.gd")

const WAVE_FIELD_MODES: Array[String] = ["DOUBLE_SLIT_SHAFTS", "TRAVELING_ESCALATOR", "STANDING_HARMONIC", "CHLADNI_PLATES"]
const COMPASS_NAMES: Array[String] = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
const ORIGIN_SHIFT_M := 1.0

# Physical player wave-surfing speed (m/s) — player walk speed in player_rules.gd is 3.0 m/s
const BASE_SURF_SPEED_MPS := 1.95

# Raised Calm Zero-Wave Concrete Sanctuary Plinth dimensions (floor-local F066 coordinates)
const PLINTH_H := 0.16
const RAMP_RUN := 0.56
const SPAWN_PLINTH_CENTER := Vector2(-9.5, 6.2)  # Clear of columns (-14,-5;+7), Shaft A, PendulumWave (-3.35,3.5)
const SPAWN_PLINTH_HALF := Vector2(1.80, 1.40)   # 3.60m x 2.80m calm concrete deck -> x [-11.3,-7.7], z [4.8,7.6]
const WEST_PLINTH_LOCAL_CENTER := Vector2(0.0, 0.80) # pier-local at [-19,-1], facing=90 -> x [-19.58,-16.82], z [-3.0,1.0]
const WEST_PLINTH_LOCAL_HALF := Vector2(2.00, 1.38)

var _floor_index := 66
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
var _force_strength := 1.0
var _wave_field_mode := "DOUBLE_SLIT_SHAFTS"
var _wave_amp := 0.28
var _wave_freq := 0.58
var _wave_angle_deg := 0.0
var _visual_heading_deg := 0.0
var _wave_phase_invert := false
var _surf_enabled := true

var _compass_needles: Array[Node3D] = []
var _sanctuary_trim_mats: Array[StandardMaterial3D] = []
var _mode_bezels: Dictionary = {} # mkey -> Array[MeshInstance3D]
var _status_labels: Array[Label3D] = []
var _spec_labels: Array[Label3D] = []
var _player_zone_labels: Array[Label3D] = []
var _freq_lbls: Array[Label3D] = []
var _amp_lbls: Array[Label3D] = []
var _phase_lbls: Array[Label3D] = []
var _surf_lbls: Array[Label3D] = []
var _heading_lbls: Array[Label3D] = []

var _time := 0.0
var _pulse_boost := 0.0
var _synced_escalators := 0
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
	if config.has("default_wave_mode"):
		var m := str(config["default_wave_mode"])
		if m in WAVE_FIELD_MODES:
			_wave_field_mode = m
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
	_freq_lbls.clear()
	_amp_lbls.clear()
	_phase_lbls.clear()
	_surf_lbls.clear()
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
	_force_strength = clampf(float(st.get("force_field_strength", 1.0)), 0.4, 2.0)
	_wave_field_mode = str(st.get("wave_field_mode", _wave_field_mode))
	if not (_wave_field_mode in WAVE_FIELD_MODES):
		_wave_field_mode = "DOUBLE_SLIT_SHAFTS"
	_wave_amp = clampf(float(st.get("wave_amplitude", 0.28)), 0.14, 0.48)
	_wave_freq = clampf(float(st.get("wave_frequency", 0.58)), 0.35, 1.15)
	_wave_angle_deg = fposmod(float(st.get("wave_angle_deg", float(st.get("force_field_angle_deg", 0.0)))), 360.0)
	_wave_phase_invert = bool(st.get("wave_phase_invert", false))
	_visual_heading_deg = effective_heading_deg()

	var host_floor: Node3D = ctx.get("floor_node", null)
	_deck_root = Node3D.new()
	_deck_root.name = "FullFloorWaveFieldDeck"
	if host_floor != null:
		host_floor.add_child(_deck_root)
	else:
		add_child(_deck_root)

	# 1. Subdivided 0.50m shaft-cut 42x18m undulating conformal pattern-inside-pattern wave floor!
	#    ZERO floating resonator pillars or bolted-on rings: the continuous stone floor IS the wave tank.
	_build_subdivided_wave_floor(0.020)

	# 1B. Full 3D Architectural Envelope (14 illuminated ceiling coffers, 12 real column skins, beam coves, pointed arches!)
	_envelope = Envelope3D.new()
	_envelope.name = "Wave3DEnvelope"
	_deck_root.add_child(_envelope)
	_envelope.setup(_floor_index, ctx.get("spec", {}), st)

	# 2A. Reachable Spawn-Side Zero-Wave Calm Concrete Steering Plinth (-9.5, +6.2)
	_build_spawn_wave_plinth()

	# 2B. Stage 8/8 West Floor-to-Ceiling Brutalist Wave Pier on its own Calm Concrete Sanctuary Plinth!
	_build_integrated_wave_pier()

	# 3. Ground legacy floating exhibits on F066 + live sync into F066's 22-step Wave Escalator
	call_deferred("_ground_floating_wave_exhibits")
	call_deferred("_sync_wave_escalators")
	var content_floor: Node3D = ctx.get("content_floor", null)
	if content_floor != null and content_floor.get_parent() != null and content_floor.get_parent().has_signal("artifact_built"):
		var fc := content_floor.get_parent()
		if not fc.is_connected("artifact_built", Callable(self, "_on_floor_artifact_built")):
			fc.connect("artifact_built", Callable(self, "_on_floor_artifact_built"))

	_sync_wave_floor_shader()
	_update_compass_needles()
	_persist_state()
	_refresh_status()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var disp_speed := 1.0 + (_force_strength - 1.0) * 0.45
	_time += dt * disp_speed
	if _pulse_boost > 0.0:
		_pulse_boost = maxf(0.0, _pulse_boost - dt * 1.4)
	var target_rad := deg_to_rad(effective_heading_deg())
	var cur_rad := deg_to_rad(_visual_heading_deg)
	_visual_heading_deg = fposmod(rad_to_deg(lerp_angle(cur_rad, target_rad, clampf(dt * 12.0, 0.0, 1.0))), 360.0)
	_sync_wave_floor_shader()
	_update_compass_needles()
	_update_player_telemetry()


func _physics_process(delta: float) -> void:
	# Push unfrozen RigidBody3D props sitting on the undulating wave deck (outside calm plinths!)
	if not _surf_enabled or not is_instance_valid(_deck_root):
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
		var wvel := sample_world_field_velocity(rb.global_position)
		rb.linear_velocity.x = lerpf(rb.linear_velocity.x, wvel.x * 1.15, clampf(3.0 * delta, 0.0, 1.0))
		rb.linear_velocity.z = lerpf(rb.linear_velocity.z, wvel.z * 1.15, clampf(3.0 * delta, 0.0, 1.0))


# --- Sanctuary Plinth Isolation & Real Wave Surfing Carry Contract -----------

func _west_plinth_floor_bounds() -> Dictionary:
	if not is_instance_valid(_deck_root):
		return {"min_x": -19.8, "max_x": -16.6, "min_z": -3.15, "max_z": 1.15}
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
	# Shaft A & Shaft B openings — never push sideways while falling down a shaft
	if absf(lp.z) < 3.05 and ((lp.x > -13.05 and lp.x < -6.95) or (lp.x > 6.95 and lp.x < 13.05)):
		return "SHAFT_OPENING"
	# Keep East Wave Escalator bay owned by arch_wave_escalator_f066
	if lp.x > 14.8 and absf(lp.z + 0.5) < 4.5:
		return "ESCALATOR_BAY"
	# Sanctuary Plinth A: Spawn-side reachable concrete wave steering plinth
	var margin := 0.14
	if absf(lp.x - SPAWN_PLINTH_CENTER.x) <= SPAWN_PLINTH_HALF.x + margin \
			and absf(lp.z - SPAWN_PLINTH_CENTER.y) <= SPAWN_PLINTH_HALF.y + margin:
		return "CALM_PLINTH_SPAWN"
	# Sanctuary Plinth B: West Master Stage 8/8 Pier calm concrete plinth
	var wb := _west_plinth_floor_bounds()
	if lp.x >= float(wb["min_x"]) and lp.x <= float(wb["max_x"]) \
			and lp.z >= float(wb["min_z"]) and lp.z <= float(wb["max_z"]):
		return "CALM_PLINTH_WEST"
	return "ACTIVE_WAVE"


## Contract for `ada_museum_carry` (walker.gd) & `ForceFieldFloorXRProvider` (VR).
## Returns true ONLY on the active undulating wave floor; returns FALSE on BOTH calm plinths!
func _point_inside(world_pos: Vector3) -> bool:
	if not _surf_enabled or not is_instance_valid(_deck_root):
		return false
	return classify_floor_point(world_pos) == "ACTIVE_WAVE"


# --- Wavefunction Mathematics psi(x, z, t) & Physical Wave Surfing -----------

func effective_heading_deg() -> float:
	return fposmod(_wave_angle_deg + (180.0 if _wave_phase_invert and _wave_field_mode == "TRAVELING_ESCALATOR" else 0.0), 360.0)


func heading_compass_label() -> String:
	var h := effective_heading_deg()
	var idx := int(round(h / 45.0)) % 8
	return "%s (%d°)" % [COMPASS_NAMES[idx], int(round(h))]


func sample_wave(p: Vector2) -> float:
	var k := _wave_freq * 1.35
	var w := _wave_freq * 3.8
	var phi := PI if _wave_phase_invert else 0.0
	match _wave_field_mode:
		"DOUBLE_SLIT_SHAFTS":
			var ra := p.distance_to(Vector2(-10.0, 0.0))
			var rb := p.distance_to(Vector2( 10.0, 0.0))
			return 0.5 * (sin(k * ra - w * _time) + sin(k * rb - w * _time + phi))
		"TRAVELING_ESCALATOR":
			var rad := deg_to_rad(_wave_angle_deg)
			var proj := p.x * cos(rad) + p.y * sin(rad)
			return sin(k * 0.88 * proj - w * _time + phi)
		"STANDING_HARMONIC":
			return sin(p.x * PI / 6.0) * cos(p.y * PI / 6.0) * cos(w * _time + phi)
		"CHLADNI_PLATES":
			var u := p.x / 21.0 * PI
			var v := p.y / 9.0 * PI
			var pat := cos(3.0 * u) * cos(2.0 * v) - cos(2.0 * u) * cos(3.0 * v)
			return clampf(pat * 0.72 * cos(w * 0.75 * _time + phi), -1.0, 1.0)
	return 0.0


func sample_nodal_envelope(p: Vector2) -> float:
	var k := _wave_freq * 1.35
	var phi := PI if _wave_phase_invert else 0.0
	match _wave_field_mode:
		"DOUBLE_SLIT_SHAFTS":
			var ra := p.distance_to(Vector2(-10.0, 0.0))
			var rb := p.distance_to(Vector2( 10.0, 0.0))
			return absf(cos(0.5 * (k * (ra - rb) - phi)))
		"STANDING_HARMONIC":
			return absf(sin(p.x * PI / 6.0) * cos(p.y * PI / 6.0))
		"CHLADNI_PLATES":
			var u := p.x / 21.0 * PI
			var v := p.y / 9.0 * PI
			return clampf(absf(cos(3.0 * u) * cos(2.0 * v) - cos(2.0 * u) * cos(3.0 * v)) * 0.72, 0.0, 1.0)
	return 1.0


func sample_wave_surf_2d(p: Vector2) -> Vector2:
	var amp_gain := clampf(_wave_amp / 0.28, 0.55, 1.55)
	var spd := BASE_SURF_SPEED_MPS * amp_gain
	match _wave_field_mode:
		"TRAVELING_ESCALATOR":
			# Real directional wave surfing along wave_angle_deg — crests surge stronger, troughs ease!
			var rad := deg_to_rad(effective_heading_deg())
			var dir := Vector2(cos(rad), sin(rad))
			var psi := sample_wave(p)
			var crest_surge := 0.78 + 0.36 * (0.5 + 0.5 * psi)
			return dir * (spd * crest_surge)
		"DOUBLE_SLIT_SHAFTS":
			# Constructive interference fringes radiate outward from nearest/combined twin shafts;
			# dark destructive nodal hyperbolas (env ~ 0) stay genuinely calm (~0.0 m/s)!
			var env := sample_nodal_envelope(p)
			var da := p - Vector2(-10.0, 0.0)
			var db := p - Vector2( 10.0, 0.0)
			var rad_dir := (da / maxf(2.0, da.length()) + db / maxf(2.0, db.length()))
			if rad_dir.length_squared() < 0.01:
				rad_dir = Vector2(0.0, 1.0 if p.y >= 0.0 else -1.0)
			else:
				rad_dir = rad_dir.normalized()
			var psi := sample_wave(p)
			var surf_mag := spd * env * env * (0.72 + 0.42 * absf(psi))
			return rad_dir * surf_mag
		_:
			# STANDING_HARMONIC & CHLADNI_PLATES: acoustic radiation force (-grad |env|) gently
			# gathers the visitor off vibrating antinodes onto the calm luminous Chladni nodal lines!
			var eps := 0.25
			var gx := (sample_nodal_envelope(p + Vector2(eps, 0.0)) - sample_nodal_envelope(p - Vector2(eps, 0.0))) / (2.0 * eps)
			var gz := (sample_nodal_envelope(p + Vector2(0.0, eps)) - sample_nodal_envelope(p - Vector2(0.0, eps))) / (2.0 * eps)
			var grad := Vector2(gx, gz)
			if grad.length() < 0.005:
				return Vector2.ZERO
			return -grad.normalized() * clampf(grad.length() * 3.8, 0.0, 1.0) * (spd * 0.82)


func sample_world_field_velocity(world_pos: Vector3) -> Vector3:
	if not _point_inside(world_pos):
		return Vector3.ZERO
	var lp := _deck_root.to_local(world_pos)
	var fv := sample_wave_surf_2d(Vector2(lp.x, lp.z))
	var rim_scale := 0.55 if absf(lp.z) > 7.95 else 1.0
	var local_v := Vector3(fv.x, 0.0, fv.y) * rim_scale
	return _deck_root.global_transform.basis * local_v


func carry_velocity(body: CharacterBody3D, delta: float, incoming: Vector3) -> Vector3:
	if not _point_inside(body.global_position):
		return incoming
	var wvel := sample_world_field_velocity(body.global_position)
	var body_scale: float = float(body.get_meta("ada_body_scale", 1.0))
	var player_drive := Vector3.ZERO
	if body.has_method("movement_input"):
		var axes: Vector2 = body.call("movement_input")
		player_drive = body.basis * Vector3(axes.x, 0.0, axes.y).limit_length() * (3.0 * body_scale)
	var id := body.get_instance_id()
	var prev_h: Vector3 = _carried_hvel.get(id, Vector3(incoming.x, 0.0, incoming.z))
	var target_h := Vector3(player_drive.x + wvel.x, 0.0, player_drive.z + wvel.z)
	var accel_rate := 10.0 if player_drive.length() > 0.1 else 4.8
	var next_h := prev_h.lerp(target_h, clampf(accel_rate * delta, 0.0, 1.0))
	_last_applied_speed = wvel.length()
	return Vector3(next_h.x, incoming.y, next_h.z)


func record_carry(body: CharacterBody3D) -> void:
	_carried_hvel[body.get_instance_id()] = Vector3(body.velocity.x, 0.0, body.velocity.z)


func release_carry(body: CharacterBody3D) -> void:
	_carried_hvel.erase(body.get_instance_id())


# --- 1. Subdivided 0.50m Undulating Frameless Wave Floor Mesh ----------------

func _push_subdivided_floor_quad(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float, y: float, step_m: float = 0.5) -> void:
	var nx := maxi(1, int(round((x1 - x0) / step_m)))
	var nz := maxi(1, int(round((z1 - z0) / step_m)))
	for ix in range(nx):
		var xa := lerpf(x0, x1, float(ix) / float(nx))
		var xb := lerpf(x0, x1, float(ix + 1) / float(nx))
		for iz in range(nz):
			var za := lerpf(z0, z1, float(iz) / float(nz))
			var zb := lerpf(z0, z1, float(iz + 1) / float(nz))
			var a := Vector3(xa, y, za)
			var b := Vector3(xb, y, za)
			var c := Vector3(xb, y, zb)
			var d := Vector3(xa, y, zb)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(xa, za)); st.add_vertex(a)
			st.set_uv(Vector2(xb, za)); st.add_vertex(b)
			st.set_uv(Vector2(xb, zb)); st.add_vertex(c)
			st.set_uv(Vector2(xa, za)); st.add_vertex(a)
			st.set_uv(Vector2(xb, zb)); st.add_vertex(c)
			st.set_uv(Vector2(xa, zb)); st.add_vertex(d)


func _build_subdivided_wave_floor(y: float) -> void:
	if is_instance_valid(_floor_mesh_mi):
		_floor_mesh_mi.queue_free()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_push_subdivided_floor_quad(st, -21.0, -9.0, 21.0, -3.0, y, 0.5)
	_push_subdivided_floor_quad(st, -21.0,  3.0, 21.0,  9.0, y, 0.5)
	_push_subdivided_floor_quad(st, -21.0, -3.0, -13.0, 3.0, y, 0.5)
	_push_subdivided_floor_quad(st,  -7.0, -3.0,   7.0, 3.0, y, 0.5)
	_push_subdivided_floor_quad(st,  13.0, -3.0,  21.0, 3.0, y, 0.5)

	_floor_shader_mat = ShaderMaterial.new()
	_floor_shader_mat.shader = WaveFloorShader
	_apply_tile_palette_to_shader()
	_sync_wave_floor_shader()

	_floor_mesh_mi = MeshInstance3D.new()
	_floor_mesh_mi.name = "WaveFieldUndulatingFloor"
	_floor_mesh_mi.mesh = st.commit()
	_floor_mesh_mi.material_override = _floor_shader_mat
	_deck_root.add_child(_floor_mesh_mi)


func _apply_tile_palette_to_shader() -> void:
	if _floor_shader_mat == null:
		return
	_floor_shader_mat.set_shader_parameter("plinth_a", Vector4(SPAWN_PLINTH_CENTER.x, SPAWN_PLINTH_CENTER.y, SPAWN_PLINTH_HALF.x + RAMP_RUN, SPAWN_PLINTH_HALF.y + RAMP_RUN))
	var wb := _west_plinth_floor_bounds()
	var wcx := 0.5 * (float(wb["min_x"]) + float(wb["max_x"]))
	var wcz := 0.5 * (float(wb["min_z"]) + float(wb["max_z"]))
	var whx := 0.5 * (float(wb["max_x"]) - float(wb["min_x"])) + RAMP_RUN
	var whz := 0.5 * (float(wb["max_z"]) - float(wb["min_z"])) + RAMP_RUN
	_floor_shader_mat.set_shader_parameter("plinth_b", Vector4(wcx, wcz, whx, whz))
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


func _sync_wave_floor_shader() -> void:
	if _floor_shader_mat == null:
		return
	var mid := 0
	match _wave_field_mode:
		"DOUBLE_SLIT_SHAFTS":  mid = 0
		"TRAVELING_ESCALATOR": mid = 1
		"STANDING_HARMONIC":   mid = 2
		"CHLADNI_PLATES":      mid = 3
	_floor_shader_mat.set_shader_parameter("wave_mode", mid)
	_floor_shader_mat.set_shader_parameter("wave_time", _time)
	_floor_shader_mat.set_shader_parameter("wave_freq", _wave_freq)
	_floor_shader_mat.set_shader_parameter("wave_amp", _wave_amp)
	_floor_shader_mat.set_shader_parameter("wave_angle_rad", deg_to_rad(_visual_heading_deg))
	_floor_shader_mat.set_shader_parameter("wave_phase_offset", PI if _wave_phase_invert else 0.0)
	_floor_shader_mat.set_shader_parameter("surf_active", 1.0 if _surf_enabled else 0.0)
	_floor_shader_mat.set_shader_parameter("pulse_boost", _pulse_boost)


func _update_compass_needles() -> void:
	var world_rad := deg_to_rad(_visual_heading_deg)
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
	for b in get_tree().get_nodes_in_group("player_body"):
		if b is Node3D:
			zone = classify_floor_point((b as Node3D).global_position)
			if zone == "ACTIVE_WAVE":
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
		txt = "STATUS: ON CALM WAVE PLINTH (0.0 m/s²) · SAFE TO TUNE · STEP OFF TO SURF WAVES"
		col = Color(0.62, 1.0, 0.76)
	elif zone == "ACTIVE_WAVE":
		txt = "STATUS: SURFING LIVE WAVE FLOOR (%.2f m/s) · STEP UP PLINTH TO RETUNE" % spd
		col = Color(1.0, 0.56, 0.76)
	else:
		txt = "STATUS: CALM ZERO-WAVE PLINTH READY · MODE %s · %s" % [_wave_field_mode, heading_compass_label()]
		col = Color(0.96, 0.92, 0.78)
	for lb in _player_zone_labels:
		if is_instance_valid(lb):
			lb.text = txt
			lb.modulate = col
	for mat in _sanctuary_trim_mats:
		if is_instance_valid(mat):
			mat.emission = Color(0.55, 1.0, 0.76) if on_plinth else Color(1.0, 0.92, 0.72)
			mat.emission_energy_multiplier = 2.4 if on_plinth else 1.55


# --- Shared Calm Concrete Sanctuary Plinth & Ramp Builders -------------------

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
	trim_mat.albedo_color = Color(1.0, 0.94, 0.78)
	trim_mat.emission_enabled = true
	trim_mat.emission = Color(1.0, 0.92, 0.72)
	trim_mat.emission_energy_multiplier = 1.55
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
			Geo.build_box(island, "Bollard_%d_%d" % [int(sx), int(sz)], Vector3(bx, PLINTH_H + 0.26, bz), Vector3(0.16, 0.52, 0.16), steel, true)
			Geo.build_box(island, "BollardBeacon_%d_%d" % [int(sx), int(sz)], Vector3(bx, PLINTH_H + 0.535, bz), Vector3(0.12, 0.035, 0.12), trim_mat, false)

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
	var root := Node3D.new()
	root.name = "WaveCompassRose"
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


func _build_wave_desk_controls(desk: Node3D, include_tile_swatch: bool) -> void:
	var steel := Ledger.dark_steel_material()
	var mode_cards: Array[Array] = [
		["DOUBLE_SLIT_SHAFTS",  "2-SLIT A+B", Color(0.96, 0.25, 0.54)],
		["TRAVELING_ESCALATOR", "TRAVEL ->",  Color(0.24, 0.84, 0.94)],
		["STANDING_HARMONIC",   "STANDING",   Color(0.95, 0.65, 0.22)],
		["CHLADNI_PLATES",      "CHLADNI",    Color(0.66, 0.42, 0.96)],
	]
	var x_min := -1.02 if include_tile_swatch else -0.78
	var x_max := 0.51 if include_tile_swatch else 0.78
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
		mlb.pixel_size = 0.0015
		mlb.font_size = 27
		mlb.outline_size = 4
		mlb.modulate = Color(0.98, 0.97, 0.94)
		desk.add_child(mlb)
		_attach_pointer_button(desk, cap_node, Vector3(bx, 0.035, -0.15), Vector3(0.42, 0.07, 0.30), func() -> void: set_wave_mode(mkey))

	if include_tile_swatch:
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

	# Row 2: 360-deg Wave Steering + Frequency + Amplitude + Phase + Surf Toggle
	var util_btns: Array[Array] = []
	if include_tile_swatch:
		util_btns = [
			["TURN_CCW", "TURN -45°",  -1.08, Color(0.18, 0.58, 0.70), func() -> void: rotate_wave_direction(-45.0)],
			["TURN_CW",  "TURN +45°",  -0.65, Color(0.18, 0.58, 0.70), func() -> void: rotate_wave_direction(45.0)],
			["FREQ",     "FREQ 0.58",  -0.22, Color(0.24, 0.27, 0.32), func() -> void: cycle_frequency()],
			["AMP",      "AMP 0.28",    0.22, Color(0.24, 0.27, 0.32), func() -> void: cycle_amplitude()],
			["PHASE",    "PHASE 0",     0.65, Color(0.76, 0.42, 0.16), func() -> void: toggle_phase_invert()],
			["SURF",     "SURF ON",     1.08, Color(0.68, 0.18, 0.40), func() -> void: toggle_surf()],
		]
	else:
		util_btns = [
			["TURN_CCW", "TURN -45°",  -0.84, Color(0.18, 0.58, 0.70), func() -> void: rotate_wave_direction(-45.0)],
			["TURN_CW",  "TURN +45°",  -0.42, Color(0.18, 0.58, 0.70), func() -> void: rotate_wave_direction(45.0)],
			["FREQ",     "FREQ 0.58",   0.00, Color(0.24, 0.27, 0.32), func() -> void: cycle_frequency()],
			["PHASE",    "PHASE 0",     0.42, Color(0.76, 0.42, 0.16), func() -> void: toggle_phase_invert()],
			["SURF",     "SURF ON",     0.84, Color(0.68, 0.18, 0.40), func() -> void: toggle_surf()],
		]

	var btn_w := 0.38 if include_tile_swatch else 0.37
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
		if ukey == "FREQ": _freq_lbls.append(ulb)
		elif ukey == "AMP": _amp_lbls.append(ulb)
		elif ukey == "PHASE": _phase_lbls.append(ulb)
		elif ukey == "SURF": _surf_lbls.append(ulb)
		_attach_pointer_button(desk, bn, Vector3(ux, 0.032, 0.23), Vector3(btn_w + 0.03, 0.07, 0.17), cb)


# --- 2A. Reachable Spawn-Side Calm Concrete Wave Steering Plinth (-9.5, +6.2)

func _build_spawn_wave_plinth() -> void:
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.60, 0.59, 0.575))
	var steel := Ledger.dark_steel_material()
	var timber := Ledger.scaffold_timber_material()

	_spawn_plinth_root = _build_sanctuary_deck_island(
		_deck_root,
		"SpawnCalmWavePlinth",
		Vector3(SPAWN_PLINTH_CENTER.x, 0.0, SPAWN_PLINTH_CENTER.y),
		SPAWN_PLINTH_HALF.x * 2.0,
		SPAWN_PLINTH_HALF.y * 2.0,
		true, true, true, true
	)

	var pedestal := Node3D.new()
	pedestal.name = "WaveSteeringPedestal"
	pedestal.position = Vector3(0.0, PLINTH_H, -0.78)
	_spawn_plinth_root.add_child(pedestal)

	Geo.build_box(pedestal, "PedestalShoe", Vector3(0.0, 0.035, 0.0), Vector3(2.44, 0.07, 0.68), steel, true)
	Geo.build_box(pedestal, "PedestalBody", Vector3(0.0, 0.52, -0.04), Vector3(2.26, 0.96, 0.50), concrete, true)
	Geo.build_box(pedestal, "PedestalReveal", Vector3(0.0, 0.96, -0.04), Vector3(2.34, 0.08, 0.56), deep, false)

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

	# Outward-facing dark-steel sign plate on North back facing floor arrival
	Geo.build_box(pedestal, "NorthSignPlate", Vector3(0.0, 0.66, -0.305), Vector3(2.12, 0.44, 0.03), plaque_bg, false)
	Geo.build_box(pedestal, "NorthSignFrame", Vector3(0.0, 0.66, -0.292), Vector3(2.18, 0.50, 0.02), steel, false)
	var north_sign := Label3D.new()
	north_sign.text = "CALM WAVE PLINTH  ·  ZERO WAVE ZONE\nWALK UP RAMP TO TUNE INTERFERENCE"
	north_sign.position = Vector3(0.0, 0.66, -0.326)
	north_sign.rotation_degrees.y = 180.0
	north_sign.pixel_size = 0.00165
	north_sign.font_size = 28
	north_sign.outline_size = 4
	north_sign.modulate = Color(1.0, 0.95, 0.80)
	pedestal.add_child(north_sign)

	# Rotating 3D wave heading compass turret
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

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 1.95, 0.55)
	lamp.light_color = Color(1.0, 0.95, 0.86)
	lamp.light_energy = 1.45
	lamp.omni_range = 4.6
	pedestal.add_child(lamp)

	var desk := Node3D.new()
	desk.name = "SpawnWaveDesk"
	desk.position = Vector3(0.0, 0.98, 0.22)
	desk.rotation_degrees.x = 32.0
	pedestal.add_child(desk)
	Geo.build_box(desk, "DeskSlab", Vector3(0.0, -0.04, 0.0), Vector3(2.26, 0.08, 0.74), steel, true)
	Geo.build_box(desk, "TimberLip", Vector3(0.0, -0.015, 0.38), Vector3(2.26, 0.09, 0.05), timber, false)
	_build_wave_desk_controls(desk, false)

	Geo.build_box(_spawn_plinth_root, "CalmStandingInlay", Vector3(0.0, PLINTH_H + 0.006, 0.44), Vector3(2.38, 0.012, 0.86), deep, false)
	var deck_stencil := Label3D.new()
	deck_stencil.text = "ZERO-WAVE CALM CONCRETE PLINTH  ·  0.0 m/s²  ·  USE CONSOLE TO TUNE WAVE FLOOR"
	deck_stencil.position = Vector3(0.0, PLINTH_H + 0.018, 0.44)
	deck_stencil.rotation_degrees.x = -90.0
	deck_stencil.pixel_size = 0.00145
	deck_stencil.font_size = 24
	deck_stencil.outline_size = 4
	deck_stencil.modulate = Color(0.96, 0.95, 0.90)
	_spawn_plinth_root.add_child(deck_stencil)


# --- 2B. Stage 8/8 West Floor-to-Ceiling Brutalist Wave Control Pier ---------

func _build_integrated_wave_pier() -> void:
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.62, 0.61, 0.59))
	var steel := Ledger.dark_steel_material()
	var timber := Ledger.scaffold_timber_material()
	var pink := Ledger.ada_pink_glow_material(2.2)

	_build_sanctuary_deck_island(
		self,
		"WestCalmWavePlinth",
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

	# 8 glowing Ada-pink progression pills (1 FLR -> 8 WAV!)
	var stage_names: Array[String] = ["1 FLR", "2 ROT", "3 PNL", "4 CEIL", "5 TMP", "6 CLTH", "7 FRC", "8 WAV"]
	for si in range(8):
		var sx := lerpf(-1.12, 1.12, float(si) / 7.0)
		Geo.build_box(self, "StageLED_%d" % si, Vector3(sx, py + 2.67, -0.145), Vector3(0.26, 0.055, 0.02), pink, false)
		var slb := Label3D.new()
		slb.text = stage_names[si]
		slb.position = Vector3(sx, py + 2.54, -0.14)
		slb.pixel_size = 0.0013
		slb.font_size = 22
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
	sp_lbl.pixel_size = 0.0016
	sp_lbl.font_size = 24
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

	# Rotating 3D compass turret beside West Wave Pier desk
	Geo.build_box(self, "WestCompassTurret", Vector3(1.74, py + 0.56, 0.42), Vector3(0.42, 1.12, 0.42), deep, true)
	_build_3d_compass_rose(self, Vector3(1.74, py + 1.16, 0.42), 0.90)
	var wh_lbl := Label3D.new()
	wh_lbl.text = "E (0°)"
	wh_lbl.position = Vector3(1.74, py + 0.94, 0.65)
	wh_lbl.pixel_size = 0.0016
	wh_lbl.font_size = 28
	wh_lbl.outline_size = 4
	wh_lbl.modulate = Color(1.0, 0.80, 0.90)
	add_child(wh_lbl)
	_heading_lbls.append(wh_lbl)

	var desk := Node3D.new()
	desk.name = "WaveDraftingDesk"
	desk.position = Vector3(0.0, py + 1.08, 0.24)
	desk.rotation_degrees.x = 32.0
	add_child(desk)
	Geo.build_box(desk, "DeskSlab", Vector3(0.0, -0.04, 0.0), Vector3(2.68, 0.08, 0.76), steel, true)
	Geo.build_box(desk, "TimberLip", Vector3(0.0, -0.015, 0.39), Vector3(2.68, 0.09, 0.05), timber, false)
	for sx in [-1.15, 1.15]:
		Geo.build_box(self, "DeskBracket_%d" % int(sx), Vector3(sx, py + 0.82, 0.24), Vector3(0.08, 0.36, 0.44), steel, false)
	_build_wave_desk_controls(desk, true)

	Geo.build_box(self, "WestCalmStandingInlay", Vector3(0.0, py + 0.006, 1.30), Vector3(2.54, 0.012, 0.84), deep, false)
	var west_stencil := Label3D.new()
	west_stencil.text = "CALM WAVE SANCTUARY PLINTH  ·  ZERO WAVE ZONE (0.0 m/s²)  ·  TUNE FIELD FROM CONSOLE"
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


# --- 3. Automatic AABB-Centered Grounding & Escalator Sync on F066 -----------

func _on_floor_artifact_built(idx: int, _added: Array) -> void:
	if idx == _floor_index and is_inside_tree():
		call_deferred("_ground_floating_wave_exhibits")
		call_deferred("_sync_wave_escalators")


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


func _ground_floating_wave_exhibits() -> void:
	var ctx := _find_content_and_building_floor()
	var content_floor: Node3D = ctx.get("content_floor", null)
	if content_floor == null or not is_instance_valid(_deck_root):
		return
	if is_instance_valid(_grounded_root):
		_grounded_root.queue_free()
	_grounded_root = Node3D.new()
	_grounded_root.name = "GroundedWaveMounts"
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
		if "wave_field_" in cname or "arch_" in cname or "sequence-descent" in cname \
				or "wall_" in cname or "conduit" in cname or "supply" in cname or "socket_" in cname \
				or "timeline" in cname or "lessonscore" in cname or "plinth" in cname or "hanger" in cname \
				or "foucault" in cname or "glassrack" in cname or "bigpipesystem" in cname:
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


func _escalator_mode_for_field() -> String:
	match _wave_field_mode:
		"DOUBLE_SLIT_SHAFTS":  return "DOUBLE_SLIT_BEAT"
		"STANDING_HARMONIC":   return "STANDING_HARMONIC"
		"CHLADNI_PLATES":      return "STANDING_HARMONIC"
		_:                     return "TRAVELING_ESCALATOR"


func _sync_wave_escalators() -> void:
	_synced_escalators = 0
	if not is_inside_tree():
		return
	for bay in get_tree().get_nodes_in_group("wave_escalator_bays"):
		if bay.has_method("sync_wave_from_ledger"):
			bay.call("sync_wave_from_ledger")
			_synced_escalators += 1
	_refresh_status()


# --- Public Controls, Persistence & Diagnostics ------------------------------

func _persist_state() -> void:
	Ledger.record_floor_visit(_floor_index, {
		"wave_field_mode": _wave_field_mode,
		"wave_mode": _escalator_mode_for_field(),
		"wave_amplitude": _wave_amp,
		"wave_frequency": _wave_freq,
		"wave_angle_deg": _wave_angle_deg,
		"wave_phase_invert": _wave_phase_invert,
	})


func _refresh_status() -> void:
	var phi_str := "PI" if _wave_phase_invert else "0"
	var heading := heading_compass_label()
	for lb in _status_labels:
		if is_instance_valid(lb):
			lb.text = "F066 · UNDULATING WAVE FLOOR (%s · %s)" % [_wave_field_mode, heading]
	for lb in _spec_labels:
		if is_instance_valid(lb):
			lb.text = "FREQ %.2f · AMP %.2fm · PHASE %s · %s · ESCALATOR SYNC: %d · 2 CALM PLINTHS" % [_wave_freq, _wave_amp, phi_str, _arch_pattern, _synced_escalators]
	for lb in _freq_lbls:
		if is_instance_valid(lb):
			lb.text = "FREQ %.2f" % _wave_freq
	for lb in _amp_lbls:
		if is_instance_valid(lb):
			lb.text = "AMP %.2f" % _wave_amp
	for lb in _phase_lbls:
		if is_instance_valid(lb):
			lb.text = "PHASE %s" % phi_str
	for lb in _surf_lbls:
		if is_instance_valid(lb):
			lb.text = "SURF ON" if _surf_enabled else "SURF OFF"
	for lb in _heading_lbls:
		if is_instance_valid(lb):
			lb.text = heading

	var active_pink := Ledger.ada_pink_glow_material(2.4)
	var idle_steel := Ledger.dark_steel_material()
	for mkey in _mode_bezels.keys():
		var arr: Array = _mode_bezels[mkey]
		for mi in arr:
			if is_instance_valid(mi):
				(mi as MeshInstance3D).material_override = active_pink if str(mkey) == _wave_field_mode else idle_steel
	_player_zone_state = "__DIRTY__"
	_update_player_telemetry()


func set_wave_mode(explicit_mode: String = "") -> Dictionary:
	if explicit_mode in WAVE_FIELD_MODES:
		_wave_field_mode = explicit_mode
	else:
		var idx := WAVE_FIELD_MODES.find(_wave_field_mode)
		_wave_field_mode = WAVE_FIELD_MODES[(idx + 1) % WAVE_FIELD_MODES.size()]
	_pulse_boost = 0.9
	_persist_state()
	_sync_wave_escalators()
	_sync_wave_floor_shader()
	_update_compass_needles()
	_refresh_status()
	return get_diagnostics()


func set_wave_angle_deg(angle_deg: float) -> Dictionary:
	_wave_angle_deg = fposmod(angle_deg, 360.0)
	_pulse_boost = 0.85
	_persist_state()
	_sync_wave_floor_shader()
	_update_compass_needles()
	_refresh_status()
	return get_diagnostics()


func rotate_wave_direction(delta_deg: float) -> Dictionary:
	return set_wave_angle_deg(_wave_angle_deg + delta_deg)


func cycle_frequency() -> Dictionary:
	_wave_freq = 0.42 if _wave_freq >= 0.92 else (_wave_freq + 0.24)
	_pulse_boost = 0.7
	_persist_state()
	_sync_wave_escalators()
	_sync_wave_floor_shader()
	_refresh_status()
	return get_diagnostics()


func cycle_amplitude() -> Dictionary:
	_wave_amp = 0.18 if _wave_amp >= 0.38 else (_wave_amp + 0.10)
	_pulse_boost = 0.7
	_persist_state()
	_sync_wave_escalators()
	_sync_wave_floor_shader()
	_refresh_status()
	return get_diagnostics()


func toggle_phase_invert() -> Dictionary:
	_wave_phase_invert = not _wave_phase_invert
	_pulse_boost = 0.85
	_persist_state()
	_sync_wave_escalators()
	_sync_wave_floor_shader()
	_update_compass_needles()
	_refresh_status()
	return get_diagnostics()


func toggle_surf() -> Dictionary:
	_surf_enabled = not _surf_enabled
	_sync_wave_floor_shader()
	_refresh_status()
	return get_diagnostics()


func trigger_wave_surge() -> Dictionary:
	_pulse_boost = 1.6
	_sync_wave_floor_shader()
	_refresh_status()
	return get_diagnostics()


func cycle_inherited_floor() -> Dictionary:
	var idx := Ledger.FULL_FLOOR_PATTERNS.find(_arch_pattern)
	_arch_pattern = Ledger.FULL_FLOOR_PATTERNS[(idx + 1) % Ledger.FULL_FLOOR_PATTERNS.size()]
	_apply_tile_palette_to_shader()
	_persist_state()
	_sync_wave_escalators()
	_refresh_status()
	return get_diagnostics()


func get_diagnostics() -> Dictionary:
	return {
		"floor_index": _floor_index,
		"inherited_floor_pattern": _arch_pattern,
		"envelope_3d": _envelope.get_diagnostics() if is_instance_valid(_envelope) else {},
		"inherited_force_strength": _force_strength,
		"wave_field_mode": _wave_field_mode,
		"escalator_wave_mode": _escalator_mode_for_field(),
		"wave_frequency": _wave_freq,
		"wave_amplitude": _wave_amp,
		"wave_angle_deg": _wave_angle_deg,
		"effective_heading_deg": effective_heading_deg(),
		"heading_compass": heading_compass_label(),
		"wave_phase_invert": _wave_phase_invert,
		"surf_enabled": _surf_enabled,
		"undulating_wave_shader": _floor_shader_mat != null,
		"floating_resonators": 0,
		"calm_sanctuary_plinths": 2,
		"spawn_plinth_center": [SPAWN_PLINTH_CENTER.x, SPAWN_PLINTH_CENTER.y],
		"synced_escalators": _synced_escalators,
		"grounded_floating_exhibits": _grounded_count,
		"pointer_buttons": _button_count,
		"supply_connected": _supply_connected,
		"player_zone_state": _player_zone_state,
		"in_carry_group": is_in_group("ada_museum_carry"),
		"in_xr_force_group": is_in_group("ada_force_floor_field"),
	}
