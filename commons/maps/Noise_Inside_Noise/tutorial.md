# Noise Inside Noise — find the borrowed address

**Learning elements — proposed focus**

_The labels below set the revision focus; the existing lesson still needs alignment._

- Domain warping
- Function composition
- Sampling coordinates

1. Enter through a side opening and stand inside the noise sphere. Look at the relief overhead, then press RELIEF once to enter SKIN mode. Compare the now-round smaller spheres and press ZERO. The two sampled fields agree while the same palette and round support remain.
2. Press WARP. Look up as the enclosing field changes while the room stays in place. Find the hollow yellow ring on the enclosing surface, then follow the yellow point on each small body and image. It still names p. The pink point on the left names q, the address from which the right-hand display obtains its answer.
3. Compare the cyan original grid and pink displaced grid. The selected yellow line follows p to q. SAMPLE chooses another witness, including the hollow ring on the enclosing surface, without rebuilding or changing the field images or sphere meshes. In SKIN the ring stays put through WARP and ZERO. In RELIEF its radius follows the changed surface while its direction remains the same. Its open centre lets you inspect the field it marks.
4. Read address_at and value_at in final.md: q = p + amount × displacement(p), then evaluate base at q. The offset uses two components from fixed Perlin fields; the base is a fixed Value field.
5. Cycle WARP through 0, .35, .8 and 1.4. The numbers measure displacement in field-coordinate units, not metres walked by the player. ZERO is a direct return, not a random reseed.
6. Press RELIEF while retaining the warp amount. The plate images keep their values. Both small sphere meshes now use radius .94 + .16 × value metres. This is a separate, post-sampling application. The enclosing sphere uses a vertex shader to change radius by up to .8 m, weighted to pin floor and doorway edges; its collision follows the same displaced vertices.
7. Press ZERO in RELIEF and compare the two silhouettes. The room keeps relief sampled from the unwarped field. Then return to SKIN and change WARP again. Input-coordinate displacement and output mesh displacement can be varied separately.
8. Walk around the pair. Sphere direction x and z supply the 2D coordinates; y is omitted. Look for the resulting relationship between upper and lower parts. A coordinate chart is part of the work.
9. Watch the dark orb. The study has no automatic clock, while the orb continues. The comparison remains available without claiming that the game has paused.

Current controls do not edit seeds, iteration count, frequency or time. The two small sphere surfaces have no collision; the enclosing wall, ceiling, circular floor and plinths do. Walk out through the opposite opening. Headset reach and comfort remain for the deferred headset session.

## Build it: answer each place with its neighbour's figure

Inside the shell a yellow dot marks one place on each body and a pink dot marks the address the right-hand body actually asks: `q = p + warp × offset`. Nothing on the body is pushed. This study does that to 256 places and measures two things: how far the addresses move, and how much the answers change.

In your working Void scene, attach `borrowed_address.gd` to an empty `Node3D` on a clear patch of slab and run the scene. The script needs no other file: it makes its own marks and one label, and prints what it measured.

**Predict.** `warp` is 0.8. If you double it, the addresses move twice as far. Will the answers change twice as much?

<!-- student-code:borrowed_address.gd -->
```gdscript
extends Node3D
## Borrow an address: every place p is answered with the figure that belongs at q = p + warp x offset.
@export var warp := 0.8
@export var seed_value := 31415
const SIDE := 16


func measure() -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.35
	var moved := 0.0
	var changed := 0.0
	var first := {}
	for x in SIDE:
		for z in SIDE:
			var p := Vector2(x * 0.3 - 2.4, z * 0.3 - 2.4)
			var offset := Vector2(noise.get_noise_2d(p.x + 31.7, p.y), noise.get_noise_2d(p.x, p.y + 17.3))
			var q := p + warp * offset
			var at_p := noise.get_noise_2d(p.x, p.y)
			var at_q := noise.get_noise_2d(q.x, q.y)
			moved += p.distance_to(q)
			changed += absf(at_q - at_p)
			if first.is_empty():
				first = {"p": [snappedf(p.x, 0.001), snappedf(p.y, 0.001)], "q": [snappedf(q.x, 0.001), snappedf(q.y, 0.001)], "N(p)": snappedf(at_p, 0.0001), "N(q)": snappedf(at_q, 0.0001)}
	var places := float(SIDE * SIDE)
	return {"warp": warp, "mean_address_shift": snappedf(moved / places, 0.0001), "mean_change_in_answer": snappedf(changed / places, 0.0001), "first_place": first}


func _ready() -> void:
	var result := measure()
	var label := Label3D.new()
	label.text = "WARP %.2f  |  addresses shift %.3f on average  |  answers change by %.3f" % [warp, float(result.mean_address_shift), float(result.mean_change_in_answer)]
	label.position = Vector3(0, 1.6, 0)
	label.pixel_size = 0.004
	add_child(label)
	print("BORROW ", result)
```

**Measure.** As printed: `WARP 0.80  |  addresses shift 0.222 on average  |  answers change by 0.052`. With `warp = 0.0` both are zero and `q` equals `p`: the two bodies agree. With `warp = 1.6` the shift doubles exactly, to 0.444, and the change in the answers goes to 0.086, which is less than double. The address is moved in a straight line; the field it lands in is not straight. The first place in the printed result shows one `p`, its `q` and the two figures, as the floor's readout does.
