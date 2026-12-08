extends SceneTree
## STICKERS, A GLOBE BOARD (2026-12-07): the game's clean_board against the contract's cleanBoard on a globe.
## A globe is a board whose paper wraps a sphere (ada_encyclopedia/src/lib/stickers.ts, see Board): `globe: true`, flat,
## twice as wide as high. The game does not draw the sphere yet, but it must read the board the way the contract does,
## so that a record it cleans and writes back is still a globe. This writes what clean_board makes of the same raw
## records the contract's test uses (ada_encyclopedia/tests/stickers/globe.test.ts), for a diff against cleanBoard:
##
##   godot --headless --path . --xr-mode off --script res://tools/probes/stickers_globe_clean.gd -- --out=<file.json>
##
## The raw records are in RAW below, in order; the other half is one line of tsx over the same list.
const StickerData := preload("res://commons/stickers/sticker_data.gd")

const RAW := [
	{"id": "globe", "title": "The research", "w": 12, "h": 6, "globe": true},
	{"id": "odd", "w": 3, "h": 2, "globe": true, "depth": 1, "hang": true},
	{"id": "big", "w": 40, "h": 20, "globe": true},
	{"id": "wall", "w": 1, "h": 1, "stock": "cardboard", "globe": true},
	{"id": "word", "w": 2, "h": 1, "globe": "yes"},
	{"id": "plain", "w": 2, "h": 1},
	{"id": "deep", "w": 2, "h": 1, "depth": 0.3, "hang": true},
]


func _initialize() -> void:
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_path = a.substr(6)
	var cleaned: Array = []
	for raw in RAW:
		cleaned.append(StickerData.clean_board(raw))
	var text := JSON.stringify(cleaned)
	print("GLOBE_CLEAN " + text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0)
