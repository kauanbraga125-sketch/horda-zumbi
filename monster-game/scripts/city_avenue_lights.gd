extends RefCounted

const ART := "historia/avenida-travada/"
const FIRE_ART := "historia/chegada-cidade/lampioes-e-fogo"
const FireFrames = preload("res://scripts/city_arrival_fire.gd")
const CELL := Vector2(448.0, 448.0)
const POWER_MARKS := [0.356, 0.852]
const BEACON_MARK := 0.707
const EVENT_PACE := 555.0
const WIRE_ORIGIN_Y := 383.0
const PROJECTOR_WIDTH := 51.0
const BEAM := Color("ffdda4")

var boxes: Texture2D
var vigilante: Texture2D
var projector_base: Texture2D
var projector_head: Texture2D
var emblem: Texture2D
var lit_mist: Texture2D
var fire := FireFrames.new()
var played := 0

func load_art(art) -> bool:
	if boxes == null:
		boxes = art.landscape(ART + "caixas-de-luz")
	if vigilante == null:
		vigilante = art.landscape(ART + "vigilante")
	if projector_base == null:
		projector_base = art.landscape(ART + "projetor-bat-sinal-base")
	if projector_head == null:
		projector_head = art.landscape(ART + "projetor-bat-sinal-lente")
	if emblem == null:
		emblem = art.landscape(ART + "emblema-bat-sinal")
	if lit_mist == null:
		lit_mist = art.landscape(ART + "nuvem-bat-sinal")
	if fire.atlas == null:
		fire.atlas = art.landscape(FIRE_ART)
	return (boxes != null and vigilante != null and fire.atlas != null and projector_base != null
		and projector_head != null and emblem != null and lit_mist != null)

func reset() -> void:
	played = 0

func update(scenery, travelled: float, length: float) -> void:
	while played < POWER_MARKS.size() and travelled >= length * POWER_MARKS[played]:
		scenery.events.append("background_crash")
		played += 1

func beacon_power(past: float, time: float) -> float:
	var age := past / EVENT_PACE
	var start := smoothstep(-2.04, -0.77, age)
	var close := 1.0 - smoothstep(3.85, 5.55, age)
	return start * close * (0.92 + 0.067 * sin(time * 4.6) + 0.012 * sin(time * 14.0))

func beacon_target(view: Rect2, past: float, time: float) -> Vector2:
	var drift := clampf(past, -1200.0, 3300.0) * 0.032
	return Vector2(view.position.x + view.size.x * 0.815 - drift + sin(time * 1.37) * 16.0,
		view.position.y + view.size.y * 0.164 + sin(time * 1.68) * 9.0)

func base_size() -> Vector2:
	return projector_base.get_size() * (48.0 / projector_base.get_width())

func projector_pivot(foot: Vector2) -> Vector2:
	return foot - Vector2(0.0, base_size().y * 0.87)

func paint_beacon(art, canvas: Node2D, view: Rect2, clip: Rect2, foot: Vector2, past: float, time: float) -> void:
	var on := beacon_power(past, time)
	if on <= 0.004:
		return
	var mark := beacon_target(view, past, time)
	var pivot := projector_pivot(foot)
	var aim := (mark - pivot).normalized()
	var lens := pivot + aim * (PROJECTOR_WIDTH * 0.41)
	var side := aim.orthogonal()
	canvas.draw_polygon(PackedVector2Array([
		lens - side * 6.0, lens + side * 6.0, mark + side * 53.0, mark - side * 53.0,
	]), PackedColorArray([
		Color(BEAM, 0.26 * on), Color(BEAM, 0.26 * on), Color(BEAM, 0.085 * on), Color(BEAM, 0.085 * on),
	]))
	canvas.draw_polygon(PackedVector2Array([
		lens - side * 2.0, lens + side * 2.0, mark + side * 30.0, mark - side * 30.0,
	]), PackedColorArray([
		Color(BEAM, 0.32 * on), Color(BEAM, 0.32 * on), Color("efd5b9", 0.068 * on), Color("efd5b9", 0.068 * on),
	]))
	for i in 9:
		var mote := fposmod(time * (0.21 + i % 3 * 0.04) + i * 0.174, 1.0)
		var dust := lens.lerp(mark, mote) + side * sin(time * 2.2 + i * 2.1) * (4.0 + mote * 25.0)
		if clip.has_point(dust):
			canvas.draw_circle(dust, 0.9 + i % 3 * 0.28, Color(BEAM, sin(PI * mote) * 0.36 * on), true, -1.0, true)
	glow_beacon(art, canvas, clip, mark, on, time)

func glow_beacon(art, canvas: Node2D, clip: Rect2, mark: Vector2, on: float, time: float) -> void:
	var size := Vector2(137.0, 107.0)
	halo(art, canvas, clip, mark, Vector2(217.0, 151.0), Color("f5bb85", 0.48 * on))
	halo(art, canvas, clip, mark + Vector2(0.0, -1.0), Vector2(103.0, 73.0), Color("fff0ce", 0.48 * on))
	art.draw_clipped(canvas, lit_mist, Rect2(mark - size * 0.5, size), Color("fff0d7", 0.90 * on),
		clip.position.x, clip.end.x)
	var wings := emblem.get_size() * (77.0 / emblem.get_width())
	canvas.draw_set_transform(mark, sin(time * 1.37) * 0.06)
	canvas.draw_texture_rect(emblem, Rect2(-wings * 0.5, wings), false, Color("201b24", 0.88 * on))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_projector(art, canvas: Node2D, view: Rect2, clip: Rect2, foot: Vector2, past: float, time: float) -> void:
	if not clip.grow(66.0).has_point(foot):
		return
	var on := beacon_power(past, time)
	var span := base_size()
	var pivot := projector_pivot(foot)
	var aim := (beacon_target(view, past, time) - pivot).angle() if on > 0.003 else -0.35
	var size := projector_head.get_size() * (PROJECTOR_WIDTH / projector_head.get_width())
	halo(art, canvas, clip, foot + Vector2(0.0, 0.5), Vector2(58.0, 8.0), Color("15172a", 0.76))
	canvas.draw_texture_rect(projector_base, Rect2(foot - Vector2(span.x * 0.5, span.y), span), false, Color("aab1c4"))
	canvas.draw_set_transform(pivot, aim)
	canvas.draw_texture_rect(projector_head, Rect2(-size * 0.5, size), false, Color("a0a9bd").lerp(Color("e6d4b9"), on))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var lens := pivot + Vector2(PROJECTOR_WIDTH * 0.41, 0.0).rotated(aim)
	halo(art, canvas, clip, lens, Vector2(49.0, 35.0), Color(BEAM, 0.53 * on))
	halo(art, canvas, clip, lens, Vector2(17.0, 11.0), Color("fff4d6", 0.75 * on))

func paint_glider(art, canvas: Node2D, view: Rect2, clip: Rect2, past: float, time: float) -> void:
	var age := past / EVENT_PACE
	var dive := smoothstep(1.04, 2.50, age)
	var point := Vector2(view.end.x + 83.0 - past * 0.56,
		view.position.y + 106.0 + 58.0 * dive + sin(age * 2.9) * 12.0)
	if not clip.grow(103.0).has_point(point):
		return
	var cel := 0 if age < 0.55 else (1 if age < 1.24 else (2 if age < 2.44 else 3))
	var tilt := -0.22 * dive + sin(time * 3.9) * 0.052
	halo(art, canvas, clip, point + Vector2(12.0, 0.0), Vector2(149.0, 58.0), Color(0.40, 0.62, 0.93, 0.13))
	stamp(canvas, vigilante, cel, point, CELL * 0.5, 0.258, Color("abb8cd"), tilt)

func paint_reflections(art, canvas: Node2D, clip: Rect2, lamps: Array[Vector2], time: float) -> void:
	for lamp in lamps:
		if not clip.grow(75.0).has_point(lamp):
			continue
		var alpha := 0.31 + 0.062 * sin(time * 4.0 + lamp.x * 0.027)
		var pool := Vector2(lamp.x + 8.0, 524.0)
		halo(art, canvas, clip, pool, Vector2(106.0, 71.0), Color(1.0, 0.63, 0.27, alpha))
		for i in 7:
			var midpoint := pool + Vector2(sin(time * 5.7 + i * 2.21) * (8.0 + i * 2.0), -25.0 + i * 8.0)
			var width := (5.0 + i * 3.7) * (0.84 + 0.16 * sin(time * 6.7 + i))
			var left := maxf(clip.position.x, midpoint.x - width)
			var right := minf(clip.end.x, midpoint.x + width)
			if left < right:
				canvas.draw_line(Vector2(left, midpoint.y), Vector2(right, midpoint.y),
					Color(0.99, 0.68, 0.36, alpha * (1.0 - i * 0.106)), 1.15, true)

func paint_steam(art, canvas: Node2D, clip: Rect2, travelled: float, scroll: float, time: float) -> void:
	const SPACING := 919.0
	var drift := travelled * scroll + 89.0
	var first := floori((clip.position.x + drift - 68.0) / SPACING)
	var last := ceili((clip.end.x + drift + 96.0) / SPACING)
	for tile in range(first, last + 1):
		var x := tile * SPACING - drift
		if x < clip.position.x - 74.0 or x > clip.end.x + 74.0:
			continue
		for i in 4:
			var age := fposmod(time * 0.46 + i * 0.24 + tile * 0.31, 1.0)
			var p := Vector2(x + age * 24.0 + sin(age * TAU + tile) * 13.0, 525.0 - age * (49.0 + i * 5.0))
			var tint := Color(0.42, 0.59, 0.75, sin(age * PI) * (1.0 - age * 0.25) * 0.27)
			halo(art, canvas, clip, p, Vector2(45.0 + 26.0 * age, 16.0 + 20.0 * age), tint)

func paint_power_boxes(art, canvas: Node2D, clip: Rect2, travelled: float,
		length: float, scroll: float, time: float) -> void:
	for i in POWER_MARKS.size():
		var past := travelled - length * float(POWER_MARKS[i])
		var foot := Vector2(825.0 - past * scroll, 494.0)
		if not clip.grow(210.0).has_point(foot):
			continue
		var age := past / EVENT_PACE
		var scale := 0.265 if i == 0 else 0.230
		var contact := foot - Vector2(4.0, 57.0 if i == 0 else 47.0)
		var tone := Color("ff944f") if i == 0 else Color("8bd4ff")
		halo(art, canvas, clip, foot, Vector2(99.0, 13.0), Color(0.017, 0.022, 0.035, 0.82))
		stamp(canvas, boxes, 0 if age < 0.0 else 1, foot, Vector2(224.0, 423.0),
			scale, Color("b4bfda"), 0.0)
		if age < 0.0:
			var warning := 0.22 + 0.43 * pow(0.5 + 0.5 * sin(time * 16.3), 2.0)
			halo(art, canvas, clip, contact, Vector2(55.0, 90.0), Color(tone, warning * 0.65))
		else:
			paint_burst(art, canvas, clip, contact, foot, tone, age, i, time)

func paint_burst(art, canvas: Node2D, clip: Rect2, contact: Vector2, foot: Vector2,
		tone: Color, age: float, index: int, time: float) -> void:
	var flash := exp(-age * 6.3)
	var glow := exp(-age * 0.95) * (0.81 + 0.19 * sin(time * 14.0))
	halo(art, canvas, clip, contact, Vector2(279.0, 181.0), Color(tone, flash * 0.72 + 0.14 * glow))
	halo(art, canvas, clip, contact + Vector2(0.0, -12.0), Vector2(105.0, 91.0),
		Color("fff1cb", flash * 0.90))
	halo(art, canvas, clip, foot + Vector2(-9.0, 45.0), Vector2(258.0, 51.0),
		Color(tone, flash * 0.70 + glow * 0.24))
	if index == 1 and age < 0.52:
		var wire := Vector2(contact.x + 14.0, WIRE_ORIGIN_Y)
		var arc := PackedVector2Array([contact, contact.lerp(wire, 0.3) + Vector2(17.0, 0.0),
			contact.lerp(wire, 0.6) - Vector2(10.0, 0.0), wire])
		canvas.draw_polyline(arc, Color("a5eaff", flash * 0.95), 3.8, true)
		halo(art, canvas, clip, wire, Vector2(142.0, 59.0), Color(tone, flash * 0.82))
	for i in 3:
		var phase := maxf(0.0, age - i * 0.085)
		var foot_fire := contact + Vector2(float(i - 1) * 25.0, 36.0 * minf(1.0, phase))
		fire.paint_flame(canvas, Transform2D.IDENTITY, foot_fire,
			(78.0 - i * 14.0) * exp(-phase * 0.86), phase * 13.5 + i,
			(1.0 - smoothstep(2.15, 3.25, phase)) * 0.89)
	var flight := clampf(age / 0.71, 0.0, 1.0)
	var door := foot + Vector2(-24.0 - flight * 73.0, lerpf(-57.0, -11.5, flight) - sin(flight * PI) * 47.0)
	stamp(canvas, boxes, 2, door, Vector2(226.0, 248.0), 0.160, Color("a8aac2"), -flight * 1.51)
	stamp(canvas, boxes, 3, foot + Vector2(-48.0, -3.0), Vector2(224.0, 259.0), 0.31, Color("adaabe"), 0.0)
	paint_sparks(canvas, clip, contact, foot.y, tone, age)
	for i in 7:
		var drift := age - float(i) * 0.15
		if drift <= 0.0 or drift > 3.9:
			continue
		var p := contact + Vector2(drift * 24.0 + sin(i * 2.12 + drift) * (9.0 + drift * 22.0),
			-11.0 - drift * (31.0 + i * 2.6))
		var alpha := smoothstep(0.0, 0.22, drift) * (1.0 - smoothstep(2.2, 3.9, drift))
		halo(art, canvas, clip, p, Vector2(61.0, 38.0) * (1.0 + drift * 0.53), Color(0.25, 0.27, 0.36, alpha * 0.57))

func paint_sparks(canvas: Node2D, clip: Rect2, origin: Vector2, floor_y: float, tone: Color, age: float) -> void:
	for i in 21:
		var flight := age - float(i % 4) * 0.025
		if flight < 0.0 or flight > 1.06:
			continue
		var velocity := Vector2(sin(i * 2.39) * (52.0 + float(i % 9) * 22.0), -54.0 - float(i % 7) * 28.0)
		var at := origin + velocity * flight + Vector2(0.0, 155.0 * flight * flight)
		if at.y > floor_y or not clip.has_point(at):
			continue
		var tail := velocity * 0.045 + Vector2(0.0, 14.0 * flight)
		var alpha := 1.0 - flight / 1.06
		canvas.draw_line(at, at - tail, Color(tone.lerp(Color("fff1b6"), 0.42), alpha), 1.7, true)

func stamp(canvas: Node2D, texture: Texture2D, frame: int, at: Vector2, pivot: Vector2,
		scale: float, tint: Color, angle: float) -> void:
	var start := Vector2(float(frame % 2), floorf(frame * 0.5)) * CELL
	canvas.draw_set_transform(at, angle, Vector2.ONE * scale)
	canvas.draw_texture_rect_region(texture, Rect2(-pivot, CELL), Rect2(start, CELL), tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func halo(art, canvas: Node2D, clip: Rect2, center: Vector2, size: Vector2, tint: Color) -> void:
	art.draw_clipped(canvas, art.mist_texture(), Rect2(center - size * 0.5, size), tint, clip.position.x, clip.end.x)
