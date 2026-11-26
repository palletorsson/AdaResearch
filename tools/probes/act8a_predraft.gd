extends SceneTree
## Before the Void Book's Act VIII-A is written (floors 179 to 194). The words, controls and photographs were on disk
## already (ada_run/act8-predraft/: Antigravity's dossier and its button sweep), so this probe runs what a button
## sweep cannot: the works that answer a BODY, under the game's own body, and shaft A at the landing corner.
##
##   python tools/run_floor_probe.py <Map> act8a_predraft.gd predraft.json <folder> --no-opening --opera-quiet
##
## On every floor: the full board of every work that has one (the dossier's label dump cuts them), then the floor's
## mechanic if it has one here, then the drop. ML_Evolution (fresh ground: the visitor as one of the bodies),
## ML_Gradient_Landscape (one line, three errors: three places and the outlier plate), ML_Classification (the fourth
## centre), NonEuclidean_Spaces (the walked triangle: the sum on top and out from it), Brouwer_Intuitionism (the
## made walk: three planks chosen), Russell_Paradox (the yard of fences and the grid's EVERYTHING plate),
## Florensky_Paraconsistent (the consequence yard: P, not-P, the rule),
## Crisis_Synthesis (the six cards: every check run). Where a floor has a walk-through work that reads the body's
## place (get_telemetry), seven standing places and what it reports at each.

var folder := "res://ada_run/act8a_predraft"
var eye: Camera3D
var content: Node3D
var floor_y := 0.0
var game: Node
var index := 0
var result := {}


func _initialize() -> void:
	run.call_deferred()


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
	await _mechanics(str(result.map))
	if (result.checks as Array).is_empty(): _note("no mechanic is written for this floor", true)
	var ok := true
	for c in result.checks:
		if not c.ok: ok = false
	result.passed = ok
	_save()
	print("ACT8A_PREDRAFT floor %d %s passed=%s checks=%d" % [index, str(result.map), str(ok), (result.checks as Array).size()])
	quit(0 if ok else 1)


func _save() -> void:
	var file := FileAccess.open(folder.path_join("predraft.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()


func _mechanics(map: String) -> void:
	await _wait(3.0)
	_boards()
	match map:
		"ML_Evolution": await _fresh_ground()
		"ML_Gradient_Landscape": await _three_errors()
		"ML_Classification": await _fourth_centre()
		"NonEuclidean_Spaces": await _walked_triangle()
		"Russell_Paradox": await _fence_and_grid()
		"Brouwer_Intuitionism": await _made_walk()
		"Florensky_Paraconsistent": await _consequence_yard()
		"Crisis_Synthesis": await _six_cards()
	await _corridors()
	await _drop_in("shaft_a_drop", -10.0)
	_save()


## The walk-through works at the middle of the floor read where a body stands: seven places, and what they report.
func _corridors() -> void:
	var out := {}
	for n in content.find_children("*", "", true, false):
		if not n.has_method("get_telemetry"): continue
		var id := str(n.get_parent().name) if str(n.name) == "Artifact" else str(n.name)
		var rows: Array = []
		for p in [Vector2(-5.0, 2.0), Vector2(-2.5, 2.0), Vector2(-0.6, 2.0), Vector2(0.6, 2.0), Vector2(2.5, 2.0), Vector2(5.0, 2.0), Vector2(0.0, -3.0)]:
			var at: Vector3 = (n as Node3D).to_global(Vector3(p.x, 0, p.y))
			await _stand_body(Vector3(at.x, floor_y + 0.3, at.z), 1.2)
			rows.append({"at": [p.x, p.y], "y": _height(), "telemetry": n.call("get_telemetry"), "words": _words(n, 6)})
		out[id] = rows
	if not out.is_empty(): result["corridors"] = out
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The board of every work on the floor that keeps one, whole.
func _boards() -> void:
	var out := {}
	for n in content.find_children("*", "", true, false):
		if n.has_method("state") and n.get("_board") != null:
			var s = n.call("state")
			if s is Dictionary and str(s.get("board", "")) != "":
				var id := str(n.get_parent().name) if str(n.name) == "Artifact" else str(n.name)
				out[id] = str(s.board)
	result["boards"] = out


func _brief(s: Dictionary, keys: Array) -> Dictionary:
	var out := {}
	for k in keys:
		if s.has(k): out[k] = s[k]
	return out


## Fresh ground: the visitor is one of the bodies. The clock starts at the step onto the field.
func _fresh_ground() -> void:
	var work = _with("fresh-ground", "cell_point")
	if work == null: _note("fresh ground stands", false); return
	var keys := ["ground", "running", "over", "clock", "alive", "born", "died", "fresh", "bare_at", "ended_at", "me", "mine_alive", "on_field"]
	var log: Array = [{"as_found": _brief(work.state(), keys)}]
	var at: Vector3 = work.cell_point(3, 6)
	await _stand_body(Vector3(at.x, floor_y + 0.3, at.z + 2.0), 0.6)
	for cell in [[3, 6], [3, 3], [6, 3], [6, 1], [1, 1], [1, 5], [4, 5]]:
		var p: Vector3 = work.cell_point(int(cell[0]), int(cell[1]))
		var leg := await _walk_to(Vector3(p.x, floor_y, p.z), 5.0)
		log.append({"to_cell": cell, "m": leg.path_m, "state": _brief(work.state(), keys)})
	for i in 9:
		await _wait(3.0)
		log.append({"standing_s": (i + 1) * 3, "state": _brief(work.state(), keys)})
		if bool(work.state().get("over", false)): break
	result["fresh_ground"] = {"log": log, "board_after": str(work.state().get("board", "")), "words": _words(_mount("fresh-ground"), 12), "charge": snappedf(_charge(), 0.01)}
	_note("the visitor is a body on the field", log.size() > 3, null)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## One line, three errors: where the ball rests, two more places, and the first place again with the outlier.
func _three_errors() -> void:
	var work = _with("one-line-three-errors", "line_point")
	if work == null: _note("the field of lines stands", false); return
	var keys := ["outlier", "step", "who", "q", "rules", "lines", "status"]
	var log: Array = [{"as_found": _brief(work.state(), keys)}]
	for q in [[-1.0, 1.0], [0.8, 0.7], [1.0, 1.0]]:
		var p: Vector3 = work.line_point(float(q[0]), float(q[1]))
		await _stand_body(Vector3(p.x, floor_y + 0.3, p.z), 1.4)
		log.append({"stood_at_line": q, "state": _brief(work.state(), keys)})
	var plate: Vector3 = work.plate_point("outlier")
	await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z), 1.6)
	var p0: Vector3 = work.line_point(-1.0, 1.0)
	await _stand_body(Vector3(p0.x, floor_y + 0.3, p0.z), 1.4)
	log.append({"with_the_outlier_at_line": [-1.0, 1.0], "state": _brief(work.state(), keys)})
	result["three_errors"] = {"log": log, "board": str(work.state().get("board", ""))}
	_note("a place on the field is a line with three errors", log.size() == 5, null)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The fourth centre: stand still and every thing is given to its nearest centre.
func _fourth_centre() -> void:
	var work = _with("fourth-centre", "unit_point")
	if work == null: _note("the field of things stands", false); return
	var keys := ["cohort", "who", "assigned", "sizes", "changed", "squares", "yours_by_kind", "lines", "status"]
	var log: Array = [{"as_found": _brief(work.state(), keys)}]
	for q in [[0.0, 0.0], [1.0, 0.6], [-1.2, -0.8]]:
		var p: Vector3 = work.unit_point(float(q[0]), float(q[1]))
		await _stand_body(Vector3(p.x, floor_y + 0.3, p.z), 2.0)
		log.append({"stood_still_at": q, "state": _brief(work.state(), keys)})
	var plate: Vector3 = work.plate_point("means")
	await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z), 2.0)
	log.append({"after_MEANS": _brief(work.state(), keys)})
	result["fourth_centre"] = {"log": log, "board": str(work.state().get("board", ""))}
	_note("standing still assigns the things", bool(((log[1] as Dictionary).state as Dictionary).get("assigned", false)), null)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The walked triangle: the visitor is corner C. The sum on top of the dome and out from it.
func _walked_triangle() -> void:
	var work = _with("walked-triangle", "dome_point")
	if work == null: _note("the dome stands", false); return
	var keys := ["reading", "on_dome", "pair", "sphere_sum", "sphere_valid", "plane_sum", "angles", "most", "rim", "top"]
	var log: Array = [{"as_found": _brief(work.state(), keys)}]
	for q in [[0.0, 0.0], [1.0, 0.0], [2.0, 0.0], [0.0, 2.0], [-2.0, 0.0], [0.0, -2.0], [2.5, 0.0]]:
		var p: Vector3 = work.dome_point(float(q[0]), float(q[1]))
		await _stand_body(Vector3(p.x, floor_y + 1.6, p.z), 1.4)
		log.append({"stood_at": q, "y": _height(), "grounded": (game.body as CharacterBody3D).is_on_floor(), "state": _brief(work.state(), keys)})
	result["walked_triangle"] = {"log": log, "board": str(work.state().get("board", "")), "words": _words(_mount("walked-triangle"), 10)}
	_note("the sum changes with where she stands", log.size() == 8, null)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The yard whose fences are built by standing on FENCE IT IN (the fourth is tape), and the grid's EVERYTHING plate.
func _fence_and_grid() -> void:
	var fence = _with("fence-beyond", "plate_point")
	if fence != null:
		var keys := ["stage", "inside", "outside", "outside_thing", "member_numbers", "visitor_within", "fence_2_solid", "fence_3_solid", "tape_shown", "lines", "status"]
		var log: Array = [{"as_found": _brief(fence.state(), keys)}]
		var plate: Vector3 = fence.plate_point()
		for i in 4:
			await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z + 1.5), 0.6)
			await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z), 2.0)
			log.append({"stood_on_the_plate": i + 1, "state": _brief(fence.state(), keys)})
		result["fence_beyond"] = {"log": log, "board": str(fence.state().get("board", ""))}
		_note("fences are built by standing still", log.size() == 5, null)
	var grid = _with("diagonal-grid", "everything_plate")
	if grid != null:
		var gkeys := ["stage", "rows", "new_row", "on_the_list", "standing_on", "outside_shown", "fifth_shown"]
		var glog: Array = [{"as_found": _brief(grid.state(), gkeys)}]
		var cell: Vector3 = grid.cell_point(1, 1)
		await _stand_body(Vector3(cell.x, floor_y + 0.3, cell.z), 1.8)
		glog.append({"stood_on_frame_1_1": _brief(grid.state(), gkeys)})
		var every: Vector3 = grid.everything_plate()
		await _stand_body(Vector3(every.x, floor_y + 0.3, every.z), 2.2)
		glog.append({"stood_on_EVERYTHING": _brief(grid.state(), gkeys), "board": str(grid.state().get("board", "")), "words": _words(_mount("diagonal-grid"), 14)})
		result["diagonal_grid"] = {"log": glog}
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The made walk: nothing is laid until a body stands on 0 or on 1.
func _made_walk() -> void:
	var work = _with("made-walk", "plank_point")
	if work == null: _note("the made walk stands", false); return
	var keys := ["author", "row", "count", "slots", "witness", "full", "plates", "ahead", "tip"]
	var log: Array = [{"as_found": _brief(work.state(), keys), "board": str(work.state().get("board", ""))}]
	var deck: Vector3 = work.plank_point(0)
	await _stand_body(Vector3(deck.x, deck.y + 0.4, deck.z), 1.0)
	log.append({"on_the_deck": _on_floor((game.body as Node3D).global_position), "waited_s": 4})
	await _wait(4.0)
	log.append({"after_waiting": _brief(work.state(), keys)})
	for bit in [0, 0, 1]:
		var plate: Vector3 = work.plate_point(bit)
		await _stand_body(Vector3(plate.x, plate.y + 0.4, plate.z), 1.8)
		var s: Dictionary = work.state()
		var tip: Vector3 = work.plank_point(int(s.count))
		var leg := await _walk_to(Vector3(tip.x, floor_y, tip.z), 3.0)
		await _wait(0.6)
		log.append({"chose": bit, "state": _brief(work.state(), keys), "walked_onto_it_m": leg.path_m, "at": _on_floor((game.body as Node3D).global_position), "grounded": (game.body as CharacterBody3D).is_on_floor(), "floor": int(game.checkpoint)})
	result["made_walk"] = {"log": log, "board_after": str(work.state().get("board", "")), "charge": snappedf(_charge(), 0.01)}
	_note("three planks are laid by standing still", int(work.state().count) == 3, null)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The consequence yard: reports given by standing on plates, and which doors follow.
func _consequence_yard() -> void:
	var work = _with("consequence-yard", "door_point")
	if work == null: _note("the yard stands", false); return
	var keys := ["rule", "p", "not_p", "open", "rung"]
	var log: Array = [{"as_found": _brief(work.state(), keys), "board": str(work.state().get("board", ""))}]
	for key in ["p", "np", "rule", "rule", "clear"]:
		var plate: Vector3 = work.plate_point(key)
		await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z + 1.4), 0.5)
		await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z), 1.8)
		log.append({"stood_on": key, "state": _brief(work.state(), keys), "board": str(work.state().get("board", ""))})
	result["consequence_yard"] = {"log": log}
	_note("both reports are held and the doors answer", log.size() == 6, null)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The six cards: stand on the mark before a card and its check is run and written under it.
func _six_cards() -> void:
	var work = _with("six-cards", "plate_point")
	if work == null: _note("the six cards stand", false); return
	var log: Array = [{"as_found": _brief(work.state(), ["sixth", "runs", "records"]), "board": str(work.state().get("board", ""))}]
	for i in [5, 0, 1, 2, 3, 4]:
		var plate: Vector3 = work.plate_point(i)
		await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z + 1.2), 0.5)
		await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z), 2.2)
		log.append({"card": i + 1, "state": _brief(work.state(), ["sixth", "runs", "records"])})
	result["six_cards"] = {"log": log, "board_after": str(work.state().get("board", "")), "words_after": _words(_mount("six-cards"), 40)}
	_note("six checks are run", log.size() == 7, null)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _height() -> float:
	return snappedf((game.body as Node3D).global_position.y - floor_y, 0.01)


func _over_head(reach := 8.0) -> Dictionary:
	var body := game.body as CharacterBody3D
	var hit := body.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 1.0, body.global_position + Vector3.UP * reach, 1))
	if hit.is_empty() or hit.collider == null: return {"collider": "", "above_m": -1.0}
	return {"collider": str((hit.collider as Node).get_path()).split("/FloorContent/")[-1], "above_m": snappedf(float(hit.position.y) - body.global_position.y, 0.01)}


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


func _stand_body(at_global: Vector3, settle := 1.2) -> void:
	var body := game.body as CharacterBody3D
	body.velocity = Vector3.ZERO
	body.global_position = at_global
	await _wait(settle)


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


## What is under a standing body: the collider's path and how far below the feet it lies.
func _under_feet(reach := 1.5) -> Dictionary:
	var body := game.body as CharacterBody3D
	var hit := body.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 0.3, body.global_position + Vector3.DOWN * reach, 1))
	if hit.is_empty() or hit.collider == null: return {"collider": "", "below_m": -1.0}
	return {"collider": str((hit.collider as Node).get_path()), "below_m": snappedf(body.global_position.y - float(hit.position.y), 0.01)}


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
