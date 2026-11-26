# The relation between two points

**Learning elements**

- Displacement
- Length and direction
- Zero length
- Addition and projection

Take the two familiar points. Move one and watch the cylinder between them. Then move both by the same amount. Their addresses change; the gap between them stays the same.

## Make the small study

Continue the point class from Lines. Make two points report their separation as a vector, a length and a direction. Begin with those three readings; return to the projection after they make sense.

**The hall adds:** The hall adds two stations: joining movements by addition, and keeping the part of a movement along a rail.

Save `01_vectors.gd` beside your shared files and use it on `PointStudy`. [Setup and complete shared code](../../../doc/book/course/forces-shared-code.md).

## Complete code — 01_vectors.gd

<!-- student-code:01_vectors.gd -->

```gdscript
extends "study.gd"
var a = Point.new()
var b = Point.new()
var segment: MeshInstance3D
var reading: Label3D

func _ready() -> void:
    add_child(a)
    add_child(b)
    for point in [a, b]:
        point.freeze = true
        point.release_mode = XRToolsPickable.ReleaseMode.FROZEN
    a.position = Vector3(-0.5, 1.2, 0)
    b.position = Vector3(0.5, 1.5, 0)
    segment = rod()
    reading = caption("")

func relation() -> Dictionary:
    var displacement: Vector3 = b.position - a.position
    var length := displacement.length()
    var direction := Vector3.ZERO
    if length > 0.0001:
        direction = displacement / length
    var along_x := Vector3.RIGHT * displacement.dot(Vector3.RIGHT)
    return {"displacement": displacement, "length": length,
        "direction": direction, "along_x": along_x,
        "remainder": displacement - along_x}

func _process(_delta: float) -> void:
    var r := relation()
    join(segment, a.position, b.position)
    reading.text = "gap %s m\nlength %.2f m\ndirection %s" % [
        r.displacement, r.length, r.direction]
```

## Read the change

`b.position - a.position` gives the movement from a to b in the study’s local coordinates. Its three components tell us how far to move along each axis. `length()` measures the whole gap.

Divide that displacement by its length to keep only direction. The result has length one. When the points meet, the `if` leaves direction at zero: there is no direction to recover from a zero-length gap.

Read the projection last. `dot(Vector3.RIGHT)` takes the signed X component. Multiplying it by `Vector3.RIGHT` makes a vector along X; subtracting it from the full displacement leaves the remainder. Add the two parts and you get the original displacement back. This is another use of vector addition.

## Change one thing

Place the endpoints three metres apart along X and four along Y. Predict a five-metre gap, then check it. Move both together and check again. Finally bring them together: the cylinder disappears and the direction reads zero.

To inspect the projection, temporarily display `r.along_x` and `r.remainder` in the caption. The complete example already calculates both; its first readout shows only gap, length and direction.

## Model notes

The cylinder draws a relation. It applies no force. These positions share the PointStudy frame, so subtracting them is meaningful.


## Associative re-representation — same displacement, three spatial forms

`01_vectors.gd` draws one rod between two spheres inside `PointStudy`. To run the same separation vector standalone in an empty 3D scene — and see how different physical forms express the exact same displacement `b - a` — attach `vector_forms_3d.gd` to a `Node3D`.

<!-- student-code:vector_forms_3d.gd -->
```gdscript
extends Node3D

@export var point_a := Vector3(-1.5, 0.4, 0.0)
@export var point_b := Vector3(1.5, 2.4, 0.0)
@export_enum("rod_and_beads", "right_angle_stair", "pitched_plank") var relation_form := "right_angle_stair"

func _ready() -> void:
	var disp := point_b - point_a
	var along_x := Vector3(disp.x, 0.0, 0.0)
	var remainder := disp - along_x
	var cyan := _mat(Color(0.20, 0.84, 0.90))
	var gold := _mat(Color(0.98, 0.78, 0.22))
	var pink := _mat(Color(0.95, 0.30, 0.60))

	_dot(point_a, cyan)
	_dot(point_b, pink)
	if relation_form == "right_angle_stair":
		var corner := point_a + along_x
		_bar(point_a, corner, 0.07, gold)
		_bar(corner, point_b, 0.07, pink)
		_bar(point_a, point_b, 0.025, cyan)
	elif relation_form == "pitched_plank":
		var plank := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.45, disp.length(), 0.06)
		plank.mesh = box
		plank.material_override = gold
		plank.position = (point_a + point_b) * 0.5
		if disp.length() > 0.001:
			plank.quaternion = Quaternion(Vector3.UP, disp.normalized())
		add_child(plank)
	else:
		_bar(point_a, point_b, 0.04, gold)

	var lbl := Label3D.new()
	lbl.text = "%s | gap %.2f m | along_x %.2f m | remainder %.2f m" % [
		relation_form, disp.length(), along_x.length(), remainder.length()
	]
	lbl.position = Vector3(0.0, 3.0, 0.0)
	lbl.pixel_size = 0.004
	add_child(lbl)

func _dot(pos: Vector3, mat: StandardMaterial3D) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.11
	s.height = 0.22
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	add_child(mi)

func _bar(a: Vector3, b: Vector3, r: float, mat: StandardMaterial3D) -> void:
	var d := b - a
	if d.length() < 0.001:
		return
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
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

Keep `point_a` and `point_b` fixed and switch `relation_form` across `"rod_and_beads"`, `"right_angle_stair"`, and `"pitched_plank"`. The gap length never changes, yet the stair exposes the horizontal projection `along_x` and vertical remainder as walk-and-climb legs while the pitched plank immediately reveals whether that diagonal is too steep to walk.


## Into the next room

Keep the distinction between a position and a displacement. In Launch, a vector describes how much position changes each second.

[Reflective text](final.md).
