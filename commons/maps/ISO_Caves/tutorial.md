# On the enclosing side

**Learning elements**

- Entrance conditions
- Enclosing boundaries
- Bodily clearance

<!-- @mc_portal_landscape -->

The portal landscape is a promise made by a boundary. From the approach it looks like terrain with openings: stone rises, a ring declares a passage, and the field has been asked to join the two. Walk its edge first. Does the opening meet the floor, or does the name “portal” ask you to supply a route the mesh has not made?

The generator carries a count and a burial choice:

```gdscript
num_portals = 7
burial = "straddling"
```

Press PORTALS and watch the rings multiply. Press BURIAL to move the same family of portals from sunken to standing to floating. A change in count is a change in repetition. A change in burial is a change in the relation between a boundary and the floor. Neither word guarantees that a body can cross.

<!-- @mc_inside_cave -->

Now turn towards the enclosing cave. The same kind of sampled boundary is no longer a facade in front of you. It is above, beside and behind the eye. Press PLUMB once, then OCTAVES once. Notice which changes you can read from outside and which only become legible when the wall closes around your viewpoint.

```glsl
density = ridged_noise(p) - plumbScale * (p.y + 100.0) / 300.0;
```

`plumb` is a written vertical bias: bedded, overturned, weightless or steep. `octaves` decides how many scales of the ridged sum survive. The field is sampled at a level and extracted into triangles. It is not a cave because the label says so; it becomes an interior when the classified air has enough width, headroom and an entrance.

Press HOLD before changing the field. The earlier view stays behind the live specimen as a memory of the surface. A column can show several crossings, but a counter is not a body. Follow the wall, look back to the entrance, and test the route with your own clearance rather than with the most dramatic chamber in view.

To isolate PLUMB on F155, lend two sample points the same ridged-noise reading. They differ only in height. Attach this script to an empty Node. Before running it, predict which setting will give both heights the same density.

<!-- student-code:plumb_pair.gd -->
```gdscript
extends Node

func density(y: float, plumb: float) -> float:
    var shared_ridge := 0.9
    return shared_ridge - plumb * (y + 100.0) / 300.0

func _ready() -> void:
    var settings := {"bedded": 1.0, "overturned": -1.0, "weightless": 0.0, "steep": 3.0}
    for name_of_rule: String in settings:
        var plumb: float = settings[name_of_rule]
        print("%s: %.2f below, %.2f above" % [
            name_of_rule, density(-25.0, plumb), density(50.0, plumb)])
```

In the actual cave the two positions generally have different noise readings too. Changing PLUMB removes, reverses or steepens one vertical influence. Keep OCTAVES fixed while comparing the live surface with the held one.

<!-- @queer_marching_cave -->

The long cave west of the console keeps a different vocabulary: bulge and resolution. It is a useful remainder, not a third answer to the same control panel. Its folds make the distinction felt: topology is not only whether a surface exists, but which bodies its passages permit.


## Build the plumb cave slice and upright body marker in 3D

`plumb_pair.gd` compares two heights numerically. Attach `plumb_cave_3d.gd` to an empty `Node3D` to see how `bedded`, `overturned`, `weightless` and `steep` reorganize a ridged-noise cave around a standing `1.70 m` turquoise reference body.

<!-- student-code:plumb_cave_3d.gd -->
```gdscript
extends Node3D

@export_enum("bedded", "overturned", "weightless", "steep") var plumb_mode := "bedded"
@export_enum("upright_capsule", "wide_slab") var body_form := "upright_capsule"

const PLUMBS := {
    "bedded": 1.0,
    "overturned": -1.0,
    "weightless": 0.0,
    "steep": 2.4,
}

func _ready() -> void:
    var noise := FastNoiseLite.new()
    noise.seed = 155
    noise.frequency = 0.24
    var plumb: float = PLUMBS[plumb_mode]

    var rock_mat := StandardMaterial3D.new()
    rock_mat.albedo_color = Color(0.32, 0.36, 0.44)
    var block := BoxMesh.new()
    block.size = Vector3.ONE * 0.24

    for ix in range(-6, 7):
        for iy in range(0, 12):
            for iz in range(-4, 5):
                var p := Vector3(ix, iy, iz) * 0.26
                var ridge := 1.0 - absf(noise.get_noise_3d(p.x * 2.5, p.y * 2.5, p.z * 2.5))
                var density := ridge * ridge - plumb * ((p.y - 1.3) / 2.2)
                if density > 0.48:
                    var mi := MeshInstance3D.new()
                    mi.mesh = block
                    mi.material_override = rock_mat
                    mi.position = p
                    add_child(mi)

    var body := MeshInstance3D.new()
    if body_form == "wide_slab":
        var bm := BoxMesh.new()
        bm.size = Vector3(1.10, 0.65, 0.65)
        body.mesh = bm
        body.position = Vector3(0.0, 0.45, 0.0)
    else:
        var cm := CapsuleMesh.new()
        cm.radius = 0.26
        cm.height = 1.70
        body.mesh = cm
        body.position = Vector3(0.0, 0.95, 0.0)
    var bmat := StandardMaterial3D.new()
    bmat.albedo_color = Color(0.18, 0.88, 0.82)
    body.material_override = bmat
    add_child(body)
```

## Associative re-representation — upright body versus low wide crawler

Switch `plumb_mode` from `"bedded"` to `"weightless"` and `"overturned"`, then swap `body_form` between `"upright_capsule"` and `"wide_slab"`. When `plumb` drops to zero the cave stops favouring floor over ceiling; an upright `1.70 m` standing body loses headroom immediately while a low wide body still finds pockets along the rock — showing why an interior only becomes a room in relation to a particular body.

<!-- @ -->

An isosurface gives inside and outside one calculation. On the tower floor, walk back towards the portal and watch when the cave ceiling becomes a facade again. A portal can be a hole that does not connect; an enclosing cave can be a room with no adequate entrance. The field supplies possibilities. A route is authored through width, collision and a body that can arrive.
