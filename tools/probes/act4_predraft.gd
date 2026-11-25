extends SceneTree
## Before the Void Book's Act IV is written (floors 65 to 90): what the floors print, and what they do when a body
## uses them. Every run lists the words each work on the floor shows (Label3D, by row id) and the controls a work
## offers, and tries whatever care infrastructure the floor holds: a column's plate (live or without mains, with the
## heights of a cut cable) and a cell. Then, by map, the mechanic a chapter leans on (see the match in run()).
##
##   python tools/run_floor_probe.py <Map> act4_predraft.gd predraft.json <folder> --no-opening --opera-quiet

var folder := "res://ada_run/act4_predraft"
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
	root.add_child(game); current_scene = game
	if game.body.get("scripted_input") != null:
		game.body.scripted_input = true; game.body.set_process_unhandled_input(false)
	game.scene_loaded(); game.scene_visible()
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
	print("ACT4_PREDRAFT floor %d %s passed=%s checks=%d" % [index, str(result.map), str(ok), (result.checks as Array).size()])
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
	match map:
		"WaveFunctions_Pendulum": await _later_words("f1_foucault_pendulum_15_6", 25.0)
		"WaveFunctions_AirMusic": await _bar()
		"Wavefunctions_Sky_Stairs": await _glass()
		"WaveFunctions_Synthesis_Lab": await _pressed_words("synth-patch-spider", ["Btn_0"], 16.0)
		"Random_Definition":
			await _pressed_words("seed", ["Btn_0"], 3.0)
			await _pressed_words("seed", ["Btn_2"], 3.0)
			await _pressed_words("crank", ["Btn_0", "Btn_0", "Btn_0"], 3.5)
		"Random_Entropy": await _pressed_words("f1_entropy_jar_12_8", ["Btn_0", "Btn_0", "Btn_0"], 2.5)
		"Random_Remove": await _owned_floor()
		"Random_Gaussian": await _pressed_words("galton-row-comparison", ["Start"], 30.0)
		"Randomness_Examples_of_Randomness":
			await _pressed_words("f2_monte_carlo_dartboard_4_12", ["FILL"], 6.0)
			await _pressed_words("f2_monte_carlo_dartboard_4_12", ["NEXT SEED", "FILL"], 6.0)
		"Random_Pheromone": await _two_records()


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


func _bar() -> void:
	var bars = _with("f1_resonating_metallophone_5_6", "strike_bar")
	if bars == null: _note("the metallophone stands on the floor", false); return
	var node := _mount("f1_resonating_metallophone_5_6")
	var heard: Array = [["before", _words(node, 3)]]
	bars.strike_bar(0, 1.0)
	await _wait(0.4); heard.append(["0.4 s after one bar", _words(node, 3)])
	await _wait(2.0); heard.append(["2.4 s", _words(node, 3)])
	bars.strike_bar(4, 1.0)
	await _wait(0.4); heard.append(["a second bar", _words(node, 3)])
	await _wait(6.0); heard.append(["6 s after the second", _words(node, 3)])
	result["metallophone"] = heard
	_note("a struck bar changes what the stand prints", str(heard[1][1]) != str(heard[0][1]), heard)


func _glass() -> void:
	var mirror := _mount("sky-stairs-shell-mirror")
	var editor := _mount("sky-stairs-ada-body-editor")
	if mirror == null or editor == null: _note("the glass and the console stand on the floor", false); return
	result["glass_at"] = _at(mirror)
	result["console_at"] = _at(editor)
	var fit := {}
	for key in ["shoulders", "waist", "hips", "step_length", "shell", "finish"]:
		for n in [editor] + editor.find_children("*", "", true, false):
			if n.get(key) != null: fit[key] = str(n.get(key)); break
	result["console_state"] = fit
	result["body_scale_meta"] = game.body.get_meta("ada_body_scale", 1.0)
	# what the glass shows a body that stands before it: taken through the game's own eye
	var front: Vector3 = mirror.to_global(Vector3(0, 0.2, 2.2))
	await _stand_body(front, 0.6)
	var body := game.body as CharacterBody3D
	var flat := mirror.global_position - body.global_position
	body.rotation.y = atan2(-flat.x, -flat.z)
	await _wait(1.0)
	await _picture("glass_from_the_body.png")
	_note("the glass and the console were read without being used", true, fit)


func _owned_floor() -> void:
	# The Void's removal floor (removal_arena_local.gd) is worked from a desk: STEP, RUN / PAUSE, RESET.
	var arena = _with("f1_random_removal_arena_8_17", "step_once")
	if arena == null: _note("the removal floor stands on the floor", false); return
	var node := _mount("f1_random_removal_arena_8_17")
	result["owned_floor_at"] = _at(arena)
	result["owned_floor_tiles"] = [int(arena.columns), int(arena.rows)]
	var order := func(count: int) -> Array:
		var out: Array = []
		for n in count:
			arena.step_once()
			for wait in 40:
				await _wait(0.1)
				if not bool(arena.get_state().busy): break
			out.append([int(arena.get_state().last_removed), str(arena.readout.text).replace("\n", " / ").substr(0, 44)])
		return out
	var first: Array = await order.call(4)
	arena.reset_arena()
	await _wait(1.5)
	var after_reset := str(arena.readout.text).replace("\n", " / ").substr(0, 44)
	var second: Array = await order.call(4)
	result["owned_floor_steps"] = {"first_four": first, "after_reset": after_reset, "the_same_four_again": second}
	_note("RESET replays the seed: the same tiles go in the same order", str(first.map(func(r): return r[0])) == str(second.map(func(r): return r[0])), [first, second])
	# The planks of the floor below lie under the shaft's south-east corner: under tiles 0 and 6 of this floor
	# (the first run of this probe dropped through tile 2, missed them and was set down a floor lower 15 charge short).
	var taken: Array = second.map(func(r): return r[0])
	while not (taken.has(0) or taken.has(6)) and taken.size() < int(arena.columns) * int(arena.rows):
		var more: Array = await order.call(1)
		taken.append(more[0][0])
	result["owned_floor_order_until_a_tile_over_the_planks"] = taken
	# a body that steps onto a place whose tile is gone
	var gone := 0 if taken.has(0) else 6
	var col := arena.colliders[gone] as CollisionShape3D
	var over: Vector3 = col.global_position; over.y = floor_y + 0.4
	result["owned_floor_gone_tile_on_floor"] = _on_floor(col.global_position)
	_free_eye(true)
	var from: Vector3 = arena.to_global(Vector3(0, 0, float(arena.rows) / 2.0 + 2.2)); from.y = floor_y + 1.6
	_look(from, Vector3(arena.global_position.x, floor_y, arena.global_position.z))
	await _picture("owned_floor_four_gone.png")
	_free_eye(false)
	await _stand_body(over, 0.2)
	var fall := await _carried(5.0)
	result["owned_floor_fall"] = {"from": _on_floor(over), "body_after": fall.to, "checkpoint_after": int(game.checkpoint), "charge_before": fall.charge_before, "charge_after": fall.charge_after}
	_note("a body through the tile over the planks lands a floor lower and keeps its charge", int(game.checkpoint) == index + 1 and is_equal_approx(float(fall.charge_after), float(fall.charge_before)), result.owned_floor_fall)


func _two_records() -> void:
	var ground = _with("scent-trail-ground", "write_body")
	if ground == null: _note("the ground of two records lies on the floor", false); return
	result["ground"] = {"at": _at(ground), "width_m": float(ground.width), "depth_m": float(ground.depth), "walkers": int(ground.ants), "reads": str(ground.reads)}
	var near := func(z_local: float) -> Dictionary:
		var count := 0
		for a in ground._ax.size():
			var p: Vector3 = ground._cell_centre(float(ground._ax[a]), float(ground._ay[a]))
			if absf(p.z - z_local) <= 0.35 and absf(p.x) <= 4.0: count += 1
		var scent := 0.0; var wear := 0.0; var cells := 0
		for step in 81:
			var c: Vector2i = ground._cell_at(Vector3(-4.0 + step * 0.1, 0, z_local))
			var i := 4 * (c.y * int(ground._w) + c.x)
			scent += float(ground._scent(i)); wear += float(ground._wear(i)); cells += 1
		return {"walkers_within_35cm": count, "mean_scent": snappedf(scent / cells, 0.001), "mean_wear": snappedf(wear / cells, 0.0001)}
	ground.wipe()   # the WIPE plate: both records cleared, the walkers scattered again
	await _wait(6.0)
	var log: Array = [["before, her line", near.call(0.0)], ["before, a line 3 m south", near.call(3.0)]]
	await _stand_body(ground.to_global(Vector3(-5.2, 0.2, 0.0)), 0.8)
	var walk := await _walk_to(ground.to_global(Vector3(5.2, 0, 0.0)), 8.0)
	log.append(["just walked, her line", near.call(0.0)])
	var off := await _walk_to(ground.to_global(Vector3(7.4, 0, 0.0)), 4.0)
	var waited := 0.0
	for t in [5.0, 10.0, 20.0, 40.0]:
		await _wait(t - waited); waited = t
		log.append(["%d s after stepping off, her line" % int(t), near.call(0.0)])
		log.append(["%d s, the line 3 m south" % int(t), near.call(3.0)])
	result["two_records"] = {"walk": walk, "step_off": off, "log": log}
	_free_eye(true)
	var from: Vector3 = ground.to_global(Vector3(7.0, 0, 3.0)); from.y = floor_y + 1.7
	_look(from, ground.to_global(Vector3(0, 0, 0)))
	await _picture("ground_after_the_walk.png")
	_free_eye(false)
	_note("the walked line holds more wear than the unwalked one", float(log[-2][1].mean_wear) > float(log[-1][1].mean_wear), log.slice(-2))


func _take_cell(id: String, set_to: float) -> Dictionary:
	var cell = _with(id, "collect")
	if cell == null: return {"found": false}
	var words_before := _words(_mount(id))
	game.health.set_charge(set_to, "probe")
	var before := _charge()
	var took: bool = cell.collect()
	await _wait(0.5)
	return {"found": true, "took": took, "charge_before": before, "charge_after": _charge(), "words_before": words_before, "words_after": _words(_mount(id)), "at": _at(cell)}
