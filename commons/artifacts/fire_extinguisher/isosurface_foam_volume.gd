class_name IsosurfaceFoamVolume
extends Node3D
## Stage 3 & 4 (Isosurfaces + Boolean Surfaces) — Real-time GPU Marching Cubes foam volume.
## Inspired by Valve's Half-Life 2: Episode 3 Ice Gun demo: sprayed deposits inject
## opSmoothUnion (+radius) or Boolean subtraction (-radius) blobs into MarchingCubesSculpt.glsl,
## materialising glowing, translucent frosted pink-aqua geometry with live Jolt trimesh collision.

const SculptGen = preload("res://algorithms/proceduralgeneration/isosurfaces/marchingcave/Scripts/TerrainGeneratorSculpt.gd")
const FoamShader = preload("res://commons/artifacts/fire_extinguisher/foam_isosurface.gdshader")

@export var volume_span: float = 9.0
@export var iso_level: float = 0.0
@export var core_color: Color = Color("ff4ca6")
@export var rim_color: Color = Color("38f6e8")

var _sculpt: Node = null
var _anchored := false
var _dirty := false
var _rebuild_cooldown := 0.0
var _mat: ShaderMaterial

static func ensure_in(parent: Node) -> Node3D:
	if parent == null:
		return null
	var existing := parent.get_node_or_null("ExtinguisherFoamVolume")
	if is_instance_valid(existing):
		return existing as Node3D
	var script_res := load("res://commons/artifacts/fire_extinguisher/isosurface_foam_volume.gd")
	var node: Node3D = script_res.new()
	node.name = "ExtinguisherFoamVolume"
	parent.add_child(node)
	return node

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = FoamShader
	_mat.set_shader_parameter("core_color", core_color)
	_mat.set_shader_parameter("rim_color", rim_color)
	_mat.set_shader_parameter("emission_strength", 0.78)

func _ensure_sculpt(anchor_world: Vector3) -> void:
	if is_instance_valid(_sculpt):
		return
	var snapped := Vector3(
		roundf(anchor_world.x * 2.0) * 0.5,
		maxf(1.5, roundf(anchor_world.y * 2.0) * 0.5),
		roundf(anchor_world.z * 2.0) * 0.5
	)
	_sculpt = SculptGen.new()
	_sculpt.name = "MarchingFoamMesh"
	_sculpt.seed_blobs_on_ready = false
	_sculpt.chunk_scale = volume_span
	_sculpt.iso_level = iso_level
	_sculpt.center_position = snapped
	_sculpt.invert_faces = true
	_sculpt.continuous_update = false
	_sculpt.material_override = _mat
	add_child(_sculpt)
	_sculpt.set_process(false)
	_anchored = true

func set_tint(core: Color, rim: Color) -> void:
	core_color = core
	rim_color = rim
	if _mat != null:
		_mat.set_shader_parameter("core_color", core_color)
		_mat.set_shader_parameter("rim_color", rim_color)

func deposit_foam(world_pos: Vector3, radius: float = 0.34, immediate: bool = false) -> void:
	_ensure_sculpt(world_pos)
	var local_p := to_local(world_pos)
	_sculpt.add_blob(local_p, absf(radius))
	_dirty = true
	if immediate:
		rebuild_now()

func carve_foam(world_pos: Vector3, radius: float = 0.38, immediate: bool = false) -> void:
	if not is_instance_valid(_sculpt):
		return
	var local_p := to_local(world_pos)
	_sculpt.add_blob(local_p, -absf(radius))
	_dirty = true
	if immediate:
		rebuild_now()

func clear_foam() -> void:
	if not is_instance_valid(_sculpt):
		return
	_sculpt.clear_blobs()
	rebuild_now()

func rebuild_now() -> void:
	if not is_instance_valid(_sculpt):
		return
	if _sculpt.rendering_device == null:
		return
	_dirty = false
	_rebuild_cooldown = 0.06
	_sculpt.run_compute()
	_sculpt.fetch_and_process_compute_data()
	_sculpt.create_mesh()
	# Guarantee the generated trimesh collider sits on layer 1 (walkable & raycastable).
	for child in _sculpt.get_children():
		if child is StaticBody3D:
			var sb := child as StaticBody3D
			sb.collision_layer = 1
			sb.collision_mask = 1
			sb.add_to_group("extinguisher_foam_bodies")

func _process(delta: float) -> void:
	if _rebuild_cooldown > 0.0:
		_rebuild_cooldown -= delta
	if _dirty and _rebuild_cooldown <= 0.0:
		rebuild_now()

func blob_count() -> int:
	return _sculpt.blobs_array.size() if is_instance_valid(_sculpt) else 0

func triangle_count() -> int:
	return int(_sculpt.num_triangles) if is_instance_valid(_sculpt) else 0

func has_collision_body() -> bool:
	if not is_instance_valid(_sculpt):
		return false
	for child in _sculpt.get_children():
		if child is StaticBody3D:
			for sub in child.get_children():
				if sub is CollisionShape3D and (sub as CollisionShape3D).shape != null:
					return true
	return false

func export_blobs() -> Array:
	var out: Array = []
	if not is_instance_valid(_sculpt):
		return out
	for b: Vector4 in _sculpt.blobs_array:
		out.append([snappedf(b.x, 0.001), snappedf(b.y, 0.001), snappedf(b.z, 0.001), snappedf(b.w, 0.001)])
	return out

func import_blobs(entries: Array) -> void:
	if entries.is_empty():
		return
	var first: Array = entries[0]
	_ensure_sculpt(Vector3(float(first[0]), float(first[1]), float(first[2])))
	_sculpt.clear_blobs()
	for entry in entries:
		var arr: Array = entry
		if arr.size() >= 4:
			_sculpt.add_blob(Vector3(float(arr[0]), float(arr[1]), float(arr[2])), float(arr[3]))
	rebuild_now()

func _exit_tree() -> void:
	if is_instance_valid(_sculpt) and _sculpt.has_method("release"):
		_sculpt.release()
