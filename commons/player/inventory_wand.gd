extends Node3D
## THE WAND: placing, moving and taking back without holding anything (Palle, 2026-11-04: "this enables us not to
## hold the object while we place, giving us more freedom to interact, like in the example of the tape"). One
## driver for both ways in: the VR prism points with the right controller, the desktop with the camera. With a
## prefab in the hand (the belt: the left stick click, Tab on a desktop), a shared marker shows the aim hit and whether
## the prefab can be placed there; the trigger places it there. MOVE is a drag: the trigger HELD on a thing the hand
## placed (past HOLD) lifts it - it follows the aim as itself - and letting go sets it down there; a TAP on a placed
## thing still places onto it (a crate on a crate, a ball on a ball). The grip takes the pointed thing back. With the
## empty hand nothing is shown and the grip and trigger stay the world's, except that a placed thing can still be
## dragged.

var hand: Node = null            # InventoryHand
var aim: Node3D = null           # the right controller, or the desktop camera
var exclude: Callable = func(): return []   # RIDs the rays look past (the prism's panels)
var ghost: MeshInstance3D = null   # shared placement marker, exposed to the prism
var ghost_ok := false
var aim_line: MeshInstance3D = null
const PLACE_OK := Color("52f69c")
const PLACE_BLOCKED := Color("ff5068")
const THROW_OK := Color("ff67ce")
const Launch = preload("res://commons/player/inventory_launch.gd")
var throw_preview: Dictionary = {}
var _throw_stamp := -1000
var _throw_key := ""
var _throw_pose := Transform3D.IDENTITY
const REACH := 8.0
const HOLD := 0.3                 # seconds: a press on a placed thing held this long lifts it; shorter is a tap
const AIM_RESPONSE := 18.0
var _aim_origin := Vector3.INF
var _pending: Node3D = null       # the placed thing under a trigger pressed less than HOLD ago
var _pending_t := 0.0
var _dragging := false            # the lifted thing goes down when the trigger is let go
## THE NODE EDITOR (2026-11-06): with a kit element in the hand (ball, rod, brace) the trigger fires at the nodes of
## an edit space instead of placing a prefab on a surface (commons/player/kit_node_editor.gd).
var editor: Node3D = null
const KitTest = preload("res://commons/artifacts/playground_kit/kit_test.gd")
const SprayScene := preload("res://commons/context/drawingboard/inventory_spray_can.tscn")
const PenScene := preload("res://commons/context/drawingboard/inventory_trace_pen.tscn")
const ExtinguisherScene := preload("res://commons/artifacts/fire_extinguisher/extinguisher_tool.tscn")
const DrawDot := preload("res://commons/primitives/point/draw_dot.gd")
var _sprayer: RigidBody3D
var _sprayer_key := ""
var _extinguisher: Node3D
var _extinguisher_key := ""
var _pen: Node3D
var _trace: Node3D
var _trace_bead: MeshInstance3D

func setup(p_hand: Node, p_aim: Node3D, p_exclude: Callable = Callable()) -> void:
	hand = p_hand;aim = p_aim
	if p_exclude.is_valid():exclude = p_exclude
	if editor == null:
		editor = preload("res://commons/player/kit_node_editor.gd").new();editor.name = "KitNodeEditor";add_child(editor)
		hand.item_changed.connect(func(_id):editor.first = null)
		hand.item_changed.connect(func(_id): stop_spray())
		hand.config_changed.connect(func(id, _cfg):
			if id == hand.current: stop_spray())
	editor.hand = hand

## Place mode: a thing to place is in the hand (not a worn roll, not a tool), or a thing is lifted.
func placing() -> bool:
	return hand != null and ((hand.current != "" and hand.worn_node() == null and hand.current_tool() == "") or is_instance_valid(hand.lifted))

## Called every frame by the owner. `show` false hides everything (the prism put away, the desktop pointer off).
func update(show := true, delta := 0.0) -> void:
	if hand == null or aim == null:return
	if is_instance_valid(_trace) or (is_instance_valid(_sprayer) and _sprayer.is_physics_processing()) or (is_instance_valid(_extinguisher) and _extinguisher.is_physics_processing()) or (is_instance_valid(_pen) and _pen.is_physics_processing()):
		var world: Node = hand._void()
		if not show or (world != null and (world.recovering or world.returning or not world.ready_for_play)):
			stop_spray()
		elif is_instance_valid(_trace):
			if _trace_tracking():
				_trace_bead.global_position = _trace_tip()
				_trace.sample_inventory_stroke(_trace_bead.global_position)
			else:
				stop_spray()
	var origin := aim.global_position
	# Seed from the live ray after a teleport or the first frame of a preview.
	var blend := 1.0 if delta <= 0.0 or origin.distance_to(_aim_origin) > 2.0 else 1.0-exp(-AIM_RESPONSE*delta)
	_aim_origin = origin
	if _pending != null:
		_pending_t += delta
		if not is_instance_valid(_pending):_pending = null
		elif _pending_t >= HOLD:
			if hand.lift_pointed(aim, REACH, exclude.call()):_dragging = true
			_pending = null
	if is_instance_valid(hand.lifted):
		var at: Dictionary = hand.lifted_placement(aim, REACH, exclude.call())
		if at.ok:
			hand.lifted.global_transform = hand.lifted.global_transform.interpolate_with(at.xform, blend)
		if show:
			_draw_aim(at)
		else:
			_hide_aim()
		return
	var se: Node = _space_editor()
	if se != null:
		_hide_aim()
		if editor != null:editor.hide_all()
		if show:se.space_update(aim, hand)
		else:se.space_hide()
		return
	if editor != null and editor.active():
		_hide_aim()
		if show:editor.update(aim, exclude.call())
		else:editor.hide_all()
		return
	if editor != null:editor.hide_all()
	if not show or not placing():
		_hide_aim()
		return
	var placement: Dictionary = hand.placement_preview(aim, REACH, exclude.call())
	if not placement.ok and hand._void() != null:
		_draw_throw()
	else:
		throw_preview.clear()
		_draw_aim(placement)

func _hide_aim() -> void:
	ghost_ok = false
	throw_preview.clear()
	_throw_stamp = -1000
	if ghost != null:ghost.hide()
	if aim_line != null:aim_line.hide()

func _ensure_aim() -> void:
	if ghost == null:
		ghost = _aim_mesh("PlacementMarker", _marker_mesh())
		aim_line = _aim_mesh("AimLine", ImmediateMesh.new())
		(aim_line.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func _draw_aim(at: Dictionary) -> void:
	_ensure_aim()
	var hit: Dictionary = at.hit
	var origin := aim.global_position
	var forward := -aim.global_basis.z.normalized()
	var depth: float = hand.HANG_REACH if at.hang else REACH
	var endpoint: Vector3 = hit.get("position", origin + forward * depth)
	var normal: Vector3 = hit.get("normal", -forward)
	var up := Vector3.FORWARD if absf(normal.dot(Vector3.UP)) > .98 else Vector3.UP
	ghost.global_transform = Transform3D(Basis.looking_at(-normal, up), endpoint)

	ghost_ok = at.ok
	var ink := PLACE_OK if ghost_ok else PLACE_BLOCKED
	(ghost.material_override as StandardMaterial3D).albedo_color = ink
	(aim_line.material_override as StandardMaterial3D).albedo_color = Color(ink, .65)

	var from := origin
	if aim is Camera3D:
		from += forward * minf(.25, origin.distance_to(endpoint) * .5)
	var ray := aim_line.mesh as ImmediateMesh
	ray.clear_surfaces()
	ray.surface_begin(Mesh.PRIMITIVE_LINES, aim_line.material_override)
	ray.surface_add_vertex(from)
	ray.surface_add_vertex(endpoint)
	ray.surface_end()
	ghost.show()
	aim_line.show()

## Pink is a real throw, green is placement. Refresh stationary predictions at
## 20 Hz for moving targets; any hand/camera or item change updates immediately.
func _draw_throw() -> void:
	_ensure_aim()
	ghost_ok = false
	var key: String = hand.instance_key(hand.current) + "|" + str(hand.yaw_offset)
	var now := Time.get_ticks_msec()
	if throw_preview.is_empty() or key != _throw_key or not aim.global_transform.is_equal_approx(_throw_pose) or now - _throw_stamp >= 50:
		throw_preview = Launch.preview(hand, aim, exclude.call())
		_throw_key = key;_throw_pose = aim.global_transform;_throw_stamp = now
	if not throw_preview.ok:
		# A blocked muzzle must not advertise a usable throwing arc.
		_draw_aim({"hit":{},"hang":false,"ok":false})
		return
	var points: PackedVector3Array = throw_preview.points
	var hit: Dictionary = throw_preview.hit
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	var up := Vector3.FORWARD if absf(normal.dot(Vector3.UP)) > .98 else Vector3.UP
	ghost.global_transform = Transform3D(Basis.looking_at(-normal, up), points[-1])
	(ghost.material_override as StandardMaterial3D).albedo_color = THROW_OK
	(aim_line.material_override as StandardMaterial3D).albedo_color = Color(THROW_OK, .85)
	var mesh := aim_line.mesh as ImmediateMesh
	mesh.clear_surfaces();mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, aim_line.material_override)
	var camera := get_viewport().get_camera_3d()
	var eye: Vector3 = camera.global_position if camera != null else aim.global_position
	for i in range(points.size() - 1):
		var a := points[i];var b := points[i+1]
		var side := (b-a).cross(eye-(a+b)*.5).normalized() * .012
		if side.is_zero_approx():side = aim.global_basis.x * .012
		for p in [a-side,a+side,b+side,a-side,b+side,b-side]:mesh.surface_add_vertex(p)
	mesh.surface_end()
	# A ring means first contact. An arc without a ring continues beyond 3 s.
	ghost.visible = not hit.is_empty()
	aim_line.show()

func _aim_mesh(node_name: String, mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = node_name
	node.mesh = mesh
	node.top_level = true
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = ink
	add_child(node)
	node.global_transform = Transform3D.IDENTITY
	return node

static func _marker_mesh() -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		var a := Vector2.from_angle(TAU * float(i) / 32.0)
		var b := Vector2.from_angle(TAU * float(i + 1) / 32.0)
		# Ring and centre dot, with a tiny depth bias above the exact ray hit.
		for p: Vector2 in [a * .082, b * .082, a * .065, b * .082, b * .065, a * .065, Vector2.ZERO, a * .012, b * .012]:
			mesh.surface_add_vertex(Vector3(p.x, p.y, .003))
	mesh.surface_end()
	return mesh

## THE TRIGGER PRESSED, in this order: a worn roll lays tape; a tool does its one thing; a lifted thing is set down;
## on a thing the hand placed the press waits (a tap places onto it at the release, a hold lifts it); otherwise a
## prefab in the hand is placed. Returns what happened ("" = nothing, the trigger is the world's): worn, rubber, pin,
## set_down, refused, pending, placed.
func press() -> String:
	if hand == null or aim == null:return ""
	if hand.drawing_tool():
		var world: Node = hand._void()
		if world != null and (world.recovering or world.returning or not world.ready_for_play):return "refused"
		match hand.current_tool():
			"spray": _start_spray()
			"extinguisher_jet": _start_extinguisher()
			"trace_pen": _start_pen()
			"trace_bead":
				if not _trace_tracking():return "refused"
				_start_trace()
		return "draw"
	var worn: Node3D = hand.worn_node()
	if worn != null:worn.fire_worn();return "worn"
	var se: Node = _space_editor()
	if se != null:
		var said_space: String = se.space_press(aim, hand)
		if str(se.get("space_notice")) != "":hand.notice = str(se.get("space_notice"))
		return said_space
	if hand.current_tool() == "rubber":return "rubber" if hand.erase_at(aim, REACH, exclude.call()) else "refused"
	if hand.current_tool() == "pin":return "pin" if hand.pin_at(aim, REACH, exclude.call()) != "" else "refused"
	if hand.current_tool() == "test":   # the load test (kit_test.gd): start or undo it on the pointed kit structure
		var did: String = KitTest.toggle_at(aim, REACH, exclude.call(), hand.SURFACES)
		hand.notice = {"started": "testing: what the bars do not hold is loose", "holds": "it holds: nothing moves", "reset": "back on the nodes", "": "point at a ball or rod of the kit"}[did]
		return "test_" + did if did != "" else "refused"
	if is_instance_valid(hand.lifted):_dragging = false;return "set_down" if hand.set_down(aim, REACH, exclude.call()) else "refused"
	if editor != null and editor.active():
		var said: String = editor.press(aim, exclude.call())
		if said == "placed" or said == "first":hand.renew_prefab_selection()
		if editor.notice != "":hand.notice = editor.notice
		return said
	var own: Node = hand.pointed_own(aim, REACH, exclude.call())
	if own is Node3D and own.get("paid_length") == null:
		_pending = own;_pending_t = 0.0;return "pending"
	return _place()

## THE TRIGGER LET GO: a drag sets its thing down; a tap on a placed thing places the prefab onto it. "" = nothing.
func release() -> String:
	if hand == null or aim == null:return ""
	if hand.drawing_tool():
		stop_spray()
		return "draw"
	var worn: Node3D = hand.worn_node()
	if worn != null:
		worn.release_worn()
		return "worn"
	if _dragging and is_instance_valid(hand.lifted):
		_dragging = false
		# refused (pointing at nothing for a wall thing): it stays lifted, and the next press sets it down
		return "set_down" if hand.set_down(aim, REACH, exclude.call()) else "refused"
	_dragging = false
	if _pending != null:
		_pending = null
		return _place()
	return ""

func _start_spray() -> void:
	_pending = null
	var key: String = hand.instance_key(hand.current)
	if not is_instance_valid(_sprayer) or _sprayer_key != key:
		if is_instance_valid(_sprayer): _sprayer.queue_free()
		_sprayer = SprayScene.instantiate()
		_sprayer.inventory_aim = aim
		_sprayer.apply_grid_config(hand.config_for(hand.current))
		for rid in exclude.call():
			_sprayer.inventory_exclusions.append(rid)
		add_child(_sprayer)
		_sprayer_key = key
	_sprayer.fire_inventory()

func _start_extinguisher() -> void:
	_pending = null
	var key: String = hand.instance_key(hand.current)
	if not is_instance_valid(_extinguisher) or _extinguisher_key != key:
		if is_instance_valid(_extinguisher): _extinguisher.queue_free()
		_extinguisher = ExtinguisherScene.instantiate()
		_extinguisher.inventory_aim = aim
		_extinguisher.apply_grid_config(hand.config_for(hand.current))
		for rid in exclude.call():
			_extinguisher.inventory_exclusions.append(rid)
		add_child(_extinguisher)
		_extinguisher_key = key
	_extinguisher.fire_inventory()

func stop_spray() -> void:
	if is_instance_valid(_sprayer): _sprayer.stop_inventory()
	if is_instance_valid(_extinguisher): _extinguisher.stop_inventory()
	if is_instance_valid(_pen): _pen.stop_inventory()
	if is_instance_valid(_trace):
		var stroke := _trace
		_trace = null
		_trace_bead.queue_free()
		_trace_bead = null
		if not stroke.finish_inventory_stroke():stroke.queue_free()

func _trace_tracking() -> bool:
	return not aim is XRController3D or aim.get_has_tracking_data()

func _trace_tip() -> Vector3:
	return aim.to_global(Vector3(0, -0.03, -0.14) if aim is XRController3D else Vector3(0.1, -0.12, -0.65))

func _start_trace() -> void:
	_pending = null
	if is_instance_valid(_trace):return
	var cfg: Dictionary = hand.config_for(hand.current)
	_trace = DrawDot.new()
	_trace.name = "SpatialTrace"
	_trace.begin_inventory_stroke(cfg, _trace_tip())
	add_child(_trace, true)
	_trace_bead = DrawDot.bead_visual(_trace.trail_color)
	add_child(_trace_bead)
	_trace_bead.global_position = _trace_tip()

func _start_pen() -> void:
	_pending = null
	if not is_instance_valid(_pen):
		_pen = PenScene.instantiate()
		_pen.aim = aim
		for rid in exclude.call():
			_pen.exclusions.append(rid)
		add_child(_pen)
	_pen.fire_inventory()

func _place() -> String:
	if hand.current == "" or hand.current_tool() != "":return ""
	if hand._void() != null:
		var world: Node = hand._void()
		if not world.ready_for_play or world.recovering or world.returning:return "refused"
		var preview: Dictionary = hand.placement_preview(aim, REACH, exclude.call())
		if not preview.ok:
			var shot: Node3D = Launch.launch(hand, aim, exclude.call())
			return "launched" if shot != null else "refused"
	var made: Node3D = hand.spawn_where_pointed(aim, REACH, exclude.call())
	return "placed" if made != null else "refused"

## THE GRIP: a lifted thing, or the thing pointed at if the hand placed it, is taken back. False when it was not
## the hand's to take: the grip is then the world's (the Void's grab).
func grip() -> bool:
	if hand == null or aim == null:return false
	_pending = null
	if is_instance_valid(hand.lifted):_dragging = false;hand.cancel_lift();return true
	var se: Node = _space_editor()
	if se != null and se.space_grip():return true
	if editor != null and editor.active() and editor.first != null:editor.first = null;return true   # a half-made rod let go
	if hand.pointed_own(aim, REACH, exclude.call()) == null:
		return editor != null and editor.grip()   # the node editor: pointing at no node clears the edit space
	return hand.erase_at(aim, REACH, exclude.call())

## THE SPACE EDITOR (2026-11-06): a scaffold workstation whose glass box is the editor (display.gd `space`) takes the
## EMPTY hand while the player stands in its box: the trigger makes the piece at the place the ray meets, the grip
## takes a placed one away (group space_editors, first come first served). Null when none claims the aim.
func space_claims() -> bool:return _space_editor() != null

func _space_editor() -> Node:
	if hand == null or aim == null or is_instance_valid(hand.lifted):return null
	for n in get_tree().get_nodes_in_group("space_editors"):
		if n.has_method("space_active") and n.space_active(hand, aim):return n
	return null
