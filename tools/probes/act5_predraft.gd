extends SceneTree
## Before the Void Book's Act V is written (floors 91 to 116): what the floors print, and what they do when a body
## uses them. Every run lists the words each work on the floor shows (Label3D, by row id) and the controls a work
## offers, and tries whatever care infrastructure the floor holds: a column's plate (live or without mains, with the
## heights of a cut cable) and a cell. Then, by map, the mechanic a chapter leans on (see the match in run()).
##
##   python tools/run_floor_probe.py <Map> act5_predraft.gd predraft.json <folder> --no-opening --opera-quiet
##
## The companion survey gives the photo and row-coordinate manifest on every floor:
##   python tools/run_floor_probe.py <Map> look_at_rows.gd look.json <different-folder> --no-opening --opera-quiet --rows=<hero-row-ids>
## Keep the general camera survey and the action receipt in separate output directories.
##
## Independent evidence modes in a private game profile:
##   --witness: drive selected Hero controls and save witness.json plus close-ups.
##   --charge-route: use --headless --fixed-fps 60 --void-start-floor=91 for one continuous
##   body and battery, writing battery-route.json. The per-floor column and cell tests
##   explicitly preset charge for calibration. Their figures belong only to that survey.
## Pass the mode and --out=<absolute-folder> after Godot's -- separator. For --witness
## supply --void-start-floor=<floor> and a rendered Vulkan viewport. Use void_native_slot.

var folder := "res://ada_run/act5_predraft"
var eye: Camera3D
var content: Node3D
var floor_y := 0.0
var game: Node
var index := 0
var result := {}


func _initialize() -> void:
	run.call_deferred()


func _picture(file: String) -> void:
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder.path_join(file))


func _look(from: Vector3, at: Vector3) -> void:
	eye.global_position = from
	eye.look_at(at, Vector3.UP)


func _wait(seconds: float) -> void:
	for i in int(seconds * 60.0): await physics_frame


func _mount(id: String) -> Node3D:
	var key := "%d/%s" % [index, id]
	if game.building.content.exhibits.has(key): return game.building.content.exhibits[key] as Node3D
	return game.building.content.props.get(key) as Node3D


## The node under a row that answers to a method: the mount, its Artifact child, or something deeper.
func _with(id: String, method: String) -> Node:
	var mount := _mount(id)
	if not is_instance_valid(mount): return null
	if mount.has_method(method): return mount
	for n in mount.find_children("*", "", true, false):
		if n.has_method(method): return n
	return null


func _at(n: Node3D) -> Array:
	var p := content.to_local(n.global_position)
	return [snappedf(p.x, 0.01), snappedf(n.global_position.y - floor_y, 0.01), snappedf(p.z, 0.01)]


func _on_floor(p: Vector3) -> Array:
	var q := content.to_local(p)
	return [snappedf(q.x, 0.01), snappedf(p.y - floor_y, 0.01), snappedf(q.z, 0.01)]


func _note(check: String, ok: bool, detail = null) -> void:
	(result.checks as Array).append({"check": check, "ok": ok, "detail": detail})


func _charge() -> float:
	return snappedf(float(game.health.get_charge()), 0.01)


func _words(node: Node, limit := 40) -> Array:
	var out: Array = []
	if not is_instance_valid(node): return out
	for l in node.find_children("*", "Label3D", true, false):
		var label := l as Label3D
		var text := label.text.strip_edges()
		if text == "" or not label.is_visible_in_tree(): continue
		text = text.replace("\n", " / ")
		if text.length() > 260: text = text.substr(0, 260) + "…"
		if not out.has(text): out.append(text)
		if out.size() >= limit: break
	return out


func _controls(node: Node) -> Array:
	var out: Array = []
	if not is_instance_valid(node): return out
	for n in node.find_children("*", "", true, false):
		if n is Control or not n.has_signal("pressed"): continue
		var caption := str(n.get("label")) if n.get("label") != null else ""
		out.append({"name": str(n.name), "label": caption, "at": _at(n as Node3D) if n is Node3D else []})
	return out


func _press(node: Node, key: String) -> bool:
	for n in node.find_children("*", "", true, false):
		if n is Control or not n.has_signal("pressed"): continue
		var caption := str(n.get("label")) if n.get("label") != null else ""
		if str(n.name) == key or caption == key:
			n.emit_signal("pressed")
			return true
	return false


func _stand_body(at_global: Vector3, settle := 1.2) -> void:
	var body := game.body as CharacterBody3D
	body.velocity = Vector3.ZERO
	body.global_position = at_global
	await _wait(settle)


func _free_eye(yes: bool) -> void:
	game.body.set_physics_process(not yes); game.body.set_process(not yes)


## Let the body stand with no input for a while: how far it was carried and what that cost.
func _carried(seconds: float) -> Dictionary:
	var body := game.body as CharacterBody3D
	var start := body.global_position
	var last := start
	var path := 0.0
	var top := start.y
	var before := _charge()
	for i in int(seconds * 60.0):
		await physics_frame
		var here := body.global_position
		path += Vector2(here.x - last.x, here.z - last.z).length()
		top = maxf(top, here.y)
		last = here
	return {"seconds": seconds, "from": _on_floor(start), "to": _on_floor(last), "path_m": snappedf(path, 0.01),
		"net_m": snappedf(Vector2(last.x - start.x, last.z - start.z).length(), 0.01), "rose_m": snappedf(top - start.y, 0.01),
		"charge_before": before, "charge_after": _charge(), "on_floor": body.is_on_floor(), "checkpoint": int(game.checkpoint)}


func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): folder = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(folder)
	load("res://commons/void/room_source.gd").use_main_tower = true
	game = load("res://commons/void/void.tscn").instantiate()
	if "--charge-route" in OS.get_cmdline_user_args():
		game.tree_entered.connect(func(): current_scene = game, CONNECT_ONE_SHOT)
	root.add_child(game); current_scene = game
	if game.body.get("scripted_input") != null:
		game.body.scripted_input = true; game.body.set_process_unhandled_input(false)
	game.scene_loaded(); game.scene_visible()
	if "--charge-route" in OS.get_cmdline_user_args():
		await _continuous_route()
		return
	if "--witness" in OS.get_cmdline_user_args():
		await _witness_floor()
		return
	index = int(game.checkpoint)
	result = {"floor": index, "map": str(game.building.content.data.floors[index].map), "checks": [], "passed": false}
	for i in 900: await physics_frame
	eye = root.get_camera_3d()
	var arrival := eye.global_position
	content = game.building.content.roots[index] as Node3D
	var ground := eye.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(arrival, arrival + Vector3.DOWN * 4.0, 1))
	floor_y = float(ground.position.y) if not ground.is_empty() else arrival.y - 1.6
	result["arrival"] = _on_floor(arrival)
	result["charge_at_start"] = _charge()
	var words := {}
	var controls := {}
	var stands: Array = []
	var cells: Array = []
	for shelf in [game.building.content.exhibits, game.building.content.props]:
		for key in shelf:
			if not str(key).begins_with("%d/" % index): continue
			var id := str(key).get_slice("/", 1)
			var node := shelf[key] as Node
			var shown := _words(node)
			if not shown.is_empty(): words[id] = shown
			var offered := _controls(node)
			if not offered.is_empty(): controls[id] = offered.slice(0, 14)
			if _with(id, "on_plate") != null: stands.append(id)
			elif _with(id, "collect") != null and _with(id, "collect").get("battery_boost") != null: cells.append(id)
	result["words"] = words
	result["controls"] = controls
	await _mechanics(str(result.map))
	for id in cells:
		result["cell_" + id] = await _take_cell(id, 60.0)
		_note("cell %s gives what it prints" % id, float(result["cell_" + id].get("charge_after", 0)) > float(result["cell_" + id].get("charge_before", 0)), result["cell_" + id])
	for id in stands: await _column(id)
	if (result.checks as Array).is_empty(): _note("the floor's words were read", not words.is_empty(), words.size())
	var ok := true
	for c in result.checks:
		if not c.ok: ok = false
	result.passed = ok
	var file := FileAccess.open(folder.path_join("predraft.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()
	print("ACT5_PREDRAFT floor %d %s passed=%s checks=%d" % [index, str(result.map), str(ok), (result.checks as Array).size()])
	quit(0 if ok else 1)


## A charging column, live or without mains: what its plate, screen and bars do under the game's own body.
func _column(id: String) -> void:
	var stand = _with(id, "on_plate")
	var out := {"at": _at(stand), "mains_online": bool(stand.mains_online), "intact_supply": (stand as Node).get_node_or_null("HardwareSupply") != null}
	var broken := (stand as Node).get_node_or_null("BrokenMainsSupply")
	if broken != null:
		var parts := {}
		for c in broken.get_children():
			var m := c as MeshInstance3D
			var half := (m.mesh as BoxMesh).size.y * 0.5
			parts[str(m.name)] = [snappedf(m.global_position.y - half - floor_y, 0.01), snappedf(m.global_position.y + half - floor_y, 0.01)]
		out["cut_cable_heights_m"] = parts
	game.health.set_charge(66.0, "probe")
	out["screen_off_the_plate"] = str(stand._displayed).replace("
", " / ")
	var rest_y := float(stand.plate_deck.position.y)
	await _stand_body(stand.to_global(Vector3(0, 0.12, 0.76)), 0.6)
	var seen: Array = []
	var seconds := 0.0
	while seconds < 6.0:
		var shown := str(stand._displayed).replace("
", " / ")
		if seen.is_empty() or str(seen[-1][1]) != shown: seen.append([snappedf(seconds, 0.1), shown])
		if shown.contains("FULL"): break
		await _wait(0.25); seconds += 0.25
	var lit := 0
	for bar in stand.charge_bars:
		if ((bar as MeshInstance3D).material_override as StandardMaterial3D).emission_enabled: lit += 1
	out["on_the_plate"] = {"screens": seen.slice(0, 3) + seen.slice(-2), "seconds": snappedf(seconds, 0.1), "bars_lit": lit, "charge_from_66": _charge(),
		"deck_rest_mm": snappedf(rest_y * 1000.0, 0.1), "deck_pressed_mm": snappedf(float(stand.plate_deck.position.y) * 1000.0, 0.1)}
	_free_eye(true)
	var head: Vector3 = stand.to_global(Vector3(0, 0, 0.76)); head.y = floor_y + 1.6
	_look(head, stand.to_global(Vector3(0, 1.25, 0.17)))
	await _picture("column_%s_on_the_plate.png" % id)
	var side: Vector3 = stand.to_global(Vector3(1.0, 0, 2.7)); side.y = floor_y + 1.6
	_look(side, stand.to_global(Vector3(0, 3.0, 0)))
	await _picture("column_%s_cable.png" % id)
	_free_eye(false)
	await _stand_body(stand.to_global(Vector3(0, 0.12, 2.4)), 0.8)
	out["deck_after_stepping_off_mm"] = snappedf(float(stand.plate_deck.position.y) * 1000.0, 0.1)
	result["column_" + id] = out
	if bool(stand.mains_online): _note("the live column %s fills the charge" % id, _charge() >= 99.9 or float(out.on_the_plate.charge_from_66) >= 99.9, out)
	else: _note("the column %s without mains gives nothing and says so" % id, is_equal_approx(float(out.on_the_plate.charge_from_66), 66.0) and str(stand._displayed).contains("NO MAINS"), out)


## The mechanic a chapter leans on, floor by floor. Added as the chapters were planned.
func _mechanics(map: String) -> void:
	if "--rail1" in OS.get_cmdline_user_args():
		await _rail1(map)
		var receipt := FileAccess.open(folder.path_join("predraft.json"), FileAccess.WRITE)
		receipt.store_string(JSON.stringify(result, "  "))
		receipt.close()
		return
	match map:
		"Random_Game":
			await _stone_watch()
			await _shaft_drop()
		"Random_Noise_Types", "Noise_One", "CA_AgentsCircuits":
			await _shaft_drop()
		"Shader_09_FBM":
			await _basin_walk()
		"CA_ExpandingSpace":
			await _bridge_stay()
		"Shader_11_QueerRubber":
			await _tunnel_walk()
		"CA_ElementaryRules":
			await _pressed_words("f2_structure_growth_6_6", ["Btn_0", "Btn_1", "Btn_2", "Btn_3", "Btn_4"], 0.8)
		"CA_BeyondBinary":
			await _pressed_words("f1_game_of_life_petri_6_4", ["Btn_0", "Btn_1", "Btn_2", "Btn_3", "Btn_4", "Btn_5", "Btn_6", "Btn_7"], 0.8)
		_:
			return
	# These runs move the body off its floor: keep what was found even if a later step of the survey stops.
	var file := FileAccess.open(folder.path_join("predraft.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()


## Rail 1 (Round 6): walk-off drops on the centred-shaft floors and footing on the side slabs.
func _rail1(map: String) -> void:
	match map:
		"Random_Game":
			await _drop_in("shaft_b_drop", 10.0)
			await _ledge_drop()
		"Random_Noise_Types", "Noise_One":
			await _drop_in("shaft_b_drop", 10.0)
		"Noise_Voxel", "CA_SoftRules":
			await _drop_in("shaft_a_drop", -10.0)
			await _drop_in("shaft_b_drop", 10.0)
		"Noise_Cellular", "Noise_Box":
			await _footing([["north slab, towards the far room", 0.0, -7.4, 0.0, -11.0], ["north slab, west of the far room", -7.2, -6.2, -7.2, -12.0],
				["north slab, east of the far room", 7.2, -6.2, 7.2, -12.0]])
			await _stand_on([["inside the far room", 0.0, -13.3], ["north slab, west end", -7.2, -12.0], ["north slab, east end", 7.2, -12.0]])
		"Shader_05_Patterns":
			await _footing([["pattern passage", -12.9, -7.4, -12.9, -11.2], ["great wave", 0.3, -7.4, 0.3, -15.4], ["pattern garden", 13.5, -7.4, 13.5, -11.6],
				["pattern garden, along the north slab from the great wave", 2.5, -12.5, 11.0, -12.5]])
			await _stand_on([["in front of the pattern garden", 13.5, -11.4], ["inside the pattern passage", -12.9, -12.9]])
		"Shader_11_QueerRubber":
			await _footing([["west slab, mouth of HOLO", -18.5, 8.4, -21.6, 8.4], ["west slab, inside HOLO", -21.6, 8.4, -28.4, 8.4], ["east slab, mouth of LATEX", 18.5, 8.4, 21.6, 8.4]])
		"Shader_12_PinkExtravaganza":
			await _footing([["composition stage", 0.0, -7.4, 0.0, -10.2], ["plural body", 15.3, -7.4, 15.3, -11.6],
				["plural body, along the north slab from the stage", 3.5, -12.6, 13.2, -12.6], ["plural body, lane at z -10.0", 9.0, -10.0, 14.6, -10.0],
				["plural body, lane at z -15.6", 9.0, -15.6, 14.6, -15.6], ["plural body, lane at z -18.0", 9.0, -18.0, 15.3, -18.0],
				["plural body, from the north", 15.3, -18.0, 15.3, -15.4], ["plural body, from the east", 20.0, -13.9, 17.0, -13.9],
				["plural body, north from the slab at x 11.0", 11.0, -6.6, 11.0, -11.6], ["plural body, north from the slab at x 12.5", 12.5, -6.6, 12.5, -11.6],
				["plural body, north from the slab at x 17.0", 17.0, -6.6, 17.0, -11.6], ["plural body, north from the slab at x 19.0", 19.0, -6.6, 19.0, -11.6]])
			await _stand_on([["in front of the plural body", 15.3, -11.6], ["beside the plural body", 12.8, -13.9]])


## A body set down over a shaft at the corner where the floor below would keep its boards, left alone for six seconds.
func _drop_in(key: String, shaft_x: float) -> void:
	var z := 1.9 if (index + 1) % 2 == 1 else -1.9
	var charge_was := _charge()
	game.health.set_charge(90.0, "probe")
	await _stand_body(Vector3(shaft_x + 2.2, floor_y + 0.5, z), 0.0)
	var lowest := 0.0
	var trace: Array = []
	for i in 24:
		await _wait(0.25)
		var y: float = (game.body as Node3D).global_position.y - floor_y
		lowest = minf(lowest, y)
		if i % 4 == 3: trace.append([snappedf((i + 1) * 0.25, 0.01), snappedf(y, 0.01), snappedf(_charge(), 0.01), int(game.checkpoint)])
	result[key] = {"entered_at": [shaft_x + 2.2, z], "charge_set": 90.0, "seconds_y_charge_floor": trace, "lowest_y": snappedf(lowest, 0.01),
		"ends_on_floor": int(game.checkpoint), "grounded": (game.body as CharacterBody3D).is_on_floor(), "under_feet": _under_feet(0.6),
		"charge_after": snappedf(_charge(), 0.01), "last_cause": str(game.health.get("last_cause"))}
	_note("%s: the body reaches the floor below with its charge whole" % key, int(game.checkpoint) == index + 1 and _charge() >= 89.9, result[key])
	game.health.set_charge(charge_was, "probe")
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.5)
	await _wait(1.0)


## Off the south edge above the next floor's concrete ledge (commons/void/cliff_landings.gd), on foot.
func _ledge_drop() -> void:
	var spec: Dictionary = game.building.spec
	var ledge: Dictionary = preload("res://commons/void/cliff_landings.gd").landing(spec, index + 1)
	var edge := float(ledge.side) * float(spec.depth) / 2.0
	var x := float(ledge.x)
	game.health.set_charge(90.0, "probe")
	await _stand_body(Vector3(x, floor_y + 0.3, edge - float(ledge.side) * 1.2), 0.6)
	var before := _charge()
	var walk := await _walk_to(Vector3(x, floor_y, edge + float(ledge.side) * 1.9), 6.0)
	await _wait(1.5)
	var y: float = (game.body as Node3D).global_position.y - floor_y
	result["ledge_drop"] = {"ledge_x": x, "side": float(ledge.side), "walk": walk, "y_after": snappedf(y, 0.01), "ends_on_floor": int(game.checkpoint),
		"grounded": (game.body as CharacterBody3D).is_on_floor(), "under_feet": _under_feet(0.6), "charge_before": snappedf(before, 0.01), "charge_after": snappedf(_charge(), 0.01)}
	_note("the south ledge takes a walker to the floor below", int(game.checkpoint) == index + 1 and (game.body as CharacterBody3D).is_on_floor(), result["ledge_drop"])


## Walk from the slab onto a side slab and say what was underfoot at the start, halfway and at the end.
func _footing(walks: Array) -> void:
	var found: Array = []
	for w in walks:
		var from := Vector3(float(w[1]), floor_y + 0.3, float(w[2]))
		var to := Vector3(float(w[3]), floor_y, float(w[4]))
		await _stand_body(from, 0.6)
		var start := _under_feet()
		var half := await _walk_to(from.lerp(to, 0.5), 6.0)
		var mid := _under_feet()
		var mid_y: float = (game.body as Node3D).global_position.y - floor_y
		var rest := await _walk_to(to, 6.0)
		await _wait(0.4)
		var end_y: float = (game.body as Node3D).global_position.y - floor_y
		var row := {"walk": str(w[0]), "from": [w[1], w[2]], "to": [w[3], w[4]], "reached": rest.to, "y_halfway": snappedf(mid_y, 0.01), "y_at_end": snappedf(end_y, 0.01),
			"grounded": (game.body as CharacterBody3D).is_on_floor(), "under_feet_start": start, "under_feet_halfway": mid, "under_feet_end": _under_feet(),
			"metres": snappedf(float(half.path_m) + float(rest.path_m), 0.01)}
		var ahead := (to - from).normalized()
		var chest: Vector3 = (game.body as Node3D).global_position + Vector3.UP * 1.0
		var wall := (game.body as CharacterBody3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(chest, chest + ahead * 1.5, 1))
		row["ahead_within_1_5_m"] = str((wall.collider as Node).get_path()) if not wall.is_empty() and wall.collider != null else ""
		var shin: Vector3 = (game.body as Node3D).global_position + Vector3.UP * 0.25
		var kerb := (game.body as CharacterBody3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(shin, shin + ahead * 1.5, 1))
		row["ahead_at_shin_height"] = str((kerb.collider as Node).get_path()) if not kerb.is_empty() and kerb.collider != null else ""
		found.append(row)
		_note("footing: %s" % str(w[0]), (game.body as CharacterBody3D).is_on_floor() and absf(end_y) < 0.25 and absf(mid_y) < 0.25, row)
	result["footing"] = found
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.5)


## Set the body down at a place and say whether the floor there bears it.
func _stand_on(places: Array) -> void:
	var found: Array = []
	for p in places:
		await _stand_body(Vector3(float(p[1]), floor_y + 0.6, float(p[2])), 1.2)
		var y: float = (game.body as Node3D).global_position.y - floor_y
		var row := {"place": str(p[0]), "at": [p[1], p[2]], "y": snappedf(y, 0.01), "grounded": (game.body as CharacterBody3D).is_on_floor(),
			"under_feet": _under_feet(), "floor_now": int(game.checkpoint)}
		found.append(row)
		_note("stands: %s" % str(p[0]), (game.body as CharacterBody3D).is_on_floor() and y > -0.3 and int(game.checkpoint) == index, row)
		if int(game.checkpoint) != index: break
	result["stands"] = found
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.5)


## What is under a standing body: the collider's path and how far below the feet it lies.
func _under_feet(reach := 1.5) -> Dictionary:
	var body := game.body as CharacterBody3D
	var hit := body.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 0.3, body.global_position + Vector3.DOWN * reach, 1))
	if hit.is_empty() or hit.collider == null: return {"collider": "", "below_m": -1.0}
	return {"collider": str((hit.collider as Node).get_path()), "below_m": snappedf(body.global_position.y - float(hit.position.y), 0.01)}


## Shaft A at the corner where the floor below keeps its two boards (architecture.gd _build_corner_pad): what a body
## that steps in there meets. The charge is set to 90 for the test and put back after it.
func _shaft_drop() -> void:
	var z := 1.9 if (index + 1) % 2 == 1 else -1.9
	var charge_was := _charge()
	game.health.set_charge(90.0, "probe")
	await _stand_body(Vector3(-7.8, floor_y + 0.5, z), 0.0)
	var lowest := 0.0
	var trace: Array = []
	for i in 24:
		await _wait(0.25)
		var y: float = (game.body as Node3D).global_position.y - floor_y
		lowest = minf(lowest, y)
		if i % 4 == 3: trace.append([snappedf((i + 1) * 0.25, 0.01), snappedf(y, 0.01), snappedf(_charge(), 0.01), int(game.checkpoint)])
	result["shaft_drop"] = {"entered_at": [-7.8, z], "charge_set": 90.0, "seconds_y_charge_floor": trace, "lowest_y": snappedf(lowest, 0.01),
		"ends_on_floor": int(game.checkpoint), "grounded": (game.body as CharacterBody3D).is_on_floor(), "under_feet": _under_feet(0.6),
		"charge_after": snappedf(_charge(), 0.01), "last_cause": str(game.health.get("last_cause"))}
	var cross = _with("shaft-a-stone-cross", "score")
	if cross != null: result["shaft_drop"]["stone_cross_score"] = cross.score()
	_note("a body stepping into shaft A at the pad corner reaches the floor below", int(game.checkpoint) == index + 1, result["shaft_drop"])
	game.health.set_charge(charge_was, "probe")
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.5)


## The stone cross over shaft A: the outer stone of the south arm followed through its four states, with the times.
func _stone_watch() -> void:
	var cross = _with("shaft-a-stone-cross", "arm")
	if cross == null: _note("the stone cross stands", false); return
	var names := ["STANDS", "LEAVES", "DOWN", "RETURNS"]
	var south: Array = cross.arm("south")
	var first: int = int(south[0])
	var log: Array = []
	var last_state := -1
	var ring_was := false
	var t := 0.0
	while t < 36.0:
		await physics_frame
		t += 1.0 / 60.0
		var s: int = int(cross._state[first])
		var ring: bool = (cross._rings[first] as Node3D).visible
		if s != last_state:
			log.append([snappedf(t, 0.01), names[s]]); last_state = s
		if ring != ring_was:
			log.append([snappedf(t, 0.01), "ring on" if ring else "ring off"]); ring_was = ring
	var standing := 0
	for i in 12:
		if int(cross._state[i]) == 0: standing += 1
	result["stone_watch"] = {"stone": first, "arm": south, "log": log, "standing_of_12_at_end": standing,
		"stone_now_at": _at(cross._stones[first]), "score": cross.score(), "board": _words(_mount("shaft-a-stone-cross"), 6)}


## The water basin: walk from the south rim to the middle and see what bears the body.
func _basin_walk() -> void:
	var basin := _mount("f2_basin_water_12_4")
	if basin == null: _note("the basin stands", false); return
	var mid: Vector3 = basin.global_position
	await _stand_body(Vector3(mid.x, floor_y + 0.3, mid.z + 5.2), 0.8)
	var rim_y: float = (game.body as Node3D).global_position.y - floor_y
	var rim := _under_feet()
	var walk := await _walk_to(Vector3(mid.x, floor_y, mid.z), 8.0)
	await _wait(0.6)
	result["basin_walk"] = {"basin_at": _on_floor(mid), "rim_y": snappedf(rim_y, 0.01), "under_feet_at_the_rim": rim, "walk": walk,
		"y_in_the_middle": snappedf((game.body as Node3D).global_position.y - floor_y, 0.01),
		"grounded": (game.body as CharacterBody3D).is_on_floor(), "under_feet_in_the_middle": _under_feet()}
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.5)


## A wardrobe tunnel: walk the body in from the mouth and see whether the skin's floor bears it.
func _tunnel_walk() -> void:
	var tunnel := _mount("wardrobe-tunnel-latex")
	if tunnel == null: _note("the latex tunnel stands", false); return
	var mouth: Vector3 = tunnel.to_global(Vector3(0, 0.3, 1.2))
	var deep: Vector3 = tunnel.to_global(Vector3(0, 0.0, -6.2))
	await _stand_body(mouth, 0.8)
	var out_y: float = (game.body as Node3D).global_position.y - floor_y
	var before := _under_feet()
	var walk := await _walk_to(deep, 8.0)
	await _wait(0.5)
	result["tunnel_walk"] = {"mouth": _on_floor(mouth), "deep": _on_floor(deep), "y_outside": snappedf(out_y, 0.01), "under_feet_outside": before,
		"walk": walk, "y_inside": snappedf((game.body as Node3D).global_position.y - floor_y, 0.01),
		"grounded": (game.body as CharacterBody3D).is_on_floor(), "under_feet_inside": _under_feet(), "words": _words(tunnel, 6)}
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.5)


## The wearing bridge with a body standing on one square while the desk lets ticks through: does the square give way,
## and does it come back when the body has left?
func _bridge_stay() -> void:
	var study = _with("f2_decaying_bridge_7_4", "full_reset")
	if study == null: _note("the wearing bridge stands", false); return
	var bridge: Node3D = study.get_parent()
	study.full_reset()
	var square: Vector3 = bridge.to_global(bridge.cell_position(Vector2i(2, 6)))
	await _stand_body(square + Vector3.UP * 0.17, 0.6)
	var y0: float = (game.body as Node3D).global_position.y - floor_y
	var log: Array = []
	for i in 40:
		study.step_once()
		await _wait(0.12)
		if i % 4 == 3 or i < 2:
			log.append({"ticks": i + 1, "health": snappedf(float(study.readback().health), 0.001),
				"y": snappedf((game.body as Node3D).global_position.y - floor_y, 0.01), "grounded": (game.body as CharacterBody3D).is_on_floor(),
				"reading": str(study.reading.text).replace("\n", " / ")})
	var y1: float = (game.body as Node3D).global_position.y - floor_y
	var under := _under_feet()
	await _stand_body(bridge.to_global(Vector3(-2.0, 0.3, 7.0)), 0.4)
	var back: Array = []
	for i in 40:
		study.step_once()
		if i % 8 == 7: back.append({"ticks": i + 1, "health": snappedf(float(study.readback().health), 0.001), "reading": str(study.reading.text).replace("\n", " / ")})
	result["bridge_stay"] = {"square": "W (2,6)", "y_at_start": snappedf(y0, 0.01), "while_standing": log, "y_at_end": snappedf(y1, 0.01),
		"under_feet_at_end": under, "after_leaving": back}
	_note("a square stood on long enough stops bearing", y1 < y0 - 0.3, result["bridge_stay"])
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.5)


func _walk_to(target: Vector3, seconds := 14.0) -> Dictionary:
	var body := game.body as CharacterBody3D
	var start := body.global_position
	var last := start
	var before := _charge()
	var path := 0.0
	var ticks := 0
	while ticks < int(seconds * 60.0):
		var flat := Vector3(target.x - body.global_position.x, 0, target.z - body.global_position.z)
		if flat.length() < 0.25 or body.global_position.y < floor_y - 2.0: break
		body.rotation.y = atan2(-flat.x, -flat.z)
		body.set("drive", Vector2(0, -1))
		await physics_frame
		path += Vector2(body.global_position.x - last.x, body.global_position.z - last.z).length()
		last = body.global_position
		ticks += 1
	body.set("drive", Vector2.ZERO)
	return {"from": _on_floor(start), "to": _on_floor(last), "path_m": snappedf(path, 0.01), "seconds": snappedf(ticks / 60.0, 0.1),
		"charge_before": before, "charge_after": _charge(), "checkpoint": int(game.checkpoint)}


## Press a row's controls in order (by node name or label) and read what the row prints after each wait.
func _pressed_words(id: String, keys: Array, wait_s: float) -> void:
	var node := _mount(id)
	if node == null: _note("row %s stands on the floor" % id, false); return
	var log: Array = result.get("pressed_" + id, [])
	for key in keys:
		var did := _press(node, str(key))
		await _wait(wait_s)
		log.append({"pressed": str(key), "found": did, "words": _words(node, 14)})
	result["pressed_" + id] = log


func _later_words(id: String, wait_s: float) -> void:
	var node := _mount(id)
	if node == null: return
	await _wait(wait_s)
	result["later_" + id] = _words(node, 8)


func _take_cell(id: String, set_to: float) -> Dictionary:
	var cell = _with(id, "collect")
	if cell == null: return {"found": false}
	var words_before := _words(_mount(id))
	game.health.set_charge(set_to, "probe")
	var before := _charge()
	var took: bool = cell.collect()
	await _wait(0.5)
	return {"found": true, "took": took, "charge_before": before, "charge_after": _charge(), "words_before": words_before, "words_after": _words(_mount(id)), "at": _at(cell)}


func _witness_floor() -> void:
	for i in 30:
		await process_frame
	index = int(game.checkpoint)
	content = game.building.content.roots[index]
	floor_y = float(game.building.spec.levels[index])
	eye = game.camera
	result = {
		"floor": index,
		"map": game.building.content.data.floors[index].map,
		"checks": [],
		"photos": {},
		"engine": Engine.get_version_info().string
	}
	game.notice_time = 0
	game.status.hide()
	match index:
		91:
			await witness_doors()
		93, 94, 95, 102:
			await witness_early()
		92:
			await witness_weather()
		103, 104, 112, 114:
			await witness_receivers()
		105:
			await witness_parlour()
		106:
			await witness_dead_stand()
		107:
			await witness_plural()
		108:
			await witness_field()
		109, 110, 111:
			await witness_rows()
		113:
			await witness_bridge()
		115:
			await witness_termite()
		116:
			await witness_difference()
	result.passed = result.checks.size() > 0 and result.checks.all(func(v): return v.ok)
	var file := FileAccess.open(folder.path_join("witness.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()
	print("R6 witnessed ", index, " ", result.passed)
	quit(0 if result.passed else 1)


func witness_photo(key: String, work: Node3D, entrance: Vector3, toward: Vector3) -> void:
	var camera := Camera3D.new()
	game.add_child(camera)
	var point := work.to_global(entrance)
	point.y = floor_y + 1.65
	camera.global_position = point
	var target := work.to_global(toward)
	camera.look_at(target)
	camera.current = true
	result.photos[key] = {"eye_local": _on_floor(point), "target_local": _on_floor(target)}
	await _picture(key + ".png")
	camera.queue_free()
	eye.current = true
	await process_frame


func witness_doors() -> void:
	var rooms = _with("f5_door_timing_trials_9_38", "get_state")
	var station = _with("f5_waiting_profile_9_61", "next_profile")
	if rooms == null or station == null:
		_note("door trials and waiting plate loaded", false)
		return
	var record: Array = []
	for trial in rooms.trials:
		trial.replay()
		var before: Dictionary = trial.get_state()
		var picked: bool = trial.choose(0)
		await _wait(0.7)
		record.append(
			{"before": before, "after": trial.get_state(), "chose_left": picked, "caption": trial.status.text}
		)
	result.door_trials = record
	_note("all three initial left choices accepted", record.all(func(v): return v.chose_left))
	await witness_photo("drawn-after", rooms.trials[1], Vector3(0, 0, -5.1), Vector3(0, 1.7, -1.3))
	await witness_photo("shown-first", rooms.trials[0], Vector3(-0.65, 0, -5.5), Vector3(0, 2.0, -2.15))
	await witness_photo("three-entries", rooms.trials[1], Vector3(0, 0, -8.0), Vector3(0, 1.55, -1.7))
	station.replay()
	await _wait(1.3)
	result.wait = {"count": station.waits.size(), "caption": station.plate.text}
	await witness_photo("waiting-console", station, Vector3(-0.15, 0, -3.6), Vector3(0, 1.3, -0.2))


func witness_weather() -> void:
	var station = _with("weather", "vary_carry")
	if station == null:
		_note("related weather present", false)
		return
	station.replay()
	station.step()
	await _wait(0.9)
	var old: Dictionary = station.get_state()
	station.vary_carry()
	station.step()
	await _wait(0.9)
	result.weather = {"before": old, "after": station.get_state(), "readout": _words(station)}
	_note("shared draw station reports state", old.has("seed"))
	await witness_photo("three-records", station, Vector3(0, 0, -3.6), Vector3(0, 1.2, 0.2))


func witness_receivers() -> void:
	match index:
		103:
			var wall = _with("f1_shader_shaping_wall_20_11", "set_radius")
			if wall == null:
				_note("mask wall present", false)
				return
			wall.act("RESET")
			var support: Transform3D = wall.display.global_transform
			var old: float = wall.radius
			wall.set_radius(.44)
			wall.act("EDGE")
			result.mask = {
				"initial_radius": old,
				"radius": wall.radius,
				"label": wall.value_label.text,
				"edge": wall.mode_label.text,
				"rule": wall.code_label.text
			}
			_note(
				"the radius and edge changed on a fixed wall",
				wall.radius > old and wall.soft and wall.display.global_transform == support
			)
		104:
			var chair = _with("f2_shader_pattern_passage_27_7", "set_control")
			if chair == null:
				_note("pattern chair present", false)
				return
			var before: String = chair.chair_label.text
			chair.act("ATTACH")
			result.chair = {"before": before, "after": chair.chair_label.text, "readout": chair.readout.text}
			_note("switching the pattern's coordinates changes the chair reading", before != chair.chair_label.text)
		112:
			var dish = _with("f1_game_of_life_petri_6_4", "choose_blinker")
			if dish == null:
				_note("held address dish present", false)
				return
			dish.choose_blinker()
			var records: Array = []
			for generation in 3:
				if generation > 0:
					dish.step_once()
				var state: Dictionary = dish.readback()
				records.append(
					{
						"generation": state.generation,
						"population": state.population,
						"arrangement": hash(state.cells),
						"changes": state.changed,
						"lamps": state.receivers,
						"reading": dish.reading.text
					}
				)
			result.blinker = records
			_note(
				"a blinker revisits a pattern in two steps while keeping three living addresses",
				(
					records[0].arrangement == records[2].arrangement
					and records[0].arrangement != records[1].arrangement
					and records.all(func(s): return s.population == 3)
				)
			)
		114:
			var study = _with("f3_rd_artifact_8_5", "inject_at")
			if study == null:
				_note("matched exchange plate present", false)
				return
			study.reset()
			var label: Label3D = study.find_child("SeedCrossingWords", true, false)
			if label == null:
				_note("walk-in matched seed installed", false)
				return
			var start: Dictionary = study.readback()
			await _stand_body(label.global_position + Vector3.UP * .1, .6)
			var stepped: Dictionary = study.readback()
			for i in 10:
				study.step_once()
			var ten: Dictionary = study.readback()
			result.matched_seed = {
				"plate": label.text, "before": start, "stood": stepped, "after_ten": ten, "words": study.reading.text
			}
			_note(
				"one visitor seeds both fields before their exchange choices diverge",
				(
					start.injections == 0
					and stepped.injections == 1
					and stepped.ticks == 0
					and ten.ticks == 10
					and ten.v_a != ten.v_b
				)
			)


func witness_parlour() -> void:
	var shop = _with("f1_shader_material_parlour_24_8", "act")
	if shop == null:
		_note("parlour present", false)
		return
	var fixed: Array = []
	for receiver in shop.receivers:
		fixed.append([receiver.get_instance_id(), receiver.mesh.get_rid(), receiver.global_transform])
	var modes: Array = []
	for mode in ["STUDY", "VELVET", "OIL"]:
		shop.act(mode)
		modes.append({"mode": mode, "readout": shop.readout.text, "rim": shop.rim_note.text})
		await witness_photo(mode.to_lower(), shop, Vector3(0.8, 0, 4.3), Vector3(0.25, 1.2, -1.5))
	var same := true
	for i in fixed.size():
		var r = shop.receivers[i]
		same = same and fixed[i] == [r.get_instance_id(), r.mesh.get_rid(), r.global_transform]
	result.parlour = {"modes": modes, "fixed_receivers": fixed.size(), "same_meshes_and_transforms": same}
	_note("changing skins leaves existing receiver geometry fixed", same and fixed.size() > 0)
	var skins: Array = []
	for row in game.building.content.data.floors[index].artifacts:
		if row.artifact == "wardrobe_tunnel":
			var bay = _with(row.id, "worn_hue")
			if bay != null:
				skins.append({"id": row.id, "words": _words(bay), "inside": str(bay.inside())})
	result.skin_bays = skins
	_note("fourteen individual skin bays", skins.size() == 14)


func witness_dead_stand() -> void:
	var stand = _with("f106-dead-charger", "on_plate")
	if stand == null:
		_note("dead stand present", false)
		return
	var loose := stand.get_node_or_null("BrokenMainsSupply") as Node3D
	result.dead = {"face": stand._face(), "loose_wire_nodes": []}
	if loose:
		for part in loose.get_children():
			result.dead.loose_wire_nodes.append(str(part.name))
	_note("cut supply and NO MAINS visible", loose != null and str(stand._face()).contains("NO MAINS"))
	await witness_photo("severed-cable", stand, Vector3(1.6, 0, 2.9), Vector3(0, 2.0, 0))


func witness_plural() -> void:
	var group = _mount("f3_reference_plural_body_10_26")
	var pose = _with("f3_reference_plural_body_10_26", "set_amount")
	if group == null or pose == null:
		_note("reference body present", false)
		return
	var initial: Dictionary = pose.evidence.duplicate(true)
	result.plural = {"before": initial, "words": _words(group)}
	await witness_photo("shared-trunk", pose, Vector3(1.1, 0, 5.9), Vector3(0, 2.35, 0))
	_note(
		"observed sculpture reports three heads and six limbs",
		initial.get("heads", 0) == 3 and initial.get("limbs", 0) == 6,
		initial
	)


func witness_field() -> void:
	var chamber = _with("f4_shader_state_chamber_12_12", "mark_world")
	if chamber == null:
		_note("state chamber present", false)
		return
	chamber.act("CLEAR")
	for i in 6:
		await process_frame
	var clear_hash = hash(chamber.field.state_texture.get_image().get_data())
	chamber.mark_world(chamber.touch.to_global(Vector3(0.6, 0.6, 0.03)))
	for i in 12:
		await process_frame
	var mark_hash = hash(chamber.field.state_texture.get_image().get_data())
	chamber.act("INK")
	for i in 4:
		await process_frame
	var ink_hash = hash(chamber.field.state_texture.get_image().get_data())
	chamber.act("STEP")
	for i in 12:
		await process_frame
	var step_hash = hash(chamber.field.state_texture.get_image().get_data())
	result.field = {
		"clear": clear_hash,
		"mark": mark_hash,
		"new_ink": ink_hash,
		"one_step": step_hash,
		"display": chamber.readout.text
	}
	_note(
		"mark → change ink → step distinguishes pigment from stored field",
		clear_hash != mark_hash and mark_hash == ink_hash and step_hash != ink_hash,
		result.field
	)
	await witness_photo("held-one-step", chamber, Vector3(0.8, 0, 2.55), Vector3(0.2, 2.5, -3.95))


func witness_bridge() -> void:
	var study = _with("f2_decaying_bridge_7_4", "full_reset")
	if study == null:
		_note("proximity bridge present", false)
		return
	var bridge: Node3D = study.get_parent()
	study.full_reset()
	var initial = study.reading.text
	var tracked = bridge.to_global(bridge.cell_position(Vector2i(2, 6)))
	await _stand_body(tracked + Vector3.UP * 0.17, 0.5)
	var near_body := _on_floor(game.body.global_position)
	for i in 8:
		study.step_once()
	var near = study.reading.text
	var a = float(study.readback().health)
	await _stand_body(bridge.to_global(Vector3(-2.0, 0.3, 7.0)), 0.4)
	for i in 8:
		study.step_once()
	result.bridge = {
		"initial": initial,
		"near": near,
		"near_body": near_body,
		"after_moving_away": study.reading.text,
		"far_body": _on_floor(game.body.global_position)
	}
	_note(
		"occupied sample loses health and recovers after visitor moves away",
		a < 1.0 and float(study.readback().health) > a,
		result.bridge
	)
	await witness_photo("witness-square", bridge, Vector3(-0.6, 0, 0.2), Vector3(1.1, 0.5, 4.3))


func witness_rows() -> void:
	match index:
		109:
			var board = _with("f1_ca_rule_explorer_10_5", "neighbourhood_readback")
			if board == null:
				_note("rule explorer present", false)
				return
			if board.auto_run:
				board.toggle_pause()
			var before: Dictionary = board.neighbourhood_readback()
			board.step()
			var after: Dictionary = board.neighbourhood_readback()
			result.row_prediction = {"before": before, "after": after, "caption": board._rule_label.text}
			_note(
				"three neighbours predict the observed centre one step later",
				int(before.next) == int(after.inputs[1]) and int(after.generation) == int(before.generation) + 1
			)
		110:
			var slices: Array = []
			for id in ["ca-neighbour-slice-0", "ca-neighbour-slice-1", "ca-neighbour-slice-2"]:
				var slice = _with(id, "readback")
				if slice != null:
					slices.append({"slice": slice.readback(), "caption": slice.caption.text})
			result.slices = slices
			_note(
				"three depth readings of the same generation",
				(
					slices.size() == 3
					and slices.all(
						func(s): return s.slice.states.size() == 9 and s.slice.generation == slices[0].slice.generation
					)
				),
				slices
			)
		111:
			var history = _with("f1_ca_bridge_6_5", "previous_row")
			if history == null:
				_note("bridge controls present", false)
				return
			history.replay()
			for i in 4:
				history.step_once()
			var at_four: Dictionary = history.readback()
			history.previous_row()
			var at_three: Dictionary = history.readback()
			result.bridge_history = {"before": at_four, "after": at_three, "caption": history.reading.text}
			_note(
				"gold selects previous generation while actual deck retains all five rows",
				(
					at_four.history == at_three.history
					and at_four.occupied == at_three.occupied
					and at_three.generation == 4
					and at_three.selected == 3
				)
			)
			await witness_photo("row-three-kept", history, Vector3(-2, 0, -0.5), Vector3(0, 0, 2))


func witness_termite() -> void:
	var termites = _with("termite-stack", "press_plate")
	if termites == null:
		_note("termite worker present", false)
		return
	termites.press_plate(1)
	var before: Dictionary = termites.state()
	await _wait(0.45)
	var after: Dictionary = termites.state()
	result.termite = {"before": before, "after": after, "words": _words(termites)}
	_note(
		"worker adds material under one instruction",
		int(after.step) > int(before.step) and before.rule == after.rule,
		result.termite
	)
	await witness_photo("worker", termites, Vector3(0, 0, 3.8), Vector3(0, 0.35, 0))


func witness_difference() -> void:
	var bench = _with("f5_self_organization_ca_9_5", "operate")
	if bench == null:
		_note("paired difference bench present", false)
		return
	bench.operate(2)
	if not bench.model.changed:
		bench.operate(3)
	if not bench.model.integer_storage:
		bench.operate(9)
	for storage in ["integer", "fractional"]:
		if storage == "fractional":
			bench.operate(9)
		var records: Array = []
		for step in range(11):
			if step in [0, 1, 3, 10]:
				records.append(
					{
						"step": step,
						"text": bench.reading.text,
						"slice": bench.slice_label.text,
						"different": bench.readback().different
					}
				)
				if step == 3 or step == 10:
					await witness_photo(
						"%s-reading-%02d" % [storage, step], bench, Vector3(-4.8, 0, -3.05), bench.reading.position
					)
			if step < 10:
				bench.operate(0)
		result["difference" if storage == "integer" else "fractional_difference"] = records
		_note(
			"%s comparison held and read at four named ticks" % storage,
			records.size() == 4 and bench.model.tick == 10 and records[0].different == 1,
			records
		)
		await witness_photo(
			"pair-at-ten" if storage == "integer" else "fractional-at-ten",
			bench,
			Vector3(0, 0, 3.3),
			Vector3(0, 2.0, 0)
		)


func early_button(work: Node, num: int) -> bool:
	var cap := work.find_child("Btn_%d" % num, true, false)
	if cap == null:
		return false
	var area := cap.get_node_or_null("InteractableAreaButton")
	if area == null or not area.has_signal("button_pressed"):
		return false
	area.emit_signal("button_pressed", area)
	await process_frame
	return true


func witness_early() -> void:
	match index:
		93:
			var trio = _with("columns", "trio_state")
			if trio == null:
				_note("three clocks on the native bench", false)
				return
			var stopped: bool = await early_button(trio, 0)
			var held: Dictionary = trio.trio_state()
			await _wait(0.6)
			var again: Dictionary = trio.trio_state()
			var named: bool = await early_button(trio, 1)
			var stripped: bool = await early_button(trio, 3)
			var last: Dictionary = trio.trio_state()
			var stable: bool = held.columns.size() == 3 and last.columns.size() == 3
			for j in mini(held.columns.size(), last.columns.size()):
				stable = stable and held.columns[j].aabb == last.columns[j].aabb
			result.trio = {"before": held, "held": again.time, "after": last, "printed": _words(trio)}
			_note(
				"freeze holds the clock while reveal names all three and removing marble leaves the column dimensions",
				(
					stopped
					and named
					and stripped
					and held.frozen
					and held.time == again.time
					and last.revealed
					and not last.marble
					and stable
				)
			)
			await witness_photo("without-the-veins", trio, Vector3(0, 0, 5.8), Vector3(0, 1.65, 0))
		94:
			var pair = _with("f1_noisetorus_5_4", "pair_state")
			if pair == null:
				_note("two rings on the bench", false)
				return
			var stopped: bool = await early_button(pair, 0)
			var before: Dictionary = pair.pair_state()
			for sample_index in 5:
				if before.value < 0:
					break
				await early_button(pair, 1)
				before = pair.pair_state()
			var first_words: Array = _words(pair)
			var changed: bool = await early_button(pair, 4)
			var after: Dictionary = pair.pair_state()
			result.rings = {"before": before, "after": after, "from_sign": first_words, "to_sign": _words(pair)}
			_note(
				"remapping a held sample changes its colour while preserving the other ring's relief",
				(
					stopped
					and changed
					and before.frozen
					and before.time == after.time
					and before.sample_at == after.sample_at
					and before.value == after.value
					and before.relief == after.relief
					and before.colour != after.colour
				)
			)
			await witness_photo("same-sample", pair, Vector3(0, 0, 3.3), Vector3(0, 1.4, 0))
		95:
			var platform = _with("layer-floor", "press_plate")
			if platform == null:
				_note("threshold plates beside the shaft", false)
				return
			await _wait(1.1)
			var plate: Vector3
			var located := false
			for l in platform.find_children("*", "Label3D", true, false):
				if l.text == "MOVE\nTHE LINE":
					plate = l.global_position
					located = true
			if not located:
				_note("MOVE THE LINE plate present", false)
				return
			var old = {
				"occupied": platform.cells().size(),
				"line": platform.line,
				"layer": platform.layer,
				"seed": platform.seed_value,
				"print": platform._board.text
			}
			await _stand_body(plate + Vector3.UP * .08, 1.4)
			var latest = {
				"occupied": platform.cells().size(),
				"line": platform.line,
				"layer": platform.layer,
				"seed": platform.seed_value,
				"print": platform._board.text
			}
			result.tiles = {
				"before": old,
				"after": latest,
				"body_on_floor": game.body.is_on_floor(),
				"coupled_to_bench": platform.following()
			}
			_note(
				"the body triggers a real change in the layer count without changing its seed or layer",
				(
					game.body.is_on_floor()
					and platform.following()
					and old.line != latest.line
					and old.occupied != latest.occupied
					and old.layer == latest.layer
					and old.seed == latest.seed
				)
			)
			await witness_photo("the-line-moved", platform, Vector3(-4.2, 0, 1.8), Vector3(0, 0, 0))
		102:
			var decks = _with("noise_lab_path", "sample_height")
			if decks == null:
				_note("paired paths present", false)
				return
			var frozen_seed: int = decks.seed_value
			var walk: Array = []
			for lane in 2:
				var x: float = decks.CENTRES[lane]
				await _stand_body(decks.to_global(Vector3(x, .55, 0)), .9)
				var origin: Vector3 = game.body.global_position
				var under: Dictionary = game.body.get_world_3d().direct_space_state.intersect_ray(
					PhysicsRayQueryParameters3D.create(origin + Vector3.UP * .06, origin + Vector3.DOWN * .28, 1)
				)
				var collider: Node = under.get("collider")
				var before: int = decks.seed_value
				var pressed: bool = await early_button(decks, 0)
				walk.append(
					{
						"lane": lane,
						"player_standing": game.body.is_on_floor(),
						"feet": _on_floor(origin),
						"seed_before": before,
						"seed_after": decks.seed_value,
						"word": decks.status.text,
						"pressed": pressed,
						"support": str(collider.get_path()) if collider else ""
					}
				)
			result.path = walk
			var both_decks := walk.size() == 2
			for lane_result in walk:
				both_decks = both_decks and lane_result.pressed and lane_result.player_standing
				both_decks = both_decks and lane_result.seed_after == frozen_seed
				both_decks = both_decks and lane_result.word.contains("Step off") and not lane_result.support.is_empty()
			_note("both deck collisions held a body, and changing their field required stepping off", both_decks)
			await witness_photo("step-off-first", decks, Vector3(0, 0, 5.3), Vector3(0, .9, 0))


## A separate, one-body route. Start on F091 with --charge-route and --fixed-fps 60.
## Find paths on the actual collision geometry; drive the production walker without relocating it.
## Floor changes use the tower's alternating exterior concrete landings.
const ROUTE_CARE := {
	94: "f94-pill-battery",
	98: "f98-charging-stand",
	103: "f103-power-cell",
	106: "f106-dead-charger",
	110: "f110-pill-battery",
	114: "f114-charging-stand"
}
# An exact slab seam is an open edge for a vertical ray. Sample just inside the
# cell instead; the capsule can walk across that same pair of touching slabs.
const ROUTE_GRID_OFFSET := Vector2(.08, .08)
var route_record := {"floors": [], "care": [], "passed": false}
var route_missed := 0


func route_xz(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


func route_pos(p: Vector3) -> Array:
	return [snappedf(p.x, .001), snappedf(p.y, .001), snappedf(p.z, .001)]


func route_save() -> void:
	var file := FileAccess.open(folder.path_join("battery-route.json"), FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(route_record, "\t"))
		file.close()


func route_state() -> Dictionary:
	return {
		"feet": route_pos(game.body.global_position),
		"charge": _charge(),
		"metres": snappedf(float(game.health.metres_travelled), .001),
		"signal_totals": (route_record.get("gains_by_cause", {}) as Dictionary).duplicate(),
		"checkpoint": int(game.checkpoint),
		"grounded": bool(game.body.is_on_floor())
	}


func route_changed(_value: float, delta: float) -> void:
	var cause := str(game.health.last_cause)
	var d: Dictionary = route_record.gains_by_cause
	d[cause] = float(d.get(cause, 0.0)) + delta
	if cause == "fell past a floor":
		route_missed += 1


func route_stop(reason: String) -> void:
	route_record["error"] = reason
	route_record["end"] = route_state()
	route_save()
	printerr("ACT5_CHARGE_ROUTE: ", reason, " ", route_record.end)
	quit(1)


func route_grid(y: float) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-42, -20, 85, 47)
	grid.cell_size = Vector2(.5, .5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var space: PhysicsDirectSpaceState3D = game.body.get_world_3d().direct_space_state
	var capsule := CapsuleShape3D.new()
	capsule.radius = .27
	capsule.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = capsule
	query.collision_mask = 1
	var ray := PhysicsRayQueryParameters3D.new()
	ray.collision_mask = 1
	for iz in range(grid.region.position.y, grid.region.end.y):
		for ix in range(grid.region.position.x, grid.region.end.x):
			var foot := Vector3(ix * .5 + ROUTE_GRID_OFFSET.x, y, iz * .5 + ROUTE_GRID_OFFSET.y)
			ray.from = foot + Vector3.UP * .45
			ray.to = foot + Vector3.DOWN * .22
			var support := space.intersect_ray(ray)
			var free := not support.is_empty()
			if free:
				free = support.normal.y > .78 and support.position.y < y + .28
			if free:
				query.transform = Transform3D(Basis(), support.position + Vector3.UP * .93)
				free = space.intersect_shape(query, 1).is_empty()
			grid.set_point_solid(Vector2i(ix, iz), not free)
	var rows := PackedStringArray()
	for iz in range(grid.region.position.y, grid.region.end.y):
		var row := ""
		for ix in range(grid.region.position.x, grid.region.end.x):
			row += "#" if grid.is_point_solid(Vector2i(ix, iz)) else "."
		rows.append("%5.1f " % (iz * .5) + row)
	FileAccess.open(folder.path_join("nav-%03d.txt" % index), FileAccess.WRITE).store_string("\n".join(rows))
	return grid


func route_nearest(grid: AStarGrid2D, point: Vector2, radius: float) -> Vector2i:
	var mid := Vector2i(((point - ROUTE_GRID_OFFSET) * 2.0).round())
	var best := Vector2i(999, 999)
	var limit := radius
	for iz in range(mid.y - ceili(radius * 2), mid.y + ceili(radius * 2) + 1):
		for ix in range(mid.x - ceili(radius * 2), mid.x + ceili(radius * 2) + 1):
			var cell := Vector2i(ix, iz)
			var distance := (Vector2(cell) * .5 + ROUTE_GRID_OFFSET).distance_to(point)
			if distance <= limit and grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):
				best = cell
				limit = distance
	return best


func route_steer(target: Vector2) -> float:
	var delta := target - route_xz(game.body.global_position)
	game.body.rotation.y = 0.0
	game.body.drive = delta.normalized() if delta.length() > .10 else Vector2.ZERO
	return delta.length()


func route_direct(target: Vector2, n: int) -> bool:
	var y := float(game.building.spec.levels[n])
	var last := route_xz(game.body.global_position)
	var blocked := 0
	for tick in 450:
		if route_steer(target) < .16:
			game.body.drive = Vector2.ZERO
			return true
		await physics_frame
		if game.body.global_position.y < y - .45 or game.checkpoint != n:
			break
		var now := route_xz(game.body.global_position)
		blocked = blocked + 1 if now.distance_to(last) < .005 else 0
		if blocked == 6 and game.body.is_on_floor():
			game.body.jump_queued = true
		if blocked > 40:
			break
		last = now
	game.body.drive = Vector2.ZERO
	return false


func route_walk(grid: AStarGrid2D, target: Vector2, n: int) -> bool:
	var start := route_nearest(grid, route_xz(game.body.global_position), 1.8)
	var finish := route_nearest(grid, target, .78)
	if not grid.is_in_boundsv(start) or not grid.is_in_boundsv(finish):
		print("ACT5_ROUTE_NAV no grid cell ", start, " ", finish, " for ", target)
		return false
	var y := float(game.building.spec.levels[n])
	var path := grid.get_id_path(start, finish)
	if path.is_empty():
		print("ACT5_ROUTE_NAV no connected path ", start, " ", finish)
		var here := route_xz(game.body.global_position)
		# The cliff and the slab may meet at a small rise. Try the real body
		# on the seam before concluding that it cannot be crossed.
		if here.y > 9.0 and target.y < 9.0:
			if not await route_direct(Vector2(here.x, 8.35), n):
				return false
			start = route_nearest(grid, route_xz(game.body.global_position), 1.0)
			if grid.is_in_boundsv(start):
				path = grid.get_id_path(start, finish)
		if path.is_empty():
			return await route_direct(target, n)
	var waypoints: Array[Vector2] = []
	# Collinear cells need only one steering point. Every change of direction is retained.
	for i in range(1, path.size()):
		if i == path.size() - 1 or path[i + 1] - path[i] != path[i] - path[i - 1]:
			waypoints.append(Vector2(path[i]) * .5 + ROUTE_GRID_OFFSET)
	waypoints.append(target)
	for at in waypoints:
		var last: Vector2 = route_xz(game.body.global_position)
		var blocked := 0
		for tick in 700:
			if route_steer(at) < .15:
				break
			await physics_frame
			var here := route_xz(game.body.global_position)
			blocked = blocked + 1 if last.distance_to(here) < .004 else 0
			last = here
			if blocked > 14 or absf(game.body.global_position.y - y) > 1.3 or tick == 699:
				print("ACT5_ROUTE_NAV waypoint blocked ", at, " from ", here, " y=", game.body.global_position.y - y)
				game.body.drive = Vector2.ZERO
				return false
	game.body.drive = Vector2.ZERO
	return true


func route_snap_movement() -> void:
	# A brief idle lets normal friction stop the body. No velocity override.
	game.body.drive = Vector2.ZERO
	for tick in 50:
		await physics_frame


func route_use_care(n: int, grid: AStarGrid2D) -> bool:
	var id: String = ROUTE_CARE[n]
	var station = _with(id, "on_plate")
	var cell = _with(id, "collect") if station == null else null
	if not is_instance_valid(station) and not is_instance_valid(cell):
		return false
	var node: Node3D = station if is_instance_valid(station) else cell
	var out: Dictionary = {"floor": n, "id": id, "at": route_pos(node.global_position), "approach": route_state()}
	route_record.care.append(out)
	var front := Vector3(0, 0, 0.76) if station else Vector3(0, 0, 1.05)
	if not await route_walk(grid, route_xz(node.to_global(front)), n):
		out["failure"] = "approach blocked"
		return false
	if cell != null:
		await route_snap_movement()
		var target := cell.get_node("CellPointerTarget") as StaticBody3D
		var eye_at: Vector3 = game.body.camera.global_position
		game.body.camera.look_at(target.global_position)
		var ray := PhysicsRayQueryParameters3D.create(eye_at, target.global_position, 1 | (1 << 20))
		var hit: Dictionary = game.body.get_world_3d().direct_space_state.intersect_ray(ray)
		out["before"] = route_state()
		out["printed"] = str(cell._sub_label.text)
		out["range_m"] = snappedf(eye_at.distance_to(target.global_position), .001)
		if hit.get("collider") != target or out.range_m > 2.0:
			out["failure"] = "the body lacks a clear short pointer ray"
			return false
		target.pointer_event(
			XRToolsPointerEvent.new(
				XRToolsPointerEvent.Type.PRESSED, game.body.desktop_pointer, target, hit.position, hit.position
			)
		)
		out["after"] = route_state()
		out["taken"] = bool(cell.taken)
		out["nominal"] = float(cell.battery_boost)
		out["word_after"] = str(cell._sub_label.text)
		game.body.camera.rotation = Vector3.ZERO
		return cell.taken and absf(float(out.after.charge) - minf(100, float(out.before.charge) + out.nominal)) < .02
	# Time the occupied plate and record the live display as it changes. Approach
	# may itself have already caused a charging tick; its measured delta is kept above.
	out["before"] = route_state()
	out["live"] = bool(station.mains_online)
	out["cable"] = (
		"intact"
		if station.has_node("HardwareSupply")
		else ("cut" if station.has_node("BrokenMainsSupply") else "unidentified")
	)
	var displays: Array = []
	for tick in 720:
		# Keep within the real pressure surface using ordinary walking input.
		route_steer(route_xz(node.to_global(front)))
		await physics_frame
		var shown := str(station._displayed)
		if displays.is_empty() or displays.back().word != shown:
			displays.append({"tick": tick, "word": shown, "charge": _charge()})
		if (
			tick > 45
			and station.plate_active
			and (shown.contains("FULL") if station.mains_online else shown.contains("NO MAINS"))
		):
			break
	game.body.drive = Vector2.ZERO
	out["screens"] = displays
	out["after"] = route_state()
	out["depressed"] = bool(station.plate_active)
	if station.mains_online:
		return station.plate_active and station._displayed.contains("FULL") and _charge() >= 99.99
	var stationary := _charge()
	await route_snap_movement()
	out["rest_start"] = route_state()
	for tick in 90:
		await physics_frame
	out["rest_end"] = route_state()
	return (
		station.plate_active
		and str(station._displayed).contains("NO MAINS")
		and absf(float(out.rest_start.charge) - _charge()) < .01
		and stationary > 0
	)


func route_descend(n: int, grid: AStarGrid2D, entry: Dictionary) -> bool:
	var spec: Dictionary = game.building.spec
	var ledge: Dictionary = preload("res://commons/void/cliff_landings.gd").landing(spec, n + 1)
	var edge := float(ledge.side) * float(spec.depth) / 2
	var x := float(ledge.x)
	var fy := float(spec.levels[n])
	var below := float(spec.levels[n + 1])
	var ready := false
	for dx: float in [0., -1., 1., -1.65, 1.65]:
		if await route_walk(grid, Vector2(float(ledge.x) + dx, edge - float(ledge.side) * .65), n):
			x = float(ledge.x) + dx
			ready = true
			break
	if not ready:
		entry["failure"] = "path to exterior departure blocked"
		return false
	entry["departure"] = route_state()
	var aim := Vector2(x, edge + float(ledge.side) * 1.65)
	var fell := false
	var landed := false
	var biggest_tick := 0.0
	var previous: Vector3 = game.body.global_position
	for tick in 300:
		route_steer(aim)
		await physics_frame
		var here: Vector3 = game.body.global_position
		biggest_tick = maxf(biggest_tick, here.distance_to(previous))
		previous = here
		fell = fell or (not game.body.is_on_floor() and here.y < fy - .4)
		if fell and game.body.is_on_floor() and absf(here.y - below) < .18 and game.checkpoint == n + 1:
			landed = true
			break
	game.body.drive = Vector2.ZERO
	var hit: Dictionary = game.body.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(previous + Vector3.UP * .15, previous + Vector3.DOWN * .35, 1)
	)
	var collider: Node = hit.get("collider")
	entry["landing"] = route_state()
	entry["landing_collider"] = str(collider.get_path()) if collider != null else ""
	entry["largest_tick_displacement_m"] = snappedf(biggest_tick, .001)
	return landed and biggest_tick < .6 and collider != null and route_missed == 0


func _continuous_route() -> void:
	if game.checkpoint != 91:
		route_stop("Start this route on F091.")
		return
	# The menu's saved F091 start is inside a raised study. This route starts at
	# an actual entrance from the floor above, just as all later floors will.
	var spec: Dictionary = game.building.spec
	var entrance: Dictionary = preload("res://commons/void/cliff_landings.gd").landing(spec, 91)
	game.place_player(
		Vector3(entrance.x, float(spec.levels[91]) + .08, float(entrance.side) * (float(spec.depth) / 2 + 1.5))
	)
	game.body.drive = Vector2.ZERO
	for tick in 120:
		await physics_frame
	if not game.body.is_on_floor() or game.health.suspended:
		route_stop("The desktop walker must be grounded with its normal charge active.")
		return
	game.health.set_charge(98, "carried from chapter 39")
	route_record["start"] = route_state()
	route_record["engine"] = Engine.get_version_info().string
	route_record["method"] = "One production desktop walker, staged once on the exterior concrete landing at F091. Single initial charge setting. Real XZ movement, floor transitions, pointer pickups and pressure plates. All reported path lengths come from the body's own charge meter."
	route_record["gains_by_cause"] = {}
	game.health.changed.connect(route_changed)
	for n in range(91, 117):
		index = n
		if game.checkpoint != n:
			route_stop("Checkpoint discontinuity before F%d" % n)
			return
		var entry := {"floor": n, "map": str(game.building.content.data.floors[n].map), "arrive": route_state()}
		route_record.floors.append(entry)
		print("ACT5_CHARGE_ENTER F", n, " ", _charge())
		route_save()
		if n == 116:
			entry["finish"] = route_state()
			break
		var grid := route_grid(float(game.building.spec.levels[n]))
		if n in ROUTE_CARE and not await route_use_care(n, grid):
			route_stop("Did not use the installed Care equipment on F%d" % n)
			return
		if not await route_descend(n, grid, entry):
			route_stop("Could not walk directly onto the next storey's concrete landing from F%d" % n)
			return
		# Native streaming retains sleeping floors for revisits. The route is strictly
		# one-way; discard only cold content that has already been witnessed.
		if n >= 93:
			game.floor_stream.release_camera_floor(n - 2)
	route_record["end"] = route_state()
	# The meter emits no signal for the last tiny step as the body comes to rest.
	# Its odometer includes these steps. Use it for travel, keeping the event totals as evidence.
	var gain := (
		(float(route_record.start.metres) - float(route_record.end.metres)) * float(game.health.CHARGE_PER_METRE)
	)
	for key in route_record.gains_by_cause:
		if key != "movement":
			gain += float(route_record.gains_by_cause[key])
	route_record["unexplained_charge_difference"] = snappedf(_charge() - 98.0 - gain, .001)
	route_record.passed = (
		route_record.floors.size() == 26
		and route_record.care.size() == 6
		and route_missed == 0
		and absf(route_record.unexplained_charge_difference) < .02
	)
	route_save()
	print("ACT5_CHARGE_END ", route_record.passed, " ", route_record.end)
	quit(0 if route_record.passed else 1)
