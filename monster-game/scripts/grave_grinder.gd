extends RefCounted

const ID := MonsterCatalog.GRAVE_GRINDER_POWER
const PICKUP := "grave_grinder"
const CHANCE := 0.16
const CELL := Vector2(960, 704)
const ORIGIN := Vector2(365, 684)
const SCALE := 0.235
const WINDUP := 0.22
const FLIGHT := 0.56
const RETURN := 0.44
const REST := 0.48
const IGNITION := 0.30
const THRUST_TIME := 0.27
const THRUST_KICK := 132.0
const THRUST_ACCELERATION := 480.0
const AFTERGLOW := 0.084
const DESCENT_SPEED := 157.0
const DURATIONS: Array[float] = [8.0, 10.0, 13.0, 18.0]
const AERIAL := ["air_bomb", "helicopter"]
const ROAD := ["bomb", "crate", "spikes", "hump"]
const REGULAR_GUIDES := [
	Vector2(624, 356), Vector2(614, 378), Vector2(598, 400), Vector2(573, 417),
	Vector2(546, 421), Vector2(480, 379), Vector2(486, 377), Vector2(469, 396),
	Vector2(519, 432), Vector2(541, 429), Vector2(564, 424), Vector2(586, 406),
	Vector2(602, 385), Vector2(614, 363), Vector2(622, 352), Vector2(624, 350),
]
const EMPTY_GUIDES := [
	Vector2(632, 367), Vector2(605, 409), Vector2(555, 437), Vector2(487, 377),
	Vector2(526, 422), Vector2(572, 433), Vector2(608, 396), Vector2(639, 360),
]
const TURBO_GUIDES := [Vector2(640, 359), Vector2(631, 396), Vector2(651, 400), Vector2(623, 359)]
const EXHAUST_NEAR := [Vector2(302, 475), Vector2(219, 433), Vector2(224, 409), Vector2(261, 423)]
const EXHAUST_FAR := [Vector2(272, 455), Vector2(185, 407), Vector2(210, 375), Vector2(238, 397)]
const EXHAUST_PITCH := [2.19, 2.61, 2.88, 2.66]
const TURBO_WRIST_PITCH := [-0.49, -0.27, -0.24, -0.30]

enum FlightState { READY, WINDING, OUTBOUND, INBOUND }

var left := 0.0
var duration := DURATIONS[0]
var upgraded := false
var turbo_upgraded := false
var state := FlightState.READY
var age := 0.0
var cooldown := 0.0
var road_dip := 0.0
var owner := -1
var target: Dictionary = {}
var start := Vector2.ZERO
var destination := Vector2.ZERO
var position := Vector2.ZERO
var direction := Vector2.RIGHT
var pitch := 0.0
var trail: Array[Vector2] = []

func active() -> bool:
	return left > 0.0

func detached() -> bool:
	return state == FlightState.OUTBOUND or state == FlightState.INBOUND

func reset() -> void:
	left = 0.0
	road_dip = 0.0
	cooldown = 0.0
	clear_flight()

func clear_flight() -> void:
	state = FlightState.READY
	age = 0.0
	owner = -1
	target = {}
	trail.clear()

func activate(run, pickup: Vector2) -> void:
	reset()
	var level := MonsterCatalog.ordered_power_level(ID, run.power_levels)
	upgraded = level >= 2
	turbo_upgraded = level >= 3
	duration = run.bird.timed_bonus_duration(DURATIONS[level - 1], run)
	left = duration
	emit_at(run, "grinder_on", pickup)

func stop(run) -> void:
	reset()
	run.bird.bonus_ended()
	run.events.append({"type": "grinder_end"})

func advance(run, dt: float) -> void:
	if not active():
		return
	if left <= dt or run.space.active or run.sky.active or run.sewer.active:
		stop(run)
		return
	left -= dt
	cooldown = maxf(0.0, cooldown - dt)
	road_dip = maxf(0.0, road_dip - dt)

static func frame(member: Dictionary) -> int:
	var phase := float(member.run_phase)
	return mini(15, floori(fposmod(phase, 1.0) * 16.0))

func pitch_for(member: Dictionary, leading: bool) -> float:
	if leading and road_dip > 0.0 and not detached():
		return sin(road_dip / 0.22 * PI) * 0.34
	return clampf(float(member.vy) / 3500.0, -0.12, 0.14)

func turbo_pose(member: Dictionary) -> int:
	if not active() or not turbo_upgraded or member.falling:
		return -1
	if int(member.air_jumps) == 0:
		return 3 if fired_this_jump(member) and float(member.land_left) > 0.11 else -1
	if not fired_this_jump(member) and float(member.air_time) < IGNITION + 0.025:
		return 0
	if fired_this_jump(member) and float(member.air_time) < IGNITION + 0.21:
		return 1
	var clearance := float(member.get("surface_y", member.y)) - float(member.y)
	return 3 if float(member.vy) > 0.0 and clearance <= 82.0 else 2

func fired_this_jump(member: Dictionary) -> bool:
	return int(member.get("grinder_turbo_wave", -2)) == int(member.wave_id)

func jet_available(member: Dictionary) -> bool:
	return active() and turbo_upgraded and not member.falling and int(member.air_jumps) > 0

func jet_strength(run, member: Dictionary) -> float:
	if not jet_available(member):
		return 0.0
	return clampf((float(member.get("grinder_jet_until", -1.0)) - float(run.elapsed)) / AFTERGLOW, 0.0, 1.0)

func body_offset(member: Dictionary, point: Vector2, leading: bool) -> Vector2:
	return ((point - ORIGIN) * SCALE).rotated(pitch_for(member, leading))

func exhaust(member: Dictionary, pose: int, leading: bool, rear: bool) -> Vector2:
	var point: Vector2 = EXHAUST_FAR[pose] if rear else EXHAUST_NEAR[pose]
	return Vector2(float(member.x), float(member.y)) + body_offset(member, point, leading)

func boost_jump(run, member: Dictionary, hold_step: float, held: bool, leading: bool) -> void:
	if not held or not jet_available(member):
		return
	var from := float(member.air_time)
	var burning := maxf(0.0, minf(from + hold_step, IGNITION + THRUST_TIME) - maxf(from, IGNITION))
	if not fired_this_jump(member):
		if burning <= 1e-06:
			return
		member.grinder_turbo_wave = int(member.wave_id)
		member.vy = float(member.vy) - THRUST_KICK
		var spark := exhaust(member, 1, leading, false)
		run.events.append({"type": "grinder_ignite", "x": spark.x, "y": spark.y, "leading": leading})
	member.vy = float(member.vy) - THRUST_ACCELERATION * burning
	member.grinder_jet_until = float(run.elapsed) + AFTERGLOW
	if int(member.formation_rank) < 6 and float(run.elapsed) >= float(member.get("grinder_smoke_at", -1.0)):
		member.grinder_smoke_at = float(run.elapsed) + (0.047 if burning > 0.0 else 0.072)
		var pose := turbo_pose(member)
		var mouth := exhaust(member, pose, leading, false)
		var angle: float = EXHAUST_PITCH[pose] + pitch_for(member, leading)
		run.events.append({"type": "grinder_exhaust", "x": mouth.x, "y": mouth.y, "angle": angle})

func descend_with_jet(member: Dictionary, dt: float, held: bool) -> bool:
	if not held or not jet_available(member) or not fired_this_jump(member) or float(member.vy) < 0.0 or dt <= 0.0:
		return false
	var speed := minf(float(member.vy), DESCENT_SPEED)
	var next_speed := minf(speed + HordeBalance.GRAVITY * dt, DESCENT_SPEED)
	member.y = float(member.y) + (speed + next_speed) * 0.5 * dt
	member.vy = next_speed
	member.air_time = float(member.air_time) + dt
	return true

func wrist(run, member: Dictionary, empty: bool) -> Vector2:
	var index := frame(member)
	var pose := turbo_pose(member)
	var guide: Vector2 = TURBO_GUIDES[pose] if pose >= 0 else (EMPTY_GUIDES[index >> 1] if empty else REGULAR_GUIDES[index])
	return Vector2(float(run.world_px) + float(member.x), float(member.y)) + body_offset(member, guide, true)

func emit_at(run, event: String, point: Vector2) -> void:
	run.events.append({"type": event, "x": point.x, "y": point.y})

func cut(run, entity: Dictionary, point: Vector2, aerial: bool) -> void:
	if entity.taken:
		return
	if MonsterCatalog.VEHICLES.has(entity.kind):
		entity.grinder_sawn = true
		run.flip_vehicle(entity)
	else:
		entity.taken = true
		if entity.kind in ["bomb", "air_bomb"]:
			run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken", 0)) + 1
	run.events.append({"type": "grinder_cut", "x": point.x, "y": point.y,
		"object": entity.kind, "aerial": aerial})

func cut_road(run, lead: Dictionary) -> void:
	var foot := Vector2(float(lead.x), float(lead.y))
	var reach := Rect2(foot + Vector2(-16.0, -99.0), Vector2(144.0, 102.0))
	for entity: Dictionary in run.entities:
		if entity.taken:
			continue
		var vehicle := MonsterCatalog.VEHICLES.has(entity.kind)
		if not vehicle and entity.kind not in ROAD:
			continue
		# A horda ainda pode passar por cima do teto sem destruir o veículo.
		if vehicle and foot.y <= float(entity.y) - float(entity.roof) + 3.0:
			continue
		var bounds := HordeCourse.hazard_rect(run, entity)
		bounds.position.x -= float(run.world_px)
		if reach.intersects(bounds):
			road_dip = 0.22
			var point := Vector2(clampf(foot.x + 104.0, bounds.position.x + 8.0, bounds.end.x - 8.0),
				clampf(foot.y - 58.0, bounds.position.y + 8.0, bounds.end.y - 9.0))
			cut(run, entity, point, false)

func acquire(run, lead: Dictionary) -> Dictionary:
	var candidate: Dictionary = {}
	var reach := minf(650.0, float(run.view_right) - float(lead.x) - 20.0)
	for entity: Dictionary in run.entities:
		if entity.taken or entity.kind not in AERIAL:
			continue
		var distance := float(entity.x) - float(lead.x)
		if distance >= 145.0 and distance <= reach and float(entity.y) < float(lead.y) - 96.0:
			reach = distance
			candidate = entity
	return candidate

func follow(run, dt: float) -> void:
	if not active():
		return
	var lead_index: int = run.leader_index()
	if lead_index < 0:
		clear_flight()
		return
	var lead: Dictionary = run.members[lead_index]
	cut_road(run, lead)
	if not upgraded:
		return
	if state != FlightState.READY and owner != int(lead.id):
		clear_flight()
		cooldown = REST
		return
	age += dt
	match state:
		FlightState.READY:
			if cooldown > 0.0 or left < WINDUP + FLIGHT + RETURN:
				return
			target = acquire(run, lead)
			if not target.is_empty():
				owner = int(lead.id)
				state = FlightState.WINDING
				age = 0.0
				emit_at(run, "grinder_windup", wrist(run, lead, false) - Vector2(float(run.world_px), 0))
		FlightState.WINDING:
			if target.taken:
				clear_flight()
			elif age >= WINDUP:
				start = wrist(run, lead, true)
				position = start
				destination = aim_at(run)
				direction = Vector2.RIGHT
				state = FlightState.OUTBOUND
				age = 0.0
				emit_at(run, "grinder_launch", start - Vector2(float(run.world_px), 0))
		FlightState.OUTBOUND:
			if target.taken or float(target.x) < float(lead.x):
				begin_return()
				return
			destination = aim_at(run)
			var beat := clampf(age / FLIGHT, 0.0, 1.0)
			move_saw(destination, beat, 107.0)
			if beat >= 1.0:
				var box := HordeCourse.hazard_rect(run, target)
				var tip := position + Vector2.from_angle(pitch) * 37.0
				if box.grow(15.0).has_point(tip):
					cut(run, target, tip - Vector2(float(run.world_px), 0), true)
				begin_return()
		FlightState.INBOUND:
			var beat := clampf(age / RETURN, 0.0, 1.0)
			var socket := wrist(run, lead, true).lerp(wrist(run, lead, false), smoothstep(0.72, 1.0, beat))
			move_saw(socket, beat, 61.0)
			var pose := turbo_pose(lead)
			var wrist_pitch := float(TURBO_WRIST_PITCH[pose]) + pitch_for(lead, true) if pose >= 0 else 0.0
			pitch = lerpf(pitch, wrist_pitch, smoothstep(0.45, 1.0, beat))
			if beat >= 1.0:
				emit_at(run, "grinder_dock", socket - Vector2(float(run.world_px), 0))
				clear_flight()
				cooldown = REST

func aim_at(run) -> Vector2:
	return HordeCourse.hazard_rect(run, target).get_center() - Vector2(33.0, 0)

func begin_return() -> void:
	start = position
	state = FlightState.INBOUND
	age = 0.0

func move_saw(goal: Vector2, beat: float, arc: float) -> void:
	var t := smoothstep(0.0, 1.0, beat)
	var next := start.lerp(goal, t) - Vector2(0.0, sin(t * PI) * arc)
	var velocity := next - position
	if velocity.length_squared() > 0.04:
		direction = velocity.normalized()
		pitch = clampf(atan2(velocity.y, maxf(2.0, absf(velocity.x))), -1.12, 1.12)
	position = next
	if trail.is_empty() or trail[-1].distance_to(position) > 3.0:
		trail.append(position)
	if trail.size() > 13:
		trail.pop_front()
