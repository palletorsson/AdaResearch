extends SceneTree
## Live Godot 4.6 Vulkan verification that relocating scaffold-workstation on F084 and F139
## clears the GlassRoof pit under F083 Shaft A and F138 Shaft A so desktop walks land grounded 6m below.

var out := "doc/book/iterations/2026-11-26-r8-shaft-repairs"
var checks: Array[Dictionary] = []
var failed: Array[String] = []
var game: Node

func _initialize() -> void:
	run.call_deferred()

func check(label: String, passed: bool, detail := "") -> void:
	checks.append({"name": label, "passed": passed, "detail": detail})
	if not passed:
		failed.append(label)
	print("[r8-shaft] ", "PASS " if passed else "FAIL ", label, (" :: " + detail if detail else ""))

func frames(n: int) -> void:
	for _i in range(n):
		await physics_frame
	await process_frame

func photograph(filename: String, at: Vector3, target: Vector3) -> void:
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.look_at_from_position(at, target, Vector3.UP)
	cam.current = true
	if game.get("desktop_help") != null:
		game.desktop_help.hide()
	game.notice_time = 0
	await frames(8)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(filename))
	cam.queue_free()
	game.camera.current = true
	await frames(2)

func _test_shaft_a_drop(from_floor: int, to_floor: int, start_x: float, start_z: float, vz: float, shot_name: String) -> void:
	game.building.content.load_floor(from_floor)
	game.building.content.load_floor(to_floor)
	await frames(25)
	var floor_y: float = game.building.spec.levels[from_floor]
	var next_y: float = game.building.spec.levels[to_floor]
	game.health.set_health(100.0)
	game.place_player(Vector3(start_x, floor_y + 0.05, start_z))
	await frames(20)
	var before_y: float = game.body.global_position.y
	for _t in range(65):
		game.body.velocity.x = 0.0
		game.body.velocity.z = vz
		await physics_frame
		if game.body.global_position.y < before_y - 1.2:
			break
	game.body.velocity.x = 0.0
	game.body.velocity.z = 0.0
	await frames(90)
	var after_y: float = game.body.global_position.y
	var drop_m: float = before_y - after_y
	var grounded: bool = game.body.is_on_floor()
	var hp_after: float = game.health.get_health()
	check(
		"F%03d -> F%03d Shaft A drop lands cleanly on CornerLanding (0 fall penalty)" % [from_floor, to_floor],
		absf(after_y - next_y) < 0.35 and grounded and hp_after > 95.0,
		"before_y=%.2f after_y=%.2f expected_y=%.2f drop=%.2fm grounded=%s hp=%.1f pos=%s" % [before_y, after_y, next_y, drop_m, str(grounded), hp_after, str(game.body.global_position)]
	)
	var p: Vector3 = game.body.global_position
	await photograph(shot_name, Vector3(-5.2, next_y + 2.2, 3.4), p + Vector3(0.0, 0.9, 0.0))

func run() -> void:
	DirAccess.make_dir_recursive_absolute(out)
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

	await _test_shaft_a_drop(83, 84, -8.0, -3.9, 2.4, "f83_to_f84_landing.png")
	await _test_shaft_a_drop(138, 139, -8.0, 3.9, -2.4, "f138_to_f139_landing.png")

	game.queue_free()
	await frames(5)
	FileAccess.open(out.path_join("checks.json"), FileAccess.WRITE).store_string(JSON.stringify({
		"passed": failed.is_empty(),
		"checks": checks,
		"failed": failed,
		"scope": "Round 8 cross-act shaft repair verification: F084 & F139 scaffold-workstation relocated clear of Shaft A."
	}, "\t"))
	quit(0 if failed.is_empty() else 1)
