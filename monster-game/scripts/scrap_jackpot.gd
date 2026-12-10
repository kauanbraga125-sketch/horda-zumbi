extends RefCounted

const ID := MonsterCatalog.SCRAP_JACKPOT_POWER
const PICKUP := "scrap_jackpot"
const TITLE := MonsterCatalog.SCRAP_JACKPOT_NAME
const CHANCE := 0.10
const STAMP_PROGRESS := 0.46
const LIGHT_VEHICLES := ["moto", "car"]
const HEAVY_VEHICLES := ["bus", "tank"]
const REQUIRED_MARKS := 3

var level := 1
var left := 0.0
var duration := 8.0
var marks := 0
var spent := false
var bomb_spent := false
var pickup_world := Vector2.ZERO

func reset() -> void:
	left = 0.0
	pickup_world = Vector2.ZERO
	marks = 0
	spent = false
	bomb_spent = false

func transforming(run) -> bool:
	return run.transform_left > 0.0 and run.transform_kind == ID

func active() -> bool:
	return left > 0.0

func ready_to_discharge() -> bool:
	return active() and level == 4 and marks == REQUIRED_MARKS and not spent

func prepare(run, point: Vector2) -> void:
	reset()
	level = MonsterCatalog.scrap_power_level(run.power_levels)
	pickup_world = point + Vector2(float(run.world_px), 0.0)
	run.transform_kind = ID
	run.transform_left = run.transform_duration
	run.events.append({"type": "scrap_start"})

func activate(run) -> void:
	duration = run.bird.timed_bonus_duration(11.0 if level >= 3 else 8.0, run)
	left = duration
	run.events.append({"type": "scrap_on"})

func advance(run, dt: float) -> void:
	if not active():
		return
	if run.space.active or run.sky.active or run.sewer.active:
		left = 0.0
	else:
		left = maxf(0.0, left - dt)
	if left <= 0.0:
		run.bird.bonus_ended()
		run.events.append({"type": "scrap_end"})

func touches_bumper(run, entity: Dictionary) -> bool:
	var edge := float(entity.x) - float(entity.width) * 0.5
	var roof := float(entity.y) - float(entity.roof)
	for member in run.members:
		if member.falling or member.y < roof + 12.0 or member.y > entity.y + 4.0 or not run.has_floor(member.x):
			continue
		if float(member.x) >= edge - 21.0 and float(member.x) <= float(entity.x):
			return true
	return false

func vehicle_reward(run, entity: Dictionary) -> bool:
	if not active():
		return false
	var jackpot: bool = entity.get("scrap_touch", false) and ready_to_discharge()
	if jackpot:
		reward(run, entity, 16, true)
	elif entity.kind in LIGHT_VEHICLES:
		reward(run, entity, 4, false)
	elif level >= 3 and entity.kind in HEAVY_VEHICLES:
		reward(run, entity, 8, false)
	else:
		return false
	return true

func convert_bomb(run, entity: Dictionary) -> bool:
	var jackpot := ready_to_discharge()
	if not active() or (not jackpot and (level < 2 or bomb_spent)):
		return false
	bomb_spent = true
	entity.taken = true
	run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken", 0)) + 1
	reward(run, entity, 16 if jackpot else 4, jackpot)
	return true

func reward(run, entity: Dictionary, amount: int, jackpot: bool) -> void:
	if jackpot:
		marks = 0
		spent = true
	elif level == 4 and not spent:
		marks = mini(REQUIRED_MARKS, marks + 1)
	run.gain_pickup_coins(amount)
	var height := float(entity.get("height", HordeTuning.BOMB_HEIGHT))
	var shown_amount := amount * (2 if run.run_items.has("double_coins") else 1)
	run.events.append({"type": "coin", "amount": amount, "x": entity.x, "y": entity.y - height * 0.65})
	run.events.append({
		"type": "scrap_hit",
		"x": entity.x, "y": entity.y - height * 0.5, "floor_y": entity.y,
		"object": entity.kind, "width": entity.width, "height": height,
		"tilt": float(entity.tilt),
		"amount": shown_amount, "jackpot": jackpot, "charged": ready_to_discharge(),
	})
