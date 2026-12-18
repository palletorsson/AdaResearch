extends "res://addons/godot-xr-tools/staging/scene_base.gd"
## Roof and authored floors. Checkpoints require a safe slab or balcony landing.
const Health := preload("health.gd")
const CamcorderHUD := preload("camcorder_hud.gd")
const SightEffect := preload("sight_effect.gd")
const ChromaGateEffect := preload("chroma_gate_effect.gd")
const ObservationLedger := preload("res://commons/void/observation_ledger.gd")
var charge: Node
var health: Node # Existing artifacts address this alias of the same charge resource.
var charge_display: Control
var _last_charge_position := Vector3.ZERO
var _charge_position_valid := false
var _airborne_peak := 0.0
var _movement_settle := 0.0
var _landing_cost_armed := false
var sight: Node
var chroma_gate: Node
var hurt_time := 0.0
const IMPACT_FLASH_SECONDS := 0.50
const IMPACT_SHAKE_SECONDS := 0.65
const IMPACT_BLINK_SECONDS := 2.0
const IMPACT_SHAKE_OFFSET := 0.024
const IMPACT_SHAKE_ROLL := 0.115
const IMPACT_SHAKE_PITCH := 0.068
var impact_flash_time := 0.0
var impact_flash_peak := 0.78
var impact_flash_color := Color(1.0, 0.98, 0.92)
var impact_flash_rect: ColorRect
var shake_time := 0.0
var shake_strength := 0.0
var _shake_phase := 0.0
var _shake_pitch := 0.0
var _last_impact_sound_msec := -1000
var _impact_audio: AudioStreamPlayer3D
static var _impact_boom_wav: AudioStreamWAV = null
const Architecture := preload("architecture.gd")
const Atmosphere := preload("atmosphere.gd")
const RenderQuality := preload("render_quality.gd")
@export_enum("Balanced (4x MSAA)", "Performance (2x MSAA)") var visual_quality: int = 0
var render_quality: Node
const MuseumRig := preload("res://commons/player/museum_rig.tscn")
const FloorStream := preload("floor_stream.gd")
const Soundscape := preload("soundscape.gd")
const MotionMeter := preload("motion_meter.gd")
static var motion_test_requested := false
## Menu selection is consumed by the next main-tower instance, never persisted
## into a separate trial or into the player's museum progress.
static var requested_floor := -1
static var menu_play_requested := false
var _remember_floor := false
static var requested_drone_dock := false
var _start_at_drone_dock := false
static var requested_lines_entry := ""
var _lines_entry := ""
static var keeps_route_requested := false
var keeps_route: CanvasLayer
var soundscape: Node3D
var floor_stream: Node
## Full architecture/editor captures can opt out; gameplay streams by default.
@export var stream_floors := true
@export var trial_id := ""
var trial_session: Node
const Walker := preload("walker.gd")
const PlayerRules := preload("player_rules.gd")
const Jump := preload("jump.gd")
const Ground := preload("res://addons/godot-xr-tools/overrides/ground_physics_settings.gd")
const Route := preload("res://commons/hazards/biome_ladder/route.gd")
const HARD_LANDING_SPEED := 9.8
## A FALL PAST A FLOOR (Palle, 2026-11-23): how far under a floor's level a falling body has missed that floor, and
## what the miss costs of the charge. Three metres is deeper than any basin or pool a floor carries.
const FALL_MISS_DEPTH := 3.0
const MISSED_FLOOR_DAMAGE := 15.0
const FALL_DAMAGE := 0.0 # Falls and jumps are free; legacy callers read this value.
const FLOOR_TOLERANCE := 0.35
const DEATH_RED := Color(0.12, 0.003, 0.009)
const FADE_IN_SECONDS := 0.3
const RELOCATE_SECONDS := 0.65
const FADE_OUT_START := 0.85
const RESPAWN_SECONDS := 1.2

signal checkpoint_saved(floor_index: int)
signal died(reason: String)
signal respawned(floor_index: int)

var force_xr := false # Physics tests provide synthetic trackers; no headset required.
var vr := false
var floor_editor: Node
var machine_entry_hud: Node
var building: Node3D
var atmosphere: Node3D
var body: CharacterBody3D
var camera: Camera3D
var jump: Node3D
var studio_wardrobe: CostumeWardrobe
var first_pattern_floor := -1
var checkpoint := 0:
	set(value):
		var changed := checkpoint != value
		checkpoint = value
		if changed and _remember_floor:
			_store_tower_checkpoint()
		if changed and trial_id.is_empty():
			_record_ledger_floor(value)
		if is_instance_valid(studio_wardrobe) and trial_id.is_empty():
			studio_wardrobe.outfits_available = first_pattern_floor >= 0 and value >= first_pattern_floor
			_update_badge_tee()
		_update_floor_display()
var deaths := 0
var cushioned_landings := 0
var last_impact := 0.0
var last_death := ""
var airborne_speed := 0.0
var fall_start_y := 0.0 # Last support height, not the apex of a jump.
var stable_floor := -1
var stable_time := 0.0
var recovering := false
var recovery_time := 0.0
var recovery_placed := false
var ready_for_play := false
var returning := false
var status: Label3D
var fade: MeshInstance3D
var fade_material: StandardMaterial3D
var desktop_help: CanvasLayer
var desktop_controls: PanelContainer
var notice_time := 5.0
var stuck: Node
var old_stuck := false
var mushroom: Node
var old_mushroom_mode := Node.PROCESS_MODE_INHERIT
var mushroom_connections: Array[Dictionary] = []
var mushroom_layers: Array[CanvasLayer] = []
var pickups: Array[Node3D] = []
var pointers: Array[Node3D] = []
var coordinate_point: RigidBody3D
var point_home: Transform3D
var catalyst: Node3D
var catalyst_was_processing := true
var catalyst_was_unlocked := false
var laser_unlocked := true # Catalyst and supplied canisters coexist in this trial.
var throwable_tools := true # Void uses inventory objects instead of catalyst shooting.
signal laser_acquired()
var previous_desktop_source: WeakRef
var prefab_inventory: Node
var inventory_board: Node3D
var discovery_pause: CanvasLayer
var pattern_studio_hud: CanvasLayer

## Milliseconds per startup phase, read by tools/probes/void_startup_profile.gd.
var startup_timings: Dictionary = {}

func _ready() -> void:
	var startup_at := Time.get_ticks_usec()
	# Opening is built before the floor is consumed below. Leave the arrival crate
	# only for an explicit debug flight request on the main tower.
	_start_at_drone_dock = OS.is_debug_build() and requested_drone_dock and requested_floor in [0, 3]
	add_to_group("void_game")
	discovery_pause=preload("res://commons/void/discovery_pause.gd").new()
	discovery_pause.name="DiscoveryPause";add_child(discovery_pause)
	pattern_studio_hud = preload("res://commons/void/architectural_kit/tower_pattern_studio_hud.gd").new()
	pattern_studio_hud.name = "TowerPatternStudioHud"
	add_child(pattern_studio_hud)
	prefab_inventory = preload("prefab_inventory.gd").new()
	prefab_inventory.name = "PrefabInventory"
	add_child(prefab_inventory)
	prefab_inventory.earned.connect(func(id):
		if trial_id.is_empty(): ObservationLedger.record_tool(str(id))
		_notice("PREFAB UNLOCKED / " + str(prefab_inventory.definitions[id].title) + "\nI / left stick click: inventory. Available in the live editor."))
	charge = Health.new()
	health = charge
	health.name = "BodyCharge"
	add_child(health)
	health.depleted.connect(func(): die("Charge depleted"))
	health.changed.connect(_on_health_changed)
	process_physics_priority = 100 # Observe after XRTools' move_and_slide (-100).
	var interface := XRServer.primary_interface
	vr = force_xr or (interface != null and interface.is_initialized())
	for arg in OS.get_cmdline_user_args():
		if arg == "--void-quality=performance": visual_quality = RenderQuality.Profile.PERFORMANCE
	render_quality = RenderQuality.new()
	render_quality.name = "RenderQuality"
	add_child(render_quality)
	render_quality.configure(get_viewport(), visual_quality, vr)
	_suspend_global_tools()
	# The normal base rig's earned ability owns the two-hand catalyst gesture.
	catalyst = get_tree().get_first_node_in_group("first_catalyst_ability") as Node3D
	if catalyst != null:
		catalyst_was_processing = catalyst.is_physics_processing()
		catalyst_was_unlocked = catalyst.unlocked
		if is_instance_valid(catalyst.desktop_source): previous_desktop_source = weakref(catalyst.desktop_source)
		catalyst.desktop_source = null
		catalyst._hide_all()
		catalyst.set_physics_process(false)
		catalyst.set_unlocked(true)
	startup_timings["tools"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	building = Architecture.new()
	trial_id = Architecture.Content.Source.selected(trial_id)
	_start_at_drone_dock = _start_at_drone_dock and trial_id.is_empty()
	if OS.is_debug_build() and requested_floor == 3 and trial_id.is_empty() and requested_lines_entry in ["tape_wall", "scaffold_desk"]:
		_lines_entry = requested_lines_entry
	requested_lines_entry = ""
	if not trial_id.is_empty():
		trial_session = preload("trials/session.gd").new()
		add_child(trial_session)
	building.trial_id = trial_id
	building.name = "Building"
	building.stream_content = stream_floors
	add_child(building)
	startup_timings["architecture"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	building.content.floor_changed.connect(_content_changed)
	building.content.floor_changed.connect(_filter_floor_materials)
	_filter_structural_materials.call_deferred()
	_content_changed(0)
	_build_environment()
	_build_player()
	startup_timings["player_environment"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	soundscape = Soundscape.new()
	soundscape.name = "VoidSoundscape"
	add_child(soundscape)
	soundscape.configure(self)
	# The tower's song (commons/audio/tower_song): one song, a new key and theme on each floor. Off with --no-tower-song.
	preload("res://commons/audio/tower_song/tower_song_player.gd").attach(self)
	body.add_to_group("player_body")
	if trial_id != Architecture.Content.Source.GRID_DRAFT_TRIAL:
		_build_signs()
	_build_feedback()
	inventory_board = preload("inventory_board.gd").new()
	inventory_board.name = "PlayerInventory"
	inventory_board.game = self; inventory_board.inventory = prefab_inventory
	add_child(inventory_board)
	var _machine_hud_script := load("res://commons/artifacts/site_machines/machine_entry_hud.gd")
	if _machine_hud_script != null:
		machine_entry_hud = _machine_hud_script.new()
		machine_entry_hud.call("configure", self)
		add_child(machine_entry_hud)
	startup_timings["signs_inventory"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	if stream_floors:
		floor_stream=FloorStream.new()
		floor_stream.name="FloorStream"
		add_child(floor_stream)
		floor_stream.configure(self)
		atmosphere.environment.fog_enabled=true
		atmosphere.environment.fog_depth_end=30.0
		atmosphere.environment.fog_depth_curve=1.5
		atmosphere.environment.fog_density=1.0
		atmosphere.get_node("WarmSun").directional_shadow_max_distance=28.0
	# Stickers (commons/stickers/, 2026-11-13): hosted on works and floors by name, so they stream with their floor.
	if trial_id.is_empty() and FileAccess.file_exists("res://commons/data/stickers/placements.json"): add_child(load("res://commons/stickers/sticker_world.gd").new())   # load, not preload: a broken sticker script must never stop the Void compiling
	startup_timings["stream_config"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	var start_floor := int(Architecture.Content.Source.definition(trial_id).get("start_floor", 0))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--void-start-floor="): start_floor=clampi(int(arg.trim_prefix("--void-start-floor=")),0,building.spec.levels.size()-1)
	if trial_id.is_empty() and requested_floor >= 0:
		start_floor = clampi(requested_floor, 0, building.spec.levels.size()-1)
		requested_floor = -1
		requested_drone_dock = false
	var wants_keeps_route := keeps_route_requested or "--void-keeps-route" in OS.get_cmdline_user_args()
	keeps_route_requested = false
	if wants_keeps_route and not vr and trial_id.is_empty():
		var route_script := preload("what_the_world_keeps.gd")
		var plan := route_script.read_plan()
		if not plan.is_empty() and not plan.stops.is_empty():
			start_floor = Architecture.Content.Source.spine_floor(plan.stops[0].map)
			if start_floor >= 0:
				keeps_route = route_script.new()
				keeps_route.name = "WhatTheWorldKeeps"
				add_child(keeps_route)
				keeps_route.configure(self, plan)
			else: start_floor = 0
	checkpoint=start_floor
	place_player_at_spawn(start_floor)
	sync_chroma_gate(start_floor)
	sync_wrist_clock(start_floor)
	# Direct launches, filming, drafts and special routes leave the player's save alone.
	_remember_floor = menu_play_requested and trial_id.is_empty() and not wants_keeps_route
	menu_play_requested = false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--void-draft="): _remember_floor = false
	if _remember_floor: _store_tower_checkpoint()
	if trial_id.is_empty(): _record_ledger_floor(checkpoint)
	startup_timings["first_floor"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	ready_for_play = true
	_set_enabled(true)
	# Visual study is explicit and scene-scoped; normal launches retain their look.
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--void-look="):
			var look := preload("res://commons/void/visual_profile.gd").new()
			look.name = "VisualProfileStudy"
			add_child(look)
			look.configure(self,arg.trim_prefix("--void-look="))
	if motion_test_requested or "--void-motion-test" in OS.get_cmdline_user_args():
		motion_test_requested = false
		var meter := MotionMeter.new()
		meter.name = "MotionMeter"
		add_child(meter)
		meter.configure(self, "tower")
	_notice("THE VOID\nFind a landing below.\n" + ("A: jump   X: menu   Hold X: tools   Grip: grab" if vr else "Space: jump   R: retry"))
	if trial_session != null:
		# A trial names its own notice in playable.json; the first trial keeps its text.
		var trial := Architecture.Content.Source.definition(trial_id)
		if trial.has("notice"): _notice(str(trial.get("label", trial_id)).to_upper() + "\n" + str(trial.notice))
		else: _notice("TRANSFORMATION TRIAL\nStill / rise / turn / scale. Then collect.\nA: jump   X: menu   Hold X: tools. R (desktop): reset the encounter. M (desktop): menu.")
	print("[void] A jump / tap X menu / hold X quick select / B last tool / Y machine")

func _build_player() -> void:
	var origin := get_node("XROrigin3D") as XROrigin3D
	if vr:
		# Both base.tscn and the tower instantiate this one player scene.
		# The scene-base placeholder has no body, hands or interaction providers.
		remove_child(origin)
		origin.free()
		origin = MuseumRig.instantiate()
		origin.name = "XROrigin3D"
		origin.get_node("PlayerCustomization").care_body_mode = true
		var left := origin.get_node("LeftHand") as XRController3D
		var right := origin.get_node("RightHand") as XRController3D
		var left_hand := left.get_node("XRToolsCollisionHand")
		var right_hand := right.get_node("XRToolsCollisionHand")
		for hand in [left_hand,right_hand]:
			hand.get_node("FunctionPickup").set_script(preload("force_pickup.gd"))
		jump = right_hand.get_node("MovementJump")
		jump.set_script(Jump) # One A press per jump.
		body = origin.get_node("PlayerBody")
		# Keep the capsule aligned with the head. Hand-direction blending in
		# this XRTools version has a zero-axis rotation when hands line up.
		body.body_forward_mix = 0.0
		var physics := Ground.new()
		physics.jump_velocity = PlayerRules.JUMP
		physics.move_traction = PlayerRules.TRACTION
		physics.move_drag = PlayerRules.DRAG
		body.physics = physics
		body.ground_control = 2 # Air steering is necessary to choose a landing.
		# Apply the museum's existing deadzones before the first movement frame.
		origin.get_node("JoystickDeadzoneFix")._apply_fallback("Void uses museum rig")
		var manager := get_node_or_null("/root/GameManager")
		if manager != null and manager.has_method("get_hand_color"):
			origin.get_node("PlayerCustomization").skin_color = manager.get_hand_color()
		add_child(origin)
		origin.owner = self
		body.owner = self # XRTools scene centering searches owned player bodies.
		# XRTools gathers providers globally; keep this scene's own providers.
		body._movement_providers = [right_hand.get_node("MovementTurn"),
			left_hand.get_node("MovementDirect"), right_hand.get_node("MovementDirect"), jump]
		left.button_pressed.connect(_left_button)
		right.button_pressed.connect(_right_button)
		left.add_to_group("electrical_mine_controllers")
		right.add_to_group("electrical_mine_controllers")
		for hand in [left_hand, right_hand]:
			hand.get_node("MovementDirect").max_speed = PlayerRules.SPEED
			hand.get_node("FunctionPickup").ranged_distance = PlayerRules.GRAB_DISTANCE
			hand.get_node("FunctionPointer").distance = PlayerRules.POINTER_DISTANCE
			hand.get_node("FunctionPointer").collision_mask = PlayerRules.POINTER_MASK
			pickups.append(hand.get_node("FunctionPickup"))
			pointers.append(hand.get_node("FunctionPointer"))
		camera = origin.get_node("XRCamera3D")
	else:
		origin.process_mode = Node.PROCESS_MODE_DISABLED
		origin.hide()
		body = Walker.new()
		body.name = "DesktopWalker"
		add_child(body)
		camera = body.camera
		body.desktop_pointer.ability = catalyst
		if is_instance_valid(catalyst): catalyst.desktop_source = body.desktop_pointer
		# The inventory on the desktop: Tab chooses, F places / drags, X takes back (commons/player/inventory_desktop.gd).
		var desk_inventory := preload("res://commons/player/inventory_desktop.gd").new()
		desk_inventory.name = "DesktopInventory"; desk_inventory.setup(self, camera)
		add_child(desk_inventory)
	camera.near = 0.05
	# Skyline reaches the foot of the tower; retain its full silhouette in both eyes.
	camera.far = maxf(1800.0, atmosphere.city.skyline_span + 1000.0)
	# Keep the same environment on the active desktop or XR camera even
	# when the staging scene has its own WorldEnvironment.
	camera.environment = atmosphere.environment
	camera.make_current()
	var care_body := preload("res://commons/void/care_body.gd").new()
	care_body.name = "CareBody"
	add_child(care_body)
	care_body.configure(camera,body)
	if building.content.data.floors.any(func(f):return f.map in ["Ribbon_Patterns_03", "Cloth_Factory", "Pattern_Machines", "PatternFullSpace", "Pattern_Temple", "Pattern_Playground"]):
		# Reuse the museum wardrobe for the original WEAR and mirror controls.
		studio_wardrobe = preload("res://commons/player/costume_wardrobe.gd").new()
		studio_wardrobe.name = "StudioWardrobe"
		studio_wardrobe.mount_path = NodePath("..")
		studio_wardrobe.head_path = camera.get_path()
		studio_wardrobe.appearance_save_path = "user://void_studio_appearance.cfg"
		studio_wardrobe.start_in_base_body = true
		studio_wardrobe.show_base_harness = false
		if trial_id.is_empty():
			first_pattern_floor = Architecture.Content.Source.spine_floor("PatternFullSpace")
			studio_wardrobe.outfit_changed.connect(_update_badge_tee)
		add_child(studio_wardrobe)
	_content_changed(-1)

func _update_badge_tee(_outfit: String = "") -> void:
	var care_body := get_node("CareBody")
	var costume := studio_wardrobe.costume
	# Both fitting rooms need the shell as their bare reference. Elsewhere
	# past Patterns, taking off a chosen outfit reveals the walking shirt.
	var show_walking_shirt := first_pattern_floor >= 0 and checkpoint > first_pattern_floor \
		and checkpoint != Architecture.Content.Source.spine_floor("Cloth_Factory")
	care_body.badge_tee.visible = show_walking_shirt and (not is_instance_valid(costume) or costume.outfit_id == "")

func _content_changed(_index: int) -> void:
	if is_instance_valid(prefab_inventory): prefab_inventory.bind_lesson(building.content,trial_id)
	for mount in building.content.exhibits.values():
		if not is_instance_valid(mount): continue
		var source: Node = mount.get_node_or_null("Artifact")
		if is_instance_valid(source) and source.get_meta("void_source","")=="res://commons/artifacts/drag_catwalk/drag_catwalk.tscn" and is_instance_valid(camera):
			source.viewer = camera
	if is_instance_valid(coordinate_point): return
	for mount in building.content.exhibits.values():
		if not is_instance_valid(mount): continue
		var artifact: Node = mount.get_node_or_null("Artifact")
		if artifact == null: continue # Collected museum pickups free their own node.
		var held := artifact.get_node_or_null("HeldPoint") as RigidBody3D
		if held!=null:
			coordinate_point=held;point_home=held.global_transform;return

func _build_environment() -> void:
	atmosphere = Atmosphere.new()
	atmosphere.quality_device = render_quality.device
	atmosphere.lighter_weather = visual_quality == RenderQuality.Profile.PERFORMANCE
	add_child(atmosphere)
	if trial_id.is_empty():
		var rain := preload("res://commons/void/tower_rain.gd").new()
		rain.name = "TowerRain"
		building.add_child(rain)
		rain.configure(building.spec)

func _build_signs() -> void:
	for index in range(building.spec.levels.size()):
		var y: float = building.spec.levels[index]
		# Leave the north balcony approach clear on the middle floor.
		var sign_x := 3.5 if index > 0 else 0.0
		var sign_at := Vector3(sign_x, y + 1.35, -7.8)
		var sign_turn := 0.0
		if building.content.data.floors[index].map == "Point_Triangle_Context":
			# The north bay is now the proof cubicle. Face the approach from the
			# clear south strip, rather than cutting the board through its wall.
			sign_at = Vector3(9.0, y + 1.35, 8.3)
			sign_turn = PI
		elif building.content.data.floors[index].map == "Primitives_Polythedra":
			# Keep the boundary plate and its unfolding monitor unobstructed.
			sign_at = Vector3(9.0, y + 1.35, 8.3)
			sign_turn = PI
		# Transfer trials can clear an original installation without moving its
		# geometry. Unconfigured floors retain their existing sign positions.
		var sign_position: Array = building.spec.get("floor_sign_positions", {}).get(str(index), [])
		if sign_position.size() == 2:
			sign_at.x = float(sign_position[0])
			sign_at.z = float(sign_position[1])
		var sign_board: Node3D = building.box(building.detail_root(index), "FloorSign", sign_at, Vector3(3.7, 1.65, 0.12), building.steel)
		sign_board.rotation.y = sign_turn
		var label := Label3D.new()
		label.position = sign_at + Vector3(0,0,.08).rotated(Vector3.UP,sign_turn)
		label.rotation.y = sign_turn
		label.font_size = 40
		label.pixel_size = 0.003
		label.outline_size = 0
		label.modulate = Color("f0e9dd")
		var directions := "Last structural floor.\nA: jump   X: menu   Hold X: tools"
		if index+1 < building.spec.levels.size():
			var fall_rule := "Landing uses no charge."
			if trial_id.is_empty():
				fall_rule = "Land one floor down for free.\nMiss that floor and lose %d charge." % int(MISSED_FLOOR_DAMAGE)
			if building.spec.descent.get("mode") == "corner_pads":
				var corner := "south" if (index+1)%2==1 else "north"
				corner += "-west" if float(building.spec.descent.get("pad_x_sides",{}).get(str(index+1),1))<0 else "-east"
				var shaft: String = building.spec.descent.get("pad_shafts",{}).get(str(index+1),building.spec.descent.get("pad_shaft","B"))
				directions="Shaft %s / %s corner below\nMarked planks: soft landing.\n%s\nA: jump   X: menu   Hold X: tools" % [shaft,corner,fall_rule]
				if float(index + 1) in building.spec.descent.get("pad_disabled_floors", []):
					directions = "Shaft %s / next floor below\n%s\nA: jump   X: menu   Hold X: tools" % [shaft,fall_rule]
			elif float(index+1) in building.spec.descent.get("shaft_corner_floors",[]):
				var next_title := str(building.content.data.floors[index+1].title).get_slice(" / ",1)
				directions="Next: %s / shaft B, east edge\nTwo timber landings, three metres apart.\nLand on the first, then jump south to the second." % next_title
			elif index < building.spec.descent.get("balcony_sides",[]).size():
				directions="Next balcony: %s edge\nLand on the pink cushion.\nA: jump   X: menu   Hold X: tools" % building.spec.descent.balcony_sides[index]
			else:
				directions="Open structure below / route not built yet.\n%s\nA: jump   X: menu   Hold X: tools" % fall_rule
		label.text = str(building.content.data.floors[index].title) + "\n" + directions
		building.detail_root(index).add_child(label)
		# A pale pink arrival strip sits on real concrete, outside both holes.
		building.box(building.detail_root(index), "CheckpointStrip", Vector3(-6, y + 0.015, 4.5), Vector3(1.8, 0.03, 0.12), building.pink, false)

func _build_feedback() -> void:
	charge_display = CamcorderHUD.new()
	charge_display.mount(camera, vr)
	charge_display.set_charge(charge.get_charge())
	_update_floor_display()
	chroma_gate = ChromaGateEffect.new()
	chroma_gate.name = "PreChromaFilter"
	add_child(chroma_gate)
	chroma_gate.configure(camera)
	sight=SightEffect.new()
	sight.name="BiteSight"
	add_child(sight)
	sight.configure(camera,health)
	status = Label3D.new()
	status.position = Vector3(0, -0.19, -0.8)
	status.font_size = 40
	status.pixel_size = 0.00055
	status.outline_size = 8
	status.no_depth_test = true
	camera.add_child(status)
	fade = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	fade.mesh = quad
	fade.position.z = -0.065
	fade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fade_material = StandardMaterial3D.new()
	fade_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fade_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fade_material.no_depth_test = true
	fade_material.render_priority = 127
	fade_material.albedo_color = Color(0, 0, 0, 0)
	fade.material_override = fade_material
	fade.extra_cull_margin = 100
	camera.add_child(fade)
	fade.hide()
	add_child(preload("res://commons/void/opening.gd").new()) # black until the visitor is known to be inside the arrival crate
	if not vr:
		var flash_layer := CanvasLayer.new()
		flash_layer.name = "ImpactFlashOverlay"
		flash_layer.layer = 3
		add_child(flash_layer)
		impact_flash_rect = ColorRect.new()
		impact_flash_rect.name = "ImpactFlashRect"
		impact_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		impact_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		impact_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
		impact_flash_rect.visible = false
		flash_layer.add_child(impact_flash_rect)
		_build_desktop_controls()

func _build_desktop_controls() -> void:
	desktop_help = CanvasLayer.new()
	desktop_help.name = "DesktopControls"
	desktop_help.layer = 5
	add_child(desktop_help)
	var reticle := Label.new()
	reticle.text = "+"
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop_help.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	desktop_controls = PanelContainer.new()
	desktop_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desktop_help.add_child(desktop_controls)
	desktop_controls.anchor_left = .055
	desktop_controls.anchor_right = .72
	desktop_controls.offset_top = 96
	desktop_controls.offset_bottom = 96
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.035, 0.036, 0.032, 0.91)
	plate.content_margin_left = 18
	plate.content_margin_top = 13
	plate.content_margin_right = 18
	plate.content_margin_bottom = 16
	desktop_controls.add_theme_stylebox_override("panel", plate)
	var help := Label.new()
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 17)
	help.text = (
		"F1  Close controls\n\n"
		+ "WASD  Move     Mouse  Look     Space  Jump\n"
		+ "Right click  Grab / release     Left click  Use / drag\n"
		+ "I  Hand inventory     B  Book & Tutorial     V  Badges     Tab  Cycle wristband     F  Place / hold to move\n"
		+ "Q / E  Turn     X  Take back     Y  Enter / exit machine\n"
		+ "Smoke  Left click to pull pin, then throw     C + click  Catalyst\n"
		+ ("R / T  Reset the encounter" if trial_session != null else "R  Last floor     T  Roof")
		+ "     M  Menu     F4  Photo drone     Esc  Release mouse\n\n"
		+ "Movement drains charge. One floor down is safe. A fall past a floor costs charge."
	)
	desktop_controls.add_child(help)
	desktop_controls.hide()

func _physics_process(delta: float) -> void:
	if not ready_for_play or returning: return
	if floor_stream != null and floor_stream.descent.active(): return
	# Retiring a standalone artifact camera can make Godot auto-select the
	# dormant XR camera in desktop mode. Keep the active visitor rig in charge.
	if not vr and get_viewport().get_camera_3d()==get_node("XROrigin3D/XRCamera3D"):
		camera.make_current()
	if recovering:
		recovery_time += delta
		_set_fade(minf(recovery_time / FADE_IN_SECONDS, 1.0))
		if recovery_time >= RELOCATE_SECONDS and not recovery_placed:
			_restore_point()
			if trial_session != null:
				trial_session.reset()
				var content: Node3D = building.content
				if floor_stream != null: floor_stream.records.clear()
				content.pending.clear()
				for floor_root in content.roots.values(): floor_root.free()
				content.roots.clear(); content.exhibits.clear(); content.cells.clear(); content.props.clear()
				var trial := Architecture.Content.Source.definition(trial_id)
				checkpoint = int(trial.get("retry_floors", {}).get(str(checkpoint), trial.get("start_floor", 1)))
			elif str(building.content.data.floors[checkpoint].map).begins_with("Trans_"):
				if floor_stream != null: floor_stream.records.erase(checkpoint)
				building.content.reset_floor(checkpoint)
			for area in get_tree().get_nodes_in_group("void_lines_area"):
				area.reset_after_fall()
			health.reset()
			place_player_at_spawn(checkpoint)
			recovery_placed = true
		if recovery_time > FADE_OUT_START:
			_set_fade(clampf((RESPAWN_SECONDS - recovery_time) / (RESPAWN_SECONDS - FADE_OUT_START), 0.0, 1.0))
		if recovery_time >= RESPAWN_SECONDS:
			recovering = false
			health.suspended = false
			_set_enabled(true)
			_set_fade(0.0)
			_notice("Back on %s" % floor_name(checkpoint))
			respawned.emit(checkpoint)
		return
	hurt_time = maxf(0.0, hurt_time - delta)
	impact_flash_time = maxf(0.0, impact_flash_time - delta)
	if impact_flash_time > 0.0 or hurt_time > 0.0:
		var flash_ratio := impact_flash_time / IMPACT_FLASH_SECONDS if impact_flash_time > 0.0 else 0.0
		var flash_alpha := pow(flash_ratio, 1.25) * impact_flash_peak
		var hurt_alpha := clampf(hurt_time * 0.8, 0.0, 0.52)
		var out_color: Color
		if flash_alpha >= hurt_alpha:
			var flash_tint := Color(0.95, 0.20, 0.14).lerp(impact_flash_color, clampf((flash_ratio - 0.35) / 0.50, 0.0, 1.0))
			out_color = Color(flash_tint.r, flash_tint.g, flash_tint.b, clampf(flash_alpha, 0.0, 0.84))
		else:
			out_color = Color(0.65, 0.06, 0.1, hurt_alpha)
		if not vr and is_instance_valid(impact_flash_rect):
			impact_flash_rect.color = out_color
			impact_flash_rect.visible = true
			fade.visible = false
		else:
			fade_material.albedo_color = out_color
			fade.visible = true
	else:
		if is_instance_valid(impact_flash_rect):
			impact_flash_rect.visible = false
		fade.visible = false
	_update_impact_shake(delta)
	notice_time -= delta
	status.visible = notice_time > 0.0
	var feet := body.global_position
	_drain_movement(feet,delta)
	if recovering: return
	# Bounded flight borrows the noise exhibit's locomotion. It is controlled
	# travel, so restart fall accounting here rather than measuring from entry.
	var controlled_carry := false
	if machine_entry_hud != null and machine_entry_hud.has_method("is_inside_machine") and bool(machine_entry_hud.call("is_inside_machine")):
		controlled_carry = true
	for field in get_tree().get_nodes_in_group("void_controlled_carry"):
		if field.can_process() and field._point_inside(feet): controlled_carry = true; break
	if controlled_carry or preload("res://commons/movement/museum_flight_box.gd").at_point(get_tree(),feet) != null:
		airborne_speed = 0.0
		fall_start_y = feet.y
		_airborne_peak = 0.0
		_landing_cost_armed = false
		stable_floor = -1
		stable_time = 0.0
		return
	var balcony_depth := float(building.spec.get("descent", {}).get("balcony_depth", 0.0))
	balcony_depth = maxf(balcony_depth, Architecture.CliffLandings.extent(building.spec))
	var outside := absf(feet.x) > float(building.spec.width) / 2.0 + 3.0 or absf(feet.z) > float(building.spec.depth) / 2.0 + balcony_depth + 3.0
	if feet.y < float(building.spec.levels.back()) - 5.0 or (outside and not _exterior_walk_support(feet)):
		# A missed route returns the visitor without injury, death or pain audio - except under the last floor of the
		# main tower, where nothing is left to catch a fall: that costs what a missed floor costs (2026-11-23).
		var off_the_bottom := str(trial_id).is_empty() and feet.y < float(building.spec.levels.back()) - 5.0
		place_player_at_spawn(checkpoint)
		_notice("Back on %s" % floor_name(checkpoint))
		if off_the_bottom: _fall_costs(checkpoint)
		return
	if not body.is_on_floor():
		airborne_speed = maxf(airborne_speed, -body.velocity.y)
		if _landing_cost_armed: _airborne_peak = maxf(_airborne_peak,feet.y-fall_start_y)
		stable_floor = -1
		stable_time = 0.0
		if body.velocity.y < 0.0 and floor_stream != null and floor_stream.check_falling_boundary(feet): return
		_catch_fall_past_a_floor(feet)
		return
	last_impact = airborne_speed if airborne_speed > 0 else last_impact
	# Preserve real gravity/contact and the pad's visual response. Neither drop
	# height nor impact speed injures the electrical unit or spends its charge.
	if airborne_speed >= HARD_LANDING_SPEED:
		var pad := _landing_pad_contact()
		if pad != null:
			cushioned_landings += 1
			building.absorb_landing(pad)
	_airborne_peak = 0.0
	_landing_cost_armed = true
	airborne_speed = 0.0
	fall_start_y = feet.y
	var landed := _main_floor_contact()
	if landed != stable_floor:
		stable_floor = landed
		stable_time = 0.0
	stable_time += delta
	if landed >= 0 and landed != checkpoint and stable_time >= 0.18:
		checkpoint = landed
		checkpoint_saved.emit(checkpoint)
		_notice("%s / checkpoint saved%s" % [floor_name(checkpoint), "\nDescent complete" if checkpoint == building.spec.levels.size()-1 else ""])

## A FALL PAST A FLOOR (Palle, 2026-11-23: "If we go to the edge of the floor and start to fall and fall more than one
## floor, bring us back to the closest and deal some damage to the player."). Dropping ONE floor - through a shaft onto
## the next landing, off the south ledges - is the tower's own way down and stays free. A body that left floor f and is
## FALL_MISS_DEPTH under the level of floor f + 1 has missed that floor: it is set down on that floor, the closest
## one, at its arrival, and the charge pays MISSED_FLOOR_DAMAGE. Main tower only. A carried
## or flying body never gets here (the caller returns before), and a drop room is a floor's own depth, not a miss.
func _catch_fall_past_a_floor(feet: Vector3) -> bool:
	if not str(trial_id).is_empty(): return false
	var closest := first_landing_below_fall()
	if closest < 0 or feet.y > float(building.spec.levels[closest]) - FALL_MISS_DEPTH: return false
	if inside_authored_drop(feet): return false
	# the closest floor is the one just missed: the body is caught a few metres under it, long before the next.
	# (Measured by height it would be a toss-up: three metres under one floor is three metres over the next.)
	# it is where the visitor now is, so it is the checkpoint (as a transfer door sets it): an arrival may stand on a
	# work, where the landing rule below never sees the main floor
	checkpoint = closest
	place_player_at_spawn(closest)
	checkpoint_saved.emit(closest)
	_fall_costs(closest)
	return true

func first_landing_below_fall() -> int:
	var levels: Array = building.spec.levels
	for i in range(levels.size() - 1):
		if float(levels[i]) <= fall_start_y + 0.5: return i + 1
	return -1

func inside_authored_drop(feet: Vector3) -> bool:
	for room in get_tree().get_nodes_in_group("void_grid_drop"):
		if room.contains_drop_visitor(feet): return true
	return false

## What a missed floor costs, and the word for it. The charge's own signal flashes the hurt and may start a recovery.
func _fall_costs(index: int) -> void:
	if trial_id.is_empty():
		var map_id := ""
		if building != null and building.content != null and index >= 0 and index < building.content.data.floors.size():
			map_id = str(building.content.data.floors[index].map)
		ObservationLedger.record_fall(map_id)
	charge.discharge(MISSED_FLOOR_DAMAGE, "fell past a floor")
	_notice("FELL PAST A FLOOR\nBack on %s / charge %d%%" % [floor_name(index), ceili(charge.get_charge())])

func _exterior_walk_support(feet: Vector3) -> bool:
	# An edited/copy-rotated walkway can extend into the sky. Only real support
	# underneath it extends the playable boundary; a missed route returns quietly.
	# Sample the foot area too: F33 bridge cells have visible 2 cm joints that
	# the player's capsule spans, while a single centre ray can pass through.
	# A six-metre drop room is deeper than the normal four-metre safety ray.
	# Extend only its bounded entrance column, and still require real support.
	var support_depth:=4.0
	for room in get_tree().get_nodes_in_group("void_grid_drop"):
		if room.contains_drop_visitor(feet):support_depth=10.0;break
	for offset in [Vector3.ZERO,Vector3(.15,0,.15),Vector3(-.15,0,.15),Vector3(.15,0,-.15),Vector3(-.15,0,-.15)]:
		var query := PhysicsRayQueryParameters3D.create(feet+offset+Vector3.UP*.2,feet+offset-Vector3.UP*support_depth,1)
		query.exclude=[body.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty(): continue
		var node: Node=hit.collider
		while node!=null:
			if node.is_in_group("void_exterior_walk"): return true
			node=node.get_parent()
	return false

func _main_floor_contact() -> int:
	for i in range(body.get_slide_collision_count()):
		var hit := body.get_slide_collision(i)
		var collider := hit.get_collider() as Node3D
		if collider == null or hit.get_normal().y < 0.8: continue
		var index := _floor_for(collider)
		if index >= 0: return index
	# Jolt may retain is_on_floor without producing a new slide collision
	# for a stationary body. Confirm the slab directly under grounded feet.
	var query := PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 0.06, body.global_position - Vector3.UP * 0.16, 1)
	query.exclude = [body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.normal.y > 0.8:
		return _floor_for(hit.collider as Node3D)
	return -1

func _floor_for(collider: Node3D) -> int:
	if collider == null: return -1
	var authored := int(collider.get_meta("void_floor_index",-1))
	if authored >= 0 and authored < building.spec.levels.size():
		var rise := body.global_position.y - float(building.spec.levels[authored])
		if rise > -0.16 and rise < 0.16 + float(collider.get_meta("slab_relief", 0.0)):
			return authored
	for index in range(building.floors.size()):
		if collider.get_parent() == building.floors[index] and (str(collider.name).begins_with("Slab") or collider in building.landing_pads) and absf(body.global_position.y - float(building.spec.levels[index])) < 0.16:
			return index
	# A grounded arrival on an authored cube, wedge or deck also saves this
	# lesson. The caller has already checked the top contact and fall distance.
	var ancestor: Node = collider
	while ancestor != null:
		if ancestor.has_meta("void_content_floor"):
			var index := int(ancestor.get_meta("void_content_floor"))
			var height := body.global_position.y - float(building.spec.levels[index])
			# Museum instruments often include a 5 cm floor plate. It is the
			# same arrival floor, not an airborne visitor with no checkpoint.
			var flush_floor := height >= -.16 and height < .16
			var raised_transform := str(building.content.data.floors[index].map).begins_with("Trans_") and height >= -.16 and height < float(building.spec.storey_height)-.4
			if flush_floor or raised_transform:
				return index
			break
		ancestor = ancestor.get_parent()
	return -1

func _landing_pad_contact() -> StaticBody3D:
	# A horizontal top contact is required: brushing a pad's side cannot
	# claim a cushioned contact on concrete, or save an airborne checkpoint.
	for i in range(body.get_slide_collision_count()):
		var hit := body.get_slide_collision(i)
		var pad := hit.get_collider() as StaticBody3D
		if hit.get_normal().y > 0.8 and pad in building.landing_pads and _floor_for(pad) >= 0:
			return pad
	return null

func spawn_for(index: int) -> Vector3:
	var trial_spawn: Array = Architecture.Content.Source.definition(trial_id).get("spawn_points",{}).get(str(index),building.spec.get("spawn_points",{}).get(str(index),[]))
	if trial_spawn.size()==3:
		return Vector3(trial_spawn[0],float(building.spec.levels[index])+trial_spawn[1],trial_spawn[2])
	if index == 0 and building.content != null:
		for item in building.content.data.floors[0].get("props",[]):
			if item.kind == "arrival_crate":
				return Vector3(item.position[0],float(building.spec.levels[0])+0.06,item.position[1])
	if index == 3 and building.content != null:
		# Resolve the line station's editor pose
		# before consulting the legacy measuring enclosure (which may be excluded).
		for item in building.content.data.floors[index].artifacts:
			if item.artifact != "point_line_room" and not (item.artifact == "line_black_box" and bool(item.get("config",{}).get("shaft_room",false))):continue
			var spawn_offset := Vector3(0,0.06,1.5) if bool(item.get("config",{}).get("open_station",false)) else Vector3(1,2.06,1.5)
			var point_mount:Node3D=building.content.exhibits.get("3/"+str(item.id))
			if point_mount!=null:
				var point_room:Node3D=point_mount.get_node_or_null("Artifact")
				if point_room!=null:return point_room.to_global(spawn_offset)
			var local_start:=spawn_offset*float(item.get("scale",1))
			local_start=local_start.rotated(Vector3.UP,deg_to_rad(float(item.facing)))
			return Vector3(item.position[0],float(building.spec.levels[index])+float(item.get("height",0)),item.position[1])+local_start
		var mount: Node3D = building.content.exhibits.get("3/setting_out")
		if mount != null:
			var entry := mount.get_node_or_null("Artifact/MeasurementRoom") as Node3D
			if entry != null: return entry.to_global(Vector3(0,0.06,2.5))
		# Direct-start loading has not instantiated the room yet. Read the same
		# editor placements rather than spawning outside the puzzle enclosure.
		for item in building.content.data.floors[index].artifacts:
			if item.id != "setting_out": continue
			var part: Dictionary=item.get("config",{}).get("parts",{}).get("MeasurementRoom",{})
			var p: Array=part.get("position",[0,0,-3.2])
			var r: Array=part.get("rotation",[0,0,0])
			var pose := Transform3D(Basis.from_euler(Vector3(deg_to_rad(r[0]),deg_to_rad(r[1]),deg_to_rad(r[2]))),Vector3(p[0],p[1],p[2]))
			var offset: Vector3=(pose*Vector3(0,0.06,2.5)).rotated(Vector3.UP,deg_to_rad(float(item.facing)))
			return Vector3(item.position[0],float(building.spec.levels[index])+float(item.get("height",0)),item.position[1])+offset
	return Vector3(-6.0, float(building.spec.levels[index]) + 0.06, 4.5)

func floor_name(index: int) -> String:
	if trial_id == Architecture.Content.Source.GRID_DRAFT_TRIAL: return "Playground"
	return "Roof" if index == 0 else "Floor %02d" % index

func _store_tower_checkpoint() -> void:
	var floors: Array = building.content.data.floors
	if checkpoint >= 0 and checkpoint < floors.size():
		preload("res://commons/void/tower_checkpoint.gd").save_floor(str(floors[checkpoint].map))

func _record_ledger_floor(index: int) -> void:
	if building == null or building.content == null: return
	var floors: Array = building.content.data.floors
	if index >= 0 and index < floors.size():
		ObservationLedger.record_floor(str(floors[index].map))

func place_player_at_spawn(index: int) -> void:
	if keeps_route != null and keeps_route.floor_index == index and keeps_route.place_at_stop(): return
	if (_start_at_drone_dock and index in [0, 3]) or (not _lines_entry.is_empty() and index == 3):
		var dock_id := "roof-weather-drone" if index == 0 else "point-lines-drone-pilot"
		var offset := Vector3(0, 0.06, 1.05)
		if _lines_entry == "scaffold_desk":
			dock_id = "scaffold-workstation"
			offset = Vector3(-.2,.06,1.14)
		elif _lines_entry == "tape_wall":
			dock_id = "tape-supply"
			offset = Vector3(-1.10, 0.06, 1.28) # Centre on the rolls, left of the writing wall.
		for row in building.content.data.floors[index].artifacts:
			if row.id != dock_id:
				continue
			var angle := deg_to_rad(float(row.facing))
			var dock := Vector3(float(row.position[0]), float(building.spec.levels[index]), float(row.position[1]))
			place_player(dock + offset.rotated(Vector3.UP, angle), angle)
			if not _lines_entry.is_empty():
				print("[void-launch] Point Lines ", _lines_entry, " at ", body.global_position, " vr=", vr)
			return
	var trial := Architecture.Content.Source.definition(trial_id)
	var facing := float(trial.get("spawn_facing", {}).get(str(index), 0.0))
	place_player(spawn_for(index), deg_to_rad(facing))

func place_player(at: Vector3, yaw := 0.0) -> void:
	if floor_stream != null:
		floor_stream.place_on_floor(floor_stream.floor_at_position(at))
	if vr:
		center_player_on(Transform3D(Basis(Vector3.UP, yaw), at))
		body.on_ground = false
		body.ground_control_velocity = Vector2.ZERO
		jump.queued = false
	else:
		body.global_position = at
		body.rotation = Vector3(0.0, yaw, 0.0)
		body.camera.rotation = Vector3.ZERO
		body.jump_queued = false
	body.velocity = Vector3.ZERO
	# Follow the editor's arrival-crate facing, including XR scene centering.
	if not _start_at_drone_dock and absf(at.y-float(building.spec.levels[0])) < 1.0 and building.content != null:
		for item in building.content.data.floors[0].get("props",[]):
			if item.kind != "arrival_crate": continue
			var crate_yaw := deg_to_rad(float(item.facing))
			if vr: center_player_on(Transform3D(Basis(Vector3.UP,crate_yaw),at))
			else: body.rotation.y = crate_yaw
			break
	rebase_player_motion()

## A scripted relocation does not spend walking charge or inherit fall velocity.
func rebase_player_motion() -> void:
	airborne_speed = 0.0
	fall_start_y = body.global_position.y
	stable_floor = -1
	stable_time = 0.0
	_airborne_peak = 0.0
	_last_charge_position = body.global_position
	_charge_position_valid = true
	_movement_settle = 0.5
	_landing_cost_armed = false

func die(reason: String) -> void:
	if recovering or returning: return
	if machine_entry_hud != null and machine_entry_hud.has_method("force_exit_if_inside"):
		machine_entry_hud.call("force_exit_if_inside")
	if floor_stream != null: floor_stream.descent.cancel()
	if floor_editor != null and floor_editor.active: floor_editor.end()
	deaths += 1
	last_death = reason
	recovering = true
	# The camera-cover must stay filled if death starts in the mesh-reveal zone.
	# Relocating out of that zone releases its occupancy normally.
	get_viewport().debug_draw = Viewport.DEBUG_DRAW_DISABLED
	if reason not in ["Retry", "Restart from roof"]:
		health.set_health(0.0)
		if soundscape != null: soundscape.play_hurt()
	health.suspended = true
	hurt_time = 0.0
	impact_flash_time = 0.0
	if is_instance_valid(impact_flash_rect):
		impact_flash_rect.visible = false
	shake_time = 0.0
	shake_strength = 0.0
	if not vr and is_instance_valid(camera):
		if not is_zero_approx(_shake_pitch):
			camera.rotation.x = clampf(camera.rotation.x - _shake_pitch, -1.45, 1.45)
			_shake_pitch = 0.0
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		camera.rotation.z = 0.0
	recovery_time = 0.0
	recovery_placed = false
	_set_enabled(false)
	var notice_reason := "CHARGE DEPLETED — EXTERNAL WAKE REQUIRED" if reason == "Charge depleted" else reason
	if trial_id.is_empty() and reason == "Charge depleted":
		ObservationLedger.record_charge_recovery()
	_notice("%s\nReturning to %s" % [notice_reason, floor_name(checkpoint)])
	died.emit(reason)

func _set_enabled(value: bool) -> void:
	body.enabled = value
	if desktop_help != null: desktop_help.visible = value
	if is_instance_valid(catalyst):
		catalyst.set_physics_process(value and not throwable_tools)
		if not value:
			catalyst._hide_all()
			catalyst.clear_shots()
	if not vr: body.desktop_pointer.set_enabled(value)
	if vr:
		for provider in body._movement_providers: provider.enabled = value
		for pickup in pickups:
			if not value: pickup.drop_object()
			pickup.enabled = value
		for pointer in pointers: pointer.enabled = value

func _restore_point() -> void:
	# A point released beyond the slab must remain reachable after retrying.
	if not is_instance_valid(coordinate_point): return
	coordinate_point.global_transform = point_home
	coordinate_point.linear_velocity = Vector3.ZERO
	coordinate_point.angular_velocity = Vector3.ZERO

func _set_fade(alpha: float) -> void:
	fade_material.albedo_color = Color(DEATH_RED,alpha)
	fade.visible = alpha > 0.0
	if not vr:
		charge_display.modulate.a = 1.0 - alpha

func _notice(message: String) -> void:
	status.text = message
	status.show()
	notice_time = 4.0

func start_floor_edit() -> void:
	if not vr or recovering or returning: return
	var link := get_node_or_null("/root/VRLink")
	if link == null:
		_notice("The USB bridge is unavailable in this build.")
		return
	if floor_editor == null:
		floor_editor = preload("res://commons/bridge/vr_floor_edit.gd").new()
		add_child(floor_editor)
		floor_editor.setup(get_node("XROrigin3D/RightHand"), building.content, link, body)
	floor_editor.begin()

func _right_button(button: String) -> void:
	if has_meta("void_drone_pilot"):
		if button == "by_button":
			get_meta("void_drone_pilot").finish.call_deferred()
		return
	if recovering or returning: return
	if floor_editor != null and floor_editor.active:
		floor_editor.press(button)
		return
	if machine_entry_hud != null and machine_entry_hud.has_method("is_inside_machine") and bool(machine_entry_hud.call("is_inside_machine")):
		if machine_entry_hud.has_method("try_handle_vr_button"):
			machine_entry_hud.call("try_handle_vr_button", button)
		return
	if button == "ax_button":
		if jump != null: jump.queued = true
	elif button == "by_button":
		for hand in get_tree().get_nodes_in_group("inventory_hands"):
			var id: String = hand.activate_last()
			_notice("IN THE HAND / " + hand.name_of(id).to_upper())

func acquire_laser() -> void:
	if laser_unlocked: return
	laser_unlocked = true
	if is_instance_valid(catalyst): catalyst.set_unlocked(true)
	laser_acquired.emit()
	_notice("INVENTORY READY\nAim at a surface to place. Aim into open space to launch.")

func fire_catalyst() -> void:
	# Compatibility for callers: no alternate projectile or unlock bypass.
	if not vr: body.desktop_pointer.try_fire()

func _left_button(button: String) -> void:
	if has_meta("void_drone_pilot"): return
	if returning or recovering: return
	if floor_editor != null and floor_editor.active and button == "by_button":
		floor_editor.end()
		get_tree().get_first_node_in_group("select_boards").open("pause")
		return
	if button == "primary_click":
		if machine_entry_hud != null and machine_entry_hud.has_method("is_inside_machine") and bool(machine_entry_hud.call("is_inside_machine")):
			return
		# Palle 2026-11-04: "one thumbstick down - we can choose between the different prefabs". The left stick click
		# steps the hand through the empty hand and the collected prefabs (InventoryPrism.cycle); the AND prefab board
		# stays on the desktop's I.
		var belt := get_tree().get_root().find_child("InventoryPrism", true, false)
		if belt != null and belt.has_method("cycle"):
			var id: String = belt.cycle(1)
			if id == "tape":
				_notice("WRISTBAND  /  TAPE\nTrigger start • trigger end   /   Left stick click to switch")
				return
			if id == "trace_pen":
				_notice("WRISTBAND  /  TRACE PEN\nHold trigger near glass   /   Release to lift")
				return
			_notice("IN THE HAND / " + str(belt.hand.name_of(id)).to_upper() + ("" if id == "" else "
Trigger: place / hold on it: move / Grip: take back"))
		else: inventory_board.toggle()
	elif button == "ax_button":
		var prism := get_node_or_null("XROrigin3D/InventoryPrism")
		if prism != null: prism.begin_menu()
	elif button == "by_button":
		if machine_entry_hud != null and machine_entry_hud.has_method("try_handle_y_press"):
			machine_entry_hud.call("try_handle_y_press")

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	if event.keycode == KEY_K and not vr and ready_for_play and not get_tree().paused and checkpoint == 4:
		_notice(keep_arrangement(get_viewport().get_camera_3d()))
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F4 and not vr:
		toggle_photo_drone()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F1 and desktop_controls != null and desktop_help.visible:
		desktop_controls.visible = not desktop_controls.visible
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_M: discovery_pause.toggle()
	elif event.keycode == KEY_P and not vr and not get_tree().paused and is_instance_valid(pattern_studio_hud):
		pattern_studio_hud.toggle()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_I and get_tree().get_first_node_in_group("select_boards") != null: get_tree().get_first_node_in_group("select_boards").toggle("hand")
	elif event.keycode == KEY_I: inventory_board.toggle()
	elif event.keycode == KEY_R:
		if machine_entry_hud != null and machine_entry_hud.has_method("is_inside_machine") and bool(machine_entry_hud.call("is_inside_machine")):
			return
		var serpent: Node3D = building.content.exhibits.get("%d/floor21-fork" % checkpoint) if building.content != null else null
		if trial_id == Architecture.Content.Source.GRID_DRAFT_TRIAL:
			get_node("TransformationGridPlayground").recover(self,"Retry")
		elif is_instance_valid(serpent) and not recovering and serpent.get_node("Artifact").restart_embedded_course(self):
			return
		else:
			die("Retry")
	elif event.keycode == KEY_T and not recovering:
		if machine_entry_hud != null and machine_entry_hud.has_method("is_inside_machine") and bool(machine_entry_hud.call("is_inside_machine")):
			return
		checkpoint = 0
		die("Restart from roof")

func keep_arrangement(eye: Camera3D) -> String:
	if not trial_id.is_empty() or not ready_for_play: return "No arrangement in reach."
	var mount := building.content.exhibits.get("4/pen-rest") as Node
	var shelf := mount.get_node_or_null("Artifact/PlaceMemory") if is_instance_valid(mount) else null
	if not is_instance_valid(shelf): return "No arrangement in reach."
	return "Pen shelf kept. Return to Point Trace to continue." if shelf.keep(eye) else str(shelf.last_error)

func toggle_photo_drone() -> Node3D:
	if vr or not ready_for_play or recovering or returning or get_tree().paused:
		return null
	var director := get_node_or_null("PhotoDrone") as Node3D
	if director != null and director.active:
		director.show_panel(not director.controls.visible)
		return director
	if has_meta("void_drone_pilot"):
		return null
	if director == null:
		director = preload("res://commons/void/desktop_photo_drone.gd").new()
		director.name = "PhotoDrone"
		add_child(director)
	return director if director.begin() else null

func can_build_recipe_here() -> bool:
	if not trial_id.is_empty():return true
	var floors: Array = building.content.data.floors
	return checkpoint >= 0 and checkpoint < floors.size() and str(floors[checkpoint].map) in InventoryItems.PREFAB_PLAYGROUNDS

func place_inventory_prefab(id: String) -> void:
	if not prefab_inventory.unlocked(id): return
	if not can_build_recipe_here():
		_notice("Build this recipe in a prefab playground: F024, F212 or F213."); return
	inventory_board.hide()
	var definition: Dictionary = prefab_inventory.definitions[id]
	var from: Vector3 = inventory_board.placement_from
	var direction: Vector3 = inventory_board.placement_direction
	# Place on a slab in view; never add a hidden support over a shaft.
	var query := PhysicsRayQueryParameters3D.create(from,from+direction*18,1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.normal.y < .95:
		_notice("Aim down at a clear floor slab, then open inventory to place."); return
	var index := -1
	for i in building.spec.levels.size():
		if absf(float(building.spec.levels[i])-hit.position.y)<.06: index=i; break
	if index<0: _notice("Place on a floor slab."); return
	if trial_id.is_empty() and index != checkpoint:
		_notice("Aim at a clear slab on this playground floor."); return
	var at: Vector3 = hit.position
	var centre: Array = definition.placement.get("bounds_center",[0,2.8,0])
	at -= Vector3(float(centre[0]),0,float(centre[2]))
	var dimensions: Array = definition.dimensions
	var half_x: float = float(dimensions[0])/2
	var half_z: float = float(dimensions[2])/2
	if absf(hit.position.x)+half_x>building.spec.width/2 or absf(hit.position.z)+half_z>building.spec.depth/2:
		_notice("AND needs a clear 14 × 7.2 metre bay. Place it in the lab editor."); return
	for shaft in building.slab_shafts(index):
		if absf(hit.position.x-float(shaft.x))<half_x+building.spec.shaft_width/2 and absf(hit.position.z)<half_z+building.spec.shaft_depth/2:
			_notice("Keep the shafts open. Choose a clear slab bay."); return
	var bounds := BoxShape3D.new(); bounds.size=Vector3(dimensions[0],dimensions[1]-.15,dimensions[2])
	var overlap := PhysicsShapeQueryParameters3D.new(); overlap.shape=bounds; overlap.collision_mask=1
	overlap.transform=Transform3D(Basis.IDENTITY,hit.position+Vector3(0,float(dimensions[1])/2+.05,0))
	if not camera.get_world_3d().direct_space_state.intersect_shape(overlap,1).is_empty():
		_notice("That bay is occupied. Use a clear floor or arrange the parts in the lab editor."); return
	var config: Dictionary = definition.placement.get("config",{}).duplicate(true)
	config.editor_source={"floor":definition.placement.source_floor,"id":definition.placement.source_id}
	var record := {"id":"inventory-"+id+"-"+str(Time.get_ticks_usec()),"artifact":definition.placement.artifact,"station":"NW","position":[at.x,at.z],"height":0,"facing":0,"scale":1,"config":config}
	building.content.load_floor(index)
	building.content.data.floors[index].get_or_add("copies",[]).append(record)
	building.content._build_artifact(building.content.roots[index],index,record)
	building.content.floor_changed.emit(index)
	_notice("AND placed / session copy. Use the lab editor to save a permanent arrangement.")

func scene_loaded(_user_data = null) -> void:
	if ready_for_play:
		place_player_at_spawn(checkpoint)
		_lines_entry = ""
		if _start_at_drone_dock:
			print("[void-launch] ", "Roof" if checkpoint == 0 else "Point Lines", " drone entry at ", body.global_position, " vr=", vr)
			_start_at_drone_dock = false
		camera.make_current()
		if vr: get_node("XROrigin3D").current = true

func scene_visible(_user_data = null) -> void:
	set_meta("opening_scene_visible",true)
	if ready_for_play: camera.make_current()

func is_map_ready() -> bool:
	return ready_for_play

func return_to_menu() -> void:
	if returning: return
	returning = true
	if floor_stream != null: floor_stream.descent.cancel()
	_set_enabled(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor.has_method("return_to_main_menu"):
			ancestor.return_to_main_menu()
			return
		ancestor = ancestor.get_parent()
	Route.load_scene(self, "res://commons/scenes/vr_staging.tscn")

func _suspend_global_tools() -> void:
	stuck = get_node_or_null("/root/StuckDetector")
	if stuck != null:
		old_stuck = stuck.enabled
		stuck.enabled = false
	mushroom = get_node_or_null("/root/MushroomHand")
	if mushroom == null: return
	old_mushroom_mode = mushroom.process_mode
	mushroom.process_mode = Node.PROCESS_MODE_DISABLED
	for controller in get_tree().root.find_children("*", "XRController3D", true, false):
		for connection in controller.get_signal_connection_list("button_pressed"):
			var callback: Callable = connection.callable
			if callback.get_object() == mushroom:
				mushroom_connections.append({"controller": controller, "callback": callback, "flags": connection.flags})
				controller.button_pressed.disconnect(callback)
	for layer in mushroom.find_children("*", "CanvasLayer", true, false):
		if layer.visible:
			mushroom_layers.append(layer)
			layer.hide()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(catalyst):
		catalyst._hide_all()
		catalyst.clear_shots()
		catalyst.desktop_source = previous_desktop_source.get_ref() if previous_desktop_source != null else null
		catalyst.set_physics_process(catalyst_was_processing)
		catalyst.set_unlocked(catalyst_was_unlocked)
	if is_instance_valid(stuck): stuck.enabled = old_stuck
	if is_instance_valid(mushroom):
		mushroom.process_mode = old_mushroom_mode
		for item in mushroom_connections:
			if is_instance_valid(item.controller) and not item.controller.button_pressed.is_connected(item.callback):
				item.controller.button_pressed.connect(item.callback, item.flags)
		for layer in mushroom_layers:
			if is_instance_valid(layer): layer.show()

func _drain_movement(feet: Vector3, delta: float) -> void:
	_movement_settle = maxf(0,_movement_settle-delta)
	if _charge_position_valid and _movement_settle<=0:
		var step := feet-_last_charge_position
		step.y = 0.0 # Gravity's travel never drains the charge.
		if body.is_on_floor():
			var platform := body.get_platform_velocity()*delta
			step -= Vector3(platform.x,0,platform.z)
		var distance := step.length()
		# Ignore tracking noise and relocation. Ordinary walking is ~5cm/tick.
		if distance > maxf(0.001,delta*0.02) and distance < 2.0:
			charge.travel(distance)
	_last_charge_position = feet
	_charge_position_valid = true

func _update_floor_display() -> void:
	if not is_instance_valid(charge_display) or not is_instance_valid(building):
		return
	var floors: Array = building.content.data.floors
	if checkpoint < 0 or checkpoint >= floors.size():
		return
	var floor_row: Dictionary = floors[checkpoint]
	var floor_title := str(floor_row.get("title", "")).strip_edges()
	if floor_title.begins_with("Floor "):
		floor_title = floor_title.get_slice(" / ", 1)
	else:
		floor_title = floor_title.get_slice(" / ", 0)
	if floor_title.is_empty():
		floor_title = str(floor_row.get("map", ""))
	var caption := floor_name(checkpoint)
	if not floor_title.is_empty() and floor_title.nocasecmp_to(caption) != 0:
		caption += " / " + floor_title.replace("_", " ")
	charge_display.set_level(caption.to_upper())

func trigger_impact_feedback(intensity := 1.0, origin := Vector3.INF, _took_damage := false) -> void:
	if recovering or returning:
		return
	var strength := clampf(intensity, 0.85, 1.35)
	impact_flash_time = maxf(impact_flash_time, IMPACT_FLASH_SECONDS)
	impact_flash_peak = maxf(impact_flash_peak, 0.78 * minf(strength, 1.10))
	impact_flash_color = Color(1.0, 0.98, 0.92)
	shake_time = maxf(shake_time, IMPACT_SHAKE_SECONDS)
	shake_strength = maxf(shake_strength, strength)
	if is_instance_valid(charge_display) and charge_display.has_method("blink_charge"):
		charge_display.blink_charge(IMPACT_BLINK_SECONDS)
	if vr:
		for controller in get_tree().get_nodes_in_group("electrical_mine_controllers"):
			if is_instance_valid(controller) and controller.has_method("trigger_haptic_pulse"):
				controller.trigger_haptic_pulse("haptic", 0.0, 0.95, 0.38, 0.0)
	_play_impact_boom(origin)

func _update_impact_shake(delta: float) -> void:
	if vr or not is_instance_valid(camera):
		return
	if not is_zero_approx(_shake_pitch):
		camera.rotation.x = clampf(camera.rotation.x - _shake_pitch, -1.45, 1.45)
		_shake_pitch = 0.0
	if shake_time > 0.0:
		shake_time = maxf(0.0, shake_time - delta)
		_shake_phase += delta * 54.0
		var decay := pow(shake_time / IMPACT_SHAKE_SECONDS, 1.45) * shake_strength
		camera.h_offset = (sin(_shake_phase * 1.13) + 0.45 * cos(_shake_phase * 2.41)) * IMPACT_SHAKE_OFFSET * decay
		camera.v_offset = (cos(_shake_phase * 1.47) + 0.40 * sin(_shake_phase * 2.79)) * IMPACT_SHAKE_OFFSET * decay
		camera.rotation.z = sin(_shake_phase * 0.91) * IMPACT_SHAKE_ROLL * decay
		_shake_pitch = (0.65 * cos(_shake_phase * 1.31) + 0.35 * sin(_shake_phase * 2.17)) * IMPACT_SHAKE_PITCH * decay
		camera.rotation.x = clampf(camera.rotation.x + _shake_pitch, -1.45, 1.45)
		if shake_time <= 0.0:
			shake_strength = 0.0
			camera.h_offset = 0.0
			camera.v_offset = 0.0
			camera.rotation.z = 0.0
			if not is_zero_approx(_shake_pitch):
				camera.rotation.x = clampf(camera.rotation.x - _shake_pitch, -1.45, 1.45)
				_shake_pitch = 0.0

func _play_impact_boom(origin := Vector3.INF) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_impact_sound_msec < 110:
		return
	_last_impact_sound_msec = now
	if _impact_boom_wav == null:
		_impact_boom_wav = _build_impact_boom_wav()
	if not is_instance_valid(_impact_audio):
		_impact_audio = AudioStreamPlayer3D.new()
		_impact_audio.name = "ImpactBoomAudio"
		_impact_audio.unit_size = 10.0
		_impact_audio.max_distance = 48.0
		_impact_audio.volume_db = 3.0
		_impact_audio.stream = _impact_boom_wav
		add_child(_impact_audio)
	var pos := origin if origin.is_finite() else (camera.global_position if is_instance_valid(camera) else Vector3.ZERO)
	_impact_audio.global_position = pos
	_impact_audio.pitch_scale = randf_range(0.92, 1.06)
	_impact_audio.play()

static func _build_impact_boom_wav() -> AudioStreamWAV:
	return preload("res://commons/audio/tower_voice.gd").render("Body impact")

func _on_health_changed(value: float, difference: float) -> void:
	if is_instance_valid(charge_display):
		charge_display.set_charge(value, difference)
	if charge.last_cause == "movement": return
	if difference < 0 and not recovering:
		hurt_time = 0.65 if charge.last_cause == "ceiling laser" else 0.35
		trigger_impact_feedback(1.0, Vector3.INF, true)
		if soundscape != null: soundscape.play_hurt()
		_notice("%s / charge %d%%" % [str(charge.last_cause).to_upper(), ceili(value)])
	elif difference > 0:
		_notice("CHARGING / %d%%" % ceili(value))

func _filter_floor_materials(index: int) -> void:
	# Artifact finishes may change during interaction: leave their materials alone.
	for key in building.content.props:
		if str(key).begins_with(str(index) + "/"):
			render_quality.filter_branch.call_deferred(building.content.props[key])

func _filter_structural_materials() -> void:
	for child in building.get_children():
		if child != building.content: render_quality.filter_branch(child)
	for index in building.content.roots: _filter_floor_materials(index)

func sync_chroma_gate(floor_index: int) -> void:
	if chroma_gate == null or building == null: return
	var finish := preload("res://commons/modular/construction_materials.gd")
	var target: Node = building.content.roots.get(floor_index, null)
	if target == null and floor_index >= 0 and floor_index < building.floors.size():
		target = building.floors[floor_index]
	var is_mono: bool = target != null and finish.phase_for(target) == "monochrome"
	chroma_gate.set_monochrome(is_mono)

func sync_wrist_clock(floor_index: int) -> void:
	get_tree().call_group("void_wrist_clocks", "set_floor", floor_index)
