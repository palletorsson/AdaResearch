extends RefCounted
class_name ArchitectureKitLedger
## Persistent cross-floor architectural intensity kit & procedural 3-surface tile library.
## Carries visitor-chosen Floor + Wall + Ceiling tile grammar, vault wash accent,
## force vector settings, and wave escalator harmonics across Void Tower floors via
## user://tower_architecture_kit.json.

const LEDGER_PATH := "user://tower_architecture_kit.json"
const STUDY_WORLD_PATH := "user://tower_study_room.world.json"
const CAPABILITIES_PATH := "res://commons/void/tower_capabilities.json"
const PATTERN_PRESETS_PATH := "res://commons/void/architectural_kit/pattern_presets.json"
const CUSTOM_PRESETS_PATH := "user://custom_pattern_presets.json"

const GRAMMAR_ORDER := ["CHEVRON_LODGE", "ASHLAR_CLOISTER", "GIRIH_STAR", "HERRINGBONE_RUN"]
const FULL_FLOOR_PATTERNS := ["SERGELS_CHROMATIC", "SERGELS_TORG", "PANTHEON_CHROMATIC", "PANTHEON_ROME", "CHECKER_1X1", "MORESQUE_EMERALD", "CLOISTER_MOSS_CRIMSON", "CHEVRON_LODGE_AMBER"]
const ACCENT_SCHEMES := ["ADA_PINK_CYAN", "GOLD_CRIMSON", "MONOCHROME_STONE", "EMERALD_AMBER", "CLOISTER_VERMILION"]
const PATTERN_SCALES_M := [1.0, 2.0, 4.0]
const PATTERN_NESTED_DEPTHS := [0.0, 0.65, 1.0]
const PATTERN_GLOW_LEVELS := [0.0, 1.0, 1.6]
const CEILING_FRAME_STYLES := ["MONDRIAN_SKYLIGHT_FRAMES", "PANTHEON_STEPPED_COFFERS", "SERGELS_TRIANGLE_LOUVERS", "CHROMATIC_MONDRIAN_FRAMES", "OFF"]
const CEILING_ENVELOPE_STYLES := ["MONDRIAN_SKYLIGHT_FRAMES", "PANTHEON_STEPPED_COFFERS", "SERGELS_TRIANGLE_LOUVERS", "OFF"]
const WAVE_MODES := ["TRAVELING_ESCALATOR", "STANDING_HARMONIC", "DOUBLE_SLIT_BEAT"]
const BOOLEAN_MODES := ["ARCH_CUT_ASYMMETRIC", "TRIPLE_PORTAL_PIERCE", "SKY_OCULUS_CARVE", "SOLID_MONOLITH"]
const EXPRESSION_LAYERS := [
	"Concrete",
	"Scaffold",
	"Color",
	"Tiles",
	"Arches & Curtains",
	"Forces",
	"Catenary",
	"Waves",
	"Random & Shaders",
	"Swarm",
]

static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _presets_cache: Dictionary = {}


static func default_state() -> Dictionary:
	return {
		"schema": "ada.tower-architecture-kit/1",
		"pattern_scope": "PER_FLOOR",
		"floor_overrides": {},
		"tile_grammar": "CHEVRON_LODGE",
		"full_floor_pattern": "SERGELS_CHROMATIC",
		"full_floor_period_m": 4.0,
		"full_floor_rotated_90": false,
		"pattern_scale_m": 2.0,
		"pattern_nested_depth": 0.65,
		"pattern_glow_intensity": 1.0,
		"pattern_accent_scheme": "ADA_PINK_CYAN",
		"synthesis_mode": "UNIFIED_SHTUKA",
		"ceiling_frame_style": "MONDRIAN_SKYLIGHT_FRAMES",
		"arch_portals_enabled": true,
		"curtains_enabled": true,
		"ceiling_style": "MONDRIAN_COFFER",
		"vault_wash": "CRIMSON_VERMILION",
		"runner_enabled": true,
		"force_launch_speed": 9.8,
		"force_forward_speed": 4.8,
		"force_field_mode": "VORTEX_SHAFTS",
		"force_field_angle_deg": 0.0,
		"force_field_strength": 1.0,
		"force_field_invert": false,
		"cloth_pattern": "SERGELS_CHROMATIC",
		"cloth_weave_repeat": 3,
		"wave_mode": "TRAVELING_ESCALATOR",
		"wave_field_mode": "DOUBLE_SLIT_SHAFTS",
		"wave_amplitude": 0.24,
		"wave_frequency": 0.58,
		"wave_angle_deg": 0.0,
		"wave_phase_invert": false,
		"arch_seed": 42,
		"random_field_mode": "TRUCHET_10PRINT",
		"random_entropy": 1.0,
		"boolean_cut_mode": "ARCH_CUT_ASYMMETRIC",
		"expression_level": 10,
		"floors_visited": [],
		"last_updated_floor": 40,
	}


static func load_state() -> Dictionary:
	var st := default_state()
	if not FileAccess.file_exists(LEDGER_PATH):
		return st
	var f := FileAccess.open(LEDGER_PATH, FileAccess.READ)
	if f == null:
		return st
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in (parsed as Dictionary).keys():
			st[k] = (parsed as Dictionary)[k]
	return st


static func save_state(state: Dictionary) -> void:
	var f := FileAccess.open(LEDGER_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(state, "  ") + "\n")
		f.close()


static func record_floor_visit(floor_idx: int, patch: Dictionary = {}) -> Dictionary:
	var st := load_state()
	for k in patch.keys():
		st[k] = patch[k]
	var raw_visited: Array = st.get("floors_visited", [])
	var visited: Array[int] = []
	for v in raw_visited:
		var iv := int(v)
		if not (iv in visited):
			visited.append(iv)
	if not (floor_idx in visited):
		visited.append(floor_idx)
	visited.sort()
	st["floors_visited"] = visited
	st["last_updated_floor"] = floor_idx
	save_state(st)
	return st


static func cycle_tile_grammar(floor_idx: int) -> Dictionary:
	var st := load_state()
	var cur := str(st.get("tile_grammar", "CHEVRON_LODGE"))
	var idx := GRAMMAR_ORDER.find(cur)
	var next_g: String = GRAMMAR_ORDER[(idx + 1) % GRAMMAR_ORDER.size()]
	return record_floor_visit(floor_idx, {"tile_grammar": next_g})


static func cycle_wave_mode(floor_idx: int) -> Dictionary:
	var st := load_state()
	var cur := str(st.get("wave_mode", "TRAVELING_ESCALATOR"))
	var idx := WAVE_MODES.find(cur)
	var next_m: String = WAVE_MODES[(idx + 1) % WAVE_MODES.size()]
	var amp := 0.24
	var freq := 0.58
	if next_m == "STANDING_HARMONIC":
		amp = 0.34
		freq = 0.72
	elif next_m == "DOUBLE_SLIT_BEAT":
		amp = 0.30
		freq = 0.96
	return record_floor_visit(floor_idx, {"wave_mode": next_m, "wave_amplitude": amp, "wave_frequency": freq})


static func reset_default() -> Dictionary:
	var st := default_state()
	save_state(st)
	return st


static func roll_arch_seed(floor_idx: int, explicit_seed: int = -1) -> Dictionary:
	var st := load_state()
	var cur := int(st.get("arch_seed", 42))
	var next_seed := explicit_seed if explicit_seed >= 0 else ((cur * 1664525 + 1013904223) % 9973) + 1
	return record_floor_visit(floor_idx, {"arch_seed": next_seed})


static func cycle_boolean_cut(floor_idx: int, explicit_mode: String = "") -> Dictionary:
	var st := load_state()
	var next_mode := explicit_mode
	if next_mode.is_empty():
		var cur := str(st.get("boolean_cut_mode", "ARCH_CUT_ASYMMETRIC"))
		var idx := BOOLEAN_MODES.find(cur)
		next_mode = BOOLEAN_MODES[(idx + 1) % BOOLEAN_MODES.size()]
	return record_floor_visit(floor_idx, {"boolean_cut_mode": next_mode})


static func set_expression_level(floor_idx: int, level: int = -1) -> Dictionary:
	var st := load_state()
	var cur := int(st.get("expression_level", 10))
	var next_lvl := clampi(level, 1, EXPRESSION_LAYERS.size()) if level > 0 else ((cur % EXPRESSION_LAYERS.size()) + 1)
	return record_floor_visit(floor_idx, {"expression_level": next_lvl})


static func cycle_full_floor_pattern(floor_idx: int, explicit_pattern: String = "") -> Dictionary:
	var st := load_state()
	var next_p := explicit_pattern
	if next_p.is_empty():
		var cur := str(st.get("full_floor_pattern", "SERGELS_TORG"))
		var idx := FULL_FLOOR_PATTERNS.find(cur)
		next_p = FULL_FLOOR_PATTERNS[(idx + 1) % FULL_FLOOR_PATTERNS.size()]
	return record_floor_visit(floor_idx, {"full_floor_pattern": next_p})


static func cycle_ceiling_frame_style(floor_idx: int, explicit_style: String = "") -> Dictionary:
	var st := load_state()
	var next_s := explicit_style
	if next_s.is_empty():
		var cur := str(st.get("ceiling_frame_style", "PANTHEON_STEPPED_COFFERS"))
		var idx := CEILING_FRAME_STYLES.find(cur)
		next_s = CEILING_FRAME_STYLES[(idx + 1) % CEILING_FRAME_STYLES.size()]
	return record_floor_visit(floor_idx, {"ceiling_frame_style": next_s})


static func active_expression_layers(level: int) -> Array[String]:
	var n := clampi(level, 1, EXPRESSION_LAYERS.size())
	var out: Array[String] = []
	for i in range(n):
		out.append(EXPRESSION_LAYERS[i])
	return out


static func export_study_room_world(extra: Dictionary = {}) -> Dictionary:
	var st := load_state()
	var expr_lvl := clampi(int(st.get("expression_level", 10)), 1, EXPRESSION_LAYERS.size())
	var active_layers := active_expression_layers(expr_lvl)
	var payload := {
		"schema": "ada.small-smart-world/1",
		"kind": "brutalist_architectural_study_room",
		"composed_from_floors": st.get("floors_visited", []),
		"concrete_style": "beton_brut_board_formed_tie_holes",
		"expression_field": {
			"additive": true,
			"level": expr_lvl,
			"total": EXPRESSION_LAYERS.size(),
			"formula": " + ".join(active_layers),
			"layers": active_layers,
		},
		"tile_grammar": str(st.get("tile_grammar", "CHEVRON_LODGE")),
		"ceiling_style": str(st.get("ceiling_style", "MONDRIAN_COFFER")),
		"vault_wash": str(st.get("vault_wash", "CRIMSON_VERMILION")),
		"wave_mode": str(st.get("wave_mode", "TRAVELING_ESCALATOR")),
		"arch_seed": int(st.get("arch_seed", 42)),
		"boolean_cut_mode": str(st.get("boolean_cut_mode", "ARCH_CUT_ASYMMETRIC")),
		"unlocked_organs": [
			"F015:monochrome_scaffold",
			"F033:chromatic_light_trap",
			"F040:three_surface_tile_envelope",
			"F045:brutalist_cloister_and_pointed_vault",
			"F047:asymmetric_chevron_and_curtain",
			"F048:force_jump_pad_mezzanine",
			"F060:catenary_tension_vault",
			"F066:wavefunction_escalator",
			"F080:seeded_random_labyrinth",
			"F105:reactive_shader_concrete",
			"F163:boolean_carved_arch_monolith",
			"F170:swarm_concrete_skybridge",
			"F213:additive_expression_field_assembler",
		],
	}
	for k in extra.keys():
		payload[k] = extra[k]
	var txt := JSON.stringify(payload, "  ") + "\n"
	var f := FileAccess.open(STUDY_WORLD_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(txt)
		f.close()
	return {"path": STUDY_WORLD_PATH, "bytes": txt.length(), "payload": payload}


# ---------------------------------------------------------------------------
# Procedural Architectural Material & Texture Library (Zero external assets)
# ---------------------------------------------------------------------------

static func _make_texture(key: String, w: int, h: int, fn: Callable) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	fn.call(img, w, h)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func _build_brutalist_concrete_maps() -> void:
	if _tex_cache.has("tex_brutalist_albedo") and _tex_cache.has("tex_brutalist_normal"):
		return
	var w := 512
	var h := 512
	var height_buf := PackedFloat32Array()
	height_buf.resize(w * h)
	var alb := Image.create(w, h, false, Image.FORMAT_RGBA8)

	# Smooth multi-octave seamless mineral noise for authentic fair-faced poured concrete (Tadao Ando / Louis Kahn)
	var fn := FastNoiseLite.new()
	fn.seed = 407
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.016
	fn.fractal_octaves = 4
	fn.fractal_gain = 0.52
	var cloud_img := fn.get_seamless_image(w, h)

	var fn_fine := FastNoiseLite.new()
	fn_fine.seed = 911
	fn_fine.noise_type = FastNoiseLite.TYPE_SIMPLEX
	fn_fine.frequency = 0.095
	fn_fine.fractal_octaves = 3
	var fine_img := fn_fine.get_seamless_image(w, h)

	# 2x2 architectural formwork panels (256x256 px each).
	# Paired with world-triplanar scale (1/6, 1/3, 1/6) -> EXACT 3.0m x 3.0m floor/ceiling slabs
	# (42m = 14 exact panels, 18m = 6 exact panels, 6m shaft = 2 exact panels) and 3.0m x 1.5m wall panels (4 exact courses per 6m storey)!
	# True-to-scale 3 cm tie-cone dimples in classic 3x2 formwork layout per panel.
	var tie_pts: Array[Vector2] = [
		Vector2(44.0, 56.0), Vector2(128.0, 56.0), Vector2(212.0, 56.0),
		Vector2(44.0, 200.0), Vector2(128.0, 200.0), Vector2(212.0, 200.0),
	]
	for y in range(h):
		var py := y % 256
		var panel_y := y / 256
		# Very delicate horizontal formwork grain variation (subtle silky sheen, not heavy stripes)
		var sheen := sin(float(py) * 0.147) * 0.008
		for x in range(w):
			var px := x % 256
			var panel_x := x / 256
			var edge_x := mini(px, 255 - px)
			var edge_y := mini(py, 255 - py)
			var edge_d := mini(edge_x, edge_y)

			var cloud_n := (cloud_img.get_pixel(x, y).r - 0.5) * 0.095
			var fine_n := (fine_img.get_pixel(x, y).r - 0.5) * 0.042
			# Subtle micro-aggregate pinholes (sparse realistic air-void speckles)
			var hsh := ((x * 374761393 + y * 668265263) ^ ((x * 131) + (y * 283))) & 1023
			var pore := -0.055 if (hsh < 7) else 0.0
			# Gentle pour-to-pour tonal shift between adjacent cast panels
			var panel_shift := float(((panel_x * 13 + panel_y * 29) % 5) - 2) * 0.011

			# Luminous pale fair-faced architectural concrete base (0.90..0.97)
			var elev := 0.84 + cloud_n * 0.45 + fine_n * 0.55 + sheen + pore + panel_shift
			var lum := 0.935 + cloud_n + fine_n * 0.65 + sheen + pore * 0.85 + panel_shift

			# Crisp hairline architectural formwork reveal seam (1-2 px, subtle warm-grey shadow, never chunky black!)
			if edge_d == 0:
				elev = 0.30
				lum = 0.68
			elif edge_d == 1:
				elev = 0.58
				lum *= 0.84
			elif edge_d == 2:
				elev = 0.76
				lum *= 0.94
			elif edge_d == 3:
				elev += 0.025
				lum *= 1.015

			# True-to-scale ~3 cm circular snap-tie cone recesses (delicate architectural dimples)
			for tp: Vector2 in tie_pts:
				var dx: float = float(px) - tp.x
				var dy: float = float(py) - tp.y
				var dist: float = sqrt(dx * dx + dy * dy)
				if dist < 2.8:
					var depth: float = 1.0 - (dist / 2.8)
					elev -= depth * 0.42
					lum *= (0.70 + 0.24 * (dist / 2.8))
				elif dist < 4.0:
					elev += 0.02
					lum *= 0.96

			elev = clampf(elev, 0.0, 1.0)
			lum = clampf(lum, 0.56, 0.995)
			height_buf[y * w + x] = elev
			# Warm-neutral luminous limestone-grey concrete tint
			alb.set_pixel(x, y, Color(lum, lum * 0.993, lum * 0.978, 1.0))

	# Subtle tangent-space normal map so grazing light catches hairline formwork reveals & tie dimples realistically
	var nrm := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var strength := 1.85
	for y in range(h):
		var ym := (y - 1 + h) % h
		var yp := (y + 1) % h
		for x in range(w):
			var xm := (x - 1 + w) % w
			var xp := (x + 1) % w
			var dx := (height_buf[y * w + xp] - height_buf[y * w + xm]) * strength
			var dy := (height_buf[yp * w + x] - height_buf[ym * w + x]) * strength
			var nv := Vector3(-dx, -dy, 1.0).normalized()
			nrm.set_pixel(x, y, Color(nv.x * 0.5 + 0.5, nv.y * 0.5 + 0.5, nv.z * 0.5 + 0.5, 1.0))

	alb.generate_mipmaps()
	nrm.generate_mipmaps()
	_tex_cache["tex_brutalist_albedo"] = ImageTexture.create_from_image(alb)
	_tex_cache["tex_brutalist_normal"] = ImageTexture.create_from_image(nrm)


static func brutalist_concrete_material(
	tint := Color(0.84, 0.825, 0.795),
	uv_scale := Vector3(0.25, 1.0 / 3.0, 0.25),
	normal_strength := 0.26,
	world_locked := true
) -> StandardMaterial3D:
	# Exact GCD-locked Void Tower module:
	# Every outer slab edge (x=+-21, z=+-9) & shaft edge (x=+-7, +-13; z=+-3) is an odd integer (2k+1).
	# On our 2x2 panel texture, uv_scale=(0.25, 1/3, 0.25) + uv_offset=(0.25, 0, 0.25) makes every
	# horizontal slab panel EXACTLY 2.0m x 2.0m and every vertical wall course EXACTLY 2.0m x 1.5m
	# with ZERO cut panels on any slab edge, shaft edge, or storey line!
	var key := "brutalist_%s_%s_%.2f_%s" % [tint.to_html(false), str(uv_scale), normal_strength, str(world_locked)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	_build_brutalist_concrete_maps()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.albedo_texture = _tex_cache["tex_brutalist_albedo"]
	mat.normal_enabled = true
	mat.normal_texture = _tex_cache["tex_brutalist_normal"]
	mat.normal_scale = normal_strength
	mat.roughness = 0.87
	mat.metallic = 0.0
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = world_locked
	mat.uv1_scale = uv_scale
	if world_locked:
		mat.uv1_offset = Vector3(0.25, 0.0, 0.25)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = mat
	return mat


static func ashlar_stone_material(tint := Color(0.84, 0.825, 0.795), uv_scale := Vector3(0.25, 1.0 / 3.0, 0.25)) -> StandardMaterial3D:
	return brutalist_concrete_material(tint, uv_scale, 0.26, true)


static func floor_tile_material(grammar: String, uv_scale := Vector3(0.45, 0.45, 0.45)) -> StandardMaterial3D:
	var key := "floor_%s_%s" % [grammar, str(uv_scale)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var tex: ImageTexture
	match grammar:
		"CHEVRON_LODGE":
			tex = _make_texture("tex_chevron_lodge", 256, 256, func(img: Image, w: int, h: int) -> void:
				var dark := Color(0.06, 0.055, 0.055)
				var warm := Color(0.84, 0.62, 0.39)
				for y in range(h):
					for x in range(w):
						var u := float(x) / float(w)
						var v := float(y) / float(h)
						var zig := absf(fposmod(u * 2.0, 2.0) - 1.0)
						var band := fposmod(v * 4.0 + zig * 1.15, 1.0)
						var is_warm := band < 0.48
						var edge := minf(absf(band - 0.48), minf(band, 1.0 - band))
						var c := warm if is_warm else dark
						if edge < 0.025:
							c = c.darkened(0.28)
						img.set_pixel(x, y, c)
			)
		"GIRIH_STAR":
			tex = _make_texture("tex_girih_star", 256, 256, func(img: Image, w: int, h: int) -> void:
				var base := Color(0.14, 0.16, 0.17)
				var stone := Color(0.68, 0.66, 0.61)
				var pink := Color(0.88, 0.28, 0.50)
				for y in range(h):
					for x in range(w):
						var fx := (float(x) / float(w) - 0.5) * 2.0
						var fy := (float(y) / float(h) - 0.5) * 2.0
						var r := sqrt(fx * fx + fy * fy)
						var a := atan2(fy, fx)
						var star := 0.52 + 0.16 * cos(8.0 * a)
						var oct_d := maxf(maxf(absf(fx), absf(fy)), (absf(fx) + absf(fy)) * 0.7071)
						var c := base
						if absf(r - star) < 0.045:
							c = pink
						elif r < star - 0.045:
							c = stone.darkened(0.18)
						elif absf(oct_d - 0.86) < 0.045:
							c = stone
						img.set_pixel(x, y, c)
			)
		"HERRINGBONE_RUN":
			tex = _make_texture("tex_herringbone_run", 256, 256, func(img: Image, w: int, h: int) -> void:
				var c0 := Color(0.24, 0.27, 0.23)
				var c1 := Color(0.46, 0.49, 0.43)
				var c2 := Color(0.72, 0.68, 0.60)
				for y in range(h):
					for x in range(w):
						var gx := x / 16
						var gy := y / 16
						var lx := x % 16
						var ly := y % 16
						var stripe := posmod(gx - gy, 4)
						var c := c2
						var seam := false
						if stripe == 0 or stripe == 1:
							c = c0
							seam = (ly == 0) or (stripe == 0 and lx == 0) or (stripe == 1 and lx == 15)
						else:
							c = c1
							seam = (lx == 0) or (stripe == 2 and ly == 0) or (stripe == 3 and ly == 15)
						if seam:
							c = c.darkened(0.45)
						img.set_pixel(x, y, c)
			)
		_:
			# ASHLAR_CLOISTER: brutalist poured concrete floor slabs with expansion seams
			tex = _make_texture("tex_brutalist_floor", 256, 256, func(img: Image, w: int, h: int) -> void:
				for y in range(h):
					for x in range(w):
						var gx := x % 128
						var gy := y % 128
						var border := gx <= 2 or gy <= 2
						var grain := float((((x * 31) ^ (y * 67)) & 31) - 15) / 420.0
						var shade := (0.44 if ((x / 128 + y / 128) % 2 == 0) else 0.47) + grain
						var c := Color(shade, shade * 0.995, shade * 0.98)
						if border:
							c = Color(0.18, 0.18, 0.18)
						img.set_pixel(x, y, c)
			)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.36 if grammar == "CHEVRON_LODGE" else 0.62
	mat.metallic = 0.05
	mat.uv1_triplanar = true
	mat.uv1_scale = uv_scale
	_mat_cache[key] = mat
	return mat


static func crimson_runner_material() -> StandardMaterial3D:
	var key := "crimson_runner"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var tex := _make_texture("tex_crimson_runner", 256, 256, func(img: Image, w: int, h: int) -> void:
		var deep := Color(0.24, 0.045, 0.055)
		var weave := Color(0.38, 0.085, 0.095)
		var border := Color(0.15, 0.03, 0.035)
		for y in range(h):
			for x in range(w):
				var u := float(x) / float(w)
				var v := float(y) / float(h)
				var fx := fposmod(u * 4.0, 1.0) - 0.5
				var fy := fposmod(v * 4.0, 1.0) - 0.5
				var hex_line := absf(absf(fx) + absf(fy) - 0.34) < 0.055 or absf(absf(fx) - 0.38) < 0.04
				var c := weave if hex_line else deep
				if u < 0.07 or u > 0.93:
					c = border
				img.set_pixel(x, y, c)
	)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.92
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(1.0, 4.0, 1.0)
	_mat_cache[key] = mat
	return mat


static func luminous_coffer_material(warmth := Color(0.95, 0.98, 0.95), energy := 2.6) -> StandardMaterial3D:
	var key := "coffer_%s_%.2f" % [warmth.to_html(false), energy]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var tex := _make_texture("tex_mondrian_coffer", 256, 256, func(img: Image, w: int, h: int) -> void:
		for y in range(h):
			for x in range(w):
				# Subdivided asymmetric luminous skylight panes matching Reference Image 1
				var mullion := (
					x < 7 or x >= w - 7 or y < 7 or y >= h - 7
					or (absi(y - 96) < 4)
					or (absi(y - 178) < 4)
					or (y < 96 and absi(x - 152) < 4)
					or (y >= 96 and y < 178 and absi(x - 104) < 4)
					or (y >= 178 and absi(x - 168) < 4)
				)
				if mullion:
					img.set_pixel(x, y, Color(0.11, 0.13, 0.11, 1.0))
				else:
					var edge_v := minf(float(mini(x, w - x)) / 36.0, 1.0)
					var lum := 0.88 + 0.12 * edge_v
					img.set_pixel(x, y, Color(lum, lum, lum, 1.0))
	)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = warmth
	mat.albedo_texture = tex
	mat.emission_enabled = true
	mat.emission = warmth
	mat.emission_texture = tex
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.25
	_mat_cache[key] = mat
	return mat


static func crimson_velvet_material() -> StandardMaterial3D:
	var key := "crimson_velvet"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.06, 0.09)
	mat.roughness = 0.88
	mat.metallic = 0.02
	mat.emission_enabled = true
	mat.emission = Color(0.28, 0.03, 0.05)
	mat.emission_energy_multiplier = 0.45
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = mat
	return mat


static func scaffold_timber_material() -> StandardMaterial3D:
	var key := "scaffold_timber"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.66, 0.52, 0.34)
	mat.roughness = 0.84
	_mat_cache[key] = mat
	return mat


static func ash_timber_material() -> StandardMaterial3D:
	# Strict pre-F031 desaturated pale-ash monochrome timber (zero warm chroma before Color arrives at F031)
	var key := "ash_timber_mono"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.68, 0.68, 0.67)
	mat.roughness = 0.88
	_mat_cache[key] = mat
	return mat


static func dark_steel_material() -> StandardMaterial3D:
	var key := "dark_steel"
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.14, 0.16, 0.18)
	mat.roughness = 0.42
	mat.metallic = 0.55
	_mat_cache[key] = mat
	return mat


static func ada_pink_glow_material(energy := 2.2) -> StandardMaterial3D:
	var key := "ada_pink_glow_%.2f" % energy
	if _mat_cache.has(key):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.25, 0.54)
	mat.emission_enabled = true
	mat.emission = Color(0.96, 0.25, 0.54)
	mat.emission_energy_multiplier = energy
	mat.roughness = 0.25
	_mat_cache[key] = mat
	return mat


static func reactive_shader_concrete_material() -> ShaderMaterial:
	var key := "reactive_shader_beton_brut"
	if _mat_cache.has(key):
		return _mat_cache[key]
	_build_brutalist_concrete_maps()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D concrete_tex : source_color, repeat_enable;
uniform float pulse_speed = 1.35;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv_tri = (abs(NORMAL.x) > 0.6) ? vec2((wpos.z + 1.0) / 4.0, wpos.y / 3.0) : ((abs(NORMAL.y) > 0.6) ? vec2((wpos.x + 1.0) / 4.0, (wpos.z + 1.0) / 4.0) : vec2((wpos.x + 1.0) / 4.0, wpos.y / 3.0));
	vec3 base = texture(concrete_tex, uv_tri).rgb * vec3(0.84, 0.825, 0.80);
	float w1 = sin(wpos.z * 1.45 - TIME * pulse_speed + sin(wpos.y * 1.8) * 1.1);
	float w2 = cos(wpos.y * 2.15 + wpos.x * 1.2 + TIME * (pulse_speed * 0.72));
	float ridge = smoothstep(0.66, 0.96, abs(w1 * w2));
	float seam = smoothstep(0.82, 0.68, texture(concrete_tex, uv_tri).r);
	vec3 pink = vec3(0.96, 0.24, 0.54);
	vec3 verm = vec3(1.0, 0.26, 0.14);
	vec3 glow_col = mix(pink, verm, 0.5 + 0.5 * sin(wpos.z * 0.55 + TIME));
	ALBEDO = mix(base, glow_col * 0.85, ridge * 0.35);
	EMISSION = glow_col * (ridge * 1.65 + seam * (0.45 + 0.55 * max(0.0, w1)) * 1.15);
	ROUGHNESS = mix(0.88, 0.24, ridge);
	METALLIC = ridge * 0.25;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("concrete_tex", _tex_cache["tex_brutalist_albedo"])
	_mat_cache[key] = sm
	return sm


# ---------------------------------------------------------------------------
# Full-Floor Architectural Pavements (Checker, Sergels Torg Stockholm, Pantheon Rome)
# ---------------------------------------------------------------------------

static func full_floor_pavement_material(pattern_name: String, world_tile_size := 4.0, explicit_uv := false) -> StandardMaterial3D:
	var key := "pavement_%s_%.2f_%s" % [pattern_name, world_tile_size, str(explicit_uv)]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var tex: ImageTexture
	match pattern_name:
		"CHECKER_1X1":
			tex = _make_texture("tex_pave_checker_1x1", 256, 256, func(img: Image, w: int, h: int) -> void:
				var light := Color(0.80, 0.785, 0.755)
				var dark := Color(0.165, 0.17, 0.18)
				var grout := Color(0.09, 0.095, 0.10)
				for y in range(h):
					for x in range(w):
						var cx := x / 128
						var cy := y / 128
						var lx := x % 128
						var ly := y % 128
						var grain := float((((x * 37) ^ (y * 91)) & 31) - 15) / 520.0
						var is_light := ((cx + cy) % 2) == 0
						var c := light if is_light else dark
						if lx <= 2 or lx >= 125 or ly <= 2 or ly >= 125:
							c = grout
						else:
							c = Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0))
						img.set_pixel(x, y, c)
			)
		"SERGELS_TORG", "SERGELS_CHROMATIC":
			var chromatic := (pattern_name == "SERGELS_CHROMATIC")
			var tkey := "tex_sergels_chroma" if chromatic else "tex_sergels_mono"
			tex = _make_texture(tkey, 512, 512, func(img: Image, w: int, h: int) -> void:
				# Jorgen Kjaergaard's 1967 Stockholm Sergels Torg interlocking rotated super-triangle pavement:
				# Staggered rows of elongated alternating upright/inverted triangles creating bold optical rhythm.
				var pale := Color(0.84, 0.82, 0.78)
				var dark := Color(0.14, 0.145, 0.16)
				var terra := Color(0.76, 0.34, 0.24)
				var slate := Color(0.24, 0.38, 0.49)
				var pink := Color(0.86, 0.24, 0.48)
				var grout := Color(0.08, 0.085, 0.09)
				var rows := 2
				var cols := 2
				var row_h := float(h) / float(rows)
				var col_w := float(w) / float(cols)
				for y in range(h):
					var rf := float(y) / row_h
					var r_idx := int(floor(rf))
					var v := rf - float(r_idx) # 0..1 within row
					var x_shift := 0.5 * col_w if (r_idx % 2 == 1) else 0.0
					for x in range(w):
						var sx := fposmod(float(x) + x_shift, float(w))
						var cf := sx / col_w
						var c_idx := int(floor(cf))
						var u := cf - float(c_idx) # 0..1 within cell
						# Upright triangle inside (u in [0..1], v in [0..1]): apex at (0.5, 0), base at v=1
						var dist_from_center := absf(u - 0.5) * 2.0
						var seam_d := absf(dist_from_center - v)
						var is_upright := dist_from_center < v
						var grain := float((((x * 29) ^ (y * 73)) & 31) - 15) / 560.0
						var c := dark if is_upright else pale
						if chromatic:
							var pat := (r_idx * 3 + c_idx) % 4
							if is_upright:
								c = dark if (pat == 0 or pat == 2) else (slate if pat == 1 else terra)
							else:
								c = pale if (pat != 3) else pink.lerp(pale, 0.25)
						if seam_d < 0.032 or v < 0.022 or v > 0.978:
							c = grout
						else:
							c = Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0))
						img.set_pixel(x, y, c)
			)
		"MORESQUE_EMERALD":
			tex = _make_texture("tex_moresque_emerald", 512, 512, func(img: Image, w: int, h: int) -> void:
				var emerald := Color(0.12, 0.42, 0.34)
				var lapis := Color(0.16, 0.28, 0.50)
				var ivory := Color(0.93, 0.89, 0.78)
				var ochre := Color(0.74, 0.58, 0.32)
				var grout := Color(0.08, 0.10, 0.10)
				for y in range(h):
					var fy := (float(y) / float(h)) * 2.0 - 1.0
					for x in range(w):
						var fx := (float(x) / float(w)) * 2.0 - 1.0
						var ax := absf(fx)
						var ay := absf(fy)
						var star1 := maxf(ax, ay)
						var star2 := (ax + ay) * 0.7071
						var star := minf(star1, star2)
						var c := lapis if ((int(x >= w / 2) ^ int(y >= h / 2)) == 0) else emerald
						if star < 0.52:
							c = ivory
						if star < 0.26:
							c = ochre
						if absf(star - 0.52) < 0.03 or absf(star - 0.26) < 0.025 or star1 > 0.96:
							c = grout
						img.set_pixel(x, y, c)
			)
		"CLOISTER_MOSS_CRIMSON":
			tex = _make_texture("tex_cloister_moss", 512, 512, func(img: Image, w: int, h: int) -> void:
				var moss := Color(0.24, 0.30, 0.195)
				var dark_moss := Color(0.15, 0.20, 0.135)
				var velvet := Color(0.36, 0.11, 0.11)
				var lime := Color(0.74, 0.77, 0.65)
				var grout := Color(0.07, 0.09, 0.065)
				for y in range(h):
					var row := y / 128
					var ly := y % 128
					var shift := 128 if (row % 2 == 1) else 0
					for x in range(w):
						var sx := (x + shift) % w
						var col := sx / 256
						var lx := sx % 256
						var grain := float((((x * 37) ^ (y * 83)) & 31) - 15) / 520.0
						var c := moss if ((row + col) % 2 == 0) else dark_moss
						if absf(float(x) / float(w) - 0.5) < 0.18:
							c = velvet
						elif absf(float(x) / float(w) - 0.5) < 0.205:
							c = lime
						if lx <= 3 or ly <= 3:
							c = grout
						else:
							c = Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0))
						img.set_pixel(x, y, c)
			)
		"CHEVRON_LODGE_AMBER":
			tex = _make_texture("tex_chevron_lodge_amber", 512, 512, func(img: Image, w: int, h: int) -> void:
				var obsidian := Color(0.08, 0.075, 0.07)
				var amber := Color(0.78, 0.45, 0.18)
				var highlight := Color(0.92, 0.68, 0.36)
				var grout := Color(0.04, 0.038, 0.035)
				for y in range(h):
					var fy := float(y) / float(h)
					for x in range(w):
						var fx := float(x) / float(w)
						var zig := absf(fposmod(fx * 2.0, 1.0) - 0.5) * 2.0
						var band := fposmod(fy * 4.0 + zig * 0.5, 1.0)
						var grain := float((((x * 31) ^ (y * 71)) & 31) - 15) / 560.0
						var c := amber if band < 0.48 else obsidian
						if absf(band - 0.03) < 0.02:
							c = highlight
						if absf(band) < 0.018 or absf(band - 0.48) < 0.018:
							c = grout
						else:
							c = Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0))
						img.set_pixel(x, y, c)
			)
		"PANTHEON_ROME", "PANTHEON_CHROMATIC":
			# Alternating grand square bays: (A) Square + Inscribed Circular Medallion vs (B) Square + Concentric Inset Square & Rotated Diamond!
			var chromatic := (pattern_name == "PANTHEON_CHROMATIC")
			var tkey := "tex_pantheon_chroma" if chromatic else "tex_pantheon_rome"
			tex = _make_texture(tkey, 512, 512, func(img: Image, w: int, h: int) -> void:
				var frame_conc := Color(0.56, 0.545, 0.52)
				var travertine := Color(0.83, 0.80, 0.74)
				var porphyry := Color(0.46, 0.16, 0.20)
				var giallo := Color(0.79, 0.60, 0.31)
				var granite := Color(0.24, 0.25, 0.27)
				var cobalt := Color(0.22, 0.37, 0.52)
				var ada_pink := Color(0.88, 0.25, 0.50)
				var grout := Color(0.11, 0.11, 0.115)
				var half := w / 2
				for y in range(h):
					var by := y / half
					var ly := (float(y % half) / float(half)) * 2.0 - 1.0 # -1..1
					for x in range(w):
						var bx := x / half
						var lx := (float(x % half) / float(half)) * 2.0 - 1.0 # -1..1
						var ax := absf(lx)
						var ay := absf(ly)
						var cheb := maxf(ax, ay)
						var rad := sqrt(lx * lx + ly * ly)
						var manh := ax + ay
						var grain := float((((x * 41) ^ (y * 83)) & 31) - 15) / 540.0
						var is_circle_bay := ((bx + by) % 2) == 0
						var c := frame_conc
						var is_seam := false
						if cheb > 0.96:
							is_seam = true
						elif cheb > 0.80:
							# Wide brutalist concrete / travertine architectural framing border
							c = frame_conc
							if absf(cheb - 0.80) < 0.022:
								is_seam = true
						elif is_circle_bay:
							# Grand square slab with inscribed circular medallion (Pantheon Bay A)
							c = giallo if chromatic else travertine
							if absf(rad - 0.58) < 0.032:
								c = ada_pink if chromatic else granite
							elif rad < 0.58:
								c = porphyry if not chromatic else Color(0.78, 0.26, 0.18)
								if absf(rad - 0.16) < 0.025:
									c = travertine
						else:
							# Concentric square + 45-deg rotated diamond inlay (Pantheon Bay B)
							c = cobalt if chromatic else granite
							if absf(cheb - 0.54) < 0.026:
								c = travertine
							elif cheb < 0.54:
								c = travertine if chromatic else giallo
								if absf(manh - 0.46) < 0.03:
									c = ada_pink if chromatic else porphyry
								elif manh < 0.46:
									c = granite if not chromatic else porphyry
						if is_seam:
							c = grout
						else:
							c = Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0))
						img.set_pixel(x, y, c)
			)
		_:
			# Dynamic synthesis for ANY custom palette authored in pattern_presets.json or user://custom_pattern_presets.json!
			var pcols := palette_colors(pattern_name)
			tex = _make_texture("tex_custom_" + pattern_name, 512, 512, func(img: Image, w: int, h: int) -> void:
				var c_grout: Color = pcols["grout"]
				var c_base: Color = pcols["base"]
				var c_a: Color = pcols["wing_a"]
				var c_b: Color = pcols["wing_b"]
				var c_ptr: Color = pcols["pointer"]
				var c_sub: Color = pcols["chevron2"]
				for y in range(h):
					var fy := (float(y) / float(h)) * 2.0 - 1.0
					for x in range(w):
						var fx := (float(x) / float(w)) * 2.0 - 1.0
						var ax := absf(fx)
						var ay := absf(fy)
						var d := ax + ay
						var c := c_a if (int(x >= w / 2) ^ int(y >= h / 2)) == 0 else c_b
						if d < 0.72:
							c = c_ptr if d > 0.36 else c_sub
						if maxf(ax, ay) > 0.94 or absf(d - 0.72) < 0.03 or absf(d - 0.36) < 0.025:
							c = c_grout
						elif maxf(ax, ay) > 0.86:
							c = c_base
						img.set_pixel(x, y, c)
			)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.48
	mat.metallic = 0.04
	if explicit_uv:
		mat.uv1_triplanar = false
		mat.uv1_world_triplanar = false
		mat.uv1_scale = Vector3.ONE
	else:
		var inv := 1.0 / maxf(0.5, world_tile_size)
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
		mat.uv1_scale = Vector3(inv, inv, inv)
		mat.uv1_offset = Vector3(0.25, 0.0, 0.25)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_cache[key] = mat
	return mat


static func full_floor_pavement_texture(pattern_name: String) -> ImageTexture:
	var mat := full_floor_pavement_material(pattern_name, 4.0, true)
	return mat.albedo_texture as ImageTexture


static func full_floor_pavement_material_for_bay(state: Dictionary, fallback_grammar: String = "CHEVRON_LODGE") -> StandardMaterial3D:
	var pat := str(state.get("full_floor_pattern", ""))
	if pat.is_empty() or not (pat in FULL_FLOOR_PATTERNS):
		return floor_tile_material(fallback_grammar)
	var period_m := float(state.get("full_floor_period_m", 4.0))
	if not (period_m == 2.0 or period_m == 4.0):
		period_m = 4.0
	var rot90 := bool(state.get("full_floor_rotated_90", false))
	var key := "bay_inherited_%s_%.1f_%s" % [pat, period_m, "r90" if rot90 else "r0"]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var base := full_floor_pavement_material(pat, period_m, false)
	var mat := base.duplicate() as StandardMaterial3D
	var inv := 1.0 / maxf(0.5, period_m)
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(inv, inv, inv)
	mat.uv1_offset = Vector3(0.25, 0.0, 0.25) if not rot90 else Vector3(0.75, 0.0, 0.25)
	_mat_cache[key] = mat
	return mat


# --- Unified Editable JSON Pattern Presets & Live Shader Configurator --------

static func _rgb_from(arr: Variant, fallback: Color) -> Color:
	if arr is Array and (arr as Array).size() >= 3:
		return Color(float(arr[0]), float(arr[1]), float(arr[2]))
	return fallback


static func load_pattern_presets(force_reload: bool = false) -> Dictionary:
	if not force_reload and not _presets_cache.is_empty():
		return _presets_cache
	var merged: Dictionary = {"palettes": {}, "accent_schemes": {}, "scene_presets": {}}
	for path in [PATTERN_PRESETS_PATH, CUSTOM_PRESETS_PATH]:
		if not FileAccess.file_exists(path):
			continue
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var d := parsed as Dictionary
		for top_k in d.keys():
			if top_k in ["palettes", "accent_schemes", "scene_presets", "floor_defaults"] and typeof(d[top_k]) == TYPE_DICTIONARY:
				if not merged.has(top_k):
					merged[top_k] = {}
				var dst: Dictionary = merged[top_k]
				for sub_k in (d[top_k] as Dictionary).keys():
					dst[sub_k] = (d[top_k] as Dictionary)[sub_k]
			else:
				merged[top_k] = d[top_k]
	_presets_cache = merged
	if force_reload:
		# Clear cached dynamic custom textures so edits to JSON show up instantly
		for k in _tex_cache.keys():
			if str(k).begins_with("tex_custom_"):
				_tex_cache.erase(k)
		for k in _mat_cache.keys():
			if str(k).begins_with("full_floor_"):
				_mat_cache.erase(k)
	return _presets_cache


static func available_scene_presets() -> Dictionary:
	var presets := load_pattern_presets()
	var sc: Variant = presets.get("scene_presets", {})
	return sc as Dictionary if typeof(sc) == TYPE_DICTIONARY else {}


static func palette_colors(pattern_name: String) -> Dictionary:
	var presets := load_pattern_presets()
	var pals: Dictionary = presets.get("palettes", {})
	var pal: Dictionary = pals.get(pattern_name, pals.get("SERGELS_CHROMATIC", {}))
	return {
		"label": str(pal.get("label", pattern_name)),
		"grout":    _rgb_from(pal.get("grout"),    Color(0.09, 0.095, 0.11)),
		"base":     _rgb_from(pal.get("base"),     Color(0.14, 0.15, 0.175)),
		"wing_a":   _rgb_from(pal.get("wing_a"),   Color(0.18, 0.34, 0.48)),
		"wing_b":   _rgb_from(pal.get("wing_b"),   Color(0.56, 0.24, 0.28)),
		"pointer":  _rgb_from(pal.get("pointer"),  Color(0.90, 0.88, 0.84)),
		"chevron2": _rgb_from(pal.get("chevron2"), Color(0.62, 0.60, 0.57)),
	}


static func accent_colors(accent_name: String) -> Dictionary:
	var presets := load_pattern_presets()
	var accs: Dictionary = presets.get("accent_schemes", {})
	var acc: Dictionary = accs.get(accent_name, accs.get("ADA_PINK_CYAN", {}))
	return {
		"label": str(acc.get("label", accent_name)),
		"glow_a": _rgb_from(acc.get("glow_a"), Color(0.96, 0.24, 0.56)),
		"glow_b": _rgb_from(acc.get("glow_b"), Color(0.24, 0.88, 0.96)),
		"glow_c": _rgb_from(acc.get("glow_c"), Color(1.00, 0.78, 0.28)),
	}


static func state_for_floor(floor_idx: int) -> Dictionary:
	## Resolves the effective pattern & 3D envelope configuration for a specific floor:
	##   - In "LOCK_ALL_FLOORS" scope: returns the single global live state across every floor.
	##   - In "PER_FLOOR" scope (default): merges pattern_presets.json `floor_defaults[floor]`
	##     plus any user-tweaked `floor_overrides[floor]` cleanly on top of base state!
	var st := load_state().duplicate(true)
	var scope := str(st.get("pattern_scope", "PER_FLOOR"))
	if scope == "LOCK_ALL_FLOORS":
		return st
	var presets := load_pattern_presets()
	var fdefs: Variant = presets.get("floor_defaults", {})
	var scs: Dictionary = available_scene_presets()
	var fkey := str(floor_idx)
	if typeof(fdefs) == TYPE_DICTIONARY and (fdefs as Dictionary).has(fkey):
		var mood_key := str((fdefs as Dictionary)[fkey])
		if scs.has(mood_key):
			var cfg: Dictionary = scs[mood_key]
			for k in ["synthesis_mode", "full_floor_pattern", "pattern_accent_scheme", "ceiling_frame_style", "arch_portals_enabled", "curtains_enabled", "pattern_scale_m", "pattern_nested_depth", "pattern_glow_intensity"]:
				if cfg.has(k):
					st[k] = cfg[k]
	var ovs: Variant = st.get("floor_overrides", {})
	if typeof(ovs) == TYPE_DICTIONARY and (ovs as Dictionary).has(fkey):
		var ov: Variant = (ovs as Dictionary)[fkey]
		if typeof(ov) == TYPE_DICTIONARY:
			for k in (ov as Dictionary).keys():
				st[k] = (ov as Dictionary)[k]
	return st


static func set_pattern_scope(scope: String, tree: SceneTree = null) -> Dictionary:
	var norm := "LOCK_ALL_FLOORS" if scope == "LOCK_ALL_FLOORS" else "PER_FLOOR"
	var st := load_state()
	st["pattern_scope"] = norm
	save_state(st)
	if tree != null:
		broadcast_pattern_config_changed(tree, st, -1)
	return st


static func reset_floor_overrides(tree: SceneTree = null) -> Dictionary:
	var st := load_state()
	st["pattern_scope"] = "PER_FLOOR"
	st["floor_overrides"] = {}
	save_state(st)
	if tree != null:
		broadcast_pattern_config_changed(tree, st, -1)
	return st


static func record_pattern_patch(floor_idx: int, patch: Dictionary, tree: SceneTree = null) -> Dictionary:
	var st := load_state()
	var scope := str(st.get("pattern_scope", "PER_FLOOR"))
	if scope == "PER_FLOOR" and floor_idx >= 0:
		if not st.has("floor_overrides") or typeof(st["floor_overrides"]) != TYPE_DICTIONARY:
			st["floor_overrides"] = {}
		var ovs: Dictionary = st["floor_overrides"]
		var fkey := str(floor_idx)
		var cur_ov: Dictionary = (ovs.get(fkey, {}) as Dictionary).duplicate(true)
		for k in patch.keys():
			cur_ov[k] = patch[k]
			st[k] = patch[k]
		ovs[fkey] = cur_ov
		st["floor_overrides"] = ovs
		st["last_updated_floor"] = floor_idx
		save_state(st)
		if tree != null:
			broadcast_pattern_config_changed(tree, state_for_floor(floor_idx), floor_idx)
		return state_for_floor(floor_idx)
	st = record_floor_visit(floor_idx, patch)
	if tree != null:
		broadcast_pattern_config_changed(tree, st, -1)
	return st


static func apply_scene_preset(floor_idx: int, preset_key: String, tree: SceneTree = null) -> Dictionary:
	var sc := available_scene_presets()
	if not sc.has(preset_key):
		return state_for_floor(floor_idx)
	var cfg: Dictionary = sc[preset_key]
	var patch := {}
	for k in ["synthesis_mode", "full_floor_pattern", "pattern_accent_scheme", "ceiling_frame_style", "arch_portals_enabled", "curtains_enabled", "pattern_scale_m", "pattern_nested_depth", "pattern_glow_intensity"]:
		if cfg.has(k):
			patch[k] = cfg[k]
	return record_pattern_patch(floor_idx, patch, tree)


static func save_custom_scene_preset(preset_key: String, state: Dictionary = {}, label_text: String = "") -> Dictionary:
	var st := load_state() if state.is_empty() else state
	var key := preset_key.strip_edges().to_upper().replace(" ", "_")
	if key.is_empty():
		key = "CUSTOM_%02d" % (available_scene_presets().size() + 1)
	var custom_doc := {"schema": "ada.tower-pattern-presets/2", "palettes": {}, "accent_schemes": {}, "scene_presets": {}}
	if FileAccess.file_exists(CUSTOM_PRESETS_PATH):
		var rf := FileAccess.open(CUSTOM_PRESETS_PATH, FileAccess.READ)
		if rf != null:
			var parsed: Variant = JSON.parse_string(rf.get_as_text())
			rf.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				custom_doc = parsed as Dictionary
	if not custom_doc.has("scene_presets") or typeof(custom_doc["scene_presets"]) != TYPE_DICTIONARY:
		custom_doc["scene_presets"] = {}
	var entry := {
		"label": label_text if not label_text.is_empty() else ("%s (%s)" % [str(st.get("full_floor_pattern", "CUSTOM")).left(10), str(st.get("ceiling_frame_style", "")).left(8)]),
		"synthesis_mode": str(st.get("synthesis_mode", "UNIFIED_SHTUKA")),
		"full_floor_pattern": str(st.get("full_floor_pattern", "SERGELS_CHROMATIC")),
		"pattern_accent_scheme": str(st.get("pattern_accent_scheme", "ADA_PINK_CYAN")),
		"ceiling_frame_style": str(st.get("ceiling_frame_style", "MONDRIAN_SKYLIGHT_FRAMES")),
		"arch_portals_enabled": bool(st.get("arch_portals_enabled", true)),
		"curtains_enabled": bool(st.get("curtains_enabled", true)),
		"pattern_scale_m": float(st.get("pattern_scale_m", 2.0)),
		"pattern_nested_depth": float(st.get("pattern_nested_depth", 0.65)),
		"pattern_glow_intensity": float(st.get("pattern_glow_intensity", 1.0)),
	}
	(custom_doc["scene_presets"] as Dictionary)[key] = entry
	var wf := FileAccess.open(CUSTOM_PRESETS_PATH, FileAccess.WRITE)
	if wf != null:
		wf.store_string(JSON.stringify(custom_doc, "  ") + "\n")
		wf.close()
	load_pattern_presets(true)
	return {"key": key, "path": CUSTOM_PRESETS_PATH, "entry": entry}


static func broadcast_pattern_config_changed(tree: SceneTree, state: Dictionary = {}, target_floor: int = -1) -> int:
	if tree == null:
		return 0
	var base_st := load_state() if state.is_empty() else state
	var count := 0
	for n in tree.get_nodes_in_group("tower_pattern_studio_listeners"):
		if not is_instance_valid(n) or not n.has_method("_on_tower_pattern_config_changed"):
			continue
		var n_floor: Variant = n.get("_floor_index")
		if target_floor >= 0 and n_floor != null and int(n_floor) != target_floor:
			continue
		var eff_st := state_for_floor(int(n_floor)) if (target_floor < 0 and n_floor != null) else base_st
		n.call("_on_tower_pattern_config_changed", eff_st)
		count += 1
	return count


static func available_pattern_names() -> Array[String]:
	var presets := load_pattern_presets()
	var pals: Dictionary = presets.get("palettes", {})
	if pals.is_empty():
		var out: Array[String] = []
		for p in FULL_FLOOR_PATTERNS:
			out.append(str(p))
		return out
	var names: Array[String] = []
	for k in pals.keys():
		names.append(str(k))
	return names


static func available_accent_schemes() -> Array[String]:
	var presets := load_pattern_presets()
	var acc: Dictionary = presets.get("accent_schemes", {})
	if acc.is_empty():
		var out: Array[String] = []
		for a in ACCENT_SCHEMES:
			out.append(str(a))
		return out
	var names: Array[String] = []
	for k in acc.keys():
		names.append(str(k))
	return names


static func apply_pattern_config_to_shader(mat: ShaderMaterial, state: Dictionary) -> void:
	## Single source of truth pushing pattern_presets.json + live Ledger pattern knobs
	## (palette, accent scheme, scale_m, nested_mix, glow_gain) onto ANY frameless floor shader!
	if mat == null:
		return
	var presets := load_pattern_presets()
	var pals: Dictionary = presets.get("palettes", {})
	var accs: Dictionary = presets.get("accent_schemes", {})

	var pat_key := str(state.get("full_floor_pattern", "SERGELS_CHROMATIC"))
	var pal: Dictionary = pals.get(pat_key, pals.get("SERGELS_CHROMATIC", {}))
	var acc_key := str(state.get("pattern_accent_scheme", "ADA_PINK_CYAN"))
	var acc: Dictionary = accs.get(acc_key, accs.get("ADA_PINK_CYAN", {}))

	mat.set_shader_parameter("col_grout",    _rgb_from(pal.get("grout"),    Color(0.09, 0.095, 0.11)))
	mat.set_shader_parameter("col_base",     _rgb_from(pal.get("base"),     Color(0.14, 0.15, 0.175)))
	mat.set_shader_parameter("col_wing_a",   _rgb_from(pal.get("wing_a"),   Color(0.18, 0.34, 0.48)))
	mat.set_shader_parameter("col_wing_b",   _rgb_from(pal.get("wing_b"),   Color(0.56, 0.24, 0.28)))
	mat.set_shader_parameter("col_pointer",  _rgb_from(pal.get("pointer"),  Color(0.90, 0.88, 0.84)))
	mat.set_shader_parameter("col_chevron2", _rgb_from(pal.get("chevron2"), Color(0.62, 0.60, 0.57)))

	var ga := _rgb_from(acc.get("glow_a"), Color(0.96, 0.24, 0.56))
	var gb := _rgb_from(acc.get("glow_b"), Color(0.24, 0.88, 0.96))
	var gc := _rgb_from(acc.get("glow_c"), Color(1.00, 0.78, 0.28))
	mat.set_shader_parameter("col_glow_a",  ga)
	mat.set_shader_parameter("col_glow_b",  gb)
	mat.set_shader_parameter("col_glow_c",  gc)
	mat.set_shader_parameter("col_crest",   ga)
	mat.set_shader_parameter("col_trough",  gb)
	mat.set_shader_parameter("col_chladni", gc)

	var scale_m := clampf(float(state.get("pattern_scale_m", 2.0)), 0.75, 4.5)
	var nested_mix := clampf(float(state.get("pattern_nested_depth", 0.65)), 0.0, 1.0)
	var glow_gain := clampf(float(state.get("pattern_glow_intensity", 1.0)), 0.0, 2.0)
	mat.set_shader_parameter("tile_size", scale_m)
	mat.set_shader_parameter("nested_mix", nested_mix)
	mat.set_shader_parameter("glow_gain", glow_gain)


static func cycle_next_value(current: Variant, choices: Array) -> Variant:
	if choices.is_empty():
		return current
	var idx := -1
	for i in range(choices.size()):
		if str(choices[i]) == str(current):
			idx = i
			break
		if typeof(choices[i]) == TYPE_FLOAT and typeof(current) in [TYPE_FLOAT, TYPE_INT] and absf(float(choices[i]) - float(current)) < 0.05:
			idx = i
			break
	return choices[(idx + 1) % choices.size()]
