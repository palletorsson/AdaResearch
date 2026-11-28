extends Node3D
class_name HandCanvas
## THE HAND CANVAS (Palle, 2026-10-30: "a large transparency canvas for hand painting. Imagine you have multiple
## indicators on your hands and you can touch the canvas with one or many - one finger, two fingers, three, or
## the whole hand - and the stroke changes"). A big pane of glass on uprights, like Point Trace's GlassWall, that
## the HANDS paint: every fingertip bone of every tracked hand (Thumb/Index/Middle/Ring/Little _Tip_L/R) and the
## knuckle under the middle finger are INDICATORS; one that comes within `touch_depth` of the face leaves a mark,
## and each frame it stays, a segment. How many of one hand's indicators touch at once decides the stroke:
## one fingertip a thin line, two a double-width one, three wider still, four a broad band, the whole hand (five
## tips and the knuckle) a soft wash. The touch band is asymmetric: `touch_depth` in front of the face and
## `press_depth` behind it, since a hand on a controller pushes through the glass rather than stopping at it. Left and right hands paint in their own colours.
##
## THE PAINT IS SEE-THROUGH (Palle, 2026-11-28: "transparency so we can paint into those transparent sheets we
## reach and paint on"). A line lets `1 - paint_alpha` of the room through, a wash `1 - wash_alpha`, and strokes
## LAYER: where one crosses another the paint is denser and the colours mix. For that a stroke must have ONE
## opacity however long a finger rests, so it is not drawn translucent segment by segment (those would pile up
## to solid within a few frames). Each hand has a WET layer where its stroke in progress is drawn opaque; the
## pane shows that layer at the stroke's opacity over the DRY one. When the hand lifts, or changes between line
## and wash, the wet layer is stamped into the dry one at that opacity and emptied. The layers are viewports
## that never clear and render only when something is drawn (a never-clearing viewport that renders every frame
## replays its last draw list every frame). They hold premultiplied colour, which is what drawing onto a
## transparent target leaves; the pane's shader un-multiplies it before it reaches the eye.
## Pens mark the glass too (ada_writable_board).
## Config: width, height, px_per_m, touch_depth, left_colour, right_colour, paint_alpha, wash_alpha.

@export var width := 4.0
@export var height := 2.5
@export var px_per_m := 320.0
@export var touch_depth := 0.025
## how far THROUGH the glass an indicator still counts: a hand holding a controller cannot stop at the glass, it
## goes in, and an open hand pressed to its knuckle has its relaxed fingertips 5-6 cm past the face (measured)
@export var press_depth := 0.08
@export var left_colour := Color("3ab0ff")
@export var right_colour := Color("ff9a3c")
## how solid a line is: 1.0 is paint that hides the room, as it was before 2026-11-28
@export var paint_alpha := 0.55
## how solid the whole hand's wash is (never more solid than a line)
@export var wash_alpha := 0.35
## stroke width in metres for 1, 2, 3, 4 and 5+ touching indicators
@export var widths: PackedFloat32Array = PackedFloat32Array([0.012, 0.028, 0.05, 0.08, 0.14])
@export var glass_tint := Color(0.78, 0.9, 0.95, 0.14)

const TIPS := ["Thumb_Tip", "Index_Tip", "Middle_Tip", "Ring_Tip", "Little_Tip"]
const KNUCKLE := "Middle_Proximal"
const SURFACE_THICKNESS := 0.012
const SIDES := ["L", "R"]
const IDLE := 0          # nothing wet
const PAINTING := 1      # a stroke in progress in the wet layer
const COMMITTING := 2    # that stroke being stamped into the dry layer and the wet one emptied
## The pane: the dry layer with each hand's wet layer over it at its stroke's opacity. The layers hold
## premultiplied, sRGB-encoded colour, so they are composited as they are and made straight and linear last.
const PANE_SHADER := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D dry : filter_linear, repeat_disable;
uniform sampler2D wet_l : filter_linear, repeat_disable;
uniform sampler2D wet_r : filter_linear, repeat_disable;
uniform float op_l = 0.0;
uniform float op_r = 0.0;
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}
void fragment() {
	vec4 c = texture(dry, UV);
	vec4 l = texture(wet_l, UV) * op_l;
	vec4 r = texture(wet_r, UV) * op_r;
	c = l + c * (1.0 - l.a);
	c = r + c * (1.0 - r.a);
	ALBEDO = to_linear(c.a > 0.001 ? clamp(c.rgb / c.a, 0.0, 1.0) : vec3(0.0));
	ALPHA = c.a;
}
"""

var _vp: SubViewport                # the DRY layer: every finished stroke, at its own opacity
var _paint: Node2D                  # stamps a finished stroke into it
var _stamps: Array = []             # {tex: Texture2D, op: float} to stamp at the next draw
var _dry: Dictionary = {}           # the dry layer's draw list not yet rendered (see _unrendered)
var _wet: Dictionary = {}           # side -> {vp, node, pending, tail, last, op, next_op, state}
var _mat: ShaderMaterial
var _gen := 0                       # counts builds and clears: a commit that wakes in another one stops
var _hands: Array = []              # {skel: Skeleton3D, side: "L"/"R", tips: Array[int], knuckle: int}
var _scan_t := 0.0
var touching: Dictionary = {"L": 0, "R": 0}   # indicators of each hand on the glass this frame
var marks := 0                      # segments drawn so far
var _pane: MeshInstance3D

func _ready() -> void:
	add_to_group("ada_writable_board")
	_build()

func apply_grid_config(config: Dictionary) -> void:
	width = clampf(float(config.get("width", width)), 1.0, 12.0)
	height = clampf(float(config.get("height", height)), 1.0, 4.0)
	px_per_m = clampf(float(config.get("px_per_m", px_per_m)), 64.0, 800.0)
	touch_depth = clampf(float(config.get("touch_depth", touch_depth)), 0.005, 0.1)
	press_depth = clampf(float(config.get("press_depth", press_depth)), 0.0, 0.3)
	paint_alpha = clampf(float(config.get("paint_alpha", paint_alpha)), 0.05, 1.0)
	wash_alpha = clampf(float(config.get("wash_alpha", wash_alpha)), 0.05, 1.0)
	if config.has("left_colour"):left_colour = Color(str(config.left_colour))
	if config.has("right_colour"):right_colour = Color(str(config.right_colour))
	if is_inside_tree():
		for c in get_children():remove_child(c);c.queue_free()
		_build()

## A paint layer: a transparent viewport, cleared once now and never again, that renders only when asked.
func _layer(n: String, px: Vector2i) -> SubViewport:
	var vp := SubViewport.new();vp.name = n;vp.size = px;vp.transparent_bg = true;vp.disable_3d = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE;vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	return vp

func _build() -> void:
	_gen += 1
	var px := Vector2i(int(width * px_per_m), int(height * px_per_m))
	_stamps.clear();_dry = {}
	_vp = _layer("Paint", px)
	_paint = Node2D.new();_paint.name = "Stamps";_paint.draw.connect(_draw_stamps)
	var premultiplied := CanvasItemMaterial.new();premultiplied.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA;_paint.material = premultiplied
	_vp.add_child(_paint)
	_wet.clear()
	for side in SIDES:
		var vp := _layer("Wet" + side, px)
		var node := Node2D.new();node.name = "Strokes";node.draw.connect(_draw_wet.bind(side));vp.add_child(node)
		_wet[side] = {"vp": vp, "node": node, "pending": [], "tail": [], "last": {}, "op": 0.0, "next_op": 0.0, "state": IDLE}
	# the pane: glass with the paint on it, facing +Z
	_pane = MeshInstance3D.new();_pane.name = "Pane";var quad := QuadMesh.new();quad.size = Vector2(width, height);_pane.mesh = quad
	var shader := Shader.new();shader.code = PANE_SHADER
	_mat = ShaderMaterial.new();_mat.shader = shader
	_mat.set_shader_parameter("dry", _vp.get_texture())
	_mat.set_shader_parameter("wet_l", (_wet["L"].vp as SubViewport).get_texture())
	_mat.set_shader_parameter("wet_r", (_wet["R"].vp as SubViewport).get_texture())
	_mat.set_shader_parameter("op_l", 0.0);_mat.set_shader_parameter("op_r", 0.0)
	_pane.material_override = _mat;_pane.position = Vector3(0, height / 2, SURFACE_THICKNESS);add_child(_pane)
	var glass := MeshInstance3D.new();glass.name = "Glass";var gq := QuadMesh.new();gq.size = Vector2(width, height);glass.mesh = gq
	var gm := StandardMaterial3D.new();gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA;gm.albedo_color = glass_tint;gm.roughness = .1;gm.metallic = .2;gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.material_override = gm;glass.position = Vector3(0, height / 2, 0);add_child(glass)
	# the frame, as Point Trace's glass wall: two uprights on feet, a lit edge
	for x in [-width / 2 - .03, width / 2 + .03]:
		_box("Upright", Vector3(x, height / 2, 0), Vector3(.06, height + .1, .08), Color("737d7c"))
		_box("Foot", Vector3(x, .02, 0), Vector3(.34, .04, .7), Color("737d7c"))
	_box("Top", Vector3(0, height + .05, 0), Vector3(width + .12, .04, .06), Color("9fb3b1"))
	# a body the pointer and a placing ray can hit; it stands on the floor
	var body := StaticBody3D.new();body.name = "GlassContact";body.collision_layer = 1
	var cs := CollisionShape3D.new();var shape := BoxShape3D.new();shape.size = Vector3(width, height, .024);cs.shape = shape
	body.position = Vector3(0, height / 2, SURFACE_THICKNESS);body.add_child(cs);add_child(body)
	var label := Label3D.new();label.text = "HAND CANVAS · touch with one finger, two, the whole hand";label.font_size = 26;label.pixel_size = .0025
	label.modulate = Color("9fb3b1");label.position = Vector3(0, -.06, .06);add_child(label)
	_hands.clear();marks = 0

func _box(n: String, at: Vector3, size: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new();mi.name = n;var b := BoxMesh.new();b.size = size;mi.mesh = b
	var m := StandardMaterial3D.new();m.albedo_color = col;m.roughness = .6;m.metallic = .3;mi.material_override = m;mi.position = at;add_child(mi)

## The writing face in GLOBAL space, as the whiteboard answers the pen (draw_dot.gd).
func write_surfaces() -> Array:
	var xf := global_transform
	return [{"origin": xf * Vector3(0, height / 2, SURFACE_THICKNESS), "normal": (xf.basis * Vector3(0, 0, 1)).normalized(),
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

## Every tracked hand on the rig: a Skeleton3D with fingertip bones. Looked for once a second. It searched the whole
## scene tree: in the tower ~27,900 nodes and 14-31 ms, a hitch longer than a 90 Hz frame every second on floor 4
## (2026-11-09). The hand skeletons hang under the rig's controllers, so the rig is where to look.
func _scan_hands() -> void:
	_hands.clear()
	var origin := _rig_origin()
	if origin == null: return
	for sk in origin.find_children("*", "Skeleton3D", true, false):
		var s := sk as Skeleton3D;var side := ""
		for sfx in SIDES:
			if s.find_bone("Index_Tip_" + sfx) >= 0:side = sfx
		if side == "":continue
		var tips: Array = []
		for t in TIPS:
			var i := s.find_bone(t + "_" + side)
			if i >= 0:tips.append(i)
		_hands.append({"skel": s, "side": side, "tips": tips, "knuckle": s.find_bone(KNUCKLE + "_" + side)})

func _physics_process(delta: float) -> void:
	_scan_t -= delta
	if _scan_t <= 0.0:_scan_hands();_scan_t = 1.0
	var per_hand: Dictionary = {}   # side -> [{key, px}]
	for h in _hands:
		var s: Skeleton3D = h.skel
		if not is_instance_valid(s) or not s.is_inside_tree():continue
		var points: Array = []
		var bones: Array = h.tips.duplicate()
		if h.knuckle >= 0:bones.append(h.knuckle)
		for i in bones:
			var g: Vector3 = s.global_transform * s.get_bone_global_pose(i).origin
			var l: Vector3 = to_local(g)
			var d: float = l.z - SURFACE_THICKNESS   # + in front of the face, - pushed through it
			if d > touch_depth or d < -press_depth or absf(l.x) > width / 2 or l.y < 0 or l.y > height:continue
			points.append({"key": str(s.get_instance_id()) + ":" + str(i), "px": Vector2((l.x + width / 2) * px_per_m, (height - l.y) * px_per_m)})
		if not points.is_empty():per_hand[h.side] = (per_hand.get(h.side, []) as Array) + points
	for side in SIDES:touch(side, per_hand.get(side, []))

## One hand's indicators on the glass this tick, each {key, px} in canvas pixels; none means the hand is off it.
## The hands call this every physics tick; a probe may call it instead of them (with physics processing off).
func touch(side: String, points: Array) -> void:
	var wet: Dictionary = _wet[side];var n: int = points.size();touching[side] = n
	if n == 0:
		wet.last = {}
		if wet.state == PAINTING:_commit(side)   # the hand has lifted: the stroke is finished
		return
	var op: float = minf(wash_alpha, paint_alpha) if n >= 5 else paint_alpha
	if wet.state == PAINTING and not is_equal_approx(op, wet.op):_commit(side)   # line <-> wash: another stroke, its own opacity
	var w: float = widths[clampi(n, 1, widths.size()) - 1] * px_per_m
	var col: Color = left_colour if side == "L" else right_colour
	col.a = 1.0   # opaque in the wet layer; the layer as a whole is shown, and stamped, at the stroke's opacity
	var last: Dictionary = wet.last;var now: Dictionary = {}
	for p in points:
		var a: Vector2 = last.get(p.key, p.px)
		(wet.pending as Array).append({"a": a, "b": p.px, "w": w, "col": col});now[p.key] = p.px
	wet.last = now;wet.next_op = op
	if wet.state == IDLE:_begin(side)
	elif wet.state == PAINTING:_flush(side)
	# COMMITTING: the segments wait in `pending` until the wet layer has been emptied

## A stroke begins in the (empty) wet layer, shown at its opacity.
func _begin(side: String) -> void:
	var wet: Dictionary = _wet[side]
	wet.state = PAINTING;wet.op = wet.next_op
	_mat.set_shader_parameter("op_" + side.to_lower(), wet.op)
	_flush(side)

## The wet layer draws what is waiting, once: a redraw and one render belong together (see the header).
func _flush(side: String) -> void:
	var wet: Dictionary = _wet[side]
	(wet.node as Node2D).queue_redraw();(wet.vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE

func _draw_wet(side: String) -> void:
	var wet: Dictionary = _wet[side];var node: Node2D = wet.node
	# while a stroke is being committed only its own last segments (`tail`) may still land; a new stroke waits
	var segments: Array = wet.tail if wet.state == COMMITTING else wet.pending
	var frame: Array = _unrendered(wet)
	marks += segments.size();frame.append_array(segments);segments.clear()
	for seg in frame:
		if seg.a.distance_to(seg.b) < .5:node.draw_circle(seg.b, seg.w / 2, seg.col)
		else:
			node.draw_line(seg.a, seg.b, seg.col, seg.w, true)
			node.draw_circle(seg.a, seg.w / 2, seg.col);node.draw_circle(seg.b, seg.w / 2, seg.col)

## What a layer's draw list holds and has not rendered yet. A canvas item keeps ONE list and every redraw
## replaces it, and a redraw runs after each physics tick: with two ticks before one frame the first tick's
## segments would be replaced before they were ever rendered (a dashed line). So a redraw in the same frame
## draws that frame's earlier entries again with the new ones.
func _unrendered(holder: Dictionary) -> Array:
	var now: int = Engine.get_frames_drawn()
	if int(holder.get("frame_id", -1)) != now:holder["frame"] = [];holder["frame_id"] = now
	return holder["frame"]

## A finished stroke goes from the wet layer into the dry one, at its opacity, and the wet layer is emptied.
## Three frames, in each of which the pane shows the stroke exactly once.
func _commit(side: String) -> void:
	var wet: Dictionary = _wet[side]
	if wet.state != PAINTING:return
	var gen := _gen
	wet.state = COMMITTING
	wet.tail = wet.pending;wet.pending = []
	# one frame for the stroke's last segments to be in the wet layer: those queued just now (`tail`), and any
	# already in its draw list that no frame has rendered yet
	_flush(side)
	await RenderingServer.frame_post_draw
	if gen != _gen:return
	# next frame the dry layer takes the stroke, and in that same frame the pane stops showing the wet layer
	_stamps.append({"tex": (wet.vp as SubViewport).get_texture(), "op": wet.op})
	_paint.queue_redraw();_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_mat.set_shader_parameter("op_" + side.to_lower(), 0.0)
	await RenderingServer.frame_post_draw
	if gen != _gen:return
	# the wet layer emptied: one cleared render with nothing drawn (`tail` is empty by now)
	(wet.vp as SubViewport).render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
	_flush(side)
	await RenderingServer.frame_post_draw
	if gen != _gen:return
	wet.state = IDLE
	if not (wet.pending as Array).is_empty():_begin(side)   # a stroke that began meanwhile

## A finished stroke is stamped: the wet layer's (premultiplied) picture, scaled to the stroke's opacity.
func _draw_stamps() -> void:
	var frame: Array = _unrendered(_dry)
	frame.append_array(_stamps);_stamps.clear()
	for s in frame:_paint.draw_texture(s.tex, Vector2.ZERO, Color(s.op, s.op, s.op, s.op))

## For looking and for probes: the paint as the pane shows it - the finished strokes, with a stroke in progress
## over them at its opacity. Premultiplied alpha, as the layers hold it. With a stroke in progress the layers
## are put together here on the CPU, which takes a moment.
func image() -> Image:
	var out: Image = _vp.get_texture().get_image()
	for side in SIDES:
		var op: float = float(_mat.get_shader_parameter("op_" + side.to_lower()))
		if op <= 0.0:continue
		var top: Image = (_wet[side].vp as SubViewport).get_texture().get_image()
		if out.get_format() != Image.FORMAT_RGBA8:out.convert(Image.FORMAT_RGBA8)
		if top.get_format() != Image.FORMAT_RGBA8:top.convert(Image.FORMAT_RGBA8)
		var o: PackedByteArray = out.get_data();var t: PackedByteArray = top.get_data()
		for i in range(3, t.size(), 4):
			var ta: int = t[i]
			if ta == 0:continue
			var keep: float = 1.0 - ta / 255.0 * op
			for c in 4:o[i - 3 + c] = int(clampf(t[i - 3 + c] * op + o[i - 3 + c] * keep, 0.0, 255.0))
		out = Image.create_from_data(out.get_width(), out.get_height(), false, Image.FORMAT_RGBA8, o)
	return out

## Everything wiped: every layer cleared once, with nothing drawn into it that frame so the clear lands.
func clear() -> void:
	_gen += 1   # a commit under way stops where it is
	_stamps.clear();_dry["frame"] = [];marks = 0
	_paint.queue_redraw();_vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE;_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	for side in SIDES:
		var wet: Dictionary = _wet[side]
		(wet.pending as Array).clear();(wet.tail as Array).clear();wet["frame"] = [];wet.last = {};wet.state = IDLE
		_mat.set_shader_parameter("op_" + side.to_lower(), 0.0)
		(wet.vp as SubViewport).render_target_clear_mode = SubViewport.CLEAR_MODE_ONCE
		_flush(side)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
