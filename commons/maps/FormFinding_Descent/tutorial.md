# One local update, several endings

**Learning elements**

- Cost functions
- Finite-difference gradients
- Search steps
- Stopping reasons

On [Force as Place](../Vectors_Act5_ForceAsPlace/tutorial.md), where you stood changed the force you received. At the `descent_landscape_lab`, choose BOWL and predict the next position before pressing STEP. Start RUN, then reveal PARTS and RULE. RUN performs one discrete optimisation update per presentation interval of at least 0.22 seconds. Each calculation uses the chosen rate.

The parameter domain is x,z in [-3,3]. Bowl cost: 0.25*(x*x+z*z). Two valleys: 0.08*(x*x-4)^2+0.25*z*z+0.15*x. Central differences sample the analytic cost at offsets +/-0.03 along each axis. The drawing has 48 by 48 cells; height is 0.40+0.22*cost. Its surface has no collision; the pedestal does. The arrow shows negative gradient horizontally, capped at one metre.

For the quadratic bowl, expanding `(cost(x+h,z)-cost(x-h,z))/(2*h)` leaves `0.5*x`; the z component is `0.5*z`. The central difference is exact in exact arithmetic, though floating-point evaluation still rounds. On the two-valley function its x component has an additional `0.32*x*h*h` term. The same method is an estimate there and on the secondary Perlin terrain.

Rates: 0.2, 0.7, 2.5, 5.0. Slope tolerances: 0.01, 0.08, 0.3. Starts: (-2.8,-2), (2.8,-2), (0,-2). Default rate 0.7 and tolerance 0.01. Settings reset the run; RESET preserves settings. PARTS and RULE reveal representations without resetting. STEP pauses continuous playback.

At each update, reaching 160 moves reports STEP LIMIT; a sampled gradient below tolerance reports SMALL SLOPE; a proposed address outside the domain reports LEFT FRAME without committing the move. Otherwise position changes by -rate*gradient and the trail gains a sample. No velocity, momentum, mass or gravity participates. At most 161 samples are retained in a reused ImmediateMesh.

Compare first and second starts on two valleys: observed final costs -0.304257 and 0.295496 with identical rate/tolerance. Compare loose versus tight tolerance on the bowl. Large finite steps can increase cost or leave the domain despite following a locally descending direction.

The `descent_marble_toy` retains velocity and periodically receives a random kick. Watch a turn in its trail. At the `gradient_descent_well`, the lead marble carries 0.86 of its preceding update into the next step, the second 0.516. They also start in different regions. To compare momentum alone, start two trials at the same place with the same initial velocity and vary the retention.

## Change what counts as low

Make a 2D Scene in Godot 4. Attach `descent_trace.gd` to the root Node2D and run the scene with F6. The screen looks down on the XZ plane. Each dot records one step. The ring marks the location of the lowest cost in this particular bowl.

<!-- student-code:descent_trace.gd -->
```gdscript
extends Node2D

@export var centre := Vector2.ZERO
@export_range(0.1, 3.0, 0.1) var rate := 0.7
var trail := PackedVector2Array()

func cost(at: Vector2) -> float:
    return 0.25 * at.distance_squared_to(centre)

func slope(at: Vector2) -> Vector2:
    var h := 0.03
    var dx := cost(at + Vector2.RIGHT * h) - cost(at - Vector2.RIGHT * h)
    var dz := cost(at + Vector2.DOWN * h) - cost(at - Vector2.DOWN * h)
    return Vector2(dx, dz) / (2.0 * h)

func _ready() -> void:
    var at := Vector2(-2.8, -2.0)
    trail.append(at)
    for step in 8:
        at -= rate * slope(at)
        trail.append(at)
    print("First step ", trail[1], "   last position ", at, "   cost ", cost(at))

func _draw() -> void:
    draw_set_transform(Vector2(180, 140), 0, Vector2(45, 45))
    draw_polyline(trail, Color.SILVER, 0.035)
    for sample in trail:
        draw_circle(sample, 0.065, Color.WHITE)
    draw_arc(centre, 0.16, 0, TAU, 24, Color.HOT_PINK, 0.035)
```


## Build the 3D two-valley landscape — numerical steps versus physical bodies

`descent_trace.gd` draws discrete steps on a flat 2D screen. Attach `descent_3d_bodies.gd` to an empty `Node3D` to build F059's exact two-valley surface (`0.08 * (x^2 - 4)^2 + 0.25 * z^2 + 0.15 * x`) in 3D, lay the pink discrete gradient-descent dots across it, AND release a physical `RigidBody3D` (sphere or cube) from the exact same start `(-2.8, -2.0)`.

<!-- student-code:descent_3d_bodies.gd -->
```gdscript
extends Node3D

@export_range(0.1, 1.5, 0.1) var rate := 0.7
@export_enum("rolling_sphere", "sliding_cube") var physical_body := "rolling_sphere"

func _cost(x: float, z: float) -> float:
	return 0.08 * pow(x * x - 4.0, 2.0) + 0.25 * z * z + 0.15 * x

func _height(x: float, z: float) -> float:
	return 0.40 + 0.28 * _cost(x, z)

func _grad(at: Vector2) -> Vector2:
	var h := 0.03
	var dx := _cost(at.x + h, at.y) - _cost(at.x - h, at.y)
	var dz := _cost(at.x, at.y + h) - _cost(at.x, at.y - h)
	return Vector2(dx, dz) / (2.0 * h)

func _ready() -> void:
	# Build the 3D surface mesh and matching collision shape from the same cost function.
	var n := 24
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grid: Array[Array] = []
	for ix in n + 1:
		var row: Array[Vector3] = []
		for iz in n + 1:
			var x := lerpf(-3.0, 3.0, float(ix) / float(n))
			var z := lerpf(-3.0, 3.0, float(iz) / float(n))
			row.append(Vector3(x, _height(x, z), z))
		grid.append(row)
	for ix in n:
		for iz in n:
			var a: Vector3 = grid[ix][iz]
			var b: Vector3 = grid[ix + 1][iz]
			var c: Vector3 = grid[ix + 1][iz + 1]
			var d: Vector3 = grid[ix][iz + 1]
			st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
			st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
	st.generate_normals()
	var surface_mesh := st.commit()

	var landscape := StaticBody3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = surface_mesh
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.24, 0.42, 0.56)
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = smat
	landscape.add_child(mi)
	var col := CollisionShape3D.new()
	col.shape = surface_mesh.create_trimesh_shape()
	landscape.add_child(col)
	add_child(landscape)

	# Discrete numerical gradient-descent trail (no mass, no inertia, no friction).
	var pink := StandardMaterial3D.new()
	pink.albedo_color = Color(0.98, 0.30, 0.62)
	var at := Vector2(-2.8, -2.0)
	for _step in 12:
		var dot := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.08
		sp.height = 0.16
		dot.mesh = sp
		dot.material_override = pink
		dot.position = Vector3(at.x, _height(at.x, at.y) + 0.09, at.y)
		add_child(dot)
		var next := at - rate * _grad(at)
		if absf(next.x) > 3.0 or absf(next.y) > 3.0:
			break
		at = next

	# Physical RigidBody3D released from the exact same starting coordinate.
	var rb := RigidBody3D.new()
	rb.position = Vector3(-2.8, _height(-2.8, -2.0) + 0.35, -2.0)
	var bmi := MeshInstance3D.new()
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.98, 0.80, 0.22)
	bmi.material_override = bmat
	var bcs := CollisionShape3D.new()
	if physical_body == "sliding_cube":
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE * 0.36
		bmi.mesh = bm
		var bs := BoxShape3D.new()
		bs.size = Vector3.ONE * 0.36
		bcs.shape = bs
	else:
		var sm := SphereMesh.new()
		sm.radius = 0.19
		sm.height = 0.38
		bmi.mesh = sm
		var ss := SphereShape3D.new()
		ss.radius = 0.19
		bcs.shape = ss
	rb.add_child(bmi)
	rb.add_child(bcs)
	add_child(rb)
```

## Associative re-representation — numerical step, rolling sphere, and flat-bottomed cube

Run `descent_3d_bodies.gd` with `physical_body = "rolling_sphere"` and then `"sliding_cube"`. The pink numerical dots follow `-rate * gradient` with zero momentum and settle cleanly inside the left valley; the rolling sphere carries inertia and can overshoot up the opposite slope; the flat-bottomed cube catches surface friction and can stall high up the wall. Comparing all three on the same terrain separates the mathematical optimisation rule from the physical body used to test it (a distinction you will measure again on `F180`).


The first dot after the start should be near `(-1.82, -1.30)`. Set **Centre** to `(1, 0)` in the Inspector and run again. The same body and update now head for a different address. Then restore the centre and set **Rate** to `2.5`. The dots cross the centre on successive steps. Which edit changed where the minimum lies? Carry that distinction between a rule and a step into [Catenary](../FormFinding_Catenary/tutorial.md).
