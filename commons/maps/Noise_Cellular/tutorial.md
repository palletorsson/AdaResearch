# What remains of a boundary?

Follow the middle aisle to the entrances. Enter the left enclosure and look upward: cellular distance noise changes the curved shell, including its ceiling. Return to the aisle and enter the right-hand cells. Pass from a smaller chamber into the shared centre. Portions of the dividing walls have been removed.

Now walk around the strand structure. Follow one polygon until an edge carries your eye behind another. These are the edges of cells in a volume; the feature points are not the visible knots. The longer cords attach the cropped network to its surroundings.

The open lines carry no collision, while the rooms' visible membranes stop the body. Continue to Box Noise to see what changes when the field is sampled as occupied boxes.

## Build it: walls where two seeds are equally near

The blue shell has no card. Its lines are the places that are as near to one cell's middle as to the next one's. This study scatters seeds in an eight metre room, gives every place to its nearest seed, and stands a post wherever two neighbouring places belong to different seeds.

In your working Void scene, attach `nearest_seed.gd` to an empty `Node3D` on a clear patch of slab and run the scene. The script needs no other file: it makes its own marks and one label, and prints what it measured.

**Predict.** Sixteen seeds. If you use four times as many, will there be four times as much wall?

<!-- student-code:nearest_seed.gd -->
```gdscript
extends Node3D
## Cells from seeds: each place belongs to its nearest seed, and a wall is only where two seeds are equally near.
@export var seeds := 16
@export var seed_value := 98
const SIDE := 48
const ROOM := 8.0


func measure() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var points: Array[Vector2] = []
	for i in seeds:
		points.append(Vector2(rng.randf() * ROOM, rng.randf() * ROOM))
	var owner_of: Array = []
	for x in SIDE:
		for z in SIDE:
			var place := Vector2((x + 0.5) * ROOM / SIDE, (z + 0.5) * ROOM / SIDE)
			var best := 0
			for i in seeds:
				if place.distance_squared_to(points[i]) < place.distance_squared_to(points[best]):
					best = i
			owner_of.append(best)
	var wall: Array[Vector2i] = []
	for x in SIDE - 1:
		for z in SIDE - 1:
			var here: int = owner_of[x * SIDE + z]
			if here != owner_of[(x + 1) * SIDE + z] or here != owner_of[x * SIDE + z + 1]:
				wall.append(Vector2i(x, z))
	return {"seeds": seeds, "wall_places": wall.size(), "of": (SIDE - 1) * (SIDE - 1), "wall_share": snappedf(float(wall.size()) / ((SIDE - 1) * (SIDE - 1)), 0.001), "wall": wall}


func _ready() -> void:
	var result := measure()
	var posts := MultiMesh.new()
	posts.transform_format = MultiMesh.TRANSFORM_3D
	var post := BoxMesh.new()
	post.size = Vector3(ROOM / SIDE, 0.6, ROOM / SIDE)
	posts.mesh = post
	posts.instance_count = int(result.wall_places)
	for i in int(result.wall_places):
		var at: Vector2i = result.wall[i]
		posts.set_instance_transform(i, Transform3D(Basis(), Vector3(at.x * ROOM / SIDE - ROOM * 0.5, 0.3, at.y * ROOM / SIDE - ROOM * 0.5)))
	var body := MultiMeshInstance3D.new()
	body.multimesh = posts
	add_child(body)
	var label := Label3D.new()
	label.text = "%d seeds  |  walls on %.1f%% of the floor" % [seeds, float(result.wall_share) * 100.0]
	label.position = Vector3(0, 1.6, 0)
	label.pixel_size = 0.004
	add_child(label)
	print("CELLS ", {"seeds": seeds, "wall_places": result.wall_places, "of": result.of, "wall_share": result.wall_share})
```

**Measure.** As printed: `16 seeds  |  walls on 14.9% of the floor`. With `seeds = 64`: 30.5%. With `seeds = 4`: 4.3%. Four times the seeds gives about twice the wall each time: the number of cells goes up by four and each cell's edge is half as long. Nothing in the script builds a wall. The posts stand where a comparison changes its answer. On the floor the membranes of the rooms stop a body and the open strands do not; this study has no collision at all.
## Associative re-representation — change the distance rule, keep every seed fixed

`nearest_seed.gd` uses Euclidean straight-line distance (`distance_squared_to`). Attach `voronoi_metrics_3d.gd` to an empty `Node3D` to keep the exact same 16 seed positions while swapping the metric that defines "nearest" — and swapping solid walls for open overhead strands.

<!-- student-code:voronoi_metrics_3d.gd -->
```gdscript
extends Node3D

@export var seeds := 16
@export_enum("euclidean", "manhattan_diamond", "chebyshev_square") var metric := "euclidean"
@export_enum("solid_walls", "open_strands") var partition_form := "solid_walls"
@export var seed_value := 98

func _dist(a: Vector2, b: Vector2) -> float:
	var d := (a - b).abs()
	if metric == "manhattan_diamond":
		return d.x + d.y
	if metric == "chebyshev_square":
		return maxf(d.x, d.y)
	return d.length()

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var room := 7.0
	var side := 36
	var pts: Array[Vector2] = []
	var seed_mat := StandardMaterial3D.new()
	seed_mat.albedo_color = Color(0.98, 0.78, 0.22)
	for _i in seeds:
		var p := Vector2(rng.randf() * room, rng.randf() * room)
		pts.append(p)
		var dot := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.11
		sp.height = 0.22
		dot.mesh = sp
		dot.material_override = seed_mat
		dot.position = Vector3(p.x - room * 0.5, 0.15, p.y - room * 0.5)
		add_child(dot)

	var owners: Array[int] = []
	for x in side:
		for z in side:
			var pos := Vector2((x + 0.5) * room / side, (z + 0.5) * room / side)
			var best := 0
			var best_d := _dist(pos, pts[0])
			for i in range(1, seeds):
				var d := _dist(pos, pts[i])
				if d < best_d:
					best_d = d
					best = i
			owners.append(best)

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.26, 0.72, 0.92) if partition_form == "open_strands" else Color(0.32, 0.44, 0.62)
	var cell := room / float(side)
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(cell, 0.12 if partition_form == "open_strands" else 1.25, cell)
	var y_pos := 1.85 if partition_form == "open_strands" else 0.625

	var count := 0
	for x in side - 1:
		for z in side - 1:
			var here := owners[x * side + z]
			if here != owners[(x + 1) * side + z] or here != owners[x * side + z + 1]:
				count += 1
				var mi := MeshInstance3D.new()
				mi.mesh = wall_mesh
				mi.material_override = wall_mat
				mi.position = Vector3(x * cell - room * 0.5, y_pos, z * cell - room * 0.5)
				add_child(mi)
	print("Metric %s / form %s / boundary cells: %d" % [metric, partition_form, count])
```

Keep `seeds = 16` and `seed_value = 98` fixed so the 16 gold spheres never move. Switch `metric` from `"euclidean"` to `"manhattan_diamond"` and `"chebyshev_square"`: the exact same nearest-neighbour rule turns organic irregular rooms into 45-degree chamfered corridors and stepped orthogonal hallways. Then switch `partition_form` to `"open_strands"` to lift the same decision boundary overhead where a walking body can pass underneath.
