extends Node3D
## Vertical Metabolic Shaft Umbilical — the Void Tower's visible cross-floor digestive tract.
##
## Threads continuously along the North-West inner rim of Shaft A (x = -12.78, z = -2.78)
## and the North-East inner rim of Shaft B (x = +12.78, z = -2.78) from F040 down to F213,
## clamped to every concrete floor slab collar with dark-steel brackets and animated by
## downward peristaltic pulse collars carrying each chapter's metabolic signal into the floor below.
##
## Strictly non-blocking: zero collision over the jump openings, 0.88m clear of corner landing pads,
## and mounted inside each floor's detail_root(level) so distant storeys cull automatically.

var _low_y: float = 0.0
var _high_y: float = 6.0
var _level: int = 40
var _time: float = 0.0
var _pulses: Array[Node3D] = []
var _pulse_phases: Array[float] = []


static func _chapter_accent(level: int) -> Color:
	if level <= 46:
		return Color(0.98, 0.42, 0.62)  # F040-F046 Tiles & Temple: Ada-pink + warm rose
	if level == 47:
		return Color(0.96, 0.24, 0.34)  # F047 Cloth Factory: woven crimson-pink
	if level <= 58:
		return Color(0.22, 0.88, 0.96)  # F048-F058 Forces: electric cyan vector pulse
	if level <= 72:
		return Color(0.28, 0.94, 0.82)  # F065-F072 Waves: harmonic turquoise resonance
	if level <= 108:
		return Color(0.98, 0.64, 0.24)  # F080-F108 Random & Shaders: amber-gold pulse
	return Color(0.84, 0.36, 0.98)      # F109-F213 Boolean / Swarm / Final: violet-pink


static func build_storey(parent: Node3D, level: int, low_y: float, high_y: float) -> Node3D:
	var script_res := preload("res://commons/void/architectural_kit/metabolic_shaft_umbilical.gd")
	var inst := Node3D.new()
	inst.set_script(script_res)
	inst.name = "MetabolicShaftUmbilical_F%03d" % level
	inst.call("configure_storey", level, low_y, high_y)
	parent.add_child(inst)
	return inst


func configure_storey(level: int, low_y: float, high_y: float) -> void:
	_level = level
	_low_y = low_y
	_high_y = high_y
	_pulses.clear()
	_pulse_phases.clear()

	var span_h := maxf(1.0, high_y - low_y)
	var mid_y := (low_y + high_y) * 0.5
	var accent := _chapter_accent(level)

	var dark_steel := StandardMaterial3D.new()
	dark_steel.albedo_color = Color(0.13, 0.15, 0.18)
	dark_steel.roughness = 0.42
	dark_steel.metallic = 0.68

	var conduit_core := StandardMaterial3D.new()
	conduit_core.albedo_color = Color(0.20, 0.22, 0.27)
	conduit_core.roughness = 0.36
	conduit_core.metallic = 0.45

	var vein_glow := StandardMaterial3D.new()
	vein_glow.albedo_color = accent
	vein_glow.emission_enabled = true
	vein_glow.emission = accent
	vein_glow.emission_energy_multiplier = 2.15
	vein_glow.roughness = 0.22

	var pulse_mat := StandardMaterial3D.new()
	pulse_mat.albedo_color = Color(0.98, 0.26, 0.56).lerp(accent, 0.42)
	pulse_mat.emission_enabled = true
	pulse_mat.emission = Color(0.98, 0.26, 0.56).lerp(accent, 0.42)
	pulse_mat.emission_energy_multiplier = 3.25
	pulse_mat.roughness = 0.16

	var core_cyl := CylinderMesh.new()
	core_cyl.top_radius = 0.135
	core_cyl.bottom_radius = 0.135
	core_cyl.height = span_h
	core_cyl.radial_segments = 14

	var rail_cyl := CylinderMesh.new()
	rail_cyl.top_radius = 0.040
	rail_cyl.bottom_radius = 0.040
	rail_cyl.height = span_h
	rail_cyl.radial_segments = 8

	var vein_cyl := CylinderMesh.new()
	vein_cyl.top_radius = 0.044
	vein_cyl.bottom_radius = 0.044
	vein_cyl.height = span_h
	vein_cyl.radial_segments = 8

	var collar_box := BoxMesh.new()
	collar_box.size = Vector3(0.58, 0.34, 0.58)

	var rib_cyl := CylinderMesh.new()
	rib_cyl.top_radius = 0.195
	rib_cyl.bottom_radius = 0.195
	rib_cyl.height = 0.10
	rib_cyl.radial_segments = 14

	var pulse_cyl := CylinderMesh.new()
	pulse_cyl.top_radius = 0.245
	pulse_cyl.bottom_radius = 0.245
	pulse_cyl.height = 0.32
	pulse_cyl.radial_segments = 14

	var branch_box := BoxMesh.new()
	branch_box.size = Vector3(0.14, 0.14, 1.55)

	# Mount cleanly inside North-West corner of Shaft A (-12.70, -2.70) and North-East corner of Shaft B (+12.70, -2.70)
	var corners: Array[Vector2] = [Vector2(-12.70, -2.70), Vector2(12.70, -2.70)]
	for ci in range(corners.size()):
		var cpos: Vector2 = corners[ci]
		var sgn_x: float = -1.0 if ci == 0 else 1.0
		var shaft_root := Node3D.new()
		shaft_root.name = "UmbilicalShaft%s" % ("A" if ci == 0 else "B")
		shaft_root.position = Vector3(cpos.x, 0.0, cpos.y)
		add_child(shaft_root)

		# Primary vertical dark-steel umbilical core
		var core := MeshInstance3D.new()
		core.mesh = core_cyl
		core.material_override = conduit_core
		core.position = Vector3(0.0, mid_y, 0.0)
		shaft_root.add_child(core)

		# Twin structural carrier rails hugging the concrete corner faces
		for roff in [Vector3(sgn_x * 0.16, mid_y, 0.0), Vector3(0.0, mid_y, -0.16)]:
			var rail := MeshInstance3D.new()
			rail.mesh = rail_cyl
			rail.material_override = dark_steel
			rail.position = roff
			shaft_root.add_child(rail)

		# Luminous metabolic signal vein facing inward into the open shaft void!
		var vein := MeshInstance3D.new()
		vein.mesh = vein_cyl
		vein.material_override = vein_glow
		vein.position = Vector3(-sgn_x * 0.135, mid_y, 0.135)
		shaft_root.add_child(vein)

		# Slab-edge bolted concrete collar clamp at floor rim (y = low_y - 0.18) & soffit clamp (y = high_y - 0.42)
		for cy in [low_y - 0.18, high_y - 0.48]:
			var clamp_m := MeshInstance3D.new()
			clamp_m.mesh = collar_box
			clamp_m.material_override = dark_steel
			clamp_m.position = Vector3(sgn_x * 0.06, cy, -0.06)
			shaft_root.add_child(clamp_m)

		# Ribbed structural flange rings spaced evenly along the 6.0m drop
		for ri in range(4):
			var ry := lerpf(low_y + 0.65, high_y - 0.95, float(ri) / 3.0)
			var rib := MeshInstance3D.new()
			rib.mesh = rib_cyl
			rib.material_override = dark_steel
			rib.position = Vector3(0.0, ry, 0.0)
			shaft_root.add_child(rib)

		# Horizontal ceiling intake manifold tying the vertical shaft umbilical into the floor's north ceiling bay!
		var branch := MeshInstance3D.new()
		branch.mesh = branch_box
		branch.material_override = dark_steel
		branch.position = Vector3(0.0, high_y - 0.56, -0.78)
		shaft_root.add_child(branch)

		# 3 animated downward peristaltic pulse collars flowing from floor above -> floor below!
		for pi in range(3):
			var pnode := MeshInstance3D.new()
			pnode.name = "PeristalticPulse_%d" % pi
			pnode.mesh = pulse_cyl
			pnode.material_override = pulse_mat
			var phase := fposmod(float(pi) / 3.0 + float(level % 5) * 0.17 + (0.15 if ci == 1 else 0.0), 1.0)
			pnode.position = Vector3(0.0, lerpf(high_y - 0.3, low_y + 0.3, phase), 0.0)
			shaft_root.add_child(pnode)
			_pulses.append(pnode)
			_pulse_phases.append(phase)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += minf(delta, 0.05)
	for i in range(_pulses.size()):
		var pn := _pulses[i]
		if not is_instance_valid(pn):
			continue
		# Peristaltic wave flows continuously DOWNWARD along the tower's chronological descent (high_y -> low_y)!
		var t := fposmod(_pulse_phases[i] + _time * 0.24, 1.0)
		pn.position.y = lerpf(_high_y - 0.25, _low_y + 0.25, t)
		var swell := 0.92 + 0.24 * sin(t * PI)
		pn.scale = Vector3(swell, 1.0, swell)
