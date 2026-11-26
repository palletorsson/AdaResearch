class_name FadingLiquidSurface
extends Node3D
## Stage 2 (Forces) — Fading pink liquid residue splashed on walls, floors, and props.
## Every splatter ages, shrinks slightly, and evaporates smoothly to alpha 0.0.
## Leaves ZERO solid collision — pure momentum + surface stain before Isosurfaces gives it form.

const MAX_SPLATS := 512

var _mesh_inst: MultiMeshInstance3D
var _mm: MultiMesh
var _splats: Array[Dictionary] = []
var _next_slot := 0
static var _quad_mesh: QuadMesh

static func ensure_in(parent: Node) -> Node3D:
	if parent == null:
		return null
	var existing := parent.get_node_or_null("ExtinguisherFadingLiquid")
	if is_instance_valid(existing):
		return existing as Node3D
	var script_res := load("res://commons/artifacts/fire_extinguisher/fading_liquid_surface.gd")
	var node: Node3D = script_res.new()
	node.name = "ExtinguisherFadingLiquid"
	parent.add_child(node)
	return node

func _ready() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = _get_quad_mesh()
	_mm.instance_count = MAX_SPLATS
	_mm.visible_instance_count = MAX_SPLATS
	_splats.resize(MAX_SPLATS)
	var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -9999.0, 0.0))
	for i in MAX_SPLATS:
		_splats[i] = {"alive": false}
		_mm.set_instance_transform(i, hidden)
		_mm.set_instance_color(i, Color(1.0, 0.2, 0.6, 0.0))

	_mesh_inst = MultiMeshInstance3D.new()
	_mesh_inst.name = "LiquidSplats"
	_mesh_inst.multimesh = _mm
	_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_inst.extra_cull_margin = 128.0
	add_child(_mesh_inst)

func add_splat(world_pos: Vector3, world_normal: Vector3, radius: float, color: Color, lifetime_s: float = 7.0) -> void:
	if world_normal.is_zero_approx():
		return
	var n := world_normal.normalized()
	var up := Vector3.FORWARD if absf(n.dot(Vector3.UP)) > 0.98 else Vector3.UP
	var base_basis := Basis.looking_at(-n, up)
	var pos := world_pos + n * 0.004
	var idx := _next_slot
	_next_slot = (_next_slot + 1) % MAX_SPLATS
	_splats[idx] = {
		"alive": true,
		"pos": pos,
		"basis": base_basis,
		"radius": maxf(radius, 0.04),
		"color": Color(color.r, color.g, color.b, 0.92),
		"age": 0.0,
		"lifetime": maxf(lifetime_s, 0.5),
	}
	_write_slot(idx, 1.0)

func advance(delta: float) -> void:
	if _mm == null:
		return
	var hidden := Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, -9999.0, 0.0))
	for i in MAX_SPLATS:
		var s: Dictionary = _splats[i]
		if not bool(s.get("alive", false)):
			continue
		var age := float(s["age"]) + delta
		var life := float(s["lifetime"])
		if age >= life:
			s["alive"] = false
			_mm.set_instance_transform(i, hidden)
			_mm.set_instance_color(i, Color(1.0, 0.2, 0.6, 0.0))
		else:
			s["age"] = age
			var remain := clampf(1.0 - age / life, 0.0, 1.0)
			_write_slot(i, remain)

func _process(delta: float) -> void:
	advance(delta)

func _write_slot(idx: int, remain: float) -> void:
	var s: Dictionary = _splats[idx]
	var r := float(s["radius"]) * (0.68 + 0.32 * sqrt(remain))
	var b: Basis = (s["basis"] as Basis).scaled_local(Vector3(r * 2.0, r * 2.0, 1.0))
	_mm.set_instance_transform(idx, Transform3D(b, s["pos"]))
	var c: Color = s["color"]
	var alpha := c.a * remain * remain
	_mm.set_instance_color(idx, Color(c.r, c.g, c.b, alpha))

func active_count() -> int:
	var n := 0
	for s in _splats:
		if bool(s.get("alive", false)):
			n += 1
	return n

func mean_alpha() -> float:
	var total := 0.0
	var count := 0
	for s in _splats:
		if bool(s.get("alive", false)):
			var remain := clampf(1.0 - float(s["age"]) / float(s["lifetime"]), 0.0, 1.0)
			total += float((s["color"] as Color).a) * remain * remain
			count += 1
	return total / float(count) if count > 0 else 0.0

static func _get_quad_mesh() -> QuadMesh:
	if _quad_mesh != null:
		return _quad_mesh
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 0.92, 0.96, 0.85),
		Color(1.0, 0.85, 0.92, 0.35),
		Color(1.0, 0.85, 0.92, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	tex.gradient = ramp
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = false
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	q.material = mat
	_quad_mesh = q
	return q
