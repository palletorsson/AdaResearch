extends Node3D
## THE HAND CANVAS under the real hands: the museum rig on fake trackers (its hand meshes carry the skeletons,
## animated by grip and trigger as XR Tools does), a stack of five sheets facing the player.
## (A) the canvas finds two hands, each as capsules with four palm rays, and the body's arms; (B) the right hand
## POINTING is brought to the glass until its index tip is on the front sheet - one slice; (C) swept 60 cm it
## leaves a thin line; (D) the OPEN hand laid flat on the front sheet: several slices; (E) swept the same way it
## paints far more; (N) the open hand REACHING IN fingers first, fourteen centimetres: four sheets each cut it,
## the palm on the near ones and the fingers on the far ones, and keep paint after it is taken out; (O) the body a
## step nearer and the hand deeper: the near sheets cut the forearm; (F) clear() empties every sheet.
## Then the paint itself, with marks told to a sheet directly: (G) a finished line is as solid as paint_alpha;
## (H) a mark resting 45 ticks builds nothing up; (I) a second line across the first is denser there; (J) a mark
## told to the fourth sheet is on the fourth sheet only; (K) what is crossing a sheet now is shown see-through
## while its dry layer waits; (L) on screen a red card behind the stack shows through a line.
## Writes ada_run/inventory/hand_canvas.png, hand_canvas_in.png, hand_canvas_see_through.png, hand_canvas.json.
## Run WITH a renderer: godot --path . --xr-mode off --resolution 1280x800 res://commons/testing/probe_hand_canvas.tscn

const Rig = preload("res://commons/player/museum_rig.tscn")
const Canvas = preload("res://commons/artifacts/hand_canvas/hand_canvas.tscn")

var _left: XRControllerTracker
var _right: XRControllerTracker
var rig: XROrigin3D
var canvas: Node3D

func _ready() -> void:
	var out_dir := ProjectSettings.globalize_path("res://ada_run/inventory");DirAccess.make_dir_recursive_absolute(out_dir)
	var env := WorldEnvironment.new();var e := Environment.new();e.background_mode = Environment.BG_COLOR;e.background_color = Color("2a2c33")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color = Color("d8d2c8");e.ambient_light_energy = .8;env.environment = e;add_child(env)
	var sun := DirectionalLight3D.new();sun.rotation_degrees = Vector3(-50, 30, 0);sun.light_energy = 1.1;add_child(sun)
	var floor_b := StaticBody3D.new();floor_b.collision_layer = 1;add_child(floor_b)
	var fs := CollisionShape3D.new();var fb := BoxShape3D.new();fb.size = Vector3(12, .1, 12);fs.shape = fb;fs.position.y = -.05;floor_b.add_child(fs)
	var fm := MeshInstance3D.new();var fbm := BoxMesh.new();fbm.size = fb.size;fm.mesh = fbm;fm.position.y = -.05
	var fmat := StandardMaterial3D.new();fmat.albedo_color = Color("8f8a84");fm.material_override = fmat;floor_b.add_child(fm)
	var cam := Camera3D.new();cam.transform = Transform3D(Basis(), Vector3(0.6, 1.6, 2.2)).looking_at(Vector3(0, 1.1, -0.6));cam.fov = 55;add_child(cam)
	_left = XRControllerTracker.new();_left.name = &"left_hand";_left.type = XRServer.TRACKER_CONTROLLER;_left.hand = XRPositionalTracker.TRACKER_HAND_LEFT
	_right = XRControllerTracker.new();_right.name = &"right_hand";_right.type = XRServer.TRACKER_CONTROLLER;_right.hand = XRPositionalTracker.TRACKER_HAND_RIGHT
	_pose(_left, Transform3D(Basis(), Vector3(-0.3, 1.0, 0.2)));_pose(_right, Transform3D(Basis(), Vector3(0.3, 1.0, 0.2)))
	_left.set_input(&"grip", 0.0);_left.set_input(&"trigger", 0.0);_right.set_input(&"grip", 0.0);_right.set_input(&"trigger", 0.0)
	XRServer.add_tracker(_left);XRServer.add_tracker(_right)
	rig = Rig.instantiate();add_child(rig);rig.current = true
	cam.current = true
	# the canvas 0.6 m ahead, facing the player (the player stands at z > 0 looking down -Z; the stack goes away from them)
	canvas = Canvas.instantiate();add_child(canvas);canvas.global_transform = Transform3D(Basis(), Vector3(0, 0, -0.6))
	for i in 40:
		await get_tree().process_frame
	var report := {"checks": []}
	canvas._scan_hands()
	var hands: Array = canvas._hands
	var hands_ok: bool = hands.size() == 2 and hands.all(func(h):return (h.parts as Array).size() >= 20 and (h.rays as Array).size() == 4)
	_check(report, "A the body: two hands, each as capsules with four palm rays; the arms the rig carries", hands_ok and canvas.sheets == 5,
		{"hands": hands.size(), "parts": hands.map(func(h):return (h.parts as Array).size()), "rays": hands.map(func(h):return (h.rays as Array).size()), "arms": (canvas._arms as Array).size(), "sheets": canvas.sheets})
	# B - pointing: grip closed, trigger open; the index tip brought onto the front sheet
	_right.set_input(&"grip", 1.0);_right.set_input(&"trigger", 0.0)
	for i in 30:
		await get_tree().process_frame
	var tip_ok := await _bring_tip_to_glass("Index_Tip_R", Vector3(-0.3, 1.2, 0))
	for i in 6:
		await get_tree().physics_frame
	var one: int = canvas.touching.get("R", 0)
	# (the pointing finger lies ALONG the glass in this pose, so the sheet cuts it along its last one or two bones)
	var only_index: bool = (canvas.cutting(0) as Array).all(func(key): return ":Index" in str(key))
	_check(report, "B one finger: the pointing hand's index tip on the front sheet - the index alone is cut, and nothing on the sheet behind", tip_ok and one >= 1 and one <= 3 and only_index and canvas.slices[1] == 0,
		{"tip_on_glass": tip_ok, "touching": canvas.touching, "slices": Array(canvas.slices), "cutting": (canvas.cutting(0) as Array).map(func(key): return str(key).get_slice(":", 1))})
	# C - swept 60 cm along the glass: a thin line
	var before_c: int = _painted()
	await _sweep(0.6)
	var line_px: int = _painted() - before_c
	_check(report, "C thin line: 60 cm swept with one fingertip leaves a line (pixels)", line_px > 200, {"pixels": line_px, "marks": canvas.marks})
	# D - the open hand flat on the front sheet
	_right.set_input(&"grip", 0.0);_right.set_input(&"trigger", 0.0)
	for i in 30:
		await get_tree().process_frame
	var many: int = await _lay_flat(Vector3(0.6, 1.0, 0))
	_check(report, "D whole hand: the open hand flat on the front sheet - at least four slices", many >= 4, {"touching": canvas.touching, "slices": Array(canvas.slices)})
	# E - swept the same way: far more than the line
	var before_e: int = _painted()
	await _sweep(0.6)
	var wash_px: int = _painted() - before_e
	_check(report, "E the hand: the same sweep with the whole hand paints several times the pixels of the line", wash_px > line_px * 3, {"line": line_px, "hand": wash_px})
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("hand_canvas.png"))
	# N - the open hand REACHING IN, fingers first: its middle fingertip brought to the front sheet, then the hand
	# pushed fourteen centimetres into the stack. Fingers on the deep sheets, the palm on the near ones.
	_pose(_right, rig.global_transform.affine_inverse() * Transform3D(Basis(), Vector3(0.0, 1.3, 0.4)))
	for i in 20:
		await get_tree().physics_frame
	await _bring_tip_to_glass("Middle_Tip_R", Vector3(0.0, 1.3, 0), Basis())
	var pose_in: Transform3D = rig.get_node("RightHand").global_transform.translated(Vector3(0, 0, -0.14))
	_pose(_right, rig.global_transform.affine_inverse() * pose_in)
	for i in 30:
		await get_tree().physics_frame   # the collision hand follows the controller at its own speed
	var cut: Array = Array(canvas.slices)
	var cut_by: Array = []
	for k in canvas.sheets:cut_by.append((canvas.cutting(k) as Array).map(func(key): return str(key).get_slice(":", 1)))
	# looked at from the side of the stack, where the body does not stand in the way
	var cam_n: Camera3D = get_viewport().get_camera_3d();var cam_home: Transform3D = cam_n.global_transform
	cam_n.global_transform = Transform3D(Basis(), Vector3(-0.95, 1.5, 0.15)).looking_at(Vector3(0.0, 1.3, -0.68))
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("hand_canvas_in.png"))
	# O - further, to the forearm: the body a step nearer (an arm is 53 cm and it stood 60 from the glass), the
	# hand sixteen centimetres deeper, and the near sheets cut the ARM
	var rig_home: Vector3 = rig.global_position
	rig.global_position = rig_home + Vector3(0, 0, -0.3)
	_pose(_right, rig.global_transform.affine_inverse() * pose_in.translated(Vector3(0, 0, -0.16)))
	for i in 50:
		await get_tree().physics_frame
	var arm_cut: Array = []
	for k in canvas.sheets:arm_cut.append((canvas.cutting(k) as Array).map(func(key): return str(key).get_slice(":", 1)))
	_check(report, "O the arm: pushed in thirty centimetres, the front sheet cuts the forearm and not the hand",
		(arm_cut[0] as Array).has("fore") and not (arm_cut[0] as Array).any(func(key): return str(key).begins_with("Index")), {"cut_by": arm_cut})
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("hand_canvas_arm.png"))
	cam_n.global_transform = cam_home
	rig.global_position = rig_home
	_pose(_right, rig.global_transform.affine_inverse() * pose_in)
	for i in 30:
		await get_tree().physics_frame
	await _sweep(-0.3)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	# the hand taken out; what each sheet kept
	_pose(_right, rig.global_transform.affine_inverse() * Transform3D(Basis(), Vector3(0.6, 1.0, 0.6)))
	for i in 40:
		await get_tree().physics_frame
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var kept: Array = []
	for k in canvas.sheets:kept.append(_painted(k))
	_check(report, "N reaching in 14 cm: the first four sheets each cut the hand or the arm, and each keeps paint after it is taken out",
		cut[0] >= 1 and cut[1] >= 1 and cut[2] >= 1 and cut[3] >= 1 and kept[0] > 200 and kept[1] > 200 and kept[2] > 200 and kept[3] > 200,
		{"slices_while_in": cut, "cut_by": cut_by, "pixels_kept": kept})
	for k in canvas.sheets:(canvas.image(k) as Image).save_png(out_dir.path_join("hand_canvas_sheet%d.png" % k))
	# F - the hand off, then cleared
	var lifted: bool = canvas.touching.get("R", 0) == 0
	await canvas.clear()
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var left_over: Array = []
	for k in canvas.sheets:left_over.append(_painted(k))
	_check(report, "F clear: the hand off, every sheet empty", lifted and left_over.all(func(n):return n < 50), {"lifted": lifted, "pixels": left_over})
	# THE PAINT. From here marks are told to a sheet directly: opacity is a matter of the layers, and a told mark
	# lands on the pixel that is then read.
	canvas.set_physics_process(false)
	var p: float = canvas.paint_alpha
	# G - a left line on the front sheet, finished: as solid as paint_alpha and no more
	await _tell_line(0, canvas.left_colour, Vector2(200, 400), Vector2(1000, 400))
	var g_a: float = canvas.image(0).get_pixel(600, 400).a
	_check(report, "G see-through: a finished line is as solid as paint_alpha, not solid", absf(g_a - p) < 0.04, {"alpha": snappedf(g_a, 0.001), "paint_alpha": p})
	# H - a mark RESTING on one spot for 45 ticks: no denser than a line
	await _tell_line(0, canvas.left_colour, Vector2(300, 150), Vector2(300, 150), 45)
	var h_a: float = canvas.image(0).get_pixel(300, 150).a
	_check(report, "H no build-up: a mark resting 45 ticks is no denser than a line", absf(h_a - p) < 0.04, {"alpha": snappedf(h_a, 0.001)})
	# I - a right line across the left one: denser where they cross
	await _tell_line(0, canvas.right_colour, Vector2(600, 100), Vector2(600, 700))
	var img_i: Image = canvas.image(0)
	var cross: Color = img_i.get_pixel(600, 400);var alone: Color = img_i.get_pixel(600, 200)
	var want_cross: float = 1.0 - (1.0 - p) * (1.0 - p)
	_check(report, "I layering: where a second line crosses the first the paint is denser, one layer over another",
		absf(cross.a - want_cross) < 0.05 and absf(alone.a - p) < 0.04 and cross.b > alone.b + 0.05,
		{"crossing_alpha": snappedf(cross.a, 0.001), "expected": snappedf(want_cross, 0.001), "alone_alpha": snappedf(alone.a, 0.001)})
	# J - a line told to the FOURTH sheet is on the fourth sheet only
	await _tell_line(3, canvas.right_colour, Vector2(200, 620), Vector2(1000, 620))
	var j_there: float = canvas.image(3).get_pixel(800, 620).a;var j_front: float = canvas.image(0).get_pixel(800, 620).a
	_check(report, "J the sheets are separate: a line told to the fourth sheet is on that sheet and not on the front one", absf(j_there - p) < 0.04 and j_front < 0.02,
		{"fourth_sheet": snappedf(j_there, 0.001), "front_sheet": snappedf(j_front, 0.001)})
	# K - something still CROSSING the front sheet: shown see-through already, and the dry layer has none of it
	for i in 6:
		canvas.tell(0, [{"key": "probe", "a": Vector2(1100, 300), "b": Vector2(1100, 300), "r": 10.0, "col": canvas.left_colour}])
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var k_shown: float = canvas.image(0).get_pixel(1100, 300).a
	var k_dry: float = (canvas._sheets[0].dry as SubViewport).get_texture().get_image().get_pixel(1100, 300).a
	var k_wet: float = (canvas._sheets[0].wet as SubViewport).get_texture().get_image().get_pixel(1100, 300).a
	_check(report, "K wet: what is crossing a sheet now is opaque in its own layer and shown at the paint's opacity; the dry layer waits",
		absf(k_shown - p) < 0.04 and k_dry < 0.02 and k_wet > 0.98, {"shown": snappedf(k_shown, 0.001), "dry": snappedf(k_dry, 0.001), "wet_layer": snappedf(k_wet, 0.001)})
	# L - on SCREEN: a red card behind the whole stack shows through the blue line on the front sheet
	var card := MeshInstance3D.new();var cq := QuadMesh.new();cq.size = Vector2(3.0, 2.0);card.mesh = cq
	var cm := StandardMaterial3D.new();cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED;cm.albedo_color = Color(1, 0, 0);card.material_override = cm
	add_child(card);card.global_position = canvas.global_position + Vector3(0, 1.25, -0.6)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var screen: Image = get_viewport().get_texture().get_image()
	var cam3: Camera3D = get_viewport().get_camera_3d()
	var on_line: Color = _screen_at(screen, cam3, Vector2(500, 400));var beside: Color = _screen_at(screen, cam3, Vector2(500, 330))
	_check(report, "L the room shows through: a red card behind five sheets is seen through the blue line on the front one",
		on_line.r > 0.3 and on_line.b > on_line.r * 0.5 and on_line.b > beside.b + 0.15 and beside.r > 0.55,
		{"through_the_line": [snappedf(on_line.r, 0.01), snappedf(on_line.g, 0.01), snappedf(on_line.b, 0.01)], "beside_it": [snappedf(beside.r, 0.01), snappedf(beside.g, 0.01), snappedf(beside.b, 0.01)]})
	screen.save_png(out_dir.path_join("hand_canvas_see_through.png"))
	var passed := 0
	for ch in report.checks:
		if ch.ok:passed += 1
	report["passed"] = passed;report["of"] = report.checks.size()
	var o := FileAccess.open(out_dir.path_join("hand_canvas.json"), FileAccess.WRITE);o.store_string(JSON.stringify(report, "  "));o.close()
	print("[probe_hand_canvas] %d/%d" % [passed, report.checks.size()])
	get_tree().quit(0 if passed == report.checks.size() else 1)

func _pose(t: XRControllerTracker, xf: Transform3D) -> void:
	t.set_pose(&"aim", xf, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)

## Move the right controller until the named bone lies on the front sheet at `want` (world), by iteration: the
## bone's offset from the controller is whatever the animated hand makes it.
func _bring_tip_to_glass(bone: String, want: Vector3, turned := Basis(Vector3.RIGHT, -PI / 2.2)) -> bool:
	var face_z: float = canvas.global_position.z + canvas.SURFACE_THICKNESS
	var target := Vector3(want.x, want.y, face_z)
	# as given: the controller pitched down, the finger lying along the glass. Basis(): the hand reaching into it
	var ctrl_xf := Transform3D(turned, Vector3(target.x, target.y, target.z + 0.25))
	for k in 8:
		_pose(_right, rig.global_transform.affine_inverse() * ctrl_xf)
		for i in 10:
			await get_tree().physics_frame
		var at := _bone_global(bone)
		if at == Vector3.INF:return false
		var err := target - at
		if err.length() < 0.004:return true
		ctrl_xf.origin += err
	return (_bone_global(bone) - target).length() < 0.01

## The open hand laid FLAT on the front sheet: the palm plane is read from the hand's own bones (wrist, index
## knuckle, little knuckle), the controller turned so that plane faces the glass, both ways, and the knuckle
## brought to the face; the way that cuts more wins. Returns how many slices of it the front sheet holds.
func _lay_flat(want: Vector3) -> int:
	var face_z: float = canvas.global_position.z + canvas.SURFACE_THICKNESS
	var target := Vector3(want.x, want.y, face_z)
	var best := 0
	for sign in [1.0, -1.0]:
		# a neutral pose, then the palm normal in the controller's frame
		var ctrl_xf := Transform3D(Basis(), Vector3(target.x, target.y, target.z + 0.3))
		_pose(_right, rig.global_transform.affine_inverse() * ctrl_xf)
		for i in 10:
			await get_tree().physics_frame
		var w := _bone_global("Wrist_R");var ik := _bone_global("Index_Proximal_R");var lk := _bone_global("Little_Proximal_R")
		if w == Vector3.INF or ik == Vector3.INF or lk == Vector3.INF:return 0
		var n: Vector3 = ((ik - w).cross(lk - w)).normalized() * sign
		var ctrl: Node3D = rig.get_node("RightHand");var n_local: Vector3 = ctrl.global_basis.inverse() * n
		# the controller turned so the palm normal points into the glass (-Z)
		var turn := Quaternion(n_local.normalized(), Vector3.FORWARD)
		ctrl_xf = Transform3D(Basis(turn), ctrl_xf.origin)
		for k in 8:
			_pose(_right, rig.global_transform.affine_inverse() * ctrl_xf)
			for i in 10:
				await get_tree().physics_frame
			var at := _bone_global("Middle_Proximal_R")
			var err := target - at
			if err.length() < 0.004:break
			ctrl_xf.origin += err
		for i in 6:
			await get_tree().physics_frame
		var n_touch: int = canvas.touching.get("R", 0)
		var depths: Array = []
		for b in ["Thumb_Tip_R", "Index_Tip_R", "Middle_Tip_R", "Ring_Tip_R", "Little_Tip_R", "Middle_Proximal_R", "Wrist_R"]:
			var g := _bone_global(b);depths.append("%s %.3f" % [b.trim_suffix("_R"), canvas.to_local(g).z])
		print("[probe_hand_canvas] flat sign %+.0f: slices on the front sheet %d  depths %s" % [sign, n_touch, str(depths)])
		if n_touch > best:best = n_touch
		if n_touch >= 4:break
	return best

func _bone_global(bone: String) -> Vector3:
	for sk in rig.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D;var i := s.find_bone(bone)
		if i >= 0:return s.global_transform * s.get_bone_global_pose(i).origin
	return Vector3.INF

## Slide the right controller `dx` along +X over half a second, keeping its depth.
func _sweep(dx: float) -> void:
	var pose: Transform3D = rig.get_node("RightHand").global_transform
	var steps := 30
	for i in steps:
		var xf := pose.translated(Vector3(dx * float(i + 1) / steps, 0, 0))
		_pose(_right, rig.global_transform.affine_inverse() * xf)
		await get_tree().physics_frame

## A line told to sheet k without a body: one disc of 10 px moved from a to b over `ticks` ticks, then nothing
## crossing the sheet, and the frames the marks take to go into the dry layer.
func _tell_line(k: int, col: Color, a: Vector2, b: Vector2, ticks := 24) -> void:
	for i in ticks + 1:
		var at: Vector2 = a.lerp(b, float(i) / ticks)
		canvas.tell(k, [{"key": "probe", "a": at, "b": at, "r": 10.0, "col": col}])
		await get_tree().process_frame
	for i in 8:
		canvas.tell(k, [])
		await get_tree().process_frame
	await RenderingServer.frame_post_draw

## The screen's colour where a pixel of the front sheet is seen.
func _screen_at(screen: Image, cam3: Camera3D, px: Vector2) -> Color:
	var local := Vector3(px.x / canvas.px_per_m - canvas.width / 2, canvas.height - px.y / canvas.px_per_m, 0.0)
	var at: Vector2 = cam3.unproject_position(canvas.to_global(local))
	return screen.get_pixel(clampi(int(at.x), 0, screen.get_width() - 1), clampi(int(at.y), 0, screen.get_height() - 1))

func _painted(k: int = 0) -> int:
	var img: Image = canvas.image(k);var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if img.get_pixel(x, y).a > .2:n += 1
	return n * 4

func _check(report: Dictionary, what: String, ok: bool, data: Dictionary) -> void:
	report.checks.append({"what": what, "ok": ok, "data": data})
	print("[probe_hand_canvas] %s  %s" % ["ok  " if ok else "FAIL", what])
