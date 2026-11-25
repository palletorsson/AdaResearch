extends SceneTree
## Live Godot 4.6 Vulkan verification probe for Act VIII Finale Care Unit infrastructure (F179-F213):
##   F182 ML_Neural_Networks     -> f182-pill-battery (+15%)
##   F186 ML_Synthesis           -> f186-dead-charger (NO MAINS — Cut #6, +24 from F162 breaking 32-24-32-24 alternation!)
##   F190 Godel_Incompleteness   -> f190-power-cell (+20%)
##   F194 Crisis_Synthesis       -> f194-charging-stand (LIVE, F186 + 8)
##   F198 QFEP_Lambda_Spectrum   -> f198-pill-battery (+15%)
##   F202 QFEP_Synthesis         -> f202-dead-charger (NO MAINS — Cut #7, +16 from F186 inside QFEP Synthesis!)
##   F206 SpeculativeComputation_Situated_Computation -> f206-power-cell (+20%)
##   F210 PostCrisis_Synthesis   -> f210-charging-stand (LIVE — final charging column of the 214-floor tower!)

var out := "doc/book/iterations/2026-11-25-act8-care-infrastructure"
var checks: Array[Dictionary] = []
var failed: Array[String] = []
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(label: String, passed: bool, detail := "") -> void:
	checks.append({"name": label, "passed": passed, "detail": detail})
	if not passed:
		failed.append(label)
	print("[act8] ", "PASS " if passed else "FAIL ", label, (" :: " + detail if detail else ""))

func frames(count: int) -> void:
	for _i in range(count):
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

	await _verify_stand("ML_Synthesis", 186, "f186-dead-charger", false, "f186_dead_charger.png")
	await _verify_stand("Crisis_Synthesis", 194, "f194-charging-stand", true, "f194_live_charger.png")
	await _verify_stand("QFEP_Synthesis", 202, "f202-dead-charger", false, "f202_dead_charger.png")
	await _verify_stand("PostCrisis_Synthesis", 210, "f210-charging-stand", true, "f210_live_charger.png")

	for spec in [
		["ML_Neural_Networks", "f182-pill-battery"],
		["Godel_Incompleteness", "f190-power-cell"],
		["QFEP_Lambda_Spectrum", "f198-pill-battery"],
		["SpeculativeComputation_Situated_Computation", "f206-power-cell"],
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
		"scope": "Act VIII Finale Care Unit infrastructure (F179-F213): F186 DEAD NO MAINS (Cut #6, +24 breaking 32-24-32-24 alternation), F194 LIVE, F202 DEAD NO MAINS (Cut #7, +16 inside QFEP Synthesis), F210 LIVE (final column of 214-floor tower), portable cells on F182/F190/F198/F206."
	}, "\t"))
	quit(0 if failed.is_empty() else 1)
