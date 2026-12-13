extends Node3D
## Modular Tower Continuum Director — Interactive & Filmable Exhibition Stage.
##
## Hosts:
##   - Architectural dark-slate studio + plinth + 6 Albers/Bauhaus chromatic witness columns
##   - Live Pre-F031 Vulkan ChromaGateEffect on Camera3D (black/gray/off-white + Ada pink & crimson)
##   - Act I (F000-F012 Primitives) active module (ready to mount Acts II, III, IV seamlessly)
##   - Live 4-Act Branching Knowledge Tree HUD (CanvasLayer layer 100)
##
## Controls (interactive mode):
##   SPACE / RIGHT : next transition stage
##   LEFT          : previous transition stage
##   P             : play / pause automatic progression
##   F             : toggle Pre-F031 Chroma Gate preview (for live inspection)

const StateScript := preload("res://commons/artifacts/tower_continuum/continuum_state.gd")
const Act1Script := preload("res://commons/artifacts/tower_continuum/act1_primitives.gd")
const ChromaGateScript := preload("res://commons/void/chroma_gate_effect.gd")

@export var autoplay: bool = true
@export var stage_duration_sec: float = 3.2
@export var record_mode: bool = false  # When true, caller drives apply_stage() frame-by-frame

var state: RefCounted
var act1: Node3D
var camera: Camera3D
var chroma_gate: Node
var hud_layer: CanvasLayer
var hud_canvas: Control

var current_stage: int = 0
var local_t: float = 0.0
var _filter_override: bool = false
var _base_cam_pos := Vector3(0.24, 1.56, 2.42)
var _base_cam_look := Vector3(-0.30, 1.24, 0.0)


func _ready() -> void:
	state = StateScript.new()
	_build_environment_and_lights()
	_build_studio_and_albers_columns()
	_build_camera_and_filter()

	act1 = Act1Script.new()
	act1.name = "Act1Primitives"
	act1.position = Vector3(0.0, 1.26, 0.0)
	add_child(act1)

	_build_hud()
	apply_stage(0, 0.0)


func _build_environment_and_lights() -> void:
	var we := WorldEnvironment.new()
	we.name = "StudioEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.058, 0.068)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.78, 0.82)
	env.ambient_light_energy = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.94
	we.environment = env
	add_child(we)

	# Key directional light (sculptural gallery spot from upper front-right for crisp architectural relief)
	var key := DirectionalLight3D.new()
	key.name = "KeyLight"
	key.light_color = Color(1.0, 0.98, 0.95)
	key.light_energy = 1.12
	key.shadow_enabled = true
	key.shadow_bias = 0.03
	key.rotation_degrees = Vector3(-34.0, 38.0, 0.0)
	add_child(key)

	# Cool architectural rim light from back-left to separate silhouettes cleanly
	var rim := DirectionalLight3D.new()
	rim.name = "RimLight"
	rim.light_color = Color(0.84, 0.88, 0.98)
	rim.light_energy = 0.58
	rim.shadow_enabled = false
	rim.rotation_degrees = Vector3(-24.0, -138.0, 0.0)
	add_child(rim)

	# Subtle upward fill near plinth so undersides remain legible without washing out concrete relief
	var bounce := OmniLight3D.new()
	bounce.name = "PlinthBounce"
	bounce.position = Vector3(-0.35, 0.92, 1.35)
	bounce.light_color = Color(0.95, 0.94, 0.92)
	bounce.light_energy = 0.28
	bounce.omni_range = 4.5
	add_child(bounce)


func _pbr(col: Color, rough: float = 0.65, metal: float = 0.12, emis: Color = Color.BLACK, emis_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emis_e > 0.0:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = emis_e
	return m


func _make_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, node_name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if node_name != "":
		mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


func _build_studio_and_albers_columns() -> void:
	var studio := Node3D.new()
	studio.name = "ExhibitionStudio"
	add_child(studio)

	var m_floor := _pbr(Color(0.085, 0.088, 0.102), 0.78, 0.08)
	var m_wall := _pbr(Color(0.068, 0.072, 0.084), 0.88, 0.04)
	var m_plinth := _pbr(Color(0.135, 0.140, 0.158), 0.60, 0.18)
	var m_plinth_top := _pbr(Color(0.175, 0.180, 0.198), 0.48, 0.22)
	var m_trim := _pbr(Color(0.76, 0.76, 0.78), 0.36, 0.45)

	# Architectural floor & rear cyclorama wall
	_make_box(studio, Vector3(0.0, -0.05, 0.0), Vector3(14.0, 0.10, 12.0), m_floor, "StudioFloor")
	_make_box(studio, Vector3(0.0, 2.40, -3.20), Vector3(14.0, 5.20, 0.14), m_wall, "RearWall")

	# Subtle floor calibration crosshairs
	var m_grid := _pbr(Color(0.20, 0.21, 0.24), 0.75, 0.10)
	for gx in [-1.5, -0.75, 0.0, 0.75, 1.5]:
		_make_box(studio, Vector3(gx, 0.002, -0.6), Vector3(0.008, 0.004, 4.8), m_grid)
	for gz in [-2.2, -1.4, -0.6, 0.2, 1.0]:
		_make_box(studio, Vector3(0.0, 0.002, gz), Vector3(5.6, 0.004, 0.008), m_grid)

	# Sculptural 2-tier plinth (top sits cleanly at y = 0.62, leaving Specimen at y = 1.26 unobstructed)
	_make_box(studio, Vector3(0.0, 0.06, 0.0), Vector3(1.95, 0.12, 1.55), m_plinth, "PlinthBase")
	_make_box(studio, Vector3(0.0, 0.36, 0.0), Vector3(1.36, 0.48, 1.12), m_plinth, "PlinthBlock")
	_make_box(studio, Vector3(0.0, 0.61, 0.0), Vector3(1.40, 0.025, 1.16), m_plinth_top, "PlinthTop")
	_make_box(studio, Vector3(0.0, 0.624, 0.576), Vector3(1.40, 0.008, 0.010), m_trim, "PlinthFrontTrim")

	# Clean matte dark charcoal specimen alcove directly behind the plinth so white/pink forms NEVER fight stripes
	var m_alcove := _pbr(Color(0.052, 0.055, 0.064), 0.94, 0.02)
	_make_box(studio, Vector3(0.0, 1.48, -2.55), Vector3(1.92, 3.00, 0.14), m_alcove, "SpecimenAlcove")
	_make_box(studio, Vector3(0.0, 0.05, -2.47), Vector3(1.96, 0.10, 0.16), m_plinth, "AlcoveBase")

	# 6 Albers / Bauhaus Chromatic Witness Pilasters flanking left & right of the specimen alcove:
	# Quiet architectural colour panels — zero zebra interference behind the foreground object!
	# Under Pre-F031 ChromaGateEffect (amount=1.0), cobalt/ochre/emerald/cyan hold to calm concrete gray
	# while Ada Pink & Crimson glow softly at the studio flank; at F031 all 6 bloom in full colour!
	var albers_specs: Array[Dictionary] = [
		{"name": "Cobalt",  "x": -1.58, "z": -2.52, "col": Color(0.08, 0.24, 0.64), "emis": 0.03},
		{"name": "Ochre",   "x": -1.32, "z": -2.52, "col": Color(0.56, 0.44, 0.08), "emis": 0.02},
		{"name": "Emerald", "x": -1.06, "z": -2.52, "col": Color(0.08, 0.42, 0.22), "emis": 0.03},
		{"name": "AdaPink", "x":  1.08, "z": -2.52, "col": Color(0.76, 0.18, 0.42), "emis": 0.12},
		{"name": "Crimson", "x":  1.34, "z": -2.52, "col": Color(0.70, 0.10, 0.16), "emis": 0.12},
		{"name": "Cyan",    "x":  1.60, "z": -2.52, "col": Color(0.06, 0.44, 0.54), "emis": 0.03},
	]
	for spec in albers_specs:
		var c: Color = spec["col"]
		var mat := _pbr(c, 0.76, 0.04, c, float(spec["emis"]))
		_make_box(studio, Vector3(float(spec["x"]), 1.38, float(spec["z"])), Vector3(0.16, 2.76, 0.12), mat, "Albers_" + String(spec["name"]))
		_make_box(studio, Vector3(float(spec["x"]), 0.04, float(spec["z"])), Vector3(0.22, 0.08, 0.18), m_plinth)


func _build_camera_and_filter() -> void:
	camera = Camera3D.new()
	camera.name = "ExhibitionCamera"
	camera.fov = 38.0
	camera.near = 0.05
	camera.far = 60.0
	camera.current = true
	add_child(camera)
	camera.look_at_from_position(_base_cam_pos, _base_cam_look, Vector3.UP)

	chroma_gate = ChromaGateScript.new()
	chroma_gate.name = "ChromaGateEffect"
	add_child(chroma_gate)
	chroma_gate.configure(camera)
	chroma_gate.set_monochrome(true)


func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "TowerContinuumHUD"
	hud_layer.layer = 100
	add_child(hud_layer)

	hud_canvas = _TreeHudControl.new()
	hud_canvas.name = "KnowledgeTreeCanvas"
	hud_canvas.director = self
	hud_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud_canvas)


func get_stage_count() -> int:
	return Act1Script.STAGES.size()


func get_stage_meta(idx: int) -> Dictionary:
	var clamped := clampi(idx, 0, Act1Script.STAGES.size() - 1)
	return Act1Script.STAGES[clamped]


func apply_stage(stage_idx: int, t: float) -> void:
	current_stage = clampi(stage_idx, 0, get_stage_count() - 1)
	local_t = clampf(t, 0.0, 1.0)
	state.frame_counter += 1

	act1.render_stage(current_stage, local_t, state)

	# Sync live Vulkan Pre-F031 Chroma Gate filter
	if chroma_gate != null:
		var amt: float = 0.0 if _filter_override else float(state.chroma_filter_amount)
		chroma_gate.set_amount(amt)

	# Gentle architectural camera choreography (never blocks HUD; shows 3D depth on every stage!)
	var global_u := (float(current_stage) + local_t) / float(get_stage_count())
	var yaw := deg_to_rad(lerpf(-10.0, 12.0, 0.5 + 0.5 * sin(global_u * TAU * 1.5)))
	var pitch_y := 1.54 + 0.09 * sin(global_u * TAU * 2.0)
	var dist := 2.42
	# Pull slightly closer on Stage 0-1 (small spheres) and slightly wider on Stage 8 (Melencolia composition)
	if current_stage <= 1:
		dist = 2.26
	elif current_stage == 8:
		dist = 2.60
		pitch_y = 1.62
	var cam_pos := Vector3(
		_base_cam_look.x + sin(yaw) * dist + 0.50,
		pitch_y,
		cos(yaw) * dist
	)
	camera.look_at_from_position(cam_pos, _base_cam_look, Vector3.UP)

	if hud_canvas != null:
		hud_canvas.queue_redraw()


func _process(delta: float) -> void:
	if record_mode or not autoplay:
		return
	local_t += delta / maxf(0.25, stage_duration_sec)
	if local_t >= 1.0:
		local_t -= 1.0
		current_stage = (current_stage + 1) % get_stage_count()
	apply_stage(current_stage, local_t)


func _unhandled_input(event: InputEvent) -> void:
	if record_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE, KEY_RIGHT:
				apply_stage((current_stage + 1) % get_stage_count(), 0.0)
			KEY_LEFT:
				apply_stage((current_stage - 1 + get_stage_count()) % get_stage_count(), 0.0)
			KEY_P:
				autoplay = not autoplay
			KEY_F:
				_filter_override = not _filter_override
				apply_stage(current_stage, local_t)


# ==============================================================================
# CUSTOM VECTOR HUD: Live 4-Act Branching Knowledge Tree + Exhibition Banner
# ==============================================================================
class _TreeHudControl extends Control:
	var director: Node3D

	const COL_BG := Color(0.055, 0.058, 0.074, 0.88)
	const COL_BORDER := Color(0.26, 0.28, 0.34, 0.85)
	const COL_TEXT := Color(0.95, 0.94, 0.91, 1.0)
	const COL_MUTED := Color(0.64, 0.66, 0.72, 0.92)
	const COL_DIM := Color(0.42, 0.44, 0.50, 0.78)
	const COL_PINK := Color(0.96, 0.28, 0.55, 1.0)
	const COL_PINK_SOFT := Color(0.96, 0.28, 0.55, 0.28)
	const COL_CRIMSON := Color(0.92, 0.16, 0.24, 1.0)

	const BRANCH_NOTES: Array[String] = [
		"given",
		"ghost · solid",
		"tolerance r",
		"tape 0.84m",
		"beads · ribbon",
		"normal + face",
		"tetra · cube",
		"4 -> 32 flutes",
		"arch · Act II",
	]

	func _draw() -> void:
		if director == null:
			return
		var sz := get_viewport_rect().size
		var font: Font = ThemeDB.fallback_font
		var st_idx: int = director.current_stage
		var lt: float = director.local_t
		var count: int = director.get_stage_count()
		var meta: Dictionary = director.get_stage_meta(st_idx)

		# ------------------------------------------------------------------
		# 1. LEFT PANEL: 4-ACT BRANCHING KNOWLEDGE TREE
		# ------------------------------------------------------------------
		var panel_x := 16.0
		var panel_y := 16.0
		var panel_w := 296.0
		var panel_h := sz.y - 32.0
		var panel_rect := Rect2(panel_x, panel_y, panel_w, panel_h)
		draw_rect(panel_rect, COL_BG, true)
		draw_rect(panel_rect, COL_BORDER, false, 1.2)
		# Top Ada-pink accent bar
		draw_rect(Rect2(panel_x, panel_y, panel_w, 3.0), COL_PINK, true)

		draw_string(font, Vector2(panel_x + 14.0, panel_y + 26.0), "TOWER CONTINUUM", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, COL_TEXT)
		draw_string(font, Vector2(panel_x + 14.0, panel_y + 44.0), "ACT I OF IV  ·  PRIMITIVES (F000–F012)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_PINK)
		draw_line(Vector2(panel_x + 14.0, panel_y + 54.0), Vector2(panel_x + panel_w - 14.0, panel_y + 54.0), COL_BORDER, 1.0)

		# Draw Act I spine (9 nodes with animated active edge pulse + side branch stubs)
		var spine_x := panel_x + 30.0
		var top_y := panel_y + 78.0
		var step_y := 48.0

		for i in range(count):
			var ny := top_y + float(i) * step_y
			var stage_info: Dictionary = Act1Script.STAGES[i]
			var is_done := i < st_idx
			var is_cur := i == st_idx

			# Edge connecting previous node -> this node
			if i > 0:
				var py := top_y + float(i - 1) * step_y
				if is_done:
					draw_line(Vector2(spine_x, py + 7.0), Vector2(spine_x, ny - 7.0), COL_PINK, 2.4)
				elif is_cur:
					# Background muted edge + active pink enactment sweep!
					draw_line(Vector2(spine_x, py + 7.0), Vector2(spine_x, ny - 7.0), COL_DIM, 1.6)
					var prog_y := lerpf(py + 7.0, ny - 7.0, clampf(lt, 0.0, 1.0))
					draw_line(Vector2(spine_x, py + 7.0), Vector2(spine_x, prog_y), COL_PINK, 3.0)
					draw_circle(Vector2(spine_x, prog_y), 4.0, COL_CRIMSON)
				else:
					draw_line(Vector2(spine_x, py + 7.0), Vector2(spine_x, ny - 7.0), COL_DIM, 1.2)

			# Subtle highlight strip behind active row
			if is_cur:
				draw_rect(Rect2(panel_x + 8.0, ny - 16.0, panel_w - 16.0, 34.0), COL_PINK_SOFT, true)
				draw_rect(Rect2(panel_x + 8.0, ny - 16.0, 3.0, 34.0), COL_PINK, true)

			# Small branch stub to the right of node showing tower offshoot
			var branch_col := COL_PINK if (is_done or is_cur) else COL_DIM
			draw_line(Vector2(spine_x + 7.0, ny), Vector2(spine_x + 17.0, ny), branch_col, 1.2)

			# Node dot
			if is_cur:
				draw_circle(Vector2(spine_x, ny), 8.5, COL_PINK_SOFT)
				draw_circle(Vector2(spine_x, ny), 5.5, COL_PINK)
				draw_circle(Vector2(spine_x, ny), 2.2, COL_TEXT)
			elif is_done:
				draw_circle(Vector2(spine_x, ny), 4.5, COL_PINK)
			else:
				draw_circle(Vector2(spine_x, ny), 4.2, Color(0.12, 0.13, 0.16, 1.0))
				draw_arc(Vector2(spine_x, ny), 4.2, 0.0, TAU, 16, COL_DIM, 1.2)

			# Labels
			var floor_str := String(stage_info["floor"])
			var node_str := String(stage_info["node"])
			var title_col := COL_TEXT if is_cur else (Color(0.84, 0.84, 0.86, 0.95) if is_done else COL_DIM)
			var fl_col := COL_PINK if (is_cur or is_done) else COL_DIM
			draw_string(font, Vector2(spine_x + 22.0, ny - 1.0), floor_str + "  " + node_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, title_col)
			draw_string(font, Vector2(spine_x + 22.0, ny + 12.0), BRANCH_NOTES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, fl_col if is_cur else COL_MUTED if is_done else COL_DIM)

		# Divider & Upcoming Acts II / III / IV preview (full 214-floor tree arc!)
		var div_y := top_y + float(count - 1) * step_y + 34.0
		draw_line(Vector2(panel_x + 14.0, div_y), Vector2(panel_x + panel_w - 14.0, div_y), COL_BORDER, 1.0)
		draw_string(font, Vector2(panel_x + 14.0, div_y + 18.0), "UPCOMING ACTS  (LOCKED)", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_MUTED)

		var future_acts := [
			["ACT II  · F013–F047", "Transform · Array 4³ · F031 Chroma"],
			["ACT III · F048–F147", "Forces · Waves · Noise · Fractals"],
			["ACT IV  · F148–F210", "Marching Cubes · Non-Euclid · 6D Shtuka"],
		]
		var fy := div_y + 38.0
		for fa in future_acts:
			draw_circle(Vector2(spine_x, fy - 4.0), 3.4, COL_DIM)
			draw_line(Vector2(spine_x, fy - 16.0), Vector2(spine_x, fy - 8.0), COL_DIM, 1.0)
			draw_string(font, Vector2(spine_x + 16.0, fy - 1.0), String(fa[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_MUTED)
			draw_string(font, Vector2(spine_x + 16.0, fy + 12.0), String(fa[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, COL_DIM)
			fy += 36.0

		# ------------------------------------------------------------------
		# 2. TOP-RIGHT EXHIBITION BANNER (Floor, Edge, Technique, Filter)
		# ------------------------------------------------------------------
		var ban_x := panel_x + panel_w + 16.0
		var ban_y := 16.0
		var ban_w := sz.x - ban_x - 16.0
		var ban_h := 102.0
		draw_rect(Rect2(ban_x, ban_y, ban_w, ban_h), COL_BG, true)
		draw_rect(Rect2(ban_x, ban_y, ban_w, ban_h), COL_BORDER, false, 1.2)
		draw_rect(Rect2(ban_x, ban_y, ban_w, 3.0), COL_PINK, true)

		var head_txt := "%s  ·  %s" % [String(meta["floor"]).to_upper(), String(meta["node"]).to_upper()]
		draw_string(font, Vector2(ban_x + 16.0, ban_y + 26.0), head_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COL_TEXT)

		# Live Chroma Gate status pill on top-right
		var filt_active: bool = (director.chroma_gate != null and float(director.chroma_gate.amount) > 0.5)
		var pill_txt := "PRE-F031 CHROMA GATE · ACTIVE" if filt_active else "FULL COLOUR · OPEN"
		var pill_w := 228.0
		var pill_rect := Rect2(ban_x + ban_w - pill_w - 14.0, ban_y + 10.0, pill_w, 24.0)
		draw_rect(pill_rect, Color(0.11, 0.11, 0.14, 0.95), true)
		draw_rect(pill_rect, COL_PINK if filt_active else COL_BORDER, false, 1.2)
		draw_circle(Vector2(pill_rect.position.x + 12.0, pill_rect.position.y + 12.0), 4.0, COL_PINK if filt_active else COL_TEXT)
		draw_string(font, Vector2(pill_rect.position.x + 22.0, pill_rect.position.y + 16.0), pill_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_TEXT)

		# Enacted Edge + Computational Technique + 1-line Description
		draw_string(font, Vector2(ban_x + 16.0, ban_y + 49.0), "ENACTED EDGE:   " + String(meta["edge"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_PINK)
		draw_string(font, Vector2(ban_x + 16.0, ban_y + 69.0), "TECHNIQUE:       " + String(meta["tech"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COL_TEXT)
		draw_string(font, Vector2(ban_x + 16.0, ban_y + 89.0), String(meta["desc"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_MUTED)

		# ------------------------------------------------------------------
		# 3. BOTTOM TIMELINE BAR (9 Segmented Stage Ticks + Stage Counter)
		# ------------------------------------------------------------------
		var bar_x := ban_x
		var bar_w := ban_w
		var bar_y := sz.y - 36.0
		draw_rect(Rect2(bar_x, bar_y, bar_w, 20.0), COL_BG, true)
		draw_rect(Rect2(bar_x, bar_y, bar_w, 20.0), COL_BORDER, false, 1.0)

		var seg_gap := 4.0
		var seg_area_w := bar_w - 220.0
		var seg_w := (seg_area_w - seg_gap * float(count - 1)) / float(count)
		for i in range(count):
			var sx := bar_x + 10.0 + float(i) * (seg_w + seg_gap)
			var sy := bar_y + 7.0
			draw_rect(Rect2(sx, sy, seg_w, 6.0), Color(0.18, 0.19, 0.24, 1.0), true)
			if i < st_idx:
				draw_rect(Rect2(sx, sy, seg_w, 6.0), COL_PINK, true)
			elif i == st_idx:
				draw_rect(Rect2(sx, sy, seg_w * clampf(lt, 0.0, 1.0), 6.0), COL_PINK, true)

		var foot_txt := "STAGE %d / %d  ·  %d%%" % [st_idx + 1, count, int(round(lt * 100.0))]
		draw_string(font, Vector2(bar_x + bar_w - 198.0, bar_y + 14.0), foot_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COL_TEXT)
