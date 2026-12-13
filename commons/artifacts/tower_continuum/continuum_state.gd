extends RefCounted
class_name ContinuumState

## Shared handoff payload passed between adjacent stages of the Tower Continuum
## so Exit(Stage i) == Entry(Stage i+1) without hidden cuts or prop swaps.

var point_pos: Vector3 = Vector3.ZERO
var line_a: Vector3 = Vector3(-0.42, 0.0, 0.0)
var line_b: Vector3 = Vector3(0.42, 0.0, 0.0)
var trace_pts: PackedVector3Array = PackedVector3Array()
var tri_verts: Array[Vector3] = [
	Vector3(-0.42, -0.26, 0.0),
	Vector3(0.42, -0.26, 0.0),
	Vector3(0.04, 0.42, 0.0),
]
var cube_size: float = 0.62
var chroma_filter_amount: float = 1.0  # 1.0 on F000-F030, opens 1.0 -> 0.0 at F031
var frame_counter: int = 0


static func ease_io(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func ease_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return 1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x)
