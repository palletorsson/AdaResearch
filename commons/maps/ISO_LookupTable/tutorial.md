# Eight samples, one local decision

**Learning elements**

- Corner classification
- Linear interpolation
- Local connectivity

<!-- @fifteen_cases_demo -->

What can eight corner samples tell you about the space between them?

Compare two tiles in the fifteen-case display. Find their corner indicators before following their triangle edges. Look for a tile with one separated corner, then another in which several corners share a classification. How does the boundary change when the arrangement of classified corners changes?

Choose a pair of indicators on opposite ends of an edge and ask whether their classifications agree. If they disagree, locate the corresponding boundary crossing where it is visible. Repeat on another edge before trying to read the whole tile. This lets you build an explanation from a relation small enough to check directly. When the corner arrangement becomes more complicated, retain that edge-by-edge reading instead of guessing a familiar shape. The case table organises many such local questions, but each crossing still begins with values at particular sample positions.

The corner values used by the indicators also feed the surface generator. A comparison with the threshold turns each corner into a bit. Eight bits provide a case number, which selects a triangle arrangement from a table. Edge crossings are then positioned using the numerical values at their endpoints.

These are two different uses of the samples. Their signs choose a connection pattern; their magnitudes help decide where a crossing lies along an edge. Two cells can choose the same table case while placing its triangle vertices at different positions.

The previous room showed the assembled surface. This display makes some of its recurring local decisions easier to inspect. The fifteen examples show selected arrangements, while the complete corner classification contains two hundred and fifty-six masks. Symmetries help relate cases; they do not remove every ambiguity about a continuous surface between samples.

There is another scale to attend to: the displayed pieces include surrounding sampled cells. Read the marked corners as the local question under study, rather than assuming every visible triangle belongs to one isolated cube.

Press TRACE. Gold markers appear where the cage edges cross the selected level. Choose one before pressing MARGIN. The values change from 0.30/0.70 to 0.14/0.54, then 0.44/0.84 and 0.48/0.88. The threshold remains 0.50. Every low value stays below it and every high value stays above it.

From the high endpoint toward the low endpoint, the crossing moves through 0.50, 0.10, 0.85 and 0.95 of the edge. Watch the marker before looking at the entire sheet. Its movement follows a small calculation:

On F149 the highlighted edge has endpoints you can see. To reproduce its gold mark on a one-unit edge, attach this script to an empty Node. Measure from the high corner and keep the same two endpoint positions for all four margins.

<!-- student-code:margin_on_one_edge.gd -->
```gdscript
extends Node

func _ready() -> void:
    var margins := [Vector2(0.70, 0.30), Vector2(0.54, 0.14),
        Vector2(0.84, 0.44), Vector2(0.88, 0.48)]
    for pair: Vector2 in margins:
        var fraction := (0.50 - pair.x) / (pair.y - pair.x)
        var mark := Vector3.ZERO.lerp(Vector3.RIGHT, fraction)
        print("High %.2f / low %.2f / mark at x %.2f" % [pair.x, pair.y, mark.x])
```

OPERANDS hides the extracted sheets, leaving the cages and samples. SURFACE removes those guides and shows the generated result. RESET restores the complete display and evenly spaced values. MARGIN changes the values in any of these views. Which view lets you explain what just happened, and which invites you to forget the construction?

The labels expose another convention. The inherited arrangement number sets bits for high-valued corners. The extractor sets bits for values below 0.50. Those masks are complements: arrangement 1 has table mask 254. The positions and values agree; the two names count opposite classes. “Inside” has not arrived with an independent physical meaning.

These are fifteen selected arrangements, including empty and full classifications, not a demonstrated exhaustive catalogue of distinct topologies. On alternating faces, corner classifications alone leave a connectivity question for the algorithm. This display shows the installed table’s choice; it does not compare every ambiguity-resolution strategy. Keep that limit available for a later experiment.


## Build one live marching cell in Godot

Attach `marching_cell_3d.gd` to an empty `Node3D` to inspect a single unit cube in 3D. Eight corner spheres show which corners sit below `level` (cyan) and above it (dark slate). For every edge whose endpoints disagree, the script interpolates the gold crossing point and stitches a live `SurfaceTool` triangle fan across the cut.

<!-- student-code:marching_cell_3d.gd -->
```gdscript
extends Node3D

@export_range(0.10, 0.90, 0.05) var level := 0.50
@export var use_midpoint_snap := false
@export var invert_sign_convention := false

const CORNERS: Array[Vector3] = [
    Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5),
    Vector3(0.5, -0.5, 0.5),   Vector3(-0.5, -0.5, 0.5),
    Vector3(-0.5, 0.5, -0.5),  Vector3(0.5, 0.5, -0.5),
    Vector3(0.5, 0.5, 0.5),    Vector3(-0.5, 0.5, 0.5),
]
const EDGES: Array[Vector2i] = [
    Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 0),
    Vector2i(4, 5), Vector2i(5, 6), Vector2i(6, 7), Vector2i(7, 4),
    Vector2i(0, 4), Vector2i(1, 5), Vector2i(2, 6), Vector2i(3, 7),
]

func _ready() -> void:
    var values := PackedFloat32Array([0.18, 0.72, 0.84, 0.26, 0.78, 0.88, 0.91, 0.68])
    var inside_mat := _mat(Color(0.20, 0.84, 0.92))
    var outside_mat := _mat(Color(0.24, 0.28, 0.36))
    var gold_mat := _mat(Color(0.98, 0.78, 0.22))

    var mask := 0
    for i in CORNERS.size():
        var inside := (values[i] > level) if invert_sign_convention else (values[i] < level)
        if inside:
            mask |= 1 << i
        _dot(CORNERS[i], 0.065, inside_mat if inside else outside_mat)

    var crossings: Array[Vector3] = []
    for e: Vector2i in EDGES:
        var v0 := values[e.x]
        var v1 := values[e.y]
        var in0 := (v0 > level) if invert_sign_convention else (v0 < level)
        var in1 := (v1 > level) if invert_sign_convention else (v1 < level)
        if in0 != in1:
            var t := 0.5 if use_midpoint_snap else clampf((level - v0) / (v1 - v0), 0.0, 1.0)
            var p := CORNERS[e.x].lerp(CORNERS[e.y], t)
            crossings.append(p)
            _dot(p, 0.05, gold_mat)

    if crossings.size() >= 3:
        var center := Vector3.ZERO
        for p in crossings:
            center += p
        center /= float(crossings.size())
        var st := SurfaceTool.new()
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        for i in crossings.size():
            st.add_vertex(center)
            st.add_vertex(crossings[i])
            st.add_vertex(crossings[(i + 1) % crossings.size()])
        st.generate_normals()
        var sheet := MeshInstance3D.new()
        sheet.mesh = st.commit()
        var sm := _mat(Color(0.92, 0.30, 0.58))
        sm.cull_mode = BaseMaterial3D.CULL_DISABLED
        sheet.material_override = sm
        add_child(sheet)
    print("Mask %d / crossings %d" % [mask, crossings.size()])

func _dot(pos: Vector3, r: float, mat: StandardMaterial3D) -> void:
    var mi := MeshInstance3D.new()
    var s := SphereMesh.new()
    s.radius = r
    s.height = r * 2.0
    mi.mesh = s
    mi.material_override = mat
    mi.position = pos
    add_child(mi)

func _mat(c: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    return m
```

## Associative re-representation — smooth slope versus snapped facet

Toggle `use_midpoint_snap` from `false` to `true` while keeping the eight corner readings fixed. Both runs select the exact same mask and touch the exact same edges, yet snapping to `0.5` turns a tilted numerical slice into a rigid 45-degree step. Then toggle `invert_sign_convention` to watch the complementary mask (`255 - mask`) carve the exact same boundary plane from opposite corner names.

<!-- @ -->

Next, the field will describe familiar objects. The triangle-making procedure can remain the same even when the description supplied to it changes between different shape descriptions.
