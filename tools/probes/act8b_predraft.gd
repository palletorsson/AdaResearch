extends SceneTree
## Before the Void Book's last part is written (Act VIII-B, floors 195 to 213). The words, controls and photographs
## were on disk already (ada_run/act8-predraft/: Antigravity's dossier and its sweep of 97 buttons), so this probe runs
## what a button sweep cannot, under the game's own body.
##
##   python tools/run_floor_probe.py <Map> act8b_predraft.gd predraft.json <folder> --no-opening --opera-quiet
##
## On every floor: the full board of every work that keeps one; then the body stood still at the middle of the floor's
## walked work and walked 2.5 m east of it, with the work's own state read back each time; seven standing places in
## any walk-through room that reports a body's place; and shaft A at the landing corner. On the last floor there is
## no shaft: the text tape is taken from its plinth (the plinth's own pick-up), the roll's settings are read, and the
## door BACK TO PORTALS is taken, with the floor the game then saves. On the floor with a crawler that bites: what
## fifteen seconds at the arrival cost, and whether a body that keeps walking loses anything more. On the floor with
## the cave over the void: the plate that lays the last panel of its outer way. In the library: shaft A's glass
## landing, the south edge, and the corners of shaft B, the way down to the last floor.
##
## Two switches, read from the environment, keep a targeted run short:
##   ACT8B_CORNER=0..4  in the library, only shaft B, starting at that corner (a fall ends the test, so one corner a run).
##                      Found: only the south-east corner (12.2, 1.9) lands a body on the last floor with its charge whole.
##   ACT8B_QUICK=1      on the floor with two reports, only its three plates (TELL A, TELL B, WHERE FROM?); on the floor
##                      with the crawler, only the tour from a true landing (the crawler set back at its row position).
## run_floor_probe.py empties the result folder before a run: copy what you want kept out of it first.

const Items := preload("res://commons/player/inventory_items.gd")
const WALKED := ["total-line", "guessing-walk", "drawn-tree", "worn-path", "signed-walk", "step-spiral", "offered-used", "asked-read-measured",
	"room-to-tell-apart", "seat-you-take", "two-reports", "four-stations", "marks-and-walls", "way-round", "joint-more", "two-arrivals"]

var folder := "res://ada_run/act8b_predraft"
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
	print("ACT8B_PREDRAFT floor %d %s passed=%s checks=%d" % [index, str(result.map), str(ok), (result.checks as Array).size()])
	quit(0 if ok else 1)


func _save() -> void:
	var file := FileAccess.open(folder.path_join("predraft.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()


func _mechanics(map: String) -> void:
	if map == "Primitives_Prefab_Library" and OS.get_environment("ACT8B_CORNER") != "":
		await _wait(3.0)
		await _shaft_b_corners()
		_save()
		return
	if map == "SpeculativeComputation_Situated_Computation":
		await _crawler()
		if OS.get_environment("ACT8B_QUICK") != "": return
	if map == "SpeculativeComputation_Rhizome_Network":
		await _lay_the_panel()
	if map == "SpeculativeComputation_Paraconsistent_Engineering":
		await _tell_both()
		if OS.get_environment("ACT8B_QUICK") != "":
			_save()
			return
	await _wait(3.0)
	_boards()
	await _stand_on_works()
	await _corridors()
	if map == "Primitives_Prefab_Test":
		await _last_floor()
	elif map == "Primitives_Prefab_Library":
		await _drop_in("shaft_a_drop", -10.0)
		await _south_edge_to_the_last_floor()
		await _shaft_b_corners()
	else:
		await _drop_in("shaft_a_drop", -10.0)
	_save()


## The floor with a crawler that bites. By the time a probe is running it has already reached a body left at the
## arrival (charge_at_start says what that cost). From there: does a body that keeps walking lose anything more?
func _crawler() -> void:
	var crab: Node3D = null
	for n in content.find_children("*", "", true, false):
		if n.get("bite_range") != null and n is Node3D: crab = n; break
	if crab == null: _note("the crawler stands", false); return
	var body := game.body as CharacterBody3D
	var first := {"charge_after_15_s_at_the_arrival": snappedf(_charge(), 0.01), "crawler_at": _on_floor(crab.global_position), "flat_m": snappedf(_flat(crab.global_position, body.global_position), 0.01),
		"settings": {"detect_m": crab.get("detect_m"), "chase_speed": crab.get("chase_speed"), "lunge_range": crab.get("lunge_range"), "lunge_damage": crab.get("lunge_damage"), "contact_damage": crab.get("contact_damage"), "bite_range": crab.get("bite_range"), "bite_cooldown": crab.get("bite_cooldown")}}
	game.health.set_charge(100.0, "probe")
	var legs: Array = []
	var quick := OS.get_environment("ACT8B_QUICK") != ""
	var stops: Array = [] if quick else [[6.0, 4.0, 0.0], [4.8, -3.6, 1.5], [17.0, 1.6, 4.0], [17.0, -7.0, 0.0], [-4.0, -7.4, 0.0], [-10.0, -3.4, 0.0]]
	for stop in stops:
		var before := _charge()
		var nearest := 99.0
		var target := Vector3(float(stop[0]), floor_y, float(stop[1]))
		var ticks := 0
		while ticks < 900:
			var flat := Vector3(target.x - body.global_position.x, 0, target.z - body.global_position.z)
			if flat.length() < 0.25: break
			body.rotation.y = atan2(-flat.x, -flat.z)
			body.set("drive", Vector2(0, -1))
			await physics_frame
			nearest = minf(nearest, _flat(crab.global_position, body.global_position))
			ticks += 1
		body.set("drive", Vector2.ZERO)
		var stood := 0.0
		while stood < float(stop[2]):
			await _wait(0.25); stood += 0.25
			nearest = minf(nearest, _flat(crab.global_position, body.global_position))
		legs.append({"to": [stop[0], stop[1]], "seconds_walked": snappedf(ticks / 60.0, 0.1), "stood_s": stop[2], "nearest_m": snappedf(nearest, 0.01), "crawler_now_m": snappedf(_flat(crab.global_position, body.global_position), 0.01),
			"crawler_at": _on_floor(crab.global_position), "charge": [snappedf(before, 0.01), snappedf(_charge(), 0.01)], "last_cause": str(game.health.get("last_cause"))})
	result["crawler"] = {"first": first, "walking_on": legs}
	result["crawler"]["tour"] = await _crawler_tour(crab)
	if quick:
		_save()
	_note("a body that keeps walking is bitten once", float(result["crawler"]["tour"]["charge_at_the_end"]) > 60.0, null)
	await _stand_body(Vector3(15.0, floor_y + 0.3, -6.0), 0.4)


## The cave over the void has one way to the floor; its outer gangway ends 1.7 m short. The plate on the floor side
## lays the last panel: stood on, and the work's count of ways read back; then the panel walked.
func _lay_the_panel() -> void:
	var work = _with("way-round", "plate_point")
	if work == null: _note("the way round stands", false); return
	var before: Dictionary = _snap(work)
	var plate: Vector3 = work.plate_point("floor")
	await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z + 1.2), 0.6)
	await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z), 2.4)
	var after: Dictionary = _snap(work)
	var far: Vector3 = work.plate_point("gangway")
	var leg := await _walk_to(Vector3(far.x, floor_y, far.z), 6.0)
	await _wait(0.6)
	result["lay_the_panel"] = {"plate_on_the_floor": _on_floor(plate), "before": before, "after_standing_on_the_plate": after, "board_after": str((work.call("state") as Dictionary).get("board", "")),
		"walked_toward_the_gangway": leg, "y": _height(), "grounded": (game.body as CharacterBody3D).is_on_floor(), "floor": int(game.checkpoint), "charge": snappedf(_charge(), 0.01)}
	_note("the panel is laid by standing on the plate", int(after.get("ways", 0)) > int(before.get("ways", 0)), null)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The floor with two reports of one door: the body stood on TELL A, on TELL B, then on WHERE FROM?, and what the two
## reasoners light each time.
func _tell_both() -> void:
	var work = _with("two-reports", "plate_point")
	if work == null: _note("the two reports stand", false); return
	var steps := {"as_found": _told(work)}
	for key in ["a", "b", "from"]:
		var plate: Vector3 = work.plate_point(key)
		await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z + 1.3), 0.6)
		await _stand_body(Vector3(plate.x, floor_y + 0.3, plate.z), 2.4)
		steps["after_" + key] = _told(work)
	result["tell_both"] = steps
	_note("told both, the classical reasoner lights more than the other", int(steps["after_b"]["classical_count"]) > int(steps["after_b"]["paraconsistent_count"]), null)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


func _told(work: Node) -> Dictionary:
	var s: Dictionary = (work.call("state") as Dictionary).duplicate(true)
	s.erase("board"); s.erase("build_ms")
	return s


## The walk the chapter takes, from the landing as a body finds it: the crawler set back where the floor file has it,
## the body at the arrival with a full charge. It waits until it is struck (six seconds at most), then goes east along
## the south side, north along the east bay, west along the north edge past the cell, and to the corner of shaft A.
func _crawler_tour(crab: Node3D) -> Dictionary:
	var body := game.body as CharacterBody3D
	var cell := Vector3(4.8, floor_y, -4.5)
	crab.global_position = Vector3(-2.0, crab.global_position.y, 6.5)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.8), 0.0)
	game.health.set_charge(100.0, "probe")
	var waited := 0.0
	while waited < 6.0 and _charge() > 99.0:
		await _wait(0.1); waited += 0.1
	var out := {"struck_after_s": snappedf(waited, 0.1), "charge_when_struck": snappedf(_charge(), 0.01), "crawler_m_then": snappedf(_flat(crab.global_position, body.global_position), 0.01), "legs": []}
	for stop in [[6.0, 4.0], [12.0, 4.0], [17.0, 4.4], [17.0, -7.0], [4.8, -7.2], [-4.0, -7.4], [-6.8, -1.9]]:
		var before := _charge()
		var nearest := 99.0
		var target := Vector3(float(stop[0]), floor_y, float(stop[1]))
		var ticks := 0
		var mark := body.global_position
		while ticks < 900:
			var flat := Vector3(target.x - body.global_position.x, 0, target.z - body.global_position.z)
			if flat.length() < 0.25: break
			body.rotation.y = atan2(-flat.x, -flat.z)
			body.set("drive", Vector2(0, -1))
			await physics_frame
			nearest = minf(nearest, _flat(crab.global_position, body.global_position))
			ticks += 1
			if ticks % 120 == 0:   # two seconds with under 0.6 m gained: something stands in the way
				if _flat(body.global_position, mark) < 0.6: break
				mark = body.global_position
		body.set("drive", Vector2.ZERO)
		(out["legs"] as Array).append({"to": stop, "reached": [snappedf(body.global_position.x, 0.01), snappedf(body.global_position.z, 0.01)], "seconds": snappedf(ticks / 60.0, 0.1), "nearest_m": snappedf(nearest, 0.01),
			"crawler_at": _on_floor(crab.global_position), "crawler_to_the_cell_m": snappedf(_flat(crab.global_position, cell), 0.01), "charge": [snappedf(before, 0.01), snappedf(_charge(), 0.01)], "last_cause": str(game.health.get("last_cause"))})
	out["charge_at_the_end"] = snappedf(_charge(), 0.01)
	return out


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


## A work's state without its board and build figures, copied (the works hand out live arrays).
func _snap(work: Node) -> Dictionary:
	var s: Dictionary = (work.call("state") as Dictionary).duplicate(true)
	for k in ["board", "build_ms", "prefab_parts"]: s.erase(k)
	return s


## The floor's walked work: as found, with the body still at its middle, and 2.5 m east of that.
func _stand_on_works() -> void:
	var out := {}
	for id in WALKED:
		var work = _with(id, "state")
		if work == null: continue
		var mount := _mount(id)
		var at: Vector3 = mount.global_position
		var log: Array = [{"as_found": _snap(work)}]
		await _stand_body(Vector3(at.x, floor_y + 0.3, at.z), 2.4)
		log.append({"stood_still_at_its_middle": _on_floor((game.body as Node3D).global_position), "y": _height(), "state": _snap(work)})
		var east := (mount.global_transform.basis * Vector3(2.5, 0, 0)) + at
		var leg := await _walk_to(Vector3(east.x, floor_y, east.z), 3.5)
		await _wait(1.6)
		log.append({"walked_east_m": leg.path_m, "to": leg.to, "state": _snap(work), "board": str((work.call("state") as Dictionary).get("board", ""))})
		out[id] = log
	if not out.is_empty(): result["walked_works"] = out
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The walk-through rooms that read where a body stands: seven places, and what they report.
func _corridors() -> void:
	var out := {}
	for n in content.find_children("*", "", true, false):
		if not n.has_method("get_telemetry"): continue
		var id := str(n.get_parent().name) if str(n.name) == "Artifact" else str(n.name)
		var rows: Array = []
		for p in [Vector2(-2.5, 2.0), Vector2(0.0, 0.0), Vector2(2.5, -2.0)]:
			var at: Vector3 = (n as Node3D).to_global(Vector3(p.x, 0, p.y))
			await _stand_body(Vector3(at.x, floor_y + 0.3, at.z), 1.2)
			var t = n.call("get_telemetry")
			rows.append({"at": [p.x, p.y], "y": _height(), "telemetry": (t as Dictionary).duplicate(true) if t is Dictionary else t, "words": _words(n, 5)})
		out[id] = rows
	if not out.is_empty(): result["rooms"] = out
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The library's slab is solid: no shaft. The outside way: off its south edge above the next floor's concrete ledge,
## and from the ledge north onto the last floor's slab (it has a police line and short walls at its edges).
func _south_edge_to_the_last_floor() -> void:
	var spec: Dictionary = game.building.spec
	var ledge: Dictionary = preload("res://commons/void/cliff_landings.gd").landing(spec, index + 1)
	var edge := float(ledge.side) * float(spec.depth) / 2.0
	var x := float(ledge.x)
	game.health.set_charge(90.0, "probe")
	await _stand_body(Vector3(x, floor_y + 0.3, edge - 3.0), 0.6)
	var to_edge := await _walk_to(Vector3(x, floor_y, edge - 0.9), 4.0)
	var floor_before := int(game.checkpoint)
	var off := await _walk_to(Vector3(x, floor_y, edge + 1.9), 6.0)
	await _wait(2.0)
	var landed := {"y": _height(), "floor": int(game.checkpoint), "grounded": (game.body as CharacterBody3D).is_on_floor(), "under": _under_feet(0.8), "at": _on_floor((game.body as Node3D).global_position),
		"charge": snappedf(_charge(), 0.01), "last_cause": str(game.health.get("last_cause"))}
	var below := float(spec.levels[index + 1])
	var inward := await _walk_to(Vector3(x, below, edge - 2.4), 5.0)
	await _wait(0.6)
	var on_the_slab := {"at": [snappedf((game.body as Node3D).global_position.x, 0.01), snappedf((game.body as Node3D).global_position.y - below, 0.01), snappedf((game.body as Node3D).global_position.z, 0.01)],
		"walked_m": inward.path_m, "floor": int(game.checkpoint), "under": _under_feet(0.8)}
	var further := await _walk_to(Vector3(x - 3.0, below, edge - 4.5), 5.0)
	result["south_edge_to_the_last_floor"] = {"ledge_x": x, "to_the_edge": to_edge, "off": off, "floor_before": floor_before, "landed": landed, "north_from_the_ledge": on_the_slab,
		"then_inward": {"walked_m": further.path_m, "at": [snappedf((game.body as Node3D).global_position.x, 0.01), snappedf((game.body as Node3D).global_position.z, 0.01)], "floor": int(game.checkpoint), "charge": snappedf(_charge(), 0.01)}}
	_note("the south edge takes a walker from the library to the last floor", int(game.checkpoint) == floor_before + 1, result.south_edge_to_the_last_floor)


## The library's way down is shaft B (opened 26 November). Its four corners, each from a standing start, until one
## puts the body on the last floor.
func _shaft_b_corners() -> void:
	var tries: Array = []
	var corners: Array = [Vector2(7.8, 1.9), Vector2(7.8, -1.9), Vector2(12.2, 1.9), Vector2(12.2, -1.9), Vector2(10.0, 0.0)]
	var first := int(OS.get_environment("ACT8B_CORNER"))   # a fall ends the test, so one corner a run: 0 to 4
	for n in corners.size():
		var corner: Vector2 = corners[(n + first) % corners.size()]
		game.health.set_charge(90.0, "probe")
		await _stand_body(Vector3(corner.x, floor_y + 0.5, corner.y), 0.0)
		var lowest := 0.0
		for i in 16:
			await _wait(0.25)
			lowest = minf(lowest, (game.body as Node3D).global_position.y - floor_y)
		tries.append({"entered_at": [corner.x, corner.y], "lowest_y": snappedf(lowest, 0.01), "y": _height(), "floor": int(game.checkpoint), "grounded": (game.body as CharacterBody3D).is_on_floor(),
			"under": _under_feet(0.8), "at": [snappedf((game.body as Node3D).global_position.x, 0.01), snappedf((game.body as Node3D).global_position.z, 0.01)], "charge": snappedf(_charge(), 0.01), "last_cause": str(game.health.get("last_cause"))})
		if int(game.checkpoint) != index: break
	result["shaft_b_corners"] = tries
	_note("shaft B takes a body from the library to the last floor", int(game.checkpoint) == index + 1 and _charge() > 89.0, null)


## The last floor: the tape taken from its plinth, the roll's settings, and the door back up.
func _last_floor() -> void:
	var plinth := _mount("example-tape-plinth")
	var picker: Node = null
	if is_instance_valid(plinth):
		picker = plinth if plinth.has_method("_on_picked_up") else null
		if picker == null:
			for n in plinth.find_children("*", "", true, false):
				if n.has_method("_on_picked_up"): picker = n; break
	var before_words := _words(plinth, 4) if is_instance_valid(plinth) else []
	var had: Array = Items.collected().duplicate()
	if picker != null:
		var at: Vector3 = plinth.global_position
		await _stand_body(Vector3(at.x + 0.9, floor_y + 0.3, at.z + 0.9), 1.0)
		picker.call("_on_picked_up")
		await _wait(1.0)
	var roll := _mount("example-tape")
	var settings := {}
	if is_instance_valid(roll):
		var r: Node = roll
		if r.get("kind") == null:
			for n in roll.find_children("*", "", true, false):
				if n.get("print_mode") != null: r = n; break
		settings = {"kind": str(r.get("kind")), "print_mode": str(r.get("print_mode")), "note": str(r.get("note")), "unlimited": r.get("unlimited"), "roll_length": r.get("roll_length"), "words": _words(roll, 4)}
	result["tape"] = {"plinth_before": before_words, "plinth_after": _words(plinth, 4) if is_instance_valid(plinth) else [], "picked": picker != null,
		"collected_before": had, "collected_after": Items.collected(), "tape_item": Items.item("tape"), "roll": settings}
	_note("the tape is in the inventory", Items.is_collected("tape"), null)
	var door: Node = null
	var mount := _mount("back-to-portals")
	if is_instance_valid(mount):
		door = mount if mount.has_method("_transfer") else null
		if door == null:
			for n in mount.find_children("*", "", true, false):
				if n.has_method("_transfer"): door = n; break
	if door != null:
		var at2: Vector3 = mount.global_position
		await _stand_body(Vector3(at2.x, floor_y + 0.3, at2.z - 1.6), 0.8)
		var walk := await _walk_to(Vector3(at2.x, floor_y, at2.z + 0.4), 4.0)
		await _wait(2.0)
		var by_walking := int(game.checkpoint)
		if by_walking == index:
			door.call("_transfer")
			await _wait(4.0)
		var now := int(game.checkpoint)
		result["door_back_to_portals"] = {"walked_into_it": walk, "floor_after_walking": by_walking, "floor_after": now, "map_after": str(game.building.content.data.floors[now].map),
			"body_at": [snappedf((game.body as Node3D).global_position.x, 0.01), snappedf((game.body as Node3D).global_position.y, 0.01), snappedf((game.body as Node3D).global_position.z, 0.01)],
			"charge": snappedf(_charge(), 0.01), "collected_still": Items.collected()}
		_note("the door leads to the floor it names", now != index, result.door_back_to_portals)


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
