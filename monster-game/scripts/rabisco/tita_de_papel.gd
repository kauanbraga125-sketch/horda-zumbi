extends RefCounted

enum Phase { REST, DRAW, RUN, SHRED, FALL }

const DRAW_SECONDS := .92
const RUN_SECONDS := 9.0
const EXIT_SECONDS := .48
const FIRST_PULSE := .61
const PULSE_PERIOD := 2.2
const BEAM_SECONDS := .43
const BEAM_RANGE := 435.0
const BEAM_SPEED := 1850.0
const BODY_X := HordeRun.ANCHOR
const BODY_FRONT := BODY_X + 116.0
const HAZARDS := ["bomb", "air_bomb", "crate", "spikes", "hump", "bullet", "helicopter"]
const EYE_OFFSET := Vector2(130, -245)

var phase := Phase.REST
var clock := 0.0
var age := 0.0
var powered := 0.0
var consumed := false
var body := {"y": HordeRun.FLOOR, "vy": 0.0, "air_time": 0.0}
var grounded := true
var held_for := 0.0
var jump_buffer := 0.0
var next_pulse := FIRST_PULSE
var beam_age := -1.0
var beam_target := Vector2.ZERO
var aim_point := Vector2.ZERO
var rip_age := 10.0
var exit_point := Vector2.ZERO
var death_world := 0.0
var over_gap := false
var signals: Array[Dictionary] = []
var burned: Array[String] = []
var impacts: Array[Dictionary] = []
var crossed := 0
var pit_losses := 0
var max_members := 0
var faces: Array[Dictionary] = []
var entry_feet: Dictionary = {}

func wrap_active() -> bool:
	return phase in [Phase.RUN, Phase.FALL]

func can_cast(run: HordeRun) -> bool:
	return phase == Phase.REST and not consumed and not run.dead and run.active_count() > 0 \
		and run.active_count() == run.members.size() and run.power_eligible() \
		and not run.bird.rescue_pending() and not run.inside_tunnel()

func cast(run: HordeRun) -> bool:
	if not can_cast(run):
		return false
	consumed = true
	phase = Phase.DRAW
	age = 0.0
	signals.append({"kind": "draw"})
	return true

func request_jump() -> void:
	if phase == Phase.RUN:
		jump_buffer = .12

func tick(run: HordeRun, dt: float, held: bool) -> void:
	clock += dt
	age += dt
	rip_age += dt
	match phase:
		Phase.DRAW:
			if run.dead or not run.power_eligible() or run.active_count() != run.members.size():
				phase = Phase.REST
			elif age >= DRAW_SECONDS:
				form(run)
		Phase.RUN:
			powered += dt
			advance_body(run, dt, held)
			if phase == Phase.RUN:
				update_laser(run, dt)
				touch_obstacles(run)
				if not run.dead and powered >= RUN_SECONDS and grounded and room_to_unwrap(run):
					unwrap(run)
				elif run.dead:
					unwrap(run)
		Phase.FALL:
			advance_fall(run, dt)
		Phase.SHRED:
			if age >= EXIT_SECONDS:
				phase = Phase.REST
	if wrap_active() and not run.dead:
		project_members(run)
		faces.assign(run.members)

func form(run: HordeRun) -> void:
	var leader := run.leader_index()
	if leader < 0:
		phase = Phase.REST
		return
	var m := run.members[leader]
	body.y = float(m.y)
	body.vy = float(m.vy)
	body.air_time = float(m.air_time)
	body.hold_open = bool(m.get("hold_open", false))
	body.release_left = float(m.get("release_left", 0.0))
	grounded = run.has_floor(BODY_X) and absf(float(body.y) - run.ground_y(BODY_X)) < 2.0
	powered = 0.0
	age = 0.0
	next_pulse = FIRST_PULSE
	phase = Phase.RUN
	max_members = run.active_count()
	faces.assign(run.members)
	for memento in run.members:
		entry_feet[int(memento.id)] = Vector2(float(memento.x), float(memento.y))
	signals.append({"kind": "form", "point": foot()})

func footprint() -> Vector2:
	return Vector2(BODY_X, float(body.y))

func foot() -> Vector2:
	return footprint() + Vector2(-28.0, 0.0)

func project_members(run: HordeRun) -> void:
	for i in run.members.size():
		var m := run.members[i]
		m.x = BODY_X + clampf((run.slot_x(i) - BODY_X) * .37, -82.0, 8.0)
		m.y = maxf(float(body.y), run.ground_y(m.x)) if phase == Phase.FALL else float(body.y)
		m.vy = 0.0
		m.jump_queue.clear()
		m.jump_at = -1.0
		m.jump_delay = -1.0
		m.glide_left = 0.0

func advance_body(run: HordeRun, dt: float, held: bool) -> void:
	var floor_y := run.ground_y(BODY_X)
	var support := run.has_floor(BODY_X)
	var prior_y := float(body.y)
	if grounded and jump_buffer > 0:
		HordeBalance.launch(body)
		held_for = 0.0
		grounded = false
		jump_buffer = 0.0
		signals.append({"kind": "jump", "point": foot()})
	jump_buffer = maxf(0.0, jump_buffer - dt)
	if grounded and support:
		body.y = floor_y
		return
	if not support:
		over_gap = true
	grounded = false
	held_for += dt
	HordeBalance.integrate(body, dt, held or held_for <= HordeTuning.MIN_TAP_HOLD)
	if support and prior_y <= floor_y + 1.0 and float(body.y) >= floor_y and float(body.vy) >= 0:
		body.y = floor_y
		body.vy = 0.0
		grounded = true
		if over_gap:
			crossed += 1
			run.clean_jumps += 1
			over_gap = false
		signals.append({"kind": "land", "point": foot()})
	elif float(body.y) > floor_y + 11.5:
		begin_fall(run)

func begin_fall(run: HordeRun) -> void:
	phase = Phase.FALL
	age = 0.0
	death_world = run.world_px
	pit_losses = run.active_count()
	beam_age = -1.0
	faces.assign(run.members)
	for m in run.members:
		m.falling = true
		m.death_kind = int(m.kind)
	run.cached_active = -1
	signals.append({"kind": "fall", "point": foot(), "count": pit_losses})

func advance_fall(run: HordeRun, dt: float) -> void:
	HordeBalance.integrate(body, dt, false)
	if age < .49:
		return
	for i in range(run.members.size() - 1, -1, -1):
		run.remove_member(i, "fall")
	exit_point = foot()
	phase = Phase.REST

func room_to_unwrap(run: HordeRun) -> bool:
	for i in run.members.size():
		var slot := run.slot_x(i)
		if not run.has_floor(slot):
			return false
	return true

func unwrap(run: HordeRun) -> void:
	exit_point = foot()
	phase = Phase.SHRED
	age = 0.0
	beam_age = -1.0
	for i in run.members.size():
		var m := run.members[i]
		m.x = run.slot_x(i)
		m.y = minf(float(body.y), run.ground_y(m.x))
		m.vy = 0.0
	signals.append({"kind": "end", "point": exit_point})

static func is_hazard(e: Dictionary) -> bool:
	return e.kind in HAZARDS or MonsterCatalog.VEHICLES.has(e.kind)

static func hazard_box(run: HordeRun, e: Dictionary) -> Rect2:
	if e.kind == "bullet":
		return Rect2(Vector2(e.x, e.y) - Vector2(12, 7), Vector2(24, 14))
	var rect := HordeCourse.hazard_rect(run, e)
	rect.position.x -= run.world_px
	return rect

func hull() -> Rect2:
	return Rect2(Vector2(BODY_X - 119, float(body.y) - 267.0), Vector2(235, 260))

func hull_touches(run: HordeRun, e: Dictionary) -> bool:
	if e.kind == "bullet":
		return HordeBalance.projectile_hits_rect(e, hull())
	var rect := hazard_box(run, e)
	return rect.has_area() and hull().intersects(rect)

func touch_obstacles(run: HordeRun) -> void:
	for e in run.entities:
		if e.taken or not is_hazard(e) or not hull_touches(run, e):
			continue
		if run.active_count() == 0:
			return
		var before := run.active_count()
		var impact_box := hazard_box(run, e)
		var contact := Vector2(clampf(impact_box.get_center().x, BODY_X - 84.0, BODY_FRONT),
			clampf(impact_box.get_center().y, float(body.y) - 238.0, float(body.y) - 24.0))
		# One obstacle is consumed at the shell. The standard horde bookkeeping
		# runs exactly once even if several riders overlap the contact point.
		e.taken = true
		run.remove_member(run.leader_index(), str(e.kind))
		var lost := before - run.active_count()
		if lost > 0:
			impacts.append({"object": str(e.kind), "before": before, "after": run.active_count()})
			rip_age = 0.0
			signals.append({"kind": "rip", "point": contact})
		if e.kind in ["bomb", "air_bomb"]:
			run.events.append({"type": "explosion", "x": e.x, "y": impact_box.get_center().y})
		else:
			emit_wreck(run, e, impact_box)
		if run.dead:
			return

func charge() -> float:
	return smoothstep(next_pulse - .37, next_pulse, powered) if phase == Phase.RUN else 0.0

func eye() -> Vector2:
	return foot() + EYE_OFFSET

func choose_target(run: HordeRun) -> Vector2:
	var origin := eye()
	var ceiling := origin.y - 105.0
	var floor_y := run.ground_y(BODY_X + 100)
	var limit := BODY_FRONT + BEAM_RANGE
	var end := Vector2(limit, minf(floor_y - 42.0, origin.y + 205.0))
	var nearest := INF
	for e in run.entities:
		if e.taken or not is_hazard(e):
			continue
		var rect := hazard_box(run, e)
		if not rect.has_area() or rect.end.x < BODY_FRONT - 4.0 or rect.position.x > limit - 12.0:
			continue
		if rect.position.x >= nearest:
			continue
		nearest = rect.position.x
		var target := rect.get_center()
		var impact_in := target.distance_to(origin) / BEAM_SPEED
		target.x = maxf(origin.x + 24.0, target.x + (float(e.vx) - float(run.speed)) * impact_in)
		target.y = clampf(target.y, ceiling, floor_y - 15.0)
		var slope := (target.y - origin.y) / (target.x - origin.x)
		var far_x := limit if slope <= .01 else minf(limit, origin.x + (floor_y - 2.0 - origin.y) / slope)
		end = Vector2(far_x, origin.y + (far_x - origin.x) * slope)
	return end

func update_laser(run: HordeRun, dt: float) -> void:
	if beam_age >= 0:
		beam_age += dt
		if beam_age >= BEAM_SECONDS:
			beam_age = -1.0
	if powered >= next_pulse - .37:
		aim_point = choose_target(run)
	if powered >= next_pulse and powered < RUN_SECONDS:
		beam_age = 0.0
		beam_target = aim_point
		next_pulse += PULSE_PERIOD
		signals.append({"kind": "zap", "point": eye()})
	if beam_age < 0.0:
		return
	var start := eye()
	var finish := beam_endpoint()
	for e in run.entities:
		if e.taken or not is_hazard(e):
			continue
		var rect := hazard_box(run, e)
		if not rect.has_area() or rect.end.x < start.x - 2.0:
			continue
		if not HordeBalance.projectile_hits_rect({"x": finish.x, "y": finish.y,
				"previous_x": start.x, "previous_y": start.y}, rect.grow(15.0)):
			continue
		burn(run, e, rect)

func beam_endpoint() -> Vector2:
	var start := eye()
	var target := beam_target
	return start.move_toward(target, maxf(0.0, beam_age) * BEAM_SPEED)

func burn(run: HordeRun, e: Dictionary, rect: Rect2) -> void:
	burned.append(str(e.kind))
	var is_vehicle := MonsterCatalog.VEHICLES.has(e.kind)
	signals.append({"kind": "burn", "point": rect.get_center(), "vehicle": is_vehicle})
	if is_vehicle:
		var effect_start := run.events.size()
		run.flip_vehicle(e)
		for i in range(effect_start, run.events.size()):
			if run.events[i].type == "smash":
				run.events[i].laser_destroyed = true
		return
	e.taken = true
	if e.kind in ["bomb", "air_bomb"]:
		run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken", 0)) + 1
		run.events.append({"type": "explosion", "x": e.x, "y": rect.get_center().y})
	else:
		emit_wreck(run, e, rect)

func emit_wreck(run: HordeRun, e: Dictionary, rect: Rect2) -> void:
	if e.kind == "bullet":
		return
	var info := {"type": "smash", "object": e.kind, "x": rect.get_center().x, "y": rect.get_center().y}
	if MonsterCatalog.VEHICLES.has(e.kind):
		info.merge({"width": e.width, "height": e.height, "floor_y": e.y, "rescued_count": 0})
	run.events.append(info)
