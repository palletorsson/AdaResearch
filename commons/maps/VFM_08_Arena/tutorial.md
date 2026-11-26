# One impact, then the world

**Learning elements**

- Impulse
- Momentum change
- A one-shot action
- Collision response

Send the black bowling point down the lane. Watch the first pin it reaches and follow that pin into the next contact. Your throw starts a sequence you no longer direct.

## Make the small study

Use the same point twice: one striker and one target. Give the striker one impulse, then let their collision unfold. Start without gravity or a floor so the first question is the impact.

**The hall adds:** The hall adds ten pins, floor friction, rolling and a score. Its ROLL control can be used repeatedly; your study allows one launch before a restart.

Save `10_impulse.gd` beside your shared files and use it on `PointStudy`. [Setup and complete shared code](../../../doc/book/course/forces-shared-code.md).

## Complete code — 10_impulse.gd

<!-- student-code:10_impulse.gd -->

```gdscript
extends "study.gd"
var point = Point.new()
var target: RigidBody3D
var used := false
var impulse := Vector3(0, 0, 3) # N·s in the study frame

func _ready() -> void:
    add_child(point)
    point.position = Vector3(0, 1.2, -1)
    target = Point.new()
    add_child(target)
    target.position = Vector3(0, 1.2, 1)
    for body in [point, target]:
        body.mass = 1.0
        body.collision_layer = 4
        body.collision_mask = 4
    caption("One impulse. Then the contact has its turn.")
    button("ROLL ONCE", Vector3(0, 1, -1.8), roll)

func roll() -> void:
    if used:
        return
    used = true
    point.apply_central_impulse(global_basis * impulse)
```

## Read the change

An impulse changes momentum in one action. With a 1 kg body, the chosen 3 N·s impulse gives a velocity change of 3 m/s before contact. Doubling mass halves that initial change in velocity.

`roll()` calls `apply_central_impulse` once. The `used` flag stops another button event from adding a second impulse. This differs from the sustained force you applied during repeated physics updates.

Both points use collision layer and mask 4, so they can meet. The script never assigns a velocity to the target. Its response comes from contact with the striker.

## Change one thing

Double the striker’s mass while keeping the impulse. Predict its initial speed, then observe the collision separately. Restart each trial. A prediction about the launch speed does not yet tell you how the whole collision will end.

## Return to the hall

Back at the lane, throw slightly off-centre. Follow the first sideways deflection and the contacts it makes possible. A small change in aim can produce a different arrangement of fallen pins.

## Model notes

Impulse is measured in N·s, equivalent to kg·m/s. The collision settings and body properties determine the contact response; this code does not promise a perfectly elastic collision. The study’s points meet in mid-air, before the hall adds rolling and floor contact.


## Associative re-representation — one striker impulse against three target formations

`10_impulse.gd` strikes one identical sphere in mid-air. Attach `impulse_targets_3d.gd` to an empty `Node3D` to send the exact same `4.5 N*s` horizontal impulse into three different grounded formations: round pins, stacked cubes, or tall narrow domino slabs.

<!-- student-code:impulse_targets_3d.gd -->
```gdscript
extends Node3D

@export_enum("round_pins", "stacked_cubes", "domino_slabs") var target_form := "domino_slabs"
@export var impulse_z := 4.5

func _ready() -> void:
	var ground := StaticBody3D.new()
	ground.position = Vector3(0.0, -0.1, 0.0)
	_box_part(ground, Vector3(10.0, 0.2, 12.0), Color(0.20, 0.24, 0.28))
	add_child(ground)

	var striker := RigidBody3D.new()
	striker.mass = 1.2
	striker.position = Vector3(0.0, 0.30, -2.2)
	var smi := MeshInstance3D.new()
	var ssp := SphereMesh.new()
	ssp.radius = 0.28
	ssp.height = 0.56
	smi.mesh = ssp
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.12, 0.14, 0.18)
	smi.material_override = smat
	striker.add_child(smi)
	var scs := CollisionShape3D.new()
	var ssh := SphereShape3D.new()
	ssh.radius = 0.28
	scs.shape = ssh
	striker.add_child(scs)
	add_child(striker)

	if target_form == "domino_slabs":
		for i in 5:
			var slab := RigidBody3D.new()
			slab.mass = 0.8
			slab.position = Vector3(0.0, 0.52, -0.2 + float(i) * 0.68)
			_box_part(slab, Vector3(0.75, 1.0, 0.14), Color(0.96, 0.78, 0.24))
			add_child(slab)
	elif target_form == "stacked_cubes":
		for i in 3:
			var cube := RigidBody3D.new()
			cube.mass = 0.9
			cube.position = Vector3(0.0, 0.26 + float(i) * 0.52, 0.2)
			_box_part(cube, Vector3.ONE * 0.50, Color(0.24, 0.78, 0.88))
			add_child(cube)
	else:
		var offsets := [Vector3(0.0, 0.42, 0.0), Vector3(-0.34, 0.42, 0.55), Vector3(0.34, 0.42, 0.55)]
		for off: Vector3 in offsets:
			var pin := RigidBody3D.new()
			pin.mass = 0.7
			pin.position = off
			var mi := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.14
			cm.bottom_radius = 0.14
			cm.height = 0.84
			mi.mesh = cm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.95, 0.34, 0.58)
			mi.material_override = mat
			pin.add_child(mi)
			var cs := CollisionShape3D.new()
			var sh := CylinderShape3D.new()
			sh.radius = 0.14
			sh.height = 0.84
			cs.shape = sh
			pin.add_child(cs)
			add_child(pin)

	striker.apply_central_impulse(Vector3(0.0, 0.0, impulse_z))

func _box_part(body: PhysicsBody3D, sz: Vector3, col: Color) -> void:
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

Keep `impulse_z = 4.5` fixed across all three modes: round pins deflect sideways into diagonal collisions, stacked cubes absorb momentum by sliding and shearing from the base, and thin tall domino slabs convert one impulse into a chain of gravitational topples propagating far past where the striker stops.


## Into the next room

An impulse happens once. In the last hall, hold a trigger to keep adding acceleration to your own movement.

[Reflective text](final.md).
