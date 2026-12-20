extends RefCounted

const ID := MonsterCatalog.GRAVEWING_POWER
const PICKUP := "gravewing"
const CHANCE := 0.16
const REVEAL_PROGRESS := 0.48
const DURATION := [7.0, 9.0, 11.0, 13.0]
const GLIDE_LIMIT := [0.78, 0.91, 1.08, 1.22]
const BREATH_TIME := 0.38
const BREATH_REACH := 310.0
const WAVE_REACH := 360.0
const WAVE_SPEED := 780.0
const FIRE_TARGETS := ["bomb", "air_bomb", "crate"]
const HEIGHT := 221.0
const HEAD_SIZE := Vector2(220, 177)
const HEAD_PIVOT := Vector2(0.19, 0.69)
const MOUTH_UV := Vector2(0.78, 0.67)
const BODY_SIZE := Vector2(103, 140)
const TAIL_PIVOT := Vector2(0.65, 0.97)
const TAIL_TIP_UV := Vector2(0.10, 0.47)

var left := 0.0
var duration := 7.0
var level := 1
var pickup_world := Vector2.ZERO
var ended_at := -INF
var breath_left := 0.0
var diving := false
var thermal_available := false
var thermal_wave := -1
var wave_world := Vector2.ZERO
var wave_travel := -1.0
var wave_started_at := -INF
var wave_covered := 0.0
var wave_pending_end := false
var cast_at := -INF
var breath_bombs := 0
var thermal_bounces := 0
var vehicles_flipped := 0
var glide_time := 0.0

func reset() -> void:
	left = 0.0
	ended_at = -INF
	clear_moves()
	breath_bombs = 0
	thermal_bounces = 0
	vehicles_flipped = 0
	glide_time = 0.0

func clear_moves() -> void:
	breath_left = 0.0
	diving = false
	thermal_available = false
	thermal_wave = -1
	wave_travel = -1.0
	wave_started_at = -INF
	wave_covered = 0.0
	wave_pending_end = false
	cast_at = -INF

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
	run.events.append({"type": "gravewing_start", "x": point.x, "y": point.y})

func activate(run) -> void:
	duration = run.bird.timed_bonus_duration(DURATION[level - 1], run)
	left = duration
	run.events.append({"type": "gravewing_on"})

func prepare_tick(run, dt: float) -> void:
	if not active(): return
	if run.sky.active or run.sewer.active or run.space.active or left <= dt:
		stop(run)
		return
	left -= dt

func stop(run) -> void:
	left = 0.0
	ended_at = float(run.elapsed)
	clear_moves()
	run.bird.bonus_ended()
	run.events.append({"type": "gravewing_end"})

func slot(run, rank: int) -> float:
	var available := maxf(60.0, MonsterCatalog.ANCHOR - float(run.view_left) - 95.0)
	var spacing := minf(54.0, available / float(maxi(1, run.active_count() - 1)))
	return MonsterCatalog.ANCHOR - rank * spacing

func sustain(run, member: Dictionary, dt: float, jump_held: bool) -> bool:
	if not active() or not jump_held or member.falling or not bool(member.get("hold_open", false)):
		return false
	if not bool(run.wave_holds.get(int(member.wave_id), false)):
		return false
	var age := float(member.air_time)
	if age < 0.20 or age >= GLIDE_LIMIT[level - 1] or float(member.vy) < -204.0:
		return false
	# Keep the crest of the ordinary jump and slow the descent while pulo is held.
	member.vy = move_toward(float(member.vy), 48.0, dt * 420.0)
	member.y = float(member.y) + float(member.vy) * dt
	member.air_time = age + dt
	if int(member.formation_rank) == 0:
		if glide_time == 0.0: run.flights += 1
		glide_time += dt
	return true

func release(run) -> void:
	if not active() or not bool(run.wave_holds.get(run.jump_sequence, false)):
		return
	var lead: int = run.leader_index()
	if lead < 0: return
	var member: Dictionary = run.members[lead]
	if int(member.wave_id) != int(run.jump_sequence) or member.falling:
		return
	if float(member.air_time) < 0.14 or float(member.surface_y) - float(member.y) < 42.0:
		return
	member.vy = maxf(205.0, float(member.vy))
	diving = true
	cast_at = float(run.elapsed)
	if level >= 2:
		breath_left = BREATH_TIME
		var point := mouth(member)
		run.events.append({"type": "gravewing_breath", "x": point.x, "y": point.y})

func press_rebound(run, member: Dictionary) -> bool:
	if not active() or not thermal_available or HordeJump.grounded(run, member):
		return false
	thermal_available = false
	run.wave_holds[run.jump_sequence] = true
	run.wave_started[run.jump_sequence] = run.elapsed
	run.wave_durations.erase(run.jump_sequence)
	for follower: Dictionary in run.members:
		if not follower.falling and int(follower.wave_id) == int(run.jump_sequence) and float(follower.y) < float(follower.surface_y) - 10.0:
			follower.hold_open = true
	return true

func head_angle(member: Dictionary) -> float:
	var nod := sin(float(member.run_phase) * TAU) * 0.047 * (1.0 - float(member.air_pose))
	var tilt := clampf(float(member.vy) / 1250.0, -0.24, 0.26) + nod
	return maxf(tilt, 0.16) if diving else tilt

func head_anchor(member: Dictionary) -> Vector2:
	var bob := sin(float(member.run_phase) * TAU) * 4.4 * (1.0 - float(member.air_pose))
	return Vector2(float(member.x) - 11.0, float(member.y) - 92.0 + bob)

func mouth(member: Dictionary) -> Vector2:
	return head_anchor(member) + ((MOUTH_UV - HEAD_PIVOT) * HEAD_SIZE).rotated(head_angle(member))

func aim(member: Dictionary) -> Vector2:
	var altitude := maxf(0.0, float(member.surface_y) - float(member.y))
	return Vector2.from_angle(lerpf(0.28, 0.92, clampf(altitude / 198.0, 0.0, 1.0)))

func touchdown(run, member: Dictionary, roof: int) -> void:
	if not active(): return
	var do_wave := diving and level >= 4 and roof < 0
	diving = false
	thermal_available = false
	if not do_wave: return
	var point := Vector2(float(member.x), float(member.surface_y))
	wave_world = point + Vector2(float(run.world_px), 0.0)
	wave_travel = 0.0
	wave_started_at = float(run.elapsed)
	wave_covered = 0.0
	wave_pending_end = false
	run.events.append({"type": "gravewing_wave", "x": point.x, "y": point.y})

func follow(run, dt: float) -> void:
	if not active(): return
	var lead: int = run.leader_index()
	if lead < 0: return
	if breath_left > 0.0:
		breath_left = maxf(0.0, breath_left - dt)
		breathe(run, run.members[lead])
	if wave_pending_end:
		wave_travel = -1.0
		wave_pending_end = false
	if wave_travel >= 0.0:
		advance_wave(run, dt)

func breathe(run, member: Dictionary) -> void:
	var start := mouth(member)
	var axis := aim(member)
	var reach := breath_range(breath_left)
	for entity: Dictionary in run.entities:
		if entity.taken or entity.kind not in FIRE_TARGETS: continue
		var rect := HordeCourse.hazard_rect(run, entity)
		var center := rect.get_center() - Vector2(float(run.world_px), 0.0)
		var offset := center - start
		var along := offset.dot(axis)
		if along < 0.0 or along > reach or absf(offset.cross(axis)) > 15.0 + along * 0.13 + rect.size.y * 0.34:
			continue
		entity.taken = true
		if entity.kind == "crate":
			run.events.append({"type": "smash", "object": "crate", "x": entity.x, "y": center.y})
			continue
		breath_bombs += 1
		run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken", 0)) + 1
		run.events.append({"type": "explosion", "x": entity.x, "y": center.y})
		if level >= 3 and diving and thermal_wave != int(run.jump_sequence):
			bounce(run, member)

static func breath_range(left: float) -> float:
	return BREATH_REACH * smoothstep(0.0, 0.12, BREATH_TIME - left)

func bounce(run, member: Dictionary) -> void:
	thermal_bounces += 1
	thermal_wave = int(run.jump_sequence)
	thermal_available = true
	diving = false
	for follower: Dictionary in run.members:
		if not follower.falling and float(follower.y) < float(follower.surface_y) - 10.0 and int(follower.wave_id) == thermal_wave:
			follower.vy = minf(-350.0, float(follower.vy))
			follower.air_time = 0.0
	run.events.append({"type": "gravewing_thermal", "x": member.x, "y": member.y})

func advance_wave(run, dt: float) -> void:
	var previous := wave_travel
	wave_travel = minf(WAVE_REACH, wave_travel + dt * WAVE_SPEED)
	var origin := wave_world.x - float(run.world_px)
	var edge := origin + wave_travel
	if not run.has_floor(edge) or absf(float(run.ground_y(edge)) - wave_world.y) > 38.0:
		wave_travel = -1.0
		return
	wave_covered = wave_travel
	for entity: Dictionary in run.entities:
		if entity.taken or not MonsterCatalog.VEHICLES.has(entity.kind) or absf(float(entity.y) - wave_world.y) > 38.0:
			continue
		var near_side := float(entity.x) - float(entity.width) * 0.5
		if float(entity.x) + float(entity.width) * 0.5 < origin + previous - 24.0 or near_side > edge + 14.0:
			continue
		entity.gravewing_burned = true
		vehicles_flipped += 1
		run.flip_vehicle(entity)
	if wave_travel >= WAVE_REACH:
		wave_pending_end = true

static func costume_hem(member: Dictionary) -> Vector2:
	var bob := sin(float(member.run_phase) * TAU) * 2.7
	return Vector2(float(member.x), float(member.y) - 13.5 + bob)

static func costume_angle(member: Dictionary) -> float:
	var pitch := clampf(float(member.vy) / 1880.0, -0.18, 0.18)
	return pitch + sin(float(member.run_phase) * TAU) * 0.035

static func costume_size(order: int) -> Vector2:
	return BODY_SIZE * lerpf(1.0, 0.80, smoothstep(1.0, 8.0, float(order)))

static func tail_size(order: int) -> Vector2:
	return costume_size(maxi(1, order)) * Vector2(1.52, 1.01)

static func tail_tip(member: Dictionary, order: int) -> Vector2:
	var offset := (TAIL_TIP_UV - TAIL_PIVOT) * tail_size(order)
	return costume_hem(member) + offset.rotated(costume_angle(member))

static func costume_carriers(run) -> Array[int]:
	var indices: Array[int] = []
	for i in range(run.members.size()):
		var member: Dictionary = run.members[i]
		if not member.falling and not member.get("agourinho_hidden", false):
			indices.append(i)
	indices.sort_custom(func(a: int, b: int) -> bool:
		var x_a := float(run.members[a].x)
		var x_b := float(run.members[b].x)
		return a < b if is_equal_approx(x_a, x_b) else x_a > x_b)
	return indices

func tail_touches(run, point: Vector2) -> bool:
	if not active(): return false
	var tail: Dictionary = {}
	var carriers := 0
	for member: Dictionary in run.members:
		if member.falling or member.get("agourinho_hidden", false): continue
		carriers += 1
		if tail.is_empty() or float(member.x) <= float(tail.x):
			tail = member
	if tail.is_empty(): return false
	return tail_tip(tail, carriers - 1).distance_squared_to(point) <= 38.0 * 38.0
