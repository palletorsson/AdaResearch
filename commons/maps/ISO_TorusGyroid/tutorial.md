# Repetition without separate pieces

**Learning elements**

- Periodic fields
- Spatial frequency
- Clearance probes

<!-- @mc_torus_sculpture -->

Begin with the torus. Follow the tube around its opening until you return to the part where you started. The empty centre has a boundary you can trace. Move sideways: the visible opening narrows, although the object has not changed.

This reference uses the existing torus field with its distortion weights set to zero. We have temporarily put aside the noise that made the earlier sculpture irregular. The ring lets us keep a relation in view while the next specimen makes repetition harder to separate into individual things. An opening is visible here; whether your body can pass through it is another question, involving orientation, size and collision.

<!-- @GyroidDemo -->

Does a repeating surface have to be a collection of repeating objects?

Choose an opening in the gyroid specimen and follow the surrounding fold into the next region. Change viewpoint wherever a crossing obscures the connection. Look for repetition along another direction, then compare its scale with the first. The pattern is not organised only across a flat face.

Keep one opening as a landmark and compare it with the next recognisable opening along a fold. Look at their orientation as well as their apparent size. Repetition in a volume can carry a relation around a bend, so matching silhouettes are not the only evidence available. If the two features differ, consider whether the difference might come from viewpoint before attributing it to the field's perturbation. A second angle can resolve some of that uncertainty while also revealing another layer of the repeating structure behind the first.

The field begins with three linked trigonometric terms: sine in one direction multiplied by cosine in another, repeated cyclically across the coordinates. Together they create a periodic spatial relation. A threshold selects a surface from that relation, and the extractor turns the sampled boundary into triangles.

Start with FORMULA and SHEET, the desk's initial settings. No noise perturbation is applied. The selected level is still one: this is a sampled trigonometric gyroid level set, not a demonstration of an exact minimal surface. Even “formula” has a chosen boundary and a finite sampling grid.

Press HOLD before changing PERIOD. A copy remains behind the live specimen. PERIOD cycles through coordinate multipliers 0.5, 1, 2 and 4. Choose a fold and compare how much of the repeating relation now fits inside the same domain. The specimen has not simply been scaled as a whole. Its sampling budget remains 64 points per axis while the expression asks those samples to describe more repetition.

The shader's central operation is short enough to carry with you:

```glsl
vec3 gp = p * periodScale;
float gyroid = dot(sin(gp), cos(gp.yzx));
```

The dot product adds sin(x)cos(y), sin(y)cos(z) and sin(z)cos(x). Each term couples two coordinates. The extractor compares the combined value with one; it does not assemble a separate little object for every opening.

Cut one diagonal through the mathematical field, from (0, 0, 0) to (2π, 2π, 2π). Along that particular line the three terms are equal. Attach this script to an empty Node. Keep the endpoints fixed while you double the coordinate multiplier.

<!-- student-code:gyroid_diagonal.gd -->
```gdscript
extends Node

@export var period_scale := 1.0

func _ready() -> void:
    var crossings := 0
    var above := false  # At the origin the field is zero, below level one.
    for i in range(1, 129):
        var angle := TAU * i / 128.0 * period_scale
        var next_above := 3.0 * sin(angle) * cos(angle) > 1.0
        if next_above != above:
            crossings += 1
        above = next_above
    print("Crossings along one diagonal: ", crossings)
```

The count changes from four to eight. This pencil-thin line has no shoulders. Now ask the floor's probe how far an upright body can travel.

INTRUSION restores the complications one step at a time: fine noise erosion, then broader field modulation, then coordinate warp as well. Follow the same region through those changes. Noise can make the surface less regular, but what did it add to the relation you could already describe? What did it make harder to follow? RESET restores FORMULA and SHEET while leaving your held comparison intact.

The shapes gallery assembled descriptions of recognisable parts. Here, repetition arises directly from a field expression. There need be no separately stored object corresponding to each opening you recognise.

That shift changes what it means to edit the form. Adjusting the period changes a repeating relation across the volume. Altering a threshold can change thickness and connections. Distorting coordinates changes where the expression is evaluated. Those operations may all affect an opening, but they are different explanations for its altered shape.

A thin gold line marks one straight test through the live specimen. PROBE changes the radius of an upright capsule from 0.20 to 0.35 to 0.60 metres; its height stays 1.70 metres. On F151 the marked segment is 3.12 metres long. The readout reports the distance the capsule can travel before the gyroid's collider stops it. The warm marker locates that stop. A larger body asks more of the same visible opening.

This is a deliberately narrow question. The probe does not search for a winding route, test footing, or reproduce every part of the player's controller. A blocked straight path does not prove that no route exists. If the generator omitted collision because the mesh was too costly, the desk says the probe is unavailable; an untested wall must not become evidence of freedom.

We now have three accounts in the same room: a periodic expression, a visible surface and a limited test of bodily clearance. They can disagree. That disagreement gives the next experiment its location. Rather than adding roughness until the object seems alive, we can ask which change makes a passage, a refuge, a barrier, or a relation we do not yet have a name for.


## Build the periodic gyroid slice and clearance probe in 3D

Attach `gyroid_lattice_3d.gd` to an empty `Node3D`. It evaluates `sin(x)*cos(y) + sin(y)*cos(z) + sin(z)*cos(x)` across a 14x14x14 cube, places thin shell tiles near `iso_level`, and sends a visible body probe straight along the Z axis until it hits the first solid cell.

<!-- student-code:gyroid_lattice_3d.gd -->
```gdscript
extends Node3D

@export_range(0.5, 2.5, 0.25) var period_scale := 1.0
@export_range(0.10, 0.45, 0.05) var probe_half_width := 0.20
@export_enum("capsule_circle", "square_shoulders") var probe_shape := "capsule_circle"

func _gyroid(p: Vector3) -> float:
    var g := p * period_scale
    return sin(g.x) * cos(g.y) + sin(g.y) * cos(g.z) + sin(g.z) * cos(g.x)

func _ready() -> void:
    var n := 14
    var span := TAU
    var step := span / float(n)
    var shell_mat := StandardMaterial3D.new()
    shell_mat.albedo_color = Color(0.24, 0.66, 0.78)
    var tile := BoxMesh.new()
    tile.size = Vector3.ONE * (step * 0.42)

    var solids: Array[Vector3] = []
    for ix in n:
        for iy in n:
            for iz in n:
                var p := Vector3(ix, iy, iz) * step - Vector3.ONE * (span * 0.5)
                if absf(_gyroid(p) - 1.0) < 0.28:
                    var world_p := p * 0.35
                    solids.append(world_p)
                    var mi := MeshInstance3D.new()
                    mi.mesh = tile
                    mi.material_override = shell_mat
                    mi.position = world_p
                    add_child(mi)

    var stop_z := span * 0.35 * 0.5
    for s in solids:
        var inside_xy: bool
        if probe_shape == "square_shoulders":
            inside_xy = absf(s.x) <= probe_half_width and absf(s.y) <= probe_half_width
        else:
            inside_xy = Vector2(s.x, s.y).length() <= probe_half_width
        if inside_xy and s.z < stop_z:
            stop_z = s.z

    var start_z := -span * 0.35 * 0.5
    var travel := maxf(0.05, stop_z - start_z)
    var probe := MeshInstance3D.new()
    if probe_shape == "square_shoulders":
        var bm := BoxMesh.new()
        bm.size = Vector3(probe_half_width * 2.0, probe_half_width * 2.0, travel)
        probe.mesh = bm
    else:
        var cm := CylinderMesh.new()
        cm.top_radius = probe_half_width
        cm.bottom_radius = probe_half_width
        cm.height = travel
        probe.mesh = cm
        probe.rotation_degrees.x = 90.0
    var pm := StandardMaterial3D.new()
    pm.albedo_color = Color(0.98, 0.74, 0.20)
    probe.material_override = pm
    probe.position = Vector3(0.0, 0.0, start_z + travel * 0.5)
    add_child(probe)
    print("Probe %s (half-width %.2f m) travelled %.2f m" % [probe_shape, probe_half_width, travel])
```

## Associative re-representation — circular capsule versus square shoulders

Leave `period_scale` and `probe_half_width` fixed, and switch `probe_shape` from `"capsule_circle"` to `"square_shoulders"`. Both probes declare the exact same width, yet the square's diagonal corners extend `1.414x` further into the curved folds of the gyroid and stop short of openings a cylinder clears. Clearance belongs to the meeting of a particular body shape and a particular periodic surface, never to one scalar width alone.

<!-- @ -->

The next room introduces a more direct gesture. Instead of changing a repeating expression, your hand will add local contributions and watch the extracted surface join them together.
