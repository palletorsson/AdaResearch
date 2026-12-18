# RoughRock.gd - Irregular polyhedron with rough surface
extends Node3D

# @identity
# essence: cube_vertices + deterministic_noise(seed) → irregular polyhedron — controlled randomness; enclosed in a tight glass crate, it exposes the wasted air of forcing an irregular stone into a packable box
# desire: learner sees a non-uniform organic shape and understands it as seeded perturbation of regular geometry — and, when crated, how little of its bounding box the stone actually fills
# critical_parameter: noise_seed — the same seed always produces the same rock; change it, get a different rock
# triggers: nothing at runtime — generated once at _ready() with a fixed seed for repeatability
# emerges: the concept of procedural generation from seed — infinite variation, deterministic replay; packing inefficiency vs. orthogonal crates
# needs: [rock_seed + roughness exposed as config axes [has], opt-in tight-fitting glass crate showing exact AABB + tangency contacts + packing ratio [has], missing VR controls — no live slider yet]
# relationships: sibling to all other static primitives; conceptual bridge to fractal/procgen sequences
# truth: nature's irregularity is not random — it is deterministic noise that we lack the seed to predict; a crate turns what cannot be packed into a box at the cost of empty air

const PlatonicStudy := preload("res://commons/void/platonic_study.gd")
const PrimitiveFinish := preload("res://commons/void/primitive_finish.gd")
const EdgeOutline := preload("res://commons/void/edge_outline.gd")
const BakedText := preload("res://commons/utils/baked_text_albedo.gd")

var base_color: Color = Color(0.0, 0.8, 0.0)  # Green from pride colors

# --- DNA (stage 2, promoted 2026-07-29) ---
# roughness: the amplitude of the deterministic perturbation. 0.0 shows the regular
#   polyhedron underneath — the claim "irregularity is seeded noise" turns off and you
#   see what it was noise ON. 0.05 is the shipped rock. Past ~0.2 the fixed face list
#   can no longer keep a convex hull and the rock reads as a shard cluster: the point
#   where "controlled randomness" stops being controlled.
@export var roughness: float = 0.05
# rock_seed: which rock out of the infinite deterministic family. 0 is the shipped one.
@export var rock_seed: int = 0

# Opt-in Void Tower glass-crate presentation (defaults leave existing bare grid-map
# placements byte-identical).
@export var glass_crate: bool = false
@export var crate_count: int = 1
@export var crate_scale: float = 1.0
@export var rock_finish: String = ""  # "" | "platonic" | "platonic_outline"

# Read by commons/void/primitive_pickup.gd when display_pickup == "specimens".
var specimens: Array[Node3D] = []

const RAIL_THICK := 0.014
const CORNER_SIZE := 0.028
const CRATE_PAD := 0.006  # 6 mm clearance so extreme vertices kiss the glass without Z-fighting

const BASE_POINTS: Array[Vector3] = [
	Vector3(0.3, 0.2, 0.1),
	Vector3(-0.2, 0.3, 0.15),
	Vector3(-0.25, -0.1, 0.25),
	Vector3(0.1, -0.3, 0.2),
	Vector3(0.25, -0.1, -0.2),
	Vector3(-0.1, 0.2, -0.3),
	Vector3(0.15, 0.35, -0.1),
	Vector3(-0.3, -0.2, -0.1),
]

const GROUP_PRESETS: Array[Dictionary] = [
	{"seed_offset": 0, "roughness": -1.0, "label": "S0"},     # uses authored rock_seed & roughness
	{"seed_offset": 2, "roughness": 0.15, "label": "S2"},     # rougher stone (more void)
	{"seed_offset": 7, "roughness": 0.00, "label": "BASE"},   # unperturbed polyhedron (stacked on S0)
]

var _built: bool = false
var _mesh_instance: MeshInstance3D = null
var _crate_root: Node3D = null

func _ready():
	_rebuild()
	_built = true

func _rebuild() -> void:
	_clear_generated()
	if glass_crate:
		_build_glass_crates()
	else:
		create_rough_rock()

func _clear_generated() -> void:
	if _mesh_instance and is_instance_valid(_mesh_instance):
		remove_child(_mesh_instance)
		_mesh_instance.queue_free()
		_mesh_instance = null
	if _crate_root and is_instance_valid(_crate_root):
		remove_child(_crate_root)
		_crate_root.queue_free()
		_crate_root = null
	specimens.clear()

func _sample_vertices(r_seed: int, r_rough: float) -> PackedVector3Array:
	var vertices := PackedVector3Array()
	for i in range(BASE_POINTS.size()):
		var point: Vector3 = BASE_POINTS[i]
		# Use the original deterministic hash function for consistency.
		var seed_val: int = i * 12345 + int(point.x * 1000) + int(point.y * 1000) + int(point.z * 1000)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_val + r_seed * 7919
		var rough_point: Vector3 = point + Vector3(
			rng.randf_range(-r_rough, r_rough),
			rng.randf_range(-r_rough, r_rough),
			rng.randf_range(-r_rough, r_rough)
		)
		vertices.append(rough_point)
	return vertices

func create_rough_rock():
	if _mesh_instance and is_instance_valid(_mesh_instance):
		remove_child(_mesh_instance)
		_mesh_instance.queue_free()
		_mesh_instance = null

	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices := _sample_vertices(rock_seed, roughness)

	# Original faces connecting points (kept verbatim when glass_crate == false).
	var faces = [
		[0, 1, 6], [1, 2, 3], [3, 4, 0], [4, 5, 6],
		[6, 1, 2], [2, 7, 3], [3, 7, 4], [4, 7, 5],
		[5, 7, 2], [2, 1, 5], [5, 1, 6], [6, 0, 4]
	]

	for face in faces:
		add_triangle_with_normal(st, vertices, face)

	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = st.commit()
	mesh_instance.name = "RoughRock"
	_apply_rock_material(mesh_instance)
	add_child(mesh_instance)
	_mesh_instance = mesh_instance

func _apply_rock_material(mesh_instance: MeshInstance3D) -> void:
	match rock_finish:
		"platonic":
			mesh_instance.material_override = PlatonicStudy.finish()
		"platonic_outline":
			mesh_instance.material_override = PlatonicStudy.finish()
			EdgeOutline.refresh(mesh_instance, 12.0)
		_:
			apply_queer_material(mesh_instance, base_color)

# Helper function to add triangle with calculated normal
func add_triangle_with_normal(st: SurfaceTool, vertices: Array, face: Array):
	var v0 = vertices[face[0]]
	var v1 = vertices[face[1]]  
	var v2 = vertices[face[2]]
	
	var face_center = (v0 + v1 + v2) / 3.0
	var normal = face_center.normalized()
	
	st.set_normal(normal)
	st.add_vertex(v0)
	st.set_normal(normal)
	st.add_vertex(v1)
	st.set_normal(normal)
	st.add_vertex(v2)

func apply_queer_material(mesh_instance: MeshInstance3D, color: Color):
	# Create shader material using the solid wireframe shader
	var material = ShaderMaterial.new()
	var shader = load("res://commons/resourses/shaders/SimpleGrid.gdshader")
	if shader:
		material.shader = shader
		
		# Set shader parameters
		material.set_shader_parameter("base_color", color)
		material.set_shader_parameter("edge_color", Color.WHITE)
		material.set_shader_parameter("edge_width", 1.5)
		material.set_shader_parameter("edge_sharpness", 2.0)
		material.set_shader_parameter("emission_strength", 1.0)
		
		mesh_instance.material_override = material
	else:
		# Fallback to standard material if shader not found
		var standard_material = StandardMaterial3D.new()
		standard_material.albedo_color = color
		standard_material.emission_enabled = true
		standard_material.emission = color * 0.3
		mesh_instance.material_override = standard_material

func set_base_color(color: Color):
	base_color = color
	var mesh_instance: MeshInstance3D = _mesh_instance
	if mesh_instance == null and get_child_count() > 0:
		mesh_instance = get_child(0) as MeshInstance3D
	if mesh_instance:
		apply_queer_material(mesh_instance, base_color)

func apply_grid_config(config_data: Dictionary) -> void:
	var rebuild: bool = false
	if config_data.has("roughness"):
		var new_roughness: float = float(config_data["roughness"])
		if not is_equal_approx(new_roughness, roughness):
			roughness = new_roughness
			rebuild = true
	if config_data.has("rock_seed"):
		var new_seed: int = int(config_data["rock_seed"])
		if new_seed != rock_seed:
			rock_seed = new_seed
			rebuild = true
	if config_data.has("glass_crate"):
		var want_crate: bool = bool(config_data["glass_crate"])
		if want_crate != glass_crate:
			glass_crate = want_crate
			rebuild = true
	if config_data.has("crate_count"):
		var new_count: int = clampi(int(config_data["crate_count"]), 1, 3)
		if new_count != crate_count:
			crate_count = new_count
			rebuild = true
	if config_data.has("crate_scale"):
		var new_scale: float = clampf(float(config_data["crate_scale"]), 0.35, 2.0)
		if not is_equal_approx(new_scale, crate_scale):
			crate_scale = new_scale
			rebuild = true
	if config_data.has("rock_finish"):
		var new_finish: String = str(config_data["rock_finish"]).strip_edges().to_lower()
		if new_finish != rock_finish:
			rock_finish = new_finish
			rebuild = true
	# Only rebuild when a value actually changed AND _ready already built once —
	# an unguarded rebuild here would re-generate every shipped placement.
	if rebuild and _built and is_inside_tree():
		_rebuild()

func _build_glass_crates() -> void:
	var root := Node3D.new()
	root.name = "GlassCrates"
	add_child(root)
	_crate_root = root

	var mats := _crate_materials()
	var count: int = clampi(crate_count, 1, GROUP_PRESETS.size())
	var built: Array[Dictionary] = []
	for i in range(count):
		var preset: Dictionary = GROUP_PRESETS[i]
		var r_seed: int = rock_seed + int(preset["seed_offset"])
		var r_rough: float = roughness if float(preset["roughness"]) < 0.0 else float(preset["roughness"])
		var sc: float = crate_scale * (0.86 if i == 2 else 1.0)
		var info: Dictionary = _build_single_crate(i, r_seed, r_rough, sc, str(preset["label"]), mats)
		built.append(info)
		var node: Node3D = info["node"]
		root.add_child(node)
		specimens.append(node)

	if count == 1:
		(built[0]["node"] as Node3D).position = Vector3.ZERO
	elif count == 2:
		var s0: Vector3 = built[0]["outer"]
		var s1: Vector3 = built[1]["outer"]
		var gap := 0.04
		(built[0]["node"] as Node3D).position = Vector3(-(s0.x + gap) * 0.5, 0.0, 0.0)
		(built[1]["node"] as Node3D).position = Vector3((s1.x + gap) * 0.5, 0.0, 0.0)
	else:
		# Two crates side by side on the slab, third stacked flush on top of crate 0:
		# only inside orthogonal glass boxes can irregular stones pack and stack.
		var s0: Vector3 = built[0]["outer"]
		var s1: Vector3 = built[1]["outer"]
		var gap := 0.04
		var x0: float = -(s1.x + gap) * 0.5
		var x1: float = (s0.x + gap) * 0.5
		(built[0]["node"] as Node3D).position = Vector3(x0, 0.0, 0.0)
		(built[1]["node"] as Node3D).position = Vector3(x1, 0.0, 0.0)
		(built[2]["node"] as Node3D).position = Vector3(x0, s0.y, 0.0)

func _build_single_crate(index: int, r_seed: int, r_rough: float, sc: float, tag: String, mats: Dictionary) -> Dictionary:
	var raw_pts := _sample_vertices(r_seed, r_rough)
	var scaled_pts := PackedVector3Array()
	var bmin := Vector3(INF, INF, INF)
	var bmax := Vector3(-INF, -INF, -INF)
	for p in raw_pts:
		var sp: Vector3 = p * sc
		scaled_pts.append(sp)
		bmin = bmin.min(sp)
		bmax = bmax.max(sp)

	var rock_size: Vector3 = bmax - bmin
	var rock_center: Vector3 = (bmin + bmax) * 0.5
	var inner_size: Vector3 = rock_size + Vector3.ONE * (CRATE_PAD * 2.0)
	# Corner blocks are the outermost dimension so feet rest flush on y = 0 and stack cleanly.
	var outer_size: Vector3 = inner_size + Vector3.ONE * CORNER_SIZE
	var rail_span: Vector3 = inner_size + Vector3.ONE * RAIL_THICK
	# Shift vertices so the crate's outer bottom rests flush on y = 0 and X/Z are centered.
	var crate_center := Vector3(0.0, outer_size.y * 0.5, 0.0)
	var shift: Vector3 = crate_center - rock_center
	var pts := PackedVector3Array()
	for sp in scaled_pts:
		pts.append(sp + shift)

	var crate := XRToolsPickable.new()
	crate.name = "RockCrate_%d" % index
	crate.collision_layer = 6
	crate.collision_mask = 7
	crate.mass = 0.6
	crate.continuous_cd = true
	crate.freeze = true
	crate.release_mode = XRToolsPickable.ReleaseMode.UNFROZEN
	var box_col := CollisionShape3D.new()
	box_col.name = "CrateBoxCollider"
	var box_shape := BoxShape3D.new()
	box_shape.size = outer_size
	box_col.shape = box_shape
	box_col.position = crate_center
	crate.add_child(box_col)

	# 1. Watertight, outward-CW convex hull of the exact stone vertices.
	var hull_info := _solid_hull(pts)
	var rock_mesh: ArrayMesh = hull_info["mesh"]
	var stone_vol: float = float(hull_info["volume"])
	var crate_vol: float = maxf(0.000001, inner_size.x * inner_size.y * inner_size.z)
	var stone_pct: int = clampi(roundi((stone_vol / crate_vol) * 100.0), 1, 99)
	var air_pct: int = 100 - stone_pct

	var rock_inst := MeshInstance3D.new()
	rock_inst.name = "RoughRock"
	rock_inst.mesh = rock_mesh
	var finish_mode: String = "platonic_outline" if rock_finish.is_empty() else rock_finish
	if finish_mode == "platonic":
		rock_inst.material_override = PlatonicStudy.finish()
	else:
		rock_inst.material_override = PlatonicStudy.finish()
		EdgeOutline.refresh(rock_inst, 12.0)
	crate.add_child(rock_inst)

	# 2. 12 steel edge rails + 8 corner blocks (batched into 2 draw calls;
	#    primitive_pickup.gd derives the exact orthogonal box collider from these).
	var hx: float = inner_size.x * 0.5
	var hy: float = inner_size.y * 0.5
	var hz: float = inner_size.z * 0.5
	var rail_st := SurfaceTool.new()
	rail_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bx := BoxMesh.new()
	bx.size = Vector3(rail_span.x, RAIL_THICK, RAIL_THICK)
	var by := BoxMesh.new()
	by.size = Vector3(RAIL_THICK, rail_span.y, RAIL_THICK)
	var bz := BoxMesh.new()
	bz.size = Vector3(RAIL_THICK, RAIL_THICK, rail_span.z)
	for sy in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			rail_st.append_from(bx, 0, Transform3D(Basis.IDENTITY, crate_center + Vector3(0.0, sy * hy, sz * hz)))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			rail_st.append_from(by, 0, Transform3D(Basis.IDENTITY, crate_center + Vector3(sx * hx, 0.0, sz * hz)))
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			rail_st.append_from(bz, 0, Transform3D(Basis.IDENTITY, crate_center + Vector3(sx * hx, sy * hy, 0.0)))
	var rails := MeshInstance3D.new()
	rails.name = "CrateFrame"
	rails.mesh = rail_st.commit()
	rails.material_override = mats["rail"]
	crate.add_child(rails)

	var corner_st := SurfaceTool.new()
	corner_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cb := BoxMesh.new()
	cb.size = Vector3.ONE * CORNER_SIZE
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				corner_st.append_from(cb, 0, Transform3D(Basis.IDENTITY, crate_center + Vector3(sx * hx, sy * hy, sz * hz)))
	var corners := MeshInstance3D.new()
	corners.name = "CrateCorners"
	corners.mesh = corner_st.commit()
	corners.material_override = mats["corner"]
	crate.add_child(corners)

	# 3. Clear glass box enclosure (skipped by primitive_finish & primitive_pickup colliders).
	var glass := MeshInstance3D.new()
	glass.name = "CrateGlass"
	var gbox := BoxMesh.new()
	gbox.size = inner_size
	glass.mesh = gbox
	glass.position = crate_center
	glass.material_override = mats["glass"]
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crate.add_child(glass)

	# 4. Six crimson tangency pads pinned to the glass where the stone's extreme
	#    vertices actually press against the box (the rest of the crate is air).
	var ext_pts: Array[Vector3] = [pts[0], pts[0], pts[0], pts[0], pts[0], pts[0]]
	for p in pts:
		if p.x < ext_pts[0].x: ext_pts[0] = p
		if p.x > ext_pts[1].x: ext_pts[1] = p
		if p.y < ext_pts[2].y: ext_pts[2] = p
		if p.y > ext_pts[3].y: ext_pts[3] = p
		if p.z < ext_pts[4].z: ext_pts[4] = p
		if p.z > ext_pts[5].z: ext_pts[5] = p
	var pad_st := SurfaceTool.new()
	pad_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pad_r: float = clampf(0.018 * sc, 0.012, 0.022)
	var pad_h := 0.006
	var pad_mesh := CylinderMesh.new()
	pad_mesh.top_radius = pad_r
	pad_mesh.bottom_radius = pad_r
	pad_mesh.height = pad_h
	pad_mesh.radial_segments = 16
	var face_specs: Array[Array] = [
		[Vector3(crate_center.x - hx, ext_pts[0].y, ext_pts[0].z), Basis(Vector3.UP, -Vector3.RIGHT, Vector3.BACK)],
		[Vector3(crate_center.x + hx, ext_pts[1].y, ext_pts[1].z), Basis(-Vector3.UP, Vector3.RIGHT, Vector3.BACK)],
		[Vector3(ext_pts[2].x, crate_center.y - hy, ext_pts[2].z), Basis(Vector3.RIGHT, -Vector3.UP, -Vector3.BACK)],
		[Vector3(ext_pts[3].x, crate_center.y + hy, ext_pts[3].z), Basis.IDENTITY],
		[Vector3(ext_pts[4].x, ext_pts[4].y, crate_center.z - hz), Basis(Vector3.RIGHT, Vector3.BACK, -Vector3.UP)],
		[Vector3(ext_pts[5].x, ext_pts[5].y, crate_center.z + hz), Basis(Vector3.RIGHT, -Vector3.BACK, Vector3.UP)],
	]
	for spec in face_specs:
		pad_st.append_from(pad_mesh, 0, Transform3D(spec[1], spec[0]))
	var pads := MeshInstance3D.new()
	pads.name = "ContactHighlight"
	pads.mesh = pad_st.commit()
	pads.material_override = mats["contact"]
	pads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crate.add_child(pads)

	# 5. Small front-bottom shipping spec plate showing exact solid-vs-air ratio.
	var plate_w: float = clampf(inner_size.x * 0.78, 0.24, 0.42)
	var plate_h := 0.036
	var plate_pos := Vector3(0.0, RAIL_THICK + plate_h * 0.5 + 0.004, crate_center.z + hz + 0.004)
	var plate := MeshInstance3D.new()
	plate.name = "SpecLabelPlate"
	var pbox := BoxMesh.new()
	pbox.size = Vector3(plate_w, plate_h, 0.006)
	plate.mesh = pbox
	plate.position = plate_pos
	plate.material_override = mats["plate"]
	crate.add_child(plate)
	var caption := "%s · %d%% STONE · %d%% AIR" % [tag, stone_pct, air_pct]
	var lbl := BakedText.make_label_mesh(caption, Color(0.95, 0.94, 0.91), Vector2(plate_w - 0.024, plate_h - 0.010), 2200, true, "bold")
	if lbl != null:
		lbl.name = "SpecLabel"
		lbl.position = plate_pos + Vector3(0.0, 0.0, 0.0045)
		crate.add_child(lbl)

	crate.set_meta("stone_pct", stone_pct)
	crate.set_meta("air_pct", air_pct)
	crate.set_meta("crate_size", outer_size)
	crate.set_meta("caption", caption)
	return {"node": crate, "outer": outer_size, "stone_pct": stone_pct, "air_pct": air_pct}

func _solid_hull(pts: PackedVector3Array) -> Dictionary:
	var raw: ArrayMesh = PrimitiveFinish.hull(pts)
	var centroid := Vector3.ZERO
	for p in pts:
		centroid += p
	centroid /= maxf(1.0, float(pts.size()))
	var arrays := raw.surface_get_arrays(0)
	var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vol := 0.0
	for t in range(0, vs.size(), 3):
		var a: Vector3 = vs[t]
		var b: Vector3 = vs[t + 1]
		var c: Vector3 = vs[t + 2]
		var n: Vector3 = (b - a).cross(c - a)
		if n.length() < 1e-8:
			continue
		n = n.normalized()
		if n.dot((a + b + c) / 3.0 - centroid) < 0.0:
			n = -n
		# Godot 4 front faces wind clockwise when viewed along -n ((b-a)x(c-a) . n < 0).
		if (b - a).cross(c - a).dot(n) > 0.0:
			var tmp: Vector3 = b
			b = c
			c = tmp
		st.set_normal(n); st.add_vertex(a)
		st.set_normal(n); st.add_vertex(b)
		st.set_normal(n); st.add_vertex(c)
		vol += absf((a - centroid).dot((b - centroid).cross(c - centroid))) / 6.0
	return {"mesh": st.commit(), "volume": vol}

func _crate_materials() -> Dictionary:
	var rail := StandardMaterial3D.new()
	rail.albedo_color = Color(0.14, 0.15, 0.17)
	rail.roughness = 0.52
	rail.metallic = 0.35

	var corner := StandardMaterial3D.new()
	corner.albedo_color = Color(0.28, 0.29, 0.32)
	corner.roughness = 0.42
	corner.metallic = 0.55

	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.84, 0.89, 0.92, 0.14)
	glass.roughness = 0.06
	glass.metallic = 0.05
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED

	var contact := StandardMaterial3D.new()
	contact.albedo_color = Color(0.82, 0.14, 0.20)  # F031-safe signal crimson tangency mark
	contact.roughness = 0.40
	contact.emission_enabled = true
	contact.emission = Color(0.82, 0.14, 0.20)
	contact.emission_energy_multiplier = 0.28

	var plate := StandardMaterial3D.new()
	plate.albedo_color = Color(0.10, 0.11, 0.13)
	plate.roughness = 0.65
	plate.metallic = 0.15

	return {"rail": rail, "corner": corner, "glass": glass, "contact": contact, "plate": plate}
