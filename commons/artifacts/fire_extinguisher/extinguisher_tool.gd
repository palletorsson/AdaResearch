class_name ExtinguisherTool
extends Node3D
## Developmental Object Lineage #1 — The Evolving Fire Extinguisher.
##   Stage 1 (Act I, F009):    Passive red cylinder with valve, hose, and collider.
##   Stage 2 (Act III, F052):  `forces_liquid` — ballistic pink liquid stream under gravity/drag
##                             with Newton's 3rd-law recoil and fading pink surface stains.
##   Stage 3 (Act VII, F152):  `isosurface_foam` — HL2: Episode 3 style solidifying Marching Cubes
##                             volumetric foam (opSmoothUnion) with live walkable Jolt collision!
##   Stage 4 (Act VII, F161):  `boolean_carve` — subtractive (-radius) nozzle carving openings
##                             directly through solidified extinguisher foam.

const LiquidSurface = preload("res://commons/artifacts/fire_extinguisher/fading_liquid_surface.gd")
const FoamVolume = preload("res://commons/artifacts/fire_extinguisher/isosurface_foam_volume.gd")

@export_enum("forces_liquid", "isosurface_foam", "boolean_carve") var evolution_stage: String = "forces_liquid"
@export var pigment: String = "ff2e93"
@export_range(0.18, 0.55, 0.04) var blob_radius: float = 0.34
@export_range(2.0, 16.0, 1.0) var fade_seconds: float = 7.0
@export var max_range: float = 6.5
@export var jet_speed: float = 15.5

var inventory_aim: Node3D = null
var inventory_exclusions: Array[RID] = []

var _firing := false
var _emit_accum := 0.0
var _recoil_impulse_total := 0.0
var _splats_deposited := 0
var _blobs_deposited := 0
var _blobs_carved := 0

var _nozzle: Node3D
var _stage_band: MeshInstance3D
var _beam: MeshInstance3D
var _mist: CPUParticles3D
var _droplets: Array[Dictionary] = []
var _droplet_mm: MultiMesh
var _droplet_inst: MultiMeshInstance3D
var _liquid_surface: Node3D
var _foam_volume: Node3D

const MAX_DROPLETS := 160

static func build_visuals(parent: Node3D, stage: String = "forces_liquid", hex_pigment: String = "ff2e93") -> MeshInstance3D:
	var red := _std_mat(Color(0.80, 0.09, 0.10), 0.32, 0.25)
	var steel := _std_mat(Color(0.24, 0.25, 0.28), 0.42, 0.72)
	var rubber := _std_mat(Color(0.08, 0.08, 0.10), 0.65, 0.0)
	var brass := _std_mat(Color(0.84, 0.68, 0.28), 0.30, 0.75)
	var stage_col := _stage_color(stage, Color.from_string(hex_pigment, Color("ff2e93")))
	var glow := _std_mat(stage_col, 0.18, 0.05)
	glow.emission_enabled = true
	glow.emission = stage_col
	glow.emission_energy_multiplier = 1.4

	# Cylinder tank tilted gently forward in hand/view space (-Z is aim direction).
	var body := _cyl(parent, "TankBody", 0.068, 0.40, Vector3(0.0, -0.02, 0.0), red)
	_cyl(parent, "TankNeck", 0.028, 0.055, Vector3(0.0, 0.205, 0.0), steel)
	_cyl(parent, "ValveCap", 0.036, 0.042, Vector3(0.0, 0.245, 0.0), steel)
	var band := _cyl(parent, "StageBand", 0.0705, 0.055, Vector3(0.0, 0.05, 0.0), glow)
	band.set_meta("is_stage_band", true)

	# Pinch handle on top
	var handle := MeshInstance3D.new()
	handle.name = "PinchHandle"
	var hmesh := BoxMesh.new()
	hmesh.size = Vector3(0.022, 0.020, 0.11)
	handle.mesh = hmesh
	handle.material_override = steel
	handle.position = Vector3(0.0, 0.275, 0.03)
	handle.rotation_degrees.x = 12.0
	parent.add_child(handle)

	# Forward hose & brass discharge cone aimed straight down -Z
	var hose := _cyl(parent, "DischargeHose", 0.013, 0.24, Vector3(0.0, 0.21, -0.11), rubber)
	hose.rotation_degrees.x = 90.0
	var cone := MeshInstance3D.new()
	cone.name = "NozzleCone"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.014
	cm.bottom_radius = 0.032
	cm.height = 0.09
	cone.mesh = cm
	cone.material_override = brass
	cone.rotation_degrees.x = 90.0
	cone.position = Vector3(0.0, 0.21, -0.255)
	parent.add_child(cone)
	return body

static func _cyl(parent: Node3D, node_name: String, r: float, h: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 24
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

static func _std_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m

static func _stage_color(stage: String, base_pink: Color) -> Color:
	match stage:
		"isosurface_foam":
			return base_pink.lerp(Color("38f6e8"), 0.45)
		"boolean_carve":
			return Color("38f6e8")
		_:
			return base_pink

func _ready() -> void:
	build_visuals(self, evolution_stage, pigment)
	_stage_band = get_node_or_null("StageBand") as MeshInstance3D
	_nozzle = Node3D.new()
	_nozzle.name = "NozzleTip"
	_nozzle.position = Vector3(0.0, 0.21, -0.31)
	add_child(_nozzle)
	_build_beam_and_mist()
	_build_droplet_pool()
	if is_instance_valid(inventory_aim):
		top_level = true
		stop_inventory()

func apply_grid_config(config: Dictionary) -> void:
	if config.has("evolution_stage"):
		evolution_stage = str(config["evolution_stage"])
	if config.has("pigment"):
		pigment = str(config["pigment"])
	if config.has("blob_radius"):
		blob_radius = clampf(float(config["blob_radius"]), 0.18, 0.55)
	if config.has("fade_seconds"):
		fade_seconds = clampf(float(config["fade_seconds"]), 2.0, 16.0)
	_refresh_stage_visuals()

func _refresh_stage_visuals() -> void:
	var base_col := Color.from_string(pigment, Color("ff2e93"))
	var sc := _stage_color(evolution_stage, base_col)
	if is_instance_valid(_stage_band) and _stage_band.material_override is StandardMaterial3D:
		var m := _stage_band.material_override as StandardMaterial3D
		m.albedo_color = sc
		m.emission = sc
	if is_instance_valid(_beam) and _beam.material_override is StandardMaterial3D:
		var bm := _beam.material_override as StandardMaterial3D
		bm.albedo_color = Color(sc.r, sc.g, sc.b, 0.78)
		bm.emission = sc
	if is_instance_valid(_mist) and _mist.mesh is SphereMesh:
		var sm := (_mist.mesh as SphereMesh).material as StandardMaterial3D
		if sm != null:
			sm.albedo_color = Color(sc.r, sc.g, sc.b, 0.72)
			sm.emission = sc

func _build_beam_and_mist() -> void:
	var base_col := Color.from_string(pigment, Color("ff2e93"))
	var sc := _stage_color(evolution_stage, base_col)
	_beam = MeshInstance3D.new()
	_beam.name = "JetBeam"
	var cm := CylinderMesh.new()
	cm.top_radius = 0.068
	cm.bottom_radius = 0.016
	cm.height = 1.0
	_beam.mesh = cm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(sc.r, sc.g, sc.b, 0.78)
	bmat.emission_enabled = true
	bmat.emission = sc
	bmat.emission_energy_multiplier = 2.2
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam.material_override = bmat
	_beam.visible = false
	_beam.top_level = true
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)

	_mist = CPUParticles3D.new()
	_mist.name = "SprayMist"
	_mist.emitting = false
	_mist.amount = 36
	_mist.lifetime = 0.45
	_mist.direction = Vector3(0.0, 0.0, -1.0)
	_mist.spread = 16.0
	_mist.initial_velocity_min = 4.5
	_mist.initial_velocity_max = 7.5
	_mist.gravity = Vector3(0.0, -3.5, 0.0)
	var pmesh := SphereMesh.new()
	pmesh.radius = 0.045
	pmesh.height = 0.09
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(sc.r, sc.g, sc.b, 0.72)
	pmat.emission_enabled = true
	pmat.emission = sc
	pmat.emission_energy_multiplier = 1.4
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmesh.material = pmat
	_mist.mesh = pmesh
	_nozzle.add_child(_mist)

func _build_droplet_pool() -> void:
	_droplet_mm = MultiMesh.new()
	_droplet_mm.transform_format = MultiMesh.TRANSFORM_3D
	var sp := SphereMesh.new()
	sp.radius = 0.055
	sp.height = 0.11
	var mat := StandardMaterial3D.new()
	var col := Color.from_string(pigment, Color("ff2e93"))
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.8
	sp.material = mat
	_droplet_mm.mesh = sp
	_droplet_mm.instance_count = MAX_DROPLETS
	_droplet_mm.visible_instance_count = 0
	_droplet_inst = MultiMeshInstance3D.new()
	_droplet_inst.name = "BallisticDroplets"
	_droplet_inst.multimesh = _droplet_mm
	_droplet_inst.top_level = true
	_droplet_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_droplet_inst)

func fire_inventory() -> void:
	_firing = true
	_show_model(true)
	_sync_to_aim()
	if is_instance_valid(_mist):
		_mist.emitting = true
	set_physics_process(true)

func stop_inventory() -> void:
	_firing = false
	if is_instance_valid(_mist):
		_mist.emitting = false
	if is_instance_valid(_beam):
		_beam.visible = false
	if is_instance_valid(inventory_aim):
		_show_model(false)

func _show_model(shown: bool) -> void:
	for child in get_children():
		if child is MeshInstance3D and child != _beam:
			(child as MeshInstance3D).visible = shown

func _sync_to_aim() -> void:
	if not is_instance_valid(inventory_aim):
		return
	var offset := Vector3(0.24, -0.22, -0.42) if inventory_aim is Camera3D else Vector3(0.0, -0.05, -0.08)
	global_transform = inventory_aim.global_transform * Transform3D(Basis.IDENTITY, offset)

func _ensure_world_surfaces() -> void:
	var host := get_tree().current_scene if get_tree() != null and get_tree().current_scene != null else get_parent()
	if not is_instance_valid(_liquid_surface):
		_liquid_surface = LiquidSurface.ensure_in(host)
	if not is_instance_valid(_foam_volume):
		_foam_volume = FoamVolume.ensure_in(host)
		var base_col := Color.from_string(pigment, Color("ff2e93"))
		_foam_volume.set_tint(base_col, Color("38f6e8"))

func _physics_process(delta: float) -> void:
	if is_instance_valid(inventory_aim):
		_sync_to_aim()
	_ensure_world_surfaces()

	if _firing:
		_emit_accum += delta
		var interval := 0.045 if evolution_stage == "forces_liquid" else 0.075
		while _emit_accum >= interval:
			_emit_accum -= interval
			_fire_pulse(interval)
	else:
		if is_instance_valid(_beam):
			_beam.visible = false

	_step_droplets(delta)
	if not _firing and _droplets.is_empty() and is_instance_valid(inventory_aim):
		set_physics_process(false)

func _aim_ray() -> Array[Vector3]:
	if is_instance_valid(inventory_aim):
		return [inventory_aim.global_position, -inventory_aim.global_basis.z.normalized()]
	return [_nozzle.global_position, -_nozzle.global_basis.z.normalized()]

func _fire_pulse(dt: float) -> void:
	var ray := _aim_ray()
	var origin: Vector3 = ray[0]
	var dir: Vector3 = ray[1]
	var muzzle := _nozzle.global_position
	var pink := Color.from_string(pigment, Color("ff2e93"))

	if evolution_stage == "forces_liquid":
		# Stage 2 (Forces): launch ballistic pink droplets under gravity + quadratic drag + recoil!
		_recoil_impulse_total += 0.35 * dt * jet_speed
		var jitter := Vector3(randf_range(-0.07, 0.07), randf_range(-0.05, 0.05), randf_range(-0.07, 0.07))
		var vel := (dir + jitter).normalized() * jet_speed
		if _droplets.size() < MAX_DROPLETS:
			_droplets.append({"pos": muzzle, "vel": vel, "age": 0.0})
		_update_beam(muzzle, muzzle + dir * 1.15)
		return

	# Stage 3 (Isosurface Foam) & Stage 4 (Boolean Carve): raycast to struck wall/floor/foam!
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * max_range, 1)
	q.exclude = inventory_exclusions
	var hit := space.intersect_ray(q)
	var target: Vector3
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		var hit_norm: Vector3 = hit["normal"]
		if evolution_stage == "boolean_carve":
			target = hit_pos - hit_norm * (blob_radius * 0.25)
			_foam_volume.carve_foam(target, blob_radius * 1.08, false)
			_blobs_carved += 1
		else:
			# Offset slightly outward along hit normal so foam grows seamlessly out into space!
			target = hit_pos + hit_norm * (blob_radius * 0.45)
			_foam_volume.deposit_foam(target, blob_radius, false)
			_blobs_deposited += 1
	else:
		# Freehand mid-air spraying (HL2 Episode 3 style bridge extension at 2.8 m!)
		target = origin + dir * minf(2.8, max_range)
		if evolution_stage == "boolean_carve":
			_foam_volume.carve_foam(target, blob_radius * 1.08, false)
			_blobs_carved += 1
		else:
			_foam_volume.deposit_foam(target, blob_radius, false)
			_blobs_deposited += 1

	_update_beam(muzzle, target)

func _step_droplets(delta: float) -> void:
	if _droplets.is_empty():
		_droplet_mm.visible_instance_count = 0
		return
	var space := get_world_3d().direct_space_state
	var pink := Color.from_string(pigment, Color("ff2e93"))
	var kept: Array[Dictionary] = []
	for d: Dictionary in _droplets:
		var pos: Vector3 = d["pos"]
		var vel: Vector3 = d["vel"]
		var age: float = float(d["age"]) + delta
		# Quadratic drag + downward gravity (Act III Forces laws!)
		var drag := -0.055 * vel.length() * vel
		vel += (Vector3(0.0, -9.8, 0.0) + drag) * delta
		var next_pos := pos + vel * delta
		var q := PhysicsRayQueryParameters3D.create(pos, next_pos, 1)
		q.exclude = inventory_exclusions
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			var splat_r := randf_range(0.16, 0.28)
			_liquid_surface.add_splat(hit["position"], hit["normal"], splat_r, pink, fade_seconds)
			_splats_deposited += 1
			continue
		if age < 2.2:
			d["pos"] = next_pos
			d["vel"] = vel
			d["age"] = age
			kept.append(d)
	_droplets = kept
	_droplet_mm.visible_instance_count = _droplets.size()
	for i in _droplets.size():
		_droplet_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, _droplets[i]["pos"]))

func _update_beam(from_pos: Vector3, to_pos: Vector3) -> void:
	if not is_instance_valid(_beam):
		return
	var span := to_pos - from_pos
	var dist := span.length()
	if dist < 0.05:
		_beam.visible = false
		return
	_beam.visible = true
	_beam.global_position = (from_pos + to_pos) * 0.5
	_beam.global_basis = Basis(Quaternion(Vector3.UP, span.normalized())).scaled_local(Vector3(1.0, dist, 1.0))

func get_stats() -> Dictionary:
	return {
		"stage": evolution_stage,
		"recoil_impulse": snappedf(_recoil_impulse_total, 0.01),
		"splats_deposited": _splats_deposited,
		"active_splats": _liquid_surface.active_count() if is_instance_valid(_liquid_surface) else 0,
		"mean_splat_alpha": snappedf(_liquid_surface.mean_alpha(), 0.001) if is_instance_valid(_liquid_surface) else 0.0,
		"foam_blobs": _foam_volume.blob_count() if is_instance_valid(_foam_volume) else 0,
		"foam_triangles": _foam_volume.triangle_count() if is_instance_valid(_foam_volume) else 0,
		"foam_has_collision": _foam_volume.has_collision_body() if is_instance_valid(_foam_volume) else false,
		"blobs_carved": _blobs_carved,
	}
