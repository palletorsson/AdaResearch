extends Node3D
## THE HAND CANVAS under the real hands: the museum rig on fake trackers (its hand meshes carry the fingertip
## skeletons, animated by grip and trigger as XR Tools does), a canvas facing the player. (A) the canvas finds
## two hands with five tips each; (B) the right hand POINTING (grip closed, trigger open: only the index out)
## is brought to the glass until its index tip is on the face - one indicator touches; (C) swept 60 cm along
## the glass it paints a thin line (painted pixels counted); (D) the OPEN hand (grip and trigger released) laid
## flat on the glass: five or six indicators touch; (E) swept the same way it paints far more - the wash;
## (F) clear() empties it. Then the paint's opacity (2026-11-28), with strokes told to the canvas directly: (G) a
## finished line is as solid as paint_alpha; (H) a resting finger builds nothing up; (I) a second stroke across
## the first is denser there; (J) the wash is at wash_alpha; (K) a stroke in progress is shown see-through while
## the dry layer waits; (L) on screen a red card behind the glass shows through a line.
## Writes ada_run/inventory/hand_canvas.png, hand_canvas_see_through.png + hand_canvas.json.
## Run: godot --path . --xr-mode off --resolution 1280x800 res://commons/testing/probe_hand_canvas.tscn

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
	# the canvas 0.6 m ahead, facing the player (+Z toward +Z: the player stands at z > 0 looking down -Z)
	canvas = Canvas.instantiate();add_child(canvas);canvas.global_transform = Transform3D(Basis(), Vector3(0, 0, -0.6))
	for i in 40:
		await get_tree().process_frame
	var report := {"checks": []}
	canvas._scan_hands()
	var hands: Array = canvas._hands
	var tips_ok: bool = hands.size() == 2 and hands.all(func(h):return (h.tips as Array).size() == 5 and h.knuckle >= 0)
	_check(report, "A hands: the canvas finds two tracked hands, five fingertips and a knuckle each", tips_ok, {"hands": hands.size(), "tips": hands.map(func(h):return (h.tips as Array).size())})
	# B - pointing: grip closed, trigger open; the index tip brought onto the face
	_right.set_input(&"grip", 1.0);_right.set_input(&"trigger", 0.0)
	for i in 30:
		await get_tree().process_frame
	var tip_ok := await _bring_tip_to_glass("Index_Tip_R", Vector3(-0.3, 1.2, 0))
	for i in 6:
		await get_tree().physics_frame
	var one: int = canvas.touching.get("R", 0)
	_check(report, "B one finger: the pointing hand's index tip on the glass - one indicator touches", tip_ok and one == 1, {"tip_on_glass": tip_ok, "touching": canvas.touching})
	# C - swept 60 cm along the glass: a thin line
	var before_c: int = _painted()
	await _sweep(0.6)
	var line_px: int = _painted() - before_c
	_check(report, "C thin line: 60 cm swept with one finger paints a line (pixels)", line_px > 200, {"pixels": line_px, "marks": canvas.marks})
	# D - the open hand flat on the glass: five or six indicators
	_right.set_input(&"grip", 0.0);_right.set_input(&"trigger", 0.0)
	for i in 30:
		await get_tree().process_frame
	var many: int = await _lay_flat(Vector3(0.6, 1.0, 0))
	var palm_ok: bool = many > 0
	_check(report, "D whole hand: the open hand flat on the glass - at least four indicators touch", palm_ok and many >= 4, {"palm_on_glass": palm_ok, "touching": canvas.touching})
	# E - swept the same way: the wash, far wider than the line
	var before_e: int = _painted()
	await _sweep(0.6)
	var wash_px: int = _painted() - before_e
	_check(report, "E the wash: the same sweep with the whole hand paints several times the pixels of the line", wash_px > line_px * 3, {"line": line_px, "wash": wash_px})
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("hand_canvas.png"))
	canvas.image().save_png(out_dir.path_join("hand_canvas_paint.png"))
	# F - the hand lifted off, then cleared
	_pose(_right, rig.global_transform.affine_inverse() * Transform3D(Basis(), Vector3(0.6, 1.0, 0.6)))
	for i in 40:
		await get_tree().physics_frame   # the collision hand follows the controller at its own speed
	var lifted: bool = canvas.touching.get("R", 0) == 0
	await canvas.clear()
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var px_f: int = _painted()
	_check(report, "F clear: the hand lifted off, the paint is gone", lifted and px_f < 50, {"lifted": lifted, "pixels": px_f})
	# SEE-THROUGH PAINT (2026-11-28). From here the canvas is told where indicators touch, without the hands:
	# opacity is a matter of the layers, and a told stroke lands on the pixel that is then read.
	_pose(_right, rig.global_transform.affine_inverse() * Transform3D(Basis(), Vector3(0.6, 1.0, 1.5)))
	canvas.set_physics_process(false)
	var p_line: float = canvas.paint_alpha;var p_wash: float = minf(canvas.wash_alpha, canvas.paint_alpha)
	# G - a left line (three indicators, 16 px wide), lifted: it is as solid as paint_alpha and no more
	await _tell_stroke("L", Vector2(200, 400), Vector2(1000, 400), 3)
	var g_a: float = canvas.image().get_pixel(600, 400).a
	_check(report, "G see-through: a finished line is as solid as paint_alpha, not solid", absf(g_a - p_line) < 0.04, {"alpha": snappedf(g_a, 0.001), "paint_alpha": p_line})
	# H - the same three indicators RESTING on one spot for 45 ticks, lifted: no denser than a line
	await _tell_stroke("L", Vector2(300, 150), Vector2(300, 150), 3, 45)
	var h_a: float = canvas.image().get_pixel(300, 150).a
	_check(report, "H no build-up: a finger resting 45 ticks leaves paint no denser than a line", absf(h_a - p_line) < 0.04, {"alpha": snappedf(h_a, 0.001)})
	# I - a right line across the left one: denser where they cross, a line's opacity elsewhere, both colours there
	await _tell_stroke("R", Vector2(600, 100), Vector2(600, 700), 3)
	var img_i: Image = canvas.image()
	var cross: Color = img_i.get_pixel(600, 400);var alone: Color = img_i.get_pixel(600, 200)
	var want_cross: float = 1.0 - (1.0 - p_line) * (1.0 - p_line)
	_check(report, "I layering: where a second stroke crosses the first the paint is denser, by one layer over another",
		absf(cross.a - want_cross) < 0.05 and absf(alone.a - p_line) < 0.04 and cross.b > alone.b + 0.05,
		{"crossing_alpha": snappedf(cross.a, 0.001), "expected": snappedf(want_cross, 0.001), "alone_alpha": snappedf(alone.a, 0.001), "crossing_rgb": [snappedf(cross.r, 0.01), snappedf(cross.g, 0.01), snappedf(cross.b, 0.01)], "alone_rgb": [snappedf(alone.r, 0.01), snappedf(alone.g, 0.01), snappedf(alone.b, 0.01)]})
	# J - the whole hand (six indicators): a wash, at wash_alpha
	await _tell_stroke("R", Vector2(200, 620), Vector2(1000, 620), 6)
	var img_j: Image = canvas.image()
	var j_a: float = img_j.get_pixel(800, 620).a;var j_over: float = img_j.get_pixel(600, 620).a   # x 600: the wash over the line of I
	var want_over: float = 1.0 - (1.0 - p_line) * (1.0 - p_wash)
	_check(report, "J the wash: the whole hand paints at wash_alpha, and over an earlier line the two add up", absf(j_a - p_wash) < 0.04 and absf(j_over - want_over) < 0.05,
		{"alpha": snappedf(j_a, 0.001), "wash_alpha": p_wash, "over_the_line": snappedf(j_over, 0.001), "expected_over": snappedf(want_over, 0.001)})
	# K - a stroke still WET (the hand not lifted): the pane already shows it see-through, and the dry layer has none of it
	var wet_points: Array = []
	for k in 3:wet_points.append({"key": "probe:L:%d" % k, "px": Vector2(1100, 300)})
	for i in 6:
		canvas.touch("L", wet_points)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var k_shown: float = canvas.image().get_pixel(1100, 300).a
	var k_dry: float = canvas._vp.get_texture().get_image().get_pixel(1100, 300).a
	var k_wet: float = (canvas._wet["L"].vp as SubViewport).get_texture().get_image().get_pixel(1100, 300).a
	_check(report, "K wet: a stroke in progress is opaque in its own layer and shown at the line's opacity; the dry layer waits",
		absf(k_shown - p_line) < 0.04 and k_dry < 0.02 and k_wet > 0.98, {"shown": snappedf(k_shown, 0.001), "dry": snappedf(k_dry, 0.001), "wet_layer": snappedf(k_wet, 0.001)})
	# L - on SCREEN: a red card behind the glass shows through the blue line (opaque blue has red 0.23)
	var card := MeshInstance3D.new();var cq := QuadMesh.new();cq.size = Vector2(3.0, 2.0);card.mesh = cq
	var cm := StandardMaterial3D.new();cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED;cm.albedo_color = Color(1, 0, 0);card.material_override = cm
	add_child(card);card.global_position = canvas.global_position + Vector3(0, 1.25, -0.4)
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var screen: Image = get_viewport().get_texture().get_image()
	var cam3: Camera3D = get_viewport().get_camera_3d()
	var on_line: Color = _screen_at(screen, cam3, Vector2(500, 400));var beside: Color = _screen_at(screen, cam3, Vector2(500, 330))
	_check(report, "L the room shows through: a red card behind the glass is seen through the blue line",
		on_line.r > 0.35 and on_line.b > on_line.r * 0.5 and on_line.b > beside.b + 0.15 and beside.r > 0.6,
		{"through_the_line": [snappedf(on_line.r, 0.01), snappedf(on_line.g, 0.01), snappedf(on_line.b, 0.01)], "beside_it": [snappedf(beside.r, 0.01), snappedf(beside.g, 0.01), snappedf(beside.b, 0.01)]})
	screen.save_png(out_dir.path_join("hand_canvas_see_through.png"))
	canvas.touch("L", [])
	for i in 8:
		canvas.touch("L", []);canvas.touch("R", [])
		await get_tree().process_frame
	canvas.image().save_png(out_dir.path_join("hand_canvas_paint_see_through.png"))
	var passed := 0
	for ch in report.checks:
		if ch.ok:passed += 1
	report["passed"] = passed;report["of"] = report.checks.size()
	var o := FileAccess.open(out_dir.path_join("hand_canvas.json"), FileAccess.WRITE);o.store_string(JSON.stringify(report, "  "));o.close()
	print("[probe_hand_canvas] %d/%d" % [passed, report.checks.size()])
	get_tree().quit(0 if passed == report.checks.size() else 1)

func _pose(t: XRControllerTracker, xf: Transform3D) -> void:
	t.set_pose(&"aim", xf, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)

## Move the right controller until the named bone lies on the glass face at `want` (world), by iteration: the
## bone's offset from the controller is whatever the animated hand makes it.
func _bring_tip_to_glass(bone: String, want: Vector3, flat := false) -> bool:
	var face_z: float = canvas.global_position.z + canvas.SURFACE_THICKNESS
	var target := Vector3(want.x, want.y, face_z)
	# pointing: the hand aims into the glass; flat: the right palm (the aim frame's -X) turned to face the glass (-Z)
	var ctrl_xf := Transform3D(Basis(Vector3.UP, -PI / 2) if flat else Basis(Vector3.RIGHT, -PI / 2.2), Vector3(target.x, target.y, target.z + 0.25))
	for k in 8:
		_pose(_right, rig.global_transform.affine_inverse() * ctrl_xf)
		for i in 10:
			await get_tree().physics_frame
		var p := _bone_global(bone)
		if p == Vector3.INF:return false
		var err := target - p
		if err.length() < 0.004:return true
		ctrl_xf.origin += err
	return (_bone_global(bone) - target).length() < 0.01

## The open hand laid FLAT on the glass: the palm plane is read from the hand's own bones (wrist, index knuckle,
## little knuckle), the controller turned so that plane faces the glass, both ways, and the knuckle brought to the
## face; the way that touches more wins. Returns how many indicators touch.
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
			var p := _bone_global("Middle_Proximal_R")
			var err := target - p
			if err.length() < 0.004:break
			ctrl_xf.origin += err
		for i in 6:
			await get_tree().physics_frame
		var n_touch: int = canvas.touching.get("R", 0)
		var depths: Array = []
		for b in ["Thumb_Tip_R", "Index_Tip_R", "Middle_Tip_R", "Ring_Tip_R", "Little_Tip_R", "Middle_Proximal_R", "Wrist_R"]:
			var g := _bone_global(b);depths.append("%s %.3f" % [b.trim_suffix("_R"), canvas.to_local(g).z - canvas.SURFACE_THICKNESS])
		print("[probe_hand_canvas] flat sign %+.0f: touching %d  depths %s" % [sign, n_touch, str(depths)])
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
	var start: Transform3D = rig.global_transform * Transform3D(Basis(), Vector3.ZERO)   # placeholder, replaced below
	var pose: Transform3D = rig.get_node("RightHand").global_transform
	var steps := 30
	for i in steps:
		var xf := pose.translated(Vector3(dx * float(i + 1) / steps, 0, 0))
		_pose(_right, rig.global_transform.affine_inverse() * xf)
		await get_tree().physics_frame
	start = start

## A stroke told to the canvas without a hand: `n` indicators of `side` moved from a to b (canvas pixels) over
## `ticks` ticks, then lifted, and the stroke given the frames it takes to go into the dry layer.
func _tell_stroke(side: String, a: Vector2, b: Vector2, n: int, ticks := 24) -> void:
	for i in ticks + 1:
		var at: Vector2 = a.lerp(b, float(i) / ticks);var points: Array = []
		for k in n:points.append({"key": "probe:%s:%d" % [side, k], "px": at})
		canvas.touch(side, points)
		await get_tree().process_frame
	for i in 8:
		canvas.touch(side, [])
		await get_tree().process_frame
	await RenderingServer.frame_post_draw

## The screen's colour where a canvas pixel is seen.
func _screen_at(screen: Image, cam3: Camera3D, px: Vector2) -> Color:
	var local := Vector3(px.x / canvas.px_per_m - canvas.width / 2, canvas.height - px.y / canvas.px_per_m, canvas.SURFACE_THICKNESS)
	var at: Vector2 = cam3.unproject_position(canvas.to_global(local))
	return screen.get_pixel(clampi(int(at.x), 0, screen.get_width() - 1), clampi(int(at.y), 0, screen.get_height() - 1))

func _painted() -> int:
	var img: Image = canvas.image();var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			if img.get_pixel(x, y).a > .2:n += 1
	return n * 4

func _check(report: Dictionary, what: String, ok: bool, data: Dictionary) -> void:
	report.checks.append({"what": what, "ok": ok, "data": data})
	print("[probe_hand_canvas] %s  %s" % ["ok  " if ok else "FAIL", what])
