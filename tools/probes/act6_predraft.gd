extends SceneTree
## Before the Void Book's Act VI is written (floors 117 to 147). The words, controls and photographs of all 31 floors
## were already on disk (ada_run/act6-predraft/, Antigravity's dossier), so this probe does ONE thing per floor it is
## run on: the mechanic a chapter leans on, under the game's own body.
##
##   python tools/run_floor_probe.py <Map> act6_predraft.gd predraft.json <folder> --no-opening --opera-quiet
##
## Floors with a mechanic here: Fractal_CantorSet (the row cut and the Cantor stair climbed), Fractal_KochSierpinski (a lap of the coast with a body as the ruler, four generations),
## LSystems_Growth (the tape robot's run), LSystems_Shape_Grammars (shaft A under the form grammar family),
## PG_Space_Colonization (points left by a walk and what grows to them), PG_Percolation_Network (the share at which a
## signal crosses, the share at which a body does, and the crossing on foot), SoftBodies_Obsticals (the breathing
## passage walked through), Topology_Entropy_Morphogenesis (the dislocated forest: what stalks, what drains, a way round).

var folder := "res://ada_run/act6_predraft"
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
	print("ACT6_PREDRAFT floor %d %s passed=%s checks=%d" % [index, str(result.map), str(ok), (result.checks as Array).size()])
	quit(0 if ok else 1)


func _save() -> void:
	var file := FileAccess.open(folder.path_join("predraft.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()


func _mechanics(map: String) -> void:
	match map:
		"Fractal_CantorSet": await _cantor()
		"Fractal_KochSierpinski": await _koch_laps()
		"LSystems_Growth": await _tape_run()
		"LSystems_Shape_Grammars": await _drop_in("shaft_a_drop", -10.0)
		"PG_Space_Colonization": await _colonize_walk()
		"PG_Percolation_Network": await _percolation()
		"SoftBodies_Obsticals": await _breathing_walk()
		"Topology_Entropy_Morphogenesis": await _grove()
	_save()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## The Cantor row cut twice by its own step, and the Cantor stair walked from its foot to its top in eighths.
func _cantor() -> void:
	var row = _with("f1_cantor_set_5_4", "step")
	var mount := _mount("f1_cantor_set_5_4")
	var rows: Array = [_words(mount, 6)]
	if row != null:
		for i in 2:
			row.step()
			await _wait(1.2)
			rows.append(_words(mount, 6))
	var stair = _with("cantor-staircase", "foot_point")
	var climb := {}
	if stair != null:
		var foot: Vector3 = stair.foot_point()
		var top: Vector3 = stair.top_point()
		var back := Vector3(foot.x - top.x, 0, foot.z - top.z).normalized()
		await _stand_body(Vector3(foot.x, floor_y + 0.3, foot.z) + back * 0.7, 0.6)
		var profile: Array = [snappedf((game.body as Node3D).global_position.y - floor_y, 0.01)]
		var metres := 0.0
		for i in 8:
			var aim := foot.lerp(top, (i + 1) / 8.0)
			var leg := await _walk_to(Vector3(aim.x, floor_y, aim.z), 3.0)
			metres += float(leg.path_m)
			await _wait(0.2)
			profile.append(snappedf((game.body as Node3D).global_position.y - floor_y, 0.01))
		climb = {"cuts_made": int(stair.cuts_made()), "slope_deg_now": snappedf(float(stair.slope_degrees()), 0.1), "slope_deg_uncut": snappedf(float(stair.slope_degrees(0)), 0.1),
			"foot": _on_floor(foot), "top": _on_floor(top), "top_height_m": snappedf(top.y - floor_y, 0.01), "body_height_at_each_eighth": profile, "walked_m": snappedf(metres, 0.01),
			"grounded": (game.body as CharacterBody3D).is_on_floor(), "under_feet": _under_feet(), "board": _words(_mount("cantor-staircase"), 4)}
	result["cantor"] = {"row_words_after_each_step": rows, "stair": climb}
	_note("the Cantor stair takes a body to its top", float(climb.get("body_height_at_each_eighth", [0.0])[-1]) > 0.5 * float(climb.get("top_height_m", 9.0)), result.cantor)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.4)


## The Koch island: one lap close to the coast at each of four generations, the body kept half a metre outside every
## corner of the coast and given no longer for a leg than twice its length takes. A corner it cannot reach in that
## time (a notch narrower than the body) is left behind. The work itself counts the lap.
func _koch_laps() -> void:
	var coast = _with("koch-coast", "coast_points")
	if coast == null: _note("the Koch coast stands", false); return
	coast.set("grows_on_lap", false)
	var out: Array = []
	for generation in 4:
		coast.set_generation(generation)
		await _wait(0.8)
		var points: PackedVector3Array = coast.coast_points()
		var mid := Vector3.ZERO
		for p in points: mid += p
		mid /= float(points.size())
		var way: Array = []
		for p in points:
			var outward := Vector3(p.x - mid.x, 0, p.z - mid.z).normalized()
			way.append(Vector3(p.x, floor_y + 0.2, p.z) + outward * 0.5)
		var counted: int = coast.lap_count()
		await _stand_body(way[0], 0.5)
		var walked := 0.0
		var missed := 0
		var legs := 0
		while legs < way.size() * 3 and int(coast.lap_count()) == counted:
			var target: Vector3 = way[(legs + 1) % way.size()]
			var far := _flat((game.body as Node3D).global_position, target)
			var leg := await _walk_to(target, far / 1.5 + 0.35)
			walked += float(leg.path_m)
			if _flat((game.body as Node3D).global_position, target) > 0.3: missed += 1
			legs += 1
		var laps: Dictionary = coast.laps()
		out.append({"generation": generation, "coast_m": snappedf(float(coast.coast_m(generation)), 0.01), "corners": points.size(), "legs_walked": legs,
			"corners_not_reached": missed, "body_walked_m": snappedf(walked, 0.01), "lap_counted": int(coast.lap_count()) > counted,
			"lap_m_by_the_work": snappedf(float(laps.get(generation, -1.0)), 0.01), "board": _words(_mount("koch-coast"), 4)})
	result["koch_laps"] = out
	_note("the work counted a lap at each generation walked", out.all(func(r): return r.lap_counted), out)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.4)


## The tape robot: start it, and read its board while it runs.
func _tape_run() -> void:
	var robot = _with("kit-tape-follower", "toggle_run")
	if robot == null: _note("the tape robot stands", false); return
	var mount := _mount("kit-tape-follower")
	var before := _words(mount, 6)
	robot.toggle_run()
	var log: Array = []
	for i in 60:
		await _wait(0.5)
		if i % 6 == 5: log.append([snappedf((i + 1) * 0.5, 0.1), _words(mount, 2)])
	var tape_nodes := 0
	for child in (robot as Node).find_children("*", "MeshInstance3D", true, false):
		if "tape" in str(child.name).to_lower() or "Tape" in str(child.get_parent().name): tape_nodes += 1
	result["tape_run"] = {"before": before, "log": log, "after": _words(mount, 6), "tape_mesh_nodes": tape_nodes,
		"stock": str(robot.get("stock")) if robot.get("stock") != null else "", "printed_text": str(robot.get("printed_text"))}
	_note("the robot lays tape when started", str(result.tape_run.after) != str(before), result.tape_run)


## The colonization floor: a walk across the field leaves points; what grows to them is counted by the work.
func _colonize_walk() -> void:
	var field = _with("colonization-floor", "yours")
	if field == null: _note("the colonization floor stands", false); return
	await _wait(6.0)
	var state_0: Dictionary = field.state()
	var yours_0: Dictionary = field.yours()
	var a: Vector3 = field.field_point(-5.0, 2.2)
	var b: Vector3 = field.field_point(5.0, 2.2)
	await _stand_body(a + Vector3.UP * 0.25, 0.5)
	var walk := await _walk_to(b, 8.0)
	var state_1: Dictionary = field.state()
	var yours_1: Dictionary = field.yours()
	await _stand_body(field.field_point(0.0, 5.4) + Vector3.UP * 0.25, 0.3)
	var later: Array = []
	for i in 4:
		await _wait(5.0)
		later.append([(i + 1) * 5, field.yours(), int(field.state().sites)])
	result["colonize_walk"] = {"before": state_0, "yours_before": yours_0, "walk": walk, "state_after_the_walk": state_1, "yours_after_the_walk": yours_1,
		"yours_later_s": later, "board": _words(_mount("colonization-floor"), 4)}
	_note("a walk leaves points and something grows to them", int(state_1.left_by_bodies) > int(state_0.left_by_bodies), result.colonize_walk)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.4)


## The percolation crossing: from 30 % open upward, where a signal first gets across and where a body does; then the
## crossing walked, cell centre to cell centre, on the cells a body can share a face across.
func _percolation() -> void:
	var work = _with("percolation-crossing", "crosses")
	if work == null: _note("the percolation crossing stands", false); return
	var mount := _mount("percolation-crossing")
	var as_found := {"crosses": work.crosses(), "board": _words(mount, 6)}
	var ladder: Array = []
	var first_signal := -1.0
	var first_body := -1.0
	var share := 0.30
	while share <= 0.801:
		work.set_open(share)
		await _wait(0.2)
		var c: Dictionary = work.crosses()
		ladder.append([snappedf(float(work.open), 0.01), bool(c.signal), bool(c.body), int(c.floor)])
		if first_signal < 0.0 and bool(c.signal): first_signal = float(work.open)
		if first_body < 0.0 and bool(c.body): first_body = float(work.open)
		share += 0.05
	work.set_open(0.5)
	await _wait(0.3)
	var at_half := _words(mount, 6)
	var walked := {}
	if first_body > 0.0:
		work.set_open(first_body)
		for i in 240:
			await _wait(0.1)
			if work.settled(): break
		# breadth first over open cells that share a face, from the near row
		var cols := 12
		var rows := 10
		var came := {}
		var queue: Array = []
		for c2 in cols:
			if work.is_open(c2, 0):
				came[Vector2i(c2, 0)] = Vector2i(-1, -1)
				queue.append(Vector2i(c2, 0))
		var goal := Vector2i(-1, -1)
		while not queue.is_empty() and goal.x < 0:
			var here: Vector2i = queue.pop_front()
			if here.y == rows - 1: goal = here; break
			for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var next: Vector2i = here + step
				if next.x < 0 or next.x >= cols or next.y < 0 or next.y >= rows or came.has(next): continue
				if not work.is_open(next.x, next.y): continue
				came[next] = here
				queue.append(next)
		var path: Array = []
		var at := goal
		while at.x >= 0:
			path.push_front(at)
			at = came[at]
		if not path.is_empty():
			var first: Vector3 = work.cell_centre(path[0].x, path[0].y)
			var last: Vector3 = work.cell_centre(path[-1].x, path[-1].y)
			var inward := (last - first).normalized()
			var feet_before: int = work.crossed_on_foot()
			var charge_before := _charge()
			await _stand_body(first - inward * 1.4 + Vector3.UP * 0.3, 0.5)
			var metres := 0.0
			for cell in path:
				var leg := await _walk_to(work.cell_centre(cell.x, cell.y), 2.5)
				metres += float(leg.path_m)
			var off := await _walk_to(last + inward * 1.6, 3.0)
			metres += float(off.path_m)
			walked = {"cells_on_the_way": path.size(), "path_m": snappedf(metres, 0.01), "ended_at": off.to, "crossed_on_foot_before": feet_before,
				"crossed_on_foot_after": int(work.crossed_on_foot()), "charge": [snappedf(charge_before, 0.01), snappedf(_charge(), 0.01)], "board": _words(mount, 6)}
	result["percolation"] = {"as_found": as_found, "ladder_share_signal_body_floor": ladder, "signal_first_at": snappedf(first_signal, 0.01),
		"body_first_at": snappedf(first_body, 0.01), "board_at_half": at_half, "walked": walked}
	_note("a signal gets across before a body does, and the body's crossing can be walked", first_signal > 0.0 and first_body > first_signal and int(walked.get("crossed_on_foot_after", 0)) > int(walked.get("crossed_on_foot_before", 0)), result.percolation)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The breathing passage, walked from one end to the other and back out.
func _breathing_walk() -> void:
	var room := _mount("f2_breathing_room_8_12")
	if room == null: _note("the breathing passage stands", false); return
	var out: Array = []
	for axis in [Vector3(0, 0, 1), Vector3(1, 0, 0)]:
		var from: Vector3 = room.to_global(axis * 5.5)
		var to: Vector3 = room.to_global(axis * -5.5)
		await _stand_body(Vector3(from.x, floor_y + 0.3, from.z), 0.6)
		var walk := await _walk_to(Vector3(to.x, floor_y, to.z), 8.0)
		out.append({"along": [axis.x, axis.z], "walk": walk, "got_through": _flat((game.body as Node3D).global_position, to) < 0.4, "under_feet": _under_feet()})
	result["breathing_walk"] = out
	_note("a body walks through the breathing passage one way or the other", out.any(func(r): return r.got_through), out)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.0), 0.4)


## The dislocated forest. Where the amber walker goes while a body stands where the game puts it; what half a second
## within three paces of a frozen body takes; a walk along the south edge to shaft A; and the shaft itself.
func _grove() -> void:
	var grove = _with("dislocated-forest-f144", "get_amber_walker")
	if grove == null: _note("the dislocated forest stands", false); return
	var body := game.body as Node3D
	var amber: Node3D = grove.get_amber_walker()
	game.health.set_charge(94.0, "probe")
	await _stand_body(Vector3(0.0, floor_y + 0.3, 7.8), 0.5)
	var watch: Array = []
	var nearest := 99.0
	for i in 40:
		await _wait(0.5)
		var d := _flat(amber.global_position, body.global_position)
		nearest = minf(nearest, d)
		if i % 4 == 3: watch.append([snappedf((i + 1) * 0.5, 0.1), [snappedf(amber.global_position.x, 0.01), snappedf(amber.global_position.z, 0.01)], snappedf(d, 0.01), snappedf(_charge(), 0.01)])
	result["arrival_watch"] = {"body_at": _on_floor(body.global_position), "seconds_amber_xz_distance_charge": watch, "nearest_m": snappedf(nearest, 0.01),
		"charge_after": snappedf(_charge(), 0.01), "floor": int(game.checkpoint), "stats": grove.get_grove_stats(), "board": _words(_mount("dislocated-forest-f144"), 6)}
	# the south edge, west, then north to the rim of shaft A
	var along := await _walk_to(Vector3(-7.8, floor_y, 7.6), 6.0)
	var nearest_on_the_way := _flat(amber.global_position, body.global_position)
	var north := await _walk_to(Vector3(-7.8, floor_y, 3.6), 4.0)
	nearest_on_the_way = minf(nearest_on_the_way, _flat(amber.global_position, body.global_position))
	result["way_round"] = {"west": along, "north": north, "amber_xz": [snappedf(amber.global_position.x, 0.01), snappedf(amber.global_position.z, 0.01)],
		"amber_distance_m": snappedf(nearest_on_the_way, 0.01), "charge_after": snappedf(_charge(), 0.01), "floor": int(game.checkpoint)}
	_note("the south edge and the west side take a body to shaft A unharmed", int(game.checkpoint) == index and _charge() > 92.0, result.way_round)
	# half a second, two metres from the middle of the frozen body in the north-west
	var frozen: Node3D = grove.get_colossus(3)
	var mid: Vector3 = frozen.global_position
	game.health.set_charge(94.0, "probe")
	await _stand_body(Vector3(mid.x, floor_y + 0.3, mid.z + 4.0), 0.4)
	var outside := _charge()
	await _stand_body(Vector3(mid.x, floor_y + 0.3, mid.z + 2.0), 0.0)
	var series: Array = []
	for i in 5:
		await _wait(0.1)
		series.append(snappedf(_charge(), 0.01))
	await _stand_body(Vector3(mid.x, floor_y + 0.3, mid.z + 4.0), 0.3)
	result["halo"] = {"frozen_body_at": _on_floor(mid), "charge_4_m_off": snappedf(outside, 0.01), "charge_each_tenth_of_a_second_at_2_m": series,
		"charge_back_at_4_m": snappedf(_charge(), 0.01), "last_cause": str(game.health.get("last_cause")), "deaths": int(game.get("deaths")), "floor": int(game.checkpoint)}
	game.health.set_charge(94.0, "probe")
	await _stand_body(Vector3(-7.8, floor_y + 0.3, 3.6), 0.4)
	await _drop_in("shaft_a_drop", -10.0)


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
