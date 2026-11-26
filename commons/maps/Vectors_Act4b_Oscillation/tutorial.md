# Release the point; keep the attachment

**Learning elements**

- Rest length
- Spring force
- Damping
- Equilibrium
- Spring and hinge

At the spring row (`force_play_springs`), pull the rose grip beside the hanging point and release. Watch it pass its resting place, then turn again. Try the wheel suspension (`SpringSuspension`) next. Read displacement as the wheel travels and velocity at the instant it turns. Which one crosses zero at the turn?

## Make the small study

Make one spring from the familiar point and a fixed anchor. In your small study, grab the point itself to set its position, then release it to see the spring act. The thin cylinder shows the attachment.

**The hall adds:** The hall’s separate rose grip pulls through force while you hold it. ONE / MANY adds six more points and connecting springs. Nearby hinges offer a different kind of attachment.

Save `06_spring.gd` beside your shared files and use it on `PointStudy`. [Setup and complete shared code](../../../doc/book/course/forces-shared-code.md).

## Complete code — 06_spring.gd

<!-- student-code:06_spring.gd -->

```gdscript
extends "study.gd"
const ANCHOR := Vector3(0, 2.8, 0)
var point = Point.new()
var rest_length := 1.0
var stiffness := 20.0 # N/m
var damping := 0.5 # kg/s
var tether: MeshInstance3D

func _ready() -> void:
    add_child(point)
    point.position = Vector3(0.5, 1.8, 0)
    point.gravity_scale = 1.0
    tether = rod()
    caption("Pull the point. Release it. The spring keeps its anchor.")

func spring_force(offset: Vector3, velocity: Vector3) -> Vector3:
    var length := offset.length()
    if length < 0.0001:
        return -damping * velocity
    return (offset / length * (length - rest_length) * stiffness
        - damping * velocity).limit_length(150.0)

func _physics_process(_delta: float) -> void:
    var offset: Vector3 = to_global(ANCHOR) - point.global_position
    if not point.is_picked_up():
        point.apply_central_force(spring_force(offset, point.linear_velocity))
    join(tether, point.position, ANCHOR)
```

## Read the change

`offset` points from the body to the anchor. Its length tells us their current separation. Subtract `rest_length` to find how far the spring is stretched or compressed.

Multiplying that difference by `stiffness` gives the force magnitude. The normalized offset gives its direction. A stretched spring pulls toward the anchor; compression reverses the sign.

The last term subtracts `damping * velocity`. It opposes movement, so the returns gradually settle. Gravity still acts: the hanging point rests with the spring stretched enough to support its weight.

At rest under the anchor, the stretch is `mass * gravity / stiffness`, provided the spring force is below its cap and no contact supports the point. Its equilibrium length is therefore longer than `rest_length`. The rail comparison in the reflective text removes gravity, so its equilibrium is the unstretched position. Keep those two experiments distinct.

## Change one thing

Release from the same position with damping at 0.5, then at 3.0. Predict which will keep moving longer. Restore damping and double stiffness. Compare the stronger return without changing rest length.

## Return to the hall

Return to the full row with ONE / MANY. Pull one grip and follow the movement into its neighbours. Try releasing a second point while the first is still moving. Each spring follows its rule, but the next movement now depends on several bodies.

Find the three swing pairs (`force_play_swings`) and compare how long a disturbance lasts. At the joint station (`force_play_constraints`), pull the hanging basket sideways and release. Trace its allowed path with your hand. What would have to change in your point’s spring law to hold its distance from a pivot?

## Model notes

The zero-length check avoids dividing by zero; the force is capped at 150 N. The student point is placed by the hand while held, and resumes spring motion on release. A hinge keeps a pivot attached; this spring permits its length to change.


## Associative re-representation — central attachment versus off-centre plank

`06_spring.gd` applies its restoring force through the centre of a sphere, giving pure translation. Attach `spring_bodies_3d.gd` to an empty `Node3D` to hang a live `RigidBody3D` from the same spring constant (`stiffness = 20 N/m`, `rest_length = 1.0 m`) while swapping a centred sphere for an off-centre suspended plank.

<!-- student-code:spring_bodies_3d.gd -->
```gdscript
extends Node3D

@export_enum("centered_sphere", "off_center_plank", "heavy_cube") var hanging_form := "off_center_plank"
@export var stiffness := 20.0
@export var damping := 0.5
@export var rest_length := 1.0

const ANCHOR := Vector3(0.0, 3.0, 0.0)
var _body: RigidBody3D
var _tether: MeshInstance3D
var _local_hook := Vector3.ZERO

func _ready() -> void:
	_body = RigidBody3D.new()
	_body.position = Vector3(0.6, 1.8, 0.0)
	_body.mass = 2.5 if hanging_form == "heavy_cube" else 1.0
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.94, 0.42, 0.58)
	mi.material_override = mat
	if hanging_form == "off_center_plank":
		var b := BoxMesh.new()
		b.size = Vector3(1.20, 0.12, 0.24)
		mi.mesh = b
		_local_hook = Vector3(-0.48, 0.0, 0.0)
	elif hanging_form == "heavy_cube":
		var c := BoxMesh.new()
		c.size = Vector3.ONE * 0.48
		mi.mesh = c
	else:
		var s := SphereMesh.new()
		s.radius = 0.20
		s.height = 0.40
		mi.mesh = s
	_body.add_child(mi)
	add_child(_body)

	_tether = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.02
	cm.height = 1.0
	_tether.mesh = cm
	add_child(_tether)

func _physics_process(_delta: float) -> void:
	var world_hook := _body.to_global(_local_hook)
	var offset := to_global(ANCHOR) - world_hook
	var dist := offset.length()
	var force := -damping * _body.linear_velocity
	if dist > 0.001:
		force = (offset / dist * (dist - rest_length) * stiffness - damping * _body.linear_velocity).limit_length(150.0)
	_body.apply_force(force, world_hook - _body.global_position)

	var a := ANCHOR
	var b := to_local(world_hook)
	var d := b - a
	if d.length() > 0.001:
		_tether.position = (a + b) * 0.5
		_tether.scale = Vector3(1.0, d.length(), 1.0)
		_tether.quaternion = Quaternion(Vector3.UP, d.normalized())
```

Compare `"centered_sphere"` against `"off_center_plank"` with the exact same `stiffness`, `damping`, and `rest_length`. Because the hook pulls one end of the plank instead of its centre of mass, Hooke's single line of code splits into two coupled oscillations — vertical bounce and rotational pitching — that trade energy back and forth as they settle.


## Into the next room

Here a repeating movement comes from forces changing velocity. Next, make a similar repetition by assigning positions.

[Reflective text](final.md).


<!-- @pendulum_noise -->
## Optional comparison — a recorded push

**Learning elements:** common initial state; saved force input; tangential projection; matched damping comparison; replay; finite settling criterion.

Between the spring row and the swings, pull either black point and release. Both begin from the same angle. First compare external force off/on with matching damping. Then use MODE to send the same saved four-second push to both and change only B's damping. The motion continues for twenty seconds; the trace distinguishes the end of a push from the end of its consequence. These are angular models, not engine hinges. The primary spring lesson above remains the hall's first reconstruction.

The [complete companion tutorial](../../artifacts/pendulum_noise/tutorial.md) prints the model, point class, hand constraint, controls and scene. Replay the zero-input case, then the case with equal parameters, before comparing damping. Randomness and Noise later returns to how the saved input is produced.
