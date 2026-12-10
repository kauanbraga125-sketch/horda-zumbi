extends RefCounted
## The fog and the large apparitions sit behind the track, vehicles and living horde.

const ART := "res://assets/art/despertar/"
const VARIANTS := 3
const DEPTH := [88.0, 62.0, 115.0]
const HEIGHT := [330.0, 276.0, 257.0]
const PLACEMENT := [0.28, 0.115, 0.58]
const SOLIDITY := [0.97, 0.73, 0.76]
const GRID := 16
const PIVOT := Vector2(0.49, 0.88)
const HEAD := [Vector2(0.67, 0.27), Vector2(0.67, 0.27), Vector2(0.65, 0.26)]
const CLAW := [Vector2(0.77, 0.57), Vector2(0.76, 0.55), Vector2(0.89, 0.46)]
const JAW := [Vector2(0.70, 0.38), Vector2(0.71, 0.36), Vector2(0.65, 0.36)]

var mist: Sprite2D
var wraiths: Node2D
var mist_material: ShaderMaterial
var figures: Array[MeshInstance2D] = []
var force := 0.0

func attach(g) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.031
	noise.fractal_octaves = 3
	var clouds := NoiseTexture2D.new()
	clouds.width = 180
	clouds.height = 120
	clouds.seamless = true
	clouds.noise = noise
	mist = Sprite2D.new()
	mist.centered = false
	mist.texture = clouds
	mist_material = ShaderMaterial.new()
	mist_material.shader = preload("res://scripts/awakening_mist.gdshader")
	mist_material.set_shader_parameter("mist_noise", clouds)
	mist.material = mist_material
	mist.hide()
	g.world_canvas.add_child(mist)
	wraiths = Node2D.new()
	wraiths.hide()
	g.world_canvas.add_child(wraiths)

static func image_texture(file: String) -> Texture2D:
	var image := Image.new()
	var path := ART + file
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Arte do Despertar ausente: " + path)
		return null
	return ImageTexture.create_from_image(image)

func sync(g, showing: bool, blend: float, apparition_age: float) -> void:
	mist.visible = showing
	wraiths.visible = showing
	if not showing:
		return
	if figures.is_empty():
		build_figures()
	var r = g.runner
	var power = r.awakening
	var active_age := float(power.age)
	force = 0.0
	var newest_hit := 10.0
	for impact in power.bursts:
		var passed := active_age - float(impact.age)
		force = maxf(force, 1.0 - smoothstep(0.0, 0.64, passed))
		if float(impact.vehicle_width) > 0.0:
			newest_hit = minf(newest_hit, passed)
	var view: Rect2 = g.scenery.view_rect()
	var height := view.size.y * 0.64
	mist.position = Vector2(view.position.x, minf(float(r.ground_y(r.ANCHOR)), view.end.y) + 14.0 - height)
	mist.scale = Vector2(view.size.x, height) / mist.texture.get_size()
	mist_material.set_shader_parameter("clock", apparition_age + float(r.world_px) * 0.0008)
	mist_material.set_shader_parameter("opacity", blend * smoothstep(0.02, 0.66, apparition_age) * (0.56 + force * 0.21))
	mist_material.set_shader_parameter("flare", force)
	mist_material.set_shader_parameter("spread", lerpf(0.04, 1.0, smoothstep(0.03, 0.83, apparition_age)))
	if not figures.is_empty():
		pose_figures(r, view, apparition_age, blend, active_age - float(power.last_cast_age), newest_hit)

func build_figures() -> void:
	var atlas := image_texture("vultos.webp")
	if atlas == null:
		return
	figures.resize(VARIANTS)
	var tex_size := atlas.get_size()
	var cell := Vector2(tex_size.x / VARIANTS, tex_size.y)
	for index in range(VARIANTS - 1, -1, -1):
		var rect := Rect2(Vector2(index * cell.x, 0), cell).grow(-2.0)
		var figure := MeshInstance2D.new()
		figure.texture = atlas
		figure.mesh = figure_mesh(rect, tex_size)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/awakening_wraith.gdshader")
		mat.set_shader_parameter("cell_limits", Vector2(rect.position.x, rect.end.x) / tex_size.x)
		mat.set_shader_parameter("head", HEAD[index])
		mat.set_shader_parameter("claw", CLAW[index])
		mat.set_shader_parameter("jaw", JAW[index])
		figure.material = mat
		figure.hide()
		wraiths.add_child(figure)
		figures[index] = figure

static func figure_mesh(rect: Rect2, tex_size: Vector2) -> ArrayMesh:
	var points := PackedVector3Array()
	var samples := PackedVector2Array()
	var triangles := PackedInt32Array()
	var stride := GRID + 1
	for y in stride:
		for x in stride:
			var uv := Vector2(x, y) / GRID
			points.append(Vector3(uv.x - PIVOT.x, uv.y - PIVOT.y, 0.0))
			samples.append((rect.position + uv * rect.size) / tex_size)
			if x < GRID and y < GRID:
				var top_left := y * stride + x
				var bottom_left := top_left + stride
				triangles.append_array([top_left, top_left + 1, bottom_left, top_left + 1, bottom_left + 1, bottom_left])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = samples
	arrays[Mesh.ARRAY_INDEX] = triangles
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

static func accent(time: float, rise: float, peak: float, release: float) -> float:
	return smoothstep(rise, peak, time) * (1.0 - smoothstep(peak, release, time))

func pose_figures(r, view: Rect2, t: float, light: float, cast: float, hit: float) -> void:
	for index in VARIANTS:
		var figure := figures[index]
		var delay := 0.18 + 0.105 * index
		var born := smoothstep(delay, delay + 0.62, t)
		figure.visible = born * light > 0.002
		if not figure.visible:
			continue
		var offset := Vector2.ZERO
		var tilt := 0.0
		var pose := Vector4.ZERO
		var reach := Vector2.ZERO
		match index:
			0:
				# The leader lunges out of a crouch, then draws its claw back.
				var rush := accent(cast, 0.015, 0.19, 0.63)
				var recoil := accent(cast, 0.24, 0.46, 0.77)
				offset = Vector2(sin(t * 2.1) * 12.0 + 51.0 * rush - 18.0 * recoil,
					sin(t * 2.8) * 6.5 + 17.0 * rush - 7.0 * recoil)
				tilt = 0.15 * rush - 0.08 * recoil + 0.029 * sin(t * 2.5)
				pose = Vector4(0.12 * rush, -0.26 * rush + 0.38 * recoil, 0.028 * rush, 0.09 + 0.075 * rush)
				reach = Vector2(0.125 * rush - 0.052 * recoil, -0.042 * rush)
			1:
				# The hooded one bows, then holds its raised claw as the wake passes.
				var summon := accent(cast, 0.11, 0.54, 1.36)
				var breath := sin(t * 1.66 + 0.7)
				offset = Vector2(7.0 * breath - 10.0 * summon, -12.0 * breath - 21.0 * summon)
				tilt = -0.10 * summon + 0.039 * breath
				pose = Vector4(0.27 * summon + 0.11 * breath, -0.52 * summon, 0.012 * summon, 0.055)
				reach = Vector2(-0.028 * summon, -0.162 * summon)
			2:
				# The long-haired one recoils on impact, then throws its head back to howl.
				var flinch := accent(hit, 0.0, 0.11, 0.28)
				var howl := accent(hit, 0.12, 0.35, 0.82)
				var drift := sin(t * 1.9 + 2.2)
				offset = Vector2(18.0 * drift - 27.0 * flinch + 40.0 * howl,
					-14.0 * sin(t * 2.1) + 12.0 * flinch - 24.0 * howl)
				tilt = 0.13 * flinch - 0.17 * howl - 0.048 * drift
				pose = Vector4(0.14 * flinch - 0.28 * howl, 0.19 * howl, 0.11 * howl, 0.12 + 0.075 * howl)
				reach = Vector2(0.091 * howl - 0.081 * flinch, 0.054 * howl)
		var x := view.position.x + view.size.x * float(PLACEMENT[index]) + offset.x
		var ground := float(r.ground_y(x))
		var height := float(HEIGHT[index]) * (0.81 + born * 0.19) * (1.0 + force * 0.08)
		var vertical := ground - float(DEPTH[index]) + (1.0 - born) * height * 0.30
		vertical += offset.y - (1.0 - light) * (46.0 + index * 13.0)
		figure.position = Vector2(x, vertical)
		figure.rotation = tilt - 0.13 * (1.0 - born)
		figure.scale = Vector2(height * 1.08, height)
		figure.self_modulate.a = light * born * float(SOLIDITY[index])
		var mat := figure.material as ShaderMaterial
		mat.set_shader_parameter("clock", t + index * 0.61)
		mat.set_shader_parameter("force", force)
		mat.set_shader_parameter("gesture", pose)
		mat.set_shader_parameter("claw_move", reach)
