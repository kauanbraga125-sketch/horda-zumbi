extends RefCounted
## Shared lines for the drawing on the asphalt and the moving paper figures.

enum Sketch { PEOPLE, CAR, PLANE }

const INK := Color("#39dac8")
const EDGE := Color("#0b2635")
const SHINE := Color("#dcfff0")
const PAPER := Color("#254748")
const CAR_WIDTH := 184.0
const WING := Vector2(-23, 22)
const CAR := [
	[Vector2(-93,-20), Vector2(-88,-40), Vector2(-62,-47), Vector2(-47,-69),
		Vector2(-19,-79), Vector2(37,-72), Vector2(61,-45), Vector2(84,-39),
		Vector2(93,-29), Vector2(92,-19), Vector2(78,-14), Vector2(-79,-14),
		Vector2(-93,-20)],
	[Vector2(-55,-47), Vector2(-40,-65), Vector2(-16,-71), Vector2(31,-66),
		Vector2(50,-47), Vector2(16,-45), Vector2(-55,-47)],
	[Vector2(-11,-70), Vector2(-10,-46)],
	[Vector2(18,-68), Vector2(19,-45)],
	[Vector2(-28,-36), Vector2(-13,-35)],
	[Vector2(20,-36), Vector2(34,-35)],
	[Vector2(74,-33), Vector2(91,-29)],
]
const PLANE := [
	[Vector2(-117,-10), Vector2(-89,-20), Vector2(-105,-58), Vector2(-88,-53),
		Vector2(-57,-27), Vector2(42,-23), Vector2(63,-38), Vector2(85,-32),
		Vector2(94,-16), Vector2(111,-11), Vector2(117,-2), Vector2(107,9),
		Vector2(61,17), Vector2(-38,15), Vector2(-86,4), Vector2(-117,-10)],
	[Vector2(19,-6), Vector2(-55,35), Vector2(-39,43), Vector2(-20,39), Vector2(65,7)],
	[Vector2(51,-23), Vector2(63,-32), Vector2(81,-28), Vector2(91,-14), Vector2(58,-12), Vector2(51,-23)],
	[Vector2(-70,-5), Vector2(-87,13), Vector2(-105,9), Vector2(-88,-8)],
	[Vector2(118,-2), Vector2(124,-2)],
]
const WHEELS := [Vector2(-58,-15), Vector2(55,-16)]

static func ring(radius: Vector2, phase: float, count: int = 12) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(count + 1):
		var angle := float(i) / count * TAU
		points.append(Vector2.from_angle(angle).rotated(phase) * radius * (1.0 + .065 * sin(angle * 3.0)))
	return points

static func person_template() -> Array:
	var head := ring(Vector2(12, 13), -.13)
	for i in head.size():
		head[i] += Vector2(2, -66)
	return [head, [Vector2(0,-53),Vector2(-2,-25),Vector2(-15,-3),Vector2(-7,0)],
		[Vector2(-2,-25),Vector2(13,-3),Vector2(19,-2)],
		[Vector2(-1,-45),Vector2(-19,-35),Vector2(-24,-39)],
		[Vector2(-1,-45),Vector2(15,-38),Vector2(22,-46)]]

static func on_asphalt(point: Vector2) -> Vector2:
	return Vector2(point.x + point.y * .28, point.y * .34)

static func trace(kind: int) -> Dictionary:
	var paths: Array = []
	match kind:
		Sketch.PEOPLE:
			for x in [-51.0, 50.0]:
				for path in person_template():
					var shifted := PackedVector2Array()
					for point in path:
						shifted.append(Vector2(point) + Vector2(x, 0))
					paths.append(shifted)
		Sketch.CAR:
			paths = CAR.duplicate()
			for center in WHEELS:
				var tire := ring(Vector2(15, 16), .4)
				for i in tire.size():
					tire[i] += center
				paths.append(tire)
		Sketch.PLANE:
			paths = PLANE.duplicate()

	var pieces: Array[Dictionary] = []
	var length := 0.0
	for path in paths:
		var last := on_asphalt(path[0])
		if not pieces.is_empty():
			length = add_piece(pieces, pieces[-1].b, last, length, false)
		for index in range(1, path.size()):
			var current := on_asphalt(path[index])
			length = add_piece(pieces, last, current, length, true)
			last = current
	return {"pieces": pieces, "length": length}

static func add_piece(pieces: Array[Dictionary], a: Vector2, b: Vector2, start: float, inked: bool) -> float:
	var weight := a.distance_to(b) * (1.0 if inked else .29)
	if weight < .01:
		return start
	pieces.append({"a": a, "b": b, "length": weight, "start": start, "inked": inked})
	return start + weight

static func trace_tip(layout: Dictionary, progress: float) -> Vector2:
	var distance: float = float(layout.length) * clampf(progress, 0, 1)
	for piece in layout.pieces:
		if distance <= float(piece.start) + float(piece.length):
			return Vector2(piece.a).lerp(piece.b, clampf((distance - float(piece.start)) / float(piece.length), 0, 1))
	return layout.pieces[-1].b

static func paint_trace(canvas: Node2D, layout: Dictionary, progress: float, opacity: float) -> void:
	var distance := float(layout.length) * clampf(progress, 0, 1)
	for piece in layout.pieces:
		if distance <= float(piece.start):
			break
		if piece.inked:
			var position := Vector2(piece.a).lerp(piece.b, minf(1, (distance - float(piece.start)) / float(piece.length)))
			line(canvas, PackedVector2Array([piece.a, position]), 3.1, opacity)

static func line(canvas: Node2D, points: PackedVector2Array, width: float, alpha: float) -> void:
	canvas.draw_polyline(points, Color(EDGE, alpha * .82), width + 4.2, true)
	canvas.draw_polyline(points, Color(INK, alpha * .26), width + 2.0, true)
	canvas.draw_polyline(points, Color(INK, alpha * .97), width, true)
	canvas.draw_polyline(points, Color(SHINE, alpha * .61), maxf(1.0, width * .38), true)

static func polygon(canvas: Node2D, points: Array, opacity: float) -> void:
	var contour := PackedVector2Array(points)
	contour.remove_at(contour.size() - 1)
	canvas.draw_colored_polygon(contour, Color(PAPER, opacity * .77))
	line(canvas, PackedVector2Array(points), 3.4, opacity)

static func paint_car(canvas: Node2D, spin: float, opacity: float) -> void:
	polygon(canvas, CAR[0], opacity)
	for i in range(1, CAR.size()):
		line(canvas, PackedVector2Array(CAR[i]), 2.3, opacity)
	for i in WHEELS.size():
		var center: Vector2 = WHEELS[i]
		var outline := ring(Vector2(13, 16) if i == 0 else Vector2(16, 13), spin + i * .8)
		for j in outline.size():
			outline[j] = outline[j].rotated(spin) + center
		canvas.draw_circle(center, 13, Color(EDGE, opacity * .86), true, -1, true)
		line(canvas, outline, 3.2, opacity)
		var spoke := Vector2.from_angle(spin + i) * 9
		line(canvas, PackedVector2Array([center - spoke, center + spoke]), 1.9, opacity)
	for x in [-38.0, -16.0, 4.0, 29.0]:
		canvas.draw_circle(Vector2(x, -55), 3.6, Color(SHINE, opacity * .84), true, -1, true)

static func paint_plane(canvas: Node2D, spin: float, opacity: float) -> void:
	polygon(canvas, PLANE[0], opacity)
	for i in range(1, PLANE.size()):
		line(canvas, PackedVector2Array(PLANE[i]), 3.0, opacity)
	for x in [-62.0, -42.0, -22.0, -2.0, 18.0, 38.0]:
		canvas.draw_circle(Vector2(x, -11), 3.0, Color(SHINE, opacity * .81), true, -1, true)
	var prop := Vector2(123, -3)
	var blade := Vector2(7.2 * cos(spin), 25.0 * sin(spin))
	canvas.draw_arc(prop, 24, -.9, .9, 12, Color(INK, opacity * .37), 1.8, true)
	line(canvas, PackedVector2Array([prop - blade, prop, prop + blade]), 2.6, opacity)

static func paint_person(canvas: Node2D, stride: float, variant: int, flying: float, alpha: float) -> void:
	var agitation := sin(stride)
	var tip := sin(stride * 2) * 2.3
	var afloat := clampf(flying, 0, 1)
	var head := Vector2(3 + agitation * 1.8, -64 + tip)
	var torso := Vector2(-1, -28 + tip)
	var shoulder := head + Vector2(-1, 16)
	var cap := ring(Vector2(11.4, 12.6), -.11)
	for i in cap.size():
		cap[i] += head
	canvas.draw_circle(head, 10.7, Color(EDGE, alpha * .88), true, -1, true)
	line(canvas, cap, 2.9, alpha)
	canvas.draw_circle(head + Vector2(4, -3), 1.55, Color(SHINE, alpha), true, -1, true)
	line(canvas, PackedVector2Array([head + Vector2(4, 4), head + Vector2(8, 3)]), 1.5, alpha)
	if variant % 3 == 1:
		line(canvas, PackedVector2Array([head + Vector2(-13,-9),head + Vector2(-9,-18),
			head + Vector2(2,-18),head + Vector2(7,-10),head + Vector2(16,-9)]), 2.1, alpha)
	elif variant % 3 == 2:
		line(canvas, PackedVector2Array([head + Vector2(-11,-4),head + Vector2(-19,2),head + Vector2(-15,10)]), 2.1, alpha)
	line(canvas, PackedVector2Array([shoulder, torso]), 3.2, alpha)
	for side in [-1.0, 1.0]:
		var cycle := stride + (PI if side < 0 else 0.0)
		var spread := sin(cycle)
		var shoe := Vector2(spread * 16 + 4, -maxf(cos(cycle), 0) * 13).lerp(Vector2(side * 8 + agitation * 5, -1 + side * 3), afloat)
		var knee := torso.lerp(shoe, .47) + Vector2(7, -1)
		line(canvas, PackedVector2Array([torso, knee, shoe, shoe + Vector2(6, -1)]), 2.65, alpha)
		var elbow := shoulder + Vector2(-spread * 10, 12).lerp(Vector2(side * 13, 8), afloat)
		var hand := elbow + Vector2(8, -9).lerp(Vector2(side * 5, -19), afloat)
		line(canvas, PackedVector2Array([shoulder, elbow, hand]), 2.55, alpha)

static func paint_chute(canvas: Node2D, open: float, sway: float, alpha: float) -> void:
	var top := Vector2(sway, -99)
	var dome := PackedVector2Array()
	for index in range(14):
		var angle := PI * index / 13.0
		dome.append(top + Vector2(-cos(angle) * 27.0 * open, -sin(angle) * (9 + 13 * open)))
	canvas.draw_colored_polygon(dome, Color(PAPER, alpha * .90))
	line(canvas, dome, 2.9, alpha)
	line(canvas, PackedVector2Array([dome[0],top + Vector2(-12, -1),top + Vector2(5,-4),top + Vector2(12,-1),dome[-1]]), 2.35, alpha)
	for side in [-1.0, 1.0]:
		line(canvas, PackedVector2Array([top + Vector2(side * 25 * open, 0),Vector2(side * 11,-57)]), 1.65, alpha * .86)

static func splash(canvas: Node2D, point: Vector2, progress: float, seed: int, size: float) -> void:
	var alpha := 1.0 - smoothstep(.13, 1.0, progress)
	for i in range(11):
		var angle := float(i) * TAU / 11.0 + seed * .87
		var axis := Vector2.from_angle(angle)
		var distance := size * lerpf(.11, 1.0, progress) * (.62 + .37 * absf(sin(i * 2.8 + seed)))
		var at := point + axis * distance + Vector2(0, 18 * progress * progress)
		var tip := axis * (1.5 + (i % 3) * 1.7) * (1.1 - progress * .45)
		var side := tip.orthogonal() * .61
		canvas.draw_colored_polygon(PackedVector2Array([at-tip, at-side, at+tip, at+side]),
			Color(SHINE if i % 4 == 0 else INK, alpha * .92))
