# Ask the field where you are

**Learning elements**

- A field of vectors
- Sampling by position
- Acceleration and force
- Local and world directions

Follow one point through the vortex arrows (`force_play_vortex`). At each place it meets a different direction. Watch it turn before switching **ONE / MANY** to bring back the circulating cargo. Find two neighbouring arrows on the flow display (`VectorFieldFlow`). Would a rule that returned the same vector everywhere make that bend? Walk through the windsocks (`wind_room`) to see what a shared wind direction looks like.

## Make the small study

Keep the moving point. Replace the fixed push with `sample()`, a function that reads its position and returns an acceleration. Combine an inward pull with a sideways turn.

**The hall adds:** The hall adds visible arrows, damping and several bodies that can collide. Your study isolates the acceleration rule, with a caption showing position and acceleration.

Save `04_field.gd` beside your shared files and use it on `PointStudy`. [Setup and complete shared code](../../../doc/book/course/forces-shared-code.md).

## Complete code — 04_field.gd

<!-- student-code:04_field.gd -->

```gdscript
extends "study.gd"
var point = Point.new()
var reading: Label3D

func _ready() -> void:
    add_child(point)
    point.position = Vector3(2, 1.2, 0)
    point.linear_velocity = global_basis * Vector3(0, 0, 1.8)
    reading = caption("")

func sample(p: Vector3) -> Vector3:
    var flat := Vector3(p.x, 0, p.z)
    if flat.length() < 0.05:
        return Vector3.ZERO
    var tangent := Vector3(-flat.z, 0, flat.x).normalized()
    return -flat * 0.65 + tangent * 2.8 # m/s²

func _physics_process(_delta: float) -> void:
    var acceleration := global_basis * sample(point.position)
    if not point.is_picked_up():
        point.apply_central_force(point.mass * acceleration)
    reading.text = "at %s m\nacceleration %s m/s²" % [point.position, acceleration]
```

## Read the change

`flat` is the point’s position in the study’s horizontal X–Z plane. Multiplying it by a negative number gives an inward vector toward the centre.

`Vector3(-flat.z, 0, flat.x)` turns that vector sideways by a quarter-turn. Normalizing gives it unit length; multiplying by 2.8 sets the sideways acceleration. Add this to the inward part to make the swirl.

Each physics update samples again at the point’s new position. `global_basis` turns the local result into world axes. Then `point.mass * acceleration` supplies the force needed for that acceleration. The point keeps its existing velocity as this new contribution acts.

## Change one thing

Change the point’s mass to 4 kg. With the same start and no contact, predict the same path: the requested force grows with mass. Restart, then set the sideways coefficient from 2.8 to zero. Watch what remains of the motion.

## Return to the hall

Return to the hall and choose MANY. Follow one body until it meets another. The field still samples position; contact has now changed the velocity with which the body reaches its next position.

There is a mini pill on a pedestal at floor-local `[-3.2, 5.2]` (`f51-pill-battery`). When charge is below 85%, read the gauge, take it, and read again. One pickup adds 15 charge points. How would repeatedly sampling a force differ from applying that change once?

## Model notes

The rule returns zero within 0.05 m of the centre. At the exact centre a sideways direction is undefined. The caption gives local position and world acceleration. The floor’s vortex damps the moving bodies. In your study, a sample adds acceleration to the body. The flow display instead uses its sample as a desired velocity. At each update its particle closes 35% of the velocity difference, then damps the result. If the sample stays zero, what will each of those rules do to a point already in motion?


## Associative re-representation — central force on a sphere versus an oriented plank

`04_field.gd` orbits a symmetric sphere, which hides whether a central force turns a body's heading. Attach `vortex_bodies_3d.gd` to an empty `Node3D` to watch a live 3D body move through the exact same inward-plus-tangent vortex field (`-flat * 0.65 + tangent * 2.8`) surrounded by visible flow arrows.

<!-- student-code:vortex_bodies_3d.gd -->
```gdscript
extends Node3D

@export_enum("sphere", "long_plank", "cube") var body_form := "long_plank"
@export var align_to_velocity := false

var _body: RigidBody3D
var _trail_timer := 0.0

func _sample(p: Vector3) -> Vector3:
	var flat := Vector3(p.x, 0.0, p.z)
	if flat.length() < 0.05:
		return Vector3.ZERO
	var tangent := Vector3(-flat.z, 0.0, flat.x).normalized()
	return -flat * 0.65 + tangent * 2.8

func _ready() -> void:
	# Ring of static flow arrows showing the vector field in the horizontal plane.
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.albedo_color = Color(0.98, 0.78, 0.24)
	for i in 12:
		var a := TAU * float(i) / 12.0
		var pos := Vector3(cos(a) * 2.2, 0.1, sin(a) * 2.2)
		var dir := _sample(pos).normalized()
		var rod := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.015
		cm.bottom_radius = 0.035
		cm.height = 0.45
		rod.mesh = cm
		rod.material_override = arrow_mat
		rod.position = pos
		rod.quaternion = Quaternion(Vector3.UP, dir)
		add_child(rod)

	_body = RigidBody3D.new()
	_body.gravity_scale = 0.0
	_body.linear_damp = 0.15
	_body.position = Vector3(2.0, 0.8, 0.0)
	_body.linear_velocity = Vector3(0.0, 0.0, 1.8)
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.78, 0.90)
	mi.material_override = mat
	if body_form == "long_plank":
		var b := BoxMesh.new()
		b.size = Vector3(0.18, 0.12, 1.15)
		mi.mesh = b
	elif body_form == "cube":
		var c := BoxMesh.new()
		c.size = Vector3.ONE * 0.42
		mi.mesh = c
	else:
		var s := SphereMesh.new()
		s.radius = 0.22
		s.height = 0.44
		mi.mesh = s
	_body.add_child(mi)
	add_child(_body)

func _physics_process(delta: float) -> void:
	var accel := _sample(_body.position)
	_body.apply_central_force(_body.mass * accel)
	if align_to_velocity and _body.linear_velocity.length() > 0.1:
		var v := Vector3(_body.linear_velocity.x, 0.0, _body.linear_velocity.z).normalized()
		_body.rotation.y = atan2(v.x, v.z)
	_trail_timer += delta
	if _trail_timer >= 0.15:
		_trail_timer = 0.0
		var dot := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.04
		sp.height = 0.08
		dot.mesh = sp
		dot.position = _body.position
		add_child(dot)
```

Run `body_form = "long_plank"` with `align_to_velocity = false`: the plank orbits the exact same curve as the sphere while staying stubbornly pointed north-south, proving that `apply_central_force()` moves the centre of mass without applying any torque. Then toggle `align_to_velocity = true` to see what a steering rule must add to make a body face its own path.


## Into the next room

This force reads position. The next one reads how fast, and in which direction, the point is moving.

[Reflective text](final.md).
