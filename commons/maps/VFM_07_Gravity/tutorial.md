# Let both points answer

**Learning elements**

- Mutual attraction
- Equal and opposite forces
- Adding pair forces
- Initial conditions
- Softening at close range

Begin with PAIR. Follow both spheres: each turns toward a source that is itself moving. Neither one is fixed. Save PAIR / FIVE until you have watched the pair.

## Make the small study

Return to two physical points. Give them opposite starting velocities. Calculate the attraction between them once, apply it to one body, and apply its negative to the other.

**The hall adds:** The hall can add three more spheres and make the visitor another source. Your first reconstruction keeps the pair isolated, with collisions and ordinary downward gravity off.

Save `08_attraction.gd` beside your shared files and use it on `PointStudy`. [Setup and complete shared code](../../../doc/book/course/forces-shared-code.md).

## Complete code — 08_attraction.gd

<!-- student-code:08_attraction.gd -->

```gdscript
extends "study.gd"
var a = Point.new()
var b = Point.new()
var strength := 4.0 # m³ / (kg s²), an authored model value
var softening := 1.2 # metres

func _ready() -> void:
    add_child(a)
    add_child(b)
    a.position = Vector3(-1.5, 1.2, 0)
    b.position = Vector3(1.5, 1.2, 0)
    a.linear_velocity = global_basis * Vector3(0, 0, 0.6)
    b.linear_velocity = -a.linear_velocity
    for point in [a, b]:
        point.mass = 2.0
        point.collision_layer = 0
        point.collision_mask = 0
    caption("Two sources. Neither is fixed.")

func pair_force(displacement: Vector3) -> Vector3:
    var denominator := pow(displacement.length_squared() + softening * softening, 1.5)
    return displacement * strength * a.mass * b.mass / denominator

func _physics_process(_delta: float) -> void:
    var force := pair_force(b.global_position - a.global_position)
    a.apply_central_force(force)
    b.apply_central_force(-force)
```

## Read the change

Subtract the two world positions to get a displacement from a to b. The force follows that displacement. Both masses multiply its strength.

The denominator makes attraction weaker with separation. Read `softening` as a chosen length that changes the calculation when the points get close. It keeps the force finite even when their positions coincide.

The two calls apply `force` and `-force`. The engine then uses each body’s mass to find its acceleration. Both velocities change, so the next update begins with two new source positions.

## Change one thing

Double only `a.mass` and keep the starting velocities. Predict both responses: the shared force doubles; a’s acceleration stays the same because its mass also doubled; b’s acceleration doubles. Restart to compare.

## Return to the hall

Choose PAIR / FIVE in the hall, then enter the field. Your presence adds another attraction. Track one sphere and notice when a new encounter makes its earlier path a poor guide to what happens next.

## Model notes

This softened attraction is an authored model. Far from the softening length it approaches an inverse-square force. It does not guarantee a circular orbit. Equal and opposite forces preserve the isolated pair’s total momentum within numerical tolerance; the simulation does not conserve energy exactly. Once the visitor joins, the spheres alone are no longer an isolated system.


## Associative re-representation — equal spheres versus asymmetric mass & form

`08_attraction.gd` sets two equal spheres orbiting around an invisible midpoint. Attach `mutual_orbit_forms_3d.gd` to an empty `Node3D` to watch the exact same softened mutual-gravity rule (`force` on `a`, `-force` on `b`) draw coloured 3D orbital ribbons while swapping equal spheres for a heavy cube paired with a light sphere.

<!-- student-code:mutual_orbit_forms_3d.gd -->
```gdscript
extends Node3D

@export_enum("equal_spheres", "heavy_cube_light_sphere", "twin_planks") var pair_form := "heavy_cube_light_sphere"
@export var strength := 4.0
@export var softening := 1.2

var _a: RigidBody3D
var _b: RigidBody3D
var _timer := 0.0

func _ready() -> void:
	_a = _make_body(Vector3(-1.5, 1.2, 0.0), Vector3(0.0, 0.0, 0.6), Color(0.24, 0.78, 0.90), true)
	_b = _make_body(Vector3(1.5, 1.2, 0.0), Vector3(0.0, 0.0, -0.6), Color(0.96, 0.38, 0.56), false)
	if pair_form == "heavy_cube_light_sphere":
		_a.mass = 8.0
		_b.mass = 1.0
		_a.linear_velocity = Vector3(0.0, 0.0, 0.15)
		_b.linear_velocity = Vector3(0.0, 0.0, -1.20)

func _make_body(pos: Vector3, vel: Vector3, col: Color, is_a: bool) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.gravity_scale = 0.0
	rb.mass = 2.0
	rb.position = pos
	rb.linear_velocity = vel
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mi.material_override = mat
	if pair_form == "heavy_cube_light_sphere" and is_a:
		var c := BoxMesh.new()
		c.size = Vector3.ONE * 0.65
		mi.mesh = c
	elif pair_form == "twin_planks":
		var p := BoxMesh.new()
		p.size = Vector3(0.85, 0.12, 0.24)
		mi.mesh = p
	else:
		var s := SphereMesh.new()
		s.radius = 0.22
		s.height = 0.44
		mi.mesh = s
	rb.add_child(mi)
	add_child(rb)
	return rb

func _physics_process(delta: float) -> void:
	var disp := _b.global_position - _a.global_position
	var denom := pow(disp.length_squared() + softening * softening, 1.5)
	var force := disp * strength * _a.mass * _b.mass / denom
	_a.apply_central_force(force)
	_b.apply_central_force(-force)
	_timer += delta
	if _timer >= 0.14:
		_timer = 0.0
		_crumb(_a.position, Color(0.24, 0.78, 0.90))
		_crumb(_b.position, Color(0.96, 0.38, 0.56))

func _crumb(pos: Vector3, col: Color) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.09
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	m.material_override = mat
	m.position = pos
	add_child(m)
```

Compare `"equal_spheres"` against `"heavy_cube_light_sphere"`. Both runs apply exact equal-and-opposite forces (`+force` and `-force`), yet multiplying the cube's mass shifts the shared turning centre right into the cube so the lighter sphere whips around it while the cube barely wobbles — making Newton's third law visible in the asymmetry of the trails.


## Into the next room

These points attract while passing through each other. Bring back collision to ask what lets one body support another.

[Reflective text](final.md).
