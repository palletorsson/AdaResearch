# Cave Generation

**Learning elements**

- Field scale
- Sampling resolution
- Construction methods

Give a volume one number per point and march it. Before it, the noise must be given a scale — a ratio between the field and the box that holds it.

At the two cave studies on F156, find a ledge you could recognise from the other side. How many samples would it take to keep that ledge? Attach this script to a Node. Keep the sampling grid fixed at 64 intervals and double the field scale from 13.5 to 27. Predict which feature gets fewer samples across it.

<!-- student-code:cave_sampling.gd -->
```gdscript
extends Node

@export_range(1.0, 32.0, 0.5) var noise_scale: float = 13.5
@export_range(1.0, 600.0, 1.0) var chunk_scale: float = 300.0
@export var noise_offset := Vector3.ZERO

func sample_pos(world_pos: Vector3) -> Vector3:
    return (world_pos + noise_offset) * noise_scale / chunk_scale

func _ready() -> void:
    var sample_spacing := chunk_scale / 64.0
    var advance := sample_pos(Vector3.RIGHT * sample_spacing).x - sample_pos(Vector3.ZERO).x
    var field_unit := sample_spacing / advance
    print("Metres per field unit: %.2f, grid intervals per unit: %.2f" %
        [field_unit, field_unit / sample_spacing])
```

One field unit spans 22.22 metres at the starting setting. It gets 4.74 grid intervals, then 2.37 when the scale doubles. These numbers describe the sampling budget. A noise peak can be narrower than one field unit.

Sum ridged octaves.

```gdscript
func ridged_sum(p: Vector3, octaves: int) -> float:
    var sum := 0.0
    var amplitude := 1.0
    var weight := 1.0
    for i in octaves:
        var n := 1.0 - absf(noise.get_noise_3d(p.x, p.y, p.z))
        n *= n * weight
        weight = clampf(n * 10.0, 0.0, 1.0)
        sum += n * amplitude
        p *= 2.0
        amplitude *= 0.5
    return sum
```

`1 - abs` folds the noise at zero, so its crossings become creases; squaring sharpens them. `weight` carries forward, so an octave may only paint where the one before it already ridged. Fissures, not static.

Add the one term that knows which way is down.

```gdscript
func density(world_pos: Vector3, plumb_scale: float, octaves: int) -> float:
    var sum := ridged_sum(sample_pos(world_pos), octaves)
    return -(world_pos.y + 100.0) / 300.0 * plumb_scale + sum
```

Everything above it is isotropic. One linear bias makes low regions solid and high air — a horizon from outside, a floor from inside.

Scale that one term.

```gdscript
const PLUMB_SCALES: Dictionary = {
    "bedded": 1.0, "overturned": -1.0, "weightless": 0.0, "steep": 3.0,
}
@export_enum("bedded", "overturned", "weightless", "steep") var plumb: String = "bedded"
```

At `weightless` the term is gone and the sponge is isotropic. Nothing else in the field separates up from down, so the cave stops having a floor.

Choose how many scales to compute.

```gdscript
@export_range(1, 6) var octaves: int = 6

func get_params_array():
    var params = super.get_params_array()
    params.append(float(clampi(octaves, 1, 6)))
    return params
```

At the starting setting, each octave halves the nominal scale from 22.22 m to 11.11 m to 5.56 m. The lattice below samples every 4.69 m. By that third reading, finer detail can disappear between samples or reappear as a misleading coarser pattern.

Lay the lattice.

```gdscript
const num_voxels_per_axis: int = 8 * 8   # work groups x local size

func run_compute() -> void:
    var list := rendering_device.compute_list_begin()
    rendering_device.compute_list_dispatch(list, 8, 8, 8)
    rendering_device.compute_list_end()
    rendering_device.submit()
```

262,144 cubes, each evaluated at its eight corners and cut against `iso_level`. No cell asks a neighbour anything, so one dispatch does the whole cave.

Count what came back.

```gdscript
num_triangles = counter_data_bytes.to_int32_array()[0]
verts.resize(num_triangles * 3)
```

A counter the cells incremented, not a size known in advance. How much cave there is cannot be told until the field has been evaluated.

Then look at the other body in the room.

```gdscript
@export var use_fallback: bool = false

func _create_simple_cave_mesh() -> void:
    for ring in range(101):
        var t: float = float(ring) / 100.0
        var r: float = 12.0 * (0.7 + 0.6 * sin(t * PI * 8.0))
        for seg in range(40):
            var a: float = float(seg) / 40.0 * TAU
            vertices.append(Vector3(cos(a) * r, sin(a) * r, (t - 0.5) * 200.0))
            normals.append(-Vector3(cos(a), sin(a), 0.0))
```

`marchingcave` sets `use_fallback = true`, so this runs and the shader never loads: a tube of rings around a winding line, normals turned inward. It reads as a cave and shares nothing with one. One surface was found in a field, the other was drawn, and the hall stands them side by side without saying which is which.


## Build the two cave constructions side by side in 3D

F156 places a scalar-field cave beside a tube built from rings around a winding centreline. Attach `field_vs_tube_3d.gd` to an empty `Node3D` to build both constructions next to each other: ridged noise sampled on a 12x12x12 lattice on the left, and an explicit `SurfaceTool` ring tube on the right.

<!-- student-code:field_vs_tube_3d.gd -->
```gdscript
extends Node3D

@export_range(4.0, 28.0, 2.0) var field_scale := 13.5
@export_range(3, 24, 1) var tube_sides := 12

func _ready() -> void:
    _build_field_cave(Vector3(-2.0, 0.0, 0.0))
    _build_ring_tube(Vector3(2.0, 0.0, 0.0))

func _build_field_cave(origin: Vector3) -> void:
    var noise := FastNoiseLite.new()
    noise.seed = 156
    noise.frequency = field_scale / 60.0
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.24, 0.54, 0.78)
    var block := BoxMesh.new()
    block.size = Vector3.ONE * 0.21
    var n := 11
    for ix in n:
        for iy in n:
            for iz in n:
                var p := Vector3(ix - 5, iy - 5, iz - 5) * 0.22
                var r := 1.0 - absf(noise.get_noise_3d(p.x, p.y, p.z))
                var density := r * r - (p.y * 0.25)
                if density > 0.56:
                    var mi := MeshInstance3D.new()
                    mi.mesh = block
                    mi.material_override = mat
                    mi.position = origin + p
                    add_child(mi)

func _build_ring_tube(origin: Vector3) -> void:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rings := 18
    var ring_pts: Array[Array] = []
    for r in rings + 1:
        var t := float(r) / float(rings)
        var center := Vector3(sin(t * TAU) * 0.35, cos(t * PI) * 0.20, (t - 0.5) * 2.4)
        var radius := 0.55 + 0.18 * sin(t * TAU * 2.0)
        var pts: Array[Vector3] = []
        for s in tube_sides:
            var a := float(s) / float(tube_sides) * TAU
            pts.append(origin + center + Vector3(cos(a) * radius, sin(a) * radius, 0.0))
        ring_pts.append(pts)
    for r in rings:
        for s in tube_sides:
            var ns := (s + 1) % tube_sides
            var a: Vector3 = ring_pts[r][s]
            var b: Vector3 = ring_pts[r][ns]
            var c: Vector3 = ring_pts[r + 1][ns]
            var d: Vector3 = ring_pts[r + 1][s]
            st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
            st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)
    st.generate_normals()
    var tube := MeshInstance3D.new()
    tube.mesh = st.commit()
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.84, 0.48, 0.26)
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    tube.material_override = mat
    add_child(tube)
```

## Associative re-representation — smooth bore versus four-walled shaft

Change `tube_sides` from `12` down to `4` (a square structural shaft) and `3` (a triangular tunnel), then double `field_scale` on the scalar-field specimen beside it. The explicit tube obeys your profile immediately everywhere along its spine because it was drawn from a cross-section; the field cave fragments and merges unpredictably because its boundary is discovered only where samples cross the level.
