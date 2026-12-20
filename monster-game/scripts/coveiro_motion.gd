extends RefCounted

enum Pose { GLIDE, GLANCE, LOWER, PLANT, PUSH, AIR, DESCEND, LAND }
enum Contact { NONE, SHOVEL, LANDING }

const ART := "historia/coveiro-movimento/tampa-surf"
const THROW_ART := "historia/coveiro-movimento/arremesso-tampas"
const SCALE := 0.330
const THROW_SCALE := 0.249
const HOVER := 5.4
const NEAR := 285.0
const FAR := 510.0
const LOOK_AT := 1.60
const LOWER_AT := 3.36
const PLANT_AT := 3.52
const RELEASE_AT := 3.70
const LAND_AT := 4.39
const GLIDE_AT := 4.67
const PERIOD := 6.35
const INK := Color(0.96, 0.91, 1.0)
const COLUMNS := [0, 444, 884, 1324, 1774]
const ROWS := [0, 430, 887]

# Whole-body cels use the deck as pivot, except the shovel contact cel.
const PINS: Array[Vector2] = [
	Vector2(215, 412), Vector2(218, 412), Vector2(221, 412), Vector2(356, 422),
	Vector2(219, 443), Vector2(226, 395), Vector2(222, 430), Vector2(225, 430),
]
const SHOVEL_REACH := (356.0 - 226.0) * SCALE
const TAIL_Y := [399, 399, 400, 402, 432, 384, 396, 416]
const RIM_Y: Array[Vector3] = [
	Vector3(403, 399, 401), Vector3(403, 399, 402), Vector3(402, 400, 401), Vector3(403, 402, 405),
	Vector3(434, 411, 395), Vector3(386, 365, 347), Vector3(398, 409, 421), Vector3(420, 418, 420),
]
const LANTERNS: Array[Vector2] = [
	Vector2(186, 293), Vector2(185, 297), Vector2(212, 296), Vector2(216, 297),
	Vector2(207, 277), Vector2(222, 258), Vector2(215, 313), Vector2(219, 341),
]
const THROW_REGIONS: Array[Rect2] = [Rect2(0, 0, 630, 623), Rect2(630, 0, 631, 623),
	Rect2(0, 623, 630, 624), Rect2(630, 623, 631, 624)]
const THROW_PINS: Array[Vector2] = [Vector2(360, 566), Vector2(323, 566), Vector2(383, 559), Vector2(352, 558)]
const THROW_SCARVES: Array[Vector4] = [Vector4(326, 278, 291, 69), Vector4(291, 244, 258, 65),
	Vector4(375, 196, 258, 75), Vector4(334, 232, 281, 79)]
const THROW_BRIMS: Array[Vector2] = [Vector2(322, 215), Vector2(291, 193), Vector2(366, 185), Vector2(328, 206)]
const THROW_LANTERNS: Array[Vector2] = [Vector2(350, 428), Vector2(311, 409), Vector2(413, 419), Vector2(386, 408)]
const THROW_SPADES: Array[Vector2] = [Vector2(124, 394), Vector2(552, 172), Vector2(43, 290), Vector2(101, 401)]

var age := 0.0
var x := 0.0
var floor_y := 0.0
var height := 0.0
var pose := Pose.GLIDE
var contact_point := Vector2.ZERO
var throw_cel := -1

var _atlas: Texture2D
var _throw_atlas: Texture2D
var _track := 0.0
var _plant_world := 0.0
var _release_gap := NEAR
var _clearance := HOVER
var _tilt := 0.0
var _power := 0.60
var _effects := preload("res://scripts/coveiro_surf_fx.gd").new()
var _sprite := preload("res://scripts/coveiro_surf_sprite.gd").new()
var _throw_sprite := preload("res://scripts/coveiro_surf_sprite.gd").new()

func load_art(art) -> bool:
	_atlas = art.landscape(ART)
	if _atlas == null or _atlas.get_size() != Vector2(1774, 887):
		return false
	var regions: Array[Rect2] = []
	for cel in PINS.size():
		var column := cel % 4
		var row := 0 if cel < Pose.PUSH else 1
		var start := Vector2(COLUMNS[column], ROWS[row])
		var end := Vector2(COLUMNS[column + 1], ROWS[row + 1])
		regions.append(Rect2(start, end - start))
	_sprite.configure(regions, PINS, _atlas.get_size(), INK)
	_throw_atlas = art.landscape(THROW_ART)
	if _throw_atlas == null or _throw_atlas.get_size() != Vector2(1261, 1247):
		return false
	_throw_sprite.configure(THROW_REGIONS, THROW_PINS, _throw_atlas.get_size(), INK, THROW_SCARVES, THROW_BRIMS, -1)
	return true

func reset(track: float, anchor: float, ground_y: float) -> void:
	age = 0.0
	_track = track
	x = anchor + FAR
	floor_y = ground_y
	height = 0.0
	pose = Pose.GLIDE
	throw_cel = -1
	_clearance = HOVER
	_tilt = 0.0
	_power = 0.60
	_effects.reset()
	_sprite.reset()
	_throw_sprite.reset()

func advance(delta: float, track: float, anchor: float, ground_y: float, pace := 1.0) -> Contact:
	throw_cel = -1
	var before := age
	var previous_x := x
	var previous_height := height
	var contact := Contact.NONE
	var beat := delta * pace
	age = fposmod(age + beat, PERIOD)
	floor_y = ground_y
	height = 0.0
	_clearance = HOVER + 1.5 * sin(track * 0.014)
	var target_tilt := 0.020 * sin(track * 0.010 + 0.48)

	if age < LOWER_AT or age >= GLIDE_AT:
		var glancing := age >= LOOK_AT and age < LOWER_AT
		var gap := lerpf(FAR, NEAR + 22.0, smoothstep(LOOK_AT, LOWER_AT, age)) if glancing else FAR
		x = anchor + gap
		pose = Pose.GLANCE if glancing else Pose.GLIDE
	elif age < PLANT_AT:
		var lowering := smoothstep(LOWER_AT, PLANT_AT, age)
		x = anchor + lerpf(NEAR + 22.0, NEAR, lowering)
		_clearance = lerpf(HOVER, 2.8, lowering)
		target_tilt = 0.018 * lowering
		pose = Pose.LOWER
	elif age < RELEASE_AT:
		if before < PLANT_AT:
			var plant_track := lerpf(_track, track, clampf((PLANT_AT - before) / beat, 0.0, 1.0))
			_plant_world = plant_track + anchor + NEAR + SHOVEL_REACH
			contact_point = Vector2(_plant_world - track, floor_y)
			contact = Contact.SHOVEL
		x = _plant_world - track - SHOVEL_REACH
		target_tilt = -0.018 * smoothstep(PLANT_AT, RELEASE_AT, age)
		pose = Pose.PLANT
	elif age < LAND_AT:
		if before < RELEASE_AT:
			var release_track := lerpf(_track, track, clampf((RELEASE_AT - before) / beat, 0.0, 1.0))
			_release_gap = _plant_world - release_track - SHOVEL_REACH - anchor
		var travel := (age - RELEASE_AT) / (LAND_AT - RELEASE_AT)
		x = anchor + lerpf(_release_gap, FAR + 12.0, sin(travel * PI * 0.5))
		height = 66.0 * sin(travel * PI)
		_clearance = lerpf(3.3, 2.4, travel)
		target_tilt = lerpf(-0.046, 0.027, smoothstep(0.20, 0.90, travel))
		pose = Pose.PUSH if travel < 0.20 else (Pose.AIR if travel < 0.62 else Pose.DESCEND)
	else:
		var landing := smoothstep(LAND_AT, GLIDE_AT, age)
		x = anchor + lerpf(FAR + 12.0, FAR, landing)
		_clearance = lerpf(2.4, _clearance, landing)
		target_tilt *= landing
		pose = Pose.LAND
		if before < LAND_AT:
			contact_point = Vector2(x + 28.0, floor_y)
			contact = Contact.LANDING
	var speed := (track - _track + x - previous_x) / delta
	var rise := (height - previous_height) / delta
	_track = track
	_tilt = lerpf(_tilt, target_tilt, 1.0 - exp(-delta * 14.0))
	var charge := smoothstep(LOWER_AT, RELEASE_AT, age) * (1.0 - smoothstep(RELEASE_AT, RELEASE_AT + 0.36, age))
	var rebound := smoothstep(LAND_AT - 0.055, LAND_AT + 0.04, age) * (1.0 - smoothstep(LAND_AT + 0.04, GLIDE_AT, age))
	_power = clampf(0.62 + 0.09 * sin(track * 0.017) + charge * 0.36 + rebound * 0.28, 0.0, 1.0)
	var tail := update_ride(delta, speed, rise, rebound)
	match contact:
		Contact.SHOVEL:
			_effects.shovel(contact_point + Vector2(track, 0))
		Contact.LANDING:
			_effects.land(Vector2(x + track, floor_y))
	if before < RELEASE_AT and age >= RELEASE_AT and age < LAND_AT:
		_effects.lift(tail, floor_y)
	return contact

func sail_with_throw(delta: float, track: float, anchor: float, ground_y: float, elevation: float, cel: int, recoil := 0.0) -> void:
	ride_toward(delta, track, anchor + FAR + 109.0 * recoil, ground_y, elevation, Pose.GLIDE, cel, recoil)

func ride_toward(delta: float, track: float, destination: float, ground_y: float, elevation: float,
		stance: Pose, cel := -1, recoil := 0.0) -> void:
	var previous_x := x
	var previous_height := height
	throw_cel = cel
	pose = stance
	x = lerpf(x, destination, 1.0 - exp(-delta * 7.0))
	height = move_toward(height, elevation, 145.0 * delta)
	_clearance = HOVER + 1.85 * sin(track * 0.017)
	var windup := -0.034 if cel == 1 else (0.077 if cel == 2 else 0.0)
	_tilt = lerpf(_tilt, windup + recoil * 0.29 + 0.023 * sin(track * 0.013), 1.0 - exp(-delta * 15.0))
	_power = 0.72 + 0.11 * sin(track * 0.017) + recoil * 0.16
	var speed := (track - _track + x - previous_x) / delta
	_track = track
	floor_y = ground_y
	update_ride(delta, speed, (height - previous_height) / delta, 0.0)

func update_ride(delta: float, speed: float, rise: float, rebound: float) -> Vector2:
	_sprite.advance(delta, speed, rise, rebound, _tilt)
	_throw_sprite.advance(delta, speed, rise, rebound, _tilt)
	var tail := art_point(Vector2(57.0, TAIL_Y[pose]), sprite_origin())
	if throw_cel >= 0:
		tail = throw_art_point(THROW_PINS[throw_cel] + Vector2(-194, -14))
	tail.x += _track
	_effects.advance(delta, tail, floor_y, _power)
	return tail

func sprite_origin() -> Vector2:
	if pose == Pose.PLANT:
		return Vector2(_plant_world - _track, floor_y)
	return Vector2(x, floor_y - height - _clearance)

func art_point(point: Vector2, origin: Vector2) -> Vector2:
	return origin + (point - PINS[pose]).rotated(_tilt) * SCALE

func throw_art_point(point: Vector2) -> Vector2:
	var pin := THROW_PINS[throw_cel]
	return sprite_origin() + (point - pin).rotated(_tilt) * THROW_SCALE

func throw_point() -> Vector2:
	if throw_cel < 0:
		return sprite_origin() + Vector2(-73.0, -59.0)
	return throw_art_point(_throw_sprite.attachment(THROW_SPADES[throw_cel], throw_cel))

func paint(game) -> void:
	if _atlas == null:
		return
	var canvas: Node2D = game.paint_target
	var shadow_size := lerpf(116.0, 62.0, clampf(height / 72.0, 0.0, 1.0))
	game.cemetery_view.shadow(game, Vector2(x, floor_y - 2.0), shadow_size)
	_effects.paint_below(game, _track, Vector2(x, floor_y), height, _power)
	var origin := sprite_origin()

	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	if throw_cel >= 0:
		var pin := THROW_PINS[throw_cel]
		_throw_sprite.paint(canvas, _throw_atlas, throw_cel, Transform2D(_tilt, Vector2.ONE * THROW_SCALE, 0.0, origin))
		var throw_rim := PackedVector2Array([throw_art_point(pin + Vector2(-191, -13)),
			throw_art_point(pin + Vector2(0, -16)), throw_art_point(pin + Vector2(194, -14))])
		var lantern := _throw_sprite.attachment(THROW_LANTERNS[throw_cel], throw_cel)
		_effects.paint_rim(game, throw_rim, throw_art_point(lantern), _power)
		_effects.paint_particles(game, _track)
		return
	_sprite.paint(canvas, _atlas, pose, Transform2D(_tilt, Vector2.ONE * SCALE, 0.0, origin))
	var points := RIM_Y[pose]
	var rim := PackedVector2Array([art_point(Vector2(93, points.x), origin),
		art_point(Vector2(219, points.y), origin), art_point(Vector2(330, points.z), origin)])
	_effects.paint_rim(game, rim, art_point(_sprite.attachment(LANTERNS[pose], pose), origin), _power)
	_effects.paint_particles(game, _track)
