extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

const ART := "historia/abertura-cidade/"
const ART_PATH := "res://assets/art/cemiterio/" + ART
const WIDTH := 348.0
const TIRE := 31.0
const AXLES := [0.210, 0.798]
const AXLE_Y := 0.917
const RAIL := Rect2(0.015, 0.433, 0.410, 0.267)
const CRATE_HEIGHT := 54.0
const CARRIED_CRATE_HEIGHT := 50.0
const AMBER := Color("ffe0a2")
const GUARD_SCALE := 0.42
const PICKUP_FRAME := 54
const RELEASE_POSE := 83.0 / 12.0
# Positions of the crate center and near glove relative to the guard's boots.
const CRATE_GRIPS := [
	[PICKUP_FRAME, Vector2(-29, -32), Vector2(-14, -23)],
	[56, Vector2(-30, -39), Vector2(-14, -30)],
	[57, Vector2(-29, -46), Vector2(-13, -42)],
	[58, Vector2(-28, -57), Vector2(-11, -51)],
	[59, Vector2(-27, -64), Vector2(-11, -62)],
	[61, Vector2(-27, -68), Vector2(-10, -66)],
	[63, Vector2(-28, -69), Vector2(-12, -66)],
	[66, Vector2(-27, -67), Vector2(-11, -64)],
	[69, Vector2(-28, -68), Vector2(-11, -65)],
	[73, Vector2(-28, -69), Vector2(-11, -66)],
	[76, Vector2(-27, -69), Vector2(-8, -66)],
	[77, Vector2(-16, -67), Vector2(1, -61)],
	[78, Vector2(1, -64), Vector2(21, -60)],
	[79, Vector2(15, -62), Vector2(31, -59)],
	[80, Vector2(16, -63), Vector2(32, -60)],
	[81, Vector2(6, -66), Vector2(27, -60)],
	[82, Vector2(-23, -69), Vector2(-7, -64)],
	[83, Vector2(-57, -78), Vector2(-43, -73)],
]

var chassis: Texture2D
var wheel: Texture2D
var lights: Texture2D
var exhaust: Texture2D
var sheets: Array[Texture2D] = []
var frames: Array = []
var fps := 12.0

func load_art(art) -> bool:
	if ready():
		return true
	chassis = art.landscape(ART + "caminhonete-carroceria")
	wheel = art.landscape(ART + "caminhonete-roda")
	lights = art.landscape(ART + "farol-na-chuva")
	exhaust = art.landscape(ART + "vapor-da-arrancada")
	var atlas = JSON.parse_string(FileAccess.get_file_as_string(ART_PATH + "vigia-animado.json"))
	if atlas is Dictionary:
		frames = atlas.frames
		fps = float(atlas.fps)
	sheets.clear()
	for number in [1, 2]:
		var sheet: Texture2D = art.landscape(ART + "vigia-animado-" + str(number))
		if sheet == null:
			break
		sheets.append(sheet)
	return ready()

func ready() -> bool:
	return chassis != null and wheel != null and lights != null and exhaust != null and sheets.size() == 2 and not frames.is_empty()

func chassis_rect() -> Rect2:
	var size := chassis.get_size() * (WIDTH / chassis.get_width())
	return Rect2(Vector2(-size.x * 0.5, -TIRE - size.y * AXLE_Y), size)

func bed_floor(body: Rect2) -> float:
	return body.position.y + body.size.y * 0.69

func guard_stance(bed: float) -> Vector2:
	return Vector2(-108.0, bed + 7.0)

func guard_frame(pose: float) -> int:
	return clampi(roundi(pose * fps), 0, frames.size() - 1)

func crate_grip(frame: int) -> Array[Vector2]:
	for i in range(1, CRATE_GRIPS.size()):
		var before: Array = CRATE_GRIPS[i - 1]
		var after: Array = CRATE_GRIPS[i]
		if frame > int(after[0]):
			continue
		var amount := clampf(inverse_lerp(float(before[0]), float(after[0]), float(frame)), 0.0, 1.0)
		var center: Vector2 = before[1]
		var glove: Vector2 = before[2]
		return [center.lerp(after[1], amount), glove.lerp(after[2], amount)]
	var last: Array = CRATE_GRIPS[-1]
	return [last[1], last[2]]

func throw_origin(foot: Vector2) -> Vector2:
	var stance := guard_stance(bed_floor(chassis_rect()))
	return foot + stance + crate_grip(guard_frame(RELEASE_POSE))[0]

func paint(game, canvas: Node2D, shot: Transform2D, foot: Vector2, time: float, progress: float,
		lamps: float, throttle: float, pose: float, loosen: float, thrown: bool) -> void:
	var body := chassis_rect()
	var vehicle := shot * Transform2D(0.0, Vector2.ONE, 0.0, foot)
	var rattle := sin(time * 29.0) * throttle * 1.4
	var cab := vehicle * Transform2D(-sin(time * 13.5) * throttle * 0.012, Vector2.ONE, 0.0, Vector2(0.0, rattle))
	var mist: Texture2D = game.scenery.cemetery_art.mist_texture()
	var glass := body.position + body.size * Vector2(0.927, 0.539)

	canvas.draw_set_transform_matrix(vehicle)
	canvas.draw_texture_rect(mist, Rect2(-WIDTH * 0.56, -14.0, WIDTH * 1.12, 33.0), false, Color(0.022, 0.023, 0.041, 0.84))
	if lamps > 0.006:
		paint_lamps(canvas, cab, mist, glass, lamps, time)
	if throttle > 0.012:
		paint_exhaust(canvas, vehicle, throttle, time)
	for axle: float in AXLES:
		var center := Vector2(body.position.x + WIDTH * axle, -TIRE)
		part(canvas, vehicle, wheel, center, Vector2.ONE * TIRE * 2.0, progress / TIRE, Color("b6bbcc"))
	canvas.draw_set_transform_matrix(cab)
	canvas.draw_texture_rect(chassis, body, false, Color("c4c7d5"))

	var bed := bed_floor(body)
	var stance := guard_stance(bed)
	var frame := guard_frame(pose)
	var grip := crate_grip(frame)
	var box := stance + grip[0]
	crate(game, canvas, cab, Vector2(-65.0, bed - CRATE_HEIGHT * 0.5), CRATE_HEIGHT, -0.014)
	crate(game, canvas, cab, Vector2(-66.0, bed - CRATE_HEIGHT * 1.36), CRATE_HEIGHT, 0.024)
	if not thrown and frame < PICKUP_FRAME:
		crate(game, canvas, cab, box, CARRIED_CRATE_HEIGHT, -0.034)
	paint_rope(canvas, cab, bed, loosen, throttle, time)
	paint_guard(canvas, cab, stance, frame)
	if not thrown and frame >= PICKUP_FRAME:
		var tilt := lerpf(-0.034, 0.012, smoothstep(54.0, 62.0, float(frame)))
		var windup := smoothstep(77.0, 80.0, float(frame)) * (1.0 - smoothstep(81.0, 83.0, float(frame)))
		crate(game, canvas, cab, box, CARRIED_CRATE_HEIGHT, tilt + 0.12 * windup)
		var palm := stance + grip[1]
		paint_guard(canvas, cab, stance, frame, Rect2(palm - Vector2(9, 7), Vector2(20, 15)))

	var source := Rect2(RAIL.position * chassis.get_size(), RAIL.size * chassis.get_size())
	var rail := Rect2(body.position + RAIL.position * body.size, RAIL.size * body.size)
	canvas.draw_set_transform_matrix(cab)
	canvas.draw_texture_rect_region(chassis, rail, source, Color("c4c7d5"))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

	if lamps > 0.01:
		part(canvas, cab, mist, glass, Vector2(39.0, 23.0), 0.0, Color(AMBER, lamps * 0.88))
		part(canvas, cab, mist, body.position + body.size * Vector2(0.028, 0.782),
			Vector2(33.0, 17.0), 0.0, Color(1.0, 0.19, 0.17, lamps * 0.53))

func paint_lamps(canvas: Node2D, shot: Transform2D, mist: Texture2D, glass: Vector2, lamps: float, time: float) -> void:
	canvas.draw_set_transform_matrix(shot * Transform2D(0.08, Vector2.ONE, 0.0, glass))
	canvas.draw_texture_rect(lights, Rect2(-5.0, -70.0, 394.0, 136.0), false, Color("ffdfad", lamps * 0.62))
	part(canvas, shot, mist, Vector2(glass.x + 101.0, -6.5), Vector2(300.0, 64.0), 0.0, Color("ffc479", lamps * 0.31))
	for i in 6:
		var flicker := 0.43 + 0.41 * sin(time * 5.8 + i * 2.58)
		part(canvas, shot, mist, Vector2(glass.x + 18.0 + i * 25.0, 7.0 + i % 3 * 5.0),
			Vector2(111.0 - 6.0 * i, 4.5 + 2.2 * (i % 2)), 0.0, Color("ffe4ad", lamps * flicker * 0.28))

func paint_exhaust(canvas: Node2D, shot: Transform2D, throttle: float, time: float) -> void:
	for i in 5:
		var age := fposmod(time * 3.17 + i * 0.211, 1.0)
		var center := Vector2(-143.0 - (46.0 + i * 9.2) * age, -12.0 - (7.0 + i * 2.3) * age)
		part(canvas, shot, exhaust, center, Vector2(68.0 + 92.0 * age, 21.0 + 19.0 * age),
			-0.09 * age, Color("a6a8c0", sin(PI * age) * throttle * 0.44))

func paint_rope(canvas: Node2D, shot: Transform2D, bed: float, loosen: float, throttle: float, time: float) -> void:
	if loosen >= 0.999:
		return
	var whip := loosen * sin(PI * loosen) * (11.0 + 7.0 * sin(time * 23.0))
	var anchor := Vector2(-158.0, bed - 27.0)
	var crest := Vector2(-72.0, bed - 103.0 + loosen * 60.0)
	var knot := rope_knot(bed, loosen)
	var line := PackedVector2Array()
	for i in range(9):
		line.append(anchor.bezier_interpolate(anchor + Vector2(11, -32), crest + Vector2(-17, 2), crest, i / 8.0))
	for i in range(1, 9):
		line.append(crest.bezier_interpolate(crest + Vector2(42, -2), knot + Vector2(-6, -26 + whip), knot, i / 8.0))
	line.append(knot + Vector2(-7.0 - 15.0 * loosen, 11.0 + whip + loosen * throttle * 11.0))
	var opacity := 1.0 - smoothstep(0.56, 1.0, loosen)
	canvas.draw_set_transform_matrix(shot)
	canvas.draw_polyline(line, Color("30212a", opacity), 4.0, true)
	canvas.draw_polyline(line, Color("b99267", opacity), 2.4, true)
	canvas.draw_circle(knot, 3.2, Color("d5b185", opacity), true, -1.0, true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func rope_knot(bed: float, loosen: float) -> Vector2:
	return Vector2(-90.0 - 61.0 * loosen, bed - 49.0 + loosen * 23.0)

func paint_guard(canvas: Node2D, shot: Transform2D, stance: Vector2, index: int, clip: Rect2 = Rect2()) -> void:
	var frame: Array = frames[index]
	var area := Rect2(Vector2(frame[1], frame[2]), Vector2(frame[3], frame[4]))
	var pivot := Vector2(frame[5], frame[6])
	var target := Rect2(stance - pivot * GUARD_SCALE, area.size * GUARD_SCALE)
	if clip.has_area():
		var visible := target.intersection(clip)
		if not visible.has_area():
			return
		area = Rect2(area.position + (visible.position - target.position) / GUARD_SCALE, visible.size / GUARD_SCALE)
		target = visible
	canvas.draw_set_transform_matrix(shot)
	canvas.draw_texture_rect_region(sheets[int(frame[0])], target, area, Color("e0d4cf"))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func crate(game, canvas: Node2D, shot: Transform2D, at: Vector2, height: float, angle: float) -> void:
	var wood: Texture2D = game.art.items[6]
	var size := wood.get_size() * (height / wood.get_height())
	canvas.draw_set_transform_matrix(shot * Transform2D(angle, Vector2.ONE, 0.0, at))
	ForegroundOutline.sprite(canvas, wood, Rect2(-size * 0.5, size), Color("ddd1c4"))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func part(canvas: Node2D, shot: Transform2D, texture: Texture2D, center: Vector2,
		size: Vector2, angle: float, tint: Color) -> void:
	canvas.draw_set_transform_matrix(shot * Transform2D(angle, Vector2.ONE, 0.0, center))
	canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
