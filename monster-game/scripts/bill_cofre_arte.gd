extends RefCounted

const LID := preload("res://assets/art/bird_powers/bill/cofre_tampa.webp")
const BASE := preload("res://assets/art/bird_powers/bill/cofre_base.webp")
const WHEEL := preload("res://assets/art/bird_powers/bill/cofre_roda.webp")
const WIDTH := 216.0
const BASE_HEIGHT := 118.0
const LID_HEIGHT := 162.5
const GOLD := Color("ffcc68")
const CREAM := Color("fff0c2")
const INK := Color("170d24")
const EYE_LOCAL := Vector2(119.7, -87.0)

static func rig(foot: Vector2, age: float, reveal: float, meter: float) -> Dictionary:
	var breath := (3.6 + meter * 3.0) * (1.0 + sin(age * 6.2))
	var held_open := smoothstep(0.17, 0.41, reveal) * (1.0 - smoothstep(1.88, 2.43, reveal))
	var clench := sin(PI * smoothstep(0.0, 0.19, reveal)) * 19.0 if reveal >= 0.0 else 0.0
	var recoil := sin(maxf(0.0, reveal - 0.38) * 17.0) * held_open * (1.0 - smoothstep(0.4, 1.35, reveal))
	var gape := breath + 83.0 * held_open - clench + 10.0 * recoil
	var pivot := foot + Vector2(-WIDTH * 0.5, -96.0 - gape)
	var lean := sin(age * 4.1) * (0.022 + 0.032 * meter) - held_open * 0.133
	var stretch := Vector2(1.0 + clench * 0.002, 1.0 - clench * 0.004 + 0.105 * held_open)
	var lid := Transform2D(lean, stretch, 0.0, pivot)
	return {"lid": lid, "eye": lid * EYE_LOCAL, "gape": gape,
		"mouth": lid * Vector2(58.0, 12.0 + maxf(0.0, gape) * 0.20), "open": held_open}

static func paint(g, foot: Vector2, pose: Dictionary, age: float, reveal: float,
		wheel_phase: float, count: int, goal: int, gaze: Vector2) -> void:
	var c: Node2D = g.paint_target
	var base_box := Rect2(foot - Vector2(WIDTH * 0.5, BASE_HEIGHT), Vector2(WIDTH, BASE_HEIGHT))
	var open := float(pose.open)
	shadow(c, foot + Vector2(0, 1.5), WIDTH * 0.52, 0.68)
	for i in range(7):
		var p := fposmod(age * 1.1 + float(i) / 7.0, 1.0)
		var point := foot + Vector2(-98.0 - p * 100.0, -4.0 - p * 21.0 + sin(float(i) * 7.0) * 7.0)
		c.draw_circle(point, 4.0 + 13.0 * p, Color(0.67, 0.46, 0.38, 0.22 * (1.0 - p)), true, -1.0, true)
	if float(pose.gape) > 5.0:
		paint_mouth(c, foot, pose, age, reveal, open)
	c.draw_texture_rect(BASE, base_box, false)
	for x in [0.184, 0.823]:
		var wheel := base_box.position + base_box.size * Vector2(x, 0.760)
		c.draw_set_transform(wheel, wheel_phase)
		c.draw_texture_rect(WHEEL, Rect2(-23.0, -23.0, 46.0, 46.0), false)
	c.draw_set_transform_matrix(pose.lid)
	c.draw_texture_rect(LID, Rect2(0.0, -LID_HEIGHT, WIDTH, LID_HEIGHT), false)
	var eye_look := (Vector2(pose.eye).direction_to(gaze)) * (6.5 + open * 2.0)
	paint_eye(c, EYE_LOCAL, eye_look, age, open, float(count) / float(goal))
	c.draw_set_transform(Vector2.ZERO)

	if reveal < 0.0:
		g.text("%d/%d" % [count, goal], foot + Vector2(0, -31), 19, CREAM, true, true, 4)
	elif reveal < 1.08:
		var alpha := smoothstep(0.31, 0.52, reveal) * (1.0 - smoothstep(0.84, 1.08, reveal))
		g.text("+20", foot + Vector2(0, -26.0 - 16.0 * reveal), 26, Color(GOLD, alpha), true, true, 4)

static func paint_mouth(c: Node2D, foot: Vector2, pose: Dictionary, age: float, reveal: float, open: float) -> void:
	var lid: Transform2D = pose.lid
	var upper_left := lid * Vector2(8.0, -24.0)
	var upper_right := lid * Vector2(WIDTH - 11.0, -23.0)
	var lower_left := foot + Vector2(-WIDTH * 0.49, -BASE_HEIGHT * 0.75)
	var lower_right := foot + Vector2(WIDTH * 0.48, -BASE_HEIGHT * 0.73)
	var top_mid := (upper_left + upper_right) * 0.5
	var bottom_mid := (lower_left + lower_right) * 0.5
	var cavity := PackedVector2Array([upper_left, top_mid - Vector2(0, 6), upper_right,
		lower_right + Vector2(4, 5), bottom_mid + Vector2(0, 17), lower_left + Vector2(-3, 9)])
	c.draw_colored_polygon(cavity, Color("32112f"))
	c.draw_colored_polygon(PackedVector2Array([upper_left.lerp(upper_right, 0.08), top_mid,
		upper_right.lerp(upper_left, 0.08), lower_right.lerp(lower_left, 0.17),
		bottom_mid, lower_left.lerp(lower_right, 0.17)]), INK)
	for i in range(6):
		var x := float(i + 1) / 7.0
		var pull := upper_left.lerp(upper_right, x)
		var drop := lower_left.lerp(lower_right, x)
		var shine := 0.41 + 0.33 * sin(age * 7.0 + float(i) * 1.6)
		c.draw_line(pull, drop + Vector2(9.0 * sin(age * 3 + i), 0.0),
			Color(0.63, 0.22, 0.51, shine * (0.45 + open * 0.5)), 1.7 + float(i % 2), true)
	if open < 0.08: return
	var roots := bottom_mid + Vector2(6.0, -9.0)
	var tip := roots + Vector2(-127.0 - 14.0 * sin(age * 6.4), 13.0 - 26.0 * sin(age * 7.35)) * open
	var curve := PackedVector2Array()
	for i in range(9):
		var t := float(i) / 8.0
		curve.append(roots.lerp(tip, t) - Vector2(0, sin(t * PI) * (30.0 + 8.0 * sin(age * 5.8))))
	c.draw_polyline(curve, Color("1e0c27"), 20.0 * open + 4.0, true)
	c.draw_polyline(curve, Color("a64572"), 14.0 * open, true)
	c.draw_polyline(curve, Color("ee90ae"), 3.4 * open, true)
	c.draw_circle(tip, 8.0 * open, Color("c76089"), true, -1.0, true)
	for i in range(3):
		var t := float(i + 1) / 4.0
		var point := top_mid.lerp(bottom_mid, 0.48) + Vector2(-48.0 + i * 47.0, sin(t * TAU + age * 7.0) * 5.5)
		var amount := open * (0.45 + 0.55 * sin(age * 3.0 + i) ** 2)
		c.draw_circle(point, 5.5 * amount, Color(GOLD, amount), true, -1.0, true)
		c.draw_line(point - Vector2(0, 3.2) * amount, point + Vector2(0, 3.2) * amount, INK, 1.7, true)
	var burst := smoothstep(0.27, 0.44, reveal) * (1.0 - smoothstep(0.48, 0.97, reveal))
	if burst > 0.0:
		burst_lines(c, top_mid.lerp(bottom_mid, 0.52), reveal - 0.28, burst)

static func paint_eye(c: Node2D, eye: Vector2, direction: Vector2, age: float, open: float, meter: float) -> void:
	var phase := fposmod(age + 0.16, 2.2)
	var blink := 1.0 - (smoothstep(0.0, 0.095, phase) * (1.0 - smoothstep(0.095, 0.20, phase)))
	var height := clampf((0.63 + meter * 0.37 + open * 0.22) * blink, 0.08, 1.0)
	var scale := Vector2(1.0, height)
	c.draw_colored_polygon(ellipse(eye, Vector2(24.0, 22.0) * scale), Color("11071e"))
	c.draw_colored_polygon(ellipse(eye + Vector2(0, 0.9), Vector2(21.5, 19.5) * scale), Color("e6c7aa").lerp(Color("fff1c9"), meter))
	var iris := eye + Vector2(direction.x, direction.y * height)
	c.draw_colored_polygon(ellipse(iris, Vector2(11.1 + open * 1.9, 13.3) * scale), Color("723048"))
	c.draw_colored_polygon(ellipse(iris, Vector2(9.7 + open * 1.2, 11.9) * scale), GOLD.lerp(Color("ff6c68"), open * 0.67))
	var pupil := Vector2(1.9 + 1.8 * meter + 1.4 * open, 9.5 * height)
	c.draw_colored_polygon(ellipse(iris, pupil), INK)
	c.draw_circle(iris + Vector2(-4.0, -5.5 * height), 2.4 * height, Color("fff9db"), true, -1.0, true)
	c.draw_arc(eye, 25.1, PI * 0.72, PI * (0.72 + 1.58 * meter), 36, Color(GOLD, 0.65 * meter), 2.2, true)

static func ellipse(centre: Vector2, radius: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(26):
		points.append(centre + Vector2.from_angle(TAU * float(i) / 26.0) * radius)
	return points

static func shadow(c: Node2D, foot: Vector2, radius: float, alpha: float) -> void:
	c.draw_set_transform(foot, 0.0, Vector2(1.0, 0.19))
	c.draw_circle(Vector2.ZERO, radius, Color(INK, alpha), true, -1.0, true)
	c.draw_circle(Vector2.ZERO, radius * 1.16, Color(INK, alpha * 0.18), true, -1.0, true)
	c.draw_set_transform(Vector2.ZERO)

static func burst_lines(c: Node2D, at: Vector2, age: float, strength: float) -> void:
	for i in range(20):
		var angle := float(i) * 2.39996
		var reach := 22.0 + float(i % 4) * 18.0
		var point := at + Vector2.from_angle(angle) * reach * (0.65 + age * 3.0)
		point.y -= age * 19.0
		c.draw_line(point, point + Vector2.from_angle(angle) * (8.0 + float(i % 4) * 4.0),
			Color(GOLD if i % 3 > 0 else Color("f6a4f0"), strength * 0.8), 1.7, true)

static func paint_sack(g, entity: Dictionary) -> void:
	var point := Vector2(entity.x, entity.y) + Vector2(-18.0, -55.0)
	if entity.state == "capture":
		point += Vector2(17.0, -6.0)
	var age := float(entity.age)
	var c: Node2D = g.paint_target
	var swing := sin(age * 11.0) * 0.19
	var path := PackedVector2Array([Vector2(-6, -9), Vector2(-9, -17), Vector2(7, -17),
		Vector2(5, -9), Vector2(14, -4), Vector2(15, 7), Vector2(10, 12),
		Vector2(-10, 12), Vector2(-15, 6), Vector2(-13, -3), Vector2(-6, -9)])
	c.draw_set_transform(point, swing)
	c.draw_colored_polygon(path, Color("ad672e"))
	c.draw_polyline(path, Color("2a1729"), 2.4, true)
	c.draw_line(Vector2(-6, -9), Vector2(5, -9), CREAM, 2.1)
	c.draw_texture_rect(g.art.items[1], Rect2(-7, -5, 14, 14), false)
	c.draw_set_transform(Vector2.ZERO)

static func paint_coin(g, entity: Dictionary, bob: float) -> void:
	var c: Node2D = g.paint_target
	var airborne := float(g.runner.elapsed) < float(entity.get("pickup_after", 0.0))
	var age := float(entity.age)
	var size := 43.0 if not airborne else 33.0
	var turn := 0.72 + 0.28 * absf(cos(age * (18.0 if airborne else 5.3) + float(entity.bob)))
	var at := Vector2(entity.x, entity.y + bob * (0.0 if airborne else 0.66))
	c.draw_circle(at, size * 0.58, Color(0.83, 0.46, 1.0, 0.10), true, -1.0, true)
	c.draw_set_transform(at, 0.10 * sin(age * 4.0), Vector2(turn, 1.0))
	c.draw_texture_rect(g.art.items[1], Rect2(-Vector2.ONE * size * 0.5, Vector2.ONE * size), false)
	c.draw_set_transform(Vector2.ZERO)
	var spark := at + Vector2(cos(age * 5), sin(age * 5)) * (size * 0.61)
	c.draw_circle(spark, 2.8, Color("f9b1f1"), true, -1.0, true)
