# Noise One: follow the receiving operation

**Learning elements**

- Signed-value mappings
- Position offsets
- Colour ranges

Book route: **noisetorus → noiselayers → dark_sphere**. All three are primary. Teach from their actual controls; leave explanations until after the comparison.

1. Watch the two rings, then FREEZE at the current moment. SAMPLE moves matching coordinate probes. Find a negative value and compare inward relief with black colour.
2. REMAP changes negative-to-black clipping into a mapping of the full signed range. The field and relief stay fixed. Return to CLIP to compare.
3. While held, compare AMPLITUDE with FREQUENCY. The former changes displacement gain; the latter changes the coordinates consulted. Resume FREEZE and watch the local time continue.
4. Walk to the basin's south-facing panel. Inspect SUM before LOW, MIDDLE and HIGH. These isolate three supplied noise resources, each followed by the same slope-lowering pass; do not describe them as isolated octave bands.
5. Return to SUM. The terrain restores its complete generated vertex array and matching collision mesh. Compare this collider with the rings' shader-only relief.
6. Leave the rings frozen and observe the orb's continued pulse. Compare sources and recipients without calling every animation noise.

The book's code blocks are excerpts from the actual GDScript. The torus field has a pair-only integer lattice hash and cubic interpolation; the legacy single-ring mode keeps its original floating hash. Two shader stages consult the same field expression at different sampling locations: mesh vertices versus interpolated fragment positions. A marker names a probe coordinate, not an exact fragment-pixel measurement.

In the installed `stand:pair` branch, `_pair_time` advances only while `_pair_frozen` is false. `_apply_pair_params()` sends that value to the shader's `local_time`. Field drift uses `noise_speed`; hue rotation uses `hue_shift_speed`. Both read that one local clock. Freezing only field drift in a reconstruction would leave the hue moving. Predict both effects, hold the pair, then resume without resetting its time.

The terrain's material is violet. Generated vertex colours are not enabled as its albedo. All three authored grids remain, with lower line density and opacity in this compact staging. The inherited large-scale terrain still exists outside `stand:basin`.

Do not promise a brush, octave slider, torus collider, hydraulic erosion, procedural audio, or a walkable 200-metre mountain inside this hall. Headset reach and comfort are still pending. The next question is the occupancy threshold in Noise_Voxel.

## Build it: one value, two receivers

The two rings on the bench take the same field value in two ways: the pale ring as a dent, the dark ring as a colour. The colour ring starts on CLIP, where anything below zero is black. This study takes six samples round a ring and gives each to both receivers.

In your working Void scene, attach `one_value_two_bodies.gd` to an empty `Node3D` on a clear patch of slab and run the scene. The script needs no other file: it makes its own marks and one label, and prints what it measured.

**Predict.** Six samples, CLIP. How many of them will read black? Decide before you run it, then decide what REMAP will do to that count and what a ten times larger `amplitude` will do to it.

<!-- student-code:one_value_two_bodies.gd -->
```gdscript
extends Node3D
## One value, two bodies: six samples round a ring, received once as relief and once as colour.
@export var remap := false          ## false: CLIP (negative to black). true: REMAP (-1..1 to 0..1).
@export var frequency := 14.0
@export var amplitude := 0.02       ## metres of relief for a value of 1
@export var seed_value := 31415
const SAMPLES := 6
const RADIUS := 0.46


func colour_of(value: float) -> float:
	return value * 0.5 + 0.5 if remap else maxf(value, 0.0)


func measure() -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = frequency * 0.1
	var black := 0
	var rows: Array = []
	for i in SAMPLES:
		var angle := TAU * i / SAMPLES
		var value := noise.get_noise_2d(cos(angle) * RADIUS, sin(angle) * RADIUS)
		var colour := colour_of(value)
		if colour <= 0.0:
			black += 1
		rows.append({"value": snappedf(value, 0.001), "relief_m": snappedf(value * amplitude, 0.0001), "colour": snappedf(colour, 0.001)})
	return {"remap": remap, "black_samples": black, "rows": rows}


func _ready() -> void:
	var result := measure()
	for i in SAMPLES:
		var angle := TAU * i / SAMPLES
		var row: Dictionary = result.rows[i]
		for body in 2:                                    # 0: the relief ring, 1: the colour ring
			var bead := MeshInstance3D.new()
			var ball := SphereMesh.new()
			ball.radius = 0.04
			ball.height = 0.08
			bead.mesh = ball
			var reach := RADIUS + (float(row.relief_m) if body == 0 else 0.0)
			bead.position = Vector3(cos(angle) * reach + body * 1.2 - 0.6, 1.2 + sin(angle) * reach, 0)
			var paint := StandardMaterial3D.new()
			var grey := float(row.colour) if body == 1 else 0.8
			paint.albedo_color = Color(grey, grey, grey)
			bead.material_override = paint
			add_child(bead)
	var label := Label3D.new()
	label.text = "%s  |  %d of %d samples read black" % ["REMAP" if remap else "CLIP", int(result.black_samples), SAMPLES]
	label.position = Vector3(0, 2.0, 0)
	label.pixel_size = 0.004
	add_child(label)
	print("ONE_VALUE ", result)
```

**Measure.** As printed the label reads `CLIP  |  2 of 6 samples read black`. Set `remap = true`: `REMAP  |  0 of 6 samples read black`, and the six reliefs have not moved. Set `amplitude = 0.2` on CLIP: the dents are ten times deeper and the count is still 2. The value was never changed. REMAP changed how one receiver takes it; `amplitude` changed how the other does. The installed rings use their own field, so your six values are not theirs; the two operations are.
## Associative re-representation — swap the receiving body, keep the field

`one_value_two_bodies.gd` compares radial denting against greyscale clipping on six beads. Attach `receiver_forms_3d.gd` to an empty `Node3D` to feed the exact same 24-sample Perlin ring into three completely different physical receivers: radial beads, pitching louver planks, or stepped skyline columns.

<!-- student-code:receiver_forms_3d.gd -->
```gdscript
extends Node3D

@export_enum("beads_radial", "tilted_planks", "stacked_columns") var receiver_form := "tilted_planks"
@export var remap := false
@export var amplitude := 0.25
@export var seed_value := 31415

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 1.4
	var samples := 24
	var radius := 1.10

	for i in samples:
		var angle := TAU * float(i) / float(samples)
		var v := noise.get_noise_2d(cos(angle) * radius, sin(angle) * radius)
		var shade := v * 0.5 + 0.5 if remap else maxf(v, 0.0)
		var mi := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.20 + shade * 0.72, 0.34 + shade * 0.50, 0.54 + shade * 0.36)
		mi.material_override = mat

		if receiver_form == "tilted_planks":
			var plank := BoxMesh.new()
			plank.size = Vector3(0.24, 0.55, 0.04)
			mi.mesh = plank
			mi.position = Vector3(cos(angle) * radius, 0.90, sin(angle) * radius)
			mi.rotation.y = -angle + PI * 0.5
			mi.rotation.x = v * amplitude * 4.2
		elif receiver_form == "stacked_columns":
			var h := maxf(0.08, 0.55 + v * amplitude * 2.4)
			var col := BoxMesh.new()
			col.size = Vector3(0.16, h, 0.16)
			mi.mesh = col
			mi.position = Vector3(cos(angle) * radius, h * 0.5, sin(angle) * radius)
		else:
			var sp := SphereMesh.new()
			sp.radius = 0.08
			sp.height = 0.16
			mi.mesh = sp
			var r := radius + v * amplitude
			mi.position = Vector3(cos(angle) * r, 0.90, sin(angle) * r)
		add_child(mi)
```

Keep `seed_value` and `amplitude` fixed and switch `receiver_form` across all three modes. The scalar numbers never change, yet beads only nudge a silhouette, planks tilt into louvers that open or close sightlines across the ring, and columns turn negative readings into low sills you could step over. A noise field does not decide what kind of space appears; the receiving body does.
