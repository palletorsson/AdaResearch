extends Node3D
## Two wheels steer along a floor mark. Tape is paid out at the rear roller.
##
## BECOMING-TAPE (2026-11-27 · Ada Research):
## When Care Unit Model B physically touches the Tape Machine (walking up into its
## touch zone, touching it with a VR hand, or pressing [E] beside it), she shrinks
## smoothly down to the machine's scale (~0.25x so the entire Void Tower room looms
## gigantic around her!) and enters its open miniature cockpit as a drivable car:
##   - WASD / Arrow keys (or VR thumbsticks) steer and drive freely across the floor,
##     unrolling real Strip tape (Barrier / Pink / Masking / Printed) behind the rear roller.
##   - A live SubViewport REAR-VIEW MIRROR mounted above the windshield reflects the
##     spinning tape roll and the freshly laid tape trail behind the car in real time!
##   - A physical clickable/touchable DETACH button (PushButton) inside on the cockpit
##     dashboard (plus a TAPE stock switch) lets Model B detach cleanly, grow back to
##     1.0x scale beside the machine, and leave all driven tape laid permanently on the floor.

const Stock = preload("res://commons/artifacts/construction_site/stock.gd")
const Stage = preload("res://commons/artifacts/randomness_space/museum_exhibit_stage.gd")
const Rack = preload("res://commons/audio/rack_templates/RackTemplates.gd")
const RollVisual = preload("res://commons/artifacts/tape_roll/roll_visual.gd")
const Design = preload("res://commons/artifacts/tape_roll/tape_design.gd")
const Strip = preload("res://commons/artifacts/tape_roll/strip.gd")
const PushButtonScene = preload("res://commons/interactables/push_button.tscn")

const STOCKS := ["barrier", "pink", "masking", "printed"]
const WIDTHS := [.12, .075, .05, .075]
const GUIDES := ["S-WAVE", "STRAIGHT", "DOUBLE WAVE"]
const ROLL_AT := Vector3(0,.39,-.11)
const SPEED := .82
const DRIVE_MAX_SPEED := 1.75
const DRIVE_REV_SPEED := 0.85
const DRIVE_TURN_RATE := 2.05
const WHEEL_RADIUS := .105
const LOOK_AHEAD := .29
const DRIVER_SCALE := 0.25
const SEAT_EYE_LOCAL := Vector3(0.0, 0.505, 0.145)

@export var printed_text := "The mathematical line has no width."
@export var auto_run := false
@export var auto_loop := false
@export var flip_print_180 := false
@export var gallery_light := false
@export var drivable := true
var _gallery_rig_built := false

var stock_index := 0
var guide_index := 0
var running := false
var done := false
var _loop_pause := 0.0
var metres := 0.0
var largest_error := 0.0
var samples := PackedVector3Array()
var curve := Curve3D.new()
var chassis: Node3D
var spindle: Node3D
var roll: Node3D
var wheels: Array[Node3D] = []
var sensors: Array[MeshInstance3D] = []
var guide_strip: MeshInstance3D
var floor_tape: MeshInstance3D
var feed: MeshInstance3D
var feed_skin: StandardMaterial3D
var readout: Label3D
var note := "READY"
var skin_cache: Dictionary = {}

# ── Drivable Becoming-Tape Cockpit State ──
var driven := false
var _transition := 0.0 # 0 = outside at 1.0x, 1 = seated inside at DRIVER_SCALE
var _detaching := false
var _detach_cooldown := 0.0
var _laying_tape := true
var _drive_speed := 0.0
var _steer_angle := 0.0
var _head_yaw := 0.0
var _head_pitch := -0.05
var _driver_body: CharacterBody3D = null
var _driver_cam: Camera3D = null
var _driver_game: Node = null
var _driver_origin: XROrigin3D = null
var _driver_care_body: Node = null
var _is_vr_driver := false
var _saved_cam_pos := Vector3(0.0, 1.6, 0.0)
var _saved_cam_near := 0.05
var _saved_cam_fov := 75.0
var _saved_body_scale := 1.0
var _saved_world_scale := 1.0
var _saved_origin_xf := Transform3D.IDENTITY
var _enter_start_cam_xf := Transform3D.IDENTITY
var _detach_target_pos := Vector3.ZERO
var _detach_target_yaw := 0.0
var _vr_saved_providers: Array = []
var _vr_enter_head_yaw := 0.0
var _vr_enter_raw_hmd := Vector3(0.0, 1.55, 0.0)
var _vr_detach_origin_yaw := 0.0
var _vr_detach_raw_hmd := Vector3(0.0, 1.55, 0.0)
var _archived_strips: Array[Node] = []

var _cockpit_root: Node3D
var _steering_wheel: Node3D
var _mirror_vp: SubViewport
var _mirror_cam: Camera3D
var _mirror_glass: MeshInstance3D
var _dash_readout: Label3D
var _touch_hint: Label3D
var _touch_area: Area3D
var _detach_btn: Node3D
var _tape_btn: Node3D
var _enter_btn: Node3D
var _hud_layer: CanvasLayer
var _hud_lbl: Label
var _scripted_drive := false
var _scripted_throttle := 0.0
var _scripted_steer := 0.0


func apply_grid_config(cfg: Dictionary) -> void:
	if cfg.has("printed_text"):
		printed_text = str(cfg["printed_text"])
		skin_cache.erase("printed")
	if cfg.has("stock_index"):
		stock_index = clampi(int(cfg["stock_index"]), 0, STOCKS.size() - 1)
	if cfg.has("guide_index"):
		guide_index = clampi(int(cfg["guide_index"]), 0, GUIDES.size() - 1)
	if cfg.has("auto_run"):
		auto_run = bool(cfg["auto_run"])
	if cfg.has("auto_loop"):
		auto_loop = bool(cfg["auto_loop"])
	if cfg.has("flip_print_180"):
		flip_print_180 = bool(cfg["flip_print_180"])
		skin_cache.erase("printed")
	if cfg.has("gallery_light"):
		gallery_light = bool(cfg["gallery_light"])
	if cfg.has("drivable"):
		drivable = bool(cfg["drivable"])
	if is_inside_tree() and guide_strip != null:
		if gallery_light and not _gallery_rig_built:
			_build_gallery_dressing()
		_load_stock()
		_build_guide()
		reset_run()
		if auto_run:
			toggle_run()


func _ready() -> void:
	add_to_group("drivable_tape_machine")
	add_to_group("enterable_becoming_machine")
	_build_machine()
	_build_cockpit_and_rear_mirror()
	guide_strip = Strip.new()
	guide_strip.name = "GuideLine"
	guide_strip.tape_width = .021
	guide_strip.material_override = Stage.material(Color("76c5d3"))
	add_child(guide_strip)
	floor_tape = Strip.new()
	floor_tape.name = "LaidTape"
	add_child(floor_tape)
	_build_console()
	_build_driver_hud()
	if gallery_light and not _gallery_rig_built:
		_build_gallery_dressing()
	_load_stock()
	_build_guide()
	reset_run()
	if auto_run:
		toggle_run()


func _build_gallery_dressing() -> void:
	_gallery_rig_built = true
	var brass := Stock.finish("c8a45c", 0.32, 0.72)
	var pink := Stock.finish("df6299", 0.40, 0.15)
	Stock.box(self, "RunwayStartBar", Vector3(-3.64, 0.006, 0.0), Vector3(0.055, 0.012, 0.56), brass, false)
	Stock.box(self, "RunwayEndBar", Vector3(3.64, 0.006, 0.0), Vector3(0.055, 0.012, 0.56), pink, false)
	var light := OmniLight3D.new()
	light.name = "TapeShowcaseFill"
	light.position = Vector3(0.0, 1.85, -0.45)
	light.light_color = Color(1.0, 0.96, 0.91)
	light.light_energy = 1.45
	light.omni_range = 6.8
	light.shadow_enabled = false
	add_child(light)


func _build_machine() -> void:
	var shell := Stock.finish("d6ccb0",.58,.1)
	var dark := Stock.finish("273340",.65,.2)
	var tyre := Stock.finish("161b25",.92)
	chassis = Node3D.new()
	chassis.name = "LineFollower"
	add_child(chassis)
	Stock.box(chassis,"Underbody",Vector3(0,.15,.12),Vector3(.51,.11,.58),dark,false)
	Stock.box(chassis,"DriveCover",Vector3(0,.24,.23),Vector3(.42,.12,.30),shell,false)
	Stock.box(chassis,"Nose",Vector3(0,.073,.43),Vector3(.32,.05,.11),shell,false)
	Stock.tube(chassis,"FrontCaster",Vector3(-.04,.047,.34),Vector3(.04,.047,.34),.046,tyre,false)
	for side in [-1,1]:
		var x: float = side*.28
		var wheel := Node3D.new()
		wheel.name = "DriveWheel"
		wheel.position = Vector3(x,WHEEL_RADIUS,.04)
		chassis.add_child(wheel,true)
		wheels.append(wheel)
		Stock.tube(wheel,"Tyre",Vector3(-.047,0,0),Vector3(.047,0,0),WHEEL_RADIUS,tyre,false)
		Stock.tube(wheel,"Hub",Vector3(side*.045,0,0),Vector3(side*.055,0,0),.070,shell,false)
		Stock.box(wheel,"RotationIndex",Vector3(side*.057,.053,0),Vector3(.009,.025,.014),Stock.finish("cf823a"),false)
		Stock.box(chassis,"SpoolSupport",Vector3(side*.105,.31,-.11),Vector3(.029,.22,.075),dark,false)
		var light := Stock.finish("55daca")
		light.emission_enabled = true
		light.emission = light.albedo_color
		sensors.append(Stock.box(chassis,"LineSensor",Vector3(side*.091,.078,.488),Vector3(.072,.022,.016),light,false))
	Stock.tube(chassis,"TapeNip",Vector3(-.078,.040,-.15),Vector3(.078,.040,-.15),.037,tyre,false)
	spindle = Node3D.new()
	spindle.name = "ExposedSpindle"
	spindle.position = ROLL_AT
	spindle.rotation.y = PI*.5
	chassis.add_child(spindle)
	Stock.tube(spindle,"Axle",Vector3(0,0,-.115),Vector3(0,0,.115),.027,dark,false)
	feed = Strip.new()
	feed.name = "TapeFromRollToFloor"
	chassis.add_child(feed)


func _build_cockpit_and_rear_mirror() -> void:
	# Open architectural miniature car cockpit built right onto LineFollower's front deck (+Z = forward!)
	var steel := Stock.finish("37414a", 0.34, 0.68)
	var ivory := Stock.finish("e3dcc8", 0.42, 0.14)
	var pink := Stock.finish("e54786", 0.28, 0.36)
	var dark := Stock.finish("1b2028", 0.55, 0.35)

	_cockpit_root = Node3D.new()
	_cockpit_root.name = "BecomingTapeCockpit"
	chassis.add_child(_cockpit_root)

	# Miniature dashboard cowling & open roll-cage A-pillars framing the giant room ahead
	Stock.box(_cockpit_root, "DashDeck", Vector3(0.0, 0.315, 0.365), Vector3(0.39, 0.055, 0.13), dark, false)
	Stock.box(_cockpit_root, "DashHood", Vector3(0.0, 0.348, 0.405), Vector3(0.40, 0.018, 0.07), ivory, false)
	for side: float in [-1.0, 1.0]:
		var sx := side * 0.195
		Stock.tube(_cockpit_root, "APillar", Vector3(sx, 0.31, 0.385), Vector3(sx * 0.90, 0.665, 0.360), 0.011, steel, false)
		Stock.tube(_cockpit_root, "SideRail", Vector3(sx, 0.30, 0.16), Vector3(sx, 0.31, 0.385), 0.010, pink, false)
	# Top windshield header bar raised cleanly ABOVE the Rear-View Mirror (unobstructed glass!)
	Stock.tube(_cockpit_root, "WindshieldHeader", Vector3(-0.180, 0.665, 0.360), Vector3(0.180, 0.665, 0.360), 0.011, steel, false)

	# Steering column + animated steering wheel directly ahead of Model B's scaled-down chest!
	Stock.tube(_cockpit_root, "SteerColumn", Vector3(0.0, 0.30, 0.39), Vector3(0.0, 0.375, 0.315), 0.011, steel, false)
	_steering_wheel = Node3D.new()
	_steering_wheel.name = "SteeringWheel"
	_steering_wheel.position = Vector3(0.0, 0.378, 0.310)
	_steering_wheel.rotation.x = deg_to_rad(-28.0)
	_cockpit_root.add_child(_steering_wheel)
	var rim_tm := TorusMesh.new()
	rim_tm.outer_radius = 0.068; rim_tm.inner_radius = 0.055; rim_tm.rings = 28; rim_tm.ring_segments = 10
	var rim_mi := MeshInstance3D.new()
	rim_mi.mesh = rim_tm; rim_mi.rotation.x = PI * 0.5; rim_mi.material_override = dark
	_steering_wheel.add_child(rim_mi)
	Stock.tube(_steering_wheel, "SpokeH", Vector3(-0.056, 0.0, 0.0), Vector3(0.056, 0.0, 0.0), 0.007, steel, false)
	Stock.tube(_steering_wheel, "SpokeV", Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.056, 0.0), 0.007, pink, false)
	# Center hub marker so turning the wheel reads instantly
	Stock.box(_steering_wheel, "TopMarker", Vector3(0.0, 0.062, 0.0), Vector3(0.014, 0.014, 0.016), pink, false)

	# ── LIVE REAR-VIEW MIRROR hanging cleanly BELOW the windshield header bar (zero bar overlap!) ──
	var mirror_holder := Node3D.new()
	mirror_holder.name = "RearViewMirror"
	mirror_holder.position = Vector3(0.0, 0.595, 0.345)
	mirror_holder.rotation.x = deg_to_rad(-16.0) # Tilts -Z glass face slightly DOWN toward driver's eyes!
	_cockpit_root.add_child(mirror_holder)

	Stock.tube(mirror_holder, "MirrorStalk", Vector3(0.0, 0.072, 0.018), Vector3(0.0, 0.044, 0.004), 0.006, steel, false)
	Stock.box(mirror_holder, "MirrorHousing", Vector3(0.0, 0.0, 0.008), Vector3(0.255, 0.094, 0.016), steel, false)
	Stock.box(mirror_holder, "MirrorRimTop", Vector3(0.0, 0.047, 0.002), Vector3(0.258, 0.006, 0.012), pink, false)
	Stock.box(mirror_holder, "MirrorRimBot", Vector3(0.0, -0.047, 0.002), Vector3(0.258, 0.006, 0.012), pink, false)

	_mirror_vp = SubViewport.new()
	_mirror_vp.name = "RearMirrorViewport"
	_mirror_vp.size = Vector2i(512, 200)
	_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED # Enabled while driving or filming!
	_mirror_vp.msaa_3d = Viewport.MSAA_2X
	_cockpit_root.add_child(_mirror_vp)

	_mirror_cam = Camera3D.new()
	_mirror_cam.name = "RearMirrorCamera"
	_mirror_cam.fov = 76.0
	_mirror_cam.near = 0.03
	_mirror_cam.far = 60.0
	_mirror_vp.add_child(_mirror_cam)

	_mirror_glass = MeshInstance3D.new()
	_mirror_glass.name = "MirrorGlass"
	var qm := QuadMesh.new()
	qm.size = Vector2(0.242, 0.082)
	_mirror_glass.mesh = qm
	# Faces -Z (back toward the seated driver at z=0.21!)
	_mirror_glass.position = Vector3(0.0, 0.0, -0.002)
	_mirror_glass.rotation.y = PI
	var mirror_mat := StandardMaterial3D.new()
	mirror_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mirror_mat.albedo_texture = _mirror_vp.get_texture()
	# Horizontal flip so it behaves just like a real rear-view mirror!
	mirror_mat.uv1_scale = Vector3(-1.0, 1.0, 1.0)
	mirror_mat.uv1_offset = Vector3(1.0, 0.0, 0.0)
	_mirror_glass.material_override = mirror_mat
	mirror_holder.add_child(_mirror_glass)

	var m_lbl := Label3D.new()
	m_lbl.text = "REAR TAPE MIRROR"
	m_lbl.position = Vector3(0.0, 0.056, -0.002)
	m_lbl.rotation.y = PI
	m_lbl.font_size = 18; m_lbl.pixel_size = 0.00055; m_lbl.outline_size = 3
	m_lbl.modulate = Color("d8eef6"); m_lbl.outline_modulate = Color("0c1018")
	mirror_holder.add_child(m_lbl)

	# ── PHYSICAL INTERIOR DASHBOARD BUTTONS: [DETACH] (Right) & [TAPE] (Left) ──
	# Real PushButton scenes work in BOTH VR (hand poke + rumble) AND Desktop (pointer click)!
	_detach_btn = PushButtonScene.instantiate()
	_detach_btn.name = "InteriorDetachButton"
	_detach_btn.position = Vector3(0.118, 0.348, 0.352)
	_detach_btn.rotation = Vector3(deg_to_rad(-36.0), PI, 0.0)
	_detach_btn.scale = Vector3.ONE * 0.58
	_detach_btn.set("released_color", Color("ff2e68"))
	_detach_btn.set("pressed_color", Color("ffffff"))
	_detach_btn.set("released_emission_energy", 0.95)
	_cockpit_root.add_child(_detach_btn)
	_detach_btn.connect("pressed", detach_driver)

	var det_lbl := Label3D.new()
	det_lbl.text = "DETACH"
	det_lbl.position = Vector3(0.118, 0.382, 0.352)
	det_lbl.rotation.y = PI
	det_lbl.font_size = 24; det_lbl.pixel_size = 0.00062; det_lbl.outline_size = 4
	det_lbl.modulate = Color("ff78a8"); det_lbl.outline_modulate = Color("080a10")
	_cockpit_root.add_child(det_lbl)

	_tape_btn = PushButtonScene.instantiate()
	_tape_btn.name = "InteriorTapeStockButton"
	_tape_btn.position = Vector3(-0.118, 0.348, 0.352)
	_tape_btn.rotation = Vector3(deg_to_rad(-36.0), PI, 0.0)
	_tape_btn.scale = Vector3.ONE * 0.58
	_tape_btn.set("released_color", Color("32e8f6"))
	_tape_btn.set("pressed_color", Color("fff4a8"))
	_tape_btn.set("released_emission_energy", 0.80)
	_cockpit_root.add_child(_tape_btn)
	_tape_btn.connect("pressed", cycle_drive_stock)

	var stock_lbl := Label3D.new()
	stock_lbl.text = "TAPE"
	stock_lbl.position = Vector3(-0.118, 0.382, 0.352)
	stock_lbl.rotation.y = PI
	stock_lbl.font_size = 24; stock_lbl.pixel_size = 0.00062; stock_lbl.outline_size = 4
	stock_lbl.modulate = Color("7cf6ff"); stock_lbl.outline_modulate = Color("080a10")
	_cockpit_root.add_child(stock_lbl)

	# Tiny illuminated instrument strip right above the steering hub
	_dash_readout = Label3D.new()
	_dash_readout.position = Vector3(0.0, 0.368, 0.372)
	_dash_readout.rotation.y = PI
	_dash_readout.font_size = 20; _dash_readout.pixel_size = 0.00050; _dash_readout.outline_size = 3
	_dash_readout.modulate = Color("f6e49a"); _dash_readout.outline_modulate = Color("080a10")
	_cockpit_root.add_child(_dash_readout)

	# Physical exterior ENTER PushButton right on the front deck (works with Desktop mouse click AND VR hand poke/pointer!)
	_enter_btn = PushButtonScene.instantiate()
	_enter_btn.name = "ExteriorEnterButton"
	_enter_btn.position = Vector3(0.0, 0.372, 0.405)
	_enter_btn.rotation = Vector3(deg_to_rad(18.0), 0.0, 0.0)
	_enter_btn.scale = Vector3.ONE * 1.15
	_enter_btn.set("released_color", Color("ff2e68"))
	_enter_btn.set("pressed_color", Color("ffffff"))
	_enter_btn.set("released_emission_energy", 1.10)
	_cockpit_root.add_child(_enter_btn)
	_enter_btn.connect("pressed", _on_exterior_enter_pressed)

	# Subtle floating entry label visible ONLY when standing outside looking at the Tape Machine
	_touch_hint = Label3D.new()
	_touch_hint.text = "TAPE MACHINE\nPRESS [Y] / [E] OR CLICK ENTER"
	_touch_hint.position = Vector3(0.0, 0.82, 0.14)
	_touch_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_touch_hint.font_size = 24; _touch_hint.pixel_size = 0.0018; _touch_hint.outline_size = 4
	_touch_hint.modulate = Color("f6e49a"); _touch_hint.outline_modulate = Color("0b0d14")
	_cockpit_root.add_child(_touch_hint)

	# Physical touch detector Area3D on the Tape Machine chassis (for VR hands & direct contact!)
	_touch_area = Area3D.new()
	_touch_area.name = "BecomeTouchZone"
	_touch_area.position = Vector3(0.0, 0.28, 0.18)
	_touch_area.collision_layer = 0
	_touch_area.collision_mask = 524288 | 131072 | 262144 # Desktop player, VR player/hands
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.48
	cs.shape = sh
	_touch_area.add_child(cs)
	chassis.add_child(_touch_area)
	_touch_area.body_entered.connect(_on_touch_body_entered)


func _build_driver_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 56
	add_child(_hud_layer)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.08, 0.80)
	sb.border_color = Color(0.95, 0.34, 0.60, 0.90)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 8; sb.content_margin_bottom = 8
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5; panel.anchor_right = 0.5
	panel.anchor_top = 1.0; panel.anchor_bottom = 1.0
	panel.offset_left = -360; panel.offset_right = 360
	panel.offset_top = -62; panel.offset_bottom = -16
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(panel)
	_hud_lbl = Label.new()
	_hud_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_lbl.add_theme_font_size_override("font_size", 12)
	_hud_lbl.add_theme_color_override("font_color", Color("f6f2e8"))
	panel.add_child(_hud_lbl)
	_hud_layer.visible = false


func _build_console() -> void:
	var panel := Rack.create_panel("TAPE FOLLOWER", [
		[{"type":"button","label":"RUN / HOLD","shape":"rect"},{"type":"button","label":"RESET","shape":"rect"},{"type":"button","label":"TAPE","shape":"rect"},{"type":"button","label":"GUIDE","shape":"rect"}],
		[{"type":"button","label":"ENTER","shape":"rect"}],
	])
	panel.name = "RobotControls"
	panel.position = Vector3(-1.6,1.06,2.12)
	panel.scale = Vector3.ONE * 3.2
	add_child(panel)
	Stock.box(self,"ConsolePost",Vector3(-1.6,.49,2.04),Vector3(.13,.98,.22),Stock.finish("343e48"))
	Stock.box(self,"ReadoutPlate",Vector3(-.05,1.04,2.07),Vector3(2.06,.43,.06),Stock.finish("303840"),false)
	readout = Stage.label(self,"",Vector3(-.05,1.04,2.108))
	readout.font_size = 29
	readout.pixel_size = .0020
	var actions := [toggle_run, reset_run, next_stock, next_guide, _on_enter_button_pressed]
	for i in actions.size():
		var button := panel.find_child("Btn_"+str(i),true,false) as Node3D
		button.rotation.x = PI*.5
		if i == 4:
			button.set("released_color", Color("ff2e68"))
			button.set("pressed_color", Color("ffffff"))
			button.set("released_emission_energy", 0.95)
		button.connect("pressed",actions[i])


func _on_exterior_enter_pressed() -> void:
	if drivable and not driven and not _detaching:
		attach_driver()


func _on_enter_button_pressed() -> void:
	if not drivable:
		return
	if driven:
		detach_driver()
	else:
		attach_driver()


func _load_stock() -> void:
	var kind: String = STOCKS[stock_index]
	var width: float = WIDTHS[stock_index]
	if not skin_cache.has(kind):
		skin_cache[kind] = _printed_skin() if kind == "printed" else Design.built_in_material(kind)
	var skin: StandardMaterial3D = skin_cache[kind]
	if is_instance_valid(roll):
		spindle.remove_child(roll)
		roll.queue_free()
	roll = Node3D.new()
	roll.name = "CurrentTapeRoll"
	spindle.add_child(roll)
	var paper := Color("d6c8a4") if kind in ["masking","printed"] else Color("ed8bb3")
	RollVisual.build(roll,width,skin,paper)
	for side in [-1,1]:
		Stock.box(roll,"RotationIndex",Vector3(.107,0,side*(width+.017)*.5),Vector3(.041,.021,.005),Stock.finish("374f61"),false)
	floor_tape.material_override = skin
	floor_tape.tape_width = width
	feed_skin = skin.duplicate()
	feed.material_override = feed_skin
	feed.tape_width = width


func _printed_skin() -> StandardMaterial3D:
	var ink := SubViewport.new()
	ink.name = "PrintedTapeStock"
	ink.size = Vector2i(960,96)
	ink.disable_3d = true
	add_child(ink)
	var paper := ColorRect.new()
	paper.color = Color("efe9dc")
	paper.size = Vector2(ink.size)
	ink.add_child(paper)
	var label := Label.new()
	label.text = printed_text
	label.size = Vector2(ink.size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color",Color("23232c"))
	var measured := ThemeDB.fallback_font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,50).x
	label.add_theme_font_size_override("font_size",mini(50,floori(50.0*900.0/maxf(1.0,measured))))
	ink.add_child(label)
	ink.render_target_update_mode = SubViewport.UPDATE_ONCE
	var skin := Stage.material(Color.WHITE)
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	skin.albedo_texture = ink.get_texture()
	if flip_print_180:
		skin.uv1_scale = Vector3(-1.0, 1.0, 1.0)
		skin.uv1_offset = Vector3(1.0, 0.0, 0.0)
	else:
		skin.uv1_scale = Vector3(1.0, -1.0, 1.0)
		skin.uv1_offset = Vector3(0.0, 1.0, 0.0)
	return skin


func _build_guide() -> void:
	curve.clear_points()
	curve.bake_interval = .025
	for i in 121:
		var u := float(i)/120.0
		var z := .76*sin(TAU*u) if guide_index==0 else .36*sin(2.0*TAU*u) if guide_index==2 else 0.0
		curve.add_point(Vector3(lerpf(-3.6,3.6,u),0,z))
	var marks := curve.get_baked_points()
	for i in marks.size():marks[i].y = .001
	guide_strip.draw_surface_path(marks,Vector3.UP,true)


func reset_run() -> void:
	if driven:
		detach_driver()
	running = false
	done = false
	metres = 0.0
	largest_error = 0.0
	for old_s in _archived_strips:
		if is_instance_valid(old_s):
			old_s.queue_free()
	_archived_strips.clear()
	chassis.position = curve.sample_baked(0.0)
	var direction := curve.sample_baked(LOOK_AHEAD)-chassis.position
	chassis.rotation.y = atan2(direction.x,direction.z)
	samples = PackedVector3Array([chassis.position+Vector3.UP*.007])
	floor_tape.hide()
	roll.rotation.z = 0.0
	roll.scale = Vector3.ONE
	for wheel in wheels:wheel.rotation.x = 0.0
	note = "READY"
	_pose_feed()
	_update_readout()


func next_stock() -> void:
	if driven:
		cycle_drive_stock()
		return
	if not _can_change():return
	stock_index = (stock_index+1)%STOCKS.size()
	_load_stock()
	reset_run()


func _finish_strip() -> void:
	# A pause must break the mesh as well as stop the metre counter.
	if samples.size() >= 2:
		var kept := Strip.new()
		kept.name = "DrivenTapeSegment_%d" % _archived_strips.size()
		kept.tape_width = WIDTHS[stock_index]
		kept.material_override = floor_tape.material_override
		add_child(kept)
		kept.draw_surface_path(samples.duplicate(), Vector3.UP, true)
		_archived_strips.append(kept)
	samples.clear()
	floor_tape.hide()


func cycle_drive_stock() -> void:
	_finish_strip()
	stock_index = (stock_index + 1) % STOCKS.size()
	_load_stock()
	samples = PackedVector3Array([chassis.position + Vector3.UP * 0.007])
	floor_tape.hide()
	_update_readout()


func next_guide() -> void:
	if not _can_change():return
	guide_index = (guide_index+1)%GUIDES.size()
	_build_guide()
	reset_run()


func _can_change() -> bool:
	if running or driven or metres > 0.0:
		note = "RESET BEFORE CHANGING THE SETUP"
		_update_readout()
		return false
	return true


func toggle_run() -> void:
	if done or driven:return
	running = not running
	note = "FOLLOWING" if running else "HOLD"
	_update_readout()
	if running and not auto_run and is_inside_tree():
		var g := get_tree().get_first_node_in_group("void_game")
		if g != null and g.has_meta("inner_opera"):
			var opera: Variant = g.get_meta("inner_opera")
			if opera is Object and is_instance_valid(opera) and opera.has_method("request_exhibit_song"):
				opera.call("request_exhibit_song", "descent_f004_tape_robot", false)


# ───────────────────────────────────────────────────────────────────────────
# BECOMING-TAPE: TOUCH-TO-ENTER, SCALE-DOWN VIEW, DRIVING, REAR MIRROR & DETACH
# ───────────────────────────────────────────────────────────────────────────

func _on_touch_body_entered(_b: Node3D) -> void:
	# Entry is now deliberate via [Y] (handled by MachineEntryHUD) — walking near shows the blinking HUD prompt.
	pass


func is_machine_occupied() -> bool:
	return driven


func can_enter_machine() -> bool:
	return drivable and not driven and not _detaching and _detach_cooldown <= 0.0


func get_machine_entry_point() -> Vector3:
	return chassis.global_position if is_instance_valid(chassis) else global_position


func get_machine_secondary_entry_point() -> Vector3:
	# Keep entry active beside the Tape Follower console & runway center even when auto_run drives chassis to the far end!
	return to_global(Vector3(-0.8, 0.0, 1.4))


func get_machine_entry_radius() -> float:
	return 5.5


func get_machine_hud_name() -> String:
	return "TAPE MACHINE"


func get_machine_controls_hint() -> String:
	if _is_vr_driver:
		return "L-Stick Drive · R-Stick Steer · A Feed (%s) · B Stock (%s)" % [
			"ON" if _laying_tape else "OFF", STOCKS[stock_index].to_upper()
		]
	return "[W/S] Drive · [A/D] Steer · [Space] Feed (%s) · [T] Stock (%s) · DETACH" % [
		"ON" if _laying_tape else "OFF", STOCKS[stock_index].to_upper()
	]


func toggle_drive_feed() -> void:
	if _laying_tape:
		_finish_strip()
	else:
		samples = PackedVector3Array([chassis.position + Vector3.UP * 0.007])
	_laying_tape = not _laying_tape
	_update_readout()


func handle_vr_button(button: String) -> bool:
	if not driven or _detaching:
		return false
	match button:
		"ax_button":
			toggle_drive_feed()
			return true
		"by_button":
			cycle_drive_stock()
			return true
	return false


func _get_vr_raw_hmd_offset(prev_scale: float) -> Vector3:
	if not is_instance_valid(_driver_cam):
		return Vector3(0.0, 1.55, 0.0)
	var s := maxf(0.05, prev_scale)
	var raw := _driver_cam.position / s
	if raw.y < 0.25:
		raw.y = 1.55
	return raw


func _clear_vr_body_fade(player_body: Node) -> void:
	if not is_instance_valid(player_body):
		return
	if "_fade" in player_body:
		var fnode: Variant = player_body.get("_fade")
		if is_instance_valid(fnode) and fnode.has_method("set_fade_level"):
			fnode.call("set_fade_level", player_body, Color(0.0, 0.0, 0.0, 0.0))
	if "_fade_value" in player_body:
		player_body.set("_fade_value", 0.0)


func _restore_vr_providers() -> void:
	for entry in _vr_saved_providers:
		var p: Variant = entry.get("node")
		if is_instance_valid(p) and "enabled" in p:
			p.set("enabled", bool(entry.get("enabled", true)))
	_vr_saved_providers.clear()


func _exit_tree() -> void:
	if driven:
		if _is_vr_driver and is_instance_valid(_driver_origin):
			_driver_origin.world_scale = _saved_world_scale
			XRServer.world_scale = _saved_world_scale
		if is_instance_valid(_driver_cam):
			_driver_cam.near = _saved_cam_near
		if is_instance_valid(_driver_body) and "enabled" in _driver_body:
			_driver_body.set("enabled", true)
		_restore_vr_providers()
		if is_instance_valid(_driver_care_body):
			_driver_care_body.visible = true
		driven = false
		_detaching = false


func _find_player_body() -> CharacterBody3D:
	var tree := get_tree()
	if tree == null:
		return null
	var g := tree.get_first_node_in_group("void_game")
	if is_instance_valid(g) and g.get("body") is CharacterBody3D:
		_driver_game = g
		return g.get("body") as CharacterBody3D
	for grp in ["player_body", "player"]:
		var n := tree.get_first_node_in_group(grp)
		if n is CharacterBody3D:
			return n as CharacterBody3D
	return null


func attach_driver() -> bool:
	if not drivable or driven or _detaching or _detach_cooldown > 0.0:
		return false
	var player := _find_player_body()
	if not is_instance_valid(player):
		return false
	var cam: Camera3D = null
	if is_instance_valid(_driver_game) and _driver_game.get("camera") is Camera3D:
		cam = _driver_game.get("camera") as Camera3D
	else:
		cam = get_viewport().get_camera_3d()
	if not is_instance_valid(cam):
		return false

	_driver_body = player
	_driver_cam = cam
	_driver_care_body = get_tree().get_first_node_in_group("void_care_bodies")
	_driver_origin = cam.get_parent() as XROrigin3D
	_is_vr_driver = _driver_origin != null and cam is XRCamera3D

	running = false
	done = false
	driven = true
	_detaching = false
	_laying_tape = true
	_drive_speed = 0.0
	_steer_angle = 0.0
	_head_yaw = 0.0
	_head_pitch = -0.06
	_transition = 0.0

	_saved_body_scale = float(_driver_body.get_meta("ada_body_scale", 1.0))
	_saved_cam_pos = _driver_cam.position
	_saved_cam_near = _driver_cam.near
	_saved_cam_fov = _driver_cam.fov
	_enter_start_cam_xf = _driver_cam.global_transform
	if _is_vr_driver:
		_saved_world_scale = maxf(0.05, _driver_origin.world_scale)
		_saved_origin_xf = _driver_origin.global_transform
		_vr_enter_raw_hmd = _get_vr_raw_hmd_offset(_saved_world_scale)
		var cam_fwd := -_driver_cam.transform.basis.z
		cam_fwd.y = 0.0
		_vr_enter_head_yaw = atan2(-cam_fwd.x, -cam_fwd.z) if cam_fwd.length_squared() > 0.0001 else 0.0
		_vr_saved_providers.clear()
		if "enabled" in _driver_body:
			_driver_body.set("enabled", false)
		if "_movement_providers" in _driver_body:
			var provs: Variant = _driver_body.get("_movement_providers")
			if provs is Array:
				for p in provs:
					if is_instance_valid(p) and "enabled" in p:
						_vr_saved_providers.append({"node": p, "enabled": bool(p.get("enabled"))})
						p.set("enabled", false)
		_clear_vr_body_fade(_driver_body)
	else:
		if "enabled" in _driver_body:
			_driver_body.set("enabled", false)

	add_to_group("tape_machine_driving")
	if is_instance_valid(_touch_hint):
		_touch_hint.visible = false
	if is_instance_valid(_enter_btn):
		_enter_btn.visible = false
		_enter_btn.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(_mirror_vp):
		_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		if _driver_cam.environment != null:
			_mirror_cam.environment = _driver_cam.environment
	if is_instance_valid(_hud_layer):
		_hud_layer.visible = (get_tree().get_first_node_in_group("machine_entry_hud") == null)

	# Start fresh continuous driven tape strip from current chassis location
	if samples.size() < 2:
		samples = PackedVector3Array([chassis.position + Vector3.UP * 0.007])
	note = "DRIVEN BY MODEL B"
	_update_readout()
	return true


func detach_driver() -> void:
	if not driven or _detaching:
		return
	_detaching = true
	_drive_speed = 0.0
	_steer_angle = 0.0
	# Pick a safe floor-supported spot ~1.05 m beside the Tape Machine so Model B grows back cleanly
	var side_candidates := [
		chassis.to_global(Vector3(-1.15, 0.0, 0.15)),
		chassis.to_global(Vector3(1.15, 0.0, 0.15)),
		chassis.to_global(Vector3(0.0, 0.0, -1.25)),
		chassis.to_global(Vector3(0.0, 0.0, 1.25)),
	]
	_detach_target_pos = side_candidates[0]
	var space := get_world_3d().direct_space_state
	if space != null:
		var origin_chk := chassis.to_global(Vector3(0.0, 0.65, 0.15))
		var fallback_found := false
		for cand: Vector3 in side_candidates:
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(cand + Vector3.UP * 0.5, cand - Vector3.UP * 0.5, 1))
			if hit.is_empty():
				continue
			var ground_spot := Vector3(cand.x, hit.position.y + 0.05, cand.z)
			if not fallback_found:
				_detach_target_pos = ground_spot
				fallback_found = true
			# Prefer a side candidate with an unobstructed line from the car so Model B never grows inside a column.
			var blocked := space.intersect_ray(PhysicsRayQueryParameters3D.create(origin_chk, ground_spot + Vector3.UP * 0.65, 1))
			if blocked.is_empty():
				_detach_target_pos = ground_spot
				break
	var to_car := chassis.global_position - _detach_target_pos
	_detach_target_yaw = atan2(-to_car.x, -to_car.z)
	if _is_vr_driver and is_instance_valid(_driver_origin):
		_vr_detach_origin_yaw = _driver_origin.global_rotation.y
		_vr_detach_raw_hmd = _get_vr_raw_hmd_offset(_driver_origin.world_scale)
	note = "DETACHING..."
	_update_readout()


func _finish_detach() -> void:
	driven = false
	_detaching = false
	_transition = 0.0
	_detach_cooldown = 1.2
	remove_from_group("tape_machine_driving")

	if _is_vr_driver and is_instance_valid(_driver_origin):
		var prev_ws := maxf(0.05, _driver_origin.world_scale)
		var raw_hmd := _get_vr_raw_hmd_offset(prev_ws) if is_instance_valid(_driver_cam) else _vr_detach_raw_hmd
		_driver_origin.world_scale = _saved_world_scale
		XRServer.world_scale = _saved_world_scale
		if is_instance_valid(_driver_cam):
			_driver_cam.near = _saved_cam_near
		var detach_basis := Basis(Vector3.UP, _vr_detach_origin_yaw)
		var flat_hmd := Vector3(raw_hmd.x, 0.0, raw_hmd.z) * _saved_world_scale
		_driver_origin.global_basis = detach_basis
		_driver_origin.global_position = _detach_target_pos - (detach_basis * flat_hmd)
		if is_instance_valid(_driver_body):
			_driver_body.set_meta("ada_body_scale", _saved_body_scale)
			_driver_body.global_transform = Transform3D(detach_basis, _detach_target_pos)
			_driver_body.velocity = Vector3.ZERO
			if "on_ground" in _driver_body:
				_driver_body.set("on_ground", false)
			if "ground_control_velocity" in _driver_body:
				_driver_body.set("ground_control_velocity", Vector2.ZERO)
			_clear_vr_body_fade(_driver_body)
			if "enabled" in _driver_body:
				_driver_body.set("enabled", true)
		_restore_vr_providers()
		if is_instance_valid(_driver_game) and _driver_game.has_method("rebase_player_motion"):
			_driver_game.call("rebase_player_motion")
	else:
		if is_instance_valid(_driver_body):
			_driver_body.set_meta("ada_body_scale", _saved_body_scale)
			_driver_body.global_position = _detach_target_pos
			_driver_body.velocity = Vector3.ZERO
			_driver_body.rotation = Vector3(0.0, _detach_target_yaw, 0.0)
			if "enabled" in _driver_body:
				_driver_body.set("enabled", true)
		if is_instance_valid(_driver_cam):
			_driver_cam.position = _saved_cam_pos
			_driver_cam.rotation = Vector3(-0.18, 0.0, 0.0)
			_driver_cam.near = _saved_cam_near
			_driver_cam.fov = _saved_cam_fov
		if is_instance_valid(_driver_game) and _driver_game.has_method("rebase_player_motion"):
			_driver_game.call("rebase_player_motion")
	if is_instance_valid(_driver_care_body):
		_driver_care_body.visible = true
	if is_instance_valid(_mirror_vp):
		_mirror_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_instance_valid(_touch_hint):
		_touch_hint.visible = true
	if is_instance_valid(_enter_btn):
		_enter_btn.visible = true
		_enter_btn.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(_hud_layer):
		_hud_layer.visible = false

	_driver_body = null
	_driver_cam = null
	_driver_origin = null
	_is_vr_driver = false
	note = "DETACHED · TAPE KEPT ON FLOOR"
	_update_readout()


func set_mirror_live(enabled: bool, env: Environment = null) -> void:
	if is_instance_valid(_mirror_vp):
		_mirror_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
		if env != null and is_instance_valid(_mirror_cam):
			_mirror_cam.environment = env


func set_scripted_drive(active_drive: bool, throttle: float, steer: float) -> void:
	_scripted_drive = active_drive
	_scripted_throttle = throttle
	_scripted_steer = steer


func get_cockpit_eye_transform() -> Transform3D:
	# Global Transform3D of the scaled-down driver's eyes inside the Tape Machine looking forward (+Z of chassis!)
	var eye_pos := chassis.to_global(SEAT_EYE_LOCAL)
	var fwd := chassis.global_basis.z.normalized()
	var up := chassis.global_basis.y.normalized()
	var base_b := Basis.looking_at(fwd, up)
	var head_b := Basis(Vector3.UP, _head_yaw) * Basis(Vector3.RIGHT, _head_pitch)
	return Transform3D(base_b * head_b, eye_pos)


func _update_rear_mirror_camera() -> void:
	if not is_instance_valid(_mirror_cam) or not is_instance_valid(chassis):
		return
	# Mounted right above the rear TapeRoll looking back (-Z) and downward over the freshly laid floor tape!
	var m_pos := chassis.to_global(Vector3(0.0, 0.62, -0.14))
	var back_target := chassis.to_global(Vector3(0.0, 0.02, -1.75))
	_mirror_cam.look_at_from_position(m_pos, back_target, Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if not drivable:
		return
	if driven and not _detaching:
		if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _is_vr_driver:
			# Free head-look inside the miniature cockpit (look up at rear mirror, look down at DETACH button!)
			_head_yaw = clampf(_head_yaw - event.relative.x * 0.0022, -1.25, 1.25)
			_head_pitch = clampf(_head_pitch - event.relative.y * 0.0022, -0.85, 0.80)
		elif event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_ESCAPE:
					detach_driver()
					get_viewport().set_input_as_handled()
				KEY_Y, KEY_E:
					if get_tree().get_first_node_in_group("machine_entry_hud") == null:
						detach_driver()
						get_viewport().set_input_as_handled()
				KEY_T:
					cycle_drive_stock()
					get_viewport().set_input_as_handled()
				KEY_SPACE:
					toggle_drive_feed()
					get_viewport().set_input_as_handled()
		return

	if not driven and _detach_cooldown <= 0.0 and get_tree().get_first_node_in_group("machine_entry_hud") == null and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_Y, KEY_E]:
		var player := _find_player_body()
		if is_instance_valid(player) and minf(player.global_position.distance_to(chassis.global_position), player.global_position.distance_to(get_machine_secondary_entry_point())) < get_machine_entry_radius():
			if attach_driver():
				get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if _detach_cooldown > 0.0:
		_detach_cooldown = maxf(0.0, _detach_cooldown - delta)

	if driven or _scripted_drive:
		_step_driven_car(delta)
		_update_rear_mirror_camera()
		return

	if _mirror_vp != null and _mirror_vp.render_target_update_mode == SubViewport.UPDATE_ALWAYS:
		_update_rear_mirror_camera()

	if done and auto_loop:
		_loop_pause += delta
		if _loop_pause >= 4.0:
			_loop_pause = 0.0
			reset_run()
			toggle_run()
		return
	if not running:return
	var here := chassis.position
	var length := curve.get_baked_length()
	var end := curve.sample_baked(length)
	var nose := here+chassis.basis.z*.17
	var observed := curve.get_closest_offset(nose)
	var target := curve.sample_baked(minf(length,observed+LOOK_AHEAD))
	var heading := atan2(target.x-here.x,target.z-here.z)
	var previous := chassis.rotation.y
	chassis.rotation.y = rotate_toward(previous,heading,3.5*delta)
	var step := SPEED*delta
	var next := here+chassis.basis.z*step
	if here.distance_to(end)<=step*1.15:next = end
	var at := to_global(next)
	var ground := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*.04,at-Vector3.UP*.16,1))
	if ground.is_empty() or absf(ground.position.y-at.y)>.025:
		running = false
		note = "NO FLOOR / HELD"
		_update_readout()
		return
	chassis.position = next
	var paid := next.distance_to(here)
	metres += paid
	var turn := angle_difference(previous,chassis.rotation.y)
	for i in wheels.size():wheels[i].rotation.x += (paid+float(i*2-1)*.28*turn)/WHEEL_RADIUS
	roll.rotation.z += paid/_radius()
	roll.scale = Vector3(_radius()/RollVisual.RADIUS,_radius()/RollVisual.RADIUS,1)
	var error := curve.get_closest_point(next).distance_to(next)
	largest_error = maxf(largest_error,error)
	var line := chassis.to_local(to_global(curve.sample_baked(observed)))
	for i in sensors.size():
		var glow: StandardMaterial3D = sensors[i].material_override
		glow.emission_energy_multiplier = 1.8 if line.x*float(i*2-1)>=0 else .25
	var tail := next+Vector3.UP*.007
	if samples[-1].distance_to(tail)>=.065 or next==end:
		samples.append(tail)
	var preview := samples.duplicate()
	if preview[-1]!=tail:preview.append(tail)
	floor_tape.draw_surface_path(preview,Vector3.UP,true)
	_pose_feed()
	if next==end:
		done = true
		running = false
		note = "FINISHED / RESET FOR ANOTHER RUN"
	_update_readout()


func _step_driven_car(delta: float) -> void:
	# Smooth scale-down enter / scale-up detach transition
	if driven:
		if _detaching:
			_transition = maxf(0.0, _transition - delta * 2.2)
			_apply_driver_camera_and_scale()
			if _transition <= 0.001:
				_finish_detach()
				return
		else:
			_transition = minf(1.0, _transition + delta * 1.8)

	# Gather throttle & steer from scripted driver, desktop WASD, or VR thumbstick
	var throttle := 0.0
	var steer := 0.0
	if _scripted_drive:
		throttle = _scripted_throttle
		steer = _scripted_steer
	elif driven and not _detaching:
		throttle = float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)) \
			- float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
		steer = float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)) \
			- float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
		if _is_vr_driver and is_instance_valid(_driver_origin):
			var lh := _driver_origin.get_node_or_null("LeftHand") as XRController3D
			var rh := _driver_origin.get_node_or_null("RightHand") as XRController3D
			if lh != null:
				var ax := lh.get_vector2("primary")
				if absf(ax.y) > 0.12: throttle = ax.y
				if absf(ax.x) > 0.12: steer = -ax.x
			if rh != null:
				var rax := rh.get_vector2("primary")
				if absf(rax.x) > 0.12: steer = -rax.x

	var target_spd := throttle * (DRIVE_MAX_SPEED if throttle >= 0.0 else DRIVE_REV_SPEED)
	_drive_speed = lerpf(_drive_speed, target_spd, minf(1.0, delta * 6.5))
	_steer_angle = lerpf(_steer_angle, steer, minf(1.0, delta * 9.0))
	if is_instance_valid(_steering_wheel):
		_steering_wheel.rotation.z = -_steer_angle * deg_to_rad(42.0)

	# Steer differential drive (can pivot even slowly in tight corners like a real differential tape robot!)
	var turn_sign := -1.0 if _drive_speed < -0.08 else 1.0
	var d_yaw := _steer_angle * DRIVE_TURN_RATE * turn_sign * delta
	chassis.rotation.y += d_yaw

	var here := chassis.position
	var step_vec := chassis.basis.z * (_drive_speed * delta)
	var next := here + step_vec

	# Safety rays: stay on real floor slab (don't drive into shafts!) and don't clip through pillars
	var space := get_world_3d().direct_space_state
	var can_move := true
	if space != null and step_vec.length() > 0.0005:
		var at := to_global(next)
		var g_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.12, at - Vector3.UP * 0.25, 1))
		if g_hit.is_empty() or absf(g_hit.position.y - at.y) > 0.08:
			can_move = false
			note = "EDGE / SHAFT HELD"
		else:
			var nose_from := to_global(here + Vector3.UP * 0.18)
			var nose_to := to_global(next + chassis.basis.z * (0.36 if _drive_speed >= 0.0 else -0.22) + Vector3.UP * 0.18)
			var w_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(nose_from, nose_to, 1))
			if not w_hit.is_empty():
				can_move = false
				note = "OBSTACLE HELD"

	if can_move:
		chassis.position = next
		var paid := next.distance_to(here)
		var signed_paid := paid if _drive_speed >= 0.0 else -paid
		for i in wheels.size():
			wheels[i].rotation.x += (signed_paid + float(i * 2 - 1) * 0.28 * d_yaw) / WHEEL_RADIUS
		if _laying_tape and paid > 0.001:
			metres += paid
			roll.rotation.z += paid / _radius()
			roll.scale = Vector3(_radius() / RollVisual.RADIUS, _radius() / RollVisual.RADIUS, 1.0)
			var tail := next + Vector3.UP * 0.007
			if samples.is_empty() or samples[-1].distance_to(tail) >= 0.065:
				samples.append(tail)
			var preview := samples.duplicate()
			if preview.size() >= 1 and preview[-1] != tail:
				preview.append(tail)
			if preview.size() >= 2:
				floor_tape.draw_surface_path(preview, Vector3.UP, true)
			_pose_feed()
			note = "DRIVING · LAYING %s" % STOCKS[stock_index].to_upper()
		elif paid > 0.001:
			note = "DRIVING · COASTING"

	# Line sensors glow warm cyan/pink with turn direction!
	for i in sensors.size():
		var glow: StandardMaterial3D = sensors[i].material_override
		var side_match := (_steer_angle * float(i * 2 - 1)) >= -0.05
		glow.emission_energy_multiplier = 2.0 if side_match else 0.45

	if driven:
		_apply_driver_camera_and_scale()
	_update_readout()


func _apply_driver_camera_and_scale() -> void:
	if not is_instance_valid(_driver_body) or not is_instance_valid(_driver_cam):
		return
	var s := _transition * _transition * (3.0 - 2.0 * _transition)
	var cur_scale := lerpf(_saved_body_scale, DRIVER_SCALE, s)
	_driver_body.set_meta("ada_body_scale", cur_scale)

	var seat_xf := get_cockpit_eye_transform()
	if _is_vr_driver and is_instance_valid(_driver_origin):
		var prev_ws := maxf(0.05, _driver_origin.world_scale)
		var cur_ws := lerpf(_saved_world_scale, DRIVER_SCALE, s)
		var raw_hmd := _get_vr_raw_hmd_offset(prev_ws)
		_driver_origin.world_scale = cur_ws
		XRServer.world_scale = cur_ws
		_driver_cam.near = lerpf(_saved_cam_near, 0.012, s)

		var car_fwd := chassis.global_basis.z
		car_fwd.y = 0.0
		var car_fwd_yaw := atan2(-car_fwd.x, -car_fwd.z) if car_fwd.length_squared() > 0.0001 else (chassis.global_rotation.y + PI)
		var seat_origin_yaw := car_fwd_yaw - _vr_enter_head_yaw
		var seat_origin_basis := Basis(Vector3.UP, seat_origin_yaw)
		var seat_eye_world := chassis.to_global(SEAT_EYE_LOCAL)
		var seat_origin_pos := seat_eye_world - (seat_origin_basis * (raw_hmd * cur_ws))

		if _detaching:
			var detach_basis := Basis(Vector3.UP, _vr_detach_origin_yaw)
			var flat_hmd := Vector3(raw_hmd.x, 0.0, raw_hmd.z) * cur_ws
			var detach_origin_pos := _detach_target_pos - (detach_basis * flat_hmd)
			_driver_origin.global_basis = detach_basis.slerp(seat_origin_basis, s).orthonormalized()
			_driver_origin.global_position = detach_origin_pos.lerp(seat_origin_pos, s)
		else:
			var start_basis := _saved_origin_xf.basis.orthonormalized()
			_driver_origin.global_basis = start_basis.slerp(seat_origin_basis, s).orthonormalized()
			_driver_origin.global_position = _saved_origin_xf.origin.lerp(seat_origin_pos, s)

		_driver_body.global_position = _detach_target_pos.lerp(chassis.to_global(Vector3(0.0, 0.06, 0.19)), s) if _detaching else chassis.to_global(Vector3(0.0, 0.06, 0.19))
		_driver_body.velocity = Vector3.ZERO
		if is_instance_valid(_driver_care_body):
			_driver_care_body.visible = s < 0.65
	else:
		# Desktop: smoothly scale down eye height & glide camera into the tiny Tape Machine cockpit!
		_driver_body.global_position = _detach_target_pos.lerp(chassis.to_global(Vector3(0.0, 0.06, 0.19)), s) if _detaching else chassis.to_global(Vector3(0.0, 0.06, 0.19))
		_driver_cam.near = lerpf(_saved_cam_near, 0.012, s)
		_driver_cam.fov = lerpf(_saved_cam_fov, 68.0, s)
		if _detaching:
			var stand_pos := _detach_target_pos + Vector3(0.0, 1.6, 0.0)
			var stand_b := Basis(Vector3.UP, _detach_target_yaw) * Basis(Vector3.RIGHT, -0.18)
			_driver_cam.global_transform = Transform3D(stand_b.slerp(seat_xf.basis, s), stand_pos.lerp(seat_xf.origin, s))
		else:
			_driver_cam.global_transform = Transform3D(
				_enter_start_cam_xf.basis.orthonormalized().slerp(seat_xf.basis, s),
				_enter_start_cam_xf.origin.lerp(seat_xf.origin, s)
			)
		# Keep first-person cockpit view unobstructed while seated inside the 42 cm chassis
		if is_instance_valid(_driver_care_body):
			_driver_care_body.visible = s < 0.72

	if is_instance_valid(_hud_lbl):
		_hud_lbl.text = "BECOMING-TAPE (SCALE %.2fx)  ·  [W/S] Drive  [A/D] Steer  [Space] Feed (%s)  [T] Stock (%s)  ·  Click DETACH or press [Y] / [E] to exit" % [
			cur_scale, "ON" if _laying_tape else "OFF", STOCKS[stock_index].to_upper()
		]


func _radius() -> float:
	return sqrt(maxf(pow(RollVisual.CORE,2),pow(RollVisual.RADIUS,2)-.0016*metres/PI))


func _pose_feed() -> void:
	var start := ROLL_AT+Vector3(0,-.12*_radius(),-sqrt(.9856)*_radius())
	var end := Vector3(0,.007,-.15)
	var normal := (end-start).cross(Vector3.RIGHT).normalized()
	feed.draw_surface_path(PackedVector3Array([start,end]),normal)
	feed_skin.uv1_offset.x = fposmod((metres-start.distance_to(end))*feed_skin.uv1_scale.x,1.0)


func _update_readout() -> void:
	readout.text = "%s / %s / %.2f m LAID\n%s" % [GUIDES[guide_index],STOCKS[stock_index].to_upper(),metres,note]
	if is_instance_valid(_dash_readout):
		_dash_readout.text = "%s · %.2fm\n%s" % [STOCKS[stock_index].to_upper(), metres, "FEED ON" if _laying_tape else "COAST"]
