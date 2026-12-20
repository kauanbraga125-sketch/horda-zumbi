extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")
const CargoArt = preload("res://scripts/city_cargo_art.gd")
const MidnightSprites = preload("res://scripts/city_midnight_sprites.gd")

const ART := "historia/abertura-cidade/"
const ART_PATH := "res://assets/art/cemiterio/" + ART
const WIDTH := 348.0
const TIRE := 31.0
const AXLES := [0.210, 0.798]
const AXLE_Y := 0.917
const RAIL := Rect2(0.015, 0.433, 0.410, 0.267)
# The intact bay between the last two iron braces, in chassis coordinates.
const CLOCK_BAY := Rect2(226.0 / 736.0, 149.0 / 309.0, 60.0 / 736.0, 60.0 / 309.0)
const CRATE_HEIGHT := 54.0
const CARRIED_CRATE_HEIGHT := 50.0
const AMBER := Color("ffe0a2")
const METAL := Color("d7d4de")
const GUARD_SCALE := 0.42

var chassis: Texture2D
var wheel: Texture2D
var lights: Texture2D
var exhaust: Texture2D
var midnight_art := MidnightSprites.new()
var sheets: Array[Texture2D] = []
var frames: Array = []
var fps := 12.0
var throw_sheets: Array[Texture2D] = []
var throw_frames: Array = []
var throw_scale := 1.0
var throw_pickup := 0
var throw_ready := 0
var throw_release := 0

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
	var motion = JSON.parse_string(FileAccess.get_file_as_string(ART_PATH + "vigia-arremesso.json"))
	if motion is Dictionary:
		throw_sheets.clear()
		for name in motion.pages:
			var page: Texture2D = art.landscape(ART + str(name), false)
			if page == null:
				throw_sheets.clear()
				return false
			throw_sheets.append(page)
		throw_frames = motion.frames
		throw_scale = float(motion.scale)
		throw_pickup = int(motion.pickup)
		throw_ready = int(motion.ready)
		throw_release = int(motion.release)
	return midnight_art.load_art(art) and ready()

func ready() -> bool:
	return (chassis != null and wheel != null and lights != null and exhaust != null
		and sheets.size() == 2 and not frames.is_empty() and not throw_sheets.is_empty()
		and not throw_frames.is_empty() and midnight_art.ready())

func chassis_rect() -> Rect2:
	var size := chassis.get_size() * (WIDTH / chassis.get_width())
	return Rect2(Vector2(-size.x * 0.5, -TIRE - size.y * AXLE_Y), size)

func bed_floor(body: Rect2) -> float:
	return body.position.y + body.size.y * 0.69

func guard_stance(bed: float) -> Vector2:
	return Vector2(-108.0, bed + 7.0)

func guard_frame(pose: float) -> int:
	return clampi(roundi(pose * fps), 0, frames.size() - 1)

func grip_at(index: int, size: float) -> Vector2:
	var grip: Array = throw_frames[index].grip
	var extra := maxf(0.0, size - CRATE_HEIGHT)
	return Vector2(grip[0], grip[1]) - Vector2(extra * 0.49, extra * 0.10)

func release_hand(size: float) -> Vector2:
	return guard_stance(bed_floor(chassis_rect())) + grip_at(throw_release, size)

func paint(game, canvas: Node2D, shot: Transform2D, foot: Vector2, time: float, progress: float,
		lamps: float, throttle: float, pose: float, loosen: float, thrown: bool,
		throw_index: int = -1, box_size: float = CARRIED_CRATE_HEIGHT, item: String = "",
		midnight: bool = false, chime: float = 0.0, remote: Callable = Callable(), front_missing: bool = false) -> void:
	var body := chassis_rect()
	var vehicle := shot * Transform2D(0.0, Vector2.ONE, 0.0, foot)
	var rattle := sin(time * 29.0) * throttle * 1.4
	var cab := vehicle * Transform2D(-sin(time * 13.5) * throttle * 0.012, Vector2.ONE, 0.0, Vector2(0.0, rattle))
	var mist: Texture2D = game.scenery.cemetery_art.mist_texture()
	var glass := body.position + body.size * Vector2(0.927, 0.539)
	var metal := Color("dfc3a5") if midnight else METAL

	canvas.draw_set_transform_matrix(vehicle)
	canvas.draw_texture_rect(mist, Rect2(-WIDTH * 0.56, -14.0, WIDTH * 1.12, 33.0), false, Color(0.022, 0.023, 0.041, 0.84))
	if lamps > 0.006:
		paint_lamps(canvas, cab, mist, glass, lamps, time)
	if throttle > 0.012:
		paint_exhaust(canvas, vehicle, throttle, time)
	for axle: float in AXLES:
		if front_missing and axle>.5:continue
		var center := Vector2(body.position.x + WIDTH * axle, -TIRE)
		part(canvas, vehicle, wheel, center, Vector2.ONE * TIRE * 2.0, progress / TIRE, Color("b6bbcc"))
	canvas.draw_set_transform_matrix(cab)
	canvas.draw_texture_rect(chassis, body, false, metal)

	var source := Rect2(RAIL.position * chassis.get_size(), RAIL.size * chassis.get_size())
	var rail := Rect2(body.position + RAIL.position * body.size, RAIL.size * body.size)
	# The remote shot occupies the empty bed. No stacked cargo, rope or throw poses.
	if remote.is_valid():
		remote.call(canvas, cab, rail)
	else:
		paint_cargo_bed(game, canvas, cab, body, time, throttle, pose, loosen, thrown,
			throw_index, box_size, item, midnight)
	canvas.draw_set_transform_matrix(cab)
	canvas.draw_texture_rect_region(chassis, rail, source, metal)
	if midnight:
		var mount := Rect2(body.position + CLOCK_BAY.position * body.size, CLOCK_BAY.size * body.size)
		midnight_art.paint_clock(canvas, cab, mount, time, chime, remote.is_valid())
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

	if lamps > 0.01:
		part(canvas, cab, mist, glass, Vector2(39.0, 23.0), 0.0, Color(AMBER, lamps * 0.88))
		part(canvas, cab, mist, body.position + body.size * Vector2(0.028, 0.782),
			Vector2(33.0, 17.0), 0.0, Color(1.0, 0.19, 0.17, lamps * 0.53))

func paint_cargo_bed(game, canvas: Node2D, cab: Transform2D, body: Rect2, time: float, throttle: float,
		pose: float, loosen: float, thrown: bool, throw_index: int, box_size: float,
		item: String, midnight: bool) -> void:
	var bed := bed_floor(body)
	var stance := guard_stance(bed)
	var pickup := grip_at(throw_pickup, box_size)
	var load_x := maxf(body.position.x + box_size * 0.30, stance.x + pickup.x)
	if not midnight:
		crate(game, canvas, cab, Vector2(-48.0, bed - CRATE_HEIGHT * 0.5), CRATE_HEIGHT, -0.014)
	if not midnight and throw_index < 0:
		crate(game, canvas, cab, Vector2(-49.0, bed - CRATE_HEIGHT * 1.36), CRATE_HEIGHT, 0.024)
	if not thrown and throw_index < throw_pickup:
		var resting := Vector2(load_x, bed - box_size * 0.5)
		held_cargo(game, canvas, cab, resting, box_size, item, time)
	paint_rope(canvas, cab, bed, loosen, throttle, time)
	if throw_index < 0:
		paint_guard(canvas, cab, stance, guard_frame(pose))
	else:
		paint_throw_guard(canvas, cab, stance, throw_index)
		if not thrown and throw_index >= throw_pickup:
			var grip := grip_at(throw_index, box_size)
			var rise := smoothstep(float(throw_pickup), float(throw_ready), float(throw_index))
			var resting := Vector2(load_x, bed - box_size * 0.5) + grip - pickup
			var point := resting.lerp(stance + grip, rise)
			held_cargo(game, canvas, cab, point, box_size, item, time)
			var glove: Array = throw_frames[throw_index].glove
			var palm := stance + Vector2(glove[0], glove[1])
			paint_throw_guard(canvas, cab, stance, throw_index, Rect2(palm - Vector2(10, 8), Vector2(22, 17)))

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

func paint_guard(canvas: Node2D, shot: Transform2D, stance: Vector2, index: int) -> void:
	var frame: Array = frames[index]
	var area := Rect2(Vector2(frame[1], frame[2]), Vector2(frame[3], frame[4]))
	var pivot := Vector2(frame[5], frame[6])
	var target := Rect2(stance - pivot * GUARD_SCALE, area.size * GUARD_SCALE)
	canvas.draw_set_transform_matrix(shot)
	canvas.draw_texture_rect_region(sheets[int(frame[0])], target, area, Color("e0d4cf"))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_throw_guard(canvas: Node2D, shot: Transform2D, stance: Vector2, index: int, clip: Rect2 = Rect2()) -> void:
	var frame: Dictionary = throw_frames[index]
	var rect: Array = frame.rect
	var pivot := Vector2(frame.pivot[0], frame.pivot[1])
	var area := Rect2(rect[0], rect[1], rect[2], rect[3])
	var target := Rect2(stance - pivot * throw_scale, area.size * throw_scale)
	var sheet := throw_sheets[int(frame.page)]
	if clip.has_area():
		var visible := target.intersection(clip)
		if not visible.has_area():
			return
		area = Rect2(area.position + (visible.position - target.position) / throw_scale, visible.size / throw_scale)
		target = visible
	canvas.draw_set_transform_matrix(shot)
	if clip.has_area():
		canvas.draw_texture_rect_region(sheet, target, area, Color("f1e8e2"))
	else:
		ForegroundOutline.region(canvas, sheet, target, area, Color("f1e8e2"))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func held_cargo(game, canvas: Node2D, shot: Transform2D, point: Vector2, size: float, item: String, time: float) -> void:
	if item == "clock":
		midnight_art.bomb(canvas, shot, point, size, -0.12, time, 0.34)
	elif item == "bomb":
		CargoArt.bomb(canvas, game.art.props[0], shot, point, size, -0.12, time, 0.38)
	else:
		crate(game, canvas, shot, point, size, -0.12, item)

func crate(game, canvas: Node2D, shot: Transform2D, at: Vector2, height: float, angle: float,
		item: String = "", alpha: float = 1.0, opening: float = 0.0) -> void:
	if item in ["heavy", "cage"]:
		midnight_art.crate(canvas, shot, at, height, angle, item == "cage", alpha, opening)
		return
	var wood: Texture2D = game.art.items[6]
	var size := wood.get_size() * (height / wood.get_height())
	canvas.draw_set_transform_matrix(shot * Transform2D(angle, Vector2.ONE, 0.0, at))
	ForegroundOutline.sprite(canvas, wood, Rect2(-size * 0.5, size), Color("ddd1c4", alpha))
	if not item.is_empty():
		CargoArt.stamp(canvas, item, height, alpha)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func part(canvas: Node2D, shot: Transform2D, texture: Texture2D, center: Vector2,
		size: Vector2, angle: float, tint: Color) -> void:
	canvas.draw_set_transform_matrix(shot * Transform2D(angle, Vector2.ONE, 0.0, center))
	canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
