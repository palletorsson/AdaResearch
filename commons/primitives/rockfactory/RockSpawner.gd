# RockSpawner.gd - Spawns multiple simple dynamic rocks (each with a ConvexPolygonShape3D hull)
extends Node3D

const BakedText := preload("res://commons/utils/baked_text_albedo.gd")

@export var rock_count: int = 30
@export var spawn_area: Vector3 = Vector3(3.0, 2.0, 3.0)
@export var spawn_height: float = 3.5
@export var generation_seed: int = 0

# Opt-in Void Tower suspended glass packing hopper (defaults leave existing
# museum/grid-map placements untouched).
@export var glass_crate: bool = false
@export var hopper_size: Vector3 = Vector3(2.6, 2.6, 2.2)
@export var bridge_span: float = 6.36
@export var use_platonic_finish: bool = false

const BEAM_W := 0.11
const BEAM_H := 0.14
const RAIL_THICK := 0.036
const CORNER_SIZE := 0.068
const WALL_COLLIDER_THICK := 0.10
const FLOOR_COLLIDER_THICK := 0.08
const CATCH_WALL_EXTRA_H := 2.4

var rock_scene: PackedScene
var _built: bool = false
var _rocks_root: Node3D = null
var _hopper_root: Node3D = null
var _base_seed: int = 0

func _ready():
	rock_scene = preload("res://commons/primitives/rockfactory/SimpleDynamicRock.tscn")
	_base_seed = generation_seed
	if glass_crate:
		_build_hopper()
	spawn_rocks()
	_built = true

func get_floor_y() -> float:
	return BEAM_H if glass_crate else 0.0

func get_rocks() -> Array[RigidBody3D]:
	var out: Array[RigidBody3D] = []
	var parent_node: Node = _rocks_root if (_rocks_root != null and is_instance_valid(_rocks_root)) else self
	for child in parent_node.get_children():
		if child is RigidBody3D and is_instance_valid(child) and not child.is_queued_for_deletion():
			out.append(child as RigidBody3D)
	return out

func respawn_rocks(next_seed: int = -1) -> void:
	if next_seed >= 0:
		generation_seed = next_seed
	elif generation_seed != 0:
		generation_seed += 1
	else:
		generation_seed = 6088
	spawn_rocks()

func reset_rocks() -> void:
	generation_seed = _base_seed
	spawn_rocks()

func _clear_rocks() -> void:
	if _rocks_root != null and is_instance_valid(_rocks_root):
		remove_child(_rocks_root)
		_rocks_root.queue_free()
		_rocks_root = null
	# Also clear any bare rocks spawned directly under self before glass_crate turned on.
	for child in get_children():
		if child is RigidBody3D:
			remove_child(child)
			child.queue_free()

func spawn_rocks():
	if rock_scene == null:
		rock_scene = preload("res://commons/primitives/rockfactory/SimpleDynamicRock.tscn")
	_clear_rocks()
	var rng := RandomNumberGenerator.new()
	if generation_seed != 0:
		rng.seed = generation_seed
	else:
		rng.randomize()

	var host := Node3D.new()
	host.name = "Rocks"
	add_child(host)
	_rocks_root = host

	if glass_crate:
		_spawn_in_hopper(host, rng)
		return

	for i in range(rock_count):
		var rock = rock_scene.instantiate()
		rock.name = "SimpleDynamicRock_%d" % i
		rock.position = Vector3(
			rng.randf_range(-spawn_area.x / 2.0, spawn_area.x / 2.0),
			spawn_height + rng.randf_range(0.0, spawn_area.y),
			rng.randf_range(-spawn_area.z / 2.0, spawn_area.z / 2.0)
		)
		rock.rock_seed = rng.randi()
		host.add_child(rock)

func _spawn_in_hopper(host: Node3D, rng: RandomNumberGenerator) -> void:
	# Staggered 3D grid inside the hopper margins so Jolt never ejects overlapping
	# ConvexPolygonShape3D hulls out the top of the crate on spawn.
	var margin := 0.44
	var usable_x: float = maxf(0.4, hopper_size.x - margin * 2.0)
	var usable_z: float = maxf(0.4, hopper_size.z - margin * 2.0)
	var cols_x: int = maxi(1, int(floor(usable_x / 0.68)) + 1)
	var cols_z: int = maxi(1, int(floor(usable_z / 0.64)) + 1)
	var step_x: float = 0.0 if cols_x == 1 else usable_x / float(cols_x - 1)
	var step_z: float = 0.0 if cols_z == 1 else usable_z / float(cols_z - 1)
	var step_y := 0.66
	var base_y: float = BEAM_H + 0.48
	var per_layer: int = cols_x * cols_z
	for i in range(rock_count):
		var layer: int = i / per_layer
		var rem: int = i % per_layer
		var ix: int = rem % cols_x
		var iz: int = rem / cols_x
		var lx: float = (-usable_x * 0.5 + float(ix) * step_x) + rng.randf_range(-0.06, 0.06)
		var lz: float = (-usable_z * 0.5 + float(iz) * step_z) + rng.randf_range(-0.06, 0.06)
		var ly: float = base_y + float(layer) * step_y + rng.randf_range(-0.04, 0.04)
		var rock = rock_scene.instantiate()
		rock.name = "SimpleDynamicRock_%d" % i
		rock.rock_seed = rng.randi_range(1, 999999)
		rock.rock_radius = rng.randf_range(0.27, 0.36)
		rock.wiggle_amount = 0.085
		rock.use_platonic_finish = use_platonic_finish
		rock.position = Vector3(lx, ly, lz)
		host.add_child(rock)

func _build_hopper() -> void:
	if _hopper_root != null and is_instance_valid(_hopper_root):
		remove_child(_hopper_root)
		_hopper_root.queue_free()
		_hopper_root = null
	var root := Node3D.new()
	root.name = "GlassHopper"
	add_child(root)
	_hopper_root = root
	set_meta("mounted_interface", true)

	var rail_mat := _mat(Color(0.14, 0.15, 0.17), 0.52, 0.35)
	var corner_mat := _mat(Color(0.28, 0.29, 0.32), 0.42, 0.55)
	var plate_mat := _mat(Color(0.10, 0.11, 0.13), 0.65, 0.15)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.84, 0.89, 0.92, 0.14)
	glass_mat.roughness = 0.06
	glass_mat.metallic = 0.05
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var w: float = hopper_size.x
	var h: float = hopper_size.y
	var d: float = hopper_size.z
	var hx: float = w * 0.5
	var hy: float = h * 0.5
	var hz: float = d * 0.5
	var floor_y: float = BEAM_H
	var center := Vector3(0.0, floor_y + hy, 0.0)

	# 1. Twin dark-steel bridge cross-beams resting on the shaft's west & east concrete lips.
	if bridge_span > w:
		var beam_st := SurfaceTool.new()
		beam_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(bridge_span, BEAM_H, BEAM_W)
		var shoe := BoxMesh.new()
		shoe.size = Vector3(0.28, 0.036, 0.26)
		var shoe_x: float = bridge_span * 0.5 - 0.14
		for sz in [-1.0, 1.0]:
			beam_st.append_from(bmesh, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, BEAM_H * 0.5, sz * hz)))
			for sx in [-1.0, 1.0]:
				beam_st.append_from(shoe, 0, Transform3D(Basis.IDENTITY, Vector3(sx * shoe_x, 0.018, sz * hz)))
		var beams := MeshInstance3D.new()
		beams.name = "BridgeBeams"
		beams.mesh = beam_st.commit()
		beams.material_override = rail_mat
		root.add_child(beams)

	# 2. Batched 12-rail dark-steel crate frame + 8 corner blocks (matching roughrock's F008 crates).
	var rail_st := SurfaceTool.new()
	rail_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bx := BoxMesh.new(); bx.size = Vector3(w + RAIL_THICK, RAIL_THICK, RAIL_THICK)
	var by := BoxMesh.new(); by.size = Vector3(RAIL_THICK, h + RAIL_THICK, RAIL_THICK)
	var bz := BoxMesh.new(); bz.size = Vector3(RAIL_THICK, RAIL_THICK, d + RAIL_THICK)
	for sy in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			rail_st.append_from(bx, 0, Transform3D(Basis.IDENTITY, center + Vector3(0.0, sy * hy, sz * hz)))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			rail_st.append_from(by, 0, Transform3D(Basis.IDENTITY, center + Vector3(sx * hx, 0.0, sz * hz)))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			rail_st.append_from(bz, 0, Transform3D(Basis.IDENTITY, center + Vector3(sx * hx, sy * hy, 0.0)))
	var frame := MeshInstance3D.new()
	frame.name = "CrateFrame"
	frame.mesh = rail_st.commit()
	frame.material_override = rail_mat
	root.add_child(frame)

	var corner_st := SurfaceTool.new()
	corner_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cb := BoxMesh.new(); cb.size = Vector3.ONE * CORNER_SIZE
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				corner_st.append_from(cb, 0, Transform3D(Basis.IDENTITY, center + Vector3(sx * hx, sy * hy, sz * hz)))
	var corners := MeshInstance3D.new()
	corners.name = "CrateCorners"
	corners.mesh = corner_st.commit()
	corners.material_override = corner_mat
	root.add_child(corners)

	# 3. Clear glass enclosure: 4 vertical walls + glass floor (open top so rocks drop straight in;
	#    clear underside so visitors below on F007 can see the settled pile and gaps).
	var glass_st := SurfaceTool.new()
	glass_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p_fb := BoxMesh.new(); p_fb.size = Vector3(w, h, 0.008)
	var p_lr := BoxMesh.new(); p_lr.size = Vector3(0.008, h, d)
	var p_bot := BoxMesh.new(); p_bot.size = Vector3(w, 0.014, d)
	for sz in [-1.0, 1.0]:
		glass_st.append_from(p_fb, 0, Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.0, sz * hz)))
	for sx in [-1.0, 1.0]:
		glass_st.append_from(p_lr, 0, Transform3D(Basis.IDENTITY, center + Vector3(sx * hx, 0.0, 0.0)))
	glass_st.append_from(p_bot, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, floor_y + 0.007, 0.0)))
	var glass := MeshInstance3D.new()
	glass.name = "CrateGlass"
	glass.mesh = glass_st.commit()
	glass.material_override = glass_mat
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glass)

	# 4. Solid physics containment: glass floor + 4 tall invisible guide walls so 0 rocks escape.
	var body := StaticBody3D.new()
	body.name = "HopperCollider"
	body.collision_layer = 1
	body.collision_mask = 0
	var ch: float = h + CATCH_WALL_EXTRA_H
	_add_box_col(body, Vector3(w + WALL_COLLIDER_THICK * 2.0, FLOOR_COLLIDER_THICK, d + WALL_COLLIDER_THICK * 2.0), Vector3(0.0, floor_y - FLOOR_COLLIDER_THICK * 0.5 + 0.01, 0.0))
	for sz in [-1.0, 1.0]:
		_add_box_col(body, Vector3(w + WALL_COLLIDER_THICK * 2.0, ch, WALL_COLLIDER_THICK), Vector3(0.0, floor_y + ch * 0.5, sz * (hz + WALL_COLLIDER_THICK * 0.5)))
	for sx in [-1.0, 1.0]:
		_add_box_col(body, Vector3(WALL_COLLIDER_THICK, ch, d + WALL_COLLIDER_THICK * 2.0), Vector3(sx * (hx + WALL_COLLIDER_THICK * 0.5), floor_y + ch * 0.5, 0.0))
	root.add_child(body)

	# 5. Subtle shipping stencil plates on both north (-Z) and south (+Z) lower beams.
	var caption := "ROCK HOPPER · %d STONES · CONVEX HULLS" % rock_count
	var pw := 1.08
	var ph := 0.082
	for sz in [-1.0, 1.0]:
		var plate := MeshInstance3D.new()
		plate.name = "SpecPlate_%s" % ("S" if sz > 0.0 else "N")
		var pm := BoxMesh.new(); pm.size = Vector3(pw, ph, 0.010)
		plate.mesh = pm
		plate.position = Vector3(0.0, BEAM_H * 0.5, sz * (hz + BEAM_W * 0.5 + 0.006))
		plate.material_override = plate_mat
		root.add_child(plate)
		var lbl := BakedText.make_label_mesh(caption, Color(0.95, 0.94, 0.91), Vector2(pw - 0.06, ph - 0.022), 2000, true, "bold")
		if lbl != null:
			lbl.name = "SpecLabel_%s" % ("S" if sz > 0.0 else "N")
			lbl.position = Vector3(0.0, BEAM_H * 0.5, sz * (hz + BEAM_W * 0.5 + 0.013))
			if sz < 0.0:
				lbl.rotation_degrees.y = 180.0
			root.add_child(lbl)

func _add_box_col(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)

func _mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func apply_grid_config(config: Dictionary):
	"""Apply configuration from grid system"""
	var rebuild := false
	if config.has("rock_count"):
		var nc: int = maxi(1, int(config["rock_count"]))
		if nc != rock_count:
			rock_count = nc
			rebuild = true
	if config.has("spawn_height"):
		var nh := float(config["spawn_height"])
		if not is_equal_approx(nh, spawn_height):
			spawn_height = nh
			rebuild = true
	if config.has("spawn_area_x"):
		spawn_area.x = float(config["spawn_area_x"])
	if config.has("spawn_area_y"):
		spawn_area.y = float(config["spawn_area_y"])
	if config.has("spawn_area_z"):
		spawn_area.z = float(config["spawn_area_z"])
	if config.has("generation_seed"):
		var ns := int(config["generation_seed"])
		if ns != generation_seed:
			generation_seed = ns
			rebuild = true
	if config.has("glass_crate"):
		var wg := bool(config["glass_crate"])
		if wg != glass_crate:
			glass_crate = wg
			rebuild = true
	if config.has("hopper_w"):
		hopper_size.x = clampf(float(config["hopper_w"]), 1.2, 5.2)
		rebuild = true
	if config.has("hopper_h"):
		hopper_size.y = clampf(float(config["hopper_h"]), 1.0, 4.2)
		rebuild = true
	if config.has("hopper_d"):
		hopper_size.z = clampf(float(config["hopper_d"]), 1.2, 4.2)
		rebuild = true
	if config.has("bridge_span"):
		bridge_span = float(config["bridge_span"])
		rebuild = true
	if config.has("use_platonic_finish"):
		var wp := bool(config["use_platonic_finish"])
		if wp != use_platonic_finish:
			use_platonic_finish = wp
			rebuild = true
	_base_seed = generation_seed
	if rebuild and _built and is_inside_tree():
		if glass_crate:
			_build_hopper()
		spawn_rocks()
