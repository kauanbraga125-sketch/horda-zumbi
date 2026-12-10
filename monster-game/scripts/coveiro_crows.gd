extends RefCounted

enum Result { NONE, HIT, DODGE }

const ART := "historia/coveiro-movimento/corvos-de-brasa"
const WINDUP_AT := 2.66
const CAST_AT := 3.93
const AMBER := Color("ffc268")
const EMBER := Color("fa6d35")
const SPARK := Color("ffe4ac")
const SPEEDS: Array[float] = [245.0, 202.0, 158.0]
const ALTITUDES: Array[float] = [163.0, 190.0, 170.0]
const DELAYS: Array[float] = [0.0, 0.11, 0.22]
const SEPARATED_DELAYS: Array[float] = [0.0, 0.12, 0.53]
const SEPARATED_ALTITUDES: Array[float] = [179.0, 164.0, 179.0]
const CELLS: Array[Rect2] = [Rect2(116, 0, 671, 412), Rect2(978, 91, 687, 352),
	Rect2(116, 563, 659, 324), Rect2(991, 484, 683, 326)]
const EYES: Array[Vector2] = [Vector2(224, 285), Vector2(1082, 285), Vector2(220, 658), Vector2(1099, 658)]
const BEAK_REACH := 13.0
const BODY_TAIL := 30.0
const HORDE_RADIUS := 11.0

var active := false
var age := 0.0
var dodges := 0
var strikes := 0
var impact := Vector2.ZERO
var separated := false
var high_flight := false

var _atlas: Texture2D
var _track := 0.0
var _origin := Vector2.ZERO
var _points := PackedVector2Array()
var _charge := 0.0
var _resolved := false
var _dissolve := 0.0
var _feedback := 0.0
var _speed_scale := 1.0

func load_art(art) -> bool:
	_atlas = art.landscape(ART)
	return _atlas != null and _atlas.get_size() == Vector2(1774, 887)

func reset(track: float) -> void:
	_track = track
	active = false
	age = 0.0
	dodges = 0
	strikes = 0
	_charge = 0.0
	_feedback = 0.0
	_resolved = false
	_dissolve = 0.0
	separated = false
	high_flight = false
	_points.resize(SPEEDS.size())

func lantern(coveiro) -> Vector2:
	var cel: int = coveiro.pose
	return coveiro.art_point(coveiro._sprite.attachment(coveiro.LANTERNS[cel], cel), coveiro.sprite_origin())

func charge(phase: float) -> bool:
	var start := _charge <= 0.0 and phase > WINDUP_AT and phase < CAST_AT
	_charge = smoothstep(WINDUP_AT, CAST_AT, phase) if phase < CAST_AT else 0.0
	return start

func cast(source: Vector2, track: float, in_two_passes := false, above_wave := false, speed_scale := 1.0) -> void:
	active = true
	_track = track
	_origin = source + Vector2(track, 0)
	_points.fill(source)
	age = 0.0
	_resolved = false
	_dissolve = 0.0
	_feedback = 0.0
	separated = in_two_passes
	high_flight = above_wave
	_speed_scale = speed_scale

func time_to_leader(run) -> float:
	var leader: int = run.leader_index()
	if not active or _resolved or leader < 0:
		return INF
	var speed := SPEEDS[0] * _speed_scale
	var x := _origin.x - float(run.world_px) - speed * age
	return (x - BEAK_REACH - HORDE_RADIUS - run.member_x(leader)) / (float(run.speed) + speed)

func advance(delta: float, run) -> Result:
	_feedback = maxf(0.0, _feedback - delta)
	if not active:
		return Result.NONE
	_track = float(run.world_px)
	age += delta
	var rear := INF
	for member: Dictionary in run.members:
		if not member.falling:
			rear = minf(rear, float(member.x))
	var last := -INF
	var victim := -1
	var hit_point := Vector2.ZERO
	var delays := SEPARATED_DELAYS if separated else DELAYS
	var heights := SEPARATED_ALTITUDES if separated else ALTITUDES
	for index in SPEEDS.size():
		var flight := maxf(0.0, age - delays[index])
		var x := _origin.x - _track - SPEEDS[index] * _speed_scale * flight
		var floor_y: float = run.ground_y(x)
		var climbed := smoothstep(0.0, 0.31, flight)
		var height := heights[index] + (77.0 if high_flight else 0.0)
		var y := lerpf(_origin.y, floor_y - height, climbed)
		if separated and index == 2:
			y -= 18.0 * sin(clampf(flight / 0.94, 0.0, 1.0) * PI)
		y += sin(flight * 9.1 + index * 1.28) * 3.9 * climbed
		var before := _points[index]
		_points[index] = Vector2(x, y)
		last = maxf(last, x + BODY_TAIL + HORDE_RADIUS)
		if _resolved or flight < 0.30 or victim >= 0:
			continue
		for member_index: int in run.members.size():
			var member: Dictionary = run.members[member_index]
			if member.falling or float(member.x) < x - BEAK_REACH - HORDE_RADIUS or float(member.x) > before.x + BODY_TAIL + HORDE_RADIUS:
				continue
			var feet := float(member.y)
			if feet - 104.0 <= y + 16.0 and feet - 8.0 >= y - 16.0:
				victim = member_index
				hit_point = Vector2(float(member.x), y)
				break
	if _resolved:
		_dissolve += delta
		active = _dissolve < 0.28
	elif victim >= 0 and run.damage(victim, "corvos_de_brasa"):
		strikes += 1
		_resolved = true
		impact = hit_point
		return Result.HIT
	elif rear != INF and last < rear:
		dodges += 1
		_resolved = true
		_feedback = 0.78
		impact = Vector2(rear, _points[-1].y)
		return Result.DODGE
	elif age > 3.0:
		active = false
	return Result.NONE

func paint(game) -> void:
	if not active:
		return
	var canvas: Node2D = game.paint_target
	var dissolve := 1.0 - smoothstep(0.03, 0.28, _dissolve)
	var source := _origin - Vector2(_track, 0)
	var delays := SEPARATED_DELAYS if separated else DELAYS
	var spark := (1.0 - smoothstep(0.12, delays[-1] + 0.14, age)) * dissolve
	game.cemetery_view.halo(game, source, Vector2(68, 52), Color(AMBER, spark * 0.74))
	if separated and age < delays[-1] + 0.18:
		paint_ember(canvas, source, delays[-1], dissolve)
	for index in range(SPEEDS.size() - 1, -1, -1):
		var flight := age - delays[index]
		if flight <= 0.0:
			continue
		var head := _points[index]
		var form := smoothstep(0.0, 0.14, flight)
		var opacity := form * dissolve
		var frame := posmod(floori(flight * 11.5 + index), CELLS.size())
		var cell := CELLS[frame]
		var scale := 0.121 * (1.0 - 0.047 * index) * lerpf(0.38, 1.0, form)
		var origin := head - (EYES[frame] - cell.position) * scale
		game.cemetery_view.halo(game, head + Vector2(37, 1), Vector2(107, 24), Color(EMBER, opacity * 0.38))
		for trail in 6:
			var life := fposmod(flight * 2.71 + trail * 0.174 + index * 0.29, 1.0)
			var dot := head + Vector2(34.0 + 82.0 * life, 6.5 * sin(life * TAU + index * 2.15))
			var light := opacity * sin(life * PI)
			canvas.draw_line(dot, dot + Vector2(5.8 + life * 5.0, 0.5), Color(EMBER if trail % 2 == 0 else AMBER, light), 1.55, true)
		canvas.draw_texture_rect_region(_atlas, Rect2(origin, cell.size * scale), cell, Color(1, 1, 1, opacity), false, true)

func paint_ember(canvas: Node2D, source: Vector2, launch: float, dissolve: float) -> void:
	var opacity := smoothstep(0.02, 0.13, age) * (1.0 - smoothstep(launch, launch + 0.18, age)) * dissolve
	var radius := lerpf(6.0, 17.0, smoothstep(launch - 0.1, launch + 0.18, age))
	for index in 3:
		var angle := age * 12.0 + index * TAU / 3.0
		var center := source + Vector2(cos(angle) * radius, sin(angle) * radius * 0.70)
		var trail := Vector2(cos(angle - 0.45) * radius, sin(angle - 0.45) * radius * 0.70)
		canvas.draw_line(source + trail, center, Color(EMBER, opacity), 1.8, true)
		canvas.draw_circle(center, 1.65, Color(SPARK, opacity), true, -1.0, true)
	canvas.draw_circle(source, 2.5, Color(AMBER, opacity), true, -1.0, true)

func paint_charge(game, coveiro) -> void:
	if _charge <= 0.0:
		return
	var canvas: Node2D = game.paint_target
	var source := lantern(coveiro)
	var wave := float(game.runner.elapsed) * 8.5
	game.cemetery_view.halo(game, source, Vector2(49, 54), Color(EMBER, _charge * 0.86))
	for index in 6:
		var angle := wave + index * TAU / 6.0
		var feather := source + Vector2(cos(angle) * 16.0, sin(angle) * 13.0 - 6.0)
		canvas.draw_line(feather, feather + Vector2(4.8, -4.6), Color(SPARK, _charge * 0.91), 1.65, true)
	for index in 4:
		var x := float(coveiro.x) - 66.0 - 45.0 * index
		var y: float = game.runner.ground_y(x) - 155.0
		var opacity := _charge * (0.64 + 0.23 * sin(wave - index * 1.16))
		var tip := Vector2(x - 7.0, y)
		canvas.draw_polyline(PackedVector2Array([tip + Vector2(13, -4), tip, tip + Vector2(13, 4)]),
			Color(AMBER, opacity), 1.65, true)

func paint_feedback(game) -> void:
	if high_flight:
		return
	var run = game.runner
	var lead: int = run.leader_index()
	if lead < 0:
		return
	var x: float = run.member_x(lead)
	var floor_y: float = run.ground_y(x)
	if _feedback > 0.0:
		var rise := 22.0 * (1.0 - _feedback / 0.78)
		game.text("DESVIOU!", Vector2(x, floor_y - 137.0 - rise), 19, Color(SPARK, minf(1.0, _feedback * 2.7)), true, true, 2)
		return
	var eta := time_to_leader(run)
	if separated and active and not _resolved and eta <= 0.05:
		game.text("ESPERE O ÚLTIMO!", Vector2(x, floor_y - 224.0), 18, AMBER, true, true, 3)
	elif (separated or strikes + dodges == 0) and eta > 0.05 and eta < 0.63:
		game.text("FIQUE NO CHÃO!", Vector2(x, floor_y - 224.0), 20, AMBER, true, true, 3)
