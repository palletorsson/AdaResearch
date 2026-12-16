extends Node3D
## Unified Architectural Intensity Bay & Developing Deck Organ System.
## One coherent architectural grammar developing across the Void Tower:
##   - "tile_envelope_f040"  : F040 unlocks 3-Surface Tile Envelope (Floor + Wall + Luminous Ceiling) -> user://tower_architecture_kit.json
##   - "cloister_temple_f046": F046 West Wing Ashlar Cloister + Nested Pointed-Arch Crimson Vault Light Trap (Images 1 & 2)
##   - "chevron_curtain_f046": F046 East Wing Timber Scaffold Study Atelier + Asymmetric Cut Arch + Chevron Floor + Pleated Red Curtains (Image 3)
##   - "force_jump_bay_f048" : F048 Tiled Arch Corridor -> Live Force Jump Pad -> Elevated Scaffold Study Mezzanine
##   - "wave_escalator_f066" : F066 Chevron Floor + Luminous Coffer Ceiling -> Live 22-Step Wavefunction Escalator + Vaulted Balcony

const Ledger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")
const Geo := preload("res://commons/void/architectural_kit/arch_geometry.gd")
const PointerButton := preload("res://commons/interactables/interactable_area_button_pointer.gd")
const Envelope3D := preload("res://commons/void/architectural_kit/architectural_3d_envelope.gd")
const SynthesisFloorShader := preload("res://commons/void/architectural_kit/floor_tile_synthesis_field.gdshader")

@export_enum(
	"monochrome_scaffold_f015",
	"color_light_trap_f033",
	"tile_envelope_f040",
	"cloister_temple_f046",
	"chevron_curtain_f046",
	"force_jump_bay_f048",
	"catenary_vault_f060",
	"wave_escalator_f066",
	"random_structure_f080",
	"reactive_shader_bay_f105",
	"boolean_carve_arch_f163",
	"swarm_skybridge_f170",
	"prefab_builder_f213"
)
var bay_mode := "cloister_temple_f046"

var _last_export_bytes := 0
var _generated_arch_summary: Array[String] = []
var _swarm_pads: Array[AnimatableBody3D] = []
var _swarm_base_pos: Array[Vector3] = []
var _swarm_mode := "ALIGN_BRIDGE"
var _expression_layer_nodes: Array[Node3D] = []
var _expression_level := 10
var _formula_label: Label3D = null

var _floor_index := 40
var _floor_skins: Array[MeshInstance3D] = []
var _niche_backs: Array[MeshInstance3D] = []
var _ceiling_envelope_root: Node3D = null
var _milestone_envelope: Node3D = null
var _milestone_floor_mat: ShaderMaterial = null
var _milestone_mode_id := 0
var _status_label: Label3D = null
var _state: Dictionary = {}

# Force Jump Pad runtime state (F048)
var _jump_pad_glow: MeshInstance3D = null
var _jump_arc_dots: Array[MeshInstance3D] = []
var _jump_cooldown := 0.0
var _jump_count := 0

# Wavefunction Escalator runtime state (F066)
var _wave_steps: Array[AnimatableBody3D] = []
var _wave_step_base_y: Array[float] = []
var _wave_time := 0.0
var _wave_mode := "TRAVELING_ESCALATOR"
var _wave_amp := 0.24
var _wave_freq := 0.58
var _wave_zone_box := AABB(Vector3(-1.85, -0.2, -3.2), Vector3(3.7, 3.8, 7.6))


var _built := false


func apply_grid_config(config: Dictionary) -> void:
	if config.has("bay_mode"):
		bay_mode = str(config["bay_mode"])
	if config.has("floor_index"):
		_floor_index = int(config["floor_index"])
	if is_inside_tree():
		_rebuild()


func _ready() -> void:
	add_to_group("tower_pattern_studio_listeners")
	if not _built:
		_rebuild()


func _rebuild() -> void:
	_built = true
	if is_instance_valid(_ceiling_envelope_root):
		_ceiling_envelope_root.queue_free()
		_ceiling_envelope_root = null
	_milestone_envelope = null
	_milestone_floor_mat = null
	for c in get_children():
		c.queue_free()
	_floor_skins.clear()
	_niche_backs.clear()
	_jump_arc_dots.clear()
	_wave_steps.clear()
	_wave_step_base_y.clear()
	_swarm_pads.clear()
	_swarm_base_pos.clear()
	_expression_layer_nodes.clear()
	_status_label = null
	_formula_label = null
	if is_in_group("ada_museum_carry"):
		remove_from_group("ada_museum_carry")

	_state = Ledger.load_state()
	_wave_mode = str(_state.get("wave_mode", "TRAVELING_ESCALATOR"))
	_wave_amp = float(_state.get("wave_amplitude", 0.24))
	_wave_freq = float(_state.get("wave_frequency", 0.58))
	_expression_level = clampi(int(_state.get("expression_level", 10)), 1, Ledger.EXPRESSION_LAYERS.size())
	match bay_mode:
		"monochrome_scaffold_f015":
			_floor_index = 15
			_build_monochrome_scaffold_f015()
		"color_light_trap_f033":
			_floor_index = 33
			_build_color_light_trap_f033()
		"tile_envelope_f040":
			_floor_index = 40
			_build_tile_envelope_f040()
		"cloister_temple_f046":
			if _floor_index == 40:
				_floor_index = 45
			_build_cloister_temple_f046()
		"chevron_curtain_f046":
			if _floor_index == 40:
				_floor_index = 47
			_build_chevron_curtain_f046()
		"force_jump_bay_f048":
			_floor_index = 48
			_build_force_jump_bay_f048()
		"catenary_vault_f060":
			_floor_index = 60
			_build_catenary_vault_f060()
		"wave_escalator_f066":
			_floor_index = 66
			_build_wave_escalator_f066()
			add_to_group("ada_museum_carry")
			add_to_group("wave_escalator_bays")
		"random_structure_f080":
			_floor_index = 80
			_build_random_structure_f080()
			add_to_group("random_structure_bays")
		"reactive_shader_bay_f105":
			_floor_index = 105
			_build_reactive_shader_bay_f105()
			_mount_milestone_3d_envelope_and_floor(3)
		"boolean_carve_arch_f163":
			_floor_index = 163
			_build_boolean_carve_arch_f163()
			_mount_milestone_3d_envelope_and_floor(2)
		"swarm_skybridge_f170":
			_floor_index = 170
			_build_swarm_skybridge_f170()
			_mount_milestone_3d_envelope_and_floor(0)
			add_to_group("ada_museum_carry")
		"prefab_builder_f213":
			_floor_index = 213
			_build_prefab_builder_f213()
			add_to_group("synthesis_study_bays")
	Ledger.record_floor_visit(_floor_index)


func _exit_tree() -> void:
	if is_instance_valid(_ceiling_envelope_root):
		_ceiling_envelope_root.queue_free()


func _process(delta: float) -> void:
	if _jump_cooldown > 0.0:
		_jump_cooldown = maxf(0.0, _jump_cooldown - delta)
	if bay_mode == "force_jump_bay_f048":
		_wave_time += delta
		for i in range(_jump_arc_dots.size()):
			var dot := _jump_arc_dots[i]
			var phase := fposmod(_wave_time * 1.4 - float(i) / float(maxi(1, _jump_arc_dots.size())), 1.0)
			var sc := 0.85 + 0.55 * sin(phase * PI)
			dot.scale = Vector3.ONE * sc
	elif bay_mode == "wave_escalator_f066" or bay_mode == "prefab_builder_f213":
		_wave_time += delta
		_update_wave_steps()
		if not _swarm_pads.is_empty():
			_update_swarm_pads()
	elif bay_mode == "swarm_skybridge_f170":
		_wave_time += delta
		_update_swarm_pads()


func _update_wave_steps() -> void:
	var n := _wave_steps.size()
	for i in range(n):
		var fi := float(i)
		var env := sin(clampf(fi / float(maxi(1, n - 1)), 0.0, 1.0) * PI)
		var dy := 0.0
		match _wave_mode:
			"STANDING_HARMONIC":
				dy = _wave_amp * sin(fi * _wave_freq) * cos(_wave_time * 2.4) * env
			"DOUBLE_SLIT_BEAT":
				dy = _wave_amp * 0.55 * (sin(fi * _wave_freq - _wave_time * 2.6) + sin(fi * (_wave_freq * 1.35) + _wave_time * 1.9)) * env
			_:
				dy = _wave_amp * sin(fi * _wave_freq - _wave_time * 2.3) * env
		var body := _wave_steps[i]
		var p := body.position
		p.y = _wave_step_base_y[i] + dy
		body.position = p


# --- Public API for Live Interactive & Scripted Verification -----------------

func set_tile_grammar(grammar: String) -> Dictionary:
	_state = Ledger.record_floor_visit(_floor_index, {"tile_grammar": grammar})
	_refresh_tile_materials()
	return _state


func cycle_tile_grammar() -> Dictionary:
	_state = Ledger.cycle_tile_grammar(_floor_index)
	_refresh_tile_materials()
	return _state


func cycle_wave_mode() -> Dictionary:
	_state = Ledger.cycle_wave_mode(_floor_index)
	_wave_mode = str(_state.get("wave_mode", "TRAVELING_ESCALATOR"))
	_wave_amp = float(_state.get("wave_amplitude", 0.24))
	_wave_freq = float(_state.get("wave_frequency", 0.58))
	_update_wave_steps()
	_refresh_status()
	return _state


func sync_wave_from_ledger() -> void:
	_state = Ledger.load_state()
	_wave_mode = str(_state.get("wave_mode", "TRAVELING_ESCALATOR"))
	_wave_amp = float(_state.get("wave_amplitude", 0.24))
	_wave_freq = float(_state.get("wave_frequency", 0.58))
	_update_wave_steps()
	_refresh_tile_materials()


func sync_random_from_ledger() -> void:
	if bay_mode != "random_structure_f080":
		return
	_rebuild()


func sync_synthesis_from_ledger() -> void:
	if bay_mode != "prefab_builder_f213":
		return
	_state = Ledger.load_state()
	_expression_level = clampi(int(_state.get("expression_level", _expression_level)), 1, Ledger.EXPRESSION_LAYERS.size())
	_refresh_tile_materials()
	_apply_expression_visibility()
	_refresh_status()


func trigger_force_launch(body: Node3D = null) -> Dictionary:
	var vy := float(_state.get("force_launch_speed", 9.6))
	var vf := float(_state.get("force_forward_speed", 4.9))
	var fwd := -global_transform.basis.z.normalized()
	if body != null and body is CharacterBody3D:
		var cb := body as CharacterBody3D
		if "bounce_pending" in cb:
			cb.set("bounce_pending", vy)
		cb.velocity = Vector3(fwd.x * vf, vy, fwd.z * vf)
	_jump_count += 1
	_jump_cooldown = 0.45
	_refresh_status()
	return {"launched": true, "jump_count": _jump_count, "vy": vy, "v_forward": vf, "target_mezzanine_y": 2.35}


func roll_arch_seed(explicit_seed: int = -1) -> Dictionary:
	_state = Ledger.roll_arch_seed(_floor_index, explicit_seed)
	_rebuild()
	return _state


func cycle_boolean_cut(explicit_mode: String = "") -> Dictionary:
	_state = Ledger.cycle_boolean_cut(_floor_index, explicit_mode)
	_rebuild()
	return _state


func _update_swarm_pads() -> void:
	for i in range(_swarm_pads.size()):
		var pad := _swarm_pads[i]
		var bp := _swarm_base_pos[i]
		var fi := float(i)
		if bay_mode == "prefab_builder_f213":
			# Orbiting swarm ceiling light-nodes crowning the additive Expression Field!
			var ang := _wave_time * 1.15 + fi * (TAU / float(maxi(1, _swarm_pads.size())))
			pad.position = Vector3(bp.x + cos(ang) * 0.72, bp.y + sin(ang * 2.0) * 0.14, bp.z + sin(ang) * 0.65)
		elif _swarm_mode == "FLOCK_ORBIT":
			var phase := _wave_time * 1.4 + fi * 0.72
			pad.position = Vector3(bp.x + sin(phase) * 0.78, bp.y + cos(phase * 1.3) * 0.28, bp.z)
		else:
			# ALIGN_BRIDGE: boids align tightly into a gentle breathing walkable concrete bridge
			var breath := sin(_wave_time * 1.8 - fi * 0.55)
			pad.position = Vector3(bp.x + breath * 0.12, bp.y + breath * 0.08, bp.z)


func cycle_swarm_mode() -> Dictionary:
	_swarm_mode = "FLOCK_ORBIT" if _swarm_mode == "ALIGN_BRIDGE" else "ALIGN_BRIDGE"
	_update_swarm_pads()
	_refresh_status()
	return {"swarm_mode": _swarm_mode, "swarm_pads": _swarm_pads.size()}


func set_expression_level(level: int = -1) -> Dictionary:
	_state = Ledger.set_expression_level(_floor_index, level)
	_expression_level = clampi(int(_state.get("expression_level", 10)), 1, Ledger.EXPRESSION_LAYERS.size())
	_apply_expression_visibility()
	var exp := Ledger.export_study_room_world({"assembled_at_floor": _floor_index})
	_last_export_bytes = int(exp.get("bytes", 0))
	_refresh_status()
	return get_diagnostics()


func _apply_expression_visibility() -> void:
	for i in range(_expression_layer_nodes.size()):
		var node := _expression_layer_nodes[i]
		if is_instance_valid(node):
			node.visible = (i < _expression_level)
	if _formula_label != null:
		var active := Ledger.active_expression_layers(_expression_level)
		_formula_label.text = "ADDITIVE EXPRESSION FIELD [%d/%d]: %s" % [_expression_level, Ledger.EXPRESSION_LAYERS.size(), " + ".join(active)]


func export_study_room() -> Dictionary:
	var res := Ledger.export_study_room_world({"assembled_at_floor": _floor_index})
	_last_export_bytes = int(res.get("bytes", 0))
	_refresh_status()
	return res


func get_diagnostics() -> Dictionary:
	var active := Ledger.active_expression_layers(_expression_level)
	var env_d: Dictionary = _milestone_envelope.call("get_diagnostics") if is_instance_valid(_milestone_envelope) else {}
	return {
		"bay_mode": bay_mode,
		"floor_index": _floor_index,
		"tile_grammar": str(_state.get("tile_grammar", "CHEVRON_LODGE")),
		"inherited_full_floor_pattern": str(_state.get("full_floor_pattern", "SERGELS_TORG")),
		"envelope_3d": env_d,
		"inherited_tile_unit_m": float(_state.get("full_floor_period_m", 4.0)) * 0.5,
		"inherited_rotated_90": bool(_state.get("full_floor_rotated_90", false)),
		"inherited_ceiling_frame_style": str(_state.get("ceiling_frame_style", "PANTHEON_STEPPED_COFFERS")),
		"wave_mode": _wave_mode,
		"wave_steps": _wave_steps.size(),
		"swarm_pads": _swarm_pads.size(),
		"swarm_mode": _swarm_mode,
		"jump_count": _jump_count,
		"arch_seed": int(_state.get("arch_seed", 42)),
		"generated_arches": _generated_arch_summary.duplicate(),
		"boolean_cut_mode": str(_state.get("boolean_cut_mode", "ARCH_CUT_ASYMMETRIC")),
		"expression_level": _expression_level,
		"expression_formula": " + ".join(active),
		"study_world_bytes": _last_export_bytes,
		"study_world_exists": FileAccess.file_exists(Ledger.STUDY_WORLD_PATH),
		"floors_visited": _state.get("floors_visited", []),
		"ledger_exists": FileAccess.file_exists(Ledger.LEDGER_PATH),
	}


# --- Opted-in ada_museum_carry contract for Wave Escalator (F066) & Swarm Bridge (F170) ----

func _point_inside(world_pos: Vector3) -> bool:
	if bay_mode != "wave_escalator_f066" and bay_mode != "swarm_skybridge_f170":
		return false
	var lp := to_local(world_pos)
	return _wave_zone_box.has_point(lp)


func carry_velocity(_body: Node3D, _delta: float, cur_vel: Vector3) -> Vector3:
	# Smoothly glides the visitor up the wave escalator along local -Z
	var fwd := -global_transform.basis.z.normalized()
	var carry_speed := 1.85 if _wave_mode == "TRAVELING_ESCALATOR" else 1.25
	return Vector3(cur_vel.x + fwd.x * carry_speed, maxf(cur_vel.y, 0.85), cur_vel.z + fwd.z * carry_speed)


func release_carry(_body: Node3D) -> void:
	pass


func record_carry(_body: Node3D) -> void:
	pass


# --- Shared Material Refresh & Label Helpers ---------------------------------

func _inherited_bay_floor_material(fallback_grammar := "") -> StandardMaterial3D:
	var g := fallback_grammar if not fallback_grammar.is_empty() else str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	if _floor_index >= 47:
		return Ledger.full_floor_pavement_material_for_bay(_state, g)
	return Ledger.floor_tile_material(g)


func _refresh_tile_materials() -> void:
	var floor_mat := _inherited_bay_floor_material()
	for mi in _floor_skins:
		if is_instance_valid(mi):
			mi.material_override = floor_mat
	_refresh_status()


func _refresh_status() -> void:
	if _status_label == null:
		return
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var fp := str(_state.get("full_floor_pattern", "SERGELS_TORG"))
	var cs := str(_state.get("ceiling_frame_style", "PANTHEON_STEPPED_COFFERS")).left(12)
	match bay_mode:
		"monochrome_scaffold_f015":
			_status_label.text = "F015 EXPRESSION: Concrete + Scaffold (Pre-F031 Monochrome + Ada-Pink)"
		"color_light_trap_f033":
			_status_label.text = "F033 EXPRESSION: Concrete + Scaffold + Logic + Color (Chromatic Vault Light)"
		"tile_envelope_f040":
			_status_label.text = "F040 EXPRESSION: ... + Color + Tiles · ACTIVE: %s" % g
		"cloister_temple_f046":
			_status_label.text = "F045 EXPRESSION: ... + Color + Tiles + Arches · INHERITED: %s" % fp
		"chevron_curtain_f046":
			_status_label.text = "F047 EXPRESSION: ... + Tiles + Curtains · INHERITED: %s" % fp
		"force_jump_bay_f048":
			_status_label.text = "F048 EXPRESSION: ... + %s + Forces · LAUNCHES: %d" % [fp, _jump_count]
		"catenary_vault_f060":
			_status_label.text = "F060 EXPRESSION: ... + %s + Catenary · CEIL: %s" % [fp, cs]
		"wave_escalator_f066":
			_status_label.text = "F066 EXPRESSION: ... + %s + Waves · MODE: %s" % [fp, _wave_mode]
		"random_structure_f080":
			_status_label.text = "F080 EXPRESSION: ... + %s + Random · SEED: %d" % [fp, int(_state.get("arch_seed", 42))]
		"reactive_shader_bay_f105":
			_status_label.text = "F105 EXPRESSION: ... + %s + Shaders (Reactive Concrete)" % fp
		"boolean_carve_arch_f163":
			_status_label.text = "F163 EXPRESSION: ... + %s + Boolean · CUT: %s" % [fp, str(_state.get("boolean_cut_mode", "ARCH_CUT_ASYMMETRIC"))]
		"swarm_skybridge_f170":
			_status_label.text = "F170 EXPRESSION: ... + %s + Swarm · %d PADS (%s)" % [fp, _swarm_pads.size(), _swarm_mode]
		"prefab_builder_f213":
			_status_label.text = "F213 LAST-FLOOR FIELD [%d/%d] · %s · %s · EXPORT: %d B" % [_expression_level, Ledger.EXPRESSION_LAYERS.size(), fp, cs, _last_export_bytes]


func _add_label(text: String, at: Vector3, px := 0.0022, col := Color(0.95, 0.94, 0.90), rot_y := 0.0) -> Label3D:
	var lb := Label3D.new()
	lb.text = text
	lb.position = at
	lb.pixel_size = px
	lb.font_size = 34
	lb.modulate = col
	lb.outline_size = 6
	lb.outline_modulate = Color(0.05, 0.05, 0.06)
	lb.rotation_degrees.y = rot_y
	add_child(lb)
	return lb


func _add_light(at: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	add_child(l)
	return l


func _add_step_pad(title: String, at: Vector3, label_text: String, accent: Color, on_step: Callable) -> void:
	var pad := Geo.build_box(self, title, at, Vector3(1.5, 0.055, 0.68), Ledger.dark_steel_material(), false)
	var top_mat := StandardMaterial3D.new()
	top_mat.albedo_color = accent
	top_mat.emission_enabled = true
	top_mat.emission = accent
	top_mat.emission_energy_multiplier = 1.25
	var top_node := Geo.build_box(pad, "Top", Vector3(0.0, 0.032, 0.0), Vector3(1.38, 0.014, 0.56), top_mat, false)
	var lb := Label3D.new()
	lb.text = label_text
	lb.position = Vector3(0.0, 0.055, 0.0)
	lb.rotation_degrees.x = -90.0
	lb.pixel_size = 0.0018
	lb.font_size = 28
	lb.modulate = Color.WHITE
	lb.outline_size = 4
	pad.add_child(lb)
	# Desktop crosshair click + VR hand poke via native Void Tower PointerButton
	var pbtn := Area3D.new()
	pbtn.name = "Pointer_" + title
	pbtn.set_script(PointerButton)
	pbtn.set("button", NodePath("../" + str(top_node.name)))
	pbtn.set("displacement", Vector3(0.0, -0.008, 0.0))
	pbtn.collision_layer = 1 << 20
	pbtn.collision_mask = 393216
	pbtn.position = Vector3(0.0, 0.04, 0.0)
	var pcs := CollisionShape3D.new()
	var pbs := BoxShape3D.new()
	pbs.size = Vector3(1.42, 0.08, 0.60)
	pcs.shape = pbs
	pbtn.add_child(pcs)
	pad.add_child(pbtn)
	pbtn.connect("button_pressed", func(_b: Node) -> void: on_step.call())
	# Plus walk-over trigger for seamless movement
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 524288 | 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.5, 1.1, 0.72)
	cs.shape = bs
	cs.position = Vector3(0.0, 0.55, 0.0)
	area.add_child(cs)
	pad.add_child(area)
	area.body_entered.connect(func(b: Node) -> void:
		if b is CharacterBody3D:
			on_step.call()
	)


func _add_floor_skin_box(title: String, at: Vector3, sz: Vector3, mat: Material, solid := true) -> Node3D:
	var node := Geo.build_box(self, title, at, sz, mat, solid)
	var mi := node.get_child(0) as MeshInstance3D
	if mi != null:
		_floor_skins.append(mi)
	return node


func _build_ceiling_strip(width: float, length: float, ceiling_y: float, z_center: float, warmth := Color(0.95, 0.99, 0.96), energy := 2.4) -> void:
	# Light fair-faced brutalist concrete coffer tray + inherited F045 ceiling light frame grammar (F047+)!
	var dark_stone := Ledger.brutalist_concrete_material(Color(0.68, 0.67, 0.65))
	var light_stone := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var steel := Ledger.dark_steel_material()
	Geo.build_box(self, "CeilingTray", Vector3(0.0, ceiling_y + 0.12, z_center), Vector3(width + 0.5, 0.24, length), dark_stone, false)
	var strip_w := width * 0.48
	var coffer_mat := Ledger.luminous_coffer_material(warmth, energy)
	var tile_len := 2.8
	var count := maxi(1, int(round(length / tile_len)))
	var seg_l := (length - 0.6) / float(count)
	var cstyle := str(_state.get("ceiling_frame_style", "CHROMATIC_MONDRIAN_FRAMES")) if _floor_index >= 47 else "CHROMATIC_MONDRIAN_FRAMES"
	for i in range(count):
		var cz := z_center - (length - 0.6) * 0.5 + (float(i) + 0.5) * seg_l
		Geo.build_box(self, "LuminousCoffer_%d" % i, Vector3(0.0, ceiling_y - 0.01, cz), Vector3(strip_w, 0.05, seg_l - 0.14), coffer_mat, false)
		if cstyle == "SERGELS_TRIANGLE_LOUVERS":
			for li in range(3):
				var lz := cz + lerpf(-seg_l * 0.30, seg_l * 0.30, float(li) / 2.0)
				var fin := Geo.build_box(self, "InhLouver_%d_%d" % [i, li], Vector3(0.0, ceiling_y - 0.14, lz), Vector3(strip_w * 0.98, 0.22, 0.09), dark_stone, false)
				fin.rotation_degrees.y = 28.0 if (i % 2 == 0) else -28.0
		elif cstyle == "PANTHEON_STEPPED_COFFERS":
			Geo.build_box(self, "InhCofN_%d" % i, Vector3(0.0, ceiling_y - 0.12, cz - (seg_l - 0.18) * 0.45), Vector3(strip_w + 0.20, 0.20, 0.18), light_stone, false)
			Geo.build_box(self, "InhCofS_%d" % i, Vector3(0.0, ceiling_y - 0.12, cz + (seg_l - 0.18) * 0.45), Vector3(strip_w + 0.20, 0.20, 0.18), light_stone, false)
			Geo.build_box(self, "InhCofL_%d" % i, Vector3(-strip_w * 0.52, ceiling_y - 0.12, cz), Vector3(0.18, 0.20, seg_l - 0.14), light_stone, false)
			Geo.build_box(self, "InhCofR_%d" % i, Vector3( strip_w * 0.52, ceiling_y - 0.12, cz), Vector3(0.18, 0.20, seg_l - 0.14), light_stone, false)
		elif _floor_index >= 47:
			Geo.build_box(self, "InhMonX_%d" % i, Vector3(0.0, ceiling_y - 0.08, cz + 0.15), Vector3(strip_w, 0.09, 0.07), steel, false)
			Geo.build_box(self, "InhMonZ_%d" % i, Vector3(-0.22, ceiling_y - 0.08, cz), Vector3(0.07, 0.09, seg_l - 0.16), steel, false)
		_add_light(Vector3(0.0, ceiling_y - 0.35, cz), warmth, 1.55, 7.2)


# ===========================================================================
# BAY 1: F040 PatternFullSpace — 3-SURFACE TILE ENVELOPE (FLOOR + WALL + CEILING)
# ===========================================================================
func _build_tile_envelope_f040() -> void:
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var stone := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var niche_dark := Ledger.brutalist_concrete_material(Color(0.66, 0.65, 0.63))
	var floor_mat := Ledger.floor_tile_material(g)

	# Full bay tiled deck (4.4m x 9.6m, strictly shaft-safe in East Wing)
	_add_floor_skin_box("TileDeckFloor", Vector3(0.0, 0.025, 0.0), Vector3(4.3, 0.05, 9.6), floor_mat, true)
	# Woven crimson runner strip down the center
	Geo.build_box(self, "CentralRunner", Vector3(0.0, 0.054, -0.3), Vector3(1.55, 0.012, 8.2), Ledger.crimson_runner_material(), false)

	# Left & Right ashlar recessed niche walls framing the tile study bay (4.6m tall)
	Geo.build_recessed_niche_wall(self, "WallLeft", Vector3(-1.92, 0.0, 0.0), 9.4, 4.7, -1.0, 3, stone, niche_dark)
	Geo.build_recessed_niche_wall(self, "WallRight", Vector3(1.92, 0.0, 0.0), 9.4, 4.7, 1.0, 3, stone, niche_dark)

	# Semicircular threshold arch at north end framing the open Void sky
	Geo.build_arch_wall(self, "EntryArchNorth", Vector3(0.0, 0.0, -4.65), 4.3, 4.75, 0.42, 2.55, 3.65, "semicircular", stone, niche_dark, true)
	Geo.build_arch_wall(self, "EntryArchSouth", Vector3(0.0, 0.0, 4.65), 4.3, 4.75, 0.36, 3.15, 3.85, "semicircular", stone, niche_dark, true)

	# Subdivided luminous ceiling coffer strip overhead
	_build_ceiling_strip(4.1, 9.4, 4.72, 0.0, Color(0.95, 0.99, 0.94), 2.5)

	# Showcase the 4 tile swatches mounted inside the recessed wall niches!
	for i in range(Ledger.GRAMMAR_ORDER.size()):
		var gname: String = Ledger.GRAMMAR_ORDER[i]
		var side := -1.0 if i < 2 else 1.0
		var nz := -1.55 if (i % 2 == 0) else 1.55
		var swatch := Geo.build_box(self, "Swatch_%s" % gname, Vector3(side * 1.98, 2.05, nz), Vector3(0.08, 1.45, 1.35), Ledger.floor_tile_material(gname, Vector3(0.85, 0.85, 0.85)), false)
		var lb := Label3D.new()
		lb.text = gname
		lb.position = Vector3(-side * 0.08, -0.92, 0.0)
		lb.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
		lb.pixel_size = 0.0018
		lb.font_size = 26
		lb.modulate = Color(0.96, 0.92, 0.88)
		swatch.add_child(lb)

	# Also skin the skyscraper's full floor ceiling underside with a subtle coffered ceiling runner (shaft-safe!)
	_mount_floor_wide_ceiling_coffers()

	_add_label("F040 · 3-SURFACE TILE ENVELOPE (FLOOR + WALL + CEILING)", Vector3(0.0, 4.32, 4.35), 0.0020, Color(0.96, 0.95, 0.92))
	_status_label = _add_label("", Vector3(0.0, 0.82, -4.35), 0.0017, Color(0.98, 0.45, 0.68))
	_add_step_pad("PadCycleGrammar", Vector3(0.0, 0.055, 3.4), "STEP: CYCLE TILE GRAMMAR -> F046/F048/F066", Color(0.95, 0.25, 0.54), func() -> void: cycle_tile_grammar())
	_refresh_status()


func _mount_floor_wide_ceiling_coffers() -> void:
	# Mounts luminous ceiling coffer strips onto the structural ceiling underside along the north & south clear lanes (z = ±5.8, shaft-free!)
	var parent_floor := get_parent()
	while parent_floor != null and not parent_floor.has_meta("void_content_floor"):
		parent_floor = parent_floor.get_parent()
	if parent_floor == null or parent_floor.get_parent() == null:
		return
	var content_node := parent_floor.get_parent()
	if not ("building" in content_node):
		return
	var building: Node3D = content_node.building
	var fi := int(parent_floor.get_meta("void_content_floor"))
	if fi < 0 or fi >= building.floors.size():
		return
	_ceiling_envelope_root = Node3D.new()
	_ceiling_envelope_root.name = "TowerCeilingTileEnvelope"
	building.floors[fi].add_child(_ceiling_envelope_root)
	var coffer := Ledger.luminous_coffer_material(Color(0.95, 0.97, 0.94), 1.65)
	var trim := Ledger.brutalist_concrete_material(Color(0.30, 0.30, 0.295))
	for sz in [-5.8, 5.8]:
		for cx in [-10.0, 0.0, 10.0]:
			Geo.build_box(_ceiling_envelope_root, "CeilingFrame_%.0f_%.0f" % [cx, sz], Vector3(cx, 5.56, sz), Vector3(7.4, 0.08, 1.85), trim, false)
			Geo.build_box(_ceiling_envelope_root, "CeilingGlow_%.0f_%.0f" % [cx, sz], Vector3(cx, 5.51, sz), Vector3(6.9, 0.03, 1.45), coffer, false)


func _push_milestone_floor_quad(st: SurfaceTool, x0: float, z0: float, x1: float, z1: float, y: float) -> void:
	var a := Vector3(x0, y, z0)
	var b := Vector3(x1, y, z0)
	var c := Vector3(x1, y, z1)
	var d := Vector3(x0, y, z1)
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(x0, z0)); st.add_vertex(a)
	st.set_uv(Vector2(x1, z0)); st.add_vertex(b)
	st.set_uv(Vector2(x1, z1)); st.add_vertex(c)
	st.set_uv(Vector2(x0, z0)); st.add_vertex(a)
	st.set_uv(Vector2(x1, z1)); st.add_vertex(c)
	st.set_uv(Vector2(x0, z1)); st.add_vertex(d)


func _mount_milestone_3d_envelope_and_floor(mode_id: int) -> void:
	# Mounts full 42x18m frameless synthesis floor + shared Architectural3DEnvelope (14 coffers, 12 columns,
	# beam coves, 6 pointed-arch portals, animated velvet drapes & runners) onto F105, F163, and F170!
	_milestone_mode_id = mode_id
	var parent_floor := get_parent()
	while parent_floor != null and not parent_floor.has_meta("void_content_floor"):
		parent_floor = parent_floor.get_parent()
	if parent_floor == null or parent_floor.get_parent() == null:
		return
	var content_node := parent_floor.get_parent()
	if not ("building" in content_node):
		return
	var building: Node3D = content_node.building
	var fi := int(parent_floor.get_meta("void_content_floor"))
	if fi < 0 or fi >= building.floors.size():
		return
	if is_instance_valid(_ceiling_envelope_root):
		_ceiling_envelope_root.queue_free()
	_ceiling_envelope_root = Node3D.new()
	_ceiling_envelope_root.name = "Milestone3DEnvelope_F%03d" % fi
	building.floors[fi].add_child(_ceiling_envelope_root)

	# 1. Full 42x18m shaft-cut frameless architectural floor slab (y=0.015m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_push_milestone_floor_quad(st, -21.0, -9.0,  21.0, -3.0, 0.015)
	_push_milestone_floor_quad(st, -21.0,  3.0,  21.0,  9.0, 0.015)
	_push_milestone_floor_quad(st, -21.0, -3.0, -13.0,  3.0, 0.015)
	_push_milestone_floor_quad(st,  -7.0, -3.0,   7.0,  3.0, 0.015)
	_push_milestone_floor_quad(st,  13.0, -3.0,  21.0,  3.0, 0.015)
	_state = Ledger.state_for_floor(fi)
	_milestone_floor_mat = ShaderMaterial.new()
	_milestone_floor_mat.shader = SynthesisFloorShader
	Ledger.apply_pattern_config_to_shader(_milestone_floor_mat, _state)
	_milestone_floor_mat.set_shader_parameter("synthesis_mode", _milestone_mode_id)
	_milestone_floor_mat.set_shader_parameter("arch_seed", float(int(_state.get("arch_seed", 42))))
	var fl_mi := MeshInstance3D.new()
	fl_mi.name = "MilestonePatternFloor"
	fl_mi.mesh = st.commit()
	fl_mi.material_override = _milestone_floor_mat
	_ceiling_envelope_root.add_child(fl_mi)

	# 2. Shared 3D Envelope (14 coffers, 12 real columns, beam coves, 6 pointed arches, velvet drapes & runners!)
	var sp: Variant = building.get("spec")
	_milestone_envelope = Envelope3D.new()
	_milestone_envelope.name = "MilestoneArchitectural3DEnvelope"
	_ceiling_envelope_root.add_child(_milestone_envelope)
	_milestone_envelope.call("setup", fi, sp if typeof(sp) == TYPE_DICTIONARY else {}, _state)


func _on_tower_pattern_config_changed(st: Dictionary) -> void:
	if not is_inside_tree():
		return
	var eff := Ledger.state_for_floor(_floor_index)
	_state = eff
	if _milestone_floor_mat != null:
		Ledger.apply_pattern_config_to_shader(_milestone_floor_mat, eff)
		_milestone_floor_mat.set_shader_parameter("synthesis_mode", _milestone_mode_id)
	if is_instance_valid(_milestone_envelope):
		_milestone_envelope.call("apply_state", eff)
	if bay_mode == "prefab_builder_f213":
		sync_synthesis_from_ledger()


# ===========================================================================
# BAY 2: F046 Pattern_Temple (West Wing) — ASHLAR CLOISTER + NESTED POINTED VAULT (IMAGES 1 & 2)
# ===========================================================================
func _build_cloister_temple_f046() -> void:
	var g := str(_state.get("tile_grammar", "ASHLAR_CLOISTER"))
	var olive_stone := Ledger.brutalist_concrete_material(Color(0.82, 0.805, 0.78))
	var deep_stone := Ledger.brutalist_concrete_material(Color(0.62, 0.61, 0.59))
	var crimson_soffit := Ledger.brutalist_concrete_material(Color(0.80, 0.44, 0.38))
	var floor_mat := Ledger.floor_tile_material(g)

	# Full monumental corridor floor (4.4m wide x 12.0m long) + woven crimson runner straight down the center!
	_add_floor_skin_box("CloisterFloor", Vector3(0.0, 0.025, 0.0), Vector3(4.35, 0.05, 12.0), floor_mat, true)
	Geo.build_box(self, "CrimsonRunner", Vector3(0.0, 0.055, 0.0), Vector3(1.62, 0.012, 11.6), Ledger.crimson_runner_material(), false)

	# FRONT HALF (z = +5.9 -> +0.3): Ashlar Stone Cloister Corridor with recessed niches & luminous ceiling (Reference Image 1!)
	Geo.build_recessed_niche_wall(self, "CloisterWallL", Vector3(-1.95, 0.0, 3.05), 5.8, 4.55, -1.0, 2, olive_stone, deep_stone)
	Geo.build_recessed_niche_wall(self, "CloisterWallR", Vector3(1.95, 0.0, 3.05), 5.8, 4.55, 1.0, 2, olive_stone, deep_stone)
	_build_ceiling_strip(4.1, 5.8, 4.48, 3.05, Color(0.95, 1.0, 0.94), 3.1)
	# Entry portal framing the cloister
	Geo.build_arch_wall(self, "CloisterEntryArch", Vector3(0.0, 0.0, 5.85), 4.35, 4.65, 0.34, 3.1, 3.85, "semicircular", olive_stone, deep_stone, true)

	# BACK HALF (z = +0.1 -> -5.8): 3 NESTED POINTED GOTHIC/CATENARY ARCHES + TRAPPED CRIMSON VAULT WASH (Reference Image 2!)
	# Enclosed vaulted ceiling & masonry side walls creating a true dark light-trap chamber
	Geo.build_box(self, "VaultSideL", Vector3(-2.06, 2.48, -2.85), Vector3(0.24, 4.96, 6.0), olive_stone, true)
	Geo.build_box(self, "VaultSideR", Vector3(2.06, 2.48, -2.85), Vector3(0.24, 4.96, 6.0), olive_stone, true)
	Geo.build_box(self, "VaultRoof", Vector3(0.0, 4.96, -2.85), Vector3(4.36, 0.22, 6.0), deep_stone, false)

	# Low stone plinth blocks flanking the first pointed arch (straight out of Reference Image 2!)
	Geo.build_box(self, "ArchPlinthL", Vector3(-1.42, 0.62, 0.15), Vector3(0.96, 1.24, 0.82), olive_stone, true)
	Geo.build_box(self, "ArchPlinthR", Vector3(1.42, 0.62, 0.15), Vector3(0.96, 1.24, 0.82), olive_stone, true)

	# Arch 1 (Outer pointed arch)
	Geo.build_arch_wall(self, "PointedArch1", Vector3(0.0, 0.0, 0.0), 4.35, 4.95, 0.48, 2.62, 4.25, "pointed", olive_stone, deep_stone, true)
	# Arch 2 (Middle pointed arch — catches the intense trapped crimson/vermilion ceiling wash!)
	Geo.build_arch_wall(self, "PointedArch2", Vector3(0.0, 0.0, -2.15), 4.35, 4.95, 0.56, 2.15, 3.82, "pointed", olive_stone, crimson_soffit, true)
	# Arch 3 (Inner pointed arch framing the misty bright portal!)
	Geo.build_arch_wall(self, "PointedArch3", Vector3(0.0, 0.0, -4.15), 4.35, 4.95, 0.46, 1.65, 3.20, "pointed", olive_stone, deep_stone, true)

	# THE SIGNATURE TRAPPED VERMILION / CRIMSON VAULT LIGHT WASH between Arch 1 & Arch 2 (Image 2!)
	_add_light(Vector3(0.0, 3.72, -1.08), Color(1.0, 0.22, 0.10), 6.2, 6.4)
	_add_light(Vector3(0.0, 3.15, -2.15), Color(0.98, 0.18, 0.12), 3.2, 4.6)
	# Subtle backlit red-orange soffit glow bar hidden high in the vault
	var vault_glow := StandardMaterial3D.new()
	vault_glow.albedo_color = Color(1.0, 0.24, 0.12)
	vault_glow.emission_enabled = true
	vault_glow.emission = Color(1.0, 0.20, 0.08)
	vault_glow.emission_energy_multiplier = 3.2
	Geo.build_box(self, "TrappedVaultEmitter", Vector3(0.0, 4.78, -1.10), Vector3(1.85, 0.06, 1.45), vault_glow, false)

	# Glowing white hazy threshold portal at the far end (Image 2!)
	Geo.build_mist_portal(self, "MistyPortalGlow", Vector3(0.0, 1.45, -5.65), 1.55, 1.75, Color(0.95, 1.0, 0.97), 0.94)
	Geo.build_mist_portal(self, "MistHazeVeil", Vector3(0.0, 2.25, -4.95), 3.6, 4.3, Color(0.56, 0.64, 0.58), 0.22)
	_add_light(Vector3(0.0, 1.55, -5.15), Color(0.92, 0.98, 0.95), 2.8, 5.2)

	_status_label = _add_label("", Vector3(0.0, 4.42, 5.58), 0.0017, Color(0.94, 0.92, 0.88))
	_refresh_status()


# ===========================================================================
# BAY 3: F046 Pattern_Temple (East Wing) — SCAFFOLD ATELIER -> ASYMMETRIC ARCH + CHEVRON + CURTAINS (IMAGE 3)
# ===========================================================================
func _build_chevron_curtain_f046() -> void:
	var timber := Ledger.scaffold_timber_material()
	var steel := Ledger.dark_steel_material()
	var dark_wall := Ledger.brutalist_concrete_material(Color(0.30, 0.30, 0.295))
	var inherited_mat := _inherited_bay_floor_material("CHEVRON_LODGE")
	var velvet := Ledger.crimson_velvet_material()

	# FRONT HALF (z = +4.5 -> +1.0): Timber & Steel Scaffold Study Atelier + Stone-to-Cloth Inherited Swatch Tapestry!
	Geo.build_scaffold_frame_bay(self, "ScaffoldStudyBay", Vector3(0.0, 0.0, 2.75), 4.15, 4.75, 3.3, timber, steel, -1.0)
	Geo.build_box(self, "StudyBench", Vector3(-1.42, 0.45, 2.75), Vector3(0.95, 0.90, 2.0), timber, true)
	# Framed Stone-to-Cloth Tapestry carrying the exact F042-F046 pattern from hard floor tile into woven cloth!
	var tap_mat := inherited_mat.duplicate() as StandardMaterial3D
	tap_mat.uv1_world_triplanar = false
	tap_mat.uv1_triplanar = true
	tap_mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
	Geo.build_box(self, "TapestryFrame", Vector3(1.88, 2.35, 2.75), Vector3(0.08, 2.35, 2.15), steel, false)
	Geo.build_box(self, "TapestryCloth", Vector3(1.83, 2.35, 2.75), Vector3(0.04, 2.18, 1.98), tap_mat, false)
	_add_light(Vector3(0.0, 3.8, 2.75), Color(1.0, 0.82, 0.56), 2.2, 6.8)

	# FULL INHERITED PATTERN FLOOR streaming across the threshold into the curtain chamber!
	_add_floor_skin_box("ChevronFloorMain", Vector3(0.0, 0.028, 0.0), Vector3(4.3, 0.056, 9.2), inherited_mat, true)

	# ENCLOSED DARK CHAMBER + ASYMMETRIC CUT ARCHWAY (Reference Image 3!)
	Geo.build_box(self, "ChamberSideL", Vector3(-2.06, 2.48, -1.85), Vector3(0.24, 4.96, 5.5), dark_wall, true)
	Geo.build_box(self, "ChamberSideR", Vector3(2.06, 2.48, -1.85), Vector3(0.24, 4.96, 5.5), dark_wall, true)
	Geo.build_box(self, "ChamberRoof", Vector3(0.0, 4.96, -1.85), Vector3(4.36, 0.22, 5.5), dark_wall, false)

	# Signature Asymmetric Cut Archway at z = +0.75 (pitched gable left, sweeping curved vault right!)
	Geo.build_arch_wall(self, "AsymmetricCutArch", Vector3(0.0, 0.0, 0.75), 4.35, 4.95, 0.58, 2.75, 4.28, "asymmetric", dark_wall, dark_wall, true)

	# Deep pleated crimson velvet curtains enclosing the back sanctum (Reference Image 3!)
	Geo.build_pleated_curtain(self, "BackCurtain", Vector3(0.0, 0.06, -4.35), 4.05, 4.78, velvet, 13, 0.16)
	var c_left := Geo.build_pleated_curtain(self, "SideCurtainL", Vector3(-1.78, 0.06, -2.0), 4.4, 4.78, velvet, 10, 0.12)
	c_left.rotation_degrees.y = 90.0
	var c_right := Geo.build_pleated_curtain(self, "SideCurtainR", Vector3(1.78, 0.06, -2.0), 4.4, 4.78, velvet, 10, 0.12)
	c_right.rotation_degrees.y = -90.0

	# Atmospheric mist veil + warm crimson-amber theatrical lighting inside the curtain room
	Geo.build_mist_portal(self, "CurtainMistVeil", Vector3(0.0, 2.35, -2.95), 3.8, 4.5, Color(0.20, 0.28, 0.25), 0.30)
	_add_light(Vector3(0.0, 3.65, -3.45), Color(1.0, 0.22, 0.18), 4.8, 7.2)
	_add_light(Vector3(0.0, 1.9, -0.35), Color(0.98, 0.72, 0.44), 2.1, 6.2)

	_status_label = _add_label("", Vector3(0.0, 4.45, 4.35), 0.0017, Color(0.98, 0.84, 0.62))
	_refresh_status()


# ===========================================================================
# BAY 4: F048 Vectors_Act1_WhatAVectorIs — TILED ARCH CORRIDOR -> FORCE JUMP PAD -> SCAFFOLD MEZZANINE
# ===========================================================================
func _build_force_jump_bay_f048() -> void:
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var stone := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.64, 0.63, 0.61))
	var timber := Ledger.scaffold_timber_material()
	var steel := Ledger.dark_steel_material()
	var pink := Ledger.ada_pink_glow_material(2.4)

	# Full tiled approach floor inheriting F042-F046 full-floor pattern, scale & rotation!
	_add_floor_skin_box("ForceBayFloor", Vector3(0.0, 0.025, 0.0), Vector3(4.35, 0.05, 12.0), _inherited_bay_floor_material(g), true)

	# Entry arched threshold + luminous coffered ceiling over the approach lane (z = +5.6 -> +2.0)
	Geo.build_arch_wall(self, "ForceEntryArch", Vector3(0.0, 0.0, 5.65), 4.35, 4.85, 0.40, 2.85, 3.95, "semicircular", stone, deep, true)
	Geo.build_recessed_niche_wall(self, "ForceApproachL", Vector3(-1.95, 0.0, 3.8), 3.6, 4.8, -1.0, 1, stone, deep)
	Geo.build_recessed_niche_wall(self, "ForceApproachR", Vector3(1.95, 0.0, 3.8), 3.6, 4.8, 1.0, 1, stone, deep)
	_build_ceiling_strip(4.0, 3.8, 4.80, 3.8, Color(0.95, 0.98, 0.95), 2.2)

	# LIVE FORCE JUMP PAD AT z = +0.95 (glowing Ada-pink chevron vector emitter!)
	var pad_base := Geo.build_box(self, "ForceJumpPadBase", Vector3(0.0, 0.09, 0.95), Vector3(2.4, 0.14, 2.1), steel, true)
	_jump_pad_glow = Geo.build_box(pad_base, "ForcePadCore", Vector3(0.0, 0.075, 0.0), Vector3(2.05, 0.025, 1.75), pink, false).get_child(0) as MeshInstance3D
	# Three glowing directional force chevron arrows on the pad
	for ci in range(3):
		var cz := 0.55 - float(ci) * 0.52
		var bar_l := Geo.build_box(pad_base, "ChevL_%d" % ci, Vector3(-0.32, 0.095, cz), Vector3(0.68, 0.025, 0.10), Ledger.luminous_coffer_material(Color.WHITE, 2.8), false)
		bar_l.rotation_degrees.y = -28.0
		var bar_r := Geo.build_box(pad_base, "ChevR_%d" % ci, Vector3(0.32, 0.095, cz), Vector3(0.68, 0.025, 0.10), Ledger.luminous_coffer_material(Color.WHITE, 2.8), false)
		bar_r.rotation_degrees.y = 28.0
	_add_light(Vector3(0.0, 0.75, 0.95), Color(0.98, 0.26, 0.56), 3.4, 6.2)

	# Parabolic ballistic trajectory arc markers visualizing the exact launch curve onto the elevated deck!
	var dot_mesh := SphereMesh.new()
	dot_mesh.radius = 0.085
	dot_mesh.height = 0.17
	for i in range(11):
		var t := float(i + 1) / 12.0
		var pz := lerpf(0.75, -3.15, t)
		var py := 0.25 + 2.35 * t + 1.55 * sin(t * PI)
		var dm := MeshInstance3D.new()
		dm.name = "ArcDot_%d" % i
		dm.mesh = dot_mesh
		dm.material_override = pink
		dm.position = Vector3(0.0, py, pz)
		add_child(dm)
		_jump_arc_dots.append(dm)

	# Real Area3D physics launcher on the jump pad
	var launch_area := Area3D.new()
	launch_area.name = "ForceLaunchTrigger"
	launch_area.position = Vector3(0.0, 0.65, 0.95)
	launch_area.collision_layer = 0
	launch_area.collision_mask = 524288 | 1
	var lcs := CollisionShape3D.new()
	var lbs := BoxShape3D.new()
	lbs.size = Vector3(2.2, 1.2, 1.9)
	lcs.shape = lbs
	launch_area.add_child(lcs)
	add_child(launch_area)
	launch_area.body_entered.connect(func(b: Node) -> void:
		if b is CharacterBody3D and _jump_cooldown <= 0.0:
			trigger_force_launch(b as Node3D)
	)

	# ELEVATED TIMBER/STEEL SCAFFOLD STUDY MEZZANINE (y = +2.35m, z = -4.2) catching the jump!
	Geo.build_scaffold_frame_bay(self, "ElevatedScaffoldMezzanine", Vector3(0.0, 0.0, -4.15), 4.2, 4.75, 3.4, timber, steel, 2.35)
	# Warm study lantern & desk on the elevated deck
	Geo.build_box(self, "MezzanineDesk", Vector3(0.0, 2.75, -5.25), Vector3(1.85, 0.80, 0.72), timber, true)
	_add_light(Vector3(0.0, 3.85, -4.2), Color(1.0, 0.86, 0.64), 2.8, 7.0)
	# Accessible side stepping blocks along x = +1.72 so visitors who prefer walking over jumping can still climb up!
	for si in range(7):
		var frac := float(si) / 6.0
		Geo.build_box(self, "AccessStep_%d" % si, Vector3(1.75, 0.17 + frac * 1.96, -0.35 - frac * 2.2), Vector3(0.66, 0.24, 0.36), timber, true)

	_add_label("F048 · FORCE JUMP PAD -> SCAFFOLD MEZZANINE", Vector3(0.0, 4.35, 5.25), 0.0020, Color(0.96, 0.95, 0.92))
	_status_label = _add_label("", Vector3(0.0, 3.45, -5.45), 0.0017, Color(0.98, 0.42, 0.66))
	_refresh_status()


# ===========================================================================
# BAY 5: F066 WaveFunctions_Pendulum — CHEVRON WAVEFUNCTION ESCALATOR + VAULTED BALCONY
# ===========================================================================
func _build_wave_escalator_f066() -> void:
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var olive_stone := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep_stone := Ledger.brutalist_concrete_material(Color(0.64, 0.63, 0.61))
	var crimson_soffit := Ledger.brutalist_concrete_material(Color(0.80, 0.44, 0.38))
	var step_mat := _inherited_bay_floor_material(g)
	var pink := Ledger.ada_pink_glow_material(1.9)
	var steel := Ledger.dark_steel_material()
	var timber := Ledger.scaffold_timber_material()

	# Entry apron & tiled base
	_add_floor_skin_box("WaveEntryFloor", Vector3(0.0, 0.025, 4.6), Vector3(4.3, 0.05, 2.2), step_mat, true)

	# Side balustrades & luminous subdivided ceiling strip overarching the escalator!
	Geo.build_box(self, "EscalatorWallL", Vector3(-2.0, 2.45, -0.2), Vector3(0.26, 4.9, 11.4), olive_stone, true)
	Geo.build_box(self, "EscalatorWallR", Vector3(2.0, 2.45, -0.2), Vector3(0.26, 4.9, 11.4), olive_stone, true)
	_build_ceiling_strip(4.0, 11.0, 4.86, -0.2, Color(0.95, 0.99, 0.96), 2.5)

	# Entry & Exit pointed arches with trapped crimson vault glow at the crest!
	Geo.build_arch_wall(self, "WaveEntryArch", Vector3(0.0, 0.0, 5.45), 4.3, 4.92, 0.36, 3.15, 4.15, "pointed", olive_stone, deep_stone, true)
	Geo.build_arch_wall(self, "WaveCrestArch", Vector3(0.0, 0.0, -3.15), 4.3, 4.92, 0.44, 2.75, 4.35, "pointed", olive_stone, crimson_soffit, true)
	_add_light(Vector3(0.0, 4.15, -3.65), Color(1.0, 0.24, 0.14), 4.6, 6.2)

	# 22 LIVE KINEMATIC CHEVRON-TILED WAVEFUNCTION ESCALATOR STEPS (z = +3.55 -> -2.75, y = 0.08 -> 2.38 m)
	var step_count := 22
	var z_start := 3.55
	var z_end := -2.75
	var step_d := absf(z_end - z_start) / float(step_count)
	for i in range(step_count):
		var frac := float(i) / float(step_count - 1)
		var sz := lerpf(z_start, z_end, frac)
		var base_y := lerpf(0.09, 2.36, frac)
		var body := AnimatableBody3D.new()
		body.name = "WaveStep_%02d" % i
		body.sync_to_physics = false
		body.position = Vector3(0.0, base_y, sz)
		add_child(body)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.52, 0.16, step_d + 0.06)
		mi.mesh = bm
		mi.material_override = step_mat
		body.add_child(mi)
		_floor_skins.append(mi)
		# Crisp glowing Ada-pink wave nosing along the front lip of each step!
		var lip := MeshInstance3D.new()
		var lbm := BoxMesh.new()
		lbm.size = Vector3(3.48, 0.025, 0.03)
		lip.mesh = lbm
		lip.material_override = pink
		lip.position = Vector3(0.0, 0.08, (step_d + 0.06) * 0.5)
		body.add_child(lip)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(3.52, 0.16, step_d + 0.06)
		cs.shape = bs
		body.add_child(cs)
		_wave_steps.append(body)
		_wave_step_base_y.append(base_y)

	# Raised Vaulted Study Balcony at the top of the wave escalator (y = +2.42 m, z = -4.4)
	Geo.build_scaffold_frame_bay(self, "WaveBalconyFrame", Vector3(0.0, 0.0, -4.45), 4.0, 4.82, 2.7, timber, steel, 2.42)
	Geo.build_mist_portal(self, "BalconyHorizonGlow", Vector3(0.0, 3.65, -5.72), 2.5, 2.1, Color(0.95, 0.99, 0.96), 0.78)

	_add_label("F066 · WAVEFUNCTION ESCALATOR (y = slope + A·sin(kx − ωt))", Vector3(0.0, 4.48, 5.15), 0.0019, Color(0.96, 0.95, 0.92))
	_status_label = _add_label("", Vector3(0.0, 3.68, -5.45), 0.0016, Color(0.98, 0.44, 0.68))
	_add_step_pad("PadCycleWave", Vector3(0.0, 0.055, 4.65), "STEP: CYCLE WAVE HARMONIC", Color(0.95, 0.25, 0.54), func() -> void: cycle_wave_mode())
	_update_wave_steps()
	_refresh_status()


# ===========================================================================
# BAY 6: F015 Trans_Translation — PRE-F031 MONOCHROME BRUTALIST SCAFFOLD STUDY ROOM
# ===========================================================================
func _build_monochrome_scaffold_f015() -> void:
	# Strict pre-F031 palette: black / graphite / brutalist raw concrete / off-white + single Ada-pink threshold mark
	var concrete := Ledger.brutalist_concrete_material(Color(0.86, 0.86, 0.855))
	var deep := Ledger.brutalist_concrete_material(Color(0.66, 0.66, 0.655))
	var slab := Ledger.brutalist_concrete_material(Color(0.76, 0.76, 0.755))
	var ash_wood := Ledger.ash_timber_material()
	var steel := Ledger.dark_steel_material()
	var pink := Ledger.ada_pink_glow_material(2.4)

	Geo.build_box(self, "MonoFloor", Vector3(0.0, 0.025, 0.0), Vector3(4.3, 0.05, 9.6), slab, true)
	# Single razor-sharp Ada-pink datum line running down the raw concrete study corridor!
	Geo.build_box(self, "AdaPinkDatum", Vector3(0.0, 0.055, 0.0), Vector3(0.11, 0.012, 9.2), pink, false)

	# Brutalist recessed niche walls on both sides + crisp white luminous skylight coffer strip
	Geo.build_recessed_niche_wall(self, "MonoWallL", Vector3(-1.92, 0.0, 0.0), 9.4, 4.65, -1.0, 3, concrete, deep)
	Geo.build_recessed_niche_wall(self, "MonoWallR", Vector3(1.92, 0.0, 0.0), 9.4, 4.65, 1.0, 3, concrete, deep)
	_build_ceiling_strip(4.0, 9.2, 4.62, 0.0, Color(0.96, 0.96, 0.96), 2.8)

	# Raw entry & exit brutalist arches framing the monochrome interior
	Geo.build_arch_wall(self, "MonoEntryArch", Vector3(0.0, 0.0, 4.65), 4.3, 4.72, 0.36, 3.05, 3.85, "semicircular", concrete, deep, true)
	Geo.build_arch_wall(self, "MonoExitArch", Vector3(0.0, 0.0, -4.65), 4.3, 4.72, 0.42, 2.45, 3.60, "semicircular", concrete, deep, true)
	# Ada-pink inner threshold band lining the far portal
	Geo.build_box(self, "PortalPinkBand", Vector3(0.0, 3.68, -4.40), Vector3(2.45, 0.05, 0.05), pink, false)

	# Walk-through Graphite Steel & Desaturated Ash-Timber Study Scaffold inside the concrete room!
	Geo.build_scaffold_frame_bay(self, "MonoScaffoldFrame", Vector3(0.0, 0.0, -0.4), 3.25, 4.35, 3.8, ash_wood, steel, -1.0)
	Geo.build_box(self, "MonoStudyDeskL", Vector3(-1.22, 0.42, -0.4), Vector3(0.75, 0.84, 2.1), ash_wood, true)
	Geo.build_box(self, "MonoStudyDeskR", Vector3(1.22, 0.42, -0.4), Vector3(0.75, 0.84, 2.1), ash_wood, true)

	_add_label("F015 · PRE-F031 BRUTALIST SCAFFOLD STUDY (ZERO CHROMA + ADA-PINK)", Vector3(0.0, 4.28, 4.32), 0.0018, Color(0.95, 0.95, 0.95))
	_status_label = _add_label("", Vector3(0.0, 0.86, -4.25), 0.0016, Color(0.96, 0.32, 0.58))
	_refresh_status()


# ===========================================================================
# BAY 7: F080 Random_Remove — SEEDED BRUTALIST RANDOM STUDY LABYRINTH
# ===========================================================================
func _build_random_structure_f080() -> void:
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var seed_val := int(_state.get("arch_seed", 42))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	_generated_arch_summary.clear()

	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.64, 0.63, 0.61))
	var velvet := Ledger.crimson_velvet_material()
	var floor_mat := _inherited_bay_floor_material(g)

	# Full inherited tiled floor (4.3m x 10.8m)
	_add_floor_skin_box("RandomFloor", Vector3(0.0, 0.025, 0.0), Vector3(4.3, 0.05, 10.8), floor_mat, true)
	Geo.build_box(self, "RandomSideL", Vector3(-2.04, 2.45, 0.0), Vector3(0.24, 4.90, 10.8), concrete, true)
	Geo.build_box(self, "RandomSideR", Vector3(2.04, 2.45, 0.0), Vector3(0.24, 4.90, 10.8), concrete, true)
	_build_ceiling_strip(4.0, 10.6, 4.86, 0.0, Color(0.96, 0.98, 0.95), 2.1)

	var arch_styles: Array[String] = ["semicircular", "pointed", "asymmetric"]
	var wash_palette: Array[Color] = [
		Color(1.0, 0.22, 0.12),   # Vermilion vault wash
		Color(0.98, 0.25, 0.54),  # Ada-pink wash
		Color(1.0, 0.68, 0.24),   # Amber gold wash
		Color(0.75, 0.92, 0.98),  # Cool mist wash
	]

	# Generate 4 stochastic architectural bays along Z (+3.8 -> -4.4)
	var bay_zs: Array[float] = [3.6, 1.0, -1.6, -4.2]
	for bi in range(bay_zs.size()):
		var bz: float = bay_zs[bi]
		var style: String = arch_styles[rng.randi() % arch_styles.size()]
		_generated_arch_summary.append(style.substr(0, 4).to_upper())
		var open_w: float = rng.randf_range(2.15, 2.85)
		var open_h: float = rng.randf_range(3.55, 4.35)
		var wash_col: Color = wash_palette[rng.randi() % wash_palette.size()]
		var soffit_mat := Ledger.brutalist_concrete_material(wash_col.lerp(Color(0.45, 0.45, 0.45), 0.55))

		Geo.build_arch_wall(self, "RandArch_%d" % bi, Vector3(0.0, 0.0, bz), 4.3, 4.9, 0.42, open_w, open_h, style, concrete, soffit_mat, true)
		_add_light(Vector3(0.0, 3.85, bz - 0.8), wash_col, 3.2, 5.4)

		# 10-PRINT stochastic concrete baffle OR pleated crimson curtain pocket between arches (always leaving a clean walk lane!)
		if bi < bay_zs.size() - 1:
			var mid_z := bz - 1.3
			var coin := rng.randi() % 3
			var side := -1.0 if (rng.randi() % 2 == 0) else 1.0
			if coin == 0:
				# 10-PRINT diagonal brutalist baffle wall partial partition
				var baf := Geo.build_box(self, "RandBaffle_%d" % bi, Vector3(side * 1.15, 2.2, mid_z), Vector3(1.55, 4.4, 0.22), deep, true)
				baf.rotation_degrees.y = side * 24.0
			elif coin == 1:
				# Pleated crimson velvet curtain alcove hugging one side
				var curt := Geo.build_pleated_curtain(self, "RandCurtain_%d" % bi, Vector3(side * 1.72, 0.06, mid_z), 2.35, 4.72, velvet, 7, 0.12)
				curt.rotation_degrees.y = 90.0 if side < 0.0 else -90.0
			else:
				# Recessed brutalist display plinth + warm beacon cube
				Geo.build_box(self, "RandPlinth_%d" % bi, Vector3(side * 1.32, 0.65, mid_z), Vector3(0.95, 1.30, 0.95), deep, true)

	Geo.build_mist_portal(self, "RandFarPortal", Vector3(0.0, 1.85, -5.25), 2.4, 3.4, Color(0.94, 0.98, 0.96), 0.86)
	_add_label("F080 · SEEDED RANDOM BRUTALIST LABYRINTH (SEED %d)" % seed_val, Vector3(0.0, 4.42, 4.95), 0.0019, Color(0.96, 0.95, 0.92))
	_status_label = _add_label("", Vector3(0.0, 0.88, -4.92), 0.0016, Color(0.98, 0.44, 0.68))
	_add_step_pad("PadRollSeed", Vector3(0.0, 0.055, 4.65), "STEP: ROLL RANDOM ARCHITECTURE SEED", Color(0.95, 0.25, 0.54), func() -> void: roll_arch_seed())
	_refresh_status()


# ===========================================================================
# BAY 8: F163 Boolean_Works — BRUTALIST BOOLEAN-CARVED ARCHWAY MONOLITH
# ===========================================================================
func _build_boolean_carve_arch_f163() -> void:
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var cut_mode := str(_state.get("boolean_cut_mode", "ARCH_CUT_ASYMMETRIC"))
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.62, 0.61, 0.59))
	var cut_edge_mat := Ledger.brutalist_concrete_material(Color(0.80, 0.42, 0.52))
	var pink := Ledger.ada_pink_glow_material(2.5)
	var floor_mat := _inherited_bay_floor_material(g)

	# Full inherited tiled floor slab (4.3m x 9.0m centered between Shaft A & Shaft B!)
	_add_floor_skin_box("BooleanFloor", Vector3(0.0, 0.025, 0.0), Vector3(4.3, 0.05, 9.0), floor_mat, true)
	Geo.build_box(self, "BooleanRunner", Vector3(0.0, 0.054, 0.0), Vector3(1.55, 0.012, 8.6), Ledger.crimson_runner_material(), false)

	match cut_mode:
		"SOLID_MONOLITH":
			# Uncarved raw brutalist concrete monolith blocking passage — shows the solid BEFORE subtraction!
			Geo.build_box(self, "UncarvedMonolith", Vector3(0.0, 2.42, -0.4), Vector3(4.2, 4.84, 5.4), concrete, true)
			# Glowing Ada-pink subtraction preview outline etched on the front face
			Geo.build_box(self, "CutPreviewL", Vector3(-1.32, 2.0, 2.34), Vector3(0.06, 3.9, 0.05), pink, false)
			Geo.build_box(self, "CutPreviewR", Vector3(1.32, 2.0, 2.34), Vector3(0.06, 3.9, 0.05), pink, false)
			Geo.build_box(self, "CutPreviewTop", Vector3(0.0, 3.95, 2.34), Vector3(2.70, 0.06, 0.05), pink, false)
			_add_light(Vector3(0.0, 2.4, 3.1), Color(0.98, 0.28, 0.56), 2.8, 6.2)
		"TRIPLE_PORTAL_PIERCE":
			# Subtracts 3 stacked pointed & semicircular voids straight through the monolith!
			Geo.build_box(self, "MonoSideL", Vector3(-2.02, 2.44, -0.4), Vector3(0.26, 4.88, 6.2), concrete, true)
			Geo.build_box(self, "MonoSideR", Vector3(2.02, 2.44, -0.4), Vector3(0.26, 4.88, 6.2), concrete, true)
			Geo.build_box(self, "MonoRoof", Vector3(0.0, 4.84, -0.4), Vector3(4.3, 0.24, 6.2), deep, false)
			Geo.build_arch_wall(self, "PierceArch1", Vector3(0.0, 0.0, 2.2), 4.3, 4.88, 0.85, 2.75, 4.2, "asymmetric", concrete, cut_edge_mat, true)
			Geo.build_arch_wall(self, "PierceArch2", Vector3(0.0, 0.0, -0.4), 4.3, 4.88, 0.95, 2.25, 3.7, "pointed", concrete, cut_edge_mat, true)
			Geo.build_arch_wall(self, "PierceArch3", Vector3(0.0, 0.0, -3.0), 4.3, 4.88, 0.85, 1.85, 3.2, "semicircular", concrete, cut_edge_mat, true)
			_add_light(Vector3(0.0, 3.6, 0.9), Color(0.98, 0.24, 0.54), 5.2, 6.6)
			_add_light(Vector3(0.0, 3.4, -1.7), Color(1.0, 0.24, 0.14), 4.8, 6.4)
		"SKY_OCULUS_CARVE":
			# Subtracts an open luminous sky oculus from the roof + wide asymmetric canyon through the monolith!
			Geo.build_arch_wall(self, "OculusFront", Vector3(0.0, 0.0, 2.2), 4.3, 4.88, 0.72, 2.85, 4.3, "asymmetric", concrete, cut_edge_mat, true)
			Geo.build_arch_wall(self, "OculusBack", Vector3(0.0, 0.0, -3.0), 4.3, 4.88, 0.72, 2.85, 4.3, "asymmetric", concrete, cut_edge_mat, true)
			Geo.build_box(self, "OculusWallL", Vector3(-1.95, 2.44, -0.4), Vector3(0.40, 4.88, 4.8), concrete, true)
			Geo.build_box(self, "OculusWallR", Vector3(1.95, 2.44, -0.4), Vector3(0.40, 4.88, 4.8), concrete, true)
			# Carve glowing sky-oculus collar in the center ceiling slab
			Geo.build_box(self, "OculusCollarN", Vector3(0.0, 4.78, -2.0), Vector3(3.6, 0.22, 1.2), deep, false)
			Geo.build_box(self, "OculusCollarS", Vector3(0.0, 4.78, 1.2), Vector3(3.6, 0.22, 1.2), deep, false)
			Geo.build_box(self, "OculusLightRing", Vector3(0.0, 4.72, -0.4), Vector3(2.2, 0.06, 2.0), Ledger.luminous_coffer_material(Color(0.96, 0.99, 1.0), 3.4), false)
			_add_light(Vector3(0.0, 3.9, -0.4), Color(0.95, 0.98, 1.0), 4.2, 7.5)
		_:
			# ARCH_CUT_ASYMMETRIC: Thick 5.6m monumental brutalist tunnel carved cleanly with a dramatic asymmetric arch profile + Ada-pink cut reveal!
			Geo.build_arch_wall(self, "CarvedFront", Vector3(0.0, 0.0, 1.85), 4.3, 4.88, 1.35, 2.75, 4.25, "asymmetric", concrete, cut_edge_mat, true)
			Geo.build_arch_wall(self, "CarvedMid", Vector3(0.0, 0.0, -0.45), 4.3, 4.88, 1.45, 2.45, 3.95, "asymmetric", concrete, cut_edge_mat, true)
			Geo.build_arch_wall(self, "CarvedBack", Vector3(0.0, 0.0, -2.75), 4.3, 4.88, 1.35, 2.15, 3.65, "asymmetric", concrete, cut_edge_mat, true)
			# Subtle recessed pink laser-cut indicator bars framing the carved thickness
			Geo.build_box(self, "CutLineL", Vector3(-1.39, 1.85, 2.54), Vector3(0.04, 3.4, 0.04), pink, false)
			Geo.build_box(self, "CutLineR", Vector3(1.39, 1.35, 2.54), Vector3(0.04, 2.4, 0.04), pink, false)
			_add_light(Vector3(0.0, 3.55, 0.70), Color(0.98, 0.24, 0.54), 5.6, 6.8)
			_add_light(Vector3(0.0, 3.25, -1.60), Color(1.0, 0.22, 0.14), 4.6, 6.2)

	Geo.build_mist_portal(self, "BooleanFarGlow", Vector3(0.0, 1.75, -4.35), 2.2, 3.2, Color(0.95, 0.99, 0.97), 0.85)
	_add_label("F163 · BOOLEAN-CARVED BRUTALIST MONOLITH (%s)" % cut_mode, Vector3(0.0, 4.48, 3.85), 0.0019, Color(0.96, 0.95, 0.92))
	_status_label = _add_label("", Vector3(0.0, 0.85, -3.95), 0.0016, Color(0.98, 0.44, 0.68))
	_add_step_pad("PadCycleBoolean", Vector3(0.0, 0.055, 3.75), "STEP: CARVE BOOLEAN OPENING", Color(0.95, 0.25, 0.54), func() -> void: cycle_boolean_cut())
	_refresh_status()


# ===========================================================================
# BAY 9: F213 Primitives_Prefab_Test — LAST-FLOOR ADDITIVE EXPRESSION FIELD (1/10 -> 10/10)
# ===========================================================================
func _make_layer(idx: int, title: String) -> Node3D:
	var n := Node3D.new()
	n.name = "ExprLayer_%02d_%s" % [idx, title]
	add_child(n)
	_expression_layer_nodes.append(n)
	return n


func _build_prefab_builder_f213() -> void:
	# Compact 3.9m x 7.4m footprint (rot=90 in North-West bay [-9.5, -5.8])
	# Builds ALL 10 ADDITIVE LAYERS explicitly so the visitor can watch the last floor
	# accumulate: Concrete -> +Scaffold -> +Color -> +Tiles -> +Arches/Curtains -> +Forces -> +Catenary -> +Waves -> +Random/Shaders -> +Swarm!
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var cut_mode := str(_state.get("boolean_cut_mode", "ARCH_CUT_ASYMMETRIC"))
	var arch_style := "asymmetric" if cut_mode == "ARCH_CUT_ASYMMETRIC" else ("pointed" if cut_mode == "TRIPLE_PORTAL_PIERCE" else "semicircular")

	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.64, 0.63, 0.61))
	var soffit := Ledger.brutalist_concrete_material(Color(0.80, 0.44, 0.38))
	var timber := Ledger.scaffold_timber_material()
	var steel := Ledger.dark_steel_material()
	var velvet := Ledger.crimson_velvet_material()
	var pink := Ledger.ada_pink_glow_material(2.0)
	var floor_mat := _inherited_bay_floor_material(g)
	var shader_mat := Ledger.reactive_shader_concrete_material()

	# LAYER 1: CONCRETE (Raw brutalist poured concrete base slab & recessed niche walls)
	var l1 := _make_layer(1, "Concrete")
	Geo.build_box(l1, "BaseConcreteSlab", Vector3(0.0, 0.02, 0.0), Vector3(3.85, 0.04, 7.3), concrete, true)
	Geo.build_recessed_niche_wall(l1, "UnifiedWallL", Vector3(-1.74, 0.0, -0.35), 6.2, 4.65, -1.0, 2, concrete, deep)
	Geo.build_recessed_niche_wall(l1, "UnifiedWallR", Vector3(1.74, 0.0, -0.35), 6.2, 4.65, 1.0, 2, concrete, deep)
	Geo.build_box(l1, "ConcreteRoofBase", Vector3(0.0, 4.74, -0.35), Vector3(3.85, 0.20, 6.2), deep, false)

	# LAYER 2: + SCAFFOLD (Timber & dark steel loft frame + study desk)
	var l2 := _make_layer(2, "Scaffold")
	Geo.build_scaffold_frame_bay(l2, "UnifiedLoft", Vector3(0.0, 0.0, -2.25), 3.15, 4.35, 1.85, timber, steel, 2.25)
	Geo.build_box(l2, "UnifiedDesk", Vector3(0.0, 0.42, -2.45), Vector3(1.55, 0.84, 0.68), timber, true)

	# LAYER 3: + COLOR (Inherited F045 ceiling light frame style + trapped vermilion vault light wash)
	var l3 := _make_layer(3, "Color")
	var coffer_mat := Ledger.luminous_coffer_material(Color(0.95, 0.99, 0.95), 2.6)
	Geo.build_box(l3, "LuminousCofferA", Vector3(0.0, 4.61, 1.1), Vector3(1.65, 0.05, 2.5), coffer_mat, false)
	Geo.build_box(l3, "LuminousCofferB", Vector3(0.0, 4.61, -1.6), Vector3(1.65, 0.05, 2.5), coffer_mat, false)
	var cstyle_213 := str(_state.get("ceiling_frame_style", "PANTHEON_STEPPED_COFFERS"))
	if cstyle_213 == "SERGELS_TRIANGLE_LOUVERS":
		for li in range(5):
			var lz := lerpf(2.1, -2.5, float(li) / 4.0)
			var fin := Geo.build_box(l3, "UnifiedLouver_%d" % li, Vector3(0.0, 4.49, lz), Vector3(1.75, 0.20, 0.09), deep, false)
			fin.rotation_degrees.y = 26.0 if (li % 2 == 0) else -26.0
	elif cstyle_213 == "PANTHEON_STEPPED_COFFERS":
		for cz in [1.1, -1.6]:
			Geo.build_box(l3, "UnifiedCofRimN_%.0f" % cz, Vector3(0.0, 4.50, cz - 1.18), Vector3(1.85, 0.18, 0.16), concrete, false)
			Geo.build_box(l3, "UnifiedCofRimS_%.0f" % cz, Vector3(0.0, 4.50, cz + 1.18), Vector3(1.85, 0.18, 0.16), concrete, false)
	var l_col := OmniLight3D.new()
	l_col.position = Vector3(0.0, 3.65, -1.65)
	l_col.light_color = Color(1.0, 0.22, 0.12)
	l_col.light_energy = 4.8
	l_col.omni_range = 5.8
	l3.add_child(l_col)
	var l_white := OmniLight3D.new()
	l_white.position = Vector3(0.0, 4.25, 1.25)
	l_white.light_color = Color(0.96, 0.99, 0.95)
	l_white.light_energy = 1.9
	l_white.omni_range = 6.5
	l3.add_child(l_white)

	# LAYER 4: + TILES (Inherited F040 Chevron / Girih / Ashlar Floor + Crimson Woven Runner)
	var l4 := _make_layer(4, "Tiles")
	var f_box := Geo.build_box(l4, "UnifiedFloorTiles", Vector3(0.0, 0.048, 0.0), Vector3(3.82, 0.016, 7.25), floor_mat, false)
	var f_mi := f_box.get_child(0) as MeshInstance3D
	if f_mi != null:
		_floor_skins.append(f_mi)
	Geo.build_box(l4, "UnifiedRunner", Vector3(0.0, 0.060, -0.8), Vector3(1.35, 0.012, 4.8), Ledger.crimson_runner_material(), false)

	# LAYER 5: + ARCHES & CURTAINS (Boolean-carved entry arch + nested pointed vault arch + pleated velvet curtains)
	var l5 := _make_layer(5, "ArchesAndCurtains")
	Geo.build_arch_wall(l5, "UnifiedEntryArch", Vector3(0.0, 0.0, 2.75), 3.85, 4.68, 0.36, 2.45, 3.85, arch_style, concrete, soffit, true)
	Geo.build_arch_wall(l5, "UnifiedInnerArch", Vector3(0.0, 0.0, -0.95), 3.85, 4.68, 0.42, 2.05, 3.55, "pointed", concrete, soffit, true)
	Geo.build_pleated_curtain(l5, "UnifiedBackCurtain", Vector3(0.0, 0.06, -3.35), 3.45, 4.55, velvet, 11, 0.14)

	# LAYER 6: + FORCES (Glowing Ada-pink kinetic threshold bars & rising parabolic launch beads)
	var l6 := _make_layer(6, "Forces")
	Geo.build_box(l6, "ForceStripL", Vector3(-1.15, 0.068, 0.0), Vector3(0.08, 0.018, 4.2), pink, false)
	Geo.build_box(l6, "ForceStripR", Vector3(1.15, 0.068, 0.0), Vector3(0.08, 0.018, 4.2), pink, false)
	var bead_m := SphereMesh.new()
	bead_m.radius = 0.055
	bead_m.height = 0.11
	for bi in range(5):
		var t := float(bi + 1) / 6.0
		var bm := MeshInstance3D.new()
		bm.mesh = bead_m
		bm.material_override = pink
		bm.position = Vector3(0.0, 0.65 + t * 1.65 + 0.55 * sin(t * PI), lerpf(0.2, -1.65, t))
		l6.add_child(bm)

	# LAYER 7: + CATENARY (3 suspended catenary tension ribs curving cleanly overhead)
	var l7 := _make_layer(7, "Catenary")
	for ri in range(3):
		var rz := lerpf(1.65, -0.25, float(ri) / 2.0)
		_add_catenary_rib(l7, "MiniCatenary_%d" % ri, rz, 3.15, 4.45, 0.95, steel, pink)

	# LAYER 8: + WAVES (Live 6-step animated chevron wavefunction entry threshold)
	var l8 := _make_layer(8, "Waves")
	for wi in range(6):
		var frac := float(wi) / 5.0
		var wz := lerpf(2.25, 0.55, frac)
		var base_y := 0.08 + frac * 0.22
		var body := AnimatableBody3D.new()
		body.name = "MiniWaveStep_%d" % wi
		body.sync_to_physics = false
		body.position = Vector3(0.0, base_y, wz)
		l8.add_child(body)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(2.85, 0.10, 0.30)
		mi.mesh = bm
		mi.material_override = floor_mat
		body.add_child(mi)
		_floor_skins.append(mi)
		var lip := MeshInstance3D.new()
		var lbm := BoxMesh.new()
		lbm.size = Vector3(2.82, 0.02, 0.025)
		lip.mesh = lbm
		lip.material_override = pink
		lip.position = Vector3(0.0, 0.055, 0.15)
		body.add_child(lip)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.85, 0.10, 0.30)
		cs.shape = bs
		body.add_child(cs)
		_wave_steps.append(body)
		_wave_step_base_y.append(base_y)

	# LAYER 9: + RANDOM & SHADERS (Reactive shader concrete frieze bands + seeded diagonal baffle accent)
	var l9 := _make_layer(9, "RandomAndShaders")
	Geo.build_box(l9, "ShaderFriezeL", Vector3(-1.46, 3.85, 0.75), Vector3(0.08, 0.55, 2.8), shader_mat, false)
	Geo.build_box(l9, "ShaderFriezeR", Vector3(1.46, 3.85, 0.75), Vector3(0.08, 0.55, 2.8), shader_mat, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_state.get("arch_seed", 42))
	var b_side := -1.0 if (rng.randi() % 2 == 0) else 1.0
	var baf := Geo.build_box(l9, "SeededAccentFin", Vector3(b_side * 1.25, 1.55, -0.35), Vector3(0.45, 2.8, 0.14), shader_mat, false)
	baf.rotation_degrees.y = b_side * 22.0

	# LAYER 10: + SWARM (6 coordinated hovering brutalist concrete + Ada-pink swarm nodes orbiting overhead!)
	var l10 := _make_layer(10, "Swarm")
	for si in range(6):
		var sbody := AnimatableBody3D.new()
		sbody.name = "SwarmNode_%d" % si
		sbody.sync_to_physics = false
		var bp := Vector3(0.0, 3.25, 0.65)
		sbody.position = bp
		l10.add_child(sbody)
		Geo.build_box(sbody, "Core", Vector3.ZERO, Vector3(0.24, 0.08, 0.24), concrete, false)
		Geo.build_box(sbody, "Rim", Vector3(0.0, 0.048, 0.0), Vector3(0.26, 0.018, 0.26), pink, false)
		_swarm_pads.append(sbody)
		_swarm_base_pos.append(bp)

	_formula_label = _add_label("", Vector3(0.0, 4.30, 2.50), 0.00145, Color(0.98, 0.95, 0.92))
	_status_label = _add_label("", Vector3(0.0, 1.28, -2.55), 0.0014, Color(0.98, 0.44, 0.68))
	_add_step_pad("PadStepExpr", Vector3(-0.82, 0.055, 3.25), "STEP: STACK LAYER (1..10)", Color(0.95, 0.25, 0.54), func() -> void: set_expression_level(-1))
	_add_step_pad("PadExportWorld", Vector3(0.82, 0.055, 3.25), "STEP: EXPORT .world.json", Color(0.42, 0.44, 0.48), func() -> void: export_study_room())

	_apply_expression_visibility()
	var exp := Ledger.export_study_room_world({"assembled_at_floor": 213})
	_last_export_bytes = int(exp.get("bytes", 0))
	_update_wave_steps()
	_update_swarm_pads()
	_refresh_status()


# ===========================================================================
# SHARED CATENARY RIB BUILDER (used on F060 & F213)
# ===========================================================================
func _add_catenary_rib(parent: Node3D, title: String, z_pos: float, span_w: float, crown_y: float, drop_h: float, mat: Material, accent_mat: Material) -> void:
	var segs := 12
	var hw := span_w * 0.5
	for i in range(segs):
		var t0 := lerpf(-1.0, 1.0, float(i) / float(segs))
		var t1 := lerpf(-1.0, 1.0, float(i + 1) / float(segs))
		# Inverted catenary arch curve: y = crown_y - drop_h * (cosh(1.4*t) - 1) / (cosh(1.4) - 1)
		var norm_c := cosh(1.4) - 1.0
		var p0 := Vector3(t0 * hw, crown_y - drop_h * (cosh(1.4 * t0) - 1.0) / norm_c, z_pos)
		var p1 := Vector3(t1 * hw, crown_y - drop_h * (cosh(1.4 * t1) - 1.0) / norm_c, z_pos)
		var mid := (p0 + p1) * 0.5
		var seg_v := p1 - p0
		var seg_len := seg_v.length() + 0.03
		var rib := Geo.build_box(parent, "%s_%d" % [title, i], mid, Vector3(seg_len, 0.09, 0.14), mat, false)
		rib.rotation.z = atan2(seg_v.y, seg_v.x)
		if i == segs / 2:
			Geo.build_box(parent, "%s_Keystone" % title, Vector3(0.0, crown_y - 0.06, z_pos), Vector3(0.18, 0.14, 0.18), accent_mat, false)


# ===========================================================================
# BAY 10: F033 Color_Nails — CONCRETE + SCAFFOLD + COLOR (TRAPPED CHROMATIC LIGHT BEFORE TILES!)
# ===========================================================================
func _build_color_light_trap_f033() -> void:
	# Strictly NO chevron/pattern tiles yet (tiles unlock at F040!): pure brutalist concrete + chromatic vault light!
	var concrete := Ledger.brutalist_concrete_material(Color(0.86, 0.85, 0.83))
	var deep := Ledger.brutalist_concrete_material(Color(0.66, 0.65, 0.63))
	var slab := Ledger.brutalist_concrete_material(Color(0.76, 0.75, 0.73))
	var timber := Ledger.scaffold_timber_material()
	var steel := Ledger.dark_steel_material()

	Geo.build_box(self, "ColorConcreteFloor", Vector3(0.0, 0.025, 0.0), Vector3(4.3, 0.05, 9.6), slab, true)
	Geo.build_recessed_niche_wall(self, "ColorWallL", Vector3(-1.92, 0.0, 0.0), 9.4, 4.75, -1.0, 3, concrete, deep)
	Geo.build_recessed_niche_wall(self, "ColorWallR", Vector3(1.92, 0.0, 0.0), 9.4, 4.75, 1.0, 3, concrete, deep)
	Geo.build_box(self, "ColorRoof", Vector3(0.0, 4.80, 0.0), Vector3(4.3, 0.20, 9.6), deep, false)

	# Three sequential chromatic vault chambers trapped inside raw brutalist arches: Vermilion -> Cyan-Cobalt -> Ada-Pink!
	var arch_zs: Array[float] = [4.5, 1.5, -1.5, -4.5]
	var wash_cols: Array[Color] = [Color(1.0, 0.24, 0.12), Color(0.16, 0.62, 1.0), Color(0.98, 0.22, 0.56)]
	for i in range(arch_zs.size()):
		var soff := Ledger.brutalist_concrete_material(Color(0.52, 0.52, 0.52))
		if i > 0 and i <= wash_cols.size():
			soff = Ledger.brutalist_concrete_material(wash_cols[i - 1].lerp(Color(0.45, 0.45, 0.45), 0.45))
		Geo.build_arch_wall(self, "ColorArch_%d" % i, Vector3(0.0, 0.0, arch_zs[i]), 4.3, 4.82, 0.44, 2.75 - float(i) * 0.18, 4.15 - float(i) * 0.15, "semicircular", concrete, soff, true)
	for bi in range(wash_cols.size()):
		var cz: float = (arch_zs[bi] + arch_zs[bi + 1]) * 0.5
		var col: Color = wash_cols[bi]
		var em := StandardMaterial3D.new()
		em.albedo_color = col
		em.emission_enabled = true
		em.emission = col
		em.emission_energy_multiplier = 3.2
		Geo.build_box(self, "ChromaVaultStrip_%d" % bi, Vector3(0.0, 4.66, cz), Vector3(1.85, 0.05, 1.95), em, false)
		_add_light(Vector3(0.0, 3.65, cz), col, 5.4, 6.2)

	# Warm timber scaffold framing the entrance (carrying forward Scaffold + adding warm Color!)
	Geo.build_scaffold_frame_bay(self, "ColorEntryScaffold", Vector3(0.0, 0.0, 3.0), 3.3, 4.35, 2.2, timber, steel, -1.0)
	Geo.build_mist_portal(self, "ColorPortalGlow", Vector3(0.0, 1.75, -4.85), 2.1, 3.1, Color(0.96, 0.99, 1.0), 0.88)

	_add_label("F033 · CONCRETE + SCAFFOLD + COLOR (CHROMATIC LIGHT TRAPS)", Vector3(0.0, 4.38, 4.25), 0.0018, Color(0.96, 0.95, 0.92))
	_status_label = _add_label("", Vector3(0.0, 0.88, -4.35), 0.0016, Color(0.98, 0.44, 0.68))
	_refresh_status()


# ===========================================================================
# BAY 11: F060 FormFinding_Catenary — SUSPENDED CATENARY TENSION VAULT
# ===========================================================================
func _build_catenary_vault_f060() -> void:
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.64, 0.63, 0.61))
	var steel := Ledger.dark_steel_material()
	var pink := Ledger.ada_pink_glow_material(2.2)
	var floor_mat := _inherited_bay_floor_material(g)

	# Inherited tiled floor + crimson runner + brutalist concrete side walls
	_add_floor_skin_box("CatenaryFloor", Vector3(0.0, 0.025, 0.0), Vector3(4.3, 0.05, 9.6), floor_mat, true)
	Geo.build_box(self, "CatenaryRunner", Vector3(0.0, 0.054, 0.0), Vector3(1.5, 0.012, 9.0), Ledger.crimson_runner_material(), false)
	Geo.build_recessed_niche_wall(self, "CatWallL", Vector3(-1.94, 0.0, 0.0), 9.4, 4.75, -1.0, 3, concrete, deep)
	Geo.build_recessed_niche_wall(self, "CatWallR", Vector3(1.94, 0.0, 0.0), 9.4, 4.75, 1.0, 3, concrete, deep)
	_build_ceiling_strip(3.8, 9.2, 4.76, 0.0, Color(0.96, 0.98, 0.94), 2.1)

	# 7 sweeping inverted catenary arch ribs spanning overhead + suspended equilibrium plumb bobs!
	var plumb_mesh := SphereMesh.new()
	plumb_mesh.radius = 0.095
	plumb_mesh.height = 0.19
	for ri in range(7):
		var rz := lerpf(3.9, -3.9, float(ri) / 6.0)
		var drop := 1.15 + 0.22 * sin(float(ri) * 0.9)
		_add_catenary_rib(self, "CatenaryRib_%d" % ri, rz, 3.65, 4.55, drop, concrete, pink)
		# Tension wire + equilibrium plumb weight hanging from alternating ribs
		if ri % 2 == 1:
			for sx in [-1.0, 1.0]:
				Geo.build_box(self, "TensionWire_%d_%d" % [ri, int(sx)], Vector3(sx * 1.18, 2.75, rz), Vector3(0.022, 1.65, 0.022), steel, false)
				var pb := MeshInstance3D.new()
				pb.mesh = plumb_mesh
				pb.material_override = pink
				pb.position = Vector3(sx * 1.18, 1.92, rz)
				add_child(pb)

	Geo.build_arch_wall(self, "CatEntryArch", Vector3(0.0, 0.0, 4.65), 4.3, 4.82, 0.36, 2.95, 4.05, "pointed", concrete, deep, true)
	Geo.build_arch_wall(self, "CatExitArch", Vector3(0.0, 0.0, -4.65), 4.3, 4.82, 0.44, 2.35, 3.75, "pointed", concrete, Ledger.brutalist_concrete_material(Color(0.58, 0.28, 0.24)), true)
	_add_light(Vector3(0.0, 3.65, -3.4), Color(1.0, 0.24, 0.12), 4.4, 6.2)

	_add_label("F060 · ... + FORCES + CATENARY TENSION VAULT", Vector3(0.0, 4.38, 4.32), 0.0018, Color(0.96, 0.95, 0.92))
	_status_label = _add_label("", Vector3(0.0, 0.85, -4.32), 0.0016, Color(0.98, 0.44, 0.68))
	_refresh_status()


# ===========================================================================
# BAY 12: F105 Shader_11_QueerRubber — REACTIVE SHADER BRUTALIST CONCRETE
# ===========================================================================
func _build_reactive_shader_bay_f105() -> void:
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var concrete := Ledger.brutalist_concrete_material(Color(0.50, 0.50, 0.51))
	var shader_mat := Ledger.reactive_shader_concrete_material()
	var floor_mat := _inherited_bay_floor_material(g)

	# Inherited tiled floor + brutalist corridor whose recessed walls & nested arches pulse with live shader concrete!
	_add_floor_skin_box("ShaderFloor", Vector3(0.0, 0.025, 0.0), Vector3(4.3, 0.05, 9.6), floor_mat, true)
	Geo.build_recessed_niche_wall(self, "ShaderWallL", Vector3(-1.92, 0.0, 0.0), 9.4, 4.78, -1.0, 3, concrete, shader_mat)
	Geo.build_recessed_niche_wall(self, "ShaderWallR", Vector3(1.92, 0.0, 0.0), 9.4, 4.78, 1.0, 3, concrete, shader_mat)
	_build_ceiling_strip(4.0, 9.2, 4.76, 0.0, Color(0.98, 0.92, 0.96), 2.2)

	# Three nested reactive-shader brutalist arches pulsing along formwork seams!
	Geo.build_arch_wall(self, "ShaderArch1", Vector3(0.0, 0.0, 4.55), 4.3, 4.82, 0.44, 2.85, 4.15, "pointed", shader_mat, shader_mat, true)
	Geo.build_arch_wall(self, "ShaderArch2", Vector3(0.0, 0.0, 0.25), 4.3, 4.82, 0.52, 2.35, 3.85, "asymmetric", shader_mat, shader_mat, true)
	Geo.build_arch_wall(self, "ShaderArch3", Vector3(0.0, 0.0, -4.35), 4.3, 4.82, 0.44, 1.95, 3.45, "pointed", shader_mat, shader_mat, true)
	Geo.build_mist_portal(self, "ShaderPortal", Vector3(0.0, 1.75, -4.72), 2.0, 3.1, Color(0.98, 0.88, 0.94), 0.86)
	_add_light(Vector3(0.0, 3.4, 0.0), Color(0.98, 0.26, 0.56), 3.8, 7.2)

	_add_label("F105 · ... + RANDOM + REACTIVE SHADER CONCRETE", Vector3(0.0, 4.38, 4.22), 0.0018, Color(0.98, 0.92, 0.96))
	_status_label = _add_label("", Vector3(0.0, 0.85, -4.15), 0.0016, Color(0.98, 0.44, 0.68))
	_refresh_status()


# ===========================================================================
# BAY 13: F170 SwarmIntelligence — SWARM-COORDINATED CONCRETE SKYBRIDGE
# ===========================================================================
func _build_swarm_skybridge_f170() -> void:
	var g := str(_state.get("tile_grammar", "CHEVRON_LODGE"))
	var concrete := Ledger.brutalist_concrete_material(Color(0.84, 0.825, 0.80))
	var deep := Ledger.brutalist_concrete_material(Color(0.62, 0.61, 0.59))
	var pink := Ledger.ada_pink_glow_material(2.3)
	var timber := Ledger.scaffold_timber_material()
	var steel := Ledger.dark_steel_material()
	var floor_mat := _inherited_bay_floor_material(g)

	# Brutalist canyon walls + Boolean-carved asymmetric entry & exit portals + luminous ceiling
	Geo.build_box(self, "SwarmEntryApron", Vector3(0.0, 0.025, 4.25), Vector3(4.3, 0.05, 1.6), floor_mat, true)
	Geo.build_box(self, "SwarmWallL", Vector3(-2.02, 2.42, 0.0), Vector3(0.24, 4.84, 9.6), concrete, true)
	Geo.build_box(self, "SwarmWallR", Vector3(2.02, 2.42, 0.0), Vector3(0.24, 4.84, 9.6), concrete, true)
	_build_ceiling_strip(4.0, 9.4, 4.80, 0.0, Color(0.95, 0.98, 0.96), 2.3)
	Geo.build_arch_wall(self, "SwarmEntryArch", Vector3(0.0, 0.0, 4.75), 4.3, 4.86, 0.40, 2.95, 4.15, "asymmetric", concrete, deep, true)
	Geo.build_arch_wall(self, "SwarmExitArch", Vector3(0.0, 0.0, -2.95), 4.3, 4.86, 0.44, 2.55, 4.25, "asymmetric", concrete, Ledger.brutalist_concrete_material(Color(0.58, 0.24, 0.34)), true)

	# 10 coordinated hovering brutalist concrete + Ada-pink swarm bridge pads rising smoothly from z = +3.1 -> -2.3!
	for i in range(10):
		var frac := float(i) / 9.0
		var pz := lerpf(3.15, -2.35, frac)
		var py := lerpf(0.24, 1.85, frac)
		var px := (-0.42 if (i % 2 == 0) else 0.42) * sin(frac * PI)
		var pad := AnimatableBody3D.new()
		pad.name = "SwarmPad_%02d" % i
		pad.sync_to_physics = false
		var bp := Vector3(px, py, pz)
		pad.position = bp
		add_child(pad)
		Geo.build_box(pad, "Slab", Vector3.ZERO, Vector3(1.95, 0.14, 0.56), concrete, false)
		Geo.build_box(pad, "GlowTrim", Vector3(0.0, 0.08, 0.0), Vector3(1.88, 0.022, 0.50), pink, false)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.95, 0.14, 0.56)
		cs.shape = bs
		pad.add_child(cs)
		_swarm_pads.append(pad)
		_swarm_base_pos.append(bp)

	# Elevated landing balcony at far end (y = 1.95m)
	Geo.build_scaffold_frame_bay(self, "SwarmLandingDeck", Vector3(0.0, 0.0, -3.95), 3.9, 4.75, 2.0, timber, steel, 1.95)
	_add_light(Vector3(0.0, 3.65, -3.35), Color(0.98, 0.24, 0.54), 4.4, 6.2)

	_add_label("F170 · ... + BOOLEAN + SWARM CONCRETE SKYBRIDGE", Vector3(0.0, 4.42, 4.42), 0.0018, Color(0.96, 0.95, 0.92))
	_status_label = _add_label("", Vector3(0.0, 3.25, -4.75), 0.0016, Color(0.98, 0.44, 0.68))
	_add_step_pad("PadSwarmMode", Vector3(0.0, 0.055, 4.25), "STEP: ALIGN / FLOCK SWARM", Color(0.95, 0.25, 0.54), func() -> void: cycle_swarm_mode())
	_update_swarm_pads()
	_refresh_status()
