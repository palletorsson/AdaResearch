extends Node
## The tower song, sounded: the music of the Void tower.
##
## tower_song.gd says which note falls on which step for the floor she is on. This node plays those notes from
## the files that bake_voices.gd made, on ten audio buses of its own, and follows her down the tower: a new
## floor takes hold at the next bar, and the half bar before it already leans into the new key.
##
## It makes room. While she sings (the inner opera), in a listening room, and while the synth patch of the
## listening desk performs, it is silent, and it comes back on a bar line. While it sounds, the Signal Garden
## bed and the opera's idle bed are held down; they come back when it stops. No file of theirs is changed.
##
## Off in headless runs and with the Dummy audio driver, unless --tower-song is given. --no-tower-song turns
## it off anywhere. --tower-song-main-thread keeps the timing on the game's own thread (then a slow frame
## delays the notes).
##
## Timing: the sound card takes its sound in blocks of about a hundredth of a second, and a file can only
## begin on a block. So a thread of its own starts each file one block early, inside the silent head every
## file has, by as much as puts the note itself on its step. Where the next block begins is read from a silent
## loop that plays all the time (the card's own clock). Measured on this machine: tools/measure_tower_song.py.

const Song := preload("res://commons/audio/tower_song/tower_song.gd")
const SAMPLES := "res://commons/audio/tower_song/samples/"
const KITS := "res://commons/audio/tower_song/kits/" # a kit replaces whole families of the baked voices: --tower-song-kit=<name>
const STEP := 0.15625 # 96 beats a minute, sixteen steps a bar
const AHEAD := 0.24 # seconds of song worked out before it sounds
const LATE := 0.09 # a note that would come later than this is left out
const LEVEL_DB := 0.0 # the whole song on the tower's music fader; --tower-song-db=<n> sets another
const FADER_DB := -16.0 # what that fader stands at (commons/void/audio/manifest.json), for when it is not there

const OUT := &"TowerSong"
const KICK := &"TowerSongKick"
const PERC := &"TowerSongPerc"
const DUCK := &"TowerSongDuck"
const BASS := &"TowerSongBass"
const ROOM := &"TowerSongRoom"
const ECHO := &"TowerSongEcho"
const ROOM_L := &"TowerSongRoomL"
const ROOM_R := &"TowerSongRoomR"
const PAD := &"TowerSongPad"
const BUSES: Array[StringName] = [OUT, KICK, PERC, DUCK, BASS, ROOM, ECHO, ROOM_L, ROOM_R, PAD]
const VOICES := {KICK: 8, PERC: 20, BASS: 12, ROOM: 32, ROOM_L: 28, ROOM_R: 28, ECHO: 24, PAD: 36}


class Note:
	var kind := ""
	var t := 0.0 # when its onset is due, in seconds of the clock
	var playback: AudioStreamPlaybackPolyphonic
	var stream: AudioStream
	var pitch := 1.0
	var db := 0.0
	var head := 0.0 # seconds of silence at the head of the file
	var rise := 0.0 # seconds to come up in (the pad)
	var fade_at := -1.0 # seconds after the onset at which it starts to fall
	var fall := 0.0 # by this many decibels a second
	var id := -1
	var set_db := 99.0 # the volume last given to the engine


var enabled := true
var level_db := LEVEL_DB
var kit := "sampled" # the sampled instruments (Palle, 18 Dec 2026); "" is the baked synthesizer alone: --tower-song-kit=baked
var song: Song
var ready_to_play := false
var threaded := true

var _holder: Node
var _voices := {} # name -> {stream, gain, ...}
var _bases := {} # family -> sorted base notes
var _playbacks := {} # bus -> AudioStreamPlaybackPolyphonic
var _players: Array[AudioStreamPlayer] = []
var _effects := {}
var _thread: Thread
var _send_trim := 0.0
var _clock: AudioStreamPlayback # a silent loop: where it stands is where the card's next block begins
var _clock_length := 4.0
var _alive := false
var _mutex := Mutex.new()

# shared with the thread (under _mutex)
var _wanted := 0
var _quiet := false
var _mood := {}

# the thread's own
var _t0 := 0.0
var _next_k := 0
var _bar := -1
var _floor := -1
var _floor_bar := 0
var _sounding := false
var _memory := {}
var _pending: Array[Note] = []
var _next_due := 0.0
var _active: Array[Note] = []
var _dust: Note
var _started := 0
var _dropped := 0
var _refused := 0
var _late_max := 0.0
var _clock_seen := 0.0
var _clock_turns := 0
var _lag_new := INF # the game's clock minus the card's, at its smallest in this window of 0.4 s
var _lag_high := -INF
var _lag_mins: Array[float] = [] # the last nine windows; the one in the middle is used, so a single hiccup of the card moves nothing
var _lag := INF
var _lag_since := 0.0
var _lag_log := PackedFloat32Array() # for the probe: time, smallest, largest, used
var _pump_last := 0.0
var _pump_gap_max := 0.0 # the longest the song's thread was away
var _play_cost_max := 0.0
var _mix_low := 9.0
var _mix_high := -9.0
var _kicks: PackedFloat64Array = []

# the game's own thread
var _gate := 0.0
var _holding_garden := false
var _opera_db := 0.0
var _floor_poll := 0.0


static func wanted() -> bool:
	var args := OS.get_cmdline_user_args()
	if args.has("--no-tower-song") or args.has("--floor-audition"):
		return false
	if args.has("--tower-song"):
		return true
	return DisplayServer.get_name() != "headless" and AudioServer.get_driver_name() != "Dummy"


## Put the song on the game. Does nothing, and returns null, when it is not wanted.
static func attach(holder: Node) -> Node:
	if holder == null or not wanted():
		return null
	var old := holder.get_node_or_null("TowerSong")
	if old != null:
		return old
	var player: Node = load("res://commons/audio/tower_song/tower_song_player.gd").new()
	player.name = "TowerSong"
	player.set("_holder", holder)
	holder.add_child(player)
	return player


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000 # after the opera has set its bed for this frame
	threaded = not OS.get_cmdline_user_args().has("--tower-song-main-thread")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tower-song-db="):
			level_db = float(a.trim_prefix("--tower-song-db="))
		elif a.begins_with("--tower-song-kit="):
			kit = a.trim_prefix("--tower-song-kit=")
			if kit == "baked":
				kit = ""
	song = Song.new()
	if not song.load_floors():
		push_warning("Tower song: no floors table; the tower stays as it was.")
		set_process(false)
		return
	if not _load_voices():
		push_warning("Tower song: voices missing (run bake_voices.gd); the tower stays as it was.")
		set_process(false)
		return
	_make_buses()
	for bus: StringName in VOICES:
		var player := AudioStreamPlayer.new()
		player.name = String(bus)
		player.bus = bus
		var many := AudioStreamPolyphonic.new()
		many.polyphony = VOICES[bus]
		player.stream = many
		player.volume_db = -80.0
		add_child(player)
		player.play()
		_playbacks[bus] = player.get_stream_playback()
		_players.append(player)
	var silence := AudioStreamWAV.new()
	var zeros := PackedByteArray()
	zeros.resize(int(AudioServer.get_mix_rate() * _clock_length))
	silence.format = AudioStreamWAV.FORMAT_8_BITS
	silence.mix_rate = int(AudioServer.get_mix_rate())
	silence.data = zeros
	silence.loop_mode = AudioStreamWAV.LOOP_FORWARD
	silence.loop_end = zeros.size()
	_clock_length = zeros.size() / float(silence.mix_rate)
	var ticker := AudioStreamPlayer.new()
	ticker.name = "Clock"
	ticker.bus = OUT
	ticker.stream = silence
	add_child(ticker)
	ticker.play()
	_clock = ticker.get_stream_playback()
	_wanted = maxi(_read_floor(), 0)
	_t0 = Time.get_ticks_usec() / 1000000.0 + 0.9 # the card's clock is known after two windows
	ready_to_play = true
	_alive = true
	if threaded:
		_thread = Thread.new()
		_thread.start(_run)
	print("[tower song] on: %d voices, floor %d, key of %s%s" % [_voices.size(), _wanted, Song.KEYS[int(song.part(_wanted)["key"])], "" if threaded else " (main thread)"])


func _exit_tree() -> void:
	_alive = false
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_release_others()
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
	if ready_to_play:
		for i in range(BUSES.size() - 1, -1, -1):
			var at := AudioServer.get_bus_index(BUSES[i])
			if at >= 0:
				AudioServer.remove_bus(at)
	ready_to_play = false


# ------------------------------------------------------------------------------------------- what others may call

func set_enabled(value: bool) -> void:
	enabled = value


func set_level_db(value: float) -> void:
	level_db = value
	var at := AudioServer.get_bus_index(OUT)
	if at >= 0:
		AudioServer.set_bus_volume_db(at, level_db + _send_trim)


## Another kit of voices while the song runs ("" is the baked one). Whatever sounds is cut; the song goes on in time.
func set_kit(name: String) -> bool:
	if not ready_to_play:
		return false
	_alive = false
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	for child in get_children():
		if child is AudioStreamPlayer and child.name != &"Clock":
			child.stop()
			child.play()
			_playbacks[child.bus] = child.get_stream_playback()
	_pending.clear()
	_active.clear()
	_dust = null
	_next_due = 0.0
	kit = name
	var ok := _load_voices()
	_alive = ok
	if ok and threaded:
		_thread = Thread.new()
		_thread.start(_run)
	return ok and kit == name


## The floor the song should be on. The game is read four times a second; a probe may call this itself.
func set_floor(floor_index: int) -> void:
	_mutex.lock()
	_wanted = posmod(floor_index, song.floors.size())
	_mutex.unlock()


func get_telemetry() -> Dictionary:
	_mutex.lock()
	var wanted_floor := _wanted
	var quiet := _quiet
	_mutex.unlock()
	return {"ready": ready_to_play, "threaded": threaded, "floor": _floor, "floor_bar": _floor_bar, "wanted": wanted_floor, "bar": _bar, "step": _next_k,
		"quiet": quiet, "gate": _gate, "sounding": _sounding, "started": _started, "dropped": _dropped, "refused": _refused,
		"late_max": _late_max, "pump_gap_max": _pump_gap_max, "play_cost_max": _play_cost_max, "mix_low": _mix_low, "mix_high": _mix_high, "clock_log": _lag_log, "pending": _pending.size(), "active": _active.size(), "kicks": _kicks.duplicate(), "origin": _t0}


# ------------------------------------------------------------------------------------------- the game's thread

func _process(delta: float) -> void:
	if not ready_to_play:
		return
	_floor_poll += delta
	if _floor_poll >= 0.25:
		_floor_poll = 0.0
		var here := _read_floor()
		if here >= 0:
			set_floor(here)

	# ---- who else is making music now
	var garden := _garden()
	var air: Variant = _holder.get("soundscape") if _holder != null else null
	var patch: bool = air is Object and air.get("patch_monitor") == true # the listening desk's synth performs
	var listening: bool = garden != null and garden.get("listening_room") == true
	var score := _opera_score()
	var singing: bool = score != null and (score.get("singing") == true or float(score.get("envelope")) > 0.02)
	var quiet := not enabled or patch or listening or singing
	_mutex.lock()
	_quiet = quiet
	var mood := _mood
	_mutex.unlock()
	var active := _sounding and not quiet # it comes back on a bar line, so a moment after `quiet` ends

	# ---- the song comes and goes over half a second; the players' own volume is smoothed by the engine
	_gate = move_toward(_gate, 1.0 if active else 0.0, delta / (0.35 if quiet else 0.6))
	var gate_db := linear_to_db(_gate) if _gate > 0.0001 else -80.0
	for player in _players:
		player.volume_db = gate_db

	# ---- the others step back while it sounds, and return when it does not
	if garden != null:
		if active and garden.get("patch_monitor") != true:
			garden.set("patch_monitor", true)
			_holding_garden = true
		elif not active and _holding_garden:
			if not patch:
				garden.set("patch_monitor", false)
			_holding_garden = false
	if score != null and score.get("prepared") == true:
		_opera_db = move_toward(_opera_db, -80.0 if active else 0.0, delta * (60.0 if active else 400.0))
		if _opera_db < -0.5:
			for part in ["bed", "pulse"]:
				var voice: Variant = score.get(part)
				if voice is AudioStreamPlayer:
					voice.volume_db = maxf(-80.0, minf(voice.volume_db, 0.0) + _opera_db)

	# ---- the room, the lid and the echo follow the clock and the floor
	if not mood.is_empty():
		_apply(mood)
	if not threaded:
		_pump(Time.get_ticks_usec() / 1000000.0)


func _read_floor() -> int:
	if _holder == null:
		return -1
	var stream: Variant = _holder.get("floor_stream")
	if stream is Object and stream.get("focus") is int and int(stream.get("focus")) >= 0:
		return int(stream.get("focus"))
	if _holder.get("checkpoint") is int:
		return int(_holder.get("checkpoint"))
	return -1


func _garden() -> Node:
	var bank := get_node_or_null("/root/SoundBank")
	if bank == null:
		return null
	return bank.get_node_or_null("SignalGardenMix") # not signal_garden_mix(): that would make one


func _opera_score() -> Node:
	if _holder == null or not _holder.has_meta("inner_opera"):
		return null
	var opera: Variant = _holder.get_meta("inner_opera")
	if not (opera is Object) or not is_instance_valid(opera):
		return null
	var score: Variant = opera.get("music")
	return score if score is Node and is_instance_valid(score) else null


func _release_others() -> void:
	var garden := _garden()
	if garden != null and _holding_garden:
		garden.set("patch_monitor", false)
	_holding_garden = false


func _apply(mood: Dictionary) -> void:
	var heat: float = mood["heat"]
	var space: float = mood["space"]
	var bright: float = mood["bright"]
	_effects["lid"].cutoff_hz = 5200.0 + 11500.0 * pow(heat, 0.8) + 1300.0 * bright
	_effects["wow"].set_voice_depth_ms(0, 1.2 * (1.5 - 1.2 * heat))
	# 0.32 of the browser's send: at 0.5 the sides of the picture held twice the browser's share (measured)
	_effects["room"].wet = 0.32 * (0.16 + space * 0.28 + 0.12 * (1.0 - heat))
	_effects["pad_lid"].cutoff_hz = mood["pad"]
	_effects["pump"].ratio = mood["pump"]
	var echo := AudioServer.get_bus_index(ECHO)
	if echo >= 0:
		AudioServer.set_bus_volume_db(echo, linear_to_db(0.14 + space * 0.34))


# ------------------------------------------------------------------------------------------- buses and voices

func _load_voices() -> bool:
	_voices.clear()
	_bases.clear()
	if not _load_index(SAMPLES, false):
		return false
	if kit != "" and not _load_index(KITS + kit + "/", true):
		push_warning("Tower song: no kit '%s'; the baked voices play." % kit)
		kit = ""
	for family: String in _bases:
		_bases[family].sort()
	for needed in ["kick_soft", "kick_hard", "rim", "clap", "hat", "hat_open", "crash", "rise", "dust"]:
		if not _voices.has(needed):
			return false
	return true


## Reads one folder's index. A kit (`over`) takes the place of every family it brings: the baked notes of that
## family go, so that the nearest note is always one of the kit's own.
func _load_index(folder: String, over: bool) -> bool:
	if not FileAccess.file_exists(folder + "index.json"):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(folder + "index.json"))
	if not (data is Dictionary) or not (data.get("voices") is Dictionary):
		return false
	var head := float(data.get("lead", 0.06))
	if over:
		for name: String in data["voices"]:
			var cut := name.rfind("_")
			if cut > 0 and name.substr(cut + 1).is_valid_int() and _bases.has(name.substr(0, cut)):
				for base: int in _bases[name.substr(0, cut)]:
					_voices.erase("%s_%d" % [name.substr(0, cut), base])
				_bases.erase(name.substr(0, cut))
	for name: String in data["voices"]:
		var entry: Dictionary = data["voices"][name]
		var path := folder + str(entry.get("file", name + ".wav"))
		var stream: AudioStreamWAV = null
		if ResourceLoader.exists(path):
			stream = load(path) as AudioStreamWAV
		if stream == null and FileAccess.file_exists(path): # before the editor has imported the folder
			stream = AudioStreamWAV.load_from_file(path)
		if stream == null:
			return false
		var loops: bool = entry.get("loop", false)
		if loops:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(entry["frames"])
		entry["stream"] = stream
		entry["head"] = 0.0 if loops else head
		_voices[name] = entry
		var cut := name.rfind("_")
		if cut > 0 and name.substr(cut + 1).is_valid_int():
			var family := name.substr(0, cut)
			if not _bases.has(family):
				_bases[family] = []
			_bases[family].append(int(name.substr(cut + 1)))
	for family in ["bass_a", "bass_b", "slide_a", "slide_b", "keys", "pad", "bell", "lead_mid", "lead_deep", "arp_a", "arp_b"]:
		if not _bases.has(family):
			return false
	return true


func _make_buses() -> void:
	for i in range(BUSES.size() - 1, -1, -1): # a song that was here before left none; make sure
		var old := AudioServer.get_bus_index(BUSES[i])
		if old >= 0:
			AudioServer.remove_bus(old)
	var out_to := &"Master"
	_send_trim = FADER_DB # outside the tower there is no music fader: stand where it would
	if AudioServer.get_bus_index(&"VoidMusic") >= 0:
		out_to = &"VoidMusic"
		_send_trim = 0.0
	var sends := {OUT: out_to, KICK: OUT, PERC: OUT, DUCK: OUT, BASS: DUCK, ROOM: DUCK, ECHO: DUCK, ROOM_L: ROOM, ROOM_R: ROOM, PAD: ROOM}
	for bus in BUSES: # a bus may only send to one made before it
		AudioServer.add_bus()
		var at := AudioServer.bus_count - 1
		AudioServer.set_bus_name(at, bus)
		AudioServer.set_bus_send(at, sends[bus])

	# ---- the way out: warm, squeeze, lid, wall. The numbers are the browser's, turned into this engine's:
	# its bent curve is an arctangent here; its soft-kneed 4.2 to 1 at -11 is a hard-kneed one at -6 (and this
	# engine counts 2.08 for every decibel over, so 1.58 here is 4.2 there); the gain the browser adds unasked is 2.7.
	var warm := AudioEffectDistortion.new()
	warm.mode = AudioEffectDistortion.MODE_ATAN
	warm.drive = 0.38
	warm.pre_gain = 0.0
	warm.post_gain = 12.13
	warm.keep_hf_hz = 16000.0
	var squeeze := AudioEffectCompressor.new()
	squeeze.threshold = -6.0
	squeeze.ratio = 1.58
	squeeze.gain = 2.7
	squeeze.attack_us = 5000.0
	squeeze.release_ms = 130.0
	var rumble := AudioEffectHighPassFilter.new()
	rumble.cutoff_hz = 28.0
	rumble.resonance = 0.75 # the engine's default, 0.5, takes four decibels off the kick
	var lid := AudioEffectLowPassFilter.new() # low on the roof, where the tape is old; open at the bottom
	lid.cutoff_hz = 6000.0
	lid.resonance = 0.76
	lid.db = AudioEffectFilter.FILTER_12DB
	var wall := AudioEffectHardLimiter.new()
	wall.ceiling_db = -2.4
	wall.release = 0.08
	# The low end came out three decibels under the browser's on every floor measured, and a louder kick did
	# not mend it. A shelf under 125 Hz does. (This engine squares the number: 1.22 is three and a half decibels.)
	var low := AudioEffectLowShelfFilter.new()
	low.cutoff_hz = 125.0
	low.resonance = 0.7
	low.gain = 1.22
	_add(OUT, [low, warm, squeeze, rumble, lid, wall])
	_effects["lid"] = lid
	set_level_db(level_db)

	# ---- everything with a pitch steps back under the kick
	var pump := AudioEffectCompressor.new()
	pump.threshold = -34.0
	pump.ratio = 1.5
	pump.attack_us = 2000.0
	pump.release_ms = 45.0
	pump.sidechain = KICK
	_add(DUCK, [pump])
	_effects["pump"] = pump

	var small := AudioEffectReverb.new()
	small.predelay_msec = 8.0
	small.predelay_feedback = 0.0
	small.room_size = 0.35
	small.damping = 0.6
	small.hipass = 0.3
	small.dry = 1.0
	small.wet = 0.07
	_add(PERC, [small])

	# ---- the parts on tape wobble first, then the room
	var wow := AudioEffectChorus.new()
	wow.voice_count = 1
	wow.set_voice_delay_ms(0, 12.0)
	wow.set_voice_rate_hz(0, 0.55)
	wow.set_voice_depth_ms(0, 1.5)
	wow.set_voice_level_db(0, 0.0)
	wow.set_voice_cutoff_hz(0, 16000.0)
	wow.set_voice_pan(0, 0.0)
	wow.dry = 0.0
	wow.wet = 1.0
	var room := AudioEffectReverb.new()
	room.predelay_msec = 18.0
	room.predelay_feedback = 0.0
	room.room_size = 0.68
	room.damping = 0.5
	room.hipass = 0.25
	room.spread = 1.0
	room.dry = 1.0
	room.wet = 0.15
	_add(ROOM, [wow, room])
	_effects["wow"] = wow
	_effects["room"] = room
	for side in [[ROOM_L, -0.6], [ROOM_R, 0.6]]:
		var place := AudioEffectPanner.new()
		place.pan = side[1]
		_add(side[0], [place])

	# ---- the pad's own lid and chorus
	var pad_lid := AudioEffectLowPassFilter.new()
	pad_lid.cutoff_hz = 2600.0
	pad_lid.resonance = 0.83
	pad_lid.db = AudioEffectFilter.FILTER_12DB
	var chorus := AudioEffectChorus.new()
	chorus.voice_count = 2
	for v in 2:
		chorus.set_voice_delay_ms(v, 15.0 if v == 0 else 19.0)
		chorus.set_voice_rate_hz(v, 0.44)
		chorus.set_voice_depth_ms(v, 2.4)
		chorus.set_voice_level_db(v, 0.0)
		chorus.set_voice_cutoff_hz(v, 12000.0)
		chorus.set_voice_pan(v, -0.78 if v == 0 else 0.78)
	chorus.dry = 0.72
	chorus.wet = 0.5
	_add(PAD, [pad_lid, chorus])
	_effects["pad_lid"] = pad_lid

	# ---- echo: to the left after three steps, to the right after six, and round again, duller each time
	var band := AudioEffectBandPassFilter.new()
	band.cutoff_hz = 1950.0
	band.resonance = 0.4
	var echo := AudioEffectDelay.new()
	echo.dry = 0.0
	echo.tap1_active = true
	echo.tap1_delay_ms = STEP * 3000.0
	echo.tap1_level_db = 0.0
	echo.tap1_pan = -0.76
	echo.tap2_active = true
	echo.tap2_delay_ms = STEP * 6000.0
	echo.tap2_level_db = 0.0
	echo.tap2_pan = 0.76
	echo.feedback_active = true
	echo.feedback_delay_ms = STEP * 6000.0
	echo.feedback_level_db = linear_to_db(0.42)
	echo.feedback_lowpass = 2600.0
	_add(ECHO, [band, echo])


func _add(bus: StringName, effects: Array) -> void:
	var at := AudioServer.get_bus_index(bus)
	for effect: AudioEffect in effects:
		AudioServer.add_bus_effect(at, effect)


# ------------------------------------------------------------------------------------------- the song's thread

func _run() -> void:
	while _alive:
		_pump(Time.get_ticks_usec() / 1000000.0)
		OS.delay_usec(4000)


func _pump(now: float) -> void:
	if _pump_last > 0.0:
		_pump_gap_max = maxf(_pump_gap_max, now - _pump_last)
	_pump_last = now
	_mutex.lock()
	var wanted_floor := _wanted
	var quiet := _quiet
	_mutex.unlock()

	# ---- work out the steps that are due soon
	if _t0 + _next_k * STEP < now - 0.5: # the game stood still: what was missed is not played after
		_next_k = ceili((now - _t0) / STEP)
		_pending.clear()
	while _t0 + _next_k * STEP - now < AHEAD:
		_make(_next_k, wanted_floor, quiet)
		_next_k += 1

	# ---- put on the sound card what is due at its next block
	var to_mix := AudioServer.get_time_to_next_mix()
	_mix_low = minf(_mix_low, to_mix)
	_mix_high = maxf(_mix_high, to_mix)
	var mix := now + to_mix # when the next block begins, on the game's clock
	if _clock != null:
		# The card's clock says where its next block begins. The game's clock is ahead of it by a fixed amount,
		# seen best in the moment after a block was taken: the smallest difference of the last second or two.
		var at := _clock.get_playback_position()
		if at < _clock_seen - _clock_length * 0.5:
			_clock_turns += 1
		_clock_seen = at
		var block := at + _clock_turns * _clock_length
		_lag_new = minf(_lag_new, now - block)
		_lag_high = maxf(_lag_high, now - block)
		if _lag_since == 0.0:
			_lag_since = now
		if now - _lag_since > 0.4:
			_lag_mins.append(_lag_new)
			if _lag_mins.size() > 9:
				_lag_mins.pop_front()
			var sorted := _lag_mins.duplicate()
			sorted.sort()
			_lag = sorted[sorted.size() / 2] if sorted.size() >= 3 else sorted[0]
			if _lag_log.size() < 8000:
				_lag_log.append_array(PackedFloat32Array([now - _t0, _lag_new - _lag, _lag_high - _lag, _lag - _lag_mins[0]]))
			_lag_new = INF
			_lag_high = -INF
			_lag_since = now
		mix = block + (_lag if _lag < INF else _lag_new)
	var i := 0
	if mix < _next_due:
		i = _pending.size() # nothing can be due yet
	else:
		_next_due = INF
	while i < _pending.size():
		var note := _pending[i]
		var gap := note.t - mix # from the next block to the onset
		# how long the head of the file lasts at this pitch; a loop has no head, comes up slowly, and may begin a little early
		var silent := note.head / note.pitch if note.head > 0.0 else 0.03
		if gap > silent:
			_next_due = minf(_next_due, note.t - silent)
			i += 1
			continue
		_pending.remove_at(i)
		if gap < -LATE and note.head > 0.0:
			_dropped += 1
			continue
		_late_max = maxf(_late_max, -gap)
		var from := clampf((silent - maxf(gap, 0.0)) * note.pitch, 0.0, note.head)
		var before := Time.get_ticks_usec()
		note.id = note.playback.play_stream(note.stream, from, -60.0 if note.rise > 0.0 else note.db, note.pitch)
		_play_cost_max = maxf(_play_cost_max, (Time.get_ticks_usec() - before) / 1000000.0)
		if note.id < 0:
			_refused += 1
			continue
		_started += 1
		if note.fade_at >= 0.0 or note.rise > 0.0:
			_active.append(note)

	# ---- notes that come up slowly, or are let go before the file ends
	i = 0
	while i < _active.size():
		var note := _active[i]
		var age := now - note.t
		var db := note.db
		var done := false
		if note.rise > 0.0 and age < note.rise:
			db = linear_to_db(maxf(age / note.rise, 0.001)) + note.db
		if note.fade_at >= 0.0 and age > note.fade_at:
			db += note.fall * (age - note.fade_at)
			done = db < -72.0
		elif note.fade_at < 0.0 and age >= note.rise:
			done = true # it only had to come up; it is up
		if done and note.fade_at >= 0.0:
			note.playback.stop_stream(note.id)
		elif absf(db - note.set_db) > 0.05:
			note.set_db = db
			note.playback.set_stream_volume(note.id, maxf(db, -72.0))
		if done or not note.playback.is_stream_playing(note.id):
			_active.remove_at(i)
		else:
			i += 1


func _make(k: int, wanted_floor: int, quiet: bool) -> void:
	var at := posmod(k, 16)
	var bar := floori(k / 16.0)
	if bar != _bar: # a new floor, and the song's return, take hold on a bar line
		_bar = bar
		if _floor != wanted_floor:
			_floor = wanted_floor
			_floor_bar = bar
		if at == 0:
			_sounding = not quiet
	if quiet:
		_sounding = false
	var count := song.floors.size()
	var where := {"floor": _floor, "bar_in": bar - _floor_bar, "leaving": wanted_floor != _floor,
		"falling": wanted_floor == posmod(_floor + 1, count)}
	var d := song.step(k, where, _memory)
	var heat: float = d["heat"]
	var drop: float = d["drop"]
	# how far everything steps back under a kick: a little on the roof, a lot at the bottom
	var duck := clampf(0.24 + (1.0 - (0.5 * drop + 0.5 * heat)) * 0.5, 0.2, 0.8)
	var mood := {"heat": heat, "bright": d["bright"], "space": d["space"], "drop": drop,
		"pad": 420.0 + float(d["bright"]) * 3600.0 + drop * 1100.0, "pump": _pump_ratio(duck)}
	_mutex.lock()
	_mood = mood
	_mutex.unlock()
	if _dust == null:
		_dust = _play("dust", PERC, _t0 + k * STEP, 1.0, 0.013 - 0.009 * heat)
	elif _dust.id >= 0:
		_dust.playback.set_stream_volume(_dust.id, linear_to_db(float(_voices["dust"]["gain"]) * (0.013 - 0.009 * heat)))
	if not _sounding:
		return
	# the off steps come late: a lot on the roof, a little at the bottom
	var t := _t0 + k * STEP + ((0.16 - 0.10 * heat) * STEP if at % 2 == 1 else 0.0)
	for e: Dictionary in d["events"]:
		_sound(e, t + float(e.get("late", 0.0)) * STEP, d)


## The compressor's ratio that takes the music down to `duck` under a kick. The engine counts 2.08 decibels
## for every decibel a kick stands above the threshold; a kick peaks near -5, the threshold is -34. That gives
## 60, and 70 is what the measured depth asked for (tools/probes/tower_song_listen.gd --pump). A deep step
## back came out deeper than asked and a shallow one shallower, so the wish is bent a little first.
func _pump_ratio(duck: float) -> float:
	var bent := linear_to_db(duck) * clampf(0.62 + 0.75 * duck, 0.75, 1.25)
	return clampf(1.0 / maxf(1.0 + bent / PUMP_OVER_DB, 0.05), 1.0, 20.0)

const PUMP_OVER_DB := 70.0


# ------------------------------------------------------------------------------------------- one event, sounded

func _note(name: String, bus: StringName, t: float, pitch: float, factor: float) -> Note:
	var voice: Dictionary = _voices[name]
	var note := Note.new()
	note.kind = name
	note.t = t
	note.playback = _playbacks[bus]
	note.stream = voice["stream"]
	note.pitch = pitch
	note.db = linear_to_db(maxf(float(voice["gain"]) * factor, 0.00001))
	note.head = voice["head"]
	return note


func _play(name: String, bus: StringName, t: float, pitch: float, factor: float) -> Note:
	var note := _note(name, bus, t, pitch, factor)
	_pending.append(note)
	_next_due = minf(_next_due, t - maxf(note.head / pitch, 0.03))
	return note


static func hertz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## The baked note nearest to `midi` in a family, and how far the file must be turned to reach it.
func _near(family: String, midi: int) -> Array:
	var best := 0
	var far := 999
	for base: int in _bases[family]:
		if absi(base - midi) < far:
			far = absi(base - midi)
			best = base
	return ["%s_%d" % [family, best], pow(2.0, (midi - best) / 12.0)]


func _side(pan: float) -> StringName:
	return ROOM_L if pan < -0.25 else (ROOM_R if pan > 0.25 else ROOM)


func _sound(e: Dictionary, t: float, d: Dictionary) -> void:
	var heat: float = d["heat"]
	var drop: float = d["drop"]
	var bright: float = d["bright"]
	var space: float = d["space"]
	var vel: float = e.get("vel", 1.0)
	match e["v"]:
		"kick":
			if _kicks.size() < 8192:
				_kicks.append(t)
			if heat < 0.98:
				_play("kick_soft", KICK, t, 1.0, vel * (1.0 - heat))
			if heat > 0.02:
				_play("kick_hard", KICK, t, 1.0, vel * heat)
		"rim", "clap":
			_play(e["v"], PERC, t, 1.0, vel)
		"hat":
			_play("hat_open" if e["open"] else "hat", PERC, t, 1.0, vel * (0.6 + 0.6 * heat))
		"crash":
			_play("crash", PERC, t, 1.0, 1.0)
		"rise":
			_play("rise", PERC, t, 1.0, 1.0)
		"bass":
			var open := clampf((bright * (0.35 + 0.65 * heat) - 0.1) / 0.5, 0.0, 1.0)
			var length := float(e["len"]) * STEP
			for layer in [["a", 1.0 - open], ["b", open]]:
				if float(layer[1]) < 0.03:
					continue
				var pick := _near(("slide_" if e["slide"] else "bass_") + str(layer[0]), e["midi"])
				var note := _play(pick[0], BASS, t, pick[1], vel * float(layer[1]))
				if not e["slide"] and length < 1.39: # a shorter note than the file: let it go as the browser would
					note.fade_at = length * 0.35
					note.fall = -46.0 / (length * 0.65)
		"keys":
			var notes: PackedInt32Array = e["notes"]
			var length := minf(float(e["len"]) * STEP, 1.7) + 0.5
			var share := vel / sqrt(notes.size())
			for i in notes.size():
				var pick := _near("keys", notes[i])
				var turn: float = float(pick[1]) * pow(2.0, (4.0 if i % 2 == 1 else -4.0) / 1200.0)
				var pan := (1.0 if i % 2 == 1 else -1.0) * (0.18 + 0.5 * space) # left and right by turns
				var note := _play(pick[0], _side(pan), t + i * 0.012, turn, share) # strummed a little
				var baked: float = float(_voices[pick[0]]["fall"]) * turn
				var wanted_fall := -48.4 / (length - 0.006)
				if wanted_fall < baked - 1.0:
					note.fade_at = 0.006
					note.fall = wanted_fall - baked
		"pad":
			var notes: PackedInt32Array = e["notes"]
			var length := float(e["len"]) * STEP
			var level := (0.048 + drop * 0.05) / sqrt(notes.size()) * vel
			var cents: Array = [-9.0, 0.0, 9.0] if drop > 0.45 else [-4.5, 4.5]
			for midi in notes:
				var pick := _near("pad", midi)
				var base: float = _voices[pick[0]]["hertz"]
				for c: float in cents:
					var note := _play(pick[0], PAD, t, hertz(midi) * pow(2.0, c / 1200.0) / base, level)
					note.rise = 0.03
					note.fade_at = length - 0.08
					note.fall = -700.0
		"lead":
			var length := float(e["len"]) * STEP
			var bell := clampf(1.15 - 1.7 * heat, 0.0, 1.0)
			var saws := clampf(1.7 * heat - 0.08, 0.0, 1.0)
			var bus := _side(e.get("pan", 0.0))
			for to: StringName in [bus, ECHO]:
				if bell > 0.02: # a bell near the roof
					var pick := _near("bell", e["midi"])
					var note := _play(pick[0], to, t, pick[1], vel * bell)
					var ring := maxf(length * 1.8, 0.55)
					var baked: float = float(_voices[pick[0]]["fall"]) * float(pick[1])
					var wanted_fall := -54.0 / (ring - 0.004)
					if wanted_fall < baked - 1.0:
						note.fade_at = 0.004
						note.fall = wanted_fall - baked
				if saws > 0.02: # stacked saws near the bottom
					var pick := _near("lead_deep" if heat > 0.6 else "lead_mid", e["midi"])
					var note := _play(pick[0], to, t, pick[1], (0.2 + 0.08 * drop) * vel * saws / 0.24)
					if length < 0.69:
						note.fade_at = maxf(length - 0.05, 0.02)
						note.fall = -450.0
		"arp":
			var deep := clampf((heat - 0.25) / 0.5, 0.0, 1.0)
			var level := (0.17 + drop * 0.06) * vel * (0.55 + 0.45 * heat) / 0.2
			for layer in [["arp_a", 1.0 - deep], ["arp_b", deep]]:
				if float(layer[1]) < 0.03:
					continue
				var pick := _near(layer[0], e["midi"])
				_play(pick[0], _side(e.get("pan", 0.0)), t, pick[1], level * float(layer[1]))
				_play(pick[0], ECHO, t, pick[1], level * float(layer[1]))
		"chime":
			var pick := _near("bell", e["midi"])
			_play(pick[0], ROOM, t, pick[1], 0.25)
