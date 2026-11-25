extends SceneTree
## Live Godot 4.6 Vulkan verification probe for Act VII Care Unit infrastructure (F148-F178) + pulled-in south consoles:
##   F151 ISO_TorusGyroid        -> f151-pill-battery (+15%)
##   F154 ISO_PortalLandscape    -> f154-charging-stand (LIVE, F146 + 8)
##   F158 ISO_Metaballs          -> f158-power-cell (+20%) + grounded console at [0, 7.6]
##   F162 Boolean_Gallery        -> f162-dead-charger (NO MAINS — Cut #5, +24 from F138 -> 32, 24, 32, 24!)
##   F166 SwarmIntelligence_Boids_Algorithm -> f166-pill-battery (+15%)
##   F170 SwarmIntelligence_Swarm_Intelligence_Algorithms -> f170-charging-stand (LIVE, mains restored)
##   F174 GT_Network_Analysis    -> f174-power-cell (+20%)
##   F178 GT_Matching            -> f178-charging-stand (LIVE, closes Act VII)

var out := "doc/book/iterations/2026-11-25-act7-care-infrastructure"
var checks: Array[Dictionary] = []
var failed: Array[String] = []
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(label: String, passed: bool, detail := "") -> void:
	checks.append({"name": label, "passed": passed, "detail": detail})
	if not passed:
		failed.append(label)
	print("[act7] ", "PASS " if passed else "FAIL ", label, (" :: " + detail if detail else ""))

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

	# 1. Verify 4 Act VII charging stands on 8-floor beat
	await _verify_stand("ISO_PortalLandscape", 154, "f154-charging-stand", true, "f154_live_charger.png")
	await _verify_stand("Boolean_Gallery", 162, "f162-dead-charger", false, "f162_dead_charger.png")
	await _verify_stand("SwarmIntelligence_Swarm_Intelligence_Algorithms", 170, "f170-charging-stand", true, "f170_live_charger.png")
	await _verify_stand("GT_Matching", 178, "f178-charging-stand", true, "f178_live_charger.png")

	# 2. Verify 4 Act VII portable cells + pulled-in F158/F163 consoles
	for spec in [
		["ISO_TorusGyroid", "f151-pill-battery"],
		["ISO_Metaballs", "f158-power-cell"],
		["SwarmIntelligence_Boids_Algorithm", "f166-pill-battery"],
		["GT_Network_Analysis", "f174-power-cell"],
	]:
		var idx := _floor_index_for(spec[0])
		game.place_player(game.spawn_for(idx))
		await frames(40)
		var art_key := "%d/%s" % [idx, spec[1]]
		check("%s (%s) spawned on F%03d" % [spec[1], spec[0], idx], game.building.content.exhibits.has(art_key))

	var f163 := _floor_index_for("Boolean_Works")
	game.place_player(game.spawn_for(f163))
	await frames(40)
	var fy163: float = float(game.building.spec.levels[f163])
	game.place_player(Vector3(0.0, fy163 + 0.12, 6.2))
	await frames(40)
	var on_f163: bool = bool(game.body.is_on_floor()) and absf(float(game.body.global_position.y) - fy163) < 0.35
	check("F163 player grounded in front of pulled-in csg_compose_workbench at [0, 6.2]", on_f163, "dy=%.3f" % (float(game.body.global_position.y) - fy163))

	game.queue_free()
	await frames(5)
	FileAccess.open(out.path_join("checks.json"), FileAccess.WRITE).store_string(JSON.stringify({
		"passed": failed.is_empty(),
		"checks": checks,
		"failed": failed,
		"scope": "Act VII Care Unit infrastructure (F148-F178) + 5 south console pull-ins: F154 LIVE, F162 DEAD NO MAINS (Cut #5, +24 from F138 -> 32, 24, 32, 24), F170 LIVE, F178 LIVE, portable cells on F151/F158/F166/F174."
	}, "\t"))
	quit(0 if failed.is_empty() else 1)
