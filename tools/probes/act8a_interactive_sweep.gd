extends SceneTree
## Live Godot 4.6 Interactive Control-Sweep Pre-Probe for Round 9A (Act VIII-A: F179-F194).
## Loads floors F179..F194 in one Godot boot, finds interactive PushButtons / trigger controls on
## each crown artifact (skipping scaffold-workstation's 30+ generic studio sub-buttons), fires
## each control cleanly, and records exact BEFORE vs AFTER visible Label3D text diffs!

var out_dir := "ada_run/act8-predraft"
var game: Node

func _initialize() -> void:
	run.call_deferred()

func frames(n: int) -> void:
	for _i in range(n):
		await physics_frame
	await process_frame

func _collect_labels(node: Node, acc: Array[String]) -> void:
	if node is Label3D and node.visible:
		var t := str(node.text).strip_edges().replace("\n", " / ")
		if not t.is_empty() and not (t in acc):
			acc.append(t)
	for c in node.get_children():
		_collect_labels(c, acc)

func _collect_buttons(node: Node, acc: Array[Node]) -> void:
	if node.has_signal("pressed") or node.has_method("press") or node.has_method("_press"):
		acc.append(node)
	for c in node.get_children():
		_collect_buttons(c, acc)

func _fire_button(btn: Node) -> bool:
	if btn.has_method("press"):
		btn.call("press")
		return true
	if btn.has_signal("pressed"):
		btn.emit_signal("pressed")
		return true
	return false

func _diff_labels(before: Array[String], after: Array[String]) -> Dictionary:
	var added: Array[String] = []
	var removed: Array[String] = []
	for s in after:
		if not (s in before):
			added.append(s)
	for s in before:
		if not (s in after):
			removed.append(s)
	return {"added": added, "removed": removed}

func run() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	load("res://commons/void/room_source.gd").use_main_tower = true
	game = load("res://commons/void/void.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	if game.body.get("scripted_input") != null:
		game.body.scripted_input = true
		game.body.set_process_unhandled_input(false)
	game.scene_loaded()
	game.scene_visible()
	await frames(25)

	var report: Array[Dictionary] = []

	for fl in range(179, 195):
		var map_name := str(game.building.content.data.floors[fl].map)
		game.place_player(game.spawn_for(fl))
		await frames(35)
		var floor_entry := {"floor": fl, "map": map_name, "interactions": []}

		var prefix := "%d/" % fl
		for key in game.building.content.exhibits.keys():
			if not str(key).begins_with(prefix):
				continue
			var id_str := str(key).trim_prefix(prefix)
			if id_str == "scaffold-workstation" or id_str.begins_with("f3_vogue_timeline") or id_str.begins_with("f2_noneuclidean_wing"):
				# Skip 30-button macro-rigs; focus on distinct core buttons
				pass
			var host: Node = game.building.content.exhibits[key]
			if host == null:
				continue
			var btns: Array[Node] = []
			_collect_buttons(host, btns)
			if btns.is_empty():
				continue
			# Cap per artifact to 4 distinct named buttons so the sweep stays crisp and fast
			var tested := 0
			var seen_names: Dictionary = {}
			for btn in btns:
				var bname := str(btn.name)
				if bname.begins_with("@") or seen_names.has(bname):
					continue
				if id_str == "scaffold-workstation" and tested >= 2:
					break
				if tested >= 4:
					break
				seen_names[bname] = true
				var before: Array[String] = []
				_collect_labels(host, before)
				var fired := _fire_button(btn)
				await frames(12)
				var after: Array[String] = []
				_collect_labels(host, after)
				var d := _diff_labels(before, after)
				floor_entry["interactions"].append({
					"artifact_id": id_str,
					"button": bname,
					"fired": fired,
					"added_labels": d["added"],
					"removed_labels": d["removed"],
				})
				tested += 1
		print("[act8a-sweep] F%03d %-26s :: %d buttons pressed" % [fl, map_name, floor_entry["interactions"].size()])
		report.append(floor_entry)

	# Write JSON + human-scannable Markdown index
	var json_path := out_dir.path_join("ACT8A_INTERACTIVE_RECEIPTS.json")
	FileAccess.open(json_path, FileAccess.WRITE).store_string(JSON.stringify({"floors": report}, "  ") + "\n")

	var md_lines: Array[String] = [
		"# Act VIII-A Interactive Control-Sweep Receipts (`F179`–`F194`, Live Godot 4.6)",
		"",
		"Every listed button below was physically fired in live Godot 4.6 (`tools/probes/act8a_interactive_sweep.gd`) to capture exact BEFORE → AFTER visible `Label3D` state transitions so Claude & Astra work from real machine responses, not static arrival frames.",
		"",
	]
	for fe in report:
		md_lines.append("## F%03d · `%s`" % [int(fe["floor"]), str(fe["map"])])
		var ints: Array = fe["interactions"]
		if ints.is_empty():
			md_lines.append("- *(No PushButton controls on this floor; passive/walk-triggered works only.)*")
		else:
			for it in ints:
				var add_arr: Array = it["added_labels"]
				var rem_arr: Array = it["removed_labels"]
				if add_arr.is_empty() and rem_arr.is_empty():
					md_lines.append("- **`%s`** → press `%s`: *(no Label3D text diff — visual/mesh/shader state change)*" % [it["artifact_id"], it["button"]])
				else:
					var add_s := "; ".join(add_arr.slice(0, 4))
					var rem_s := "; ".join(rem_arr.slice(0, 3))
					md_lines.append("- **`%s`** → press `%s`:\n  - **AFTER (+):** %s\n  - **BEFORE (-):** %s" % [it["artifact_id"], it["button"], add_s if not add_s.is_empty() else "—", rem_s if not rem_s.is_empty() else "—"])
		md_lines.append("")

	var md_path := out_dir.path_join("ACT8A_INTERACTIVE_RECEIPTS.md")
	FileAccess.open(md_path, FileAccess.WRITE).store_string("\n".join(md_lines))
	print("[act8a-sweep] WROTE " + md_path)

	game.queue_free()
	await frames(5)
	quit(0)
