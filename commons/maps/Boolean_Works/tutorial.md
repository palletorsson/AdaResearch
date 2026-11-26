# Tutorial · When the Negative Gets Big

**Learning elements**

- Architectural subtraction
- Shared transforms
- Collision and appearance

This is the scale test. In the first hall a subtraction made a cavity in a small solid. Here the negative is enlarged until it claims to be a room. Walk the hall in order and test that claim with your body.

Begin at the compose workbench. Five results turn above a table: union, intersection, both ordered differences and symmetric difference. Look for the promised handoff and notice what the scene actually affords. Then cross to the paired subtraction stations. Compare the cut and its material before you trust the word *same*.

The recursive cube is the hinge. Its holes resemble boolean subtraction, but the code never removes a volume; it declines to build selected cells. Between the visual wall and the SDF cavern, enter Boolean Burrow and return through the same opening. Its cylindrical cutters retain the old seeded centres but make the floor level. Compare the solid wall with the opening; collision is part of what makes that difference matter. At the architectural cavity and the SDF cavern, ask the practical question: where is the floor, and what collides with your body? A rendered hollow is not automatically an inhabitable hollow.

At the Boolean eggs, carry the three operations into a sculptural arrangement. The operands differ between specimens; this is not a controlled comparison of the verbs. In the teal egg, separate the geometric cut from the way its material presents depth.

For a small making exercise, duplicate `commons/artifacts/kapoor_void_studies/boolean_eggs.tscn` in the Day Zero project. In `_add_subtracted_egg`, change only `void_material.shading_mode` from `SHADING_MODE_UNSHADED` to `SHADING_MODE_PER_PIXEL`. Keep the camera, lights and cutter fixed. Compare the curved rim and the interior before touching the shape. The existing CSG construction and lighting are borrowed apparatus; this exercise changes one material decision.

Finish at the boolean variations and coincident face. The room has moved from verb to apparatus: a label, a camera, and a mesh can all claim an inside while the player remains outside it. The next sequence, swarm intelligence, changes the question from carving a body to coordinating many bodies.


<!-- study-spine:conical_sightline -->

## Return: One cut, three rooms

At ONE CUT / THREE WALLS on F163, sight through all three openings, hold your place and shift the shared cutter 0.75 metres. Watch an opening beside a fixed wall edge. Which distance changed?

This application reuses coordinates, transform, boolean. The small edit belongs to the learner; the display, main player and physical controls are supplied. Its adapter is `commons/artifacts/spine_studies/station.gd` (`cut`), which calls the study’s own setters. Change one parameter, predict the visible consequence, then test another value. Reconstructing every mesh is not a prerequisite for this encounter.

[Earlier study and making notes](/book-review/doc/book/iterations/2026-10-01-matta-clark-one-cut/index.html). Geometry controls wait until the exhibit is clear. RESET returns the original comparison.


<!-- study-spine:kapoor_void_studies -->

## Return: The surface that says depth

At the Kapoor study, change the cavity from unlit black to lit chalk while standing in one place. Find a point on the rim that you can recognise in both states. What changed inside that outline?

This application reuses boolean, shader. The small edit belongs to the learner; the display, main player and physical controls are supplied. Its adapter is `commons/artifacts/spine_studies/station.gd` (`void`), which calls the study’s own setters. Change one parameter, predict the visible consequence, then test another value. Reconstructing every mesh is not a prerequisite for this encounter.

[Earlier study and making notes](/book-review/doc/book/iterations/2026-10-01-kapoor-surface-and-depth/index.html). Geometry controls wait until the exhibit is clear. RESET returns the original comparison.


<!-- study-edit:conical_sightline -->

### One source change: One cut, three rooms

The SHIFT CUT control uses this setter. Try 0.35 metres instead; all six cutter instances share the same offset, including the retained intersections.

```gdscript
set_cut_x(0.75)
```

For a numerical sightline, attach this script to a Node. It uses the dimensions of the study before its floor placement scales it. Put an imaginary eye at x = −0.5 m, level with the centre of the openings, and look straight along z. Predict which opening loses the sightline first as you shift the cutter right. The three wall centres stay fixed.

<!-- student-code:conical_sightline.gd -->
```gdscript
extends Node

@export_range(-0.65, 0.85, 0.05) var cut_x := 0.0

func _ready() -> void:
    var eye_x := -0.5
    for wall_z in PackedFloat32Array([3.4, 0.0, -3.4]):
        var radius := 2.4 * (wall_z + 10.8) / 18.0
        var clearance := radius - absf(eye_x - cut_x)
        print("Wall z %+.1f, clearance %+.2f m, sightline open: %s" %
            [wall_z, clearance, clearance > 0.0])
```

At +0.75 m the smallest opening has moved clear of your sightline. You can still see through the two nearer openings. This samples the centre plane of each wall. The separate floor-level doors remain available to a walking body.

Source: `commons/artifacts/conical_sightline/conical_sightline.gd`. Use the prepared scene to run and compare.

<!-- study-edit:kapoor_void_studies -->

### One source change: The surface that says depth

The BLACK / CHALK control calls this setter. Compare from one fixed position. It replaces materials without rebuilding the bowl mesh.

```gdscript
set_black_surface(false)
```

Source: `commons/artifacts/kapoor_void_studies/kapoor_void_studies.gd`. Use the prepared scene to run and compare.


## Build the conical sightline and surface-depth alcove in 3D

`conical_sightline.gd` calculates clearances in text. Attach `sightline_and_void_3d.gd` to an empty `Node3D` to build both F163 architectural studies side by side: three CSG walls pierced by one shared shifted cutter with a live laser sightline at `x = -0.5 m`, beside a recessed cavity whose interior toggles between flat unlit black and lit chalk without changing a single triangle.

<!-- student-code:sightline_and_void_3d.gd -->
```gdscript
extends Node3D

@export_range(-0.65, 0.85, 0.05) var cut_x := 0.0
@export_enum("cone_cutter", "square_prism") var cutter_form := "cone_cutter"
@export var black_void_surface := true

func _ready() -> void:
    var wall_mat := StandardMaterial3D.new()
    wall_mat.albedo_color = Color(0.76, 0.74, 0.70)
    var cut_mat := StandardMaterial3D.new()
    cut_mat.albedo_color = Color(0.88, 0.48, 0.28)

    var wall_zs := [3.4, 0.0, -3.4]
    var eye_x := -0.5
    var all_open := true
    for wz: float in wall_zs:
        var radius := 2.4 * (wz + 10.8) / 18.0
        var clear := radius - absf(eye_x - cut_x) > 0.0
        if not clear:
            all_open = false
        var wall := CSGBox3D.new()
        wall.size = Vector3(5.4, 3.6, 0.36)
        wall.position = Vector3(0.0, 1.8, wz)
        wall.material = wall_mat
        add_child(wall)

        if cutter_form == "square_prism":
            var hole := CSGBox3D.new()
            hole.size = Vector3(radius * 2.0, radius * 2.0, 0.70)
            hole.position = Vector3(cut_x, 0.0, 0.0)
            hole.operation = CSGShape3D.OPERATION_SUBTRACTION
            hole.material = cut_mat
            wall.add_child(hole)
        else:
            var hole_c := CSGCylinder3D.new()
            hole_c.radius = radius
            hole_c.height = 0.70
            hole_c.sides = 28
            hole_c.rotation_degrees.x = 90.0
            hole_c.position = Vector3(cut_x, 0.0, 0.0)
            hole_c.operation = CSGShape3D.OPERATION_SUBTRACTION
            hole_c.material = cut_mat
            wall.add_child(hole_c)

    var ray := MeshInstance3D.new()
    var ray_cyl := CylinderMesh.new()
    ray_cyl.top_radius = 0.035
    ray_cyl.bottom_radius = 0.035
    ray_cyl.height = 8.4
    ray.mesh = ray_cyl
    ray.rotation_degrees.x = 90.0
    ray.position = Vector3(eye_x, 1.8, 0.0)
    var ray_mat := StandardMaterial3D.new()
    ray_mat.albedo_color = Color(0.20, 0.90, 0.62) if all_open else Color(0.96, 0.24, 0.42)
    ray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    ray.material_override = ray_mat
    add_child(ray)

    # Neighbouring depth study: identical CSG cavity, shading mode swapped only.
    var alcove := CSGBox3D.new()
    alcove.size = Vector3(2.2, 2.6, 1.6)
    alcove.position = Vector3(4.4, 1.3, 0.0)
    alcove.material = wall_mat
    add_child(alcove)
    var cavity := CSGSphere3D.new()
    cavity.radius = 0.95
    cavity.radial_segments = 28
    cavity.rings = 16
    cavity.position = Vector3(0.0, 0.0, 0.55)
    cavity.operation = CSGShape3D.OPERATION_SUBTRACTION
    var void_mat := StandardMaterial3D.new()
    void_mat.albedo_color = Color(0.02, 0.02, 0.02) if black_void_surface else Color(0.92, 0.91, 0.88)
    void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if black_void_surface else BaseMaterial3D.SHADING_MODE_PER_PIXEL
    cavity.material = void_mat
    alcove.add_child(cavity)
```

## Associative re-representation — tapered cone versus stepped doorway, unlit black versus lit chalk

First shift `cut_x` to `0.75` and compare `cutter_form = "cone_cutter"` against `"square_prism"`: at mid-height (`y = 1.8 m`) the sightline blocks at the same x-offset, yet near the floor a curved wall narrows into a sill while a square prism opens clean vertical jambs down to the slab. Then toggle `black_void_surface` from `true` to `false` on the neighbouring alcove: zero vertices move, yet switching from unshaded black to lit chalk converts a flat visual disc back into a curved recessed room. Architecture is always geometry *plus* material *plus* the body sighting through it.
