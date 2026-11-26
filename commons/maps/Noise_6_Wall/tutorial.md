# Noise 6 Wall — hold, accumulate, dress

**Learning elements**

- Layered fields
- Colour composition
- Appearance and support

1. Enter through either side door. Look along the floor towards the other opening and notice the cloud finish on the room's sphere.
2. Turn to the panel on the inner wall and press FREEZE. Compare the current moment before and after the press; it should hold without jumping to time zero.
3. Press DRESS while staying inside the room. Compare greyscale cloud accumulation with the full pink material. Check the same doorway and floor; the controls change material parameters, not collision.
4. At the panel, compare the fixed 1/2/4/6 windows. Press LAYERS to carry each cumulative bound into the enclosure. Keep BASIS and the moment fixed for this comparison.
5. Read the loop below. Each term folds noise through abs, adds a weighted magnitude, halves amplitude and doubles frequency. The sine/cosine offsets are held by the same local clock.

```glsl
    for (int i = 0; i < layers; i++) {
        vec2 animated_pos = pos * frequency;
        animated_pos.x += sin(t * 0.3 + pos.y * 0.5) * 0.3;
        animated_pos.y += cos(t * 0.2 + pos.x * 0.3) * 0.2;

        value += amplitude * abs(noise2d(animated_pos));
        amplitude *= 0.5;
        frequency *= 2.0;
    }
```

The first weight is .5 and the frequency is 1. The cumulative weights are .5, .75, .9375 and .984375. These are not predicted brightness values: each term has its own sampled magnitude, followed by gain and clipping.

With BASIS, coordinates and time held fixed, the first term is identical in all four sums: changing `layers` extends the same loop. Later terms can still move the resulting maxima and displayed boundaries. The windows recompute different cumulative sums; they do not recover component values from a finished sum. Predict a change before increasing LAYERS, compare the held windows, then restore the previous count.

6. Change BASIS separately. The control cycles the implementations Perlin → Value → Cellular → Simplex → Perlin. Return to Perlin at the held moment. There is no exposed seed control.
7. Restore the dress. The complete finish adds an independent four-term turbulence calculation, density, smoothstep, colour, corner/edge shading, roughness and lighting-normal variation. Reducing LAYERS does not disable that second calculation.
8. Follow a cloud towards a door or corner. Each quad restarts its UV chart; the sphere has another chart. A shared procedure does not guarantee continuity between those surfaces.
9. Watch the independent dark orb while the room is held. Resume with FREEZE again. The room continues from its held phase; the orb has been advancing throughout.

Both shaders expose the same cloud term bound and sum-only mode. The comparison patches always show the sum at gain 2, while DRESS selects what the enclosure and its sphere wear. The actual desktop pointer operates all four controls in the accepted rendered run. The current panel is at (6,4), facing into the room; earlier entrance photographs describe the previous placement. Human VR reach and comfort remain for the deferred headset session.

Next: Noise_Inside_Noise. Keep the distinction between changing the value returned at a coordinate and changing the coordinate at which the question is asked.

## Build it: six terms, each worth half the last

At the east end the cloud on the wall is taken apart into six terms. Each is shown alone and brightened, the sixth `32 times brighter than it counts`. This study adds the same six terms, each twice as fine and at half the weight, and measures how much each one actually moves the sum.

In your working Void scene, attach `six_terms.gd` to an empty `Node3D` on a clear patch of slab and run the scene. The script needs no other file: it makes its own marks and one label, and prints what it measured.

**Predict.** The first term counts for 1/2 and the sixth for 1/64. By how much does the sixth move the wall, compared with the first? And what does the weight add up to after six?

<!-- student-code:six_terms.gd -->
```gdscript
extends Node3D
## Six terms of one cloud: each twice as fine as the last and counting for half as much.
@export_range(1, 6) var terms := 6
@export var seed_value := 31415
const PATCH := 32


func term(noise: FastNoiseLite, index: int, x: float, z: float) -> float:
	var scale := pow(2.0, index)
	return noise.get_noise_2d(x * scale, z * scale) / (2.0 * scale)      # weight 1/2, 1/4, 1/8 ...


func measure() -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.05
	var share: Array = []
	var weight := 0.0
	for index in terms:
		var squares := 0.0
		for x in PATCH:
			for z in PATCH:
				squares += pow(term(noise, index, x, z), 2.0)
		share.append(snappedf(sqrt(squares / (PATCH * PATCH)), 0.0001))
		weight += 1.0 / pow(2.0, index + 1)
	return {"terms": terms, "weight_sum": snappedf(weight, 0.0001), "rms_of_each_term": share}


func _ready() -> void:
	var result := measure()
	for index in terms:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.3, maxf(float(result.rms_of_each_term[index]) * 12.0, 0.005), 0.3)
		bar.mesh = box
		bar.position = Vector3(index * 0.45 - 1.1, 0.8 + box.size.y * 0.5, 0)
		add_child(bar)
	var label := Label3D.new()
	label.text = "SUM OF %d  |  weight %.3f" % [terms, float(result.weight_sum)]
	label.position = Vector3(0, 2.0, 0)
	label.pixel_size = 0.004
	add_child(label)
	print("TERMS ", result)
```

**Measure.** As printed: `SUM OF 6  |  weight 0.984`, and the printed result lists the size of each term's contribution: 0.0908, 0.0427, 0.0213, 0.0110, 0.0057, 0.0029. Each is about half the one before, and the sixth is a thirty-first of the first, which is why the floor has to show it 32 times too bright. Set `terms = 1` (weight 0.5) and `terms = 5` (0.969): the fifth and sixth together add less than 0.05 of weight. The bars in the scene are those six sizes.
## Associative re-representation — smooth cloud, terraced blocks, or angled slats

`six_terms.gd` bars measure each octave's RMS energy. Attach `octave_forms_3d.gd` to an empty `Node3D` to render the live six-term accumulated field across an 18x18 surface and swap how that single sum takes physical form.

<!-- student-code:octave_forms_3d.gd -->
```gdscript
extends Node3D

@export_range(1, 6) var terms := 6
@export_enum("smooth_sheet", "stepped_cubes", "tilted_slats") var surface_form := "smooth_sheet"
@export var seed_value := 31415

func _sample_sum(noise: FastNoiseLite, x: float, z: float) -> float:
	var value := 0.0
	var amp := 0.5
	var freq := 1.0
	for _i in terms:
		value += amp * absf(noise.get_noise_2d(x * freq, z * freq))
		amp *= 0.5
		freq *= 2.0
	return value

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.18
	var n := 18
	var step := 0.22

	if surface_form == "smooth_sheet":
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts: Array[Array] = []
		for ix in n:
			var row: Array[Vector3] = []
			for iz in n:
				var x := (ix - (n - 1) * 0.5) * step
				var z := (iz - (n - 1) * 0.5) * step
				row.append(Vector3(x, _sample_sum(noise, float(ix), float(iz)) * 1.4, z))
			pts.append(row)
		for ix in n - 1:
			for iz in n - 1:
				var a: Vector3 = pts[ix][iz]
				var b: Vector3 = pts[ix + 1][iz]
				var c: Vector3 = pts[ix + 1][iz + 1]
				var d: Vector3 = pts[ix][iz + 1]
				st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
				st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
		st.generate_normals()
		var sheet := MeshInstance3D.new()
		sheet.mesh = st.commit()
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(0.86, 0.44, 0.68)
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		sheet.material_override = sm
		add_child(sheet)
		return

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.44, 0.68)
	for ix in n:
		for iz in n:
			var s := _sample_sum(noise, float(ix), float(iz))
			var x := (ix - (n - 1) * 0.5) * step
			var z := (iz - (n - 1) * 0.5) * step
			var mi := MeshInstance3D.new()
			mi.material_override = mat
			if surface_form == "tilted_slats":
				var slat := BoxMesh.new()
				slat.size = Vector3(step * 0.90, 0.04, step * 0.90)
				mi.mesh = slat
				mi.position = Vector3(x, 0.5 + s * 0.6, z)
				mi.rotation.x = s * 1.8
			else:
				var h := maxf(0.06, s * 1.4)
				var cube := BoxMesh.new()
				cube.size = Vector3(step * 0.94, h, step * 0.94)
				mi.mesh = cube
				mi.position = Vector3(x, h * 0.5, z)
			add_child(mi)
```

Compare `terms = 1` versus `terms = 6` across all three `surface_form` modes. On `"smooth_sheet"` the fifth and sixth terms add fine creases along ridges; on `"stepped_cubes"` those tiny high-frequency perturbations barely alter discrete terrace height; on `"tilted_slats"` even small changes catch specular reflections across the whole field.
