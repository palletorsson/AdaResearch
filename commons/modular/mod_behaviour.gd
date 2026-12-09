class_name ModularBehaviour
extends Node
## Module: an engine — what the grammar calls physics_engine(x), hand_movement(x),
## logic(x), sine, randomness, noise. Attached under the built thing, it reads
## the parts it needs (bodies tagged `modular_body`, sub-terms tagged `term`) and
## either changes them once (physics: statics become rigids; random / noise:
## seeded displacement; logic: the gate names) or animates them every frame
## (sine, sine_field, hand, tween) or records what physics did (trace: a dotted path).
## hand reads the visitor's hand (Palle, 2026-12-08: "real hand"): while a tracked controller is within
## reach of the piece the sphere is where the hand is; when the hand has gone the sphere plays back what
## the hand did, in the hand's own timing. Where no hand has been it walks the written curve of
## _hand_path, which until that day was all this engine did: a sine with the hand's name on it.
## tween is the transform's time domain: what a transform states once (at, rot, scale) it plays
## over a period, from where the thing was made to where it is put, and back. flock moves its parts by
## separation, alignment and cohesion within a radius, steered back into a box (Reynolds' boids).
## random with "keep": p lets each part survive a draw with probability p (removal: what support goes).
## trail is stigmergy: agents that write the field they read (mod_trail.gd builds and steps it).
## pso is particle swarm optimisation: personal and global bests over a landscape (mod_pso.gd).
## cells is a lattice of local state updates: generations with a fading state, or a difference between two runs (mod_cells.gd).

var kind: String = ""
var params: Dictionary = {}
var _targets: Array = []
var _homes: Array = []
var _t := 0.0
var _trace_from: Node3D = null
var _trace_last := Vector3.INF
var _trace_count := 0
var _driven: Array = []       # bodies a physics engine's "drive" moves: [body, home global transform]
var _drive_t := 0.0
var _drive_angle := 0.0
# hand: the visitor's hand, and what it last did
const HAND_MIDDLE := Vector3(0.0, 0.3, 0.0)   # the middle of the piece, in its own space
const HAND_REACH := 0.7                       # a tracked hand this near the middle takes the sphere
const HAND_LET_GO := 1.25                     # and keeps it out to this many reaches (no flicker at the edge)
const HAND_SAMPLE := 0.05                     # seconds between kept samples: the hand's timing is kept
const HAND_KEEP := 160                        # samples kept: the last 8 seconds
const HAND_TAKE_MIN := 10                     # a pass under half a second does not replace the record
const HAND_REST := 1.0                        # seconds the playback rests before it starts again
const HAND_INK := Color(0.10, 0.27, 0.86)     # where a hand reached (the leaf's blue)
const CURVE_INK := Color("7a4b8a")            # the written curve
var _hand_dots: Array = []                    # the dots that show the path being played
var _hand_rec := PackedVector3Array()         # what a hand last did, in the piece's own space
var _hand_take := PackedVector3Array()        # what the hand is doing now
var _hand_live := false
var _hand_clock := 0.0
var _hand_scan := 0.0
var _hand_nodes: Array = []                   # the rig's controllers
var _hand_shapes: Array = []                  # [shape, was it disabled] while a hand holds the sphere

const ModBody := preload("res://commons/modular/mod_body.gd")
const ModLabel := preload("res://commons/modular/mod_label.gd")


## boids: each part steers away from neighbours that are too close (separation), toward their mean
## heading (alignment) and their centre (cohesion), all within a perception radius; a box brings strays
## back. _homes holds the velocities here.
func _flock(delta: float) -> void:
	var r: float = float(params.get("radius", 0.35))
	var bounds: Vector3 = _vec3(params.get("bounds", null), 0.8)
	var centre := Vector3(0, float(params.get("height", 0.5)), 0)
	var n: int = _targets.size()
	var pos: Array = []
	for t in _targets:
		pos.append((t as Node3D).position if is_instance_valid(t) else Vector3.ZERO)
	for i in n:
		if not is_instance_valid(_targets[i]):
			continue
		var p: Vector3 = pos[i]
		var v: Vector3 = _homes[i]
		var sep := Vector3.ZERO
		var ali := Vector3.ZERO
		var coh := Vector3.ZERO
		var seen := 0
		for j in n:
			if j == i:
				continue
			var d: Vector3 = p - pos[j]
			var dl: float = d.length()
			if dl < r and dl > 1e-5:
				sep += d / (dl * dl)
				ali += _homes[j]
				coh += pos[j]
				seen += 1
		if seen > 0:
			v += (sep * 0.012 + (ali / seen - v) * 0.6 + (coh / seen - p) * 0.9) * delta * 3.0
		var off: Vector3 = p - centre
		for a in 3:
			if absf(off[a]) > bounds[a]:
				v[a] -= signf(off[a]) * delta * 2.0
		var sp: float = v.length()
		v = v / maxf(sp, 1e-5) * clampf(sp, 0.25, 0.8)
		_homes[i] = v
		(_targets[i] as Node3D).position = p + v * delta


static func _vec3(v: Variant, fill: float) -> Vector3:
	if v is Array and (v as Array).size() >= 3:
		return Vector3(float(v[0]), float(v[1]), float(v[2]))
	return Vector3(fill, fill, fill)


static func attach(root: Node3D, expr: Dictionary) -> Node:
	# the class name is not in the class cache on a fresh checkout: load self by path
	var b: Node = (load("res://commons/modular/mod_behaviour.gd") as GDScript).new()
	b.name = "engine"
	b.kind = str(expr.get("kind", ""))
	b.params = expr
	root.add_child(b)
	root.set_meta("engine", b.kind)
	if b.kind == "trail":
		# the field and its agents are built now, warm steps and all: a still or a glb sees the trail
		root.add_child((load("res://commons/modular/mod_trail.gd") as GDScript).call("make", expr))
	elif b.kind == "pso":
		root.add_child((load("res://commons/modular/mod_pso.gd") as GDScript).call("make", expr))
	elif b.kind == "cells":
		root.add_child((load("res://commons/modular/mod_cells.gd") as GDScript).call("make", expr))
	return b


func _ready() -> void:
	var root: Node = get_parent()
	match kind:
		"physics", "trace":
			# the free bodies fall: every static sphere_collider becomes a rigid one —
			# deferred, because _ready runs while the composite is still adding children
			# and a swap of a child then fails ("parent node is busy setting up children")
			call_deferred("_free_the_bodies", root)
			if kind == "trace" or not _connects(root).is_empty():
				set_process(true)   # a trace draws; ties must follow the bodies they join
		"hand":
			for n in _terms(root, "sphere_collider"):
				_targets.append(n)
				_homes.append(n.position)
			_hand_dots = _draw_path(_hand_path(), CURVE_INK)
			set_process(true)
		"sine":
			for n in _terms(root, "sphere_collider"):
				_targets.append(n)
				_homes.append(n.position)
			set_process(true)
		"flock":
			var rf := RandomNumberGenerator.new()
			rf.seed = int(params.get("seed", 1))
			for n in _terms(root, str(params.get("term", "sphere_collider"))):
				_targets.append(n)
				_homes.append(Vector3(rf.randf_range(-1, 1), rf.randf_range(-0.3, 0.3), rf.randf_range(-1, 1)).normalized() * 0.5)   # a velocity
			set_process(true)
		"tween":
			for c in root.get_children():
				if c != self and c is Node3D:
					_targets.append(c)
					_homes.append((c as Node3D).transform)
			set_process(true)
		"sine_field":
			for n in _terms(root, "sphere_collider"):
				_targets.append(n)
				_homes.append(n.position)
			set_process(true)
		"noise":
			var amp: float = float(params.get("amplitude", 0.2))
			var seed_v: int = int(params.get("seed", 1))
			var fr: float = float(params.get("frequency", 1.0))   # an octave: the same noise, read finer or coarser
			for n in _terms(root, "sphere_collider"):
				var p: Vector3 = n.position
				n.position.y += amp * _noise2(p.x * 3.1 * fr + seed_v, p.z * 2.7 * fr - seed_v)
		"random":
			var rng := RandomNumberGenerator.new()
			rng.seed = int(params.get("seed", 1))
			var jitter: float = float(params.get("jitter", 0.2))
			var lift: float = float(params.get("lift", jitter))
			var turn: bool = bool(params.get("turn", true))
			var vary: bool = bool(params.get("vary_scale", true))
			# which term is jittered: cube by default (random_cubes), any term by name (a field of cones)
			for n in _terms(root, str(params.get("term", "cube"))):
				if params.has("keep") and rng.randf() > float(params["keep"]):
					n.queue_free()   # drawn out: this part and the support it gave are gone
					continue
				n.position += Vector3(rng.randf_range(-jitter, jitter), rng.randf_range(0, lift), rng.randf_range(-jitter, jitter))
				var angles: Array = params.get("angles", [])
				if not angles.is_empty():
					n.rotation.y = deg_to_rad(float(angles[rng.randi() % angles.size()]))   # one of a few turns, not any turn
				elif turn:
					n.rotation.y = rng.randf_range(0, TAU)
				if vary:
					n.scale *= rng.randf_range(0.6, 1.2)
		"logic":
			var gates: Array = params.get("gates", ["not", "or", "xor", "true", "false"])
			for i in range(gates.size()):
				var l: Label3D = ModLabel.make(str(gates[i]), 0.004)
				l.position = Vector3(0.9, 0.2 + i * 0.16, 0)
				root.add_child.call_deferred(l)
		_:
			pass


func _physics_process(delta: float) -> void:
	if _driven.is_empty():
		set_physics_process(false)
		return
	var d: Dictionary = params["drive"]
	_drive_t += delta
	var spin_up: float = clampf(_drive_t / maxf(0.01, float(d.get("ramp", 1.0))), 0.0, 1.0)   # spun up, not jerked
	_drive_angle += deg_to_rad(float(d.get("spin", 0.0))) * spin_up * delta
	var sway: Array = d.get("sway", [0.0, 2.0])
	var off := Vector3(float(sway[0]) * spin_up * sin(TAU * _drive_t / maxf(0.01, float(sway[1]))), 0, 0)
	var root: Node3D = get_parent()
	var pivot: Vector3 = root.global_transform * _vec3(d.get("pivot", null), 0.0)
	var turn := Transform3D(Basis(Vector3.UP, _drive_angle), Vector3.ZERO)
	for pair in _driven:
		var a: AnimatableBody3D = pair[0]
		if not is_instance_valid(a):
			continue
		var home: Transform3D = pair[1]
		a.global_transform = Transform3D(Basis(), pivot + off) * turn * Transform3D(Basis(), -pivot) * home


func _process(delta: float) -> void:
	_t += delta
	if kind == "physics" or kind == "trace":
		_follow_ties()
	if kind == "physics":
		return   # nothing else per frame; the default branch below would switch processing off
	match kind:
		"flock":
			_flock(delta)
		"tween":
			var ph: float = 0.5 - 0.5 * cos(TAU * _t / float(params.get("period", 4.0)))
			var at_v: Vector3 = _vec3(params.get("at", null), 0.0)
			var rot_v: Vector3 = _vec3(params.get("rot", null), 0.0) * (PI / 180.0)
			var sc: Variant = params.get("scale", 1.0)
			var s_v: Vector3 = _vec3(sc, 1.0) if sc is Array else Vector3.ONE * float(sc)
			var b := Basis.from_euler(rot_v * ph).scaled(Vector3.ONE.lerp(s_v, ph))
			for i in range(_targets.size()):
				var n: Node3D = _targets[i]
				if is_instance_valid(n):
					n.transform = Transform3D(b, at_v * ph) * (_homes[i] as Transform3D)
		"sine":
			var amp: float = float(params.get("amplitude", 0.25))
			var period: float = float(params.get("period", 2.0))
			for i in range(_targets.size()):
				var n: Node3D = _targets[i]
				if is_instance_valid(n):
					n.position = _homes[i] + Vector3(0, amp * sin(TAU * _t / period), 0)
		"sine_field":
			var amp: float = float(params.get("amplitude", 0.15))
			var period: float = float(params.get("period", 2.0))
			for i in range(_targets.size()):
				var n: Node3D = _targets[i]
				if is_instance_valid(n):
					var h: Vector3 = _homes[i]
					n.position = h + Vector3(0, amp * sin(h.x * 6.0 + TAU * _t / period) * cos(h.z * 6.0), 0)
		"hand":
			_hand(delta)
		"trace":
			if _trace_from != null and is_instance_valid(_trace_from) and _trace_count < 80:
				var p: Vector3 = _trace_from.global_position
				if _trace_last == Vector3.INF or p.distance_to(_trace_last) > 0.04:
					_trace_last = p
					_trace_count += 1
					var dot := MeshInstance3D.new()
					var m := SphereMesh.new()
					m.radius = 0.012
					m.height = 0.024
					m.radial_segments = 6
					m.rings = 3
					dot.mesh = m
					var mat := StandardMaterial3D.new()
					mat.albedo_color = Color("3d7a3f")
					dot.material_override = mat
					dot.set_meta("construction_mark", true)
					dot.top_level = true
					add_child(dot)
					dot.global_position = p
		_:
			set_process(false)


func _free_the_bodies(root: Node) -> void:
	# which terms fall: sphere_collider by default; a machine names its own movers
	# ("free": ["ball", "brick", "domino"]) so a domino or a brick can fall too
	var free: Array = params.get("free", ["sphere_collider"])
	for body in _bodies(root):
		if body is StaticBody3D and free.has(str(body.get_meta("term", ""))):
			var r: RigidBody3D = ModBody.make_rigid(body)
			if _trace_from == null:
				_trace_from = r
	# "drive": {"term": "cube", "spin": deg/s about y through "pivot", "sway": [metres, seconds] along x, "ramp": s}
	# the constraint itself is driven: the named static bodies become animatable before the joints are tied,
	# so the joints hold them and this engine moves them every physics step
	var drive: Variant = params.get("drive", null)
	if drive is Dictionary:
		for body in _bodies(root):
			if body is StaticBody3D and not (body is AnimatableBody3D) and str(body.get_meta("term", "")) == str((drive as Dictionary).get("term", "cube")):
				var a: AnimatableBody3D = ModBody.make_animatable(body)
				_driven.append([a, a.global_transform])
		set_physics_process(not _driven.is_empty())
	_tie_joints(root)


## The joint behind the tie (handover 24 Oct: "connect … instantiate an actual relation").
## Every node the builder marked "connect" carries its ties [a, b, kind] by index among its
## parts; under the physics engine each tie becomes a joint between the two parts' bodies:
##   rope   — a taut rope: a pin at the near end, the far end swings at the rope's length
##            (a pendulum, a hanging thing; slack is not modelled — Godot has no distance joint)
##   rod    — a rigid link: a 6-DOF joint with linear and angular play locked
##   spring — a 6-DOF joint with a linear spring on each axis, at rest where the parts stood;
##            for a PAIR — a mesh of sixty springs between free bodies blew a net to ten metres
##            (2026-10-25), so a net is tied with ropes, which cannot stretch and cannot explode
## A part without a body gets a static anchor at its place, so a rope can hang from a plank.
func _tie_joints(root: Node) -> void:
	for node in _connects(root):
		var kids: Array = []
		for c in node.get_children():
			if c is Node3D and not (c is Label3D) and not c.has_meta("tie") and not (c is Joint3D):
				kids.append(c)
		for t in node.get_meta("connect", []):
			if not (t is Array) or (t as Array).size() < 2:
				continue
			var ia: int = int(t[0])
			var ib: int = int(t[1])
			var kind: String = str(t[2]) if (t as Array).size() > 2 else "rope"
			if ia < 0 or ib < 0 or ia >= kids.size() or ib >= kids.size():
				continue
			var a: PhysicsBody3D = _body_for(kids[ia])
			var b: PhysicsBody3D = _body_for(kids[ib])
			if a == null or b == null or a == b:
				continue
			var pa: Vector3 = a.global_position
			var pb: Vector3 = b.global_position
			var length: float = pa.distance_to(pb)
			var joint: Joint3D
			match kind:
				"rod":
					# a rigid link: the far end keeps its place in the near end's frame
					var g := Generic6DOFJoint3D.new()
					node.add_child(g)
					g.global_position = pa
					for ax in ["x", "y", "z"]:
						g.call("set_flag_" + ax, Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, true)
						g.call("set_param_" + ax, Generic6DOFJoint3D.PARAM_LINEAR_LOWER_LIMIT, 0.0)
						g.call("set_param_" + ax, Generic6DOFJoint3D.PARAM_LINEAR_UPPER_LIMIT, 0.0)
						g.call("set_flag_" + ax, Generic6DOFJoint3D.FLAG_ENABLE_ANGULAR_LIMIT, true)
						g.call("set_param_" + ax, Generic6DOFJoint3D.PARAM_ANGULAR_LOWER_LIMIT, -0.1)
						g.call("set_param_" + ax, Generic6DOFJoint3D.PARAM_ANGULAR_UPPER_LIMIT, 0.1)
					joint = g
				"spring":
					# a linear spring on each axis, at rest where the parts stand now
					var g := Generic6DOFJoint3D.new()
					node.add_child(g)
					g.global_position = pa
					# the equilibrium is measured from where the joint starts, so 0 is "as they stand now"; giving it
					# pb - pa counted the offset twice and swung the ball through the floor (spring_oscillator, 26 Oct)
					for ax in ["x", "y", "z"]:
						g.call("set_flag_" + ax, Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_LIMIT, false)
						g.call("set_flag_" + ax, Generic6DOFJoint3D.FLAG_ENABLE_LINEAR_SPRING, true)
						g.call("set_param_" + ax, Generic6DOFJoint3D.PARAM_LINEAR_SPRING_STIFFNESS, float(t[3]) if (t as Array).size() > 3 else 40.0)
						g.call("set_param_" + ax, Generic6DOFJoint3D.PARAM_LINEAR_SPRING_DAMPING, float(t[4]) if (t as Array).size() > 4 else 4.0)
						g.call("set_param_" + ax, Generic6DOFJoint3D.PARAM_LINEAR_SPRING_EQUILIBRIUM_POINT, 0.0)
					joint = g
				_:
					# rope: a taut rope — the far end swings about the near end at the rope's length
					# (slack is not modelled: Godot has no distance joint; the pin sits at the near end)
					var pin := PinJoint3D.new()
					node.add_child(pin)
					pin.global_position = pa   # set AFTER add_child: a parent's offset would move it otherwise (the net fell through its block, 2026-10-25)
					joint = pin
			joint.name = "joint_%s_%d_%d" % [kind, ia, ib]
			joint.node_a = joint.get_path_to(a)
			joint.node_b = joint.get_path_to(b)
			joint.set_meta("tie_joint", {"a": ia, "b": ib, "kind": kind, "length": length})


## The drawn ties follow the bodies they join, so a net under physics looks like a net.
func _follow_ties() -> void:
	for node in _connects(get_parent()):
		var kids: Array = []
		var ties: Array = []
		for c in node.get_children():
			if c.has_meta("tie"):
				ties.append(c)
			elif c is Node3D and not (c is Label3D) and not (c is Joint3D):
				kids.append(c)
		for tie in ties:
			var t: Dictionary = tie.get_meta("tie")
			var ia: int = int(t.get("a", 0))
			var ib: int = int(t.get("b", 1))
			if ia >= kids.size() or ib >= kids.size():
				continue
			var a: Node3D = _body_in(kids[ia])
			var b: Node3D = _body_in(kids[ib])
			var pa: Vector3 = a.global_position
			var pb: Vector3 = b.global_position
			var d: Vector3 = pb - pa
			var length: float = d.length()
			if length < 0.0001:
				continue
			var m: MeshInstance3D = tie as MeshInstance3D
			if m != null and m.mesh is CylinderMesh:
				(m.mesh as CylinderMesh).height = length
			m.global_position = (pa + pb) * 0.5
			var up: Vector3 = Vector3.UP
			var dir: Vector3 = d / length
			if abs(up.dot(dir)) < 0.999:
				var axis: Vector3 = up.cross(dir).normalized()
				m.global_rotation = Quaternion(axis, acos(clamp(up.dot(dir), -1.0, 1.0))).get_euler()
			else:
				m.global_rotation = Vector3(PI if up.dot(dir) < 0 else 0.0, 0, 0)


## The body inside a part, without making one (for following): the part, or its first body.
func _body_in(part: Node3D) -> Node3D:
	if part is PhysicsBody3D:
		return part
	var stack: Array = [part]
	while not stack.is_empty():
		var c: Node = stack.pop_front()
		if c is PhysicsBody3D:
			return c
		for k in c.get_children():
			stack.append(k)
	return part


func _connects(n: Node) -> Array:
	var out: Array = []
	if n.has_meta("connect"):
		out.append(n)
	for c in n.get_children():
		out.append_array(_connects(c))
	return out


## The body a tie attaches to: the part itself, its first body inside, or a static anchor
## made at its place when it has none (a plain mesh can still hold a rope).
func _body_for(part: Node3D) -> PhysicsBody3D:
	if part is PhysicsBody3D:
		return part
	var stack: Array = [part]
	while not stack.is_empty():
		var c: Node = stack.pop_front()
		if c is PhysicsBody3D:
			return c
		for k in c.get_children():
			stack.append(k)
	var anchor := StaticBody3D.new()
	anchor.name = "anchor"
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.01
	cs.shape = sp
	cs.disabled = true   # a pin, not an obstacle
	anchor.add_child(cs)
	part.add_child(anchor)
	anchor.set_meta("tie_anchor", true)
	return anchor


## hand: the sphere is where the visitor's hand is while a tracked hand is within reach of the piece,
## and the dots follow it. When the hand has gone the sphere plays back what the hand did, sample for
## sample, so a hand that held still is held still again. Where no hand has been (a still, a capture,
## a desk) it walks the written curve.
func _hand(delta: float) -> void:
	var root: Node3D = get_parent() as Node3D
	if root == null:
		return
	var hand: Node3D = _hand_near(root, delta)
	if hand != null:
		if not _hand_live:
			_hand_live = true
			_hand_take = PackedVector3Array()
			_hand_clock = HAND_SAMPLE
			_hand_solid(false)
		_hand_clock += delta
		if _hand_clock >= HAND_SAMPLE:
			_hand_clock = 0.0
			_hand_take.append(root.to_local(hand.global_position))
			if _hand_take.size() > HAND_KEEP:
				_hand_take = _hand_take.slice(_hand_take.size() - HAND_KEEP)
			_lay_dots(_hand_take, HAND_INK)
		for n in _targets:
			if is_instance_valid(n):
				(n as Node3D).global_position = hand.global_position
		return
	if _hand_live:
		_hand_live = false
		_hand_solid(true)
		if _hand_take.size() >= HAND_TAKE_MIN:
			_hand_rec = _hand_take
		_t = 0.0
		if _hand_rec.size() >= 2:
			_lay_dots(_hand_rec, HAND_INK)
		else:
			_lay_dots(_hand_path(), CURVE_INK)
	if _hand_rec.size() >= 2:
		var at: float = fmod(_t, HAND_SAMPLE * (_hand_rec.size() - 1) + HAND_REST) / HAND_SAMPLE
		var i: int = mini(int(at), _hand_rec.size() - 1)
		var j: int = mini(i + 1, _hand_rec.size() - 1)
		var here: Vector3 = root.to_global(_hand_rec[i].lerp(_hand_rec[j], clampf(at - float(i), 0.0, 1.0)))
		for n in _targets:
			if is_instance_valid(n):
				(n as Node3D).global_position = here
		return
	var path: PackedVector3Array = _hand_path()
	var f: float = fmod(_t / 4.0, 1.0)
	var idx: int = int(f * (path.size() - 1))
	for n in _targets:
		if is_instance_valid(n):
			n.position = path[idx]


## The tracked hand nearest the middle of the piece, or null. The hands are looked for beside the head
## and only in a headset rig (an XROrigin3D), every two seconds: never a walk of the whole scene. A
## controller without tracking is not a hand: it lies at the rig's feet and would take the sphere there.
func _hand_near(root: Node3D, delta: float) -> Node3D:
	_hand_scan -= delta
	if _hand_scan <= 0.0:
		_hand_scan = 2.0
		_hand_nodes = []
		var cam: Camera3D = get_viewport().get_camera_3d()
		var rig: Node = cam.get_parent() if cam != null else null
		if rig is XROrigin3D:
			_hand_nodes = rig.find_children("*", "XRController3D", true, false)
	var best: Node3D = null
	var nearest: float = HAND_REACH * (HAND_LET_GO if _hand_live else 1.0)
	for c in _hand_nodes:
		if not is_instance_valid(c) or not (c as XRController3D).get_has_tracking_data():
			continue
		var d: float = root.to_local((c as Node3D).global_position).distance_to(HAND_MIDDLE)
		if d < nearest:
			nearest = d
			best = c
	return best


## While a hand holds the sphere it does not collide: the rig's hands slide along static bodies, and a
## static body carried into the visitor would push them away from their own hand. Let go, each shape
## is as it was.
func _hand_solid(solid: bool) -> void:
	if not solid:
		_hand_shapes = []
		for n in _targets:
			if is_instance_valid(n):
				for s in (n as Node).find_children("*", "CollisionShape3D", true, false):
					_hand_shapes.append([s, (s as CollisionShape3D).disabled])
					(s as CollisionShape3D).set_deferred("disabled", true)
		return
	for pair in _hand_shapes:
		if is_instance_valid(pair[0]):
			(pair[0] as CollisionShape3D).set_deferred("disabled", pair[1])
	_hand_shapes = []


## The dots along the path being played: the same dots, moved.
func _lay_dots(path: PackedVector3Array, color: Color) -> void:
	var n: int = _hand_dots.size()
	for i in n:
		var dot: MeshInstance3D = _hand_dots[i] as MeshInstance3D
		if not is_instance_valid(dot):
			continue
		dot.visible = not path.is_empty()
		if path.is_empty():
			continue
		dot.position = path[0 if n < 2 else int(round(float(i) * float(path.size() - 1) / float(n - 1)))]
		var mat: StandardMaterial3D = dot.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = color


func _hand_path() -> PackedVector3Array:
	var pts := PackedVector3Array()
	for i in range(41):
		var u: float = i / 40.0
		pts.append(Vector3(-0.6 + 1.2 * u, 0.25 * sin(u * 6.3) + 0.3, 0.15 * cos(u * 4.0)))
	return pts


func _draw_path(path: PackedVector3Array, color: Color) -> Array:
	var dots: Array = []
	for i in range(0, path.size(), 2):
		var dot := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.012
		m.height = 0.024
		m.radial_segments = 6
		m.rings = 3
		dot.mesh = m
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		dot.material_override = mat
		dot.set_meta("construction_mark", true)
		dot.position = path[i]
		get_parent().add_child.call_deferred(dot)
		dots.append(dot)
	return dots


func _bodies(n: Node) -> Array:
	var out: Array = []
	if n.has_meta("modular_body"):
		out.append(n)
	for c in n.get_children():
		out.append_array(_bodies(c))
	return out


func _terms(n: Node, term: String) -> Array:
	var out: Array = []
	if n is Node3D and str(n.get_meta("term", "")) == term:
		out.append(n)
		return out   # do not descend into a found term
	for c in n.get_children():
		out.append_array(_terms(c, term))
	return out


static func _noise2(x: float, y: float) -> float:
	# a cheap deterministic value noise, enough for a displaced grid
	var ix := floorf(x)
	var iy := floorf(y)
	var fx := x - ix
	var fy := y - iy
	var a := _hash(ix, iy)
	var b := _hash(ix + 1, iy)
	var c := _hash(ix, iy + 1)
	var d := _hash(ix + 1, iy + 1)
	var ux := fx * fx * (3.0 - 2.0 * fx)
	var uy := fy * fy * (3.0 - 2.0 * fy)
	return lerpf(lerpf(a, b, ux), lerpf(c, d, ux), uy) * 2.0 - 1.0


static func _hash(x: float, y: float) -> float:
	var h: float = sin(x * 127.1 + y * 311.7) * 43758.5453
	return h - floorf(h)
