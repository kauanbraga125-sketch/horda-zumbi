extends RefCounted

const ID := MonsterCatalog.UNDERBITE_POWER
const PICKUP := "underbite"
const CHANCE := 0.16
const DURATION := [8.0, 10.0, 15.0, 17.0]
const DIVE_TIME := 0.58
const RISE_TIME := 0.63
const BITE_TIME := 1.03
const BITE_HIT := 0.59
const RISE_REACH := 157.0
const MIN_DIG_DISTANCE := 124.0

var left := 0.0
var duration := 8.0
var level := 1
var pickup_world := Vector2.ZERO
var route: Dictionary = {}
var journeys: Dictionary = {}
var uses := 0
var rescues := 0
var flips := 0

func reset() -> void:
	left = 0.0
	route.clear()
	journeys.clear()
	uses = 0
	rescues = 0
	flips = 0

func active() -> bool:
	return left > 0.0 or not route.is_empty()

func busy() -> bool:
	return not route.is_empty()

func transforming(run) -> bool:
	return run.transform_kind == ID and run.transform_left > 0.0

func prepare(run, point: Vector2) -> void:
	reset()
	level = MonsterCatalog.ordered_power_level(ID, run.power_levels)
	pickup_world = point + Vector2(float(run.world_px), 0)
	run.transform_kind = ID
	run.transform_left = run.transform_duration
	run.events.append({"type": "underbite_start", "x": point.x, "y": point.y})

func activate(run) -> void:
	duration = run.bird.timed_bonus_duration(DURATION[level - 1], run)
	left = duration
	run.events.append({"type": "underbite_on"})

func stop(run) -> void:
	left = 0.0
	route.clear()
	journeys.clear()
	run.bird.bonus_ended()
	run.events.append({"type": "underbite_end"})

func advance(run, dt: float) -> void:
	if not active(): return
	left = maxf(0.0, left - dt)
	if run.space.active or run.sewer.active or run.sky.active or (left <= 0.0 and not busy()):
		stop(run)

func available(run) -> bool:
	return left > 0.0 and not busy() and not run.dead and not run.bird.rescue_pending()

func travelling(run, member: Dictionary) -> bool:
	var journey: Dictionary = journeys.get(int(member.id), {})
	return not journey.is_empty() and float(run.elapsed) >= float(journey.start)

func bite_progress(run) -> float:
	if not busy() or route.vehicle.is_empty(): return -1.0
	var path: Dictionary = journeys.get(int(route.leader), {})
	if path.is_empty(): return -1.0
	var rising := (float(run.elapsed) - float(path.start) - DIVE_TIME - float(path.travel)) / BITE_TIME
	return rising if rising >= 0.0 and rising < 1.0 else -1.0

func limit_before_gap(run, first: float, limit: float) -> float:
	var scroll: float = run.world_px
	var at := first + 18.0
	while at <= limit:
		if not run.has_floor(at - scroll): return at - 25.0
		at += 18.0
	return limit

func exit_clear(run, absolute: float, vehicle: Dictionary) -> bool:
	var scroll: float = run.world_px
	var next_x := absolute + RISE_REACH
	if limit_before_gap(run, absolute - 18.0, next_x + 30.0) < next_x + 29.0:
		return false
	var floor_y: float = run.ground_y(next_x - scroll)
	var arrival := Rect2(next_x - 30.0, floor_y - 105.0, 85.0, 107.0)
	for e: Dictionary in run.entities:
		if e.taken or (not vehicle.is_empty() and int(e.id) == int(vehicle.id)): continue
		if float(e.x) + scroll < next_x - 420.0 or float(e.x) + scroll > next_x + 420.0: continue
		var hazard := HordeCourse.hazard_rect(run, e)
		if hazard.has_area() and hazard.intersects(arrival): return false
	return true

func dig(run) -> bool:
	if not available(run) or run.sky.pending or run.sewer.encounter.pending: return false
	var lead: int = run.leader_index()
	if lead < 0: return false
	var member: Dictionary = run.members[lead]
	var support: Dictionary = run.member_floor(member)
	if not support.solid or int(support.roof) >= 0 or absf(float(member.y) - float(support.y)) > 6.0:
		return false
	var start := float(run.world_px) + float(member.x)
	var reach := clampf(float(run.speed) * 1.08, 348.0, 465.0)
	var landing := limit_before_gap(run, start, start + reach + RISE_REACH + 55.0)
	var goal := minf(start + reach, landing - RISE_REACH - 32.0)
	var closest: Dictionary = {}
	var edge := goal + RISE_REACH + 55.0
	for e: Dictionary in run.entities:
		if e.taken or not MonsterCatalog.VEHICLES.has(e.kind): continue
		var bumper := float(run.world_px) + float(e.x) - float(e.width) * 0.5
		if bumper <= start - 20.0 or bumper >= edge: continue
		edge = bumper
		closest = e
	if not closest.is_empty():
		var from_below := float(run.world_px) + float(closest.x) - 28.0
		if level >= 3 and closest.kind in ["moto", "car"] and not closest.rushing:
			if from_below >= start + 62.0 and from_below <= start + reach + 30.0 and exit_clear(run, from_below, closest):
				return launch(run, member, start, from_below, closest, false)
		goal = minf(goal, edge - RISE_REACH - 45.0)
	while goal >= start + MIN_DIG_DISTANCE:
		if exit_clear(run, goal, {}): return launch(run, member, start, goal, {}, false)
		goal -= 24.0
	return false

func try_rescue(run, member: Dictionary) -> bool:
	if level < 4 or not available(run): return false
	var x := float(member.x)
	var start := float(run.world_px) + x
	for gap: Dictionary in run.physics_gaps:
		if gap.kind == "collapse" and not gap.get("collapsed", false): continue
		var far := float(gap.x) + float(gap.width)
		if x <= float(gap.x) or x >= far: continue
		var exit := float(run.world_px) + far + 48.0
		for offset in [0.0, 28.0, 56.0, 84.0]:
			if exit_clear(run, exit + offset, {}):
				var walls := Vector2(float(gap.x) + float(run.world_px), far + float(run.world_px))
				return launch(run, member, start, exit + offset, {}, true, walls)
	return false

func launch(run, leader: Dictionary, start: float, finish: float, vehicle: Dictionary, rescue: bool,
		walls := Vector2.ZERO) -> bool:
	uses += 1
	rescues += int(rescue)
	var travel_time := clampf((finish - start) / (float(run.speed) + 430.0), 0.23, 0.77)
	route = {"exit": finish, "vehicle": vehicle, "rescue": rescue, "flipped": false,
		"leader": int(leader.id), "walls": walls}
	for e: Dictionary in run.entities:
		if e.state == "capture": run.complete_capture(e)
	var lead_x := float(leader.x)
	for member: Dictionary in run.members:
		if member.falling: continue
		var delay := clampf((lead_x - float(member.x)) / maxf(275.0, float(run.speed)), 0.0, 1.00)
		journeys[int(member.id)] = {
			"start": float(run.elapsed) + (0.0 if rescue else delay),
			"travel": travel_time + (delay * 0.84 if rescue else 0.0),
			"from": INF, "lifted": false,
		}
		member.jump_queue.clear()
		member.jump_delay = -1.0
		member.jump_at = -1.0
		member.hold_open = false
	run.jump_buffer_until = -1.0
	run.events.append({"type": "underbite_dig", "x": leader.x, "y": run.ground_y(leader.x), "rescue": rescue})
	return true

func move(run, member: Dictionary) -> bool:
	var id := int(member.id)
	var path: Dictionary = journeys.get(id, {})
	if path.is_empty(): return false
	var age := float(run.elapsed) - float(path.start)
	if age < 0.0: return false
	var scroll: float = run.world_px
	if is_inf(float(path.from)):
		path.from = scroll + float(member.x)
		path.floor = run.ground_y(member.x)
		member.attack_left = 0.0
		member.push_left = 0.0
		run.events.append({"type": "underbite_entry", "x": float(member.x) + 24.0, "y": path.floor})
	var travel: float = path.travel
	var exit_world: float = route.exit
	var at: float
	var floor_y: float
	if age < DIVE_TIME:
		at = float(path.from) + 34.0 * smoothstep(0.0, DIVE_TIME, age)
		floor_y = float(path.floor)
		if route.rescue and not run.has_floor(at - scroll):
			floor_y += 73.0 * smoothstep(0.0, DIVE_TIME, age)
	elif age < DIVE_TIME + travel:
		at = lerpf(float(path.from) + 34.0, exit_world, (age - DIVE_TIME) / travel)
		floor_y = float(run.ground_y(at - scroll))
	else:
		var bites: bool = id == int(route.leader) and not route.vehicle.is_empty()
		var rising := clampf((age - DIVE_TIME - travel) / (BITE_TIME if bites else RISE_TIME), 0.0, 1.0)
		var stride := smoothstep(BITE_HIT, 0.98, rising) if bites else smoothstep(0.20, 0.86, rising)
		at = exit_world + RISE_REACH * stride
		floor_y = float(run.ground_y(at - scroll))
		if rising >= 0.13 and not path.lifted:
			path.lifted = true
			run.events.append({"type": "underbite_exit", "x": exit_world - scroll, "y": run.ground_y(exit_world - scroll)})
		if bites and rising >= BITE_HIT and not route.flipped:
			flip_from_below(run)
		if rising >= 1.0:
			journeys.erase(id)
			member.reform_hold_until = float(run.elapsed) + 0.09
			member.landed_at = run.elapsed
			member.underbite_stride_origin = at
	member.x = at - scroll
	member.y = floor_y
	member.vy = 0.0
	member.roof_id = -1
	member.surface_y = floor_y
	member.coyote = 0.1
	member.air_jumps = 0
	return true

func flip_from_below(run) -> void:
	var car: Dictionary = route.vehicle
	route.flipped = true
	if car.taken: return
	flips += 1
	car.underbite_flip = true
	car.tilt = -0.48
	var before: int = run.members.size()
	run.flip_vehicle(car)
	var x := float(route.exit) - float(run.world_px) + 56.0
	for i in range(before, run.members.size()):
		var member: Dictionary = run.members[i]
		member.x = x
		member.y = run.ground_y(x)
		member.reform_hold_until = float(run.elapsed) + 0.15

func settle(run) -> void:
	if not busy() or not journeys.is_empty(): return
	route.clear()
	if left <= 0.0: stop(run)

func wake_collector(run, coin: Dictionary) -> Dictionary:
	if level < 2 or not busy(): return {}
	if float(coin.y) < float(run.ground_y(coin.x)) - 188.0: return {}
	for member: Dictionary in run.members:
		var path: Dictionary = journeys.get(int(member.id), {})
		if path.is_empty(): continue
		var age := float(run.elapsed) - float(path.start)
		if age >= DIVE_TIME and age <= DIVE_TIME + float(path.travel) and absf(float(member.x) - float(coin.x)) < 83.0:
			return member
	return {}
