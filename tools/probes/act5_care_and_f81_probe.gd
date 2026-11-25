extends SceneTree
## Live Godot 4.6 Vulkan verification probe for F081 north textile apron + Act V Care Unit infrastructure (F091-F116):
##   F081 Randomness_10_PRINT_Algorithm -> side-slab-north-textile (walkable apron supporting textile_comparison at [-3, -11.68])
##   F094 Noise_One                     -> f94-pill-battery (coin_pedestal: +15%)
##   F098 Noise_Cellular                -> f98-charging-stand (wall_charger, LIVE, F090 + 8)
##   F103 Shader_01_Shaping             -> f103-power-cell (void_care_power_cell: +20%)
##   F106 Shader_09_FBM (Ghost Spine)   -> f106-dead-charger (wall_charger_dead: NO MAINS, 24-floor gap from F082!)
##   F110 CA_ElementaryRules            -> f110-pill-battery (coin_pedestal: +15%)
##   F114 CA_SoftRules                  -> f114-charging-stand (wall_charger, LIVE, F106 + 8)

var out := "doc/book/iterations/2026-11-25-act5-care-infrastructure"
var checks: Array[Dictionary] = []
var failed: Array[String] = []
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(label: String, passed: bool, detail := "") -> void:
	checks.append({"name": label, "passed": passed, "detail": detail})
	if not passed:
		failed.append(label)
	print("[act5] ", "PASS " if passed else "FAIL ", label, (" :: " + detail if detail else ""))

func frames(count: int) -> void:
	for i in range(count):
		await physics_frame
	await process_frame

func _floor_index_for(map_name: String) -> int:
	for i in range(game.building.content.data.floors.size()):
		if str(game.building.content.data.floors[i].map) == map_name:
			return i
	return -1

func photograph(filename: String, at: Vector3, target: Vector3) -> void:
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.global_position = at
	camera.look_at(target, Vector3.UP)
	camera.current = true
	if game.get("desktop_help") != null:
		game.desktop_help.hide()
	game.notice_time = 0
	await frames(8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(filename))
	camera.queue_free()
	game.camera.current = true
	await frames(2)

func _verify_stand(map_name: String, expected_idx: int, prop_id: String, expect_live: bool, shot_file: String) -> void:
	var idx := _floor_index_for(map_name)
	check("F%03d %s found at floor %d" % [expected_idx, map_name, expected_idx], idx == expected_idx, "idx=%d" % idx)
	game.place_player(game.spawn_for(idx))
	await frames(45)
	var key := "%d/%s" % [idx, prop_id]
	check("F%03d %s spawned" % [idx, prop_id], game.building.content.props.has(key))
	if not game.building.content.props.has(key):
		return
	var stand: Node3D = game.building.content.props[key].get_node("Prefab")
	if expect_live:
		check("F%03d live stand has mains_online=true & intact HardwareSupply" % idx, stand.mains_online and stand.powered and stand.has_node("HardwareSupply"))
		game.health.set_health(60.0)
		game.place_player(stand.to_global(Vector3(0.0, 0.06, 0.76)))
		await frames(90)
		check("F%03d live stand charges progressively on floor plate" % idx, game.health.get_health() > 65.0 and stand.plate_active and stand._face().contains("CHARGING"), "face=%s hp=%.1f" % [stand._face().replace("\n", "/"), game.health.get_health()])
		if "--capture" in OS.get_cmdline_user_args():
			await photograph(shot_file, stand.to_global(Vector3(1.8, 1.75, 2.9)), stand.to_global(Vector3(0.0, 1.15, 0.2)))
	else:
		check("F%03d dead stand has mains_online=false & BrokenMainsSupply" % idx, not stand.mains_online and not stand.powered and stand.has_node("BrokenMainsSupply") and not stand.has_node("HardwareSupply"))
		game.health.set_health(60.0)
		game.place_player(stand.to_global(Vector3(0.0, 0.06, 0.76)))
		await frames(60)
		check("F%03d dead stand plate depresses & adds 0 charge (NO MAINS)" % idx, stand.plate_active and stand._face().contains("NO MAINS") and is_equal_approx(game.health.get_health(), 60.0), "face=%s hp=%.1f" % [stand._face().replace("\n", "/"), game.health.get_health()])
		if "--capture" in OS.get_cmdline_user_args():
			await photograph(shot_file, stand.to_global(Vector3(1.9, 1.95, 3.4)), stand.to_global(Vector3(0.0, 1.85, 0.0)))

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	check("isolated saves", OS.get_user_data_dir().contains("Ada Void Trial Test"))

	load("res://commons/void/room_source.gd").use_main_tower = true
	game = load("res://commons/void/void.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	if game.body.get("scripted_input") != null:
		game.body.scripted_input = true
		game.body.set_process_unhandled_input(false)
	game.scene_loaded()
	game.scene_visible()
	await frames(30)

	# 1. Verify F081 north apron supports player standing right in front of textile_comparison
	var f81 := _floor_index_for("Randomness_10_PRINT_Algorithm")
	check("F081 Randomness_10_PRINT_Algorithm found", f81 == 81, "idx=%d" % f81)
	game.place_player(game.spawn_for(f81))
	await frames(45)
	check("F081 side-slab-north-textile spawned", game.building.content.exhibits.has("81/side-slab-north-textile"))
	var fy81: float = float(game.building.spec.levels[f81])
	game.place_player(Vector3(-3.0, fy81 + 0.12, -13.2))
	await frames(60)
	var body_y: float = game.body.global_position.y
	check("F081 player stands grounded on north textile apron at [-3, -13.2]", game.body.is_on_floor() and absf(body_y - fy81) < 0.35, "on_floor=%s dy=%.3f" % [str(game.body.is_on_floor()), body_y - fy81])
	if "--capture" in OS.get_cmdline_user_args():
		await photograph("f81_textile_apron.png", Vector3(-3.0, fy81 + 1.85, -7.2), Vector3(-3.0, fy81 + 1.25, -12.6))

	# 2. Verify 3 Act V charging stands on 8-floor beat
	await _verify_stand("Noise_Cellular", 98, "f98-charging-stand", true, "f98_live_charger.png")
	await _verify_stand("Shader_09_FBM", 106, "f106-dead-charger", false, "f106_dead_charger.png")
	await _verify_stand("CA_SoftRules", 114, "f114-charging-stand", true, "f114_live_charger.png")

	# 3. Verify 3 Act V portable cells
	for spec in [
		["Noise_One", "f94-pill-battery"],
		["Shader_01_Shaping", "f103-power-cell"],
		["CA_ElementaryRules", "f110-pill-battery"],
	]:
		var idx := _floor_index_for(spec[0])
		game.place_player(game.spawn_for(idx))
		await frames(40)
		var art_key := "%d/%s" % [idx, spec[1]]
		check("%s (%s) spawned on F%03d" % [spec[1], spec[0], idx], game.building.content.exhibits.has(art_key))

	game.queue_free()
	await frames(5)
	FileAccess.open(out.path_join("checks.json"), FileAccess.WRITE).store_string(JSON.stringify({
		"passed": failed.is_empty(),
		"checks": checks,
		"failed": failed,
		"scope": "F081 north textile apron access fix + Act V Care Unit infrastructure (F091-F116): F098 LIVE, F106 DEAD NO MAINS (24-floor gap on Ghost Student Spine stop), F114 LIVE, portable cells on F094/F103/F110."
	}, "\t"))
	quit(0 if failed.is_empty() else 1)
