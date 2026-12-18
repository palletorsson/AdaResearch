extends SceneTree
## Records the tower song from the game's own player, for a session that cannot hear: the recording is measured
## afterwards with tools/measure_tower_song.py. The game is not loaded; the player is given its floors by hand.
##
##   <godot> --headless --path . --xr-mode off --script res://tools/probes/tower_song_listen.gd -- \
##       --tower-song --out=<folder> --floors=0,40,100 --bars=4
##   --descend=98,3              then fall from floor 98 three floors down, one floor every two bars
##   --pump                      then measure how far the music steps back under a kick
##   --tower-song-main-thread    the timing on the game's thread and not on the song's own
##   --mute                      shut the song's bus, for a run on the real sound driver (see below)
## Headless gives the Dummy audio driver: nothing comes out of the speakers. But that driver works in blocks of
## 93 ms, so it says nothing true about timing. For timing, add `--audio-driver WASAPI` before `--script` and
## `--mute` after `--`: the real driver runs, the recording is taken before the bus's fader, and the fader is shut.
## The level written down is the level before the song's own trim (LEVEL_DB) and before the tower's music fader.

const Player := preload("res://commons/audio/tower_song/tower_song_player.gd")
const STEP := 0.15625

var out := "res://ada_run/improve/tower_song_listen"
var floors: Array[int] = [0, 20, 40, 100, 160, 210, 213]
var bars := 4
var descend_from := -1
var descend_count := 0
var want_pump := false
var mute := false

var player: Node
var tap := AudioEffectCapture.new()
var duck_tap := AudioEffectCapture.new()
var rate := 44100.0
var frames := PackedVector2Array()
var duck_frames := PackedVector2Array()
var tap_began := 0.0
var duck_began := -1.0
var takes: Array = []
var plan: Array = [] # [floor, bars] in order
var at := -1
var phase := "boot"
var until := 0.0
var take := {}
var pump_steps: Array = []
var pump_log: Array = []
var tone: AudioStreamPlayer
var hit: AudioStreamPlayer
var frame_longest := 0.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--floors="):
			floors.clear()
			for f in a.trim_prefix("--floors=").split(",", false):
				floors.append(int(f))
		elif a.begins_with("--bars="):
			bars = int(a.trim_prefix("--bars="))
		elif a.begins_with("--descend="):
			var parts := a.trim_prefix("--descend=").split(",")
			descend_from = int(parts[0])
			descend_count = int(parts[1]) if parts.size() > 1 else 3
		elif a == "--pump":
			want_pump = true
		elif a == "--mute":
			mute = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	Engine.max_fps = 72 # a headset's pace, so that the game's thread is no faster here than there
	for f in floors:
		plan.append([f, bars, "stay"])
	for i in descend_count + 1:
		if descend_from >= 0:
			plan.append([descend_from + i, 2, "fall"])
	rate = AudioServer.get_mix_rate()


func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0


func _process(delta: float) -> bool:
	frame_longest = maxf(frame_longest, delta)
	if phase == "boot":
		var holder := Node.new()
		holder.name = "TowerSongProbe"
		root.add_child(holder)
		player = Player.attach(holder)
		if player == null or not player.get("ready_to_play"):
			_finish({"error": "the player did not start (is --tower-song given, are the voices baked?)"})
			return true
		if mute:
			player.call("set_level_db", -80.0)
		tap.buffer_length = 3.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index("TowerSong"), tap)
		duck_tap.buffer_length = 3.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index("TowerSongDuck"), duck_tap)
		tap.clear_buffer()
		tap_began = _now()
		phase = "next"
		return false

	var ready := tap.get_frames_available()
	if ready > 0:
		frames.append_array(tap.get_buffer(ready))
	ready = duck_tap.get_frames_available()
	if ready > 0:
		if phase == "pump":
			duck_frames.append_array(duck_tap.get_buffer(ready))
		else:
			duck_tap.clear_buffer()

	var tel: Dictionary = player.call("get_telemetry")
	var now := _now()
	match phase:
		"next":
			at += 1
			if at >= plan.size():
				if want_pump:
					_start_pump()
				else:
					_finish({})
					return true
			else:
				player.call("set_floor", plan[at][0])
				phase = "arrive"
				until = now + 6.0
		"arrive":
			if int(tel["floor"]) == int(plan[at][0]):
				var start: float = float(tel["origin"]) + int(tel["floor_bar"]) * 16 * STEP
				take = {"floor": plan[at][0], "kind": plan[at][2], "bars": plan[at][1], "start": start, "bar": tel["floor_bar"]}
				until = start + int(plan[at][1]) * 16 * STEP + (0.35 if plan[at][2] == "stay" else 0.0)
				phase = "record"
				# a fall is asked for while this floor still plays, so that its last half bar leans over
				if plan[at][2] == "fall" and at + 1 < plan.size() and plan[at + 1][2] == "fall":
					take["asks_next_at"] = start + (int(plan[at][1]) * 16 - 20) * STEP
			elif now > until:
				_finish({"error": "floor %d never took hold" % plan[at][0]})
				return true
		"record":
			if take.has("asks_next_at") and now >= float(take["asks_next_at"]):
				player.call("set_floor", plan[at + 1][0])
				take.erase("asks_next_at")
				take["asked_next"] = true
			if now >= until:
				take["end"] = until
				take["telemetry"] = {"started": tel["started"], "dropped": tel["dropped"], "refused": tel["refused"], "late_max": tel["late_max"]}
				takes.append(take)
				if take.get("asked_next", false): # the next floor is already on its way
					at += 1
					phase = "arrive"
					until = now + 6.0
				else:
					phase = "next"
		"pump":
			if _pump(now):
				_finish({})
				return true
	return false


# ---- how far the music steps back under a kick: a steady tone where the bass goes, one kick, three depths
func _start_pump() -> void:
	player.set_process(false) # the song no longer sets the pump; this does
	player.call("set_enabled", false)
	var sine := AudioStreamWAV.new()
	var data := PackedByteArray()
	data.resize(4410 * 2)
	for i in 4410:
		data.encode_s16(i * 2, roundi(sin(TAU * 440.0 * i / 44100.0) * 16000.0))
	sine.format = AudioStreamWAV.FORMAT_16_BITS
	sine.mix_rate = 44100
	sine.data = data
	sine.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sine.loop_end = 4410
	tone = AudioStreamPlayer.new()
	tone.stream = sine
	tone.bus = &"TowerSongBass"
	root.add_child(tone)
	tone.play()
	hit = AudioStreamPlayer.new()
	hit.stream = AudioStreamWAV.load_from_file("res://commons/audio/tower_song/samples/kick_hard.wav")
	hit.bus = &"TowerSongKick"
	var voices: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://commons/audio/tower_song/samples/index.json"))["voices"]
	hit.volume_db = linear_to_db(float(voices["kick_hard"]["gain"]) * 0.9)
	root.add_child(hit)
	pump_steps = [0.24, 0.5, 0.8]
	duck_tap.clear_buffer()
	duck_began = _now()
	until = _now() + 1.2
	phase = "pump"
	_set_duck(pump_steps[0])


func _set_duck(duck: float) -> void:
	var ratio: float = player.call("_pump_ratio", duck)
	player.get("_effects")["pump"].ratio = ratio
	pump_log.append({"duck": duck, "ratio": ratio})


func _pump(now: float) -> bool:
	if now < until:
		return false
	var current: Dictionary = pump_log[-1]
	if not current.has("kick_at"):
		hit.play()
		current["kick_at"] = now
		until = now + 1.0
		return false
	pump_steps.pop_front()
	if pump_steps.is_empty():
		return true
	_set_duck(pump_steps[0])
	until = now + 0.8
	return false


func _finish(more: Dictionary) -> void:
	var tel: Dictionary = player.call("get_telemetry") if player != null and player.get("ready_to_play") else {}
	_save_wav(out + "/session.wav", frames)
	if not duck_frames.is_empty():
		_save_wav(out + "/pump.wav", duck_frames)
	var report := {"rate": rate, "tap_began": tap_began, "duck_began": duck_began, "takes": takes, "pump": pump_log,
		"kicks": tel.get("kicks", []), "origin": tel.get("origin", 0.0), "threaded": tel.get("threaded", false),
		"discarded": tap.get_discarded_frames(), "driver": AudioServer.get_driver_name(), "muted": mute, "frame_longest": frame_longest, "level_db": player.get("level_db") if player != null else 0.0,
		"wall": _now() - tap_began, "telemetry": {"started": tel.get("started", 0), "dropped": tel.get("dropped", 0), "refused": tel.get("refused", 0), "late_max": tel.get("late_max", 0.0), "clock_log": tel.get("clock_log", PackedFloat32Array()),
			"pump_gap_max": tel.get("pump_gap_max", 0.0), "play_cost_max": tel.get("play_cost_max", 0.0), "mix_low": tel.get("mix_low", 0.0), "mix_high": tel.get("mix_high", 0.0)}}
	report.merge(more)
	var f := FileAccess.open(out + "/session.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "  "))
	f.close()
	if player != null:
		player.get_parent().queue_free()
	quit(1 if more.has("error") else 0)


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
