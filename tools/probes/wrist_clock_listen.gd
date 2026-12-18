extends SceneTree
## Records the sound of Model B's wrist clock (commons/void/wrist_clock_band.gd) to one WAV a floor,
## with a log of which step fired when. For a session that cannot hear: the files are measured afterwards.
##
## Run in a window (the clock refuses sound when headless) with the Dummy audio driver, so the speakers stay quiet:
##   <godot> --path . --xr-mode off --audio-driver Dummy --resolution 320x200 \
##     --script res://tools/probes/wrist_clock_listen.gd -- --wrist-audio --out=<folder> --floors=0,8,60 --bars=4
## The clock is not changed. It is worn by an empty node, so the wrist does not tilt it.

const Band := preload("res://commons/void/wrist_clock_band.gd")
const BAR_SECONDS := 60.0 / 72.0 * 4.0

var tap := AudioEffectCapture.new()
var band: Node3D
var out := "res://ada_run/improve/wrist_clock_listen"
var floors: Array[int] = [0, 8, 20, 35, 60, 100, 120, 150, 190, 210]
var bars := 4
var rate := 44100.0
var at := -1
var phase := "boot"
var wait := 0.0
var want := 0
var frames := PackedVector2Array()
var steps: Array = []
var patterns: Array = []
var last_step := -1
var last_pattern := ""
var beat := 0.0
var heard := 0
var stuck := 0.0
var report: Array = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--floors="):
			floors.clear()
			for f in a.trim_prefix("--floors=").split(","):
				floors.append(int(f))
		elif a.begins_with("--bars="):
			bars = int(a.trim_prefix("--bars="))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	# The clock plays on "VoidMusic" when that bus exists. Give it one of its own, so nothing else is recorded.
	var bus := AudioServer.get_bus_index("VoidMusic")
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, "VoidMusic")
		AudioServer.set_bus_send(bus, "Master")
	tap.buffer_length = 2.0
	AudioServer.add_bus_effect(bus, tap)
	rate = AudioServer.get_mix_rate()


## The clock starts its player as it is put on. A player only starts inside the tree, and the tree is not
## live during _initialize, so it is put on in the first frame.
func _wear() -> void:
	var holder := Node3D.new()
	holder.name = "EmptyWearer"
	root.add_child(holder)
	band = Band.wear(holder)
	_next_floor()


func _next_floor() -> void:
	at += 1
	if at >= floors.size():
		_save_json(out.path_join("listen.json"), {"mix_rate": rate, "bars": bars, "floors": report})
		print("WRIST_CLOCK_LISTEN done ", report.size(), " floors")
		quit(0 if bool(band.get("audio_enabled")) else 1)
		return
	band.call("set_floor", floors[at])
	phase = "settle"
	wait = 2.5 # the echo of the floor before dies away


func _process(delta: float) -> bool:
	if phase == "boot":
		_wear()
		return false
	stuck = stuck + delta if phase == "bar" else 0.0
	if stuck > 12.0: # the hand does not move: the clock makes no sound here
		_save_json(out.path_join("listen.json"), {"error": "the clock did not step", "clock": band.call("get_telemetry")})
		print("WRIST_CLOCK_LISTEN the clock did not step")
		quit(2)
		return true
	beat += delta
	if beat > 4.0:
		beat = 0.0
		_save_json(out.path_join("heartbeat.json"), {"floor": floors[mini(at, floors.size() - 1)], "phase": phase, "frames": frames.size(),
			"heard": heard, "driver": AudioServer.get_driver_name(), "clock": band.call("get_telemetry")})
	var got := tap.get_buffer(tap.get_frames_available())
	heard += got.size()
	var step := int(band.get("current_step"))
	var stepped := step != last_step
	last_step = step
	match phase:
		"settle":
			wait -= delta
			if wait <= 0.0:
				phase = "bar"
		"bar": # start on a bar line, so that every file begins the same way
			if stepped and step == 0:
				phase = "record"
				frames.clear()
				steps.clear()
				patterns.clear()
				last_pattern = ""
				want = int(rate * BAR_SECONDS * float(bars) * 1.12)
				steps.append([0, 0, int(band.get("current_bar"))])
		"record":
			frames.append_array(got)
			if stepped:
				steps.append([frames.size(), step, int(band.get("current_bar"))])
			var pattern := "%s|%s" % [str(band.get("_pat_pulse")), str(band.get("_pat_motif"))]
			if pattern != last_pattern:
				last_pattern = pattern
				patterns.append({"frame": frames.size(), "pulse": Array(band.get("_pat_pulse")), "motif": Array(band.get("_pat_motif"))})
			if frames.size() >= want:
				_write_floor()
				_next_floor()
	return false


func _write_floor() -> void:
	var f := floors[at]
	var bytes := PackedByteArray()
	bytes.resize(frames.size() * 4)
	var peak := 0.0
	for i in frames.size():
		var v := frames[i]
		peak = maxf(peak, maxf(absf(v.x), absf(v.y)))
		bytes.encode_s16(i * 4, int(clampf(v.x, -1.0, 1.0) * 32767.0))
		bytes.encode_s16(i * 4 + 2, int(clampf(v.y, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.stereo = true
	wav.mix_rate = int(rate)
	wav.data = bytes
	var path := out.path_join("f%03d.wav" % f)
	wav.save_to_wav(path)
	report.append({"floor": f, "label": String(band.call("get_domain_label")), "wav": path.get_file(), "frames": frames.size(),
		"peak_before_clamp": peak, "leak_3d": float(band.get("leak_3d")), "steps": steps.duplicate(true), "patterns": patterns.duplicate(true)})
	print("WRIST_CLOCK_LISTEN floor ", f, " frames ", frames.size(), " peak ", snappedf(peak, 0.001))


func _save_json(path: String, data: Variant) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))
		file.close()
