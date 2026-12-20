extends RefCounted

const FIRST_BREAK := 8.35
const SECOND_BREAK := 11.32
const LANTERNS := [Vector2(1186, 384), Vector2(1849, 386)]
const KINDLING := [Vector2(1171, 473), Vector2(1805, 529)]
const GLASS_SIZE := Vector2(36, 37)
const TILE := Vector2(192, 192)
const FALL := 0.57
const GLOW := Color("ff9633")
const SPARK := Color("ffd87c")

var atlas: Texture2D

static func ages(time: float) -> Vector2:
	return Vector2(time - FIRST_BREAK, time - SECOND_BREAK)

func paint(game, shot: Transform2D, time: float, opacity: float) -> void:
	var lantern_ages := ages(time)
	for i in LANTERNS.size():
		var age: float = lantern_ages[i]
		var lamp: Vector2 = LANTERNS[i]
		var landing: Vector2 = KINDLING[i]
		if age >= -0.72:
			paint_lamp(game, shot, lamp, landing, age, opacity)
		if age >= FALL:
			paint_ignition(game, shot, landing, age - FALL, i, opacity)

func paint_lamp(game, shot: Transform2D, lamp: Vector2, landing: Vector2, age: float, opacity: float) -> void:
	var canvas: Node2D = game.paint_target
	var scale := shot.x.length()
	if age < 0.0:
		var flicker := smoothstep(-0.72, -0.15, age)
		var tint := Color(Color.WHITE, opacity * flicker * (0.86 + 0.14 * sin(60.0 * age)))
		stamp(canvas, shot, 0, lamp, GLASS_SIZE, tint)
		return
	stamp(canvas, shot, 1, lamp, GLASS_SIZE, Color(Color.WHITE, opacity * smoothstep(0.0, 0.08, age)))
	var flash := (1.0 - smoothstep(0.0, 0.19, age)) * opacity
	if flash > 0.0:
		game.cemetery_view.halo(game, shot * lamp, Vector2(90, 73) * scale, Color(SPARK, flash * 0.85))
	for i in 15:
		var t := age - 0.007 * float(i)
		if t < 0.0 or t >= 1.0:
			continue
		var start := lamp + Vector2((i % 5 - 2) * 5.2, (i / 5.0 - 1.4) * 8.0)
		var impulse := Vector2(sin(i * 2.32) * (52.0 + i * 5.7), -18.0 - (i % 4) * 15.3)
		var p := start + impulse * t + Vector2(0, 293.0 * t * t)
		p.y = minf(p.y, landing.y + 34.0 + (i % 3) * 11.0)
		var size := Vector2(6.0 + (i % 3) * 2.0, 10.0 + (i % 4) * 2.3)
		var tint := Color("ffecbf").lerp(Color("9ac3d6"), smoothstep(0.06, 0.35, t))
		tint.a = opacity * (1.0 - smoothstep(0.43, 1.0, t))
		stamp(canvas, shot, 2, p, size, tint, i * 2.7 + t * (7.0 + i % 6))
	if age < FALL:
		var t := clampf(age / FALL, 0.0, 1.0)
		var ember := Vector2(lerpf(lamp.x, landing.x, t) + sin(PI * t) * 12.0,
			lerpf(lamp.y, landing.y, t * t) - sin(PI * t) * 15.0)
		var previous := ember + Vector2(4.0, -10.0 - 28.0 * t)
		canvas.draw_line(shot * previous, shot * ember, Color(GLOW, opacity * (1.0 - 0.4 * t)), 3.0 * scale, true)
		game.cemetery_view.halo(game, shot * ember, Vector2(39, 33) * scale, Color(GLOW, opacity * 0.71))
		stamp(canvas, shot, 3, ember, Vector2(17.0, 22.0), Color(Color.WHITE, opacity), t * 2.4)

func paint_ignition(game, shot: Transform2D, start: Vector2, age: float, index: int, opacity: float) -> void:
	var scale := shot.x.length()
	var canvas: Node2D = game.paint_target
	var growth := smoothstep(0.0, 1.4, age)
	var flicker := 0.76 + 0.14 * sin(14.1 * age) + 0.10 * sin(24.7 * age)
	var ground := Vector2(start.x, 613 + index * 2)
	game.cemetery_view.halo(game, shot * ground, Vector2(114, 28) * scale, Color(GLOW, opacity * growth * flicker * 0.56))
	game.cemetery_view.halo(game, shot * (start - Vector2(8, 13)), Vector2(163, 140) * scale, Color(GLOW, opacity * growth * flicker * 0.41))
	for i in 6:
		var drift := fposmod(age * 0.42 + 0.171 * i, 1.0)
		var smoke := start + Vector2(drift * 91.0 - 16.0 + sin(9.0 * drift + i) * 12.0, -14.0 - drift * 158.0)
		var strength := sin(PI * drift) * smoothstep(0.26, 1.8, age) * opacity
		game.cemetery_view.halo(game, shot * smoke, Vector2(49.0, 38.0) * (1.0 + 1.5 * drift) * scale,
			Color("281f2c", 0.68 * strength))
	for i in 3:
		var life := age - 0.45 * float(i)
		if life <= 0.0:
			continue
		var spread := 13.0 + 15.0 * i
		var foot := start + Vector2(0.0 if i == 0 else spread * (-1.0 if i == 1 else 1.0), 6.0 * i)
		var rise := smoothstep(0.0, 1.2 + 0.3 * i, life)
		var height := lerpf(14.0, (107.0 if index == 0 else 83.0) - i * 21.0, rise)
		paint_flame(canvas, shot, foot, height, age * 11.0 + i * 1.31, opacity * smoothstep(0, 0.16, life))
	for i in 18:
		var drift := fposmod(age * (0.65 + (i % 5) * 0.09) + i * 0.317, 1.0)
		var p := start + Vector2(sin(i * 5.13) * (12.0 + 39.0 * drift) + 39.0 * drift, -20.0 - drift * (68.0 + i * 3.0))
		var alpha := opacity * sin(PI * drift) * (0.67 + 0.33 * sin(i + age * 11.0))
		canvas.draw_line(shot * p, shot * (p + Vector2(1.0 + drift * 3.7, -3.4 - drift * 4.0)),
			Color(SPARK.lerp(GLOW, drift), alpha * growth), (1.5 - 0.62 * drift) * scale, true)
	var burst := 1.0 - smoothstep(0.0, 0.44, age)
	if burst > 0.0:
		for i in 11:
			var p := start + Vector2(sin(i * 1.27) * (10.0 + i * 11.0) * age, -sin(age * 6.4) * (11.0 + i * 1.6))
			canvas.draw_line(shot * p, shot * (p + Vector2(4, -4)), Color(SPARK, opacity * burst), 1.9 * scale, true)

func paint_flame(canvas: Node2D, shot: Transform2D, foot: Vector2, height: float, phase: float, alpha: float) -> void:
	var size := Vector2(0.94, 1.0) * height
	var cell := posmod(floori(phase), 4)
	var blend := smoothstep(0.52, 1.0, fposmod(phase, 1.0))
	var center := foot - Vector2(0.0, height * 0.5)
	stamp(canvas, shot, 4 + cell, center, size, Color(Color.WHITE, alpha * (1.0 - blend)))
	if blend > 0.0:
		stamp(canvas, shot, 4 + (cell + 1) % 4, center, size, Color(Color.WHITE, alpha * blend))

func stamp(canvas: Node2D, shot: Transform2D, cell: int, center: Vector2, size: Vector2, tint: Color, angle := 0.0) -> void:
	if atlas == null or tint.a <= 0.001:
		return
	var bounds := Rect2(Vector2(cell % 4, 0 if cell < 4 else 1) * TILE, TILE)
	var pixels := size * shot.x.length()
	canvas.draw_set_transform(shot * center, angle)
	canvas.draw_texture_rect_region(atlas, Rect2(-pixels * 0.5, pixels), bounds, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
