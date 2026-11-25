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
