extends RefCounted

const WATER_TOP := 0.765
const COLUMNS := 24
const ROWS := 25
const DRIPS := [
	Vector3(0.14, 0.50, 0.813), Vector3(0.31, 0.38, 0.834), Vector3(0.49, 0.49, 0.854),
	Vector3(0.64, 0.35, 0.809), Vector3(0.77, 0.53, 0.872), Vector3(0.89, 0.40, 0.837),
]
var triangles := PackedInt32Array()

func _init() -> void:
	for row in range(ROWS):
		for column in range(COLUMNS):
			var a := row * (COLUMNS + 1) + column
			var b := a + COLUMNS + 1
			triangles.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))

static func wave(uv: Vector2, clock: float) -> Vector2:
	var depth := smoothstep(WATER_TOP, 0.856, uv.y)
	var phase := uv.y * 143.0 + clock * 1.85
	var horizontal := sin(phase + uv.x * 19.0) * 0.0031 + sin(phase * 0.57 - uv.x * 37.0 - clock * 0.69) * 0.00165
	var vertical := sin(uv.x * 29.0 + uv.y * 110.0 + clock * 1.27) * 0.0011
	return Vector2(clampf(uv.x + horizontal * depth, 0.0, 1.0), clampf(uv.y + vertical * depth, WATER_TOP, 1.0))

func paint_panorama(scene, canvas: Node2D, picture: Texture2D, panorama: Rect2, clip: Vector2, clock: float) -> void:
	var top := panorama.position.y + panorama.size.y * WATER_TOP
	scene.clip_texture(canvas, picture, panorama, clip.x, clip.y, top)
	var left := maxf(clip.x, panorama.position.x)
	var right := minf(clip.y, panorama.end.x)
	if right <= left:
		return
	var vertices := PackedVector2Array()
	var samples := PackedVector2Array()
	var colors := PackedColorArray()
	for row in range(ROWS + 1):
		var y := lerpf(top, panorama.end.y, float(row) / ROWS)
		var v := (y - panorama.position.y) / panorama.size.y
		var depth := smoothstep(WATER_TOP, 0.85, v)
		for column in range(COLUMNS + 1):
			var x := lerpf(left, right, float(column) / COLUMNS)
			var u := (x - panorama.position.x) / panorama.size.x
			var light := 1.0 + depth * sin(v * 149.0 + u * 19.0 + clock * 1.84) * 0.026
			vertices.append(Vector2(x, y))
			samples.append(wave(Vector2(u, v), clock))
			colors.append(Color(light, light, light, 1.0))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, vertices, colors,
		samples, PackedInt32Array(), PackedFloat32Array(), picture.get_rid())

func paint_drips(canvas: Node2D, panorama: Rect2, clip: Vector2, clock: float) -> void:
	for i in range(DRIPS.size()):
		var site: Vector3 = DRIPS[i]
		var x := panorama.position.x + panorama.size.x * site.x
		if x < clip.x - 60.0 or x > clip.y + 60.0:
			continue
		var phase := fposmod(clock * (0.33 + 0.031 * i) + 0.34 * i, 1.0)
		var start := panorama.position.y + panorama.size.y * site.y
		var end := panorama.position.y + panorama.size.y * site.z
		if phase < 0.54:
			var fall := phase / 0.54
			var y := lerpf(start, end, fall * fall)
			var alpha := smoothstep(0.06, 0.40, fall) * 0.43
			line_clipped(canvas, Vector2(x, y - 4.0 - 8.0 * fall), Vector2(x, y),
				clip, Color(0.45, 0.81, 0.91, alpha), 1.3)
		else:
			var age := (phase - 0.54) / 0.46
			for band in range(2):
				var reach := 6.0 + age * 35.0 - band * 7.0
				if reach > 3.0:
					ring(canvas, Vector2(x, end), Vector2(reach, 1.1 + age * 6.0),
						clip, Color(0.42, 0.78, 0.85, (1.0 - age) * (0.54 - band * 0.17)), 1.1)

func ring(canvas: Node2D, center: Vector2, size: Vector2, clip: Vector2, color: Color, width: float) -> void:
	if color.a <= 0.01 or center.x + size.x <= clip.x or center.x - size.x >= clip.y:
		return
	var points := PackedVector2Array()
	for index in range(21):
		var angle := float(index) * TAU / 20.0
		points.append(center + Vector2(cos(angle), sin(angle)) * size)
	if center.x - size.x >= clip.x and center.x + size.x <= clip.y:
		canvas.draw_polyline(points, color, width, true)
		return
	for index in range(points.size() - 1):
		line_clipped(canvas, points[index], points[index + 1], clip, color, width)

func line_clipped(canvas: Node2D, a: Vector2, b: Vector2, clip: Vector2, color: Color, width: float) -> void:
	if maxf(a.x, b.x) <= clip.x or minf(a.x, b.x) >= clip.y:
		return
	var dx := b.x - a.x
	if absf(dx) < 0.001:
		canvas.draw_line(a, b, color, width, true)
		return
	var t0 := (clip.x - a.x) / dx
	var t1 := (clip.y - a.x) / dx
	canvas.draw_line(a.lerp(b, maxf(0.0, minf(t0, t1))), a.lerp(b, minf(1.0, maxf(t0, t1))), color, width, true)

func wake(canvas: Node2D, center: Vector2, direction: float, clip: Vector2, clock: float, alpha: float) -> void:
	for i in range(3):
		var age := fposmod(clock * 1.23 + float(i) / 3.0, 1.0)
		var drift := center - Vector2(direction * (8.0 + age * 61.0), 0.0)
		ring(canvas, drift, Vector2(13.0 + age * 32.0, 1.7 + age * 5.9), clip,
			Color(0.49, 0.87, 0.92, sin(age * PI) * alpha * 0.51), 1.45)
