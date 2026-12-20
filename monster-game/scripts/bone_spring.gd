extends RefCounted

const ID := MonsterCatalog.BONE_SPRING_POWER
const PICKUP := "bone_spring"
const CHANCE := 0.14
const REVEAL_PROGRESS := 0.42
const KICK_SPEED := 550.0
const REBOUND_SPEED := 410.0
const BOMB_RANGE := 310.0

var level := 1
var duration := 8.0
var left := 0.0
var pickup_world := Vector2.ZERO
var ended_at := -INF
var echo_delays: Dictionary = {}
var shot: Dictionary = {}

func reset() -> void:
	left = 0.0
	ended_at = -INF
	pickup_world = Vector2.ZERO
	echo_delays.clear()
	shot.clear()

func active() -> bool:
	return left > 0.0

func transforming(run) -> bool:
	return run.transform_kind == ID and run.transform_left > 0.0

func prepare(run, point: Vector2) -> void:
	reset()
	level = MonsterCatalog.ordered_power_level(ID, run.power_levels)
	pickup_world = point + Vector2(float(run.world_px), 0.0)
	run.transform_kind = ID
	run.transform_left = run.transform_duration
	run.events.append({"type": "bone_start"})

func activate(run) -> void:
	duration = run.bird.timed_bonus_duration(13.0 if level >= 4 else 8.0, run)
	left = duration
	run.events.append({"type": "bone_on"})

func advance(run, dt: float) -> void:
	if not active():
		return
	left = 0.0 if run.space.active or run.sky.active or run.sewer.active else maxf(0.0, left - dt)
	if left == 0.0:
		stop(run)

func stop(run) -> void:
	left = 0.0
	ended_at = float(run.elapsed)
	echo_delays.clear()
	shot.clear()
	run.bird.bonus_ended()
	run.events.append({"type": "bone_end"})

# Keep the normal travel-based timing of the jump wave for every follower.
func press_in_air(run, member: Dictionary) -> bool:
	if not active() or int(member.air_jumps) == 0 or HordeJump.grounded(run, member):
		return false
	if int(member.air_jumps) != 1:
		return true
	var wave := int(member.wave_id)
	for previous in echo_delays.keys():
		if int(previous) < wave - 8:
			echo_delays.erase(previous)
	echo_delays[wave] = float(run.elapsed) - float(member.last_jump_at)
	run.jump_buffer_until = -1.0
	kick(run, member, true)
	run.events.append({"type": "bone_kick", "x": member.x, "y": member.y})
	if level >= 2:
		throw_vertebra(run, member)
	return true

func echo(run, member: Dictionary) -> void:
	if not active() or member.falling or int(member.air_jumps) != 1 or not echo_delays.has(member.wave_id):
		return
	if float(run.elapsed) + 0.00001 >= float(member.last_jump_at) + float(echo_delays[member.wave_id]):
		kick(run, member)

func kick(run, member: Dictionary, lead := false) -> void:
	member.air_jumps = 2
	member.bone_kick_at = float(run.elapsed)
	member.bone_kick_lead = lead
	impulse(member, minf(-KICK_SPEED, float(member.vy)))

func impulse(member: Dictionary, velocity: float) -> void:
	member.vy = velocity
	member.air_time = 0.0
	member.coyote = 0.0
	member.hold_open = false
	member.release_left = 0.0
	member.land_left = 0.0

func throw_vertebra(run, member: Dictionary) -> void:
	if not shot.is_empty():
		return
	var from_x := float(member.x)
	var nearest := BOMB_RANGE
	var target: Dictionary = {}
	for entity in run.entities:
		if entity.taken or entity.kind != "bomb":
			continue
		var distance := float(entity.x) - from_x
		if distance >= 48.0 and distance < nearest:
			target = entity
			nearest = distance
	if target.is_empty() or not run.terrain.safe_span(float(run.world_px) + from_x, float(run.world_px) + float(target.x)):
		return
	for entity in run.entities:
		if entity.taken or (entity.kind != "gap" and not entity.get("collapsed", false)):
			continue
		if float(entity.x) < float(target.x) and float(entity.x) + float(entity.width) > from_x:
			return
	var ground := float(target.y)
	shot = {"target": target, "origin": Vector2(float(run.world_px) + from_x + 12.0, float(member.y) - 4.0),
		"end_x": float(run.world_px) + float(target.x), "ground": ground, "age": 0.0,
		"duration": clampf(nearest / 720.0, 0.19, 0.49), "bounces": 0}

func shot_position(progress: float) -> Vector2:
	var origin: Vector2 = shot.origin
	var x := lerpf(origin.x, float(shot.end_x), progress)
	var ground := float(shot.ground) - 12.0
	if progress < 0.29:
		return Vector2(x, lerpf(origin.y, ground, pow(progress / 0.29, 1.28)))
	if progress < 0.64:
		return Vector2(x, ground - 37.0 * sin(PI * (progress - 0.29) / 0.35))
	var hop := (progress - 0.64) / 0.36
	return Vector2(x, ground - 33.0 * sin(2.2 * hop) - 6.0 * hop)

func advance_shot(run, dt: float) -> void:
	if shot.is_empty():
		return
	var target: Dictionary = shot.target
	if target.taken:
		shot.clear()
		return
	shot.age += dt
	var progress := minf(1.0, float(shot.age) / float(shot.duration))
	var bounces := int(progress >= 0.29) + int(progress >= 0.64)
	while int(shot.bounces) < bounces:
		var point := shot_position(0.29 if int(shot.bounces) == 0 else 0.64)
		run.events.append({"type": "bone_tick", "x": point.x - float(run.world_px), "y": point.y + 12.0})
		shot.bounces += 1
	if progress < 1.0:
		return
	target.taken = true
	run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken", 0)) + 1
	run.events.append({"type": "bone_bomb", "x": target.x, "y": shot_position(1.0).y})
	shot.clear()

func bite_roof(run, member: Dictionary, support: Dictionary) -> bool:
	if not active() or level < 3 or int(member.air_jumps) != 2 or int(support.roof) < 0:
		return false
	for vehicle in run.physics_surfaces:
		if int(vehicle.id) != int(support.roof) or vehicle.taken or not MonsterCatalog.VEHICLES.has(vehicle.kind):
			continue
		var roof := float(support.y)
		var x := float(member.x)
		var impact := Vector2(x, roof - clampf(float(vehicle.height) - float(vehicle.roof) - 6.0, 0.0, 16.0))
		for companion in run.members:
			if companion.id == member.id or companion.falling:
				continue
			if absf(float(companion.x) - x) <= 108.0 and absf(float(companion.y) - roof) <= 34.0:
				companion.air_jumps = 3
				companion.bone_bite_at = float(run.elapsed)
				companion.reform_hold_until = float(run.elapsed) + 0.22
				impulse(companion, minf(float(companion.vy), -REBOUND_SPEED * 0.9))
		member.y = roof
		member.air_jumps = 3
		member.bone_bite_at = float(run.elapsed)
		member.reform_hold_until = float(run.elapsed) + 0.22
		impulse(member, -REBOUND_SPEED)
		vehicle.bone_bitten = true
		run.events.append({"type": "bone_bite", "x": impact.x, "y": impact.y, "member": int(member.id)})
		run.flip_vehicle(vehicle)
		return true
	return false
