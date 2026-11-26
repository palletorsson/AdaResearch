# The Surface Chases the Field

**Learning elements**

- Fixed sample addresses
- Time dependent values
- Occupancy histories

Noise evolves; the isosurface follows. Animation here is not motion — it is re-extraction.

At the animated noise explorer on F157, pick a fixed cell near the edge of the occupied region and watch the surface pass it. Try the same observation on a line of 64 fixed addresses. Attach this script to a Node. Predict the count at zero elapsed time, then try four seconds.

<!-- student-code:noise_occupancy.gd -->
```gdscript
extends Node

@export_range(0.0, 12.0, 0.5) var seconds_apart := 4.0

func _ready() -> void:
    var noise := FastNoiseLite.new()
    noise.seed = 157
    noise.frequency = 0.23
    var changed := 0
    for x in range(64):
        var before := noise.get_noise_3d(x, 0, 0) >= 0.0
        var after := noise.get_noise_3d(x, 0, seconds_apart * 0.6) >= 0.0
        if before != after:
            changed += 1
    print("Changed occupancy: %d / 64" % changed)
```

The count records cells that changed sides of the threshold between two readings. A cell could switch twice and disappear from this count. A different construction blends two seeded fields at the same addresses over time:

```gdscript
func blended_density(p: Vector3) -> float:
    var a := noise_a.get_noise_3d(p.x, p.y, p.z)
    var b := noise_b.get_noise_3d(p.x, p.y, p.z)
    return lerp(a, b, 0.5 + 0.5 * sin(t * 0.4))
```

With a scroll, blobs migrate across the room. With in-place evolution, they breathe — swelling, splitting, merging where they stand. Watch a blob divide: there is no "split" event anywhere in the code. Two maxima in the field drifted apart, and the threshold stopped connecting them.

Re-extracting every frame is the cost, so budget it:

```gdscript
func remesh() -> void:
    frame_counter += 1
    if frame_counter % 2 == 0:            # every other frame is plenty
        mesh_instance.mesh = extract(density, 24)   # modest resolution
```

Halving resolution is an 8× saving in cells; the eye forgives coarse triangles on a moving surface far more than it forgives a stutter.

Try: freeze `t` with a button. The mysterious breathing thing becomes an ordinary static sculpture instantly — proof that all the life was in the field's evolution, none of it in the geometry. Motion here is the *derivative of the field*, rendered; the previous sequence's calculus is running under this room.


## Build a live breathing field on fixed addresses in 3D

`noise_occupancy.gd` prints one count between two timestamps. Attach `breathing_field_3d.gd` to an empty `Node3D` to watch a 9x9x9 lattice of **stationary** nodes switch visibility in real time as the scalar field scrolls or breathes through them.

<!-- student-code:breathing_field_3d.gd -->
```gdscript
extends Node3D

@export var frozen := false
@export var in_place_blend := false
@export_enum("box", "sphere") var glyph_shape := "box"
@export_range(0.1, 2.0, 0.1) var speed := 0.6

var _noise_a := FastNoiseLite.new()
var _noise_b := FastNoiseLite.new()
var _cells: Array[MeshInstance3D] = []
var _coords: Array[Vector3] = []
var _elapsed := 0.0

func _ready() -> void:
    _noise_a.seed = 157
    _noise_a.frequency = 0.26
    _noise_b.seed = 257
    _noise_b.frequency = 0.26
    var mesh: Mesh
    if glyph_shape == "sphere":
        var s := SphereMesh.new()
        s.radius = 0.11
        s.height = 0.22
        mesh = s
    else:
        var b := BoxMesh.new()
        b.size = Vector3.ONE * 0.21
        mesh = b
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.30, 0.78, 0.90)
    var n := 9
    for ix in n:
        for iy in n:
            for iz in n:
                var c := Vector3(ix - 4, iy - 4, iz - 4)
                var mi := MeshInstance3D.new()
                mi.mesh = mesh
                mi.material_override = mat
                mi.position = c * 0.24
                add_child(mi)
                _cells.append(mi)
                _coords.append(c)
    _update_field()

func _process(delta: float) -> void:
    if frozen:
        return
    _elapsed += delta * speed
    _update_field()

func _update_field() -> void:
    var mix := 0.5 + 0.5 * sin(_elapsed * 1.2)
    for i in _cells.size():
        var c := _coords[i]
        var val: float
        if in_place_blend:
            var a := _noise_a.get_noise_3d(c.x, c.y, c.z)
            var b := _noise_b.get_noise_3d(c.x, c.y, c.z)
            val = lerpf(a, b, mix)
        else:
            val = _noise_a.get_noise_3d(c.x, c.y, c.z + _elapsed * 2.0)
        _cells[i].visible = val >= 0.05
        if glyph_shape == "sphere" and _cells[i].visible:
            var scale_factor := clampf(0.4 + val * 1.4, 0.4, 1.35)
            _cells[i].scale = Vector3.ONE * scale_factor
```

## Associative re-representation — fixed binary blocks versus pulsing spheres

First toggle `in_place_blend` to compare drifting migration (`false`) against stationary breathing (`true`). Then switch `glyph_shape` from `"box"` (binary on/off occupancy) to `"sphere"` (whose radius grows with the continuous excess above threshold). Not a single node translates across space, yet changing how each fixed address reports its scalar value turns choppy voxel popping into continuous swelling and pinching.
