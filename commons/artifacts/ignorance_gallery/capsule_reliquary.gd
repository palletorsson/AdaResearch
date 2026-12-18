extends Node3D

const Kit = preload("res://commons/artifacts/ignorance_gallery/gallery_kit.gd")
const PlatonicStudy = preload("res://commons/void/platonic_study.gd")
const EdgeOutline = preload("res://commons/void/edge_outline.gd")
const BakedText = preload("res://commons/utils/baked_text_albedo.gd")

const PRIME_TIERS: Array[int] = [5, 7, 11]
const SHRINE_R := 1.95
const SHRINE_H := 4.05
const OCULUS_R := 0.62
const OCULUS_Y := 4.24
const PILLAR_W := 0.088
const TIER_H := 0.13
const CRADLE_H := 0.045
const CAPSULE_SCALE := 1.6
const COL_OBSIDIAN := Color(0.055, 0.058, 0.066)
const COL_CHARCOAL := Color(0.095, 0.100, 0.114)
const COL_STEEL := Color(0.115, 0.122, 0.138)
const COL_BONE := Color(0.90, 0.875, 0.825)
const COL_INK := Color(0.06, 0.07, 0.09)
const COL_CRIMSON := Color(0.88, 0.14, 0.20)

var tiers: Array[MeshInstance3D] = []
var capsule: Node3D
var body: MeshInstance3D

@export var enclosure := true
@export var work_only := false
@export var shrine_mode := false

var _built := false
var _shrine_root: Node3D = null
var _white_line_mat: StandardMaterial3D = null
var _dark_line_mat: StandardMaterial3D = null

func _ready() -> void:
	_build()
	_built = true

func apply_grid_config(config: Dictionary) -> void:
	var rebuild := false
	if config.has("shrine_mode"):
		var ws := bool(config["shrine_mode"])
		if ws != shrine_mode:
			shrine_mode = ws
			rebuild = true
	if config.has("work_only"):
		var ww := bool(config["work_only"])
		if ww != work_only:
			work_only = ww
			rebuild = true
	if config.has("enclosure"):
		var we := bool(config["enclosure"])
		if we != enclosure:
			enclosure = we
			rebuild = true
	if rebuild and _built and is_inside_tree():
		for child in get_children():
			remove_child(child)
			child.queue_free()
		tiers.clear()
		capsule = null
		body = null
		_shrine_root = null
		_build()

func _build() -> void:
	if shrine_mode:
		_build_shrine()
		return
	var architecture = preload("res://commons/artifacts/ignorance_gallery/gallery_architecture.gd")
	if enclosure and not work_only:
		architecture.bay(self, 13.0, -1.0)
		architecture.pentagon(self, Vector3(-3.3, 2.2, 4.1))
		Kit.label(self, "ENDLESS MUSEUM", Vector3(3.2, 2.65, 4.1), 0.0032, PI)
		Kit.label(self, "always another room", Vector3(3.2, 2.32, 4.09), 0.002, PI)
	for i in 8:
		var height := TIER_H
		var radius := lerpf(1.55, 0.62, float(i) / 7.0)
		tiers.append(Kit.cylinder(self, Vector3(0, height * (i + 0.5), 0), radius, height, i + 4))
		if not work_only:
			Kit.label(self, str(i + 4), Vector3(0, height * (i + 0.5), -radius - 0.006), 0.0014, PI)
	capsule = load("res://commons/primitives/capsule/capsule.tscn").instantiate()
	capsule.facture = "facet"  # Existing flat-face view of the same five-by-five construction.
	add_child(capsule)
	body = capsule.get_node("capsule")
	body.scale = Vector3.ONE * CAPSULE_SCALE
	body.material_override = Kit.material(Kit.BLACK)
	capsule.position = Vector3(0, 1.04 + 0.8, 0)
	# Preserve the authored five-by-five mesh and its 45-degree/second turn.
	for child in capsule.get_children():
		if child is Light3D:
			child.visible = false
	if not work_only:
		Kit.lamp(self, Vector3(-1.4, 3.2, -1.5), 1.6, 6)
		Kit.lamp(self, Vector3(1.8, 2.8, 1.5), 1.2, 6)
		Kit.label(self, "FIVE", Vector3(0, 0.11, -1.64), 0.0028, PI)

func _build_shrine() -> void:
	set_meta("mounted_interface", true)
	var root := Node3D.new()
	root.name = "CapsuleShrine"
	add_child(root)
	_shrine_root = root

	var m_white := PlatonicStudy.finish()
	var m_prime := _pbr(COL_CHARCOAL, 0.52, 0.14)
	var m_obsidian := _pbr(COL_OBSIDIAN, 0.34, 0.16)
	var m_steel := _pbr(COL_STEEL, 0.48, 0.28)
	var m_dais := _pbr(Color(0.08, 0.085, 0.098), 0.78, 0.06)
	var m_bone := _unshaded(COL_BONE)
	var m_crimson := _emissive(COL_CRIMSON, 0.58)
	var m_crimson_soft := _emissive(COL_CRIMSON, 0.36)

	_white_line_mat = _unshaded(COL_BONE)
	_dark_line_mat = _unshaded(COL_INK)

	# Pentagonal vertices: k=0 at rear -Z (single apex spine), k=2 & k=3 frame the open flat front (+Z).
	var verts: Array[Vector3] = []
	for k in range(5):
		var a: float = TAU * float(k) / 5.0
		verts.append(Vector3(sin(a) * SHRINE_R, 0.0, -cos(a) * SHRINE_R))

	# 1. Low pentagonal dais slab + perimeter hairline + single crimson VERTEX <-> FACE axis.
	var dais_h := 0.018
	var dais := _poly_drum(root, "ShrineDais", SHRINE_R + 0.09, dais_h, 5, Vector3(0.0, dais_h * 0.5, 0.0), m_dais, true)
	dais.rotation.y = PI  # flat edge at +Z, vertex at -Z
	_outline(dais, 20.0, true)
	_poly_ring_tubes(root, "DaisPerimeter", SHRINE_R + 0.055, dais_h + 0.004, 5, PI, 0.008, m_bone)
	var front_z: float = (SHRINE_R + 0.04) * cos(PI / 5.0)
	var rear_z: float = -(SHRINE_R + 0.04)
	_box(root, "VertexFaceAxis", Vector3(0.016, 0.004, front_z - rear_z), Vector3(0.0, dais_h + 0.003, (front_z + rear_z) * 0.5), m_crimson_soft)

	# Quiet front threshold dedication plate.
	var plate_z: float = front_z + 0.16
	_box(root, "DedicationPlate", Vector3(1.18, 0.010, 0.16), Vector3(0.0, 0.005, plate_z), m_dais)
	var lbl := BakedText.make_label_mesh("FIVE · ON FOUR THROUGH ELEVEN", COL_BONE, Vector2(1.06, 0.046), 2200, true, "bold")
	if lbl != null:
		lbl.name = "DedicationTitle"
		lbl.position = Vector3(0.0, 0.012, plate_z - 0.024)
		lbl.rotation_degrees.x = -90.0
		root.add_child(lbl)
	var sub := BakedText.make_label_mesh("PRIMES  5 · 7 · 11  —  IRREDUCIBLE", Color(0.84, 0.42, 0.44), Vector2(0.88, 0.032), 2000, true, "bold")
	if sub != null:
		sub.name = "DedicationSub"
		sub.position = Vector3(0.0, 0.012, plate_z + 0.030)
		sub.rotation_degrees.x = -90.0
		root.add_child(sub)

	# 2. Eight-tier ziggurat (4 through 11 radial segments).
	#    Composites (4, 6, 8, 9, 10): warm-white with crisp dark ink outlines.
	#    Primes (5, 7, 11): deep charcoal/black with crisp bone-white outlines + thin crimson top rim.
	for i in range(8):
		var n: int = i + 4
		var is_prime: bool = n in PRIME_TIERS
		var r: float = lerpf(1.48, 0.62, float(i) / 7.0)
		var y_base: float = dais_h + TIER_H * float(i)
		var y_mid: float = y_base + TIER_H * 0.5
		var tier := _poly_drum(root, "Resolution_%d" % n, r, TIER_H, n, Vector3(0.0, y_mid, 0.0), m_prime if is_prime else m_white, true)
		tier.set_meta("radial_segments", n)
		tier.set_meta("is_prime", is_prime)
		# Rotate so every tier presents a flat face to +Z (front). Odd tiers (5,7,9,11) put a sharp vertex at -Z.
		var rot_y: float = PI / float(n)
		tier.rotation.y = rot_y
		_outline(tier, 10.0, is_prime)
		if is_prime:
			_poly_ring_tubes(root, "PrimeRim_%d" % n, r + 0.004, y_base + TIER_H - 0.002, n, rot_y, 0.0065, m_crimson)
		tiers.append(tier)

		# Engraved numeral centered on the front (+Z) flat face of each tier.
		var apothem: float = r * cos(PI / float(n))
		var num_lbl := BakedText.make_label_mesh(str(n), COL_BONE if is_prime else COL_INK, Vector2(0.075, 0.068), 2200, true, "bold")
		if num_lbl != null:
			num_lbl.name = "TierNum_%d" % n
			num_lbl.position = Vector3(0.0, y_mid, apothem + 0.004)
			root.add_child(num_lbl)

	# 3. Pentagonal altar cradle atop tier 11 seating the 5-segment capsule.
	var ziggurat_top: float = dais_h + TIER_H * 8.0
	var cradle := _poly_drum(root, "AltarCradle", 0.36, CRADLE_H, 5, Vector3(0.0, ziggurat_top + CRADLE_H * 0.5, 0.0), m_obsidian, false)
	cradle.rotation.y = PI
	_outline(cradle, 15.0, true)
	_poly_ring_tubes(root, "CradleRim", 0.364, ziggurat_top + CRADLE_H, 5, PI, 0.007, m_crimson)

	# 4. The Relic: existing 5x5 faceted capsule, restored to obsidian black + crisp stereo-legible bone-white edge tubes.
	capsule = load("res://commons/primitives/capsule/capsule.tscn").instantiate()
	capsule.facture = "facet"
	add_child(capsule)
	body = capsule.get_node("capsule")
	body.scale = Vector3.ONE * CAPSULE_SCALE
	body.material_override = m_obsidian
	var cap_y: float = ziggurat_top + CRADLE_H + 0.5 * CAPSULE_SCALE
	capsule.position = Vector3(0.0, cap_y, 0.0)
	for child in capsule.get_children():
		if child is Light3D or child is Camera3D:
			child.visible = false
	_attach_capsule_edge_tubes(body, 0.0024, m_bone)

	# 5. Open pentagonal baldachin / shrine: 5 slim pillars, top ring beam, rafters, open oculus.
	for k in range(5):
		var vp: Vector3 = verts[k]
		var yaw: float = TAU * float(k) / 5.0
		var pillar := _box(root, "ShrinePillar_%d" % k, Vector3(PILLAR_W, SHRINE_H, PILLAR_W), Vector3(vp.x, dais_h + SHRINE_H * 0.5, vp.z), m_steel, true)
		pillar.rotation.y = yaw
		_outline(pillar, 20.0, true)
		var base_shoe := _box(root, "PillarShoe_%d" % k, Vector3(PILLAR_W + 0.055, 0.045, PILLAR_W + 0.055), Vector3(vp.x, dais_h + 0.0225, vp.z), m_obsidian)
		base_shoe.rotation.y = yaw
		_outline(base_shoe, 20.0, true)
		# Crisp crimson spine inlay on the single rear apex pillar (k = 0).
		if k == 0:
			_box(root, "ApexSpineInlay", Vector3(0.012, SHRINE_H - 0.16, 0.006), Vector3(vp.x, dais_h + SHRINE_H * 0.5, vp.z + PILLAR_W * 0.5 + 0.003), m_crimson_soft)

	# Outer pentagonal canopy ring beam.
	var beam_y: float = dais_h + SHRINE_H - 0.06
	for k in range(5):
		var p0: Vector3 = verts[k]
		var p1: Vector3 = verts[(k + 1) % 5]
		var mid: Vector3 = (p0 + p1) * 0.5
		var seg: Vector3 = p1 - p0
		var len_m: float = seg.length() + 0.06
		var beam := _box(root, "CanopyBeam_%d" % k, Vector3(len_m, 0.17, 0.15), Vector3(mid.x, beam_y, mid.z), m_steel)
		beam.rotation.y = atan2(-seg.z, seg.x)
		_outline(beam, 20.0, true)
	_poly_ring_tubes(root, "CanopyCrimsonLiner", SHRINE_R - 0.082, beam_y - 0.055, 5, PI, 0.0075, m_crimson)

	# Inner open pentagonal oculus + 5 sloping radial rafters.
	var oc_y: float = dais_h + OCULUS_Y
	_poly_ring_tubes(root, "OculusRing", OCULUS_R, oc_y, 5, PI, 0.024, m_steel)
	_poly_ring_tubes(root, "OculusOutline", OCULUS_R - 0.022, oc_y - 0.010, 5, PI, 0.006, m_bone)
	var rafter_st := SurfaceTool.new()
	rafter_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(5):
		var a: float = TAU * float(k) / 5.0
		var outer := Vector3(sin(a) * (SHRINE_R - 0.04), beam_y + 0.03, -cos(a) * (SHRINE_R - 0.04))
		var inner := Vector3(sin(a) * OCULUS_R, oc_y, -cos(a) * OCULUS_R)
		_append_tube(rafter_st, outer, inner, 0.018, 8)
	var rafters := MeshInstance3D.new()
	rafters.name = "CanopyRafters"
	rafters.mesh = rafter_st.commit()
	rafters.material_override = m_steel
	root.add_child(rafters)

	# 6. Open geometric halo (pentagon + inscribed pentagram) mounted on the rear apex pillar
	#    directly behind the capsule, silhouetting the 5-fold relic against the Void sky.
	var halo_center := Vector3(0.0, cap_y + 0.32, -SHRINE_R + PILLAR_W * 0.5 + 0.04)
	var halo_r := 0.98
	var halo_pts: Array[Vector3] = []
	for k in range(5):
		var a: float = TAU * float(k) / 5.0
		halo_pts.append(halo_center + Vector3(sin(a) * halo_r, cos(a) * halo_r, 0.0))
	var pent_st := SurfaceTool.new()
	pent_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(5):
		_append_tube(pent_st, halo_pts[k], halo_pts[(k + 1) % 5], 0.011, 10)
	var pent_halo := MeshInstance3D.new()
	pent_halo.name = "HaloPentagon"
	pent_halo.mesh = pent_st.commit()
	pent_halo.material_override = m_obsidian
	pent_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(pent_halo)

	var star_st := SurfaceTool.new()
	star_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(5):
		_append_tube(star_st, halo_pts[k], halo_pts[(k + 2) % 5], 0.0055, 8)
	var star_halo := MeshInstance3D.new()
	star_halo.name = "HaloPentagram"
	star_halo.mesh = star_st.commit()
	star_halo.material_override = m_crimson_soft
	star_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(star_halo)

	# 7. Single downward warm-white oculus spot illuminating the obsidian capsule & ziggurat.
	var spot := SpotLight3D.new()
	spot.name = "OculusSpot"
	spot.position = Vector3(0.0, oc_y - 0.12, 0.0)
	spot.rotation_degrees.x = -90.0
	spot.light_color = Color(1.0, 0.97, 0.92)
	spot.light_energy = 3.2
	spot.spot_range = 6.2
	spot.spot_angle = 38.0
	spot.spot_attenuation = 1.2
	spot.shadow_enabled = false
	root.add_child(spot)

func _attach_capsule_edge_tubes(target: MeshInstance3D, radius: float, mat: Material) -> void:
	if target == null or target.mesh == null or target.mesh.get_surface_count() == 0:
		return
	var arr := target.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var verts: Array[Vector3] = []
	var map: Dictionary = {}
	var tri_ids: Array[Vector3i] = []
	var tri_norms: Array[Vector3] = []
	var get_vid := func(v: Vector3) -> int:
		var key := "%d,%d,%d" % [roundi(v.x * 10000.0), roundi(v.y * 10000.0), roundi(v.z * 10000.0)]
		if map.has(key):
			return int(map[key])
		var nid := verts.size()
		verts.append(v)
		map[key] = nid
		return nid
	var n_idx: int = idx.size() if idx.size() >= 3 else vs.size()
	for t in range(0, n_idx, 3):
		var a: Vector3 = vs[idx[t]] if idx.size() >= 3 else vs[t]
		var b: Vector3 = vs[idx[t + 1]] if idx.size() >= 3 else vs[t + 1]
		var c: Vector3 = vs[idx[t + 2]] if idx.size() >= 3 else vs[t + 2]
		var nrm: Vector3 = (b - a).cross(c - a)
		if nrm.length() < 1e-8:
			continue
		tri_ids.append(Vector3i(get_vid.call(a), get_vid.call(b), get_vid.call(c)))
		tri_norms.append(nrm.normalized())

	var edge_norms: Dictionary = {}
	for ti in range(tri_ids.size()):
		var tv: Vector3i = tri_ids[ti]
		var pairs: Array[Vector2i] = [Vector2i(tv.x, tv.y), Vector2i(tv.y, tv.z), Vector2i(tv.z, tv.x)]
		for pr in pairs:
			var lo := mini(pr.x, pr.y)
			var hi := maxi(pr.x, pr.y)
			if lo == hi:
				continue
			var ek := Vector2i(lo, hi)
			if not edge_norms.has(ek):
				edge_norms[ek] = []
			(edge_norms[ek] as Array).append(tri_norms[ti])

	var cos_thresh := cos(deg_to_rad(8.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ek_var in edge_norms.keys():
		var ek: Vector2i = ek_var
		var ns: Array = edge_norms[ek]
		var keep := ns.size() != 2
		if not keep:
			var n0: Vector3 = ns[0]
			var n1: Vector3 = ns[1]
			keep = absf(n0.dot(n1)) < cos_thresh
		if keep:
			_append_tube(st, verts[ek.x], verts[ek.y], radius, 6)
	var tubes := MeshInstance3D.new()
	tubes.name = "CapsuleEdgeOutline"
	tubes.mesh = st.commit()
	tubes.material_override = mat
	tubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	target.add_child(tubes)

func _poly_drum(parent: Node3D, node_name: String, radius: float, height: float, segments: int, pos: Vector3, mat: Material, solid: bool) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = segments
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = cm.create_convex_shape()
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _poly_ring_tubes(parent: Node3D, node_name: String, radius: float, y: float, segments: int, rot_y: float, tube_r: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(segments):
		var a0: float = TAU * float(k) / float(segments) + rot_y
		var a1: float = TAU * float(k + 1) / float(segments) + rot_y
		var p0 := Vector3(sin(a0) * radius, y, cos(a0) * radius)
		var p1 := Vector3(sin(a1) * radius, y, cos(a1) * radius)
		_append_tube(st, p0, p1, tube_r, 8)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _append_tube(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, segs: int = 8) -> void:
	var d: Vector3 = b - a
	var h: float = d.length()
	if h < 1e-6:
		return
	var y: Vector3 = d / h
	var ref: Vector3 = Vector3.RIGHT if absf(y.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x: Vector3 = ref.cross(y).normalized()
	var z: Vector3 = x.cross(y)
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	st.append_from(cm, 0, Transform3D(Basis(x, y, z), (a + b) * 0.5))

func _outline(mi: MeshInstance3D, angle: float, light_ink: bool) -> void:
	EdgeOutline.refresh(mi, angle)
	var ov := mi.get_node_or_null("EdgeOutline") as MeshInstance3D
	if ov != null:
		ov.material_override = _white_line_mat if light_ink else _dark_line_mat
		ov.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat: Material, solid: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi

func _pbr(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _unshaded(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _emissive(col: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m
