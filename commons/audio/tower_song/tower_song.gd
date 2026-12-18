extends RefCounted
## The tower song: which note, when, and how hard. No sound in this file.
##
## It is the song of the three.js study of the n-d clock (ada_encyclopedia/public/studies/nd-clock:
## clock.mjs and song.mjs), ported line for line. The clock says WHEN: a point of length one in six numbers,
## three shown as rings of beats (the arithmetic of the pop instrument of 13 December 2026 and of the clock
## on the wrist). The floor says WHICH: its key, its theme, its chords and how full the song is.
## The floors come from tower_song_floors.json, which the study writes, so both play the same tunes.
##
## The hands go as one, a turn in eight bars, so the clock at step k is a plain function of k.

const FLOORS_PATH := "res://commons/audio/tower_song/tower_song_floors.json"
const PHI := 0.6180339887498949
const ROOT2 := 0.41421356237309515
const ROOT3 := 0.7320508075688772
const INV_SQRT6 := 0.4082482904638631
const MAJOR: Array[int] = [0, 2, 4, 5, 7, 9, 11]
const FIVE: Array[int] = [0, 2, 4, 7, 9]
const KEYS: Array[String] = ["C", "Db", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]

var floors: Array = []


func load_floors(path: String = FLOORS_PATH) -> bool:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return false
	var data: Variant = JSON.parse_string(text)
	if not (data is Dictionary) or not (data.get("floors") is Array):
		return false
	floors = data["floors"]
	return floors.size() > 0


func part(floor_index: int) -> Dictionary:
	return floors[posmod(floor_index, floors.size())]


static func frac(x: float) -> float:
	return x - floorf(x)


static func in_window(pitch_class: int, low: int) -> int:
	return low + posmod(pitch_class - low, 12)


static func note_name(midi: int) -> String:
	return KEYS[posmod(midi, 12)] + str(floori(midi / 12.0) - 1)


## k beats in n steps, as evenly as they go.
static func spread(k: int, n: int, turn: int = 0) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(n)
	k = clampi(k, 0, n)
	var last := -1
	if k > 0:
		for i in n:
			var now := (i * k) / n
			if now != last:
				out[posmod(i + turn, n)] = 1
				last = now
	return out


static func _turn(v: PackedFloat64Array, i: int, j: int, angle: float) -> void:
	var c := cos(angle)
	var s := sin(angle)
	var a := v[i]
	var b := v[j]
	v[i] = c * a - s * b
	v[j] = s * a + c * b


## The clock at step k, geared and capped as a floor has it: the two rings and the three hidden numbers.
func read(k: float, gearing: float, cap: int) -> Dictionary:
	var h0 := -0.34 + TAU * k / 128.0
	var v := PackedFloat64Array([INV_SQRT6, INV_SQRT6, INV_SQRT6, INV_SQRT6, INV_SQRT6, INV_SQRT6])
	_turn(v, 0, 3, h0)
	_turn(v, 1, 4, h0 - 0.12)
	_turn(v, 2, 5, h0 + 0.08)
	if gearing != 0.0:
		_turn(v, 3, 4, gearing * 0.55)
		_turn(v, 4, 5, gearing * 0.55)
		_turn(v, 0, 4, gearing)
		_turn(v, 1, 5, gearing)
		_turn(v, 2, 3, gearing)
	var reach := (1.0 + 0.26 * gearing) / sqrt(3.0)
	var u := PackedFloat64Array()
	u.resize(6)
	for i in 6:
		u[i] = clampf((v[i] / reach + 1.0) / 2.0, 0.0, 1.0)
	var drop := u[5]
	var pulse_beats := 2 if u[0] < 0.24 else (3 if u[0] < 0.44 else (4 if u[0] < 0.90 else (5 if u[0] < 0.97 else 6)))
	pulse_beats = mini(pulse_beats, cap)
	var hook_beats := clampi(roundi(3.0 + u[1] * 4.0), 3, 7)
	var pulse := spread(pulse_beats, 16)
	if drop > 0.30:
		pulse[0] = 1
	var hook := PackedInt32Array()
	hook.resize(16)
	var twelve := spread(hook_beats, 12, roundi(drop * 2.0))
	for i in 12:
		hook[i] = twelve[i]
	if drop > 0.72:
		hook[14] = 1 # the last beat is left open, but for this one note
	return {
		"pulse": pulse, "hook": hook, "pulse_beats": pulse_beats, "seven": u[2] >= 0.48,
		"bright": u[3], "space": u[4], "drop": drop, "length": sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2] + v[3] * v[3] + v[4] * v[4] + v[5] * v[5]),
	}


## The chord on one step of a key's scale. A floor before colour gets no third: root, fifth and ninth.
static func chord_of(key: int, degree: int, colour: bool, rich: int) -> Dictionary:
	var d := degree - 1
	var root := (key + MAJOR[d % 7]) % 12
	var third := (key + MAJOR[(d + 2) % 7]) % 12
	var fifth := (key + MAJOR[(d + 4) % 7]) % 12
	var seventh := (key + MAJOR[(d + 6) % 7]) % 12
	var ninth := (key + MAJOR[(d + 1) % 7]) % 12
	if not colour:
		var open := degree == 3 or degree == 7
		var bare: Array[int] = [root, fifth]
		if not open:
			bare.append(ninth)
		return {"root": root, "tones": bare, "name": KEYS[root] + (" open" if open else "sus2")}
	var tones: Array[int] = [root, third, fifth]
	if rich >= 1:
		tones.append(seventh)
	if rich >= 2 and degree != 3 and degree != 7:
		tones.append(ninth)
	var minor := posmod(third - root, 12) == 3
	var tail := "" if rich < 1 else ("maj7" if posmod(seventh - root, 12) == 11 else "7")
	return {"root": root, "tones": tones, "name": KEYS[root] + ("m" if minor else "") + tail}


## The home chord with a lowered seventh: the note that is about to drop, heard before the floor does.
static func leaving_chord(key: int) -> Dictionary:
	var tones: Array[int] = [key, (key + 4) % 12, (key + 7) % 12, (key + 10) % 12]
	return {"root": key, "tones": tones, "name": KEYS[key] + "7"}


static func voiced(chord: Dictionary) -> PackedInt32Array:
	var notes: Array[int] = []
	var tones: Array = chord["tones"]
	for i in tones.size():
		notes.append(in_window(tones[i], 55) + (12 if i >= 4 else 0))
	notes.sort()
	return PackedInt32Array(notes)


## Everything that sounds on step k.
##   where: { "floor": int, "bar_in": bars since this floor began, "falling": she goes one floor down after this bar,
##            "leaving": she goes to another floor after this bar }
##   memory: { "onsets": int, "sung_k": int, "sung_midi": int }  -- changed here; hand in a copy to try a bar out
func step(k: int, where: Dictionary, memory: Dictionary) -> Dictionary:
	var at := posmod(k, 16)
	var bar := floori(k / 16.0)
	var p: Dictionary = part(where["floor"])
	var bar_in: int = where["bar_in"]
	var phrase_bar := posmod(bar_in, 4)
	var falling: bool = where.get("falling", false)
	var leaving: bool = where.get("leaving", false) or falling
	var heat: float = p["heat"]
	var rank: int = p["rank"]
	var key: int = p["key"]
	var colour: bool = p["colour"]
	var r := read(float(k), p["gearing"], p["cap"])
	var drop: float = r["drop"]
	var space: float = r["space"]
	var bright: float = r["bright"]
	var out: Array[Dictionary] = []

	# ---- the chord of this bar
	var rich := (2 if bright > 0.5 else 1) if r["seven"] else 0
	var cadence := falling and at >= 8
	var loop: Array = p["loop"]
	var chord := leaving_chord(key) if cadence else chord_of(key, int(loop[phrase_bar]), colour, rich)
	var tones: Array = chord["tones"]

	# ---- the first face: drums and the low note
	var kick: bool = r["pulse"][at] == 1
	if kick:
		out.append({"v": "kick", "vel": (1.0 if at % 4 == 0 else 0.82) * (0.62 + 0.38 * drop)})
	var double := heat * 0.6 + drop * 0.4 > 0.5
	if rank >= 5:
		var kind := "clap" if colour else "rim"
		if (at == 4 or at == 12) if double else at == 8:
			out.append({"v": kind, "vel": 0.56 + drop * 0.44})
		elif double and at == 15 and drop > 0.72 and phrase_bar % 2 == 1:
			out.append({"v": kind, "vel": 0.34})
	if rank >= 13:
		var hats := spread(clampi(roundi(2.0 + drop * 5.0 + heat * 7.0), 2, 14), 16, 2)
		var side := (0.4 if at % 2 == 1 else -0.4) * space
		if hats[at] == 1:
			out.append({"v": "hat", "vel": 0.7 if at % 2 == 1 else 1.0, "open": at == 14 and drop > 0.6, "pan": side})
		if phrase_bar == 3 and at >= 12 and heat > 0.3:
			out.append({"v": "hat", "vel": 0.55, "open": false, "pan": -side, "late": 0.5})
	var low := in_window(chord["root"], 31)
	var bass_midi := -1
	if at == 0 or (cadence and at == 8):
		bass_midi = low
		out.append({"v": "bass", "midi": low, "len": 9.0 if int(r["pulse_beats"]) <= 2 else 6.0, "vel": 1.0, "slide": false})
	elif kick and at != 4 and at != 12:
		bass_midi = low + (7 if at >= 10 and drop > 0.5 else 0)
		out.append({"v": "bass", "midi": bass_midi, "len": 2.6, "vel": 0.78, "slide": false})
	elif heat > 0.45 and at == 14 and drop > 0.42:
		bass_midi = low + 12
		out.append({"v": "bass", "midi": bass_midi, "len": 1.2, "vel": 0.74, "slide": true})

	# ---- the third face: the chords
	var notes := voiced(chord)
	var pad := colour and heat > 0.2
	if at == 0 or (cadence and at == 8):
		out.append({"v": "keys", "notes": notes, "len": 8.0 if cadence else (6.0 if drop > 0.52 and rank >= 13 else 14.0), "vel": 1.0})
		if pad:
			out.append({"v": "pad", "notes": notes, "len": 8.0 if (cadence or falling) else 16.0, "vel": clampf((heat - 0.2) * 1.7, 0.0, 1.0)})
	elif drop > 0.52 and rank >= 13 and (at == 6 or at == 10) and not cadence:
		out.append({"v": "keys", "notes": notes, "len": 4.0, "vel": 0.78})

	# ---- the second face: the tune, and the small figure that runs under it
	var sung := -1
	if phrase_bar == 0 and at == 0:
		memory["onsets"] = 0
	var hook: PackedInt32Array = r["hook"]
	if hook[at] == 1:
		var cell: Array = p["cell"]
		var size := cell.size()
		var began := bar - phrase_bar # the bar this phrase began on
		var a := frac((began + 1) * PHI)
		var b := frac((began + 1) * ROOT2)
		var c := frac((began + 1) * ROOT3)
		var shift := 0 if a < 0.34 else (1 if a < 0.52 else (2 if a < 0.70 else (-1 if a < 0.86 else 0))) # the phrase moved along the scale
		var turn := floori(b * size) # where in the theme the phrase begins
		var i: int = memory.get("onsets", 0)
		memory["onsets"] = i + 1
		var q := int(cell[size - 1 - posmod(i + turn, size)]) if phrase_bar == 3 else int(cell[posmod(i + turn, size)]) # the fourth bar answers backwards
		q += shift
		var gap := -1
		for j in range(at + 1, 16):
			if hook[j] == 1:
				gap = j - at - 1
				break
		var closes := phrase_bar == 3 and gap < 0 # the last note of the phrase
		var strong := at % 8 == 0 or closes
		if not strong and i == floori(c * 24.0):
			q += 1 if floori(c * 48.0) % 2 == 1 else -1 # one note of the phrase, nudged
		if strong:
			for try: int in [q, q - 1, q + 1, q - 2, q + 2]:
				if tones.has((key + FIVE[posmod(try, 5)]) % 12):
					q = try
					break
		var midi: int = int(p["tonic"]) + FIVE[posmod(q, 5)] + 12 * floori(q / 5.0)
		if a >= 0.86 and heat > 0.3 and phrase_bar == 3:
			midi += 12 # now and then the answer comes an octave up
		while midi > 86:
			midi -= 12
		var length := 5.0 if closes else (2.0 if gap < 0 else minf(gap + 1.0, 3.0))
		var pan := sin(at / 16.0 * TAU) * space * 0.7
		sung = midi
		out.append({"v": "lead", "midi": midi, "len": length * 0.9, "vel": 1.0 if strong else 0.84, "pan": pan})
		memory["sung_k"] = k
		memory["sung_midi"] = midi
		if heat > 0.35 and at % 2 == 1 and frac((k + 1) * PHI) < heat * 0.3:
			out.append({"v": "lead", "midi": midi if midi + 12 > 91 else midi + 12, "len": 0.45, "vel": 0.42, "late": 0.5, "pan": -pan})
	if rank >= 13:
		var figure := spread(clampi(roundi(2.0 + float(p["marks"]) * 1.5 + heat * 9.0), 0, 16), 16, 1)
		if figure[at] == 1:
			var ladder: Array[int] = []
			var rung := 66
			var count: int = p["arp"]
			for n in count:
				var up := posmod(int(tones[n % tones.size()]) - rung, 12)
				rung += up if up != 0 else 12
				ladder.append(rung)
			var arp_midi := ladder[posmod(k, count)] # five or seven notes against sixteen steps: it never lines up twice running
			out.append({"v": "arp", "midi": arp_midi - 12 if arp_midi > 93 else arp_midi, "vel": 1.0 if at % 4 == 0 else 0.68,
				"pan": sin(k * 0.9) * (0.35 + 0.55 * space)})

	# ---- arriving and leaving
	if bar_in == 0 and at == 0:
		out.append({"v": "chime", "midi": int(p["tonic"]) + 12})
		if heat > 0.15 and k > 0:
			out.append({"v": "crash"})
	if leaving and at == 8 and heat > 0.15:
		out.append({"v": "rise", "len": 8.0})

	return {"k": k, "step": at, "bar": bar, "chord": chord["name"], "cadence": cadence, "events": out,
		"bright": bright, "space": space, "drop": drop, "heat": heat, "kick": kick, "tune": sung, "low": bass_midi}
