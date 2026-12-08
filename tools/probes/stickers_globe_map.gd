extends SceneTree
## A GLOBE'S MAP in the game against the contract (2026-12-07): StickerData.globe_axes / globe_point / globe_pose /
## globe_chart / globe_arc and the tape's wall_to_chart / tape_frame / tape_point (commons/stickers/sticker_data.gd), on
## the cases tools/probes/stickers_globe_parity.py writes, for a comparison number for number with
## ada_encyclopedia/src/lib/stickers.ts and globe-tape.ts (tools/probes/stickers_globe_map_runner.ts writes the same
## structure from the same cases). Also the tape drawer's copy of the rolls (sticker_globe_tape.gd TAPES).
##
##   godot --headless --path . --xr-mode off --script res://tools/probes/stickers_globe_map.gd -- --cases=<file> --out=<file>
const StickerData := preload("res://commons/stickers/sticker_data.gd")
const GlobeTape := preload("res://commons/artifacts/sticker_globe/sticker_globe_tape.gd")


func _initialize() -> void:
	var cases_path := ""
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cases="):
			cases_path = a.substr(8)
		elif a.begins_with("--out="):
			out_path = a.substr(6)
	var cases: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(cases_path))
	var out := {"axes": [], "point": [], "pose": [], "chart": [], "chart_back": [], "arc": [], "tape": [], "radius": [], "is_globe": []}
	for b in cases.boards:
		var axes: Array = []
		var point: Array = []
		var pose: Array = []
		var back: Array = []
		for p in cases.points:
			var a := StickerData.globe_axes(b, float(p[0]), float(p[1]))
			axes.append([a.east, a.north, a.out])
			point.append(StickerData.globe_point(b, float(p[0]), float(p[1]), 0.004))
			var per_up: Array = []
			for ui in (cases.ups as Array).size():
				var g := StickerData.globe_pose(b, [p[0], p[1], 0.01 * ui], cases.ups[ui])
				per_up.append([g.at, g.n, g.up])
			pose.append(per_up)
			back.append(StickerData.globe_chart(b, StickerData.globe_point(b, float(p[0]), float(p[1]), 0.3)))
		var chart: Array = []
		for s in cases.sphere:
			chart.append(StickerData.globe_chart(b, s))
		var arcs: Array = []
		for k in cases.pairs:
			arcs.append(StickerData.globe_arc(b, k[0], k[1], 0.004, 8))
		var tape: Array = []
		for w in cases.walls:
			var per_wall: Array = []
			for c in cases.pieces:
				var f := StickerData.tape_frame(b, w, c.at, float(c.turn))
				var pts: Array = []
				for uv in cases.uv:
					pts.append(StickerData.tape_point(b, f, float(uv[0]), float(uv[1]), float(uv[2])))
				per_wall.append({"chart": StickerData.wall_to_chart(w, c.at), "frame": [f.c, f.t, f.s], "pts": pts})
			tape.append(per_wall)
		out.axes.append(axes)
		out.point.append(point)
		out.pose.append(pose)
		out.chart.append(chart)
		out.chart_back.append(back)
		out.arc.append(arcs)
		out.tape.append(tape)
		out.radius.append(StickerData.globe_radius(b))
	for raw in cases.flags:
		out.is_globe.append(StickerData.is_globe(raw))
	var rolls := {}
	for id in GlobeTape.TAPES:
		rolls[id] = [str(GlobeTape.TAPES[id][0]).to_lower(), float(GlobeTape.TAPES[id][1])]
	out["tapes"] = rolls
	out["cap_share"] = GlobeTape.CAP_SHARE
	out["ink"] = GlobeTape.INK
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "", false, true))
	f.close()
	print("GLOBE_MAP written ", out_path)
	quit(0)
