# Test a route, then change its height

**Learning elements — proposed focus**

_The labels below set the revision focus; the existing lesson still needs alignment._

- Terrain sections
- Proposed routes
- Recorded passage

1. Take the entry ramp onto the raised margin. Choose the far pair of posts as the destination and inspect route A before crossing.
2. Try the terrain at HEIGHT .25. Return to the margin and compare the same route at .90. Look back at the automatic pink trace from the margin. It records this body's supported movement, while the gold line remains a proposal; stopping is not proof that every route is blocked. Entry starts a new trail, leaving holds it, and accepted HEIGHT/RESET clears it.
3. RESET from the margin returns .25, route A and sample 1. HEIGHT and RESET refuse while a detected player body remains on the patch. A refused press preserves both ground and trail; it is not queued.
4. Read ground_at in final.md: the fixed noise value becomes 1 + height_scale × edge_weight × value. HEIGHT zero gives a level surface while preserving the field's settings.
5. Follow the .75 m transition towards the margin. The edge envelope makes the noise contribution zero at the boundary. This is an authored access condition.
6. Select ROUTE B. Compare its section length and steepest sampled segment with A. The ground, collider and pink trail do not change. A longer proposed path may still be steeper.
7. SAMPLE selects five positions along the chosen section. Match the yellow marker on the plot with the marker on the actual ground. The readout distinguishes the raw field, edge weight and mesh height.
8. Read the mesh/collision passage. Each triangle is shared between visibility and collision; between vertices, the finite triangle can differ from a newly queried noise value.
9. From the margin, enter SMALLER. Walk on the unchanged surface at one-eighth size; look for its sampled triangles and compare a ripple with your new eye height. Find the small pink RETURN doorway beneath its beacon to regain the previous size on the margin.
10. Look for an overhang, then move to another view. One height per x/z cannot represent both a cave floor and roof there. Recall Noise Voxel's occupied volume.
11. Watch the retained orb when resetting terrain. Its independent pulse continues. Carry this distinction to the generator comparison in Noise_Perlin_Simplex.

The desktop input tests use the real DesktopPlayer rig with synthetic events. Headset movement, comfort, controller reach and Quest performance remain for the later headset session.

## Build it: a route as a drawing and as ground

The card on this floor gives the yellow route as `section 8.00 m | steepest segment 0.0 deg` on the flat skin, and says the route is a proposal. This study lays the same eight metres over a field of its own and lets you give the field a height.

In your working Void scene, attach `route_height.gd` to an empty `Node3D` on a clear patch of slab and run the scene. The script needs no other file: it makes its own marks and one label, and prints what it measured.

**Predict.** `height` is 0. The rings on the floor say the ground rises and falls. What will the steepest segment be? Then give the field one metre of height, and then two. Will the steepest segment at two be twice the one at one?

<!-- student-code:route_height.gd -->
```gdscript
extends Node3D
## A route over a field: the same eight metres as a drawing (height 0) and as ground.
@export var height := 0.0           ## metres of ground for a field value of 1. 0 is the flat skin.
@export var seed_value := 31415
const LENGTH := 8.0
const STEPS := 16


func measure() -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.25
	var run := LENGTH / STEPS
	var steepest := 0.0
	var climbed := 0.0
	var heights: Array = []
	for i in STEPS + 1:
		heights.append(noise.get_noise_2d(0.0, -4.0 + i * run) * height)
	for i in STEPS:
		var rise: float = heights[i + 1] - heights[i]
		steepest = maxf(steepest, absf(rad_to_deg(atan2(rise, run))))
		climbed += maxf(rise, 0.0)
	return {"height": height, "steepest_segment_deg": snappedf(steepest, 0.1), "metres_climbed": snappedf(climbed, 0.001), "heights": heights}


func _ready() -> void:
	var result := measure()
	for i in STEPS + 1:
		var stone := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.4, 0.05, LENGTH / STEPS * 0.9)
		stone.mesh = box
		stone.position = Vector3(0, 0.05 + float(result.heights[i]), -4.0 + i * LENGTH / STEPS)
		add_child(stone)
	var label := Label3D.new()
	label.text = "HEIGHT %.2f  |  section %.2f m  |  steepest segment %.1f deg" % [height, LENGTH, float(result.steepest_segment_deg)]
	label.position = Vector3(0, 1.6, 0)
	label.pixel_size = 0.004
	add_child(label)
	print("ROUTE ", {"height": height, "steepest_segment_deg": result.steepest_segment_deg, "metres_climbed": result.metres_climbed})
```

**Measure.** As printed: `HEIGHT 0.00  |  section 8.00 m  |  steepest segment 0.0 deg`, the floor's own reading. With `height = 1.0` the steepest of the sixteen segments is 26.1 degrees and the route climbs 0.835 m in all. With `height = 2.0` the climb doubles to 1.671 m and the steepest segment is 44.4 degrees, not 52: a slope is an angle, and angles do not double with heights. The stones in the scene are a picture of the route, without collision. Whether a body can walk a slope is a separate test that this study does not make.
