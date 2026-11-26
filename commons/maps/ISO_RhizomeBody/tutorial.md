# Can a body take the way back?

On F159 a sign change made a join between two fields. On F160 the join is a passage. Stand at an entrance to the rhizome in the centre of the floor. Choose a landmark at the first junction and remember the opening behind you. Can you come back to that landmark through a different opening?

The generator in `commons/artifacts/radial_inside/rhizome_inside.gd` first joins its chambers into a connected tree. Extra links can make a second way home. It thickens the chambers and links into one continuous field. The shell is `abs(field) - wall`. For a straight passage with field radius `r`, the inner skin is at `r - wall`. The outer diameter can look generous from the slab while the usable diameter inside is small.

## Narrow just the return

Attach the script to a Node in an empty scene. Four chambers are joined in a chain, with a fourth link from the last chamber back to the first. The first three links have ample clearance. Change only the inner radius of the return from 1.20 m to 0.85 m. Sketch the four edges both times. Predict how many different ways a standing 1.80 m body can leave the last chamber.

<!-- student-code:rhizome_return.gd -->
```gdscript
extends Node

@export_range(0.65, 1.5, 0.05) var return_radius := 1.2

func _ready() -> void:
    var links: Array[Vector2i] = [
        Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 0)
    ]
    var radii := [1.2, 1.2, 1.2, return_radius]
    var usable_exits: Array[int] = []
    for i in range(links.size()):
        var link := links[i]
        var clearance := 2.0 * float(radii[i])
        if clearance >= 1.8:
            if link.x == 3:
                usable_exits.append(link.y)
            elif link.y == 3:
                usable_exits.append(link.x)
    print("Drawn links: %d, return headroom: %.2f m, exits from 3: %s" %
        [links.size(), 2.0 * return_radius, usable_exits])
```

At 2.40 m of headroom, chamber 3 offers chamber 2 and chamber 0. At 1.70 m it offers only chamber 2. The drawing still has four edges. This simple clearance test assumes flat footing and a straight bore. In the tower the passages bend, the shell is sampled into triangles and the collider meets your shoulders. Walk your prediction. If a return fails, mark the last junction you reached and draw the route you actually took. Carry that distinction into F161, where cutting away a volume makes the boundary you must cross.


## Build the four-chamber return loop in 3D

`rhizome_return.gd` checks headroom in one console line. Attach `rhizome_loop_3d.gd` to an empty `Node3D` to construct the actual 4-chamber loop with `CSGCombiner3D` shells and place a `1.80 m` tall standing body inside Chamber 3 facing the narrow return bore.

<!-- student-code:rhizome_loop_3d.gd -->
```gdscript
extends Node3D

@export_range(0.65, 1.40, 0.05) var return_radius := 0.85
@export_enum("round_bore", "square_bore") var bore_shape := "round_bore"

func _ready() -> void:
    var shell_mat := StandardMaterial3D.new()
    shell_mat.albedo_color = Color(0.28, 0.34, 0.42)
    var wall := 0.18
    var half := 2.6
    var hubs := [
        Vector3(-half, 0.0, -half),
        Vector3(half, 0.0, -half),
        Vector3(half, 0.0, half),
        Vector3(-half, 0.0, half),
    ]
    var radii := [1.20, 1.20, 1.20, return_radius]

    for i in 4:
        var a: Vector3 = hubs[i]
        var b: Vector3 = hubs[(i + 1) % 4]
        var r: float = radii[i]
        var span := a.distance_to(b)
        var combiner := CSGCombiner3D.new()
        combiner.position = (a + b) * 0.5 + Vector3(0.0, r + wall, 0.0)
        var dir := (b - a).normalized()
        combiner.rotation.y = atan2(dir.x, dir.z)
        add_child(combiner)

        if bore_shape == "square_bore":
            var outer := CSGBox3D.new()
            outer.size = Vector3((r + wall) * 2.0, (r + wall) * 2.0, span)
            outer.material = shell_mat
            combiner.add_child(outer)
            var inner := CSGBox3D.new()
            inner.size = Vector3(r * 2.0, r * 2.0, span + 0.4)
            inner.operation = CSGShape3D.OPERATION_SUBTRACTION
            combiner.add_child(inner)
        else:
            var outer_c := CSGCylinder3D.new()
            outer_c.radius = r + wall
            outer_c.height = span
            outer_c.sides = 24
            outer_c.rotation_degrees.x = 90.0
            outer_c.material = shell_mat
            combiner.add_child(outer_c)
            var inner_c := CSGCylinder3D.new()
            inner_c.radius = r
            inner_c.height = span + 0.4
            inner_c.sides = 24
            inner_c.rotation_degrees.x = 90.0
            inner_c.operation = CSGShape3D.OPERATION_SUBTRACTION
            combiner.add_child(inner_c)

    # Standing 1.80 m reference body at Chamber 3 facing the return leg toward Chamber 0.
    var body := MeshInstance3D.new()
    var cap := CapsuleMesh.new()
    cap.radius = 0.28
    cap.height = 1.80
    body.mesh = cap
    body.position = hubs[3] + Vector3(0.0, 0.90 + wall, -0.65)
    var bmat := StandardMaterial3D.new()
    bmat.albedo_color = Color(0.95, 0.30, 0.56) if (2.0 * return_radius < 1.80) else Color(0.20, 0.88, 0.72)
    body.material_override = bmat
    add_child(body)
```

## Associative re-representation — cylindrical bore versus square doorframe

Set `return_radius = 0.95` (nominal height `1.90 m`, just above the `1.80 m` body) and switch `bore_shape` between `"round_bore"` and `"square_bore"`. At the exact same nominal clearance, a circular tunnel curves inward near head height and pinches a body's shoulders off centre, whereas a square bore keeps the full `1.90 m` headroom right to the side walls — showing why topological loops on paper never settle bodily passage on their own.

