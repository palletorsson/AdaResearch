# What does the box keep?

Enter the left room and look along its ceiling. A curved field has become square faces and steps. Cross to the other room and walk through its openings toward the centre.

Compare this with Cellular Noise. The field's values and the geometry that receives them are different choices. A larger box can hide a narrow passage; our openings are checked against a standing body. Next, Noise_Space_10 asks how a sampled ground carries a route.

## Build it: the size of the question

The purple shell is the same kind of field cut two ways. BOX CENTRE OCCUPANCY asks each 0.650 m box once, at its centre, and the whole box is there or gone. This study makes both cuts of one field, the boxes and a fine cut every 5 cm, and measures how much of the room the two disagree about.

In your working Void scene, attach `two_cuts.gd` to an empty `Node3D` on a clear patch of slab and run the scene. The script needs no other file: it makes its own marks and one label, and prints what it measured.

**Predict.** At a box of 0.65 m, over how much of the room will the box cut give a different answer from the fine one? Then halve the box. Does the disagreement halve?

<!-- student-code:two_cuts.gd -->
```gdscript
extends Node3D
## One field, two cuts: a box is asked once at its centre and is all there or all gone.
@export var box_step := 0.65        ## metres: the size of the question
@export var seed_value := 42
const ROOM := 7.8
const FINE := 0.05                  ## the fine cut the boxes are compared with


func inside(noise: FastNoiseLite, x: float, z: float) -> bool:
	return noise.get_noise_2d(x, z) > 0.0


func measure() -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.5
	var fine_side := int(round(ROOM / FINE))
	var agree := 0
	var boxed := 0
	var fine := 0
	for i in fine_side:
		for j in fine_side:
			var x := (i + 0.5) * FINE
			var z := (j + 0.5) * FINE
			var by_fine := inside(noise, x, z)
			var by_box := inside(noise, (floorf(x / box_step) + 0.5) * box_step, (floorf(z / box_step) + 0.5) * box_step)
			fine += int(by_fine)
			boxed += int(by_box)
			agree += int(by_fine == by_box)
	var total := float(fine_side * fine_side)
	return {"box_step": box_step, "share_by_fine_cut": snappedf(fine / total, 0.001), "share_by_boxes": snappedf(boxed / total, 0.001), "share_where_the_cuts_disagree": snappedf(1.0 - agree / total, 0.001)}


func _ready() -> void:
	var result := measure()
	var label := Label3D.new()
	label.text = "BOX STEP %.3f m  |  the two cuts disagree over %.1f%% of the room" % [box_step, float(result.share_where_the_cuts_disagree) * 100.0]
	label.position = Vector3(0, 1.6, 0)
	label.pixel_size = 0.004
	add_child(label)
	print("CUTS ", result)
```

**Measure.** As printed: `BOX STEP 0.650 m  |  the two cuts disagree over 17.0% of the room`. With `box_step = 0.325`: 11.1%. With `box_step = 1.3`: 26.0%. Halving the box does not halve the disagreement, because the disagreement lives along the edge and a smaller box still straddles it. The printed result also gives how much of the room is filled by each cut (0.471 by the fine cut; 0.444, 0.479 and 0.500 by the three box sizes): the boxes can be wrong about where without being very wrong about how much. A larger box can hide a narrow passage; this study does not test a body against the openings, and the floor does.
## Build the live 3D disagreement floor and swap the tiling unit

`two_cuts.gd` prints one disagreement percentage on a label. Attach `disagreement_map_3d.gd` to an empty `Node3D` to see *where* the coarse cut disagrees with the fine cut across the whole room (bright magenta fringes around teal agreed solids) and compare square boxes against staggered brick cells and round posts.

<!-- student-code:disagreement_map_3d.gd -->
```gdscript
extends Node3D

@export_range(0.30, 1.30, 0.15) var box_step := 0.65
@export_enum("square_grid", "staggered_bricks", "round_posts") var cut_shape := "square_grid"
@export var seed_value := 42

func _inside(noise: FastNoiseLite, x: float, z: float) -> bool:
	return noise.get_noise_2d(x, z) > 0.0

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.5

	var agree_mat := StandardMaterial3D.new()
	agree_mat.albedo_color = Color(0.22, 0.64, 0.72)
	var diff_mat := StandardMaterial3D.new()
	diff_mat.albedo_color = Color(0.96, 0.26, 0.58)

	var side := 26
	var room := 7.8
	var step := room / float(side)
	var disagree := 0

	for ix in side:
		for iz in side:
			var x := (ix + 0.5) * step
			var z := (iz + 0.5) * step
			var by_fine := _inside(noise, x, z)
			var row_idx := floorf(z / box_step)
			var x_shift := (box_step * 0.5) if (cut_shape == "staggered_bricks" and int(row_idx) % 2 == 1) else 0.0
			var cx := (floorf((x - x_shift) / box_step) + 0.5) * box_step + x_shift
			var cz := (row_idx + 0.5) * box_step
			var by_coarse := _inside(noise, cx, cz)
			if not by_fine and not by_coarse:
				continue
			var mismatch := by_fine != by_coarse
			if mismatch:
				disagree += 1
			var mi := MeshInstance3D.new()
			if cut_shape == "round_posts":
				var c := CylinderMesh.new()
				c.top_radius = step * 0.44
				c.bottom_radius = step * 0.44
				c.height = 0.65 if mismatch else 0.22
				mi.mesh = c
			else:
				var b := BoxMesh.new()
				b.size = Vector3(step * 0.94, 0.65 if mismatch else 0.22, step * 0.94)
				mi.mesh = b
			mi.material_override = diff_mat if mismatch else agree_mat
			mi.position = Vector3(x - room * 0.5, (0.65 if mismatch else 0.22) * 0.5, z - room * 0.5)
			add_child(mi)
	print("Cut %s / step %.2f m / mismatched fine cells: %d" % [cut_shape, box_step, disagree])
```

## Associative re-representation — aligned grid versus staggered bricks and posts

Keep `box_step = 0.65` and switch `cut_shape` from `"square_grid"` to `"staggered_bricks"`. Even with the exact same cell size and the exact same noise field, offsetting every odd row by half a box shifts the magenta error ribbon so narrow channels that had been sealed shut reopen along the new seam — showing that sampling alignment is itself an architectural decision.
