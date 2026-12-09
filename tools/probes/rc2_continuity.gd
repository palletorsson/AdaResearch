extends SceneTree
## Run only under tools/rc2_continuity.py. No writes to the player's profile.
var game
var results := {}
var out: String
var phase: String
var tool: String

func _initialize() -> void:
	run.call_deferred()

func record(key: String, ok: bool, detail := "") -> void:
	results[key] = {"ok":ok,"detail":detail}
	print("CONTINUITY ",key," ",ok," ",detail)
	var file := FileAccess.open(out,FileAccess.WRITE)
	file.store_string(JSON.stringify(results,"  "))
	file.close()

func ticks(n: int) -> void:
	for i in n: await physics_frame

func run() -> void:
	var base := OS.get_environment("ADA_RC2_PROFILE").replace("\\","/")
	if base.is_empty() or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(base.to_lower()+"/"):
		push_error("Not an isolated profile")
		quit(3)
		return
	out = OS.get_environment("ADA_RC2_REPORT")
	phase = OS.get_environment("ADA_RC2_PHASE")
	tool = OS.get_environment("ADA_RC2_TOOL")
	record("isolated",true,OS.get_user_data_dir())
	if phase == "create" and tool == "trace_bead":
		# RC1 predates the bookmark and does not have the new menu.
		load("res://commons/void/room_source.gd").use_main_tower = true
		game = load("res://commons/void/void.tscn").instantiate()
		root.add_child(game)
		current_scene = game
	else:
		var menu = load("res://commons/scenes/main_menu/MainMenu3D.tscn").instantiate()
		var eye := Camera3D.new()
		menu.add_child(eye)
		eye.top_level = true
		root.add_child(menu)
		current_scene = menu
		eye.make_current()
		await ticks(18)
		var bookmark = menu.get_node("Buttons/ContinueButton")
		var start = menu.get_node("Buttons/VoidTrialsButton")
		var museum = menu.get_node("Buttons/NewGameButton")
		record("museum_hidden",not museum.visible and museum.collision_layer == 0)
		record("new_button",start.visible and start.label.text == "New Game")
		if phase in ["resume","new"]:
			var caption := "Continue · F004" if phase == "resume" else "Continue · F005"
			record("continue_button",bookmark.visible and bookmark.label.text == caption and bookmark.collision_layer != 0,bookmark.label.text)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.get_basename()+"-menu.png")
		else:
			record("no_invented_floor",not bookmark.visible and bookmark.collision_layer == 0)
		if phase == "migrate":
			menu.get_node("Buttons/VoidButton").clicked.emit()
			var picker = menu.get_node("VoidTrialPicker")
			picker.selected_sequence = 0
			picker.show_page()
			for button in picker.buttons:
				if button.visible and button.text.begins_with("004 /"):
					button.clicked.emit()
					break
		else:
			var target = bookmark if phase == "resume" else start
			for pressed in [true,false]:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = pressed
				click.position = eye.unproject_position(target.global_position)
				root.push_input(click,true)
		for i in 90:
			await physics_frame
			game = get_first_node_in_group("void_game")
			if game != null: break
		record("menu_launch",game != null)
		if game == null:
			quit(2)
			return
	game.scene_loaded()
	game.scene_visible()
	await ticks(55)
	var hand = get_first_node_in_group("inventory_hands")
	if hand == null:
		record("inventory",false)
		quit(2)
		return
	if phase in ["migrate","new"]:
		record("preserved_belt",hand.belt().has(tool) and hand.current == "")
		record("menu_destination",game.checkpoint == (4 if phase == "migrate" else 0),str(game.checkpoint))
		record("complete",true)
		quit()
		return
	if phase == "create":
		record("fresh",game.checkpoint == 0 and not hand.belt().has(tool),str(hand.belt()))
		var crate
		for key in game.building.content.props:
			var mount = game.building.content.props[key]
			var prop = mount.get_node_or_null("Prefab")
			if prop and prop.has_method("strike") and prop.has_method("inside"):
				crate = prop
				break
		if crate == null:
			record("crate",false)
			quit(2)
			return
		var eye: Vector3 = game.camera.global_position
		record("strike",crate.strike(eye,crate.to_global(Vector3(0,1.4,-1.4))),str(crate.to_local(eye)))
		await ticks(55)
		var key := InputEventKey.new()
		key.keycode = KEY_W
		key.physical_keycode = KEY_W
		key.pressed = true
		Input.parse_input_event(key)
		await ticks(57)
		key.pressed = false
		Input.parse_input_event(key)
		await ticks(12)
		record("exit",crate.broken and not crate.inside(game.camera.global_position),str(crate.to_local(game.camera.global_position)))
		var journal = load("res://commons/void/opera_journal.gd").new()
		await journal.capture(game.camera,null,{"trial":"","map":"Point_Zero","encounter":"rc2-door","title":"Open crate","floor":0},"","",true)
		record("photo",DirAccess.dir_exists_absolute("user://opera_journal"))
	else:
		record("saved_belt",hand.belt().has(tool) and hand.current == "",str(hand.belt()))
		record("resume_floor",game.checkpoint == 4,str(game.checkpoint))
	if phase == "create": game.place_player_at_spawn(4)
	await ticks(80)
	record("land",game.checkpoint == 4,str(game.checkpoint))
	if phase == "create":
		var shelf = game.building.content.exhibits.get("4/surface")
		var can = shelf.get_node_or_null("Artifact/SprayCanvas/FreeCan") if shelf else null
		if tool == "trace_free_spray":
			if not can or can.get("shelf_item") != tool:
				record("shelf",false,"Missing F004 spray")
				quit(2)
				return
			can.pick_up(game.body)
			record("shelf",hand.belt().has(tool))
		else:
			hand.collect(tool)
			record("legacy_collect",hand.belt().has(tool),tool)
		hand.set_current(tool)
		record("equip",hand.current == tool,hand.current)
		hand.set_current("")
		record("stow",hand.current == "" and hand.belt().has(tool),str(hand.belt()))
	else:
		hand.set_current(tool)
		record("reequip",hand.current == tool,hand.current)
		hand.set_current("")
		var initial: float = game.charge.get_charge()
		game.body.global_position = Vector3(24,game.building.spec.levels[4]+0.3,0)
		await ticks(160)
		record("missed_landing",game.checkpoint == 5 and is_equal_approx(game.charge.get_charge(),initial - game.MISSED_FLOOR_DAMAGE) and game.body.is_on_floor(),str([game.checkpoint,game.charge.get_charge(),game.body.global_position]))
		var checkpoint: int = game.checkpoint
		game.charge.discharge(150,"continuity test")
		record("empty",game.recovering and game.charge.get_charge() == 0)
		await ticks(260)
		record("recovered",not game.recovering and game.charge.get_charge()>0 and game.checkpoint==checkpoint and game.body.is_on_floor() and hand.belt().has(tool),str([game.checkpoint,game.charge.get_charge(),game.body.global_position]))
	await ticks(5)
	record("complete",true)
	quit()
