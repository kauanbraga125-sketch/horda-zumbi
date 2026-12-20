class_name HordeBonusDirector
extends RefCounted
const Awakening = preload("res://scripts/awakening.gd")
const ScrapJackpot = preload("res://scripts/scrap_jackpot.gd")
const BoneSpring = preload("res://scripts/bone_spring.gd")
const PatchworkTitan = preload("res://scripts/patchwork_titan.gd")
const Gravewing = preload("res://scripts/gravewing.gd")
const Webbound = preload("res://scripts/webbound.gd")
const Underbite = preload("res://scripts/underbite.gd")
const GraveGrinder = preload("res://scripts/grave_grinder.gd")
const Unleashed = preload("res://scripts/horde_unleashed.gd")
const RELIQUARY := "mystery_reliquary"
const REWARDS := ["crystal", "mask", "shield", "boost", "harvester", "spectral",
	Awakening.PICKUP, ScrapJackpot.PICKUP, BoneSpring.PICKUP, PatchworkTitan.PICKUP,
	Gravewing.PICKUP, Webbound.PICKUP, Underbite.PICKUP, GraveGrinder.PICKUP, Unleashed.PICKUP]

var rng = RandomNumberGenerator.new()
var eligible_at = 0.0
var deadline = 0.0
var next_window = 0.0
var misses = 0
var last_opportunity = 0.0
var opportunities: Array[float] = []

func reset(seed_value: int) -> void :
	rng.seed = seed_value ^ 4922693
	misses = 0;last_opportunity = 0;opportunities.clear()
	reschedule(0, 305)

func reschedule(at: float, speed: float) -> void :
	var interval = HordeTuning.tunnel_interval(speed)
	eligible_at = at + interval * rng.randf_range(HordeTuning.BONUS_COOLDOWN.x, HordeTuning.BONUS_COOLDOWN.y)
	deadline = at + interval * rng.randf_range(HordeTuning.BONUS_DEADLINE.x, HordeTuning.BONUS_DEADLINE.y)
	next_window = eligible_at - maxf(800, speed * 2.5)
	misses = 0

func active(run) -> bool:
	if run.blessings.active() or run.awakening.active() or run.scrap.active() or run.bone_spring.active() or run.titan.active() or run.gravewing.active() or run.webbound.active() or run.underbite.active() or run.grave_grinder.active() or run.unleashed.active() or run.space.active or run.sewer.active or run.sewer.encounter.pending or run.transform_left > 0 or run.perk_left > 0 or run.boost_left > 0: return true
	for entity in run.entities:
		if not entity.taken and is_pickup(entity.kind): return true
	return false

func safe(run, absolute: float) -> bool:
	var speed = maxf(305, run.cruise_speed)
	if not run.safe_world_position(absolute): return false
	if not run.terrain.safe_span(absolute - speed * 0.65, absolute + speed * 0.65, 80): return false
	var ground = run.terrain.floor_at(absolute)
	var lane = Rect2(absolute - speed * 0.5, ground - 145, speed, 145)
	for e in run.entities:
		if e.taken: continue
		var x = run.world_px + float(e.x)
		if e.kind in ["gap", "collapse"] and x < lane.end.x and x + float(e.width) > lane.position.x: return false
		var box = HordeCourse.hazard_rect(run, e)
		if absf(HordeCourse.travel_velocity(e)) > 0: box = box.merge(HordeCourse.hazard_rect(run, e, 5.0))
		if box.size != Vector2.ZERO and box.grow(60).intersects(lane): return false
	return true

static func concealed(kind: String) -> bool:
	return kind == RELIQUARY or kind in REWARDS

static func is_pickup(kind: String) -> bool:
	return concealed(kind) or kind == "space_brain" or kind == "sewer_key"

func draw_reward(run) -> String:
	var special := [
		[MonsterCatalog.AWAKENING_POWER, Awakening.CHANCE, Awakening.PICKUP],
		[ScrapJackpot.ID, ScrapJackpot.CHANCE, ScrapJackpot.PICKUP],
		[BoneSpring.ID, BoneSpring.CHANCE, BoneSpring.PICKUP],
		[PatchworkTitan.ID, PatchworkTitan.CHANCE, PatchworkTitan.PICKUP],
		[Gravewing.ID, Gravewing.CHANCE, Gravewing.PICKUP],
		[Webbound.ID, Webbound.CHANCE, Webbound.PICKUP],
		[Underbite.ID, Underbite.CHANCE, Underbite.PICKUP],
		[GraveGrinder.ID, GraveGrinder.CHANCE, GraveGrinder.PICKUP],
		[Unleashed.ID, Unleashed.CHANCE, Unleashed.PICKUP],
	]
	for bonus in special:
		if bonus[0] in run.power_owned and rng.randf() < float(bonus[1]):
			return str(bonus[2])
	var choices := ["boost"]
	if 3 in run.power_owned: choices.append("crystal")
	if run.shields <= 0: choices.append("shield")
	if 2 in run.power_owned: choices.append("mask")
	if 5 in run.power_owned: choices.append("harvester")
	if 6 in run.power_owned: choices.append("spectral")
	return choices[rng.randi_range(0, choices.size() - 1)]

func tick(run) -> void :
	var lead_world = run.world_px + HordeRun.ANCHOR
	if lead_world < next_window or active(run): return
	var speed = maxf(305, run.cruise_speed)
	next_window = lead_world + speed * HordeTuning.BONUS_WINDOW_SECONDS
	var desired = maxf(eligible_at, run.spawn_left() + 90)
	var forced = desired + speed * 3.0 >= deadline
	if not forced and rng.randf() >= minf(0.9, HordeTuning.BONUS_INITIAL_CHANCE + misses * HordeTuning.BONUS_CHANCE_STEP):
		misses += 1;return
	for step in range(16):
		var at = desired + step * 90.0
		if at > run.world_px + run.generation_horizon(): break
		if not safe(run, at): continue
		var entity = run.add_entity(RELIQUARY, at - run.world_px, run.terrain.floor_at(at) - 65)
		entity.bonus_world = at
		last_opportunity = at;opportunities.append(at)
		if opportunities.size() > 32: opportunities.pop_front()
		reschedule(at, speed)
		return
	misses += 1
	if forced: next_window = lead_world + speed * 0.5

func collected(run) -> void :
	reschedule(run.world_px + HordeRun.ANCHOR, maxf(305, run.cruise_speed))
