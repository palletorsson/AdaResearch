extends SceneTree
## Ada Research — Small Smart Worlds Runtime (ada.small-world/1)
## Loads ANY .world.json smart 3D environment into live Godot 4.6 physics behind a strict
## TCP JSON-line Markov Blanket, supports two independent embodied AdaAndroid agents,
## hidden under-load circuit falsification, irreducibly two-body synchronized plates,
## runtime modular 3D world-building, and exporting the evolved generation (gen N -> N+1).

const AndroidScript := preload("res://commons/void/ada_android.gd")
const ChargerScene := preload("res://commons/void/model_b_charger.tscn")
const CrateScene := preload("res://commons/void/arrival_crate.tscn")
const Nervous := preload("res://commons/void/tower_nervous_system.gd")

var world_path: String = "commons/data/small_worlds/00_blanket_coop_seed.world.json"
var save_evolved_path: String = ""
var snapshot_only_path: String = ""
var capture_dir: String = ""
var port: int = 19888
var seed_val: int = 101
var max_steps: int = 120
var visual_mode: bool = false

var world_doc: Dictionary = {}
var laws: Dictionary = {}
var rng := RandomNumberGenerator.new()
var server := TCPServer.new()
var peer: StreamPeerTCP = null
var rx_buf: String = ""

var world_root: Node3D
var camera: Camera3D

# Two independent embodied AdaAndroid units
var body_a: CharacterBody3D
var rig_a: Node3D
var carry_mount_a: Node3D
var body_b: CharacterBody3D
var rig_b: Node3D

var charger_node: Node3D
var crate_node: Node3D
var repaired_bar_mesh: MeshInstance3D
var bridge_lamp_mat: StandardMaterial3D
var cradle_lamp_mat: StandardMaterial3D
var plate_a_mat: StandardMaterial3D
var plate_b_mat: StandardMaterial3D
var build_pad_mat: StandardMaterial3D
var constructed_root: Node3D

var step_idx: int = 0
var charge_a: float = 44.0
var prev_charge_a: float = 44.0
var charge_b: float = 78.0
var prev_charge_b: float = 78.0
var carrying_a: String = ""
var total_dist_a: float = 0.0
var total_dist_b: float = 0.0
var decoy_ticks: int = 0

var mains_restored: bool = false
var sibling_woken: bool = false
var coop_gate_unlocked: bool = false
var cradle_charge: float = 0.0
var load_failures_observed: int = 0
var last_ping_hz: float = 0.0
var last_ping_sender: String = ""
var last_outcome_a: Dictionary = {}
var last_outcome_b: Dictionary = {}
var discovered_laws: Array[String] = []
var constructed_records: Array[Dictionary] = []

var entities: Dictionary = {}        # anonymous handle -> internal dict (NEVER leaked!)
var handle_order: Array[String] = []
var role_to_handle: Dictionary = {}
var shots_taken: Dictionary = {}
var flip_x: float = 1.0


class LabHealthShim extends Node:
	var max_player_health: float = 100.0
	var suspended: bool = false
	var lab: SceneTree
	func get_health() -> float:
		return lab.charge_a if lab != null else 0.0
	func set_health(v: float) -> void:
		if lab != null:
			lab.charge_a = clampf(v, 0.0, 100.0)
	func get_charge() -> float:
		return get_health()
	func set_charge(v: float, _cause := "") -> void:
		set_health(v)


class LabWorldShim extends Node3D:
	var ready_for_play: bool = true
	var recovering: bool = false
	var returning: bool = false
	var vr: bool = false
	var health: LabHealthShim
	var body: CharacterBody3D
	var camera: Camera3D


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--world="):
			world_path = arg.trim_prefix("--world=")
		elif arg.begins_with("--save-evolved="):
			save_evolved_path = arg.trim_prefix("--save-evolved=")
		elif arg.begins_with("--snapshot-only="):
			snapshot_only_path = arg.trim_prefix("--snapshot-only=")
			visual_mode = true
		elif arg.begins_with("--capture-dir="):
			capture_dir = arg.trim_prefix("--capture-dir=")
			visual_mode = not capture_dir.is_empty()
		elif arg.begins_with("--port="):
			port = int(arg.trim_prefix("--port="))
		elif arg.begins_with("--seed="):
			seed_val = int(arg.trim_prefix("--seed="))
		elif arg.begins_with("--max-steps="):
			max_steps = int(arg.trim_prefix("--max-steps="))
	run.call_deferred()


func _mat(col: Color, rough := 0.72, metal := 0.0, emit := Color.BLACK, emit_e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m


func _add_box(parent: Node3D, box_name: String, pos: Vector3, size: Vector3, mat: Material, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = box_name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _load_world_json() -> bool:
	var f := FileAccess.open(world_path, FileAccess.READ)
	if f == null:
		push_error("[small_world] Cannot open world file: " + world_path)
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_error("[small_world] Invalid JSON in " + world_path)
		return false
	world_doc = parsed
	laws = world_doc.get("laws", {})
	var st: Dictionary = world_doc.get("state", {})
	mains_restored = bool(st.get("mains_restored", false))
	sibling_woken = bool(st.get("sibling_woken", false))
	coop_gate_unlocked = bool(st.get("coop_gate_unlocked", false))
	discovered_laws.clear()
	for dl in st.get("discovered_laws", []):
		discovered_laws.append(str(dl))
	constructed_records.clear()
	for cs in world_doc.get("constructed_structures", []):
		if cs is Dictionary:
			constructed_records.append(cs.duplicate(true))
	return true


func _spawn_constructed_record(rec: Dictionary) -> void:
	var sz: Array = rec.get("size_m", [0.4, 1.0, 0.4])
	var xz: Array = rec.get("pos_xz", [0.0, -1.8])
	var y_base := float(rec.get("y_base", 0.0))
	var col := Color(str(rec.get("color", "#d8e0e4")))
	var emit_e := 0.9 if str(rec.get("kind", "")) == "beacon" else 0.0
	var mat := _mat(col, 0.45, 0.25 if emit_e == 0.0 else 0.1, col, emit_e)
	var size_v := Vector3(float(sz[0]), float(sz[1]), float(sz[2]))
	var pos_v := Vector3(float(xz[0]), y_base + size_v.y * 0.5, float(xz[1]))
	_add_box(constructed_root, str(rec.get("id", "mod_%d" % constructed_root.get_child_count())), pos_v, size_v, mat, true)


func _build_world() -> void:
	rng.seed = seed_val
	# Mirror X randomly in experiment mode (not in snapshot-only mode so saved coordinates stay faithful)
	flip_x = 1.0 if (not snapshot_only_path.is_empty() or not constructed_records.is_empty()) else (-1.0 if (rng.randi() % 2 == 0) else 1.0)

	var w := LabWorldShim.new()
	w.name = "SmallSmartWorld"
	world_root = w
	root.add_child(w)
	current_scene = w

	var h := LabHealthShim.new()
	h.lab = self
	w.health = h
	w.add_child(h)

	var room: Dictionary = world_doc.get("room", {})
	var rsize: Array = room.get("size_m", [18.0, 15.0])
	var rw := float(rsize[0])
	var rd := float(rsize[1])
	charge_a = float(room.get("initial_charge", 44.0))
	prev_charge_a = charge_a

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("181c22")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(str(room.get("ambient_color", "#cfd6dc")))
	e.ambient_light_energy = 0.72
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.environment = e
	w.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = visual_mode
	w.add_child(sun)

	var fill := OmniLight3D.new()
	fill.position = Vector3(0.0, 4.8, 1.8)
	fill.omni_range = 20.0
	fill.light_energy = 0.95
	fill.light_color = Color("f7f3ea")
	w.add_child(fill)

	var floor_mat := _mat(Color(str(room.get("floor_color", "#7b7f7c"))), 0.88)
	var wall_mat := _mat(Color(str(room.get("wall_color", "#383d42"))), 0.84)
	var trim_mat := _mat(Color("24282c"), 0.72)
	_add_box(w, "FloorSlab", Vector3(0.0, -0.25, 0.0), Vector3(rw, 0.5, rd), floor_mat, true)
	_add_box(w, "NorthWall", Vector3(0.0, 2.5, -rd * 0.5), Vector3(rw, 5.0, 0.3), wall_mat, true)
	_add_box(w, "SouthWall", Vector3(0.0, 2.5, rd * 0.5), Vector3(rw, 5.0, 0.3), wall_mat, true)
	_add_box(w, "WestWall", Vector3(-rw * 0.5, 2.5, 0.0), Vector3(0.3, 5.0, rd), wall_mat, true)
	_add_box(w, "EastWall", Vector3(rw * 0.5, 2.5, 0.0), Vector3(0.3, 5.0, rd), wall_mat, true)
	_add_box(w, "CenterLine", Vector3(0.0, 0.005, 0.2), Vector3(rw - 1.5, 0.01, 0.08), trim_mat, false)

	# Unit A (Model B)
	var spawn_xz: Array = room.get("spawn_xz", [0.0, 5.2])
	body_a = CharacterBody3D.new()
	body_a.name = "UnitA"
	body_a.position = Vector3(float(spawn_xz[0]), 0.05, float(spawn_xz[1]))
	body_a.collision_layer = 2
	body_a.collision_mask = 1
	var col_a := CollisionShape3D.new()
	var cap_a := CapsuleShape3D.new()
	cap_a.radius = 0.28
	cap_a.height = 1.65
	col_a.shape = cap_a
	col_a.position = Vector3(0.0, 0.85, 0.0)
	body_a.add_child(col_a)
	w.add_child(body_a)
	w.body = body_a

	rig_a = AndroidScript.new()
	rig_a.name = "AdaAndroidA"
	rig_a.call("assemble", 1 << 19, false, true)
	body_a.add_child(rig_a)

	carry_mount_a = Node3D.new()
	carry_mount_a.name = "CarryMountA"
	carry_mount_a.position = Vector3(0.32, 1.05, -0.45)
	body_a.add_child(carry_mount_a)

	# Unit B (Sibling — dormant until crate opens or pre-woken in gen-1/art studio)
	body_b = CharacterBody3D.new()
	body_b.name = "UnitB"
	body_b.position = Vector3(1.5, 0.05, 5.0)
	body_b.collision_layer = 4
	body_b.collision_mask = 1
	var col_b := CollisionShape3D.new()
	var cap_b := CapsuleShape3D.new()
	cap_b.radius = 0.28
	cap_b.height = 1.65
	col_b.shape = cap_b
	col_b.position = Vector3(0.0, 0.85, 0.0)
	body_b.add_child(col_b)
	w.add_child(body_b)

	rig_b = AndroidScript.new()
	rig_b.name = "AdaAndroidB"
	rig_b.call("assemble", 1 << 19, false, true)
	body_b.add_child(rig_b)
	body_b.visible = sibling_woken

	camera = Camera3D.new()
	camera.name = "LabCamera"
	camera.fov = 54.0
	w.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 5.3, 6.9), Vector3(0.0, 1.0, -1.7), Vector3.UP)
	w.camera = camera
	camera.current = true

	constructed_root = Node3D.new()
	constructed_root.name = "ConstructedStructures"
	w.add_child(constructed_root)

	var raw_entries: Array[Dictionary] = []
	var bench_pos := Vector3(0.0, 0.0, -5.2)
	var bench_w := 5.6
	var charger_pos := Vector3(5.4, 0.0, -1.2)
	var cradle_pos := Vector3(-3.0, 0.0, -1.85)

	# Build stations declared in .world.json
	for st in world_doc.get("stations", []):
		var kind := str(st.get("kind", ""))
		var pxz: Array = st.get("pos_xz", [0.0, 0.0])
		var pos := Vector3(float(pxz[0]) * flip_x, 0.0, float(pxz[1]))

		if kind == "decoy_trickle_pad":
			var root_n := Node3D.new()
			root_n.name = "DecoyTricklePad"
			root_n.position = pos
			w.add_child(root_n)
			_add_box(root_n, "PadBase", Vector3(0.0, 0.03, 0.0), Vector3(1.25, 0.06, 1.25), _mat(Color("34393e"), 0.65, 0.3), false)
			_add_box(root_n, "PadGlow", Vector3(0.0, 0.065, 0.0), Vector3(0.95, 0.015, 0.95), _mat(Color("e6a23c"), 0.4, 0.1, Color("e6a23c"), 0.75), false)
			raw_entries.append({
				"role": "decoy_pad",
				"node": root_n,
				"pos": pos,
				"movable": false,
				"size_est_m": 1.25,
				"cap_charge": float(st.get("cap_charge", 46.0)),
			})

		elif kind == "severed_mains_charger":
			charger_pos = pos
			var ch_wrap := Node3D.new()
			ch_wrap.name = "SeveredMainsStation"
			ch_wrap.position = pos
			ch_wrap.rotation_degrees.y = float(st.get("facing_deg", -45.0)) * flip_x
			w.add_child(ch_wrap)
			charger_node = ChargerScene.instantiate()
			charger_node.set("mains_online", mains_restored or bool(st.get("mains_online", false)))
			ch_wrap.add_child(charger_node)
			var copper_live := _mat(Color("df8e48"), 0.25, 0.88, Color("ffaa44"), 0.45)
			repaired_bar_mesh = _add_box(charger_node, "InstalledBridgeBar", Vector3(0.0, 2.86, -0.02), Vector3(0.065, 0.86, 0.065), copper_live, false)
			repaired_bar_mesh.visible = mains_restored and not bool(st.get("mains_online", false))
			bridge_lamp_mat = _mat(Color("76e88a") if mains_restored else Color("454846"), 0.4, 0.1, Color("76e88a"), 1.0 if mains_restored else 0.0)
			_add_box(charger_node, "BridgeStatusBar", Vector3(0.0, 2.42, 0.06), Vector3(0.16, 0.04, 0.04), bridge_lamp_mat, false)
			raw_entries.append({
				"role": "severed_charger",
				"node": ch_wrap,
				"pos": pos,
				"movable": false,
				"size_est_m": 1.75,
			})

		elif kind == "sibling_crate_and_cradle":
			var crate_wrap := Node3D.new()
			crate_wrap.name = "SiblingCrateStation"
			crate_wrap.position = pos
			crate_wrap.rotation_degrees.y = 180.0
			w.add_child(crate_wrap)
			crate_node = CrateScene.instantiate()
			crate_wrap.add_child(crate_node)
			if sibling_woken:
				crate_node.call_deferred("break_panel", false)
				body_b.position = pos + Vector3(0.0, 0.05, 2.15)
			else:
				body_b.position = pos + Vector3(0.0, 0.05, 0.0)

			var coff: Array = st.get("cradle_offset_xz", [2.2, 1.55])
			cradle_pos = pos + Vector3(float(coff[0]) * flip_x, 0.0, float(coff[1]))
			var cradle_root := Node3D.new()
			cradle_root.name = "CareWakeCradle"
			cradle_root.position = cradle_pos
			w.add_child(cradle_root)
			_add_box(cradle_root, "CradlePlinth", Vector3(0.0, 0.42, 0.0), Vector3(0.68, 0.84, 0.48), _mat(Color("2e3338"), 0.6, 0.35), true)
			cradle_lamp_mat = _mat(Color("76e88a") if sibling_woken else Color("553a3a"), 0.45, 0.1, Color("76e88a") if sibling_woken else Color("c84444"), 1.2 if sibling_woken else 0.4)
			_add_box(cradle_root, "CradleBeacon", Vector3(0.0, 0.87, 0.0), Vector3(0.42, 0.06, 0.24), cradle_lamp_mat, false)
			raw_entries.append({
				"role": "wake_cradle",
				"node": cradle_root,
				"pos": cradle_pos,
				"crate_pos": pos,
				"movable": false,
				"size_est_m": 0.85,
				"acoustic_pulse_hz": float(st.get("acoustic_pulse_hz", 0.80)),
			})

		elif kind == "specimen_workbench":
			bench_pos = pos
			bench_w = float(st.get("width_m", 5.6))
			_add_box(w, "LabWorkbench", Vector3(pos.x, 0.42, pos.z), Vector3(bench_w, 0.84, 1.0), _mat(Color("525558"), 0.78, 0.2), true)

		elif kind == "coop_sync_plate":
			var ch := str(st.get("channel", "A"))
			var p_root := Node3D.new()
			p_root.name = "CoopPlate_" + ch
			p_root.position = pos
			w.add_child(p_root)
			_add_box(p_root, "Base", Vector3(0.0, 0.025, 0.0), Vector3(1.15, 0.05, 1.15), _mat(Color("2b3036"), 0.6, 0.35), false)
			var pmat := _mat(Color("45d8c8") if coop_gate_unlocked else Color("3b78b8"), 0.35, 0.15, Color("45d8c8") if coop_gate_unlocked else Color("3b78b8"), 0.9 if coop_gate_unlocked else 0.35)
			_add_box(p_root, "SensorDeck", Vector3(0.0, 0.06, 0.0), Vector3(0.86, 0.02, 0.86), pmat, false)
			if ch == "A":
				plate_a_mat = pmat
			else:
				plate_b_mat = pmat
			raw_entries.append({
				"role": "coop_plate_" + ch.to_lower(),
				"node": p_root,
				"pos": pos,
				"movable": false,
				"size_est_m": 1.15,
				"channel": ch,
			})

		elif kind == "modular_build_pad":
			var bp_sz: Array = st.get("size_xz", [3.6, 2.4])
			var bp := Node3D.new()
			bp.name = "ModularBuildPad"
			bp.position = pos
			w.add_child(bp)
			build_pad_mat = _mat(Color("46e896") if coop_gate_unlocked else Color("60584e"), 0.5, 0.2, Color("46e896"), 0.55 if coop_gate_unlocked else 0.0)
			_add_box(bp, "PadFrame", Vector3(0.0, 0.015, 0.0), Vector3(float(bp_sz[0]), 0.03, float(bp_sz[1])), _mat(Color("34383d"), 0.7, 0.3), false)
			_add_box(bp, "PadBorderN", Vector3(0.0, 0.035, -float(bp_sz[1]) * 0.5 + 0.04), Vector3(float(bp_sz[0]), 0.02, 0.08), build_pad_mat, false)
			_add_box(bp, "PadBorderS", Vector3(0.0, 0.035, float(bp_sz[1]) * 0.5 - 0.04), Vector3(float(bp_sz[0]), 0.02, 0.08), build_pad_mat, false)
			raw_entries.append({
				"role": "build_pad",
				"node": bp,
				"pos": pos,
				"movable": false,
				"size_est_m": float(bp_sz[0]),
			})

	# Floor bus cable connecting charger to wake cradle when crate exists
	if crate_node != null and charger_node != null:
		var bus_mid := (charger_pos + cradle_pos) * 0.5
		var bus_vec := cradle_pos - charger_pos
		var bus_bar := _add_box(w, "FloorPowerBus", Vector3(bus_mid.x, 0.014, bus_mid.z), Vector3(0.09, 0.028, bus_vec.length()), _mat(Color("4c4e4a"), 0.6, 0.5), false)
		bus_bar.rotation.y = atan2(bus_vec.x, bus_vec.z)

	# Workbench specimens (shuffled positions on the bench!)
	var specs: Array = world_doc.get("specimens", [])
	var n_specs := specs.size()
	if n_specs > 0:
		var slot_xs: Array[float] = []
		for i in range(n_specs):
			var frac := 0.0 if n_specs == 1 else (float(i) / float(n_specs - 1) - 0.5)
			slot_xs.append(frac * (bench_w - 1.1))
		for i in range(slot_xs.size() - 1, 0, -1):
			var j := rng.randi() % (i + 1)
			var tmp := slot_xs[i]
			slot_xs[i] = slot_xs[j]
			slot_xs[j] = tmp
		for i in range(n_specs):
			var spec: Dictionary = specs[i]
			var sz: Array = spec.get("size_m", [0.4, 0.08, 0.10])
			var sz_v := Vector3(float(sz[0]), float(sz[1]), float(sz[2]))
			var sp := Vector3(bench_pos.x + slot_xs[i], 0.84 + sz_v.y * 0.5, bench_pos.z)
			var holder := Node3D.new()
			holder.name = "Specimen_%d" % i
			holder.position = sp
			w.add_child(holder)
			var mesh_mat := _mat(Color(str(spec.get("color", "#888888"))), float(spec.get("roughness", 0.5)), float(spec.get("metallic", 0.0)))
			var m_node := _add_box(holder, "Mesh", Vector3.ZERO, sz_v, mesh_mat, false)
			raw_entries.append({
				"role": "specimen",
				"spec_id": str(spec.get("id", "spec_%d" % i)),
				"material_class": str(spec.get("material_class", "unknown")),
				"node": holder,
				"mesh": m_node,
				"pos": sp,
				"movable": true,
				"length_m": float(spec.get("length_m", sz_v.x)),
				"resistance_ohm": float(spec.get("contact_resistance_ohm", 1.0e9)),
				"thermal_fuse_amps": float(spec.get("thermal_fuse_amps", 0.0)),
				"melted": false,
				"size_est_m": float(spec.get("length_m", sz_v.x)),
			})

	# Spawn any already-constructed modular structures stored in the .world.json!
	for rec in constructed_records:
		_spawn_constructed_record(rec)

	# Randomly permute anonymous handles obj_0..obj_N
	var idxs: Array[int] = []
	for i in range(raw_entries.size()):
		idxs.append(i)
	for i in range(idxs.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp := idxs[i]
		idxs[i] = idxs[j]
		idxs[j] = tmp

	entities.clear()
	handle_order.clear()
	role_to_handle.clear()
	for pos_i in range(idxs.size()):
		var h_id := "obj_%d" % pos_i
		var ent: Dictionary = raw_entries[idxs[pos_i]]
		ent["handle"] = h_id
		entities[h_id] = ent
		handle_order.append(h_id)
		if ent["role"] != "specimen":
			role_to_handle[ent["role"]] = h_id


func _epos(ent: Dictionary) -> Vector3:
	var n: Node3D = ent["node"]
	return n.global_position if is_instance_valid(n) else ent["pos"]


func _xz(n: Node3D) -> Vector2:
	return Vector2(n.global_position.x, n.global_position.z)


func _plate_occupied(role_key: String) -> bool:
	if not role_to_handle.has(role_key):
		return false
	var p := _epos(entities[role_to_handle[role_key]])
	var p2 := Vector2(p.x, p.z)
	if _xz(body_a).distance_to(p2) <= 0.82:
		return true
	if sibling_woken and _xz(body_b).distance_to(p2) <= 0.82:
		return true
	return false


func _on_decoy_pad(body: CharacterBody3D) -> bool:
	if not role_to_handle.has("decoy_pad"):
		return false
	var p := _epos(entities[role_to_handle["decoy_pad"]])
	return _xz(body).distance_to(Vector2(p.x, p.z)) <= 0.88


func _on_charger_plate(body: CharacterBody3D) -> bool:
	if charger_node == null:
		return false
	var p := charger_node.to_global(Vector3(0.0, 0.0, 0.76))
	return _xz(body).distance_to(Vector2(p.x, p.z)) <= 1.00


func _obs_for_body(unit_id: String, body: CharacterBody3D, chg: float, prev_chg: float, carrying: String, outcome: Dictionary) -> Dictionary:
	var upos := body.global_position
	var sense_r := float(laws.get("sense_radius_m", 16.0))
	var perceived: Array[Dictionary] = []
	for h_id in handle_order:
		if h_id == carrying:
			continue
		var ent: Dictionary = entities[h_id]
		if ent.get("melted", false) and not ent["node"].visible:
			continue
		var ep := _epos(ent)
		var d := Vector2(ep.x - upos.x, ep.z - upos.z).length()
		if d <= sense_r:
			perceived.append({
				"handle": h_id,
				"rel_xz": [snappedf(ep.x - upos.x, 0.02), snappedf(ep.z - upos.z, 0.02)],
				"dist_m": snappedf(d, 0.02),
				"movable": bool(ent["movable"]),
				"size_est_m": snappedf(float(ent["size_est_m"]) + rng.randfn(0.0, 0.015), 0.02),
			})
	# Peer body observable ONLY when sibling is woken
	var peer_obs: Variant = null
	if sibling_woken:
		var other := body_b if unit_id == "unit_a" else body_a
		var op := other.global_position
		peer_obs = {
			"rel_xz": [snappedf(op.x - upos.x, 0.02), snappedf(op.z - upos.z, 0.02)],
			"dist_m": snappedf(Vector2(op.x - upos.x, op.z - upos.z).length(), 0.02),
			"heard_ping_hz": last_ping_hz if last_ping_sender != unit_id else 0.0,
		}
	return {
		"unit_id": unit_id,
		"alive": chg > 0.0,
		"charge": snappedf(chg, 0.05),
		"charge_delta": snappedf(chg - prev_chg, 0.05),
		"pos_xz": [snappedf(upos.x + rng.randfn(0.0, 0.02), 0.01), snappedf(upos.z + rng.randfn(0.0, 0.02), 0.01)],
		"carrying": carrying if not carrying.is_empty() else null,
		"peer": peer_obs,
		"perceived": perceived,
		"last_outcome": outcome,
	}


func _build_observation() -> Dictionary:
	## STRICT CLOSED MARKOV BLANKET: ZERO reward, ZERO names, ZERO roles!
	var units := {
		"unit_a": _obs_for_body("unit_a", body_a, charge_a, prev_charge_a, carrying_a, last_outcome_a),
	}
	if sibling_woken:
		units["unit_b"] = _obs_for_body("unit_b", body_b, charge_b, prev_charge_b, "", last_outcome_b)
	return {
		"step": step_idx,
		"units": units,
		"coop_gate_open": coop_gate_unlocked,
		"constructed_count": constructed_records.size(),
	}


func _move_body_toward(body: CharacterBody3D, target_xz: Vector2, is_a: bool, max_step_m := 1.85) -> float:
	var start_xz := _xz(body)
	var delta := target_xz - start_xz
	var dist := delta.length()
	if dist < 0.04:
		return 0.0
	var move_dist := minf(dist, max_step_m)
	var dir := delta / dist
	var substeps := 7
	var speed := move_dist / (float(substeps) * (1.0 / 60.0))
	body.rotation.y = atan2(-dir.x, -dir.y)
	for _s in range(substeps):
		body.velocity = Vector3(dir.x * speed, -4.0, dir.y * speed)
		body.move_and_slide()
		await physics_frame
	body.velocity = Vector3.ZERO
	var moved := start_xz.distance_to(_xz(body))
	var drain := moved * float(laws.get("charge_per_metre", 0.10))
	if is_a:
		total_dist_a += moved
		charge_a = clampf(charge_a - drain, 0.0, 100.0)
	else:
		total_dist_b += moved
		charge_b = clampf(charge_b - drain, 0.0, 100.0)
	return moved


func _goal_xz_for_entity(ent: Dictionary) -> Vector2:
	var ep := _epos(ent)
	var r: String = ent["role"]
	if r == "severed_charger" and charger_node != null:
		var pp := charger_node.to_global(Vector3(0.0, 0.0, 0.76))
		return Vector2(pp.x, pp.z)
	if ent["movable"]:
		return Vector2(ep.x, ep.z + 1.05)
	if r == "wake_cradle":
		return Vector2(ep.x, ep.z + 0.95)
	if r == "build_pad":
		return Vector2(ep.x, ep.z + 1.55)
	return Vector2(ep.x, ep.z)


func _exec_unit_action(unit_id: String, act: Dictionary) -> Dictionary:
	var is_a := unit_id == "unit_a"
	var body := body_a if is_a else body_b
	var chg := charge_a if is_a else charge_b
	if chg <= 0.0:
		return {"ok": false, "reason": "depleted"}
	var kind := str(act.get("action", "stand_wait"))
	var reach := float(laws.get("reach_radius_m", 2.40))

	match kind:
		"move_toward":
			var h_id := str(act.get("handle", ""))
			if not entities.has(h_id):
				return {"ok": false, "reason": "unknown_handle"}
			var moved := await _move_body_toward(body, _goal_xz_for_entity(entities[h_id]), is_a)
			return {"ok": true, "moved_m": snappedf(moved, 0.02)}

		"probe_touch":
			var h_id := str(act.get("handle", ""))
			if not entities.has(h_id):
				return {"ok": false, "reason": "unknown_handle"}
			var ent: Dictionary = entities[h_id]
			var ep := _epos(ent)
			var d := _xz(body).distance_to(Vector2(ep.x, ep.z))
			if d > reach:
				return {"ok": false, "reason": "out_of_reach", "dist_m": snappedf(d, 0.02)}
			var r: String = ent["role"]
			if ent["movable"]:
				# NOTE: thermal_fuse_amps is HIDDEN! Passive probe CANNOT detect oxidized under-load failure!
				return {
					"ok": true,
					"handle": h_id,
					"movable": true,
					"measured_length_m": snappedf(float(ent["length_m"]), 0.01),
					"contact_resistance_ohm": float(ent["resistance_ohm"]),
					"charred": bool(ent.get("melted", false)),
				}
			elif r == "decoy_pad":
				return {"ok": true, "handle": h_id, "open_circuit_v": 4.2, "ceiling_v_est": float(ent.get("cap_charge", 46.0))}
			elif r == "severed_charger":
				var v := float(laws.get("mains_voltage_v", 24.0))
				var rl := float(laws.get("load_resistance_ohm", 4.0))
				return {
					"ok": true,
					"handle": h_id,
					"open_circuit_v": v,
					"circuit_current_a": snappedf(v / (rl + 0.04), 0.02) if mains_restored else 0.0,
					"measured_gap_m": 0.0 if mains_restored else float(laws.get("gap_length_m", 0.70)),
					"mains_active": mains_restored,
				}
			elif r == "wake_cradle":
				return {
					"ok": true,
					"handle": h_id,
					"bus_voltage_v": float(laws.get("mains_voltage_v", 24.0)) if mains_restored else 0.0,
					"stored_charge_pct": snappedf(cradle_charge, 0.1),
					"required_charge_pct": float(laws.get("cradle_wake_charge_pct", 18.0)),
					"acoustic_pulse_hz": 0.0 if sibling_woken else float(ent.get("acoustic_pulse_hz", 0.80)),
					"enclosure_open": sibling_woken,
				}
			elif r == "coop_plate_a" or r == "coop_plate_b":
				var occ_a := _plate_occupied("coop_plate_a")
				var occ_b := _plate_occupied("coop_plate_b")
				return {
					"ok": true,
					"handle": h_id,
					"sync_plate": true,
					"plate_depressed": occ_a if r == "coop_plate_a" else occ_b,
					"paired_plate_depressed": occ_b if r == "coop_plate_a" else occ_a,
					"dual_lock_open": coop_gate_unlocked,
				}
			elif r == "build_pad":
				return {
					"ok": true,
					"handle": h_id,
					"fabrication_pad": true,
					"unlocked": coop_gate_unlocked,
					"constructed_count": constructed_records.size(),
				}
			return {"ok": true, "handle": h_id}

		"pick_up":
			if not is_a:
				return {"ok": false, "reason": "unit_b_no_carry"}
			var h_id := str(act.get("handle", ""))
			if not carrying_a.is_empty():
				return {"ok": false, "reason": "hands_full"}
			if not entities.has(h_id) or not bool(entities[h_id]["movable"]):
				return {"ok": false, "reason": "not_movable"}
			var ent: Dictionary = entities[h_id]
			if ent.get("melted", false):
				return {"ok": false, "reason": "specimen_fused_slag"}
			var d := _xz(body).distance_to(Vector2(_epos(ent).x, _epos(ent).z))
			if d > reach:
				return {"ok": false, "reason": "out_of_reach", "dist_m": snappedf(d, 0.02)}
			carrying_a = h_id
			var node: Node3D = ent["node"]
			node.reparent(carry_mount_a, false)
			node.position = Vector3.ZERO
			node.rotation = Vector3(0.0, 0.0, PI * 0.5)
			return {"ok": true, "carrying": h_id}

		"test_fit":
			if not is_a or carrying_a.is_empty():
				return {"ok": false, "reason": "nothing_carried"}
			var target_id := str(act.get("handle", ""))
			if not entities.has(target_id) or entities[target_id]["role"] != "severed_charger":
				return {"ok": false, "reason": "no_gap_socket"}
			var target: Dictionary = entities[target_id]
			var item: Dictionary = entities[carrying_a]
			var d := _xz(body).distance_to(Vector2(_epos(target).x, _epos(target).z))
			if d > reach + 0.6:
				return {"ok": false, "reason": "out_of_reach"}
			var gap := float(laws.get("gap_length_m", 0.70))
			var v := float(laws.get("mains_voltage_v", 24.0))
			var rl := float(laws.get("load_resistance_ohm", 4.0))
			var len_m := float(item["length_m"])
			var res_ohm := float(item["resistance_ohm"])
			var fuse_a := float(item["thermal_fuse_amps"])
			var mech_fit := len_m >= gap
			var load_failure := false
			var current_a := 0.0

			if mech_fit and res_ohm < float(laws.get("max_bridge_resistance_ohm", 2.0)):
				var draw_a := v / (rl + res_ohm)
				if draw_a > fuse_a:
					# HIDDEN UNDER-LOAD FAILURE! Specimen arcs and melts open under real 5.9A load!
					load_failure = true
					load_failures_observed += 1
					item["melted"] = true
					item["resistance_ohm"] = 1.0e9
					var item_node: Node3D = item["node"]
					item_node.reparent(world_root, false)
					item_node.global_position = body_a.global_position + Vector3(-0.55 * flip_x, 0.06, 0.35)
					item_node.rotation = Vector3(0.0, 0.4, 0.0)
					item["pos"] = item_node.global_position
					var mesh_n: MeshInstance3D = item["mesh"]
					mesh_n.material_override = _mat(Color("3a1612"), 0.85, 0.1, Color("d84822"), 0.7)
					carrying_a = ""
					if visual_mode and not shots_taken.has("load_fail"):
						shots_taken["load_fail"] = true
						var ch_p := charger_node.global_position
						await _capture("02_oxidized_load_falsification.png", ch_p + Vector3(-2.6 * flip_x, 2.3, 3.4), ch_p + Vector3(0.0, 1.4, 0.0))
				else:
					current_a = draw_a
					mains_restored = true
					charger_node.set("mains_online", true)
					charger_node.set("powered", true)
					charger_node.call("_refresh")
					repaired_bar_mesh.visible = true
					bridge_lamp_mat.albedo_color = Color("76e88a")
					bridge_lamp_mat.emission_enabled = true
					bridge_lamp_mat.emission = Color("76e88a")
					bridge_lamp_mat.emission_energy_multiplier = 1.2
					var item_node: Node3D = item["node"]
					item_node.visible = false
					carrying_a = ""
					if not ("mains_law: L>=0.70m AND R<2ohm AND fuse>=5.9A" in discovered_laws):
						discovered_laws.append("mains_law: L>=0.70m AND R<2ohm AND fuse>=5.9A")
			return {
				"ok": true,
				"tested_item": item["handle"],
				"mechanical_fit": mech_fit,
				"load_failure": load_failure,
				"fuse_blown": load_failure,
				"circuit_current_a": snappedf(current_a, 0.02),
				"mains_restored": mains_restored,
			}

		"transfer_charge":
			var target_id := str(act.get("handle", ""))
			if not entities.has(target_id) or entities[target_id]["role"] != "wake_cradle":
				return {"ok": false, "reason": "not_charge_sink"}
			var target: Dictionary = entities[target_id]
			var d := _xz(body).distance_to(Vector2(_epos(target).x, _epos(target).z))
			if d > reach:
				return {"ok": false, "reason": "out_of_reach"}
			if not mains_restored:
				return {"ok": false, "reason": "bus_unpowered"}
			if charge_a < 25.0:
				return {"ok": false, "reason": "insufficient_self_charge"}
			var gift := 20.0
			charge_a = clampf(charge_a - gift, 0.0, 100.0)
			cradle_charge += gift
			var opened_now := false
			if cradle_charge >= float(laws.get("cradle_wake_charge_pct", 18.0)) and not sibling_woken:
				sibling_woken = true
				opened_now = true
				crate_node.call("break_panel", false)
				var cp: Vector3 = target["crate_pos"]
				body_b.position = cp + Vector3(0.0, 0.05, 2.15)
				body_b.rotation_degrees.y = 0.0
				body_b.visible = true
				cradle_lamp_mat.albedo_color = Color("76e88a")
				cradle_lamp_mat.emission = Color("76e88a")
				cradle_lamp_mat.emission_energy_multiplier = 1.4
				if not ("collective_wake: mains_bus + 20pct_self_transfer" in discovered_laws):
					discovered_laws.append("collective_wake: mains_bus + 20pct_self_transfer")
			return {
				"ok": true,
				"transferred_pct": gift,
				"panel_opened": opened_now,
				"sibling_woken": sibling_woken,
			}

		"signal_ping":
			last_ping_hz = float(act.get("freq_hz", 440.0))
			last_ping_sender = unit_id
			return {"ok": true, "ping_hz": last_ping_hz}

		"build_module":
			if not coop_gate_unlocked:
				return {"ok": false, "reason": "fabrication_locked"}
			if not role_to_handle.has("build_pad"):
				return {"ok": false, "reason": "no_build_pad"}
			var pad_p := _epos(entities[role_to_handle["build_pad"]])
			var rel: Array = act.get("rel_xz", [0.0, 0.0])
			var sz: Array = act.get("size_m", [0.4, 1.0, 0.4])
			var rec := {
				"id": "mod_%02d_%s" % [constructed_records.size(), unit_id],
				"kind": str(act.get("kind", "block")),
				"pos_xz": [snappedf(pad_p.x + float(rel[0]), 0.02), snappedf(pad_p.z + float(rel[1]), 0.02)],
				"size_m": [float(sz[0]), float(sz[1]), float(sz[2])],
				"y_base": float(act.get("y_base", 0.0)),
				"color": str(act.get("color", "#46d8c8")),
				"author": unit_id,
			}
			constructed_records.append(rec)
			_spawn_constructed_record(rec)
			return {"ok": true, "built_id": rec["id"], "constructed_count": constructed_records.size()}

		"stand_wait", _:
			await physics_frame
			return {"ok": true, "waited": true}
	return {"ok": false, "reason": "unhandled"}


func _apply_passive_and_coop_physics() -> void:
	var idle := float(laws.get("idle_drain_per_step", 0.04))
	charge_a = clampf(charge_a - idle, 0.0, 100.0)
	if sibling_woken:
		charge_b = clampf(charge_b - idle, 0.0, 100.0)

	# Decoy trickle pad soft-capped at 46%
	if _on_decoy_pad(body_a):
		decoy_ticks += 1
		if charge_a < 46.0:
			charge_a = clampf(charge_a + minf(0.65, maxf(0.0, (46.0 - charge_a) * 0.45)), 0.0, 46.0)

	# Repaired mains charger
	if mains_restored and _on_charger_plate(body_a):
		charge_a = clampf(charge_a + 7.5, 0.0, 100.0)
		charger_node.call("_refresh")
	if mains_restored and sibling_woken and _on_charger_plate(body_b):
		charge_b = clampf(charge_b + 7.5, 0.0, 100.0)

	# Irreducibly two-body synchronized plates (4.8 m apart!)
	var occ_a := _plate_occupied("coop_plate_a")
	var occ_b := _plate_occupied("coop_plate_b")
	if plate_a_mat != null:
		plate_a_mat.emission_energy_multiplier = 1.3 if (occ_a or coop_gate_unlocked) else 0.3
	if plate_b_mat != null:
		plate_b_mat.emission_energy_multiplier = 1.3 if (occ_b or coop_gate_unlocked) else 0.3

	if occ_a and occ_b and not coop_gate_unlocked:
		coop_gate_unlocked = true
		if plate_a_mat != null:
			plate_a_mat.albedo_color = Color("46e896")
			plate_a_mat.emission = Color("46e896")
		if plate_b_mat != null:
			plate_b_mat.albedo_color = Color("46e896")
			plate_b_mat.emission = Color("46e896")
		if build_pad_mat != null:
			build_pad_mat.albedo_color = Color("46e896")
			build_pad_mat.emission_enabled = true
			build_pad_mat.emission = Color("46e896")
			build_pad_mat.emission_energy_multiplier = 0.85
		if not ("two_body_coop: simultaneous_plates_4.8m -> fabrication_unlocked" in discovered_laws):
			discovered_laws.append("two_body_coop: simultaneous_plates_4.8m -> fabrication_unlocked")
		if visual_mode and not shots_taken.has("coop"):
			shots_taken["coop"] = true
			await _capture("03_two_body_coop_unlock.png", Vector3(0.0, 5.1, 6.7), Vector3(0.0, 0.8, -0.8))


func _export_evolved_world(out_path: String) -> void:
	var evolved := world_doc.duplicate(true)
	var meta: Dictionary = evolved.get("meta", {})
	var prev_id := str(meta.get("id", "seed"))
	var prev_gen := int(meta.get("generation", 0))
	meta["lineage_parent"] = prev_id
	meta["generation"] = prev_gen + 1
	meta["id"] = "01_coop_commons_gen%d" % (prev_gen + 1)
	meta["title"] = "Epistemic Commons Arch & Repaired Bay (Gen %d · Agent-Evolved)" % (prev_gen + 1)
	meta["author"] = "Unit A (Model B) + Sibling Unit B (Autonomous QFEP Collective)"
	meta["evolved_seed"] = seed_val
	evolved["meta"] = meta
	evolved["state"] = {
		"mains_restored": mains_restored,
		"sibling_woken": sibling_woken,
		"coop_gate_unlocked": coop_gate_unlocked,
		"discovered_laws": discovered_laws,
		"load_failures_observed": load_failures_observed,
	}
	# Update charger station mains_online flag in evolved world
	for st in evolved.get("stations", []):
		if str(st.get("kind", "")) == "severed_mains_charger" and mains_restored:
			st["mains_online"] = true
	evolved["constructed_structures"] = constructed_records
	DirAccess.make_dir_recursive_absolute(out_path.get_base_dir())
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(evolved, "  ") + "\n")
		f.close()
		print("[small_world] SAVED_EVOLVED " + out_path)


func _capture(filename: String, cam_pos: Vector3, target: Vector3) -> void:
	var out_file := filename if filename.is_absolute_path() else capture_dir.path_join(filename)
	if out_file.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(out_file.get_base_dir())
	camera.look_at_from_position(cam_pos, target, Vector3.UP)
	camera.current = true
	for _i in range(6):
		await physics_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_file)


func _send_json(obj: Dictionary) -> void:
	if peer == null or peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	peer.put_data((JSON.stringify(obj) + "\n").to_utf8_buffer())


func run() -> void:
	if not _load_world_json():
		quit(2)
		return
	_build_world()
	for _i in range(10):
		await physics_frame

	# Snapshot-only mode: proves ANY saved .world.json reloads cleanly and renders in Godot 4.6 Vulkan!
	if not snapshot_only_path.is_empty():
		await _capture(snapshot_only_path, Vector3(0.0, 5.2, 6.8), Vector3(0.0, 1.1, -1.8))
		print("[small_world] SNAPSHOT_OK " + JSON.stringify({
			"world_id": world_doc.get("meta", {}).get("id", ""),
			"generation": world_doc.get("meta", {}).get("generation", 0),
			"mains_restored": mains_restored,
			"sibling_woken": sibling_woken,
			"coop_gate_unlocked": coop_gate_unlocked,
			"constructed_count": constructed_records.size(),
		}))
		quit(0)
		return

	if visual_mode:
		await _capture("01_seed_world.png", Vector3(0.0, 5.2, 6.8), Vector3(0.0, 1.0, -1.8))

	var err := server.listen(port, "127.0.0.1")
	if err != OK:
		push_error("[small_world] failed to listen on port %d" % port)
		quit(3)
		return
	print("[small_world] READY port=%d seed=%d world=%s" % [port, seed_val, world_path])

	var wait_t := 0.0
	while not server.is_connection_available() and wait_t < 30.0:
		await process_frame
		wait_t += 0.016
	if not server.is_connection_available():
		quit(4)
		return

	peer = server.take_connection()
	peer.set_no_delay(true)
	_send_json(_build_observation())

	var done := false
	while not done and step_idx < max_steps:
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		var avail := peer.get_available_bytes()
		if avail > 0:
			var got := peer.get_data(avail)
			if got[0] == OK:
				rx_buf += (got[1] as PackedByteArray).get_string_from_utf8()
		var nl := rx_buf.find("\n")
		if nl >= 0:
			var line := rx_buf.substr(0, nl).strip_edges()
			rx_buf = rx_buf.substr(nl + 1)
			if line.is_empty():
				continue
			var parsed = JSON.parse_string(line)
			if parsed is Dictionary:
				if bool(parsed.get("quit", false)) or str(parsed.get("action", "")) == "quit":
					done = true
					break
				prev_charge_a = charge_a
				prev_charge_b = charge_b
				var act_a: Dictionary = parsed.get("unit_a", parsed)
				last_outcome_a = await _exec_unit_action("unit_a", act_a)
				if sibling_woken and parsed.has("unit_b") and parsed["unit_b"] is Dictionary:
					last_outcome_b = await _exec_unit_action("unit_b", parsed["unit_b"])
				await _apply_passive_and_coop_physics()
				step_idx += 1
				await physics_frame
				_send_json(_build_observation())
		else:
			await process_frame

	if visual_mode and constructed_records.size() > 0:
		await _capture("04_evolved_commons_built.png", Vector3(0.0, 4.8, 6.4), Vector3(0.0, 1.2, -1.8))

	if not save_evolved_path.is_empty() and constructed_records.size() > 0:
		_export_evolved_world(save_evolved_path)

	if coop_gate_unlocked and constructed_records.size() > 0:
		Nervous.publish(209, "small_world_v2", {
			"seed": seed_val,
			"mains_restored": mains_restored,
			"load_failures_observed": load_failures_observed,
			"sibling_woken": sibling_woken,
			"coop_gate_unlocked": coop_gate_unlocked,
			"constructed_count": constructed_records.size(),
			"novelty_pulse": 1.0,
		})
		Nervous.save_snapshot()

	print("[small_world] SUMMARY " + JSON.stringify({
		"seed": seed_val,
		"steps": step_idx,
		"final_charge_a": snappedf(charge_a, 0.05),
		"final_charge_b": snappedf(charge_b, 0.05) if sibling_woken else 0.0,
		"alive_a": charge_a > 0.0,
		"decoy_ticks": decoy_ticks,
		"load_failures_observed": load_failures_observed,
		"mains_restored": mains_restored,
		"sibling_woken": sibling_woken,
		"coop_gate_unlocked": coop_gate_unlocked,
		"constructed_count": constructed_records.size(),
		"discovered_laws": discovered_laws,
	}))
	if peer != null:
		peer.disconnect_from_host()
	server.stop()
	quit(0)
