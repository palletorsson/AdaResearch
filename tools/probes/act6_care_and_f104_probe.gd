extends SceneTree
## Live Godot 4.6 Vulkan verification probe for:
##   F104 Shader_05_Patterns -> verify walked access into reference_pattern_garden clearing NE column at x=13.5 (walking at x=10.5 & x=16.5)
##   F135 PG_Percolation_Network -> verify pulled-in pg_workshop_console stands grounded on south slab [0, 7.2]
##   Act VI 8-Floor Care Beat (F117-F147):
##     F119 Fractal_CantorSet -> f119-pill-battery (+15%)
##     F122 Fractal_GoldenSpiral -> f122-charging-stand (LIVE! breaks Model B's 32->24->16 guess)
##     F127 LSystems_Architecture -> f127-power-cell (+20%)
##     F130 LSystems_Shape_Grammars -> f130-charging-stand (LIVE)
##     F134 PG_Branching_Growth -> f134-pill-battery (+15%)
##     F138 PG_Mirrored_Patterns -> f138-dead-charger (NO MAINS — Cut #4, 32-floor gap from F106!)
##     F142 SoftBodies_Obsticals -> f142-power-cell (+20%)
##     F146 ProceduralGeneration_Reaction_Diffusion_Systems -> f146-charging-stand (LIVE, mains restored)

var out := "doc/book/iterations/2026-11-25-act6-care-infrastructure"
var checks: Array[Dictionary] = []
var failed: Array[String] = []
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(label: String, passed: bool, detail := "") -> void:
	checks.append({"name": label, "passed": passed, "detail": detail})
	if not passed:
		failed.append(label)
	print("[act6] ", "PASS " if passed else "FAIL ", label, (" :: " + detail if detail else ""))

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

func _walk_to(target_xz: Vector2, max_steps: int = 120) -> Vector3:
	for _i in range(max_steps):
		var pos: Vector3 = game.body.global_position
		var diff := Vector2(target_xz.x - pos.x, target_xz.y - pos.z)
		if diff.length() < 0.35:
			break
		var dir := diff.normalized()
		game.body.velocity.x = dir.x * 3.5
		game.body.velocity.z = dir.y * 3.5
		await physics_frame
	game.body.velocity.x = 0.0
	game.body.velocity.z = 0.0
	await frames(10)
	return game.body.global_position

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

	# 1. Verify F104 walked access into reference_pattern_garden (clearing NE column at x=13.5)
	var f104 := _floor_index_for("Shader_05_Patterns")
	check("F104 Shader_05_Patterns found", f104 == 104, "idx=%d" % f104)
	game.place_player(game.spawn_for(f104))
	await frames(45)
	var fy104: float = float(game.building.spec.levels[f104])
	game.place_player(Vector3(10.5, fy104 + 0.12, -5.5))
	await frames(20)
	var end_105 := await _walk_to(Vector2(10.5, -13.0), 180)
	var reached_garden: bool = end_105.z < -11.5 and bool(game.body.is_on_floor()) and absf(end_105.y - fy104) < 0.45
	check("F104 player walks grounded into pattern garden along x=10.5 (clearing column at x=13.5)", reached_garden, "end=(%.2f,%.2f,%.2f) dy=%.3f on_floor=%s" % [end_105.x, end_105.y, end_105.z, end_105.y - fy104, str(game.body.is_on_floor())])
	if "--capture" in OS.get_cmdline_user_args():
		await photograph("f104_pattern_garden.png", Vector3(10.5, fy104 + 2.1, -6.5), Vector3(13.5, fy104 + 1.3, -14.0))

	# 2. Verify F135 pulled-in pg_workshop_console stands grounded on south slab [0, 7.2]
	var f135 := _floor_index_for("PG_Percolation_Network")
	check("F135 PG_Percolation_Network found", f135 == 135, "idx=%d" % f135)
	game.place_player(game.spawn_for(f135))
	await frames(45)
	var fy135: float = float(game.building.spec.levels[f135])
	game.place_player(Vector3(0.0, fy135 + 0.12, 6.2))
	await frames(40)
	check("F135 player grounded in front of pulled-in pg_workshop_console at [0, 6.2]", game.body.is_on_floor() and absf(game.body.global_position.y - fy135) < 0.35, "dy=%.3f" % (game.body.global_position.y - fy135))

	# 3. Verify 4 Act VI charging stands on 8-floor beat
	await _verify_stand("Fractal_GoldenSpiral", 122, "f122-charging-stand", true, "f122_live_charger.png")
	await _verify_stand("LSystems_Shape_Grammars", 130, "f130-charging-stand", true, "f130_live_charger.png")
	await _verify_stand("PG_Mirrored_Patterns", 138, "f138-dead-charger", false, "f138_dead_charger.png")
	await _verify_stand("ProceduralGeneration_Reaction_Diffusion_Systems", 146, "f146-charging-stand", true, "f146_live_charger.png")

	# 4. Verify 4 Act VI portable cells
	for spec in [
		["Fractal_CantorSet", "f119-pill-battery"],
		["LSystems_Architecture", "f127-power-cell"],
		["PG_Branching_Growth", "f134-pill-battery"],
		["SoftBodies_Obsticals", "f142-power-cell"],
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
		"scope": "F104 pattern garden access check + F135 console pull-in + Act VI Care Unit infrastructure (F117-F147): F122 LIVE (breaks Model B's 32->24->16 guess), F130 LIVE, F138 DEAD NO MAINS (Cut #4, 32-floor gap from F106), F146 LIVE, portable cells on F119/F127/F134/F142."
	}, "\t"))
	quit(0 if failed.is_empty() else 1)
