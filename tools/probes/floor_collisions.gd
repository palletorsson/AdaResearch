extends SceneTree
## WHICH WORKS ON A FLOOR REALLY RUN INTO ONE ANOTHER.
## Palle, 2026-11-28, over the arranger's plan of floor 4: "Can you look for artifacts that overlap and check if they
## work in 3d or if they are colliding? Maybe we can use virtual temporal colliders to make the room look good?"
##
## The arranger (tools/void_arrange.py) sees a floor from above, one box a work. Two boxes that overlap there may be
## a thing standing in another's open frame, a thing on a plinth, or two bodies pushed through each other; the plan
## cannot tell which. So for the length of this probe every PART of every work gets a TEMPORARY COLLIDER made from
## its own mesh, in the world it stands in, on a collision layer nothing else uses:
##   - its real surface, triangle by triangle (a frame stays open, a net stays a net), as a static body;
##   - its convex hull, as the shape that is asked "what do you touch?".
## Part a of one work and part b of another INTERSECT when a's hull touches b's surface AND b's hull touches a's
## surface. One of the two alone means one sits inside the other's outline without meeting its surface: NESTED, and
## six rays from its middle say whether it stands in an opening or is shut in on all sides (ENCLOSED). How deep an
## intersection goes is read from the engine's own contact points. The colliders are freed at the end; nothing on
## the floor is moved and nothing is written but the report.
##
##   python tools/run_floor_probe.py <Map> floor_collisions.gd collisions.json <folder> --no-opening --opera-quiet
##   python tools/floor_collisions_plan.py ada_run/improve/<folder>/collisions.json     (draws it)
##
## A work is a row of the floor file (an artifact or a prop); "(building)" is the floor's own columns, rims and
## rails, without its slab. Skipped as parts: grounds (flat things of 60 m2 or more: everything stands on them),
## labels, lights, particles, and whatever hangs wholly above 3.2 m (the ceiling's services). A mesh drawn in lines or
## of more than 20,000 triangles is boxed instead, and its name ends in ~.

const VERSION := 3              # of what the report holds: tools/void_floor_check.py runs a floor again when this moves
const LAYER := 1 << 28          # the temporary colliders
const LAYER_ONE := 1 << 29      # one of them, singled out to measure a depth
const GROUND_M2 := 60.0
const MAX_TRIANGLES := 20000
const MAX_INSTANCES := 400
const TOUCH_M := 0.02           # shallower than this is two things resting against each other
const SERVICES_FROM_M := 3.2    # parts that begin above this are ceiling services

var folder := "res://ada_run/floor_collisions"
var game: Node
var index := 0
var content: Node3D
var floor_y := 0.0
var holder: Node3D
var space: PhysicsDirectSpaceState3D
var owners: Array = []          # {id, kind, artifact, parts: [int], lo, hi, skipped: []}
var parts: Array = []           # {owner, name, hull: ConvexPolygonShape3D, body: StaticBody3D, lo, hi, boxed}
var part_of_body: Dictionary = {}   # body RID -> part index
var _faces: Dictionary = {}         # mesh -> its triangles, read once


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
	for i in 900: await physics_frame
	var eye := root.get_camera_3d()
	content = game.building.content.roots[index] as Node3D
	var ground := eye.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.global_position, eye.global_position + Vector3.DOWN * 4.0, 1))
	floor_y = float(ground.position.y) if not ground.is_empty() else eye.global_position.y - 1.6
	space = eye.get_world_3d().direct_space_state
	holder = Node3D.new(); holder.name = "TemporaryColliders"; root.add_child(holder)

	# every row of this floor, and the building's own parts
	var prefix := "%d/" % index
	for table in [["artifact", game.building.content.exhibits], ["prop", game.building.content.props]]:
		for key in (table[1] as Dictionary):
			if not str(key).begins_with(prefix): continue
			var node := (table[1] as Dictionary)[key] as Node3D
			if is_instance_valid(node): _own(str(key).trim_prefix(prefix), str(table[0]), node, [])
	# the building's own: the storey (landings, rims, rails) and its detail (the columns), without the works on it
	var storey: Node = game.building.floors[index]
	_own("(building)", "building", storey as Node3D, [content])
	if game.building.has_method("detail_root"):
		var detail: Node = game.building.call("detail_root", index)
		if is_instance_valid(detail) and detail != storey and not storey.is_ancestor_of(detail):
			_own("(columns)", "building", detail as Node3D, [content])
	for i in 4: await physics_frame   # the new bodies are in the broadphase

	# what each part's hull touches, among the surfaces of other works
	var touched: Array = []
	for p in parts.size():
		touched.append(_touched_by(p))
	var hits: Dictionary = {}   # "a|b" (owner indices, a < b) -> [{pa, pb, both}]
	for p in parts.size():
		for q in (touched[p] as Dictionary):
			if int(q) < p and (touched[int(q)] as Dictionary).has(p): continue   # the pair is filed once, from its lower part
			var both: bool = (touched[int(q)] as Dictionary).has(p)
			var a: int = parts[p].owner; var b: int = parts[int(q)].owner
			var key := "%d|%d" % [mini(a, b), maxi(a, b)]
			if not hits.has(key): hits[key] = []
			# p's hull holds some of q's surface: if that is all, q is the one inside
			(hits[key] as Array).append({"pa": p if a < b else int(q), "pb": int(q) if a < b else p, "both": both, "inner": int(q)})
	# every pair of works whose boxes overlap seen from above, with what the parts say
	var pairs: Array = []
	for a in owners.size():
		for b in range(a + 1, owners.size()):
			var A: Dictionary = owners[a]; var B: Dictionary = owners[b]
			if (A.parts as Array).is_empty() or (B.parts as Array).is_empty(): continue
			var over_x: float = minf(A.hi.x, B.hi.x) - maxf(A.lo.x, B.lo.x)
			var over_z: float = minf(A.hi.z, B.hi.z) - maxf(A.lo.z, B.lo.z)
			var key := "%d|%d" % [a, b]
			if (over_x <= 0.0 or over_z <= 0.0) and not hits.has(key): continue
			if A.kind == "building" or B.kind == "building":
				if not hits.has(key): continue   # the building's box is the whole floor
			var over_y: float = minf(A.hi.y, B.hi.y) - maxf(A.lo.y, B.lo.y)
			var entry := {"a": A.id, "b": B.id, "plan_overlap_m2": snappedf(maxf(over_x, 0.0) * maxf(over_z, 0.0), 0.01), "height_overlap_m": snappedf(over_y, 0.01), "verdict": "", "depth_m": 0.0, "where": [], "parts": []}
			if not hits.has(key):
				entry.verdict = "apart in height" if over_y <= 0.0 else "boxes only"
			else:
				var crossing: Array = (hits[key] as Array).filter(func(h): return h.both)
				if crossing.is_empty():
					# one inside the other's outline, surfaces apart: in an opening, or shut in?
					var shut := 0; var asked := 0
					for h in (hits[key] as Array).slice(0, 12):
						var inner: int = h.inner; var outer: int = h.pb if inner == h.pa else h.pa
						asked += 1
						if _shut_in(inner, int(parts[outer].owner)) >= 5: shut += 1
					entry.verdict = "enclosed" if shut > 0 else "nested"
					entry.parts = (hits[key] as Array).slice(0, 4).map(func(h): return [parts[h.pa].name, parts[h.pb].name])
				else:
					var deepest := 0.0; var at := Vector3.ZERO
					crossing.sort_custom(func(x, y): return _least_overlap(x.pa, x.pb) > _least_overlap(y.pa, y.pb))
					for h in crossing.slice(0, 10):   # the ten part pairs whose boxes overlap most are measured
						var d: Dictionary = await _depth(h.pa, h.pb)
						if float(d.depth) > deepest: deepest = float(d.depth); at = d.at
						(entry.parts as Array).append([parts[h.pa].name, parts[h.pb].name, snappedf(float(d.depth), 0.001)])
					entry.depth_m = snappedf(deepest, 0.001)
					# how far work a would have to go, along x, along z or straight up, for none of the crossing parts' boxes
					# to overlap any more (b the other way): a first guess for a move, to be checked by running again.
					# For one pair the way out toward + is hb - la and toward - is ha - lb. A part lying INSIDE the other
					# along an axis has to cross all of it; the SIZE of their overlap, which VERSION 2 gave, is shorter than
					# that (a riser inside a scaffold: 14 cm of overlap, 39 cm to get out), and eleven moves made from it
					# left their pair intersecting. Every pair has to clear the same way, so the largest of each; then the
					# shorter of the two ways, signed.
					var plus := Vector3.ZERO; var minus := Vector3.ZERO
					for h in crossing:
						var la: Vector3 = parts[h.pa].lo; var ha: Vector3 = parts[h.pa].hi; var lb: Vector3 = parts[h.pb].lo; var hb: Vector3 = parts[h.pb].hi
						plus = plus.max(hb - la)
						minus = minus.max(ha - lb)
					entry["clear_a"] = {"x": snappedf(plus.x if plus.x <= minus.x else -minus.x, 0.01), "y": snappedf(plus.y if plus.y <= minus.y else -minus.y, 0.001),
						"z": snappedf(plus.z if plus.z <= minus.z else -minus.z, 0.01)}
					entry.where = _on_floor(at)
					entry.verdict = "touching" if deepest < TOUCH_M else "intersecting"
					entry["part_pairs"] = crossing.size()
			pairs.append(entry)
	pairs.sort_custom(func(x, y): return float(x.depth_m) > float(y.depth_m))
	var out_owners: Array = []
	for o in owners:
		if (o.parts as Array).is_empty() and (o.skipped as Array).is_empty(): continue
		var lo: Vector3 = content.to_local(o.lo) if (o.parts as Array).size() > 0 else Vector3.ZERO
		var hi: Vector3 = content.to_local(o.hi) if (o.parts as Array).size() > 0 else Vector3.ZERO
		out_owners.append({"id": o.id, "kind": o.kind, "artifact": o.artifact, "parts": (o.parts as Array).size(), "skipped": o.skipped, "services_left_out": int(o.get("services", 0)),
			"box": [snappedf(minf(lo.x, hi.x), 0.01), snappedf(minf(lo.z, hi.z), 0.01), snappedf(maxf(lo.x, hi.x), 0.01), snappedf(maxf(lo.z, hi.z), 0.01)],
			"bottom": snappedf(o.lo.y - floor_y, 0.01) if (o.parts as Array).size() > 0 else 0.0, "top": snappedf(o.hi.y - floor_y, 0.01) if (o.parts as Array).size() > 0 else 0.0})
	var counts := {}
	for e in pairs: counts[e.verdict] = int(counts.get(e.verdict, 0)) + 1
	var result := {"probe": VERSION, "floor": index, "map": str(game.building.content.data.floors[index].map), "works": out_owners, "parts": parts.size(), "pairs": pairs, "counts": counts}
	var file := FileAccess.open(folder.path_join("collisions.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "  ")); file.close()
	holder.queue_free()
	print("FLOOR_COLLISIONS floor %d %s: %d works, %d parts, %s" % [index, str(result.map), out_owners.size(), parts.size(), str(counts)])
	for e in pairs:
		if e.verdict == "intersecting": print("  INTERSECTING %.0f cm  %s  x  %s  at %s" % [float(e.depth_m) * 100.0, e.a, e.b, str(e.where)])
	quit(0)


## A work and its parts. `apart_from`: subtrees that are other works (the floor's content, seen from the building).
func _own(id: String, kind: String, node: Node3D, apart_from: Array) -> void:
	var o := {"id": id, "kind": kind, "artifact": "", "parts": [], "lo": Vector3(INF, INF, INF), "hi": Vector3(-INF, -INF, -INF), "skipped": []}
	for child in node.get_children():
		if str(child.name) == "Artifact" and child.scene_file_path != "": o.artifact = str(child.scene_file_path).get_file().get_basename()
	var me := owners.size(); owners.append(o)
	var nodes: Array = [node] + node.find_children("*", "", true, false)
	for n in nodes:
		if apart_from.any(func(other): return other == n or (other as Node).is_ancestor_of(n)): continue
		if not (n is GeometryInstance3D) or not (n as Node3D).is_visible_in_tree(): continue
		if n is Label3D or n is SpriteBase3D or n is GPUParticles3D or n is CPUParticles3D: continue
		if (n as VisualInstance3D).layers == 0: continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			_part(me, str(n.name), (n as MeshInstance3D).mesh, (n as Node3D).global_transform)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null and (n as MultiMeshInstance3D).multimesh.mesh != null:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			var count: int = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			if count > MAX_INSTANCES: (o.skipped as Array).append("%s: %d of %d instances" % [n.name, MAX_INSTANCES, count])
			for i in mini(count, MAX_INSTANCES):
				_part(me, "%s[%d]" % [n.name, i], mm.mesh, (n as Node3D).global_transform * mm.get_instance_transform(i))
		elif n is CSGShape3D and (n as CSGShape3D).is_root_shape() and n.has_method("bake_static_mesh"):
			var baked: Mesh = n.call("bake_static_mesh")
			if baked != null: _part(me, str(n.name), baked, (n as Node3D).global_transform)


## One part: its temporary colliders, in the world.
func _part(me: int, part_name: String, mesh: Mesh, xf: Transform3D) -> void:
	var o: Dictionary = owners[me]
	var box := mesh.get_aabb()
	var faces: PackedVector3Array
	var boxed := false
	if not _faces.has(mesh): _faces[mesh] = mesh.get_faces()
	var local: PackedVector3Array = _faces[mesh]
	if local.is_empty() or local.size() > MAX_TRIANGLES * 3:
		# drawn in lines, or too many triangles to walk here: its box stands in for it, and its name says so (~)
		boxed = true
		if not local.is_empty(): (o.skipped as Array).append("%s: %d triangles, boxed" % [part_name, local.size() / 3])
		local = _box_faces(box); part_name += "~"
	faces.resize(local.size())
	var lo := Vector3(INF, INF, INF); var hi := Vector3(-INF, -INF, -INF)
	for i in local.size():
		var v: Vector3 = xf * local[i]
		faces[i] = v; lo = lo.min(v); hi = hi.max(v)
	var size := hi - lo
	# of the building: not the slab underfoot, nor the one overhead
	if o.kind == "building" and (hi.y <= floor_y + 0.05 or lo.y >= floor_y + 5.0): return
	# what hangs wholly above reach is the ceiling's services (the works of one station share a distribution box
	# at 4.8 m, each mount with its own copy of it in the same place): not a work running into a work
	if lo.y >= floor_y + SERVICES_FROM_M:
		o["services"] = int(o.get("services", 0)) + 1; return
	if size.x * size.z >= GROUND_M2 and kind_is_ground(size):
		(o.skipped as Array).append("%s: a ground of %.0f m2" % [part_name, size.x * size.z]); return
	if maxf(size.x, maxf(size.y, size.z)) < 0.004: return   # a speck
	var surface := ConcavePolygonShape3D.new(); surface.backface_collision = true; surface.set_faces(faces)
	var body := StaticBody3D.new(); body.collision_layer = LAYER; body.collision_mask = 0
	var cs := CollisionShape3D.new(); cs.shape = surface; body.add_child(cs); holder.add_child(body)
	var hull := ConvexPolygonShape3D.new()
	var stride: int = maxi(1, faces.size() / 1200)
	var points := PackedVector3Array()
	for i in range(0, faces.size(), stride): points.append(faces[i])
	# a flat part (a pane, a card) has no hull: it is given two millimetres either side
	var thin := Vector3.ZERO
	if box.size.x < 0.001: thin = xf.basis.x.normalized()
	elif box.size.y < 0.001: thin = xf.basis.y.normalized()
	elif box.size.z < 0.001: thin = xf.basis.z.normalized()
	if thin != Vector3.ZERO:
		var flat := points.duplicate(); points = PackedVector3Array()
		for v in flat: points.append(v + thin * 0.002); points.append(v - thin * 0.002)
	hull.points = points
	part_of_body[body.get_rid()] = parts.size()
	(o.parts as Array).append(parts.size())
	o.lo = (o.lo as Vector3).min(lo); o.hi = (o.hi as Vector3).max(hi)
	parts.append({"owner": me, "name": part_name, "hull": hull, "body": body, "lo": lo, "hi": hi, "boxed": boxed})


## A big flat thing everything stands on.
func kind_is_ground(size: Vector3) -> bool:
	return size.y < 0.6


func _box_faces(box: AABB) -> PackedVector3Array:
	var c: Array = []
	for i in 8: c.append(box.get_endpoint(i))
	var out := PackedVector3Array()
	for t in [[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]]:
		for i in t: out.append(c[i])
	return out


## The parts of OTHER works whose surface part p's hull touches: {part index: true}.
func _touched_by(p: int) -> Dictionary:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = parts[p].hull; q.transform = Transform3D.IDENTITY; q.collision_mask = LAYER
	q.collide_with_bodies = true; q.collide_with_areas = false; q.margin = 0.0
	var mine: Array[RID] = []
	for i in (owners[parts[p].owner].parts as Array): mine.append((parts[i].body as StaticBody3D).get_rid())
	q.exclude = mine
	var out := {}
	for hit in space.intersect_shape(q, 256):
		if part_of_body.has(hit.rid): out[int(part_of_body[hit.rid])] = true
	return out


## How deep part a's hull is in part b's surface, and where: the engine's own contact points.
func _depth(a: int, b: int) -> Dictionary:
	var body: StaticBody3D = parts[b].body
	body.collision_layer = LAYER_ONE
	await physics_frame
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = parts[a].hull; q.transform = Transform3D.IDENTITY; q.collision_mask = LAYER_ONE; q.margin = 0.0
	var pts: Array = space.collide_shape(q, 32)
	body.collision_layer = LAYER
	var depth := 0.0; var at := Vector3.ZERO
	for i in range(0, pts.size() - 1, 2):
		var d: float = (pts[i] as Vector3).distance_to(pts[i + 1])
		if d >= depth: depth = d; at = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) / 2.0
	if pts.is_empty(): at = ((parts[a].lo as Vector3) + (parts[a].hi as Vector3)) / 2.0
	# a hull sunk deeper than the engine reports contacts for: no deeper than the two boxes overlap
	return {"depth": minf(depth, _least_overlap(a, b)), "at": at}


## The least of the three overlaps of two parts' world boxes: an upper bound on how far to part them.
func _least_overlap(a: int, b: int) -> float:
	var lo: Vector3 = (parts[a].lo as Vector3).max(parts[b].lo); var hi: Vector3 = (parts[a].hi as Vector3).min(parts[b].hi)
	return maxf(0.0, minf(hi.x - lo.x, minf(hi.y - lo.y, hi.z - lo.z)))


## Of six rays from the middle of part p, how many meet a surface of the work `other` within four metres.
func _shut_in(p: int, other: int) -> int:
	var from: Vector3 = ((parts[p].lo as Vector3) + (parts[p].hi as Vector3)) / 2.0
	var n := 0
	for dir in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var ray := PhysicsRayQueryParameters3D.create(from, from + dir * 4.0, LAYER)
		ray.hit_back_faces = true; ray.hit_from_inside = false
		var hit := space.intersect_ray(ray)
		if not hit.is_empty() and part_of_body.has(hit.rid) and int(parts[int(part_of_body[hit.rid])].owner) == other: n += 1
	return n


func _on_floor(p: Vector3) -> Array:
	var q := content.to_local(p)
	return [snappedf(q.x, 0.01), snappedf(p.y - floor_y, 0.01), snappedf(q.z, 0.01)]
