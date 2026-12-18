# RockScanner.gd - Reveals 2D cross-sections of 3D irregular forms
extends Node3D

const RamsTemplates := preload("res://commons/ui/rams_station_templates.gd")
const BakedText := preload("res://commons/utils/baked_text_albedo.gd")

@export var scan_height: float = 1.0
@export var scan_speed: float = 0.35
@export var scan_range: Vector2 = Vector2(0.0, 3.0)  # Min/max Y (local)
@export var auto_scan: bool = true
@export var display_size: Vector2 = Vector2(2.0, 2.0)

# Opt-in Void Tower hopper scanner (non-solid monochrome/crimson slice frame,
# real local-space plane-triangle cross-sections, double-sided rimside monitor,
# and canonical RamsStationTemplates deck; default keeps legacy behavior intact).
@export var hopper_mode: bool = false
@export var hopper_size: Vector3 = Vector3(2.6, 2.6, 2.2)

const SLICE_W := 160
const SLICE_H := 136
const SLICE_INTERVAL := 0.14
const HOLD_INTERVAL := 0.45
const COL_CRIMSON := Color(0.90, 0.14, 0.20)
const COL_STONE := Color(0.905, 0.870, 0.815)

var scan_plane: MeshInstance3D
var display_canvas: Node3D
var current_height: float = 0.0
var scan_direction: float = 1.0

var _built: bool = false
var _hopper_root: Node3D = null
var _slice_ring: Node3D = null
var _console: Node3D = null
var _syncing_console: bool = false
var _spawner: Node3D = null
var _spawner_search_cd: float = 0.0
var _slice_img: Image = null
var _slice_tex: ImageTexture = null
var _bg_bytes: PackedByteArray = PackedByteArray()
var _readout_n: Label3D = null
var _readout_s: Label3D = null
var _slice_accum: float = 0.0
var _slice_dirty: bool = true
var _tri_cache: Dictionary = {}  # instance_id -> {"tris": PackedVector3Array, "radius": float}
var last_stone_pct: int = 0
var last_hit_count: int = 0

func _ready():
	if hopper_mode:
		_build_hopper_scanner()
		current_height = clampf(scan_height, scan_range.x, scan_range.y)
		_update_slice_ring()
		_sync_console()
	else:
		create_scan_plane()
		current_height = scan_range.x
	_built = true

func _process(delta):
	if hopper_mode:
		_process_hopper(delta)
		return
	if auto_scan:
		# Move scan plane up and down
		current_height += scan_speed * scan_direction * delta

		# Reverse at boundaries
		if current_height >= scan_range.y:
			current_height = scan_range.y
			scan_direction = -1.0
		elif current_height <= scan_range.x:
			current_height = scan_range.x
			scan_direction = 1.0

		scan_height = current_height
		update_scan_plane()

func create_scan_plane():
	"""Create visual plane that shows scan position"""
	# Create a StaticBody3D so player can walk on it
	var static_body = StaticBody3D.new()
	static_body.name = "ScanPlaneBody"
	add_child(static_body)

	# Create the visual mesh
	scan_plane = MeshInstance3D.new()
	var plane_mesh = PlaneMesh.new()
	plane_mesh.size = Vector2(3.5, 3.5)
	scan_plane.mesh = plane_mesh

	# Semi-transparent cyan material
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.0, 0.9, 1.0, 0.4)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED  # Make it glow
	scan_plane.material_override = material

	static_body.add_child(scan_plane)

	# Add collision shape so player can walk on it
	var collision = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(3.5, 0.05, 3.5)  # Thin collision box
	collision.shape = box_shape
	static_body.add_child(collision)

func create_display_canvas():
	"""Create 2D display showing cross-section"""
	display_canvas = MeshInstance3D.new()
	display_canvas.name = "CrossSectionDisplay"

	var quad_mesh = QuadMesh.new()
	quad_mesh.size = display_size
	display_canvas.mesh = quad_mesh

	# Initial material so it's visible from the start
	var initial_material = StandardMaterial3D.new()
	initial_material.albedo_color = Color(0.1, 0.1, 0.2, 1.0)
	initial_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	display_canvas.material_override = initial_material

	# Position display above the crate, facing down slightly so you can see it
	display_canvas.position = Vector3(0, 3.5, 0)
	display_canvas.rotation_degrees = Vector3(-15, 0, 0)

	add_child(display_canvas)

	# Create a visible frame around the display
	create_display_frame()

func create_display_frame():
	"""Create visible frame around the display panel"""
	var frame_thickness = 0.1
	var frame_color = Color(0.2, 0.8, 1.0, 1.0)  # Bright cyan

	# Create 4 bars forming a rectangle frame
	var positions = [
		Vector3(0, display_size.y / 2 + frame_thickness / 2, 0),  # Top
		Vector3(0, -(display_size.y / 2 + frame_thickness / 2), 0),  # Bottom
		Vector3(-(display_size.x / 2 + frame_thickness / 2), 0, 0),  # Left
		Vector3(display_size.x / 2 + frame_thickness / 2, 0, 0)  # Right
	]

	var sizes = [
		Vector3(display_size.x + frame_thickness * 2, frame_thickness, 0.05),  # Top/Bottom
		Vector3(display_size.x + frame_thickness * 2, frame_thickness, 0.05),
		Vector3(frame_thickness, display_size.y, 0.05),  # Left/Right
		Vector3(frame_thickness, display_size.y, 0.05)
	]

	for i in range(4):
		var frame_bar = MeshInstance3D.new()
		var box_mesh = BoxMesh.new()
		box_mesh.size = sizes[i]
		frame_bar.mesh = box_mesh

		var material = StandardMaterial3D.new()
		material.albedo_color = frame_color
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled = true
		material.emission = frame_color
		material.emission_energy_multiplier = 2.0
		frame_bar.material_override = material

		frame_bar.position = positions[i]
		display_canvas.add_child(frame_bar)

func update_scan_plane():
	"""Update scan plane visual position"""
	if scan_plane:
		# Update the parent StaticBody3D position
		var static_body = scan_plane.get_parent()
		if static_body:
			static_body.position.y = scan_height

func update_cross_section_display():
	"""Calculate and display 2D cross-section at current height"""
	# Find all rocks in scene
	var rocks = find_rocks_in_scene()

	# Create image for cross-section
	var img_size = 512
	var img = Image.create(img_size, img_size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.1, 0.1, 0.2, 1.0))  # Dark background

	# Draw each rock's cross-section
	for rock in rocks:
		draw_rock_cross_section(img, rock, img_size)

	# Update display texture
	var texture = ImageTexture.create_from_image(img)
	var material = StandardMaterial3D.new()
	material.albedo_texture = texture
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	display_canvas.material_override = material

func find_rocks_in_scene() -> Array:
	"""Find all RigidBody3D rocks"""
	var rocks = []
	var root = get_tree().root
	find_rocks_recursive(root, rocks)
	return rocks

func find_rocks_recursive(node: Node, rocks: Array):
	if node.name.contains("Rock") and node is RigidBody3D:
		rocks.append(node)
	for child in node.get_children():
		find_rocks_recursive(child, rocks)

func draw_rock_cross_section(img: Image, rock: RigidBody3D, img_size: int):
	"""Draw irregular cross-section where convex shape intersects scan plane"""
	# Get rock's collision shape
	var collision_shape = rock.get_node_or_null("CollisionShape3D")
	if not collision_shape:
		return

	var shape = collision_shape.shape
	var rock_pos = rock.global_position
	var rock_rotation = rock.global_transform.basis

	# Handle ConvexPolygonShape3D (irregular rocks)
	if shape is ConvexPolygonShape3D:
		var convex: ConvexPolygonShape3D = shape
		var points = convex.points

		# Calculate approximate radius for fallback circle rendering
		var max_radius = 0.0
		for point in points:
			max_radius = max(max_radius, point.length())

		# Check if scan plane intersects the rock's bounding sphere
		var distance_to_plane = abs(rock_pos.y - scan_height)

		if distance_to_plane < max_radius:
			# For now, draw a circle approximation based on the cross-section
			# This is simpler and more reliable than polygon intersection
			var cross_section_radius = sqrt(max_radius * max_radius - distance_to_plane * distance_to_plane)

			var world_to_img_scale = img_size / 8.0  # 8 units = image width
			var center_x = int((rock_pos.x + 4.0) * world_to_img_scale)
			var center_z = int((rock_pos.z + 4.0) * world_to_img_scale)
			var pixel_radius = int(cross_section_radius * world_to_img_scale)

			var color = Color(0.8, 0.8, 0.9, 1.0)
			draw_filled_circle(img, center_x, center_z, pixel_radius, color)

	# Fallback for SphereShape3D (if any old rocks exist)
	elif shape is SphereShape3D:
		var sphere: SphereShape3D = shape
		var radius = sphere.radius
		var distance_to_plane = abs(rock_pos.y - scan_height)

		if distance_to_plane < radius:
			var cross_section_radius = sqrt(radius * radius - distance_to_plane * distance_to_plane)
			var world_to_img_scale = img_size / 4.0
			var center_x = int((rock_pos.x + 2.0) * world_to_img_scale)
			var center_z = int((rock_pos.z + 2.0) * world_to_img_scale)
			var pixel_radius = int(cross_section_radius * world_to_img_scale)
			var color = Color(0.8, 0.8, 0.9, 1.0)
			draw_filled_circle(img, center_x, center_z, pixel_radius, color)

func draw_filled_circle(img: Image, cx: int, cy: int, radius: int, color: Color):
	"""Draw a filled circle on the image"""
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			if x * x + y * y <= radius * radius:
				var px = cx + x
				var py = cy + y
				if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
					img.set_pixel(px, py, color)

func draw_irregular_shape(img: Image, points_2d: Array, img_size: int, color: Color):
	"""Draw irregular polygon from 2D intersection points"""
	if points_2d.size() == 0:
		return

	# Find center point of all intersection points
	var center = Vector2.ZERO
	for p in points_2d:
		center += p
	center /= points_2d.size()

	# Sort points by angle from center (creates convex hull-like ordering)
	var sorted_points = points_2d.duplicate()
	sorted_points.sort_custom(func(a, b):
		var angle_a = (a - center).angle()
		var angle_b = (b - center).angle()
		return angle_a < angle_b
	)

	# Convert to pixel coordinates
	var world_to_img_scale = img_size / 4.0
	var pixel_points = []
	for p in sorted_points:
		var px = int((p.x + 2.0) * world_to_img_scale)
		var py = int((p.y + 2.0) * world_to_img_scale)
		pixel_points.append(Vector2i(px, py))

	# Draw filled polygon using scanline algorithm
	if pixel_points.size() >= 3:
		# Simple approach: fill based on center point
		var pixel_center = Vector2i(
			int((center.x + 2.0) * world_to_img_scale),
			int((center.y + 2.0) * world_to_img_scale)
		)

		# Find bounding box
		var min_x = pixel_points[0].x
		var max_x = pixel_points[0].x
		var min_y = pixel_points[0].y
		var max_y = pixel_points[0].y

		for p in pixel_points:
			min_x = mini(min_x, p.x)
			max_x = maxi(max_x, p.x)
			min_y = mini(min_y, p.y)
			max_y = maxi(max_y, p.y)

		# Flood fill approach - check if point is inside polygon
		for py in range(max(0, min_y - 5), min(img.get_height(), max_y + 5)):
			for px in range(max(0, min_x - 5), min(img.get_width(), max_x + 5)):
				if is_point_in_polygon(Vector2i(px, py), pixel_points):
					img.set_pixel(px, py, color)

func is_point_in_polygon(point: Vector2i, polygon: Array) -> bool:
	"""Check if point is inside polygon using ray casting"""
	var inside = false
	var j = polygon.size() - 1

	for i in range(polygon.size()):
		var vi = polygon[i]
		var vj = polygon[j]

		if ((vi.y > point.y) != (vj.y > point.y)) and \
		   (point.x < (vj.x - vi.x) * (point.y - vi.y) / (vj.y - vi.y) + vi.x):
			inside = !inside

		j = i

	return inside


# --- Opt-in Void Tower hopper scanner (non-solid crimson frame + real slice) ---

func apply_grid_config(config: Dictionary) -> void:
	var rebuild := false
	if config.has("hopper_mode"):
		var wm := bool(config["hopper_mode"])
		if wm != hopper_mode:
			hopper_mode = wm
			rebuild = true
	if config.has("hopper_w"):
		hopper_size.x = clampf(float(config["hopper_w"]), 1.2, 5.2)
		rebuild = true
	if config.has("hopper_h"):
		hopper_size.y = clampf(float(config["hopper_h"]), 1.0, 4.2)
		rebuild = true
	if config.has("hopper_d"):
		hopper_size.z = clampf(float(config["hopper_d"]), 1.2, 4.2)
		rebuild = true
	if config.has("scan_min"):
		scan_range.x = float(config["scan_min"])
	if config.has("scan_max"):
		scan_range.y = float(config["scan_max"])
	if config.has("scan_speed"):
		scan_speed = clampf(float(config["scan_speed"]), 0.05, 2.0)
	if config.has("auto_scan"):
		auto_scan = bool(config["auto_scan"])
	if config.has("scan_height"):
		scan_height = float(config["scan_height"])
		current_height = clampf(scan_height, scan_range.x, scan_range.y)
	if _built and is_inside_tree():
		if hopper_mode:
			if rebuild or _hopper_root == null:
				_clear_legacy()
				_build_hopper_scanner()
			current_height = clampf(scan_height, scan_range.x, scan_range.y)
			_update_slice_ring()
			_slice_dirty = true
			_refresh_slice()
			_sync_console()

func _clear_legacy() -> void:
	var legacy := get_node_or_null("ScanPlaneBody")
	if legacy != null:
		remove_child(legacy)
		legacy.queue_free()
	scan_plane = null
	if display_canvas != null and is_instance_valid(display_canvas):
		remove_child(display_canvas)
		display_canvas.queue_free()
		display_canvas = null

func _build_hopper_scanner() -> void:
	if _hopper_root != null and is_instance_valid(_hopper_root):
		remove_child(_hopper_root)
		_hopper_root.queue_free()
		_hopper_root = null
	_tri_cache.clear()
	set_meta("mounted_interface", true)

	var root := Node3D.new()
	root.name = "HopperScanner"
	add_child(root)
	_hopper_root = root

	var w: float = hopper_size.x
	var d: float = hopper_size.z
	var hx: float = w * 0.5
	var hz: float = d * 0.5

	# 1. Non-solid crimson-edged horizontal slice frame (rocks fall right through it).
	var ring := Node3D.new()
	ring.name = "SliceFrame"
	var pane := MeshInstance3D.new()
	pane.name = "SliceGlass"
	var pm := PlaneMesh.new()
	pm.size = Vector2(w - 0.02, d - 0.02)
	pane.mesh = pm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(COL_CRIMSON.r, COL_CRIMSON.g, COL_CRIMSON.b, 0.07)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pane.material_override = pmat
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.add_child(pane)

	var collar_st := SurfaceTool.new()
	collar_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ct := 0.018
	var bx := BoxMesh.new(); bx.size = Vector3(w + ct * 2.0, ct, ct)
	var bz := BoxMesh.new(); bz.size = Vector3(ct, ct, d + ct * 2.0)
	for sz in [-1.0, 1.0]:
		collar_st.append_from(bx, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, sz * (hz + ct * 0.5))))
	for sx in [-1.0, 1.0]:
		collar_st.append_from(bz, 0, Transform3D(Basis.IDENTITY, Vector3(sx * (hx + ct * 0.5), 0.0, 0.0)))
	var collar := MeshInstance3D.new()
	collar.name = "SliceCollar"
	collar.mesh = collar_st.commit()
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = COL_CRIMSON
	cmat.roughness = 0.35
	cmat.emission_enabled = true
	cmat.emission = COL_CRIMSON
	cmat.emission_energy_multiplier = 0.72
	collar.material_override = cmat
	collar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.add_child(collar)
	root.add_child(ring)
	_slice_ring = ring

	# 2. Pre-allocated slice bitmap & background grid buffer (reused every update).
	_bg_bytes.resize(SLICE_W * SLICE_H * 4)
	for py in range(SLICE_H):
		var gy: bool = (py % 34 == 0)
		for px in range(SLICE_W):
			var gx: bool = (px % 40 == 0)
			var idx: int = (py * SLICE_W + px) * 4
			var is_border: bool = (px <= 1 or px >= SLICE_W - 2 or py <= 1 or py >= SLICE_H - 2)
			if is_border:
				_bg_bytes[idx] = 74; _bg_bytes[idx + 1] = 76; _bg_bytes[idx + 2] = 82; _bg_bytes[idx + 3] = 255
			elif gx or gy:
				_bg_bytes[idx] = 34; _bg_bytes[idx + 1] = 36; _bg_bytes[idx + 2] = 42; _bg_bytes[idx + 3] = 255
			else:
				_bg_bytes[idx] = 18; _bg_bytes[idx + 1] = 19; _bg_bytes[idx + 2] = 23; _bg_bytes[idx + 3] = 255
	_slice_img = Image.create_from_data(SLICE_W, SLICE_H, false, Image.FORMAT_RGBA8, _bg_bytes)
	_slice_tex = ImageTexture.create_from_image(_slice_img)

	# 3. Double-sided upright slice monitor standing on the north concrete rim
	#    (readable both from the north operator deck and across Shaft A from the south route).
	var rim_z: float = -(hz + 1.15)
	var mon_x := 0.56
	var mon_y := 1.48
	var scr_w := 1.04
	var scr_h: float = scr_w * (float(SLICE_H) / float(SLICE_W))
	var case_w: float = scr_w + 0.12
	var case_h: float = scr_h + 0.22
	var case_d := 0.08
	var case_mat := _hmat(Color(0.14, 0.15, 0.17), 0.56, 0.24)
	var leg_mat := _hmat(Color(0.52, 0.53, 0.56), 0.48, 0.22)
	var mon := Node3D.new()
	mon.name = "SliceMonitor"
	mon.position = Vector3(mon_x, 0.0, rim_z)
	root.add_child(mon)
	_hbox(mon, "Bezel", Vector3(case_w, case_h, case_d), Vector3(0.0, mon_y, 0.0), case_mat)
	for sx in [-1.0, 1.0]:
		var lx: float = sx * (case_w * 0.34)
		var leg_h: float = mon_y - case_h * 0.5
		_hbox(mon, "Leg", Vector3(0.055, leg_h, 0.075), Vector3(lx, leg_h * 0.5, 0.0), leg_mat)
	_hbox(mon, "Foot", Vector3(case_w * 0.86, 0.036, 0.42), Vector3(0.0, 0.018, 0.0), case_mat)

	for side_i in range(2):
		var is_north: bool = (side_i == 0)
		var sz: float = -1.0 if is_north else 1.0
		var q := MeshInstance3D.new()
		q.name = "Screen_%s" % ("N" if is_north else "S")
		var qm := QuadMesh.new()
		qm.size = Vector2(scr_w, scr_h)
		q.mesh = qm
		q.position = Vector3(0.0, mon_y + 0.01, sz * (case_d * 0.5 + 0.004))
		if is_north:
			q.rotation_degrees.y = 180.0
		var smat := StandardMaterial3D.new()
		smat.albedo_texture = _slice_tex
		smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if is_north:
			smat.uv1_scale = Vector3(-1.0, -1.0, 1.0)
			smat.uv1_offset = Vector3(1.0, 1.0, 0.0)
		q.material_override = smat
		mon.add_child(q)

		var hdr := BakedText.make_label_mesh("ROCK CROSS-SECTION", Color(0.95, 0.94, 0.91), Vector2(scr_w * 0.62, 0.042), 2000, true, "bold")
		if hdr != null:
			hdr.name = "Header_%s" % ("N" if is_north else "S")
			hdr.position = Vector3(0.0, mon_y + scr_h * 0.5 + 0.056, sz * (case_d * 0.5 + 0.005))
			if is_north:
				hdr.rotation_degrees.y = 180.0
			mon.add_child(hdr)

		var rl := Label3D.new()
		rl.name = "Readout_%s" % ("N" if is_north else "S")
		rl.text = "Y 0.80 M · 0% STONE · 100% AIR"
		rl.font_size = 34
		rl.pixel_size = 0.00105
		rl.modulate = Color(0.96, 0.95, 0.92)
		rl.outline_size = 0
		rl.position = Vector3(0.0, mon_y - scr_h * 0.5 - 0.042, sz * (case_d * 0.5 + 0.006))
		if is_north:
			rl.rotation_degrees.y = 180.0
		mon.add_child(rl)
		if is_north:
			_readout_n = rl
		else:
			_readout_s = rl

	# 4. Canonical Dieter Rams / Braun Choice Station on the north rim (facing north -Z).
	var pack: Dictionary = RamsTemplates.build_choice_station(
		"ROCK SCANNER",
		PackedStringArray(["SCAN", "HOLD", "DROP"]),
		"HEIGHT",
		"ScannerDeck"
	)
	var deck_root: Node3D = pack["root"]
	deck_root.position = Vector3(-0.56, 0.0, rim_z)
	deck_root.rotation_degrees.y = 180.0
	root.add_child(deck_root)
	_console = pack["console"]
	_console.choice_pressed.connect(_on_choice_pressed)
	_console.value_changed.connect(_on_height_slider)
	_console.reset_pressed.connect(_on_reset_pressed)

func _process_hopper(delta: float) -> void:
	if auto_scan:
		current_height += scan_speed * scan_direction * delta
		if current_height >= scan_range.y:
			current_height = scan_range.y
			scan_direction = -1.0
		elif current_height <= scan_range.x:
			current_height = scan_range.x
			scan_direction = 1.0
		scan_height = current_height
		_update_slice_ring()
		_slice_dirty = true
	if _spawner == null or not is_instance_valid(_spawner):
		_spawner_search_cd -= delta
		if _spawner_search_cd <= 0.0:
			_spawner_search_cd = 0.5
			_spawner = _find_spawner()
	_slice_accum += delta
	var interval: float = SLICE_INTERVAL if (_slice_dirty or auto_scan) else HOLD_INTERVAL
	if _slice_accum >= interval:
		_slice_accum = 0.0
		_slice_dirty = false
		_refresh_slice()
		_sync_console()

func _update_slice_ring() -> void:
	if _slice_ring != null and is_instance_valid(_slice_ring):
		_slice_ring.position.y = current_height

func _find_spawner() -> Node3D:
	var best: Node3D = null
	var best_d := 3.5
	var search_root: Node = get_parent()
	if search_root != null and search_root.get_parent() != null:
		search_root = search_root.get_parent()
	if search_root == null:
		search_root = get_tree().root
	for n in search_root.find_children("*", "Node3D", true, false):
		if n != self and n.has_method("get_rocks") and n.has_method("respawn_rocks"):
			var d: float = (n as Node3D).global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				best = n as Node3D
	return best

func _rock_triangles(rock: RigidBody3D) -> Dictionary:
	var rid: int = rock.get_instance_id()
	if _tri_cache.has(rid):
		return _tri_cache[rid]
	var tris := PackedVector3Array()
	var max_r := 0.0
	var mi := rock.get_node_or_null("RockMesh") as MeshInstance3D
	if mi == null:
		for c in rock.get_children():
			if c is MeshInstance3D:
				mi = c as MeshInstance3D
				break
	if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
		var arr := mi.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.size() >= 3:
			for k in idx:
				var v: Vector3 = vs[k]
				tris.append(v)
				max_r = maxf(max_r, v.length())
		else:
			for v in vs:
				tris.append(v)
				max_r = maxf(max_r, v.length())
	var entry := {"tris": tris, "radius": max_r, "mesh_node": mi}
	_tri_cache[rid] = entry
	return entry

func force_refresh_slice() -> void:
	_slice_dirty = true
	_refresh_slice()
	_sync_console()

func _refresh_slice() -> void:
	if _slice_tex == null or _bg_bytes.is_empty():
		return
	var buf := _bg_bytes.duplicate()
	var occ := PackedByteArray()
	occ.resize(SLICE_W * SLICE_H)

	if _spawner == null or not is_instance_valid(_spawner):
		_spawner = _find_spawner()
	var rocks: Array = _spawner.get_rocks() if (_spawner != null and is_instance_valid(_spawner)) else []

	var inv_self: Transform3D = global_transform.affine_inverse()
	var hx: float = hopper_size.x * 0.5
	var hz: float = hopper_size.z * 0.5
	var sx: float = float(SLICE_W - 1) / maxf(0.001, hopper_size.x)
	var sz: float = float(SLICE_H - 1) / maxf(0.001, hopper_size.z)
	var y_cut: float = current_height
	var hits := 0

	for r_var in rocks:
		var rock := r_var as RigidBody3D
		if rock == null or not is_instance_valid(rock):
			continue
		var lp: Vector3 = inv_self * rock.global_position
		var info := _rock_triangles(rock)
		var rad: float = float(info["radius"])
		if rad <= 0.0 or absf(lp.y - y_cut) > rad + 0.03:
			continue
		var mi := info["mesh_node"] as MeshInstance3D
		var xform: Transform3D = inv_self * (mi.global_transform if mi != null else rock.global_transform)
		var tris: PackedVector3Array = info["tris"]
		if _rasterize_rock(buf, occ, tris, xform, y_cut, hx, hz, sx, sz):
			hits += 1

	var filled := 0
	for b in occ:
		filled += b
	var pct: int = clampi(roundi((100.0 * float(filled)) / float(SLICE_W * SLICE_H)), 0, 100)
	last_stone_pct = pct
	last_hit_count = hits

	_slice_img.set_data(SLICE_W, SLICE_H, false, Image.FORMAT_RGBA8, buf)
	_slice_tex.update(_slice_img)

	var rel_y: float = maxf(0.0, current_height - (_spawner.get_floor_y() if (_spawner != null and is_instance_valid(_spawner)) else 0.0))
	var line := "Y %.2f M · %d%% STONE · %d%% AIR · %d HIT" % [rel_y, pct, 100 - pct, hits]
	if _readout_n != null and is_instance_valid(_readout_n):
		_readout_n.text = line
	if _readout_s != null and is_instance_valid(_readout_s):
		_readout_s.text = line

func _rasterize_rock(buf: PackedByteArray, occ: PackedByteArray, tris: PackedVector3Array, xform: Transform3D, y_cut: float, hx: float, hz: float, sx: float, sz: float) -> bool:
	# Exact plane-triangle intersection segments -> even-odd scanline fill + crimson rim.
	var segs: Array[Vector4] = []
	var py_min := SLICE_H
	var py_max := -1
	for t in range(0, tris.size(), 3):
		var a: Vector3 = xform * tris[t]
		var b: Vector3 = xform * tris[t + 1]
		var c: Vector3 = xform * tris[t + 2]
		var da: float = a.y - y_cut
		var db: float = b.y - y_cut
		var dc: float = c.y - y_cut
		if (da > 0.0 and db > 0.0 and dc > 0.0) or (da < 0.0 and db < 0.0 and dc < 0.0):
			continue
		var pts: Array[Vector2] = []
		if (da > 0.0) != (db > 0.0):
			var u: float = da / (da - db)
			pts.append(Vector2((lerpf(a.x, b.x, u) + hx) * sx, (lerpf(a.z, b.z, u) + hz) * sz))
		if (db > 0.0) != (dc > 0.0):
			var u: float = db / (db - dc)
			pts.append(Vector2((lerpf(b.x, c.x, u) + hx) * sx, (lerpf(b.z, c.z, u) + hz) * sz))
		if (dc > 0.0) != (da > 0.0):
			var u: float = dc / (dc - da)
			pts.append(Vector2((lerpf(c.x, a.x, u) + hx) * sx, (lerpf(c.z, a.z, u) + hz) * sz))
		if pts.size() >= 2:
			var p0: Vector2 = pts[0]
			var p1: Vector2 = pts[1]
			segs.append(Vector4(p0.x, p0.y, p1.x, p1.y))
			py_min = mini(py_min, maxi(0, int(floor(minf(p0.y, p1.y)))))
			py_max = maxi(py_max, mini(SLICE_H - 1, int(ceil(maxf(p0.y, p1.y)))))
	if segs.size() < 2 or py_min > py_max:
		return false

	var sr := int(COL_STONE.r * 255.0)
	var sg := int(COL_STONE.g * 255.0)
	var sb := int(COL_STONE.b * 255.0)
	for py in range(py_min, py_max + 1):
		var yf: float = float(py) + 0.5
		var xs: Array[float] = []
		for s in segs:
			if (s.y <= yf and s.w > yf) or (s.w <= yf and s.y > yf):
				var frac: float = (yf - s.y) / (s.w - s.y)
				xs.append(lerpf(s.x, s.z, frac))
		if xs.size() < 2:
			continue
		xs.sort()
		var row_off: int = py * SLICE_W
		for k in range(0, xs.size() - 1, 2):
			var x0: int = clampi(int(ceil(xs[k])), 0, SLICE_W - 1)
			var x1: int = clampi(int(floor(xs[k + 1])), 0, SLICE_W - 1)
			for px in range(x0, x1 + 1):
				occ[row_off + px] = 1
				var bi: int = (row_off + px) * 4
				buf[bi] = sr; buf[bi + 1] = sg; buf[bi + 2] = sb

	var cr := int(COL_CRIMSON.r * 255.0)
	var cg := int(COL_CRIMSON.g * 255.0)
	var cb := int(COL_CRIMSON.b * 255.0)
	for s in segs:
		var steps: int = maxi(1, int(ceil(maxf(absf(s.z - s.x), absf(s.w - s.y)))))
		for i in range(steps + 1):
			var u: float = float(i) / float(steps)
			var px: int = clampi(roundi(lerpf(s.x, s.z, u)), 0, SLICE_W - 1)
			var py: int = clampi(roundi(lerpf(s.y, s.w, u)), 0, SLICE_H - 1)
			var bi: int = (py * SLICE_W + px) * 4
			buf[bi] = cr; buf[bi + 1] = cg; buf[bi + 2] = cb
	return true

func _on_choice_pressed(index: int) -> void:
	match index:
		0:  # SCAN
			auto_scan = true
			_slice_dirty = true
		1:  # HOLD
			auto_scan = false
		2:  # DROP
			if _spawner == null or not is_instance_valid(_spawner):
				_spawner = _find_spawner()
			if _spawner != null and is_instance_valid(_spawner):
				_tri_cache.clear()
				_spawner.respawn_rocks()
				_slice_dirty = true
	_sync_console()

func _on_height_slider(value: float) -> void:
	if _syncing_console:
		return
	auto_scan = false
	current_height = lerpf(scan_range.x, scan_range.y, clampf(value, 0.0, 1.0))
	scan_height = current_height
	_update_slice_ring()
	_slice_dirty = true
	_refresh_slice()
	_sync_console()

func _on_reset_pressed() -> void:
	auto_scan = true
	scan_direction = 1.0
	current_height = lerpf(scan_range.x, scan_range.y, 0.25)
	scan_height = current_height
	_update_slice_ring()
	if _spawner == null or not is_instance_valid(_spawner):
		_spawner = _find_spawner()
	if _spawner != null and is_instance_valid(_spawner):
		_tri_cache.clear()
		_spawner.reset_rocks()
	_slice_dirty = true
	_refresh_slice()
	_sync_console()

func _sync_console() -> void:
	if _console == null or not is_instance_valid(_console):
		return
	_syncing_console = true
	_console.set_selected(0 if auto_scan else 1)
	var span: float = maxf(0.001, scan_range.y - scan_range.x)
	_console.set_value((current_height - scan_range.x) / span)
	_console.set_reading("%d%% STONE · %d%% AIR · %d" % [last_stone_pct, 100 - last_stone_pct, last_hit_count])
	_syncing_console = false

func _hmat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

func _hbox(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi
