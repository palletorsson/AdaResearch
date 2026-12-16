@tool
extends Node3D
## Attached to VoidFloorBakedShell (.tscn).
## Does nothing during normal play or normal editor use.
## When opened in Godot Editor with ADA_AUTO_BAKE_LIGHTMAP=1, triggers Godot's native
## Vulkan LightmapGI baker automatically, saves the baked scene + .lmbake/.exr, and quits cleanly.

func _ready() -> void:
	if Engine.is_editor_hint() and OS.get_environment("ADA_AUTO_BAKE_LIGHTMAP") == "1":
		call_deferred("_auto_bake_in_editor")


func _auto_bake_in_editor() -> void:
	var ei: Object = Engine.get_singleton("EditorInterface")
	if ei == null:
		print("AUTO_BAKE_ERROR: EditorInterface unavailable")
		get_tree().quit(2)
		return
	var lm := get_node_or_null("VoidFloorLightmapGI") as LightmapGI
	if lm == null:
		print("AUTO_BAKE_ERROR: VoidFloorLightmapGI missing")
		get_tree().quit(3)
		return

	# Let Godot Editor finish filesystem scan & 3D toolbar setup
	for _i in range(45):
		await get_tree().process_frame

	print("AUTO_BAKE: Selecting VoidFloorLightmapGI...")
	ei.call("edit_node", lm)
	for _i in range(15):
		await get_tree().process_frame

	var base_ctrl := ei.call("get_base_control") as Control
	var bake_btn := _find_bake_button(base_ctrl)
	if bake_btn == null:
		print("AUTO_BAKE_ERROR: 'Bake Lightmaps' button not found in editor toolbar!")
		get_tree().quit(4)
		return

	print("AUTO_BAKE: Found button '", bake_btn.text, "' visible=", bake_btn.visible, " — triggering native Vulkan LightmapGI bake!")
	var t0 := Time.get_ticks_msec()
	bake_btn.pressed.emit()

	# Wait for LightmapGI bake to finish (Godot updates lm.light_data.lightmap_textures and writes .exr/.lmbake)
	var exr_path := ProjectSettings.globalize_path("res://commons/void/lightmap_study/void_floor_baked_shell.exr")
	var baked_ok := false
	for _step in range(360): # up to ~180s
		await get_tree().create_timer(0.5).timeout
		if lm.light_data != null and lm.light_data.lightmap_textures.size() > 0:
			baked_ok = true
			break
		if FileAccess.file_exists(exr_path) and FileAccess.get_file_as_bytes(exr_path).size() > 1024:
			await get_tree().create_timer(1.5).timeout
			baked_ok = true
			break

	var dt := (Time.get_ticks_msec() - t0) / 1000.0
	print("AUTO_BAKE: finished=", baked_ok, " elapsed_s=", snappedf(dt, 0.01), " exr_exists=", FileAccess.file_exists(exr_path))
	if lm.light_data != null:
		print("AUTO_BAKE: users=", lm.light_data.get_user_count(), " textures=", lm.light_data.lightmap_textures.size())
	ei.call("save_scene")
	for _i in range(10):
		await get_tree().process_frame
	print("AUTO_BAKE_DONE")
	get_tree().quit(0 if baked_ok else 5)


func _find_bake_button(n: Node) -> Button:
	if n is Button:
		var b := n as Button
		if b.text.strip_edges() == "Bake Lightmaps":
			return b
	for ch in n.get_children():
		var hit := _find_bake_button(ch)
		if hit != null:
			return hit
	return null
