# Influence, summed

**Learning elements**

- Influence accumulation
- Source arrangements
- Falloff functions

A metaball is a source, not a small solid. At every sample position the generator adds the source contributions, then extracts the surface at one threshold.

At the F158 console, look between the sources. Rebuild just that neck with two equal sources and an inverse-square kernel. Attach this to a Node. Predict whether the midpoint stays inside when you double the separation from one metre to two.

<!-- student-code:metaball_neck.gd -->
```gdscript
extends Node

@export_range(0.5, 3.0, 0.05) var separation := 1.0

func contribution(source: Vector3, sample: Vector3) -> float:
    return 0.25 / maxf(source.distance_squared_to(sample), 0.0001)

func _ready() -> void:
    var offset := Vector3.RIGHT * separation / 2.0
    var density := contribution(-offset, Vector3.ZERO) + contribution(offset, Vector3.ZERO)
    print("Midpoint density: %.2f, inside: %s" % [density, density >= 1.0])
```

The midpoint reads 2.00, then 0.50. With the threshold fixed at 1.00, the neck disappears while both sources are still present.

Start with EMPLACE. The count remains ten while the same sources are arranged as column, ring, pair, shell or scatter. This is a change in provenance: where the contributors stand. KERNEL changes the falloff while the positions remain fixed. Compare the neck, the isolated lobes and the points where a bridge disappears.

HOLD keeps a copy of the earlier mesh. RULE opens the short statement that the visible surface is a threshold event, not a census of objects. The raymarched and Nakama specimens keep alternative implementations in view without collapsing them into one answer.


## Build the summed metaball bridge in 3D

`metaball_neck.gd` tests only the midpoint. Attach `metaball_neck_3d.gd` to an empty `Node3D` to evaluate the summed field of two sources across a 16x10x10 volume and watch the neck form and snap as `separation` changes.

<!-- student-code:metaball_neck_3d.gd -->
```gdscript
extends Node3D

@export_range(0.6, 2.2, 0.1) var separation := 1.0
@export_enum("euclidean", "chebyshev_box") var distance_metric := "euclidean"
@export_enum("inv_square", "smooth_cubic") var falloff_kernel := "inv_square"

func _metric_dist(a: Vector3, b: Vector3) -> float:
    var d := (a - b).abs()
    if distance_metric == "chebyshev_box":
        return maxf(d.x, maxf(d.y, d.z))
    return d.length()

func _kernel(dist: float) -> float:
    if falloff_kernel == "smooth_cubic":
        var r := 0.85
        if dist >= r:
            return 0.0
        var u := 1.0 - (dist * dist) / (r * r)
        return 1.6 * u * u
    return 0.25 / maxf(dist * dist, 0.002)

func _ready() -> void:
    var left := Vector3(-separation * 0.5, 0.0, 0.0)
    var right := Vector3(separation * 0.5, 0.0, 0.0)
    var step := 0.16
    var lobe_mat := StandardMaterial3D.new()
    lobe_mat.albedo_color = Color(0.24, 0.72, 0.88)
    var neck_mat := StandardMaterial3D.new()
    neck_mat.albedo_color = Color(0.98, 0.34, 0.64)
    var box := BoxMesh.new()
    box.size = Vector3.ONE * step * 0.94

    var neck_cells := 0
    for ix in range(-8, 9):
        for iy in range(-5, 6):
            for iz in range(-5, 6):
                var p := Vector3(ix, iy, iz) * step
                var c1 := _kernel(_metric_dist(p, left))
                var c2 := _kernel(_metric_dist(p, right))
                if c1 + c2 >= 1.0:
                    var bridge_only := c1 < 1.0 and c2 < 1.0
                    if bridge_only:
                        neck_cells += 1
                    var mi := MeshInstance3D.new()
                    mi.mesh = box
                    mi.material_override = neck_mat if bridge_only else lobe_mat
                    mi.position = p
                    add_child(mi)
    print("Separation %.2f / metric %s / bridge-only cells: %d" % [separation, distance_metric, neck_cells])
```

## Associative re-representation — liquid spheres versus cubic metaballs

Keep `separation = 1.0` and the exact same `>= 1.0` summation threshold, then switch `distance_metric` from `"euclidean"` to `"chebyshev_box"`. The magenta cells are the ones that exist **only** because both sources summed together (neither source alone crosses `1.0` there). Under Euclidean distance, those bridge cells form a smooth liquid waist; under Chebyshev distance (`max(|dx|, |dy|, |dz|)`), the exact same threshold snaps flat cubic faces together into a stepped architectural lintel.
