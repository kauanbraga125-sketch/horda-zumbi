extends RefCounted

const ID := MonsterCatalog.HORDE_UNLEASHED_POWER
const PICKUP := "horde_unleashed"
const CHANCE := 0.15
const DURATIONS: Array[float] = [8.0, 11.0, 14.0, 18.0, 22.0]
const REACH := 600.0
const REINFORCEMENTS := 30
const RETOUCH_SECONDS := 0.14
const PAVEMENT := ["bomb", "crate", "spikes"]
const GRIP_SECONDS := 0.32
const RETREAT_SECONDS := 0.88

var left := 0.0
var duration := 8.0
var level := 1
var raised := 0.0
var drop_from := 0.0
var drop_time := 0.0
var drop_duration := 0.62
var slam_left := 0.0
var fast_drop := false
var retouch_at := -1.0
var held_before := false
var started_at := -INF
var ended_at := -INF
var pickup_world := Vector2.ZERO
var span: Dictionary = {}
var next_span: Dictionary = {}

func active() -> bool:
	return left > 0.0 or not span.is_empty()

func transforming(run) -> bool:
	return run.transform_left > 0.0 and run.transform_kind == ID

func reset() -> void:
	left = 0.0
	raised = 0.0
	drop_time = 0.0
	slam_left = 0.0
	fast_drop = false
	retouch_at = -1.0
	held_before = false
	started_at = -INF
	ended_at = -INF
	span.clear()
	next_span.clear()

func prepare(run, point: Vector2) -> void:
	reset()
	level = MonsterCatalog.ordered_power_level(ID, run.power_levels)
	pickup_world = point + Vector2(float(run.world_px), 0)
	run.transform_kind = ID
	run.transform_left = run.transform_duration
	run.events.append({"type": "unleashed_prepare", "x": point.x, "y": point.y})

func activate(run) -> void:
	started_at = float(run.elapsed)
	duration = run.bird.timed_bonus_duration(DURATIONS[level - 1], run)
	left = duration
	run.jump_buffer_until = -1.0
	for member: Dictionary in run.members:
		member.jump_queue.clear()
		member.jump_delay = -1.0
		member.jump_at = -1.0
		member.hold_open = false
	run.events.append({"type": "unleashed_on", "x": run.ANCHOR, "y": run.ground_y(run.ANCHOR)})

func stop(run) -> void:
	if not active() and started_at == -INF:
		return
	left = 0.0
	raised = 0.0
	drop_time = 0.0
	slam_left = 0.0
	fast_drop = false
	retouch_at = -1.0
	span.clear()
	next_span.clear()
	started_at = -INF
	ended_at = float(run.elapsed)
	run.bird.bonus_ended()
	run.events.append({"type": "unleashed_end", "x": run.ANCHOR, "y": run.ground_y(run.ANCHOR)})

func advance(run, dt: float) -> void:
	if not active():
		return
	if run.space.active or run.sky.active or run.sewer.active:
		stop(run)
		return
	left = maxf(0.0, left - dt)
	slam_left = maxf(0.0, slam_left - dt)
	if not active():
		stop(run)

func population() -> int:
	return REINFORCEMENTS

func visible_reinforcements(run) -> int:
	var progress := smoothstep(0.0, 0.62, float(run.elapsed) - started_at) if active() else 0.0
	return ceili(float(population()) * progress)

func crown(run) -> Vector2:
	var lead: int = run.leader_index()
	var foot := Vector2(float(run.ANCHOR), float(run.ground_y(run.ANCHOR)))
	if lead >= 0:
		foot = Vector2(float(run.members[lead].x), float(run.members[lead].y))
	var stretch := 1.0
	if not span.is_empty():
		var progress := inverse_lerp(float(span.near), float(span.far), float(run.world_px) + foot.x)
		stretch = lerpf(1.0, 0.29, smoothstep(0.03, 0.48, progress))
	return foot + Vector2(4.0 + raised * 25.0, -89.0 - raised * 235.0 * stretch)

func touches_coin(run, point: Vector2) -> bool:
	if not active() or raised < 0.22:
		return false
	var top := crown(run)
	return Rect2(top - Vector2(104.0, 59.0), Vector2(227.0, 122.0)).has_point(point)

func find_span(run, lead_x: float) -> Dictionary:
	if run.inside_tunnel():
		return {}
	var best := 146.0
	var found: Dictionary = {}
	for hazard: Dictionary in run.entities:
		if hazard.taken or hazard.kind not in ["gap", "collapse"]:
			continue
		if hazard.kind == "collapse" and not hazard.get("collapsed", false):
			continue
		var edge := float(hazard.x)
		var width := float(hazard.width)
		if edge - lead_x < -10.0 or edge - lead_x > best or width > REACH:
			continue
		if not run.has_floor(edge + width + 24.0):
			continue
		best = edge - lead_x
		found = {
			"near": float(run.world_px) + edge,
			"far": float(run.world_px) + edge + width,
			"near_y": float(run.ground_y(edge - 2.0)),
			"far_y": float(run.ground_y(edge + width + 2.0)),
		}
	return found

func press(run) -> void:
	if drop_time > 0.0 and raised > 0.12 and not fast_drop:
		retouch_at = float(run.elapsed)

func adjust_drop(run, held: bool, foot: Vector2) -> void:
	if retouch_at < 0.0:
		return
	var age := float(run.elapsed) - retouch_at
	if held and age < RETOUCH_SECONDS:
		return
	retouch_at = -1.0
	if held or age >= RETOUCH_SECONDS:
		drop_time = 0.0
		held_before = held
		run.events.append({"type": "unleashed_recover", "x": foot.x, "y": foot.y - raised * 184.0})
		return
	drop_from = raised
	drop_duration = 0.16
	drop_time = drop_duration
	fast_drop = true

func start_drop() -> void:
	drop_from = raised
	drop_duration = lerpf(0.38, 0.72, raised)
	drop_time = drop_duration
	fast_drop = false
	retouch_at = -1.0

func begin_span(run) -> void:
	span = next_span.duplicate()
	span.started = float(run.elapsed)
	span.latched = false
	span.tail = float(span.near)
	next_span.clear()
	run.events.append({"type": "unleashed_reach", "x": float(span.near) - float(run.world_px), "y": span.near_y})

func step_span(run) -> void:
	var age := float(run.elapsed) - float(span.started)
	if not span.latched and age >= GRIP_SECONDS:
		span.latched = true
		run.events.append({"type": "unleashed_grip", "x": float(span.far) - float(run.world_px), "y": span.far_y})
	var tail := INF
	for member: Dictionary in run.members:
		if not member.falling:
			tail = minf(tail, float(run.world_px) + float(member.x))
	span.tail = tail
	if tail < float(span.far) + 18.0:
		return
	span.clear()
	raised = maxf(0.45, raised * 0.72)
	start_drop()
	run.events.append({"type": "unleashed_crossed"})
	if left <= 0.0:
		stop(run)

func control(run, dt: float, held: bool) -> void:
	if not active():
		return
	var lead: int = run.leader_index()
	if lead < 0:
		stop(run)
		return
	var foot := Vector2(float(run.members[lead].x), float(run.members[lead].y))
	if not span.is_empty():
		step_span(run)
		held_before = held
		return
	next_span = find_span(run, foot.x) if raised >= 0.34 else {}
	if held_before and not held and raised >= 0.20 and drop_time <= 0.0:
		if not next_span.is_empty() and left > 0.18:
			begin_span(run)
		else:
			start_drop()
	held_before = held
	if not span.is_empty():
		return
	if drop_time > 0.0:
		adjust_drop(run, held, foot)
		if drop_time > 0.0:
			drop_time = maxf(0.0, drop_time - dt)
			var progress := 1.0 - drop_time / drop_duration
			raised = drop_from * (1.0 - progress * progress)
			if drop_time <= 0.0:
				retouch_at = -1.0
				if (drop_from >= 0.38 or fast_drop) and run.has_floor(foot.x):
					slam_left = 0.25
					run.events.append({"type": "unleashed_slam", "x": foot.x + 96.0,
						"y": run.ground_y(foot.x), "fast": fast_drop})
			return
	raised = move_toward(raised, 1.0 if held else 0.0, dt * 2.22)

func carry(run, member: Dictionary) -> bool:
	if span.is_empty() or member.falling:
		return false
	var x := float(run.world_px) + float(member.x)
	if x < float(span.near) or x > float(span.far) + 14.0:
		return false
	member.y = bridge_y(span, x)
	member.surface_y = member.y
	member.vy = 0.0
	member.coyote = 0.0
	member.air_jumps = 0
	member.air_time = 0.0
	member.air_pose = 0.0
	member.roof_id = -1
	return true

static func bridge_height(crossing: Dictionary) -> float:
	return clampf((float(crossing.far) - float(crossing.near)) * 0.32, 94.0, 188.0)

static func bridge_y(crossing: Dictionary, world_x: float) -> float:
	var progress := clampf(inverse_lerp(float(crossing.near), float(crossing.far), world_x), 0.0, 1.0)
	return lerpf(float(crossing.near_y), float(crossing.far_y), progress) \
		- sin(PI * progress) * bridge_height(crossing)

func recruit_landing(run) -> Vector2:
	var slot: float = run.slot_x(run.members.size())
	if run.has_floor(slot):
		return Vector2(slot, run.ground_y(slot))
	var lead: int = run.leader_index()
	if lead >= 0:
		var ahead := float(run.members[lead].x)
		if run.has_floor(ahead):
			return Vector2(ahead, run.ground_y(ahead) - 9.0)
	return Vector2(INF, INF)

func sweep(run, lead: Dictionary) -> void:
	if not active() or not span.is_empty():
		return
	var foot := Vector2(float(lead.x), float(lead.y))
	var heavy := slam_left > 0.0
	var contact := Rect2(foot + Vector2(-21.0, -95.0), Vector2(276.0 if heavy else 148.0, 106.0))
	for entity: Dictionary in run.entities:
		if entity.taken:
			continue
		var vehicle := MonsterCatalog.VEHICLES.has(entity.kind)
		if not vehicle and entity.kind not in PAVEMENT:
			continue
		if vehicle and not heavy and entity.kind not in ["car", "moto"]:
			continue
		var bounds := HordeCourse.hazard_rect(run, entity)
		bounds.position.x -= float(run.world_px)
		if not contact.intersects(bounds):
			continue
		if vehicle:
			entity.unleashed_smashed = true
			run.flip_vehicle(entity)
		else:
			entity.taken = true
			if entity.kind == "bomb":
				run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken", 0)) + 1
			run.events.append({"type": "unleashed_break", "object": entity.kind,
				"x": entity.x, "y": float(entity.y) - 34.0})
