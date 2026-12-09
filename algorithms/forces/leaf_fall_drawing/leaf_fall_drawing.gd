# leaf_fall_drawing.gd — A LEAF FALLS, AND THE FALL IS A LINE.
#
# Palle, 2026-12-08: "a tree with falling (gravity + small wind + leave lift
# power of redirection) leaf becoming lines on a papper".
#
# A tree stands beside a sheet of paper. One leaf at a time lets go. Three
# things act on it and nothing else:
#   gravity      the same pull on every leaf, straight down
#   small wind   a slow push that changes while the leaf is in the air, and
#                gusts on top of it (a random walk that forgets in GUST_TAU s)
#   lift         the leaf is flat: air resists it across its face (A_PERP) far
#                more than along its edge (A_PAR), so a tilted leaf slides
#                sideways, and the slide turns it (torque = k * vn * n x ut)
# The path is drawn on the paper behind it, thick where the leaf was slow and
# thin where it ran on its edge. No sine is used to shape a line: the swing
# comes out of the three forces.
#
# `forces` takes the sum apart: gravity alone is a ruled line, gravity + wind
# a bent one, gravity + lift a regular swing, all three a line that is never
# drawn twice. `paper` chooses the sheet: the wall (the fall seen from the
# front), the floor (the same fall seen from above), or both.
#
# THE HAND IS A FOURTH WIND (Palle, 2026-12-08: "add the hand as the wind").
# A hand that moves near a falling leaf moves the air there, and the leaf
# answers through the same drag and the same lift as for any other wind. The
# file holds no rule for what the hand will do. Where the hand's air reached
# the leaf, the line is drawn in a second ink (HAND_INK), so a sheet can be
# read afterwards: this stretch was the three forces, this stretch was you.
# Gravity alone cannot be pushed: with no air on the leaf, there is nothing
# for a hand to move.
# The tree answers too. The hanging leaves swing in whatever air reaches them,
# the small wind and the hand alike, and a push above SHAKE lets a leaf go
# before its turn: the hand can bend a fall, and it can cause one.
#
# The model runs in its own units (a 10 m fall, g = 9.8) and is laid into the
# scene at MODEL_SCALE, so the numbers below are the ones tuned on the bench.
extends Node3D
class_name LeafFallDrawing

@export_enum("all", "gravity", "wind", "lift") var forces: String = "all": set = _set_forces
@export_enum("wall", "floor", "both") var paper: String = "wall": set = _set_paper
@export var seed_value: int = 7
@export var lines_at_start: int = 7
@export var max_lines: int = 12
@export var wind_strength: float = 0.45
@export var gust_strength: float = 0.8
@export var flutter: float = 0.6
@export var time_scale: float = 1.5
@export var interval: float = 1.4
@export var live: bool = true
@export var hand_strength: float = 1.0
@export var hand_reach: float = 0.6

const G := 9.8
const A_PAR := 0.05
const A_PERP := 8.0
const SPIN_DRAG := 1.0
const INERTIA := 0.15
const NOISE := 0.6
const GUST_TAU := 0.6
const DT := 0.004
const MODEL_SCALE := 0.232
const KEEP_EVERY := 3
const HAND_TAU := 0.45          # seconds the air keeps a push after the hand has passed
const HEAD_SHARE := 0.5         # a body walking through stirs the air too, half as much
const HAND_INK := Color(0.10, 0.27, 0.86)
const SHAKE := 2.2              # air speed (model units) at a hanging leaf that lets it go
const SHAKE_REST := 0.35        # seconds before the hand can shake the next one loose
const MAX_FALLING := 3
const SWAY_PER_AIR := 0.25      # radians a hanging leaf leans per model unit of air
const SWAY_MAX := 1.2

const PAPER_W := 2.8
const PAPER_H := 2.5
const PAPER_Y0 := 0.08
const PAPER_Z := -0.42
const FLOOR_PAPER_D := 1.3
const FLOOR_PAPER_Z := 0.18
const FLOOR_Y := 0.03

const LEAF_COLORS: Array[Color] = [
	Color(0.80, 0.52, 0.13), Color(0.72, 0.30, 0.10), Color(0.86, 0.70, 0.20),
	Color(0.55, 0.20, 0.10), Color(0.62, 0.58, 0.18)]

## One sheet's share of one fall: the path laid flat on it, grown a piece at a time.
class Stroke extends RefCounted:
	var origin: Vector3
	var au: Vector3
	var av: Vector3
	var half: Vector2
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var has_prev := false
	var prev_ok := false
	var prev_q := Vector2.ZERO
	var pl := Vector3.ZERO
	var pr := Vector3.ZERO
	var pc := Color.BLACK
	var dirty := false
	var mesh: ArrayMesh
	var node: MeshInstance3D


## One leaf's fall, as far as it has got.
class Fall extends RefCounted:
	var idx := 0
	var crown := -1
	var start := Vector3.ZERO
	var h := 0.0
	var p := Vector3.ZERO          # model units, from the point of letting go
	var v := Vector3.ZERO
	var w := Vector3.ZERO
	var n := Vector3.UP
	var k := 0.6
	var t0 := 0.0
	var f1 := 0.0
	var f2 := 0.0
	var ref := Vector3.RIGHT
	var gust := Vector3.ZERO
	var rng: RandomNumberGenerator
	var t := 0.0
	var step := 0
	var landed := false
	var touched := 0.0             # model seconds the hand's air was on this leaf
	var shaken := false            # let go by a hand, not by the tree's own clock
	var ink := Color.BLACK
	var leaf: MeshInstance3D
	var strokes: Array[Stroke] = []

var _root: Node3D
var _leaf_mesh: ArrayMesh
var _ink_mat: StandardMaterial3D
var _crown: MultiMesh
var _crown_xf: Array[Transform3D] = []
var _crown_col: Array[Color] = []
var _fallers: Array[int] = []      # crown leaves that hang over the paper, in falling order
var _next := 0                     # how many leaves have let go so far
var _done: Array[Fall] = []        # finished falls, oldest first
var _falling: Array[Fall] = []     # in the air now: one by the tree's own clock, more if shaken
var _off := {}                     # crown leaves that are not on the tree (falling or lying)
var _order_at := 0                 # how far the tree has come in its own falling order
var _wait := 0.0
var _shake_rest := 0.0
var _owed := 0.0                   # model time not yet stepped
var _clock := 0.0                  # model time the tree has lived, for the wind in its crown
var _sway: Array[Vector2] = []     # each hanging leaf's lean (x, z), in radians
var _sway_vel: Array[Vector2] = []
var _sway_rate: Array[float] = []
var _sway_turn := 0
var _movers: Array[Node3D] = []    # the hands, then the head
var _mover_share: Array[float] = []
var _mover_at: Array[Vector3] = []
var _mover_vel: Array[Vector3] = []
var _scan := 0.0


func _ready() -> void:
	_read_config()
	_build()


func apply_grid_config(config_data: Dictionary) -> void:
	for k in config_data.keys():
		set_meta("config_%s" % str(k), config_data[k])
	_read_config()
	if is_node_ready():
		_build()


func _read_config() -> void:
	if has_meta("config_forces"):
		var f := str(get_meta("config_forces"))
		if f in ["all", "gravity", "wind", "lift"]:
			forces = f
	if has_meta("config_paper"):
		var p := str(get_meta("config_paper"))
		if p in ["wall", "floor", "both"]:
			paper = p
	if has_meta("config_seed"):
		seed_value = int(str(get_meta("config_seed")))
	if has_meta("config_lines"):
		lines_at_start = int(str(get_meta("config_lines")))
	if has_meta("config_wind"):
		wind_strength = float(str(get_meta("config_wind")))
	if has_meta("config_gust"):
		gust_strength = float(str(get_meta("config_gust")))
	if has_meta("config_flutter"):
		flutter = float(str(get_meta("config_flutter")))
	if has_meta("config_hand"):
		hand_strength = float(str(get_meta("config_hand")))
	if has_meta("config_live"):
		live = str(get_meta("config_live")) in ["1", "true", "True"]


func _set_forces(v: String) -> void:
	if forces == v:
		return
	forces = v
	if is_node_ready():
		_build()


func _set_paper(v: String) -> void:
	if paper == v:
		return
	paper = v
	if is_node_ready():
		_build()


# ---------------------------------------------------------------- the build

func _build() -> void:
	if _root != null:
		remove_child(_root)
		_root.queue_free()
	_root = Node3D.new()
	_root.name = "LeafFall"
	add_child(_root)
	_done.clear()
	_falling.clear()
	_off.clear()
	_order_at = 0
	_next = 0
	_wait = 0.6
	_shake_rest = 0.0
	_owed = 0.0
	_ink_mat = StandardMaterial3D.new()
	_ink_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ink_mat.vertex_color_use_as_albedo = true
	_ink_mat.vertex_color_is_srgb = true      # without it the dark inks come out as pale yellows
	_ink_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_leaf_mesh = _make_leaf_mesh()
	_sheets()
	_tree()
	_caption()
	for i in lines_at_start:
		var f: Fall = _let_go()
		while not f.landed:
			_step(f, Vector3.ZERO)
		_finish(f, true)


func _has_wall() -> bool:
	return paper != "floor"


func _has_floor() -> bool:
	return paper != "wall"


func _sheets() -> void:
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.93, 0.91, 0.86)
	white.roughness = 1.0
	white.emission_enabled = true
	white.emission = Color(0.93, 0.91, 0.86)
	white.emission_energy_multiplier = 0.18
	var board := StandardMaterial3D.new()
	board.albedo_color = Color(0.10, 0.10, 0.11)
	board.roughness = 0.8
	if _has_wall():
		_box(Vector3(PAPER_W, PAPER_H, 0.006), Vector3(0.0, PAPER_Y0 + PAPER_H * 0.5, PAPER_Z - 0.003), white)
		_box(Vector3(PAPER_W + 0.08, PAPER_H + 0.08, 0.02), Vector3(0.0, PAPER_Y0 + PAPER_H * 0.5, PAPER_Z - 0.017), board)
	if _has_floor():
		_box(Vector3(PAPER_W, 0.006, FLOOR_PAPER_D), Vector3(0.0, 0.013, FLOOR_PAPER_Z), white)


func _box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_root.add_child(mi)


func _caption() -> void:
	var words := "gravity + small wind + lift"
	match forces:
		"gravity": words = "gravity"
		"wind": words = "gravity + small wind"
		"lift": words = "gravity + lift"
	var lab := Label3D.new()
	lab.text = words
	lab.font_size = 48
	lab.pixel_size = 0.0014
	lab.outline_size = 0
	lab.modulate = Color(0.30, 0.28, 0.30)
	lab.shaded = false
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lab.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	lab.double_sided = false
	if _has_wall():
		lab.position = Vector3(-PAPER_W * 0.5 + 0.08, PAPER_Y0 + 0.05, PAPER_Z + 0.004)
	else:
		lab.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		lab.position = Vector3(-PAPER_W * 0.5 + 0.08, 0.02, FLOOR_PAPER_Z + FLOOR_PAPER_D * 0.5 - 0.05)
	# Label3D is anchored at its centre: move it right by half its own width.
	lab.offset = Vector2(float(words.length()) * 12.5, 0.0)
	_root.add_child(lab)


# ---------------------------------------------------------------- the tree

func _tree() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(seed_value) * 31 + 5
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.20, 0.15, 0.12)
	bark.roughness = 0.95
	_crown_xf.clear()
	_crown_col.clear()
	_fallers.clear()

	var top := Vector3(-1.32, 1.75, 0.10)
	_bough(Vector3(-1.72, 0.0, 0.12), Vector3(-1.86, 0.9, 0.12), top, 0.085, 0.055, 6, bark)
	var limbs: Array = [
		[top, Vector3(-0.55, 3.30, 0.02), Vector3(1.12, 2.84, 0.02), 0.050, 0.012, 9],
		[top, Vector3(-0.95, 2.95, 0.26), Vector3(0.18, 2.98, 0.24), 0.040, 0.012, 7],
		[top, Vector3(-1.60, 2.50, 0.00), Vector3(-2.02, 2.60, 0.04), 0.034, 0.010, 5],
		[Vector3(-1.62, 1.10, 0.11), Vector3(-1.05, 1.85, -0.06), Vector3(-0.62, 2.62, -0.12), 0.030, 0.010, 6],
	]
	for l in limbs:
		var pts: Array[Vector3] = _bough(l[0], l[1], l[2], l[3], l[4], l[5], bark)
		for j in range(2, pts.size()):
			var twigs: int = 1 if j < pts.size() - 1 else 2
			for _t in twigs:
				var tip: Vector3 = pts[j] + Vector3(r.randf_range(-0.2, 0.2), r.randf_range(-0.32, -0.12), r.randf_range(-0.1, 0.1))
				_stick(pts[j], tip, 0.008, 0.004, bark)
				for _k in r.randi_range(3, 4):
					_hang(tip + Vector3(r.randf_range(-0.07, 0.07), r.randf_range(-0.08, 0.02), r.randf_range(-0.05, 0.05)), r)

	_sway.clear()
	_sway_vel.clear()
	_sway_rate.clear()
	for i in _crown_xf.size():
		_sway.append(Vector2.ZERO)
		_sway_vel.append(Vector2.ZERO)
		_sway_rate.append(r.randf_range(4.5, 7.5))
	_crown = MultiMesh.new()
	_crown.transform_format = MultiMesh.TRANSFORM_3D
	_crown.use_colors = true
	_crown.mesh = _leaf_mesh
	_crown.instance_count = _crown_xf.size()
	for i in _crown_xf.size():
		_crown.set_instance_transform(i, _crown_xf[i])
		_crown.set_instance_color(i, _crown_col[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _crown
	var lm := StandardMaterial3D.new()
	lm.vertex_color_use_as_albedo = true
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.roughness = 0.9
	mmi.material_override = lm
	_root.add_child(mmi)

	# The leaves that hang over the paper are the ones that fall. The order is spread
	# so that two falls in a row land far apart on the sheet.
	for i in _crown_xf.size():
		var o: Vector3 = _crown_xf[i].origin
		if absf(o.x) <= 0.95 and o.y >= 2.3:
			_fallers.append(i)
	_fallers.sort_custom(func(a: int, b: int) -> bool: return _crown_xf[a].origin.x < _crown_xf[b].origin.x)
	var spread: Array[int] = []
	var left: Array[int] = _fallers.duplicate()
	var at := 0.5
	while not left.is_empty():
		spread.append(left.pop_at(mini(int(at * float(left.size())), left.size() - 1)))
		at = fmod(at + 0.618034, 1.0)
	_fallers = spread


func _bough(a: Vector3, c: Vector3, b: Vector3, ra: float, rb: float, segs: int, mat: Material) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for i in segs + 1:
		var t: float = float(i) / float(segs)
		pts.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	for i in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		_stick(pts[i], pts[i + 1], lerpf(ra, rb, t0), lerpf(ra, rb, t1), mat)
	return pts


func _stick(a: Vector3, b: Vector3, ra: float, rb: float, mat: Material) -> void:
	var len: float = a.distance_to(b)
	if len < 0.001:
		return
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.bottom_radius = ra
	cm.top_radius = rb
	cm.height = len * 1.04
	cm.radial_segments = 8
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	var y: Vector3 = (b - a) / len
	var x: Vector3 = y.cross(Vector3.FORWARD)
	if x.length() < 0.05:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	_root.add_child(mi)


func _hang(pos: Vector3, r: RandomNumberGenerator) -> void:
	# A hanging leaf: its long axis points down and a little out, its face turned at random.
	var down := Vector3(r.randf_range(-0.5, 0.5), -1.0, r.randf_range(-0.5, 0.5)).normalized()
	var side := down.cross(Vector3(cos(r.randf() * TAU), 0.0, sin(r.randf() * TAU)))
	if side.length() < 0.05:
		side = down.cross(Vector3.RIGHT)
	side = side.normalized()
	var s: float = r.randf_range(0.85, 1.25)
	_crown_xf.append(Transform3D(Basis(down, side.cross(down), side).scaled(Vector3(s, s, s)), pos))
	_crown_col.append(LEAF_COLORS[r.randi() % LEAF_COLORS.size()])


func _make_leaf_mesh() -> ArrayMesh:
	# Flat in the local XZ plane, long axis X, normal +Y.
	var rim: Array[Vector3] = [
		Vector3(-0.070, 0, 0.0), Vector3(-0.025, 0, 0.032), Vector3(0.030, 0, 0.026),
		Vector3(0.072, 0, 0.0), Vector3(0.030, 0, -0.026), Vector3(-0.025, 0, -0.032)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, rim.size() - 1):
		for p in [rim[0], rim[i], rim[i + 1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	return st.commit()


# ---------------------------------------------------------------- one fall

## A leaf lets go: the next in the tree's own order, or the one named (shaken loose).
## Nothing of its fall is known yet.
func _let_go(which: int = -1) -> Fall:
	var f := Fall.new()
	f.idx = _next
	_next += 1
	f.start = Vector3(0.0, 2.6, 0.1)
	var color: Color = LEAF_COLORS[f.idx % LEAF_COLORS.size()]
	if which < 0:
		for _try in _fallers.size():
			var c: int = _fallers[_order_at % _fallers.size()]
			_order_at += 1
			if not _off.has(c):
				which = c
				break
	if which >= 0:
		f.crown = which
		_off[which] = true
		f.start = _crown_xf[which].origin
		color = _crown_col[which]
		_crown.set_instance_transform(which, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), f.start))
	f.ink = color.darkened(0.62)

	var r := RandomNumberGenerator.new()
	r.seed = int(seed_value) * 7919 + f.idx * 104729 + 13
	f.rng = r
	f.h = maxf(f.start.y - FLOOR_Y, 0.2) / MODEL_SCALE
	var tilt: float = r.randf_range(0.35, 0.75) * (1.0 if r.randf() < 0.5 else -1.0)
	var az: float = r.randf() * TAU
	f.n = Vector3.UP.rotated(Vector3(sin(az) * 0.35, 0.0, cos(az)).normalized(), tilt)
	f.k = flutter * r.randf_range(0.7, 2.2)             # every leaf is cut a little differently
	f.t0 = r.randf_range(0.0, 40.0)
	f.f1 = r.randf() * TAU
	f.f2 = r.randf() * TAU
	f.ref = Vector3(cos(az), 0.0, sin(az))

	f.leaf = MeshInstance3D.new()
	f.leaf.mesh = _leaf_mesh
	var lm := StandardMaterial3D.new()
	lm.albedo_color = color
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.roughness = 0.9
	f.leaf.material_override = lm
	_root.add_child(f.leaf)

	if _has_wall():
		f.strokes.append(_stroke(Vector3(0.0, PAPER_Y0 + PAPER_H * 0.5, PAPER_Z), Vector3.RIGHT, Vector3.UP,
			Vector2(PAPER_W * 0.5, PAPER_H * 0.5)))
	if _has_floor():
		f.strokes.append(_stroke(Vector3(0.0, 0.016, FLOOR_PAPER_Z), Vector3.RIGHT, Vector3.FORWARD,
			Vector2(PAPER_W * 0.5, FLOOR_PAPER_D * 0.5)))
	_mark(f, 0.0)
	_pose(f)
	return f


func _where(f: Fall) -> Vector3:
	return f.start + Vector3(f.p.x, maxf(f.p.y + f.h, 0.0) - f.h, f.p.z) * MODEL_SCALE


## One step of DT. `pushed` is air the hand set moving, in model units; everything
## else the leaf meets is made here.
func _step(f: Fall, pushed: Vector3) -> void:
	if f.landed:
		return
	var use_wind: bool = forces == "all" or forces == "wind"
	var use_lift: bool = forces == "all" or forces == "lift"
	var r: RandomNumberGenerator = f.rng
	var air := Vector3.ZERO
	if use_wind:
		air.x = wind_strength * (0.6 * sin(0.31 * (f.t + f.t0) + f.f1) + 0.4 * sin(0.83 * (f.t + f.t0) + f.f2))
		air.z = 0.3 * wind_strength * sin(0.5 * (f.t + f.t0) + f.f2)
		f.gust += -f.gust / GUST_TAU * DT + gust_strength * sqrt(2.0 * DT / GUST_TAU) \
			* Vector3(r.randfn(), 0.6 * r.randfn(), 0.4 * r.randfn())
		air += f.gust
	air += pushed
	var u: Vector3 = f.v - air
	var a := Vector3(0.0, -G, 0.0)                         # gravity
	if use_lift:
		var vn: float = u.dot(f.n)
		var ut: Vector3 = u - vn * f.n
		a += -A_PERP * vn * f.n - A_PAR * ut               # the flat leaf against the air
		a.z += -1.2 * f.p.z                                # the fall stays in front of the paper
		var tau: Vector3 = f.k * vn * f.n.cross(ut) - SPIN_DRAG * f.w   # the slide turns the leaf
		if forces == "all":
			tau += NOISE * Vector3(0.3 * r.randfn(), 0.3 * r.randfn(), r.randfn())
		f.w += tau / INERTIA * DT
		f.w -= f.w.dot(f.n) * f.n
		f.n = (f.n + f.w.cross(f.n) * DT).normalized()
	elif use_wind:
		a -= 3.0 * u                                       # a leaf with no face: plain drag
	f.v += a * DT
	f.p += f.v * DT
	f.t += DT
	f.step += 1
	var push: float = pushed.length() if (use_wind or use_lift) else 0.0
	if push > 0.05:
		f.touched += DT
	if f.p.y <= -f.h or f.t > 24.0:
		f.landed = true
	if f.step % KEEP_EVERY == 0 or f.landed:
		_mark(f, push)


func _stroke(origin: Vector3, au: Vector3, av: Vector3, half: Vector2) -> Stroke:
	var s := Stroke.new()
	s.origin = origin
	s.au = au
	s.av = av
	s.half = half
	s.mesh = ArrayMesh.new()
	s.node = MeshInstance3D.new()
	s.node.mesh = s.mesh
	s.node.material_override = _ink_mat
	s.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(s.node)
	return s


## Lay the leaf's present place on every sheet it is drawn on.
func _mark(f: Fall, push: float) -> void:
	var at: Vector3 = _where(f)
	# slow is thick, fast is thin: the brush rule, read off the leaf's speed.
	# The root keeps a swing (0.5 to 3) and a plain drop (0 to 14) both readable.
	var width: float = lerpf(0.036, 0.010, pow(clampf((f.v.length() - 0.4) / 12.0, 0.0, 1.0), 0.45))
	var col: Color = f.ink.lerp(HAND_INK, clampf(push / 0.8, 0.0, 1.0))
	for s in f.strokes:
		var d: Vector3 = at - s.origin
		var q := Vector2(d.dot(s.au), d.dot(s.av))
		var ok: bool = absf(q.x) <= s.half.x and absf(q.y) <= s.half.y
		var dir := Vector2(0.0, -1.0)
		if s.has_prev and q.distance_to(s.prev_q) > 0.000001:
			dir = (q - s.prev_q).normalized()
		var side: Vector2 = Vector2(-dir.y, dir.x) * width * 0.5
		var c: Vector3 = s.origin + s.au * q.x + s.av * q.y + s.au.cross(s.av) * 0.004
		var l: Vector3 = c + s.au * side.x + s.av * side.y
		var rr: Vector3 = c - s.au * side.x - s.av * side.y
		if ok and s.prev_ok:
			s.verts.append_array(PackedVector3Array([s.pl, s.pr, l, s.pr, rr, l]))
			s.cols.append_array(PackedColorArray([s.pc, s.pc, col, s.pc, col, col]))
			s.dirty = true
		s.pl = l
		s.pr = rr
		s.pc = col
		s.prev_q = q
		s.prev_ok = ok
		s.has_prev = true


## Send what has been drawn since the last frame to the screen.
func _show(f: Fall) -> void:
	for s in f.strokes:
		if not s.dirty:
			continue
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = s.verts
		arrays[Mesh.ARRAY_COLOR] = s.cols
		s.mesh.clear_surfaces()
		s.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		s.dirty = false


func _pose(f: Fall) -> void:
	var up: Vector3 = f.n
	if f.landed:
		up = Vector3.UP if up.y >= 0.0 else Vector3.DOWN
	var along: Vector3 = f.ref - f.ref.dot(up) * up
	if along.length() < 0.05:
		along = Vector3.RIGHT - Vector3.RIGHT.dot(up) * up
	along = along.normalized()
	f.leaf.transform = Transform3D(Basis(along, up, along.cross(up)), _where(f))


func _finish(f: Fall, at_once: bool) -> void:
	_show(f)
	_pose(f)
	_done.append(f)
	if at_once:
		return
	# The sheet holds max_lines. The oldest line goes, and its leaf is back on the tree.
	while _done.size() > maxi(max_lines, 1):
		var old: Fall = _done.pop_front()
		old.leaf.queue_free()
		for s in old.strokes:
			s.node.queue_free()
		if old.crown >= 0:
			_off.erase(old.crown)
			_sway[old.crown] = Vector2.ZERO
			_sway_vel[old.crown] = Vector2.ZERO
			_crown.set_instance_transform(old.crown, _crown_xf[old.crown])


# ---------------------------------------------------------------- the hand

## The hands (and the head) as this artifact sees them: where each is, in its own
## space, and how fast the air it last pushed is still moving.
func _follow(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 2.0
		# The hands are looked for beside the head (the rig the camera stands in), never
		# across the whole scene: a tower holds thousands of nodes and this runs for ever.
		var found: Array[Node3D] = []
		var share: Array[float] = []
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			var rig: Node = cam.get_parent()
			if rig != null:
				for c in rig.find_children("*", "XRController3D", true, false):
					found.append(c as Node3D)
					share.append(1.0)
			found.append(cam)
			share.append(HEAD_SHARE)
		if found != _movers:
			_movers = found
			_mover_share = share
			_mover_at.clear()
			_mover_vel.clear()
			for m in _movers:
				_mover_at.append(to_local(m.global_position))
				_mover_vel.append(Vector3.ZERO)
	var keep: float = exp(-delta / HAND_TAU)
	for i in _movers.size():
		var m: Node3D = _movers[i]
		if not is_instance_valid(m) or not m.is_inside_tree():
			_mover_vel[i] = Vector3.ZERO
			_scan = 0.0
			continue
		var here: Vector3 = to_local(m.global_position)
		var raw: Vector3 = (here - _mover_at[i]) / maxf(delta, 0.001)
		if raw.length() > 12.0:
			raw = Vector3.ZERO                              # a teleport is not a wind
		_mover_vel[i] *= keep
		if raw.length() > _mover_vel[i].length():
			_mover_vel[i] = raw
		_mover_at[i] = here


## The air the hands have set moving at one place, in model units.
func _pushed_air(at: Vector3) -> Vector3:
	var a := Vector3.ZERO
	var reach: float = maxf(hand_reach, 0.05)
	for i in _movers.size():
		var d: float = at.distance_to(_mover_at[i])
		a += _mover_vel[i] * _mover_share[i] * exp(-(d * d) / (reach * reach))
	return a * hand_strength / (MODEL_SCALE * maxf(time_scale, 0.05))


## The slow wind as the whole tree has it, in model units. (A falling leaf keeps its
## own wind, with its own gusts, from the moment it lets go.)
func _crown_wind() -> Vector3:
	if forces != "all" and forces != "wind":
		return Vector3.ZERO
	return Vector3(
		wind_strength * (0.6 * sin(0.31 * _clock + 1.3) + 0.4 * sin(0.83 * _clock + 4.1)),
		0.0,
		0.3 * wind_strength * sin(0.5 * _clock + 2.2))


## The hanging leaves lean in the air that reaches them and swing back. Returns the
## hanging leaf (of those that may fall) the hand pushed hardest above SHAKE, or -1.
func _sway_crown(delta: float) -> int:
	if forces == "gravity":
		return -1                                          # no air on the leaf: nothing sways
	var wind: Vector3 = _crown_wind()
	var near := false                                    # is any mover close enough to matter?
	for i in _movers.size():
		if _mover_vel[i].length() > 0.05 and _mover_at[i].distance_to(Vector3(-0.4, 2.2, 0.0)) < 3.2 + hand_reach:
			near = true
	# With no hand near, half the crown is moved each frame (measured: the sway of 98
	# leaves was most of this artifact's script time when nothing else happened).
	var stride: int = 1 if near else 2
	_sway_turn = (_sway_turn + 1) % stride
	var dt: float = minf(delta * float(stride), 0.05)
	var shaken := -1
	var hardest: float = SHAKE
	for i in range(_sway_turn, _crown_xf.size(), stride):
		if _off.has(i):
			continue
		var base: Transform3D = _crown_xf[i]
		var air: Vector3 = wind
		if near:
			var pushed: Vector3 = _pushed_air(base.origin)
			air += pushed
			var push: float = pushed.length()
			if push > hardest and _fallers.has(i):
				hardest = push
				shaken = i
		var want := Vector2(air.x, air.z) * SWAY_PER_AIR
		if want.length() > SWAY_MAX:
			want = want.normalized() * SWAY_MAX
		var rate: float = _sway_rate[i]
		_sway_vel[i] += ((want - _sway[i]) * rate * rate - _sway_vel[i] * rate * 0.5) * dt
		_sway[i] += _sway_vel[i] * dt
		if _sway[i].length() > SWAY_MAX * 1.15:              # a swing may pass its rest, not turn over
			_sway[i] = _sway[i].normalized() * SWAY_MAX * 1.15
			_sway_vel[i] *= 0.3
		var lean: Vector2 = _sway[i]
		var angle: float = lean.length()
		if angle < 0.002:
			continue
		# swing about the stem end, which is one half leaf above the leaf's middle
		var stem: Vector3 = base.origin - base.basis.x * 0.07
		var axis := Vector3(lean.y, 0.0, -lean.x) / angle
		var turn := Basis(axis, angle)
		_crown.set_instance_transform(i, Transform3D(turn * base.basis, stem + turn * (base.origin - stem)))
	return shaken


func _process(delta: float) -> void:
	if not live or _root == null:
		return
	_follow(delta)
	_clock += delta * time_scale
	_shake_rest -= delta
	var shaken: int = _sway_crown(delta)
	if shaken >= 0 and _shake_rest <= 0.0 and _falling.size() < MAX_FALLING:
		var loose: Fall = _let_go(shaken)
		loose.shaken = true
		_falling.append(loose)
		_shake_rest = SHAKE_REST
	if _falling.is_empty():
		_wait -= delta
		if _wait <= 0.0:
			_falling.append(_let_go())
			_owed = 0.0
		return
	_owed += delta * time_scale
	var steps: int = mini(int(_owed / DT), 60)
	_owed -= float(steps) * DT
	for f in _falling.duplicate():
		var pushed: Vector3 = _pushed_air(_where(f))
		for _i in steps:
			_step(f, pushed)
		if f.landed:
			_falling.erase(f)
			_finish(f, false)
			if _falling.is_empty():
				_wait = interval
		else:
			_show(f)
			_pose(f)
