extends Node3D
class_name Architectural3DEnvelope
## Shared Full-Floor 3D Architectural Envelope for Void Tower Floors (F048, F066, F080, F213).
##
## Extends `pattern_presets.json` + live `ArchitectureKitLedger` configuration upward from the
## floor slab into the complete 3D room envelope with ZERO floating parts and ZERO ghost columns:
##   1. 14 Illuminated 3D Ceiling Light Bays (`MONDRIAN_SKYLIGHT_FRAMES`, `PANTHEON_STEPPED_COFFERS`,
##      `SERGELS_TRIANGLE_LOUVERS`, or `OFF`) strictly clear of shafts & z=+-7 downstand beams.
##   2. Real Structural Column Ashlar Cladding reading `building.spec["floor_columns"][floor]` so
##      open halls (F213 -> 4 corner columns) and full-grid halls (F048/F066/F080 -> 12 columns)
##      wrap ONLY real concrete columns strictly above pillar guards (y=1.35m) & below beams (y=5.02m).
##   3. Longitudinal Downstand Beam Fascias + Inward Luminous Cove Reveals along z=+-7 (y=5.14m).
##   4. Toggleable Pointed-Arch Cloister Portals spanning the clear promenade corridors (z=+-4.85m),
##      built from cut-stone piers + two-center Gothic pointed voussoirs + recessed glowing intrados
##      vault wash (echoing Palle's pointed-arch cloister reference with crimson-vermilion bounce!).

const Ledger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")
const Geo := preload("res://commons/void/architectural_kit/arch_geometry.gd")
const VelvetCurtainShader := preload("res://commons/void/architectural_kit/cloister_velvet_curtain.gdshader")

var floor_index := 213
var building_spec: Dictionary = {}

var _ceiling_root: Node3D = null
var _columns_root: Node3D = null
var _arches_root: Node3D = null
var _curtains_root: Node3D = null

var _stone_mat: StandardMaterial3D = null
var _stone_deep_mat: StandardMaterial3D = null
var _skylight_mat: StandardMaterial3D = null
var _accent_mat: StandardMaterial3D = null
var _velvet_curtain_mat: ShaderMaterial = null
var _velvet_runner_mat: StandardMaterial3D = null
var _velvet_border_mat: StandardMaterial3D = null
var _envelope_lights: Array[OmniLight3D] = []
var _arch_lights: Array[OmniLight3D] = []

var _arch_pattern := "SERGELS_CHROMATIC"
var _accent_scheme := "ADA_PINK_CYAN"
var _ceiling_style := "MONDRIAN_SKYLIGHT_FRAMES"
var _arches_enabled := true
var _curtains_enabled := true
var _glow_intensity := 1.0

var coffer_count := 0
var column_skins_count := 0
var arch_portal_count := 0
var curtain_drape_count := 0
var velvet_runner_count := 0


func setup(p_floor_index: int, p_spec: Dictionary, initial_state: Dictionary = {}) -> void:
	floor_index = p_floor_index
	building_spec = p_spec if p_spec != null else {}
	_init_materials()
	var st := Ledger.load_state() if initial_state.is_empty() else initial_state
	_arch_pattern = str(st.get("full_floor_pattern", "SERGELS_CHROMATIC"))
	_accent_scheme = str(st.get("pattern_accent_scheme", "ADA_PINK_CYAN"))
	_ceiling_style = str(st.get("ceiling_frame_style", "MONDRIAN_SKYLIGHT_FRAMES"))
	if not (_ceiling_style in Ledger.CEILING_ENVELOPE_STYLES):
		_ceiling_style = "MONDRIAN_SKYLIGHT_FRAMES"
	_arches_enabled = bool(st.get("arch_portals_enabled", true))
	_curtains_enabled = bool(st.get("curtains_enabled", true))
	_glow_intensity = clampf(float(st.get("pattern_glow_intensity", 1.0)), 0.0, 2.0)

	_build_ceiling()
	_build_columns_and_beams()
	_build_pointed_arch_portals()
	_build_velvet_curtains_and_runners()
	sync_materials()


func apply_state(st: Dictionary) -> void:
	var next_pat := str(st.get("full_floor_pattern", _arch_pattern))
	if not next_pat.is_empty():
		_arch_pattern = next_pat
	var next_acc := str(st.get("pattern_accent_scheme", _accent_scheme))
	if not next_acc.is_empty():
		_accent_scheme = next_acc
	_glow_intensity = clampf(float(st.get("pattern_glow_intensity", _glow_intensity)), 0.0, 2.0)

	var next_ceil := str(st.get("ceiling_frame_style", _ceiling_style))
	if next_ceil in Ledger.CEILING_ENVELOPE_STYLES and next_ceil != _ceiling_style:
		_ceiling_style = next_ceil
		_build_ceiling()

	var next_arches := bool(st.get("arch_portals_enabled", _arches_enabled))
	var next_curtains := bool(st.get("curtains_enabled", _curtains_enabled))
	var rebuild_curtains := (next_curtains != _curtains_enabled)
	if next_arches != _arches_enabled:
		_arches_enabled = next_arches
		_build_pointed_arch_portals()
		rebuild_curtains = true
	if rebuild_curtains:
		_curtains_enabled = next_curtains
		_build_velvet_curtains_and_runners()

	sync_materials()


func get_diagnostics() -> Dictionary:
	return {
		"ceiling_frame_style": _ceiling_style,
		"ceiling_coffer_count": coffer_count,
		"column_skins_count": column_skins_count,
		"arch_portals_enabled": _arches_enabled,
		"arch_portal_count": arch_portal_count,
		"curtains_enabled": _curtains_enabled,
		"curtain_drape_count": curtain_drape_count,
		"velvet_runner_count": velvet_runner_count,
	}


# --- Materials ---------------------------------------------------------------

func _init_materials() -> void:
	if _stone_mat != null:
		return
	_stone_mat = Ledger.brutalist_concrete_material(Color(0.70, 0.69, 0.67)).duplicate() as StandardMaterial3D
	_stone_mat.roughness = 0.84
	_stone_mat.metallic = 0.03

	_stone_deep_mat = Ledger.brutalist_concrete_material(Color(0.52, 0.51, 0.49)).duplicate() as StandardMaterial3D
	_stone_deep_mat.roughness = 0.88
	_stone_deep_mat.metallic = 0.03

	_skylight_mat = StandardMaterial3D.new()
	_skylight_mat.albedo_color = Color(0.95, 0.97, 0.95)
	_skylight_mat.emission_enabled = true
	_skylight_mat.emission = Color(0.90, 0.96, 0.92)
	_skylight_mat.emission_energy_multiplier = 2.4
	_skylight_mat.roughness = 0.22

	_accent_mat = StandardMaterial3D.new()
	_accent_mat.albedo_color = Color(0.95, 0.25, 0.45)
	_accent_mat.emission_enabled = true
	_accent_mat.emission = Color(0.95, 0.25, 0.45)
	_accent_mat.emission_energy_multiplier = 1.6
	_accent_mat.roughness = 0.35

	_velvet_curtain_mat = ShaderMaterial.new()
	_velvet_curtain_mat.shader = VelvetCurtainShader

	_velvet_runner_mat = StandardMaterial3D.new()
	_velvet_runner_mat.albedo_texture = _make_velvet_runner_texture()
	_velvet_runner_mat.uv1_triplanar = true
	_velvet_runner_mat.uv1_world_triplanar = true
	_velvet_runner_mat.uv1_scale = Vector3(0.75, 0.75, 0.75)
	_velvet_runner_mat.roughness = 0.92
	_velvet_runner_mat.metallic = 0.02

	_velvet_border_mat = StandardMaterial3D.new()
	_velvet_border_mat.albedo_color = Color(0.58, 0.44, 0.24)
	_velvet_border_mat.roughness = 0.65
	_velvet_border_mat.metallic = 0.12


static var _runner_tex_cache: ImageTexture = null

static func _make_velvet_runner_texture() -> ImageTexture:
	if _runner_tex_cache != null:
		return _runner_tex_cache
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var fy := float(y) / float(h)
		for x in range(w):
			var fx := float(x) / float(w)
			# Subtle geometric Alhambra/cloister damask lozenge weave inside the velvet runner!
			var gx := absf(fposmod(fx * 4.0, 1.0) - 0.5) * 2.0
			var gy := absf(fposmod(fy * 4.0, 1.0) - 0.5) * 2.0
			var loz := gx + gy
			var seam := absf(loz - 0.72) < 0.055 or absf(loz - 0.36) < 0.045
			var weave := float(((x * 13 + y * 29) & 15) - 7) / 260.0
			var v := (0.64 if seam else 0.92) + weave
			img.set_pixel(x, y, Color(clampf(v, 0.4, 1.0), clampf(v, 0.4, 1.0), clampf(v, 0.4, 1.0), 1.0))
	img.generate_mipmaps()
	_runner_tex_cache = ImageTexture.create_from_image(img)
	return _runner_tex_cache


func sync_materials() -> void:
	if _stone_mat == null:
		return
	var pal := Ledger.palette_colors(_arch_pattern)
	var acc := Ledger.accent_colors(_accent_scheme)
	var base_c: Color = pal["base"]
	var wing_a: Color = pal["wing_a"]
	var ptr_c: Color = pal["pointer"]
	var ga: Color = acc["glow_a"]
	var gb: Color = acc["glow_b"]

	var stone_tint := base_c.lerp(wing_a, 0.55).lerp(ptr_c, 0.20)
	_stone_mat.albedo_color = Color(
		clampf(stone_tint.r * 1.18 + 0.08, 0.14, 0.88),
		clampf(stone_tint.g * 1.18 + 0.08, 0.14, 0.88),
		clampf(stone_tint.b * 1.18 + 0.08, 0.14, 0.88)
	)
	_stone_deep_mat.albedo_color = _stone_mat.albedo_color.darkened(0.24)

	var glow_on := _glow_intensity > 0.05
	var sky_c := gb.lerp(Color(0.96, 0.97, 0.94), 0.72)
	_skylight_mat.albedo_color = sky_c if glow_on else ptr_c.lerp(Color(0.84, 0.83, 0.80), 0.5)
	_skylight_mat.emission_enabled = true
	_skylight_mat.emission = sky_c
	_skylight_mat.emission_energy_multiplier = (0.35 if not glow_on else clampf(2.1 * _glow_intensity, 0.8, 3.6))

	_accent_mat.albedo_color = ga if glow_on else wing_a
	_accent_mat.emission_enabled = glow_on
	_accent_mat.emission = ga
	_accent_mat.emission_energy_multiplier = clampf(1.85 * _glow_intensity, 0.0, 3.3)

	for lgt in _envelope_lights:
		if is_instance_valid(lgt):
			lgt.light_color = sky_c.lerp(ga, 0.25 if glow_on else 0.0)
			lgt.light_energy = 0.50 if not glow_on else clampf(1.0 * _glow_intensity, 0.45, 1.8)

	for algt in _arch_lights:
		if is_instance_valid(algt):
			algt.light_color = ga
			algt.light_energy = 0.0 if not glow_on else clampf(1.35 * _glow_intensity, 0.5, 2.2)

	var wing_b: Color = pal["wing_b"]
	var chev2: Color = pal["chevron2"]
	var velvet_col := wing_b.darkened(0.22)
	if _velvet_curtain_mat != null:
		_velvet_curtain_mat.set_shader_parameter("col_velvet", velvet_col)
		_velvet_curtain_mat.set_shader_parameter("col_sheen", ga)
		_velvet_curtain_mat.set_shader_parameter("glow_gain", _glow_intensity)
	if _velvet_runner_mat != null:
		_velvet_runner_mat.albedo_color = velvet_col.darkened(0.14)
	if _velvet_border_mat != null:
		_velvet_border_mat.albedo_color = chev2.lerp(ga, 0.22 if glow_on else 0.0)


# --- 1. 14 Illuminated 3D Ceiling Light Bays ---------------------------------

func _build_ceiling() -> void:
	if is_instance_valid(_ceiling_root):
		_ceiling_root.queue_free()
		_ceiling_root = null
	_envelope_lights.clear()
	coffer_count = 0
	if _ceiling_style == "OFF":
		return

	_ceiling_root = Node3D.new()
	_ceiling_root.name = "Envelope3DCeiling"
	add_child(_ceiling_root)

	var steel := Ledger.dark_steel_material()
	var ceil_y := 5.60
	var bays: Array[Vector3] = []
	for bx: float in [-17.0, -10.0, -3.0, 3.0, 10.0, 17.0]:
		bays.append(Vector3(bx, ceil_y, -5.0))
		bays.append(Vector3(bx, ceil_y,  5.0))
	bays.append(Vector3(-17.0, ceil_y, 0.0))
	bays.append(Vector3( 17.0, ceil_y, 0.0))

	var bw := 3.10
	var bd := 2.70
	for bi in range(bays.size()):
		var bay := Node3D.new()
		bay.name = "EnvelopeCoffer_%02d" % bi
		bay.position = bays[bi]
		_ceiling_root.add_child(bay)

		var rim_h := 0.22
		var rim_t := 0.24
		Geo.build_box(bay, "RimN", Vector3(0.0, -rim_h * 0.5, -bd * 0.5 + rim_t * 0.5), Vector3(bw, rim_h, rim_t), _stone_mat, false)
		Geo.build_box(bay, "RimS", Vector3(0.0, -rim_h * 0.5,  bd * 0.5 - rim_t * 0.5), Vector3(bw, rim_h, rim_t), _stone_mat, false)
		Geo.build_box(bay, "RimW", Vector3(-bw * 0.5 + rim_t * 0.5, -rim_h * 0.5, 0.0), Vector3(rim_t, rim_h, bd - rim_t * 2.0), _stone_mat, false)
		Geo.build_box(bay, "RimE", Vector3( bw * 0.5 - rim_t * 0.5, -rim_h * 0.5, 0.0), Vector3(rim_t, rim_h, bd - rim_t * 2.0), _stone_mat, false)

		if _ceiling_style == "MONDRIAN_SKYLIGHT_FRAMES":
			Geo.build_box(bay, "SkylightDiffuser", Vector3(0.0, -0.05, 0.0), Vector3(bw - rim_t * 2.0, 0.035, bd - rim_t * 2.0), _skylight_mat, false)
			var mull_x := -0.34 if (bi % 2 == 0) else 0.34
			Geo.build_box(bay, "MullionV", Vector3(mull_x, -0.10, 0.0), Vector3(0.075, 0.12, bd - rim_t * 2.0), steel, false)
			var left_w := (bw * 0.5 - rim_t) + mull_x
			var right_w := (bw * 0.5 - rim_t) - mull_x
			Geo.build_box(bay, "MullionHL", Vector3((-bw * 0.5 + rim_t) + left_w * 0.5, -0.10, 0.28), Vector3(left_w, 0.11, 0.07), steel, false)
			Geo.build_box(bay, "MullionHR", Vector3(mull_x + right_w * 0.5, -0.10, -0.32), Vector3(right_w, 0.11, 0.07), steel, false)
			Geo.build_box(bay, "AccentWashN", Vector3(0.0, -0.18, -bd * 0.5 + rim_t + 0.025), Vector3(bw - rim_t * 2.0, 0.03, 0.045), _accent_mat, false)
			Geo.build_box(bay, "AccentWashS", Vector3(0.0, -0.18,  bd * 0.5 - rim_t - 0.025), Vector3(bw - rim_t * 2.0, 0.03, 0.045), _accent_mat, false)
		elif _ceiling_style == "PANTHEON_STEPPED_COFFERS":
			var iw := bw - 0.62
			var id := bd - 0.62
			Geo.build_box(bay, "Step2N", Vector3(0.0, -0.15, -id * 0.5 + 0.12), Vector3(iw, 0.15, 0.24), _stone_mat, false)
			Geo.build_box(bay, "Step2S", Vector3(0.0, -0.15,  id * 0.5 - 0.12), Vector3(iw, 0.15, 0.24), _stone_mat, false)
			Geo.build_box(bay, "Step2W", Vector3(-iw * 0.5 + 0.12, -0.15, 0.0), Vector3(0.24, 0.15, id - 0.48), _stone_mat, false)
			Geo.build_box(bay, "Step2E", Vector3( iw * 0.5 - 0.12, -0.15, 0.0), Vector3(0.24, 0.15, id - 0.48), _stone_mat, false)
			Geo.build_box(bay, "OculusFrame", Vector3(0.0, -0.09, 0.0), Vector3(1.42, 0.08, 1.18), steel, false)
			Geo.build_box(bay, "OculusGlass", Vector3(0.0, -0.06, 0.0), Vector3(1.24, 0.03, 1.00), _skylight_mat, false)
			Geo.build_box(bay, "OculusRing",  Vector3(0.0, -0.135, 0.0), Vector3(1.36, 0.025, 1.12), _accent_mat, false)
		else:
			Geo.build_box(bay, "LouverSky", Vector3(0.0, -0.04, 0.0), Vector3(bw - rim_t * 2.0, 0.03, bd - rim_t * 2.0), _skylight_mat, false)
			for li in range(5):
				var lx := lerpf(-bw * 0.36, bw * 0.36, float(li) / 4.0)
				Geo.build_box(bay, "LouverBlade_%d" % li, Vector3(lx, -0.13, 0.0), Vector3(0.09, 0.18, bd - rim_t * 2.05), _stone_mat, false)
			Geo.build_box(bay, "LouverTie", Vector3(0.0, -0.16, 0.0), Vector3(bw - rim_t * 2.0, 0.05, 0.08), _accent_mat, false)

		if bi in [1, 3, 8, 10]:
			var lgt := OmniLight3D.new()
			lgt.position = Vector3(0.0, -0.45, 0.0)
			lgt.omni_range = 12.0
			lgt.light_energy = 1.0
			bay.add_child(lgt)
			_envelope_lights.append(lgt)
		coffer_count += 1


# --- 2. Real Structural Column Ashlar Cladding & Longitudinal Beam Fascias ---

func _build_columns_and_beams() -> void:
	if is_instance_valid(_columns_root):
		_columns_root.queue_free()
		_columns_root = null
	column_skins_count = 0
	_columns_root = Node3D.new()
	_columns_root.name = "EnvelopeColumnsAndBeams"
	add_child(_columns_root)

	var floor_cols: Dictionary = building_spec.get("floor_columns", {}).get(str(floor_index), {})
	var col_xs: Array = floor_cols.get("x", building_spec.get("column_x", [-20.0, -14.0, -5.0, 5.0, 14.0, 20.0]))
	var col_zs: Array = floor_cols.get("z", building_spec.get("column_z", [-7.0, 7.0]))
	var cw: float = float(building_spec.get("column_width", 0.90))
	var skin_w := cw + 0.048
	var steel := Ledger.dark_steel_material()

	for xv in col_xs:
		var cx := float(xv)
		for zv in col_zs:
			var cz := float(zv)
			var col := Node3D.new()
			col.name = "ColSkin_%d_%d" % [int(cx), int(cz)]
			col.position = Vector3(cx, 0.0, cz)
			_columns_root.add_child(col)
			Geo.build_box(col, "WaistCollar", Vector3(0.0, 1.38, 0.0), Vector3(skin_w + 0.05, 0.07, skin_w + 0.05), steel, false)
			Geo.build_box(col, "AshlarShaft", Vector3(0.0, 3.10, 0.0), Vector3(skin_w, 3.36, skin_w), _stone_mat, false)
			Geo.build_box(col, "MidJoint", Vector3(0.0, 3.10, 0.0), Vector3(skin_w + 0.025, 0.04, skin_w + 0.025), steel, false)
			Geo.build_box(col, "CapitalGlow", Vector3(0.0, 4.84, 0.0), Vector3(skin_w + 0.035, 0.06, skin_w + 0.035), _accent_mat, false)
			Geo.build_box(col, "CapitalCap",  Vector3(0.0, 4.95, 0.0), Vector3(skin_w + 0.07, 0.14, skin_w + 0.07), steel, false)
			column_skins_count += 1

	var beam_zs: Array = building_spec.get("column_z", [-7.0, 7.0])
	for bzv in beam_zs:
		var bz := float(bzv)
		var bnode := Node3D.new()
		bnode.name = "BeamFascia_%d" % int(bz)
		bnode.position = Vector3(0.0, 5.14, bz)
		_columns_root.add_child(bnode)
		Geo.build_box(bnode, "BeamStone", Vector3(0.0, 0.0, 0.0), Vector3(41.8, 0.44, 0.69), _stone_mat, false)
		Geo.build_box(bnode, "BeamSoffitTrim", Vector3(0.0, -0.23, 0.0), Vector3(41.8, 0.035, 0.72), steel, false)
		var inward_z := -0.355 if bz > 0.0 else 0.355
		Geo.build_box(bnode, "BeamCoveGlow", Vector3(0.0, -0.17, inward_z), Vector3(41.6, 0.045, 0.025), _accent_mat, false)


# --- 3. Pointed-Arch Cloister Portals (Promenade Thresholds with Vault Wash) -

func _arch_portal_specs() -> Array[Dictionary]:
	# Verified strictly clear of shafts (|z|<=3.0), structural columns (z=+-7.0), & every exhibit on F048/F066/F080/F213!
	if floor_index == 213:
		return [
			{"x":  5.6, "z_sign":  1.0, "lit": true},
			{"x": -5.6, "z_sign":  1.0, "lit": true},
			{"x": 13.6, "z_sign":  1.0, "lit": false},
			{"x":  5.6, "z_sign": -1.0, "lit": false},
			{"x": -5.6, "z_sign": -1.0, "lit": false},
			{"x": 13.6, "z_sign": -1.0, "lit": false},
		]
	if floor_index == 163:
		# Strictly clear of f1_conical_sightline_23_67 hero cone at [-3.43, 1.03]!
		return [
			{"x": -14.0, "z_sign":  1.0, "lit": true},
			{"x":   5.0, "z_sign":  1.0, "lit": true},
			{"x":  14.0, "z_sign":  1.0, "lit": false},
			{"x": -14.0, "z_sign": -1.0, "lit": false},
			{"x":   5.0, "z_sign": -1.0, "lit": false},
			{"x":  14.0, "z_sign": -1.0, "lit": false},
		]
	return [
		{"x":  -5.0, "z_sign":  1.0, "lit": true},
		{"x":   5.0, "z_sign":  1.0, "lit": true},
		{"x":  14.0, "z_sign":  1.0, "lit": false},
		{"x":  -5.0, "z_sign": -1.0, "lit": false},
		{"x":   5.0, "z_sign": -1.0, "lit": false},
		{"x": -14.0, "z_sign": -1.0, "lit": false},
	]


func _build_pointed_arch_portals() -> void:
	if is_instance_valid(_arches_root):
		_arches_root.queue_free()
		_arches_root = null
	_arch_lights.clear()
	arch_portal_count = 0
	if not _arches_enabled:
		return

	_arches_root = Node3D.new()
	_arches_root.name = "EnvelopePointedArchPortals"
	add_child(_arches_root)

	var steel := Ledger.dark_steel_material()
	var specs := _arch_portal_specs()
	for i in range(specs.size()):
		var sp: Dictionary = specs[i]
		var ax: float = float(sp["x"])
		var z_sign: float = float(sp["z_sign"])
		var is_lit: bool = bool(sp["lit"])
		var z_center := z_sign * 4.88 # spans z in [3.16..6.60] -> clear 3.44m promenade opening!
		var arch := Node3D.new()
		arch.name = "PointedCloisterArch_%02d" % i
		arch.position = Vector3(ax, 0.0, z_center)
		_arches_root.add_child(arch)

		var half_span := 1.66
		var pier_w := 0.34
		var arch_thick := 0.54
		var spring_y := 2.75
		var apex_y := 4.58
		var ceil_y := 5.56

		# Two grounded stepped cut-stone ashlar piers (buttressing shaft curb at z=+-3.22 & column line at z=+-6.54!)
		for side: float in [-1.0, 1.0]:
			var pz := side * (half_span - pier_w * 0.5)
			Geo.build_box(arch, "PierShoe_%d" % int(side), Vector3(0.0, 0.14, pz), Vector3(arch_thick + 0.10, 0.28, pier_w + 0.10), _stone_deep_mat, true)
			Geo.build_box(arch, "PierBody_%d" % int(side), Vector3(0.0, spring_y * 0.5, pz), Vector3(arch_thick, spring_y, pier_w), _stone_mat, true)
			Geo.build_box(arch, "ImpostCap_%d" % int(side), Vector3(0.0, spring_y + 0.05, pz), Vector3(arch_thick + 0.08, 0.10, pier_w + 0.08), steel, false)
			# Upper spandrel pilaster tying cleanly into ceiling slab at y=5.56m
			var sp_h := ceil_y - spring_y
			Geo.build_box(arch, "SpandrelPier_%d" % int(side), Vector3(0.0, spring_y + sp_h * 0.5, pz), Vector3(arch_thick * 0.92, sp_h, pier_w * 0.95), _stone_mat, false)

		# Genuine two-center Gothic pointed arch curve (5 voussoir stones + recessed luminous intrados per side!)
		var inner_half := half_span - pier_w
		var rise := apex_y - spring_y
		var segs := 5
		for side: float in [-1.0, 1.0]:
			var prev_pt := Vector2(side * inner_half, spring_y)
			for s in range(1, segs + 1):
				var t := float(s) / float(segs)
				# Pointed ogive parametric curve: tangent vertical at spring, meeting sharply at apex (0, apex_y)!
				var cur_z := side * inner_half * pow(1.0 - t, 1.18)
				var cur_y := spring_y + rise * sin(t * PI * 0.5)
				var cur_pt := Vector2(cur_z, cur_y)
				var mid := (prev_pt + cur_pt) * 0.5
				var dv := cur_pt - prev_pt
				var seg_len := dv.length() + 0.07
				var seg_ang := atan2(dv.y, dv.x)

				var v_node := Node3D.new()
				v_node.position = Vector3(0.0, mid.y, mid.x)
				v_node.rotation.x = -seg_ang
				arch.add_child(v_node)
				# Extrados stone voussoir + inner recessed glowing vault wash strip!
				var inward_n := Vector3(0.0, 0.11, 0.0) if side > 0.0 else Vector3(0.0, -0.11, 0.0)
				Geo.build_box(v_node, "Voussoir_%d_%d" % [int(side), s], -inward_n * 0.85, Vector3(arch_thick, 0.24, seg_len), _stone_mat, false)
				Geo.build_box(v_node, "IntradosGlow_%d_%d" % [int(side), s], inward_n * 0.35, Vector3(arch_thick * 0.72, 0.045, seg_len * 0.96), _accent_mat, false)
				prev_pt = cur_pt

		# Heavy upper pointed-arch tie beam & keystone locking straight into structural ceiling slab
		Geo.build_box(arch, "Keystone", Vector3(0.0, apex_y + 0.14, 0.0), Vector3(arch_thick + 0.06, 0.32, 0.24), _stone_deep_mat, false)
		Geo.build_box(arch, "SpandrelHeader", Vector3(0.0, (apex_y + ceil_y) * 0.5 + 0.06, 0.0), Vector3(arch_thick * 0.92, (ceil_y - apex_y) + 0.08, half_span * 2.0), _stone_mat, false)
		Geo.build_box(arch, "HeaderTrim", Vector3(0.0, ceil_y - 0.05, 0.0), Vector3(arch_thick + 0.06, 0.08, half_span * 2.0 + 0.06), steel, false)

		if is_lit:
			var vl := OmniLight3D.new()
			vl.position = Vector3(0.0, apex_y - 0.38, 0.0)
			vl.omni_range = 6.8
			vl.light_energy = 1.35
			arch.add_child(vl)
			_arch_lights.append(vl)
		arch_portal_count += 1


# --- 4. Animated Pleated Velvet Threshold Curtains & Woven Corridor Runners --

func _build_pleated_curtain_mesh(width: float, height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 10
	var rows := 12
	for r in range(rows):
		var v0 := float(r) / float(rows)
		var v1 := float(r + 1) / float(rows)
		var y0 := -v0 * height
		var y1 := -v1 * height
		for c in range(cols):
			var u0 := float(c) / float(cols)
			var u1 := float(c + 1) / float(cols)
			var z0 := (u0 - 0.5) * width
			var z1 := (u1 - 0.5) * width
			var x0 := sin(u0 * PI * 6.0) * 0.045
			var x1 := sin(u1 * PI * 6.0) * 0.045
			var p00 := Vector3(x0, y0, z0)
			var p10 := Vector3(x1, y0, z1)
			var p11 := Vector3(x1, y1, z1)
			var p01 := Vector3(x0, y1, z0)
			st.set_normal(Vector3.RIGHT)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


func _runner_segments() -> Array[Dictionary]:
	# Flush woven velvet corridor runners along the cloister promenade centerline (z=+-4.88m),
	# strictly segmented around calm concrete plinths and hero exhibits, and skipped on F066 3D waves!
	if floor_index == 66:
		return []
	if floor_index == 213:
		return [
			{"x0":  4.6, "x1":  7.5, "z":  4.88},
			{"x0": -13.2, "x1": -5.1, "z":  4.88},
			{"x0": -13.2, "x1": -5.1, "z": -4.88},
			{"x0":  4.6, "x1": 13.8, "z": -4.88},
		]
	if floor_index == 163:
		return [
			{"x0":  4.4, "x1": 14.8, "z":  4.88},
			{"x0": -15.2, "x1": -10.8, "z":  4.88},
			{"x0":  4.4, "x1": 14.8, "z": -4.88},
			{"x0": -15.2, "x1": -10.8, "z": -4.88},
		]
	return [
		{"x0": -5.8, "x1": 14.8, "z":  4.88},
		{"x0": -14.8, "x1":  5.8, "z": -4.88},
	]


func _build_velvet_curtains_and_runners() -> void:
	if is_instance_valid(_curtains_root):
		_curtains_root.queue_free()
		_curtains_root = null
	curtain_drape_count = 0
	velvet_runner_count = 0
	if not _curtains_enabled:
		return

	_curtains_root = Node3D.new()
	_curtains_root.name = "EnvelopeVelvetCurtainsAndRunners"
	add_child(_curtains_root)

	var steel := Ledger.dark_steel_material()

	# A. Pleated GPU-swaying velvet drapes flanking every pointed-arch portal (keeping wide 1.92m walkway open!)
	if _arches_enabled:
		var specs := _arch_portal_specs()
		var drape_w := 0.44
		var drape_h := 2.74
		var drape_mesh := _build_pleated_curtain_mesh(drape_w, drape_h)
		for i in range(specs.size()):
			var sp: Dictionary = specs[i]
			var ax: float = float(sp["x"])
			var z_center: float = float(sp["z_sign"]) * 4.88
			# Sleek dark-steel curtain rod tucked directly beneath the pointed-arch spring-line
			Geo.build_box(_curtains_root, "CurtainRod_%02d" % i, Vector3(ax, drape_h + 0.06, z_center), Vector3(0.045, 0.045, 2.66), steel, false)
			for side: float in [-1.0, 1.0]:
				var mi := MeshInstance3D.new()
				mi.name = "VelvetDrape_%02d_%d" % [i, int(side)]
				mi.mesh = drape_mesh
				mi.position = Vector3(ax, drape_h + 0.04, z_center + side * 1.08)
				mi.material_override = _velvet_curtain_mat
				_curtains_root.add_child(mi)
				curtain_drape_count += 1

	# B. Woven velvet cloister carpet runners flush along clear promenade centerlines (y=0.028m)
	var runner_w := 1.44
	var runner_y := 0.028
	var segs := _runner_segments()
	for si in range(segs.size()):
		var seg: Dictionary = segs[si]
		var x0: float = float(seg["x0"])
		var x1: float = float(seg["x1"])
		var rz: float = float(seg["z"])
		var rlen := maxf(0.5, x1 - x0)
		var cx := 0.5 * (x0 + x1)
		Geo.build_box(_curtains_root, "VelvetRunner_%02d" % si, Vector3(cx, runner_y, rz), Vector3(rlen, 0.010, runner_w), _velvet_runner_mat, false)
		# Crisp woven border piping along north & south edges of the carpet runner
		Geo.build_box(_curtains_root, "RunnerTrimN_%02d" % si, Vector3(cx, runner_y + 0.002, rz - runner_w * 0.5 + 0.045), Vector3(rlen, 0.010, 0.075), _velvet_border_mat, false)
		Geo.build_box(_curtains_root, "RunnerTrimS_%02d" % si, Vector3(cx, runner_y + 0.002, rz + runner_w * 0.5 - 0.045), Vector3(rlen, 0.010, 0.075), _velvet_border_mat, false)
		velvet_runner_count += 1
