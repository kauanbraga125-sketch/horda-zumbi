extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

const Art = preload("res://scripts/barao_art.gd")
const Street = preload("res://scripts/barao_suborno.gd")
const GOLD := Color("#ffc652")
const CREAM := Color("#fff0b8")
const INK := Color("#28172c")
const BEAK := Vector2(20, -22)

static func cast_point(point: Vector2, age: float) -> Vector2:
	var dive := smoothstep(.03, .28, age) * (1.0 - smoothstep(.70, 1.12, age))
	var recoil := sin(PI * smoothstep(.23, .47, age))
	return point + Vector2(69.0 * dive - 12.0 * recoil, -38.0 * dive + 9.0 * recoil)

static func paint_cast(g, point: Vector2, age: float, clock: float) -> void:
	var canvas: Node2D = g.paint_target
	var body := cast_point(point, age)
	var mouth := body + BEAK
	var frame := 12 if age < .11 else 13 if age < .26 else 14 if age < .71 else 15
	var growth := sin(PI * smoothstep(.05, .40, age))
	var blend := smoothstep(.85, 1.12, age)
	Art.paint_action(canvas, body, 82.0 + 8.0 * growth, frame, Color(1, 1, 1, 1 - blend))
	if blend > .01:
		Art.paint_idle(canvas, point, 82, clock, "", Color(1, 1, 1, blend))
	Art.paint_magic(canvas, mouth, 98.0, (age - .17) / .61)
	for i in range(19):
		var launch := .20 + float(i % 5) * .040
		var elapsed := age - launch
		var life := .47 + float(i % 4) * .092
		if elapsed <= 0.0 or elapsed >= life:
			continue
		var split := float(i) * .619
		var speed := 624.0 + sin(split * 2.38) * 194.0
		var rise := -126.0 + 20.0 * i
		var source := cast_point(point, launch) + BEAK
		var at := source + Vector2(speed * elapsed, rise * elapsed + 330.0 * elapsed * elapsed)
		var p := elapsed / life
		var alpha := 1.0 - smoothstep(.59, 1.0, p)
		coin(g, at, 13.0 + 6.0 * sin(p * PI), split + elapsed * 14.0, alpha)
		var tail := at - Vector2(speed * .022, (rise + 660.0 * elapsed) * .022)
		canvas.draw_line(tail, at, Color(GOLD, alpha * .43), 1.7, true)

static func paint_status(g, street, point: Vector2) -> void:
	if g.intro_left > 0 or g.runner.dead:
		return
	if street.on_street(g.runner):
		for payment in street.payments:
			paint_payment(g, point, street.age, payment)
	if street.used and not street.active():
		return
	var canvas: Node2D = g.paint_target
	var body := cast_point(point, street.age) if street.active() and street.age < 1.13 else point
	var centre := body + Vector2(-24, -49)
	var charge := float(street.collected) / Street.CHARGE_COINS
	if street.active():
		charge = clampf(1.0 - street.age / Street.DURATION, 0.0, 1.0)
	var lit: bool = (street.ready() and street.on_street(g.runner)) or street.active()
	var gleam := (.62 + .38 * sin(g.runner.elapsed * 8.0)) if lit else 0.0
	canvas.draw_circle(centre, 20 + 5.0 * gleam, Color(GOLD, .08 + .12 * gleam), true, -1.0, true)
	canvas.draw_circle(centre, 16.0, Color(INK, .92), true, -1.0, true)
	canvas.draw_arc(centre, 15.6, 0.0, TAU, 28, Color("#855734"), 2.0, true)
	if charge > .005:
		canvas.draw_arc(centre, 15.6, -PI / 2.0, -PI / 2.0 + TAU * charge, 32, GOLD, 2.8, true)
	if street.active():
		g.text(str(ceili(Street.DURATION - street.age)), centre + Vector2(0, 5), 15, CREAM, true, true, 1)
	else:
		coin(g, centre, 20.0, 0.0, 1.0 if lit else .76)
		if lit:
			star(canvas, centre + Vector2(13, -13), 6.0 + 2.8 * gleam, g.runner.elapsed, .9)
		else:
			g.text("%d/%d" % [street.collected, Street.CHARGE_COINS], centre + Vector2(0, 27), 11, CREAM, true, true, 1)

static func paint_payment(g, bird: Vector2, age: float, mark: Dictionary) -> void:
	var t := float(g.runner.elapsed) - float(mark.at)
	var target := Vector2(mark.point) - Vector2(float(g.runner.world_px), 0)
	var source := cast_point(bird, age) + BEAK
	var canvas: Node2D = g.paint_target
	var progress := smoothstep(0.0, .24, t)
	var alpha := 1.0 - smoothstep(.18, .40, t)
	if alpha > .01:
		var tail := maxf(0, progress - .49)
		var streak := PackedVector2Array()
		for i in range(13):
			var u := lerpf(tail, progress, i / 12.0)
			streak.append(source.lerp(target, u) - Vector2(0, 48.0 * sin(PI * u)))
		canvas.draw_polyline(streak, Color(GOLD, alpha * .17), 13.0, true)
		canvas.draw_polyline(streak, Color(CREAM, alpha * .79), 2.8, true)
		coin(g, streak[-1], 22.0, t * 20.0, alpha)
	Art.paint_magic(canvas, target, 101.0 if mark.soldier else 151.0, (t - .065) / .48)
	for i in range(7):
		var spread := Vector2.from_angle(i * TAU / 7.0 + .6)
		star(canvas, target + spread * (14.0 + 126.0 * t) - Vector2(0, 11.0 * t),
			lerpf(6.0, 2.0, t / .58), t + i, 1.0 - smoothstep(.16, .58, t))

static func paint_parked(g, vehicle: Dictionary) -> void:
	var t := float(g.runner.elapsed) - float(vehicle.barao_park_at)
	var turn := smoothstep(0.0, .48, t)
	var alpha := 1.0 - smoothstep(.37, Street.PARK_SECONDS, t)
	var size := Vector2(vehicle.width, vehicle.height)
	var facing := -1.0 if MonsterCatalog.VEHICLES[vehicle.kind].reverse else 1.0
	var canvas: Node2D = g.paint_target
	var foot := Vector2(vehicle.x, vehicle.y) + Vector2(55, -32) * turn
	var centre := foot - Vector2(0, size.y * .5 * (1.0 - .22 * turn))
	canvas.draw_set_transform(foot, 0.0, Vector2(size.x * .44, 6.0) * (1.0 - .20 * turn))
	canvas.draw_circle(Vector2.ZERO, 1.0, Color(INK, alpha * .5), true, -1.0, true)
	canvas.draw_set_transform(centre, lerpf(float(vehicle.tilt), -.085, turn), Vector2(facing, 1.0) * (1.0 - .22 * turn))
	ForegroundOutline.sprite(canvas, g.art.vehicle(vehicle.kind), Rect2(-size * 0.5, size),
		Color(1.0, .87 + .13 * turn, .61 + .39 * turn, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
	var brake := sin(PI * clampf(t / .72, 0, 1)) * alpha
	for i in range(5):
		var offset := Vector2(-float(i) * 14.0 - t * 49.0, -t * (16.0 + i * 7.0))
		canvas.draw_circle(foot + offset, 5.0 + t * 15.0, Color(.79, .61, .43, .25 * brake), true, -1.0, true)

static func paint_bag(g, bag: Dictionary) -> void:
	var canvas: Node2D = g.paint_target
	var age := float(g.runner.elapsed) - float(bag.barao_drop_at)
	var fall := smoothstep(0.0, .39, age)
	var hop := sin(PI * fall)
	var centre := Vector2(bag.x, bag.y) + Vector2(float(bag.barao_drop_offset) * (1.0 - fall), -46.0 * hop - 16.0 * (1.0 - fall))
	var turn := sin(age * 5.7) * .09 - .37 * (1.0 - fall)
	var shape := PackedVector2Array([Vector2(-7,-15),Vector2(-12,-26),Vector2(0,-24),Vector2(11,-27),
		Vector2(8,-15),Vector2(17,-7),Vector2(22,6),Vector2(20,17),Vector2(11,21),Vector2(-12,20),
		Vector2(-21,14),Vector2(-22,4),Vector2(-18,-7)])
	canvas.draw_set_transform(centre, turn)
	canvas.draw_colored_polygon(shape, Color("#a96528"))
	var edge := shape.duplicate()
	edge.append(shape[0])
	canvas.draw_polyline(edge, INK, 3.0, true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(-14,-6),Vector2(-7,-14),Vector2(2,-16),
		Vector2(11,-8),Vector2(14,9),Vector2(9,16),Vector2(-15,15),Vector2(-18,6)]), Color("#e6ab55"))
	canvas.draw_arc(Vector2(0, 0), 15.0, 2.36, 4.26, 12, Color("#ffd281"), 2.1, true)
	canvas.draw_line(Vector2(-8, -16), Vector2(8, -17), Color("#ffe188"), 3.4, true)
	canvas.draw_polyline(PackedVector2Array([Vector2(7, -17), Vector2(13, -12), Vector2(13, -5)]), Color("#5c351c"), 2.5, true)
	canvas.draw_texture_rect(g.art.items[1], Rect2(-10, -8, 21, 21), false, CREAM)
	canvas.draw_set_transform(Vector2.ZERO)
	star(canvas, centre + Vector2(21, -18), 4.3, age, .68 + .28 * sin(age * 9.0))

static func coin(g, point: Vector2, size: float, turn: float, alpha: float) -> void:
	var canvas: Node2D = g.paint_target
	var dimensions := Vector2(size, size)
	canvas.draw_set_transform(point, sin(turn * .66) * .23, Vector2(maxf(.20, absf(cos(turn))), 1))
	canvas.draw_texture_rect(g.art.items[1], Rect2(-dimensions * .5, dimensions), false, Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO)

static func star(canvas: Node2D, at: Vector2, radius: float, angle: float, alpha: float) -> void:
	var ray := Vector2.from_angle(angle) * radius
	var cross := ray.orthogonal() * .44
	canvas.draw_colored_polygon(PackedVector2Array([at-ray, at-cross, at+ray, at+cross]), Color(CREAM, alpha))
