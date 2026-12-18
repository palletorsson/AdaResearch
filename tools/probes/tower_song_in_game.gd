extends SceneTree
## THE TOWER'S SONG INSIDE THE TOWER (2026-12-18)
## Starts the real game on a floor and asks of the song (commons/audio/tower_song): is it there, does it play the
## floor she stands on, does it hold the other music down while it sounds, does it go quiet when the listening
## desk asks, does it follow her to the next floor on a bar line, and do its kicks still fall on their steps
## while the game is at work. The song's bus is shut for the run, so nothing comes out of the speakers; the
## recording is taken before that fader.
##
##   python tools/run_floor_probe.py <Map> tower_song_in_game.gd result.json <folder> [--tower-song | --no-tower-song]
##   python tools/measure_tower_song.py ada_run/improve/<folder>          (timing and level of what was recorded)
##
## With --no-tower-song the probe must find no song: that is the check that the switch works.
const STEP := 0.15625

var game: Node3D
var folder := ""
var rate := 48000.0
var tap := AudioEffectCapture.new()
var frames := PackedVector2Array()
var checks: Array = []


func _initialize() -> void:
	run.call_deferred()


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _check(what: String, ok: bool, more: Dictionary = {}) -> void:
	var row := {"check": what, "ok": ok}
	row.merge(more)
	checks.append(row)


func _wait(seconds: float) -> void:
	var until := _now() + seconds
	while _now() < until:
		await process_frame
		var n := tap.get_frames_available()
		if n > 0:
			frames.append_array(tap.get_buffer(n))


func _wait_for(song: Node, test: Callable, longest: float) -> bool:
	var until := _now() + longest
	while _now() < until:
		if test.call(song.call("get_telemetry")):
			return true
		await _wait(0.05)
	return false


func run() -> void:
	var off := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="): folder = arg.trim_prefix("--out=")
		if arg == "--no-tower-song": off = true
	DirAccess.make_dir_recursive_absolute(folder)
	AudioServer.set_bus_mute(0, true) # nothing of this run comes out of the speakers; the recording is taken before
	load("res://commons/void/room_source.gd").use_main_tower = true
	game = load("res://commons/void/void.tscn").instantiate()
	root.add_child(game); current_scene = game
	game.body.scripted_input = true; game.body.set_process_unhandled_input(false)
	game.scene_loaded(); game.scene_visible()
	var floor: int = game.checkpoint
	var song: Node = game.get_node_or_null("TowerSong")
	if off:
		_check("with --no-tower-song there is no song in the game", song == null)
		for i in 120: await physics_frame
		_check("and no bus of the song", AudioServer.get_bus_index("TowerSong") < 0)
		_finish(floor, {})
		return
	_check("the game carries the song", song != null and bool(song.get("ready_to_play")), {"driver": AudioServer.get_driver_name()})
	if song == null or not bool(song.get("ready_to_play")):
		_finish(floor, {})
		return
	song.call("set_level_db", -80.0)
	rate = AudioServer.get_mix_rate()
	tap.buffer_length = 3.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("TowerSong"), tap)
	_check("it sends its sound to the tower's music fader", AudioServer.get_bus_send(AudioServer.get_bus_index("TowerSong")) == &"VoidMusic",
		{"send": str(AudioServer.get_bus_send(AudioServer.get_bus_index("TowerSong"))), "fader_db": AudioServer.get_bus_volume_db(maxi(AudioServer.get_bus_index("VoidMusic"), 0))})
	for i in 300: await physics_frame # the floor comes up
	tap.clear_buffer()
	frames.clear()
	var tap_began := _now()
	var sounding := await _wait_for(song, func(t): return bool(t["sounding"]) and int(t["floor"]) == floor and float(t["gate"]) > 0.9, 12.0)
	var tel: Dictionary = song.call("get_telemetry")
	_check("it plays the floor she stands on", sounding, {"floor": floor, "song_floor": tel["floor"], "gate": snappedf(float(tel["gate"]), 0.01), "quiet": tel["quiet"]})
	var garden: Node = root.get_node_or_null("SoundBank/SignalGardenMix")
	_check("the garden's bed is held down while the song sounds", garden != null and bool(garden.get("patch_monitor")), {"garden": garden != null})

	# ---- eight bars on this floor, recorded
	var origin: float = float(tel["origin"])
	var bar_now := int(floor((_now() - origin) / (STEP * 16.0)))
	var start := origin + (bar_now + 1) * STEP * 16.0
	var end := start + 8 * STEP * 16.0
	await _wait(end - _now() + 0.3)
	var takes := [{"floor": floor, "kind": "stay", "bars": 8, "start": start, "end": end}]

	# ---- the listening desk asks for quiet, and gives it back
	var scape: Object = game.get("soundscape")
	var had: bool = bool(scape.get("patch_monitor"))
	scape.set("patch_monitor", true)
	var hushed := await _wait_for(song, func(t): return float(t["gate"]) < 0.02, 4.0)
	_check("it goes quiet when the listening desk asks", hushed, {"gate": snappedf(float(song.call("get_telemetry")["gate"]), 0.01)})
	scape.set("patch_monitor", had)
	var back := await _wait_for(song, func(t): return bool(t["sounding"]) and float(t["gate"]) > 0.9, 8.0)
	_check("and comes back on a bar line when the desk lets go", back, {"gate": snappedf(float(song.call("get_telemetry")["gate"]), 0.01)})

	# ---- she goes down one floor
	var levels: Array = game.building.spec.levels
	if floor + 1 < levels.size():
		var down: float = float(levels[floor + 1]) - float(levels[floor])
		game.body.global_position.y += down
		game.body.velocity = Vector3.ZERO
		var asked := _now()
		var followed := await _wait_for(song, func(t): return int(t["floor"]) == floor + 1, 14.0)
		tel = song.call("get_telemetry")
		var on_line := absf(fmod(float(tel["floor_bar"]), 1.0)) < 0.001
		_check("it follows her one floor down, on a bar line", followed and on_line, {"song_floor": tel["floor"], "took_s": snappedf(_now() - asked, 0.1), "bar": tel["floor_bar"], "tower_focus": game.floor_stream.focus})
		if followed:
			origin = float(tel["origin"])
			start = origin + float(tel["floor_bar"]) * STEP * 16.0
			end = start + 4 * STEP * 16.0
			await _wait(end - _now() + 0.3)
			takes.append({"floor": floor + 1, "kind": "fall", "bars": 4, "start": start, "end": end})
	tel = song.call("get_telemetry")
	_check("no note was left out as too late and none was refused", int(tel["dropped"]) == 0 and int(tel["refused"]) == 0,
		{"started": tel["started"], "dropped": tel["dropped"], "refused": tel["refused"], "thread_away_ms": snappedf(float(tel["pump_gap_max"]) * 1000.0, 0.1)})
	_save_wav(folder.path_join("session.wav"), frames)
	var session := {"rate": rate, "tap_began": tap_began, "takes": takes, "kicks": tel["kicks"], "origin": tel["origin"], "threaded": tel["threaded"],
		"driver": AudioServer.get_driver_name(), "muted": true, "discarded": tap.get_discarded_frames(), "frame_longest": 0.0, "wall": _now() - tap_began,
		"telemetry": {"started": tel["started"], "dropped": tel["dropped"], "refused": tel["refused"], "late_max": tel["late_max"], "pump_gap_max": tel["pump_gap_max"],
			"mix_low": tel["mix_low"], "mix_high": tel["mix_high"], "clock_log": tel["clock_log"]}}
	var f := FileAccess.open(folder.path_join("session.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(session))
	f.close()
	_finish(floor, {"recorded_s": snappedf(frames.size() / rate, 0.1)})


func _finish(floor: int, more: Dictionary) -> void:
	var passed := true
	for c in checks:
		passed = passed and bool(c["ok"])
	var result := {"passed": passed, "floor": floor, "checks": checks}
	result.merge(more)
	var f := FileAccess.open(folder.path_join("result.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(result, " "))
	f.close()
	quit(0 if passed else 1)


func _save_wav(path: String, stereo: PackedVector2Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(stereo.size() * 4)
	for i in stereo.size():
		bytes.encode_s16(i * 4, clampi(roundi(stereo[i].x * 32767.0), -32768, 32767))
		bytes.encode_s16(i * 4 + 2, clampi(roundi(stereo[i].y * 32767.0), -32768, 32767))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + bytes.size())
	f.store_buffer("WAVEfmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(2)
	f.store_32(int(rate))
	f.store_32(int(rate) * 4)
	f.store_16(4)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(bytes.size())
	f.store_buffer(bytes)
	f.close()
