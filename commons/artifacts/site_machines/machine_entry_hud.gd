extends Node
class_name MachineEntryHUD
## Unified Enter / Exit HUD and [Y] input handler for all rideable Becoming-Machines.
## - When outside & near an unoccupied machine: shows a BLINKING "PRESS Y TO ENTER" HUD.
## - When inside a machine: shows a STATIC "Y TO EXIT" HUD (plus compact machine controls).
## - Works identically on Desktop ([Y] key) and Quest VR (Left controller Y / `by_button`).

const FONT := preload("res://commons/font/JetBrainsMono-Medium.ttf")
const BLINK_HZ := 1.85
const VERTICAL_TOLERANCE_M := 2.8

var game: Node = null
var vr := false

var _state := "hidden" # "hidden" | "enter_prompt" | "inside_exit"
var _active_machine: Node = null
var _nearest_machine: Node = null
var _blink_time := 0.0
var _y_debounce := 0.0

# Desktop CanvasLayer HUD
var _canvas: CanvasLayer = null
var _enter_panel: PanelContainer = null
var _enter_dot: ColorRect = null
var _enter_lbl: Label = null
var _exit_panel: PanelContainer = null
var _exit_title_lbl: Label = null
var _exit_hint_lbl: Label = null

# VR Camera-mounted 3D HUD (auto-scaled with XRServer.world_scale!)
var _vr_root: Node3D = null
var _vr_enter_lbl: Label3D = null
var _vr_exit_lbl: Label3D = null
var _vr_last_scale := -1.0


func configure(void_game: Node) -> void:
	game = void_game
	vr = bool(game.get("vr")) if is_instance_valid(game) else false


func _ready() -> void:
	name = "MachineEntryHUD"
	add_to_group("machine_entry_hud")
	if game == null:
		game = get_tree().get_first_node_in_group("void_game")
		if is_instance_valid(game):
			vr = bool(game.get("vr"))
	_build_desktop_hud()
	if vr:
		_build_vr_hud()


func _build_desktop_hud() -> void:
	_canvas = CanvasLayer.new()
	_canvas.name = "MachineEntryHUDCanvas"
	_canvas.layer = 62
	add_child(_canvas)

	# ── STATE 1: BLINKING "PRESS Y TO ENTER" PILL (Lower-center, clear of crosshair & bottom bar) ──
	var enter_sb := StyleBoxFlat.new()
	enter_sb.bg_color = Color(0.035, 0.038, 0.048, 0.90)
	enter_sb.border_color = Color("ff5c9e")
	enter_sb.set_border_width_all(2)
	enter_sb.set_corner_radius_all(10)
	enter_sb.content_margin_left = 20
	enter_sb.content_margin_right = 20
	enter_sb.content_margin_top = 10
	enter_sb.content_margin_bottom = 10

	var enter_wrap := CenterContainer.new()
	enter_wrap.name = "PressYEnterCenter"
	enter_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enter_wrap.anchor_left = 0.0
	enter_wrap.anchor_right = 1.0
	enter_wrap.anchor_top = 0.77
	enter_wrap.anchor_bottom = 0.85
	_canvas.add_child(enter_wrap)

	_enter_panel = PanelContainer.new()
	_enter_panel.name = "PressYEnterBanner"
	_enter_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enter_panel.add_theme_stylebox_override("panel", enter_sb)
	enter_wrap.add_child(_enter_panel)

	var enter_row := HBoxContainer.new()
	enter_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enter_row.add_theme_constant_override("separation", 12)
	enter_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enter_panel.add_child(enter_row)

	_enter_dot = ColorRect.new()
	_enter_dot.color = Color("ff6aa8")
	_enter_dot.custom_minimum_size = Vector2(10, 10)
	_enter_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_enter_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enter_row.add_child(_enter_dot)

	_enter_lbl = Label.new()
	_enter_lbl.name = "PressYEnterLabel"
	_enter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enter_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_enter_lbl.add_theme_font_override("font", FONT)
	_enter_lbl.add_theme_font_size_override("font_size", 18)
	_enter_lbl.add_theme_color_override("font_color", Color("fff6e0"))
	_enter_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enter_row.add_child(_enter_lbl)
	_enter_panel.visible = false

	# ── STATE 2: STATIC "Y TO EXIT" HUD (Compact top-left badge — zero overlap with overhead cockpit mirrors!) ──
	var exit_sb := StyleBoxFlat.new()
	exit_sb.bg_color = Color(0.032, 0.036, 0.046, 0.88)
	exit_sb.border_color = Color(0.95, 0.86, 0.58, 0.78)
	exit_sb.border_width_left = 3
	exit_sb.border_width_top = 1
	exit_sb.border_width_right = 1
	exit_sb.border_width_bottom = 1
	exit_sb.set_corner_radius_all(8)
	exit_sb.content_margin_left = 14
	exit_sb.content_margin_right = 14
	exit_sb.content_margin_top = 9
	exit_sb.content_margin_bottom = 9

	_exit_panel = PanelContainer.new()
	_exit_panel.name = "YToExitBanner"
	_exit_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exit_panel.add_theme_stylebox_override("panel", exit_sb)
	_exit_panel.anchor_left = 0.0
	_exit_panel.anchor_right = 0.0
	_exit_panel.anchor_top = 0.0
	_exit_panel.anchor_bottom = 0.0
	_exit_panel.offset_left = 20.0
	_exit_panel.offset_top = 18.0
	_exit_panel.offset_right = 256.0
	_exit_panel.offset_bottom = 18.0
	_exit_panel.grow_horizontal = Control.GROW_DIRECTION_END
	_exit_panel.grow_vertical = Control.GROW_DIRECTION_END
	_canvas.add_child(_exit_panel)

	var exit_col := VBoxContainer.new()
	exit_col.alignment = BoxContainer.ALIGNMENT_BEGIN
	exit_col.add_theme_constant_override("separation", 4)
	exit_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exit_panel.add_child(exit_col)

	_exit_title_lbl = Label.new()
	_exit_title_lbl.name = "YToExitTitleLabel"
	_exit_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_exit_title_lbl.add_theme_font_override("font", FONT)
	_exit_title_lbl.add_theme_font_size_override("font_size", 16)
	_exit_title_lbl.add_theme_color_override("font_color", Color("fff6dc"))
	_exit_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exit_col.add_child(_exit_title_lbl)

	_exit_hint_lbl = Label.new()
	_exit_hint_lbl.name = "YToExitHintLabel"
	_exit_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_exit_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_exit_hint_lbl.custom_minimum_size = Vector2(204, 0)
	_exit_hint_lbl.add_theme_font_override("font", FONT)
	_exit_hint_lbl.add_theme_font_size_override("font_size", 11)
	_exit_hint_lbl.add_theme_color_override("font_color", Color("9cdce8"))
	_exit_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	exit_col.add_child(_exit_hint_lbl)
	_exit_panel.visible = false


func _build_vr_hud() -> void:
	if not is_instance_valid(game):
		return
	var cam := game.get("camera") as Camera3D
	if not is_instance_valid(cam):
		return
	_vr_root = Node3D.new()
	_vr_root.name = "MachineEntryHUDVR"
	cam.add_child(_vr_root)

	_vr_enter_lbl = Label3D.new()
	_vr_enter_lbl.name = "VRPressYEnter"
	_vr_enter_lbl.position = Vector3(0.0, -0.22, -1.05)
	_vr_enter_lbl.font = FONT
	_vr_enter_lbl.font_size = 34
	_vr_enter_lbl.pixel_size = 0.0012
	_vr_enter_lbl.outline_size = 10
	_vr_enter_lbl.modulate = Color("fff6e0")
	_vr_enter_lbl.outline_modulate = Color("160812")
	_vr_enter_lbl.no_depth_test = true
	_vr_enter_lbl.render_priority = 30
	_vr_enter_lbl.shaded = false
	_vr_enter_lbl.visible = false
	_vr_root.add_child(_vr_enter_lbl)

	_vr_exit_lbl = Label3D.new()
	_vr_exit_lbl.name = "VRYToExit"
	_vr_exit_lbl.position = Vector3(0.0, 0.24, -1.05)
	_vr_exit_lbl.font = FONT
	_vr_exit_lbl.font_size = 24
	_vr_exit_lbl.pixel_size = 0.00095
	_vr_exit_lbl.outline_size = 8
	_vr_exit_lbl.modulate = Color("f6f2dc")
	_vr_exit_lbl.outline_modulate = Color("0a0d14")
	_vr_exit_lbl.no_depth_test = true
	_vr_exit_lbl.render_priority = 30
	_vr_exit_lbl.shaded = false
	_vr_exit_lbl.visible = false
	_vr_root.add_child(_vr_exit_lbl)


func _sync_vr_scale() -> void:
	if not is_instance_valid(_vr_root):
		return
	var ws := maxf(0.05, XRServer.world_scale)
	if is_instance_valid(game):
		var cam := game.get("camera") as Node3D
		if is_instance_valid(cam) and cam.get_parent() is XROrigin3D:
			ws = maxf(0.05, (cam.get_parent() as XROrigin3D).world_scale)
	if not is_equal_approx(ws, _vr_last_scale):
		_vr_last_scale = ws
		_vr_root.scale = Vector3.ONE * ws


func _find_player_pos() -> Vector3:
	if is_instance_valid(game):
		var b := game.get("body") as Node3D
		if is_instance_valid(b):
			if vr:
				var cam := game.get("camera") as Node3D
				if is_instance_valid(cam):
					return Vector3(cam.global_position.x, b.global_position.y, cam.global_position.z)
			return b.global_position
	var p := get_tree().get_first_node_in_group("player_body") as Node3D
	if is_instance_valid(p):
		return p.global_position
	return Vector3(INF, INF, INF)


func _collect_machines() -> Array[Node]:
	var out: Array[Node] = []
	var seen: Dictionary = {}
	for m in get_tree().get_nodes_in_group("enterable_becoming_machine"):
		if is_instance_valid(m) and not seen.has(m):
			seen[m] = true
			out.append(m)
	return out


func _scan_machine_state() -> void:
	_active_machine = null
	_nearest_machine = null
	var machines := _collect_machines()
	if machines.is_empty():
		return

	# Priority 1: Check if Model B is currently inside ANY machine!
	for m in machines:
		if m.has_method("is_machine_occupied") and bool(m.call("is_machine_occupied")):
			_active_machine = m
			return

	# Priority 2: Find the closest enterable machine within its proximity radius!
	var p_pos := _find_player_pos()
	if not is_finite(p_pos.x):
		return

	var best_d := INF
	for m in machines:
		if m.has_method("can_enter_machine") and not bool(m.call("can_enter_machine")):
			continue
		var entry_p: Vector3 = m.call("get_machine_entry_point") if m.has_method("get_machine_entry_point") else (m as Node3D).global_position
		var radius: float = float(m.call("get_machine_entry_radius")) if m.has_method("get_machine_entry_radius") else 3.2
		var d_xy := Vector2(p_pos.x - entry_p.x, p_pos.z - entry_p.z).length()
		var d_y := absf(p_pos.y - entry_p.y)
		if m.has_method("get_machine_secondary_entry_point"):
			var sec_p: Vector3 = m.call("get_machine_secondary_entry_point")
			var sec_xy := Vector2(p_pos.x - sec_p.x, p_pos.z - sec_p.z).length()
			var sec_y := absf(p_pos.y - sec_p.y)
			if sec_y <= VERTICAL_TOLERANCE_M and sec_xy < d_xy:
				d_xy = sec_xy
				d_y = sec_y
		if d_xy <= radius and d_y <= VERTICAL_TOLERANCE_M and d_xy < best_d:
			best_d = d_xy
			_nearest_machine = m


func _process(delta: float) -> void:
	if _y_debounce > 0.0:
		_y_debounce = maxf(0.0, _y_debounce - delta)

	_scan_machine_state()
	if vr:
		if not is_instance_valid(_vr_root):
			_build_vr_hud()
		_sync_vr_scale()

	if is_instance_valid(_active_machine):
		_state = "inside_exit"
		_blink_time = 0.0
		var m_name: String = str(_active_machine.call("get_machine_hud_name")) if _active_machine.has_method("get_machine_hud_name") else "MACHINE"
		var m_hint: String = str(_active_machine.call("get_machine_controls_hint")) if _active_machine.has_method("get_machine_controls_hint") else ""
		var title_txt := "Y / E TO EXIT" if not vr else "Y TO EXIT"
		var sub_txt := m_name if m_hint.is_empty() else ("%s\n%s" % [m_name, m_hint])

		if not vr:
			_enter_panel.visible = false
			_exit_panel.visible = true
			_exit_panel.modulate = Color(1.0, 1.0, 1.0, 1.0) # Always steady / static inside!
			_exit_title_lbl.text = title_txt
			_exit_hint_lbl.text = sub_txt
			_exit_hint_lbl.visible = not sub_txt.is_empty()
		elif is_instance_valid(_vr_enter_lbl) and is_instance_valid(_vr_exit_lbl):
			_vr_enter_lbl.visible = false
			_vr_exit_lbl.visible = true
			_vr_exit_lbl.modulate = Color("f6f2dc")
			_vr_exit_lbl.text = "Y TO EXIT · %s" % m_name if m_hint.is_empty() else ("Y TO EXIT · %s\n%s" % [m_name, m_hint])
		return

	if is_instance_valid(_nearest_machine):
		_state = "enter_prompt"
		_blink_time += delta
		var m_name: String = str(_nearest_machine.call("get_machine_hud_name")) if _nearest_machine.has_method("get_machine_hud_name") else "MACHINE"
		var prompt_txt := "PRESS [Y] OR [E] TO ENTER  ·  %s" % m_name
		# Smooth yet unmistakable blink pulse (0.20 .. 1.0 alpha at ~1.85 Hz)
		var wave := 0.5 + 0.5 * cos(_blink_time * TAU * BLINK_HZ)
		var blink_alpha := lerpf(0.20, 1.0, pow(wave, 0.75))

		if not vr:
			_exit_panel.visible = false
			_enter_panel.visible = true
			_enter_lbl.text = prompt_txt
			_enter_panel.modulate = Color(1.0, 1.0, 1.0, blink_alpha)
		elif is_instance_valid(_vr_enter_lbl) and is_instance_valid(_vr_exit_lbl):
			_vr_exit_lbl.visible = false
			_vr_enter_lbl.visible = true
			_vr_enter_lbl.text = "PRESS Y TO ENTER\n%s" % m_name
			_vr_enter_lbl.modulate = Color(1.0, 0.96, 0.88, blink_alpha)
			_vr_enter_lbl.outline_modulate = Color(0.08, 0.03, 0.07, blink_alpha)
		return

	_state = "hidden"
	_blink_time = 0.0
	if is_instance_valid(_enter_panel):
		_enter_panel.visible = false
	if is_instance_valid(_exit_panel):
		_exit_panel.visible = false
	if is_instance_valid(_vr_enter_lbl):
		_vr_enter_lbl.visible = false
	if is_instance_valid(_vr_exit_lbl):
		_vr_exit_lbl.visible = false


func _desktop_ui_blocks_keys() -> bool:
	if get_tree().paused:
		return true
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return true
	for sb in get_tree().get_nodes_in_group("select_boards"):
		if is_instance_valid(sb) and sb.has_method("is_open") and bool(sb.call("is_open")):
			return true
	if is_instance_valid(game):
		var dp: Variant = game.get("discovery_pause")
		if dp is Node:
			var dp_vis: Variant = dp.get("visible")
			var dp_open: Variant = dp.get("opened")
			if (dp_vis is bool and dp_vis) or (dp_open is bool and dp_open):
				return true
		var fe: Variant = game.get("floor_editor")
		if fe is Node:
			var fe_act: Variant = fe.get("active")
			if fe_act is bool and fe_act:
				return true
	return false


func _desktop_e_reserved_for_rotate() -> bool:
	if is_inside_machine():
		return false
	if is_instance_valid(game):
		var b: Variant = game.get("body")
		if b is Node:
			var ptr: Variant = b.get("desktop_pointer")
			if ptr is Node and ptr.get("shared_grab") == true:
				return true
		var desk_inv := game.get_node_or_null("DesktopInventory")
		if desk_inv != null:
			var w: Variant = desk_inv.get("wand")
			if w is Node and w.has_method("placing") and w.call("placing") == true:
				return true
	return false


func _input(event: InputEvent) -> void:
	if vr or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := event as InputEventKey
	if k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
		return
	var is_y := (k.keycode == KEY_Y or k.physical_keycode == KEY_Y)
	var is_e := (k.keycode == KEY_E or k.physical_keycode == KEY_E)
	if not is_y and not is_e:
		return
	if _desktop_ui_blocks_keys():
		return
	if is_e and _desktop_e_reserved_for_rotate():
		return
	if try_handle_y_press():
		get_viewport().set_input_as_handled()


func force_exit_if_inside() -> void:
	_scan_machine_state()
	if is_instance_valid(_active_machine) and _active_machine.has_method("detach_driver"):
		_active_machine.call("detach_driver")
		if _active_machine.has_method("_finish_detach"):
			_active_machine.call("_finish_detach")


## Triggered by Desktop [Y], Quest VR Left-Controller `Y` (`by_button`), or automated tests.
## Returns true if a machine enter or exit was performed (consuming the Y press cleanly).
func is_inside_machine() -> bool:
	if is_instance_valid(_active_machine) and _active_machine.has_method("is_machine_occupied"):
		return bool(_active_machine.call("is_machine_occupied"))
	for m in _collect_machines():
		if m.has_method("is_machine_occupied") and bool(m.call("is_machine_occupied")):
			_active_machine = m
			return true
	return false


func try_handle_vr_button(button: String) -> bool:
	_scan_machine_state()
	if is_instance_valid(_active_machine) and _active_machine.has_method("handle_vr_button"):
		return bool(_active_machine.call("handle_vr_button", button))
	return false


func try_handle_y_press() -> bool:
	_scan_machine_state()
	if _y_debounce > 0.0:
		# A second tap during a transition still belongs to the prompt. Letting
		# it fall through would also open the inventory on the left controller.
		return is_instance_valid(_active_machine) or is_instance_valid(_nearest_machine)
	if is_instance_valid(_active_machine):
		if _active_machine.has_method("detach_driver"):
			_active_machine.call("detach_driver")
			_y_debounce = 0.35
			return true
	elif is_instance_valid(_nearest_machine):
		if _nearest_machine.has_method("attach_driver"):
			var ok := bool(_nearest_machine.call("attach_driver"))
			if ok:
				_y_debounce = 0.35
				return true
	return false


func get_state_dict() -> Dictionary:
	return {
		"state": _state,
		"blinking": _state == "enter_prompt",
		"static": _state == "inside_exit",
		"enter_visible": is_instance_valid(_enter_panel) and _enter_panel.visible,
		"enter_text": _enter_lbl.text if is_instance_valid(_enter_lbl) else "",
		"enter_alpha": _enter_panel.modulate.a if is_instance_valid(_enter_panel) else 0.0,
		"exit_visible": is_instance_valid(_exit_panel) and _exit_panel.visible,
		"exit_text": _exit_title_lbl.text if is_instance_valid(_exit_title_lbl) else "",
		"exit_hint": _exit_hint_lbl.text if is_instance_valid(_exit_hint_lbl) else "",
		"exit_alpha": _exit_panel.modulate.a if is_instance_valid(_exit_panel) else 0.0,
		"active_machine": _active_machine.name if is_instance_valid(_active_machine) else "",
		"nearest_machine": _nearest_machine.name if is_instance_valid(_nearest_machine) else "",
	}
