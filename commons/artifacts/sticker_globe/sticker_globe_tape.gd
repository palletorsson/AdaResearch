extends Node3D
## THE TAPE ON A GLOBE, drawn in the sphere's frame (a child of the sticker_globe's Globe, beside its StickerLayer).
## Tape on a globe is a TAPE WALL with the globe's id (the encyclopedia's /tape-wall, commons/data/tape_wall/walls.json):
## the wall is the globe's paper, x right and y down from its top-left corner, and /tape-wall?wall=<id> lays and letters
## tape on that flat map. This node only READS that file (once a second: its time on disk) and draws the wall's pieces
## that are on. It writes nothing: tape is laid, lettered, moved and peeled on the web.
##
## THE RULE is the contract's (ada_encyclopedia/src/lib/globe-tape.ts, ported in sticker_data.gd tape_frame and
## tape_point): the map places a piece's CENTRE and its turn; from there the tape runs along a great circle and its
## width stands at right angles to that circle everywhere, so a piece has its true length and width on the sphere.
##
## WHAT IS DRAWN, and what is not. Every piece is a strip in its roll's colour and opacity (TAPES, copied from
## tape-wall.ts), in the wall's order (drawOrder: by z, then by its place in the list), all of them ONE mesh: a later
## piece's triangles come after an earlier one's, so it is painted over it. Its WORDS are written along it in capitals
## in this game's own font, in pieces of at most CHUNK so they follow the curve, at the size the wall letters them (one
## line of capitals half the tape high, smaller when the words are longer than the piece), turned the other way up on a
## piece laid right to left so they read upright. NOT drawn here: the torn ends (a strip ends square), the hand the
## wall letters in, two- and three-line lettering, symbols, freehand marks, prints and artifact tracings. Those are the
## web's (render.tsx TapePiece); this draws where the tape is, how big, which roll, and what it says.
## KNOWN WRONG: a piece's words are labels of their own, standing over ALL the tape, so where a later piece is laid
## across an earlier piece's words the words still show on top of it (on the web the later tape covers them).
##
## For probes: Strips carries metas ids and ranges ([first vertex, count] per piece); `drawn`, `words`, `redraws`.

const StickerData := preload("res://commons/stickers/sticker_data.gd")
const WALLS := "res://commons/data/tape_wall/walls.json"
# --- tape-wall.ts TAPES: [colour, opacity] of each roll. COPIED: change one, change both ---
const TAPES := {
	"blue": ["#5788d1", 0.96], "clear": ["#f4f5f6", 0.2], "green": ["#76b947", 0.96], "yellow": ["#f1cf3b", 0.95],
	"pink": ["#ec8db4", 0.94], "washi": ["#f5f2ea", 0.8], "masking": ["#d9c89b", 0.94], "gaffer": ["#232427", 1.0],
}
const CAP_SHARE := 0.5             # tape-wall.ts CAP_SHARE: one line of capitals is half the tape high
const INK := "#1d2129"             # tape-wall.ts INKS.black: a piece without an ink of its own
# --- how it lies (this drawing's own) ---
const LIFT := 0.0009               # over the map's lines (0.4 mm), under the residue (1.2 mm) and the stickers (2 mm)
const RANK_STEP := 0.00001         # each later piece a hundredth of a millimetre higher, for RANK_MOST pieces
const RANK_MOST := 20
const WORD_LIFT := 0.0003          # the words over their own strip
const STEP_DEG := 1.5              # degrees of the sphere to one cell of a strip (globe-tape3d.tsx TAPE_STEP)
const CHUNK := 0.1                 # metres of words on one flat label: on a 1.9 m sphere its ends stand 0.65 mm off
const FONT_PX := 48
const CAP_OF_EM := 0.7             # capitals' height as a share of the font's size
const WATCH_EVERY := 1.0

var board_id := ""
var path := WALLS                  # a test points this at its own file before the node enters the tree
var data: Node = null
var drawn := 0                     # pieces drawn
var words := 0                     # labels made for their words
var redraws := 0
var _wall: Dictionary = {}
var _stamp := ""
var _sig := ""
var _wait := 0.0
var _mat: StandardMaterial3D = null
var _font: FontVariation = null

func _ready() -> void:
	data = StickerData.get_or_create(get_tree())
	data.boards_changed.connect(_again)
	_watch()

func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = WATCH_EVERY
		_watch()

func _again() -> void:
	_sig = ""
	redraw()

## Read the walls file again when its time on disk changed (in an export it never does: read once), then draw.
func _watch() -> void:
	var stamp := "%s|%d" % [path, FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else -1]
	if stamp == _stamp:
		return
	_stamp = stamp
	var found := {}
	if FileAccess.file_exists(path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			_stamp = ""      # a file caught half written: what is drawn stays, and it is read again in a second
			return
		for w in (parsed as Dictionary).get("walls", []):
			if w is Dictionary and str(w.get("id", "")) == board_id:
				found = w
				break
	_wall = found
	redraw()

## The wall's pieces that are on, in the order they are drawn (tape-wall.ts drawOrder).
func on_pieces() -> Array:
	var listed: Array = []
	var all: Variant = _wall.get("pieces", [])
	if all is Array:
		for i in (all as Array).size():
			var p: Variant = all[i]
			if p is Dictionary and str(p.get("state", "on")) == "on" and p.get("at") is Array and (p.at as Array).size() >= 2:
				listed.append([p, i])
	listed.sort_custom(func(a, b): return float(a[0].get("z", 0)) < float(b[0].get("z", 0)) or (float(a[0].get("z", 0)) == float(b[0].get("z", 0)) and int(a[1]) < int(b[1])))
	return listed.map(func(e): return e[0])

func redraw() -> void:
	if data == null:
		return
	var spec: Dictionary = data.board_spec(board_id)
	var pieces: Array = on_pieces() if StickerData.is_globe(spec) else []
	var sig := JSON.stringify([spec.get("h", 0), _wall.get("w", 0), _wall.get("h", 0), pieces])
	if sig == _sig:
		return
	_sig = sig
	redraws += 1
	_materials()
	var r := StickerData.globe_radius(spec) if StickerData.is_globe(spec) else 1.0
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var ids: Array = []
	var ranges: Array = []
	var holder := get_node_or_null("Words") as Node3D
	if holder != null:
		remove_child(holder)
		holder.queue_free()
	holder = Node3D.new()
	holder.name = "Words"
	add_child(holder)
	words = 0
	for rank in pieces.size():
		var p: Dictionary = pieces[rank]
		var length := float(p.get("len", 0.0))
		var wid := float(p.get("wid", 0.0))
		if length <= 0.0 or wid <= 0.0:
			continue
		var turn := float(p.get("turn", 0.0))
		var f := StickerData.tape_frame(spec, _wall, p.at, turn)
		var lift := LIFT + float(mini(rank, RANK_MOST)) * RANK_STEP
		var roll: Array = TAPES.get(str(p.get("tape", "")), TAPES.masking)
		var colour := Color(str(roll[0]))
		colour.a = float(roll[1])
		var nu := clampi(ceili(rad_to_deg(length / r) / STEP_DEG), 1, 240)
		var nv := clampi(ceili(rad_to_deg(wid / r) / STEP_DEG), 1, 48)
		var base := verts.size()
		for j in nv + 1:
			var v := (float(j) / float(nv) - 0.5) * wid
			for i in nu + 1:
				var at := StickerData.v3(StickerData.tape_point(spec, f, (float(i) / float(nu) - 0.5) * length, v, lift))
				verts.append(at)
				norms.append(at.normalized())
				cols.append(colour)
		# every cell turns the same way, so the winding is read once, off the first triangle: Godot's front face is
		# clockwise seen from outside, (b - a) x (c - a) pointing into the sphere
		var flip := (verts[base + 1] - verts[base]).cross(verts[base + nu + 1] - verts[base]).dot(norms[base]) > 0.0
		for j in nv:
			for i in nu:
				var a := base + j * (nu + 1) + i
				var b := a + 1
				var c := a + nu + 1
				var d := c + 1
				if flip:
					idx.append_array(PackedInt32Array([a, c, b, b, c, d]))
				else:
					idx.append_array(PackedInt32Array([a, b, c, b, d, c]))
		ids.append(str(p.get("id", "")))
		ranges.append([base, verts.size() - base])
		_write(holder, p, f, r, length, wid, turn, lift + WORD_LIFT)
	drawn = ids.size()
	var mi := get_node_or_null("Strips") as MeshInstance3D
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Strips"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var mesh := ArrayMesh.new()
	if not idx.is_empty():
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_COLOR] = cols
		arrays[Mesh.ARRAY_INDEX] = idx
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mi.mesh = mesh
	mi.material_override = _mat
	mi.set_meta("ids", ids)
	mi.set_meta("ranges", ranges)

## A piece's words along it: capitals, one line, half the tape high or as much smaller as the piece's room asks, in
## flat labels of at most CHUNK each standing on the curve. A piece laid right to left (its turn in (90, 270]) has them
## the other way up, so they read upright on the map (tape-wall.ts readsBackwards).
func _write(holder: Node3D, p: Dictionary, f: Dictionary, r: float, length: float, wid: float, turn: float, lift: float) -> void:
	var text := str(p.get("text", "")).strip_edges().to_upper()
	if text == "":
		return
	var end := minf(0.25 * wid, 0.15 * length)
	var room := maxf(0.0, length - 2.0 * end)
	var full := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x
	if full <= 0.0 or room <= 0.0:
		return
	var px := CAP_SHARE * wid / (CAP_OF_EM * float(FONT_PX))     # metres to a pixel of the font, at the full size
	px *= minf(1.0, room / (full * px))
	var x0 := -length / 2.0 + end + minf((room - full * px) / 2.0, 0.25 * wid)
	var t360 := fposmod(turn, 360.0)
	var back := t360 > 90.0 and t360 <= 270.0
	var ink := str(p.get("ink", INK))
	var colour := Color(ink) if Color.html_is_valid(ink) else Color(INK)
	var c := StickerData.v3(f.c)
	var t := StickerData.v3(f.t)
	var n := text.length()
	var first := 0
	for i in range(1, n + 1):
		var from := _font.get_string_size(text.substr(0, first), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x * px if first > 0 else 0.0
		var upto := _font.get_string_size(text.substr(0, i), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x * px
		if upto - from < CHUNK and i < n:
			continue
		var part := text.substr(first, i - first)
		var lead := part.length() - part.strip_edges(true, false).length()
		var kept := part.strip_edges()
		first = i
		if kept == "":
			continue
		var left := _font.get_string_size(text.substr(0, i - part.length() + lead), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x * px if i - part.length() + lead > 0 else 0.0
		var right := _font.get_string_size(text.substr(0, i - part.length() + lead + kept.length()), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x * px
		var u := x0 + (left + right) / 2.0
		if back:
			u = -u
		var a := u / r
		var out := (c * cos(a) + t * sin(a)).normalized()
		var along := (t * cos(a) - c * sin(a)).normalized()
		if back:
			along = -along
		var label := Label3D.new()
		label.text = kept
		label.font = _font
		label.font_size = FONT_PX
		label.pixel_size = px
		label.modulate = colour
		label.outline_size = 0
		label.double_sided = false
		label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		label.transform = Transform3D(Basis(along, out.cross(along), out), out * (r + lift))
		label.set_meta("piece", str(p.get("id", "")))
		holder.add_child(label)
		words += 1

func _materials() -> void:
	if _mat != null:
		return
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat.roughness = 0.85
	_mat.render_priority = -1      # before the stickers and the residue of the same sphere: tape lies under them
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 0.4
