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
