extends RefCounted

const ART := "historia/beco-das-oficinas/"
const STREET := "historia/chegada-cidade/rua"
const CELL := Vector2(448.0, 448.0)
const PACE := 458.0
const MOON_X := 846.0
const MOON_SOURCE := Vector2(934.0, 70.0)
const MOON_RADIUS := 33.0
const CAR_CONTACT := [Vector2(232.0, 327.0), Vector2(215.0, 327.0),
	Vector2(232.0, 309.0), Vector2(215.0, 309.0)]
const CAR_SCALE := 0.49
const GIANT_BOTTOM := Vector2(229.0, 357.0)
const GIANT_ROAR := 2.60
const GIANT_HEAD_X := 768.0
const CAR_FLASH := 2.82
const DUEL_PERIOD := 0.53
const DUEL_MARGIN := 154.0
const KNIGHT_FEET := [Vector2(208.0, 384.0), Vector2(192.0, 384.0),
	Vector2(233.0, 395.0), Vector2(254.0, 389.0)]
const EXPLORER_FEET := [Vector2(220.0, 385.0), Vector2(224.0, 388.0), Vector2(222.0, 365.0)]

var bicycle: Texture2D
var time_car: Texture2D
var giant: Texture2D
var street: Texture2D
var broom: Texture2D
var explorer: Texture2D
var knights: Texture2D

func load_art(art) -> bool:
	if bicycle == null:
		bicycle = art.landscape(ART + "bicicleta-lunar")
	if time_car == null:
		time_car = art.landscape(ART + "carro-do-tempo")
	if giant == null:
		giant = art.landscape(ART + "gigante-radioativo")
	if street == null:
		street = art.landscape(STREET)
	if broom == null:
		broom = art.landscape(ART + "corrida-de-vassouras")
	if explorer == null:
		explorer = art.landscape(ART + "explorador-e-rocha")
	if knights == null:
		knights = art.landscape(ART + "duelo-de-luz")
	return (bicycle != null and time_car != null and giant != null and street != null
		and broom != null and explorer != null and knights != null)

func paint_moon_crossing(scenery, canvas: Node2D, clip: Rect2, past_crossing: float, time: float) -> void:
	var moon := Vector2(MOON_X - past_crossing * 0.048, clip.position.y + 85.0)
	if clip.grow(173.0).has_point(moon):
		halo(scenery.cemetery_art, canvas, clip, moon, Vector2(159.0, 151.0), Color(0.64, 0.75, 1.0, 0.16))
		paint_moon(canvas, moon)
	var age := past_crossing / PACE
	if absf(age) > 2.15:
		return
	var point := moon + Vector2(age * 185.0, 21.0 - 29.0 * exp(-age * age * 1.1) + sin(age * 5.0) * 5.0)
	if not clip.grow(93.0).has_point(point):
		return
	var frame := 2 if age < -0.34 else 3
	if absf(age) > 1.11:
		frame = posmod(floori(time * 7.0), 2)
	var pitch := -0.14 * exp(-pow(age + 0.44, 2.0) * 2.0) + 0.10 * smoothstep(0.28, 1.55, age)
	paint_pose(canvas, bicycle, frame, point, CELL * 0.5, 0.215, Color("a7a3bd"), pitch)
	if frame == 3:
		var finger := point + (Vector2(359.0, 91.0) - CELL * 0.5).rotated(pitch) * 0.215
		halo(scenery.cemetery_art, canvas, clip, finger, Vector2(25.0, 24.0),
			Color(1.0, 0.54, 0.28, 0.32 + 0.09 * sin(time * 6.0)))

func paint_moon(canvas: Node2D, center: Vector2) -> void:
	if street == null:
		return
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var atlas_size := street.get_size()
	for i in 48:
		var direction := Vector2.from_angle(TAU * float(i) / 48.0)
		vertices.append(center + direction * 49.0)
		uv.append((MOON_SOURCE + direction * MOON_RADIUS) / atlas_size)
	canvas.draw_polygon(vertices, PackedColorArray([Color("d6def9")]), uv, street)

static func car_position(age: float, distance: float, scroll: float) -> float:
	return -115.0 + age * 585.0 + age * age * 53.0 - distance * scroll

func paint_time_car(scenery, canvas: Node2D, clip: Rect2, travelled: float, sidewalk: float,
		scroll: float, fire) -> void:
	var age := travelled / PACE
	if age < 0.0 or age > CAR_FLASH + 1.34:
		return
	var floor_y := sidewalk - 2.0
	var x := car_position(age, travelled, scroll)
	paint_hot_tracks(scenery, canvas, clip, age, travelled, floor_y, scroll, fire)
	if age < CAR_FLASH and clip.grow(158.0).has_point(Vector2(x, floor_y)):
		var foot := Vector2(x, floor_y - absf(sin(age * 21.0)) * 1.5)
		var charge := smoothstep(0.68, CAR_FLASH, age)
		halo(scenery.cemetery_art, canvas, clip, Vector2(x, floor_y + 1.0), Vector2(194.0, 13.0),
			Color(0.011, 0.018, 0.041, 0.77))
		halo(scenery.cemetery_art, canvas, clip, foot + Vector2(-61.0, -33.0), Vector2(121.0, 78.0),
			Color(0.29, 0.70, 1.0, charge * (0.27 + 0.12 * sin(age * 19.0))))
		halo(scenery.cemetery_art, canvas, clip, foot + Vector2(108.0, -5.0), Vector2(98.0, 17.0),
			Color(1.0, 0.79, 0.42, 0.28 + charge * 0.12))
		var cel := mini(3, floori(charge * 4.0))
		paint_pose(canvas, time_car, cel, foot, CAR_CONTACT[cel], CAR_SCALE,
			Color("dfebff"), sin(age * 18.8) * 0.014)
	if age >= CAR_FLASH:
		var after := age - CAR_FLASH
		var flash_x := car_position(CAR_FLASH, travelled, scroll)
		paint_time_flash(scenery, canvas, clip, Vector2(flash_x, floor_y - 24.0), after)

func paint_hot_tracks(scenery, canvas: Node2D, clip: Rect2, age: float, travelled: float,
		floor_y: float, scroll: float, fire) -> void:
	for lane in 2:
		for i in 13:
			var lag := float(i) * 0.078
			var emitted := minf(age, CAR_FLASH) - lag
			if emitted < 1.56:
				continue
			var fade := (1.0 - smoothstep(0.2, 1.38, age - emitted)) * smoothstep(1.56, 1.95, emitted)
			var point := Vector2(car_position(emitted, travelled, scroll) - 62.0, floor_y - 5.0 + lane * 10.0)
			if not clip.grow(39.0).has_point(point):
				continue
			halo(scenery.cemetery_art, canvas, clip, point, Vector2(70.0, 10.0),
				Color(1.0, 0.41, 0.13, 0.43 * fade))
			canvas.draw_line(point - Vector2(19.0, 0.0), point + Vector2(21.0, 0.0),
				Color(1.0, 0.52 + lane * 0.08, 0.19, 0.86 * fade), 1.9, true)
			var flame := point + Vector2(sin(emitted * 5.0 + lane) * 10.0, 0.0)
			var tongue := 13.0 + 10.0 * absf(sin(emitted * 18.0 + age * 8.0))
			fire.paint_flame(canvas, Transform2D.IDENTITY, flame, tongue, age * 27.0 + i * 2.15 + lane, fade)

func paint_time_flash(scenery, canvas: Node2D, clip: Rect2, at: Vector2, age: float) -> void:
	if age > 1.05 or not clip.grow(141.0).has_point(at):
		return
	var flash := exp(-age * 6.0)
	halo(scenery.cemetery_art, canvas, clip, at, Vector2(230.0, 119.0),
		Color(0.33, 0.66, 1.0, flash * 0.72))
	var expansion := 16.0 + age * 63.0
	var rays := PackedVector2Array()
	for i in range(21):
		var angle := TAU * float(i) / 20.0
		var radius := expansion + 4.0 * sin(angle * 8.0 + age * 25.0)
		rays.append(at + Vector2(cos(angle) * radius * 1.77, sin(angle) * radius * 0.65))
	canvas.draw_polyline(rays, Color(0.62, 0.87, 1.0, flash * 0.92), 2.3, true)
	for i in 9:
		var direction := Vector2.from_angle(i * 2.39)
		var position := at + direction * (18.0 + age * (68.0 + i * 8.0))
		if clip.has_point(position):
			canvas.draw_line(position, position + direction * 7.0, Color(0.76, 0.92, 1.0, flash), 1.65, true)

func paint_duel(art, canvas: Node2D, clip: Rect2, stage: Vector2, time: float) -> void:
	if not clip.grow(DUEL_MARGIN).has_point(stage):
		return
	var step := fposmod(time, DUEL_PERIOD) / DUEL_PERIOD
	var advance := smoothstep(0.08, 0.39, step) * (1.0 - smoothstep(0.56, 0.94, step))
	var fight := step > 0.32 and step < 0.67
	var spread := 89.0 - advance * 37.0
	var blue := stage - Vector2(spread, 2.0)
	var red := stage + Vector2(spread, 1.0)
	halo(art, canvas, clip, blue, Vector2(77.0, 10.0), Color(0.021, 0.020, 0.040, 0.82))
	halo(art, canvas, clip, red, Vector2(76.0, 10.0), Color(0.021, 0.020, 0.040, 0.82))
	halo(art, canvas, clip, blue + Vector2(27.0, -64.0), Vector2(89.0, 57.0), Color(0.26, 0.58, 1.0, 0.32))
	halo(art, canvas, clip, red - Vector2(29.0, 64.0), Vector2(86.0, 59.0), Color(1.0, 0.29, 0.36, 0.27))
	var blue_pose := 1 if fight else 0
	var red_pose := 3 if fight else 2
	paint_pose(canvas, knights, blue_pose, blue, KNIGHT_FEET[blue_pose], 0.27, Color("d3e2fa"), -0.03 * advance)
	paint_pose(canvas, knights, red_pose, red, KNIGHT_FEET[red_pose], 0.27, Color("ecd0d6"), 0.03 * advance)
	var strike := (step - 0.41) * DUEL_PERIOD
	if strike < 0.0 or strike > 0.17:
		return
	var cross := stage - Vector2(0.0, 72.0)
	var flash := exp(-strike * 24.0) * (1.0 - smoothstep(0.11, 0.17, strike))
	halo(art, canvas, clip, cross, Vector2(102.0, 89.0), Color(0.76, 0.77, 1.0, flash * 0.73))
	for i in 11:
		var ray := Vector2.from_angle(i * 2.4)
		var spark := cross + ray * (5.0 + strike * (78.0 + 12.0 * (i % 4)))
		canvas.draw_line(spark, spark + ray * 7.0, Color(0.83, 0.90, 1.0, flash * 0.91), 1.65, true)

func paint_broom_chase(art, canvas: Node2D, clip: Rect2, age: float) -> void:
	if age < 0.0 or age > 3.55:
		return
	var dive := smoothstep(1.12, 2.14, age)
	var rise := smoothstep(2.29, 3.22, age)
	var point := Vector2(1230.0 - 363.0 * age - 26.0 * age * age,
		clip.position.y + 75.0 + dive * 33.0 - rise * 58.0 + sin(age * 4.5) * 11.0)
	if not clip.grow(150.0).has_point(point):
		return
	var frame := 0 if age < 0.84 else (2 if age < 1.53 else (3 if age < 2.30 else 1))
	var pitch := -dive * 0.16 + rise * 0.33 + sin(age * 4.5) * 0.073
	paint_pose(canvas, broom, frame, point, CELL * 0.5, 0.27, Color("b5a8bc"), pitch, false, true)
	var ball := point + Vector2(-96.0 + sin(age * 5.0) * 11.0, -26.0 + sin(age * 6.8) * 19.0)
	var wing := 9.0 + sin(age * 46.0) * 7.0
	for side in [-1.0, 1.0]:
		canvas.draw_colored_polygon(PackedVector2Array([ball, ball + Vector2(side * 13.0, -wing),
			ball + Vector2(side * 21.0, -wing - 3.0), ball + Vector2(side * 10.0, 2.0)]), Color("f9e8b8"))
	halo(art, canvas, clip, ball, Vector2(34.0, 32.0), Color(1.0, 0.73, 0.27, 0.63))
	canvas.draw_circle(ball, 5.1, Color("e4a33a"), true, -1.0, true)
	canvas.draw_circle(ball + Vector2(-1.5, -1.7), 2.45, Color("fff9cf"), true, -1.0, true)

func paint_explorer(art, canvas: Node2D, clip: Rect2, age: float, sidewalk: float) -> void:
	if age < 0.0 or age > 4.4:
		return
	var runner_y := sidewalk + 1.0
	var travel := age * (267.0 + age * 39.0)
	var feet := Vector2(-185.0 + travel, runner_y)
	var roll := age * (301.0 + age * 34.0)
	var track := Vector2(-409.0 + roll, runner_y)
	if clip.grow(102.0).has_point(track):
		var radius := 64.0
		var rolling := roll / radius
		halo(art, canvas, clip, track, Vector2(125.0, 16.0), Color(0.013, 0.018, 0.033, 0.86))
		for i in 4:
			var kick := fposmod(age * 2.2 + float(i) * 0.26, 1.0)
			var dust := track - Vector2(39.0 + kick * 73.0, kick * 19.0 + 4.0)
			halo(art, canvas, clip, dust, Vector2(52.0, 21.0) * (1.0 + kick),
				Color(0.57, 0.52, 0.56, sin(kick * PI) * 0.30))
		paint_pose(canvas, explorer, 3, track - Vector2(0.0, radius + sin(rolling * 2.5) * 1.7),
			Vector2(224.0, 220.0), 0.32, Color("adb5d2"), rolling)
	if clip.grow(65.0).has_point(feet):
		var step := fposmod(travel / 59.0, 1.0)
		var frame := 2 if step > 0.68 else (0 if step < 0.35 else 1)
		var jump := maxf(0.0, sin((step - 0.65) / 0.35 * PI)) * 7.0 if frame == 2 else 0.0
		halo(art, canvas, clip, feet, Vector2(54.0, 9.0), Color(0.020, 0.019, 0.040, 0.74))
		paint_pose(canvas, explorer, frame, feet - Vector2(0.0, jump), EXPLORER_FEET[frame], 0.26,
			Color("d0b6a8"), sin(age * 14.0) * 0.021)

func paint_giant(scenery, canvas: Node2D, clip: Rect2, distance: float, time: float) -> void:
	var age := distance / PACE
	if age < 0.0 or age > 5.45:
		return
	var rise := smoothstep(0.0, 1.44, age) * (1.0 - smoothstep(3.46, 5.4, age))
	var base := Vector2(GIANT_HEAD_X + 202.0 - distance * 0.079, clip.end.y + 70.0 - rise * 155.0)
	if not clip.grow(238.0).has_point(base):
		return
	var frame := 0 if age < 0.86 else (1 if age < 2.30 else (2 if age < 3.13 else 3))
	var charge := smoothstep(1.35, 2.48, age) * (1.0 - smoothstep(2.88, 4.05, age))
	var tint := Color(0.43 + charge * 0.21, 0.53 + charge * 0.19, 0.69 + charge * 0.20,
		smoothstep(0.02, 0.51, rise))
	if charge > 0.02:
		halo(scenery.cemetery_art, canvas, clip, base + Vector2(98.0, -151.0),
			Vector2(257.0, 214.0), Color(0.21, 0.59, 1.0, 0.36 * charge))
	var tilt := sin(time * 1.7) * 0.017
	paint_pose(canvas, giant, frame, base, GIANT_BOTTOM, 0.88, tint, tilt, true)
	halo(scenery.cemetery_art, canvas, clip, base - Vector2(0.0, 16.0),
		Vector2(376.0, 95.0), Color(0.23, 0.35, 0.50, 0.24 * rise))
	var flash := smoothstep(2.31, 2.53, age) * (1.0 - smoothstep(2.72, 3.13, age))
	if flash > 0.001:
		var mouth := base + (Vector2(106.0, 137.0) - GIANT_BOTTOM).rotated(tilt) * 0.88
		paint_sky_breath(scenery, canvas, clip, mouth, age, flash)

func paint_sky_breath(scenery, canvas: Node2D, clip: Rect2, mouth: Vector2, age: float, flash: float) -> void:
	var breath := PackedVector2Array()
	for i in 9:
		var fraction := float(i) / 8.0
		var length := 285.0 * smoothstep(2.29, 2.63, age)
		var position := mouth - Vector2(length * fraction, (45.0 + fraction * 12.0) * fraction)
		position.y += sin(age * 34.0 + fraction * 13.0) * fraction * 5.1
		breath.append(position)
		if i % 2 == 0:
			halo(scenery.cemetery_art, canvas, clip, position, Vector2(119.0, 57.0),
				Color(0.23, 0.67, 1.0, flash * (0.45 - 0.21 * fraction)))
	canvas.draw_polyline(breath, Color(0.45, 0.83, 1.0, 0.64 * flash), 8.0, true)
	canvas.draw_polyline(breath, Color(0.79, 0.96, 1.0, 0.77 * flash), 2.6, true)

func paint_pose(canvas: Node2D, texture: Texture2D, cel: int, point: Vector2, pivot: Vector2,
		scale: float, tint: Color, tilt: float, fade_into_mist := false, reverse := false) -> void:
	if texture == null or tint.a < 0.004:
		return
	var source := Rect2(Vector2(cel % 2, floori(float(cel) / 2.0)) * CELL, CELL)
	canvas.draw_set_transform(point, tilt, Vector2(-scale if reverse else scale, scale))
	if fade_into_mist:
		var edge := Vector2(0.0, 284.0)
		var top := Rect2(source.position, Vector2(CELL.x, edge.y))
		canvas.draw_texture_rect_region(texture, Rect2(-pivot, top.size), top, tint)
		var end := Vector2(CELL.x, 362.0)
		var corners := PackedVector2Array([edge, Vector2(end.x, edge.y), end, Vector2(0.0, end.y)])
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		for corner in corners:
			points.append(corner - pivot)
			uv.append((source.position + corner) / texture.get_size())
		var clear := Color(tint, 0.0)
		canvas.draw_polygon(points, PackedColorArray([tint, tint, clear, clear]), uv, texture)
	else:
		canvas.draw_texture_rect_region(texture, Rect2(-pivot, CELL), source, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func halo(art, canvas: Node2D, clip: Rect2, at: Vector2, size: Vector2, color: Color) -> void:
	if color.a > 0.004:
		art.draw_clipped(canvas, art.mist_texture(), Rect2(at - size * 0.5, size),
			color, clip.position.x, clip.end.x)
