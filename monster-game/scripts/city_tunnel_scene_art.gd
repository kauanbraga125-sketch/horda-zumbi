extends RefCounted

const GATE_X := 955.0
const GATE_FLOOR := 588.5
# The traced edges keep the moving ironwork inside the opening in the painted wall.
const ARCH := [Vector2(0, 189), Vector2(53, 226), Vector2(91, 269),
	Vector2(121, 317), Vector2(140, 376), Vector2(144, 416)]
const WINDOW := Vector2(947.6, 366.0)
const DIAL := Vector2(946.9, 282.2)

static func fog(canvas: Node2D, mist: Texture2D, time: float, open_air: bool) -> void:
	for i in 5:
		var x := fposmod(254.0 * i + time * (22.0 + 3.0 * i), 1660.0) - 210.0
		var y := (450.0 if open_air else 495.0) + 22.0 * (i % 3)
		var size := Vector2(365.0 + i * 21.0, 28.0 + i * 7.0)
		canvas.draw_texture_rect(mist, Rect2(Vector2(x, y), size), false, Color("9badca", 0.10))

static func rain(canvas: Node2D, time: float, open_air: bool) -> void:
	for i in 109:
		var speed := 559.0 + float(i % 12) * 38.0
		var x := fposmod(float(i * 137) - time * speed * 0.16, 1350.0) - 29.0
		var y := fposmod(float(i * 197) + time * speed, 757.0) - 21.0
		var length := 13.0 + float(i % 7) * 3.0
		canvas.draw_line(Vector2(x, y), Vector2(x - length * 0.16, y + length),
			Color("bdd0eb", 0.13 if open_air else 0.17), 0.84, true)
	for i in 9:
		var life := fposmod(time * (0.84 + i % 3 * 0.19) + i * 0.23, 1.0)
		var foot := Vector2(fposmod(float(i * 241 + 63), 1210.0), 604.0 + i % 4 * 22.0)
		ripple(canvas, foot, 3.0 + life * 15.0, Color("bed4e5", (1.0 - life) * 0.17))

# The belt sits behind the sideboard. The antenna and red button are atlas landmarks.
const GUARD_PIVOTS := [Vector2(286, 573), Vector2(899, 573), Vector2(245, 1180), Vector2(942, 1180)]
const BUTTONS := [Vector2(487, 441), Vector2(1090, 332), Vector2(552, 922), Vector2(1148, 1076)]
const HANDSET_LAMP := [Vector2(526, 409), Vector2(1121, 283), Vector2(591, 882), Vector2(1186, 1043)]

static func pose_at(age: float) -> int:
	if age < -4.55:
		return 0
	if age < -2.76:
		return 1
	if age < -1.42:
		return 3
	if age < -0.54:
		return 1
	if age < 0.76:
		return 2
	return 3

static func guard(canvas: Node2D, cab: Transform2D, rail: Rect2, atlas: Texture2D,
		mist: Texture2D, age: float, signal_power: float) -> void:
	var pose := pose_at(age)
	var cell := atlas.get_size() * 0.5
	var area := Rect2(Vector2(pose % 2, pose / 2) * cell, cell)
	var reach := smoothstep(-0.71, -0.23, age) - smoothstep(0.68, 0.92, age)
	var flinch := smoothstep(-2.87, -2.63, age) - smoothstep(-2.53, -1.75, age)
	var snap := sin(PI * smoothstep(-0.08, 0.26, age))
	var breath := sin(age * 3.7)
	var tilt := 0.013 * breath + reach * 0.042 - flinch * 0.064 + 0.027 * snap
	var belt := rail.position + Vector2(55.5 - reach * 1.75, 3.4 + 0.84 * breath - flinch * 1.9 + snap * 1.5)
	var joint := cab * Transform2D(tilt, Vector2.ONE * 0.197, 0.0, belt)
	var frame := joint.translated_local(-GUARD_PIVOTS[pose])
	canvas.draw_set_transform_matrix(frame)
	var tint := Color("f2e4d7")
	if pose == 2:
		press_thumb(canvas, atlas, frame, area, age, tint)
	else:
		canvas.draw_texture_rect_region(atlas, area, area, tint)
	var glow := smoothstep(-0.035, 0.015, age) * (1.0 - smoothstep(0.18, 0.49, age))
	if glow > 0.0:
		var centre: Vector2 = BUTTONS[pose]
		canvas.draw_texture_rect(mist, Rect2(centre - Vector2(78, 58), Vector2(156, 116)),
			false, Color("ff4428", 0.85 * glow))
		canvas.draw_circle(centre + Vector2(4, 1), 7.0, Color("fff2bc", glow), true, -1.0, true)
	var light := maxf(glow, signal_power)
	if light > 0.0:
		var point: Vector2 = HANDSET_LAMP[pose]
		canvas.draw_texture_rect(mist, Rect2(point - Vector2.ONE * 45, Vector2.ONE * 90),
			false, Color("ff5939", light * 0.78))
		canvas.draw_circle(point, 5.3, Color("ffce8a", light), true, -1.0, true)

static func press_thumb(canvas: Node2D, atlas: Texture2D, frame: Transform2D, cell: Rect2,
		age: float, tint: Color) -> void:
	# The distal joint is hinged separately so the press makes contact on the click frame.
	var thumb := Rect2(497, 854, 70, 61)
	for part in [Rect2(cell.position, Vector2(497, 288)), Rect2(567, 627, 60, 288),
			Rect2(497, 627, 70, 227), Rect2(0, 915, 627, 339)]:
		canvas.draw_texture_rect_region(atlas, part, part, tint)
	var joint := Vector2(504.0, 915.0)
	canvas.draw_circle(joint + Vector2(10, 1), 13.0, Color("362023"), true, -1.0, true)
	var down := smoothstep(-0.15, 0.0, age) - smoothstep(0.23, 0.41, age)
	var pivot := Transform2D(lerpf(-0.31, 0.042, down), joint).translated_local(-joint)
	canvas.draw_set_transform_matrix(frame * pivot)
	canvas.draw_texture_rect_region(atlas, thumb, thumb, tint)
	canvas.draw_set_transform_matrix(frame)

static func receiver(canvas: Node2D, mist: Texture2D, age: float, locked: bool) -> void:
	var fixture := Vector2(793.0, 467.0)
	var power := 0.12 if age < 0.0 else (0.91 if locked else 0.61 + 0.38 * cos(age * 17.2))
	for side in [-1, 1]:
		var lens := Vector2(GATE_X + side * (GATE_X - fixture.x), fixture.y)
		canvas.draw_circle(lens, 10.0, Color("14121a"), true, -1.0, true)
		canvas.draw_circle(lens, 8.3, Color("815638"), true, -1.0, true)
		canvas.draw_arc(lens, 7.7, PI, TAU, 16, Color("c69a66"), 1.2, true)
		canvas.draw_circle(lens, 6.4, Color("22111a"), true, -1.0, true)
		canvas.draw_circle(lens, 5.4, Color("310e15").lerp(Color("ff4f21"), power), true, -1.0, true)
		canvas.draw_texture_rect(mist, Rect2(lens - Vector2(32, 28), Vector2(64, 56)),
			false, Color("ff5127", power * 0.56))
		canvas.draw_circle(lens - Vector2(1.6, 1.6), 1.9, Color("ffd6a6", power), true, -1.0, true)

static func gate_edge(time: float, start: float, impact: float) -> float:
	var u := clampf((time - start) / (impact - start), 0.0, 1.0)
	var bounce := clampf((time - impact) / 0.16, 0.0, 1.0)
	return lerpf(179.0, GATE_FLOOR, u * u) - 4.0 * bounce * (1.0 - bounce) * 6.5

static func gate(canvas: Node2D, mist: Texture2D, iron: Texture2D, time: float,
		start: float, impact: float) -> void:
	var lower := gate_edge(time, start, impact)
	if lower < ARCH[0].y + 0.8:
		return
	# Clip the moving texture to the stone reveal. UVs stay on the grille, never on the wall.
	var outline := PackedVector2Array([Vector2(GATE_X, ARCH[0].y)])
	for i in range(1, ARCH.size()):
		var edge: Vector2 = ARCH[i]
		if edge.y >= lower:
			break
		outline.append(Vector2(GATE_X + edge.x, edge.y))
	outline.append(Vector2(GATE_X + arch_width(lower), lower))
	for i in range(outline.size() - 1, 0, -1):
		outline.append(Vector2(2.0 * GATE_X - outline[i].x, outline[i].y))
	var size := Vector2(347.0, 407.0)
	var top := Vector2(GATE_X - size.x * 0.5, lower - size.y + 2.0)
	var uv := PackedVector2Array()
	for point in outline:
		uv.append((point - top) / size)
	var fall := clampf((lower - 183.0) / 400.0, 0.0, 1.0)
	var shade := Color("797385").lerp(Color("e2d2be"), fall)
	canvas.draw_polygon(outline, PackedColorArray([shade]), uv, iron)
	if lower > GATE_FLOOR - 83.0:
		var width := 330.0
		canvas.draw_texture_rect(mist, Rect2(GATE_X - width * 0.5, GATE_FLOOR - 4.0, width, 12.0),
			false, Color("090711", 0.68 * smoothstep(500.0, GATE_FLOOR, lower)))
	var bounce := time - impact
	if bounce >= 0.0 and bounce < 0.50:
		gate_dust(canvas, mist, bounce)
		var shine := (1.0 - smoothstep(0.0, 0.49, bounce)) * 0.46
		canvas.draw_texture_rect(mist, Rect2(GATE_X - 57.0, lower - 225.0, 114.0, 118.0),
			false, Color("ffb65a", shine))

static func arch_width(height: float) -> float:
	for i in range(1, ARCH.size()):
		var a: Vector2 = ARCH[i - 1]
		var b: Vector2 = ARCH[i]
		if height <= b.y:
			return lerpf(a.x, b.x, clampf(inverse_lerp(a.y, b.y, height), 0.0, 1.0))
	return ARCH[-1].x

static func gate_dust(canvas: Node2D, mist: Texture2D, age: float) -> void:
	var life := 1.0 - smoothstep(0.0, 0.5, age)
	for i in 10:
		var x := GATE_X + (i - 4.5) * (24.0 + age * 24.0)
		var y := GATE_FLOOR - age * (34.0 + 8.0 * (i % 3))
		canvas.draw_texture_rect(mist, Rect2(x - 37, y - 13, 74, 26), false, Color("c4a495", life * 0.28))
	for i in 12:
		var direction := -1.0 if i % 2 == 0 else 1.0
		var point := Vector2(GATE_X + i * 20.0 - 110.0 + age * 86.0 * direction,
			GATE_FLOOR - age * (57.0 + i % 4 * 34.0) + 262.0 * age * age)
		if point.y < GATE_FLOOR:
			canvas.draw_line(point, point + Vector2(-6.5 * direction, 4.0), Color("ffbf78", life * life), 1.6, true)

static func tower(canvas: Node2D, mist: Texture2D, time: float, switch_time: float, bell_time: float) -> void:
	var bell_age := maxf(0.0, time - bell_time)
	var pulse := (1.0 - smoothstep(0.0, 1.16, bell_age)) * smoothstep(bell_time - 0.10, bell_time + 0.03, time)
	canvas.draw_texture_rect(mist, Rect2(DIAL - Vector2(79, 78), Vector2(158, 156)),
		false, Color("ffca8f", pulse * 0.25))
	canvas.draw_arc(DIAL, 45.0, 0.0, TAU, 62, Color("ffe2aa", pulse * 0.65), 1.7, true)
	if pulse > 0.01:
		for i in 4:
			var point := Vector2(261.0 + i * 184.0, 618.0 + i % 2 * 20.0)
			ripple(canvas, point, 7.0 + bell_age * 126.0, Color("c1d1ec", pulse * 0.25))
	var lit := smoothstep(switch_time, switch_time + 0.16, time)
	if lit <= 0.0:
		return
	var flicker := lit * (0.89 + 0.11 * sin(time * 13.0) * exp(-maxf(0.0, time - switch_time) * 2.8))
	canvas.draw_texture_rect(mist, Rect2(WINDOW - Vector2(32, 13), Vector2(64, 113)),
		false, Color("ffab67", flicker * 0.33))
	var glass := PackedVector2Array([WINDOW + Vector2(0, 1), WINDOW + Vector2(7.6, 15.0),
		WINDOW + Vector2(8.0, 80.0), WINDOW + Vector2(-7.9, 80.0), WINDOW + Vector2(-7.6, 15.0)])
	canvas.draw_colored_polygon(glass, Color("edab65", flicker * 0.92))
	canvas.draw_texture_rect(mist, Rect2(WINDOW + Vector2(-7, 24), Vector2(14, 54)), false, Color("fff2bb", flicker * 0.67))
	var crossing := smoothstep(switch_time + 0.41, switch_time + 1.45, time)
	var silhouette_x := WINDOW.x - 15.5 + crossing * 31.0
	var left := maxf(WINDOW.x - 7.7, silhouette_x - 5.1)
	var right := minf(WINDOW.x + 7.7, silhouette_x + 5.1)
	if right > left:
		var head := clampf(silhouette_x, left, right)
		var dark := Color("221927", flicker)
		var shape := PackedVector2Array([Vector2(left, WINDOW.y + 79), Vector2(left, WINDOW.y + 48),
			Vector2(clampf(head - 3.1, left, right), WINDOW.y + 45.3),
			Vector2(clampf(head - 2.3, left, right), WINDOW.y + 37.0), Vector2(head, WINDOW.y + 33.0),
			Vector2(clampf(head + 2.8, left, right), WINDOW.y + 38.0), Vector2(right, WINDOW.y + 50),
			Vector2(right, WINDOW.y + 79)])
		canvas.draw_colored_polygon(shape, dark)
	var leading := Color("38303b", 0.98)
	canvas.draw_line(WINDOW + Vector2(0, 17), WINDOW + Vector2(0, 80), leading, 1.7, true)
	for row in 5:
		var line_y := 20.0 + row * 12.0
		canvas.draw_line(WINDOW + Vector2(-7.9, line_y), WINDOW + Vector2(0, line_y + 5.5), leading, 0.9, true)
		canvas.draw_line(WINDOW + Vector2(0, line_y + 5.5), WINDOW + Vector2(7.9, line_y), leading, 0.9, true)
	canvas.draw_polyline(glass, Color("342b34"), 1.2, true)

static func ripple(canvas: Node2D, center: Vector2, radius: float, tint: Color) -> void:
	var line := PackedVector2Array()
	for i in range(21):
		var angle := float(i) / 20.0 * TAU
		line.append(center + Vector2(cos(angle), sin(angle) * 0.20) * radius)
	canvas.draw_polyline(line, tint, 1.5, true)

# The same interrupted transmission appears twice. Sync lens, antenna and subtitles.
static func transmission(age: float) -> float:
	if age < 0.0 or age >= 2.16:
		return 0.0
	var carrier := smoothstep(0.0, 0.05, age) * (1.0 - smoothstep(1.81, 2.16, age))
	var power := 0.32 + 0.08 * sin(age * 79.0)
	for tick in [0.17, 0.36, 0.72, 1.00, 1.50]:
		if age >= tick:
			power += 0.73 * exp(-10.0 * (age - tick))
	return minf(power, 1.0) * carrier

static func window_shot(canvas: Node2D, mist: Texture2D, time: float, close_radio: bool, signal_age: float) -> void:
	var lamp := Vector2(1104, 125) if close_radio else Vector2(959, 108)
	var power := transmission(signal_age)
	var dim := smoothstep(-0.30, 0.00, signal_age) * (0.65 + 0.35 * power)
	var flutter := sin(time * 12.0) * 0.06 + sin(time * 38.0) * 0.025
	var room := Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))
	canvas.draw_rect(room, Color("090f25", dim * 0.57))
	canvas.draw_texture_rect(mist, Rect2(lamp - Vector2(246, 127), Vector2(492, 254)),
		false, Color("ffb349", (0.35 + flutter) * (1.0 - dim)))
	# Rain beads gather and then run down the glass at different rates.
	for i in 59:
		var seed_x := fposmod(i * 317.3, 1280.0)
		var period := 1.53 + (i % 9) * 0.39
		var t := fposmod(time / period + i * 0.276, 1.0)
		var height := 47.0 + i % 6 * 43.0
		var travel := pow(t, 2.4)
		var drop := Vector2(seed_x + sin(t * 13.0) * 0.87, fposmod(i * 559.7, 730.0) - 64 + travel * height)
		var alpha := sin(PI * t) * (0.33 if i % 3 == 0 else 0.20)
		if drop.x > 541 and drop.x < 790:
			alpha *= 0.32
		canvas.draw_line(drop, drop - Vector2(0.6, height * travel * 0.52), Color("b1d5fb", alpha * 0.37), 1.24, true)
		canvas.draw_circle(drop, 1.4 + 0.4 * (i % 3), Color("416482", alpha), true, -1.0, true)
		canvas.draw_circle(drop + Vector2(-0.4, 0.7), 0.84, Color("effdff", alpha * 2.1), true, -1.0, true)
	if close_radio:
		var led := Vector2(798.6, 149.3)
		canvas.draw_texture_rect(mist, Rect2(led - Vector2(83, 74), Vector2(166, 148)),
			false, Color("ff280b", power * 0.87))
		canvas.draw_circle(led, 13.5, Color("ff3216", power), true, -1.0, true)
		canvas.draw_circle(led - Vector2(1.5, 2.8), 7.1, Color("fff698", power), true, -1.0, true)
		if power > 0.0:
			canvas.draw_texture_rect(mist, Rect2(led - Vector2(164, 4), Vector2(328, 8)), false, Color("ff8060", power * 0.66))
