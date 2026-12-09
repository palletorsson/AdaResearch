extends Node3D
class_name IsoExtremeMonument

## EXTREME MONUMENTAL ISOSURFACE & SHADER ENGINE (FLOORS 149-160 · VOID TOWER)
##
## Gives every single floor of the Isosurfaces spine (F149-F160, complementing F148's
## double-high whole-floor Marching Cubes cathedral) its own mathematically authentic,
## sky-expanding Marching Cubes architecture (60-74 m wide, bursting past the concrete
## edges into the Void sky with walkable cantilevered exterior terraces) and extreme
## thin-film iridescent / dual-face / topographic-contour / 4D-wave GPU shader!
##
## Also non-destructively rescues pitch-black TerrainVisual.gdshader / TerrainMat.tres
## sibling specimens on F153-F157 so every isosurface on every floor shines vividly.

const EXTREME_SHADER := preload("res://commons/artifacts/site_machines/iso_extreme_monument.gdshader")

@export var regime: String = "torus_gyroid"
@export var storey_height: float = 6.0
@export var rescue_black_terrain: bool = true

var _built := false
var _mesh_instance: MeshInstance3D = null
var _mat: ShaderMaterial = null
var _noise: FastNoiseLite = null
var _cell_noise: FastNoiseLite = null
var _tri_table: Array[Array] = []
var _rescued_count: int = 0
var _tri_count: int = 0
var _aabb_size: Vector3 = Vector3.ZERO
var _clear_boxes: Array = []
var _metaball_centers: Array[Vector4] = [] # (x, y, z, radius_sq)


func _ready() -> void:
	name = "IsoExtremeMonument"
	add_to_group("iso_extreme_monument")
	add_to_group("void_exterior_walk")

	if has_meta("config_regime"):
		regime = str(get_meta("config_regime"))
	if has_meta("config_storey_height"):
		storey_height = float(get_meta("config_storey_height"))
	if has_meta("config_rescue_black_terrain"):
		rescue_black_terrain = bool(get_meta("config_rescue_black_terrain"))

	_tri_table = MarchingCubesLookupTables.get_triangle_table()
	_build_monument()
	if rescue_black_terrain:
		call_deferred("_deferred_rescue_black_siblings")


func get_monument_stats() -> Dictionary:
	return {
		"regime": regime,
		"storey_height": storey_height,
		"triangles": _tri_count,
		"aabb_size": _aabb_size,
		"rescued_black_meshes": _rescued_count,
		"built": _built,
	}


# ==============================================================================
# PER-FLOOR REGIME PROFILES (12 DISTINCT MATHEMATICAL FIELDS & EXTREME SHADERS)
# ==============================================================================
func _regime_profile() -> Dictionary:
	match regime:
		"lookup_crystals":
			return {
				"size": Vector3(62.0, 7.4, 28.0), "center_y": 3.15, "grid": Vector3i(54, 10, 24),
				"seed": 149, "freq": 0.075, "iso": 0.50, "clear_north": false, "wings_only": false,
				"col_low": Color("1030dc"), "col_high": Color("16e6ff"),
				"col_back_a": Color("ff7a18"), "col_back_b": Color("ffe04a"),
				"wire_col": Color("58f6ff"), "contour_col": Color("ffe46b"),
				"metallic": 0.48, "roughness": 0.10, "irid": 0.85, "irid_freq": 3.2, "irid_phase": 0.2,
				"wire_w": 1.45, "wire_glow": 1.35, "c_freq": 1.5, "c_speed": 0.35, "c_str": 0.95,
				"vein": 0.45, "wave_amp": 0.0, "scan_spd": 0.28, "scan_str": 1.45, "emis": 0.65,
				"light_a": Color("24d8ff"), "light_b": Color("ffaa38"),
				"clear_boxes": [
					[Vector3(-3.0, 1.8, -2.0), Vector3(3.4, 2.2, 3.0)],   # lookup console
					[Vector3(-17.5, 2.6, 0.5), Vector3(4.5, 2.8, 4.5)],  # 15 cases
					[Vector3(16.8, 2.5, 0.0), Vector3(4.2, 2.8, 4.2)],   # mc_cave
					[Vector3(-1.5, 1.8, 7.5), Vector3(3.5, 2.2, 2.5)],   # threshold opinion + spawn
					[Vector3(14.0, 2.0, 7.6), Vector3(2.8, 2.2, 2.2)],   # film_iso_cell
					[Vector3(7.0, 2.0, -7.8), Vector3(2.8, 2.2, 2.4)],   # metaball_world
				],
			}
		"boolean_shapes":
			return {
				"size": Vector3(64.0, 7.4, 28.0), "center_y": 3.15, "grid": Vector3i(54, 10, 24),
				"seed": 150, "freq": 0.068, "iso": 0.50, "clear_north": false, "wings_only": false,
				"col_low": Color("2820e0"), "col_high": Color("e248ff"),
				"col_back_a": Color("10e8d4"), "col_back_b": Color("86ff92"),
				"wire_col": Color("ff32a8"), "contour_col": Color("5cf6ff"),
				"metallic": 0.58, "roughness": 0.08, "irid": 1.15, "irid_freq": 3.8, "irid_phase": 1.1,
				"wire_w": 1.30, "wire_glow": 1.25, "c_freq": 1.25, "c_speed": 0.40, "c_str": 0.85,
				"vein": 0.65, "wave_amp": 0.04, "scan_spd": 0.24, "scan_str": 1.30, "emis": 0.68,
				"light_a": Color("e048ff"), "light_b": Color("22f0e6"),
				"clear_boxes": [
					[Vector3(-1.5, 2.0, 4.8), Vector3(6.5, 2.4, 4.2)],   # console + shapes gallery + spawn
					[Vector3(17.5, 2.2, -6.8), Vector3(3.6, 2.6, 3.2)],  # mirror + body editor
					[Vector3(17.5, 2.0, 1.5), Vector3(3.4, 2.4, 3.0)],   # mc_sculpt_vr
					[Vector3(-16.5, 1.8, 6.0), Vector3(3.0, 2.2, 2.6)],  # torus
					[Vector3(12.5, 1.8, 7.0), Vector3(2.8, 2.2, 2.4)],   # gyroid
				],
			}
		"torus_gyroid":
			return {
				"size": Vector3(72.0, 14.0, 36.0), "center_y": 6.2, "grid": Vector3i(60, 15, 30),
				"seed": 151, "freq": 0.055, "iso": 0.50, "clear_north": false, "wings_only": false,
				"col_low": Color("0a32f0"), "col_high": Color("10f0ff"),
				"col_back_a": Color("ff1878"), "col_back_b": Color("ffd43b"),
				"wire_col": Color("68f8ff"), "contour_col": Color("ff5cc4"),
				"metallic": 0.64, "roughness": 0.07, "irid": 1.05, "irid_freq": 3.4, "irid_phase": 0.5,
				"wire_w": 1.25, "wire_glow": 1.35, "c_freq": 1.15, "c_speed": 0.36, "c_str": 1.05,
				"vein": 0.72, "wave_amp": 0.06, "scan_spd": 0.22, "scan_str": 1.55, "emis": 0.74,
				"light_a": Color("18e6ff"), "light_b": Color("ff288a"),
				"clear_boxes": [
					[Vector3(0.0, 2.2, 6.2), Vector3(5.8, 2.6, 3.6)],    # gyroid console + spawn + voxel_noise_demo
					[Vector3(10.5, 2.8, -6.0), Vector3(4.2, 3.0, 3.6)],  # GyroidDemo + probe line
					[Vector3(-16.5, 2.0, -3.0), Vector3(3.4, 2.4, 3.0)], # torus
					[Vector3(-5.5, 1.6, 4.8), Vector3(2.2, 1.8, 2.0)],   # battery
				],
			}
		"sculpted_chrome":
			return {
				"size": Vector3(64.0, 7.4, 28.0), "center_y": 3.15, "grid": Vector3i(54, 10, 24),
				"seed": 152, "freq": 0.072, "iso": 0.50, "clear_north": false, "wings_only": false,
				"col_low": Color("a8c4e8"), "col_high": Color("eef8ff"),
				"col_back_a": Color("ff3a9e"), "col_back_b": Color("4ef2ff"),
				"wire_col": Color("ff58c8"), "contour_col": Color("8cf8ff"),
				"metallic": 0.88, "roughness": 0.05, "irid": 1.32, "irid_freq": 4.4, "irid_phase": 1.8,
				"wire_w": 0.85, "wire_glow": 0.95, "c_freq": 1.45, "c_speed": 0.45, "c_str": 0.95,
				"vein": 0.75, "wave_amp": 0.06, "scan_spd": 0.26, "scan_str": 1.25, "emis": 0.56,
				"light_a": Color("ff66c4"), "light_b": Color("64f0ff"),
				"clear_boxes": [
					[Vector3(0.25, 2.0, 7.25), Vector3(4.2, 2.4, 2.6)],  # sculpt console + spawn
					[Vector3(-2.0, 2.2, -1.0), Vector3(4.8, 2.6, 4.2)],  # mc_sculpt_vr
					[Vector3(3.2, 1.8, -1.0), Vector3(2.4, 2.0, 2.4)],   # extinguisher foam
					[Vector3(12.0, 2.6, -6.0), Vector3(4.2, 3.0, 3.6)],  # fountain_demo
				],
			}
		"overhang_canyon":
			return {
				"size": Vector3(66.0, 7.6, 30.0), "center_y": 3.25, "grid": Vector3i(56, 10, 25),
				"seed": 153, "freq": 0.064, "iso": 0.50, "clear_north": false, "wings_only": false,
				"col_low": Color("0a5256"), "col_high": Color("14e2a8"),
				"col_back_a": Color("ff6420"), "col_back_b": Color("ffda48"),
				"wire_col": Color("3effc4"), "contour_col": Color("ffd84a"),
				"metallic": 0.36, "roughness": 0.14, "irid": 0.75, "irid_freq": 2.4, "irid_phase": 2.4,
				"wire_w": 1.15, "wire_glow": 1.05, "c_freq": 2.45, "c_speed": 0.32, "c_str": 1.75,
				"vein": 0.42, "wave_amp": 0.0, "scan_spd": 0.20, "scan_str": 1.40, "emis": 0.62,
				"light_a": Color("18f2b8"), "light_b": Color("ffb838"),
				"clear_boxes": [
					[Vector3(0.0, 2.0, 6.4), Vector3(4.8, 2.4, 3.2)],    # terrain console + rhizome_cave_system + spawn
					[Vector3(-11.5, 2.6, -6.0), Vector3(3.8, 2.8, 3.2)], # flat landscape
					[Vector3(0.0, 2.6, -0.5), Vector3(4.2, 2.8, 3.8)],   # overhang landscape
					[Vector3(16.0, 2.0, -3.5), Vector3(3.8, 2.4, 3.4)],  # terrain demo
				],
			}
		"portal_archipelago":
			return {
				"size": Vector3(72.0, 14.0, 36.0), "center_y": 6.2, "grid": Vector3i(60, 15, 30),
				"seed": 154, "freq": 0.056, "iso": 0.50, "clear_north": false, "wings_only": false,
				"col_low": Color("2a10c8"), "col_high": Color("24d4ff"),
				"col_back_a": Color("00ffc8"), "col_back_b": Color("ff28c4"),
				"wire_col": Color("38f6ff"), "contour_col": Color("ff48e2"),
				"metallic": 0.62, "roughness": 0.07, "irid": 1.18, "irid_freq": 3.6, "irid_phase": 3.1,
				"wire_w": 1.25, "wire_glow": 1.35, "c_freq": 1.10, "c_speed": 0.48, "c_str": 1.10,
				"vein": 1.35, "wave_amp": 0.08, "scan_spd": 0.30, "scan_str": 1.65, "emis": 0.78,
				"light_a": Color("30dcff"), "light_b": Color("c438ff"),
				"clear_boxes": [
					[Vector3(0.0, 2.2, 7.6), Vector3(4.8, 2.6, 2.8)],    # portal console + spawn
					[Vector3(0.0, 2.4, -0.5), Vector3(4.8, 2.6, 4.2)],   # center portal specimen
				],
			}
		"biolum_caves":
			return {
				"size": Vector3(66.0, 7.6, 30.0), "center_y": 3.25, "grid": Vector3i(56, 10, 25),
				"seed": 155, "freq": 0.070, "iso": 0.50, "clear_north": false, "wings_only": false,
				"col_low": Color("085c48"), "col_high": Color("18ffbe"),
				"col_back_a": Color("6e18e6"), "col_back_b": Color("20f0ff"),
				"wire_col": Color("34ffd0"), "contour_col": Color("a45cff"),
				"metallic": 0.42, "roughness": 0.12, "irid": 0.92, "irid_freq": 3.0, "irid_phase": 2.1,
				"wire_w": 1.15, "wire_glow": 1.15, "c_freq": 1.35, "c_speed": -0.35, "c_str": 0.95,
				"vein": 1.25, "wave_amp": 0.03, "scan_spd": 0.22, "scan_str": 1.25, "emis": 0.74,
				"light_a": Color("14ffc4"), "light_b": Color("8844ff"),
				"clear_boxes": [
					[Vector3(0.0, 2.0, 6.4), Vector3(5.2, 2.4, 3.4)],    # cave console + rhizome_cave_demo + spawn
					[Vector3(-1.0, 2.2, -0.5), Vector3(4.5, 2.4, 4.0)],  # mc_portal_landscape
					[Vector3(10.0, 2.2, -6.15), Vector3(4.0, 2.6, 3.4)], # mc_inside_cave
					[Vector3(-15.5, 2.0, 7.0), Vector3(3.4, 2.4, 2.8)],  # queer_marching_cave
					[Vector3(14.0, 2.0, 7.0), Vector3(3.2, 2.4, 2.8)],   # raymarched_metaballs
					[Vector3(-15.8, 2.2, -0.4), Vector3(4.8, 2.8, 4.4)], # West IsoCaveInversionLab & ISO · CAVE lectern
				],
			}
		"voronoi_geode":
			return {
				"size": Vector3(66.0, 7.6, 26.0), "center_y": 3.25, "grid": Vector3i(54, 10, 22),
				"seed": 156, "freq": 0.082, "iso": 0.50, "clear_north": true, "wings_only": false,
				"col_low": Color("4810a8"), "col_high": Color("d844ff"),
				"col_back_a": Color("ff9418"), "col_back_b": Color("fff064"),
				"wire_col": Color("ffd448"), "contour_col": Color("e266ff"),
				"metallic": 0.56, "roughness": 0.09, "irid": 1.02, "irid_freq": 3.5, "irid_phase": 4.2,
				"wire_w": 1.40, "wire_glow": 1.30, "c_freq": 1.55, "c_speed": 0.30, "c_str": 1.05,
				"vein": 0.80, "wave_amp": 0.0, "scan_spd": 0.24, "scan_str": 1.35, "emis": 0.72,
				"light_a": Color("cc48ff"), "light_b": Color("ffc434"),
				"clear_boxes": [
					[Vector3(0.0, 2.2, 6.4), Vector3(4.8, 2.6, 3.6)],    # South sunlit Geode Altar terrace + spawn
					[Vector3(-10.0, 2.8, -6.0), Vector3(4.2, 3.0, 3.4)], # marchingcave
					[Vector3(10.0, 2.8, -6.0), Vector3(4.2, 3.0, 3.4)],  # marchingcubes_cave
				],
			}
		"animated_4d_wave":
			return {
				"size": Vector3(66.0, 7.6, 26.0), "center_y": 3.25, "grid": Vector3i(54, 10, 22),
				"seed": 157, "freq": 0.070, "iso": 0.50, "clear_north": true, "wings_only": false,
				"col_low": Color("1a14d4"), "col_high": Color("1cf4ff"),
				"col_back_a": Color("ff18a0"), "col_back_b": Color("9838ff"),
				"wire_col": Color("46ffff"), "contour_col": Color("ff4ad8"),
				"metallic": 0.54, "roughness": 0.08, "irid": 1.24, "irid_freq": 4.2, "irid_phase": 0.9,
				"wire_w": 1.25, "wire_glow": 1.35, "c_freq": 1.85, "c_speed": 1.15, "c_str": 1.35,
				"vein": 1.15, "wave_amp": 0.44, "scan_spd": 0.65, "scan_str": 1.75, "emis": 0.80,
				"light_a": Color("24f0ff"), "light_b": Color("ff28b8"),
				"clear_boxes": [
					[Vector3(0.0, 2.0, 7.4), Vector3(4.8, 2.4, 2.6)],    # specimen stage + spawn
					[Vector3(-10.0, 2.2, -6.0), Vector3(4.2, 2.6, 3.4)], # animated_noise_explorer
					[Vector3(10.0, 2.2, -6.0), Vector3(4.0, 2.6, 3.4)],  # mc_base
				],
			}
		"mercury_metaballs":
			return {
				"size": Vector3(68.0, 8.2, 26.0), "center_y": 3.55, "grid": Vector3i(56, 11, 22),
				"seed": 158, "freq": 0.065, "iso": 0.50, "clear_north": true, "wings_only": false,
				"col_low": Color("c4d4ec"), "col_high": Color("ffffff"),
				"col_back_a": Color("ff4498"), "col_back_b": Color("42e8ff"),
				"wire_col": Color("8af4ff"), "contour_col": Color("ff6ad0"),
				"metallic": 0.94, "roughness": 0.04, "irid": 1.38, "irid_freq": 4.8, "irid_phase": 2.7,
				"wire_w": 0.58, "wire_glow": 0.78, "c_freq": 1.25, "c_speed": 0.55, "c_str": 0.90,
				"vein": 0.85, "wave_amp": 0.14, "scan_spd": 0.34, "scan_str": 1.25, "emis": 0.55,
				"light_a": Color("86e8ff"), "light_b": Color("ff6ec4"),
				"clear_boxes": [
					[Vector3(0.0, 2.4, 5.2), Vector3(5.6, 2.8, 4.8)],    # metaball console + shifted pavilion + spawn
					[Vector3(-9.8, 2.2, -5.6), Vector3(3.8, 2.6, 3.4)],  # scaffold bay W
					[Vector3(9.8, 2.2, -5.6), Vector3(3.8, 2.6, 3.4)],   # specimen bench E
					[Vector3(18.0, 2.0, 6.8), Vector3(2.8, 2.4, 2.4)],   # film_metaball_sum
					[Vector3(-16.2, 1.8, 4.2), Vector3(2.6, 2.0, 2.4)],  # power cell
					[Vector3(-16.0, 2.3, -1.2), Vector3(4.8, 3.0, 4.6)], # West QFEP Body Foundry & QFEP · BODY lectern
				],
			}
		"implicit_wings":
			return {
				"size": Vector3(72.0, 8.4, 22.0), "center_y": 3.65, "grid": Vector3i(56, 10, 20),
				"seed": 159, "freq": 0.064, "iso": 0.50, "clear_north": true, "wings_only": true,
				"col_low": Color("d4882a"), "col_high": Color("ffe688"),
				"col_back_a": Color("2a34e6"), "col_back_b": Color("ff48a4"),
				"wire_col": Color("fff098"), "contour_col": Color("58f2ff"),
				"metallic": 0.76, "roughness": 0.07, "irid": 1.12, "irid_freq": 3.8, "irid_phase": 0.6,
				"wire_w": 1.10, "wire_glow": 1.15, "c_freq": 1.40, "c_speed": 0.35, "c_str": 1.10,
				"vein": 0.70, "wave_amp": 0.05, "scan_spd": 0.24, "scan_str": 1.35, "emis": 0.64,
				"light_a": Color("ffd264"), "light_b": Color("ff58a8"),
				"clear_boxes": [
					[Vector3(0.0, 3.2, 0.0), Vector3(13.5, 4.5, 11.0)],  # Protect Contact Within/Field/All/ImplicitModeling!
				],
			}
		_: # "rhizome_crown" (F160 ISO_RhizomeBody)
			return {
				"size": Vector3(74.0, 8.8, 22.0), "center_y": 3.85, "grid": Vector3i(56, 10, 20),
				"seed": 160, "freq": 0.068, "iso": 0.50, "clear_north": true, "wings_only": true,
				"col_low": Color("eb5230"), "col_high": Color("20f2dc"),
				"col_back_a": Color("ffb838"), "col_back_b": Color("d832a8"),
				"wire_col": Color("54ffe6"), "contour_col": Color("ffcf58"),
				"metallic": 0.52, "roughness": 0.10, "irid": 1.05, "irid_freq": 3.4, "irid_phase": 1.4,
				"wire_w": 1.20, "wire_glow": 1.25, "c_freq": 1.30, "c_speed": 0.40, "c_str": 1.05,
				"vein": 0.90, "wave_amp": 0.06, "scan_spd": 0.26, "scan_str": 1.40, "emis": 0.70,
				"light_a": Color("24f2dc"), "light_b": Color("ff6642"),
				"clear_boxes": [
					[Vector3(0.0, 3.5, 0.0), Vector3(15.2, 5.0, 12.0)],  # Protect RhizomeInside & Siren Cathedral entry!
				],
			}


# ==============================================================================
# SDF & MATHEMATICAL SCALAR FIELD HELPERS
# ==============================================================================
static func _smoothstep01(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


static func _box_clear(p: Vector3, center: Vector3, half_ext: Vector3, margin: float) -> float:
	var q := Vector3(absf(p.x - center.x), absf(p.y - center.y), absf(p.z - center.z)) - half_ext
	var dist := Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0)
	if dist <= 0.0:
		return 1.0
	if dist >= margin:
		return 0.0
	return 1.0 - _smoothstep01(dist / margin)


static func _cyl_clear_xz(px: float, pz: float, cx: float, cz: float, radius: float, margin: float) -> float:
	var dx := px - cx
	var dz := pz - cz
	var dist := sqrt(dx * dx + dz * dz) - radius
	if dist <= 0.0:
		return 1.0
	if dist >= margin:
		return 0.0
	return 1.0 - _smoothstep01(dist / margin)


static func _sd_torus_xy(p: Vector3, r_major: float, r_minor: float) -> float:
	var q := Vector2(Vector2(p.x, p.y).length() - r_major, p.z)
	return q.length() - r_minor


static func _sd_torus_yz(p: Vector3, r_major: float, r_minor: float) -> float:
	var q := Vector2(Vector2(p.y, p.z).length() - r_major, p.x)
	return q.length() - r_minor


static func _smin(a: float, b: float, k: float) -> float:
	var h := maxf(k - absf(a - b), 0.0) / k
	return minf(a, b) - h * h * k * 0.25


func _setup_metaballs() -> void:
	_metaball_centers.clear()
	# 16 monumental architectural metaballs bridging overhead and billowing out past East/West/South edges!
	var pts := [
		Vector4(-26.5, 2.9,  0.0, 38.0), Vector4(-22.5, 5.2, -3.5, 28.0), Vector4(-18.5, 4.9,  5.0, 26.0),
		Vector4(-14.0, 5.3, -0.5, 22.0), Vector4( -5.5, 5.4, -5.0, 22.0), Vector4(  0.0, 5.5, -4.2, 22.0),
		Vector4(  5.5, 5.4, -5.0, 22.0), Vector4( 14.0, 5.3, -0.5, 22.0), Vector4( 18.5, 4.9,  5.0, 26.0),
		Vector4( 22.5, 5.2, -3.5, 28.0), Vector4( 26.5, 2.9,  0.0, 38.0), Vector4( 29.5, 4.4,  4.2, 30.0),
		Vector4(-29.5, 4.4,  4.2, 30.0), Vector4(  0.0, 4.6, 12.2, 30.0), Vector4(-12.5, 4.2, 11.6, 26.0),
		Vector4( 12.5, 4.2, 11.6, 26.0),
	]
	for v in pts:
		_metaball_centers.append(v)


func _sample_field(wx: float, wy: float, wz: float, prof: Dictionary) -> float:
	var d := 0.55
	var h_span: float = storey_height
	var is_double := h_span > 8.5

	match regime:
		"torus_gyroid":
			# True Schoen Minimal Gyroid: sin(x)cos(y) + sin(y)cos(z) + sin(z)cos(x)
			var k := 0.24
			var gx := wx * k; var gy := wy * k * 1.15; var gz := wz * k
			var gyr := sin(gx) * cos(gy) + sin(gy) * cos(gz) + sin(gz) * cos(gx)
			# Thick gyroid membrane (|gyr| < 0.48 -> solid minimal wall!) + monumental walk-through tori
			var d_gyr := clampf(absf(gyr) * 0.62 + 0.14, 0.0, 1.0)
			var t1 := _sd_torus_yz(Vector3(wx - 22.0, wy - 5.2, wz), 6.2, 2.1)
			var t2 := _sd_torus_yz(Vector3(wx + 22.0, wy - 5.2, wz), 6.2, 2.1)
			var t3 := _sd_torus_xy(Vector3(wx, wy - 6.0, wz + 11.5), 7.8, 2.2)
			var d_tor := clampf(minf(t1, minf(t2, t3)) * 0.085 + 0.48, 0.0, 1.0)
			d = minf(d_gyr, d_tor)

		"portal_archipelago":
			# Interlocking giant toroidal sky-portals arching across the 12m double-high hall & out into the clouds!
			var sd := 1e9
			sd = _smin(sd, _sd_torus_yz(Vector3(wx + 24.0, wy - 5.0, wz), 6.4, 2.15), 2.4)
			sd = _smin(sd, _sd_torus_yz(Vector3(wx - 24.0, wy - 5.0, wz), 6.4, 2.15), 2.4)
			sd = _smin(sd, _sd_torus_xy(Vector3(wx + 14.0, wy - 5.6, wz + 7.2), 6.2, 2.05), 2.4)
			sd = _smin(sd, _sd_torus_xy(Vector3(wx - 14.0, wy - 5.6, wz + 7.2), 6.2, 2.05), 2.4)
			sd = _smin(sd, _sd_torus_xy(Vector3(wx, wy - 6.6, wz + 11.5), 8.2, 2.35), 2.6)
			sd = _smin(sd, _sd_torus_yz(Vector3(wx, wy - 6.2, wz - 3.0), 6.5, 2.0), 2.4)
			var n_p := _noise.get_noise_3d(wx * 0.85, wy * 0.85, wz * 0.85) * 0.10
			d = clampf(sd * 0.082 + 0.49 + n_p, 0.0, 1.0)

		"boolean_shapes":
			# Smooth-min blended architectural CSG primitives (interlocking tori, saddle arches & sky spheres)
			var sd := 1e9
			sd = _smin(sd, _sd_torus_yz(Vector3(wx + 22.0, wy - 3.0, wz), 4.6, 1.65), 1.8)
			sd = _smin(sd, _sd_torus_yz(Vector3(wx - 22.0, wy - 3.0, wz), 4.6, 1.65), 1.8)
			sd = _smin(sd, _sd_torus_xy(Vector3(wx, wy - 3.6, wz + 10.2), 5.8, 1.75), 1.8)
			sd = _smin(sd, Vector3(wx + 14.0, wy - 4.4, wz + 6.5).length() - 4.2, 2.0)
			sd = _smin(sd, Vector3(wx - 14.0, wy - 4.4, wz + 6.5).length() - 4.2, 2.0)
			var saddle := absf((wx * 0.08) * (wz * 0.11) - (wy - 3.6) * 0.42) - 0.52
			sd = _smin(sd, saddle * 2.8, 1.6)
			d = clampf(sd * 0.09 + 0.50 + _noise.get_noise_3d(wx, wy, wz) * 0.07, 0.0, 1.0)

		"lookup_crystals":
			# Crisp polyhedral / faceted crystalline arches (L1 octahedral distance + value noise)
			var n1 := _noise.get_noise_3d(wx * 1.05, wy * 1.15, wz * 1.05)
			var facet := (absf(sin(wx * 0.34)) + absf(sin(wy * 0.65)) + absf(sin(wz * 0.38))) * 0.14
			d = (n1 + 1.0) * 0.5 + facet - 0.19 - 0.07 * _smoothstep01((wy - 3.2) / 2.0)

		"sculpted_chrome":
			# Fluid molten ribbon arches with sculpted concave valleys
			var n_s := _noise.get_noise_3d(wx * 0.92, wy * 1.10, wz * 0.92)
			var ribbon := sin(wx * 0.28 + sin(wz * 0.35) * 1.6) * cos(wy * 0.55) * 0.11
			d = (n_s + 1.0) * 0.5 + ribbon - 0.065 - 0.075 * _smoothstep01((wy - 3.1) / 2.0)

		"overhang_canyon":
			# Stratified terraced canyon ledges & dramatic cantilevered overhangs jutting into the sky
			var n_t := _noise.get_noise_3d(wx * 0.85, wy * 0.65, wz * 0.85)
			var strata := sin(wy * 2.4 + n_t * 2.0) * 0.045
			var overhang := -0.095 * _smoothstep01((wy - 2.6) / 2.4)
			d = (n_t + 1.0) * 0.5 + strata + overhang - 0.045

		"biolum_caves":
			# Ridged karst cavern arches & dramatic stalactite vaults (lush 4,500+ tri emerald/violet caves!)
			var n_c := _noise.get_noise_3d(wx * 0.92, wy * 1.08, wz * 0.92)
			var ridge := absf(n_c)
			var stal := sin(wx * 0.42 + wz * 0.35) * cos(wy * 0.65) * 0.055
			d = ridge * 0.62 + 0.25 + stal - 0.135 * _smoothstep01((wy - 2.4) / 2.4)

		"voronoi_geode":
			# 3D Cellular Voronoi crystal geode cavities
			var cv := _cell_noise.get_noise_3d(wx * 1.15, wy * 1.25, wz * 1.15)
			var n_g := _noise.get_noise_3d(wx * 0.9, wy * 0.9, wz * 0.9) * 0.12
			d = clampf((cv + 1.0) * 0.5 + n_g - 0.065 - 0.08 * _smoothstep01((wy - 3.2) / 2.0), 0.0, 1.0)

		"animated_4d_wave":
			# 3D harmonic wave lattice (amplified in real time by 4D GPU vertex displacement!)
			var w1 := sin(wx * 0.34 + wz * 0.26) * cos(wy * 0.62)
			var w2 := cos(wx * 0.22 - wz * 0.38 + wy * 0.44)
			var n_w := _noise.get_noise_3d(wx * 0.85, wy * 0.95, wz * 0.85)
			d = 0.48 + (w1 * 0.14 + w2 * 0.10 + n_w * 0.26) - 0.075 * _smoothstep01((wy - 3.1) / 2.0)

		"mercury_metaballs":
			# True analytical sum of 3D metaball potentials: sum(r^2 / d^2)
			var field_sum := 0.0
			for mb in _metaball_centers:
				var dx := wx - mb.x; var dy := wy - mb.y; var dz := wz - mb.z
				field_sum += mb.w / (dx * dx + dy * dy + dz * dz + 0.85)
			# Potential > 1.0 -> inside metaball (d < 0.50!)
			d = clampf(0.84 - field_sum * 0.34, 0.0, 1.0)

		"implicit_wings", "rhizome_crown":
			# Colossal East & West cantilevered sky-wings + high organic coral arches framing the existing masterpieces!
			var n_r := _noise.get_noise_3d(wx * 0.95, wy * 1.05, wz * 0.95)
			var branch := sin(wx * 0.30 + wy * 0.48) * cos(wz * 0.36 - wy * 0.32) * 0.09
			var wing_pull := 0.11 * _smoothstep01((absf(wx) - 16.0) / 8.0)
			d = (n_r + 1.0) * 0.5 + branch - wing_pull - 0.05

		_:
			d = (_noise.get_noise_3d(wx, wy, wz) + 1.0) * 0.5

	# Walkable cantilevered exterior sky-terraces growing straight off East & West slab edges (and North when clear_north=false!)
	var ext_east := _box_clear(Vector3(wx, wy, wz), Vector3(24.6, -0.30, 0.0), Vector3(4.2, 0.46, 4.2), 1.5)
	var ext_west := _box_clear(Vector3(wx, wy, wz), Vector3(-24.6, -0.30, 0.0), Vector3(4.2, 0.46, 4.2), 1.5)
	var terrace := maxf(ext_east, ext_west)
	if not bool(prof["clear_north"]) and not bool(prof["wings_only"]):
		var ext_north := _box_clear(Vector3(wx, wy, wz), Vector3(0.0, -0.30, -11.4), Vector3(7.5, 0.46, 2.6), 1.5)
		terrace = maxf(terrace, ext_north)
	if terrace > 0.0:
		d = lerpf(d, 0.26, terrace * 0.85)

	# ── Smooth Architectural Clearings baked directly into the scalar field f(x,y,z) ──
	var p := Vector3(wx, wy, wz)
	var clear := 0.0

	# 1. Spawn plaza (0, 7.8) + Shaft A (-10, 0) & Shaft B (+10, 0) full-height descent wells
	clear = maxf(clear, _box_clear(p, Vector3(0.0, 1.75, 7.4), Vector3(3.6, 1.95, 2.4), 1.2))
	clear = maxf(clear, _cyl_clear_xz(wx, wz, -10.0, 0.0, 3.45, 1.15))
	clear = maxf(clear, _cyl_clear_xz(wx, wz,  10.0, 0.0, 3.45, 1.15))

	# 2. Per-floor existing artifact & console clearings (extra soft organic margin on mercury_metaballs!)
	var cb_margin := 2.45 if regime == "mercury_metaballs" else 1.25
	for cb in _clear_boxes:
		clear = maxf(clear, _box_clear(p, cb[0], cb[1], cb_margin))

	# 3. Walkable East-West promenade & exterior terrace headroom
	clear = maxf(clear, _box_clear(p, Vector3(0.0, 1.45, 4.6), Vector3(17.0, 1.45, 1.45), 1.05))
	clear = maxf(clear, _box_clear(p, Vector3(24.6, 1.75, 0.0), Vector3(4.2, 1.55, 3.8), 1.15))
	clear = maxf(clear, _box_clear(p, Vector3(-24.6, 1.75, 0.0), Vector3(4.2, 1.55, 3.8), 1.15))
	if not bool(prof["wings_only"]):
		var z_cave := -3.5 + 1.5 * sin(wx * 0.22)
		if absf(wx) <= 24.5:
			clear = maxf(clear, _box_clear(p, Vector3(wx, 1.45, z_cave), Vector3(1.1, 1.38, 1.35), 1.05))
		for px: float in [-15.5, 0.0, 15.5]:
			clear = maxf(clear, _box_clear(p, Vector3(px, 1.45, 0.0), Vector3(1.45, 1.38, 5.8), 1.05))

	# 4. Keep North sky completely clear on F156-F160 so F159's 17.5m Contact Church & F160 Siren Cathedral rise cleanly!
	if bool(prof["clear_north"]):
		clear = maxf(clear, _smoothstep01((-8.2 - wz) / 1.8) * _smoothstep01((20.5 - absf(wx)) / 2.5))

	# 5. Inside the 42m x 18m tower footprint, stay cleanly between floor slab & ceiling slab (zero bleed into adjacent storeys!)
	var ceil_limit := (10.55 if is_double else 4.92)
	var inside_tower := _box_clear(Vector3(wx, 0.0, wz), Vector3.ZERO, Vector3(21.0, 1.0, 9.0), 1.4)
	if inside_tower > 0.0:
		clear = maxf(clear, _smoothstep01((wy - ceil_limit) / 0.72) * inside_tower)
		clear = maxf(clear, _smoothstep01((-0.05 - wy) / 0.50) * inside_tower)

	# 6. Organic elliptical sky-edge falloff so every overhang terminates in smooth Marching Cubes curvature!
	var sz: Vector3 = prof["size"]
	var cy: float = float(prof["center_y"])
	var rx := wx / (sz.x * 0.485)
	var ry := (wy - cy) / (sz.y * 0.52)
	var rz := wz / (sz.z * 0.485)
	var r_ell := sqrt(rx * rx + ry * ry * 0.65 + rz * rz)
	clear = maxf(clear, _smoothstep01((r_ell - 0.84) / 0.20))

	return clampf(lerpf(d, 0.88, clear), 0.0, 1.0)


# ==============================================================================
# FAST FLAT-BUFFER MARCHING CUBES EXTRACTOR (ZERO SPIKES, ZERO ALLOCATION CHURN)
# ==============================================================================
func _build_monument() -> void:
	var prof := _regime_profile()
	_clear_boxes = prof["clear_boxes"]

	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.seed = int(prof["seed"]) * 17 + 1337
	_noise.frequency = float(prof["freq"])
	_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	_noise.fractal_octaves = 3
	_noise.fractal_gain = 0.48
	_noise.fractal_lacunarity = 2.02

	if regime == "voronoi_geode":
		_cell_noise = FastNoiseLite.new()
		_cell_noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		_cell_noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		_cell_noise.seed = 15607
		_cell_noise.frequency = 0.092
	elif regime == "mercury_metaballs":
		_setup_metaballs()

	var sz: Vector3 = prof["size"]
	var cy: float = float(prof["center_y"])
	var grid: Vector3i = prof["grid"]
	var iso: float = float(prof["iso"])

	var nx := grid.x; var ny := grid.y; var nz := grid.z
	var half := sz * 0.5
	var sx := sz.x / float(nx - 1)
	var sy := sz.y / float(ny - 1)
	var sz_step := sz.z / float(nz - 1)
	var stride_y := nx
	var stride_z := nx * ny

	var dens := PackedFloat32Array()
	dens.resize(nx * ny * nz)
	for z in range(nz):
		var wz := -half.z + float(z) * sz_step
		var z_off := z * stride_z
		for y in range(ny):
			var ly := -half.y + float(y) * sy
			var wy := cy + ly
			var yz_off := z_off + y * stride_y
			for x in range(nx):
				var wx := -half.x + float(x) * sx
				dens[yz_off + x] = _sample_field(wx, wy, wz, prof)

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var edge_v: Array[Vector3] = []
	edge_v.resize(12)

	for z in range(nz - 1):
		var z0 := -half.z + float(z) * sz_step
		var z1 := z0 + sz_step
		var z0_off := z * stride_z
		var z1_off := z0_off + stride_z
		for y in range(ny - 1):
			var y0 := -half.y + float(y) * sy
			var y1 := y0 + sy
			var y0_off := y * stride_y
			var y1_off := y0_off + stride_y
			var i000 := z0_off + y0_off
			var i010 := z0_off + y1_off
			var i001 := z1_off + y0_off
			var i011 := z1_off + y1_off
			for x in range(nx - 1):
				var d0 := dens[i000 + x];     var d1 := dens[i000 + x + 1]
				var d2 := dens[i010 + x + 1]; var d3 := dens[i010 + x]
				var d4 := dens[i001 + x];     var d5 := dens[i001 + x + 1]
				var d6 := dens[i011 + x + 1]; var d7 := dens[i011 + x]

				var b0 := d0 < iso; var b1 := d1 < iso; var b2 := d2 < iso; var b3 := d3 < iso
				var b4 := d4 < iso; var b5 := d5 < iso; var b6 := d6 < iso; var b7 := d7 < iso

				var cfg := 0
				if b0: cfg |= 1
				if b1: cfg |= 2
				if b2: cfg |= 4
				if b3: cfg |= 8
				if b4: cfg |= 16
				if b5: cfg |= 32
				if b6: cfg |= 64
				if b7: cfg |= 128
				if cfg == 0 or cfg == 255:
					continue

				var tri_cfg: Array = _tri_table[cfg]
				if tri_cfg == null or tri_cfg.is_empty():
					continue

				var x0 := -half.x + float(x) * sx
				var x1 := x0 + sx
				if b0 != b1: edge_v[0]  = Vector3(lerpf(x0, x1, clampf((iso - d0) / (d1 - d0), 0.0, 1.0)), y0, z0)
				if b1 != b2: edge_v[1]  = Vector3(x1, lerpf(y0, y1, clampf((iso - d1) / (d2 - d1), 0.0, 1.0)), z0)
				if b2 != b3: edge_v[2]  = Vector3(lerpf(x1, x0, clampf((iso - d2) / (d3 - d2), 0.0, 1.0)), y1, z0)
				if b3 != b0: edge_v[3]  = Vector3(x0, lerpf(y1, y0, clampf((iso - d3) / (d0 - d3), 0.0, 1.0)), z0)
				if b4 != b5: edge_v[4]  = Vector3(lerpf(x0, x1, clampf((iso - d4) / (d5 - d4), 0.0, 1.0)), y0, z1)
				if b5 != b6: edge_v[5]  = Vector3(x1, lerpf(y0, y1, clampf((iso - d5) / (d6 - d5), 0.0, 1.0)), z1)
				if b6 != b7: edge_v[6]  = Vector3(lerpf(x1, x0, clampf((iso - d6) / (d7 - d6), 0.0, 1.0)), y1, z1)
				if b7 != b4: edge_v[7]  = Vector3(x0, lerpf(y1, y0, clampf((iso - d7) / (d4 - d7), 0.0, 1.0)), z1)
				if b0 != b4: edge_v[8]  = Vector3(x0, y0, lerpf(z0, z1, clampf((iso - d0) / (d4 - d0), 0.0, 1.0)))
				if b1 != b5: edge_v[9]  = Vector3(x1, y0, lerpf(z0, z1, clampf((iso - d1) / (d5 - d1), 0.0, 1.0)))
				if b2 != b6: edge_v[10] = Vector3(x1, y1, lerpf(z0, z1, clampf((iso - d2) / (d6 - d2), 0.0, 1.0)))
				if b3 != b7: edge_v[11] = Vector3(x0, y1, lerpf(z0, z1, clampf((iso - d3) / (d7 - d3), 0.0, 1.0)))

				var ti := 0
				var tlen := tri_cfg.size()
				while ti + 2 < tlen and tri_cfg[ti] >= 0:
					var v1: Vector3 = edge_v[tri_cfg[ti]]
					var v2: Vector3 = edge_v[tri_cfg[ti + 1]]
					var v3: Vector3 = edge_v[tri_cfg[ti + 2]]
					var fn := (v2 - v1).cross(v3 - v1)
					var flen := fn.length()
					if flen > 1e-6:
						fn /= flen
						verts.append(v1); verts.append(v2); verts.append(v3)
						norms.append(fn); norms.append(fn); norms.append(fn)
					ti += 3

	var mesh := ArrayMesh.new()
	if not verts.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_tri_count = verts.size() / 3
		_aabb_size = mesh.get_aabb().size

	_mat = _make_extreme_material(prof, true)

	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.name = "ExtremeIsosurfaceMesh"
	_mesh_instance.mesh = mesh
	_mesh_instance.position.y = cy
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mesh_instance.material_override = _mat
	add_child(_mesh_instance)

	# Real physical collision so visitors walk around caverns & straight out onto cantilevered sky terraces!
	if not verts.is_empty():
		var sb := StaticBody3D.new()
		sb.name = "ExtremeIsosurfaceCollision"
		sb.position.y = cy
		sb.add_to_group("void_exterior_walk")
		var cs := CollisionShape3D.new()
		var concave := ConcavePolygonShape3D.new()
		concave.data = verts
		cs.shape = concave
		sb.add_child(cs)
		add_child(sb)

	# Two lightweight non-shadow architectural rim lights so the whole concrete hall shines with reflected iridescence!
	var la := OmniLight3D.new()
	la.position = Vector3(-13.5, cy + 0.6, 0.0)
	la.light_color = prof["light_a"]
	la.light_energy = 2.6
	la.omni_range = 26.0
	la.shadow_enabled = false
	add_child(la)

	var lb := OmniLight3D.new()
	lb.position = Vector3(13.5, cy + 0.6, 0.0)
	lb.light_color = prof["light_b"]
	lb.light_energy = 2.6
	lb.omni_range = 26.0
	lb.shadow_enabled = false
	add_child(lb)

	_built = true


func _make_extreme_material(prof: Dictionary, barycentric_on: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = EXTREME_SHADER
	var sz: Vector3 = prof["size"]
	mat.set_shader_parameter("col_low", prof["col_low"])
	mat.set_shader_parameter("col_high", prof["col_high"])
	mat.set_shader_parameter("col_back_a", prof["col_back_a"])
	mat.set_shader_parameter("col_back_b", prof["col_back_b"])
	mat.set_shader_parameter("wire_col", prof["wire_col"])
	mat.set_shader_parameter("contour_col", prof["contour_col"])
	mat.set_shader_parameter("height_span", sz.y)
	mat.set_shader_parameter("metallic_base", float(prof["metallic"]))
	mat.set_shader_parameter("roughness_base", float(prof["roughness"]))
	mat.set_shader_parameter("clearcoat_amt", 0.92)
	mat.set_shader_parameter("irid_strength", float(prof["irid"]))
	mat.set_shader_parameter("irid_freq", float(prof["irid_freq"]))
	mat.set_shader_parameter("irid_phase", float(prof["irid_phase"]))
	mat.set_shader_parameter("wire_width", float(prof["wire_w"]) if barycentric_on else 0.0)
	mat.set_shader_parameter("wire_glow", float(prof["wire_glow"]))
	mat.set_shader_parameter("use_barycentric", 1.0 if barycentric_on else 0.0)
	mat.set_shader_parameter("contour_freq", float(prof["c_freq"]))
	mat.set_shader_parameter("contour_speed", float(prof["c_speed"]))
	mat.set_shader_parameter("contour_strength", float(prof["c_str"]))
	mat.set_shader_parameter("vein_strength", float(prof["vein"]))
	mat.set_shader_parameter("wave_amp", float(prof["wave_amp"]) if barycentric_on else 0.0)
	mat.set_shader_parameter("scan_speed", float(prof["scan_spd"]))
	mat.set_shader_parameter("scan_strength", float(prof["scan_str"]))
	mat.set_shader_parameter("emissive_gain", float(prof["emis"]))
	return mat


# ==============================================================================
# NON-DESTRUCTIVE RESCUE OF BLACK-FADED TerrainVisual.gdshader SIBLINGS (F153-F157)
# ==============================================================================
func _deferred_rescue_black_siblings() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var hall: Node = get_parent()
	while hall != null and not hall.has_meta("void_content_floor"):
		hall = hall.get_parent()
	if hall == null:
		return
	var prof := _regime_profile()
	var rescue_mat := _make_extreme_material(prof, false)
	rescue_mat.set_shader_parameter("height_span", 4.5)
	rescue_mat.set_shader_parameter("contour_freq", 0.08) # Scaled gently for 0.02-scale local terrain coords!
	rescue_mat.set_shader_parameter("vein_strength", 0.0)
	rescue_mat.set_shader_parameter("scan_strength", 0.0)

	for node in hall.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or self.is_ancestor_of(mi):
			continue
		if _uses_black_terrain_shader(mi):
			mi.material_override = rescue_mat
			_rescued_count += 1


static func _uses_black_terrain_shader(mi: MeshInstance3D) -> bool:
	var mats: Array[Material] = []
	if mi.material_override != null:
		mats.append(mi.material_override)
	if mi.mesh != null:
		for s in range(mi.mesh.get_surface_count()):
			var ov := mi.get_surface_override_material(s)
			if ov != null:
				mats.append(ov)
			else:
				var sm := mi.mesh.surface_get_material(s)
				if sm != null:
					mats.append(sm)
	for m in mats:
		if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
			var sp := (m as ShaderMaterial).shader.resource_path
			if sp.contains("TerrainVisual") or sp.contains("terrain_visual"):
				return true
		if not m.resource_path.is_empty() and m.resource_path.contains("TerrainMat"):
			return true
	return false
