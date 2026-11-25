extends SceneTree
## Fast multi-floor eye-height photo + Label3D/control/script dossier probe for Act VI (F117-F147).
## Pre-renders 2 Vulkan eye-height views + predraft.json per floor in one Godot boot per range,
## cutting Rail 2 (Claude) fieldwork wall-clock time from ~35 min to ~3 min!
##
## Usage via stage_runtime():
##   --script res://tools/probes/act6_predraft_dossier.gd -- --start=117 --end=132 --out=<abs-dir>

var out_root := "ada_run/act6-predraft"
var start_floor := 117
var end_floor := 147
var game: Node

func _initialize() -> void:
	run.call_deferred()

func frames(count: int) -> void:
	for _i in range(count):
		await physics_frame
	await process_frame

func _words(node: Node, limit := 45) -> Array:
	var out: Array = []
	if not is_instance_valid(node):
		return out
	for l in node.find_children("*", "Label3D", true, false):
		var label := l as Label3D
		var text := label.text.strip_edges()
		if text == "" or not label.is_visible_in_tree():
			continue
		text = text.replace("\n", " / ")
		if text.length() > 260:
			text = text.substr(0, 260) + "..."
		if not out.has(text):
			out.append(text)
		if out.size() >= limit:
			break
	return out

func _controls(node: Node, floor_y: float) -> Array:
	var out: Array = []
	if not is_instance_valid(node):
		return out
	for n in node.find_children("*", "", true, false):
		if n is Control or not n.has_signal("pressed"):
			continue
		var caption := str(n.get("label")) if n.get("label") != null else ""
		var at: Array = []
		if n is Node3D:
			var p: Vector3 = (n as Node3D).global_position
			at = [snappedf(p.x, 0.01), snappedf(p.y - floor_y, 0.01), snappedf(p.z, 0.01)]
		out.append({"name": str(n.name), "label": caption, "at": at})
	return out

func _script_path(mount: Node) -> String:
	if not is_instance_valid(mount):
		return ""
	for child_name in ["Artifact", "Prefab"]:
		if mount.has_node(child_name):
			var s = mount.get_node(child_name).get_script()
			if s != null:
				return str(s.resource_path)
	var ms = mount.get_script()
	if ms != null:
		return str(ms.resource_path)
	return ""

func _snap(path: String, at: Vector3, target: Vector3) -> void:
	var cam := Camera3D.new()
	game.add_child(cam)
	cam.fov = 68.0
	cam.global_position = at
	cam.look_at(target, Vector3.UP)
	cam.current = true
	if game.get("desktop_help") != null:
		game.desktop_help.hide()
	game.notice_time = 0
	await frames(6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	cam.queue_free()
	game.camera.current = true
	await frames(2)

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_root = arg.trim_prefix("--out=")
		elif arg.begins_with("--start="):
			start_floor = int(arg.trim_prefix("--start="))
		elif arg.begins_with("--end="):
			end_floor = int(arg.trim_prefix("--end="))

	DirAccess.make_dir_recursive_absolute(out_root)
	load("res://commons/void/room_source.gd").use_main_tower = true
	game = load("res://commons/void/void.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	if game.body.get("scripted_input") != null:
		game.body.scripted_input = true
		game.body.set_process_unhandled_input(false)
	game.scene_loaded()
	game.scene_visible()
	await frames(25)

	var floors_data: Array = game.building.content.data.floors
	for idx in range(start_floor, mini(end_floor + 1, floors_data.size())):
		var fdata: Dictionary = floors_data[idx]
		var map_name := str(fdata.get("map", "Floor_%d" % idx))
		var floor_dir := out_root.path_join("F%03d" % idx)
		DirAccess.make_dir_recursive_absolute(floor_dir)

		var sp: Vector3 = game.spawn_for(idx)
		game.place_player(sp)
		await frames(40)
		var fy: float = float(game.building.spec.levels[idx])

		# 1. Eye-height arrival view (looking from spawn toward floor center)
		var arrival_eye := Vector3(sp.x, fy + 1.65, sp.z)
		var look_center := Vector3(0.0, fy + 1.4, 0.0)
		if arrival_eye.distance_to(look_center) < 1.5:
			look_center = Vector3(0.0, fy + 1.4, -6.0)
		await _snap(floor_dir.path_join("eye_arrival.png"), arrival_eye, look_center)

		# 2. Opposite-corner wide eye-height overview (inset inside tower columns for clear sightline)
		var opp_x := -11.5 if sp.x >= 0.0 else 11.5
		var opp_z := 5.6 if sp.z <= 0.0 else -5.6
		await _snap(floor_dir.path_join("eye_overview.png"), Vector3(opp_x, fy + 2.35, opp_z), Vector3(0.0, fy + 1.3, 0.0))

		# 3. Dump every exhibit and prop: words, controls, coordinates, script path
		var rows: Array = []
		var prefix := "%d/" % idx
		for art_row in fdata.get("artifacts", []):
			var aid := str(art_row.get("id", ""))
			var key := prefix + aid
			var mount: Node3D = game.building.content.exhibits.get(key) as Node3D
			var entry := {
				"id": aid,
				"kind": "artifact",
				"artifact": str(art_row.get("artifact", "")),
				"position": art_row.get("position", []),
				"spawned": is_instance_valid(mount),
				"script": _script_path(mount),
				"words": _words(mount),
				"controls": _controls(mount, fy),
			}
			rows.append(entry)

		for prop_row in fdata.get("props", []):
			var pid := str(prop_row.get("id", ""))
			var key := prefix + pid
			var mount: Node3D = game.building.content.props.get(key) as Node3D
			var entry := {
				"id": pid,
				"kind": "prop",
				"artifact": str(prop_row.get("kind", "")),
				"position": prop_row.get("position", []),
				"spawned": is_instance_valid(mount),
				"script": _script_path(mount),
				"words": _words(mount),
				"controls": _controls(mount, fy),
			}
			if is_instance_valid(mount) and mount.has_node("Prefab"):
				var pref := mount.get_node("Prefab")
				if pref.get("mains_online") != null:
					entry["mains_online"] = bool(pref.mains_online)
					entry["has_broken_mains"] = pref.has_node("BrokenMainsSupply")
			rows.append(entry)

		var payload := {
			"floor": idx,
			"map": map_name,
			"title": str(fdata.get("title", map_name)),
			"floor_y": snappedf(fy, 0.01),
			"spawn_xz": [snappedf(sp.x, 0.01), snappedf(sp.z, 0.01)],
			"photos": ["eye_arrival.png", "eye_overview.png"],
			"rows": rows,
		}
		FileAccess.open(floor_dir.path_join("predraft.json"), FileAccess.WRITE).store_string(JSON.stringify(payload, "\t"))
		print("[dossier] F%03d %s rows=%d words=%d" % [idx, map_name, rows.size(), rows.reduce(func(acc, r): return acc + (r.words as Array).size(), 0)])

	game.queue_free()
	await frames(5)
	quit(0)
