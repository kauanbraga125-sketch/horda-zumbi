extends RefCounted

const Shell = preload("res://scripts/aviary_shell.gd")
const ASSETS := "res://assets/art/aviario_eclosao/"
const VIOLET := Color("d19aff")
const CANDLE := Color("ffad56")
const LID_HEIGHTS := [0.257, 0.232, 0.060, 0.019]
const HINGE_LINE := 0.625
const CANDLES := [
	Vector2(0.213, 0.610), Vector2(0.230, 0.561), Vector2(0.248, 0.625),
	Vector2(0.743, 0.611), Vector2(0.762, 0.560), Vector2(0.777, 0.618),
]

var textures: Dictionary = {}
var shell := Shell.new()

func texture(key: String) -> Texture2D:
	if not textures.has(key):
		var image := Image.new()
		var read := image.load_webp_from_buffer(FileAccess.get_file_as_bytes(ASSETS + key + ".webp"))
		assert(read == OK, "Arte da eclosão ausente: " + key)
		textures[key] = ImageTexture.create_from_image(image)
	return textures[key]

func fit(tex: Texture2D, bounds: Rect2) -> Rect2:
	return shell.fit(tex, bounds)

func sprite(c: Node2D, key: String, center: Vector2, size: Vector2, tint := Color.WHITE,
		angle := 0.0) -> void:
	if tint.a <= 0.002:
		return
	c.draw_set_transform(center, angle)
	c.draw_texture_rect(texture(key), Rect2(-size * 0.5, size), false, tint)
	c.draw_set_transform(Vector2.ZERO)

func stage(c: Node2D, art, view: Rect2, tint: Color, clock: float) -> void:
	c.draw_texture_rect(texture("alcova"), view, false)
	var s := view.size.y / 720.0
	var altar := view.position + view.size * Vector2(0.5, 0.72)
	art.portrait_light(c, altar, Vector2(590, 73) * s, Color(tint, 0.16 + 0.05 * sin(clock * 2.7)))
	art.portrait_light(c, altar + Vector2(0, 2) * s, Vector2(395, 42) * s, Color(0.09, 0.035, 0.11, 0.53))
	for i in CANDLES.size():
		var position: Vector2 = view.position + view.size * CANDLES[i]
		var phase := clock * 7.1 + i * 1.33
		var flicker := sin(phase) * 0.065 + sin(phase * 1.7) * 0.044
		var wick := position + Vector2(sin(phase) * 2.2, cos(phase) * 1.5) * s
		art.portrait_light(c, wick, Vector2(24, 40) * s, Color(CANDLE, 0.41 + flicker))
		art.portrait_light(c, position + Vector2(0, 17) * s, Vector2(123, 110) * s, Color(CANDLE, 0.092 + flicker * 0.45))
		var life := fposmod(clock * 0.29 + i * 0.236, 1.0)
		var ember := wick + Vector2(sin(life * 7.0 + i) * 12.0 * life, -life * 68.0) * s
		c.draw_circle(ember, (1.85 - life) * s, Color(CANDLE, sin(life * PI) * 0.85), true, -1.0, true)
	for i in 17:
		var loop := fposmod(clock * (0.07 + (i % 4) * 0.029) + i * 0.171, 1.0)
		var across := 0.19 + 0.62 * fposmod(i * 0.4141, 1.0)
		var p := view.position + view.size * Vector2(across + sin(loop * 7.6 + i) * 0.028, 0.68 - loop * 0.52)
		c.draw_circle(p, (0.47 + i % 3 * 0.48) * s, Color(tint, sin(loop * PI) * 0.40), true, -1.0, true)

func lock_rect(actual: Rect2) -> Rect2:
	return Rect2(actual.position + actual.size * Vector2(0.587, 0.445), actual.size * Vector2(0.247, 0.288))

func lock(c: Node2D, art, bounds: Rect2, hits: int, age: float, clock: float) -> Rect2:
	var actual := fit(texture("bau_0"), bounds)
	var unit := actual.size.y / 430.0
	var gate := lock_rect(actual)
	var impact := exp(-age * 10.5) if hits > 0 else 0.0
	var recoil := Vector2(5.3 * sin(age * 51.0), 2.7 * sin(age * 31.0)) * impact * unit
	var center := gate.get_center() + recoil
	var plate_angle := sin(age * 36.0) * impact * (0.052 + hits * 0.022)
	sprite(c, "bau_0", actual.get_center() + recoil, actual.size)
	art.portrait_light(c, center, gate.size * Vector2(1.20, 0.99), Color(VIOLET, 0.13 + impact * 0.47))
	var variant := clampi(hits, 0, 2)
	if hits > 0 and age < 0.09:
		sprite(c, "fecho_%d" % (variant - 1), center, gate.size, Color.WHITE, plate_angle)
		sprite(c, "fecho_%d" % variant, center, gate.size, Color(1, 1, 1, smoothstep(0.0, 0.09, age)), plate_angle)
	else:
		sprite(c, "fecho_%d" % variant, center, gate.size, Color.WHITE, plate_angle)
	var damage := center + gate.size * Vector2(-0.17, -0.15)
	art.portrait_light(c, damage, gate.size * (0.44 + 0.20 * hits), Color(VIOLET, 0.065 + 0.09 * hits + impact * 0.36))
	art.portrait_light(c, center + gate.size * Vector2(0.13, 0.02), gate.size * 0.36,
		Color(VIOLET, 0.11 + 0.07 * sin(clock * 5.1)))
	if hits > 0 and age < 0.62:
		impact_fx(c, art, damage, VIOLET, age / 0.62, unit, 5 + hits, false)
	return gate

func opening(c: Node2D, art, bounds: Rect2, progress: float, broken_lock: bool) -> Vector2:
	var actual := fit(texture("bau_0"), bounds)
	var unit := actual.size.y / 430.0
	var gate := lock_rect(actual)
	var mouth := actual.position + actual.size * Vector2(0.532, 0.504)
	var anticipation := 0.12 if broken_lock else 0.0
	var lift := smoothstep(anticipation, 0.56, progress)
	var frame := lift * 3.0
	var index := floori(frame)
	var weight := frame - index
	var rebuff := sin(progress * 59.0) * exp(-progress * 9.0)
	var c_at := actual.get_center() + Vector2(rebuff * 8.0, rebuff * 2.2) * unit
	var angle := rebuff * 0.032
	var opacity := 1.0 - smoothstep(0.72, 0.994, progress)
	if lift <= 0.002:
		sprite(c, "bau_0", c_at, actual.size, Color(1, 1, 1, opacity), angle)
	else:
		sprite(c, "bau_corpo", c_at, actual.size, Color(1, 1, 1, opacity), angle)
		var next := mini(3, index + 1)
		var top := lerpf(LID_HEIGHTS[index], LID_HEIGHTS[next], weight)
		lid(c, index, c_at, actual.size, top, opacity, angle)
		if next != index:
			lid(c, next, c_at, actual.size, top, opacity * smoothstep(0.10, 0.90, weight), angle)
	var beam := smoothstep(0.15, 0.35, progress) * (1.0 - smoothstep(0.68, 0.96, progress))
	art.portrait_light(c, mouth - Vector2(0, 58) * unit, actual.size * Vector2(0.73, 0.76), Color(VIOLET, beam * 0.55))
	for i in 4:
		var life := fposmod(progress * 1.45 + i * 0.235, 1.0)
		var at := mouth + Vector2(sin(i * 3.118 + life * 3.0) * (22.0 + 126.0 * life), -life * 143.0) * unit
		var dimension := Vector2(110.0 + life * 183.0, 46.0 + life * 55.0) * unit
		sprite(c, "bruma", at, dimension, Color(VIOLET, beam * sin(PI * life) * 0.22), i * 0.26 - life * 0.25)
	if broken_lock:
		var toss := smoothstep(0.075, 0.57, progress)
		var down := actual.position.y + actual.size.y * 0.925 - gate.size.y * 0.32
		var from := gate.get_center() + Vector2(0.0, rebuff * 5.0 * unit)
		var end := Vector2(from.x + actual.size.x * 0.30, down)
		var at := from.lerp(end, toss) - Vector2(0, sin(toss * PI) * 81.0 * unit)
		var matte := 1.0 - smoothstep(0.73, 0.99, progress)
		var shrink := 1.0 - 0.23 * toss
		if progress >= 0.045:
			sprite(c, "fecho_3", at, gate.size * shrink, Color(1, 1, 1, matte), 1.15 * toss + 0.085 * rebuff)
			sprite(c, "metal", from + Vector2(-175.0 * toss, (toss * toss * 209.0 - toss * 139.0)) * unit,
				Vector2(46, 44) * unit, Color(1, 1, 1, matte), -2.8 * toss)
			impact_fx(c, art, from, VIOLET, clampf((progress - 0.045) / 0.39, 0.0, 1.0), unit, 11, true)
		else:
			sprite(c, "fecho_2", from, gate.size, Color.WHITE, angle)
	return mouth

func lid(c: Node2D, index: int, center: Vector2, size: Vector2, edge: float, opacity: float, angle: float) -> void:
	var scale := (HINGE_LINE - edge) / (HINGE_LINE - float(LID_HEIGHTS[index]))
	var shift := Vector2(0, size.y * (0.50 - HINGE_LINE) * (scale - 1.0)).rotated(angle)
	sprite(c, "tampa_%d" % index, center + shift, Vector2(size.x, size.y * scale), Color(1, 1, 1, opacity), angle)

func depict(c: Node2D, art, tex: Texture2D, bounds: Rect2, tint: Color, hits: int, age: float,
		clock: float, opacity := 1.0) -> void:
	var center := shell.depict(c, art, tex, bounds, tint, hits, age, clock, opacity)
	if hits > 0 and age < 0.68:
		impact_fx(c, art, center, tint, age / 0.68, bounds.size.y / 360.0, 5 + hits * 2, false)

func born(c: Node2D, art, workshop, tex: Texture2D, bounds: Rect2, bird_at: Vector2, bird_size: Vector2,
		id: String, tint: Color, t: float, clock: float) -> void:
	var unit := bounds.size.y / 356.0
	var mouth := bounds.get_center() + Vector2(0, -32) * unit
	var rise := smoothstep(0.06, 0.38, t) * (1.0 - smoothstep(0.65, 1.0, t))
	for i in 3:
		var face := -1.0 if i % 2 == 0 else 1.0
		var sweep := Vector2(face * (20.0 + t * (125.0 + i * 44.0)), -29.0 - 108.0 * t + i * 23.0)
		sprite(c, "bruma", mouth + sweep * unit, Vector2(181.0 + t * 116.0, 72.0) * unit,
			Color(tint, rise * 0.27), face * (t * 0.67 + i * 0.28))
	shell.hatch(c, art, workshop, tex, bounds, bird_at, bird_size, id, tint, t, clock)
	if t >= 0.095 and t <= 0.80:
		var fragment := clampf((t - 0.095) / 0.69, 0.0, 1.0)
		impact_fx(c, art, mouth, tint, fragment, unit * 1.53, 15, false)

func impact_fx(c: Node2D, art, origin: Vector2, tint: Color, t: float, unit: float, count: int,
		metal: bool) -> void:
	if t >= 0.999:
		return
	var flash := (1.0 - smoothstep(0.02, 0.44, t)) * smoothstep(0.0, 0.15, t)
	art.portrait_light(c, origin, Vector2(155, 120) * unit, Color(tint, flash * 0.77))
	sprite(c, "centelhas", origin + Vector2(-28.0 - t * 28.0, -28.0 - t * 68.0) * unit,
		Vector2(109, 108) * unit * (0.80 + 0.44 * t), Color(tint.lerp(Color.WHITE, 0.42), flash * 0.94), -0.73)
	for i in count:
		var phase := clampf(t * 1.18 - (i % 4) * 0.048, 0.0, 1.0)
		var life := smoothstep(0.008, 0.11, phase) * (1.0 - smoothstep(0.51, 1.0, phase))
		var side := 1.0 if i % 2 == 0 else -1.0
		var spread := (26.0 + fposmod(i * 23.91, 96.0)) * unit
		var height := (31.0 + fposmod(i * 31.31, 109.0)) * unit
		var at := origin + Vector2(side * spread * phase, 118.0 * phase * phase * unit - height * phase)
		var size := (4.0 + i % 5 * 2.2) * unit
		var key := "metal" if metal and i % 4 == 0 else "lasca"
		var shade := Color(tint.lerp(Color.WHITE, 0.36 + 0.09 * (i % 5)), life)
		sprite(c, key, at, Vector2(size, size * (1.36 if key == "lasca" else 1.0)), shade, float(i) + phase * side * 5.2)
