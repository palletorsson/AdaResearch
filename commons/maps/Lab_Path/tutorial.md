# Lab Path

**Learning elements — proposed focus**

_The labels below set the revision focus; the existing lesson still needs alignment._

- Encounter accounts
- Operation accounts
- Return experiments

The corridor back. Shared template across every sequence.

Build the corridor.

```gdscript
class_name LabPath extends Node3D

@export var source_sequence: String = ""
@export var target_lab_state: String = ""

func _ready() -> void:
    build_corridor_geometry()
    place_ambient_sphere()
    place_teleporter()
    configure_lighting()
```

Four standard components. Every sequence's exit uses the same recipe.

Build corridor geometry.

```gdscript
func build_corridor_geometry() -> void:
    var floor := MeshInstance3D.new()
    floor.mesh = BoxMesh.new()
    floor.mesh.size = Vector3(5, 0.1, 5)
    floor.position = Vector3(2.5, -0.05, 2.5)
    add_child(floor)
    var ceiling := MeshInstance3D.new()
    ceiling.mesh = BoxMesh.new()
    ceiling.mesh.size = Vector3(5, 0.1, 5)
    ceiling.position = Vector3(2.5, 2.5, 2.5)
    add_child(ceiling)
```

5x5 floor and ceiling. Low-key; nothing draws attention.

Place the ambient sphere.

```gdscript
func place_ambient_sphere() -> void:
    var sphere := DARK_SPHERE_SCENE.instantiate()
    sphere.position = Vector3(2.5, 1.5, 2.5)
    add_child(sphere)
```

A slow-pulsing dark sphere at the centre. The only visual feature.

Place the teleporter.

```gdscript
func place_teleporter() -> void:
    var teleporter := TELEPORTER_SCENE.instantiate()
    teleporter.position = Vector3(2.5, 0, 4.5)
    teleporter.target = "res://commons/maps/Lab/map.tscn"
    teleporter.target_state = target_lab_state
    add_child(teleporter)
```

At the far end of the corridor. Entering returns the learner to the Lab.

Configure soft lighting.

```gdscript
func configure_lighting() -> void:
    var light := DirectionalLight3D.new()
    light.light_energy = 0.3
    light.rotation = Vector3(-0.5, 0.3, 0)
    add_child(light)
    var environment := WorldEnvironment.new()
    environment.environment = preload("res://commons/environments/lab_path.tres")
    add_child(environment)
```

Low-energy light, plus a shared environment resource. Consistent across every sequence's corridor.

Fade to black on exit.

```gdscript
func _on_teleporter_activated() -> void:
    var fade := ColorRect.new()
    fade.color = Color(0, 0, 0, 0)
    add_child(fade)
    var tween := create_tween()
    tween.tween_property(fade, "color:a", 1.0, 0.3)
    tween.tween_callback(func():
        get_tree().change_scene_to_file("res://commons/maps/Lab/map.tscn")
    )
```

Brief fade prevents cut-to-Lab. Eye-friendly transition.

Pass state to the Lab.

```gdscript
func prepare_handoff() -> void:
    GameState.last_sequence_completed = source_sequence
    GameState.lab_target_state = target_lab_state
```

The Lab reads the state to decide how to present itself. Different sequences complete differently.

You can now build the shared corridor, ambient sphere, teleporter with target state, soft lighting, and fade-to-black transition. Chamber_Noise extends into the chamber for the Noise sequence.

Clamp to valid range.

```gdscript
func clamp_noise(value: float, low: float = -1.0, high: float = 1.0) -> float:
    return clamp(value, low, high)
```

Guarantees output stays in the expected range. Useful before writing to textures.

Log state each frame for later replay.

```gdscript
var state_log: Array = []

func log_state() -> void:
    state_log.append(current_snapshot())
    if state_log.size() > 600:
        state_log.pop_front()
```

Ring buffer of ten seconds at 60 Hz. Useful for replay or debugging.

## Build it: the same field as colour and as steps

The two decks on this floor carry one field: on FLAT SKIN the value is a colour, on WALKABLE RELIEF it is a colour and a height. Both decks hold a body, the second about five centimetres higher. This study lays two lanes of 24 tiles with colliders and measures the steps between neighbouring tiles on the second lane.

In your working Void scene, attach `flat_and_relief.gd` to an empty `Node3D` on a clear patch of slab and run the scene. The script needs no other file: it makes its own marks and one label, and prints what it measured.

**Predict.** `relief` is 0.05 m. How high is the largest step between two neighbouring tiles? At what `relief` does a step first pass 0.25 m, the step this study takes a body to manage?

<!-- student-code:flat_and_relief.gd -->
```gdscript
extends Node3D
## Walk the same field: one lane where the value is only a colour, one where it is a colour and a height.
@export var relief := 0.05          ## metres of height for a field value of 1 on the second lane
@export var seed_value := 31415
const TILES := 24
const TILE := 0.4
const STEP_A_BODY_TAKES := 0.25     ## metres


func measure() -> Dictionary:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = 0.6
	var values: Array = []
	for i in TILES:
		values.append(noise.get_noise_2d(0.0, i * TILE))
	var biggest := 0.0
	var too_high := 0
	for i in TILES - 1:
		var step := absf(float(values[i + 1]) - float(values[i])) * relief
		biggest = maxf(biggest, step)
		too_high += int(step > STEP_A_BODY_TAKES)
	return {"relief": relief, "largest_step_m": snappedf(biggest, 0.001), "steps_too_high": too_high, "of": TILES - 1, "values": values}


func _ready() -> void:
	var result := measure()
	for lane in 2:                                        # 0: flat skin, 1: walkable relief
		for i in TILES:
			var value := float(result.values[i])
			var tile := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			var top := 0.1 + (value * 0.5 + 0.5) * relief * float(lane)
			box.size = Vector3(1.2, top, TILE)
			shape.shape = box
			tile.add_child(shape)
			var look := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = box.size
			look.mesh = mesh
			var paint := StandardMaterial3D.new()
			paint.albedo_color = Color(value * 0.5 + 0.5, 0.3, 0.6)
			look.material_override = paint
			tile.add_child(look)
			tile.position = Vector3(lane * 1.8 - 0.9, top * 0.5, i * TILE - TILES * TILE * 0.5)
			add_child(tile)
	var label := Label3D.new()
	label.text = "RELIEF %.2f m  |  largest step %.3f m  |  %d of %d steps too high" % [relief, float(result.largest_step_m), int(result.steps_too_high), int(result.of)]
	label.position = Vector3(0, 1.8, 0)
	label.pixel_size = 0.004
	add_child(label)
	print("LANES ", {"relief": relief, "largest_step_m": result.largest_step_m, "steps_too_high": result.steps_too_high, "of": result.of})
```

**Measure.** As printed: `RELIEF 0.05 m  |  largest step 0.017 m  |  0 of 23 steps too high`. With `relief = 0.5`: largest step 0.172 m, still none too high. With `relief = 2.0`: 0.687 m, and 5 of the 23 steps are too high. The colours on the two lanes are the same at every tile for every one of these settings. The 0.25 m limit is this study's own constant (`STEP_A_BODY_TAKES`), not a measured property of the tower's walker; stand your own body on the second lane to find out what it does.
