extends Node3D
class_name HandCanvas
## THE HAND CANVAS: FIVE SHEETS OF GLASS, AND WHAT PASSES THROUGH THEM.
## Palle, 2026-10-30: "a large transparency canvas for hand painting. Imagine you have multiple indicators on your
## hands and you can touch the canvas with one or many - one finger, two fingers, three, or the whole hand - and
## the stroke changes." Palle, 2026-11-28: "it should be 5 sheet of glass. imagine thin layers of glass describing
## the slice of a body, or hand movement, like a petscan."
##
## So the canvas is a STACK: `sheets` thin panes, `sheet_gap` apart, on two uprights. Each sheet keeps the SLICE of
## whatever crosses its plane, as a scanner does: a finger is a small disc (longer when it lies along the glass), a
## palm a band between the four rays from wrist to knuckle, a wrist and a forearm larger discs, a head that leans
## in a ring. One fingertip touching the front sheet is a dot that grows as it goes in; the whole hand pushed
## through to the wrist is cut five times, fingers on the deep sheets and the palm on the near ones. What moves
## leaves its trail on every sheet it crosses, in the left or the right hand's colour.
##
## The body is read from the rig: the hand skeletons (Wrist, four bones a finger, Tip), the arm skeletons the body
## carries (UpperArm, LowerArm, Hand; posed by IK, so read when the skeleton reports its final pose) and the
## camera for the head. Each bone-to-bone segment is a capsule of the
## radius below; where a capsule crosses a sheet the slice is a disc, stretched along the glass by how obliquely
## it crosses, and a capsule end nearer the sheet than its radius is cut as a sphere. The shoulders and the trunk
## come from the rig's own estimate of them (TorsoEstimator): a bar between the shoulders and a trunk under it.
##
## THE PAINT IS SEE-THROUGH, or the five could not be read through one another. A slice is as solid as
## `paint_alpha` and slices LAYER: where a later one crosses an earlier one the paint is denser. For that a mark
## must have ONE opacity however long a hand rests in the sheet, so it is not drawn translucent tick by tick
## (that piles up to solid in a few frames). Each sheet has a WET layer where what is crossing it now is drawn
## opaque; the sheet shows that layer at `paint_alpha` over its DRY layer. When nothing crosses the sheet any
## more, the wet layer is stamped into the dry one at that opacity and emptied. The layers are viewports that
## never clear and render only when something is drawn (a never-clearing viewport that renders every frame
## replays its last draw list every frame). They hold premultiplied colour, which is what drawing onto a
## transparent target leaves; the sheet's shader un-multiplies it, over the glass's own faint tint.
## Pens mark the front sheet too (ada_writable_board).
## Config: width, height, px_per_m, sheets, sheet_gap, left_colour, right_colour, body_colour, paint_alpha.

@export var width := 4.0
@export var height := 2.5
@export var px_per_m := 320.0
## how many sheets, and how far apart: five at 4 cm cut a hand pushed in to the wrist from fingertips to palm
@export var sheets := 5
@export var sheet_gap := 0.04
@export var left_colour := Color("3ab0ff")
@export var right_colour := Color("ff9a3c")
## the head, the shoulders and the trunk: what is not a hand or an arm
@export var body_colour := Color("efe9dc")
## how solid a slice is: 1.0 hides everything behind it
@export var paint_alpha := 0.55
## ONE sheet's tint: looking through five, the far ones are a little hazier than the near
@export var glass_tint := Color(0.78, 0.9, 0.95, 0.05)

const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Little"]
## capsule radii in metres: a finger's three segments, a ray from wrist to knuckle, and the rest of the arm
const FINGER_R := {"Thumb": 0.0095, "Index": 0.008, "Middle": 0.0085, "Ring": 0.0078, "Little": 0.007}
const RAY_R := 0.010
const PALM_THICK := 0.026   # the band between the four rays
const WRIST_R := 0.024
const FOREARM_R := 0.030
const UPPER_ARM_R := 0.040
const HEAD_R := 0.095
const HEAD_RING := 0.008    # the head is drawn as its outline
const SHOULDER_R := 0.065   # the bar from shoulder to shoulder
const TRUNK_R := 0.12       # and the trunk under it
const TRUNK_LENGTH := 0.46
const SURFACE_THICKNESS := 0.0   # the front sheet's face is the stack's z = 0 (kept for what read the old pane's offset)
const IDLE := 0          # nothing wet
const PAINTING := 1      # something is crossing the sheet: its marks are in the wet layer
const COMMITTING := 2    # those marks being stamped into the dry layer and the wet one emptied
## A sheet: its dry layer with the wet one over it at the paint's opacity, over the glass's tint. The layers hold
## premultiplied, sRGB-encoded colour, so they are composited as they are and made straight and linear last.
const SHEET_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D dry : filter_linear, repeat_disable;
uniform sampler2D wet : filter_linear, repeat_disable;
uniform float op = 0.0;
uniform vec4 tint = vec4(0.78, 0.9, 0.95, 0.05);
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
void fragment() {
	vec4 c = texture(dry, UV);
	vec4 w = texture(wet, UV) * op;
	c = w + c * (1.0 - w.a);
	c = c + vec4(tint.rgb * tint.a, tint.a) * (1.0 - c.a);
	ALBEDO = to_linear(c.a > 0.001 ? clamp(c.rgb / c.a, 0.0, 1.0) : vec3(0.0));
	ALPHA = c.a;
}
"""

var _sheets: Array = []             # per sheet: {dry, stamper, wet, strokes, mat, pending, tail, last, stamps, state, ...}
var _gen := 0                       # counts builds and clears: a commit that wakes in another one stops
var _hands: Array = []              # {skel, side, parts: [{a, b, r, key}], rays: [[wrist, metacarpal, proximal] x4], wrist}
var _arms: Array = []               # {skel, side, parts: [{a, b, r, key}], arm: true}
var _arm_wired: Dictionary = {}     # arm skeleton id -> its final pose is being listened for
var _arm_at: Dictionary = {}        # arm skeleton id -> {bone: where it was, in the world, when last posed}
var _torso: Node                    # the rig's estimate of the shoulders (TorsoEstimator), if it has one
var _scan_t := 0.0
var touching: Dictionary = {"L": 0, "R": 0}   # slices of each hand on the FRONT sheet this tick
var slices: PackedInt32Array = PackedInt32Array()   # marks on each sheet this tick, whatever made them
var marks := 0                      # marks drawn so far

func _ready() -> void:
	add_to_group("ada_writable_board")
	_build()

func apply_grid_config(config: Dictionary) -> void:
	width = clampf(float(config.get("width", width)), 1.0, 12.0)
	height = clampf(float(config.get("height", height)), 1.0, 4.0)
	px_per_m = clampf(float(config.get("px_per_m", px_per_m)), 64.0, 800.0)
	sheets = clampi(int(config.get("sheets", sheets)), 1, 8)
	sheet_gap = clampf(float(config.get("sheet_gap", sheet_gap)), 0.01, 0.3)
	paint_alpha = clampf(float(config.get("paint_alpha", paint_alpha)), 0.05, 1.0)
	if config.has("left_colour"):left_colour = Color(str(config.left_colour))
	if config.has("right_colour"):right_colour = Color(str(config.right_colour))
	if config.has("body_colour"):body_colour = Color(str(config.body_colour))
	if is_inside_tree():
		for c in get_children():remove_child(c);c.queue_free()
		_build()

## The plane of sheet k in the canvas's own space: the front sheet at 0, the others behind it (-Z).
func sheet_z(k: int) -> float:
	return -float(k) * sheet_gap

## A paint layer: a transparent viewport, cleared once now and never again, that renders only when asked.
func _layer(n: String, px: Vector2i) -> SubViewport:
	var vp := SubViewport.new();vp.name = n;vp.size = px;vp.transparent_bg = true;vp.disable_3d = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE;vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	return vp

func _build() -> void:
	_gen += 1
	var px := Vector2i(int(width * px_per_m), int(height * px_per_m))
	var depth: float = sheet_gap * float(sheets - 1)
	var shader := Shader.new();shader.code = SHEET_SHADER
	var premultiplied := CanvasItemMaterial.new();premultiplied.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_sheets.clear();slices.resize(sheets);slices.fill(0)
	for k in sheets:
		var dry := _layer("Dry%d" % k, px)
		var stamper := Node2D.new();stamper.name = "Stamps";stamper.material = premultiplied;stamper.draw.connect(_draw_stamps.bind(k));dry.add_child(stamper)
		var wet := _layer("Wet%d" % k, px)
		var strokes := Node2D.new();strokes.name = "Strokes";strokes.draw.connect(_draw_wet.bind(k));wet.add_child(strokes)
		var mat := ShaderMaterial.new();mat.shader = shader
		mat.set_shader_parameter("dry", dry.get_texture());mat.set_shader_parameter("wet", wet.get_texture())
		mat.set_shader_parameter("op", 0.0);mat.set_shader_parameter("tint", glass_tint)
		var pane := MeshInstance3D.new();pane.name = "Sheet%d" % k;var quad := QuadMesh.new();quad.size = Vector2(width, height);pane.mesh = quad
		pane.material_override = mat;pane.position = Vector3(0, height / 2, sheet_z(k));add_child(pane)
		# a lit edge along the top and the foot of each sheet, so five read as five
		for y in [height + .003, -.003]:
			_box("Edge%d" % k, Vector3(0, y, sheet_z(k)), Vector3(width, .006, .006), Color("cfe3e6"), true)
		_sheets.append({"dry": dry, "stamper": stamper, "wet": wet, "strokes": strokes, "mat": mat, "pending": [], "tail": [], "last": {}, "stamps": [], "state": IDLE, "dry_list": {}})
	# the frame, as Point Trace's glass wall: two uprights on feet and a top bar, as deep as the stack
	for x in [-width / 2 - .03, width / 2 + .03]:
		_box("Upright", Vector3(x, height / 2, -depth / 2), Vector3(.06, height + .1, depth + .08), Color("737d7c"))
		_box("Foot", Vector3(x, .02, -depth / 2), Vector3(.34, .04, depth + .7), Color("737d7c"))
	_box("Top", Vector3(0, height + .05, -depth / 2), Vector3(width + .12, .04, depth + .06), Color("9fb3b1"))
	# a body the pointer and a placing ray can hit; it stands on the floor, and is the whole stack thick
	var body := StaticBody3D.new();body.name = "GlassContact";body.collision_layer = 1
	var cs := CollisionShape3D.new();var shape := BoxShape3D.new();shape.size = Vector3(width, height, depth + .024);cs.shape = shape
	body.position = Vector3(0, height / 2, -depth / 2);body.add_child(cs);add_child(body)
	var label := Label3D.new();label.font_size = 26;label.pixel_size = .0025
	label.text = "HAND CANVAS · %s of glass · reach in: each keeps the slice of what passes through it" % ("one sheet" if sheets == 1 else "%d sheets" % sheets)
	# over the top bar: under the pane's foot, where it used to be, it is in the floor the canvas stands on
	label.modulate = Color("9fb3b1");label.position = Vector3(0, height + .14, .04);add_child(label)
	_hands.clear();_arms.clear();marks = 0

func _box(n: String, at: Vector3, size: Vector3, col: Color, lit := false) -> void:
	var mi := MeshInstance3D.new();mi.name = n;var b := BoxMesh.new();b.size = size;mi.mesh = b
	var m := StandardMaterial3D.new();m.albedo_color = col;m.roughness = .6;m.metallic = .3
	if lit:m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m;mi.position = at;add_child(mi)

## The writing face in GLOBAL space, as the whiteboard answers the pen (draw_dot.gd): the front sheet.
func write_surfaces() -> Array:
	var xf := global_transform
	return [{"origin": xf * Vector3(0, height / 2, 0.001), "normal": (xf.basis * Vector3(0, 0, 1)).normalized(),
		"u": (xf.basis * Vector3(1, 0, 0)).normalized(), "v": (xf.basis * Vector3(0, 1, 0)).normalized(), "half_w": width / 2, "half_h": height / 2}]

## The CURRENT rig: the XROrigin3D above the current camera (VR), the xr_origin group, or the current origin at the
## top of the scene (desktop) - the lookup punching_bag.gd's _rig_controllers() uses.
func _rig_origin() -> Node:
	var origin: Node = get_viewport().get_camera_3d()
	while origin != null and not origin is XROrigin3D: origin = origin.get_parent()
	if origin == null: origin = get_tree().get_first_node_in_group("xr_origin")
	if origin == null:
		# desktop: the camera is the walker's, and the rig stands beside it at the top of the scene
		var scene: Node = get_tree().current_scene
		for child in (scene.get_children() if scene else []):
			if child is XROrigin3D and child.current: origin = child; break
	return origin

## The body on the rig, as capsules: every tracked hand (a Skeleton3D with fingertip bones) and every arm (one with
## a LowerArm bone). Looked for once a second, on the RIG: a search of the whole scene tree took 14-31 ms in the
## tower, a hitch longer than a 90 Hz frame every second (2026-11-09).
func _scan_hands() -> void:
	_hands.clear();_arms.clear()
	var origin := _rig_origin()
	if origin == null: return
	_torso = origin.find_child("TorsoEstimator", true, false)
	for sk in origin.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D
		if s.find_bone("LowerArm") >= 0:
			var arm_side := "L" if str(s.get_parent().name).to_lower().begins_with("left") else "R"
			var upper := s.find_bone("UpperArm");var lower := s.find_bone("LowerArm");var hand := s.find_bone("Hand")
			var arm_parts: Array = []
			if upper >= 0:arm_parts.append({"a": upper, "b": lower, "r": UPPER_ARM_R, "key": "upper"})
			if hand >= 0:arm_parts.append({"a": lower, "b": hand, "r": FOREARM_R, "key": "fore"})
			_arms.append({"skel": s, "side": arm_side, "parts": arm_parts, "arm": true})
			# an arm is posed by a modifier (two-bone IK): its bones are where the arm is only at the moment the
			# skeleton reports its final pose, so they are read then and kept
			if not _arm_wired.has(s.get_instance_id()):
				_arm_wired[s.get_instance_id()] = true
				s.skeleton_updated.connect(_arm_posed.bind(s))
			continue
		var side := ""
		for sfx in ["L", "R"]:
			if s.find_bone("Index_Tip_" + sfx) >= 0:side = sfx
		if side == "":continue
		var wrist := s.find_bone("Wrist_" + side)
		var parts: Array = [];var rays: Array = []
		if wrist >= 0:parts.append({"a": wrist, "b": wrist, "r": WRIST_R, "key": "wrist"})
		for finger in FINGERS:
			var chain: Array = []
			for joint in ["Metacarpal", "Proximal", "Intermediate", "Distal", "Tip"]:
				var i := s.find_bone("%s_%s_%s" % [finger, joint, side])
				if i >= 0:chain.append(i)
			if chain.is_empty():continue
			# wrist to knuckle is a ray of the palm; from the knuckle out, the finger itself
			var knuckle := s.find_bone("%s_Proximal_%s" % [finger, side])
			var before: int = wrist
			for i in chain:
				var in_palm: bool = knuckle >= 0 and chain.find(i) <= chain.find(knuckle)
				if before >= 0:parts.append({"a": before, "b": i, "r": RAY_R if in_palm else float(FINGER_R[finger]), "key": "%s%d" % [finger, i]})
				before = i
			if finger != "Thumb" and knuckle >= 0 and wrist >= 0:
				var meta := s.find_bone("%s_Metacarpal_%s" % [finger, side])
				rays.append([wrist, meta if meta >= 0 else wrist, knuckle])
		_hands.append({"skel": s, "side": side, "parts": parts, "rays": rays, "wrist": wrist})

func _physics_process(delta: float) -> void:
	_scan_t -= delta
	if _scan_t <= 0.0:_scan_hands();_scan_t = 1.0
	var per_sheet: Array = []
	for k in sheets:per_sheet.append([])
	touching = {"L": 0, "R": 0}
	for body in _hands + _arms:
		var s: Skeleton3D = body.skel
		if not is_instance_valid(s) or not s.is_inside_tree():continue
		# a hand given the old way, as fingertip bones only (a probe written before the stack): each tip a sphere
		# as wide as the old touch band
		var parts: Array = body.parts if body.has("parts") else (body.get("tips", []) as Array).map(func(i): return {"a": i, "b": i, "r": 0.025, "key": "tip%d" % i})
		if parts.is_empty():continue
		# a hand or an arm nowhere near the stack is not read bone by bone (most ticks, on most floors). Its LAST
		# bone is the one asked: a fingertip, or the arm's wrist end (a shoulder is never near the glass)
		var reach: Vector3 = _bone_local(body, s, int(parts[-1].b))
		if absf(reach.x) > width / 2 + 0.6 or reach.y < -0.6 or reach.y > height + 0.6 or reach.z > 0.6 or reach.z < sheet_z(sheets - 1) - 0.6:continue
		var col: Color = left_colour if body.side == "L" else right_colour
		var at: Dictionary = {}   # bone -> its place in the canvas's own space, read once
		for part in parts:
			for i in [part.a, part.b]:
				if not at.has(i):at[i] = _bone_local(body, s, i)
		var who: String = "%s%d:" % [body.side, s.get_instance_id()]
		for k in sheets:
			var z: float = sheet_z(k);var found: Array = per_sheet[k];var count := found.size()
			for part in parts:
				var cut: Dictionary = _cut(at[part.a], at[part.b], float(part.r), z)
				if not cut.is_empty():cut["key"] = who + str(part.key);cut["col"] = col;found.append(cut)
			# the palm: a band through the places where the four rays cross this sheet
			var band: Array = []
			for ray in body.get("rays", []):
				for j in ray.size() - 1:
					for i in [ray[j], ray[j + 1]]:
						if not at.has(i):at[i] = _bone_local(body, s, i)
					var a: Vector3 = at[ray[j]];var b: Vector3 = at[ray[j + 1]]
					if (a.z - z) * (b.z - z) < 0.0:
						band.append(_px(a.lerp(b, (a.z - z) / (a.z - b.z))));break
			for j in band.size() - 1:
				found.append({"key": who + "palm%d" % j, "a": band[j], "b": band[j + 1], "r": PALM_THICK / 2 * px_per_m, "col": col})
			if k == 0 and (body.has("rays") or not body.has("parts")):   # a hand, not an arm
				touching[body.side] = int(touching[body.side]) + found.size() - count
	# the head: a sphere at the eyes, drawn as the outline of its slice
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var head: Vector3 = to_local(cam.global_position)
		for k in sheets:
			var d: float = absf(head.z - sheet_z(k))
			if d < HEAD_R:(per_sheet[k] as Array).append({"key": "head", "a": _px(head), "b": _px(head), "r": sqrt(HEAD_R * HEAD_R - d * d) * px_per_m, "col": body_colour, "ring": true})
	# the shoulders and the trunk under them, where the rig estimates them: a body leaning into the stack
	if is_instance_valid(_torso) and _torso.get("left_shoulder_pos") != null:
		var ls: Vector3 = to_local(_torso.get("left_shoulder_pos"));var rs: Vector3 = to_local(_torso.get("right_shoulder_pos"))
		var mid: Vector3 = (ls + rs) / 2.0
		if mid.z < 0.6 and mid.z > sheet_z(sheets - 1) - 0.6 and absf(mid.x) < width / 2 + 0.6 and ls != rs:
			for k in sheets:
				for part in [[ls, rs, SHOULDER_R, "shoulders"], [mid, mid - Vector3(0, TRUNK_LENGTH, 0), TRUNK_R, "trunk"]]:
					var cut: Dictionary = _cut(part[0], part[1], float(part[2]), sheet_z(k))
					if not cut.is_empty():cut["key"] = str(part[3]);cut["col"] = body_colour;(per_sheet[k] as Array).append(cut)
	for k in sheets:
		# what lies wholly off the pane is not on it
		var on_pane: Array = (per_sheet[k] as Array).filter(func(m): return (m.a as Vector2).x > -m.r and (m.a as Vector2).x < width * px_per_m + m.r and (m.a as Vector2).y > -m.r and (m.a as Vector2).y < height * px_per_m + m.r)
		tell(k, on_pane)

## An arm's skeleton has just been given its final pose: where its three bones are, in the world.
func _arm_posed(s: Skeleton3D) -> void:
	if not is_instance_valid(s):return
	var at: Dictionary = {}
	for i in s.get_bone_count():at[i] = s.global_transform * s.get_bone_global_pose(i).origin
	_arm_at[s.get_instance_id()] = at

## Where a bone is, in the canvas's own space: a hand's from its skeleton now, an arm's from when it was last posed
## (far away if it has not been yet).
func _bone_local(body: Dictionary, s: Skeleton3D, i: int) -> Vector3:
	if body.get("arm", false):
		var at: Dictionary = _arm_at.get(s.get_instance_id(), {})
		return to_local(at[i]) if at.has(i) else Vector3(INF, INF, INF)
	return to_local(s.global_transform * s.get_bone_global_pose(i).origin)

## What is cutting sheet k this tick, by name (for looking and for probes): "R<id>:Index9", "L<id>:palm0", "head".
func cutting(k: int) -> Array:
	return (_sheets[k] as Dictionary).get("keys", [])

## A place in the canvas's own space as a pixel of a sheet.
func _px(p: Vector3) -> Vector2:
	return Vector2((p.x + width / 2) * px_per_m, (height - p.y) * px_per_m)

## Where the capsule from a to b, of radius r, meets the plane z: {a, b, r} in sheet pixels (a disc when a == b),
## or nothing. Crossing, the slice is the capsule's own width, drawn out along the glass by how much it leans
## (a finger laid nearly flat is cut long); not crossing, an end nearer the plane than r is cut as a sphere, and a
## capsule lying along the plane within r as its whole length.
func _cut(a: Vector3, b: Vector3, r: float, z: float) -> Dictionary:
	var da: float = a.z - z;var db: float = b.z - z
	if da * db < 0.0:
		var p: Vector3 = a.lerp(b, da / (da - db))
		var dir: Vector3 = (b - a).normalized();var along := Vector2(dir.x, dir.y)
		var lean: float = minf(along.length() / maxf(absf(dir.z), 0.25), 3.0)   # the tangent of the lean, held to three
		# a leaning cylinder is cut as an ellipse r / cos long: a disc of r drawn out by the difference
		var reach: Vector2 = along.normalized() * r * (sqrt(1.0 + lean * lean) - 1.0) * px_per_m if along.length() > 0.001 else Vector2.ZERO
		return {"a": _px(p) - Vector2(reach.x, -reach.y), "b": _px(p) + Vector2(reach.x, -reach.y), "r": r * px_per_m}
	var near_a: bool = absf(da) < r;var near_b: bool = absf(db) < r
	if near_a and near_b:
		var d: float = maxf(absf(da), absf(db))
		return {"a": _px(a), "b": _px(b), "r": sqrt(r * r - d * d) * px_per_m}
	if near_a:return {"a": _px(a), "b": _px(a), "r": sqrt(r * r - da * da) * px_per_m}
	if near_b:return {"a": _px(b), "b": _px(b), "r": sqrt(r * r - db * db) * px_per_m}
	return {}

## What crosses sheet k this tick: marks {key, a, b, r, col} in sheet pixels (a == b for a disc; "ring" for an
## outline). None means nothing crosses it. The body calls this every physics tick for every sheet; a probe may
## call it instead (with physics processing off).
func tell(k: int, found: Array) -> void:
	var sheet: Dictionary = _sheets[k]
	slices[k] = found.size();sheet["keys"] = found.map(func(m): return str(m.key))
	if found.is_empty():
		sheet.last = {}
		if sheet.state == PAINTING:_commit(k)   # nothing crosses the sheet any more: what it holds wet is finished
		return
	var last: Dictionary = sheet.last;var now: Dictionary = {}
	for m in found:
		var col: Color = m.col;col.a = 1.0   # opaque in the wet layer; the layer as a whole is shown, and stamped, at paint_alpha
		var middle: Vector2 = ((m.a as Vector2) + (m.b as Vector2)) / 2.0
		if m.get("ring", false):
			(sheet.pending as Array).append({"ring": true, "a": m.a, "r": m.r, "col": col})
		else:
			(sheet.pending as Array).append({"a": m.a, "b": m.b, "r": m.r, "col": col})
			# and from where this mark was a tick ago, so that a fast hand leaves a line and not beads
			if last.has(m.key) and (last[m.key] as Vector2).distance_to(middle) > 0.5:
				(sheet.pending as Array).append({"a": last[m.key], "b": middle, "r": m.r, "col": col})
		now[m.key] = middle
	sheet.last = now
	if sheet.state == IDLE:
		sheet.state = PAINTING
		(sheet.mat as ShaderMaterial).set_shader_parameter("op", paint_alpha)
		_flush(k)
	elif sheet.state == PAINTING:_flush(k)
	# COMMITTING: the marks wait in `pending` until the wet layer has been emptied

## The wet layer draws what is waiting, once: a redraw and one render belong together (see the header).
func _flush(k: int) -> void:
	var sheet: Dictionary = _sheets[k]
	(sheet.strokes as Node2D).queue_redraw();(sheet.wet as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw_wet(k: int) -> void:
	var sheet: Dictionary = _sheets[k];var node: Node2D = sheet.strokes
	# while the sheet is being committed only its own last marks (`tail`) may still land; new ones wait
	var waiting: Array = sheet.tail if sheet.state == COMMITTING else sheet.pending
	var frame: Array = _unrendered(sheet)
	marks += waiting.size();frame.append_array(waiting);waiting.clear()
	for m in frame:
		if m.get("ring", false):
			node.draw_arc(m.a, maxf(float(m.r) - HEAD_RING * px_per_m / 2, 1.0), 0.0, TAU, 48, m.col, HEAD_RING * px_per_m, true)
		elif (m.a as Vector2).distance_to(m.b) < .5:node.draw_circle(m.a, m.r, m.col)
		else:
			node.draw_line(m.a, m.b, m.col, float(m.r) * 2.0, true)
			node.draw_circle(m.a, m.r, m.col);node.draw_circle(m.b, m.r, m.col)

## What a layer's draw list holds and has not rendered yet. A canvas item keeps ONE list and every redraw
## replaces it, and a redraw runs after each physics tick: with two ticks before one frame the first tick's
## marks would be replaced before they were ever rendered (a dashed line). So a redraw in the same frame
## draws that frame's earlier entries again with the new ones.
func _unrendered(holder: Dictionary) -> Array:
	var now: int = Engine.get_frames_drawn()
	if int(holder.get("frame_id", -1)) != now:holder["frame"] = [];holder["frame_id"] = now
	return holder["frame"]

## What a sheet holds wet goes into its dry layer, at the paint's opacity, and the wet layer is emptied.
## Three frames, in each of which the sheet shows the marks exactly once.
func _commit(k: int) -> void:
	var sheet: Dictionary = _sheets[k]
	if sheet.state != PAINTING:return
	var gen := _gen
	sheet.state = COMMITTING
	sheet.tail = sheet.pending;sheet.pending = []
	# one frame for the last marks to be in the wet layer: those queued just now (`tail`), and any already in
	# its draw list that no frame has rendered yet
	_flush(k)
	await RenderingServer.frame_post_draw
	if gen != _gen:return
	# next frame the dry layer takes them, and in that same frame the sheet stops showing the wet layer
	(sheet.stamps as Array).append({"tex": (sheet.wet as SubViewport).get_texture(), "op": paint_alpha})
	(sheet.stamper as Node2D).queue_redraw();(sheet.dry as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
	(sheet.mat as ShaderMaterial).set_shader_parameter("op", 0.0)
	await RenderingServer.frame_post_draw
	if gen != _gen:return
	# the wet layer emptied: one cleared render with nothing drawn (`tail` is empty by now)
	(sheet.wet as SubViewport).render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	_flush(k)
	await RenderingServer.frame_post_draw
	if gen != _gen:return
	sheet.state = IDLE
	if not (sheet.pending as Array).is_empty():   # something came into the sheet meanwhile
		sheet.state = PAINTING
		(sheet.mat as ShaderMaterial).set_shader_parameter("op", paint_alpha)
		_flush(k)

## Finished marks are stamped: the wet layer's (premultiplied) picture, scaled to the paint's opacity.
func _draw_stamps(k: int) -> void:
	var sheet: Dictionary = _sheets[k]
	var frame: Array = _unrendered(sheet.dry_list)
	frame.append_array(sheet.stamps);(sheet.stamps as Array).clear()
	for s in frame:(sheet.stamper as Node2D).draw_texture(s.tex, Vector2.ZERO, Color(s.op, s.op, s.op, s.op))

## For looking and for probes: sheet k's paint as the sheet shows it - what is finished, with what is crossing it
## now over that at the paint's opacity. Premultiplied alpha, as the layers hold it; without the glass's tint.
## With something crossing the sheet the two layers are put together here on the CPU, which takes a moment.
func image(k: int = 0) -> Image:
	var sheet: Dictionary = _sheets[k]
	var out: Image = (sheet.dry as SubViewport).get_texture().get_image()
	var op: float = float((sheet.mat as ShaderMaterial).get_shader_parameter("op"))
	if op <= 0.0:return out
	var top: Image = (sheet.wet as SubViewport).get_texture().get_image()
	if out.get_format() != Image.FORMAT_RGBA8:out.convert(Image.FORMAT_RGBA8)
	if top.get_format() != Image.FORMAT_RGBA8:top.convert(Image.FORMAT_RGBA8)
	var o: PackedByteArray = out.get_data();var t: PackedByteArray = top.get_data()
	for i in range(3, t.size(), 4):
		var ta: int = t[i]
		if ta == 0:continue
		var keep: float = 1.0 - ta / 255.0 * op
		for c in 4:o[i - 3 + c] = int(clampf(t[i - 3 + c] * op + o[i - 3 + c] * keep, 0.0, 255.0))
	return Image.create_from_data(out.get_width(), out.get_height(), false, Image.FORMAT_RGBA8, o)

## Everything wiped: every layer of every sheet cleared once, with nothing drawn into it that frame so the clear lands.
func clear() -> void:
	_gen += 1   # a commit under way stops where it is
	marks = 0
	for k in sheets:
		var sheet: Dictionary = _sheets[k]
		(sheet.pending as Array).clear();(sheet.tail as Array).clear();(sheet.stamps as Array).clear()
		sheet["frame"] = [];sheet.dry_list["frame"] = [];sheet.last = {};sheet.state = IDLE
		(sheet.mat as ShaderMaterial).set_shader_parameter("op", 0.0)
		(sheet.dry as SubViewport).render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		(sheet.stamper as Node2D).queue_redraw();(sheet.dry as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		(sheet.wet as SubViewport).render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		_flush(k)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
