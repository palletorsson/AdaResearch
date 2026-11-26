# Tutorial · Where the Variants Stand

**Learning elements**

- Parameter variation
- Presentation order
- Visible operands

This hall is a catalogue you can walk. Each row is one artifact family. The four copies are the four values declared by its axis; the operands stay as constant as possible so the value is the thing you notice.

Begin with the south row of `csg_difference_demo` on F162. Walk west from the outcome to the trace, the operands and the expression. Each stop discloses another part of the same operation. Continue to the union row. Compare the order of the specimens with the order of the values in code — distinct, necked, lobed, single.

## Does the cut reach the bottom?

Find CENTRED CUT and GRAZING CUT on the east side. Both subtract a sphere of radius 0.55 m from a one-metre box. Predict whether you could poke a pencil up through the middle of the bottom face. In an empty 3D scene, attach this script to a Node3D and run it with the cutter at zero and then at +0.48 m. It tests a short segment against the actual triangles Godot baked for the difference.

<!-- student-code:inspect_csg_base.gd -->
```gdscript
extends Node3D

@export_range(0.0, 0.48, 0.01) var cutter_height := 0.0

func _ready() -> void:
    var block := CSGBox3D.new()
    block.size = Vector3.ONE
    var cutter := CSGSphere3D.new()
    cutter.radius = 0.55
    cutter.radial_segments = 32
    cutter.rings = 16
    cutter.operation = CSGShape3D.OPERATION_SUBTRACTION
    cutter.position.y = cutter_height
    block.add_child(cutter)
    add_child(block)
    await get_tree().process_frame
    var faces := block.bake_static_mesh().get_faces()
    var start := Vector3(0.027, -0.56, 0.017)
    var finish := Vector3(0.027, -0.46, 0.017)
    var base_present := false
    for i in range(0, faces.size(), 3):
        if Geometry3D.segment_intersects_triangle(start, finish,
                faces[i], faces[i + 1], faces[i + 2]) != null:
            base_present = true
            break
    print("Cutter at %.2f m, triangles %d, base at centre: %s" %
        [cutter_height, faces.size() / 3, base_present])
```

At zero the sphere breaches all six faces. Raised, it still removes material at the top while leaving a solid base. The short probe reads one patch of the base. A single miss cannot tell you whether the other five faces are open.

At intersection, compare the survivors and the expectations their names bring. Read `_cut_offset()` in `algorithms/boolean_surfaces/csg_intersection_demo.gd`: `broad` returns the stored `sphere_offset` unchanged; `unanimous`, `narrow` and `token` multiply it by 0.0, 1.9 and 2.6 respectively. An explicitly configured offset takes precedence over those names. Predict the offsets before comparing the four specimens.

There are two different fallback cases. An unrecognised internal `consensus` value makes `_cut_offset()` return the stored offset. An invalid `consensus` value supplied through map configuration is ignored by `_read_metadata_overrides()`, leaving the current selection unchanged. It is not a reset to `broad`.

At subtraction_suite, follow the cutter growing relative to its body. At coincident_face, separate a picture of z-fighting from an actual depth contest. Finish with removal_room: the same survivors can be accompanied by no trace, a ghost of the removed volume, or a smaller scar.


## Build the four-rung gallery ladder and base probe in 3D

`inspect_csg_base.gd` tests one cutter height at a time. Attach `csg_ladder_3d.gd` to an empty `Node3D` to line up all four heights (`0.00`, `0.16`, `0.32`, `0.48 m`) as a walkable row, with a vertical probe needle under each base that turns green if the bottom face survives and magenta if the cutter broke through.

<!-- student-code:csg_ladder_3d.gd -->
```gdscript
extends Node3D

@export_enum("sphere", "box", "cylinder") var cutter_shape := "sphere"

func _make_cutter(height: float, mat: StandardMaterial3D) -> CSGShape3D:
    var c: CSGShape3D
    if cutter_shape == "box":
        var b := CSGBox3D.new()
        b.size = Vector3.ONE * 1.10
        c = b
    elif cutter_shape == "cylinder":
        var cyl := CSGCylinder3D.new()
        cyl.radius = 0.55
        cyl.height = 1.10
        cyl.sides = 24
        c = cyl
    else:
        var s := CSGSphere3D.new()
        s.radius = 0.55
        s.radial_segments = 24
        s.rings = 14
        c = s
    c.operation = CSGShape3D.OPERATION_SUBTRACTION
    c.position.y = height
    c.material = mat
    return c

func _ready() -> void:
    var block_mat := StandardMaterial3D.new()
    block_mat.albedo_color = Color(0.28, 0.52, 0.72)
    var cut_mat := StandardMaterial3D.new()
    cut_mat.albedo_color = Color(0.92, 0.58, 0.24)

    var heights := [0.0, 0.16, 0.32, 0.48]
    var blocks: Array[CSGBox3D] = []
    for i in heights.size():
        var block := CSGBox3D.new()
        block.size = Vector3.ONE
        block.material = block_mat
        block.position = Vector3((i - 1.5) * 1.8, 0.85, 0.0)
        block.add_child(_make_cutter(float(heights[i]), cut_mat))
        add_child(block)
        blocks.append(block)

    await get_tree().process_frame
    for i in blocks.size():
        var faces := blocks[i].bake_static_mesh().get_faces()
        var start := Vector3(0.027, -0.56, 0.017)
        var finish := Vector3(0.027, -0.46, 0.017)
        var intact := false
        for f in range(0, faces.size(), 3):
            if Geometry3D.segment_intersects_triangle(start, finish, faces[f], faces[f + 1], faces[f + 2]) != null:
                intact = true
                break
        var needle := MeshInstance3D.new()
        var cm := CylinderMesh.new()
        cm.top_radius = 0.03
        cm.bottom_radius = 0.03
        cm.height = 0.42
        needle.mesh = cm
        var nm := StandardMaterial3D.new()
        nm.albedo_color = Color(0.22, 0.86, 0.48) if intact else Color(0.96, 0.24, 0.58)
        needle.material_override = nm
        needle.position = blocks[i].position + Vector3(0.0, -0.52, 0.0)
        add_child(needle)
```

## Associative re-representation — round breach versus flat punch

Compare `cutter_shape = "sphere"` against `"box"` across the exact same four heights (`0.00` to `0.48 m`). At `0.00 m`, both breach the centre of the base, yet the sphere leaves four corner feet intact while the box erases the entire floor slab at once. Even when two probes report the same boolean answer (`base_present = false`), their remaining load-bearing structure differs completely.


The exercise is not to choose the prettiest copy. It is to compare three descriptions: the code, the registry, and the rendered body. Where they disagree, the disagreement is the material. The next hall, **Boolean_Works**, asks whether these operations can become inhabitable architecture.
