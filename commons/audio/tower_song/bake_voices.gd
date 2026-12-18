extends SceneTree
## Bakes the voices of the tower song to WAV files, once. The game plays the files; it makes no sound itself.
##
## Why files: the clock on the wrist makes each sample in GDScript while it plays, and below floor 48 it cannot
## keep up (forum 261218-vhog1). A file costs nothing while it plays, on the headset too.
##
## The recipes are those of the three.js study (ada_encyclopedia/public/studies/nd-clock/sound.mjs): the same
## oscillators, filters and envelopes, written out by hand. One note is baked every few semitones and the player
## turns it to the pitch it needs. Every file begins with LEAD seconds of silence: the player starts inside
## that silence, so a note lands on its step and not on the next block of the sound card.
##
## Run (about two minutes), then let the editor import the folder:
##   <godot> --headless --path . --xr-mode off --script res://commons/audio/tower_song/bake_voices.gd

const OUT := "res://commons/audio/tower_song/samples"
const LEAD := 0.06
const STEP := 0.15625
const HI := 32000.0 # drums, bell, the tune and the small figure
const LO := 24000.0 # the low note, the keys and the pad: nothing in them lies above 6 kHz
const QUIET := 0.0008

var rng := RandomNumberGenerator.new()
var white := PackedFloat32Array()
var index := {}
var started := 0


func _initialize() -> void:
	started = Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	rng.seed = 12
	white.resize(int(HI * 1.5))
	for i in white.size():
		white[i] = rng.randf() * 2.0 - 1.0
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	if only.is_empty() or only == "drums":
		_drums()
	if only.is_empty() or only == "bass":
		for midi in range(32, 54, 3):
			_bass(midi, 0.1, "a")
			_bass(midi, 0.6, "b")
		for midi in range(44, 54, 3):
			_bass_slide(midi, 0.1, "a")
			_bass_slide(midi, 0.6, "b")
	if only.is_empty() or only == "keys":
		for midi in [57, 62, 67, 72, 77]:
			_keys(midi)
		for midi in [57, 61, 65, 69, 73, 77]:
			_pad_loop(midi)
	if only.is_empty() or only == "bell":
		for midi in [59, 64, 69, 74, 79, 84, 89]:
			_bell(midi)
	if only.is_empty() or only == "lead":
		for midi in range(58, 92, 3):
			_lead(midi, 0.45, "mid")
			_lead(midi, 0.8, "deep")
	if only.is_empty() or only == "arp":
		for midi in range(68, 94, 4):
			_arp(midi, 0.25, "a")
			_arp(midi, 0.75, "b")
	if only.is_empty():
		var f := FileAccess.open(OUT + "/index.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"lead": LEAD, "step": STEP, "voices": index}, "\t") + "\n")
		f.close()
	print("baked %d files in %.1f s" % [index.size(), (Time.get_ticks_msec() - started) / 1000.0])
	quit()


# ---------------------------------------------------------------------------------------------- small parts

static func hertz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


func blank(rate: float, seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(rate * (LEAD + seconds)))
	return b


## The browser's envelope: up to `peak` in `attack`, down to nearly nothing by `end`. With `hold`, it stays up
## until then first. Times are seconds after the onset; the onset is at `at` seconds after the lead-in.
func env(rate: float, n: int, peak: float, attack: float, end: float, hold: float = 0.0, at: float = 0.0) -> PackedFloat32Array:
	var g := PackedFloat32Array()
	g.resize(n)
	var top := maxf(peak, 0.0009)
	var kept := maxf(peak * 0.84, 0.0009)
	var first := int((LEAD + at) * rate)
	for i in range(first, n):
		var t := (i - first) / rate
		if t < attack:
			g[i] = QUIET + (top - QUIET) * t / attack
		elif hold > attack and t < hold:
			g[i] = top + (kept - top) * (t - attack) / (hold - attack)
		elif t < end:
			var from := kept if hold > attack else top
			var began := hold if hold > attack else attack
			g[i] = from * pow(QUIET / from, (t - began) / (end - began))
		elif t < end + 0.004:
			g[i] = QUIET * (1.0 - (t - end) / 0.004) # the oscillator stops: let it go without a click
		else:
			break
	return g


## The browser's filter. kind 0 lowpass and 1 highpass take q in decibels, as the browser does; 2 is a
## bandpass with a plain q. With f1 the frequency goes from f0 to f1 by equal ratios in the first `sweep` seconds.
func biquad(x: PackedFloat32Array, rate: float, kind: int, f0: float, q: float, f1: float = -1.0, sweep: float = 0.0, at: float = 0.0) -> PackedFloat32Array:
	var n := x.size()
	var y := PackedFloat32Array()
	y.resize(n)
	var first := int((LEAD + at) * rate)
	var b0 := 0.0
	var b1 := 0.0
	var b2 := 0.0
	var a1 := 0.0
	var a2 := 0.0
	var x1 := 0.0
	var x2 := 0.0
	var y1 := 0.0
	var y2 := 0.0
	var last_f := -1.0
	var top := rate * 0.49
	for i in range(first, n):
		if (i - first) % 8 == 0:
			var f := f0
			if f1 > 0.0:
				var t := (i - first) / rate
				f = f1 if t >= sweep else f0 * pow(f1 / f0, t / sweep)
			f = minf(f, top)
			if f != last_f:
				last_f = f
				var w := TAU * f / rate
				var c := cos(w)
				var alpha := sin(w) / (2.0 * q) if kind == 2 else sin(w) / (2.0 * pow(10.0, q / 20.0))
				var a0 := 1.0 + alpha
				a1 = -2.0 * c / a0
				a2 = (1.0 - alpha) / a0
				if kind == 0:
					b0 = (1.0 - c) / 2.0 / a0
					b1 = (1.0 - c) / a0
					b2 = b0
				elif kind == 1:
					b0 = (1.0 + c) / 2.0 / a0
					b1 = -(1.0 + c) / a0
					b2 = b0
				else:
					b0 = alpha / a0
					b1 = 0.0
					b2 = -alpha / a0
		var s := x[i]
		var o := b0 * s + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
		x2 = x1
		x1 = s
		y2 = y1
		y1 = o
		y[i] = o
	return y


## Noise from the one noise buffer, beginning `at` seconds after the onset and `skip` seconds into the buffer.
func hiss(rate: float, n: int, at: float, length: float, skip: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(n)
	var first := int((LEAD + at) * rate)
	var from := int(skip * HI)
	var count := mini(int(length * rate), n - first)
	var ratio := HI / rate
	for i in count:
		b[first + i] = white[int(from + i * ratio) % white.size()]
	return b


func triangle(phase: float) -> float:
	return 1.0 - 4.0 * absf(fposmod(phase + 0.25, 1.0) - 0.5)


func add(to: PackedFloat32Array, part: PackedFloat32Array, gain: PackedFloat32Array) -> void:
	var n := mini(to.size(), mini(part.size(), gain.size()))
	for i in n:
		if gain[i] != 0.0:
			to[i] += part[i] * gain[i]


## Written at nine tenths of full scale. `ref` is the level the browser gives this voice at full strength:
## the player multiplies by gain * wanted / ref and so gets the browser's own level back.
func save(name: String, x: PackedFloat32Array, rate: float, more: Dictionary) -> void:
	var peak := 0.0
	for v in x:
		peak = maxf(peak, absf(v))
	var scale := 0.9 / peak if peak > 0.0 else 1.0
	var bytes := PackedByteArray()
	bytes.resize(x.size() * 2)
	for i in x.size():
		bytes.encode_s16(i * 2, clampi(roundi(x[i] * scale * 32767.0), -32768, 32767))
	var f := FileAccess.open("%s/%s.wav" % [OUT, name], FileAccess.WRITE)
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + bytes.size())
	f.store_buffer("WAVEfmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(1)
	f.store_32(int(rate))
	f.store_32(int(rate) * 2)
	f.store_16(2)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(bytes.size())
	f.store_buffer(bytes)
	f.close()
	var entry := {"rate": rate, "frames": x.size(), "gain": snappedf(1.0 / scale, 0.00001)}
	entry.merge(more)
	index[name] = entry
	print("  %s  %.2f s" % [name, x.size() / rate])


# ---------------------------------------------------------------------------------------------- drums

func _drums() -> void:
	for hard in [0.0, 1.0]:
		var heat: float = hard
		var long := 0.21 + 0.09 * (1.0 - heat)
		var x := blank(HI, long + 0.05)
		var n := x.size()
		var body := PackedFloat32Array()
		body.resize(n)
		var click := PackedFloat32Array()
		click.resize(n)
		var first := int(LEAD * HI)
		var p := 0.0
		var q := 0.0
		for i in range(first, n):
			var t := (i - first) / HI
			var f := 36.0
			if t < 0.038:
				f = 152.0 * pow(48.0 / 152.0, t / 0.038)
			elif t < 0.18:
				f = 48.0 * pow(36.0 / 48.0, (t - 0.038) / 0.142)
			p += f / HI
			body[i] = sin(TAU * p)
			if t < 0.02:
				var cf := 2400.0 * pow(280.0 / 2400.0, t / 0.014) if t < 0.014 else 280.0
				q += cf / HI
				click[i] = triangle(q)
		add(x, body, env(HI, n, 0.95 * (0.8 + 0.2 * heat), 0.003, long))
		add(x, click, env(HI, n, 0.24 * (0.55 + 0.45 * heat), 0.001, 0.016))
		save("kick_hard" if hard > 0.5 else "kick_soft", x, HI, {"ref": 1.0})

	var rim := blank(HI, 0.08)
	var rn := rim.size()
	var tone := PackedFloat32Array()
	tone.resize(rn)
	for i in range(int(LEAD * HI), rn):
		tone[i] = triangle(1750.0 * (i - int(LEAD * HI)) / HI)
	add(rim, tone, env(HI, rn, 0.26, 0.001, 0.024))
	add(rim, biquad(hiss(HI, rn, 0.0, 0.06, 0.31), HI, 2, 2600.0, 2.0), env(HI, rn, 0.2, 0.001, 0.05))
	save("rim", rim, HI, {"ref": 1.0})

	var clap := blank(HI, 0.24)
	var cn := clap.size()
	var offs := [0.0, 0.008, 0.017, 0.025]
	for b in 4:
		var tail := b == 3
		var off: float = offs[b]
		var band := biquad(hiss(HI, cn, off, 0.2, 0.11 + 0.23 * b), HI, 2, (2350.0 if tail else 1550.0) + 0.5 * 850.0, 0.9 if tail else 1.4, -1.0, 0.0, off)
		add(clap, band, env(HI, cn, 0.36 if tail else 0.24, 0.0025, 0.17 if tail else 0.028, 0.0, off))
	var thud := PackedFloat32Array()
	thud.resize(cn)
	var tp := 0.0
	for i in range(int(LEAD * HI), cn):
		var t := (i - int(LEAD * HI)) / HI
		if t > 0.1:
			break
		tp += (215.0 * pow(132.0 / 215.0, t / 0.065) if t < 0.065 else 132.0) / HI
		thud[i] = triangle(tp)
	add(clap, thud, env(HI, cn, 0.25, 0.001, 0.085))
	save("clap", clap, HI, {"ref": 1.0})

	var hat := blank(HI, 0.06)
	add(hat, biquad(hiss(HI, hat.size(), 0.0, 0.046, 0.47), HI, 1, 9100.0, 0.7), env(HI, hat.size(), 0.16, 0.001, 0.036))
	save("hat", hat, HI, {"ref": 0.16})
	var open := blank(HI, 0.2)
	add(open, biquad(hiss(HI, open.size(), 0.0, 0.17, 0.83), HI, 1, 6800.0, 0.7), env(HI, open.size(), 0.22, 0.001, 0.16))
	save("hat_open", open, HI, {"ref": 0.22})

	var crash := blank(HI, 1.08)
	add(crash, biquad(hiss(HI, crash.size(), 0.0, 1.05, 0.05), HI, 1, 5400.0, 0.7), env(HI, crash.size(), 0.15, 0.012, 1.0))
	save("crash", crash, HI, {"ref": 0.15})

	var length := 8.0 * STEP
	var rise := blank(HI, length + 0.06)
	var swept := biquad(hiss(HI, rise.size(), 0.0, length + 0.04, 0.6), HI, 2, 320.0, 2.6, 4800.0, length)
	var up := PackedFloat32Array()
	up.resize(rise.size())
	for i in range(int(LEAD * HI), rise.size()):
		var t := (i - int(LEAD * HI)) / HI
		if t < length - 0.02:
			up[i] = 0.001 * pow(140.0, t / (length - 0.02))
		elif t < length + 0.02:
			up[i] = 0.14 * pow(0.001 / 0.14, (t - length + 0.02) / 0.04)
	add(rise, swept, up)
	save("rise", rise, HI, {"ref": 0.14})

	# the dust that lies on everything: four seconds that join end to start
	var n := int(HI * 4.0)
	var grain := PackedFloat32Array()
	grain.resize(n * 2)
	var pops := PackedFloat32Array()
	pops.resize(n * 2)
	for i in n:
		grain[i] = rng.randf() * 2.0 - 1.0
		grain[i + n] = grain[i]
	for k in 34:
		var at := rng.randi_range(0, n - 60)
		var size := 0.08 + pow(rng.randf(), 3.0) * 0.9
		for i in 40:
			var v := size * (rng.randf() * 2.0 - 1.0) * exp(-i / 6.0)
			pops[at + i] += v
			pops[at + i + n] += v
	# filtered twice round, and the second round kept: the filters are then already running where it joins
	var soft := _plain(grain, HI, 2, 2400.0, 0.4)
	var sharp := _plain(pops, HI, 1, 1200.0, 0.7)
	var dust := PackedFloat32Array()
	dust.resize(n)
	for i in n:
		dust[i] = soft[i + n] + 4.0 * sharp[i + n]
	save("dust", dust, HI, {"ref": 1.0, "loop": true})


## A filter from the first sample on, for a buffer without a lead-in.
func _plain(x: PackedFloat32Array, rate: float, kind: int, f: float, q: float) -> PackedFloat32Array:
	return biquad(x, rate, kind, f, q, -1.0, 0.0, -LEAD)


# ---------------------------------------------------------------------------------------------- pitched voices

## One falling ramp a period, with its corner rounded so that it does not fold back below the top of the band.
## `phases` and `steps` hold one entry a saw; the sum of all of them, each times its share, is added to `to`.
func saws(to: PackedFloat32Array, rate: float, freqs: PackedFloat64Array, shares: PackedFloat32Array, seconds: float, shake_from: float = -1.0, slide: float = 0.0) -> void:
	var first := int(LEAD * rate)
	var last := mini(to.size(), first + int(seconds * rate))
	var count := freqs.size()
	var phase := PackedFloat64Array()
	phase.resize(count)
	phase.fill(0.5) # at zero and rising, all together, as the browser starts them
	for i in range(first, last):
		var t := (i - first) / rate
		var bend := 1.0
		if shake_from >= 0.0 and t > shake_from: # a long note starts to waver
			bend = pow(2.0, 12.0 * minf((t - shake_from) / 0.14, 1.0) * sin(TAU * 5.6 * (t - shake_from)) / 1200.0)
		if slide > 0.0 and t < slide: # it comes up from an octave below
			bend *= pow(2.0, t / slide - 1.0)
		var sum := 0.0
		for j in count:
			var dt := freqs[j] * bend / rate
			var p := phase[j] + dt
			if p >= 1.0:
				p -= 1.0
			phase[j] = p
			var v := 2.0 * p - 1.0
			if p < dt:
				var a := p / dt
				v -= a + a - a * a - 1.0
			elif p > 1.0 - dt:
				var a := (p - 1.0) / dt
				v -= a * a + a + a + 1.0
			sum += v * shares[j]
		to[i] = sum


func _bass(midi: int, open: float, tag: String) -> void:
	var f := hertz(midi)
	var length := 9.0 * STEP
	var x := blank(LO, length + 0.05)
	var n := x.size()
	var saw := PackedFloat32Array()
	saw.resize(n)
	saws(saw, LO, PackedFloat64Array([f * 2.0]), PackedFloat32Array([0.7]), length + 0.03)
	saw = biquad(saw, LO, 0, 700.0 + open * 1500.0 * 0.9, 1.6, 460.0 + open * 300.0, 0.15)
	var first := int(LEAD * LO)
	for i in range(first, mini(n, first + int((length + 0.03) * LO))):
		saw[i] += 0.62 * sin(TAU * f * (i - first) / LO) # the sine is the weight
	add(x, saw, env(LO, n, 0.2, 0.005, length, length * 0.35))
	save("bass_%s_%d" % [tag, midi], x, LO, {"ref": 0.2, "midi": midi, "length": length})


func _bass_slide(midi: int, open: float, tag: String) -> void:
	var f := hertz(midi)
	var length := 1.2 * STEP
	var x := blank(LO, length + 0.05)
	var n := x.size()
	var saw := PackedFloat32Array()
	saw.resize(n)
	saws(saw, LO, PackedFloat64Array([f * 2.0]), PackedFloat32Array([0.7]), length + 0.03, -1.0, 0.06)
	saw = biquad(saw, LO, 0, 700.0 + open * 1500.0 * 0.74, 1.6, 460.0 + open * 300.0, 0.15)
	var first := int(LEAD * LO)
	var p := 0.0
	for i in range(first, mini(n, first + int((length + 0.03) * LO))):
		var t := (i - first) / LO
		p += f * (pow(2.0, t / 0.06 - 1.0) if t < 0.06 else 1.0) / LO
		saw[i] += 0.62 * sin(TAU * p)
	add(x, saw, env(LO, n, 0.2, 0.005, length, length * 0.35))
	save("slide_%s_%d" % [tag, midi], x, LO, {"ref": 0.2, "midi": midi, "length": length})


## An electric piano: a sine that rings, and a tine an octave up that does not. It shakes a little.
func _keys(midi: int) -> void:
	var f := hertz(midi)
	var length := 2.2
	var x := blank(LO, length + 0.05)
	var n := x.size()
	var body := env(LO, n, 0.21, 0.006, length)
	var tine := env(LO, n, 0.09, 0.002, 0.11)
	var first := int(LEAD * LO)
	for i in range(first, n):
		var t := (i - first) / LO
		var v := sin(TAU * f * t) * body[i]
		if t < 0.13:
			v += triangle(2.0 * f * t) * tine[i]
		x[i] = v * (0.82 + 0.16 * sin(TAU * 4.2 * t))
	x = biquad(x, LO, 0, 2800.0, 0.7)
	save("keys_%d" % midi, x, LO, {"ref": 0.21, "midi": midi, "length": length, "fall": 20.0 * log(QUIET / 0.21) / log(10.0) / (length - 0.006)})


## One saw, a quarter of a second that joins end to start. The player lays two or three of them a few
## hundredths of a semitone apart, as the browser does with oscillators.
func _pad_loop(midi: int) -> void:
	var frames := int(LO * 0.25)
	var periods := roundi(hertz(midi) * frames / LO)
	var f := periods * LO / frames
	var x := PackedFloat32Array()
	x.resize(frames + int(LEAD * LO))
	saws(x, LO, PackedFloat64Array([f]), PackedFloat32Array([1.0]), 0.25)
	save("pad_%d" % midi, x.slice(int(LEAD * LO)), LO, {"ref": 1.0, "hertz": f, "loop": true})


## A struck bell: one sine that rings, and a second that shakes its pitch for an instant.
func _bell(midi: int) -> void:
	var f := hertz(midi)
	var ring := 1.27
	var level := 0.4
	var x := blank(HI, ring + 0.04)
	var n := x.size()
	var loud := env(HI, n, level, 0.004, ring)
	var second := env(HI, n, level * 0.22, 0.003, 0.12)
	var first := int(LEAD * HI)
	var p := 0.0
	for i in range(first, n):
		var t := (i - first) / HI
		var depth := 0.0
		if t < 0.09:
			depth = f * 2.5 * pow(0.02 / 2.5, t / 0.09)
		elif t < 0.12:
			depth = f * 0.02
		p += (f + depth * sin(TAU * f * 3.5 * t)) / HI
		var v := sin(TAU * p) * loud[i]
		if t < 0.14:
			v += sin(TAU * 2.0 * f * t) * second[i]
		x[i] = v
	save("bell_%d" % midi, x, HI, {"ref": level, "midi": midi, "length": ring, "fall": 20.0 * log(QUIET / level) / log(10.0) / (ring - 0.004)})


## Stacked saws for the tune below the middle of the tower: five at `heat` 0.45, seven at 0.8, and one an octave up.
func _lead(midi: int, heat: float, tag: String) -> void:
	var f := hertz(midi)
	var length := 4.5 * STEP
	var end := length + 0.06
	var count := 7 if heat > 0.6 else 5
	var wide := 7.0 + 16.0 * heat
	var x := blank(HI, end + 0.04)
	var n := x.size()
	var freqs := PackedFloat64Array()
	var shares := PackedFloat32Array()
	for j in count:
		freqs.append(f * pow(2.0, (float(j) / (count - 1) - 0.5) * 2.0 * wide / 1200.0))
		shares.append(1.0 / sqrt(count))
	freqs.append(f * 2.0)
	shares.append(0.22)
	var raw := PackedFloat32Array()
	raw.resize(n)
	saws(raw, HI, freqs, shares, end + 0.02, 0.16)
	raw = biquad(raw, HI, 0, 1200.0 + 0.5 * 5200.0 + heat * 3000.0, 3.2, 700.0 + 0.5 * 1900.0 + heat * 3200.0, 0.17)
	add(x, raw, env(HI, n, 0.24, 0.005, end, length - 0.05))
	save("lead_%s_%d" % [tag, midi], x, HI, {"ref": 0.24, "midi": midi, "length": length})


## The small figure under the tune.
func _arp(midi: int, heat: float, tag: String) -> void:
	var x := blank(HI, 0.16)
	var n := x.size()
	var raw := PackedFloat32Array()
	raw.resize(n)
	saws(raw, HI, PackedFloat64Array([hertz(midi)]), PackedFloat32Array([1.0]), 0.15)
	raw = biquad(raw, HI, 0, 1400.0 + 0.5 * 2600.0 + heat * 3600.0, 3.0, 900.0 + heat * 1500.0, 0.11)
	add(x, raw, env(HI, n, 0.2, 0.004, 0.13))
	save("arp_%s_%d" % [tag, midi], x, HI, {"ref": 0.2, "midi": midi, "length": 0.13})
