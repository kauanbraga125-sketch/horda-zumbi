extends RefCounted

const SpriteMesh = preload("res://scripts/chapel_sprite_mesh.gd")
const ART := "colina-depth/"
const MOON := Vector2(0.679, 0.155)
const MOON_SKY_ROWS := [0.0, 0.026, 0.058, 0.254, 0.299, 0.341, 0.378]
const MOON_CORRECTION_WIDTH := 0.181
const MOON_INNER := 0.041
const PILGRIMS := 5
const PILGRIM_STAGGER := 0.033
const PROCESSION := Vector2(0.124, 0.743)
const WALK_X := Vector2(0.019, 1.071)
const PATH := [
	Vector2(0.0, 0.884), Vector2(0.22, 0.871), Vector2(0.42, 0.854),
	Vector2(0.57, 0.868), Vector2(0.74, 0.839), Vector2(1.0, 0.793),
]
const LANTERNS := [Vector2(0.853, 0.407), Vector2(0.669, 0.589), Vector2(0.839, 0.394), Vector2(0.694, 0.452)]
const PERCHES := [
	Vector3(0.092, 0.169, 0.121), Vector3(0.178, 0.230, 0.192),
	Vector3(0.461, 0.351, 0.403), Vector3(0.786, 0.539, 0.693),
]

static func pilgrim_phase(section: float, rank: int) -> float:
	var offset := rank * PILGRIM_STAGGER
	return inverse_lerp(PROCESSION.x + offset, PROCESSION.y + offset, section)

static func pilgrim_track(phase: float) -> Vector2:
	var t := clampf(phase, 0.0, 1.0)
	var depth := float(PATH[-1].y)
	for index in range(PATH.size() - 1):
		var a: Vector2 = PATH[index]
		var b: Vector2 = PATH[index + 1]
		if t <= b.x:
			depth = lerpf(a.y, b.y, smoothstep(a.x, b.x, t))
			break
	return Vector2(lerpf(WALK_X.x, WALK_X.y, t), depth)

static func pilgrim_frame(clock: float, rank: int) -> int:
	return posmod(floori(clock * (4.6 + 0.19 * rank) + rank * 1.19), 4)

static func flight_y(panorama: Rect2, perch_y: float, phase: float) -> float:
	var p := clampf(phase, 0.0, 1.0)
	return lerpf(perch_y, panorama.position.y - 49.0, pow(p, 0.89)) - sin(p * PI) * 38.0

static func sky_sample(u: float, v: float, stretch: float) -> float:
	var distance := absf(u - MOON.x)
	if distance >= MOON_CORRECTION_WIDTH:
		return u
	var inner := MOON_INNER / stretch
	var corrected := distance * stretch
	if distance > inner:
		corrected = lerpf(MOON_INNER, MOON_CORRECTION_WIDTH,
			inverse_lerp(inner, MOON_CORRECTION_WIDTH, distance))
	var blend := smoothstep(0.0, 0.058, v) * (1.0 - smoothstep(0.254, float(MOON_SKY_ROWS[-1]), v))
	return lerpf(u, MOON.x + signf(u - MOON.x) * corrected, blend)

func paint_backdrop(canvas: Node2D, texture: Texture2D, panorama: Rect2, clip: Vector2) -> void:
	var left := clampf((clip.x - panorama.position.x) / panorama.size.x, 0.0, 1.0)
	var right := clampf((clip.y - panorama.position.x) / panorama.size.x, 0.0, 1.0)
	if right <= left:
		return
	var pixels := texture.get_size()
	var body_top := float(MOON_SKY_ROWS[-1])
	var body := Rect2(left, body_top, right - left, 1.0 - body_top)
	var destination := Rect2(panorama.position + body.position * panorama.size, body.size * panorama.size)
	canvas.draw_texture_rect_region(texture, destination, Rect2(body.position * pixels, body.size * pixels))
	# Keep the moon round when the camera needs wider horizontal overscan.
	var stretch := maxf(1.0, panorama.size.aspect() / pixels.aspect())
	var inner := MOON_INNER / stretch
	var columns := PackedFloat32Array([left])
	for u: float in [MOON.x - MOON_CORRECTION_WIDTH, MOON.x - inner, MOON.x + inner, MOON.x + MOON_CORRECTION_WIDTH]:
		if u > left and u < right:
			columns.append(u)
	columns.append(right)
	var vertices := PackedVector2Array()
	var samples := PackedVector2Array()
	var indices := PackedInt32Array()
	for row in range(MOON_SKY_ROWS.size()):
		var v := float(MOON_SKY_ROWS[row])
		for column in range(columns.size()):
			var u := columns[column]
			vertices.append(panorama.position + panorama.size * Vector2(u, v))
			samples.append(Vector2(sky_sample(u, v, stretch), v))
			if row + 1 < MOON_SKY_ROWS.size() and column + 1 < columns.size():
				var a := row * columns.size() + column
				var b := a + columns.size()
				indices.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	var colors := PackedColorArray()
	colors.resize(vertices.size())
	colors.fill(Color.WHITE)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, vertices, colors,
		samples, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())

func paint_sky(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, clock: float) -> void:
	var moon := panorama.position + panorama.size * MOON
	var circle := Rect2(moon - Vector2(112.0, 101.0), Vector2(224.0, 202.0))
	var glow := 0.106 + sin(clock * 0.33) * 0.022
	painter.draw_clipped(canvas, painter.mist_texture(), circle, Color(0.75, 0.81, 1.0, glow), clip.x, clip.y)
	for i in range(3):
		var phase := fposmod(clock * (0.024 + i * 0.005) + i * 0.35, 1.0)
		var x := moon.x - 460.0 + 915.0 * phase
		var y := moon.y + 26.0 + i * 27.0 + sin(clock * 0.36 + i) * 11.0
		var size := Vector2(284.0 + 88.0 * i, 25.0 + i * 14.0)
		var veil := Rect2(Vector2(x, y) - size * 0.5, size)
		painter.draw_clipped(canvas, painter.mist_texture(), veil, Color(0.57, 0.63, 0.84, sin(phase * PI) * 0.118), clip.x, clip.y)

func paint_procession(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, section: float, clock: float) -> void:
	var texture: Texture2D = painter.landscape(ART + "peregrino")
	if texture == null:
		return
	for rank in range(PILGRIMS):
		var phase := pilgrim_phase(section, rank)
		if phase <= 0.0 or phase >= 1.0:
			continue
		var foot := panorama.position + panorama.size * pilgrim_track(phase)
		if foot.x + 70.0 < clip.x or foot.x - 70.0 > clip.y:
			continue
		var frame := pilgrim_frame(clock, rank)
		var sway := sin(clock * 3.2 + rank * 1.9)
		var hat := (87.0 - 3.1 * rank) * lerpf(1.0, 0.80, phase)
		var size := Vector2(texture.get_width() * 0.25 / texture.get_height(), 1.0) * hat
		var pose := Transform2D(sway * 0.039, foot)
		var bounds := Rect2(Vector2(-size.x * 0.5, -size.y + 2.0), size)
		var socket: Vector2 = LANTERNS[frame]
		var light := pose * (bounds.position + bounds.size * socket)
		var alpha := smoothstep(0.0, 0.064, phase) * (1.0 - smoothstep(0.93, 1.0, phase))
		var contour := Rect2(foot - Vector2(size.x * 0.43, 3.0), Vector2(size.x * 0.86, 13.0))
		painter.draw_clipped(canvas, painter.mist_texture(), contour, Color(0.095, 0.105, 0.14, 0.49 * alpha), clip.x, clip.y)
		var glow := Rect2(light - Vector2(44.0, 31.0), Vector2(88.0, 62.0))
		var flicker := 0.61 + 0.16 * sin(clock * 9.1 + rank * 2.0) + 0.11 * sway
		painter.draw_clipped(canvas, painter.mist_texture(), glow, Color(0.98, 0.67, 0.37, alpha * flicker * 0.79), clip.x, clip.y)
		paint_cel(canvas, texture, pose, bounds, frame, clip, foot.y + 3.0, Color(0.88, 0.96, 1.0, 0.92 * alpha))

func paint_ravens(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, section: float, clock: float) -> void:
	var texture: Texture2D = painter.landscape(ART + "corvo")
	if texture == null:
		return
	for index in range(PERCHES.size()):
		var perch: Vector3 = PERCHES[index]
		var phase := (section - perch.z) / 0.214
		if phase >= 1.0:
			continue
		var p := maxf(0.0, phase)
		var point := panorama.position + panorama.size * Vector2(perch.x, perch.y)
		var direction := 1.0 if index != 3 else -1.0
		var x := point.x + direction * panorama.size.x * (0.19 * p + 0.034 * sin(p * PI))
		if x + 38.0 < clip.x or x - 38.0 > clip.y:
			continue
		var y := flight_y(panorama, point.y, p)
		var gliding := p > 0.36 and sin(clock * 2.6 + index) > 0.59
		var frame := 0
		if phase >= 0.0:
			frame = 3 if gliding else 1 + posmod(floori(clock * 9.9 + index * 1.8), 2)
		var size := Vector2(50.0, 39.0) * (1.0 - 0.39 * p)
		var tilt := -0.24 * sin(p * PI)
		var pose := Transform2D(tilt, Vector2(direction, 1.0), 0.0, Vector2(x, y))
		var bounds := Rect2(Vector2(-size.x * 0.5, -size.y + 2.0), size)
		paint_cel(canvas, texture, pose, bounds, frame, clip, INF, Color(0.83, 0.89, 1.0, 0.92))

func paint_cel(canvas: Node2D, texture: Texture2D, pose: Transform2D, bounds: Rect2, frame: int, clip: Vector2,
		floor_y: float, tint: Color) -> void:
	var mesh := SpriteMesh.new()
	mesh.add_sprite(bounds, pose, Rect2(0.25 * frame, 0.0, 0.25, 1.0), clip, floor_y)
	mesh.draw(canvas, texture, tint)
