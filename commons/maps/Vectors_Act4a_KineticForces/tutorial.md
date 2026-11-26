# Let motion meet resistance

**Learning elements**

- Drag
- Speed-dependent resistance
- Entering a region
- Opposing velocity

At the three liquid regions (`force_play_liquids`), drop a point and watch it slow as it falls. Start with **DRAG ONLY**, then use RESET before changing buoyancy. At the small columns (`viscosity_layers`), compare the speeds of the identical balls in AIR, WATER and HONEY. Which quantity must you hold fixed to compare the drag coefficients?

## Make the small study

Keep the sphere and enable gravity. Add resistance while its centre lies between heights zero and two metres. The small study uses a height test; it does not build a liquid surface.

**The hall adds:** The hall makes three regions visible and lets you add buoyancy. The nearby ramps explore contact friction and rolling.

Save `05_drag.gd` beside your shared files and use it on `PointStudy`. [Setup and complete shared code](../../../doc/book/course/forces-shared-code.md).

## Complete code — 05_drag.gd

<!-- student-code:05_drag.gd -->

```gdscript
extends "study.gd"
var point = Point.new()
var coefficient := 0.6 # kg/m, chosen for this quadratic model
var released := false

func _ready() -> void:
    point.position = Vector3(0, 3, 0)
    add_child(point)
    point.freeze = true
    point.gravity_scale = 1.0
    caption("DROP · one point, one resistance coefficient")
    button("DROP", Vector3(0, 1, -0.8), drop)

func drop() -> void:
    point.freeze = false
    point.sleeping = false
    released = true

func resistance(velocity: Vector3, mass_kg: float, delta: float) -> Vector3:
    var force := -coefficient * velocity.length() * velocity
    return force.limit_length(mass_kg * velocity.length() / delta)

func _physics_process(delta: float) -> void:
    if not released or point.is_picked_up():
        return
    if point.position.y >= 0 and point.position.y <= 2.0:
        point.apply_central_force(resistance(point.linear_velocity, point.mass, delta))
```

## Read the change

The `if` asks whether the point is inside the height range. Outside it, this script adds no resistance. Inside it, the force opposes `linear_velocity`.

Start with the minus sign in `resistance()`: it reverses the velocity’s direction. Multiplying by `velocity.length()` makes faster motion meet stronger resistance. Double the speed and the force becomes four times as large, before the limit is reached.

`coefficient` controls the strength of that resistance. Gravity continues to pull down while drag opposes the fall. DROP unfreezes the point so the engine can begin this exchange.

## Change one thing

Increase `coefficient` from 0.6 to 3.0 and restart. At the same speed the drag is five times stronger, until capped. Compare the falling speeds over the available drop; the short fall may end before either reaches a steady speed.

Move from a coloured region to the four slopes (`force_play_friction`). Follow the same shape over a smooth and a rough contact. At **Leaning Together** (`matter_leaning_together`), take one wedge away and watch which plank loses support first. Where would the height test from your code detect either change in contact?

## Model notes

The reflective text compares this with the collection's linear-drag corridor. There, doubling speed doubles the force; here it quadruples the force before the cap. The corridor uses a coefficient in kg/s and removes gravity. This study keeps gravity and uses kg/m. Those are two declared models, not interchangeable settings for the same liquid.

The coefficient has units kg/m in this quadratic model. `limit_length` caps drag so that this contribution alone cannot reverse velocity in one physics step. Set the starting position before `add_child` as shown. Moving a frozen kinematic body afterward can introduce unintended velocity. The installed regions use a separate movement rule for a player walking through them.


## Associative re-representation — same mass, same liquid, three cross-sections

`05_drag.gd` drops one sphere with one fixed drag coefficient. Attach `drag_bodies_3d.gd` to an empty `Node3D` to drop three **equal-mass (`1.0 kg`)** bodies simultaneously through the exact same visible translucent liquid zone (`y` between `0` and `2 m`): a sphere, a broad flat plate, and a narrow edge-on fin.

<!-- student-code:drag_bodies_3d.gd -->
```gdscript
extends Node3D

@export var fluid_density := 0.8

var _bodies: Array[RigidBody3D] = []
var _areas: Array[float] = []

func _ready() -> void:
	var pool := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(5.0, 2.0, 2.0)
	pool.mesh = pm
	pool.position = Vector3(0.0, 1.0, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.18, 0.62, 0.86, 0.25)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool.material_override = pmat
	add_child(pool)

	var specs := [
		{"name": "SPHERE", "x": -1.4, "area": 1.0, "color": Color(0.24, 0.86, 0.74)},
		{"name": "BROAD PLATE", "x": 0.0, "area": 3.2, "color": Color(0.96, 0.34, 0.58)},
		{"name": "NARROW FIN", "x": 1.4, "area": 0.35, "color": Color(0.98, 0.80, 0.22)},
	]
	for spec: Dictionary in specs:
		var rb := RigidBody3D.new()
		rb.mass = 1.0
		rb.position = Vector3(float(spec["x"]), 3.2, 0.0)
		var mi := MeshInstance3D.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = spec["color"]
		mi.material_override = mat
		if String(spec["name"]) == "BROAD PLATE":
			var b := BoxMesh.new()
			b.size = Vector3(0.95, 0.08, 0.95)
			mi.mesh = b
		elif String(spec["name"]) == "NARROW FIN":
			var f := BoxMesh.new()
			f.size = Vector3(0.12, 0.95, 0.45)
			mi.mesh = f
		else:
			var s := SphereMesh.new()
			s.radius = 0.26
			s.height = 0.52
			mi.mesh = s
		rb.add_child(mi)
		add_child(rb)
		_bodies.append(rb)
		_areas.append(float(spec["area"]))

		var lbl := Label3D.new()
		lbl.text = String(spec["name"])
		lbl.position = Vector3(float(spec["x"]), 3.8, 0.0)
		lbl.pixel_size = 0.004
		add_child(lbl)

func _physics_process(delta: float) -> void:
	for i in _bodies.size():
		var rb := _bodies[i]
		if rb.position.y >= 0.0 and rb.position.y <= 2.0:
			var coeff := fluid_density * _areas[i]
			var v := rb.linear_velocity
			var drag := (-coeff * v.length() * v).limit_length(rb.mass * v.length() / maxf(delta, 0.001))
			rb.apply_central_force(drag)
```

All three bodies begin at `y = 3.2 m` with `mass = 1.0 kg` and fall together through air until `y = 2.0 m`. Inside the liquid the broad plate brakes sharply while the narrow fin slices straight through. Drag is never just a number in the fluid — it is the shape a body presents against its own velocity.

## Object lineage · Fire Extinguisher (Stage 2: fading pink liquid)

In Act I (`F009`), the fire extinguisher was a passive cylinder (`mod_fire_extinguisher`). Here in Forces (`extinguisher_jet` in your inventory, `evolution_stage = "forces_liquid"`), it gains its first active organ: pulling the trigger fires ballistic pink droplets under gravity and quadratic drag while pushing back with Newton's third-law recoil. Wherever droplets strike walls or floors they leave glowing pink wet stains that evaporate over several seconds — pure momentum and fading residue, with no solid form yet. Keep watching this same extinguisher when you reach Isosurfaces (`F152`).


## Into the next room

Drag resists motion. A spring adds a reason to move back toward an attachment.

[Reflective text](final.md).
