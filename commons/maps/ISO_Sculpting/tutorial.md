# Add a contribution

**Learning elements**

- Spatial contributions
- Operation history
- Ordered subtraction

<!-- @mc_sculpt_vr -->

When two rounded deposits meet, where does their seam go?

Begin with the two deposits inside the framed volume. Their centres are 0.90 metres apart and each radius is 0.30 metres. There is room between them. Press PAIR to bring their centres to 0.65 metres apart, then 0.45. Before each change, predict whether a neck will appear. The deposits keep their radii; the relation between them changes.

HOLD keeps the current surface beside the live volume. Now press ADD. A gold point marks where the desk places its quarter-metre brush contribution. Inspect the join from another angle before adding again. A short, located edit gives you something you can explain; repeated deposits combine before their effects become easy to separate.

In VR, move a controller into the framed volume and hold its trigger briefly. The active ADD or ERASE mode also applies to this hand gesture. The desk offers a repeatable location for comparison; the controller supplies your own. Move outside the volume and the brush no longer deposits. That frame is a limit of this instrument, not the edge of space.

The brush does not push a particular triangle into a new position. Its location is translated into the generator's coordinates and stored as a contribution with a centre and radius. The field combines sphere-like distance descriptions with a smooth blending operation, then extracts the surface again.

The changed join is therefore a result of several decisions: where you deposited, how wide the contribution is, how contributions are blended and how finely the field is sampled. Your gesture participates in the form without directly specifying every point of its boundary.

The gyroid changed a repeating spatial expression. This sculptor adds local descriptions to a collection. Both approaches return to the same task of finding a visible boundary from values, but they distribute authorship differently across the volume.

Press ERASE. It uses the same marked centre and nominal radius as ADD. Look for the new inward-facing boundary, then compare with your held surface. The earlier implementation accidentally turned erasure into another addition by discarding a negative sign. Here that sign survives into the field calculation.

At the lesson's selected level of zero, the distinction can be written as two operations. The brush field is distance from its centre minus its radius:

```glsl
// deposit
field = smooth_union(field, brush, blend);
// cut
field = max(field, -brush);
```

The cut is a new contribution to the recorded history. It does not remove a record of the earlier gesture. ADD after ERASE can fill some of the cut again; ERASE after ADD leaves the cut. Order has become part of the form. Subtraction also has a sharper junction here than the smooth addition. They are different operations, not perfect opposites or an undo command.

Keep one location in sight on F152 while you compare those two histories. In this small test the sample lies 20 cm from the centre of a 30 cm seed and at the centre of a 25 cm brush. Use a 5 cm blend band for the practice calculation. Attach the script to a Node and compare the signs.

<!-- student-code:brush_history.gd -->
```gdscript
extends Node

func smooth_union(a: float, b: float, width: float) -> float:
    var h := clampf(0.5 + 0.5 * (b - a) / width, 0.0, 1.0)
    return lerpf(b, a, h) - width * h * (1.0 - h)

func _ready() -> void:
    var seed := 0.20 - 0.30
    var brush := 0.0 - 0.25
    var added := smooth_union(seed, brush, 0.05)
    var added_then_erased := maxf(added, -brush)
    var erased := maxf(seed, -brush)
    var erased_then_added := smooth_union(erased, brush, 0.05)
    print("ADD then ERASE: ", added_then_erased)
    print("ERASE then ADD: ", erased_then_added)
```

Positive puts the sample in air, negative in material. Both histories contain one addition and one cut. To reproduce the result at this point, which other piece of information must a saved sculpture keep?

PAIR replaces the live history with the next pair of deposits. RESET returns the wide pair and ADD mode; both keep the held surface. The display records how many contributions remain. Two different histories can leave a similar-looking boundary, and the same number of records can describe quite different bodies.

The extractor still samples 64 points per axis. Your hand moves between samples and between recorded strokes. The brush cannot promise to keep every distinction in the gesture. There is also a less visible limit: after five hundred contributions the generator drops the oldest. A cut may remain in the history after the deposit it once cut has been forgotten. This instrument's memory helps make the body, and also decides what it can cease to remember.


## Build the ordered brush history in 3D

`brush_history.gd` checks one sample point. Attach `sculpt_history_3d.gd` to an empty `Node3D` to replay an ordered sequence of `add` (`smooth_union`) and `erase` (`maxf(field, -brush)`) deposits across a 14x10x14 3D volume and watch order alter the carved body.

<!-- student-code:sculpt_history_3d.gd -->
```gdscript
extends Node3D

@export var erase_after_add := true
@export_enum("sphere", "box") var brush_shape := "sphere"
@export_range(0.02, 0.25, 0.02) var blend_width := 0.08

func _smooth_union(a: float, b: float, k: float) -> float:
    var h := clampf(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return lerpf(b, a, h) - k * h * (1.0 - h)

func _brush_sdf(p: Vector3, center: Vector3, radius: float) -> float:
    var q := p - center
    if brush_shape == "box":
        var d := q.abs() - Vector3.ONE * radius
        return d.max(Vector3.ZERO).length() + minf(maxf(d.x, maxf(d.y, d.z)), 0.0)
    return q.length() - radius

func _evaluate(p: Vector3) -> float:
    var seed_a := (p - Vector3(-0.34, 0.0, 0.0)).length() - 0.34
    var seed_b := (p - Vector3(0.34, 0.0, 0.0)).length() - 0.34
    var field := _smooth_union(seed_a, seed_b, blend_width)
    var stroke_add := _brush_sdf(p, Vector3(0.0, 0.14, 0.0), 0.26)
    var stroke_cut := _brush_sdf(p, Vector3(0.0, 0.14, 0.16), 0.22)
    if erase_after_add:
        field = _smooth_union(field, stroke_add, blend_width)
        field = maxf(field, -stroke_cut)
    else:
        field = maxf(field, -stroke_cut)
        field = _smooth_union(field, stroke_add, blend_width)
    return field

func _ready() -> void:
    var nx := 16
    var ny := 10
    var nz := 12
    var step := 0.095
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.86, 0.44, 0.30) if erase_after_add else Color(0.28, 0.74, 0.62)
    var cube := BoxMesh.new()
    cube.size = Vector3.ONE * step * 0.94
    var voxels := 0
    for ix in nx:
        for iy in ny:
            for iz in nz:
                var p := Vector3(
                    (ix - (nx - 1) * 0.5) * step,
                    (iy - (ny - 1) * 0.5) * step,
                    (iz - (nz - 1) * 0.5) * step
                )
                if _evaluate(p) <= 0.0:
                    var mi := MeshInstance3D.new()
                    mi.mesh = cube
                    mi.material_override = mat
                    mi.position = p
                    add_child(mi)
                    voxels += 1
    print("Order erase_after_add=%s / brush=%s / voxels=%d" % [erase_after_add, brush_shape, voxels])
```

## Associative re-representation — spherical bead versus flat chisel

First flip `erase_after_add` between `true` and `false`: the identical pair of strokes leaves a hollow scoop in one order and refills it into a domed bridge in the other. Then keep `erase_after_add = true` and switch `brush_shape` from `"sphere"` to `"box"`. Even with the exact same `smooth_union` width, a cubic brush leaves crisp flat cheek walls inside the cut while its added deposit rounds into fillets where it meets the two spherical seeds.

## Object lineage · Fire Extinguisher (Stage 3: solidifying isosurface foam)

Return to the fire extinguisher you first pressurized in Forces (`F052`), where its pink liquid splashed on walls and evaporated without leaving a body behind. Switch `extinguisher_jet` to `evolution_stage = "isosurface_foam"` (`commons/artifacts/fire_extinguisher/extinguisher_tool.gd`). Now every sprayed deposit feeds a positive smooth-union blob directly into the room's live Marching Cubes volume (`MarchingCubesSculpt.glsl`) and builds real trimesh collision — turning fleeting liquid into solid frosted pink-aqua ramps, bridges, and cover walls that can hold crates and walking bodies.

<!-- @ -->

The next room scales the same field-making idea towards terrain. Ask what additional relations a volume can describe beyond the single upper height of a conventional landscape.
