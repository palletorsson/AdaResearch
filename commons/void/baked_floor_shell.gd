extends RefCounted
## Mounts the reusable GPU-baked LightmapGI architectural shell (void_floor_baked_shell.tscn + .lmbake)
## onto a standard 42x18x6 m Void Tower storey while preserving all procedural StaticBody3D colliders,
## PillarGuards, ShaftMarkers, CornerLandings, and FloorStream visibility culling.

const SHELL_SCENE_PATH := "res://commons/void/lightmap_study/void_floor_baked_shell.tscn"
const BAKED_FLOORS := [4] # Point_Trace live baked-lightmap test floor


static func mount_if_enabled(building: Node3D) -> void:
	if not str(building.get("trial_id")).is_empty():
		return
	if not ResourceLoader.exists(SHELL_SCENE_PATH):
		return
	var packed := load(SHELL_SCENE_PATH) as PackedScene
	if packed == null:
		return
	var levels: Array = building.get("spec").get("levels", [])
	var floors: Array = building.get("floors")
	var detail_map: Dictionary = building.get("floor_details")
	for floor_idx: int in BAKED_FLOORS:
		if floor_idx <= 0 or floor_idx >= levels.size() or floor_idx >= floors.size():
			continue
		_mount_on_floor(building, packed, floor_idx, float(levels[floor_idx]), floors[floor_idx] as Node3D, detail_map.get(floor_idx, null) as Node3D)


static func _mount_on_floor(
	building: Node3D,
	packed: PackedScene,
	floor_idx: int,
	floor_y: float,
	floor_root: Node3D,
	detail_root: Node3D
) -> void:
	var host: Node3D = detail_root if detail_root != null else building.call("detail_root", floor_idx)
	var shell := packed.instantiate() as Node3D
	shell.name = "BakedLightmapShell_F%02d" % floor_idx
	shell.position = Vector3(0.0, floor_y, 0.0)
	shell.set_meta("void_baked_shell_floor", floor_idx)

	# Strip standalone study WorldEnvironment & WarmSun so Void's SkyAtmosphere owns sky/sun/fog.
	for rm_name in ["WorldEnvironment", "WarmSun"]:
		var n := shell.get_node_or_null(rm_name)
		if n != null:
			shell.remove_child(n)
			n.free()

	# Disable baked-only OmniLight3Ds anywhere in shell -> 0.0 ms runtime cost (bounce stays in .lmbake!)
	# and apply sub-centimeter anti-Z-fight offsets to ceiling slab & main downstand beams.
	_prepare_shell_nodes(shell)

	var lm := shell.get_node_or_null("VoidFloorLightmapGI") as LightmapGI
	if lm != null:
		lm.visible = true

	host.add_child(shell)

	# Hide ONLY duplicate procedural visual meshes on Floor n (keep ALL StaticBody3D colliders, PillarGuards & landings intact!).
	if floor_root != null:
		for ch in floor_root.get_children():
			var nm := str(ch.name)
			if nm.begins_with("Slab") or nm.begins_with("ShaftLip"):
				_hide_visual_meshes_only(ch)
	if detail_root != null:
		for ch in detail_root.get_children():
			if ch == shell:
				continue
			var nm := str(ch.name)
			if nm.begins_with("Column") or nm == "PillarArticulationLayers":
				_hide_visual_meshes_only(ch)


static func _prepare_shell_nodes(node: Node) -> void:
	for ch in node.get_children():
		if ch is OmniLight3D:
			(ch as OmniLight3D).visible = false
		elif ch is MeshInstance3D:
			var nm := str(ch.name)
			if nm.begins_with("CeilingSlab_"):
				# Sit 8 mm below Floor(n-1)'s slab so Floor(n-1) top surface never Z-fights while Floor n soffit is 100% baked!
				(ch as Node3D).position.y -= 0.008
			elif nm.begins_with("DownstandBeam_"):
				# Wrap StoreyDetails(n-1)'s unbaked downstand beam cleanly by ~4 mm with zero Z-fighting.
				(ch as Node3D).scale = Vector3(1.001, 1.012, 1.02)
		_prepare_shell_nodes(ch)


static func _hide_visual_meshes_only(node: Node) -> void:
	if node is MeshInstance3D or node is MultiMeshInstance3D:
		(node as Node3D).visible = false
	for ch in node.get_children():
		_hide_visual_meshes_only(ch)
