extends Node3D
## Permanent frame and removable circulation studies. No curriculum or game rules.
const CONFIG := "res://commons/void/layout.json"
const Basin := preload("basin.gd")
const CliffLandings := preload("cliff_landings.gd")
const PillarGuards := preload("pillar_guards.gd")
const PillarArticulation := preload("pillar_articulation.gd")
const BakedFloorShell := preload("baked_floor_shell.gd")
const PoolFinish := preload("pool_finish.gd")
const TimberFinish := preload("res://commons/artifacts/primitive_encounters/timber_finish.gd")
const VoxelOvergrowth := preload("res://commons/void/voxel_overgrowth.gd")
const FacadeStrider := preload("res://commons/void/facade_strider.gd")
const ArchKitLedger := preload("res://commons/void/architectural_kit/architecture_kit_ledger.gd")
const MetabolicUmbilical := preload("res://commons/void/architectural_kit/metabolic_shaft_umbilical.gd")
var floor_records: Array = []
var supply_stations: Dictionary = {}
const Content := preload("res://commons/void/floor_content.gd")
var content: Node3D
var voxel_overgrowth: Node3D
var facade_strider: Node3D
var stream_content := false
var trial_id := ""
var floor_details: Dictionary = {}
var tile_finishes: Dictionary = {}
var spec: Dictionary
var floors: Array[Node3D] = []
var temporary: Node3D
var partitions: Node3D
var mounts: Array[Marker3D] = []
var landing_pads: Array[StaticBody3D] = []
var concrete: StandardMaterial3D
var steel: StandardMaterial3D
var pink: StandardMaterial3D
var pipe_material: StandardMaterial3D
var timber: StandardMaterial3D

func abstract_floor(index: int) -> bool:
	return spec.get("floor_styles", {}).get(str(index), "") == "abstract"

## Milliseconds per startup phase, read by tools/probes/void_startup_profile.gd.
var startup_timings: Dictionary = {}

func _ready() -> void:
	var startup_at := Time.get_ticks_usec()
	trial_id = Content.Source.selected(trial_id)
	spec = Content.Source.read_layout(trial_id)
	floor_records = Content.Source.read_rooms(trial_id).floors
	# The station layout is shared by every storey. Read once per building so
	# live-editor rebuilds still pick up catalogue changes without reparsing the
	# entire artifact catalogue for each floor.
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://commons/void/catalog.json"))
	supply_stations = catalog.stations
	# Exact GCD-locked 2.0m x 2.0m floor/ceiling slabs (21x9 exact slabs across 42x18m, flush on ALL odd-integer shaft edges x=+-7,+-13 & z=+-3) & 2.0m x 1.5m vertical courses!
	concrete = ArchKitLedger.brutalist_concrete_material(Color("e6e3dc"), Vector3(0.25, 1.0 / 3.0, 0.25), 0.24, true)
	concrete.cull_mode = BaseMaterial3D.CULL_BACK
	steel = material(Color("313b43"), 0.36, 0.65)
	pink = material(Color("d77894"), 0.45, 0.3)
	pipe_material = material(Color("718d98"), 0.4, 0.5)
	timber = material(Color("b78e59"), 0.85)
	for level in spec.levels.size():
		_build_floor(level)
	startup_timings["floors"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	_build_columns()
	_build_services()
	PoolFinish.apply(self)
	startup_timings["columns_services"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	temporary = Node3D.new()
	temporary.name = "TemporaryLandings"
	add_child(temporary)
	if spec.get("descent", {}).get("mode", "shaft_ledges") == "corner_pads":
		for level in range(1, spec.levels.size()):
			_build_corner_pad(level)
	elif spec.get("descent", {}).get("mode", "shaft_ledges") == "balcony":
		# A structural floor may intentionally have no authored descent yet.
		for level in range(1, mini(spec.levels.size(),spec.descent.balcony_sides.size()+1)):
			if float(level) not in spec.descent.get("shaft_corner_floors",[]):
				_build_balcony(level)
	else:
		for level in range(spec.levels.size() - 1):
			_build_landings(float(spec.levels[level]))
	if CliffLandings.enabled(spec):
		for level in range(1, spec.levels.size()):
			CliffLandings.build(self, level)
	startup_timings["landings"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	partitions = Node3D.new()
	partitions.name = "OptionalPartitions"
	add_child(partitions)
	box(partitions, "SamplePartition", Vector3(0, -4.5, -5.4), Vector3(7, 3, 0.16), concrete)
	partitions.hide()
	set_partition_collision(false)
	if trial_id != Content.Source.GRID_DRAFT_TRIAL:
		_build_roof_details()
		voxel_overgrowth = VoxelOvergrowth.new()
		voxel_overgrowth.configure(self, spec)
		add_child(voxel_overgrowth)
		var initial_window: Array[int] = [0, 1, 2, 3, 4]
		voxel_overgrowth.sync_window(initial_window)
		facade_strider = FacadeStrider.new()
		facade_strider.configure(self, spec)
		add_child(facade_strider)
		facade_strider.sync_window(initial_window)
	startup_timings["roof"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	var finishes=preload("res://commons/modular/construction_materials.gd")
	for floor in floors:
		if finishes.phase_for(floor)=="monochrome":finishes.neutral_frame(floor)
	for detail in floor_details.values():
		if finishes.phase_for(detail)=="monochrome":finishes.neutral_frame(detail)
	BakedFloorShell.mount_if_enabled(self)
	startup_timings["finishes"] = (Time.get_ticks_usec()-startup_at)/1000.0
	startup_at = Time.get_ticks_usec()
	content = Content.new()
	content.name = "FloorContent"
	content.lazy = stream_content
	content.trial_id = trial_id
	add_child(content)
	startup_timings["content"] = (Time.get_ticks_usec()-startup_at)/1000.0

## Detail follows its floor's visibility; slab collision is never removed.
func detail_root(index: int) -> Node3D:
	if floor_details.has(index): return floor_details[index]
	var detail := Node3D.new()
	detail.name = "StoreyDetails%d" % index
	detail.set_meta("map",floor_records[index].map)
	add_child(detail)
	floor_details[index] = detail
	return detail

func show_floor_window(indices: Array[int]) -> void:
	for i in range(floors.size()):
		floors[i].visible = i in indices
		if floor_details.has(i): floor_details[i].visible = i in indices
	if is_instance_valid(voxel_overgrowth) and voxel_overgrowth.has_method("sync_window"):
		voxel_overgrowth.call("sync_window", indices)
	if is_instance_valid(facade_strider) and facade_strider.has_method("sync_window"):
		facade_strider.call("sync_window", indices)

func material(colour: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = colour
	result.roughness = roughness
	result.metallic = metallic
	return result

func box(parent: Node3D, title: String, at: Vector3, size: Vector3, mat: Material, solid := true) -> Node3D:
	var body: Node3D = StaticBody3D.new() if solid else Node3D.new()
	body.name = title
	body.position = at
	parent.add_child(body)
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.material_override = mat
	body.add_child(mesh)
	if solid:
		var collider := CollisionShape3D.new()
		var bounds := BoxShape3D.new()
		bounds.size = size
		collider.shape = bounds
		body.add_child(collider)
	return body

func pipe(parent: Node3D, title: String, from: Vector3, to: Vector3, radius: float, mat: Material, solid := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = title
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = from.distance_to(to)
	cylinder.radial_segments = 12
	mesh.mesh = cylinder
	mesh.material_override = mat
	parent.add_child(mesh)
	mesh.position = (from + to) * 0.5
	var direction := (to - from).normalized()
	mesh.quaternion = Quaternion(Vector3.UP, direction)
	if solid:
		var body := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = radius
		capsule.height = cylinder.height
		collision.shape = capsule
		body.add_child(collision)
		mesh.add_child(body)
	return mesh

func _build_floor(index: int) -> void:
	var floor_root := Node3D.new()
	floor_root.name = "Floor%d" % index
	floor_root.position.y = float(spec.levels[index])
	floor_root.set_meta("void_floor_index", index)
	floor_root.set_meta("map",floor_records[index].map)
	floor_root.set_meta("basin", floor_records[index].get("basin", {}))
	add_child(floor_root)
	floors.append(floor_root)
	if index == 0 and floor_records[index].get("origin",false):
		floor_root.add_child(preload("res://commons/void/origin_floor_grid.gd").new())
	# Tile the slab around the holes. No invisible collision plane below the shafts.
	var half_w: float = spec.width / 2.0
	var half_d: float = spec.depth / 2.0
	var half_hole: float = spec.shaft_depth / 2.0
	var shafts := slab_shafts(index)
	var grid_shaft := _transition_shaft(index+1)
	if floor_records[index].get("solid_slab", false):
		Basin.slab(self, floor_root, "SlabSolid", Vector3(0, -spec.slab_thickness / 2.0, 0), Vector3(spec.width, spec.slab_thickness, spec.depth))
	elif not grid_shaft.is_empty() or shafts.any(func(shaft): return shaft.has("width") or shaft.has("depth")):
		_build_grid_clearance_slab(floor_root,grid_shaft,shafts)
	else:
		var edge_z: float = (half_d + half_hole) / 2.0
		var depth_strip: float = half_d - half_hole
		for side in [-1, 1]:
			Basin.slab(self, floor_root, "SlabOuter%d" % side, Vector3(0, -spec.slab_thickness / 2.0, side * edge_z), Vector3(spec.width, spec.slab_thickness, depth_strip))
		var cursor := -half_w
		for shaft in shafts:
			var left: float = shaft.x - spec.shaft_width / 2.0
			_add_slab_strip(floor_root, cursor, left)
			cursor = shaft.x + spec.shaft_width / 2.0
		_add_slab_strip(floor_root, cursor, half_w)
	var surface: Dictionary = spec.get("floor_surfaces", {}).get(str(index), {})
	if surface.get("kind") == "sine_cosine":
		preload("wave_slab.gd").build(floor_root, surface)
	_build_plank_descent(index, floor_root)
	Basin.build(self, floor_root)
	# A landing edge can be seen from above; these narrow strips do not bridge a hole.
	for shaft in shafts:
		var shaft_half_depth: float = float(shaft.get("depth", spec.shaft_depth)) * .5
		var shaft_width: float = float(shaft.get("width", spec.shaft_width))
		for side in [-1, 1]:
			if shaft.name == grid_shaft or shaft.name in floor_records[index].get("enclosed_shafts", []): continue
			box(floor_root, "ShaftLip", Vector3(shaft.x, 0.012, side * (shaft_half_depth + 0.065)), Vector3(shaft_width, 0.024, 0.13), pink, false)
		# The marker hangs below this slab, inside the following floor's space.
		if bool(shaft.get("connector", false)): continue
		if index + 1 < floor_records.size() and shaft.name in floor_records[index + 1].get("enclosed_shafts", []): continue
		var label := Label3D.new()
		label.name = "ShaftMarker"
		label.text = "%s  /  %02d" % [shaft.name, index]
		label.font_size = 96
		label.pixel_size = 0.006
		label.modulate = Color("dce0d9")
		label.outline_size = 0
		label.position = Vector3(shaft.x, -0.85, -shaft_half_depth - 0.05)
		floor_root.add_child(label)
	for station in supply_stations:
		var pair: Array = supply_stations[station]
		var marker := Marker3D.new()
		marker.name = "ArtifactMount_" + station
		marker.position = Vector3(float(pair[0]), 0.0, float(pair[1]))
		marker.set_meta("role", "floor supply station")
		floor_root.add_child(marker)
		mounts.append(marker)

func _build_plank_descent(index: int, parent: Node3D) -> void:
	if index + 1 >= spec.levels.size():
		return
	var route: Dictionary = floor_records[index].get("plank_descent", {})
	if route.is_empty():
		return
	for shaft in spec.shafts:
		if shaft.name != route.shaft:
			continue
		var half_span: float = float(spec.shaft_width) / 2.0
		var start := Vector3(float(shaft.x) - half_span - 0.08, 0.0, float(route.z))
		var end := Vector3(float(shaft.x) + half_span + 0.65, float(spec.levels[index + 1]) - float(spec.levels[index]), start.z)
		var slope := end - start
		var pitch := atan2(slope.y, slope.x)
		var normal := Vector3(-sin(pitch), cos(pitch), 0)
		var plank_size := Vector3(slope.length(), 0.14, 0.45)
		for lane in range(-1, 2):
			var center := (start + end) * 0.5 - normal * 0.07 + Vector3(0, 0, lane * 0.46)
			var plank := box(parent, "ShaftDescentPlank%d" % (lane + 2), center, plank_size, TimberFinish.material())
			plank.rotation.z = pitch
			(plank.get_child(0) as MeshInstance3D).mesh = TimberFinish.mesh(plank_size)
		break

func _transition_shaft(index:int) -> String:
	if index<0 or index>=floor_records.size():return ""
	for item in floor_records[index].get("artifacts",[]):
		var cfg:Dictionary=item.get("config",{})
		if cfg.get("shaft_fit", false): continue
		if str(cfg.get("grid_map",cfg.get("transition_grid_map",""))).begins_with("TransitionGrid_"):
			return "B"
	return ""

func slab_shafts(index: int) -> Array:
	var extra: Array = spec.get("floor_shafts", {}).get(str(index), [])
	if extra.is_empty():
		return spec.shafts
	var shafts: Array = spec.shafts + extra
	shafts.sort_custom(func(a, b): return float(a.x) < float(b.x))
	return shafts

func _build_grid_clearance_slab(parent:Node3D, enlarged:String, shafts:Array)->void:
	# Cut only the occupied shaft to 8.4 m. The other shaft stays six metres.
	var holes:Array[Rect2]=[]
	var xs:Array[float]=[-float(spec.width)/2,float(spec.width)/2]
	var zs:Array[float]=[-float(spec.depth)/2,float(spec.depth)/2]
	for shaft in shafts:
		var w:float=8.4 if shaft.name==enlarged else float(shaft.get("width", spec.shaft_width))
		var d:float=8.4 if shaft.name==enlarged else float(shaft.get("depth", spec.shaft_depth))
		var rect:=Rect2(float(shaft.x)-w/2,-d/2,w,d)
		holes.append(rect);xs.append(rect.position.x);xs.append(rect.end.x);zs.append(rect.position.y);zs.append(rect.end.y)
	xs.sort();zs.sort()
	for i in range(xs.size()-1):
		for j in range(zs.size()-1):
			var w:=xs[i+1]-xs[i];var d:=zs[j+1]-zs[j]
			if w<.001 or d<.001:continue
			var c:=Vector2((xs[i]+xs[i+1])/2,(zs[j]+zs[j+1])/2)
			if holes.any(func(h:Rect2):return h.has_point(c)):continue
			Basin.slab(self,parent,"GridClearanceSlab",Vector3(c.x,-spec.slab_thickness/2,c.y),Vector3(w,spec.slab_thickness,d))

func _add_slab_strip(parent: Node3D, left: float, right: float) -> void:
	if right <= left: return
	Basin.slab(self, parent, "SlabBetweenShafts", Vector3((left + right) / 2.0, -spec.slab_thickness / 2.0, 0), Vector3(right - left, spec.slab_thickness, spec.shaft_depth))

func _build_columns() -> void:
	for index in range(spec.levels.size()):
		var frame := detail_root(index)
		var y := float(spec.levels[index])
		var high := y+2.0 if index==0 else float(spec.levels[index-1])-0.55
		var low := y-3.0 if index==spec.levels.size()-1 else y-0.55
		# Opt-in open halls keep perimeter supports without columns through exhibits.
		var columns:Dictionary=spec.get("floor_columns",{}).get(str(index),{})
		var column_finish: Material = concrete
		var surface_finish := PoolFinish.treatment(floor_records, index)
		if not surface_finish.is_empty():
			column_finish = PoolFinish.tile_material_for(self, index)
		var column_feet := PackedVector3Array()
		for x in columns.get("x",spec.column_x):
			for z in columns.get("z",spec.column_z):
				box(frame,"Column",Vector3(x,(high+low)/2,z),Vector3(spec.column_width,high-low,spec.column_width),column_finish)
				if trial_id.is_empty():
					column_feet.append(Vector3(x,y,z))
				if index==0:
					for dx in [-0.23,0.23]:
						for dz in [-0.23,0.23]: pipe(frame,"Rebar",Vector3(x+dx,high,z+dz),Vector3(x+dx,high+0.75,z+dz),0.022,steel)
		PillarGuards.add_to_storey(frame, column_feet, float(spec.column_width), surface_finish == "grayscale_tiles")
		if index > 0:
			var storey_h := float(spec.levels[index - 1]) - y
			PillarArticulation.add_to_storey(frame, column_feet, float(spec.column_width), storey_h, index)
		var beam_finish: Material = concrete
		if not PoolFinish.treatment(floor_records, index + 1).is_empty():
			beam_finish = PoolFinish.tile_material_for(self, index + 1)
		for z in spec.column_z:
			box(frame, "DownstandBeam", Vector3(0, y - 0.55, z), Vector3(spec.width, 0.45, 0.65), beam_finish)

func _build_services() -> void:
	for level in range(spec.levels.size()):
		var services := detail_root(level)
		var high := 1.0 if level==0 else float(spec.levels[level-1])
		var low := float(spec.levels[level]) - (2.0 if level==spec.levels.size()-1 else 0.0)
		if level >= 40:
			MetabolicUmbilical.build_storey(services, level, low, high)
		if abstract_floor(level): continue
		for x in spec.service_x:
			pipe(services,"WaterRiser",Vector3(x,low,spec.service_z),Vector3(x,high,spec.service_z),0.14,pipe_material)
			# Point Zero keeps the main pipe/support structure without the
			# additional pink electrical lines rising through the roof.
			if level != 0:
				pipe(services,"ElectricalRiser",Vector3(x+0.42,low,spec.service_z),Vector3(x+0.42,high,spec.service_z),0.07,pink)
			if level==0: continue
			var ceiling: float = float(spec.levels[level - 1]) - 0.95
			var branch_x:float=5.4 if x>0 and not _transition_shaft(level).is_empty() else float(x)
			pipe(services, "FloorBranch", Vector3(branch_x, ceiling, spec.service_z), Vector3(branch_x, ceiling, 7.0), 0.1, pipe_material)
			box(services, "CableTray", Vector3(branch_x + 0.42, ceiling + 0.18, 1.5), Vector3(0.34, 0.08, 11.0), steel, false)
			for z in [-3, 0, 3, 6]:
				pipe(services, "TrayHanger", Vector3(branch_x + 0.42, ceiling + 0.18, z), Vector3(branch_x + 0.42, ceiling + 0.6, z), 0.018, steel)

func _build_corner_pad(index: int) -> void:
	if float(index) in spec.get("descent",{}).get("pad_disabled_floors",[]):
		return # A bounded flight encounter needs the entire shaft opening.
	# Two flush boards occupy one corner. Existing floors default to shaft B;
	# a trial can route arrival and departure through different named shafts.
	var side := 1.0 if index % 2 == 1 else -1.0
	var shaft_name: String = spec.get("descent",{}).get("pad_shafts",{}).get(str(index),spec.get("descent",{}).get("pad_shaft","B"))
	if floor_records[index].get("plank_descent", {}).get("shaft", "") == shaft_name: return
	if shaft_name == _transition_shaft(index+1) or shaft_name in floor_records[index].get("enclosed_shafts", []): return # Grid rooms supply their own floor and entrance platforms.
	var shaft_x: float = float(spec.shafts[1].x)
	for shaft in spec.shafts:
		if shaft.name == shaft_name: shaft_x=float(shaft.x)
	var x_side: float = float(spec.descent.get("pad_x_sides",{}).get(str(index),1))
	var x := shaft_x + x_side * (float(spec.shaft_width) / 2.0 - 0.8)
	var z := side * (float(spec.shaft_depth) / 2.0 - 1.1)
	for board in range(2):
		var pad := box(floors[index], "CornerLanding%d" % board,
			Vector3(x - 0.39 + board * 0.78, -0.06, z),
			Vector3(0.76, 0.12, 2.2), timber) as StaticBody3D
		pad.set_meta("void_landing_pad", true)
		pad.set_meta("void_floor_index", index)
		pad.set_meta("floor_index", index)
		landing_pads.append(pad)
		box(pad, "SoftLandingStripe", Vector3(0, 0.063, -side * 0.9),
			Vector3(0.70, 0.006, 0.12), pink, false)
	var label := Label3D.new()
	label.name = "CornerLandingLabel"
	label.text = "SOFT LANDING / %02d" % index
	label.font_size = 48
	label.pixel_size = 0.0018
	label.outline_size = 0
	label.modulate = Color("28242b")
	label.position = Vector3(x, 0.012, z)
	label.rotation_degrees.x = -90
	floors[index].add_child(label)

func _build_balcony(index: int) -> void:
	var settings: Dictionary = spec.descent
	var side := 1.0 if settings.balcony_sides[index - 1] == "south" else -1.0
	var width := float(settings.balcony_width)
	var depth := float(settings.balcony_depth)
	var centre := Vector3(0, 0, side * (float(spec.depth) / 2.0 + depth / 2.0))
	var host: Node3D = floors[index]
	# Flush with the lower floor; the pad, not the whole floor, absorbs impact.
	box(host, "BalconySlab", centre - Vector3(0, 0.22, 0), Vector3(width, 0.28, depth), concrete)
	var finish := material(Color("b75c85"), 0.85)
	var pad := box(host, "LandingPad", centre - Vector3(0, 0.04, 0), Vector3(width, 0.08, depth), finish) as StaticBody3D
	pad.set_meta("void_landing_pad", true)
	pad.set_meta("floor_index", index)
	landing_pads.append(pad)
	for i in range(13):
		box(host, "CushionSeam", centre + Vector3(-width / 2.0 + i * width / 12.0, 0.006, 0), Vector3(0.025, 0.012, depth - 0.14), steel, false)
	for x in [-width / 2.0, width / 2.0]:
		box(host, "BalconyEdge", centre + Vector3(x, 0.025, 0), Vector3(0.10, 0.05, depth), pink, false)
	var label := Label3D.new()
	label.text = "LAND HERE / %02d" % index
	label.font_size = 80
	label.pixel_size = 0.004
	label.outline_size = 0
	label.modulate = Color("fff4e3")
	label.position = centre + Vector3(0, 0.025, 0)
	label.rotation_degrees = Vector3(-90, 180 if side > 0 else 0, 0)
	host.add_child(label)
	# A matching edge on the upper floor points to the balcony below.
	var launch := Vector3(0, 0.02, side * (float(spec.depth) / 2.0 - 0.12))
	box(floors[index - 1], "DescentLip", launch, Vector3(width, 0.04, 0.18), pink, false)
	var instruction := Label3D.new()
	instruction.text = "BALCONY BELOW"
	instruction.font_size = 72
	instruction.pixel_size = 0.004
	instruction.outline_size = 0
	instruction.modulate = Color("362c39")
	instruction.position = launch - Vector3(0, 0, side * 0.7)
	instruction.rotation_degrees = Vector3(-90, 180 if side > 0 else 0, 0)
	floors[index - 1].add_child(instruction)

func absorb_landing(pad: StaticBody3D) -> void:
	# Compress the visual skin only; the collider stays flush with the floor.
	var mesh := pad.get_child(0) as MeshInstance3D
	mesh.scale.y = 0.3
	create_tween().tween_property(mesh, "scale:y", 1.0, 0.35)

func _build_landings(top_y: float) -> void:
	# Route A alternates within the shaft without capping its centre.
	for row in [[-8.4, top_y - 2.0, -1.7], [-11.6, top_y - 4.0, 1.7]]:
		var at := Vector3(row[0], row[1], row[2])
		box(temporary, "ShaftALedge", at - Vector3(0, 0.12, 0), Vector3(1.8, 0.24, 2.6), timber)
		pipe(temporary, "LandingBrace", at - Vector3(0, 1.0, 0.9), at + Vector3(0.6, -0.15, 0.9), 0.055, steel)
	# B offers a contrasting, wider landing with space left around it to look down.
	var suspended := Vector3(10.0, top_y - 3.0, 1.9)
	box(temporary, "ShaftBPlatform", suspended - Vector3(0, 0.13, 0), Vector3(3.4, 0.26, 1.8), steel)
	box(temporary, "PlatformEdge", suspended + Vector3(0, 0.015, -0.82), Vector3(3.4, 0.03, 0.13), pink, false)
	for x in [8.4, 11.6]:
		pipe(temporary, "Suspension", Vector3(x, top_y - 3, 2.7), Vector3(x, top_y - 0.05, 3.1), 0.025, steel)

func _build_roof_details() -> void:
	var roof := floors[0]
	# Incomplete edge protection belongs to the construction site, not a full enclosure.
	var balcony_route: bool = spec.get("descent", {}).get("mode", "shaft_ledges") == "balcony"
	var cliff_route: bool = CliffLandings.enabled(spec)
	var rail_end: float = float(spec.width) / 2.0 - 1.0
	for side in [-1, 1]:
		var z: float = side * (float(spec.depth) / 2.0 - 0.1)
		var segments := [Vector2(-rail_end, rail_end)]
		var launch_side := 1 if spec.get("descent", {}).get("balcony_sides", ["south"])[0] == "south" else -1
		if balcony_route and side == launch_side:
			segments = [Vector2(-rail_end, -2.0), Vector2(2.0, rail_end)]
		if cliff_route and side == int(CliffLandings.landing(spec, 1).side):
			var launch_x: float = CliffLandings.landing(spec, 1).x
			segments = [Vector2(-rail_end, launch_x - 2.0), Vector2(launch_x + 2.0, rail_end)]
		for segment in segments:
			pipe(roof, "EdgeRail", Vector3(segment.x, 1.05, z), Vector3(segment.y, 1.05, z), 0.03, steel, true)
			var count := ceili((segment.y - segment.x) / 6.0)
			for i in range(count + 1):
				var x: float = lerpf(segment.x, segment.y, float(i) / count)
				pipe(roof, "EdgePost", Vector3(x, 0, z), Vector3(x, 1.05, z), 0.035, steel, true)
	if not balcony_route:
		for i in range(5):
			box(roof, "StoredBoard", Vector3(2.5, 0.05 + i * 0.09, -6.0), Vector3(3.7, 0.08, 0.65), timber)
	var title := Label3D.new()
	title.text = "THE VOID"
	title.font_size = 128
	title.pixel_size = 0.012
	title.outline_size = 0
	title.modulate = Color("272d34")
	title.position = Vector3(0, 0.025, 4.5)
	title.rotation.x = -PI / 2.0
	roof.add_child(title)

func set_partition_collision(enabled: bool) -> void:
	for shape in partitions.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).set_deferred("disabled", not enabled)

func show_partitions(enabled: bool) -> void:
	partitions.visible = enabled
	set_partition_collision(enabled)
