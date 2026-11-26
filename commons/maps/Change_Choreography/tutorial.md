# The same return, a different cause

**Learning elements**

- Period
- Phase
- Relative rate
- Accumulated angle
- Prescribed motion

Watch two rods in the array (`phase_rod_array`) as you switch from equal rates to DRIFT. Compare a rod from each half. Does the angle between them stay put? Remember the spring on the previous floor. There you had to disturb a body before you could watch it return.

## Make the small study

Use two sphere points as the tips of two arms. Give each an angle and a turning rate. OFFSET changes one angle once; DRIFT changes how quickly that angle advances.

The installed rod array has twenty rotors and eyes that follow you. Its back two rows turn 4% faster in DRIFT.

At **The Frame You Were Given** (`frame_partition_study`), change NUMBER OF SLICES and follow the top of one rectangle against the fixed curve. At the conveyor (`force_trial_conveyor`), pull the gate open, let a few pieces through, then release it. Read the count **BEYOND GATE**. One control changes how closely you sample a given curve. The other changes which bodies pass. Which count would you save to describe each experiment?

Save `07_phase.gd` beside your shared files and use it on `PointStudy`. [Setup and complete shared code](../../../doc/book/course/forces-shared-code.md).

## Complete code — 07_phase.gd

<!-- student-code:07_phase.gd -->

```gdscript
extends "study.gd"
var points: Array[RigidBody3D] = []
var arms: Array[MeshInstance3D] = []
var angles := [0.0, 0.0]
var rates := [TAU / 6.0, TAU / 6.0]
var reading: Label3D

func _ready() -> void:
    for i in range(2):
        var point = Point.new()
        add_child(point)
        point.freeze = true
        point.enabled = false
        point.collision_layer = 0
        point.collision_mask = 0
        points.append(point)
        arms.append(rod())
    reading = caption("")
    button("OFFSET", Vector3(-0.5, 1, -0.8), offset)
    button("DRIFT", Vector3(0.5, 1, -0.8), drift)

func offset() -> void:
    angles[1] += PI / 4.0

func drift() -> void:
    rates[1] = TAU / 6.0 * 1.04

func _process(delta: float) -> void:
    for i in range(2):
        angles[i] = fposmod(angles[i] + rates[i] * delta, TAU)
        var pivot := Vector3(i * 1.6 - 0.8, 1.3, 0)
        points[i].position = pivot + Vector3(sin(angles[i]), cos(angles[i]), 0) * 0.6
        join(arms[i], pivot, points[i].position)
    reading.text = "gap %.1f degrees · prescribed position" % rad_to_deg(
        fposmod(angles[1] - angles[0], TAU))
```

## Read the change

`angles` stores where each arm is in its turn. `rates` stores how much angle it gains per second. `TAU` is one full turn, so `TAU / 6` completes it in six seconds.

Each frame adds rate times `delta`. The `sin` and `cos` you met in periodic motion turn the angle into a position on a circle. The point is frozen and has no collision; the script places it.

OFFSET adds 45° to one angle. With equal rates, the gap stays fixed. DRIFT raises one rate by 4%, so the gap keeps growing. `fposmod` wraps angles after each complete turn.

## Change one thing

Press OFFSET with equal rates and watch the 45° gap persist. Restart, press DRIFT and wait thirty seconds: predict an added gap of 72°. Change the rate difference to 2% and predict 36°.

## Model notes

The study accumulates angle, so a rate change preserves the current position. The installed rods compute angle from elapsed time, frequency and phase. Changing frequency there can produce an immediate jump in angle. Switch to DRIFT at two different times and compare where the first changed rod appears.


## Associative re-representation — one drifting angle array, three choreographies

`07_phase.gd` moves two spheres around circles. Attach `phase_forms_3d.gd` to an empty `Node3D` to drive an 8-element array with `4%` phase drift (`TAU / 6.0` on the front four, `1.04x` faster on the back four) across three spatial interpretations: orbiting dots, swinging corridor gates, or rising floor bars.

<!-- student-code:phase_forms_3d.gd -->
```gdscript
extends Node3D

@export_enum("orbiting_dots", "swinging_gates", "rising_bars") var phase_form := "swinging_gates"
@export var drift_ratio := 1.04

var _nodes: Array[MeshInstance3D] = []
var _angles: Array[float] = []
var _rates: Array[float] = []

func _ready() -> void:
	var front_mat := StandardMaterial3D.new()
	front_mat.albedo_color = Color(0.22, 0.74, 0.88)
	var back_mat := StandardMaterial3D.new()
	back_mat.albedo_color = Color(0.96, 0.36, 0.56)

	for i in 8:
		_angles.append(0.0)
		_rates.append((TAU / 6.0) * (drift_ratio if i >= 4 else 1.0))
		var mi := MeshInstance3D.new()
		mi.material_override = back_mat if i >= 4 else front_mat
		if phase_form == "swinging_gates":
			var g := BoxMesh.new()
			g.size = Vector3(0.75, 1.60, 0.08)
			mi.mesh = g
		elif phase_form == "rising_bars":
			var b := BoxMesh.new()
			b.size = Vector3(0.42, 0.24, 0.42)
			mi.mesh = b
		else:
			var s := SphereMesh.new()
			s.radius = 0.14
			s.height = 0.28
			mi.mesh = s
		add_child(mi)
		_nodes.append(mi)

func _process(delta: float) -> void:
	for i in 8:
		_angles[i] = fposmod(_angles[i] + _rates[i] * delta, TAU)
		var col := i % 4
		var row := i / 4
		var base := Vector3((col - 1.5) * 1.1, 1.0, (row - 0.5) * 1.4)
		if phase_form == "swinging_gates":
			_nodes[i].position = base
			_nodes[i].rotation.y = _angles[i]
		elif phase_form == "rising_bars":
			var h := 0.20 + (0.5 + 0.5 * sin(_angles[i])) * 1.30
			_nodes[i].position = Vector3(base.x, h * 0.5, base.z)
			_nodes[i].scale.y = h / 0.24
		else:
			_nodes[i].position = base + Vector3(sin(_angles[i]), cos(_angles[i]), 0.0) * 0.38
```

Watch the exact same `4%` phase drift in all three modes: on `"orbiting_dots"` you track an angle gap; on `"swinging_gates"` the front and back rows periodically align into an open corridor and then seal into crossed walls; on `"rising_bars"` the drift becomes a slowly beating wave across a walkable grid.


## Into the next room

A circular path can be prescribed. Next, let two points attract each other and see what path results.

[Reflective text](final.md).
