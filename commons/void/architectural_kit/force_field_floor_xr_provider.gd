extends XRToolsMovementProvider
## Non-exclusive XRTools movement provider for F048's Full-Floor Kinetic Vector Force Field.
## Applies the real vector field velocity as ground_velocity on the active tiled deck while
## keeping full VR thumbstick locomotion, headset tracking, jumping, and calm zero-force
## sanctuary plinths intact.
@export var order: int = 16
var receiver: XRToolsPlayerBody


func physics_movement(delta: float, body: XRToolsPlayerBody, disabled: bool) -> bool:
	if body != receiver or disabled or not enabled or not body.enabled:
		is_active = false
		return false
	var active: Node3D = null
	for zone in get_tree().get_nodes_in_group("ada_force_floor_field"):
		if zone is Node3D and zone.can_process() and zone.has_method("_point_inside") and zone._point_inside(body.global_position):
			active = zone as Node3D
			break
	if active == null:
		is_active = false
		return false
	is_active = true
	var fvel: Vector3 = active.call("sample_world_field_velocity", body.global_position)
	if body.on_ground:
		body.ground_velocity += fvel
	else:
		body.velocity += Vector3(fvel.x, 0.0, fvel.z) * 0.45 * delta
	return false
