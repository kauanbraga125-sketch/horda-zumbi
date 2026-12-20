extends RefCounted

const Rig = preload("res://scripts/patchwork_titan_rig.gd")
const ID := MonsterCatalog.PATCHWORK_TITAN_POWER
const PICKUP := "patchwork_titan"
const CHANCE := 0.15
const REVEAL_PROGRESS := 0.50
const RANGE := 980.0
const DURATION := [6.0, 8.0, 10.0, 12.0]
const HEAT_SECONDS := {
	"bomb": 0.27, "air_bomb": 0.27, "crate": 0.24, "spikes": 0.35,
	"moto": 0.27, "car": 0.44, "bus": 0.65, "truck": 0.79,
	"tank": 0.93, "plane": 1.12, "helicopter": 0.72,
}
const STOMP_TARGETS := ["bomb", "crate", "spikes"]

var level := 1
var duration := 6.0
var left := 0.0
var armor := 0
var ended_at := -INF
var guard_at := -INF
var pickup_world := Vector2.ZERO
var pose: Rig.Pose
var beams: Array[Dictionary] = []
var heated: Dictionary = {}
var step := -1

func reset() -> void:
	left = 0.0
	armor = 0
	ended_at = -INF
	guard_at = -INF
	pickup_world = Vector2.ZERO
	pose = null
	heated.clear()
	beams.clear()
	step = -1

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
	run.events.append({"type": "titan_start"})

func activate(run) -> void:
	duration = run.bird.timed_bonus_duration(DURATION[level - 1], run)
	left = duration
	armor = 1 if level >= 3 else 0
	follow(run, 0.0)
	run.events.append({"type": "titan_on"})

func advance(run, dt: float) -> void:
	if not active():
		return
	if run.sky.active or run.sewer.active or run.space.active or left <= dt:
		stop(run)
	else:
		left -= dt

func stop(run) -> void:
	reset()
	ended_at = float(run.elapsed)
	run.bird.bonus_ended()
	run.events.append({"type": "titan_end"})

func lens_count() -> int:
	return mini(2, level - 1)

func heat_rate() -> float:
	return 1.65 if level >= 4 else 1.0

static func beam_angle(lens: int, age: float) -> float:
	# The oscillator never depends on the scene or the position of a target.
	if lens == 0:
		return 0.51 + 0.30 * sin(age * 4.42 + 0.18)
	return 0.26 + 0.31 * sin(age * 3.91 + 2.27)

static func member_pose(run, member: Dictionary, unit := 1.0) -> Rig.Pose:
	var foot := Vector2(float(member.x), float(member.y))
	var support: Dictionary = run.member_floor(member)
	var grounded := bool(support.solid) and absf(foot.y - float(support.y)) < 2.0 and absf(float(member.vy)) < 1.0
	return Rig.sample(foot, float(run.world_px) + foot.x, float(member.vy), float(member.land_left), grounded, unit)

func follow(run, dt: float) -> void:
	if not active():
		return
	var lead: int = run.leader_index()
	if lead < 0:
		pose = null
		beams.clear()
		return
	var member: Dictionary = run.members[lead]
	pose = member_pose(run, member)
	if absf(float(member.vy)) < 1.0 and step != pose.step:
		var boot := pose.near_boot if posmod(pose.step, 2) == 0 else pose.far_boot
		var contact := pose.foot + Vector2(boot.x, 0.0)
		var support: Dictionary = run.member_floor({"x": contact.x, "y": contact.y})
		if absf(boot.y) < 0.01 and support.solid and is_equal_approx(contact.y, float(support.y)):
			run.events.append({"type": "titan_step", "x": contact.x, "y": contact.y})
		step = pose.step
	if lens_count() > 0:
		update_lasers(run, dt)

func guard(run, at: Vector2) -> bool:
	if not active() or armor <= 0:
		return false
	armor -= 1
	guard_at = run.elapsed
	run.events.append({"type": "titan_guard", "x": at.x, "y": at.y})
	return true

func stomp(run, at: Vector2) -> void:
	if not active():
		return
	run.events.append({"type": "titan_stomp", "x": at.x, "y": at.y})
	var target: Dictionary = {}
	var reach := 98.0
	for entity in run.entities:
		if entity.taken or entity.kind not in STOMP_TARGETS or absf(float(entity.y) - at.y) > 26.0:
			continue
		var offset := float(entity.x) - at.x
		if offset >= -45.0 and absf(offset) < reach:
			reach = absf(offset)
			target = entity
	if not target.is_empty():
		break_target(run, target, false)

static func box_distance(origin: Vector2, axis: Vector2, limit: float, rect: Rect2) -> float:
	var enter := 0.0
	var leave := limit
	for i in range(2):
		if absf(axis[i]) < 0.0001:
			if origin[i] < rect.position[i] or origin[i] > rect.end[i]:
				return INF
			continue
		var a := (rect.position[i] - origin[i]) / axis[i]
		var b := (rect.end[i] - origin[i]) / axis[i]
		enter = maxf(enter, minf(a, b))
		leave = minf(leave, maxf(a, b))
		if enter > leave:
			return INF
	return enter

static func touches_road(run, point: Vector2) -> bool:
	return point.y >= float(run.ground_y(point.x)) and run.has_floor(point.x)

func road_distance(run, origin: Vector2, axis: Vector2, limit: float) -> float:
	var segments := maxi(1, ceili(limit / 30.0))
	for i in range(1, segments + 1):
		var far := limit * float(i) / float(segments)
		if not touches_road(run, origin + axis * far):
			continue
		var near := limit * float(i - 1) / float(segments)
		for j in range(6):
			var middle := (near + far) * 0.5
			if touches_road(run, origin + axis * middle):
				far = middle
			else:
				near = middle
		return far
	return INF

func update_lasers(run, dt: float) -> void:
	beams.clear()
	var boxes: Array[Dictionary] = []
	for entity in run.entities:
		if entity.taken or not HEAT_SECONDS.has(entity.kind) or float(entity.x) + float(entity.width) * 0.5 < pose.foot.x:
			continue
		if float(entity.x) - float(entity.width) * 0.5 > minf(float(run.view_right), pose.foot.x + RANGE + 150.0):
			continue
		var rect := HordeCourse.hazard_rect(run, entity)
		rect.position.x -= float(run.world_px)
		boxes.append({"entity": entity, "rect": rect})
	var damaged: Dictionary = {}
	for lens in range(lens_count()):
		var origin := pose.eyes[lens]
		var axis := Vector2.from_angle(beam_angle(lens, duration - left))
		var max_ray := clampf((float(run.view_right) + 28.0 - origin.x) / axis.x, 0.0, RANGE)
		var road := road_distance(run, origin, axis, max_ray)
		var distance := minf(max_ray, road)
		var target: Dictionary = {}
		for entry in boxes:
			var hit := box_distance(origin, axis, distance, entry.rect)
			if hit < distance:
				distance = hit
				target = entry.entity
		beams.append({"lens": lens, "origin": origin, "end": origin + axis * distance,
			"target": not target.is_empty(), "road": target.is_empty() and road <= max_ray})
		if not target.is_empty() and dt > 0.0:
			var id := int(target.id)
			var heat: Dictionary = heated.get(id, {"entity": target, "amount": 0.0, "at": 0.0})
			heat.amount += dt * heat_rate() / float(HEAT_SECONDS[target.kind])
			heat.at = float(run.elapsed)
			heated[id] = heat
			damaged[id] = true
	for id in heated.keys():
		var heat: Dictionary = heated[id]
		var entity: Dictionary = heat.entity
		if entity.taken or float(entity.x) + float(entity.width) < pose.foot.x - 35.0:
			heated.erase(id)
		elif id in damaged:
			if float(heat.amount) >= 1.0:
				break_target(run, entity, true)
				heated.erase(id)
		elif float(run.elapsed) - float(heat.at) > 0.80:
			heat.amount = maxf(0.0, float(heat.amount) - dt * 0.16)
			if float(heat.amount) <= 0.0:
				heated.erase(id)

func break_target(run, entity: Dictionary, laser: bool) -> void:
	if entity.taken:
		return
	entity.titan_laser = laser
	if MonsterCatalog.VEHICLES.has(entity.kind):
		run.flip_vehicle(entity)
		return
	entity.taken = true
	if entity.kind in ["bomb", "air_bomb"]:
		run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken", 0)) + 1
	var rect := HordeCourse.hazard_rect(run, entity)
	run.events.append({"type": "smash", "object": entity.kind, "x": entity.x, "y": rect.get_center().y,
		"floor_y": run.ground_y(entity.x), "titan_laser": laser})
