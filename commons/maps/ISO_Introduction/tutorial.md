# A boundary made from values

**Learning elements**

- Scalar fields
- Level sets
- Finite sampling

<!-- @voxel_noise_demo -->

Where does this surface come from if nobody drew its outline?

Move around the blue specimen with pink triangle edges. Choose a visible boundary and follow it across several triangular patches. Look for a place where the outline turns sharply, then compare it with a smoother region. The large form is continuous-looking, but its visible surface has been assembled from small pieces.

Choose a short edge between two visible triangles and follow it towards the next patch. Then step back until those small divisions become difficult to distinguish. The overall form remains readable even as its construction recedes from view. Return closer and compare the two readings. Neither distance is the uniquely correct way to see the specimen: one reveals an assembled boundary and the other its larger organisation. What matters is remembering that a smooth-looking silhouette at a distance does not erase the finite pieces from which this display is made.

Before those pieces exist, the generator samples a noise field throughout a volume. Each sample receives a number. A chosen level divides the samples into two classes: values below it and values on the other side. Where neighbouring samples cross that level, the program estimates positions for a boundary.

An isosurface is the set of locations at one selected value of a scalar field. This mesh is a finite approximation to such a set. Its triangles connect estimated crossings; they are not the field itself, and the regions where no triangle appears still have field values.

The porous specimen in the previous room introduced the same distinction between values and visible form. Here, keep it in view while examining the polygon structure. The threshold did not add a decorative skin to a finished cave. It helped determine which boundary would exist in the first place.

Return to the desk. Before pressing LEVEL, choose a neck, an opening or a patch of boundary to watch. LEVEL cycles through 0.50, 0.45 and 0.55. The source field stays fixed: the same seed, noise settings, domain and sample positions. What changes is the value at which we ask for a surface. A piece may retreat, join another or disappear; the button does not promise the same event at every place.

On F148 use VIEW to switch from FIELD VALUES to CLASSIFIED SAMPLES on the same slice. Which marks change when you lower LEVEL? Attach the script below to an empty Node. It gives one cell eight fixed readings so you can follow a single corner into the case number.

<!-- student-code:one_cell.gd -->
```gdscript
extends Node

@export var level := 0.50

func _ready() -> void:
    var noise_samples := PackedFloat32Array([-0.8, -0.4, -0.05, 0.01, 0.12, 0.3, 0.55, 0.9])
    var case_number := 0
    for i in noise_samples.size():
        var density := (noise_samples[i] + 1.0) * 0.5
        if density < level:
            case_number |= 1 << i
    print("Level %.2f / case %d" % [level, case_number])
```

At 0.50 the script prints case 7. Try 0.45 and predict which corner loses its bit. Lowering the level means fewer samples can satisfy this comparison. It does not mean that every visible opening must grow. Boundary, enclosed volume and passage are different things to inspect.

Press HOLD to leave a second specimen to the right. Then RESET the live one. The held mesh remains where it was: a record of the earlier level and sampling, labelled with both. It has no collision of its own. The live specimen retains its generated collider. CLEAR removes the copy, leaving the live field alone.

SAMPLES asks a different question. It cycles through 24, 16 and 32 sample positions on each axis: 13,824, 4,096 and 32,768 values. The noise recipe and the extent of the sampled box stay the same. The 32-unit box is displayed at 0.15 of its source size on F148, spanning 4.8 metres. More samples refine this approximation; they do not supply knowledge about an original object hidden behind the noise.

A small passage may depend on both level and sampling. Absence from the mesh does not establish absence from the underlying field, particularly where a feature falls between widely separated samples. Nor does a visible hole establish clearance for your body. Hold that uncertainty beside the usefulness of the procedure: a few rules have made a boundary we can encounter, and its exclusions are now specific enough to test.


## Build the visible 3D scalar field in Godot

`one_cell.gd` prints one eight-bit mask in the console. To *see* how a scalar field turns into a 3D volume, attach `scalar_slice_3d.gd` to an empty `Node3D`. It evaluates `FastNoiseLite` across an 8x8x8 lattice, keeps every sample whose normalised density is below `level`, and highlights cells sitting on the boundary in magenta.

<!-- student-code:scalar_slice_3d.gd -->
```gdscript
extends Node3D

@export_range(0.25, 0.75, 0.05) var level := 0.50
@export_enum("box", "sphere", "prism") var glyph_shape := "box"
@export var grid_size := 8
@export var spacing := 0.28

func _ready() -> void:
    var noise := FastNoiseLite.new()
    noise.seed = 148
    noise.frequency = 0.28
    var occupied := {}
    for x in grid_size:
        for y in grid_size:
            for z in grid_size:
                var d := (noise.get_noise_3d(x, y, z) + 1.0) * 0.5
                if d < level:
                    occupied[Vector3i(x, y, z)] = true

    var body_mat := StandardMaterial3D.new()
    body_mat.albedo_color = Color(0.24, 0.56, 0.88)
    var edge_mat := StandardMaterial3D.new()
    edge_mat.albedo_color = Color(0.95, 0.28, 0.62)

    var center := Vector3.ONE * (grid_size - 1) * 0.5
    var dirs := [
        Vector3i(1, 0, 0), Vector3i(-1, 0, 0),
        Vector3i(0, 1, 0), Vector3i(0, -1, 0),
        Vector3i(0, 0, 1), Vector3i(0, 0, -1),
    ]
    for cell: Vector3i in occupied.keys():
        var on_boundary := false
        for d: Vector3i in dirs:
            if not occupied.has(cell + d):
                on_boundary = true
                break
        var node := MeshInstance3D.new()
        node.mesh = _make_glyph()
        node.material_override = edge_mat if on_boundary else body_mat
        node.position = (Vector3(cell) - center) * spacing
        add_child(node)

func _make_glyph() -> Mesh:
    if glyph_shape == "sphere":
        var s := SphereMesh.new()
        s.radius = spacing * 0.48
        s.height = spacing * 0.96
        return s
    if glyph_shape == "prism":
        var p := PrismMesh.new()
        p.size = Vector3.ONE * spacing * 0.94
        return p
    var b := BoxMesh.new()
    b.size = Vector3.ONE * spacing * 0.94
    return b
```

## Associative re-representation — swap the glyph, keep the field

Keep `level` at `0.50` and switch `glyph_shape` from `"box"` to `"sphere"` and then `"prism"` without touching the noise seed or threshold. The exact same set of classified coordinates produces three different visual claims about the volume: boxes pack face-to-face into a closed facade, spheres open diagonal gaps between neighbours that still share a face, and prisms tilt every silhouette toward one slope. Ask what part of a passage came from the scalar field and what part came from the shape you used to show each sample.

<!-- @ -->

The next room opens the local construction. Eight corner samples will select a case, and that case will tell the extractor which edges to join.
