extends SceneTree
## Step 3: Load the baked VoidFloorBakedShell (.tscn + .lmbake/.exr), mount live Floor 04
## (Point_Trace) dynamic exhibits inside it, capture the AFTER comparison views from the exact
## same cameras as BEFORE, export a viewable PNG of the baked lightmap atlas, and build a
## side-by-side comparison contact sheet!

const SCENE_PATH := "res://commons/void/lightmap_study/void_floor_baked_shell.tscn"
const BAKE_PATH := "res://commons/void/lightmap_study/void_floor_baked_shell.lmbake"
const SCRATCH_DIR := "C:/Users/palle/.gemini/antigravity/brain/a0f22026-ec66-4edb-9b30-d28c8895e261/scratch"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed := load(SCENE_PATH) as PackedScene
	if packed == null:
		print("ERROR: could not load ", SCENE_PATH)
		quit(1)
		return
	var shell := packed.instantiate() as Node3D
	root.add_child(shell)

	var lm := shell.get_node_or_null("VoidFloorLightmapGI") as LightmapGI
	if lm != null:
		if lm.light_data == null or lm.light_data.get_user_count() == 0:
			lm.light_data = load(BAKE_PATH) as LightmapGIData
		lm.visible = true
		var ld := lm.light_data
		print("AFTER_LIGHTMAP: data=", ld != null, " users=", ld.get_user_count() if ld != null else 0, " textures=", ld.lightmap_textures.size() if ld != null else 0)
		# Export viewable tone-mapped PNG of the real baked lightmap atlas!
		if ld != null and ld.lightmap_textures.size() > 0 and ld.lightmap_textures[0] != null:
			var t_arr: TextureLayered = ld.lightmap_textures[0]
			var w := t_arr.get_width()
			var h := t_arr.get_height()
			print("AFTER_ATLAS: layers=", t_arr.get_layers(), " size=", w, "x", h)
			var raw_img: Image = t_arr.get_layer_data(0)
			if raw_img != null:
				if raw_img.is_compressed():
					raw_img.decompress()
				var preview := Image.create(w, h, false, Image.FORMAT_RGB8)
				for py in range(h):
					for px in range(w):
						var c := raw_img.get_pixel(px, py)
						var r := pow(clampf((c.r * 1.4) / (1.0 + c.r * 1.4), 0.0, 1.0), 1.0 / 2.2)
						var g := pow(clampf((c.g * 1.4) / (1.0 + c.g * 1.4), 0.0, 1.0), 1.0 / 2.2)
						var b := pow(clampf((c.b * 1.4) / (1.0 + c.b * 1.4), 0.0, 1.0), 1.0 / 2.2)
						preview.set_pixel(px, py, Color(r, g, b, 1.0))
				var atlas_p := "%s/lm_atlas_layer0.png" % SCRATCH_DIR
				preview.save_png(atlas_p)
				print("SAVED_ATLAS_PNG=", atlas_p)

	# Mount live Floor 04 (Point_Trace) dynamic exhibits at y=0 (they automatically receive LightmapGI 3D probes!)
	var arch_script := load("res://commons/void/architecture.gd") as Script
	var tmp_building: Node3D = arch_script.new()
	tmp_building.set("stream_content", true)
	root.add_child(tmp_building)
	for _i in range(4):
		await process_frame
	var content: Node = tmp_building.get("content")
	content.call("load_floor", 4)
	for _i in range(6):
		await process_frame
	var f4_exhibits: Node3D = content.get("roots").get(4, null)
	if f4_exhibits != null:
		f4_exhibits.get_parent().remove_child(f4_exhibits)
		f4_exhibits.position = Vector3.ZERO
		shell.add_child(f4_exhibits)
	tmp_building.queue_free()

	var cam := Camera3D.new()
	cam.fov = 66.0
	shell.add_child(cam)
	cam.current = true

	var views := [
		["01_hall_wide",   Vector3(-12.5, 1.75,  4.8), Vector3(4.5, 1.45, -1.5)],
		["02_pillars_ne",  Vector3( 11.2, 1.70,  4.2), Vector3(4.2, 2.35,  6.8)],
		["03_central_bay", Vector3(  1.2, 1.72, -1.0), Vector3(6.8, 1.60,  3.2)],
	]
	for _i in range(8):
		await process_frame
	for v in views:
		cam.global_position = v[1]
		cam.look_at(v[2], Vector3.UP)
		for _j in range(5):
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		var p := "%s/lm_after_%s.png" % [SCRATCH_DIR, v[0]]
		img.save_png(p)
		print("SAVED_AFTER=", p)

	# Also capture pure BAKED-ONLY shot (turning WarmSun completely OFF -> 0 dynamic lights, 100% pure LightmapGI!)
	var sun := shell.get_node_or_null("WarmSun") as DirectionalLight3D
	if sun != null:
		sun.visible = false
	for _j in range(5):
		await process_frame
	cam.global_position = views[0][1]
	cam.look_at(views[0][2], Vector3.UP)
	for _j in range(5):
		await process_frame
	var pure_img := root.get_viewport().get_texture().get_image()
	var pure_p := "%s/lm_pure_baked_01_hall_wide.png" % SCRATCH_DIR
	pure_img.save_png(pure_p)
	print("SAVED_PURE_BAKED=", pure_p)

	quit(0)
