extends RefCounted

const SpriteMesh = preload("res://scripts/chapel_sprite_mesh.gd")
const Life = preload("res://scripts/ossuary_life.gd")

const ART := "ossuario-depth/"
const PANORAMA_TRAVEL := 1060.0
const TERRACE_START := 0.751
const BLEND_END := 0.817
const PAVING_PERIOD := 4480.0
const PAVING_ROWS := 32
const MIDDLE_FLOOR := 0.882
const STEP_HEIGHT := 25.0
const STEP_OVERLAP := 11.0
const STEP_SEAT := 0.26
const RAT_PASS := Vector2(0.192, 0.631)
const RAT_PAUSE := Vector2(0.44, 0.54)
const RAT_TRACK := Vector2(0.063, 0.925)
const RAT_FLOOR := 0.868
const CANDLE_WICKS := [Vector2(0.352, 0.011), Vector2(0.488, 0.205), Vector2(0.618, 0.114)]
const BRAZIER_COALS := Vector2(0.494, 0.166)

# Mount points in the painted pillars. The flame, chain and bracket travel with the wall.
const WALL_LAMPS := [
	Vector3(0.250, 0.383, 58.0),
	Vector3(0.401, 0.417, 67.0),
	Vector3(0.564, 0.403, 61.0),
	Vector3(0.725, 0.402, 65.0),
]
const WALL_NICHE := Vector2(0.354, 0.782)
const WALL_CASES := [
	{"mount": Vector2(0.150, 0.781), "art": "arquivo", "height": 57.0},
	{"mount": WALL_NICHE, "art": "nichos", "height": 63.0},
	{"mount": Vector2(0.502, 0.787), "art": "estante", "height": 72.0},
	{"mount": Vector2(0.597, 0.784), "art": "arquivo", "height": 62.0},
	{"mount": Vector2(0.797, 0.791), "art": "sarcofago", "height": 41.0},
	{"mount": Vector2(0.944, 0.785), "art": "estante", "height": 69.0},
]
const MIDDLE := [
	{"at": 0.028, "art": "arquivo", "height": 62.0},
	{"at": 0.087, "art": "braseiro", "height": 82.0},
	{"at": 0.150, "art": "estante", "height": 90.0},
	{"at": 0.218, "art": "sarcofago", "height": 60.0},
	{"at": 0.282, "art": "nichos", "height": 78.0},
	{"at": 0.350, "art": "velas", "height": 61.0},
	{"at": 0.406, "art": "arquivo", "height": 65.0},
	{"at": 0.467, "art": "estante", "height": 83.0},
	{"at": 0.528, "art": "sarcofago", "height": 61.0},
	{"at": 0.586, "art": "braseiro", "height": 86.0},
	{"at": 0.652, "art": "arquivo", "height": 67.0},
	{"at": 0.712, "art": "estante", "height": 92.0},
	{"at": 0.774, "art": "sarcofago", "height": 65.0},
	{"at": 0.839, "art": "nichos", "height": 84.0},
	{"at": 0.902, "art": "velas", "height": 63.0},
	{"at": 0.962, "art": "arquivo", "height": 62.0},
]
const STEPS := [
	{"at": 0.057, "art": "ossos", "width": 175.0, "height": 32.0, "offset": -12.0},
	{"at": 0.111, "art": "arquivo", "width": 169.0, "height": 34.0, "offset": -11.0},
	{"at": 0.167, "art": "ossos", "width": 126.0, "height": 25.0, "offset": 9.0},
	{"at": 0.232, "art": "velas", "width": 118.0, "height": 40.0, "offset": 7.0},
	{"at": 0.308, "art": "ossos", "width": 186.0, "height": 35.0, "offset": 12.0},
	{"at": 0.409, "art": "ossos", "width": 128.0, "height": 29.0, "offset": 8.0},
	{"at": 0.527, "art": "velas", "width": 113.0, "height": 41.0, "offset": 8.0},
	{"at": 0.597, "art": "ossos", "width": 147.0, "height": 29.0, "offset": -15.0},
	{"at": 0.662, "art": "arquivo", "width": 156.0, "height": 35.0, "offset": -6.0},
	{"at": 0.739, "art": "ossos", "width": 184.0, "height": 35.0, "offset": 7.0},
	{"at": 0.870, "art": "ossos", "width": 158.0, "height": 28.0, "offset": 9.0},
	{"at": 0.963, "art": "velas", "width": 109.0, "height": 40.0, "offset": -10.0},
]

var paving: CanvasTexture
var paving_indices := PackedInt32Array()
var life := Life.new()

func _init() -> void:
	for row in range(PAVING_ROWS):
		var a := row * 2
		paving_indices.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))

static func ground_y(panorama: Rect2, depth: float) -> float:
	return panorama.position.y + panorama.size.y * depth

static func paving_alpha(depth: float) -> float:
	return smoothstep(TERRACE_START, BLEND_END, depth)

static func plane_speed(depth: float) -> float:
	var relative := clampf(inverse_lerp(TERRACE_START, 1.0, depth), 0.0, 1.0)
	return lerpf(0.105, 0.52, relative)

static func floor_u(x: float, anchor: float, travelled: float, depth: float) -> float:
	return ((x - anchor) / plane_speed(depth) + travelled) / PAVING_PERIOD

static func step_bounds(x: float, floor_y: float, width: float) -> Rect2:
	return Rect2(x - width * 0.5, floor_y + STEP_OVERLAP - STEP_HEIGHT, width, STEP_HEIGHT)

static func distance_with_pause(phase: float, pause: Vector2) -> float:
	var duration := pause.y - pause.x
	return (phase - clampf(phase - pause.x, 0.0, duration)) / (1.0 - duration)

static func rat_distance(phase: float) -> float:
	return distance_with_pause(phase, RAT_PAUSE)

static func rat_pose(phase: float, clock: float) -> int:
	if phase >= RAT_PAUSE.x and phase < RAT_PAUSE.y:
		return 3
	return posmod(floori(clock * 8.2), 3)

static func rat_x(panorama: Rect2, section: float, length: float) -> float:
	return walk_x(panorama, section, length, RAT_FLOOR, RAT_PASS, RAT_TRACK, RAT_PAUSE)

static func walk_x(panorama: Rect2, section: float, length: float, depth: float,
		interval: Vector2, track: Vector2, pause: Vector2) -> float:
	var started := section - interval.x
	var duration := interval.y - interval.x
	var motion_speed := plane_speed(depth) * length
	var from := panorama.position.x + PANORAMA_TRAVEL * started + panorama.size.x * track.x
	var route := panorama.size.x * (track.y - track.x) + (motion_speed - PANORAMA_TRAVEL) * duration
	return from + distance_with_pause(started / duration, pause) * route - started * motion_speed

static func book_depth(panorama: Rect2, floor_y: float) -> float:
	return minf(0.924, (floor_y - 10.0 - panorama.position.y) / panorama.size.y)

func paint(painter, canvas: Node2D, run, panorama: Rect2, span: Dictionary, clock: float) -> void:
	var clip := Vector2(span.left, span.right)
	var travelled := float(run.world_px) - float(span.start)
	var length := float(span.length)
	var section := travelled / length
	var anchor := float(run.ANCHOR)
	var floor_y: float = run.FLOOR
	paint_paving(painter, canvas, panorama, clip, anchor, travelled)
	life.paint_shadow(painter, canvas, panorama, clip, section, clock)
	paint_wall_fixtures(painter, canvas, panorama, clip, clock)
	painter.paint_mist(canvas, run, clock, Color(0.48, 0.36, 0.44, 0.12), floor_y - 121.0, clip.x, clip.y, 0.11, 1.27)
	var mummy_phase := inverse_lerp(Life.MUMMY_PASS.x, Life.MUMMY_PASS.y, section)
	if mummy_phase > 0.0 and mummy_phase < 1.0:
		var x := walk_x(panorama, section, length, Life.MUMMY_FLOOR, Life.MUMMY_PASS, Life.MUMMY_TRACK, Life.MUMMY_PAUSE)
		life.paint_mummy(painter, canvas, Vector2(x, ground_y(panorama, Life.MUMMY_FLOOR)), clip, mummy_phase, clock)
	paint_rat(painter, canvas, panorama, clip, section, length, clock)
	paint_middle(painter, canvas, panorama, clip, anchor, travelled, length, clock)
	painter.paint_mist(canvas, run, clock, Color(0.45, 0.31, 0.33, 0.09), floor_y - 41.0, clip.x, clip.y, 0.21)
	paint_lectern(painter, canvas, panorama, clip, anchor, travelled - Life.BOOK_SITE * length, floor_y, clock)
	paint_steps(painter, canvas, run, clip, travelled, length, clock)

func paint_paving(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, anchor: float, travelled: float) -> void:
	if paving == null:
		var picture: Texture2D = painter.landscape("ossuario-piso")
		if picture == null:
			return
		paving = CanvasTexture.new()
		paving.diffuse_texture = picture
		paving.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		paving.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	var vertices := PackedVector2Array()
	var samples := PackedVector2Array()
	var colors := PackedColorArray()
	for row in range(PAVING_ROWS + 1):
		var amount := float(row) / PAVING_ROWS
		var depth := lerpf(TERRACE_START, 1.0, amount)
		var y := ground_y(panorama, depth)
		var v := lerpf(0.16, 1.0, amount)
		var albedo := Color(0.94, 0.88, 0.90, paving_alpha(depth))
		vertices.append(Vector2(clip.x, y))
		vertices.append(Vector2(clip.y, y))
		samples.append(Vector2(floor_u(clip.x, anchor, travelled, depth), v))
		samples.append(Vector2(floor_u(clip.y, anchor, travelled, depth), v))
		colors.append(albedo)
		colors.append(albedo)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), paving_indices, vertices, colors,
		samples, PackedInt32Array(), PackedFloat32Array(), paving.get_rid())

func paint_wall_fixtures(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, clock: float) -> void:
	for index in range(WALL_LAMPS.size()):
		var attachment: Vector3 = WALL_LAMPS[index]
		var pivot := panorama.position + panorama.size * Vector2(attachment.x, attachment.y)
		if pivot.x < clip.x - 90.0 or pivot.x > clip.y + 90.0:
			continue
		if pivot.x > clip.x + 6.0 and pivot.x < clip.y - 6.0:
			canvas.draw_line(pivot + Vector2(-3.0, -3.0), pivot + Vector2(3.0, 1.0), Color("49302a"), 3.8, true)
			canvas.draw_circle(pivot + Vector2(-3.0, -3.0), 2.3, Color("795340"), true, -1.0, true)
		paint_lantern(painter, canvas, pivot, attachment.z, clip, 0.89, clock, float(index) * 1.6)
	for item: Dictionary in WALL_CASES:
		var mount: Vector2 = item.mount
		var center := panorama.position + panorama.size * mount
		paint_prop(painter, canvas, str(item.art), center, float(item.height), Color("aa959c"), clip, clock, 0.0)

func paint_middle(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, anchor: float,
		travelled: float, length: float, clock: float) -> void:
	var y := ground_y(panorama, MIDDLE_FLOOR)
	var speed := plane_speed(MIDDLE_FLOOR)
	for index in range(MIDDLE.size()):
		var item: Dictionary = MIDDLE[index]
		var x := anchor + (float(item.at) * length - travelled) * speed
		paint_prop(painter, canvas, str(item.art), Vector2(x, y), float(item.height), Color("b8a19c"), clip, clock, float(index))

func paint_lectern(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, anchor: float,
		travelled_from_site: float, floor_y: float, clock: float) -> void:
	var depth := book_depth(panorama, floor_y)
	var foot := Vector2(anchor - travelled_from_site * plane_speed(depth), ground_y(panorama, depth))
	var stand := paint_prop(painter, canvas, "atril", foot, 112.0, Color("c1abae"), clip, clock, 0.0)
	if stand.has_area():
		var rest := stand.position + stand.size * Life.BOOK_REST
		life.paint_book(painter, canvas, rest, clip, stand.size.x * 0.75, travelled_from_site, clock)

func paint_steps(painter, canvas: Node2D, run, clip: Vector2, travelled: float, length: float, clock: float) -> void:
	var anchor := float(run.ANCHOR)
	var foundation: Texture2D = painter.landscape(ART + "degrau")
	if foundation == null:
		return
	for index in range(STEPS.size()):
		var item: Dictionary = STEPS[index]
		var width := float(item.width)
		var x := anchor + float(item.at) * length - travelled
		if x + width * 0.5 <= clip.x or x - width * 0.5 >= clip.y:
			continue
		var contact: Vector2 = painter.prop_contact(run, x, width * 0.5)
		if contact.y <= 0.01:
			continue
		var step := step_bounds(x, contact.x, width)
		painter.draw_clipped(canvas, foundation, step, Color(Color("99847d"), contact.y), clip.x, clip.y)
		var foot := Vector2(x + float(item.offset), step.position.y + step.size.y * STEP_SEAT + 2.0)
		paint_prop(painter, canvas, str(item.art), foot,
			float(item.height), Color(Color("c6b4aa"), contact.y), clip, clock, float(index) * 1.87)

func paint_prop(painter, canvas: Node2D, key: String, foot: Vector2, height: float,
		tint: Color, clip: Vector2, clock: float, seed: float) -> Rect2:
	var texture: Texture2D = painter.landscape(ART + key)
	if texture == null:
		return Rect2()
	var size := texture.get_size() * height / texture.get_height()
	var bounds := Rect2(foot - Vector2(size.x * 0.5, height), size)
	if bounds.end.x <= clip.x or bounds.position.x >= clip.y:
		return Rect2()
	if key == "velas" or key == "braseiro":
		var glow := Rect2(foot - Vector2(size.x * 0.86, 23.0), Vector2(size.x * 1.72, 34.0))
		var bounce := 0.21 + 0.04 * sin(clock * 6.2 + seed * 1.43)
		painter.draw_clipped(canvas, painter.mist_texture(), glow, Color(0.96, 0.49, 0.25, tint.a * bounce), clip.x, clip.y)
	var shadow := Rect2(bounds.position.x - 6.0, foot.y - 3.0, size.x + 12.0, 10.0)
	painter.draw_clipped(canvas, painter.mist_texture(), shadow, Color(0.075, 0.040, 0.049, tint.a * 0.87), clip.x, clip.y)
	painter.draw_clipped(canvas, texture, bounds, tint, clip.x, clip.y)
	paint_fixture(painter, canvas, key, bounds, clip, tint.a, clock, seed)
	return bounds

func paint_fixture(painter, canvas: Node2D, key: String, bounds: Rect2, clip: Vector2, opacity: float, clock: float, seed: float) -> void:
	match key:
		"velas":
			for i in range(CANDLE_WICKS.size()):
				var wick: Vector2 = bounds.position + bounds.size * CANDLE_WICKS[i]
				paint_fire(painter, canvas, wick, bounds.size.y * 0.075, clip, opacity, clock, seed * 2.14 + i * 1.65)
		"braseiro":
			var coals := bounds.position + bounds.size * BRAZIER_COALS
			var flame := bounds.size.y * 0.148
			paint_fire(painter, canvas, coals, flame, clip, opacity, clock, seed * 2.37)
			paint_fire(painter, canvas, coals + Vector2(flame * 0.67, 0.0), flame * 0.70, clip, opacity, clock, seed * 2.37 + 1.21)
			for i in range(6):
				var age := fposmod(clock * (0.41 + 0.034 * i) + i * 0.191 + seed * 0.17, 1.0)
				var spark := coals + Vector2(sin(i * 1.8 + age * 4.0) * age * 26.0, -4.0 - age * 55.0)
				if spark.x > clip.x + 2.0 and spark.x < clip.y - 2.0:
					canvas.draw_circle(spark, 0.9 + 0.22 * float(i % 3), Color(1.0, 0.67, 0.23, sin(age * PI) * opacity * 0.61), true, -1.0, true)

func paint_lantern(painter, canvas: Node2D, pivot: Vector2, height: float, clip: Vector2, opacity: float, clock: float, seed: float) -> void:
	var texture: Texture2D = painter.landscape(ART + "lampiao")
	if texture == null:
		return
	var size := texture.get_size() * (height / texture.get_height())
	var rotation := 0.103 * sin(clock * 1.67 + seed) + 0.029 * sin(clock * 2.08 + seed * 0.77)
	var pose := Transform2D(rotation, pivot)
	var mesh := SpriteMesh.new()
	mesh.add_sprite(Rect2(Vector2(-size.x * 0.5, -2.0), size), pose, Rect2(0, 0, 1, 1), clip, INF)
	mesh.draw(canvas, texture, Color(0.93, 0.79, 0.59, opacity))
	var light := pose * Vector2(0.0, height * 0.79)
	var flicker := 0.76 + 0.12 * sin(clock * 6.78 + seed) + 0.09 * sin(clock * 11.9)
	var halo := Rect2(light - Vector2(height * 0.91, height * 0.60), Vector2(height * 1.82, height * 1.20))
	painter.draw_clipped(canvas, painter.mist_texture(), halo, Color(1.0, 0.56, 0.24, opacity * flicker * 0.32), clip.x, clip.y)

func paint_fire(painter, canvas: Node2D, wick: Vector2, height: float, clip: Vector2, opacity: float, clock: float, seed: float) -> void:
	var pulse := 1.0 + 0.14 * sin(clock * 7.1 + seed) + 0.09 * sin(clock * 10.3 - seed)
	var size := Vector2(height * 8.6, height * 6.3) * pulse
	var glow := Rect2(wick - Vector2(size.x * 0.50, size.y * 0.56), size)
	painter.draw_clipped(canvas, painter.mist_texture(), glow, Color(1.0, 0.53, 0.17, opacity * pulse * 0.31), clip.x, clip.y)
	var spread := height * 0.31
	if wick.x - spread < clip.x or wick.x + spread > clip.y:
		return
	var tip := wick + Vector2(spread * 1.13 * sin(clock * 5.5 + seed), -height * pulse)
	canvas.draw_colored_polygon(PackedVector2Array([
		wick + Vector2(-spread, -height * 0.23), tip.lerp(wick, 0.45) + Vector2(-spread * 0.51, 0.0), tip,
		tip.lerp(wick, 0.63) + Vector2(spread, 0.0), wick + Vector2(spread * 0.61, -height * 0.12), wick,
	]), Color(1.0, 0.60, 0.20, opacity * 0.91))
	canvas.draw_colored_polygon(PackedVector2Array([
		wick + Vector2(-spread * 0.54, -height * 0.18), tip.lerp(wick, 0.37),
		wick + Vector2(spread * 0.45, -height * 0.13), wick,
	]), Color(1.0, 0.88, 0.54, opacity * 0.95))

func paint_rat(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, section: float, length: float, clock: float) -> void:
	var phase := inverse_lerp(RAT_PASS.x, RAT_PASS.y, section)
	if phase <= 0.0 or phase >= 1.0:
		return
	var sprite: Texture2D = painter.landscape(ART + "rato")
	if sprite == null:
		return
	var x := rat_x(panorama, section, length)
	if x < clip.x - 61.0 or x > clip.y + 61.0:
		return
	var ground := Vector2(x, ground_y(panorama, RAT_FLOOR))
	var frame := rat_pose(phase, clock)
	var pause := frame == 3
	var wiggle := sin(clock * 6.0) * 0.035 if pause else sin(clock * 9.2) * 0.016
	var size := Vector2(99.0, minf(48.0, sprite.get_height() * 396.0 / sprite.get_width()))
	var shadow := Rect2(ground - Vector2(46.0, 4.0), Vector2(92.0, 16.0))
	painter.draw_clipped(canvas, painter.mist_texture(), shadow, Color(0.089, 0.055, 0.074, 0.72), clip.x, clip.y)
	var pose := Transform2D(wiggle, ground)
	var mesh := SpriteMesh.new()
	mesh.add_sprite(Rect2(Vector2(-size.x * 0.5, -size.y + 3.0), size), pose, Rect2(frame * 0.25, 0, 0.25, 1), clip, ground.y + 4.0)
	mesh.draw(canvas, sprite, Color(0.95, 0.85, 0.77, 0.98))
	if not pause:
		for i in range(4):
			var age := fposmod(clock * 2.97 + i * 0.223, 1.0)
			var puff := ground - Vector2(28.0 + age * (21.0 + i * 3.0), age * (6.0 + i * 1.5))
			var radius := 1.2 + 1.7 * age
			if puff.x - radius > clip.x and puff.x + radius < clip.y:
				canvas.draw_circle(puff, radius, Color(0.77, 0.62, 0.53, (1.0 - age) * 0.38), true, -1.0, true)
