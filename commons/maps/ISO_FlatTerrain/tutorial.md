# Look beneath the height

**Learning elements**

- Height fields
- Volumetric fields
- Boundary crossings

<!-- @mc_flat_landscape -->

How many times can the ground be above the same place?

The turquoise landscape begins with hills. Walk around its edge. A gold line passes vertically through it; the small marks show where that line meets the generated surface. The desk reports one crossing. Choose another COLUMN. The height varies, but each tested column still has one answer.

Press HOLD. The earlier surface remains behind the live specimen. Now press INTERIOR once, then again. Look beneath the upper profile before reading the number. Something can disappear from the top view while becoming visible from the side. A fold may give the same vertical line more than one meeting with the boundary.

The first field begins with a familiar description:

```glsl
float terrainDensity = (surfaceHeight - worldPos.y) / 30.0;
float density = terrainDensity - caveNoise * params.caveStrength;
```

Here `surfaceHeight` depends on horizontal position. With cave strength zero, the second line leaves the first alone. Rise through a column and the density decreases steadily; at level zero it crosses at the assigned height. The hills can be rough or smooth. This description still gives each horizontal position only one height. It cannot independently specify a floor, an air gap and a ceiling there.

INTERIOR keeps that height function, sample domain and threshold unchanged. It changes the weight of a three-dimensional cave field: zero, 0.3, 0.4, then 0.8. Because that contribution varies with height too, the final field need no longer decrease steadily as you rise. A column can leave solid, enter air, and meet solid again.

On F153 HOLD the heightfield before testing a column with INTERIOR. Here is a version small enough to draw on paper. It replaces cave noise with a single pocket strongest at height zero. Attach it to an empty Node and change strength from zero to 0.3.

<!-- student-code:cut_one_column.gd -->
```gdscript
extends Node

@export var strength := 0.0

func solid_at(y: float) -> bool:
    var pocket := maxf(0.0, 1.0 - absf(y))
    return (2.25 - y) / 30.0 - strength * pocket > 0.0

func _ready() -> void:
    var was_solid := solid_at(-3.0)
    var crossings := 0
    for i in range(1, 97):
        var solid := solid_at(-3.0 + i / 16.0)
        if solid != was_solid:
            crossings += 1
        was_solid = solid
    print("Boundary crossings from bottom to top: ", crossings)
```

One crossing becomes three without moving the upper hill. Can you draw two different side views that give this column the same three readings? One might let you walk in from the side.

Try the strongest setting. The marked column is chosen from a fixed set of 25 by 25 test positions, with the most crossings shown first after a rebuild. COLUMN moves through that set. These are intersections with the extracted triangles. They are evidence at particular positions, rather than a complete account of the continuous field or the whole landscape.

The cave term can also lower the upper surface. Holding the height function steady does not hold the final skyline steady: both terms contribute to the boundary. Compare with your held copy. Which difference did you notice first—the changed silhouette, or the space beneath it?

The earlier noise rooms gave us variation we could recognise as terrain. Here we ask what that variation is allowed to describe. Adding more detail to a height function cannot give it a second answer at the same position. Changing the description can. Even then, an enclosed pocket may offer no entrance. A visual opening may be too small for a body. This miniature's column counter does not decide either question for us.

<!-- @mc_overhang_landscape -->

The amber landscape starts from a height field too. Press TERMS and watch it acquire contributions one at a time: overhang, cave, arch, then outcrop. Keep the turquoise specimen as it is while you examine the amber one from the side.

Its description gathers several tendencies:

```glsl
density = baseTerrain - overhangDensity - caveStrength
        - archStrength + outcropStrength;
```

Each contribution has its own spatial mask and noise calculation. The two specimens share an extractor, but they are not a matched pair differing by one switch. The left experiment varies the weight of one interior field. The right experiment adds different terms to a composition. Distinguish those questions before comparing the results.

The names suggest things to look for. Does the setting called “arched” give you an arch you can recognise here? Where does it fail to do so? A word on the desk names an intention; the field, sampling and selected domain make the actual surface. The gap between those accounts is part of the encounter.

RESET returns both reference fields and keeps the held surface. Neither specimen is rescaled or lifted to improve its fit as the values change. Some differences are small. Come closer, change your viewpoint, or keep the question open. More terms need not produce more usable space.


## Build the volumetric cross-section and crossing probe in 3D

Attach `overhang_slice_3d.gd` to an empty `Node3D`. It draws a 3D vertical cross-section of `base_terrain - cave_strength * pocket`, drops a gold vertical test column at `probe_column`, and places bright pink spheres at every boundary crossing along that column.

<!-- student-code:overhang_slice_3d.gd -->
```gdscript
extends Node3D

@export_range(0.0, 0.8, 0.1) var cave_strength := 0.4
@export_enum("round_pocket", "tilted_slot") var pocket_shape := "round_pocket"
@export_range(0, 19, 1) var probe_column := 10

func _solid_at(x: float, y: float) -> bool:
    var hill := 0.45 * sin(x * 0.7) + 0.55
    var base_density := (hill - y) / 4.0
    var pocket: float
    if pocket_shape == "tilted_slot":
        pocket = maxf(0.0, 1.0 - absf(y - 0.25 * x) * 1.9)
    else:
        pocket = maxf(0.0, 1.0 - Vector2(x, y + 0.1).length() * 0.9)
    return base_density - cave_strength * pocket > 0.0

func _ready() -> void:
    var cols := 20
    var rows := 14
    var step := 0.18
    var rock_mat := StandardMaterial3D.new()
    rock_mat.albedo_color = Color(0.18, 0.68, 0.72)
    var block := BoxMesh.new()
    block.size = Vector3(step * 0.94, step * 0.94, step * 1.4)

    for ix in cols:
        for iy in rows:
            var x := (ix - cols * 0.5) * step
            var y := (iy - rows * 0.45) * step
            if _solid_at(x, y):
                var mi := MeshInstance3D.new()
                mi.mesh = block
                mi.material_override = rock_mat
                mi.position = Vector3(x, y, 0.0)
                add_child(mi)

    var px := (probe_column - cols * 0.5) * step
    var beam := MeshInstance3D.new()
    var cyl := CylinderMesh.new()
    cyl.top_radius = 0.02
    cyl.bottom_radius = 0.02
    cyl.height = rows * step
    beam.mesh = cyl
    var gold := StandardMaterial3D.new()
    gold.albedo_color = Color(0.98, 0.80, 0.22)
    beam.material_override = gold
    beam.position = Vector3(px, (rows * 0.05) * step, 0.16)
    add_child(beam)

    var pink := StandardMaterial3D.new()
    pink.albedo_color = Color(0.98, 0.28, 0.60)
    var prev := _solid_at(px, -rows * 0.45 * step)
    var crossings := 0
    for s in range(1, 140):
        var y := (-rows * 0.45 + float(s) / 140.0 * rows) * step
        var cur := _solid_at(px, y)
        if cur != prev:
            crossings += 1
            var mark := MeshInstance3D.new()
            var sp := SphereMesh.new()
            sp.radius = 0.065
            sp.height = 0.13
            mark.mesh = sp
            mark.material_override = pink
            mark.position = Vector3(px, y, 0.18)
            add_child(mark)
        prev = cur
    print("Column %d / pocket %s / strength %.2f -> %d crossings" % [probe_column, pocket_shape, cave_strength, crossings])
```

## Associative re-representation — enclosed bubble versus walk-in slot

Set `cave_strength = 0.4` and compare `pocket_shape = "round_pocket"` against `"tilted_slot"`. Both produce **3 crossings** on the central vertical probe column (`floor`, `ceiling`, `hilltop`), proving a pure heightfield could represent neither. Yet from the side view the round pocket seals itself off inside rock while the tilted slot breaks daylight at both edges — reminding you that three crossings on one line never prove a body can enter.

<!-- @ -->

Find the CPU terrain on the east side of the floor and the rhizome specimen just north of the console. Which would you inspect from underneath? Carry that question to Portal Landscape. Once an opening appears, where can it take us?
