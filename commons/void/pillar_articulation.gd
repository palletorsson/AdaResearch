extends RefCounted
## Multi-layer architectural pillar articulation for the Void Tower.
##
## Domain Vocabulary craft (doc/DOMAIN_VOCABULARY_DICTIONARY.md):
##   - Performant: 1 cached 3-surface ArrayMesh per (storey_height, column_width) rendered via a
##     single MultiMeshInstance3D per storey, cast_shadow = OFF, zero extra collision shapes, zero
##     DENSE_PARTS pressure.
##   - Look Good: Board-formed triplanar concrete proud pilaster panels (matching architecture.gd's
##     brutalist_concrete_material), recessed dark shadow-reveal kerfs, stepped dark skirting shoe
##     flush beneath PillarGuards (FOOT=0.055m), projecting dark-steel + brushed-aluminum waist datum
##     collar (y=1.58m), mid-shaft tension strap, and stepped brutalist corbel capital meeting the
##     DownstandBeam soffit cleanly.

const ArchKitLedger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")
const ENVELOPE_MANAGED_FLOORS := [48, 66, 80, 105, 163, 170, 213]

static var _mesh_cache: Dictionary = {}
static var _cladding_mat: StandardMaterial3D
static var _dark_stone_mat: StandardMaterial3D
static var _metal_mat: StandardMaterial3D


static func add_to_storey(
	parent: Node3D,
	feet: PackedVector3Array,
	column_width: float,
	storey_height: float,
	floor_index: int
) -> void:
	if feet.is_empty():
		return
	if floor_index <= 0 or floor_index in ENVELOPE_MANAGED_FLOORS:
		return
	# DownstandBeam sits at (storey_height - 0.55) with thickness 0.45 -> soffit at storey_height - 0.775.
	var clear_h := storey_height - 0.775
	if clear_h < 2.6:
		return

	var key := "%d_%d" % [int(round(column_width * 1000.0)), int(round(clear_h * 100.0))]
	if not _mesh_cache.has(key):
		_mesh_cache[key] = _build_mesh(column_width, clear_h)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _mesh_cache[key]
	mm.instance_count = feet.size()
	for i in feet.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, feet[i]))

	var inst := MultiMeshInstance3D.new()
	inst.name = "PillarArticulationLayers"
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)


static func _ensure_materials() -> void:
	if _cladding_mat == null:
		_cladding_mat = ArchKitLedger.brutalist_concrete_material(
			Color("dedad2"),
			Vector3(0.25, 1.0 / 3.0, 0.25),
			0.28,
			true
		)
		_cladding_mat.roughness = 0.88
		_cladding_mat.resource_name = "PillarArticulation / BoardFormedCladding"
	if _dark_stone_mat == null:
		_dark_stone_mat = ArchKitLedger.brutalist_concrete_material(
			Color("56585c"),
			Vector3(0.25, 1.0 / 3.0, 0.25),
			0.22,
			true
		)
		_dark_stone_mat.roughness = 0.84
		_dark_stone_mat.resource_name = "PillarArticulation / DarkSkirtingCorbel"
	if _metal_mat == null:
		_metal_mat = StandardMaterial3D.new()
		_metal_mat.vertex_color_use_as_albedo = true
		_metal_mat.vertex_color_is_srgb = true
		_metal_mat.roughness = 0.34
		_metal_mat.metallic = 0.78
		_metal_mat.resource_name = "PillarArticulation / BrushedSteel"


static func _build_mesh(cw: float, clear_h: float) -> ArrayMesh:
	_ensure_materials()
	var st_clad := SurfaceTool.new()
	st_clad.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_dark := SurfaceTool.new()
	st_dark.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_metal := SurfaceTool.new()
	st_metal.begin(Mesh.PRIMITIVE_TRIANGLES)

	var white := Color.WHITE
	var col_steel := Color("20242b")
	var col_alum := Color("d6dbe2")

	# 1. Stepped dark board-formed skirting shoe (y = 0..0.055m, cleanly flush under PillarGuards FOOT=0.055m!)
	_add_box(st_dark, Vector3(0.0, 0.0275, 0.0), Vector3(cw + 0.11, 0.055, cw + 0.11), white)

	# 2. Lower dado proud 4-face pilaster panels (y = 0.08..1.52m, tucked cleanly BETWEEN PillarGuards' 0.115m corner legs!)
	var dado_w := maxf(0.24, cw - 0.255)
	var face_off := cw * 0.5 + 0.022
	var dado_t := 0.044
	_add_4_faces(st_clad, 0.80, 1.44, dado_w, dado_t, face_off, white)

	# 3. Projecting dark-steel waist datum collar + gleaming brushed-aluminum trim lip right above PillarGuards (y = 1.56..1.66m)
	_add_box(st_metal, Vector3(0.0, 1.60, 0.0), Vector3(cw + 0.14, 0.09, cw + 0.14), col_steel)
	_add_box(st_metal, Vector3(0.0, 1.655, 0.0), Vector3(cw + 0.158, 0.02, cw + 0.158), col_alum)

	# 4. Upper proud 4-face board-formed pilaster cladding layers split into crisp tiers by steel tension straps!
	var cap_neck_y := clear_h - 0.28
	var shaft_start := 1.68
	var shaft_span := cap_neck_y - shaft_start
	var upper_w := maxf(0.32, cw - 0.14) # Exposes crisp 7cm vertical dark corner shadow reveals!
	var upper_t := 0.048

	if shaft_span > 1.2:
		var tier_count := 2 if shaft_span < 5.2 else 3
		var seg_h := shaft_span / float(tier_count)
		for ti in range(tier_count):
			var y0 := shaft_start + float(ti) * seg_h + 0.04
			var y1 := shaft_start + float(ti + 1) * seg_h - 0.04
			if y1 > y0 + 0.15:
				_add_4_faces(st_clad, (y0 + y1) * 0.5, y1 - y0, upper_w, upper_t, face_off, white)
			if ti < tier_count - 1:
				var band_y := shaft_start + float(ti + 1) * seg_h
				_add_box(st_metal, Vector3(0.0, band_y, 0.0), Vector3(cw + 0.11, 0.062, cw + 0.11), col_steel)
				_add_box(st_metal, Vector3(0.0, band_y, 0.0), Vector3(cw + 0.128, 0.018, cw + 0.128), col_alum)
	elif shaft_span > 0.2:
		_add_4_faces(st_clad, (shaft_start + cap_neck_y) * 0.5, shaft_span - 0.04, upper_w, upper_t, face_off, white)

	# 5. Stepped brutalist corbel capital transferring load cleanly up into the DownstandBeam soffit!
	_add_box(st_metal, Vector3(0.0, clear_h - 0.245, 0.0), Vector3(cw + 0.07, 0.026, cw + 0.07), col_alum)
	_add_box(st_metal, Vector3(0.0, clear_h - 0.17, 0.0), Vector3(cw + 0.16, 0.115, cw + 0.16), col_steel)
	_add_box(st_dark, Vector3(0.0, clear_h - 0.055, 0.0), Vector3(cw + 0.24, 0.11, cw + 0.24), white)

	st_clad.set_material(_cladding_mat)
	var mesh := st_clad.commit()
	st_dark.set_material(_dark_stone_mat)
	st_dark.commit(mesh)
	st_metal.set_material(_metal_mat)
	st_metal.commit(mesh)
	return mesh


static func _add_4_faces(st: SurfaceTool, cy: float, h: float, w: float, thick: float, off: float, col: Color) -> void:
	_add_box(st, Vector3(0.0, cy, -off), Vector3(w, h, thick), col)
	_add_box(st, Vector3(0.0, cy,  off), Vector3(w, h, thick), col)
	_add_box(st, Vector3(-off, cy, 0.0), Vector3(thick, h, w), col)
	_add_box(st, Vector3( off, cy, 0.0), Vector3(thick, h, w), col)


static func _add_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var p000 := center + Vector3(-hx, -hy, -hz)
	var p100 := center + Vector3( hx, -hy, -hz)
	var p010 := center + Vector3(-hx,  hy, -hz)
	var p110 := center + Vector3( hx,  hy, -hz)
	var p001 := center + Vector3(-hx, -hy,  hz)
	var p101 := center + Vector3( hx, -hy,  hz)
	var p011 := center + Vector3(-hx,  hy,  hz)
	var p111 := center + Vector3( hx,  hy,  hz)

	_quad(st, p001, p011, p111, p101, Vector3(0, 0, 1), col)
	_quad(st, p100, p110, p010, p000, Vector3(0, 0, -1), col)
	_quad(st, p101, p111, p110, p100, Vector3(1, 0, 0), col)
	_quad(st, p000, p010, p011, p001, Vector3(-1, 0, 0), col)
	_quad(st, p011, p010, p110, p111, Vector3(0, 1, 0), col)
	_quad(st, p000, p001, p101, p100, Vector3(0, -1, 0), col)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(d)
