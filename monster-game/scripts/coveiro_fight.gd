extends RefCounted

enum State { ATTACK, PICKUP, COUNTER }
enum Result { NONE, REPEAT_ATTACK, NEXT_ROUND, WON }
enum Hit { NONE, HEART, SHIELD, FINAL }

const MAX_HEALTH := 3
const SHARD_TO_LEADER := 450.0
const SHARD_REACH := Vector2(30.0, 37.0)
const SHARD_HEIGHTS := [86.0, 124.0, 158.0]
const SHARD_TAKEOFF := [102.0, 124.0, 143.0]
const HIT_AT := 0.53
const END_COUNTER := 1.81
const LUNAR := Color("a9f8f2")
const GOLD := Color("fdd296")
const LILAC := Color("d6a1ff")

var health := MAX_HEALTH
var level := 1
var shielded := false
var state: State = State.ATTACK
var hit: Hit = Hit.NONE
var round_started := 0.0
var state_started := 0.0
var shard_world := Vector2.ZERO
var launch_world := Vector2.ZERO
var impact_world := Vector2.ZERO
var missed_at := -INF
var road_end := 0.0

func start(run, checkpoint: bool) -> void:
	if not checkpoint:
		health = MAX_HEALTH
		level = 1
		shielded = false
	start_round(run)

func start_round(run) -> void:
	state = State.ATTACK
	hit = Hit.NONE
	round_started = float(run.elapsed)
	missed_at = -INF

func pace() -> float:
	return [1.0, 1.19, 1.23][level - 1]

func offer_shard(run) -> void:
	var x := HordeRun.ANCHOR + SHARD_TO_LEADER
	var height: float = SHARD_HEIGHTS[level - 1]
	if level == 3 and not shielded:
		height += 14.0
	shard_world = Vector2(float(run.world_px) + x, run.ground_y(x) - 48.0 - height)
	state = State.PICKUP
	state_started = float(run.elapsed)

func shard_point(run) -> Vector2:
	return shard_world - Vector2(run.world_px, 3.5 * sin(float(run.elapsed) * 7.0))

func counter_target(center: Vector2) -> Vector2:
	return center - Vector2(64.0, 0.0) if shielded else center

func plan_road(run) -> void:
	var start := HordeRun.ANCHOR
	if level == 2:
		run.add_entity("spikes", start + 462.0, HordeRun.FLOOR, 0, 49.0)
		run.add_entity("collapse", start + 897.0, HordeRun.FLOOR, 0, 132.0)
		road_end = float(run.world_px) + start + 1029.0
	else:
		var opening := "gap" if shielded else "collapse"
		run.add_entity(opening, start + 441.0, HordeRun.FLOOR, 0, 151.0)
		run.add_entity("bomb", start + 634.0, HordeRun.FLOOR, 0, 65.0)
		run.add_entity("spikes", start + 1018.0, HordeRun.FLOOR, 0, 56.0)
		road_end = float(run.world_px) + start + 1046.0

func road_clear(run) -> bool:
	for member: Dictionary in run.members:
		if not member.falling and float(run.world_px) + float(member.x) < road_end + 92.0:
			return false
	return run.active_count() > 0

func advance(game, target: Vector2) -> Result:
	var run = game.runner
	var clock: float = run.elapsed
	var track: float = run.world_px
	if state == State.PICKUP:
		var point := shard_point(run)
		var rear := INF
		for member: Dictionary in run.members:
			if member.falling:
				continue
			var x: float = member.x
			rear = minf(rear, x)
			var chest := float(member.y) - 48.0
			if absf(point.x - x) <= SHARD_REACH.x and absf(point.y - chest) <= SHARD_REACH.y:
				state = State.COUNTER
				state_started = clock
				launch_world = point + Vector2(track, 0.0)
				game.sound.play("soul_capture", -12)
				game.effects.spark(point, LUNAR, 19)
				return Result.NONE
		if rear != INF and point.x + 77.0 < rear:
			state = State.ATTACK
			missed_at = clock
			game.sound.play("ui_denied", -16)
			return Result.REPEAT_ATTACK
	elif state == State.COUNTER:
		var age := clock - state_started
		if age >= HIT_AT and hit == Hit.NONE:
			var contact := counter_target(target)
			impact_world = contact + Vector2(track, 0.0)
			apply_hit(game, contact)
		if age >= END_COUNTER:
			if health == 0:
				return Result.WON
			if hit == Hit.HEART:
				level += 1
				shielded = level == 3
			return Result.NEXT_ROUND
	return Result.NONE

func apply_hit(game, point: Vector2) -> void:
	if shielded:
		shielded = false
		hit = Hit.SHIELD
	else:
		health -= 1
		hit = Hit.FINAL if health == 0 else Hit.HEART
	game.effects.spark(point, LILAC if hit == Hit.SHIELD else LUNAR, 46)
	game.effects.spark(point, GOLD, 15)
	game.sound.play("glass_break" if hit == Hit.SHIELD else "space_smash", -12)
	if hit == Hit.FINAL:
		game.sound.play("chapel_bell", -14)
	game.shake = maxf(game.shake, 8.0)
