extends RefCounted
class_name ArchGeometry
## Procedural 3D architectural geometry builders for the Void Tower Intensity Kit:
##   - Extruded portal arch walls ("semicircular", "pointed", "asymmetric") with real walk-through collision
##   - Recessed blind-arch niche walls (Ashlar Cloister)
##   - 3D sinusoidal pleated crimson curtains
##   - Subdivided luminous ceiling coffer strips
##   - Timber & steel scaffolding study frames


static func _push_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	# Godot 4 front-face winding is CW when viewed from outside: (a, d, c) and (a, c, b)
	var n := (d - a).cross(b - a).normalized()
	st.set_normal(n)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(d)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(c)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(c)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)


static func _arch_curve_points(opening_w: float, opening_h: float, style: String, segs: int = 24) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var hw := opening_w * 0.5
	match style:
		"pointed":
			# Gothic / catenary pointed ogive arch (Reference Image 2)
			var spring_y := opening_h * 0.52
			var arch_h := opening_h - spring_y
			pts.append(Vector2(-hw, 0.0))
			pts.append(Vector2(-hw, spring_y))
			var half_s := maxi(6, segs / 2)
			for i in range(1, half_s + 1):
				var t := float(i) / float(half_s)
				var x := lerpf(-hw, 0.0, t)
				var y := spring_y + arch_h * sin(t * PI * 0.5) * (0.76 + 0.24 * t)
				pts.append(Vector2(x, y))
			for i in range(1, half_s):
				var t := float(i) / float(half_s)
				var x := lerpf(0.0, hw, t)
				var u := 1.0 - t
				var y := spring_y + arch_h * sin(u * PI * 0.5) * (0.76 + 0.24 * u)
				pts.append(Vector2(x, y))
			pts.append(Vector2(hw, spring_y))
			pts.append(Vector2(hw, 0.0))
		"asymmetric":
			# Asymmetric cut archway: crisp vertical left jamb + pitched gable peak + sweeping right curve (Reference Image 3)
			var left_spring := opening_h * 0.72
			var peak_x := -hw * 0.14
			var peak_y := opening_h
			var right_spring := opening_h * 0.42
			pts.append(Vector2(-hw, 0.0))
			pts.append(Vector2(-hw, left_spring))
			# Pitched straight cut from left shoulder up to asymmetric apex
			for i in range(1, 5):
				var t := float(i) / 4.0
				pts.append(Vector2(lerpf(-hw, peak_x, t), lerpf(left_spring, peak_y, t)))
			# Sweeping organic curve down to right jamb
			var curve_s := maxi(10, segs - 6)
			for i in range(1, curve_s + 1):
				var t := float(i) / float(curve_s)
				var ang := t * PI * 0.5
				var x := peak_x + (hw - peak_x) * sin(ang)
				var y := right_spring + (peak_y - right_spring) * cos(ang)
				pts.append(Vector2(x, y))
			pts.append(Vector2(hw, 0.0))
		_:
			# Semicircular classical/brutalist portal arch (Reference Image 1)
			var r := hw
			var spring_y := maxf(0.4, opening_h - r)
			pts.append(Vector2(-hw, 0.0))
			pts.append(Vector2(-hw, spring_y))
			for i in range(1, segs):
				var a := PI - float(i) / float(segs) * PI
				pts.append(Vector2(cos(a) * r, spring_y + sin(a) * r))
			pts.append(Vector2(hw, spring_y))
			pts.append(Vector2(hw, 0.0))
	return pts


static func build_arch_wall(
	parent: Node3D,
	title: String,
	at: Vector3,
	total_w: float,
	total_h: float,
	thickness: float,
	opening_w: float,
	opening_h: float,
	style: String,
	mat: Material,
	soffit_mat: Material = null,
	with_collision: bool = true
) -> Node3D:
	var root := Node3D.new()
	root.name = title
	root.position = at
	parent.add_child(root)

	var inner := _arch_curve_points(opening_w, opening_h, style, 22)
	var hw := total_w * 0.5
	var hz := thickness * 0.5
	var st_face := SurfaceTool.new()
	st_face.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_soffit := SurfaceTool.new()
	st_soffit.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Build spandrel & jamb quads from each arch curve point radially outward to the outer wall rectangle
	var outer: Array[Vector2] = []
	for p in inner:
		var ox := p.x
		var oy := total_h
		if is_equal_approx(p.x, -opening_w * 0.5) and p.y < opening_h * 0.65:
			ox = -hw
			oy = p.y
		elif is_equal_approx(p.x, opening_w * 0.5) and p.y < opening_h * 0.65:
			ox = hw
			oy = p.y
		else:
			# Project smoothly toward top or side corners
			if p.x < -opening_w * 0.36:
				ox = -hw
				oy = total_h
			elif p.x > opening_w * 0.36:
				ox = hw
				oy = total_h
			else:
				ox = clampf(p.x * (hw / maxf(0.2, opening_w * 0.5)), -hw, hw)
				oy = total_h
		outer.append(Vector2(ox, oy))

	# Clean piecewise outer boundary so left jamb, top lintel, and right jamb have crisp mitered corners
	outer.clear()
	var n_pts := inner.size()
	for idx in range(n_pts):
		var p := inner[idx]
		if idx == 0:
			outer.append(Vector2(-hw, 0.0))
		elif idx == n_pts - 1:
			outer.append(Vector2(hw, 0.0))
		elif idx == 1:
			outer.append(Vector2(-hw, total_h))
		elif idx == n_pts - 2:
			outer.append(Vector2(hw, total_h))
		else:
			var frac := float(idx - 1) / float(maxi(1, n_pts - 3))
			outer.append(Vector2(lerpf(-hw, hw, frac), total_h))

	for i in range(n_pts - 1):
		var i0 := inner[i]
		var i1 := inner[i + 1]
		var o0 := outer[i]
		var o1 := outer[i + 1]
		# Front face (+Z)
		_push_quad(st_face,
			Vector3(o0.x, o0.y, hz), Vector3(i0.x, i0.y, hz),
			Vector3(i1.x, i1.y, hz), Vector3(o1.x, o1.y, hz))
		# Back face (-Z)
		_push_quad(st_face,
			Vector3(i0.x, i0.y, -hz), Vector3(o0.x, o0.y, -hz),
			Vector3(o1.x, o1.y, -hz), Vector3(i1.x, i1.y, -hz))
		# Inner arch soffit (intrados) — front normal points inward toward opening to catch trapped vault light!
		_push_quad(st_soffit,
			Vector3(i0.x, i0.y, hz), Vector3(i1.x, i1.y, hz),
			Vector3(i1.x, i1.y, -hz), Vector3(i0.x, i0.y, -hz))
		# Outer perimeter cap
		_push_quad(st_face,
			Vector3(o0.x, o0.y, hz), Vector3(o1.x, o1.y, hz),
			Vector3(o1.x, o1.y, -hz), Vector3(o0.x, o0.y, -hz))

	st_face.generate_normals()
	var mi_face := MeshInstance3D.new()
	mi_face.name = "ArchFace"
	mi_face.mesh = st_face.commit()
	mi_face.material_override = mat
	root.add_child(mi_face)

	st_soffit.generate_normals()
	var mi_sof := MeshInstance3D.new()
	mi_sof.name = "ArchSoffit"
	mi_sof.mesh = st_soffit.commit()
	mi_sof.material_override = soffit_mat if soffit_mat != null else mat
	root.add_child(mi_sof)

	# Walk-through jamb colliders (left & right pillars + top lintel)
	if with_collision:
		var side_w := maxf(0.18, (total_w - opening_w) * 0.5)
		var body := StaticBody3D.new()
		body.name = "ArchCollider"
		root.add_child(body)
		for s in [-1.0, 1.0]:
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(side_w, total_h, thickness)
			cs.shape = bx
			cs.position = Vector3(s * (opening_w * 0.5 + side_w * 0.5), total_h * 0.5, 0.0)
			body.add_child(cs)
	return root


static func build_box(parent: Node3D, title: String, at: Vector3, sz: Vector3, mat: Material, solid := true) -> Node3D:
	var n: Node3D = StaticBody3D.new() if solid else Node3D.new()
	n.name = title
	n.position = at
	parent.add_child(n)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	n.add_child(mi)
	if solid:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		n.add_child(cs)
	return n


static func build_recessed_niche_wall(
	parent: Node3D,
	title: String,
	at: Vector3,
	length: float,
	height: float,
	side_sign: float,
	niche_count: int,
	wall_mat: Material,
	niche_back_mat: Material
) -> Node3D:
	## Deep carved stone corridor wall along Z with recessed arched artifact niches & continuous bench sill (Reference Image 1).
	var root := Node3D.new()
	root.name = title
	root.position = at
	parent.add_child(root)

	var outer_t := 0.24
	var pier_depth := 0.46
	var sill_h := 0.62
	var head_h := 0.85
	var bay_len := length / float(niche_count)
	var pier_w := bay_len * 0.30

	# Continuous back backing wall (outside face)
	build_box(root, "BackingWall", Vector3(side_sign * (pier_depth * 0.5 + outer_t * 0.5), height * 0.5, 0.0), Vector3(outer_t, height, length), niche_back_mat, true)
	# Continuous low stone sill / ledge along the corridor floor (Reference Image 1!)
	build_box(root, "CorridorSill", Vector3(0.0, sill_h * 0.5, 0.0), Vector3(pier_depth, sill_h, length), wall_mat, true)
	# Continuous top entablature frieze
	build_box(root, "TopFrieze", Vector3(0.0, height - head_h * 0.5, 0.0), Vector3(pier_depth, head_h, length), wall_mat, false)

	# Pier pilasters framing each recessed niche
	for i in range(niche_count + 1):
		var pz := -length * 0.5 + float(i) * bay_len
		var w := pier_w if (i > 0 and i < niche_count) else pier_w * 0.72
		build_box(root, "Pier_%d" % i, Vector3(0.0, height * 0.5, pz), Vector3(pier_depth, height, w), wall_mat, true)

	# Shallow arched niche headers tucked between piers
	for i in range(niche_count):
		var cz := -length * 0.5 + (float(i) + 0.5) * bay_len
		var niche_open := bay_len - pier_w
		var arch := build_arch_wall(
			root, "NicheArch_%d" % i,
			Vector3(0.0, sill_h, cz),
			niche_open + 0.06, height - sill_h - head_h + 0.14, pier_depth * 0.92,
			niche_open * 0.86, height - sill_h - head_h - 0.06,
			"semicircular", wall_mat, wall_mat, false
		)
		arch.rotation_degrees.y = 90.0
	return root


static func build_pleated_curtain(
	parent: Node3D,
	title: String,
	at: Vector3,
	width: float,
	height: float,
	mat: Material,
	folds: int = 11,
	fold_depth: float = 0.15
) -> MeshInstance3D:
	## 3D sinusoidal pleated velvet curtain hanging floor-to-ceiling (Reference Image 3).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs_x := folds * 6
	var segs_y := 8
	for iy in range(segs_y):
		var v0 := float(iy) / float(segs_y)
		var v1 := float(iy + 1) / float(segs_y)
		var y0 := v0 * height
		var y1 := v1 * height
		# Gentle gravity drape sway toward bottom hem
		var sway0 := (1.0 - v0) * 0.06
		var sway1 := (1.0 - v1) * 0.06
		for ix in range(segs_x):
			var u0 := float(ix) / float(segs_x)
			var u1 := float(ix + 1) / float(segs_x)
			var x0 := (u0 - 0.5) * width
			var x1 := (u1 - 0.5) * width
			var z0 := sin(u0 * float(folds) * TAU) * fold_depth + sway0 * cos(u0 * PI * 3.0)
			var z1 := sin(u1 * float(folds) * TAU) * fold_depth + sway0 * cos(u1 * PI * 3.0)
			var z2 := sin(u1 * float(folds) * TAU) * fold_depth + sway1 * cos(u1 * PI * 3.0)
			var z3 := sin(u0 * float(folds) * TAU) * fold_depth + sway1 * cos(u0 * PI * 3.0)
			_push_quad(st, Vector3(x0, y0, z0), Vector3(x1, y0, z1), Vector3(x1, y1, z2), Vector3(x0, y1, z3))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.position = at
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func build_mist_portal(parent: Node3D, title: String, at: Vector3, width: float, height: float, tint: Color, alpha := 0.88) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.position = at
	var qm := QuadMesh.new()
	qm.size = Vector2(width, height)
	mi.mesh = qm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(tint.r, tint.g, tint.b, alpha)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func build_scaffold_frame_bay(
	parent: Node3D,
	title: String,
	at: Vector3,
	width: float,
	height: float,
	depth: float,
	timber_mat: Material,
	steel_mat: Material,
	deck_y: float = -1.0
) -> Node3D:
	## Reusable timber + dark steel scaffolding study frame (standards, ledgers, X-braces, optional elevated study deck).
	var root := Node3D.new()
	root.name = title
	root.position = at
	parent.add_child(root)

	var hw := width * 0.5
	var hd := depth * 0.5
	var post_t := 0.085
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			build_box(root, "Post_%d_%d" % [int(sx), int(sz)], Vector3(sx * hw, height * 0.5, sz * hd), Vector3(post_t, height, post_t), steel_mat, true)
	# Horizontal ledgers along Z & X
	var levels := [1.25, height - 0.14]
	if deck_y > 0.2:
		levels.append(deck_y)
	for ly in levels:
		for sx in [-1.0, 1.0]:
			build_box(root, "LedgerZ_%.1f_%d" % [ly, int(sx)], Vector3(sx * hw, ly, 0.0), Vector3(0.065, 0.09, depth), timber_mat, false)
		for sz in [-1.0, 1.0]:
			# Keep walk-through axis completely unobstructed below head height when deck_y < 0
			if ly > 2.4 or (deck_y > 0.2 and sz < 0.0):
				build_box(root, "LedgerX_%.1f_%d" % [ly, int(sz)], Vector3(0.0, ly, sz * hd), Vector3(width, 0.09, 0.065), timber_mat, false)
	# Diagonal X-braces on left & right sides
	var brace_len := sqrt(depth * depth + (height * 0.45) * (height * 0.45))
	var brace_ang := atan2(height * 0.45, depth)
	for sx in [-1.0, 1.0]:
		var b := build_box(root, "Brace_%d" % int(sx), Vector3(sx * (hw + 0.02), height * 0.55, 0.0), Vector3(0.04, 0.055, brace_len), steel_mat, false)
		b.rotation.x = brace_ang * sx
	# Optional walkable elevated timber study deck with guardrail
	if deck_y > 0.2:
		build_box(root, "ElevatedTimberDeck", Vector3(0.0, deck_y - 0.07, 0.0), Vector3(width - 0.12, 0.14, depth - 0.12), timber_mat, true)
		# Back + side guardrails above the elevated deck
		build_box(root, "BackRail", Vector3(0.0, deck_y + 0.95, -hd), Vector3(width, 0.06, 0.06), steel_mat, true)
		for sx in [-1.0, 1.0]:
			build_box(root, "SideRail_%d" % int(sx), Vector3(sx * hw, deck_y + 0.95, 0.0), Vector3(0.06, 0.06, depth), steel_mat, true)
	return root
