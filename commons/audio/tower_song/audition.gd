extends SceneTree
## HEAR THE TOWER'S SONG WITHOUT THE TOWER (2026-12-18)
## A small window that plays the song as the game plays it, through the same player and the same sound files,
## at the level the tower's music fader gives it. It shows which floor is sounding.
##
##   <godot> --path . --xr-mode off --resolution 760x300 --script res://commons/audio/tower_song/audition.gd
##   after a `--`:  --floor=<n> (start there, default 0)   --quit-after=<seconds>
##
##   down / up            one floor down / up (the song changes on the next bar line)
##   page down / page up  ten floors
##   + / -                louder / quieter, 2 dB a press
##   K                    the other kit of voices: sampled instruments / the baked synthesizer
##   space                quiet / sounding
##   escape               close
const Player := preload("res://commons/audio/tower_song/tower_song_player.gd")
const NAMES := ["C", "Db", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
const KEYS := [KEY_K, KEY_DOWN, KEY_UP, KEY_PAGEDOWN, KEY_PAGEUP, KEY_SPACE, KEY_ESCAPE, KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]

var player: Node
var floors: Array = []
var floor := 0
var level := 0.0
var sounding := true
var kit := ""
var label: Label
var held := {}
var quit_after := 0.0
var began := 0.0
var said := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--floor="):
			floor = int(a.trim_prefix("--floor="))
		elif a.begins_with("--quit-after="):
			quit_after = float(a.trim_prefix("--quit-after="))
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://commons/audio/tower_song/tower_song_floors.json"))
	if data is Dictionary:
		floors = data.get("floors", [])
	_open.call_deferred()


func _open() -> void:
	began = Time.get_ticks_msec() / 1000.0
	root.title = "The tower's song"
	var back := ColorRect.new()
	back.color = Color(0.06, 0.06, 0.07)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	label = Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.offset_left = 28
	label.offset_top = 22
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color(0.92, 0.92, 0.9))
	root.add_child(label)
	var holder := Node.new()
	holder.name = "Audition"
	root.add_child(holder)
	player = Player.attach(holder)
	if player == null or not bool(player.get("ready_to_play")):
		label.text = "The song did not start.\nIt needs a window and a sound driver, and the files in commons/audio/tower_song/samples."
		print("AUDITION no song")
		return
	floor = clampi(floor, 0, maxi(floors.size() - 1, 0))
	player.call("set_floor", floor)
	kit = str(player.get("kit"))
	if kit == "" and FileAccess.file_exists("res://commons/audio/tower_song/kits/sampled/index.json"):
		_take_kit("sampled")


func _take_kit(name: String) -> void:
	player.call("set_kit", name)
	kit = str(player.get("kit"))
	print("AUDITION kit ", "baked" if kit == "" else kit)


func _process(_delta: float) -> bool:
	if player == null:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if quit_after > 0.0 and now - began > quit_after:
		return true
	for key: int in KEYS:
		var down := Input.is_key_pressed(key)
		if down and not held.get(key, false):
			if _press(key):
				return true
		held[key] = down
	if now - said < 0.25:
		return false
	said = now
	var t: Dictionary = player.call("get_telemetry")
	var on: int = int(t["floor"])
	var row: Dictionary = floors[on] if on >= 0 and on < floors.size() else {}
	var lines := PackedStringArray()
	lines.append("Floor %d   %s" % [on, str(row.get("title", ""))])
	lines.append(str(row.get("chapter", "")))
	lines.append("key of %s      bar %d on this floor" % [NAMES[int(row.get("key", 0)) % 12], int(t["bar"]) - int(t["floor_bar"]) + 1])
	if floor != on:
		lines.append("going to floor %d on the next bar line" % floor)
	else:
		lines.append("")
	lines.append("")
	lines.append("%s      level: as in the game %s" % ["sounding" if sounding else "quiet", "" if is_zero_approx(level) else "%+d dB" % int(level)])
	lines.append("voices: %s      (K changes them)" % ("the baked synthesizer" if kit == "" else "sampled instruments"))
	lines.append("down / up: one floor      page down / page up: ten      + / -: level      space: quiet      escape: close")
	label.text = "\n".join(lines)
	if int(now * 4.0) % 8 == 0:
		print("AUDITION floor ", on, " asked ", floor, " sounding ", t["sounding"], " gate ", snappedf(float(t["gate"]), 0.01), " notes ", t["started"], " late ", t["dropped"])
	return false


func _press(key: int) -> bool:
	match key:
		KEY_ESCAPE:
			return true
		KEY_K:
			_take_kit("sampled" if kit == "" else "")
		KEY_DOWN:
			floor += 1
		KEY_UP:
			floor -= 1
		KEY_PAGEDOWN:
			floor += 10
		KEY_PAGEUP:
			floor -= 10
		KEY_SPACE:
			sounding = not sounding
			player.call("set_enabled", sounding)
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			level = minf(level + 2.0, 16.0)
			player.call("set_level_db", level)
		KEY_MINUS, KEY_KP_SUBTRACT:
			level = maxf(level - 2.0, -30.0)
			player.call("set_level_db", level)
	floor = clampi(floor, 0, maxi(floors.size() - 1, 0))
	player.call("set_floor", floor)
	return false
