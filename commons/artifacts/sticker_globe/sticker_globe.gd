extends Node3D
## THE STICKER GLOBE: a board whose paper wraps a sphere (Palle 2026-12-07: "a very large sphere where we can add the
## sticker and tape on so we mindmap the whole research on to that sphere"; then "can we make that in the game as
## well?"). The same globe the encyclopedia's /stickers page stands in three.js (src/components/stickers/globe3d.ts),
## drawn here from the same files: boards.json's board with `globe: true` (config `board`, default "globe"), its paper
## twice as wide as high, wrapped on a sphere of radius h / PI - the 12 x 6 m paper is a sphere 3.82 m across.
##
## The CONTRACT (ada_encyclopedia/src/lib/stickers.ts, see Board; ported in commons/stickers/sticker_data.gd): a sticker
## on a globe is stored exactly as on any board - at = [x, y, 0] on the paper, n = +Z, up in the paper's plane - and the
## paper is the sphere's MAP: x is longitude, y is latitude. Only what draws the sphere reads the map (globe_pose). The
## map places a thing's centre and which way is up; the thing keeps its true size on the sphere.
##
## What stands here:
##   Stand   a low ring on the floor and three posts up to the sphere (no host: a ray that meets it meets no board)
##   Globe   a StaticBody3D at the sphere's centre, its frame the sphere's (+Y through the north pole, the paper's
##           middle at +Z, east there +X), its collider the sphere. It carries meta sticker_host {kind: board, id},
##           sticker_surface {shape: sphere, r} and sticker_globe true, so the sticker pad sticks, peels and ties on it
##           (sticker_pad.gd: the op carries the pose on the PAPER) and the pen does not write on it. Its children:
##             Paper         the sphere in the paper's colour
##             Lines         the map's lines every 30 degrees, the equator and the middle meridian stronger, so the flat
##                           board (the same board under a sticker_board, or the web's Board tab) can be found again
##             StickerLayer  the board's stickers, carried onto the sphere and printed on it (sticker_layer.gd, `globe`)
##             Threads       the threads tied between them, the short way over the sphere (sticker_threads.gd, `globe`)
##             Tape          the pieces of the tape wall with this board's id (sticker_globe_tape.gd; read only)
##
## THE GLOBE TURNS. Its centre stands R + `clear` over the floor, so half of it is over a visitor's head: a HOLD of the
## sticker pad on bare paper takes hold of the sphere there, and while the trigger is down that point follows the aim
## (turn_grab / turn_to / turn_release, called by the pad) - a ball turned in the hand, any part of it brought down to
## the eyes. How it is turned is a view, kept while the work stands (and over a rebuild), never written anywhere: every
## record is in the paper's frame, which turns with the ball.
##
## Origin: the floor, under the sphere's centre. The paper's middle looks along +Z until the globe is turned.

const StickerData := preload("res://commons/stickers/sticker_data.gd")
const StickerLayer := preload("res://commons/stickers/sticker_layer.gd")
const StickerThreads := preload("res://commons/artifacts/sticker_board/sticker_threads.gd")
const GlobeTape := preload("res://commons/artifacts/sticker_globe/sticker_globe_tape.gd")
const CLEAR := 0.3                 # globe3d.ts GLOBE_CLEAR: the sphere's lowest point above the floor
const SEGMENTS := 192              # GLOBE_SEGMENTS round the equator, half as many from pole to pole
const GRID_STEP := 30              # GRID_STEP: degrees between the map's lines
## The lines lie this far off the paper, under the tape (0.9 mm), the residue (1.2 mm) and the stickers (2 mm). In
## pieces of one degree a line dips 0.07 mm between its points, so it stays over the paper's own facets everywhere.
const GRID_LIFT := 0.0004
const LINE_STEP := 1.0             # degrees of the sphere to one piece of a line
const RING_SHARE := 0.42           # the ring's radius, as a share of the sphere's (globe3d.ts)
const RING_TUBE := 0.035
const POST_R := 0.03
const TIMBER := Color("6f5a44")
const INK := Color("2b1d14")

@export var board := "globe"
@export var clear := CLEAR

var data: Node = null
var ball: StaticBody3D = null      # the Globe: the sphere's frame
var layer: Node3D = null
var threads: Node3D = null
var tape: Node3D = null
var radius := 0.0
var notice := ""                   # why nothing stands, when the board is not a globe
var _built := ""
var _turn := Basis.IDENTITY        # how the ball is turned (kept over a rebuild)
var _held := Vector3.ZERO          # the point taken hold of, a unit vector in the ball's own frame
var _holding := false

func apply_grid_config(config: Dictionary) -> void:
	board = str(config.get("board", board))
	clear = clampf(float(config.get("clear", clear)), 0.05, 3.0)
	if is_inside_tree():
		_build()

func _ready() -> void:
	var cfg := {}
	for key in ["board", "clear"]:
		if has_meta("config_" + key):
			cfg[key] = get_meta("config_" + key)
	if not cfg.is_empty():
		board = str(cfg.get("board", board))
		clear = clampf(float(cfg.get("clear", clear)), 0.05, 3.0)
	data = StickerData.get_or_create(get_tree())
	data.boards_changed.connect(_build)
	_build()

## Built from the board's record (as the server reads it); built again only when the record or the config changed.
func _build() -> void:
	var spec: Dictionary = data.board_spec(board)
	var sig := "%s|%s|%s" % [board, JSON.stringify(spec), clear]
	if sig == _built:
		return
	_built = sig
	if ball != null and is_instance_valid(ball):
		_turn = ball.basis.orthonormalized()
	for c in get_children():
		remove_child(c)
		c.queue_free()
	ball = null
	layer = null
	threads = null
	tape = null
	_holding = false
	notice = ""
	if not StickerData.is_globe(spec):
		# a board that is not a globe (or that is not there) is not bent round: say so where the globe would stand
		radius = 0.0
		notice = "'%s' IS NOT A GLOBE\n(boards.json: globe)" % board.to_upper()
		var sign := Label3D.new()
		sign.name = "Notice"
		sign.text = notice
		sign.font_size = 48
		sign.pixel_size = 0.0016
		sign.modulate = Color("f4f0e6")
		sign.outline_modulate = INK
		sign.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sign.position = Vector3(0, 1.4, 0)
		add_child(sign)
		return
	radius = StickerData.globe_radius(spec)
	var paper := Color(str(spec.get("paper", "#e6decc")))
	var centre := radius + clear
	_stand(centre, str(spec.get("title", board)))
	# the ball: the sphere's frame, its collider the sphere itself
	ball = StaticBody3D.new()
	ball.name = "Globe"
	ball.position = Vector3(0, centre, 0)
	ball.basis = _turn
	ball.set_meta("sticker_host", {"kind": "board", "id": board})
	ball.set_meta("sticker_surface", {"shape": "sphere", "r": radius})
	ball.set_meta("sticker_globe", true)
	add_child(ball)
	var shape := CollisionShape3D.new()
	var round := SphereShape3D.new()
	round.radius = radius
	shape.shape = round
	ball.add_child(shape)
	var mesh := MeshInstance3D.new()
	mesh.name = "Paper"
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = 2.0 * radius
	sm.radial_segments = SEGMENTS
	sm.rings = SEGMENTS / 2
	mesh.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = paper
	mat.roughness = 0.95
	mesh.material_override = mat
	ball.add_child(mesh)
	_lines(spec, paper)
	layer = StickerLayer.new()
	layer.name = "StickerLayer"
	layer.host = {"kind": "board", "id": board}
	layer.surface = {"shape": "sphere", "r": radius}
	layer.globe = true
	ball.add_child(layer)
	threads = StickerThreads.new()
	threads.name = "Threads"
	threads.board_id = board
	threads.globe = true
	ball.add_child(threads)
	tape = GlobeTape.new()
	tape.name = "Tape"
	tape.board_id = board
	if has_meta("config_tape_file"):
		tape.path = str(get_meta("config_tape_file"))     # a test's own walls file; never set by a map
	ball.add_child(tape)

## The ring the sphere rests in, three posts from the floor up to the sphere, and the title in front of the ring.
func _stand(centre: float, title: String) -> void:
	var stand := Node3D.new()
	stand.name = "Stand"
	add_child(stand)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = TIMBER
	wood.roughness = 0.7
	var ring_r := radius * RING_SHARE
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var torus := TorusMesh.new()
	torus.inner_radius = ring_r - RING_TUBE
	torus.outer_radius = ring_r + RING_TUBE
	torus.rings = 72
	torus.ring_segments = 12
	ring.mesh = torus
	ring.material_override = wood
	ring.position = Vector3(0, RING_TUBE, 0)
	stand.add_child(ring)
	for i in 3:
		var a := float(i) / 3.0 * TAU + PI / 6.0
		var x := sin(a) * ring_r
		var z := cos(a) * ring_r
		# each post reaches from the floor up to the sphere above it
		var top := centre - sqrt(maxf(0.0, radius * radius - x * x - z * z))
		var post := MeshInstance3D.new()
		post.name = "Post%d" % i
		var cyl := CylinderMesh.new()
		cyl.top_radius = POST_R
		cyl.bottom_radius = POST_R
		cyl.height = top
		cyl.radial_segments = 12
		post.mesh = cyl
		post.material_override = wood
		post.position = Vector3(x, top / 2.0, z)
		stand.add_child(post)
	# the title and how the pad works here, on the floor in front of the ring, leaning back: read from above by someone
	# standing at the sphere (capitals 6 cm and 3 cm: over a degree each from standing height)
	for line in [["Title", title.to_upper(), 0.0021, 0.30], ["Hint", "TAP: STICK      HOLD ON A STICKER: PEEL      HOLD ON THE PAPER: TURN THE GLOBE", 0.00105, 0.14]]:
		var label := Label3D.new()
		label.name = str(line[0])
		label.text = str(line[1])
		label.font_size = 40
		label.pixel_size = float(line[2])
		label.modulate = Color("f4f0e6")
		label.outline_size = 8
		label.outline_modulate = INK
		label.double_sided = false
		label.position = Vector3(0, float(line[3]), ring_r + 0.42 - float(line[3]) * 0.8)
		label.rotation_degrees = Vector3(-50, 0, 0)
		stand.add_child(label)

## The map's lines on the paper: parallels and meridians every GRID_STEP degrees, in two meshes - the faint ones, and
## the equator and the middle meridian stronger. Lit as the paper is (each point's normal is the sphere's there).
func _lines(spec: Dictionary, paper: Color) -> void:
	var faint: Array = []
	var strong: Array = []
	var w := float(spec.get("w", 2.0))
	var h := float(spec.get("h", 1.0))
	var per_deg := PI * radius / 180.0
	var lat := -90 + GRID_STEP
	while lat < 90:
		var n := int(360.0 / LINE_STEP)
		var into: Array = strong if lat == 0 else faint
		for i in n:
			into.append(StickerData.v3(StickerData.globe_point(spec, (float(i) / n - 0.5) * w, lat * per_deg, GRID_LIFT)))
			into.append(StickerData.v3(StickerData.globe_point(spec, (float(i + 1) / n - 0.5) * w, lat * per_deg, GRID_LIFT)))
		lat += GRID_STEP
	var lon := -180
	while lon < 180:
		var n := int(180.0 / LINE_STEP)
		var into: Array = strong if lon == 0 else faint
		for i in n:
			into.append(StickerData.v3(StickerData.globe_point(spec, lon * per_deg, (float(i) / n - 0.5) * h, GRID_LIFT)))
			into.append(StickerData.v3(StickerData.globe_point(spec, lon * per_deg, (float(i + 1) / n - 0.5) * h, GRID_LIFT)))
		lon += GRID_STEP
	var ink := paper * 0.55
	ink.a = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "Lines"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var am := ArrayMesh.new()
	for part in [[faint, 0.22], [strong, 0.5]]:
		var pts := PackedVector3Array(part[0] as Array)
		if pts.is_empty():
			continue
		var norms := PackedVector3Array()
		norms.resize(pts.size())
		for i in pts.size():
			norms[i] = pts[i].normalized()
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pts
		arrays[Mesh.ARRAY_NORMAL] = norms
		am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
		# the paper's own colour mixed toward the ink (the web's line at that opacity over the paper), opaque: a line
		# needs no place in the see-through pass
		var lm := StandardMaterial3D.new()
		lm.albedo_color = paper.lerp(ink, float(part[1]))
		lm.roughness = 0.95
		am.surface_set_material(am.get_surface_count() - 1, lm)
	mi.mesh = am
	mi.set_meta("faint", faint.size() / 2)
	mi.set_meta("strong", strong.size() / 2)
	ball.add_child(mi)

# ==== turning: a ball in the hand (called by the sticker pad on a hold on bare paper) ====

## Take hold of the sphere at a point of the world (on it or near it: only its direction from the centre is read).
func turn_grab(world_point: Vector3) -> void:
	if ball == null:
		return
	var local := ball.global_transform.affine_inverse() * world_point
	if local.length() < 1e-6:
		return
	_held = local.normalized()
	_holding = true

## Turn the ball so the point held lies under the aim's ray (origin and direction in the world): where the ray meets
## the sphere, or, when it passes by, the sphere's point nearest to it - so the globe goes on turning as the aim leaves
## it. The turn is the shortest one from where the held point is to where the aim wants it.
func turn_to(origin: Vector3, dir: Vector3) -> void:
	if not _holding or ball == null or dir.length() < 1e-6:
		return
	var d := dir.normalized()
	var c := ball.global_position
	var r := radius * ball.global_basis.get_scale().x
	var oc := origin - c
	var along := -oc.dot(d)
	var disc := along * along - (oc.length_squared() - r * r)
	var t := along
	if disc >= 0.0:
		t = along - sqrt(disc)
		if t < 0.0:
			t = along + sqrt(disc)
	var want := origin + d * t - c
	if want.length() < 1e-6:
		return
	want = want.normalized()
	var now := (ball.global_basis.orthonormalized() * _held).normalized()
	var axis := now.cross(want)
	if axis.length() < 1e-9:
		return
	ball.global_basis = Basis(axis.normalized(), now.angle_to(want)) * ball.global_basis
	ball.basis = ball.basis.orthonormalized()
	_turn = ball.basis

func turn_release() -> void:
	_holding = false

## The globe as it was built: north up, the paper's middle toward +Z.
func upright() -> void:
	_turn = Basis.IDENTITY
	if ball != null:
		ball.basis = _turn
