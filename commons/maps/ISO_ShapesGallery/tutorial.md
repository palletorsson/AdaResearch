# The same tool makes a cup

**Learning elements**

- Field composition
- Union and subtraction
- Description versus sampling

<!-- @mc_shapes_gallery -->

Can the procedure that makes a chair also make a hollow cup?

Compare the labelled Chair and Cup in the shapes gallery. Find a junction between parts of the chair, then look for the cup's inner boundary and its handle. Move to a second viewpoint where a hollow and a projecting part are easier to distinguish. Describe those relations before naming their ingredients.

Inspect a junction on the chair from a second angle. A seam can disappear in the combined surface even though the description still contains separate ingredients. Then compare the cup's hollow with the empty space around its handle. Both are absences in a familiar object, but they arise from different parts of its description. You need not recognise every primitive to establish that these relations differ. Naming one junction and one opening gives you a smaller, more testable account than saying that the generator understands household objects.

Press HOLD. The middle-column chair and cup are copied beside the desk. They keep their current geometry when the live gallery changes. Choose a gap between the chair's legs, or the opening of the cup. What do you expect LEVEL to do there?

Press LEVEL once. The extraction level moves from zero to minus two. Compare the live objects with the held pair. Look for a part that has narrowed or disappeared, then one that still carries the object's name. LEVEL affects all six fields; it does not know which part you meant to protect. Further presses choose plus four and plus ten before returning to zero.

The chair is described by combining box-like fields for a seat, back and legs. The cup uses a different composition: an inner cylinder is subtracted from an outer one, then a ring-like handle is joined to the result. These descriptions provide values throughout space. The same extraction apparatus samples them and builds the visible boundary.

In the shader, joining two fields takes their minimum. Subtracting the interior takes the maximum of the outside field and the negated inside field. The cup's description can be read in one short expression. Here the variable names stand for the fields evaluated at the same point:

```glsl
float cup = min(max(-inside, outside), handle);
```

That line describes a relation at a point. Sampling repeats the question across space; the extractor connects the crossings. Moving the selected level changes the question asked of the whole composition. It is not a command to thicken only the cup wall.

Take a horizontal slice through the wall of a model cup, clear of the base and handle. These practice radii are in arbitrary units. Attach the script to a Node and count which sample positions the wall occupies, from the cup's axis outwards.

<!-- student-code:cup_wall.gd -->
```gdscript
extends Node

@export var level := 0.0

func _ready() -> void:
    var wall_samples := PackedFloat32Array()
    for i in 33:
        var radius := i / 8.0
        var outer := radius - 3.0
        var inner := radius - 2.0
        if maxf(outer, -inner) <= level:
            wall_samples.append(radius)
    print("Radii occupied by the wall: ", wall_samples)
```

At zero the first occupied radius is 2 and the last is 3. Try −0.25, then −0.625. Where do the two boundaries meet? Return to the labelled Cup on F150 and see which features survive the first press of LEVEL.

The lookup table does not need to know what a cup is. It receives corner values and performs the local work you examined in the previous room. Recognition belongs to the larger arrangement of those values and to the person reading the resulting form.

This separation makes procedural modelling reusable. A new description can enter an existing extraction process. It also lets us ask whether an error belongs to the description, the sampling, or the way the generated mesh is displayed.

A familiar silhouette is not a complete design for use. A thin handle may disappear at coarse resolution; a chair-like figure may have no suitable support or dimensions for sitting. The label supplies a proposed interpretation, not evidence that the object fulfils every function associated with its name.

Try REPERTOIRE. Household gives way to laboratory, abstract and survey arrangements, using the same extraction machinery. The held pair stays beside you. A field can describe an operator and an instrument through the same numerical substrate; that shared description does not give them the same capabilities.

RESET restores the household at level zero and keeps your comparison. CLEAR removes the held pair. Hold a different pair after changing repertoire, then ask what the new names encourage you to see. At level minus two, the sampled cup disappears entirely. Its labelled place remains empty; a replacement sphere would conceal the result. Even at level zero, gaps in its thin wall expose the coarseness of the mesh. The display samples a finite domain at 64 points per axis. A narrow feature can be absent from the mesh while still present in its formula. Which loss came from the rule you changed, and which was already waiting in the sampling?

We have added another way to make a body, and another way to mistake an available shape for an exhausted possibility. The cup need not remain a cup. But escaping its name will take more than changing the label.


## Build the cup field in 3D

`cup_wall.gd` samples a single horizontal radius. Attach `cup_field_3d.gd` to an empty `Node3D` to evaluate the full three-dimensional formula `minf(maxf(outer, -inner), handle)` across a 14x14x14 volume and draw every cell inside `level`.

<!-- student-code:cup_field_3d.gd -->
```gdscript
extends Node3D

@export_range(-0.6, 0.4, 0.05) var level := 0.0
@export_enum("cylinder", "box") var cup_profile := "cylinder"
@export var resolution := 14

func _cup_sdf(p: Vector3) -> float:
    var outer: float
    var inner: float
    if cup_profile == "box":
        var qo := Vector3(absf(p.x) - 0.72, absf(p.y) - 0.80, absf(p.z) - 0.72)
        outer = qo.max(Vector3.ZERO).length() + minf(maxf(qo.x, maxf(qo.y, qo.z)), 0.0)
        var qi := Vector3(absf(p.x) - 0.50, absf(p.y - 0.14) - 0.74, absf(p.z) - 0.50)
        inner = qi.max(Vector3.ZERO).length() + minf(maxf(qi.x, maxf(qi.y, qi.z)), 0.0)
    else:
        var r := Vector2(p.x, p.z).length()
        outer = maxf(r - 0.72, absf(p.y) - 0.80)
        inner = maxf(r - 0.50, absf(p.y - 0.14) - 0.74)
    var body := maxf(outer, -inner)
    var hp := p - Vector3(0.76, 0.0, 0.0)
    var ring := Vector2(Vector2(hp.x, hp.y).length() - 0.34, hp.z).length() - 0.11
    return minf(body, ring)

func _ready() -> void:
    var step := 2.4 / float(resolution)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.28, 0.72, 0.82)
    var box := BoxMesh.new()
    box.size = Vector3.ONE * step * 0.92
    var count := 0
    for ix in resolution:
        for iy in resolution:
            for iz in resolution:
                var p := Vector3(
                    -1.0 + step * (ix + 0.5),
                    -1.1 + step * (iy + 0.5),
                    -1.2 + step * (iz + 0.5)
                )
                if _cup_sdf(p) <= level:
                    var cell := MeshInstance3D.new()
                    cell.mesh = box
                    cell.material_override = mat
                    cell.position = p
                    add_child(cell)
                    count += 1
    print("Profile %s / level %.2f / occupied cells: %d" % [cup_profile, level, count])
```

## Associative re-representation — round wall versus square vessel

Run `cup_field_3d.gd` at `level = -0.10` with `cup_profile = "cylinder"`, then switch to `"box"` under the exact same `maxf(outer, -inner)` subtraction and grid spacing. The square vessel's corners hold extra diagonal thickness long after the round handle thins and breaks away, showing that a single global threshold never erodes curved and flat parts equally.

<!-- @ -->

The next room leaves the household repertoire and examines a surface whose repetition extends through three directions without being assembled from separate repeating objects.
