extends RefCounted

const Rules := preload("res://scripts/gravewing.gd")
const ATLAS := "res://assets/art/gravewing/chamas.webp"
const GOLD := Color("ffd272")
const IVORY := Color("fff2be")
const ORANGE := Color("ff762e")
const JADE := Color("a9edc4")
const TRACK_SPACING := 34.0

enum { JET, BILLOW, LICK, IMPACT, CREST, SMOKE }
const REGIONS := [
	Rect2(8, 138, 501, 232), Rect2(516, 118, 498, 268), Rect2(1035, 159, 490, 200),
	Rect2(20, 554, 486, 379), Rect2(512, 623, 508, 280), Rect2(1058, 551, 455, 373),
]

var atlas: ImageTexture
var halo: GradientTexture2D

func _init(light: GradientTexture2D) -> void:
	halo = light
	var pixels := Image.new()
	if pixels.load_webp_from_buffer(FileAccess.get_file_as_bytes(ATLAS)) == OK:
		atlas = ImageTexture.create_from_image(pixels)

func sprite(c: Node2D, index: int, at: Vector2, size: Vector2, pivot: Vector2, angle: float, tint: Color) -> void:
	c.draw_set_transform(at, angle)
	c.draw_texture_rect_region(atlas, Rect2(-pivot * size, size), REGIONS[index], tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func light_at(c: Node2D, at: Vector2, size: Vector2, tint: Color, angle := 0.0) -> void:
	c.draw_set_transform(at, angle)
	c.draw_texture_rect(halo, Rect2(-size * 0.5, size), false, tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func ember(c: Node2D, at: Vector2, streak: Vector2, fade: float, radius: float) -> void:
	c.draw_line(at - streak, at, Color(ORANGE, fade * 0.74), radius * 1.32, true)
	c.draw_circle(at, radius, Color(IVORY, fade), true, -1.0, true)

func jet(c: Node2D, start: Vector2, angle: float, reach: float, spent: float, fade: float) -> void:
	var source: Rect2 = REGIONS[JET]
	var strip_count := 9
	var edges := PackedVector2Array()
	var uv := PackedVector2Array()
	for i in range(strip_count + 1):
		var u := float(i) / strip_count
		var roll := spent * 47.0 - u * 10.5
		var curve := (sin(roll) * 7.0 + sin(roll * 1.6) * 3.2) * u * u
		var thickness := (78.0 + 39.0 * u + sin(roll + 1.7) * 12.0 * u) * lerpf(0.62, 1.0, reach / Rules.BREATH_REACH)
		var x := -3.0 + u * (reach + 4.0)
		edges.append(Vector2(x, curve - thickness * 0.585))
		edges.append(Vector2(x, curve + thickness * 0.415))
		var column := source.position.x + source.size.x * u
		uv.append(Vector2(column, source.position.y) / atlas.get_size())
		uv.append(Vector2(column, source.end.y) / atlas.get_size())
	c.draw_set_transform(start, angle)
	var color := PackedColorArray([Color(Color.WHITE, fade)])
	for i in range(strip_count):
		var j := i * 2
		c.draw_polygon(PackedVector2Array([edges[j], edges[j + 2], edges[j + 3], edges[j + 1]]),
			color, PackedVector2Array([uv[j], uv[j + 2], uv[j + 3], uv[j + 1]]), atlas)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_breath(c: Node2D, start: Vector2, axis: Vector2, left: float, alpha: float) -> void:
	if atlas == null: return
	var spent := Rules.BREATH_TIME - left
	var reach := Rules.breath_range(left)
	var fade := smoothstep(0.0, 0.13, left) * alpha
	var angle := axis.angle()
	var normal := axis.orthogonal()
	var ignition := 1.0 - smoothstep(0.09, 0.25, spent)
	light_at(c, start + axis * minf(17.0, 5.0 + reach * 0.12), Vector2(70, 38),
		Color(GOLD, fade * (0.37 + ignition * 0.24)), angle)
	if reach < 6.0: return
	light_at(c, start + axis * reach * 0.54, Vector2(reach + 64.0, 137.0), Color(ORANGE, fade * 0.45), angle)
	# The curls roll away from the mouth through the growing collision cone.
	for i in range(4):
		var p := fposmod(spent * (3.9 + i * 0.26) + i * 0.22, 1.0)
		var life := sin(p * PI)
		var spread := p * (12.0 + i * 6.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := start + axis * reach * lerpf(0.20, 0.80, p) + normal * (spread * side)
		var size := Vector2(reach * lerpf(0.24, 0.38, p), lerpf(28.0, 71.0, p))
		sprite(c, BILLOW, at, size, Vector2(0.50, 0.53), angle + side * life * 0.42,
			Color(Color.WHITE, fade * life * 0.75))
	jet(c, start, angle, reach, spent, fade)
	for i in range(3):
		var p := fposmod(spent * 5.4 + i * 0.33, 1.0)
		var turn := sin(p * 7.7 + i * 3.1)
		var at := start + axis * reach * lerpf(0.12, 0.71, p) + normal * turn * p * 29.0
		sprite(c, LICK, at, Vector2(reach * (0.29 + p * 0.10), 23.0 + p * 21.0),
			Vector2(0.08, 0.66), angle - turn * 0.20, Color(IVORY, sin(p * PI) * fade * 0.81))
	for i in range(16):
		var p := fposmod(spent * (2.2 + float(i % 4) * 0.55) + i * 0.187, 1.0)
		var drift := sin(float(i) * 2.15) * p * (14.0 + reach * 0.12)
		var at := start + axis * (reach * p) + normal * drift
		ember(c, at, axis * (5.0 + p * 19.0), sin(p * PI) * fade * 0.83, 1.25 + float(i % 3) * 0.36)

func pressure_ring(c: Node2D, at: Vector2, age: float, delay: float, color: Color) -> void:
	var p := (age - delay) / 0.40
	if p < 0.0 or p >= 1.0: return
	var expand := 1.0 - pow(1.0 - p, 1.65)
	var radius := lerpf(20.0, 150.0, expand)
	var fade := (1.0 - p) * (1.0 - p)
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.19 + p * 0.06))
	c.draw_arc(Vector2.ZERO, radius, 0.03, TAU - 0.03, 36, Color(ORANGE, fade * 0.46), 7.4, true)
	c.draw_arc(Vector2.ZERO, radius, 0.03, TAU - 0.03, 36, Color(color, fade * 0.94), 3.5, true)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_impact(c: Node2D, point: Vector2, age: float) -> void:
	if atlas == null or age < 0.0 or age >= 0.65: return
	var base := point - Vector2(0, 4)
	var flash := 1.0 - smoothstep(0.03, 0.25, age)
	var lift := smoothstep(0.0, 0.12, age)
	var fire := 1.0 - smoothstep(0.17, 0.36, age)
	light_at(c, base, Vector2(156.0 + lift * 120.0, 58.0), Color(ORANGE, flash * 0.71))
	pressure_ring(c, base, age, 0.0, IVORY)
	pressure_ring(c, base, age, 0.076, JADE)
	if fire > 0.0:
		sprite(c, IMPACT, base, Vector2(111.0 + lift * 110.0, 40.0 + lift * 65.0),
			Vector2(0.49, 0.949), -sin(age * 19.0) * 0.055, Color(Color.WHITE, fire))
	for i in range(13):
		var velocity := Vector2((float(i) - 6.0) * 38.0, -138.0 - float(i % 5) * 38.0)
		var offset := velocity * age + Vector2(0, 310.0 * age * age)
		if offset.y > 0.0: continue
		var at := base + offset
		var fade := 1.0 - smoothstep(0.18, 0.60, age)
		if i % 4 == 0:
			var chip := Vector2.from_angle(i * 1.77 + age * 11.0) * (3.0 + i * 0.17)
			c.draw_line(at - chip, at + chip, Color(Color("543743"), fade), 5.5, true)
			c.draw_line(at - chip - Vector2(0, 2), at + chip - Vector2(0, 2), Color(GOLD, fade * 0.83), 1.8, true)
		else:
			ember(c, at, velocity.normalized() * (7.0 + i % 3), fade, 1.8 + float(i % 3) * 0.48)

func paint_track(c: Node2D, run, origin: Vector2, distance: float, age: float) -> void:
	for i in range(floori(distance / TRACK_SPACING) + 1):
		var travelled := i * TRACK_SPACING
		var p := maxf(0.0, age - travelled / Rules.WAVE_SPEED)
		var x := origin.x + travelled
		if p >= 1.12 or not run.has_floor(x): continue
		var floor_y := float(run.ground_y(x))
		if absf(floor_y - origin.y) > 38.0: continue
		var at := Vector2(x, floor_y - 3.0)
		var cooling := 1.0 - smoothstep(0.36, 1.12, p)
		var heat := 1.0 - smoothstep(0.10, 0.57, p)
		light_at(c, at + Vector2(0, 3), Vector2(58, 18), Color(Color("321b2c"), cooling * 0.57))
		light_at(c, at, Vector2(66, 25), Color(ORANGE, heat * 0.68))
		var crack := PackedVector2Array([at + Vector2(-14, 0), at + Vector2(-6, -1),
			at + Vector2(2, 1), at + Vector2(15, -1)])
		c.draw_polyline(crack, Color(GOLD, heat * 0.82), 1.7, true)
		if i % 2 == 1 and p < 0.46:
			sprite(c, LICK, at, Vector2(65.0, 31.0) * (0.70 + heat * 0.29), Vector2(0.39, 0.82),
				-0.23 - sin(i * 5.0 + age * 32.0) * 0.19, Color(Color.WHITE, heat * 0.79))
		if i % 2 == 0 and p > 0.13:
			var drift := Vector2(-p * 28.0, -p * 18.0)
			sprite(c, SMOKE, at + drift, Vector2(59, 48) * (1.0 + p * 0.57),
				Vector2(0.47, 0.92), p * 0.32, Color(Color.WHITE, smoothstep(0.13, 0.36, p) * cooling * 0.66))

func paint_road(g) -> void:
	if atlas == null: return
	var run = g.runner
	var dragon: Rules = run.gravewing
	var age := float(run.elapsed) - dragon.wave_started_at
	if age < 0.0 or age > 1.12 + Rules.WAVE_REACH / Rules.WAVE_SPEED: return
	var c: Node2D = g.paint_target
	var point := dragon.wave_world - Vector2(float(run.world_px), 0)
	paint_track(c, run, point, dragon.wave_covered, age)
	if dragon.wave_travel < 0.0: return
	var x := point.x + dragon.wave_travel
	var at := Vector2(x, float(run.ground_y(x)) - 4.0)
	var spread := smoothstep(0.0, 103.0, dragon.wave_travel)
	var fade := 1.0 - 0.45 * smoothstep(Rules.WAVE_REACH * 0.77, Rules.WAVE_REACH, dragon.wave_travel)
	var front := Vector2(52.0 + spread * 129.0, (36.0 + spread * 50.0) * (0.96 + sin(age * 52.0) * 0.12))
	light_at(c, at - Vector2(front.x * 0.28, 8), Vector2(front.x * 1.54, 60), Color(ORANGE, fade * 0.69))
	sprite(c, CREST, at, front, Vector2(0.89, 0.944), sin(age * 39.0) * 0.029, Color(Color.WHITE, fade))
	sprite(c, LICK, at - Vector2(front.x * 0.49, 7 + spread * 15), front * Vector2(0.60, 0.50),
		Vector2(0.34, 0.72), -0.22 + sin(age * 34.0) * 0.14, Color(IVORY, fade * spread * 0.83))
	for i in range(8):
		var p := fposmod(age * 4.2 + i * 0.263, 1.0)
		var spark := at + Vector2(15.0 - front.x * p, -p * (27.0 + float(i % 4) * 14.0))
		ember(c, spark, Vector2(7.0 + p * 15.0, -2.0), sin(p * PI) * fade * spread, 1.2 + float(i % 3) * 0.48)
