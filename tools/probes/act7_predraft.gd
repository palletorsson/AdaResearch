extends SceneTree
## Before the Void Book's Act VII is written (floors 148 to 178). The words, controls and photographs of all 31 floors
## were on disk already (ada_run/act7-predraft/, Antigravity's dossier), so this probe runs ONE thing per floor it is
## started on: the mechanic a chapter leans on, under the game's own body.
##
##   python tools/run_floor_probe.py <Map> act7_predraft.gd predraft.json <folder> --no-opening --opera-quiet
##
## Floors with a mechanic here: Topology_Entropy_Morphogenesis (shaft A at the landing corner, open again since the
## workstation under it was moved on 26 November, and the south ledge beside it), ISO_ImplicitModeling (its shaft is
## stopped by the back of the body on the floor below: the drop, then the south edge down), ISO_RhizomeBody (from the
## south slab round the west end to the mouth, whether a walker can step into the mouth from the slab, and the north
## slab's edge), Boolean_Verbs / Boolean_Gallery (shafts A and B), PG_Mirrored_Patterns / Random_Rotate_Random_XYZ
## (two earlier floors whose shaft is roofed by a workstation bay: can a body on the glass walk out?), GT_Foundations
## (the seven bridges walked: the longest walk that crosses none twice, then the price of the last one), GT_Pathfinding
## (the stone river crossed after a stone on the way is sunk), GT_Connectivity (a drop walked one way, and the return
## built from inside), GT_Matching (the fourth maker asks for the drill). Any other floor: shaft A at the landing corner.

var folder := "res://ada_run/act7_predraft"
var eye: Camera3D
var content: Node3D
var floor_y := 0.0
var game: Node
var index := 0
var result := {}


const MOUTH_R := 1.75    # rhizome_inside.gd: the half-width of the bored mouth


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
	print("ACT7_PREDRAFT floor %d %s passed=%s checks=%d" % [index, str(result.map), str(ok), (result.checks as Array).size()])
	quit(0 if ok else 1)


func _save() -> void:
	var file := FileAccess.open(folder.path_join("predraft.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  "))
	file.close()


func _mechanics(map: String) -> void:
	match map:
		"Topology_Entropy_Morphogenesis":
			await _drop_in("shaft_a_drop", -10.0)
			await _leave_by_the_ledge()
		"GT_Foundations": await _seven_bridges()
		"GT_Pathfinding":
			await _stone_river()
			await _drop_in("shaft_a_drop", -10.0)
		"GT_Connectivity": await _way_back()
		"GT_Matching": await _making_room()
		"ISO_RhizomeBody": await _rhizome()
		"ISO_ImplicitModeling":
			await _drop_in("shaft_a_drop", -10.0)
			await _south_edge_down()
		"Boolean_Verbs", "Boolean_Gallery":
			await _drop_in("shaft_a_drop", -10.0)
			await _drop_in("shaft_b_drop", 10.0)
		"PG_Mirrored_Patterns", "Random_Rotate_Random_XYZ":
			await _drop_in("shaft_a_drop", -10.0)
			await _pit()
		_:
			await _drop_in("shaft_a_drop", -10.0)
	_save()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _height() -> float:
	return snappedf((game.body as Node3D).global_position.y - floor_y, 0.01)


## A shaft roofed with glass 0.59 m down: can a body that has stepped onto the glass walk back out, and how far
## does the glass reach?
func _pit() -> void:
	var z := 1.9 if (index + 1) % 2 == 1 else -1.9
	await _stand_body(Vector3(-7.8, floor_y + 0.5, z), 1.2)
	var on_glass := {"y": _height(), "under": _under_feet(0.6)}
	var out: Array = []
	for aim in [Vector3(-5.6, 0, z), Vector3(-7.8, 0, z + signf(z) * 2.6), Vector3(-10.0, 0, 0.0), Vector3(-12.4, 0, -z)]:
		await _stand_body(Vector3(-7.8, floor_y + 0.5, z), 0.8)
		var leg := await _walk_to(Vector3(aim.x, floor_y, aim.z), 2.5)
		await _wait(0.4)
		out.append({"towards": [aim.x, aim.z], "reached": leg.to, "y": _height(), "grounded": (game.body as CharacterBody3D).is_on_floor(), "under": _under_feet(0.6).collider, "floor": int(game.checkpoint)})
	result["pit"] = {"on_the_glass": on_glass, "walks": out}
	_note("a body on the glass can walk out of the shaft again", out.any(func(r): return float(r.y) > -0.1 and int(r.floor) == index), result.pit)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The forest floor's shaft is roofed with glass. From its rim, along the south edge to the next floor's concrete
## ledge (commons/void/cliff_landings.gd), and off the edge above it, on foot.
func _leave_by_the_ledge() -> void:
	var spec: Dictionary = game.building.spec
	var ledge: Dictionary = preload("res://commons/void/cliff_landings.gd").landing(spec, index + 1)
	var edge := float(ledge.side) * float(spec.depth) / 2.0
	var x := float(ledge.x)
	game.health.set_charge(98.1, "probe")
	await _stand_body(Vector3(-7.8, floor_y + 0.3, 3.8), 0.5)
	var south := await _walk_to(Vector3(-7.6, floor_y, 7.6), 4.0)
	var east := await _walk_to(Vector3(x, floor_y, edge - float(ledge.side) * 1.2), 10.0)
	var at_the_edge := _charge()
	var floor_before := int(game.checkpoint)
	var off := await _walk_to(Vector3(x, floor_y, edge + float(ledge.side) * 1.9), 6.0)
	await _wait(1.5)
	result["leave_by_the_ledge"] = {"ledge_x": x, "south": south, "east": east, "charge_at_the_edge": snappedf(at_the_edge, 0.01), "off": off,
		"y_after": _height(), "floor_before": floor_before, "ends_on_floor": int(game.checkpoint), "grounded": (game.body as CharacterBody3D).is_on_floor(),
		"under_feet": _under_feet(0.6), "charge_after": snappedf(_charge(), 0.01), "last_cause": str(game.health.get("last_cause")), "deaths": int(game.get("deaths"))}
	_note("the south ledge takes a walker from the forest floor to the floor below, unharmed", int(game.checkpoint) == floor_before + 1 and _charge() > 95.0, result.leave_by_the_ledge)


## The seven bridges. The longest walk from the south bank that crosses no bridge twice, each bridge walked end to end
## (moves across a land are set, not walked); then one bridge crossed a second time to reach the one left over.
func _seven_bridges() -> void:
	var city = _with("seven-bridges", "bridge_ends")
	if city == null: _note("the seven bridges stand", false); return
	var mount := _mount("seven-bridges")
	var slots: Array = city.SLOTS
	var lands: Array = city.LANDS
	var s0: Dictionary = city.state()
	var active: Array = s0.bridges
	var start: int = int(s0.at_land)
	# depth first: the longest trail from the starting land
	var best: Array = []
	var stack: Array = [[start, []]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var here: int = item[0]
		var trail: Array = item[1]
		if trail.size() > best.size(): best = trail
		for slot in active:
			if slot in trail: continue
			var pair: Array = slots[slot]["pair"]
			if int(pair[0]) == here: stack.append([int(pair[1]), trail + [slot]])
			elif int(pair[1]) == here: stack.append([int(pair[0]), trail + [slot]])
	var at := start
	var log: Array = []
	var metres := 0.0
	var walk_list: Array = best.duplicate()
	var left: Array = []
	for slot in active:
		if slot not in best: left.append(slot)
	# after the trail: one bridge again, to stand on a land of the bridge left over, then that bridge
	var end_land := start
	for slot in best:
		var p: Array = slots[slot]["pair"]
		end_land = int(p[1]) if int(p[0]) == end_land else int(p[0])
	if left.size() == 1:
		var want: Array = slots[left[0]]["pair"]
		for slot in best:
			var p2: Array = slots[slot]["pair"]
			var other := int(p2[1]) if int(p2[0]) == end_land else (int(p2[0]) if int(p2[1]) == end_land else -1)
			if other >= 0 and (other == int(want[0]) or other == int(want[1])):
				walk_list.append(slot)
				walk_list.append(left[0])
				break
	for slot in walk_list:
		var ends: Array = city.bridge_ends(slot)
		var pair: Array = slots[slot]["pair"]
		var near: Vector3 = ends[0]
		var far: Vector3 = ends[1]
		var local: Vector3 = (city as Node3D).to_local(near)
		if not (lands[at] as Rect2).grow(0.6).has_point(Vector2(local.x, local.z)):
			near = ends[1]
			far = ends[0]
		await _stand_body(Vector3(near.x, floor_y + 0.3, near.z), 0.5)
		var leg := await _walk_to(Vector3(far.x, floor_y, far.z), 6.0)
		await _wait(0.5)
		metres += float(leg.path_m)
		at = int(pair[1]) if int(pair[0]) == at else int(pair[0])
		var s: Dictionary = city.state()
		log.append({"bridge": str((s.names as Dictionary).get(slot, slot)) if s.names is Dictionary else str(slot), "slot": slot, "to_land": city.LAND_NAMES[at], "walked_m": leg.path_m,
			"arrived": _flat((game.body as Node3D).global_position, far) < 0.5, "once": int(s.once), "twice_or_more": int(s.twice_or_more), "not_yet": int(s.not_yet), "done": bool(s.done), "work_at_land": int(s.at_land)})
	result["seven_bridges"] = {"as_found": {"bridges": active, "degrees": s0.degrees, "at_land": start, "board": _words(mount, 12)}, "longest_trail_slots": best, "left_over": left,
		"walk": log, "metres_on_bridges": snappedf(metres, 0.01), "board_after": _words(mount, 12), "state_after": city.state()}
	_note("six bridges can be crossed once and the seventh costs a second crossing", best.size() == active.size() - 1 and not log.is_empty() and int(log[-1].not_yet) == 0 and int(log[-1].twice_or_more) >= 1, result.seven_bridges)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The stone river: the way as the work finds it from the south bank, a stone on that way sunk, the way found again,
## and that way walked stone by stone to the north bank.
func _stone_river() -> void:
	var river = _with("stone-river", "route_points")
	if river == null: _note("the stone river stands", false); return
	var mount := _mount("stone-river")
	var first: Array = river.route_points()
	if first.is_empty(): _note("the river offers a way", false, river.state()); return
	var foot: Vector3 = first[0]
	await _stand_body(Vector3(foot.x, floor_y + 0.3, foot.z + 1.3), 1.0)
	var s0: Dictionary = river.state()
	var way0: Array = river.route_points()
	var board0 := _words(mount, 6)
	var sunk: int = river.sink()
	await _wait(2.0)
	var s1: Dictionary = river.state()
	var way1: Array = river.route_points()
	var board1 := _words(mount, 6)
	var charge_before := _charge()
	var metres := 0.0
	var heights: Array = []
	for p in way1:
		var leg := await _walk_to(Vector3((p as Vector3).x, floor_y, (p as Vector3).z), 3.0)
		metres += float(leg.path_m)
		heights.append(_height())
	await _wait(0.8)
	var s2: Dictionary = river.state()
	result["stone_river"] = {"stones": int(s0.stones), "way_before": way0.size(), "stones_on_the_way_before": s0.get("stones_on_the_way"), "board_before": board0, "sunk_cell": sunk,
		"down_after_sinking": s1.down, "way_after": way1.size(), "stones_on_the_way_after": s1.get("stones_on_the_way"), "board_after_sinking": board1,
		"walked_m": snappedf(metres, 0.01), "heights_on_the_way": heights, "ended_at": _on_floor((game.body as Node3D).global_position), "grounded": (game.body as CharacterBody3D).is_on_floor(),
		"crossings_before": int(s0.crossings), "crossings_after": int(s2.crossings), "charge": [snappedf(charge_before, 0.01), snappedf(_charge(), 0.01)], "board_at_the_end": _words(mount, 6)}
	_note("the river is crossed on foot after a stone on the way is sunk", int(s2.crossings) > int(s0.crossings), result.stone_river)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## The body one walks inside (24 x 25 m, over both shafts, with side slabs north and south). The way a walker has
## today: down from the floor above onto the south slab, round the west end to the mouth on the north slab, whether
## the mouth can be stepped into from the slab, and off the north slab's edge onto the next floor's north yard.
func _rhizome() -> void:
	var work = _with("f6_rhizome_inside_17_17", "entrance_point")
	if work == null: _note("the body stands", false); return
	await _wait(6.0)
	var body := game.body as CharacterBody3D
	# The arrival point is inside the body, so the ray that finds the floor found a chamber's floor: take the slab.
	var chamber_floor := floor_y
	floor_y = (game.building.floors[index] as Node3D).global_position.y
	result["floor_under_the_arrival_m"] = snappedf(chamber_floor - floor_y, 0.01)
	var mouth: Vector3 = (work as Node3D).to_global(work.entrance_point())
	var out_dir: Vector3 = ((work as Node3D).global_transform.basis * (work.entrance_dir() as Vector3)).normalized()
	var chambers: Array = []
	var centres: Array = []
	for c in work.cavity_points():
		centres.append((work as Node3D).to_global(c))
		chambers.append(_on_floor((work as Node3D).to_global(c)))
	var edges: Array = work.graph_edges()
	game.health.set_charge(90.0, "probe")
	await _stand_body(Vector3(8.8, floor_y + 0.4, 10.4), 1.5)
	var landing := {"at": _on_floor(body.global_position), "under": _under_feet(1.5), "over": _over_head()}
	var legs: Array = []
	var round_m := 0.0
	var back := mouth + out_dir * 3.0
	for p in [Vector2(8.8, 13.2), Vector2(-13.2, 13.2), Vector2(-13.2, 8.2), Vector2(-14.8, 7.4), Vector2(-14.8, -7.4), Vector2(-13.2, -8.2), Vector2(-13.2, -12.6), Vector2(back.x, back.z)]:
		var leg := await _walk_to(Vector3(p.x, floor_y, p.y), 16.0)
		round_m += float(leg.path_m)
		legs.append({"to": leg.to, "m": leg.path_m, "aimed": [snappedf(p.x, 0.01), snappedf(p.y, 0.01)], "over": _over_head().above_m})
		if body.global_position.y < floor_y - 1.0: break
	var before_the_mouth := {"at": _on_floor(body.global_position), "charge": snappedf(_charge(), 0.01), "metres_round": snappedf(round_m, 0.01)}
	# The mouth is bored at the body's own walking level, and the body stands raised: can a walker step in from the slab?
	var tries: Array = []
	for stand_back in [3.0, 5.0]:
		var from := mouth + out_dir * float(stand_back)
		await _stand_body(Vector3(from.x, floor_y + 0.3, from.z), 0.8)
		var leg_in := await _walk_to(Vector3(mouth.x, floor_y, mouth.z), 6.0)
		tries.append({"from_m_back": stand_back, "to": leg_in.to, "m": leg_in.path_m, "short_of_the_mouth_m": snappedf(_flat(body.global_position, mouth), 0.01), "y": _height(), "over": _over_head().above_m})
	var sill := snappedf(mouth.y - floor_y - MOUTH_R, 0.01)
	await _stand_body(Vector3(back.x, floor_y + 0.3, back.z), 0.8)
	var outside := {"at": _on_floor(body.global_position), "charge": snappedf(_charge(), 0.01)}
	var edge := await _walk_to(Vector3(back.x, floor_y, -13.5), 6.0)
	var floor_before := int(game.checkpoint)
	var off := await _walk_to(Vector3(back.x, floor_y, -15.8), 6.0)
	await _wait(2.5)
	var down := {"edge": edge.to, "off": off.to, "y": _height(), "floor_before": floor_before, "ends_on_floor": int(game.checkpoint), "grounded": body.is_on_floor(), "under": _under_feet(0.8),
		"at": _on_floor(body.global_position), "charge": snappedf(_charge(), 0.01), "last_cause": str(game.health.get("last_cause")), "deaths": int(game.get("deaths"))}
	result["rhizome"] = {"mouth": _on_floor(mouth), "mouth_out_dir": [snappedf(out_dir.x, 0.01), snappedf(out_dir.z, 0.01)], "mouth_sill_above_the_slab_m": sill, "chambers": chambers, "edges": edges,
		"stats": work.build_stats(), "landing_on_the_south_slab": landing, "round_the_west_end": legs, "before_the_mouth": before_the_mouth, "into_the_mouth": tries,
		"outside_again": outside, "off_the_north_slab": down}
	_note("round the body and down by the north slab's edge, unharmed", int(game.checkpoint) == floor_before + 1 and int(game.get("deaths")) == 0 and str(game.health.get("last_cause")) == "movement", result.rhizome)


## A floor whose shaft is roofed: from the shaft's rim along the south edge and off it above the next floor's ledge.
func _south_edge_down() -> void:
	var spec: Dictionary = game.building.spec
	var ledge: Dictionary = preload("res://commons/void/cliff_landings.gd").landing(spec, index + 1)
	var edge := float(ledge.side) * float(spec.depth) / 2.0
	var x := float(ledge.x)
	game.health.set_charge(90.0, "probe")
	await _stand_body(Vector3(-7.8, floor_y + 0.3, 3.8), 0.5)
	var south := await _walk_to(Vector3(-7.6, floor_y, 7.6), 4.0)
	var east := await _walk_to(Vector3(x, floor_y, edge - float(ledge.side) * 1.2), 10.0)
	var at_the_edge := _charge()
	var floor_before := int(game.checkpoint)
	var off := await _walk_to(Vector3(x, floor_y, edge + float(ledge.side) * 1.9), 6.0)
	await _wait(1.5)
	result["south_edge_down"] = {"ledge_x": x, "south": south, "east": east, "charge_at_the_edge": snappedf(at_the_edge, 0.01), "off": off,
		"y_after": _height(), "floor_before": floor_before, "ends_on_floor": int(game.checkpoint), "grounded": (game.body as CharacterBody3D).is_on_floor(),
		"under_feet": _under_feet(0.6), "charge_after": snappedf(_charge(), 0.01), "last_cause": str(game.health.get("last_cause")), "deaths": int(game.get("deaths"))}
	_note("the south edge takes a walker to the floor below, unharmed", int(game.checkpoint) == floor_before + 1 and int(game.get("deaths")) == 0, result.south_edge_down)


func _over_head(reach := 8.0) -> Dictionary:
	var body := game.body as CharacterBody3D
	var hit := body.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(body.global_position + Vector3.UP * 1.0, body.global_position + Vector3.UP * reach, 1))
	if hit.is_empty() or hit.collider == null: return {"collider": "", "above_m": -1.0}
	return {"collider": str((hit.collider as Node).get_path()).split("/FloorContent/")[-1], "above_m": snappedf(float(hit.position.y) - body.global_position.y, 0.01)}


## A way back: stand on ONE, step off to TWO, try to return, step off to THREE; then the plates that build the ways.
func _way_back() -> void:
	var work = _with("way-back", "groups")
	if work == null: _note("the way back stands", false); return
	var mount := _mount("way-back")
	var s0: Dictionary = work.state()
	var board0 := _words(mount, 8)
	var one: Vector3 = work.middle_of("ONE")
	var two: Vector3 = work.middle_of("TWO")
	var three: Vector3 = work.middle_of("THREE")
	await _stand_body(one + Vector3.UP * 0.4, 1.0)
	var on_one := {"y": _height(), "place": str(work.state().place)}
	await _walk_to(Vector3(two.x, floor_y, two.z), 4.0)
	await _wait(0.6)
	var on_two := {"y": _height(), "place": str(work.state().place)}
	var back := await _walk_to(Vector3(one.x, floor_y, one.z), 2.5)
	await _wait(0.4)
	var tried_back := {"y": _height(), "place": str(work.state().place), "reached": _flat((game.body as Node3D).global_position, one) < 0.5, "walk": back}
	await _walk_to(Vector3(two.x, floor_y, two.z), 3.0)
	await _walk_to(Vector3(three.x, floor_y, three.z), 4.0)
	await _wait(0.6)
	var on_three := {"y": _height(), "place": str(work.state().place), "groups": work.groups()}
	# the plate in TWO builds the return to ONE when a body stands still on it
	var plate: Vector3 = work.plate_at("return")
	await _stand_body(plate + Vector3.UP * 0.3, 0.2)
	var waited := 0.0
	while waited < 8.0 and not bool(work.state().return_stands):
		await _wait(0.5)
		waited += 0.5
	var s1: Dictionary = work.state()
	var up := await _walk_to(Vector3(one.x, floor_y, one.z), 5.0)
	await _wait(0.5)
	var after := {"y": _height(), "place": str(work.state().place), "reached_one": _flat((game.body as Node3D).global_position, one) < 0.6, "walk": up}
	result["way_back"] = {"as_found": {"mutuality": s0.mutuality, "groups": s0.groups, "connections": s0.connections, "return_stands": s0.return_stands, "way_up_stands": s0.way_up_stands, "board": board0},
		"on_one": on_one, "stepped_off_to_two": on_two, "tried_to_go_back": tried_back, "stepped_off_to_three": on_three,
		"stood_on_the_plate_in_two_s": waited, "after_the_plate": {"mutuality": s1.mutuality, "groups": s1.groups, "return_stands": s1.return_stands}, "then_walked_to_one": after,
		"board_after": _words(mount, 8)}
	_note("a drop is walked one way, and a return can be built from inside", float(on_two.y) < float(on_one.y) - 0.5 and not bool(tried_back.reached) and bool(s1.return_stands), result.way_back)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


## Making room: the fourth maker walks her line to the drill, asks, and the row rearranges.
func _making_room() -> void:
	var work = _with("making-room", "ask")
	if work == null: _note("the workshop stands", false); return
	var mount := _mount("making-room")
	var s0: Dictionary = work.state()
	var board0 := _words(mount, 14)
	var question: Dictionary = work.question()
	var chair: Vector3 = work.your_chair()
	await _stand_body(Vector3(chair.x, floor_y + 0.3, chair.z), 0.6)
	var ask_at: Vector3 = work.ask_point()
	var to_ask := await _walk_to(Vector3(ask_at.x, floor_y, ask_at.z), 6.0)
	var log: Array = []
	var asked_by_standing := false
	for i in 40:
		await _wait(0.5)
		var s: Dictionary = work.state()
		if i == 7 and int(s.working) == int(s0.working) and s.pairs == s0.pairs:
			log.append({"t": (i + 1) * 0.5, "note": "ask() called by the probe", "accepted": bool(work.ask())})
		elif i == 7:
			asked_by_standing = true
		if i % 4 == 3: log.append({"t": (i + 1) * 0.5, "working": int(s.working), "pairs": s.pairs})
	var drill: Vector3 = work.drill_mat()
	var to_drill := await _walk_to(Vector3(drill.x, floor_y, drill.z), 6.0)
	await _wait(2.5)
	var s2: Dictionary = work.state()
	result["making_room"] = {"as_found": {"arrangement": s0.arrangement, "pairs": s0.pairs, "working": s0.working, "tools": s0.tools, "board": board0}, "question": question,
		"walk_to_ask": to_ask, "asked_by_standing_still": asked_by_standing, "log": log, "walk_to_the_drill": to_drill,
		"after": {"arrangement": s2.arrangement, "pairs": s2.pairs, "working": s2.working}, "board_after": _words(mount, 14)}
	_note("the fourth maker asks and four are working", int(s2.working) == 4, result.making_room)
	await _stand_body(Vector3(0, floor_y + 0.3, 7.6), 0.4)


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
