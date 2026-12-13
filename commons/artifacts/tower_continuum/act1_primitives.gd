extends Node3D
## ACT I · PRIMITIVES (F000–F012) — 9 Technique-Honest Transitions Using Real Tower Objects.
##
## Zero Marching Cubes cheating. Every transition uses ONLY the computational technique
## introduced up to that floor, handing its exact exit geometry directly to the next stage:
##   0  F000 Point_Zero         Vector3 + frame counter          (0D seed sphere)
##   1  F001 Point_One          collision_layer (absent/ghost/solid trio + pink probe rod)
##   2  F002 Point_Coordinates  CoordinateSystem3M + tolerance   (XYZ axes + target ring)
##   3  F003 Point_Lines        2 endpoints -> pink line_skin    (segment + invariant rotation)
##   4  F004 Point_Trace        Array[Vector3] in time           (beads + ribbon + movement gate)
##   5  F005 Point_Triangle     SurfaceTool 3-vert ArrayMesh     (3 trace points -> boundary -> face)
##   6  F006-07 Polyhedra/Cube  Hinged faces -> 12-edge Cube     (tetrahedron folds shut -> cube_lines)
##   7  F008-10 Columns/Profile SurfaceTool Lathe revolution     (pink profile sweeps 360 + resolution)
##   8  F011-12 Portals/Melen.  Twin piers -> Arch -> Composition(portal span -> Melencolia pyramids + handoff cube)

const StateScript := preload("res://commons/artifacts/tower_continuum/continuum_state.gd")

const STAGES: Array[Dictionary] = [
	{
		"floor": "F000", "node": "Point Zero", "edge": "ORIGIN · 0D GIVEN",
		"tech": "Vector3 + frame counter",
		"desc": "One point at the origin while the tower counter is already running.",
	},
	{
		"floor": "F001", "node": "Point One", "edge": "+ PRESENCE (absent · ghost · solid)",
		"tech": "visibility + collision bit",
		"desc": "Three spheres: an empty place, white that slips through, white that stops the rod.",
	},
	{
		"floor": "F002", "node": "Coordinates", "edge": "+ ADDRESS (X, Y, Z & tolerance)",
		"tech": "Vector3(x,y,z) + distance <= r",
		"desc": "Axes unfold out of the point; carrying it across X, Y, Z lands inside the pink tolerance ring.",
	},
	{
		"floor": "F003", "node": "Point Lines", "edge": "+ EXTENT (two points -> segment)",
		"tech": "segment(A, B) + length invariant",
		"desc": "Two points pull a pink strip taut; length stays constant while the line turns.",
	},
	{
		"floor": "F004", "node": "Point Trace", "edge": "+ TIME / MEMORY (recorded path)",
		"tech": "Array[Vector3] + movement gate",
		"desc": "The moving endpoint leaves gated beads and ribbon; three vertices stay highlighted for the floor below.",
	},
	{
		"floor": "F005", "node": "Triangle", "edge": "+ BRACE & FACE (3 trace points)",
		"tech": "SurfaceTool ArrayMesh + normal",
		"desc": "Three carried trace points join as pink edges first, then fill with one flat face.",
	},
	{
		"floor": "F006–07", "node": "Polyhedra & Cube", "edge": "+ CLOSURE (fold 4 faces -> 12 edges)",
		"tech": "indexed faces + cube_lines",
		"desc": "Three hinged triangles fold shut into a tetrahedron, then expand into the framed cube.",
	},
	{
		"floor": "F008–10", "node": "Columns & Profiles", "edge": "+ REVOLUTION (profile -> lathe)",
		"tech": "lathe(profile, radial_segments)",
		"desc": "One pink outline sweeps 360° into a column, stepping resolution from 4 sides to 32 flutes.",
	},
	{
		"floor": "F011–12", "node": "Portals & Melencolia", "edge": "+ APERTURE & COMPOSITION",
		"tech": "compound arch + unit composition",
		"desc": "The column splits into twin piers and an open portal, unfolding into Melencolia beside the Act II cube.",
	},
]

# Shared materials (Pre-F031 filter is live on camera; gold/blue/green naturally map to gray/off-white until F031!)
var _m_white: StandardMaterial3D
var _m_white_ds: StandardMaterial3D
var _m_ghost: StandardMaterial3D
var _m_slate: StandardMaterial3D
var _m_steel: StandardMaterial3D
var _m_pink: StandardMaterial3D
var _m_crimson: StandardMaterial3D
var _m_pink_face: StandardMaterial3D
var _m_concrete: StandardMaterial3D
var _m_concrete_ds: StandardMaterial3D

var _root: Node3D
var _counter_lbl: Label3D
var _coord_lbl: Label3D

# Reusable procedural pools / meshes
var _trace_path: PackedVector3Array = PackedVector3Array()
var _trace_hi_indices: Array[int] = [3, 13, 24]
var _tri_pts: Array[Vector3] = []
var _col_profile: Array[Vector2] = [
	Vector2(0.24, -0.46),
	Vector2(0.24, -0.38),
	Vector2(0.19, -0.35),
	Vector2(0.16, -0.28),
	Vector2(0.155, 0.00),
	Vector2(0.145, 0.28),
	Vector2(0.19, 0.36),
	Vector2(0.25, 0.39),
	Vector2(0.25, 0.46),
]


func _ready() -> void:
	_init_materials()
	_init_canonical_trace()
	_root = Node3D.new()
	_root.name = "Act1Dynamic"
	add_child(_root)


func _pbr(col: Color, rough: float = 0.45, metal: float = 0.12, emis: Color = Color.BLACK, emis_e: float = 0.0, alpha: float = 1.0, double_sided: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if emis_e > 0.0:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = emis_e
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if double_sided or alpha < 0.99:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _init_materials() -> void:
	_m_white = _pbr(Color(0.95, 0.94, 0.91), 0.34, 0.06)
	_m_white_ds = _pbr(Color(0.95, 0.94, 0.91), 0.34, 0.06, Color.BLACK, 0.0, 1.0, true)
	_m_ghost = _pbr(Color(0.92, 0.93, 0.96), 0.20, 0.04, Color(0.92, 0.93, 0.96), 0.18, 0.26, true)
	_m_slate = _pbr(Color(0.20, 0.21, 0.24), 0.56, 0.32)
	_m_steel = _pbr(Color(0.14, 0.15, 0.18), 0.35, 0.78)
	_m_concrete = _pbr(Color(0.64, 0.63, 0.61), 0.80, 0.05)
	_m_concrete_ds = _pbr(Color(0.64, 0.63, 0.61), 0.80, 0.05, Color.BLACK, 0.0, 1.0, true)
	_m_pink = _pbr(Color(0.95, 0.28, 0.54), 0.28, 0.10, Color(0.95, 0.28, 0.54), 0.75)
	_m_crimson = _pbr(Color(0.90, 0.14, 0.22), 0.28, 0.10, Color(0.90, 0.14, 0.22), 0.90)
	_m_pink_face = _pbr(Color(0.94, 0.36, 0.58), 0.38, 0.08, Color(0.94, 0.36, 0.58), 0.25, 0.78, true)


func _init_canonical_trace() -> void:
	# Canonical 28-sample F004 Trace starting EXACTLY at line_b (+0.42, 0, 0)
	# and sweeping through 3 crisp vertices that become the exact F005 Triangle!
	_trace_path.clear()
	var n := 28
	for i in range(n):
		var u := float(i) / float(n - 1)
		# Starts at (+0.42, 0.0, 0.0), arcs through upper apex, down to bottom-left, across to bottom-right
		var ang := u * TAU * 0.88 - 0.15
		var rx := 0.42 * cos(ang) + 0.06 * sin(u * PI * 2.0)
		var ry := 0.38 * sin(ang) + 0.04 * cos(u * PI * 3.0)
		var rz := 0.14 * sin(u * PI * 2.0) * (1.0 - u)
		if i == 0:
			_trace_path.append(Vector3(0.42, 0.0, 0.0))
		else:
			_trace_path.append(Vector3(rx, ry, rz))
	# Three canonical recorded vertices carried directly from F004 Trace -> F005 Triangle!
	_tri_pts = [
		Vector3(-0.42, -0.26, 0.0),
		Vector3( 0.42, -0.26, 0.0),
		Vector3( 0.00,  0.44, 0.0),
	]
	# Snap the 3 highlighted beads on the F004 trace right onto _tri_pts for exact mathematical continuity!
	_trace_path[6]  = Vector3(0.00, 0.44, 0.04)
	_trace_path[15] = Vector3(-0.42, -0.26, 0.03)
	_trace_path[25] = Vector3(0.42, -0.26, 0.0)
	_trace_hi_indices = [15, 25, 6]


func _clear() -> void:
	if _root == null:
		return
	for ch in _root.get_children():
		_root.remove_child(ch)
		ch.queue_free()


# --- Clean Geometry Helpers (Razor-Sharp Real Godot Primitives & SurfaceTool) ---

func _sphere(parent: Node3D, pos: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r; sm.height = r * 2.0; sm.radial_segments = 28; sm.rings = 16
	mi.mesh = sm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi)
	return mi


func _ring(parent: Node3D, pos: Vector3, r: float, tube: float, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = maxf(0.003, r - tube); tm.outer_radius = r + tube; tm.rings = 48; tm.ring_segments = 12
	mi.mesh = tm; mi.position = pos; mi.rotation_degrees = rot_deg; mi.material_override = mat
	parent.add_child(mi)
	return mi


func _seg(parent: Node3D, a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var diff := b - a
	var length := diff.length()
	if length < 0.0005:
		return null
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r; cm.height = length; cm.radial_segments = 14
	mi.mesh = cm; mi.material_override = mat
	var mid := (a + b) * 0.5
	var up := diff.normalized()
	var basis: Basis
	if absf(up.dot(Vector3.UP)) > 0.995:
		basis = Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up).normalized())
	else:
		var x_ax := up.cross(Vector3.UP).normalized()
		var z_ax := x_ax.cross(up).normalized()
		basis = Basis(x_ax, up, z_ax)
	mi.transform = Transform3D(basis, mid)
	parent.add_child(mi)
	return mi


func _tri_mesh(parent: Node3D, a: Vector3, b: Vector3, c: Vector3, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := (b - a).cross(c - a).normalized()
	for pt in [a, c, b]:
		st.set_normal(n)
		st.add_vertex(pt)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _label3d(parent: Node3D, txt: String, pos: Vector3, col: Color = Color(0.95, 0.94, 0.90), px: float = 0.0022) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.position = pos
	lbl.font_size = 34
	lbl.pixel_size = px
	lbl.modulate = col
	lbl.outline_size = 4
	lbl.outline_modulate = Color(0.06, 0.06, 0.08)
	parent.add_child(lbl)
	return lbl


func _build_lathe_column(parent: Node3D, sweep_rad: float, radial_segs: int, flute_depth: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := maxi(2, int(ceil(float(radial_segs) * (sweep_rad / TAU))))
	for s in range(steps):
		var a0 := sweep_rad * float(s) / float(steps)
		var a1 := sweep_rad * float(s + 1) / float(steps)
		var f0 := 1.0 + flute_depth * sin(a0 * 12.0)
		var f1 := 1.0 + flute_depth * sin(a1 * 12.0)
		for j in range(_col_profile.size() - 1):
			var p0: Vector2 = _col_profile[j]
			var p1: Vector2 = _col_profile[j + 1]
			var fl0 := f0 if (j >= 2 and j <= 5) else 1.0
			var fl1 := f1 if (j >= 2 and j <= 5) else 1.0
			var v00 := Vector3(cos(a0) * p0.x * fl0, p0.y, sin(a0) * p0.x * fl0)
			var v10 := Vector3(cos(a1) * p0.x * fl1, p0.y, sin(a1) * p0.x * fl1)
			var v11 := Vector3(cos(a1) * p1.x * fl1, p1.y, sin(a1) * p1.x * fl1)
			var v01 := Vector3(cos(a0) * p1.x * fl0, p1.y, sin(a0) * p1.x * fl0)
			# True outward CW winding in Godot 4: (v01 - v00) x (v11 - v00) points radially outward
			for pt in [v00, v11, v01, v00, v10, v11]:
				st.add_vertex(pt)
	# Top and bottom end caps so the column reads solid from above/below
	var bot_y: float = _col_profile[0].y
	var top_y: float = _col_profile[_col_profile.size() - 1].y
	var bot_r: float = _col_profile[0].x
	var top_r: float = _col_profile[_col_profile.size() - 1].x
	var bot_c := Vector3(0.0, bot_y, 0.0)
	var top_c := Vector3(0.0, top_y, 0.0)
	for s in range(steps):
		var a0 := sweep_rad * float(s) / float(steps)
		var a1 := sweep_rad * float(s + 1) / float(steps)
		var tb0 := Vector3(cos(a0) * top_r, top_y, sin(a0) * top_r)
		var tb1 := Vector3(cos(a1) * top_r, top_y, sin(a1) * top_r)
		for pt in [top_c, tb0, tb1]:
			st.add_vertex(pt)
		var bb0 := Vector3(cos(a0) * bot_r, bot_y, sin(a0) * bot_r)
		var bb1 := Vector3(cos(a1) * bot_r, bot_y, sin(a1) * bot_r)
		for pt in [bot_c, bb1, bb0]:
			st.add_vertex(pt)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _build_pyramid(parent: Node3D, base_w: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var hw := base_w * 0.5
	var b0 := Vector3(-hw, 0.0, -hw)
	var b1 := Vector3( hw, 0.0, -hw)
	var b2 := Vector3( hw, 0.0,  hw)
	var b3 := Vector3(-hw, 0.0,  hw)
	var apex := Vector3(0.0, h, 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Outward CW faces in Godot 4: outward normal = (v2 - v0).cross(v1 - v0)
	var tris := [
		[b0, b1, b2], [b0, b2, b3],       # bottom (-Y)
		[b1, apex, b0],                   # back (-Z)
		[b2, apex, b1],                   # right (+X)
		[b3, apex, b2],                   # front (+Z)
		[b0, apex, b3],                   # left (-X)
	]
	for t in tris:
		var a: Vector3 = t[0]; var b: Vector3 = t[1]; var c: Vector3 = t[2]
		var n := (c - a).cross(b - a).normalized()
		for pt in [a, b, c]:
			st.set_normal(n)
			st.add_vertex(pt)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _draw_cube_wire(parent: Node3D, half: float, r: float, mat_edge: Material, mat_vert: Material, show_diag: float = 0.0) -> void:
	var cs: Array[Vector3] = []
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var v := Vector3(sx * half, sy * half, sz * half)
				cs.append(v)
				_sphere(parent, v, r * 1.9, mat_vert)
	var edges := [
		[0,1],[2,3],[4,5],[6,7],
		[0,2],[1,3],[4,6],[5,7],
		[0,4],[1,5],[2,6],[3,7],
	]
	for e in edges:
		_seg(parent, cs[e[0]], cs[e[1]], r, mat_edge)
	if show_diag > 0.01:
		_seg(parent, cs[0], cs[0].lerp(cs[7], show_diag), r * 1.25, _m_pink)


# ==============================================================================
# MAIN EVALUATION: Render exact stage `stage_idx` [0..8] at local progress `t` [0..1]
# ==============================================================================
func render_stage(stage_idx: int, t: float, state: RefCounted) -> void:
	_clear()
	var u := StateScript.ease_io(t)
	state.chroma_filter_amount = 1.0  # Act I is strictly F000-F012 (Pre-F031 Chromatic Gate!)

	match stage_idx:
		0:
			_stage_0_point_zero(t, u, state)
		1:
			_stage_1_point_one(t, u, state)
		2:
			_stage_2_coordinates(t, u, state)
		3:
			_stage_3_lines(t, u, state)
		4:
			_stage_4_trace(t, u, state)
		5:
			_stage_5_triangle(t, u, state)
		6:
			_stage_6_polyhedra_cube(t, u, state)
		7:
			_stage_7_columns_profiles(t, u, state)
		8:
			_stage_8_portals_melencolia(t, u, state)


# --- STAGE 0 · F000 Point_Zero: 0D seed + already-running frame counter ---
func _stage_0_point_zero(t: float, u: float, state: RefCounted) -> void:
	var r := lerpf(0.025, 0.095, StateScript.ease_out(t))
	_sphere(_root, Vector3.ZERO, r, _m_white)
	# Subtle pink origin calibration ring pulsing around the 0D seed
	_ring(_root, Vector3.ZERO, lerpf(0.05, 0.17, u), 0.005, _m_pink, Vector3(90.0 * u, 0.0, 0.0))
	var cnt: int = 4120 + int(t * 240.0) + int(state.frame_counter)
	_label3d(_root, "FRAME %06d   ·   (0.00, 0.00, 0.00)" % cnt, Vector3(0.0, -0.44, 0.0), Color(0.95, 0.30, 0.56), 0.0018)


# --- STAGE 1 · F001 Point_One: 3 spheres (absent / ghost / solid) + pink probe rod ---
func _stage_1_point_one(t: float, u: float, _state: RefCounted) -> void:
	# 0.00 -> 0.25: single sphere splits cleanly into 3 along X (-0.46, 0.00, +0.46)
	# 0.25 -> 0.80: pink probe sweeps across all 3 — empty air, slips THROUGH ghost, STOPS on solid!
	# 0.80 -> 1.00: absent & ghost fade; solid sphere returns smoothly to origin (0,0,0) for F002!
	var split := StateScript.ease_io(t / 0.25)
	var gather := StateScript.ease_io((t - 0.80) / 0.20)
	var sep := 0.46 * split * (1.0 - gather)

	# 1. Left: Absent (dashed/thin ring where a sphere is lit but missing)
	if gather < 0.85:
		_ring(_root, Vector3(-sep, 0.0, 0.0), 0.095, 0.0045, _m_slate, Vector3(0.0, t * 50.0, 0.0))
		if split > 0.6 and gather < 0.3:
			_label3d(_root, "ABSENT", Vector3(-sep, -0.20, 0.0), Color(0.68, 0.70, 0.74), 0.0015)

	# 2. Middle: Visible Ghost (translucent white sphere — probe passes straight through!)
	if gather < 0.85:
		_sphere(_root, Vector3(0.0, 0.0, 0.0), 0.095, _m_ghost)
		if split > 0.6 and gather < 0.3:
			_label3d(_root, "VISIBLE (GHOST)", Vector3(0.0, -0.20, 0.0), Color(0.82, 0.84, 0.88), 0.0015)

	# 3. Right: Solid white sphere (stops the pink probe rod!)
	var solid_x := sep
	_sphere(_root, Vector3(solid_x, 0.0, 0.0), 0.095, _m_white)
	if split > 0.6 and gather < 0.3:
		_label3d(_root, "SOLID", Vector3(solid_x, -0.20, 0.0), Color(0.96, 0.32, 0.56), 0.0015)

	# Pink probe testing ghost (passes through) then striking solid (bounces/stops!)
	if t > 0.24 and t < 0.82:
		var pt_t := (t - 0.24) / 0.58
		if pt_t < 0.5:
			# Pass straight through the ghost sphere at x = 0!
			var gt := pt_t / 0.5
			var z_tip := lerpf(0.32, -0.26, StateScript.ease_io(gt))
			_seg(_root, Vector3(0.0, 0.0, z_tip + 0.22), Vector3(0.0, 0.0, z_tip), 0.012, _m_pink)
		else:
			# Advance toward solid sphere at x = +0.46 and STOP dead on its front face (z = +0.095)!
			var st := (pt_t - 0.5) / 0.5
			var z_tip := maxf(0.105, lerpf(0.38, 0.04, StateScript.ease_io(st)))
			_seg(_root, Vector3(solid_x, 0.0, z_tip + 0.30), Vector3(solid_x, 0.0, z_tip), 0.014, _m_crimson)
			if z_tip <= 0.115:
				_ring(_root, Vector3(solid_x, 0.0, 0.102), 0.048 + 0.045 * clampf(st - 0.35, 0.0, 0.65), 0.007, _m_crimson, Vector3(90.0, 0.0, 0.0))


# --- STAGE 2 · F002 Point_Coordinates: XYZ axes + pink tolerance target ---
func _stage_2_coordinates(t: float, _u: float, _state: RefCounted) -> void:
	# 0.00 -> 0.20: XYZ axes unfold out of origin
	# 0.20 -> 0.78: solid sphere moves X -> Y -> Z into pink tolerance ring at (+0.34, +0.20, +0.16)
	# 0.78 -> 1.00: axes retract; sphere settles at A=(-0.42, 0, 0) ready to stretch F003 Line!
	var ax_open := StateScript.ease_io(t / 0.18) * (1.0 - StateScript.ease_io((t - 0.80) / 0.20))
	var ax_len := 0.52 * ax_open
	if ax_len > 0.01:
		_seg(_root, Vector3(-ax_len, 0, 0), Vector3(ax_len, 0, 0), 0.007, _m_pink)    # X (pink)
		_seg(_root, Vector3(0, -ax_len, 0), Vector3(0, ax_len, 0), 0.007, _m_white)   # Y (off-white)
		_seg(_root, Vector3(0, 0, -ax_len), Vector3(0, 0, ax_len), 0.007, _m_slate)   # Z (gray)
		if ax_open > 0.65:
			_label3d(_root, "X", Vector3(ax_len + 0.06, 0, 0), Color(0.95, 0.30, 0.56), 0.0016)
			_label3d(_root, "Y", Vector3(0, ax_len + 0.06, 0), Color(0.95, 0.94, 0.90), 0.0016)
			_label3d(_root, "Z", Vector3(0, 0, ax_len + 0.06), Color(0.70, 0.72, 0.76), 0.0016)

	var tgt := Vector3(0.34, 0.20, 0.14)
	var pos := Vector3.ZERO
	if t < 0.20:
		pos = Vector3.ZERO
	elif t < 0.40:
		pos = Vector3(lerpf(0.0, tgt.x, StateScript.ease_io((t - 0.20) / 0.20)), 0.0, 0.0)
	elif t < 0.58:
		pos = Vector3(tgt.x, lerpf(0.0, tgt.y, StateScript.ease_io((t - 0.40) / 0.18)), 0.0)
	elif t < 0.76:
		pos = Vector3(tgt.x, tgt.y, lerpf(0.0, tgt.z, StateScript.ease_io((t - 0.58) / 0.18)))
	else:
		pos = tgt.lerp(Vector3(-0.42, 0.0, 0.0), StateScript.ease_io((t - 0.76) / 0.24))

	# Pink tolerance ring at target (0.14 m radius — Point_Coordinates's tolerance!)
	if ax_open > 0.1:
		var arrived := pos.distance_to(tgt) <= 0.12
		_ring(_root, tgt, 0.135 * ax_open, 0.008 if arrived else 0.005, _m_crimson if arrived else _m_pink, Vector3(90.0, 0.0, 0.0))
		# Drop shadow lines to X, Y, Z axes showing coordinates
		_seg(_root, pos, Vector3(pos.x, 0.0, pos.z), 0.0035, _m_slate)
		_seg(_root, Vector3(pos.x, 0.0, pos.z), Vector3(pos.x, 0.0, 0.0), 0.0035, _m_slate)
		_label3d(_root, "(%+.2f, %+.2f, %+.2f)" % [pos.x, pos.y, pos.z], Vector3(0.0, -0.56, 0.0), Color(0.95, 0.94, 0.90), 0.0017)

	var r_sphere := lerpf(0.095, 0.072, StateScript.ease_io((t - 0.76) / 0.24)) if t > 0.76 else lerpf(0.095, 0.084, StateScript.ease_io(t / 0.20))
	_sphere(_root, pos, r_sphere, _m_white)


# --- STAGE 3 · F003 Point_Lines: pull point A -> B into taut pink strip, rotate to prove invariant length ---
func _stage_3_lines(t: float, _u: float, _state: RefCounted) -> void:
	# 0.00 -> 0.42: endpoint B pulls smoothly from A=(-0.42,0,0) to (+0.42,0,0), laying a taut pink tape bar!
	# 0.42 -> 0.85: full 0.84 m line rotates in 3D while length readout stays locked at 0.84 m!
	# 0.85 -> 1.00: settles horizontally at A=(-0.42,0,0), B=(+0.42,0,0) — exact F004 Trace launch!
	var a := Vector3(-0.42, 0.0, 0.0)
	var b: Vector3
	if t < 0.42:
		var p := StateScript.ease_io(t / 0.42)
		b = a.lerp(Vector3(0.42, 0.0, 0.0), p)
	else:
		var rt := (t - 0.42) / 0.58
		var ang := sin(rt * PI) * 0.78
		var tilt := sin(rt * PI * 2.0) * 0.34
		var basis := Basis.from_euler(Vector3(tilt, ang, sin(rt * PI) * 0.42))
		a = basis * Vector3(-0.42, 0.0, 0.0)
		b = basis * Vector3( 0.42, 0.0, 0.0)

	_sphere(_root, a, 0.072, _m_white)
	_sphere(_root, b, 0.072, _m_white)
	if a.distance_to(b) > 0.02:
		_seg(_root, a, b, 0.026, _m_pink)
	_label3d(_root, "LENGTH = %.2f m" % a.distance_to(b), Vector3(0.0, -0.45, 0.0), Color(0.95, 0.32, 0.56), 0.0018)


# --- STAGE 4 · F004 Point_Trace: moving point B records Array[Vector3] beads + ribbon -> hands 3 vertices to F005! ---
func _stage_4_trace(t: float, _u: float, _state: RefCounted) -> void:
	# 0.00 -> 0.76: point B sweeps along _trace_path, laying discrete recorded beads & pink ribbon segments!
	# 0.76 -> 1.00: non-selected beads dim while the 3 carried vertices (_tri_pts) brighten for F005 Triangle!
	var n := _trace_path.size()
	var draw_u := clampf(t / 0.76, 0.0, 1.0)
	var keep_u := StateScript.ease_io((t - 0.76) / 0.24)
	var active_f := draw_u * float(n - 1)
	var last_i := int(floor(active_f))

	# Keep fading memory of F003 anchor A during first 20% for seamless continuity
	if t < 0.22:
		var fa := 1.0 - t / 0.22
		_sphere(_root, Vector3(-0.42, 0.0, 0.0), 0.072 * fa, _m_ghost)
		_seg(_root, Vector3(-0.42, 0.0, 0.0), Vector3(0.42, 0.0, 0.0), 0.022 * fa, _m_ghost)

	# Draw recorded ribbon & gated beads
	for i in range(last_i):
		var is_hi := i in _trace_hi_indices
		if keep_u < 0.92:
			_seg(_root, _trace_path[i], _trace_path[i + 1], lerpf(0.015, 0.004, keep_u), _m_pink if keep_u < 0.4 else _m_ghost)
		if not is_hi and keep_u < 0.90:
			_sphere(_root, _trace_path[i], lerpf(0.026, 0.008, keep_u), _m_white if keep_u < 0.5 else _m_ghost)

	# Live moving tip between last_i and last_i + 1
	var tip_pos := _trace_path[mini(last_i, n - 1)]
	if last_i < n - 1 and draw_u < 1.0:
		var frac := active_f - float(last_i)
		tip_pos = _trace_path[last_i].lerp(_trace_path[last_i + 1], frac)
		_seg(_root, _trace_path[last_i], tip_pos, 0.015, _m_pink)
	if keep_u < 0.85:
		_sphere(_root, tip_pos, 0.056 * (1.0 - keep_u * 0.6), _m_white)

	# Highlight the 3 carried vertices (exact handoff into F005 Triangle!)
	for k in range(3):
		var hi_idx := _trace_hi_indices[k]
		if last_i >= hi_idx:
			var p_cur := _trace_path[hi_idx].lerp(_tri_pts[k], keep_u)
			var r_hi := lerpf(0.036, 0.056, keep_u)
			_sphere(_root, p_cur, r_hi, _m_white)
			var ring_vis := sin(keep_u * PI) if keep_u > 0.05 else 0.0
			if ring_vis > 0.05:
				_ring(_root, p_cur, 0.095 * ring_vis, 0.006, _m_pink, Vector3(90.0, 0.0, 0.0))

	var msg := "TRACE SAMPLES: %d / %d" % [last_i + 1, n] if keep_u < 0.2 else "CARRIED FORWARD: 3 VERTICES"
	_label3d(_root, msg, Vector3(0.0, -0.48, 0.0), Color(0.95, 0.32, 0.56), 0.0017)


# --- STAGE 5 · F005 Point_Triangle: 3 carried vertices -> pink edges -> SurfaceTool flat face + normal ---
func _stage_5_triangle(t: float, _u: float, _state: RefCounted) -> void:
	# 0.00 -> 0.35: 3 pink boundary edges draw cleanly between the 3 exact F004 vertices (empty inside!)
	# 0.35 -> 0.72: SurfaceTool flat triangle face sweeps in + white normal vector arrow rises out of center!
	# 0.72 -> 1.00: triangle rotates down to lie flat on the base plane (y = -0.26) ready to fold into F006 Tetrahedron!
	var edge_u := StateScript.ease_io(t / 0.34)
	var face_u := StateScript.ease_io((t - 0.36) / 0.34)
	var lay_u  := StateScript.ease_io((t - 0.72) / 0.28)

	# Interpolate from upright XY triangle (_tri_pts) to flat horizontal base equilateral triangle at y = -0.26
	var r_eq := 0.44
	var flat_pts: Array[Vector3] = [
		Vector3(cos(deg_to_rad(210.0)) * r_eq, -0.26, sin(deg_to_rad(210.0)) * r_eq),
		Vector3(cos(deg_to_rad(330.0)) * r_eq, -0.26, sin(deg_to_rad(330.0)) * r_eq),
		Vector3(cos(deg_to_rad( 90.0)) * r_eq, -0.26, sin(deg_to_rad( 90.0)) * r_eq),
	]
	var p0 := _tri_pts[0].lerp(flat_pts[0], lay_u)
	var p1 := _tri_pts[1].lerp(flat_pts[1], lay_u)
	var p2 := _tri_pts[2].lerp(flat_pts[2], lay_u)

	for p in [p0, p1, p2]:
		_sphere(_root, p, 0.056, _m_white)

	# 3 pink edges drawn sequentially
	var e0 := clampf(edge_u * 3.0, 0.0, 1.0)
	var e1 := clampf(edge_u * 3.0 - 1.0, 0.0, 1.0)
	var e2 := clampf(edge_u * 3.0 - 2.0, 0.0, 1.0)
	if e0 > 0.01: _seg(_root, p0, p0.lerp(p1, e0), 0.022, _m_pink)
	if e1 > 0.01: _seg(_root, p1, p1.lerp(p2, e1), 0.022, _m_pink)
	if e2 > 0.01: _seg(_root, p2, p2.lerp(p0, e2), 0.022, _m_pink)

	# Real SurfaceTool triangle face fills smoothly from centroid outward!
	if face_u > 0.01:
		var ctr := (p0 + p1 + p2) / 3.0
		var fa := ctr.lerp(p0, face_u)
		var fb := ctr.lerp(p1, face_u)
		var fc := ctr.lerp(p2, face_u)
		_tri_mesh(_root, fa, fb, fc, _m_pink_face)
		# Surface normal vector arrow (proving 3 points always define one flat plane!)
		var nrm := (p1 - p0).cross(p2 - p0).normalized()
		if nrm.y < 0.0 and lay_u > 0.5:
			nrm = -nrm
		var n_len := 0.28 * face_u * (1.0 - lay_u * 0.7)
		if n_len > 0.02:
			_seg(_root, ctr, ctr + nrm * n_len, 0.010, _m_white)
			_sphere(_root, ctr + nrm * n_len, 0.024, _m_white)

	var st_lbl := "3 EDGES · 0 FACES (OPEN)" if face_u < 0.1 else "3 VERTICES · 1 FLAT FACE"
	_label3d(_root, st_lbl, Vector3(0.0, -0.50, 0.0), Color(0.95, 0.94, 0.90), 0.0017)


# --- STAGE 6 · F006–F007 Polyhedra & Cube: 3 hinged triangles fold shut into Tetrahedron -> expands into 12-edge Cube! ---
func _stage_6_polyhedra_cube(t: float, _u: float, _state: RefCounted) -> void:
	# 0.00 -> 0.14: 3 sibling flaps unfold smoothly from the F005 base edges (zero pop!)
	# 0.14 -> 0.50: 3 sibling triangles hinge up to exact dihedral angle -> Closed Tetrahedron!
	# 0.50 -> 1.00: Tetrahedron expands smoothly into the iconic F007 Framed Cube (cube_lines + corner spheres + pink diagonal)!
	var spawn_u := StateScript.ease_io(t / 0.14)
	var fold_u := StateScript.ease_io((t - 0.14) / 0.36)
	var cube_u := StateScript.ease_io((t - 0.52) / 0.44)

	var r_eq := 0.44
	var b0 := Vector3(cos(deg_to_rad(210.0)) * r_eq, -0.26, sin(deg_to_rad(210.0)) * r_eq)
	var b1 := Vector3(cos(deg_to_rad(330.0)) * r_eq, -0.26, sin(deg_to_rad(330.0)) * r_eq)
	var b2 := Vector3(cos(deg_to_rad( 90.0)) * r_eq, -0.26, sin(deg_to_rad( 90.0)) * r_eq)
	var side_len := b0.distance_to(b1)
	var tet_h := side_len * sqrt(2.0 / 3.0)
	var apex := Vector3(0.0, -0.26 + tet_h, 0.0)

	if cube_u < 0.85:
		var sc := 1.0 - cube_u * 0.85
		var holder := Node3D.new()
		holder.rotation.y = fold_u * 0.45 + cube_u * 0.5
		holder.scale = Vector3.ONE * sc
		_root.add_child(holder)

		# Base triangle (exact match to Exit of Stage 5!)
		_tri_mesh(holder, b0, b1, b2, _m_pink_face)
		_seg(holder, b0, b1, 0.020, _m_pink)
		_seg(holder, b1, b2, 0.020, _m_pink)
		_seg(holder, b2, b0, 0.020, _m_pink)
		for bv in [b0, b1, b2]:
			_sphere(holder, bv, lerpf(0.056, 0.036, spawn_u), _m_white)

		# Three hinged side faces growing smoothly from base edges then folding cleanly up to `apex`!
		if spawn_u > 0.02:
			var pairs := [[b0, b1, b2], [b1, b2, b0], [b2, b0, b1]]
			for pair in pairs:
				var ea: Vector3 = pair[0]; var eb: Vector3 = pair[1]; var opp: Vector3 = pair[2]
				var mid := (ea + eb) * 0.5
				var flat_tip := mid + (mid - opp)
				var cur_tip := flat_tip.lerp(apex, fold_u)
				var hinge_r := mid.distance_to(apex) * spawn_u
				var dir := (cur_tip - mid).normalized()
				cur_tip = mid + dir * hinge_r
				_tri_mesh(holder, ea, eb, cur_tip, _m_white_ds if fold_u > 0.85 else _m_pink_face)
				_seg(holder, ea, cur_tip, 0.016, _m_steel if fold_u > 0.85 else _m_pink)
				_seg(holder, eb, cur_tip, 0.016, _m_steel if fold_u > 0.85 else _m_pink)
				_sphere(holder, cur_tip, 0.036 * spawn_u, _m_white)

	# F007 Cube emerging cleanly around the closed tetrahedron!
	if cube_u > 0.05:
		var ch := Node3D.new()
		ch.rotation.y = 0.35 + cube_u * 0.45
		_root.add_child(ch)
		var half := 0.31 * cube_u
		_draw_cube_wire(ch, half, 0.016, _m_steel, _m_white, cube_u)
		# Translucent white cube skin
		var skin_mat := _pbr(Color(0.92, 0.91, 0.88), 0.42, 0.08, Color.BLACK, 0.0, 0.36 * cube_u, true)
		_box(ch, Vector3.ZERO, Vector3.ONE * (half * 2.0 - 0.01), skin_mat)

	var lbl := "4 FACES FOLDING SHUT (TETRAHEDRON)" if cube_u < 0.1 else "12 EDGES · 8 VERTICES (F007 CUBE)"
	_label3d(_root, lbl, Vector3(0.0, -0.52, 0.0), Color(0.95, 0.94, 0.90), 0.0017)


# --- STAGE 7 · F008–F010 Columns & Profiles: Pink vertical profile sweeps 360° -> fluted column resolution steps ---
func _stage_7_columns_profiles(t: float, _u: float, _state: RefCounted) -> void:
	# 0.00 -> 0.18: F007 cube collapses smoothly onto its vertical Y axis & pink profile outline!
	# 0.18 -> 0.68: Profile revolves 0° -> 360° via real SurfaceTool lathe!
	# 0.68 -> 1.00: Resolution steps live: 4 -> 6 -> 10 -> 18 -> 32 fluted segments!
	var cube_fade := 1.0 - StateScript.ease_io(t / 0.18)
	if cube_fade > 0.02:
		var ch := Node3D.new()
		ch.rotation.y = 0.80
		ch.scale = Vector3(cube_fade, 1.0, cube_fade)
		_root.add_child(ch)
		_draw_cube_wire(ch, 0.31, 0.014, _m_steel, _m_white, 0.0)

	# Draw the bright pink vertical profile polyline at BOTH start (0°) and active sweep front so revolution reads instantly!
	var prof_vis := StateScript.ease_io(t / 0.16)
	var holder := Node3D.new()
	holder.rotation.y = 0.20 + t * 0.42
	_root.add_child(holder)

	var sweep_u := StateScript.ease_io((t - 0.16) / 0.52)
	var sweep_rad := TAU * sweep_u
	var res_u := clampf((t - 0.68) / 0.32, 0.0, 1.0)
	var seg_steps := [4, 6, 10, 18, 32]
	var seg_idx := clampi(int(floor(res_u * float(seg_steps.size()))), 0, seg_steps.size() - 1)
	var radial_segs: int = seg_steps[seg_idx] if t >= 0.68 else 16
	var flute := 0.095 if radial_segs >= 18 else 0.0

	# Static start profile (slightly proud by +0.012 m so pink rib remains visible even after 360° closure!)
	for j in range(_col_profile.size() - 1):
		var p0: Vector2 = _col_profile[j]
		var p1: Vector2 = _col_profile[j + 1]
		var a := Vector3(p0.x + 0.012, p0.y, 0.0) * prof_vis
		var b := Vector3(p1.x + 0.012, p1.y, 0.0) * prof_vis
		_seg(holder, a, b, 0.014, _m_pink)
		_sphere(holder, a, 0.022, _m_white)
		# Moving leading sweep profile while lathe is actively revolving (< 355°)
		if sweep_u > 0.03 and sweep_u < 0.98:
			var ca := cos(sweep_rad); var sa := sin(sweep_rad)
			var a2 := Vector3(ca * (p0.x + 0.012), p0.y, sa * (p0.x + 0.012))
			var b2 := Vector3(ca * (p1.x + 0.012), p1.y, sa * (p1.x + 0.012))
			_seg(holder, a2, b2, 0.013, _m_crimson)
	# Central revolution axis Y
	_seg(holder, Vector3(0, -0.52 * prof_vis, 0), Vector3(0, 0.52 * prof_vis, 0), 0.006, _m_slate)

	if sweep_u > 0.02:
		_build_lathe_column(holder, sweep_rad, radial_segs, flute, _m_concrete_ds)

	var lbl := "PROFILE SWEEP: %d°" % int(round(360.0 * sweep_u)) if t < 0.68 else "RADIAL RESOLUTION: %d SIDES" % radial_segs
	_label3d(_root, lbl, Vector3(0.0, -0.54, 0.0), Color(0.95, 0.32, 0.56), 0.0017)


# --- STAGE 8 · F011–F012 Portals & Melencolia: Column splits into twin piers -> Portal Arch -> Melencolia + Act II Cube! ---
func _stage_8_portals_melencolia(t: float, _u: float, _state: RefCounted) -> void:
	# 0.00 -> 0.45: Single column splits symmetrically into twin piers (x = ±0.36) + lintel/voussoirs -> F011 Portal Arch + pink aperture span!
	# 0.45 -> 1.00: Arch opens outward into F012 Melencolia frame + 3 aligned pyramids + dark sphere + crisp unit cube (EXACT Act II entry)!
	var split_u := StateScript.ease_io(t / 0.35)
	var mel_u := StateScript.ease_io((t - 0.48) / 0.44)

	var holder := Node3D.new()
	holder.rotation.y = 0.25 * (1.0 - mel_u) + 0.18 * mel_u
	_root.add_child(holder)

	# Twin piers separating smoothly from center (0 -> ±0.36, then framing wider at ±0.52 for Melencolia!)
	# At t=0, start with the exact 32-segment fluted lathe column from Stage 7 and split cleanly into twin piers!
	var pier_x := lerpf(0.0, 0.36, split_u) + 0.16 * mel_u
	var pier_w := lerpf(0.26, 0.18, split_u) * (1.0 - 0.55 * mel_u)
	var pier_h := 0.90
	if split_u < 0.35:
		for sx in [-1.0, 1.0]:
			var col_holder := Node3D.new()
			col_holder.position = Vector3(sx * pier_x, 0.0, 0.0)
			var sq := lerpf(1.0, 0.72, split_u / 0.35)
			col_holder.scale = Vector3(sq, 1.0, sq)
			holder.add_child(col_holder)
			_build_lathe_column(col_holder, TAU, 24, 0.05 * (1.0 - split_u / 0.35), _m_concrete)
	else:
		for sx in [-1.0, 1.0]:
			_box(holder, Vector3(sx * pier_x, 0.0, 0.0), Vector3(pier_w, pier_h, pier_w), _m_concrete)
	# Top lintel bridging the two piers
	var lintel_w := pier_x * 2.0 + pier_w
	if split_u > 0.25:
		var lu := clampf((split_u - 0.25) / 0.75, 0.0, 1.0)
		_box(holder, Vector3(0.0, 0.44, 0.0), Vector3(lintel_w * lu, 0.12 * (1.0 - 0.4 * mel_u), pier_w * 1.05), _m_concrete)
		# Pink aperture measurement bar across the empty doorway of F011!
		if mel_u < 0.6:
			var span := maxf(0.02, (pier_x - pier_w * 0.5) * 2.0) * (1.0 - mel_u / 0.6)
			_seg(holder, Vector3(-span * 0.5, 0.0, 0.08), Vector3(span * 0.5, 0.0, 0.08), 0.014, _m_pink)

	# F012 Melencolia Court: 3 clearly visible aligned pyramids + dark sphere + rotated 3D Act II handoff unit cube!
	if mel_u > 0.05:
		# Three aligned pyramids at rear (-Z) elevated slightly on an architectural shelf so all 3 crowns read clearly!
		for k in range(3):
			var px := -0.34 + float(k) * 0.34
			_build_pyramid(holder, 0.24 * mel_u, 0.38 * mel_u, Vector3(px, -0.44, -0.26), _m_concrete)
		# Dark Melencolia sphere on front-left
		_sphere(holder, Vector3(-0.34, -0.32, 0.16), 0.115 * mel_u, _m_steel)
		# Crisp framed Unit Cube in front-right, turned 26 deg so 3 faces + pink internal diagonal read clearly (Act II entry!)
		var cube_node := Node3D.new()
		cube_node.position = Vector3(0.20 * mel_u, -0.22 * mel_u, 0.18 * mel_u)
		cube_node.rotation_degrees = Vector3(10.0 * mel_u, -28.0 * mel_u, 0.0)
		holder.add_child(cube_node)
		var chalf := 0.175 * mel_u
		_draw_cube_wire(cube_node, chalf, 0.011, _m_steel, _m_white, mel_u)
		var cube_skin := _pbr(Color(0.92, 0.91, 0.88), 0.42, 0.08, Color.BLACK, 0.0, 0.55 * mel_u, true)
		_box(cube_node, Vector3.ZERO, Vector3.ONE * (chalf * 2.0 - 0.01), cube_skin)

	var lbl := "F011 PORTAL · OPEN APERTURE" if mel_u < 0.25 else "F012 MELENCOLIA · READY FOR ACT II"
	_label3d(_root, lbl, Vector3(0.0, -0.56, 0.0), Color(0.95, 0.32, 0.56), 0.0017)
