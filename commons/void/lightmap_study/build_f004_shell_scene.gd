extends SceneTree
## Rebuilds the reusable UV2-unwrapped Floor 04 Void Tower shell (.tscn + initial .lmbake)
## using the full Grid Ceiling Principle from tools/tower_continuum_three/floor4_stations.js:
##   - Coffered concrete beam grid: 2 longitudinal downstand beams (z=+-7), 6 transverse cross-beams
##     linking every column pair (x=-20,-14,-5,+5,+14,+20), perimeter edge fascia beams, and
##     4 shaft framing beams around Shafts A & B
##   - 2 warm longitudinal cove-light slots recessed along the inner faces of the main beams
##   - 11 recessed luminous Mondrian skylight coffers with dark-steel frames & asymmetric cross-mullions
##   - 11 BAKE_STATIC architectural coffer lights (0.0 ms runtime cost!) + 12 articulated pillars

const ArchKitLedger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")
const OUT_DIR := "res://commons/void/lightmap_study"
const SCENE_PATH := "res://commons/void/lightmap_study/void_floor_baked_shell.tscn"
const BAKE_PATH := "res://commons/void/lightmap_study/void_floor_baked_shell.lmbake"

const WIDTH := 42.0
const DEPTH := 18.0
const STOREY_H := 6.0
const SLAB_T := 0.36
const SHAFT_W := 6.0
const SHAFT_D := 6.0
const COL_W := 0.90
const COL_XS := [-20.0, -14.0, -5.0, 5.0, 14.0, 20.0]
const COL_ZS := [-7.0, 7.0]

var _mat_slab: StandardMaterial3D
var _mat_beam: StandardMaterial3D
var _mat_clad: StandardMaterial3D
var _mat_dark: StandardMaterial3D
var _mat_steel: StandardMaterial3D
var _mat_pink: StandardMaterial3D
var _mat_skylight: StandardMaterial3D
var _mat_cove: StandardMaterial3D


func _init() -> void:
	call_deferred("_run")


func _make_materials() -> void:
	var tmp_mat := ArchKitLedger.brutalist_concrete_material(Color("d9d6cf"), Vector3(0.25, 1.0 / 3.0, 0.25), 0.28, true)
	var alb_tex := ImageTexture.create_from_image(tmp_mat.albedo_texture.get_image())
	var nrm_tex := ImageTexture.create_from_image(tmp_mat.normal_texture.get_image())

	_mat_slab = StandardMaterial3D.new()
	_mat_slab.albedo_color = Color("dcd8d0")
	_mat_slab.albedo_texture = alb_tex
	_mat_slab.normal_enabled = true
	_mat_slab.normal_texture = nrm_tex
	_mat_slab.normal_scale = 0.28
	_mat_slab.roughness = 0.87
	_mat_slab.uv1_triplanar = true
	_mat_slab.uv1_world_triplanar = true
	_mat_slab.uv1_scale = Vector3(0.25, 1.0 / 3.0, 0.25)
	_mat_slab.uv1_offset = Vector3(0.25, 0.0, 0.25)
	_mat_slab.cull_mode = BaseMaterial3D.CULL_BACK

	_mat_beam = _mat_slab.duplicate()
	_mat_beam.albedo_color = Color("cfcbc2")
	_mat_beam.roughness = 0.89

	_mat_clad = _mat_slab.duplicate()
	_mat_clad.albedo_color = Color("e5e1d9")
	_mat_clad.roughness = 0.88

	_mat_dark = _mat_slab.duplicate()
	_mat_dark.albedo_color = Color("56585c")
	_mat_dark.normal_scale = 0.22
	_mat_dark.roughness = 0.84

	_mat_steel = StandardMaterial3D.new()
	_mat_steel.albedo_color = Color("1f232a")
	_mat_steel.roughness = 0.36
	_mat_steel.metallic = 0.76

	_mat_pink = StandardMaterial3D.new()
	_mat_pink.albedo_color = Color("e05288")
	_mat_pink.roughness = 0.52

	# Cool-warm architectural daylight skylight diffuser (emits gentle real bounce into LightmapGI!)
	_mat_skylight = StandardMaterial3D.new()
	_mat_skylight.albedo_color = Color("f6f5f0")
	_mat_skylight.roughness = 0.22
	_mat_skylight.emission_enabled = true
	_mat_skylight.emission = Color("f7f1e6")
	_mat_skylight.emission_energy_multiplier = 2.0

	# Warm recessed architectural cove strip under main downstand beams
	_mat_cove = StandardMaterial3D.new()
	_mat_cove.albedo_color = Color("fff0d4")
	_mat_cove.emission_enabled = true
	_mat_cove.emission = Color("ffd99e")
	_mat_cove.emission_energy_multiplier = 2.4


func _add_uv2_box(parent: Node3D, owner_root: Node3D, box_name: String, center: Vector3, sz: Vector3, mat: Material, texel_size := 0.16) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = sz
	var st := SurfaceTool.new()
	st.create_from(bm, 0)
	var am := st.commit()
	am.lightmap_unwrap(Transform3D.IDENTITY, texel_size)
	var mi := MeshInstance3D.new()
	mi.name = box_name
	mi.mesh = am
	mi.material_override = mat
	mi.position = center
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	mi.owner = owner_root
	return mi


func _add_slab_level(parent: Node3D, owner_root: Node3D, prefix: String, top_y: float) -> void:
	var cy := top_y - SLAB_T * 0.5
	var edge_z := (DEPTH * 0.5 + SHAFT_D * 0.5) * 0.5
	var strip_d := DEPTH * 0.5 - SHAFT_D * 0.5
	_add_uv2_box(parent, owner_root, prefix + "_North",  Vector3(  0.0, cy, -edge_z), Vector3(WIDTH, SLAB_T, strip_d), _mat_slab, 0.18)
	_add_uv2_box(parent, owner_root, prefix + "_South",  Vector3(  0.0, cy,  edge_z), Vector3(WIDTH, SLAB_T, strip_d), _mat_slab, 0.18)
	_add_uv2_box(parent, owner_root, prefix + "_West",   Vector3(-17.0, cy,     0.0), Vector3(  8.0, SLAB_T, SHAFT_D), _mat_slab, 0.18)
	_add_uv2_box(parent, owner_root, prefix + "_Center", Vector3(  0.0, cy,     0.0), Vector3( 14.0, SLAB_T, SHAFT_D), _mat_slab, 0.18)
	_add_uv2_box(parent, owner_root, prefix + "_East",   Vector3( 17.0, cy,     0.0), Vector3(  8.0, SLAB_T, SHAFT_D), _mat_slab, 0.18)


func _add_articulated_column(parent: Node3D, owner_root: Node3D, idx: int, cx: float, cz: float) -> void:
	var col_root := Node3D.new()
	col_root.name = "Column_%02d" % idx
	col_root.position = Vector3(cx, 0.0, cz)
	parent.add_child(col_root)
	col_root.owner = owner_root

	var clear_h := STOREY_H - 0.775 # 5.225 m soffit of main longitudinal downstand beam
	_add_uv2_box(col_root, owner_root, "Core", Vector3(0.0, STOREY_H * 0.5 - 0.25, 0.0), Vector3(COL_W, STOREY_H + 0.5, COL_W), _mat_slab, 0.16)

	var st_clad := SurfaceTool.new(); st_clad.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_dark := SurfaceTool.new(); st_dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_steel := SurfaceTool.new(); st_steel.begin(Mesh.PRIMITIVE_TRIANGLES)

	_st_box(st_dark, Vector3(0.0, 0.0275, 0.0), Vector3(COL_W + 0.11, 0.055, COL_W + 0.11))
	var dado_w := maxf(0.24, COL_W - 0.255)
	var face_off := COL_W * 0.5 + 0.022
	_st_4faces(st_clad, 0.80, 1.44, dado_w, 0.044, face_off)
	_st_box(st_steel, Vector3(0.0, 1.60, 0.0), Vector3(COL_W + 0.14, 0.09, COL_W + 0.14))
	_st_box(st_steel, Vector3(0.0, 1.655, 0.0), Vector3(COL_W + 0.158, 0.02, COL_W + 0.158))
	var cap_neck_y := clear_h - 0.28
	var shaft_start := 1.68
	var seg_h := (cap_neck_y - shaft_start) * 0.5
	var upper_w := maxf(0.32, COL_W - 0.14)
	for ti in range(2):
		var y0 := shaft_start + float(ti) * seg_h + 0.04
		var y1 := shaft_start + float(ti + 1) * seg_h - 0.04
		_st_4faces(st_clad, (y0 + y1) * 0.5, y1 - y0, upper_w, 0.048, face_off)
		if ti == 0:
			var band_y := shaft_start + seg_h
			_st_box(st_steel, Vector3(0.0, band_y, 0.0), Vector3(COL_W + 0.11, 0.062, COL_W + 0.11))
	_st_box(st_steel, Vector3(0.0, clear_h - 0.17, 0.0), Vector3(COL_W + 0.16, 0.115, COL_W + 0.16))
	_st_box(st_dark, Vector3(0.0, clear_h - 0.055, 0.0), Vector3(COL_W + 0.24, 0.11, COL_W + 0.24))

	for pair in [["Cladding", st_clad, _mat_clad], ["DarkTrim", st_dark, _mat_dark], ["SteelTrim", st_steel, _mat_steel]]:
		var am: ArrayMesh = (pair[1] as SurfaceTool).commit()
		am.lightmap_unwrap(Transform3D.IDENTITY, 0.16)
		var mi := MeshInstance3D.new()
		mi.name = pair[0]
		mi.mesh = am
		mi.material_override = pair[2]
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		col_root.add_child(mi)
		mi.owner = owner_root


func _build_grid_ceiling(parent: Node3D, owner_root: Node3D) -> void:
	## Exact Grid Ceiling Principle (matching floor4_stations.js lines 513-572, locked to Godot's 5.64 m soffit!):
	var ceil_grp := Node3D.new()
	ceil_grp.name = "GridCeilingSystem"
	parent.add_child(ceil_grp)
	ceil_grp.owner = owner_root

	# 1. Coffered concrete structural beam grid (merged cleanly into UV2-unwrapped beams)
	#    - 2 main longitudinal downstand beams at z = +-7.0 (soffit 5.225 m -> flush with column capitals!)
	for side_i in range(COL_ZS.size()):
		var bz: float = COL_ZS[side_i]
		_add_uv2_box(ceil_grp, owner_root, "DownstandBeam_%d" % side_i, Vector3(0.0, 5.445, bz), Vector3(WIDTH, 0.44, 0.74), _mat_beam, 0.18)

	#    - Perimeter edge fascia beams framing all 4 open edges of the 42x18 m slab
	_add_uv2_box(ceil_grp, owner_root, "EdgeBeam_North", Vector3(  0.0, 5.51, -8.85), Vector3(WIDTH, 0.28, 0.30), _mat_beam, 0.20)
	_add_uv2_box(ceil_grp, owner_root, "EdgeBeam_South", Vector3(  0.0, 5.51,  8.85), Vector3(WIDTH, 0.28, 0.30), _mat_beam, 0.20)
	_add_uv2_box(ceil_grp, owner_root, "EdgeBeam_West",  Vector3(-20.85, 5.51,  0.0), Vector3( 0.30, 0.28, 17.4), _mat_beam, 0.20)
	_add_uv2_box(ceil_grp, owner_root, "EdgeBeam_East",  Vector3( 20.85, 5.51,  0.0), Vector3( 0.30, 0.28, 17.4), _mat_beam, 0.20)

	#    - 6 full-span transverse cross-beams spanning edge-to-edge over every column pair (x = -20, -14, -5, +5, +14, +20)
	for ci in range(COL_XS.size()):
		var cx: float = COL_XS[ci]
		_add_uv2_box(ceil_grp, owner_root, "CrossBeam_%02d" % ci, Vector3(cx, 5.465, 0.0), Vector3(0.52, 0.36, 17.5), _mat_beam, 0.18)

	#    - 2 continuous secondary longitudinal grid ribs at z = +-3.20 (framing Shafts A & B AND dividing the 3x5 coffer grid!)
	_add_uv2_box(ceil_grp, owner_root, "LongitudinalRib_North", Vector3(0.0, 5.49, -3.20), Vector3(WIDTH - 0.30, 0.30, 0.38), _mat_beam, 0.20)
	_add_uv2_box(ceil_grp, owner_root, "LongitudinalRib_South", Vector3(0.0, 5.49,  3.20), Vector3(WIDTH - 0.30, 0.30, 0.38), _mat_beam, 0.20)

	# 2. Warm longitudinal architectural cove-light slots along the inner face of the main downstand beams!
	_add_uv2_box(ceil_grp, owner_root, "BeamCoveStrip_North", Vector3(0.0, 5.26, -6.58), Vector3(39.0, 0.045, 0.045), _mat_cove, 0.35)
	_add_uv2_box(ceil_grp, owner_root, "BeamCoveStrip_South", Vector3(0.0, 5.26,  6.58), Vector3(39.0, 0.045, 0.045), _mat_cove, 0.35)

	# 3. 13 Recessed Luminous Mondrian Skylight Coffers (one inside EVERY non-shaft cell of the 3x5 structural ceiling grid!)
	#    Rows: z = -5.0 (North), 0.0 (Center Nave), +5.0 (South). Shafts occupy (-9.5, 0) & (+9.5, 0).
	var skylight_defs := [
		[-17.0, -5.0, 3.6, 2.3, 1.05],
		[-17.0,  0.0, 3.6, 3.6, 1.15],
		[-17.0,  5.0, 3.6, 2.3, 1.05],
		[ -9.5, -5.0, 6.2, 2.3, 1.20],
		[ -9.5,  5.0, 6.2, 2.3, 1.20],
		[  0.0, -5.0, 7.2, 2.3, 1.25],
		[  0.0,  0.0, 7.2, 3.8, 1.65], # Hero central nave skylight coffer!
		[  0.0,  5.0, 7.2, 2.3, 1.25],
		[  9.5, -5.0, 6.2, 2.3, 1.20],
		[  9.5,  5.0, 6.2, 2.3, 1.20],
		[ 17.0, -5.0, 3.6, 2.3, 1.05],
		[ 17.0,  0.0, 3.6, 3.6, 1.15],
		[ 17.0,  5.0, 3.6, 2.3, 1.05],
	]

	var st_mullions := SurfaceTool.new()
	st_mullions.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_skylights := SurfaceTool.new()
	st_skylights.begin(Mesh.PRIMITIVE_TRIANGLES)

	var sky_y := 5.605
	var mul_y := 5.555
	for si in range(skylight_defs.size()):
		var sd: Array = skylight_defs[si]
		var sx: float = sd[0]; var sz: float = sd[1]; var sw: float = sd[2]; var sdep: float = sd[3]; var energy: float = sd[4]
		# Glowing luminous skylight coffer diffuser panel
		_st_box(st_skylights, Vector3(sx, sky_y, sz), Vector3(sw, 0.036, sdep))

		# Dark steel perimeter frame + asymmetric Mondrian cross-mullions!
		_st_box(st_mullions, Vector3(sx, mul_y, sz - sdep * 0.5), Vector3(sw + 0.08, 0.10, 0.075))
		_st_box(st_mullions, Vector3(sx, mul_y, sz + sdep * 0.5), Vector3(sw + 0.08, 0.10, 0.075))
		_st_box(st_mullions, Vector3(sx - sw * 0.5, mul_y, sz), Vector3(0.075, 0.10, sdep))
		_st_box(st_mullions, Vector3(sx + sw * 0.5, mul_y, sz), Vector3(0.075, 0.10, sdep))
		# Asymmetric Mondrian vertical + horizontal dividers (exact rhythm of floor4_stations.js!)
		_st_box(st_mullions, Vector3(sx - sw * 0.14, mul_y, sz), Vector3(0.055, 0.095, sdep))
		_st_box(st_mullions, Vector3(sx + sw * 0.18, mul_y, sz + sdep * 0.12), Vector3(sw * 0.64, 0.095, 0.055))

		# Paired BAKE_STATIC architectural skylight emitter (0.0 ms runtime cost on Quest 3!)
		var omni := OmniLight3D.new()
		omni.name = "BakedSkylightBay_%02d" % si
		omni.position = Vector3(sx, 5.18, sz)
		omni.light_color = Color("f6efe4") # Crisp warm-neutral gallery daylight matching skylight diffusers!
		omni.light_energy = energy
		omni.omni_range = 11.5
		omni.omni_attenuation = 1.45
		omni.shadow_enabled = true
		omni.light_bake_mode = Light3D.BAKE_STATIC
		ceil_grp.add_child(omni)
		omni.owner = owner_root

	# Commit batched skylight diffusers & Mondrian mullions as single UV2-unwrapped static meshes!
	var sky_mesh := st_skylights.commit()
	sky_mesh.lightmap_unwrap(Transform3D.IDENTITY, 0.25)
	var sky_mi := MeshInstance3D.new()
	sky_mi.name = "SkylightDiffusers"
	sky_mi.mesh = sky_mesh
	sky_mi.material_override = _mat_skylight
	sky_mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	sky_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ceil_grp.add_child(sky_mi)
	sky_mi.owner = owner_root

	var mul_mesh := st_mullions.commit()
	mul_mesh.lightmap_unwrap(Transform3D.IDENTITY, 0.22)
	var mul_mi := MeshInstance3D.new()
	mul_mi.name = "MondrianMullionFrames"
	mul_mi.mesh = mul_mesh
	mul_mi.material_override = _mat_steel
	mul_mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	mul_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	ceil_grp.add_child(mul_mi)
	mul_mi.owner = owner_root


func _st_4faces(st: SurfaceTool, cy: float, h: float, w: float, thick: float, off: float) -> void:
	_st_box(st, Vector3(0.0, cy, -off), Vector3(w, h, thick))
	_st_box(st, Vector3(0.0, cy,  off), Vector3(w, h, thick))
	_st_box(st, Vector3(-off, cy, 0.0), Vector3(thick, h, w))
	_st_box(st, Vector3( off, cy, 0.0), Vector3(thick, h, w))


func _st_box(st: SurfaceTool, c: Vector3, s: Vector3) -> void:
	var hx := s.x * 0.5; var hy := s.y * 0.5; var hz := s.z * 0.5
	var p000 := c + Vector3(-hx, -hy, -hz); var p100 := c + Vector3(hx, -hy, -hz)
	var p010 := c + Vector3(-hx,  hy, -hz); var p110 := c + Vector3(hx,  hy, -hz)
	var p001 := c + Vector3(-hx, -hy,  hz); var p101 := c + Vector3(hx, -hy,  hz)
	var p011 := c + Vector3(-hx,  hy,  hz); var p111 := c + Vector3(hx,  hy,  hz)
	_st_quad(st, p001, p011, p111, p101, Vector3(0, 0, 1))
	_st_quad(st, p100, p110, p010, p000, Vector3(0, 0, -1))
	_st_quad(st, p101, p111, p110, p100, Vector3(1, 0, 0))
	_st_quad(st, p000, p010, p011, p001, Vector3(-1, 0, 0))
	_st_quad(st, p011, p010, p110, p111, Vector3(0, 1, 0))
	_st_quad(st, p000, p001, p101, p100, Vector3(0, -1, 0))


func _st_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(a)
	st.set_normal(n); st.set_uv(Vector2(0, 1)); st.add_vertex(b)
	st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(c)
	st.set_normal(n); st.set_uv(Vector2(0, 0)); st.add_vertex(a)
	st.set_normal(n); st.set_uv(Vector2(1, 1)); st.add_vertex(c)
	st.set_normal(n); st.set_uv(Vector2(1, 0)); st.add_vertex(d)


func _make_sky_env() -> Environment:
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("5a84ba")
	sm.sky_horizon_color = Color("eedad0")
	sm.ground_bottom_color = Color("3e424c")
	sm.ground_horizon_color = Color("b2b4be")
	sm.sun_angle_max = 26.0
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_sky_contribution = 0.15
	e.ambient_light_energy = 0.20
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	return e


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_make_materials()

	var shell := Node3D.new()
	shell.name = "VoidFloorBakedShell"
	shell.set_script(load("res://commons/void/lightmap_study/baked_shell_tool.gd"))
	root.add_child(shell)

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = _make_sky_env()
	shell.add_child(we)
	we.owner = shell

	var sun := DirectionalLight3D.new()
	sun.name = "WarmSun"
	sun.rotation_degrees = Vector3(-26.0, -34.0, 0.0)
	sun.light_color = Color("ffe1cc")
	sun.light_energy = 1.50
	sun.shadow_enabled = true
	sun.light_bake_mode = Light3D.BAKE_DYNAMIC
	shell.add_child(sun)
	sun.owner = shell

	# Floor slab (y=0.0) + Ceiling slab (y=6.0)
	_add_slab_level(shell, shell, "FloorSlab", 0.0)
	_add_slab_level(shell, shell, "CeilingSlab", STOREY_H)

	# Full Coffered Grid Ceiling + 11 Mondrian Skylight Coffers + Warm Beam Coves!
	_build_grid_ceiling(shell, shell)

	# Pink shaft edge lips
	for sx in [-10.0, 10.0]:
		for side in [-1.0, 1.0]:
			_add_uv2_box(shell, shell, "ShaftLip_%d_%d" % [int(sx), int(side)], Vector3(sx, 0.012, side * (SHAFT_D * 0.5 + 0.065)), Vector3(SHAFT_W, 0.024, 0.13), _mat_pink, 0.25)

	# 12 Articulated brutalist columns
	var ci := 0
	for cx in COL_XS:
		for cz in COL_ZS:
			_add_articulated_column(shell, shell, ci, cx, cz)
			ci += 1

	var placeholder_data := LightmapGIData.new()
	ResourceSaver.save(placeholder_data, BAKE_PATH)
	var saved_data := load(BAKE_PATH) as LightmapGIData

	var lm := LightmapGI.new()
	lm.name = "VoidFloorLightmapGI"
	lm.light_data = saved_data
	lm.quality = LightmapGI.BAKE_QUALITY_MEDIUM
	lm.bounces = 3
	lm.bounce_indirect_energy = 1.35
	lm.directional = true
	lm.use_denoiser = true
	lm.denoiser_strength = 0.12
	lm.max_texture_size = 2048
	lm.texel_scale = 1.0
	lm.interior = false
	lm.environment_mode = LightmapGI.ENVIRONMENT_MODE_SCENE
	lm.generate_probes_subdiv = LightmapGI.GENERATE_PROBES_SUBDIV_8
	shell.add_child(lm)
	lm.owner = shell

	var packed := PackedScene.new()
	var perr := packed.pack(shell)
	var serr := ResourceSaver.save(packed, SCENE_PATH)
	print("REBUILT_GRID_CEILING_SHELL=", SCENE_PATH, " pack_err=", perr, " save_err=", serr)
	quit(0)
