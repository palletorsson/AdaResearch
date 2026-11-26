# Noise Inside Noise — find the borrowed address

**Learning elements**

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
## Build the visible address shift and swap the supporting body in 3D

`borrowed_address.gd` reports the mean address shift as text. Attach `warp_arrows_3d.gd` to an empty `Node3D` to see the yellow vector rods pulling every origin `p` (cyan) toward its borrowed coordinate `q = p + warp * offset` (pink), and compare how the exact same domain warp looks on a flat grid, a sphere shell, and a cube shell.

<!-- student-code:warp_arrows_3d.gd -->
```gdscript
extends Node3D

@export_range(0.0, 1.6, 0.2) var warp := 0.8
@export_enum("flat_grid", "sphere_shell", "box_shell") var support_form := "flat_grid"
@export var seed_value := 31415

func _ready() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.42
	var cyan := _mat(Color(0.20, 0.86, 0.92))
	var pink := _mat(Color(0.96, 0.30, 0.62))
	var gold := _mat(Color(0.98, 0.82, 0.24))

	var n := 10
	for ix in n:
		for iz in n:
			var u := (float(ix) / float(n - 1) - 0.5) * 2.8
			var v := (float(iz) / float(n - 1) - 0.5) * 2.8
			var p := Vector2(u, v)
			var offset := Vector2(
				noise.get_noise_2d(p.x + 31.7, p.y),
				noise.get_noise_2d(p.x, p.y + 17.3)
			)
			var q := p + warp * offset
			var val := noise.get_noise_2d(q.x, q.y)

			if support_form == "flat_grid":
				var p3 := Vector3(p.x, 0.25, p.y)
				var q3 := Vector3(q.x, 0.25 + val * 0.45, q.y)
				_dot(p3, 0.04, cyan)
				_dot(q3, 0.055, pink)
				_rod(p3, q3, gold)
			elif support_form == "sphere_shell":
				var theta := (float(ix) / float(n)) * TAU
				var phi := (float(iz) + 0.5) / float(n) * PI
				var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
				var r := 1.05 + val * 0.32
				_dot(dir * r + Vector3(0.0, 1.35, 0.0), 0.065, pink if val >= 0.0 else cyan)
			else:
				var bx := clampf(u, -1.0, 1.0)
				var bz := clampf(v, -1.0, 1.0)
				var h := 0.95 + val * 0.40
				var box := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(0.24, maxf(0.10, h), 0.24)
				box.mesh = bm
				box.material_override = pink if val >= 0.0 else cyan
				box.position = Vector3(bx * 1.25, h * 0.5, bz * 1.25)
				add_child(box)

func _dot(pos: Vector3, r: float, mat: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	add_child(mi)

func _rod(a: Vector3, b: Vector3, mat: StandardMaterial3D) -> void:
	var d := b - a
	if d.length() < 0.005:
		return
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.012
	c.bottom_radius = 0.012
	c.height = d.length()
	mi.mesh = c
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	mi.quaternion = Quaternion(Vector3.UP, d.normalized())
	add_child(mi)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m
```

## Associative re-representation — flat chart versus spherical and cubic supports

Keep `warp = 0.8` fixed and switch `support_form` across `"flat_grid"`, `"sphere_shell"`, and `"box_shell"`. On the flat grid you directly read the arrows from `p` to `q`; on the sphere shell the same borrowed values pinch toward the poles because of the angular chart; on the box shell they step along orthogonal columns. Input warping and support geometry always act together.
