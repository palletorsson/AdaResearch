extends CanvasLayer
## Tower-Wide Live Architectural Pattern Studio Drawer (Hotkey: [P] in desktop Void Tower)
##
## Mounted at the tower level (`commons/void/game.gd`), hidden by default (`visible = false`).
## Lets the visitor configure Floor + Ceiling Light Frames + Column Cladding + Accents +
## Scale + Pattern-in-Pattern Nesting + Glow Intensity from ANY floor in real time,
## apply 1-click full-envelope moods from `pattern_presets.json`, hot-reload JSON edits,
## and save unlimited custom presets into `user://custom_pattern_presets.json`.

const Ledger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")

const SYNTHESIS_MODES := [
	["UNIFIED_SHTUKA", "SHTUKA"],
	["SERGELS_FLOW",   "SERGELS"],
	["MORESQUE_STAR",  "GIRIH ★"],
	["VORONOI_WAVE",   "VORONOI"],
]

const CEILING_BTNS := [
	["MONDRIAN_SKYLIGHT_FRAMES", "MONDRIAN"],
	["PANTHEON_STEPPED_COFFERS", "PANTHEON"],
	["SERGELS_TRIANGLE_LOUVERS", "LOUVERS"],
	["OFF",                      "OFF"],
]

var _panel: PanelContainer = null
var _summary_lbl: Label = null
var _feedback_lbl: Label = null
var _mood_grid: GridContainer = null
var _scope_row: HBoxContainer = null
var _palette_grid: GridContainer = null
var _accent_grid: GridContainer = null
var _ceiling_row: HBoxContainer = null
var _arches_row: HBoxContainer = null
var _curtains_row: HBoxContainer = null
var _mode_row: HBoxContainer = null
var _scale_row: HBoxContainer = null
var _nested_row: HBoxContainer = null
var _glow_row: HBoxContainer = null

var _mood_btns: Dictionary = {}
var _scope_btns: Dictionary = {}
var _palette_btns: Dictionary = {}
var _accent_btns: Dictionary = {}
var _ceiling_btns: Dictionary = {}
var _arch_btns: Dictionary = {}
var _curtain_btns: Dictionary = {}
var _mode_btns: Dictionary = {}
var _scale_btns: Dictionary = {}
var _nested_btns: Dictionary = {}
var _glow_btns: Dictionary = {}

var _saved_mouse_mode := Input.MOUSE_MODE_CAPTURED
var _last_broadcast_count := 0


func _ready() -> void:
	layer = 42
	visible = false
	add_to_group("tower_pattern_studio_listeners")
	_build_ui()
	_rebuild_dynamic_preset_grids()
	_refresh_highlights(Ledger.load_state())


func toggle() -> void:
	if visible:
		close()
	else:
		open()


func open() -> void:
	if not visible:
		_saved_mouse_mode = Input.mouse_mode
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_rebuild_dynamic_preset_grids()
	_refresh_highlights(Ledger.load_state())


func close() -> void:
	visible = false
	if _saved_mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _active_floor_index() -> int:
	if get_tree() != null:
		var g := get_tree().get_first_node_in_group("void_game")
		if g != null and "checkpoint" in g:
			return int(g.get("checkpoint"))
	var st := Ledger.load_state()
	return int(st.get("last_updated_floor", 213))


func set_scope(scope: String) -> Dictionary:
	var st := Ledger.set_pattern_scope(scope, get_tree())
	_set_feedback("Scope -> %s" % ("LOCK ALL FLOORS" if scope == "LOCK_ALL_FLOORS" else "PER-FLOOR CURATED"))
	_refresh_highlights(Ledger.state_for_floor(_active_floor_index()))
	return st


func reset_curated_defaults() -> Dictionary:
	var st := Ledger.reset_floor_overrides(get_tree())
	_set_feedback("Restored curated per-floor moods from pattern_presets.json")
	_refresh_highlights(Ledger.state_for_floor(_active_floor_index()))
	return st


func _on_tower_pattern_config_changed(st: Dictionary) -> void:
	_refresh_highlights(st)


# --- Public Actions (used by UI buttons AND verification tests) --------------

func apply_scene_preset(preset_key: String) -> Dictionary:
	var st := Ledger.apply_scene_preset(_active_floor_index(), preset_key, get_tree())
	_last_broadcast_count = get_tree().get_nodes_in_group("tower_pattern_studio_listeners").size() if get_tree() != null else 0
	_set_feedback("Applied mood: %s (live sync across tower)" % preset_key)
	_refresh_highlights(st)
	return st


func select_palette(pat_key: String) -> Dictionary:
	return _commit_patch({"full_floor_pattern": pat_key}, "Palette -> %s" % pat_key)


func select_accent(acc_key: String) -> Dictionary:
	return _commit_patch({"pattern_accent_scheme": acc_key}, "Accent -> %s" % acc_key)


func select_ceiling(ceil_style: String) -> Dictionary:
	return _commit_patch({"ceiling_frame_style": ceil_style}, "Ceiling -> %s" % ceil_style)


func select_arches(enabled: bool) -> Dictionary:
	return _commit_patch({"arch_portals_enabled": enabled}, "Pointed Arch Portals -> %s" % ("ON" if enabled else "OFF"))


func select_curtains(enabled: bool) -> Dictionary:
	return _commit_patch({"curtains_enabled": enabled}, "Velvet Curtains & Runners -> %s" % ("ON" if enabled else "OFF"))


func select_synthesis_mode(mode_key: String) -> Dictionary:
	return _commit_patch({"synthesis_mode": mode_key}, "Geometry -> %s" % mode_key)


func select_scale(scale_m: float) -> Dictionary:
	return _commit_patch({"pattern_scale_m": scale_m}, "Scale -> %.1fm" % scale_m)


func select_nested(depth: float) -> Dictionary:
	return _commit_patch({"pattern_nested_depth": depth}, "Nested -> %d%%" % int(round(depth * 100.0)))


func select_glow(glow_val: float) -> Dictionary:
	var tag := "MATTE 0.0x" if glow_val <= 0.05 else ("%.1fx" % glow_val)
	return _commit_patch({"pattern_glow_intensity": glow_val}, "Glow -> %s" % tag)


func save_current_as_custom_preset(explicit_key: String = "") -> Dictionary:
	var st := Ledger.load_state()
	var res := Ledger.save_custom_scene_preset(explicit_key, st)
	_rebuild_dynamic_preset_grids()
	_refresh_highlights(st)
	_set_feedback("Saved custom preset '%s' -> custom_pattern_presets.json" % str(res.get("key", "")))
	return res


func reload_json() -> Dictionary:
	Ledger.load_pattern_presets(true)
	var st := Ledger.load_state()
	_last_broadcast_count = Ledger.broadcast_pattern_config_changed(get_tree(), st)
	_rebuild_dynamic_preset_grids()
	_refresh_highlights(st)
	_set_feedback("Reloaded pattern_presets.json (%d palettes, %d moods)" % [
		Ledger.available_pattern_names().size(),
		Ledger.available_scene_presets().size(),
	])
	return st


func _commit_patch(patch: Dictionary, msg: String) -> Dictionary:
	var st := Ledger.record_pattern_patch(_active_floor_index(), patch, get_tree())
	_last_broadcast_count = get_tree().get_nodes_in_group("tower_pattern_studio_listeners").size() if get_tree() != null else 0
	_set_feedback(msg)
	_refresh_highlights(st)
	return st


func _set_feedback(msg: String) -> void:
	if is_instance_valid(_feedback_lbl):
		_feedback_lbl.text = msg


func get_diagnostics() -> Dictionary:
	return {
		"visible": visible,
		"mood_buttons": _mood_btns.size(),
		"palette_buttons": _palette_btns.size(),
		"accent_buttons": _accent_btns.size(),
		"last_broadcast_count": _last_broadcast_count,
		"custom_presets_exists": FileAccess.file_exists(Ledger.CUSTOM_PRESETS_PATH),
	}


# --- Sleek Dark-Slate Brutalist UI Builder -----------------------------------

func _make_box_style(bg: Color, border: Color, border_w: int = 1, radius: int = 4, pad_x: int = 8, pad_y: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_right = border_w
	sb.border_width_top = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _style_button(btn: Button, active: bool) -> void:
	var bg := Color(0.19, 0.14, 0.19, 0.96) if active else Color(0.11, 0.13, 0.16, 0.92)
	var bdr := Color(0.96, 0.28, 0.58, 1.0) if active else Color(0.24, 0.27, 0.33, 0.9)
	var hov := Color(0.22, 0.20, 0.26, 0.98) if active else Color(0.16, 0.19, 0.24, 0.96)
	btn.add_theme_stylebox_override("normal",  _make_box_style(bg, bdr, 2 if active else 1, 4, 8, 5))
	btn.add_theme_stylebox_override("hover",   _make_box_style(hov, Color(0.96, 0.38, 0.64), 2 if active else 1, 4, 8, 5))
	btn.add_theme_stylebox_override("pressed", _make_box_style(Color(0.26, 0.16, 0.24), Color(0.98, 0.32, 0.62), 2, 4, 8, 5))
	btn.add_theme_color_override("font_color", Color(0.98, 0.97, 0.94) if active else Color(0.84, 0.87, 0.90))
	btn.add_theme_font_size_override("font_size", 12)


func _add_section_header(parent: VBoxContainer, text: String) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.56, 0.78, 0.88))
	parent.add_child(lbl)


func _build_ui() -> void:
	var root_ctrl := Control.new()
	root_ctrl.name = "PatternStudioRoot"
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	_panel = PanelContainer.new()
	_panel.name = "PatternStudioDrawer"
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -396.0
	_panel.offset_right = -12.0
	_panel.offset_top = 12.0
	_panel.offset_bottom = -12.0
	var panel_sb := _make_box_style(Color(0.055, 0.065, 0.082, 0.94), Color(0.24, 0.28, 0.35, 0.95), 1, 6, 10, 10)
	panel_sb.border_width_top = 3
	panel_sb.border_color = Color(0.95, 0.26, 0.56, 0.95)
	_panel.add_theme_stylebox_override("panel", panel_sb)
	root_ctrl.add_child(_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	_panel.add_child(outer)

	# Header Row
	var hdr := HBoxContainer.new()
	outer.add_child(hdr)
	var title := Label.new()
	title.text = "TOWER PATTERN STUDIO"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.98, 0.97, 0.94))
	hdr.add_child(title)

	var badge := Label.new()
	badge.text = "[P] LIVE"
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color(0.96, 0.34, 0.62))
	hdr.add_child(badge)

	_summary_lbl = Label.new()
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_lbl.add_theme_font_size_override("font_size", 11)
	_summary_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.84))
	outer.add_child(_summary_lbl)

	var sep := HSeparator.new()
	outer.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)

	# 0. Pattern Scope: Per-Floor Curated vs Lock All Floors
	_add_section_header(body, "APPLY SCOPE (CURATED PER-FLOOR VS ENTIRE TOWER)")
	_scope_row = HBoxContainer.new()
	_scope_row.add_theme_constant_override("separation", 4)
	body.add_child(_scope_row)
	for spair in [["PER_FLOOR", "PER-FLOOR"], ["LOCK_ALL_FLOORS", "ALL FLOORS"]]:
		var skey: String = spair[0]
		var slbl: String = spair[1]
		var sbtn := Button.new()
		sbtn.text = slbl
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.pressed.connect(func() -> void: set_scope(skey))
		_scope_row.add_child(sbtn)
		_scope_btns[skey] = sbtn
	var rst_btn := Button.new()
	rst_btn.text = "RESET"
	_style_button(rst_btn, false)
	rst_btn.pressed.connect(func() -> void: reset_curated_defaults())
	_scope_row.add_child(rst_btn)

	# 1. One-Click 3D Architectural Moods
	_add_section_header(body, "1-CLICK 3D MOODS (FLOOR + CEILING + COLUMNS)")
	_mood_grid = GridContainer.new()
	_mood_grid.columns = 1
	_mood_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mood_grid.add_theme_constant_override("v_separation", 4)
	body.add_child(_mood_grid)

	# 2. Floor & Stone Palettes
	_add_section_header(body, "STONE & TILE PALETTE (pattern_presets.json)")
	_palette_grid = GridContainer.new()
	_palette_grid.columns = 2
	_palette_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_palette_grid.add_theme_constant_override("h_separation", 5)
	_palette_grid.add_theme_constant_override("v_separation", 4)
	body.add_child(_palette_grid)

	# 3. Luminous Accent Schemes
	_add_section_header(body, "LUMINOUS ACCENT & VAULT GLOW")
	_accent_grid = GridContainer.new()
	_accent_grid.columns = 2
	_accent_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_accent_grid.add_theme_constant_override("h_separation", 5)
	_accent_grid.add_theme_constant_override("v_separation", 4)
	body.add_child(_accent_grid)

	# 4. 3D Ceiling Light Frames
	_add_section_header(body, "3D CEILING LIGHT FRAMES")
	_ceiling_row = HBoxContainer.new()
	_ceiling_row.add_theme_constant_override("separation", 4)
	body.add_child(_ceiling_row)
	for entry in CEILING_BTNS:
		var ckey: String = entry[0]
		var clbl: String = entry[1]
		var btn := Button.new()
		btn.text = clbl
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: select_ceiling(ckey))
		_ceiling_row.add_child(btn)
		_ceiling_btns[ckey] = btn

	# 4B. Pointed-Arch Cloister Portals
	_add_section_header(body, "POINTED-ARCH CLOISTER PORTALS")
	_arches_row = HBoxContainer.new()
	_arches_row.add_theme_constant_override("separation", 5)
	body.add_child(_arches_row)
	for apair in [[true, "ARCHES ON (6 PORTALS)"], [false, "ARCHES OFF"]]:
		var a_on: bool = bool(apair[0])
		var a_lbl: String = str(apair[1])
		var abtn := Button.new()
		abtn.text = a_lbl
		abtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abtn.pressed.connect(func() -> void: select_arches(a_on))
		_arches_row.add_child(abtn)
		_arch_btns[a_on] = abtn

	# 4C. Animated Velvet Curtains & Corridor Runners
	_add_section_header(body, "VELVET CURTAINS & CORRIDOR RUNNERS")
	_curtains_row = HBoxContainer.new()
	_curtains_row.add_theme_constant_override("separation", 5)
	body.add_child(_curtains_row)
	for cpair in [[true, "CURTAINS + RUNNERS ON"], [false, "OFF"]]:
		var c_on: bool = bool(cpair[0])
		var c_lbl: String = str(cpair[1])
		var cbtn := Button.new()
		cbtn.text = c_lbl
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.pressed.connect(func() -> void: select_curtains(c_on))
		_curtains_row.add_child(cbtn)
		_curtain_btns[c_on] = cbtn

	# 5. Synthesis Floor Geometry
	_add_section_header(body, "FLOOR GEOMETRY TOPOLOGY (F213)")
	_mode_row = HBoxContainer.new()
	_mode_row.add_theme_constant_override("separation", 4)
	body.add_child(_mode_row)
	for entry in SYNTHESIS_MODES:
		var mkey: String = entry[0]
		var mlbl: String = entry[1]
		var btn := Button.new()
		btn.text = mlbl
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: select_synthesis_mode(mkey))
		_mode_row.add_child(btn)
		_mode_btns[mkey] = btn

	# 6. Scale, Nested Depth, Glow Intensity
	_add_section_header(body, "TILE MODULE SCALE")
	_scale_row = HBoxContainer.new()
	_scale_row.add_theme_constant_override("separation", 5)
	body.add_child(_scale_row)
	for sc: float in [1.0, 2.0, 4.0]:
		var btn := Button.new()
		btn.text = "%.1fm" % sc
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var s_cap := sc
		btn.pressed.connect(func() -> void: select_scale(s_cap))
		_scale_row.add_child(btn)
		_scale_btns[s_cap] = btn

	_add_section_header(body, "PATTERN-IN-PATTERN NESTING")
	_nested_row = HBoxContainer.new()
	_nested_row.add_theme_constant_override("separation", 5)
	body.add_child(_nested_row)
	for nd: float in [0.0, 0.65, 1.0]:
		var btn := Button.new()
		btn.text = "%d%%" % int(round(nd * 100.0))
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var n_cap := nd
		btn.pressed.connect(func() -> void: select_nested(n_cap))
		_nested_row.add_child(btn)
		_nested_btns[n_cap] = btn

	_add_section_header(body, "EMISSION / STONE MATTE LEVEL")
	_glow_row = HBoxContainer.new()
	_glow_row.add_theme_constant_override("separation", 5)
	body.add_child(_glow_row)
	for pair in [[0.0, "MATTE 0x"], [1.0, "BALANCED 1x"], [1.6, "VIVID 1.6x"]]:
		var gv: float = float(pair[0])
		var gl: String = str(pair[1])
		var btn := Button.new()
		btn.text = gl
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: select_glow(gv))
		_glow_row.add_child(btn)
		_glow_btns[gv] = btn

	# Footer Actions
	var fsep := HSeparator.new()
	outer.add_child(fsep)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 5)
	outer.add_child(foot)

	var save_btn := Button.new()
	save_btn.text = "SAVE PRESET"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(save_btn, false)
	save_btn.add_theme_color_override("font_color", Color(0.45, 0.96, 0.72))
	save_btn.pressed.connect(func() -> void: save_current_as_custom_preset())
	foot.add_child(save_btn)

	var reload_btn := Button.new()
	reload_btn.text = "RELOAD"
	reload_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(reload_btn, false)
	reload_btn.add_theme_color_override("font_color", Color(0.48, 0.86, 0.98))
	reload_btn.pressed.connect(func() -> void: reload_json())
	foot.add_child(reload_btn)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(close_btn, false)
	close_btn.pressed.connect(func() -> void: close())
	foot.add_child(close_btn)

	_feedback_lbl = Label.new()
	_feedback_lbl.text = "Edits persist live across F042-F213 & pattern_presets.json"
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_lbl.add_theme_font_size_override("font_size", 10)
	_feedback_lbl.add_theme_color_override("font_color", Color(0.62, 0.92, 0.76))
	outer.add_child(_feedback_lbl)


func _make_swatch_icon(c1: Color, c2: Color, c3: Color) -> ImageTexture:
	var img := Image.create(24, 12, false, Image.FORMAT_RGBA8)
	for y in range(12):
		for x in range(24):
			var c := c1 if x < 8 else (c2 if x < 16 else c3)
			if x == 0 or x == 23 or y == 0 or y == 11:
				c = c.darkened(0.45)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _rebuild_dynamic_preset_grids() -> void:
	for grid in [_mood_grid, _palette_grid, _accent_grid]:
		if grid == null:
			continue
		for c in grid.get_children():
			c.queue_free()
	_mood_btns.clear()
	_palette_btns.clear()
	_accent_btns.clear()

	# 1-click full-envelope moods
	var moods := Ledger.available_scene_presets()
	for mkey in moods.keys():
		var cfg: Dictionary = moods[mkey]
		var pal := Ledger.palette_colors(str(cfg.get("full_floor_pattern", "SERGELS_CHROMATIC")))
		var acc := Ledger.accent_colors(str(cfg.get("pattern_accent_scheme", "ADA_PINK_CYAN")))
		var btn := Button.new()
		btn.text = str(cfg.get("label", mkey))
		btn.icon = _make_swatch_icon(pal["wing_a"], pal["wing_b"], acc["glow_a"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_key := str(mkey)
		btn.pressed.connect(func() -> void: apply_scene_preset(cap_key))
		_mood_grid.add_child(btn)
		_mood_btns[cap_key] = btn

	# Palettes
	for pkey in Ledger.available_pattern_names():
		var pal := Ledger.palette_colors(pkey)
		var btn := Button.new()
		btn.text = str(pal.get("label", pkey)).left(14)
		btn.clip_text = true
		btn.icon = _make_swatch_icon(pal["base"], pal["wing_a"], pal["pointer"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_p := pkey
		btn.pressed.connect(func() -> void: select_palette(cap_p))
		_palette_grid.add_child(btn)
		_palette_btns[cap_p] = btn

	# Accents
	for akey in Ledger.available_accent_schemes():
		var acc := Ledger.accent_colors(akey)
		var btn := Button.new()
		btn.text = str(acc.get("label", akey)).left(14)
		btn.clip_text = true
		btn.icon = _make_swatch_icon(acc["glow_a"], acc["glow_b"], acc["glow_c"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cap_a := akey
		btn.pressed.connect(func() -> void: select_accent(cap_a))
		_accent_grid.add_child(btn)
		_accent_btns[cap_a] = btn


func _refresh_highlights(st: Dictionary) -> void:
	var pat := str(st.get("full_floor_pattern", "SERGELS_CHROMATIC"))
	var acc := str(st.get("pattern_accent_scheme", "ADA_PINK_CYAN"))
	var ceil_s := str(st.get("ceiling_frame_style", "MONDRIAN_SKYLIGHT_FRAMES"))
	var arches_on := bool(st.get("arch_portals_enabled", true))
	var curtains_on := bool(st.get("curtains_enabled", true))
	var scope_s := str(Ledger.load_state().get("pattern_scope", "PER_FLOOR"))
	var mode_s := str(st.get("synthesis_mode", "UNIFIED_SHTUKA"))
	var sc := float(st.get("pattern_scale_m", 2.0))
	var nd := float(st.get("pattern_nested_depth", 0.65))
	var gl := float(st.get("pattern_glow_intensity", 1.0))

	if is_instance_valid(_summary_lbl):
		_summary_lbl.text = "%s · %s\nCeil: %s · %.1fm · Nest %d%% · Glow %.1fx" % [
			pat, acc, ceil_s.left(14), sc, int(round(nd * 100.0)), gl
		]

	var moods := Ledger.available_scene_presets()
	for mkey in _mood_btns.keys():
		var cfg: Dictionary = moods.get(mkey, {})
		var is_match := (
			str(cfg.get("full_floor_pattern", "")) == pat
			and str(cfg.get("pattern_accent_scheme", "")) == acc
			and str(cfg.get("ceiling_frame_style", "")) == ceil_s
		)
		_style_button(_mood_btns[mkey], is_match)

	for skey in _scope_btns.keys():
		_style_button(_scope_btns[skey], str(skey) == scope_s)
	for pkey in _palette_btns.keys():
		_style_button(_palette_btns[pkey], str(pkey) == pat)
	for akey in _accent_btns.keys():
		_style_button(_accent_btns[akey], str(akey) == acc)
	for ckey in _ceiling_btns.keys():
		_style_button(_ceiling_btns[ckey], str(ckey) == ceil_s)
	for aon in _arch_btns.keys():
		_style_button(_arch_btns[aon], bool(aon) == arches_on)
	for con in _curtain_btns.keys():
		_style_button(_curtain_btns[con], bool(con) == curtains_on)
	for mkey in _mode_btns.keys():
		_style_button(_mode_btns[mkey], str(mkey) == mode_s)
	for skey in _scale_btns.keys():
		_style_button(_scale_btns[skey], absf(float(skey) - sc) < 0.08)
	for nkey in _nested_btns.keys():
		_style_button(_nested_btns[nkey], absf(float(nkey) - nd) < 0.08)
	for gkey in _glow_btns.keys():
		_style_button(_glow_btns[gkey], absf(float(gkey) - gl) < 0.08)
