extends RefCounted

const Motion = preload("res://scripts/mausoleums_motion.gd")
const Cameos = preload("res://scripts/mausoleums_cameos.gd")
const Parodies = preload("res://scripts/mausoleums_parodies.gd")
const ART := "colina-depth/"
const PANORAMA_TRAVEL := 1160.0
const TERRACE_START := 0.804
const TERRACE_BLEND_END := 0.934
const STONE_PERIOD := 4380.0
const TERRACE_ROWS := 28
const GARDEN_DEPTH := 0.878
const OUTSKIRTS_DEPTH := 0.841
const PHANTOM_DEPTH := 0.862
const NEAR_DEPTH := 0.925
const FOREGROUND_BOTTOM := 69.0
const MAUSOLEUM_LIGHT := Vector2(0.506, 0.603)
const CANDLES := [Vector2(0.779, 0.568), Vector2(0.832, 0.575)]
const DISTANT := [
	{"mount": Vector2(0.120, 0.848), "art": "folhagem", "height": 26.0},
	{"mount": Vector2(0.239, 0.793), "art": "grade", "height": 39.0},
	{"mount": Vector2(0.425, 0.808), "art": "lapides", "height": 50.0},
	{"mount": Vector2(0.552, 0.870), "art": "folhagem", "height": 31.0},
	{"mount": Vector2(0.706, 0.843), "art": "lapides", "height": 49.0},
	{"mount": Vector2(0.805, 0.803), "art": "grade", "height": 36.0},
	{"mount": Vector2(0.946, 0.827), "art": "folhagem", "height": 27.0},
]
const GARDEN := [
	{"at": 0.048, "art": "jazigo", "height": 67.0},
	{"at": 0.129, "art": "grade", "height": 47.0},
	{"at": 0.214, "art": "mausoleu", "height": 127.0},
	{"at": 0.298, "art": "lapides", "height": 89.0},
	{"at": 0.370, "art": "jazigo", "height": 73.0},
	{"at": 0.446, "art": "grade", "height": 44.0},
	{"at": 0.524, "art": "lapides", "height": 87.0},
	{"at": 0.606, "art": "folhagem", "height": 41.0},
	{"at": 0.685, "art": "mausoleu", "height": 121.0},
	{"at": 0.762, "art": "jazigo", "height": 69.0},
	{"at": 0.839, "art": "grade", "height": 45.0},
	{"at": 0.916, "art": "lapides", "height": 78.0},
	{"at": 0.979, "art": "folhagem", "height": 32.0},
]
const BANK := [
	{"at": 0.025, "art": "folhagem", "height": 29.0},
	{"at": 0.099, "art": "lapides", "height": 60.0},
	{"at": 0.178, "art": "folhagem", "height": 36.0},
	{"at": 0.254, "art": "grade", "height": 43.0},
	{"at": 0.337, "art": "jazigo", "height": 54.0},
	{"at": 0.426, "art": "poco", "height": 56.0},
	{"at": 0.513, "art": "grade", "height": 39.0},
	{"at": 0.599, "art": "lapides", "height": 61.0},
	{"at": 0.678, "art": "folhagem", "height": 34.0},
	{"at": 0.741, "art": "jazigo", "height": 51.0},
	{"at": 0.893, "art": "folhagem", "height": 31.0},
	{"at": 0.990, "art": "grade", "height": 41.0},
]
const EDGE := [
	Vector2(0.071, 31.0), Vector2(0.161, 25.0), Vector2(0.258, 34.0),
	Vector2(0.380, 29.0), Vector2(0.486, 37.0), Vector2(0.633, 30.0),
	Vector2(0.735, 34.0), Vector2(0.849, 26.0), Vector2(0.936, 34.0),
]
const FOREGROUND := [Vector2(0.110, 41.0), Vector2(0.328, 35.0), Vector2(0.545, 48.0), Vector2(0.715, 41.0), Vector2(0.897, 38.0)]

var motion := Motion.new()
var cameos := Cameos.new()
var parodies := Parodies.new()
var terrace: CanvasTexture
var indices := PackedInt32Array()

func _init() -> void:
	for row in range(TERRACE_ROWS):
		var a := row * 2
		indices.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))

static func ground_y(panorama: Rect2, depth: float) -> float:
	return panorama.position.y + panorama.size.y * depth

static func plane_speed(depth: float) -> float:
	return lerpf(0.077, 0.53, clampf(inverse_lerp(TERRACE_START, 1.0, depth), 0.0, 1.0))

static func terrace_alpha(depth: float) -> float:
	return smoothstep(TERRACE_START, TERRACE_BLEND_END, depth)

static func stone_u(x: float, anchor: float, distance: float, depth: float) -> float:
	return ((x - anchor) / plane_speed(depth) + distance) / STONE_PERIOD

static func near_depth(panorama: Rect2, floor_y: float) -> float:
	return minf(NEAR_DEPTH, (floor_y - 9.0 - panorama.position.y) / panorama.size.y)

static func landing_bounds(foot: Vector2, width: float, height: float) -> Rect2:
	return Rect2(foot - Vector2(width * 0.5, height * 0.59), Vector2(width, height))

static func terrace_foot(panorama: Rect2, depth: float, anchor: float, offset: float) -> Vector2:
	return Vector2(anchor - offset * plane_speed(depth), ground_y(panorama, depth))

func paint(painter, canvas: Node2D, run, panorama: Rect2, span: Dictionary, clock: float) -> void:
	var clip := Vector2(span.left, span.right)
	var length := float(span.length)
	var distance := float(run.world_px) - float(span.start)
	var anchor := float(run.ANCHOR)
	var progress := distance / length
	var floor_y := ground_y(panorama, 0.927)
	var bank := near_depth(panorama, float(run.FLOOR))
	motion.paint_sky(painter, canvas, panorama, clip, clock)
	cameos.paint_dracula(painter, canvas, panorama, clip, progress, clock, PANORAMA_TRAVEL)
	paint_terrace(painter, canvas, panorama, clip, distance, anchor)
	painter.paint_mist(canvas, run, clock, Color(0.29, 0.48, 0.64, 0.20), floor_y - 148.0, clip.x, clip.y, 0.106, 1.30)
	motion.paint_ravens(painter, canvas, panorama, clip, progress, clock)
	for item: Dictionary in DISTANT:
		var mount: Vector2 = item.mount
		var foot := panorama.position + panorama.size * mount
		paint_detail(painter, canvas, str(item.art), foot, float(item.height), Color("8394aa"), clip, clock, mount.x, false)
	motion.paint_procession(painter, canvas, panorama, clip, progress, clock)
	var walker := inverse_lerp(Cameos.PHANTOM_PASS.x, Cameos.PHANTOM_PASS.y, progress)
	if walker > 0.0 and walker < 1.0:
		var x := Cameos.phantom_x(panorama, progress, length, PANORAMA_TRAVEL, plane_speed(PHANTOM_DEPTH))
		cameos.paint_phantom(painter, canvas, Vector2(x, ground_y(panorama, PHANTOM_DEPTH)), clip, walker, clock)
	var flower_distance := distance - length * Parodies.FLOWER_AT
	var flower_foot := terrace_foot(panorama, Parodies.FLOWER_DEPTH, anchor, flower_distance)
	parodies.paint_flower(painter, canvas, flower_foot, clip, flower_distance, clock)
	painter.paint_mist(canvas, run, clock, Color(0.34, 0.50, 0.61, 0.16), floor_y - 82.0, clip.x, clip.y, 0.189)
	paint_plan(painter, canvas, panorama, clip, length, distance, anchor, clock, GARDEN, GARDEN_DEPTH, Color("aebcd0"))
	var tv_distance := distance - length * Parodies.TELEVISION_AT
	var tv_foot := terrace_foot(panorama, minf(bank, Parodies.TELEVISION_DEPTH), anchor, tv_distance)
	parodies.paint_television(painter, canvas, tv_foot, clip, tv_distance, clock)
	paint_plan(painter, canvas, panorama, clip, length, distance, anchor, clock, BANK, bank, Color("c1cbd8"))
	var clown_distance := distance - length * Parodies.CLOWN_AT
	var clown_foot := terrace_foot(panorama, bank, anchor, clown_distance)
	parodies.paint_clown(painter, canvas, clown_foot, clip, clown_distance, clock)
	var tomb_distance := distance - length * Cameos.TOMB_SITE
	var tomb_foot := terrace_foot(panorama, bank, anchor, tomb_distance)
	var tomb_tint := Color("a5b9d4")
	var tomb := paint_detail(painter, canvas, Cameos.TOMB_ART, tomb_foot, 88.0, tomb_tint, clip, clock, 0.0, true)
	if tomb.has_area():
		cameos.paint_bride(painter, canvas, tomb, clip, tomb_tint, tomb_distance, clock)
	paint_fireflies(canvas, panorama, clip, length, distance, anchor, clock)
	paint_steps(painter, canvas, run, span, EDGE, 8.0, Color("b0b9c6"))

func paint_terrace(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, distance: float, anchor: float) -> void:
	if terrace == null:
		var texture: Texture2D = painter.landscape("colina-piso")
		if texture == null:
			return
		terrace = CanvasTexture.new()
		terrace.diffuse_texture = texture
		terrace.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
		terrace.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var vertices := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	for row in range(TERRACE_ROWS + 1):
		var step := float(row) / TERRACE_ROWS
		var depth := lerpf(TERRACE_START, 1.0, step)
		var y := ground_y(panorama, depth)
		var v := lerpf(0.16, 1.0, step)
		var tint := Color(1.06, 1.15, 1.16, 0.89 * terrace_alpha(depth))
		vertices.append(Vector2(clip.x, y))
		vertices.append(Vector2(clip.y, y))
		uvs.append(Vector2(stone_u(clip.x, anchor, distance, depth), v))
		uvs.append(Vector2(stone_u(clip.y, anchor, distance, depth), v))
		colors.append(tint)
		colors.append(tint)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, vertices, colors,
		uvs, PackedInt32Array(), PackedFloat32Array(), terrace.get_rid())

func paint_plan(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, length: float, distance: float,
		anchor: float, clock: float, plan: Array, depth: float, tint: Color) -> void:
	for index in range(plan.size()):
		var item: Dictionary = plan[index]
		var foot := terrace_foot(panorama, depth, anchor, distance - float(item.at) * length)
		paint_detail(painter, canvas, str(item.art), foot, float(item.height), tint, clip, clock, float(index), true)

func paint_detail(painter, canvas: Node2D, name: String, foot: Vector2, height: float, tint: Color, clip: Vector2,
		clock: float, seed: float, add_landing: bool) -> Rect2:
	if foot.x < clip.x - 195.0 or foot.x > clip.y + 195.0:
		return Rect2()
	var texture: Texture2D = painter.landscape(name if name.contains("/") else ART + name)
	if texture == null:
		return Rect2()
	var size := texture.get_size() * height / texture.get_height()
	var destination := Rect2(foot - Vector2(size.x * 0.5, size.y), size)
	if destination.end.x <= clip.x - 24.0 or destination.position.x >= clip.y + 24.0:
		return Rect2()
	var contact := Rect2(foot - Vector2(size.x * 0.68, 6.0), Vector2(size.x * 1.36, 19.0))
	painter.draw_clipped(canvas, painter.mist_texture(), contact, Color(0.033, 0.070, 0.087, 0.72), clip.x, clip.y)
	if add_landing and name != "grade" and name != "folhagem":
		var base: Texture2D = painter.landscape(ART + "pouso")
		if base != null:
			var landing := landing_bounds(foot, size.x * 1.25 + 27.0, minf(23.0, 0.18 * height + 5.0))
			painter.draw_clipped(canvas, base, landing, tint.darkened(0.14), clip.x, clip.y)
	painter.draw_clipped(canvas, texture, destination, tint, clip.x, clip.y)
	if name == "mausoleu":
		var wick := destination.position + size * MAUSOLEUM_LIGHT
		paint_candle(painter, canvas, wick, clip, 73.0, clock, seed)
	elif name == "jazigo":
		for socket: Vector2 in CANDLES:
			var wick := destination.position + size * socket
			paint_candle(painter, canvas, wick, clip, 28.0, clock, seed + socket.x)
			if wick.x - 2.0 > clip.x and wick.x + 2.0 < clip.y:
				var tip := wick + Vector2(sin(clock * 7.4 + socket.x), -3.7)
				canvas.draw_line(wick, tip, Color("f8d6a1"), 1.8, true)
	return destination

func paint_candle(painter, canvas: Node2D, point: Vector2, clip: Vector2, width: float, clock: float, seed: float) -> void:
	var pulse := 0.61 + 0.13 * sin(clock * 7.5 + seed * 3.7) + 0.11 * sin(clock * 10.3 + seed)
	var size := Vector2(width, width * 0.80)
	var halo := Rect2(point - size * 0.5, size)
	painter.draw_clipped(canvas, painter.mist_texture(), halo, Color(0.96, 0.65, 0.24, pulse * 0.46), clip.x, clip.y)

func paint_fireflies(canvas: Node2D, panorama: Rect2, clip: Vector2, length: float, distance: float, anchor: float, clock: float) -> void:
	for group in range(10):
		var x := anchor + (length * (0.054 + group * 0.103) - distance) * plane_speed(GARDEN_DEPTH)
		if x + 93.0 < clip.x or x - 93.0 > clip.y:
			continue
		for i in range(3):
			var phase := clock * (0.93 + i * 0.22) + group * 1.24 + 2.11 * i
			var center := Vector2(x + sin(phase * 0.87) * (29.0 + i * 12.0),
				ground_y(panorama, GARDEN_DEPTH) - 12.0 - 21.0 * (0.5 + sin(phase) * 0.5))
			var light := maxf(0.0, sin(phase * 1.71 + i))
			if light > 0.08 and center.x - 3.0 > clip.x and center.x + 3.0 < clip.y:
				canvas.draw_circle(center, 1.8 + light, Color(0.55, 0.80, 0.69, light * 0.18), true, -1.0, true)
				canvas.draw_circle(center, 0.86, Color(0.86, 0.96, 0.70, light * 0.87), true, -1.0, true)

func paint_steps(painter, canvas: Node2D, run, span: Dictionary, places: Array, bottom: float, color: Color) -> void:
	var texture: Texture2D = painter.landscape(ART + "mureta")
	if texture == null:
		return
	var distance := float(run.world_px) - float(span.start)
	var length := float(span.length)
	for site: Vector2 in places:
		var x := float(run.ANCHOR) + length * site.x - distance
		var size := texture.get_size() * (site.y / texture.get_height())
		if x + size.x * 0.5 <= float(span.left) or x - size.x * 0.5 >= float(span.right):
			continue
		var ground: Vector2 = painter.prop_contact(run, x, size.x * 0.5)
		if ground.y <= 0.01:
			continue
		var feet := Vector2(x, ground.x + bottom)
		var bounds := Rect2(feet - Vector2(size.x * 0.5, size.y), size)
		painter.draw_clipped(canvas, texture, bounds, Color(color, ground.y), float(span.left), float(span.right))

func paint_front(painter, canvas: Node2D, run, span: Dictionary) -> void:
	paint_steps(painter, canvas, run, span, FOREGROUND, FOREGROUND_BOTTOM, Color("686d96"))
