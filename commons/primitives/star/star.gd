# Star.gd - 5-pointed star shape from vertex/face arrays (fits within 1,1,1)
#
# @identity
# essence: a five-pointed star built from an explicit list of 22 vertices and the triangle faces that bind them
# desire: learner grasps that a recognizable shape is nothing but data — a table of points and a table of faces
# critical_parameter: the vertex array — move one number and the star deforms; the form lives in the coordinates
# triggers: constructs its mesh on ready via SurfaceTool from the hardcoded vertex/face arrays
# emerges: the insight that "shape" is not drawn but declared — geometry is a data structure before it is an image
# needs: [builds mesh + collision from arrays [has], points + waist_radius exposed as config axes [has], opt-in RamsStationTemplates parameter deck + compact plinth for small Void Tower exhibit [has], missing grabbable vertices to let the learner edit the data]
# relationships: an applied triangle — every face is a triangle; a bridge from primitive faces to named forms
# truth: a star is not drawn — it is a specific list of vertices and the faces that connect them; form is data
extends Node3D

const RamsTemplates := preload("res://commons/ui/rams_station_templates.gd")
const StationPlinthScript := preload("res://commons/artifacts/station/station_plinth.gd")
const PlatonicStudy := preload("res://commons/void/platonic_study.gd")
const EdgeOutline := preload("res://commons/void/edge_outline.gd")

var base_color: Color = Color(1.0, 0.9, 0.2)  # Golden yellow

# --- DNA (stage 2, promoted 2026-07-29) ---
# The shipped 22-vertex table is not arbitrary: reading it back, the rim is ten points
# at 36-degree steps alternating radius 0.25 and 0.50 at z = +/-0.125. The "specific
# list" is the output of a rule, so the two constants inside that rule are the axes.
#
# points: how many arms. 5 is the shipped star. At 4 it reads as a compass rose, at 12
#   as a sun/gear — the question of when a star stops being a star and becomes a wheel.
@export var points: int = 5
# waist_radius: how deep the notch between arms cuts, against a fixed 0.5 outer radius.
#   0.25 is shipped. Near 0.45 the arms vanish into a polygon; near 0.10 they become
#   needles. This is the knob that decides "star" versus "disc" versus "asterisk".
@export var waist_radius: float = 0.25

# Presentation / Void Tower interface options (plain exports; defaults leave the
# shipped bare 1 m star byte-identical for existing grid-map placements).
@export var star_radius: float = 0.5
@export var half_thickness: float = 0.125
@export var show_controls: bool = false
@export var star_finish: String = ""  # "" | "platonic" | "platonic_outline"
@export var auto_turn: bool = false

const OUTER_RADIUS: float = 0.5
const HALF_THICKNESS: float = 0.125
const POINTS_STEPS: Array[int] = [4, 5, 6, 8, 12]
const WAIST_STEPS: Array[float] = [0.10, 0.25, 0.35, 0.45]
const RADIUS_STEPS: Array[float] = [0.14, 0.20, 0.28]
const DEPTH_STEPS: Array[float] = [0.05, 0.125, 0.24]
const PLINTH_Z: float = -0.34
const PLINTH_TOP_Y: float = 1.16
const PLINTH_CAP_M: float = 0.42
const STAR_PIVOT_Y: float = 1.50
const LECTERN_Z: float = 0.28
const TURN_SPEED: float = 0.55

var _built: bool = false
var _mesh_instance: MeshInstance3D = null
var _static_body: StaticBody3D = null
var _default_material: Material = null
var _preserved_material: Material = null
var _station_root: Node3D = null
var _star_pivot: Node3D = null
var _console: Node3D = null
var _syncing_console: bool = false
var _defaults: Dictionary = {}

func _ready():
	set_process(false)
	if show_controls:
		_ensure_station()
	create_star()
	_built = true
	if show_controls:
		_sync_console()
		set_process(auto_turn)

func _process(delta: float) -> void:
	if _star_pivot != null and is_instance_valid(_star_pivot) and auto_turn:
		_star_pivot.rotation.y += delta * TURN_SPEED

func create_star():
	# Preserve an externally applied material (e.g. primitive_finish.gd) across rebuilds.
	if _mesh_instance and is_instance_valid(_mesh_instance):
		var cur_mat: Material = _mesh_instance.material_override
		if cur_mat != null and cur_mat != _default_material and star_finish.is_empty():
			_preserved_material = cur_mat
		var old_parent: Node = _mesh_instance.get_parent()
		if old_parent != null:
			old_parent.remove_child(_mesh_instance)
		_mesh_instance.queue_free()
		_mesh_instance = null
	if _static_body and is_instance_valid(_static_body):
		var old_body_parent: Node = _static_body.get_parent()
		if old_body_parent != null:
			old_body_parent.remove_child(_static_body)
		_static_body.queue_free()
		_static_body = null

	var host: Node3D = _star_pivot if (_star_pivot != null and is_instance_valid(_star_pivot)) else self
	var fix_winding: bool = not star_finish.is_empty()

	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var vertices = create_star_vertices()
	var faces = create_star_faces()

	for face in faces:
		add_triangle_with_normal(st, vertices, face, fix_winding)

	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = st.commit()
	mesh_instance.name = "StarMesh"
	if show_controls:
		# Orient one tip straight up in the stationed exhibit so 4/5/6/8/12 read upright.
		mesh_instance.rotation.z = PI * 0.5 - PI / float(maxi(3, points))
	_apply_star_material(mesh_instance)
	host.add_child(mesh_instance)
	_mesh_instance = mesh_instance

	create_collision(host)

func create_star_vertices() -> Array:
	# Default path returns the literal shipped table verbatim, so every existing
	# placement gets byte-identical geometry — no float drift from regeneration.
	if points == 5 \
			and is_equal_approx(waist_radius, 0.25) \
			and is_equal_approx(star_radius, OUTER_RADIUS) \
			and is_equal_approx(half_thickness, HALF_THICKNESS):
		return _shipped_star_vertices()
	return _generated_star_vertices()

func _generated_star_vertices() -> Array:
	# Same rule the shipped table encodes, opened up to any arm count, waist, radius and thickness.
	var outer: float = clampf(star_radius, 0.08, 1.5)
	var ratio: float = outer / OUTER_RADIUS
	var inner: float = clampf(waist_radius, 0.05, OUTER_RADIUS - 0.02) * ratio
	var hz: float = clampf(half_thickness, 0.015, 0.40) * ratio
	var vertices = [
		Vector3(0.0, 0.0, hz),    # 0 - center top
		Vector3(0.0, 0.0, -hz),   # 1 - center bottom
	]
	var rim_count: int = max(3, points) * 2
	for k in range(rim_count):
		var angle: float = TAU * float(k) / float(rim_count)
		var radius: float = inner if k % 2 == 0 else outer
		var x: float = cos(angle) * radius
		var y: float = sin(angle) * radius
		vertices.append(Vector3(x, y, hz))
		vertices.append(Vector3(x, y, -hz))
	return vertices

func _shipped_star_vertices() -> Array:
	# Original vertex array (22 vertices) - 5-pointed star with thickness
	var vertices = [
		Vector3(0.00000000e+00, 0.00000000e+00, 1.25000000e-01),      # 0 - center top
		Vector3(0.00000000e+00, 0.00000000e+00, -1.25000000e-01),     # 1 - center bottom
		Vector3(2.50000000e-01, 0.00000000e+00, 1.25000000e-01),      # 2
		Vector3(2.50000000e-01, 0.00000000e+00, -1.25000000e-01),     # 3
		Vector3(4.04508501e-01, 2.93892652e-01, 1.25000000e-01),      # 4
		Vector3(4.04508501e-01, 2.93892652e-01, -1.25000000e-01),     # 5
		Vector3(7.72542953e-02, 2.37764120e-01, 1.25000000e-01),      # 6
		Vector3(7.72542953e-02, 2.37764120e-01, -1.25000000e-01),     # 7
		Vector3(-1.54508516e-01, 4.75528270e-01, 1.25000000e-01),     # 8
		Vector3(-1.54508516e-01, 4.75528270e-01, -1.25000000e-01),    # 9
		Vector3(-2.02254280e-01, 1.46946251e-01, 1.24999993e-01),     # 10
		Vector3(-2.02254280e-01, 1.46946251e-01, -1.24999993e-01),    # 11
		Vector3(-5.00000000e-01, 4.37113883e-08, 1.25000000e-01),     # 12
		Vector3(-5.00000000e-01, 4.37113883e-08, -1.25000000e-01),    # 13
		Vector3(-2.02254280e-01, -1.46946251e-01, 1.24999993e-01),    # 14
		Vector3(-2.02254280e-01, -1.46946251e-01, -1.24999993e-01),   # 15
		Vector3(-1.54508516e-01, -4.75528270e-01, 1.25000000e-01),    # 16
		Vector3(-1.54508516e-01, -4.75528270e-01, -1.25000000e-01),   # 17
		Vector3(7.72542953e-02, -2.37764120e-01, 1.25000000e-01),     # 18
		Vector3(7.72542953e-02, -2.37764120e-01, -1.25000000e-01),    # 19
		Vector3(4.04508322e-01, -2.93892831e-01, 1.24999993e-01),     # 20
		Vector3(4.04508322e-01, -2.93892831e-01, -1.24999993e-01),    # 21
	]

	return vertices

func create_star_faces() -> Array:
	# The shipped face list, read back as a rule: a top fan, a ring of side quads split
	# into triangles, and a bottom fan. For points == 5 this emits the original 40
	# triangles in the original order and with the original winding (verified).
	var faces = []
	var rim_count: int = max(3, points) * 2
	var last: int = rim_count - 1

	# Top face triangles
	faces.append([_rim_top(0), 0, _rim_top(last)])
	for k in range(last):
		faces.append([0, _rim_top(k), _rim_top(k + 1)])

	# Side quads converted to triangles
	faces.append([_rim_bot(0), _rim_top(0), _rim_top(last)])
	faces.append([_rim_bot(0), _rim_top(last), _rim_bot(last)])
	for k in range(last):
		faces.append([_rim_top(k), _rim_bot(k), _rim_bot(k + 1)])
		faces.append([_rim_top(k), _rim_bot(k + 1), _rim_top(k + 1)])

	# Bottom face triangles
	faces.append([1, _rim_bot(0), _rim_bot(last)])
	for k in range(last):
		faces.append([_rim_bot(k), 1, _rim_bot(k + 1)])

	return faces

func _rim_top(k: int) -> int:
	return 2 + 2 * k

func _rim_bot(k: int) -> int:
	return 3 + 2 * k

func create_collision(host: Node3D = self):
	var static_body = StaticBody3D.new()
	static_body.name = "StarCollision"
	host.add_child(static_body)
	_static_body = static_body

	var ratio: float = clampf(star_radius, 0.08, 1.5) / OUTER_RADIUS
	var hz: float = clampf(half_thickness, 0.015, 0.40) * ratio
	# Approximate star collision with cylinder
	var collision = CollisionShape3D.new()
	var cylinder = CylinderShape3D.new()
	cylinder.radius = 0.4 * ratio
	cylinder.height = maxf(0.04, 2.0 * hz)
	collision.shape = cylinder
	collision.position = Vector3(0, 0, 0)
	collision.rotation_degrees = Vector3(90, 0, 0)  # Rotate to align with Z thickness
	static_body.add_child(collision)

func apply_grid_config(config_data: Dictionary) -> void:
	var rebuild: bool = false
	if config_data.has("points"):
		var new_points: int = maxi(3, int(config_data["points"]))
		if new_points != points:
			points = new_points
			rebuild = true
	if config_data.has("waist_radius"):
		var new_waist: float = clampf(float(config_data["waist_radius"]), 0.05, OUTER_RADIUS - 0.02)
		if not is_equal_approx(new_waist, waist_radius):
			waist_radius = new_waist
			rebuild = true
	if config_data.has("star_radius"):
		var new_radius: float = clampf(float(config_data["star_radius"]), 0.08, 1.5)
		if not is_equal_approx(new_radius, star_radius):
			star_radius = new_radius
			rebuild = true
	if config_data.has("half_thickness"):
		var new_depth: float = clampf(float(config_data["half_thickness"]), 0.015, 0.40)
		if not is_equal_approx(new_depth, half_thickness):
			half_thickness = new_depth
			rebuild = true
	if config_data.has("star_finish"):
		var new_finish: String = str(config_data["star_finish"]).strip_edges().to_lower()
		if new_finish != star_finish:
			star_finish = new_finish
			rebuild = true
	if config_data.has("auto_turn"):
		auto_turn = bool(config_data["auto_turn"])
	if config_data.has("show_controls"):
		var want_controls: bool = bool(config_data["show_controls"])
		if want_controls != show_controls:
			show_controls = want_controls
			rebuild = true
	if _defaults.is_empty():
		_defaults = {
			"points": points,
			"waist_radius": waist_radius,
			"star_radius": star_radius,
			"half_thickness": half_thickness,
			"auto_turn": auto_turn,
		}
	if show_controls:
		set_meta("mounted_interface", true)
	# Only build/rebuild when a value actually changed AND _ready already built once —
	# an unguarded rebuild here would re-generate every shipped placement.
	if _built and is_inside_tree():
		if show_controls and _station_root == null:
			_ensure_station()
			rebuild = true
		if rebuild:
			create_star()
		if show_controls:
			_sync_console()
			set_process(auto_turn)

func add_triangle_with_normal(st: SurfaceTool, vertices: Array, face: Array, fix_winding: bool = false):
	var v0: Vector3 = vertices[face[0]]
	var v1: Vector3 = vertices[face[1]]
	var v2: Vector3 = vertices[face[2]]

	var edge1: Vector3 = v1 - v0
	var edge2: Vector3 = v2 - v0
	var normal: Vector3 = edge1.cross(edge2).normalized()

	# The shipped face list winds CCW around outward normals (e1 x e2 points out).
	# For opaque culled materials (PlatonicStudy.finish), swap v1/v2 so Godot sees
	# clockwise front faces with the exact outward normal and no hollow sides.
	if fix_winding:
		st.set_normal(normal)
		st.add_vertex(v0)
		st.set_normal(normal)
		st.add_vertex(v2)
		st.set_normal(normal)
		st.add_vertex(v1)
	else:
		st.set_normal(normal)
		st.add_vertex(v0)
		st.set_normal(normal)
		st.add_vertex(v1)
		st.set_normal(normal)
		st.add_vertex(v2)

func _apply_star_material(mesh_instance: MeshInstance3D) -> void:
	match star_finish:
		"platonic":
			mesh_instance.material_override = PlatonicStudy.finish()
		"platonic_outline":
			mesh_instance.material_override = PlatonicStudy.finish()
			EdgeOutline.refresh(mesh_instance, 25.0)
		_:
			if _preserved_material != null:
				mesh_instance.material_override = _preserved_material
			else:
				apply_queer_material(mesh_instance, base_color)
				_default_material = mesh_instance.material_override

func _ensure_station() -> void:
	if _station_root != null and is_instance_valid(_station_root):
		return
	var root := Node3D.new()
	root.name = "StarStation"

	# Compact F008 museum pedestal (matches the floor's Atlas/PlatonicStudy plinths).
	var plinth: Node3D = StationPlinthScript.new()
	plinth.name = "SpecimenPlinth"
	plinth.presentation = "museum"
	plinth.top_height = PLINTH_TOP_Y
	plinth.cap_meters = PLINTH_CAP_M
	plinth.position = Vector3(0.0, 0.0, PLINTH_Z)
	root.add_child(plinth)

	# Slim dark-anodised mounting pin & collar anchoring the star to the plinth cap.
	var stem_mat := StandardMaterial3D.new()
	stem_mat.albedo_color = Color(0.14, 0.15, 0.17)
	stem_mat.roughness = 0.42
	stem_mat.metallic = 0.65

	var collar := MeshInstance3D.new()
	collar.name = "StemCollar"
	var collar_mesh := CylinderMesh.new()
	collar_mesh.top_radius = 0.052
	collar_mesh.bottom_radius = 0.058
	collar_mesh.height = 0.014
	collar_mesh.radial_segments = 24
	collar.mesh = collar_mesh
	collar.position = Vector3(0.0, PLINTH_TOP_Y + 0.007, PLINTH_Z)
	collar.material_override = stem_mat
	root.add_child(collar)

	var stem_h: float = STAR_PIVOT_Y - PLINTH_TOP_Y
	var stem := MeshInstance3D.new()
	stem.name = "MountingStem"
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.010
	stem_mesh.bottom_radius = 0.011
	stem_mesh.height = stem_h
	stem_mesh.radial_segments = 16
	stem.mesh = stem_mesh
	stem.position = Vector3(0.0, PLINTH_TOP_Y + stem_h * 0.5, PLINTH_Z)
	stem.material_override = stem_mat
	root.add_child(stem)

	var pivot := Node3D.new()
	pivot.name = "StarPivot"
	pivot.position = Vector3(0.0, STAR_PIVOT_Y, PLINTH_Z)
	root.add_child(pivot)
	_star_pivot = pivot

	# Canonical Dieter Rams / Braun Parameter Station (F031 Chromatic Gate aware).
	var params: Array[Dictionary] = [
		{"label": "POINTS", "continuous": false, "steps": POINTS_STEPS.size(), "value": _points_to_norm(points), "access": "open"},
		{"label": "WAIST", "continuous": false, "steps": WAIST_STEPS.size(), "value": _waist_to_norm(waist_radius), "access": "open"},
	]
	var pack: Dictionary = RamsTemplates.build_parameter_station(
		"STAR",
		params,
		PackedStringArray(["SIZE", "DEPTH", "TURN", "RESET"]),
		"OperatorDeck"
	)
	var deck_root: Node3D = pack["root"]
	deck_root.position = Vector3(0.0, 0.0, LECTERN_Z)
	root.add_child(deck_root)
	_console = pack["console"]
	_console.parameter_changed.connect(_on_parameter_changed)
	_console.action_pressed.connect(_on_action_pressed)

	add_child(root)
	_station_root = root
	if _defaults.is_empty():
		_defaults = {
			"points": points,
			"waist_radius": waist_radius,
			"star_radius": star_radius,
			"half_thickness": half_thickness,
			"auto_turn": auto_turn,
		}

func _on_parameter_changed(index: int, value: float) -> void:
	if _syncing_console:
		return
	var changed: bool = false
	if index == 0:
		var pi: int = clampi(roundi(value * float(POINTS_STEPS.size() - 1)), 0, POINTS_STEPS.size() - 1)
		var next_pts: int = POINTS_STEPS[pi]
		if next_pts != points:
			points = next_pts
			changed = true
	elif index == 1:
		var wi: int = clampi(roundi(value * float(WAIST_STEPS.size() - 1)), 0, WAIST_STEPS.size() - 1)
		var next_w: float = WAIST_STEPS[wi]
		if not is_equal_approx(next_w, waist_radius):
			waist_radius = next_w
			changed = true
	if changed:
		create_star()
	_sync_console()

func _on_action_pressed(index: int) -> void:
	match index:
		0:  # SIZE
			var ri: int = (_nearest_float_idx(RADIUS_STEPS, star_radius) + 1) % RADIUS_STEPS.size()
			star_radius = RADIUS_STEPS[ri]
			create_star()
		1:  # DEPTH
			var di: int = (_nearest_float_idx(DEPTH_STEPS, half_thickness) + 1) % DEPTH_STEPS.size()
			half_thickness = DEPTH_STEPS[di]
			create_star()
		2:  # TURN
			auto_turn = not auto_turn
			set_process(auto_turn)
		3:  # RESET
			points = int(_defaults.get("points", 5))
			waist_radius = float(_defaults.get("waist_radius", 0.25))
			star_radius = float(_defaults.get("star_radius", 0.20))
			half_thickness = float(_defaults.get("half_thickness", HALF_THICKNESS))
			auto_turn = bool(_defaults.get("auto_turn", false))
			set_process(auto_turn)
			if _star_pivot != null and is_instance_valid(_star_pivot):
				_star_pivot.rotation.y = 0.0
			create_star()
	_sync_console()

func _sync_console() -> void:
	if _console == null or not is_instance_valid(_console):
		return
	_syncing_console = true
	_console.set_parameter(0, _points_to_norm(points))
	_console.set_parameter(1, _waist_to_norm(waist_radius))
	_console.set_action_selected(0, not is_equal_approx(star_radius, float(_defaults.get("star_radius", star_radius))))
	_console.set_action_selected(1, not is_equal_approx(half_thickness, float(_defaults.get("half_thickness", half_thickness))))
	_console.set_action_selected(2, auto_turn)
	var p: int = maxi(3, points)
	var v_count: int = 2 + p * 4
	var f_count: int = p * 8
	var cm: int = roundi(star_radius * 200.0)
	var depth_tag: String = "FLAT" if half_thickness <= 0.08 else ("DEEP" if half_thickness >= 0.18 else "STD")
	_console.set_reading("%d PTS · W %.2f · %d CM · %s · %dV/%dF" % [p, waist_radius, cm, depth_tag, v_count, f_count])
	_syncing_console = false

func _points_to_norm(val: int) -> float:
	var best_i: int = 0
	var best_d: int = 1 << 30
	for i in range(POINTS_STEPS.size()):
		var d: int = absi(POINTS_STEPS[i] - val)
		if d < best_d:
			best_d = d
			best_i = i
	return float(best_i) / float(maxi(1, POINTS_STEPS.size() - 1))

func _waist_to_norm(val: float) -> float:
	var best_i: int = _nearest_float_idx(WAIST_STEPS, val)
	return float(best_i) / float(maxi(1, WAIST_STEPS.size() - 1))

func _nearest_float_idx(arr: Array[float], val: float) -> int:
	var best_i: int = 0
	var best_d: float = INF
	for i in range(arr.size()):
		var d: float = absf(arr[i] - val)
		if d < best_d:
			best_d = d
			best_i = i
	return best_i

func apply_queer_material(mesh_instance: MeshInstance3D, color: Color):
	var material = ShaderMaterial.new()
	var shader = load("res://commons/resourses/shaders/SimpleGrid.gdshader")
	if shader:
		material.shader = shader
		material.set_shader_parameter("base_color", color)
		material.set_shader_parameter("edge_color", Color.WHITE)
		material.set_shader_parameter("edge_width", 1.5)
		material.set_shader_parameter("edge_sharpness", 2.0)
		material.set_shader_parameter("emission_strength", 1.0)
		mesh_instance.material_override = material
	else:
		var standard_material = StandardMaterial3D.new()
		standard_material.albedo_color = color
		standard_material.emission_enabled = true
		standard_material.emission = color * 0.3
		mesh_instance.material_override = standard_material
