# Portal Landscape

**Learning elements**

- Spatial masks
- Signed field composition
- Controlled comparisons

At the F154 desk, HOLD a copy of the hillside before pressing TERMS. Examine the same patch as overhang, cave, arch and outcrop enter the calculation in order. RESET returns the live hillside and preserves the copy. CLEAR removes it. The held mesh has no collider. The domain, sample grid, selected level and display transform stay fixed. Which named term first gives this particular patch an opening? RULE reveals the combined expression after observation.

Build a landscape by summing signed terms. Before it, the density must already be allowed to read `y` — a heightfield alone can hold no doorway.

Start from the heightfield.

```gdscript
func surface_height(p: Vector3) -> float:
    return noise.get_noise_2d(p.x * 0.01, p.z * 0.01) * 15.0 \
         + noise.get_noise_2d(p.x * 0.03, p.z * 0.03) * 5.0

func base_terrain(p: Vector3) -> float:
    return (surface_height(p) - p.y) / 30.0
```

Positive below the ground, negative above. One height per column. Nothing here can fold over your head.

Subtract an overhang.

```gdscript
func overhang(p: Vector3, w: float) -> float:
    var n := fbm(p, 4)
    var elevation := smoothstep(-10.0, 20.0, surface_height(p))
    var height_mod := sin(p.y * 0.1) * 0.5 + 0.5
    return n * elevation * w * lerp(0.3, 1.0, height_mod)
```

The term reads `p.y`, so density stops being a function of the column. `elevation` zones it: overhangs on the hills, none in the valleys.

Subtract a cave.

```gdscript
func cave(p: Vector3, w: float) -> float:
    return ridged(p, 3) * smoothstep(40.0, -10.0, p.y) * w
```

Below y = 40 the mask opens. This is the rung at which the landscape acquires an interior.

Subtract an arch.

```gdscript
func arch(p: Vector3, w: float) -> float:
    var pillars := absf(noise.get_noise_2d(p.x * 0.05, p.z * 0.05))
    var bands := sin(p.y * 0.15) * 0.5 + 0.5
    var mask := smoothstep(0.3, 0.7, noise.get_noise_2d(p.x * 0.02, p.z * 0.02))
    mask *= smoothstep(30.0, 5.0, absf(p.y - surface_height(p)))
    return pillars * bands * mask * w
```

The horizontal noise varies the putative pillars across the ground. The sine term cuts bands through the height. A strong product can remove material there if the other terms leave the sum near the selected level.

Add an outcrop.

```gdscript
func outcrop(p: Vector3, w: float) -> float:
    var n := maxf(0.0, noise.get_noise_3d(p.x * 1.5, p.y * 1.5, p.z * 1.5))
    return n * n * smoothstep(surface_height(p) - 5.0,
                              surface_height(p) + 15.0, p.y) * w
```

The only added term. Clamped positive, then squared: it can put rock above the ground, never take any away.

Sum the five.

```gdscript
func density(p: Vector3, w: Array) -> float:
    return base_terrain(p) \
         - overhang(p, w[0]) - cave(p, w[1]) - arch(p, w[2]) \
         + outcrop(p, w[3])
```

One subtraction can move a sample across the threshold. A portal asks for more than that. Follow the candidate opening from both sides and see whether the excavated samples make one connected passage.

Name the rungs.

```gdscript
const LANDFORM_WEIGHTS: Dictionary = {
    "hillside": [0.0, 0.0, 0.0, 0.0],
    "overhung": [0.8, 0.0, 0.0, 0.0],
    "quarried": [0.8, 0.6, 0.0, 0.0],
    "arched":   [0.8, 0.6, 0.4, 0.0],
    "compound": [0.8, 0.6, 0.4, 0.3],
}
@export_enum("hillside", "overhung", "quarried", "arched", "compound") var landform: String = "compound"
```

Each rung adds one term. Try the same ladder at one invented sample. With the script attached to a Node, change the sampled cave contribution and watch which rung first changes sign.

<!-- student-code:one_terrain_sample.gd -->
```gdscript
extends Node

@export var cave_sample := 0.70

func _ready() -> void:
    var density := 0.50
    print("Hillside: ", density)
    density -= 0.8 * 0.25
    print("Overhung: ", density)
    density -= 0.6 * cave_sample
    print("Quarried: ", density)
    density -= 0.4 * 0.10
    print("Arched: ", density)
    density += 0.3 * 0.80
    print("Compound: ", density)
```

Threshold the sum.

```gdscript
func corner_bits(corners: PackedFloat32Array, iso: float) -> int:
    var bits := 0
    for i in 8:
        if corners[i] < iso:
            bits |= 1 << i
    return bits
```


## Build the five landform rungs in 3D

Attach `landform_rungs_3d.gd` to an empty `Node3D` to step through F154's exact five-term ladder (`hillside`, `overhung`, `quarried`, `arched`, `compound`) as a 3D miniature. Carved hillside cells render in slate blue; rock added by the positive `outcrop` term renders in amber so you can separate subtraction from addition at a glance.

<!-- student-code:landform_rungs_3d.gd -->
```gdscript
extends Node3D

@export_enum("hillside", "overhung", "quarried", "arched", "compound") var landform := "compound"
@export_enum("curved_arch", "square_lintel") var opening_shape := "curved_arch"

const WEIGHTS := {
    "hillside": [0.0, 0.0, 0.0, 0.0],
    "overhung": [0.8, 0.0, 0.0, 0.0],
    "quarried": [0.8, 0.6, 0.0, 0.0],
    "arched":   [0.8, 0.6, 0.45, 0.0],
    "compound": [0.8, 0.6, 0.45, 0.35],
}

func _ready() -> void:
    var w: Array = WEIGHTS[landform]
    var nx := 18
    var ny := 12
    var nz := 8
    var step := 0.18
    var rock_mat := StandardMaterial3D.new()
    rock_mat.albedo_color = Color(0.24, 0.48, 0.64)
    var outcrop_mat := StandardMaterial3D.new()
    outcrop_mat.albedo_color = Color(0.88, 0.60, 0.22)
    var cell_mesh := BoxMesh.new()
    cell_mesh.size = Vector3.ONE * step * 0.94

    for ix in nx:
        for iy in ny:
            for iz in nz:
                var p := Vector3(
                    (ix - (nx - 1) * 0.5) * step,
                    (iy - 2.0) * step,
                    (iz - (nz - 1) * 0.5) * step
                )
                var h := 0.72 + 0.32 * cos(p.x * 1.4) + 0.12 * sin(p.z * 2.0)
                var base := (h - p.y) * 0.6
                var overhang := maxf(0.0, sin(p.y * 2.8) * 0.5 + 0.5) * maxf(0.0, p.x * 0.35) * float(w[0])
                var cave := maxf(0.0, 1.0 - Vector2(p.x, p.y - 0.45).length() * 1.35) * float(w[1])
                var arch_cut: float
                if opening_shape == "square_lintel":
                    arch_cut = (1.0 if absf(p.x) < 0.48 and p.y > 0.05 and p.y < 0.82 else 0.0) * float(w[2])
                else:
                    arch_cut = maxf(0.0, 1.0 - Vector2(p.x * 1.3, p.y - 0.38).length() * 1.4) * float(w[2])
                var outcrop := maxf(0.0, sin(p.x * 3.5) * cos(p.z * 3.5)) * (1.0 if p.y > h - 0.15 and p.y < h + 0.42 else 0.0) * float(w[3])
                var total := base - overhang - cave - arch_cut + outcrop
                if total > 0.0:
                    var mi := MeshInstance3D.new()
                    mi.mesh = cell_mesh
                    mi.material_override = outcrop_mat if (base - overhang - cave - arch_cut <= 0.0 and outcrop > 0.0) else rock_mat
                    mi.position = p
                    add_child(mi)
```

## Associative re-representation — arched cutout versus square lintel

Set `landform = "arched"` and switch `opening_shape` between `"curved_arch"` and `"square_lintel"` while keeping the exact same subtraction weight `0.45`. A circular mask narrows headroom along the upper shoulders before the wall closes; a flat lintel preserves full shoulder height across the whole span — same scalar rung, different doorway geometry.


Ground, cliff and doorway leave the field the same way, through a level crossing on an edge. Which neighbouring cells would you need to inspect before calling an opening a doorway? Carry that test down to the enclosing cave.
