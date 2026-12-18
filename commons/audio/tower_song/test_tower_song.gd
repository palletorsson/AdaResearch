extends SceneTree
## Holds the game's song to the song of the three.js study, step for step.
## tower_song_reference.json is written by the study itself (make_godot_floors.mjs): 768 steps on seven runs,
## five of them staying on one floor and two going down a floor every four bars (29 to 31, and 211 round to 0).
##
##   <godot> --headless --path . --xr-mode off --log-file <log> --script res://commons/audio/tower_song/test_tower_song.gd
## Exit 0 when every step is the same, 1 when not. The log names the first steps that differ.

const Song := preload("res://commons/audio/tower_song/tower_song.gd")
const REFERENCE := "res://commons/audio/tower_song/tower_song_reference.json"
const TOLERANCE := 0.00011 # the reference is rounded to four places


func _initialize() -> void:
	var song := Song.new()
	if not song.load_floors():
		print("FAIL: no floors table")
		quit(1)
		return
	var reference := REFERENCE
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--reference="): # another reference, to see the check fail
			reference = a.trim_prefix("--reference=")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(reference))
	if not (data is Dictionary):
		print("FAIL: no reference")
		quit(1)
		return
	var checked := 0
	var wrong := 0
	var count := song.floors.size()
	for run: Dictionary in data["cases"]:
		var first := int(run["floor"])
		var every := int(run["every"])
		var memory := {}
		var steps: Array = run["steps"]
		for k in steps.size():
			var bar := k / 16
			var here := posmod(first + (bar / every if every > 0 else 0), count)
			var next := posmod(first + ((bar + 1) / every if every > 0 else 0), count)
			var where := {
				"floor": here, "bar_in": bar % every if every > 0 else bar,
				"leaving": next != here, "falling": next != here and next == posmod(here + 1, count),
			}
			var got := song.step(k, where, memory)
			var why := _differs(got, steps[k])
			checked += 1
			if not why.is_empty():
				wrong += 1
				if wrong <= 12:
					print("DIFFERS floor %d (run from %d, every %d) step %d: %s" % [here, first, every, k, why])
	# the point stays of length one whatever the gearing: the turns are turns
	for k in [0, 37, 500]:
		var r := song.read(float(k), 0.46, 6)
		if absf(float(r["length"]) - 1.0) > 1e-9:
			wrong += 1
			print("DIFFERS: the point has length %f at step %d" % [r["length"], k])
	print("the tower song: %d steps checked against the study, %d differ" % [checked, wrong])
	quit(0 if wrong == 0 and checked > 0 else 1)


func _differs(got: Dictionary, want: Array) -> String:
	if got["chord"] != want[0]:
		return "chord %s, the study has %s" % [got["chord"], want[0]]
	for pair in [["bright", 1], ["space", 2], ["drop", 3]]:
		if absf(float(got[pair[0]]) - float(want[pair[1]])) > TOLERANCE:
			return "%s %f, the study has %f" % [pair[0], got[pair[0]], want[pair[1]]]
	var events: Array = got["events"]
	var theirs: Array = want[4]
	if events.size() != theirs.size():
		return "%d events %s, the study has %d %s" % [events.size(), _kinds(events), theirs.size(), str(theirs.map(func(e): return e[0]))]
	for i in events.size():
		var mine := _flat(events[i])
		var other: Array = theirs[i]
		if mine.size() != other.size() or mine[0] != other[0]:
			return "event %d is %s, the study has %s" % [i, str(mine), str(other)]
		for j in range(1, mine.size()):
			if absf(float(mine[j]) - float(other[j])) > TOLERANCE:
				return "event %d is %s, the study has %s" % [i, str(mine), str(other)]
	return ""


func _kinds(events: Array) -> String:
	return str(events.map(func(e): return e["v"]))


## The same order of fields as FIELDS in make_godot_floors.mjs.
func _flat(e: Dictionary) -> Array:
	match e["v"]:
		"kick", "rim", "clap":
			return [e["v"], e["vel"]]
		"hat":
			return [e["v"], e["vel"], 1 if e["open"] else 0, e["pan"], e.get("late", 0.0)]
		"bass":
			return [e["v"], e["midi"], e["len"], e["vel"], 1 if e["slide"] else 0]
		"keys", "pad":
			var out: Array = [e["v"], e["len"], e["vel"]]
			out.append_array(Array(e["notes"]))
			return out
		"lead":
			return [e["v"], e["midi"], e["len"], e["vel"], e["pan"], e.get("late", 0.0)]
		"arp":
			return [e["v"], e["midi"], e["vel"], e["pan"]]
		"chime":
			return [e["v"], e["midi"]]
		"rise":
			return [e["v"], e["len"]]
	return [e["v"]]
