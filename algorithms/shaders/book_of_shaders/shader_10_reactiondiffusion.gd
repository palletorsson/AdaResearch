## Shader 10: Reaction-Diffusion and DLA
## Simulation as pattern generation

# @identity
# essence: du/dt = Du*laplacian(u) - u*v^2 + F*(1-u) — two chemicals diffusing at different rates produce spots, stripes, labyrinths; DLA grows dendrites from random walk adhesion
# desire: to watch a blank field spontaneously organize into Turing patterns — to see DLA branches grow like frost from nothing but collision and accumulation
# critical_parameter: growth — controls DLA branch density; higher values fill space, lower values produce sparse dendritic trees
# triggers: scale slider zooms the pattern field; density slider controls how much of the DLA field solidifies; reaction-diffusion runs autonomously from its initial shader state
# emerges: neither pattern is designed — reaction-diffusion computes morphogenesis frame by frame; DLA grows without blueprint; the leopard does not choose its spots
# needs: [has] ShaderRackPanel sliders for DLA; [missing] no sliders for reaction-diffusion parameters (feed/kill rates)
# relationships: culmination of shader_06 through shader_09 (noise/simulation synthesis); connects to PatternGeneration_Diffusion_Limited_Aggregation_DLA (the physical DLA room)
# truth: simulation does not represent pattern — simulation is pattern; the skin was always already code

extends Node3D

const DISPLAY_SIZE := Vector3(2.5, 2.5, 0.05)
const DISPLAY_GAP := 3.5
const PANEL_OFFSET_Z := 1.5
const RD_SIZE := 64
const RD_WARMUP_STEPS := 520

var panels: Array[ShaderRackPanel] = []
var materials: Array[ShaderMaterial] = []
var _rd_mat: ShaderMaterial = null
var _rd_img: Image = null
var _rd_tex: ImageTexture = null
var _rd_a: PackedFloat32Array = PackedFloat32Array()
var _rd_b: PackedFloat32Array = PackedFloat32Array()
var _rd_na: PackedFloat32Array = PackedFloat32Array()
var _rd_nb: PackedFloat32Array = PackedFloat32Array()
var _rd_bytes: PackedByteArray = PackedByteArray()

var shader_defs := [
	{
		"shader": "res://algorithms/shaders/book_of_shaders/dla_visual.gdshader",
		"title": "DLA Growth",
		"code": "branch = smoothstep(r, r-e, dist + noise);",
		"sliders": [["Scale", 1.0, 8.0, 3.0, 0.5], ["Growth", 0.0, 2.0, 1.0, 0.05], ["Density", 0.3, 0.9, 0.55, 0.05]],
		"uniforms": ["scale", "growth", "branch_density"]
	}
]


func _ready() -> void:
	# Check if existing reaction-diffusion shader exists, add as first display
	var rd_shader_path := "res://commons/resourses/shaders/reaction_diffusion.gdshader"
	var rd_shader = load(rd_shader_path)
	if rd_shader:
		var rd_display := MeshInstance3D.new()
		rd_display.name = "Display_RD"
		var box := BoxMesh.new()
		box.size = DISPLAY_SIZE
		rd_display.mesh = box
		var mat := ShaderMaterial.new()
		mat.shader = rd_shader
		_rd_mat = mat
		_init_rd_simulation()
		rd_display.material_override = mat
		rd_display.position = Vector3(-DISPLAY_GAP * 0.5, 1.5, 0.0)
		add_child(rd_display)

		var title := Label3D.new()
		title.text = "Reaction-Diffusion"
		title.font_size = 18
		title.pixel_size = 0.001
		title.modulate = Color(0.92, 0.92, 0.94)
		title.position = Vector3(-DISPLAY_GAP * 0.5, 3.0, 0.01)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(title)

	# DLA display
	for i in range(shader_defs.size()):
		var def: Dictionary = shader_defs[i]
		var x_pos := DISPLAY_GAP * 0.5

		var display := MeshInstance3D.new()
		display.name = "Display_DLA_%d" % i
		var box2 := BoxMesh.new()
		box2.size = DISPLAY_SIZE
		display.mesh = box2
		var mat2 := ShaderMaterial.new()
		mat2.shader = load(def["shader"])
		display.material_override = mat2
		display.position = Vector3(x_pos, 1.5, 0.0)
		add_child(display)
		materials.append(mat2)

		var title2 := Label3D.new()
		title2.text = def["title"]
		title2.font_size = 18
		title2.pixel_size = 0.001
		title2.modulate = Color(0.92, 0.92, 0.94)
		title2.position = Vector3(x_pos, 3.0, 0.01)
		title2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(title2)

		var slider_count: int = def["sliders"].size()
		var panel := ShaderRackPanel.new()
		panel.setup(def["title"], mini(slider_count, 2), maxi(3, ceili(float(slider_count) / 2.0) + 2))
		panel.set_code_snippet(def["code"])
		for s in def["sliders"]:
			panel.add_slider(s[0], s[1], s[2], s[3], s[4])
		panel.position = Vector3(x_pos, 0.4, PANEL_OFFSET_Z)
		panel.rotation_degrees = Vector3(-15, 0, 0)
		add_child(panel)
		panels.append(panel)


func _init_rd_simulation() -> void:
	var n := RD_SIZE * RD_SIZE
	_rd_a.resize(n)
	_rd_b.resize(n)
	_rd_na.resize(n)
	_rd_nb.resize(n)
	_rd_bytes.resize(n * 3)
	for i in range(n):
		_rd_a[i] = 1.0
		_rd_b[i] = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1082026
	for _s in range(18):
		var sx := rng.randi_range(6, RD_SIZE - 7)
		var sy := rng.randi_range(6, RD_SIZE - 7)
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var idx := (sy + dy) * RD_SIZE + (sx + dx)
				_rd_a[idx] = 0.5
				_rd_b[idx] = 0.25 + rng.randf() * 0.75
	_step_rd(RD_WARMUP_STEPS)
	_upload_rd_texture(true)


func _step_rd(steps: int) -> void:
	var s := RD_SIZE
	const DU := 1.0
	const DV := 0.5
	const FEED := 0.037
	const KILL := 0.060
	for _k in range(steps):
		for y in range(s):
			var ym := (y - 1 + s) % s
			var yp := (y + 1) % s
			var row := y * s
			var row_m := ym * s
			var row_p := yp * s
			for x in range(s):
				var xm := (x - 1 + s) % s
				var xp := (x + 1) % s
				var idx := row + x
				var a := _rd_a[idx]
				var b := _rd_b[idx]
				var lap_a := (
					-a
					+ 0.2 * (_rd_a[row + xm] + _rd_a[row + xp] + _rd_a[row_m + x] + _rd_a[row_p + x])
					+ 0.05 * (_rd_a[row_m + xm] + _rd_a[row_m + xp] + _rd_a[row_p + xm] + _rd_a[row_p + xp])
				)
				var lap_b := (
					-b
					+ 0.2 * (_rd_b[row + xm] + _rd_b[row + xp] + _rd_b[row_m + x] + _rd_b[row_p + x])
					+ 0.05 * (_rd_b[row_m + xm] + _rd_b[row_m + xp] + _rd_b[row_p + xm] + _rd_b[row_p + xp])
				)
				var abb := a * b * b
				_rd_na[idx] = clampf(a + (DU * lap_a - abb + FEED * (1.0 - a)), 0.0, 1.0)
				_rd_nb[idx] = clampf(b + (DV * lap_b + abb - (KILL + FEED) * b), 0.0, 1.0)
		var tmp_a := _rd_a
		_rd_a = _rd_na
		_rd_na = tmp_a
		var tmp_b := _rd_b
		_rd_b = _rd_nb
		_rd_nb = tmp_b


func _upload_rd_texture(create_tex: bool) -> void:
	if _rd_mat == null:
		return
	var n := RD_SIZE * RD_SIZE
	for i in range(n):
		var o := i * 3
		_rd_bytes[o] = int(clampf(_rd_a[i], 0.0, 1.0) * 255.0)
		_rd_bytes[o + 1] = int(clampf(_rd_b[i], 0.0, 1.0) * 255.0)
		_rd_bytes[o + 2] = 0
	if create_tex or _rd_img == null:
		_rd_img = Image.create_from_data(RD_SIZE, RD_SIZE, false, Image.FORMAT_RGB8, _rd_bytes)
		_rd_tex = ImageTexture.create_from_image(_rd_img)
		_rd_mat.set_shader_parameter("prev_texture", _rd_tex)
		_rd_mat.set_shader_parameter("texture_size", Vector2(RD_SIZE, RD_SIZE))
	else:
		_rd_img.set_data(RD_SIZE, RD_SIZE, false, Image.FORMAT_RGB8, _rd_bytes)
		_rd_tex.update(_rd_img)


func _process(_delta: float) -> void:
	if _rd_mat != null:
		_step_rd(2)
		_upload_rd_texture(false)
	for i in range(panels.size()):
		if i >= materials.size():
			break
		var mat: ShaderMaterial = materials[i]
		var panel: ShaderRackPanel = panels[i]
		var uniforms: Array = shader_defs[i]["uniforms"]
		for j in range(uniforms.size()):
			mat.set_shader_parameter(uniforms[j], panel.get_slider_value(j))

func _exit_tree() -> void:
	for child in get_children():
		if not child.owner:
			child.queue_free()


func apply_grid_config(config: Dictionary) -> void:
	if str(config.get("setting","")) != "wall": return
	# Opt-in staging of the existing counterexamples. Their rules remain unchanged.
	for child in get_children():
		if child is MeshInstance3D and child.name.begins_with("Display_"):
			var quad:=QuadMesh.new();quad.size=Vector2(DISPLAY_SIZE.x,DISPLAY_SIZE.y)
			child.mesh=quad;child.position.y=2.1
		elif child is Label3D:
			child.hide()
	if not has_node("ComparisonTitles"):
		var titles:=Node3D.new();titles.name="ComparisonTitles";add_child(titles)
		for side in [-1,1]:
			var backing:=MeshInstance3D.new();var plate:=BoxMesh.new();plate.size=Vector3(2.6,.45,.04);backing.mesh=plate
			backing.position=Vector3(side*DISPLAY_GAP*.5,3.65,0)
			var ink:=StandardMaterial3D.new();ink.albedo_color=Color("242c2d");backing.material_override=ink;titles.add_child(backing)
			var caption:=Label3D.new();caption.font_size=44;caption.pixel_size=.003;caption.outline_size=0
			caption.text="UNBOUND\nOne step repeated" if side<0 else "FROST\nAppearance of growth"
			caption.position=backing.position+Vector3(0,0,.03);titles.add_child(caption)
	for panel in panels:panel.position.y=1.03
