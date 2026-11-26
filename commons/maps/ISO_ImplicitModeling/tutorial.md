# Shape as a Condition

**Learning elements**

- Signed distance fields
- Shape composition
- Surface representations

A sphere is not vertices. It is a sentence: every point whose distance from the center equals the radius. Implicit modeling takes the sentence as the object.

Signed distance functions are the cleanest dialect — each returns *how far to the surface*, negative inside:

```gdscript
func sd_sphere(p: Vector3, r: float) -> float:
    return p.length() - r

func sd_box(p: Vector3, b: Vector3) -> float:
    var q := p.abs() - b
    return q.max(Vector3.ZERO).length() + min(max(q.x, max(q.y, q.z)), 0.0)

func sd_torus(p: Vector3, R: float, r: float) -> float:
    return Vector2(Vector2(p.x, p.z).length() - R, p.y).length() - r
```

The payoff is an algebra. Solid modeling becomes three one-liners:

```gdscript
func op_union(a: float, b: float) -> float:        return min(a, b)
func op_intersect(a: float, b: float) -> float:    return max(a, b)
func op_subtract(a: float, b: float) -> float:     return max(a, -b)
```

`min` says "the nearer surface wins" — union. `max` keeps only where both are inside — intersection. Negating one flips its inside out — subtraction. The entire CSG chapter of this curriculum, three functions.

On F159, compare the field study with the neighbouring contact studies. To see exactly where a join begins, put two unit spheres 2.2 metres apart. The midpoint is 0.1 metres outside either sphere. Attach this script to a Node. Predict whether a blend width of 0.2 can close the gap, then try 0.6.

<!-- student-code:field_join.gd -->
```gdscript
extends Node

@export_range(0.0, 1.0, 0.05) var blend_width := 0.2

func op_smooth_union(a: float, b: float, k: float) -> float:
    if k <= 0.0:
        return minf(a, b)
    var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return lerpf(b, a, h) - k * h * (1.0 - h)

func _ready() -> void:
    var result := op_smooth_union(0.1, 0.1, blend_width)
    print("Midpoint field: %.3f, inside: %s" % [result, result < 0.0])
```

The midpoint changes from +0.050 to −0.050. Increasing the blend width has made material between two unchanged spheres. The same blend can be used in a larger model:

```gdscript
func model(p: Vector3) -> float:
    var body := op_smooth_union(sd_sphere(p - Vector3(0, 1, 0), 1.0),
                                sd_box(p, Vector3(1.2, 0.4, 1.2)), 0.3)
    return op_subtract(body, sd_torus(p - Vector3(0, 1.2, 0), 0.9, 0.25))
```

Marching cubes can turn `model` into triangles. A matching collision shape gives a player something to stand on. A raymarcher can draw the same field directly.

Try: change one constant and re-extract. There is no undo stack because there was never an edit — only a claim about space, revised. The mesh was always just a quotation from the function.


## Build the SDF composition algebra in 3D

`field_join.gd` prints one midpoint value. Attach `sdf_algebra_3d.gd` to an empty `Node3D` to evaluate the full smooth-union and torus-subtraction model across a 16x16x16 lattice and compare curved versus sharp operands under the same blend width.

<!-- student-code:sdf_algebra_3d.gd -->
```gdscript
extends Node3D

@export_range(0.0, 0.8, 0.05) var blend_width := 0.30
@export_enum("sphere_and_box", "two_boxes", "torus_and_box") var pair_mode := "sphere_and_box"

func _sd_sphere(p: Vector3, r: float) -> float:
    return p.length() - r

func _sd_box(p: Vector3, b: Vector3) -> float:
    var q := p.abs() - b
    return q.max(Vector3.ZERO).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0)

func _sd_torus(p: Vector3, big_r: float, small_r: float) -> float:
    return Vector2(Vector2(p.x, p.z).length() - big_r, p.y).length() - small_r

func _smooth_union(a: float, b: float, k: float) -> float:
    if k <= 0.001:
        return minf(a, b)
    var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return lerpf(b, a, h) - k * h * (1.0 - h)

func _model(p: Vector3) -> float:
    var base := _sd_box(p + Vector3(0.0, 0.35, 0.0), Vector3(0.75, 0.30, 0.75))
    var upper: float
    if pair_mode == "two_boxes":
        upper = _sd_box(p - Vector3(0.0, 0.35, 0.0), Vector3(0.52, 0.52, 0.52))
    elif pair_mode == "torus_and_box":
        upper = _sd_torus(p - Vector3(0.0, 0.35, 0.0), 0.58, 0.22)
    else:
        upper = _sd_sphere(p - Vector3(0.0, 0.35, 0.0), 0.62)
    var joined := _smooth_union(upper, base, blend_width)
    var groove := _sd_torus(p - Vector3(0.0, 0.45, 0.0), 0.66, 0.18)
    return maxf(joined, -groove)

func _ready() -> void:
    var n := 16
    var step := 0.14
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.72, 0.52, 0.88)
    var cell := BoxMesh.new()
    cell.size = Vector3.ONE * step * 0.94
    for ix in n:
        for iy in n:
            for iz in n:
                var p := Vector3(ix - 7.5, iy - 7.5, iz - 7.5) * step
                if _model(p) <= 0.0:
                    var mi := MeshInstance3D.new()
                    mi.mesh = cell
                    mi.material_override = mat
                    mi.position = p
                    add_child(mi)
```

## Associative re-representation — sphere-on-plinth versus box-on-box fillet

Keep `blend_width = 0.30` and switch `pair_mode` from `"sphere_and_box"` to `"two_boxes"` and `"torus_and_box"`. The exact same three-line algebra (`smooth_union` + `subtract`) turns a curved base into a flared organic pedestal for a sphere, pulls a crisp concave fillet between two flat-faced boxes, and leaves a central bridge inside a torus ring — proving that blend width is never a purely decorative radius: it negotiates the geometry of whatever two claims meet.
