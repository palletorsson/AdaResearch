extends SceneTree
## Live Godot 4.6 Vulkan verification probe for Developmental Object Lineage #1:
## The Evolving Fire Extinguisher (Forces pink fading liquid -> HL2:Ep3 Isosurface Foam -> Boolean Carve).
## Captures 4 real Vulkan PNGs and writes quantitative PASS/FAIL receipts to checks.json.

const ExtinguisherScene = preload("res://commons/artifacts/fire_extinguisher/extinguisher_tool.tscn")

var _out_dir := "res://doc/book/iterations/2026-11-26-extinguisher-evolution"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out_dir = arg.substr(6)
	call_deferred("_run")

func _run() -> void:
	var abs_out := ProjectSettings.globalize_path(_out_dir) if _out_dir.begins_with("res://") else _out_dir
	DirAccess.make_dir_recursive_absolute(abs_out)

	var scene := Node3D.new()
	scene.name = "ExtinguisherEvolutionLab"
	root.add_child(scene)
	current_scene = scene

	# Bright moody HL2:Ep3 overcast courtyard atmosphere + lighting
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.24, 0.27, 0.30)
	sky_mat.sky_horizon_color = Color(0.76, 0.75, 0.71)
	sky_mat.ground_bottom_color = Color(0.22, 0.23, 0.25)
	sky_mat.ground_horizon_color = Color(0.55, 0.56, 0.57)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.22
	env_node.environment = env
	scene.add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	scene.add_child(sun)

	var fill := OmniLight3D.new()
	fill.position = Vector3(-2.0, 3.2, 3.0)
	fill.omni_range = 14.0
	fill.light_energy = 0.65
	fill.light_color = Color(0.95, 0.88, 0.96)
	scene.add_child(fill)

	# Concrete courtyard floor + back wall + left wall (collision layer 1)
	var concrete := _mat(Color(0.56, 0.57, 0.58), 0.84, 0.04)
	var wall_mat := _mat(Color(0.64, 0.65, 0.66), 0.88, 0.02)
	var trim_mat := _mat(Color(0.32, 0.34, 0.37), 0.72, 0.15)
	_static_box(scene, "Floor", Vector3(16.0, 0.4, 16.0), Vector3(0.0, -0.2, 0.0), concrete)
	_static_box(scene, "BackWall", Vector3(14.0, 4.4, 0.4), Vector3(0.0, 2.2, -3.6), wall_mat)
	_static_box(scene, "LeftWall", Vector3(0.4, 4.4, 12.0), Vector3(-5.2, 2.2, 0.0), wall_mat)
	_static_box(scene, "WallCoping", Vector3(14.2, 0.18, 0.52), Vector3(0.0, 4.45, -3.6), trim_mat)

	# First-person camera framed like HL2:Ep3 Ice Gun demo
	var cam := Camera3D.new()
	cam.fov = 64.0
	cam.near = 0.05
	cam.far = 100.0
	scene.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.55, 2.45), Vector3(0.0, 1.25, -2.0), Vector3.UP)
	cam.current = true

	# Mount the evolving Fire Extinguisher in the camera's lower-right hand slot!
	var ext: Node3D = ExtinguisherScene.instantiate()
	ext.evolution_stage = "forces_liquid"
	ext.pigment = "ff2e93"
	ext.blob_radius = 0.38
	ext.fade_seconds = 6.5
	ext.inventory_aim = cam
	scene.add_child(ext)
	await _wait_frames(4)

	var checks := {}

	# ── STAGE 2: FORCES — BALLISTIC PINK LIQUID + RECOIL + FADING STAINS ────
	ext.fire_inventory()
	var sweep_targets := [
		Vector3(-1.5, 2.3, -3.5),
		Vector3(-0.8, 2.0, -3.5),
		Vector3(0.0, 2.2, -3.5),
		Vector3(0.9, 1.9, -3.5),
		Vector3(1.1, 1.2, -3.5),
		Vector3(-0.3, 1.1, -3.5),
		Vector3(-0.7, 0.1, -1.7),
		Vector3(0.3, 0.1, -1.9),
		Vector3(0.1, 1.7, -3.5),
	]
	for tgt: Vector3 in sweep_targets:
		cam.look_at_from_position(Vector3(0.0, 1.55, 2.45), tgt, Vector3.UP)
		await _wait_physics(10)
	var s_fresh: Dictionary = ext.get_stats()
	await _wait_frames(3)
	await _snap(abs_out.path_join("01_forces_pink_liquid_spray.png"))
	ext.stop_inventory()
	ext._show_model(true)
	ext._sync_to_aim()

	# Let remaining droplets land cleanly, then age the pink stains by 4.2 seconds (evaporation!)
	await _wait_physics(65)
	var liq: Node = scene.get_node_or_null("ExtinguisherFadingLiquid")
	var alpha_before: float = liq.mean_alpha() if liq != null else 0.0
	if liq != null:
		liq.advance(4.2)
	var alpha_after: float = liq.mean_alpha() if liq != null else 0.0
	await _wait_frames(3)
	await _snap(abs_out.path_join("02_forces_pink_liquid_fading.png"))
	checks["stage2_forces_liquid"] = {
		"pass": int(s_fresh["splats_deposited"]) >= 8 and float(s_fresh["recoil_impulse"]) > 0.5 and alpha_after < alpha_before * 0.45 and int(s_fresh["foam_triangles"]) == 0,
		"splats_deposited": int(s_fresh["splats_deposited"]),
		"recoil_impulse": float(s_fresh["recoil_impulse"]),
		"alpha_before": snappedf(alpha_before, 0.001),
		"alpha_after_4_2s": snappedf(alpha_after, 0.001),
	}
	# Clear faded stains before Stage 3 showcase
	if liq != null:
		liq.advance(10.0)

	# ── STAGE 3: ISOSURFACES — HL2:EP3 VOLUMETRIC SOLIDIFYING FOAM RAMP ─────
	ext.apply_grid_config({"evolution_stage": "isosurface_foam", "pigment": "ff4ca6", "blob_radius": 0.42})
	var foam: Node = scene.get_node_or_null("ExtinguisherFoamVolume")
	# Grow a sweeping HL2:Ep3 style sculptural ice/foam ramp rising from floor up toward upper wall!
	var ramp_pts := [
		Vector3(-1.35, 0.25, -1.2), Vector3(-1.10, 0.48, -1.45), Vector3(-0.82, 0.72, -1.68),
		Vector3(-0.52, 0.96, -1.85), Vector3(-0.20, 1.18, -1.96), Vector3(0.14, 1.38, -2.02),
		Vector3(0.48, 1.54, -2.06), Vector3(0.84, 1.66, -2.08), Vector3(1.18, 1.72, -2.08),
		# Structural foam arch pillars supporting the upper bridge!
		Vector3(1.18, 1.25, -2.08), Vector3(1.18, 0.76, -2.08), Vector3(1.18, 0.28, -2.08),
		Vector3(-0.20, 0.72, -1.96), Vector3(-0.20, 0.26, -1.96),
		# Extra sculptural rib bulges like Valve's Ep3 blob wall
		Vector3(0.45, 1.98, -2.18), Vector3(0.10, 2.22, -2.25), Vector3(-0.28, 1.92, -2.18),
	]
	for p: Vector3 in ramp_pts:
		foam.deposit_foam(p, 0.44, false)
	foam.rebuild_now()
	await _wait_physics(6)

	# Drop a real Jolt RigidBody3D test crate directly onto the top of the sprayed foam bridge!
	var crate := RigidBody3D.new()
	crate.name = "FoamLoadCrate"
	crate.mass = 2.0
	crate.position = Vector3(0.82, 2.65, -2.08)
	var cmi := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3.ONE * 0.42
	cmi.mesh = cbm
	cmi.material_override = _mat(Color(0.95, 0.68, 0.20), 0.45, 0.1)
	crate.add_child(cmi)
	var ccs := CollisionShape3D.new()
	var csh := BoxShape3D.new()
	csh.size = Vector3.ONE * 0.42
	ccs.shape = csh
	crate.add_child(ccs)
	scene.add_child(crate)
	await _wait_physics(75)

	# Frame the extinguisher mid-spray aiming at the glowing HL2:Ep3 foam ramp + resting crate!
	cam.look_at_from_position(Vector3(0.45, 1.48, 2.35), Vector3(0.10, 1.28, -2.05), Vector3.UP)
	ext._show_model(true)
	ext._sync_to_aim()
	ext._update_beam(ext._nozzle.global_position, Vector3(0.12, 1.90, -2.00))
	await _wait_frames(4)
	await _snap(abs_out.path_join("03_isosurface_hl2ep3_foam_bridge.png"))

	var s_foam: Dictionary = ext.get_stats()
	var crate_y: float = crate.global_position.y
	checks["stage3_isosurface_foam"] = {
		"pass": int(s_foam["foam_triangles"]) > 500 and bool(s_foam["foam_has_collision"]) and crate_y > 1.55,
		"foam_blobs": int(s_foam["foam_blobs"]),
		"foam_triangles": int(s_foam["foam_triangles"]),
		"foam_has_collision": bool(s_foam["foam_has_collision"]),
		"crate_settled_y": snappedf(crate_y, 0.001),
	}

	# ── STAGE 4: BOOLEAN CARVE — SUBTRACTIVE (-RADIUS) DOORWAY CUT ──────────
	ext.apply_grid_config({"evolution_stage": "boolean_carve", "pigment": "38f6e8", "blob_radius": 0.48})
	# Carve a clean pass-through archway right through the center pillar / wall at (0.48, 0.92, -2.05)
	var carve_center := Vector3(0.48, 0.88, -2.05)
	foam.carve_foam(carve_center + Vector3(0.0, 0.0, 0.25), 0.56, false)
	foam.carve_foam(carve_center, 0.56, false)
	foam.carve_foam(carve_center + Vector3(0.0, 0.0, -0.25), 0.56, false)
	foam.carve_foam(Vector3(-0.20, 0.72, -1.96), 0.58, false)
	foam.rebuild_now()
	await _wait_physics(6)

	# Verify a raycast straight through the carved opening reaches the back wall unobstructed!
	var space := scene.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(-0.20, 0.72, 0.0), Vector3(-0.20, 0.72, -3.5), 1)
	var hit := space.intersect_ray(q)
	var hit_back_wall := (not hit.is_empty()) and (hit["collider"] as Node).name == "BackWall"

	cam.look_at_from_position(Vector3(0.45, 1.48, 2.35), Vector3(0.05, 1.15, -2.05), Vector3.UP)
	ext._sync_to_aim()
	ext._update_beam(ext._nozzle.global_position, Vector3(-0.20, 0.72, -1.96))
	await _wait_frames(4)
	await _snap(abs_out.path_join("04_boolean_carved_archway.png"))

	var s_carve: Dictionary = ext.get_stats()
	checks["stage4_boolean_carve"] = {
		"pass": hit_back_wall and int(s_carve["foam_triangles"]) > 300,
		"carved_sightline_hits_back_wall": hit_back_wall,
		"foam_triangles_after_carve": int(s_carve["foam_triangles"]),
	}

	var all_pass := true
	for k in checks.keys():
		if not bool(checks[k]["pass"]):
			all_pass = false
	checks["all_pass"] = all_pass
	var f := FileAccess.open(abs_out.path_join("checks.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(checks, "\t") + "\n")
	f.close()
	print("EXTINGUISHER_EVOLUTION_CHECKS ", JSON.stringify(checks))
	if is_instance_valid(foam) and foam.get("_sculpt") != null and foam.get("_sculpt").has_method("release"):
		foam.get("_sculpt").release()
	quit(0 if all_pass else 1)

func _static_box(parent: Node, node_name: String, sz: Vector3, pos: Vector3, mat: Material) -> void:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.position = pos
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	sb.add_child(cs)
	parent.add_child(sb)

func _mat(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame

func _wait_physics(n: int) -> void:
	for _i in n:
		await physics_frame

func _snap(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(path)
