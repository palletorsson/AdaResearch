extends Node3D
## THE STICKER GLOBE IN GODOT, measured (commons/artifacts/sticker_globe/). A lit room with one globe, StickerData
## pointed at a COPY of the truth (commons/data/stickers/*.json -> user://stickers_globe_probe/) with posting OFF, the
## copy holding a globe board of its own (probe_globe, 12 x 6 m) with seeded stickers and threads, and a tape wall file
## of its own beside it. It never posts and never writes the real truth (checked at the end: the real files' hashes,
## the real tape wall's and the real outbox are unchanged). The sticker pad is worn on a test Camera3D.
##   A  the globe stands: a sphere of radius h / PI, its lowest point `clear` over the floor, its body a board host
##      with the sphere as its surface and the globe's mark
##   B  every live sticker of the paper is drawn on the sphere where the contract's map puts it (1 mm), the peeled one
##      as residue; B2 the prints lie on the sphere (every vertex within the stack's height of r + LIFT), B3 at their
##      true size (the middle sticker's print is its drawn box wide, 1 mm), B4 a later sticker over an earlier one
##   C  the threads run over the sphere: every vertex clear of the paper and of a sticker lying there, none more than
##      1.2 cm off the sphere; their ends at the pins the contract gives; a tag each, outside the sphere
##   D  the tape: every piece that is on, in the wall's order, on the sphere (0.2 mm), at its true width and length
##      (0.1 mm, 0.1 %); its words upright (a piece laid right to left has them turned)
##   E  negative: the SAME board under a layer that does not say `globe` is its flat paper (records where they are
##      stored, 1 mm, no print on a curve) - the map bites only where a globe stands
##   F  a pad TAP on the sphere: one add op, on the PAPER (n = +Z, at.z = 0, at = the hit's point of the map, exactly
##      as globe_chart rounds it), the sticker drawn at the hit (1 cm)
##   G  a DRAG from a sticker to another: tied, the new thread drawn over the sphere
##   H  a HOLD on a sticker: peeled, drawn as residue
##   I  a HOLD on bare paper takes hold of the globe: the aim turned 15 degrees, the point held is under the aim
##      (2 mm); let go, it stays turned; a tap after the turn still lands where it is aimed (1 cm) and its op is the
##      paper's point there; I2 the aim taken off the sphere while holding leaves the ball a proper rotation
##   J  the pen does not write on the globe (refused, no op)
##   K  negative: a board that is not a globe is not bent round (a notice, no sphere)
##   G0 negative: posting is off and the real files are untouched
## Writes ada_run/stickers/globe/probe/{probe_result.json, whole.png, close.png, pad.png, turned.png} (or --out=).
## Run (windowed: headless draws no frames; --no-bridges keeps NatureRenderer's fog off the pictures):
##   python tools/godot_watchdog.py --expect=ada_run/stickers/globe/probe/probe_result.json --grace=120 --stall=60 -- \
##     <godot exe> --path . --xr-mode off --resolution 1280x800 --position 3200,3200 res://commons/testing/probe_sticker_globe.tscn -- --no-bridges

const StickerData := preload("res://commons/stickers/sticker_data.gd")
const StickerLayer := preload("res://commons/stickers/sticker_layer.gd")
const PROBE_DIR := "user://stickers_globe_probe"
const OUT := "res://ada_run/stickers/globe/probe"
const REAL := "res://commons/data/stickers"
const REAL_WALLS := "res://commons/data/tape_wall/walls.json"
const DOCS := ["designs", "boards", "placements", "constructions"]
const BOARD := "probe_globe"
const H := 6.0
const STAMP := "2026-12-07T12:00:00Z"
## the seeded stickers: id -> [design, paper x, paper y, turn, size, z, state]
const SEEDS := {
	"pg-mid": ["card_point", 0.0, 0.0, 0.0, 0.2, 1, "on"],
	"pg-turn": ["card_line", 1.0, 0.5, 30.0, 0.3, 2, "on"],
	"pg-pole": ["here_you_are_here", -2.0, 2.7, 0.0, 0.2, 3, "on"],
	"pg-seam": ["mark_heart", 5.95, -0.4, 0.0, 0.2, 4, "on"],
	"pg-over": ["mark_heart", 0.05, 0.02, 0.0, 0.1, 5, "on"],
	"pg-near": ["card_blank", 0.6, -0.5, 0.0, 0.15, 6, "on"],
	"pg-gone": ["card_blank", -1.0, -1.0, 0.0, 0.2, 7, "peeled"],
}
const TAPE := [
	{"id": "t-blue", "tape": "blue", "at": [6.6, 2.4], "len": 0.5, "wid": 0.048, "turn": 0, "z": 1, "text": "Ada Research", "ink": "#1d2129"},
	{"id": "t-yellow", "tape": "yellow", "at": [6.3, 3.5], "len": 0.8, "wid": 0.024, "turn": 60, "z": 2, "text": "a path", "ink": "#1d2129"},
	{"id": "t-pink", "tape": "pink", "at": [5.5, 3.0], "len": 0.3, "wid": 0.019, "turn": 180, "z": 3, "text": "upright", "ink": "#1d2129"},
	{"id": "t-gaffer", "tape": "gaffer", "at": [6.6, 2.4], "len": 0.2, "wid": 0.048, "turn": 90, "z": 4, "text": "x", "ink": "#f2f0ea"},
	{"id": "t-early", "tape": "clear", "at": [7.2, 3.2], "len": 0.3, "wid": 0.024, "turn": 0, "z": 0, "ink": "#841822"},
	{"id": "t-gone", "tape": "green", "at": [2.0, 2.0], "len": 0.4, "wid": 0.036, "turn": 0, "z": 5, "text": "peeled", "ink": "#1d2129", "state": "peeled"},
]

var out_dir := ""
var probe_dir := PROBE_DIR
var report := {"status": "running", "checks": []}
var data: Node = null
var globe: Node3D = null
var ball: StaticBody3D = null
var spec: Dictionary = {}
var photo: Camera3D = null
var aim_cam: Camera3D = null
var pad: Node3D = null

func _ready() -> void:
	out_dir = ProjectSettings.globalize_path(OUT)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_write()
	for n_name in ["MushroomHand", "Subtitles"]:
		var n: Node = get_node_or_null("/root/%s" % n_name)
		if n != null:
			n.set_process(false)
			n.set_physics_process(false)
			_hide(n)
	_run()

func _hide(n: Node) -> void:
	if n is CanvasItem:
		(n as CanvasItem).visible = false
	elif n is CanvasLayer:
		(n as CanvasLayer).visible = false
	elif n is Node3D:
		(n as Node3D).visible = false
	for c in n.get_children():
		_hide(c)

func _run() -> void:
	var real_before := _fingerprints()
	var probe_abs := ProjectSettings.globalize_path(probe_dir)
	DirAccess.make_dir_recursive_absolute(probe_abs)
	for file_name in ["outbox.json", "outbox.json.tmp"]:
		if FileAccess.file_exists(probe_abs.path_join(file_name)):
			DirAccess.remove_absolute(probe_abs.path_join(file_name))
	for doc in DOCS:
		_put(probe_dir.path_join(doc + ".json"), FileAccess.get_file_as_string(REAL.path_join(doc + ".json")))
	# the copy's own globe board, its stickers and its threads
	var boards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(probe_dir.path_join("boards.json")))
	boards.boards.append({"id": BOARD, "title": "Probe globe", "w": 2.0 * H, "h": H, "paper": "#e6decc", "globe": true})
	_put(probe_dir.path_join("boards.json"), JSON.stringify(boards, " "))
	var placed: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(probe_dir.path_join("placements.json")))
	for id in SEEDS:
		var s: Array = SEEDS[id]
		placed.stickers.append({"id": id, "design": s[0], "host": {"kind": "board", "id": BOARD}, "at": [s[1], s[2], 0.0], "n": [0.0, 0.0, 1.0],
			"up": StickerData.up_for_turn(float(s[3])), "size": s[4], "z": 9000 + int(s[5]), "by": "probe", "t": STAMP, "state": s[6], "moves": 0})
	if not placed.get("threads") is Array:
		placed["threads"] = []
	placed.threads.append({"id": "pg-th-near", "a": "pg-mid", "b": "pg-turn", "word": "probe", "colour": "#b3121b", "by": "probe", "t": STAMP, "state": "tied"})
	placed.threads.append({"id": "pg-th-far", "a": "pg-pole", "b": "pg-seam", "word": "far", "colour": "#8e0c16", "by": "probe", "t": STAMP, "state": "tied"})
	_put(probe_dir.path_join("placements.json"), JSON.stringify(placed, " "))
	var pieces: Array = []
	for t in TAPE:
		var piece: Dictionary = (t as Dictionary).duplicate()
		piece["cut"] = 1
		piece["by"] = "probe"
		piece["t"] = STAMP
		if not piece.has("state"):
			piece["state"] = "on"
		pieces.append(piece)
	var walls_path := probe_dir.path_join("walls.json")
	_put(walls_path, JSON.stringify({"version": 1, "revision": 1, "applied": [], "walls": [
		{"id": "other", "title": "Another wall", "w": 2.4, "h": 1.6, "paint": "#e5d9c3", "pieces": [{"id": "o1", "tape": "blue", "at": [1, 1], "len": 0.3, "wid": 0.048, "turn": 0, "z": 1, "state": "on"}]},
		{"id": BOARD, "title": "Probe globe", "w": 2.0 * H, "h": H, "paint": "#e6decc", "pieces": pieces}]}, " "))
	data = StickerData.get_or_create(get_tree())
	data.configure({"data_dir": probe_dir, "outbox": probe_dir.path_join("outbox.json"), "post": false, "copy_dir": "", "by": "vr:probe"})
	spec = data.board_spec(BOARD)
	_room()
	globe = load("res://commons/artifacts/sticker_globe/sticker_globe.tscn").instantiate()
	globe.set_meta("config_board", BOARD)
	globe.set_meta("config_tape_file", walls_path)
	add_child(globe)
	# E's flat layer: the same board under a layer that does not say `globe`
	var flat_host := Node3D.new()
	flat_host.name = "FlatHost"
	flat_host.position = Vector3(30, 4, 0)
	add_child(flat_host)
	var flat := StickerLayer.new()
	flat.name = "StickerLayer"
	flat.host = {"kind": "board", "id": BOARD}
	flat_host.add_child(flat)
	# K's board that is no globe
	var not_globe: Node3D = load("res://commons/artifacts/sticker_globe/sticker_globe.tscn").instantiate()
	not_globe.set_meta("config_board", "visitors")
	not_globe.position = Vector3(-30, 0, 0)
	add_child(not_globe)
	await _frames(8)
	ball = globe.get("ball")
	var r := H / PI
	var layer: Node3D = globe.get("layer")
	var threads: Node3D = globe.get("threads")
	var tape: Node3D = globe.get("tape")

	# A - it stands
	var host: Dictionary = ball.get_meta("sticker_host", {}) if ball != null else {}
	var surf: Dictionary = ball.get_meta("sticker_surface", {}) if ball != null else {}
	_check("A the globe stands: radius h / PI, its lowest point `clear` over the floor, a board host with the sphere as its surface and the globe's mark",
		ball != null and absf(float(globe.get("radius")) - r) < 1e-6 and absf(ball.global_position.y - r - 0.3) < 1e-5 and str(host.get("kind", "")) == "board"
		and str(host.get("id", "")) == BOARD and str(surf.get("shape", "")) == "sphere" and absf(float(surf.get("r", 0.0)) - r) < 1e-6 and bool(ball.get_meta("sticker_globe", false)),
		{"radius": globe.get("radius"), "want": r, "centre_y": ball.global_position.y if ball != null else -1.0, "host": host, "surface": surf})
	if ball == null:
		_finish(real_before)
		return

	# B - the stickers, where the map puts them
	var where: Dictionary = layer.world_positions()
	var worst := 0.0
	var live := 0
	for id in SEEDS:
		var s: Array = SEEDS[id]
		if str(s[6]) != "on":
			continue
		live += 1
		var want: Vector3 = ball.global_transform * StickerData.v3(StickerData.globe_point(spec, float(s[1]), float(s[2]), StickerLayer.LIFT))
		worst = maxf(worst, (Vector3(where.get(id, Vector3.INF)) - want).length())
	_check("B every live sticker is drawn on the sphere where the map puts it (1 mm), the peeled one as residue",
		int(layer.get("drawn")) == live and int(layer.get("residue")) == 1 and worst < 0.001,
		{"drawn": layer.get("drawn"), "live": live, "residue": layer.get("residue"), "worst_m": worst})
	var off_most := 0.0
	var off_least := INF
	var curved := 0
	var mid_wide := 0.0
	for c in layer.get_children():
		var mi := c as MeshInstance3D
		if mi == null or not str(mi.name).begins_with("Curved"):
			continue
		curved += 1
		var arrays := mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for v in verts:
			off_most = maxf(off_most, v.length() - r)
			off_least = minf(off_least, v.length() - r)
		var ids: Array = mi.get_meta("ids", [])
		var at := ids.find("pg-mid")
		if at >= 0 and not str(mi.name).begins_with("CurvedResidue"):
			var range_of: Array = mi.get_meta("ranges")[at]
			var lo := INF
			var hi := -INF
			for i in range(int(range_of[0]), int(range_of[0]) + int(range_of[1])):
				lo = minf(lo, verts[i].x)     # the middle sticker faces +Z: its right is the sphere's +X
				hi = maxf(hi, verts[i].x)
			mid_wide = hi - lo
	var mid_box := StickerData.extent(data.design("card_point"), 0.2)
	_check("B2 the prints lie on the sphere: every vertex of every print between the residue's lift and the stack's top over r",
		curved >= 4 and off_least > StickerLayer.RESIDUE_LIFT - 0.0006 and off_most < StickerLayer.LIFT + StickerLayer.STACK_HEIGHT + 0.0006,
		{"curved_meshes": curved, "least_m": off_least, "most_m": off_most})
	_check("B3 a sticker keeps its true size on the sphere: the middle one's print is its drawn box wide (1 mm)",
		absf(mid_wide - mid_box.x) < 0.001, {"print_wide_m": mid_wide, "box_wide_m": mid_box.x})
	var lifts: Dictionary = layer.get("lifts")
	_check("B4 a later sticker lies over the earlier one it overlaps", float(lifts.get("pg-over", 0.0)) > float(lifts.get("pg-mid", 1.0)) and absf(float(lifts.get("pg-pole", 0.0)) - StickerLayer.LIFT) < 1e-9,
		{"mid": lifts.get("pg-mid"), "over": lifts.get("pg-over"), "pole": lifts.get("pg-pole")})

	# C - the threads over the sphere
	var strings := threads.get_node_or_null("Strings") as MeshInstance3D
	var th_least := INF
	var th_most := -INF
	if strings != null and strings.mesh.get_surface_count() > 0:
		for v in strings.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			th_least = minf(th_least, Vector3(v).length() - r)
			th_most = maxf(th_most, Vector3(v).length() - r)
	var drawn_ids: Array = threads.get("drawn_ids")
	var tags := threads.get_node_or_null("Tags")
	var tag_out := true
	if tags != null:
		for t in tags.get_children():
			tag_out = tag_out and (t as Node3D).position.length() > r + StickerLayer.LIFT
	var pin_mid := StickerData.pin_of({"at": [0.0, 0.0, 0.0], "n": [0.0, 0.0, 1.0], "up": [0.0, 1.0, 0.0], "size": 0.2}, data.design("card_point"))
	var head_want := StickerData.v3(StickerData.globe_point(spec, pin_mid[0], pin_mid[1], StickerLayer.LIFT + 0.0028 + 0.0005))
	var head_err := INF
	var pins := threads.get_node_or_null("Pins") as MultiMeshInstance3D
	if pins != null:
		for i in pins.multimesh.instance_count:
			head_err = minf(head_err, (pins.multimesh.get_instance_transform(i).origin - head_want).length())
	_check("C the threads run over the sphere: clear of a sticker lying there, within 1.2 cm of the paper, a pin where the contract's pin is (1 mm), a tag each outside the sphere",
		drawn_ids.size() == 2 and th_least > StickerLayer.LIFT - 0.0001 and th_most < 0.012 and head_err < 0.001 and tags != null and tags.get_child_count() == 2 and tag_out,
		{"drawn": drawn_ids, "least_m": th_least, "most_m": th_most, "pin_error_m": head_err, "tags": tags.get_child_count() if tags != null else 0})

	# D - the tape
	var strips := tape.get_node_or_null("Strips") as MeshInstance3D
	var t_ids: Array = strips.get_meta("ids", []) if strips != null else []
	var t_least := INF
	var t_most := -INF
	var wide_err := INF
	var long_err := INF
	if strips != null and strips.mesh.get_surface_count() > 0:
		var tv: PackedVector3Array = strips.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in tv:
			t_least = minf(t_least, v.length() - r)
			t_most = maxf(t_most, v.length() - r)
		# the blue piece: 0.5 x 0.048 m. Its grid is (nu + 1) columns by (nv + 1) rows; nv = 1 at this width
		var at := t_ids.find("t-blue")
		if at >= 0:
			var rg: Array = strips.get_meta("ranges")[at]
			var first := int(rg[0])
			var cols := int(rg[1]) / 2
			wide_err = absf(_arc(tv[first], tv[first + cols]) - 0.048)
			var along := 0.0
			for i in cols - 1:
				along += _arc(tv[first + i], tv[first + i + 1])
			# an edge of the strip runs 0.024 m off its great circle: shorter by cos(0.024 / r)
			long_err = absf(along - 0.5 * cos(0.024 / r)) / 0.5
	var upright := true
	var labelled := {}
	var words_node := tape.get_node_or_null("Words")
	if words_node != null:
		for l in words_node.get_children():
			var label := l as Label3D
			var north := Vector3.UP - label.position.normalized() * label.position.normalized().dot(Vector3.UP)
			labelled[str(label.get_meta("piece", ""))] = true
			if str(label.get_meta("piece", "")) in ["t-blue", "t-pink"]:
				upright = upright and label.transform.basis.y.normalized().dot(north.normalized()) > 0.95
	_check("D the tape: every piece that is on, in the wall's order (z, then its place), on the sphere (0.2 mm), true width (0.1 mm) and length (0.1 %), words upright, nothing of another wall or a peeled piece",
		t_ids == ["t-early", "t-blue", "t-yellow", "t-pink", "t-gaffer"] and t_least > 0.0009 - 0.0002 and t_most < 0.0009 + 0.0002 + 0.0002 and wide_err < 0.0001 and long_err < 0.001
		and upright and labelled.has("t-blue") and labelled.has("t-pink") and labelled.has("t-yellow") and not labelled.has("t-gone") and not labelled.has("t-early"),
		{"ids": t_ids, "least_m": t_least, "most_m": t_most, "width_error_m": wide_err, "length_error_share": long_err, "upright": upright, "labelled": labelled.keys(), "labels": tape.get("words")})

	# E - negative: the same board without `globe` is flat paper
	var flat_where: Dictionary = flat.world_positions()
	var flat_err: float = (Vector3(flat_where.get("pg-turn", Vector3.INF)) - (flat_host.global_transform * Vector3(1.0, 0.5, StickerLayer.LIFT))).length()
	var flat_curved := 0
	for c in flat.get_children():
		if str(c.name).begins_with("Curved"):
			flat_curved += 1
	_check("E negative: the same board under a layer that does not say globe is its flat paper (a record where it is stored, 1 mm; nothing printed on a curve)",
		flat_err < 0.001 and flat_curved == 0 and int(flat.get("drawn")) == live, {"error_m": flat_err, "curved": flat_curved, "drawn": flat.get("drawn")})

	await _shoot(Transform3D(Basis(), Vector3(2.2, 2.6, 7.2)).looking_at(ball.global_position), "whole.png")
	await _shoot(Transform3D(Basis(), ball.global_position + Vector3(0.5, 0.25, r + 1.5)).looking_at(ball.global_position + Vector3(0.45, 0.2, r)), "close.png")
	var tape_at: Vector3 = ball.global_transform * StickerData.v3(StickerData.globe_point(spec, 0.5, 0.4))
	await _shoot(Transform3D(Basis(), tape_at + tape_at.normalized() * 0.1 + (tape_at - ball.global_position).normalized() * 1.1).looking_at(tape_at), "tape.png")

	# F - the pad taps the sphere
	aim_cam = Camera3D.new()
	aim_cam.name = "AimCam"
	add_child(aim_cam)
	pad = load("res://commons/stickers/sticker_pad.tscn").instantiate()
	pad.apply_grid_config({"sheet": "marks", "sticker": "mark_heart", "size": "0.2"})
	pad.wear(aim_cam, 0.4, false)
	var refusals: Array = []
	pad.refused.connect(func(reason): refusals.append(reason))
	var spot := _aim_at(2.0, -1.0)
	await _ticks(0.1)
	var before := int(data.pending.size())
	var drawn_before := int(layer.get("drawn"))
	pad.fire_worn()
	await get_tree().physics_frame
	pad.release_worn()
	await _frames(4)
	var op: Dictionary = data.pending[-1].op if not data.pending.is_empty() else {}
	var st: Dictionary = op.get("sticker", {})
	var chart_want: Array = StickerData.globe_chart(spec, ball.global_transform.affine_inverse() * spot)
	var new_at: Vector3 = Vector3(layer.world_positions().get(str(st.get("id", "")), Vector3.INF))
	_check("F a TAP on the sphere: one add op, on the PAPER (n = +Z, at.z = 0, at = the map's point under the hit, as globe_chart rounds it), drawn at the hit (1 cm)",
		data.pending.size() == before + 1 and str(op.get("op", "")) == "add" and str(st.get("host", {}).get("id", "")) == BOARD and StickerData.a3(st.get("n")) == [0.0, 0.0, 1.0]
		and float(st.at[0]) == float(chart_want[0]) and float(st.at[1]) == float(chart_want[1]) and float(st.at[2]) == 0.0 and int(layer.get("drawn")) == drawn_before + 1
		and (new_at - spot).length() < 0.01 and absf(float(st.at[0]) - 2.0) < 0.002 and absf(float(st.at[1]) + 1.0) < 0.002,
		{"op": op, "chart_want": chart_want, "error_m": (new_at - spot).length(), "refusals": refusals})
	await _shoot(Transform3D(Basis(), spot + (spot - ball.global_position).normalized() * 1.4 + Vector3(0.3, 0.2, 0)).looking_at(spot), "pad.png")

	# G - a drag from a sticker to another ties them
	_aim_at(0.0, 0.0)
	await _ticks(0.1)
	var ties_before: int = (threads.get("drawn_ids") as Array).size()
	pad.fire_worn()
	await get_tree().physics_frame
	_aim_at(0.6, -0.5, 0.0, 0.0)       # the aim turned to the other sticker, from where it stands over the first
	await _ticks(0.1)
	pad.release_worn()
	await _frames(4)
	var tie_op: Dictionary = data.pending[-1].op if not data.pending.is_empty() else {}
	_check("G a DRAG from a sticker to another ties them: a tie op between the two, the thread drawn over the sphere",
		str(tie_op.get("op", "")) == "tie" and (threads.get("drawn_ids") as Array).size() == ties_before + 1, {"op": tie_op, "drawn": threads.get("drawn_ids"), "refusals": refusals})

	# H - a hold on a sticker peels it
	_aim_at(1.0, 0.5)
	await _ticks(0.1)
	var residue_before := int(layer.get("residue"))
	pad.fire_worn()
	await _ticks(0.45)
	pad.release_worn()
	await _frames(4)
	_check("H a HOLD on a sticker peels it: drawn as residue", str(data.sticker("pg-turn").get("state", "")) == "peeled" and int(layer.get("residue")) == residue_before + 1,
		{"state": data.sticker("pg-turn").get("state"), "residue": layer.get("residue"), "refusals": refusals})

	# I - a hold on bare paper takes hold of the globe
	var held := _aim_at(3.0, 1.0)
	await _ticks(0.1)
	var pending_before := int(data.pending.size())
	pad.fire_worn()
	await _ticks(0.45)
	var taken: bool = pad.get("_turning") != null
	aim_cam.global_transform = aim_cam.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(15.0)), Vector3.ZERO)
	await _ticks(0.15)
	var now_at: Vector3 = ball.global_transform * StickerData.v3(StickerData.globe_point(spec, 3.0, 1.0))
	var ray_o := aim_cam.global_position
	var ray_d := -aim_cam.global_basis.z.normalized()
	var off_ray := ((now_at - ray_o) - ray_d * (now_at - ray_o).dot(ray_d)).length()
	var moved := (now_at - held).length()
	# I2: the aim taken right off the sphere while holding
	aim_cam.global_transform = aim_cam.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(80.0)), Vector3.ZERO)
	await _ticks(0.15)
	var det := ball.basis.determinant()
	var square := ball.basis.x.length() + ball.basis.y.length() + ball.basis.z.length()
	pad.release_worn()
	await _ticks(0.1)
	var turned_basis := ball.basis
	_check("I a HOLD on bare paper takes hold of the globe: the point held follows the aim (2 mm off its ray after a 15 degree turn, having moved); no op is made",
		taken and off_ray < 0.002 and moved > 0.2 and data.pending.size() == pending_before and pad.get("_turning") == null,
		{"taken": taken, "off_ray_m": off_ray, "moved_m": moved, "pending": data.pending.size(), "refusals": refusals})
	_check("I2 the aim taken off the sphere while holding leaves the ball a proper rotation, and letting go leaves it turned",
		absf(det - 1.0) < 1e-4 and absf(square - 3.0) < 1e-4 and not turned_basis.is_equal_approx(Basis.IDENTITY) and ball.basis.is_equal_approx(turned_basis), {"determinant": det, "axes": square})
	# a tap after the turn: where it is aimed, and the paper's point there
	var spot2 := _aim_at(-3.0, -0.5)
	await _ticks(0.1)
	pad.fire_worn()
	await get_tree().physics_frame
	pad.release_worn()
	await _frames(4)
	var op2: Dictionary = data.pending[-1].op if not data.pending.is_empty() else {}
	var st2: Dictionary = op2.get("sticker", {})
	var at2: Vector3 = Vector3(layer.world_positions().get(str(st2.get("id", "")), Vector3.INF))
	_check("I3 a tap on the turned globe lands where it is aimed (1 cm) and its op is the paper's point there (2 mm)",
		str(op2.get("op", "")) == "add" and (at2 - spot2).length() < 0.01 and absf(float(st2.get("at", [9, 9, 9])[0]) + 3.0) < 0.002 and absf(float(st2.get("at", [9, 9, 9])[1]) + 0.5) < 0.002,
		{"op": op2, "error_m": (at2 - spot2).length()})
	var see := spot2 + (spot2 - ball.global_position).normalized() * 3.2
	await _shoot(Transform3D(Basis(), see).looking_at(spot2), "turned.png")

	# J - the pen does not write on the globe
	pad.put_away()
	var pen: Node3D = load("res://commons/stickers/sticker_pen.tscn").instantiate()
	pen.wear(aim_cam, 1.0, false)
	var pen_refusals: Array = []
	pen.refused.connect(func(reason): pen_refusals.append(reason))
	_aim_at(-3.4, -0.2)
	await _ticks(0.1)
	var pen_before := int(data.pending.size())
	pen.fire_worn()
	await _ticks(0.2)
	pen.release_worn()
	await _frames(3)
	_check("J the pen does not write on the globe: refused, no op", data.pending.size() == pen_before and pen_refusals.size() >= 1 and str(pen_refusals[0]).contains("GLOBE"),
		{"pending": data.pending.size(), "before": pen_before, "refusals": pen_refusals})
	pen.put_away()

	# K - negative: a board that is no globe
	_check("K negative: a board that is not a globe is not bent round (a notice, no sphere)",
		not_globe.get("ball") == null and str(not_globe.get("notice")) != "" and not_globe.get_node_or_null("Globe") == null, {"notice": not_globe.get("notice")})
	_finish(real_before)

## Aim the test camera at the point [x, y] of the paper, from `dist` out along the sphere's normal there - or, with
## from_x / from_y, from over ANOTHER point of the paper (the aim turned, the eye where it was). Returns the point aimed at.
func _aim_at(x: float, y: float, from_x := INF, from_y := INF, dist := 1.2) -> Vector3:
	var p: Vector3 = ball.global_transform * StickerData.v3(StickerData.globe_point(spec, x, y))
	var over := p
	if from_x != INF:
		over = ball.global_transform * StickerData.v3(StickerData.globe_point(spec, from_x, from_y))
	var out := (over - ball.global_position).normalized()
	var eye := over + out * dist
	var up := Vector3.UP if absf((p - eye).normalized().y) < 0.95 else Vector3.FORWARD
	aim_cam.global_transform = Transform3D(Basis(), eye).looking_at(p, up)
	return p

## The length of the arc of the sphere between two points over it (both at one height).
static func _arc(a: Vector3, b: Vector3) -> float:
	return a.angle_to(b) * (a.length() + b.length()) / 2.0

func _room() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2a2c33")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("e2ddd4")
	e.ambient_light_energy = 0.55
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 22, 0)
	sun.light_energy = 0.7
	add_child(sun)
	var ground := StaticBody3D.new()
	ground.name = "PlainFloor"
	add_child(ground)
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(16, 0.1, 16)
	gs.shape = gb
	gs.position = Vector3(0, -0.05, 0)
	ground.add_child(gs)
	var gm := MeshInstance3D.new()
	var gbm := BoxMesh.new()
	gbm.size = gb.size
	gm.mesh = gbm
	gm.position = gs.position
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color("8f8a84")
	gm.material_override = gmat
	ground.add_child(gm)
	# a person, for the pictures' scale: 1.7 m, beside the globe
	var person := MeshInstance3D.new()
	person.name = "Person"
	var cap := CapsuleMesh.new()
	cap.radius = 0.22
	cap.height = 1.7
	person.mesh = cap
	person.position = Vector3(2.6, 0.85, 0.6)
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("3d4656")
	person.material_override = pm
	add_child(person)
	photo = Camera3D.new()
	photo.name = "PhotoCam"
	photo.fov = 50
	add_child(photo)

func _finish(real_before: Dictionary) -> void:
	var flushed: bool = data.flush()
	var real_after := _fingerprints()
	_check("G0 negative: posting is off (no POST attempted, flush refuses) and the real sticker files, the real tape wall and the real outbox are untouched",
		int(data.posts_attempted) == 0 and not flushed and real_after == real_before, {"posts_attempted": data.posts_attempted, "flush": flushed, "same": real_after == real_before})
	var passed := 0
	for ch in report.checks:
		if ch.ok:
			passed += 1
	report.status = "done"
	report.passed = passed
	report.of = report.checks.size()
	_write()
	print("[probe_sticker_globe] %d/%d" % [passed, report.checks.size()])
	get_tree().quit(0 if passed == report.checks.size() else 1)

func _shoot(at: Transform3D, file: String) -> void:
	photo.global_transform = at
	photo.current = true
	for i in 3:
		await get_tree().physics_frame
	await _frames(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(file))

func _fingerprints() -> Dictionary:
	var out := {}
	for doc in DOCS:
		var p := REAL.path_join(doc + ".json")
		out[doc] = FileAccess.get_file_as_string(p).md5_text() if FileAccess.file_exists(p) else "absent"
	out["walls"] = FileAccess.get_file_as_string(REAL_WALLS).md5_text() if FileAccess.file_exists(REAL_WALLS) else "absent"
	var real_outbox := "user://stickers/outbox.json"
	out["outbox"] = FileAccess.get_file_as_string(real_outbox).md5_text() if FileAccess.file_exists(real_outbox) else "absent"
	return out

func _put(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _ticks(seconds: float) -> void:
	for i in int(ceil(seconds * Engine.physics_ticks_per_second)):
		await get_tree().physics_frame

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _check(what: String, ok: bool, numbers: Dictionary) -> void:
	report.checks.append({"what": what, "ok": ok, "numbers": numbers})
	print("[probe_sticker_globe] %s  %s" % ["ok  " if ok else "FAIL", what])
	_write()

func _write() -> void:
	var f := FileAccess.open(out_dir.path_join("probe_result.json"), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "  ") + "\n")
		f.close()
