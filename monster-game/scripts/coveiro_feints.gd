extends RefCounted

enum Kind { LANTERN_DESCENDS, LANTERN_ASCENDS, BELL }

const WINDUP_AT := 1.70
const CAST_AT := 2.23
const LANTERN_SPEED := 145.0
const LANTERN_SWAPS_AT := 0.23
const LANTERN_SWAPPED_AT := 0.49
const LANTERN_LOW := 29.0
const LANTERN_HIGH := 173.0
const LANTERN_HIT := Vector2(26.0, 24.0)
const BELL_SPEED := 214.0
const BELL_TURN_AT := 1.24
const BELL_RETURN_AT := 1.79
const BELL_ROLL_SPEED := 435.0
const BELL_ACCELERATION := 0.095
const BELL_HIT := Vector2(32.0, 20.0)
const BELL_LOW := 27.0
const BELL_HIGH := 169.0
const FADE_TIME := 0.28
const GOLD := Color("ffca76")
const ICE := Color("9ee6fb")
const VIOLET := Color("d3a2ff")

var active := false
var kind: int = Kind.LANTERN_DESCENDS
var age := 0.0
var point := Vector2.ZERO
var mirror := Vector2.ZERO
var strikes := 0
var dodges := 0
var floor_y := HordeRun.FLOOR
var turn_x := INF
var result_at := -INF
var _origin := Vector2.ZERO
var _born := 0.0
var _ended_at := INF
var _hit := false

func reset() -> void:
	active = false
	strikes = 0
	dodges = 0
	result_at = -INF

func throw_frame(phase: float) -> int:
	if phase < WINDUP_AT or phase >= CAST_AT + 0.29:
		return -1
	if phase < CAST_AT - 0.23:
		return 0
	if phase < CAST_AT:
		return 1
	return 2 if phase < CAST_AT + 0.13 else 3

func cast(spell: int, source: Vector2, game) -> void:
	var run = game.runner
	kind = spell
	active = true
	age = 0.0
	point = source
	mirror = source
	floor_y = run.ground_y(source.x)
	_origin = source + Vector2(run.world_px, 0)
	_born = run.elapsed
	_ended_at = INF
	_hit = false
	turn_x = INF
	result_at = -INF
	game.effects.spark(source, VIOLET if kind == Kind.BELL else GOLD, 10)
	game.sound.play("creeper_wing", -16)
	game.sound.play("metal_push", -24)

func lantern_position(track: float, is_mirror: bool, flight: float) -> Vector2:
	var climbs := (kind == Kind.LANTERN_ASCENDS) != is_mirror
	var change := smoothstep(LANTERN_SWAPS_AT, LANTERN_SWAPPED_AT, flight)
	var altitude := lerpf(LANTERN_LOW, LANTERN_HIGH, change) if climbs else lerpf(LANTERN_HIGH, LANTERN_LOW, change)
	var enter := smoothstep(0.0, 0.21, flight)
	var x := _origin.x - track - LANTERN_SPEED * flight
	if is_mirror:
		x -= 53.0 * smoothstep(0.0, 0.32, flight)
	var y := lerpf(_origin.y, floor_y - altitude, enter) + enter * 2.4 * sin(flight * 14.0)
	return Vector2(x, y)

func bell_position(track: float, flight: float) -> Vector2:
	if turn_x == INF or flight < BELL_TURN_AT:
		var begin := smoothstep(0.0, 0.30, flight)
		return Vector2(_origin.x - track - BELL_SPEED * flight, lerpf(_origin.y, floor_y - BELL_HIGH, begin))
	if flight < BELL_RETURN_AT:
		var turn := inverse_lerp(BELL_TURN_AT, BELL_RETURN_AT, flight)
		var y := floor_y - lerpf(BELL_HIGH, BELL_LOW, smoothstep(0.08, 0.89, turn))
		return Vector2(turn_x - 22.0 * sin(turn * PI), y)
	var roll := flight - BELL_RETURN_AT
	var distance := BELL_ROLL_SPEED * (roll - BELL_ACCELERATION * (1.0 - exp(-roll / BELL_ACCELERATION)))
	var bounce := 11.0 * absf(sin(roll * 18.0)) * exp(-roll * 3.7)
	return Vector2(turn_x + distance, floor_y - BELL_LOW - bounce)

func time_to_lantern(run) -> float:
	var leader: int = run.leader_index()
	if not active or kind == Kind.BELL or _hit or _ended_at != INF or leader < 0:
		return INF
	return (point.x - LANTERN_HIT.x - run.member_x(leader)) / (float(run.speed) + LANTERN_SPEED)

func time_to_bell_return(run) -> float:
	if not active or kind != Kind.BELL or turn_x == INF or _ended_at != INF:
		return INF
	var rear := INF
	for member: Dictionary in run.members:
		if not member.falling:
			rear = minf(rear, float(member.x))
	var distance := maxf(0.0, rear - BELL_HIT.x - turn_x)
	# The short acceleration ramp offsets arrival by roughly one ramp constant.
	return BELL_RETURN_AT + distance / BELL_ROLL_SPEED + BELL_ACCELERATION - age

func opacity() -> float:
	return smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.0, FADE_TIME, age - _ended_at))

func advance(game) -> void:
	if not active:
		return
	var run = game.runner
	var previous_age := age
	var previous := point
	age = float(run.elapsed) - _born
	var track: float = run.world_px
	var bell := kind == Kind.BELL
	if bell:
		if turn_x == INF and age >= BELL_TURN_AT:
			var overshoot: float = (age - BELL_TURN_AT) * run.speed
			turn_x = _origin.x - track - BELL_SPEED * BELL_TURN_AT + overshoot
			game.sound.play("chapel_bell", -19)
			game.effects.spark(Vector2(turn_x, floor_y - BELL_HIGH), VIOLET, 9)
		point = bell_position(track, age)
		if previous_age < BELL_RETURN_AT and age >= BELL_RETURN_AT:
			game.effects.dust(point + Vector2(0, BELL_LOW), 9, 0.8)
			game.effects.spark(point, VIOLET, 11)
			game.sound.play("heavy_land", -19)
	else:
		point = lantern_position(track, false, age)
		mirror = lantern_position(track, true, age)
		if previous_age < LANTERN_SWAPPED_AT and age >= LANTERN_SWAPPED_AT:
			game.effects.spark(point, GOLD, 7)
			game.sound.play("soul_capture", -26)
	if _ended_at != INF:
		active = age < _ended_at + FADE_TIME
		return
	var returning := bell and age >= BELL_RETURN_AT
	var dangerous := age >= LANTERN_SWAPPED_AT if not bell else (age >= 0.24 and (age < BELL_TURN_AT or returning))
	if dangerous and not _hit:
		hit_members(game, previous, BELL_HIT if bell else LANTERN_HIT)
	var rear := INF
	var front := -INF
	for member: Dictionary in run.members:
		if not member.falling:
			rear = minf(rear, float(member.x))
			front = maxf(front, float(member.x))
	var passed := returning and point.x - BELL_HIT.x > front if bell else point.x + LANTERN_HIT.x < rear
	if passed or age >= 3.42:
		_ended_at = age
		if not _hit and rear != INF:
			dodges += 1
			result_at = run.elapsed
			game.sound.play("perfect", -23)
			game.effects.spark(point, ICE, 6)

func hit_members(game, previous: Vector2, extent: Vector2) -> void:
	var run = game.runner
	var left := minf(previous.x, point.x) - extent.x
	var right := maxf(previous.x, point.x) + extent.x
	var top := minf(previous.y, point.y) - extent.y
	var bottom := maxf(previous.y, point.y) + extent.y
	for index in run.members.size():
		var member: Dictionary = run.members[index]
		if member.falling or float(member.x) < left or float(member.x) > right:
			continue
		var feet := float(member.y)
		if feet - 101.0 > bottom or feet - 5.0 < top:
			continue
		var cause := "sino_de_volta" if kind == Kind.BELL else "lanternas_espelho"
		if run.damage(index, cause):
			_hit = true
			strikes += 1
			game.effects.spark(point, GOLD if kind != Kind.BELL else VIOLET, 12)
			break
