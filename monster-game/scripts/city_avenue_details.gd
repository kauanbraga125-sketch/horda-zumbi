extends RefCounted

const ART := "historia/avenida-travada/"
const SIGNAL_GAP := 1135.0
const SIGNAL_LENSES := [Vector2(0.50, 0.179), Vector2(0.50, 0.305), Vector2(0.50, 0.431)]
const SIGNAL_COLORS := [Color("ff6146"), Color("ffca64"), Color("78ffd0")]

var water: Texture2D
var fin: Texture2D
var wake: Texture2D
var crate: Texture2D
var shaft: Texture2D
var lid: Texture2D
var steam: Texture2D
var signal_post: Texture2D

func load_art(art) -> bool:
	if water == null:
		water = art.landscape(ART + "agua-dos-trilhos")
	if fin == null:
		fin = art.landscape(ART + "barbatana-molhada")
	if wake == null:
		wake = art.landscape(ART + "esteira-de-espuma")
	if crate == null:
		crate = art.landscape(ART + "caixote-encharcado")
	if shaft == null:
		shaft = art.landscape(ART + "aro-da-galeria")
	if lid == null:
		lid = art.landscape(ART + "tampa-da-galeria")
	if steam == null:
		steam = art.landscape(ART + "fumaca-da-galeria")
	if signal_post == null:
		signal_post = art.landscape(ART + "semaforo-da-estacao")
	return (water != null and fin != null and wake != null and crate != null and shaft != null
		and lid != null and steam != null and signal_post != null)

func paint_flood(art, canvas: Node2D, clip: Rect2, center: Vector2, age: float, time: float) -> void:
	if not clip.grow(225.0).has_point(center):
		return
	art.draw_clipped(canvas, water, Rect2(center - Vector2(207.0, 20.0), Vector2(414.0, 45.0)),
		Color("acbfd0"), clip.position.x, clip.end.x)
	for i in 5:
		var flow := fposmod(time * 0.42 + float(i) * 0.223, 1.0)
		var point := center + Vector2((flow - 0.5) * 320.0, -14.0 + i * 7.3)
		var gleam := pow(sin(PI * flow), 2.0)
		glow(art, canvas, clip, point, Vector2(70.0 + i * 12.0, 3.5),
			Color(0.54, 0.73, 0.87, gleam * 0.35))
		if i % 2 == 0:
			var ring := fposmod(time * 1.17 + float(i) * 0.37, 1.0)
			paint_ring(canvas, point, Vector2(7.0 + ring * 19.0, 1.0 + ring * 3.2),
				Color(0.63, 0.77, 0.84, (1.0 - ring) * gleam * 0.34))

	var swim := smoothstep(-1.06, 2.68, age)
	var rise := smoothstep(-0.97, -0.24, age) * (1.0 - smoothstep(1.87, 2.67, age))
	var waterline := center + Vector2(135.0 - swim * 288.0, 3.0 + sin(time * 3.8) * 1.6)
	if rise > 0.005:
		var surface := Rect2(clip.position, Vector2(clip.size.x, waterline.y - clip.position.y))
		var fin_size := fin.get_size() * (60.0 / fin.get_width())
		var bounds := Rect2(waterline - Vector2(fin_size.x * 0.50, fin_size.y * rise), fin_size)
		paint_clipped(canvas, fin, bounds, surface, Color("9eafc3"))
		art.draw_clipped(canvas, wake,
			Rect2(waterline + Vector2(-28.0, -10.0), Vector2(109.0 + 34.0 * rise, 23.0)),
			Color("93bdcf", rise * 0.83), clip.position.x, clip.end.x)
		for i in 6:
			var spray := fposmod(time * 3.6 + float(i) * 0.18, 1.0)
			var drop := waterline + Vector2(-15.0 + spray * (24.0 + i * 3.0), -sin(spray * PI) * (5.0 + i * 0.9))
			if clip.has_point(drop):
				canvas.draw_circle(drop, (1.0 - spray) * 1.3, Color(0.67, 0.83, 0.91, (1.0 - spray) * rise * 0.72),
					true, -1.0, true)

	for i in 2:
		var rock := sin(time * 4.61 + i * 2.7)
		var surge := exp(-pow((age - 0.09 - i * 0.31) * 2.2, 2.0))
		var push := smoothstep(-0.66 + i * 0.27, 2.6 + i * 0.24, age)
		var base := center + Vector2(77.0 + i * 48.0 - push * (86.0 - i * 17.0), 7.0 - i * 9.0)
		glow(art, canvas, clip, base + Vector2(0.0, 2.0), Vector2(54.0, 9.0), Color("222c34", 0.83))
		var crate_size := crate.get_size() * ((29.0 + i * 4.0) / crate.get_width())
		paint_centered(canvas, crate, base - Vector2(0.0, crate_size.y * 0.39 + rock * 2.3 + surge * 4.0),
			crate_size, Color("d3c49f"), rock * (0.06 + surge * 0.14))
		art.draw_clipped(canvas, wake, Rect2(base - Vector2(6.0, 2.0), Vector2(41.0, 7.0)),
			Color("8eaebb", 0.37 + surge * 0.31), clip.position.x, clip.end.x)

func paint_shaft(canvas: Node2D, at: Vector2, width: float) -> void:
	var size := shaft.get_size() * (width / shaft.get_width())
	paint_centered(canvas, shaft, at, size, Color("bac5d0"), 0.0)

func paint_shaft_edge(canvas: Node2D, at: Vector2, width: float) -> void:
	var size := shaft.get_size() * (width / shaft.get_width())
	var source := Rect2(Vector2(0.0, shaft.get_height() * 0.64), shaft.get_size() * Vector2(1.0, 0.36))
	var dest := Rect2(at + Vector2(-size.x * 0.50, size.y * 0.14), size * Vector2(1.0, 0.36))
	canvas.draw_texture_rect_region(shaft, dest, source, Color("bac5d0"))

func paint_lid(canvas: Node2D, at: Vector2, width: float, age: float) -> void:
	var lift := smoothstep(-0.30, 0.04, age)
	var close := smoothstep(2.24, 2.93, age)
	var toss := clampf((age + 0.26) / 0.99, 0.0, 1.0)
	var height := sin(toss * PI) * 52.0
	var landing := clampf((age - 0.73) / 0.34, 0.0, 1.0)
	height += sin(landing * PI) * 8.0 + sin(close * PI) * 9.0
	var angle := sin(toss * PI) * 1.12 + lift * (1.0 - close) * 0.10
	var drift := (47.0 * smoothstep(-0.30, 0.72, age)) * (1.0 - close)
	var aspect := 1.0 + sin(toss * PI) * 0.65
	var size := lid.get_size() * (width * 0.97 / lid.get_width()) * Vector2(1.0, aspect)
	paint_centered(canvas, lid, at + Vector2(drift, -height - 1.2), size, Color("bec5ce"), angle)

func paint_sewer_steam(canvas: Node2D, at: Vector2, age: float, front: bool) -> void:
	var count := 4 if front else 7
	for i in count:
		var delay := i * 0.12 + (0.02 if front else -0.26)
		var phase := (age - delay) / (1.20 + float(i % 3) * 0.20)
		if phase <= 0.0 or phase >= 1.0:
			continue
		var mass := smoothstep(0.0, 0.13, phase) * (1.0 - smoothstep(0.38, 1.0, phase))
		var side := -1.0 if i % 2 == 0 else 1.0
		var size := Vector2(44.0, 32.0).lerp(Vector2(136.0 + i * 5.0, 82.0), sqrt(phase))
		var point := at + Vector2(side * (9.0 + (35.0 + i * 9.0) * phase),
			-7.0 - phase * (22.0 if front else 64.0))
		if front:
			size.y *= 0.53
		var shade := Color("a7bec8", mass * 0.78) if front else Color("8097a7", mass * 0.83)
		paint_centered(canvas, steam, point, size, shade, side * phase * 0.33)

func paint_signals(art, canvas: Node2D, clip: Rect2, drift: float, time: float) -> void:
	drift += 270.0
	var first := floori((clip.position.x + drift - 20.0) / SIGNAL_GAP)
	var last := ceili((clip.end.x + drift + 20.0) / SIGNAL_GAP)
	var size := signal_post.get_size() * (110.0 / signal_post.get_height())
	for tile in range(first, last + 1):
		var foot := Vector2(tile * SIGNAL_GAP - drift, 532.0)
		if not clip.grow(size.x).has_point(foot):
			continue
		var origin := foot - Vector2(size.x * 0.5, size.y)
		glow(art, canvas, clip, foot, Vector2(size.x * 1.3, 9.0), Color("151921", 0.73))
		canvas.draw_texture_rect(signal_post, Rect2(origin, size), false, Color("c4c5ce"))
		var cycle := fposmod(time + tile * 1.81, 6.0)
		paint_lens(art, canvas, clip, foot, origin + SIGNAL_LENSES[0] * size,
			SIGNAL_COLORS[0], bulb(cycle, 0.0, 2.26))
		paint_lens(art, canvas, clip, foot, origin + SIGNAL_LENSES[2] * size,
			SIGNAL_COLORS[2], bulb(cycle, 2.26, 4.92))
		paint_lens(art, canvas, clip, foot, origin + SIGNAL_LENSES[1] * size,
			SIGNAL_COLORS[1], bulb(cycle, 4.92, 6.0))

func bulb(cycle: float, from: float, to: float) -> float:
	return smoothstep(from, from + 0.14, cycle) * (1.0 - smoothstep(to - 0.12, to, cycle))

func paint_lens(art, canvas: Node2D, clip: Rect2, foot: Vector2, at: Vector2, color: Color, power: float) -> void:
	if power < 0.006:
		return
	glow(art, canvas, clip, at + Vector2(0.0, 1.6), Vector2(48.0, 42.0), Color(color, 0.49 * power))
	canvas.draw_circle(at, 4.1, Color(color, 0.9 * power), true, -1.0, true)
	canvas.draw_circle(at - Vector2(0.9, 1.1), 2.5, Color(color.lightened(0.33), 0.77 * power), true, -1.0, true)
	glow(art, canvas, clip, foot + Vector2(4.0, 14.0), Vector2(48.0, 31.0), Color(color, 0.25 * power))
	glow(art, canvas, clip, foot + Vector2(3.0, 12.0), Vector2(30.0, 4.5), Color(color, 0.27 * power))

func paint_ring(canvas: Node2D, center: Vector2, radius: Vector2, tint: Color) -> void:
	canvas.draw_set_transform(center, 0.0, Vector2(1.0, radius.y / radius.x))
	canvas.draw_arc(Vector2.ZERO, radius.x, 0.0, TAU, 20, tint, 1.4, true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_centered(canvas: Node2D, texture: Texture2D, at: Vector2, size: Vector2, tint: Color, angle: float) -> void:
	canvas.draw_set_transform(at, angle)
	canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_clipped(canvas: Node2D, texture: Texture2D, bounds: Rect2, clip: Rect2, tint: Color) -> void:
	var visible := bounds.intersection(clip)
	if visible.has_area():
		var tex_size := texture.get_size()
		canvas.draw_texture_rect_region(texture, visible, Rect2(
			(visible.position - bounds.position) / bounds.size * tex_size,
			visible.size / bounds.size * tex_size), tint)

func glow(art, canvas: Node2D, clip: Rect2, at: Vector2, size: Vector2, tint: Color) -> void:
	art.draw_clipped(canvas, art.mist_texture(), Rect2(at - size * 0.5, size), tint, clip.position.x, clip.end.x)
