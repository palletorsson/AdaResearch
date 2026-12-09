extends SceneTree
## THE HAND AS A WIND, IN THE TOWER (2026-12-08)
## leaf_fall_drawing takes the hands as a wind: it looks for them beside the head, turns their movement into air
## in its own space, sways its hanging leaves in that air and lets one go when the push is hard. A bench shows the
## rule. This shows the handoff in the running tower: under a floor's mount, with the game's own camera and rig.
##
##   python tools/run_floor_probe.py VFM_07_Gravity leaf_hand_wind.gd hand_wind.json <folder>
##
## The run has no headset, so the rig has no controllers of its own; the probe stands one XRController3D beside
## the game's camera, where the headset's would be, parks it far off, then sweeps it through the crown.
var game: Node3D


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var folder := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): folder = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(folder)
	load("res://commons/void/room_source.gd").use_main_tower = true
	game = load("res://commons/void/void.tscn").instantiate()
	root.add_child(game); current_scene = game
	game.body.scripted_input = true; game.body.set_process_unhandled_input(false)
	game.scene_loaded(); game.scene_visible()
	var floor: int = game.checkpoint
	for i in 400: await physics_frame
	var checks := []
	var tree: Node3D = null
	for key in game.building.content.exhibits.keys():
		if not str(key).begins_with(str(floor) + "/"): continue
		var mount: Node3D = game.building.content.exhibits[key]
		for c in mount.find_children("*", "Node3D", true, false):
			if c.has_method("_pushed_air"): tree = c
	checks.append({"check": "a leaf_fall_drawing stands on this floor and runs", "ok": tree != null and bool(tree.get("live"))})
	if tree == null:
		_write(folder, floor, checks, {})
		return
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	var rig: Node = cam.get_parent() if cam != null else null
	var own_hands: int = rig.find_children("*", "XRController3D", true, false).size() if rig != null else 0
	var hand := XRController3D.new()
	hand.name = "ProbeHand"
	if rig != null: rig.add_child(hand)
	var far: Vector3 = tree.to_global(Vector3(0.0, 1.2, 30.0))
	hand.global_position = far

	# 1. parked: only the small wind
	var quiet_sway := 0.0
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 4000:
		await process_frame
		hand.global_position = far
		for v in tree.get("_sway"): quiet_sway = maxf(quiet_sway, (v as Vector2).length())
	var movers: Array = tree.get("_movers")
	var names := []
	for m in movers: names.append(str((m as Node).name) + ":" + (m as Node).get_class())
	var quiet_falls: int = (tree.get("_done") as Array).size() + (tree.get("_falling") as Array).size()
	var quiet_shaken := 0
	for f in (tree.get("_done") as Array) + (tree.get("_falling") as Array):
		if f.shaken: quiet_shaken += 1
	checks.append({"check": "it finds the head, and a hand beside the head", "ok": movers.size() >= 2 and movers.has(hand) and movers.has(cam),
		"movers": names, "camera_parent": str(rig.name) + ":" + rig.get_class() if rig != null else "", "controllers_the_rig_had": own_hands})
	checks.append({"check": "with the hand parked 30 m off, the crown only leans in the small wind and nothing is shaken loose",
		"ok": quiet_sway < 0.2 and quiet_shaken == 0, "sway_max_rad": snappedf(quiet_sway, 0.001)})

	# 2. the hand sweeps through the crown
	var busy_sway := 0.0
	began = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 9000:
		await process_frame
		var t: float = float(Time.get_ticks_msec() - began) / 1000.0
		hand.global_position = tree.to_global(Vector3(sin(t * 3.0) * 0.9, 2.55 + 0.15 * sin(t * 1.7), 0.1))
		for v in tree.get("_sway"): busy_sway = maxf(busy_sway, (v as Vector2).length())
	hand.global_position = far
	began = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 6000 and not (tree.get("_falling") as Array).is_empty():
		await process_frame
	var shaken := 0
	var blue := 0
	var falls: int = 0
	for f in (tree.get("_done") as Array) + (tree.get("_falling") as Array):
		falls += 1
		if not f.shaken: continue
		shaken += 1
		for s in f.strokes:
			for c in s.cols:
				if c.b > c.r + 0.15: blue += 1
	checks.append({"check": "a hand moving in the crown sways it", "ok": busy_sway > 0.5, "sway_max_rad": snappedf(busy_sway, 0.001)})
	checks.append({"check": "and shakes leaves loose", "ok": shaken >= 1, "shaken": shaken, "falls_then": falls, "falls_before": quiet_falls})
	checks.append({"check": "the falls it caused carry the hand's ink", "ok": blue > 0, "blue_vertices": blue})
	for layer in root.find_children("*", "CanvasLayer", true, false):
		if layer.get_viewport() == root: layer.hide()
	var shot := Camera3D.new()
	shot.fov = 70
	root.add_child(shot)
	shot.global_position = tree.to_global(Vector3(-0.3, 1.5, 4.2))
	shot.look_at(tree.to_global(Vector3(-0.3, 1.4, -0.4)), Vector3.UP)
	shot.current = true
	for i in 4: await process_frame
	root.get_viewport().get_texture().get_image().save_png(folder.path_join("after_the_hand.png"))
	_write(folder, floor, checks, {"movers": names})


func _write(folder: String, floor: int, checks: Array, more: Dictionary) -> void:
	var all := true
	for c in checks:
		if not c.ok: all = false
	var result := {"floor": floor, "passed": all, "checks": checks}
	result.merge(more)
	var file := FileAccess.open(folder.path_join("hand_wind.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t"))
	file.close()
	print("[leaf_hand_wind] ", "PASSED" if all else "FAILED")
	quit()
