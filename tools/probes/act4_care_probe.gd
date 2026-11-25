extends SceneTree
## Live Godot 4.6 verification probe for Act IV Care Unit infrastructure (F065-F090):
##   F066 WaveFunctions_Pendulum   -> f66-charging-stand (wall_charger, LIVE, F058 + 8)
##   F070 WaveFunctions_Effect_Sound -> f70-pill-battery (coin_pedestal: +15%)
##   F074 Wavefunctions_Sky_Stairs -> f74-charging-stand (wall_charger, LIVE, F066 + 8)
##   F078 Random_Entropies         -> f78-power-cell (void_care_power_cell: +20%)
##   F082 Random_Cubes             -> f82-dead-charger (wall_charger_dead: NO MAINS, breaking 8-floor periodicity inside Randomness!)
##   F085 Random_Gaussian          -> f85-pill-battery (coin_pedestal: +15%)
##   F090 Random_Space             -> f90-charging-stand (wall_charger, LIVE, F082 + 8)

var out := "doc/book/iterations/2026-11-25-act4-care-infrastructure"
var checks: Array[Dictionary] = []
var failed: Array[String] = []
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(label: String, passed: bool, detail := "") -> void:
	checks.append({"name": label, "passed": passed, "detail": detail})
	if not passed:
		failed.append(label)
	print("[act4] ", "PASS " if passed else "FAIL ", label, (" :: " + detail if detail else ""))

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

	# 4 charging stands on the 8-floor Care beat
	await _verify_stand("WaveFunctions_Pendulum", 66, "f66-charging-stand", true, "f66_live_charger.png")
	await _verify_stand("Wavefunctions_Sky_Stairs", 74, "f74-charging-stand", true, "f74_live_charger.png")
	await _verify_stand("Random_Cubes", 82, "f82-dead-charger", false, "f82_dead_charger.png")
	await _verify_stand("Random_Space", 90, "f90-charging-stand", true, "f90_live_charger.png")

	# 3 portable cells
	for spec in [
		["WaveFunctions_Effect_Sound", "f70-pill-battery"],
		["Random_Entropies", "f78-power-cell"],
		["Random_Gaussian", "f85-pill-battery"],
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
		"scope": "Act IV Care Unit infrastructure (F065-F090): live stands on F066/F074/F090, dead NO MAINS stand on F082 (breaking 8-floor periodicity inside Randomness), portable cells on F070/F078/F085."
	}, "\t"))
	quit(0 if failed.is_empty() else 1)
