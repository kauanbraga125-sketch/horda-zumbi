extends RefCounted

const Rules := preload("res://scripts/underbite.gd")
const ROOT := "res://assets/art/underbite/"
const DIRT := Color("bd865e")
const PIT := Color("705069")
const BURST_TIME := 0.91
const STRIPS := 14

var soil: ImageTexture
var clods: Array[ImageTexture] = []
var haze := GradientTexture2D.new()
var bursts: Array[Dictionary] = []

func _init() -> void:
	soil = load_sprite("terra-revolvida")
	for i in range(4):
		clods.append(load_sprite("torrao-%d" % i))
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	falloff.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.44), Color(1, 1, 1, 0)])
	haze.width = 64
	haze.height = 64
	haze.gradient = falloff
	haze.fill = GradientTexture2D.FILL_RADIAL
	haze.fill_from = Vector2(0.5, 0.5)
	haze.fill_to = Vector2(1, 0.5)

static func load_sprite(name: String) -> ImageTexture:
	var pixels := Image.new()
	if pixels.load_webp_from_buffer(FileAccess.get_file_as_bytes(ROOT + name + ".webp")) != OK: return null
	return ImageTexture.create_from_image(pixels)

func reset() -> void:
	bursts.clear()

func note(run, point: Vector2, force: float) -> void:
	var absolute := point + Vector2(float(run.world_px), 0)
	bursts.append({"world": absolute, "at": float(run.elapsed), "force": force, "seed": absolute.x * 0.037})
	if bursts.size() > 23: bursts.pop_front()

func cloud(c: Node2D, point: Vector2, size: Vector2, tint: Color) -> void:
	c.draw_texture_rect(haze, Rect2(point - size * 0.5, size), false, tint)

func ridge(c: Node2D, point: Vector2, width: float, lift: float, time: float, tint: Color) -> void:
	if soil == null or tint.a <= 0.012: return
	c.draw_set_transform(point + Vector2(0, 2.0), 0, Vector2(width * 0.48, lift * 0.20 + 4.0))
	c.draw_circle(Vector2.ZERO, 1.0, Color(0.064, 0.025, 0.054, tint.a * 0.79), true, -1, true)
	c.draw_set_transform(Vector2.ZERO)
	var previous := Vector2.ZERO
	var previous_height := 0.0
	for i in range(STRIPS + 1):
		var u := float(i) / STRIPS
		var arch := sin(PI * u)
		var rolled := sin(time * 13.0 - u * TAU * 1.7) * arch
		var bottom := point + Vector2((u - 0.5) * width + rolled * 2.4, 5.0 + rolled * 1.8)
		var height := lift * (0.86 + arch * 0.13 + rolled * 0.26)
		if i > 0:
			var left := float(i - 1) / STRIPS
			var shape := PackedVector2Array([previous - Vector2(0, previous_height),
				bottom - Vector2(0, height), bottom, previous])
			var uv := PackedVector2Array([Vector2(left, 0), Vector2(u, 0), Vector2(u, 1), Vector2(left, 1)])
			c.draw_polygon(shape, PackedColorArray([tint]), uv, soil)
		previous = bottom
		previous_height = height

func pebble(c: Node2D, index: int, point: Vector2, width: float, angle: float, tint: Color) -> void:
	var texture := clods[posmod(index, clods.size())]
	if texture == null: return
	var size := texture.get_size() * width / float(texture.get_width())
	c.draw_set_transform(point, angle)
	c.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, tint)
	c.draw_set_transform(Vector2.ZERO)

func paint_road(g) -> void:
	var run = g.runner
	var c: Node2D = g.paint_target
	var now: float = run.elapsed
	var scroll: float = run.world_px
	for i in range(bursts.size() - 1, -1, -1):
		var record := bursts[i]
		var life := now - float(record.at)
		if life < 0.0 or life > BURST_TIME:
			bursts.remove_at(i)
			continue
		var at: Vector2 = record.world - Vector2(scroll, 0)
		var force: float = record.force
		var rise := smoothstep(0.0, 0.105, life)
		var settle := 1.0 - smoothstep(0.11, 0.67, life)
		var opacity := smoothstep(0, 0.045, life) * (1.0 - smoothstep(0.57, BURST_TIME, life))
		ridge(c, at, (128.0 + 39.0 * rise) * force, (13.0 + 52.0 * rise * settle) * force,
			now + float(record.seed), Color(0.97, 0.86, 0.83, opacity))
	var power: Rules = run.underbite
	if not power.busy(): return
	for member: Dictionary in run.members:
		var path: Dictionary = power.journeys.get(int(member.id), {})
		var x := float(member.x)
		if path.is_empty() or x < float(run.view_left) - 140.0 or x > float(run.view_right) + 140.0: continue
		var age := now - float(path.start) - Rules.DIVE_TIME
		var travel: float = path.travel
		if age < -0.16 or age > travel + 0.19: continue
		var emergence := smoothstep(-0.16, 0.06, age) * (1.0 - smoothstep(travel - 0.03, travel + 0.19, age))
		var point := Vector2(x - 29.0, run.ground_y(x) + 1.0)
		var tint := Color(0.95, 0.85, 0.81, emergence)
		var height := 42.0 + sin(now * 19.0 + float(member.id)) * 7.0
		var width := 234.0
		if not run.has_floor(x):
			if not power.route.rescue: continue
			var walls: Vector2 = power.route.walls
			var opening := clampf((x + scroll - walls.x) / maxf(1.0, walls.y - walls.x), 0.0, 1.0)
			point.y += 21.0 + sin(PI * opening) * 69.0
			width = 153.0
			height *= 0.78
			tint = Color(PIT, emergence * 0.86)
		ridge(c, point, width, height * emergence, now + float(member.id) * 0.071, tint)
		for i in range(4):
			var p := fposmod(now * (2.8 + i * 0.34) + float(member.id) * 0.21 + i * 0.27, 1.0)
			var scatter := point + Vector2(26.0 - i * 36.0 - 38.0 * p, -sin(PI * p) * (10.0 + i * 3.0))
			pebble(c, i, scatter, 12.0 + (i % 3) * 5.0, p * 2.8, Color(tint, tint.a * sin(PI * p)))

func paint_debris(g) -> void:
	var c: Node2D = g.paint_target
	var now: float = g.runner.elapsed
	var offset := Vector2(float(g.runner.world_px), 0)
	for record in bursts:
		var age := now - float(record.at)
		if age < 0.0: continue
		var force: float = record.force
		var seed: float = record.seed
		var ground: Vector2 = record.world - offset
		var fade := 1.0 - smoothstep(0.54, BURST_TIME, age)
		for i in range(19):
			var spread := sin(seed + i * 7.13)
			var fling := (86.0 + (i % 7) * 25.0) * force
			var vertical := (104.0 + (i % 9) * 23.0) * force
			var impact := vertical / 435.0
			var flight := minf(age, impact)
			var settled := maxf(0.0, age - impact)
			var point := ground + Vector2(spread * (24.0 + fling * flight + 14.0 * settled),
				-vertical * flight + 435.0 * flight * flight - 6.0)
			var rotation := spread + flight * (3.7 + spread * 4.2)
			var size := (8.0 + (i % 5) * 4.2) * force
			pebble(c, i + floori(seed), point, size, rotation, Color(0.99, 0.89, 0.85, fade))
		for i in range(6):
			var spread := (i - 2.5) * (11.0 + age * 44.0) * force
			var point := ground + Vector2(spread, -9.0 - age * (37.0 + sin(i * 4.9) * 21.0))
			var opacity := smoothstep(0.015, 0.19, age) * fade * (0.29 - 0.022 * i)
			cloud(c, point, Vector2(88, 38) * (0.37 + age * 1.23) * force, Color(DIRT, opacity))
