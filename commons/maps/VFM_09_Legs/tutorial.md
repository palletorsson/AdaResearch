# What lets the cube stay up?

**Learning elements**

- Visible shape and collision shape
- Contact support
- Gravity
- Waking a body

Pull the rose leg from under the loaded table. Watch what loses support first, then what it meets on the way down. The fall follows the changed arrangement.

## Make the small study

Bring back the cube from Primitives. Start with one box resting on one support. Move the support sideways and let the physics engine determine what happens to the load.

**The hall adds:** The hall adds a tabletop, several supports and a load you can rearrange. Your study begins with one contact so its role is easy to see.

Save `09_support.gd` beside your shared files and use it on `PointStudy`. [Setup and complete shared code](../../../doc/book/course/forces-shared-code.md).

## Complete code — 09_support.gd

<!-- student-code:09_support.gd -->

```gdscript
extends "study.gd"
var leg: StaticBody3D
var load: RigidBody3D

func _ready() -> void:
    leg = StaticBody3D.new()
    leg.position = Vector3(0, 0.5, 0)
    add_child(leg)
    box_on(leg, Vector3(0.4, 1.0, 0.4))
    load = RigidBody3D.new()
    load.position = Vector3(0, 1.31, 0)
    load.mass = 2.0
    add_child(load)
    box_on(load, Vector3.ONE * 0.6)
    caption("A cube stays up because something meets it.")
    button("REMOVE SUPPORT", Vector3(0, 1, -0.8), remove_support)

func box_on(body: PhysicsBody3D, size: Vector3) -> void:
    var surface := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    surface.mesh = mesh
    body.add_child(surface)
    var collider := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collider.shape = shape
    body.add_child(collider)

func remove_support() -> void:
    leg.position.x = 1.5
    load.sleeping = false
```

## Read the change

`box_on()` gives each body a visible `BoxMesh` and a matching `BoxShape3D`. The engine uses the collision shape to detect contact.

The leg is a `StaticBody3D`. The load is a `RigidBody3D` with gravity. It begins one centimetre above the support, falls onto it and settles.

REMOVE SUPPORT changes the leg’s position. It gives no downward instruction to the cube: gravity was already acting. `sleeping = false` wakes the load if the engine had paused its settled simulation.

## Change one thing

Change the support’s movement from 1.5 m to 0.1 m and restart. Predict that enough overlap will remain to support the centred cube. Then restore the larger movement. Keep the dimensions and gravity the same.

## Return to the hall

At the full table, move the load toward one side before removing a leg. Predict which contacts matter now. Compare the collapse with the centred arrangement.

## Model notes

A mesh alone supplies no physical support. This example pairs visible dimensions with collision dimensions; the contact result depends on the latter. The walkers nearby add foot placement and control, which this small reconstruction leaves for later.


## Associative re-representation — cubes stack where spheres roll

`09_support.gd` tests one cube on one moving leg. Attach `support_shapes_3d.gd` to an empty `Node3D` to run the exact same gravity and support-offset test (`leg_shift = 0.14 m`) on three different stacked forms in live Godot physics: three stacked cubes, three stacked spheres, or a cantilevered plank bridge.

<!-- student-code:support_shapes_3d.gd -->
```gdscript
extends Node3D

@export_enum("cube_stack", "sphere_stack", "plank_bridge") var load_form := "cube_stack"
@export_range(0.0, 0.5, 0.02) var leg_shift := 0.14

func _ready() -> void:
	var floor_body := StaticBody3D.new()
	_add_box(floor_body, Vector3(8.0, 0.2, 8.0), Color(0.22, 0.25, 0.30))
	floor_body.position = Vector3(0.0, -0.1, 0.0)
	add_child(floor_body)

	var leg := StaticBody3D.new()
	leg.position = Vector3(leg_shift, 0.5, 0.0)
	_add_box(leg, Vector3(0.55, 1.0, 0.55), Color(0.92, 0.38, 0.56))
	add_child(leg)

	if load_form == "plank_bridge":
		var plank := RigidBody3D.new()
		plank.position = Vector3(0.0, 1.12, 0.0)
		plank.mass = 2.0
		_add_box(plank, Vector3(1.60, 0.16, 0.45), Color(0.96, 0.78, 0.24))
		add_child(plank)
		var rider := RigidBody3D.new()
		rider.position = Vector3(-0.55, 1.48, 0.0)
		rider.mass = 1.5
		_add_box(rider, Vector3.ONE * 0.42, Color(0.24, 0.78, 0.88))
		add_child(rider)
	else:
		for i in 3:
			var rb := RigidBody3D.new()
			rb.mass = 1.5
			rb.position = Vector3(0.0, 1.28 + float(i) * 0.54, 0.0)
			if load_form == "sphere_stack":
				var mi := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 0.26
				sp.height = 0.52
				mi.mesh = sp
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.24, 0.78, 0.88)
				mi.material_override = mat
				rb.add_child(mi)
				var cs := CollisionShape3D.new()
				var sh := SphereShape3D.new()
				sh.radius = 0.26
				cs.shape = sh
				rb.add_child(cs)
			else:
				_add_box(rb, Vector3.ONE * 0.52, Color(0.24, 0.78, 0.88))
			add_child(rb)

func _add_box(body: PhysicsBody3D, sz: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mi.material_override = mat
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	body.add_child(cs)
```

Keep `leg_shift = 0.14 m` fixed and run all three `load_form` modes. The flat-faced cubes distribute contact over a polygon and stay stacked; the spheres meet only at points and immediately spill off the support; the plank bridge converts the small offset into a lever arm that tips the rider. Same gravity, same support — geometry decides stability.


## Into the next room

Contact can hold a body still. Next, let contact pass motion from one body to another.

[Reflective text](final.md).
