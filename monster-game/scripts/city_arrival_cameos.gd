extends RefCounted

const FX = preload("res://scripts/city_arrival_fx.gd")
const CELL := Vector2(224, 224)
const BASE := Vector2(0.5, 0.86)
const STREET := Rect2(0, 0, 2172, 724)
const TRICYCLE_PASS := Rect2(521, 0, 590, 585)
const ARCH_LEFT := Vector2(1263, 507)
const ARCH_CENTER := Vector2(1425, 536)
const ARCH_RIGHT := Vector2(1612, 528)
const ARCADE_PAVEMENT := 555.0
const HAND_ORANGE := 9
const HAND_TOUCH := 6.56
const GHOST_ORANGE := 13
const GHOST_PULL := 9.05
const GHOST_BITE := 9.35
const DRAIN := Vector2(1647, 628)
const BALLOON_POP := 17.83

var tricycle: Texture2D
var hand: Texture2D
var slime: Texture2D
var dog: Texture2D
var clown: Texture2D

func load_art(art, root: String) -> void:
	var folder := root + "parodias/"
	tricycle = art.landscape(folder + "triciclo")
	hand = art.landscape(folder + "mao")
	slime = art.landscape(folder + "gosma")
	dog = art.landscape(folder + "cachorro")
	clown = art.landscape(folder + "palhaco")

func claimed_fruit(time: float) -> Array[int]:
	var claimed: Array[int] = []
	if time >= HAND_TOUCH:
		claimed.append(HAND_ORANGE)
	if time >= GHOST_PULL:
		claimed.append(GHOST_ORANGE)
	return claimed

func paint_sidewalk(game, shot: Transform2D, time: float, alpha: float) -> void:
	var cycle := (time - 1.89) / 3.56
	if cycle > 0.0 and cycle < 1.0:
		var distance := 651.0 * (0.18 * smoothstep(0.0, 1.0, cycle) + 0.82 * cycle)
		var foot := Vector2(489.0 + distance, 566.0 - 8.0 * smoothstep(0.76, 1.0, cycle))
		var cels := posmod(floori(distance * 8.0 / 86.0), 8)
		var scale := shot.x.length()
		var visible := smoothstep(533.0, 576.0, foot.x) * (1.0 - smoothstep(1065.0, 1111.0, foot.x))
		game.cemetery_view.halo(game, shot * (foot + Vector2(1, 2)), Vector2(83, 10) * scale,
			Color(0.025, 0.018, 0.042, 0.72 * visible * alpha))
		paint_cel(game.paint_target, shot, tricycle, cels, foot, Vector2(102, 102),
			Color("d4c2b8", alpha), TRICYCLE_PASS)
	paint_doorway(game, shot, time - 10.03, ARCH_LEFT, ARCH_CENTER, 1.15, true, alpha)
	paint_doorway(game, shot, time - 11.41, ARCH_RIGHT, ARCH_CENTER, 0.95, false, alpha)

func paint_doorway(game, shot: Transform2D, time: float, entry: Vector2, exit: Vector2,
		duration: float, dog_first: bool, alpha: float) -> void:
	var trailing := 0.18
	if time < 0.0 or time >= duration + trailing:
		return
	var direction := signf(exit.x - entry.x)
	var extent := Vector2(74.0, 74.0)
	var corridor := Rect2(minf(entry.x, exit.x), 394,
		absf(exit.x - entry.x), 194)
	var canvas: Node2D = game.paint_target
	for runner in 2:
		var dog_running := (runner == 0) == dog_first
		var age := time - runner * trailing
		if age < 0.0 or age > duration:
			continue
		var u := age / duration
		# Run down to the paving in front of the flower boxes, then back behind the next jamb.
		var point := entry.lerp(exit, u)
		point.x += direction * lerpf(-33.0, 34.0, u)
		point.y = lerpf(entry.y, ARCADE_PAVEMENT, smoothstep(0.06, 0.33, u))
		point.y = lerpf(point.y, exit.y, smoothstep(0.72, 0.97, u))
		var reveal := smoothstep(0.04, 0.22, u) * (1.0 - smoothstep(0.80, 0.99, u))
		var gait := posmod(floori(age * 16.0), 6)
		if dog_running:
			var step: float = [2.0, 0.0, 1.8, 4.7, 5.5, 1.1][gait]
			if u > 0.78 and u < 0.91 and dog_first:
				gait = 6
				step = 0.0
			game.cemetery_view.halo(game, shot * (point + Vector2(0, 1)), Vector2(58, 7) * shot.x.length(),
				Color(0.033, 0.028, 0.055, 0.46 * reveal * alpha))
			paint_cel(canvas, shot, dog, gait, point - Vector2(0, step), extent,
				Color("a7a8b2", alpha * 0.93), corridor, direction < 0)
		else:
			var swing := sin(age * 24.0)
			var drift := point + Vector2(-direction * 2.0 * swing, -9.0 - 4.5 * swing)
			paint_cel(canvas, shot, dog, 7, drift, extent * Vector2(0.82 + 0.055 * swing, 1.0 - 0.08 * swing),
				Color("aec1cb", alpha * 0.86), corridor, direction < 0)

func paint_ghost(game, shot: Transform2D, cart: Vector2, time: float, alpha: float) -> void:
	const ENTER := 8.26
	const FLY := 9.80
	const LEAVE := 11.48
	if time < ENTER or time >= LEAVE:
		return
	var canvas: Node2D = game.paint_target
	var fruit := FX.fruit_position(cart, GHOST_PULL, GHOST_ORANGE)
	var approach := smoothstep(ENTER, GHOST_PULL + 0.12, time)
	var launch := clampf((time - FLY) / (LEAVE - FLY), 0.0, 1.0)
	var rocking := sin((time - ENTER) * 11.8)
	var gulp := sin(PI * clampf((time - GHOST_BITE) / 0.42, 0.0, 1.0))
	var foot := Vector2(871.0, 522.0).lerp(fruit + Vector2(-37.0, 3.0), approach)
	foot += Vector2(356.0 * pow(launch, 1.19), 5.0 * rocking * (1.0 - approach) - 14.0 * gulp)
	foot.y -= 251.0 * launch + 64.0 * sin(PI * launch)
	var size := lerpf(106.0, 68.0, launch)
	var phase := posmod(floori((time - ENTER) * 13.0), 4)
	if time >= FLY:
		phase = 7 if launch < 0.28 or phase in [1, 3] else phase
	elif time >= GHOST_BITE:
		phase = 5 if time < GHOST_BITE + 0.20 else 6
	elif time >= GHOST_PULL - 0.09:
		phase = 4
	var visibility := smoothstep(ENTER, ENTER + 0.27, time) * (1.0 - smoothstep(11.19, LEAVE, time))
	for i in 5:
		var age := fposmod((time - ENTER) * (1.30 + i * 0.083) + i * 0.241, 1.0)
		var drop := foot + Vector2(-36.0 - age * (27.0 + i * 4.0), -17.0 + age * age * (31.0 + i * 6.0))
		canvas.draw_circle(shot * drop, (1.2 + 2.3 * (1.0 - age)) * shot.x.length(),
			Color(0.36, 0.85, 0.48, 0.73 * (1.0 - age) * visibility * alpha), true, -1.0, true)
	var tint := Color("a9dbbf").lerp(Color("92bcc5"), launch * 0.65)
	tint.a = alpha * visibility * 0.89
	paint_cel(canvas, shot, slime, phase, foot, Vector2(size * (1.0 + 0.06 * gulp), size), tint)
	if time >= GHOST_PULL and time < GHOST_BITE:
		var drawn_in := smoothstep(GHOST_PULL, GHOST_BITE, time)
		var mouth := foot + Vector2(size * 0.205, -size * 0.38)
		var p := fruit.lerp(mouth, drawn_in) + Vector2(-13, 3) * sin(drawn_in * PI)
		FX.paint_orange(canvas, shot * p, FX.fruit_radius(GHOST_ORANGE) * shot.x.length(),
			alpha * (1.0 - smoothstep(0.83, 1.0, drawn_in)))

func paint_near(game, shot: Transform2D, cart: Vector2, time: float, alpha: float) -> void:
	paint_hand(game, shot, cart, time, alpha)
	paint_drain(game, shot, time, alpha)

func paint_hand(game, shot: Transform2D, cart: Vector2, time: float, alpha: float) -> void:
	const ENTER := 5.06
	const LEAVE := 8.64
	if time < ENTER or time >= LEAVE:
		return
	var fruit := FX.fruit_position(cart, HAND_TOUCH, HAND_ORANGE)
	var approach := smoothstep(ENTER, HAND_TOUCH - 0.08, time)
	var rolling := smoothstep(HAND_TOUCH, LEAVE - 0.04, time)
	var contact := sin(PI * clampf((time - HAND_TOUCH) / 0.24, 0.0, 1.0))
	var foot := Vector2(882.0, 611.0).lerp(fruit + Vector2(-28.0, 2.0), approach)
	foot += Vector2(175.0 * rolling, 56.0 * smoothstep(0.27, 1.0, rolling))
	var phase := posmod(floori((foot.x - 882.0) * 6.0 / 43.0), 6)
	var near := smoothstep(ENTER, ENTER + 0.23, time)
	if time >= HAND_TOUCH - 0.19 and time < HAND_TOUCH + 0.03:
		phase = 6
	elif contact > 0.12:
		phase = 7
	var scale := shot.x.length()
	var canvas: Node2D = game.paint_target
	game.cemetery_view.halo(game, shot * (foot + Vector2(1, 1)), Vector2(61, 10) * scale,
		Color(0.035, 0.026, 0.053, 0.75 * near * alpha))
	for i in 4:
		var distance := fposmod(foot.x + float(i) * 9.4, 38.0)
		var left := 1.0 - distance / 38.0
		var drip := foot + Vector2(-16.0 - distance, 2.2 * sin(distance) + 0.7)
		canvas.draw_line(shot * drip, shot * (drip + Vector2(2.3 + left * 2.1, 0.0)),
			Color("733045", near * left * alpha * 0.64), 1.8 * scale, true)
	paint_cel(canvas, shot, hand, phase, foot, Vector2(77.0, 77.0), Color("d0aeb2", alpha * near))
	if time >= HAND_TOUCH:
		var roll := foot + Vector2(28.0 + 4.0 * sin(rolling * 18), -2.0)
		FX.paint_orange(canvas, shot * roll, FX.fruit_radius(HAND_ORANGE) * scale, alpha)

func paint_drain(game, shot: Transform2D, time: float, alpha: float) -> void:
	var canvas: Node2D = game.paint_target
	paint_cel(canvas, shot, clown, 7, DRAIN + Vector2(13, 6), Vector2(101, 66), Color("8b8e9f", 0.87 * alpha))
	if time < 15.70 or time >= 18.62:
		return
	var rise := smoothstep(16.02, 16.70, time)
	var retreat := smoothstep(17.95, 18.42, time)
	var foot := DRAIN + Vector2(0, 104.0 * (1.0 - rise) + 107.0 * retreat)
	var phase := 0
	if time >= 17.96:
		phase = 5
	elif time >= BALLOON_POP:
		phase = 4
	elif time >= 17.33:
		phase = 3
	elif time >= 16.88:
		phase = 2
	elif time >= 16.64:
		phase = 1
	var cut := Rect2(0.0, 0.0, STREET.size.x, DRAIN.y - 5.0)
	paint_cel(canvas, shot, clown, phase, foot, Vector2(116, 116), Color("aaaaae", alpha), cut)
	paint_cel(canvas, shot, clown, 7, DRAIN + Vector2(13, 6), Vector2(101, 66),
		Color("8b8e9f", 0.87 * alpha), Rect2(0, DRAIN.y - 3, STREET.size.x, 8))
	var scale := shot.x.length()
	if time < BALLOON_POP:
		var held := smoothstep(17.04, 17.36, time)
		var string_end := DRAIN + Vector2(3.0, -8.0)
		string_end = string_end.lerp(foot + Vector2(36.8, -57.8), held)
		var tying_knot := balloon_knot(time)
		var thread := PackedVector2Array()
		for i in range(13):
			var u := float(i) / 12.0
			var bend := sin(u * PI) * (8.5 + sin(time * 7.0 + u * 3.4) * 5.3)
			thread.append(shot * (tying_knot.lerp(string_end, u) + Vector2(bend, 0.0)))
		canvas.draw_polyline(thread, Color("e6bbaa", 0.78 * alpha), 1.0 * scale, true)
		paint_cel(canvas, shot, clown, 6, tying_knot, Vector2(78, 78),
			Color("eb9e98", alpha), cut)
	var pop := time - BALLOON_POP
	var target := balloon_knot(BALLOON_POP) - Vector2(0, 19)
	if pop >= -0.36 and pop < 0.0:
		var ember := Vector2(1799, 510).lerp(target, smoothstep(-0.36, 0.0, pop))
		canvas.draw_line(shot * (ember + Vector2(9.0, 4.0)), shot * ember, Color("ffc477", alpha * 0.76), 1.3 * scale, true)
	elif pop >= 0.0 and pop < 0.45:
		for i in 9:
			var impulse := Vector2.from_angle(i * TAU / 9.0) * (35.5 + (i % 4) * 12.0)
			var piece := target + impulse * pop + Vector2(0, 137.0 * pop * pop)
			var red := Color("ff575b", alpha * (1.0 - pop / 0.45))
			canvas.draw_line(shot * piece, shot * (piece + impulse.normalized().rotated(pop * 10) * 5.5),
				red, 2.2 * scale, true)
	if time >= 18.24 and time < 18.60:
		var splash := (time - 18.24) / 0.36
		canvas.draw_set_transform(shot * (DRAIN + Vector2(-4, -3)), 0.0, Vector2(1.0, 0.27))
		canvas.draw_arc(Vector2.ZERO, (14.0 + 38.0 * splash) * scale, 0, TAU, 26,
			Color("779baa", alpha * 0.54 * sin(PI * splash)), 2.0 * scale, true)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func balloon_knot(time: float) -> Vector2:
	var climb := smoothstep(15.70, 16.59, time)
	var pull := smoothstep(16.77, BALLOON_POP, time)
	return DRAIN + Vector2(18.0 * climb + 62.0 * pull + 6.0 * sin(time * 6.3), 4.0 - 104.0 * climb - 9.0 * pull)

func paint_cel(canvas: Node2D, shot: Transform2D, texture: Texture2D, frame: int, foot: Vector2,
		size: Vector2, tint: Color, clip: Rect2 = STREET, reverse := false) -> void:
	if texture == null:
		return
	var area := Rect2(foot - size * BASE, size)
	var visible := area.intersection(clip)
	if not visible.has_area():
		return
	var offset := (visible.position - area.position) / size
	var coverage := visible.size / size
	var tile := Vector2(frame % 4, 0 if frame < 4 else 1) * CELL
	var scale := shot.x.length()
	if reverse:
		offset.x = 1.0 - offset.x - coverage.x
		canvas.draw_set_transform(shot * Vector2(visible.end.x, visible.position.y), 0.0, Vector2(-1.0, 1.0))
		canvas.draw_texture_rect_region(texture, Rect2(Vector2.ZERO, visible.size * scale),
			Rect2(tile + offset * CELL, coverage * CELL), tint)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		canvas.draw_texture_rect_region(texture, Rect2(shot * visible.position, visible.size * scale),
			Rect2(tile + offset * CELL, coverage * CELL), tint)
