# Try a comparison, then test its conditions

**Learning elements**

- Matched comparisons
- Generator settings
- Value differences

1. Choose a feature in each field before looking at their names. REPLAY the Simplex field, move FREQ, then replay it again.
2. Press SAMPLE on the central instrument. Follow the pink markers to the same local coordinate in both displays. Read their two values and the signed difference.
3. Compare the live generator settings. The matched pair differs in noise_type; a shared seed gives repeatability within each basis, not corresponding ridges.
4. Move one FREQ or OCTAVES slider. Watch the plate name the changed condition. Use MATCH to restore both declared configurations; use either REPLAY to restore only its own side.
5. Press VIEW. Check whether the answers change when relief becomes a flat colour display. Return to relief. The cube grid is a display choice shared by two different generators.
6. Step beneath each arch. Come out and press VIEW: why do the cube fields flatten while the arches remain curved? Follow the shared sample into the arch; then change a frequency from outside and walk beneath the changed surface. An occupied arch holds its shape until the visitor leaves.
7. Visit the small pink terrain. Its third noise coordinate advances by .5 every .5 seconds. Then watch the independent orb. MATCH belongs to the pair and does not restart either clock.
8. Follow the central aisle onward. The labelled Lab Path side portal is not connected. The next spine sequence is Shaders, beginning at Shader_01_Shaping: carry the distinction between a value and its visible mapping into a rule evaluated across a wall and cube. Cellular Automata follows Shaders and introduces updates from stored neighbourhood states.

No walkability, isotropy or performance ranking follows from these small display fields. A shelter comparison would need bodies and lines of sight; a speed comparison would need measurements. Keep those questions available for a later instrument.

## Build it: one seed, two makers

The two boards on this floor print the same seed and the same settings for PERLIN and SIMPLEX and then two figures each. This study gives the same seed, frequency, four octaves and gain to both makers and reads them at the floor's two addresses and at 441 places in all.

In your working Void scene, attach `two_makers.gd` to an empty `Node3D` on a clear patch of slab and run the scene. The script needs no other file: it makes its own marks and one label, and prints what it measured.

**Predict.** Same seed, same settings. At how many of 441 places will the two fields at least have the same sign? Write down a number before you run it.

<!-- student-code:two_makers.gd -->
```gdscript
extends Node3D
## One address, two fields: two makers given the same seed and the same settings.
@export var same_maker := false     ## true: both sides use Perlin, as a control
@export var seed_value := 20260910
const SIDE := 21


func maker(kind: FastNoiseLite.NoiseType) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = kind
	noise.frequency = 0.05
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.5
	return noise


func measure() -> Dictionary:
	var left := maker(FastNoiseLite.TYPE_PERLIN)
	var right := maker(FastNoiseLite.TYPE_PERLIN if same_maker else FastNoiseLite.TYPE_SIMPLEX)
	var apart := 0.0
	var same_sign := 0
	for i in SIDE:
		for j in SIDE:
			var x := (i - 10) * 10.0
			var z := (j - 10) * 10.0
			var a := left.get_noise_2d(x, z)
			var b := right.get_noise_2d(x, z)
			apart += absf(a - b)
			same_sign += int(signf(a) == signf(b))
	var first := [snappedf(left.get_noise_2d(-10.0, 5.0), 0.001), snappedf(right.get_noise_2d(-10.0, 5.0), 0.001)]
	var second := [snappedf(left.get_noise_2d(10.0, -10.0), 0.001), snappedf(right.get_noise_2d(10.0, -10.0), 0.001)]
	return {"same_maker": same_maker, "first_address": first, "second_address": second, "mean_difference": snappedf(apart / (SIDE * SIDE), 0.001), "places_with_the_same_sign": same_sign, "of": SIDE * SIDE}


func _ready() -> void:
	var result := measure()
	var label := Label3D.new()
	label.text = "seed %d  |  mean difference %.3f  |  same sign at %d of %d places" % [seed_value, float(result.mean_difference), int(result.places_with_the_same_sign), int(result.of)]
	label.position = Vector3(0, 1.6, 0)
	label.pixel_size = 0.004
	add_child(label)
	print("MAKERS ", result)
```

**Measure.** As printed the result gives `first_address [0.219, 0.19]` and `second_address [0.176, 0.351]`, which are the figures on the floor's boards, and the label reads `seed 20260910  |  mean difference 0.264  |  same sign at 170 of 441 places`. That is fewer than half: a shared seed makes each maker repeatable and makes nothing correspond between them. Set `same_maker = true` as a control: difference 0.000, same sign at 441 of 441. Set `seed_value = 20260911`: both fields change (-0.059 and 0.077 at the first address) and the mean difference is 0.263 again. No ranking of the two makers follows from this; it only says what a seed is.
