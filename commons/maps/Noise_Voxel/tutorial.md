# Read a decision before changing its source

**Learning elements**

- Occupancy arrays
- Thresholds
- Display cuts

The room builds on Noise_One: one scalar can become displacement or colour. Here it becomes a stored occupancy decision. Four primary works carry different parts of that argument.

1. At **perlin_terrain_sculptor**, keep the initial seed. Press THRESHOLD and compare the field value at the yellow cell with the changing line. Read `contract_occupied` in the book only after noticing which quantity stayed fixed. The button wraps from +0.20 to −0.20.
2. Compare occupied cells with separate pieces. The first count decreases through ascending thresholds; the second need not. A component may split or disappear. This is six-face adjacency, not a route test.
3. Try CUT and inspect the unchanged occupied count. It changes the visible MultiMesh instances. Restore the view, then use CELL to choose another sample.
4. At **science_screen**, follow the yellow coordinate between the score slice and the binary mask. Change threshold at the bench. Inspect a value whose answer changes. Change CELL to view another horizontal layer. SEED then changes the field itself.
5. Approach **voxelnoise** through a ground door in its glass flight enclosure. Find a form shared with the model. Both have 24³ decisions; the physical spacing grows from 0.04 to 1.00 m. Rise in the clear margin, release movement to hover, and approach an opening. Distinguish the occupied set from what a body of your size can traverse. Desktop: look + WASD, Space up, Ctrl down. VR: tilt the left controller and use its stick. Descend and leave through either ground doorway to resume walking.
6. Find **dark_sphere**. Its emission and rotation continue independently. Compare a value used as a varying material strength with a value used in an occupancy test.

For a group, one person controls the bench while others compare the screen and volume. Swap positions. Alone, keep the seed fixed while returning between the three views. The question to carry into Noise_6_Wall is what another receiver can make of a value the threshold rejected.

The full code account is in technical.md. The chapter excerpts are actual source; proposed extensions in critical.md are future experiments, not present controls.

## Build it: move the line, count the floor

The layer floor over shaft B is one layer of the block with a line drawn through its figures: a cell above the line is a cube, a cell below it is the shaft. On the floor one press takes the line from +0.00 to +0.10 and the count from 283 to 169 of 576. This study makes its own 24 by 24 layer and its own line.

In your working Void scene, attach `line_that_decides.gd` to an empty `Node3D` on a clear patch of slab and run the scene. The script needs no other file: it makes its own marks and one label, and prints what it measured.

**Predict.** The line goes up by 0.10. Will the floor lose about a tenth of its cubes? Write down a number. Then predict whether lowering it by 0.10 gives back the same number it took.

<!-- student-code:line_that_decides.gd -->
```gdscript
extends Node3D
## The line that decides: one layer of a field, and a line that turns each figure into a cube or a gap.
@export var line := 0.0             ## a cell above the line is a cube; a cell below it is a gap
@export var layer := 12
@export var seed_value := 31415
const SIDE := 24
const CELL := 0.25


func measure() -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.09
	var there: Array[Vector2i] = []
	var nearest := 9.0
	for x in SIDE:
		for z in SIDE:
			var value := noise.get_noise_3d(x, layer, z)
			nearest = minf(nearest, absf(value - line))
			if value > line:
				there.append(Vector2i(x, z))
	return {"line": line, "cells_there": there.size(), "of": SIDE * SIDE, "closest_call": snappedf(nearest, 0.0001), "cells": there}


func _ready() -> void:
	var result := measure()
	var cubes := MultiMesh.new()
	cubes.transform_format = MultiMesh.TRANSFORM_3D
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * CELL * 0.92
	cubes.mesh = cube
	cubes.instance_count = int(result.cells_there)
	for i in int(result.cells_there):
		var at: Vector2i = result.cells[i]
		cubes.set_instance_transform(i, Transform3D(Basis(), Vector3((at.x - SIDE * 0.5) * CELL, 0.5, (at.y - SIDE * 0.5) * CELL)))
	var body := MultiMeshInstance3D.new()
	body.multimesh = cubes
	add_child(body)
	var label := Label3D.new()
	label.text = "line %+.2f  |  %d of %d cells are there" % [line, int(result.cells_there), int(result.of)]
	label.position = Vector3(0, 1.6, 0)
	label.pixel_size = 0.004
	add_child(label)
	print("LINE ", {"line": line, "cells_there": result.cells_there, "of": result.of, "closest_call": result.closest_call})
```

**Measure.** As printed: `line +0.00  |  259 of 576 cells are there`. With `line = 0.1`: 116. With `line = -0.1`: 436. A tenth on the line took 143 cubes and the same tenth the other way gave 177: the figures crowd near zero, so a small move of the line near zero decides many cells, and not the same many in both directions. `closest_call` in the printed result is how near the nearest figure came to the line (0.0006 here). Your counts are not the floor's 283 and 169, because this is not the floor's field. The question is the same one.
## Associative re-representation — same occupied count, three spatial bodies

`line_that_decides.gd` counts how many of 576 cells stay above `line`. Attach `threshold_forms_3d.gd` to an empty `Node3D` to place a `1.70 m` turquoise standing body inside the exact same occupied mask while swapping the geometry assigned to every surviving cell.

<!-- student-code:threshold_forms_3d.gd -->
```gdscript
extends Node3D

@export var line := 0.0
@export_enum("low_tiles", "tall_pillars", "spheres") var cell_form := "tall_pillars"
@export var seed_value := 31415

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.14
	var side := 14
	var step := 0.42
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.56, 0.80)

	var mesh: Mesh
	var y_center := 0.10
	if cell_form == "tall_pillars":
		var p := BoxMesh.new()
		p.size = Vector3(step * 0.92, 2.0, step * 0.92)
		mesh = p
		y_center = 1.0
	elif cell_form == "spheres":
		var s := SphereMesh.new()
		s.radius = step * 0.48
		s.height = step * 0.96
		mesh = s
		y_center = step * 0.48
	else:
		var b := BoxMesh.new()
		b.size = Vector3(step * 0.94, 0.16, step * 0.94)
		mesh = b
		y_center = 0.08

	var occupied := 0
	for x in side:
		for z in side:
			if noise.get_noise_3d(x, 12, z) > line:
				occupied += 1
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.material_override = mat
				mi.position = Vector3((x - (side - 1) * 0.5) * step, y_center, (z - (side - 1) * 0.5) * step)
				add_child(mi)

	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.24
	cap.height = 1.70
	body.mesh = cap
	body.position = Vector3(0.0, 0.85, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.18, 0.90, 0.78)
	body.material_override = bmat
	add_child(body)
	print("Form %s / line %+.2f / occupied %d of %d" % [cell_form, line, occupied, side * side])
```

Switch `cell_form` across `"low_tiles"`, `"tall_pillars"`, and `"spheres"` at `line = 0.0`. Every mode reports the exact same `occupied` count, yet low tiles form stepping stones over a shaft, tall pillars turn the occupied set into walls that trap shoulders, and spheres open curved diagonal crevices between adjacent cells. Occupancy is only a boolean table until you choose what stands in each `true` slot.
