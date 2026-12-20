extends RefCounted

const REWARDS = [
	{"id":"double_coins", "name":"MOEDAS ×2", "weight":35, "icon":5, "color":Color("ffd780")},
	{"id":"coin_cars", "name":"SUCATA VALIOSA", "weight":22, "icon":1, "color":Color("ffc588")},
	{"id":"frenzy", "name":"FRENESI", "weight":18, "icon":9, "color":Color("ff9a6c")},
	{"id":"fly", "name":"SUPER FLY", "weight":15, "kind":3, "color":Color("a8eec2")},
	{"id":"mask", "name":"MASCARADO", "weight":10, "kind":2, "color":Color("eab1f7")},
]
const ITEM_SECONDS = 7.0
const POWER_SECONDS = 3.8
const FRENZY_SECONDS = 4.0

var rng := RandomNumberGenerator.new()
var pending: Array[int] = []
var item_end: Dictionary = {}
var awaiting_power: int = -1
var applied: Array[Dictionary] = []

func reset(seed_value: int) -> void:
	rng.seed = seed_value ^ 0x44494d49
	pending.clear()
	item_end.clear()
	awaiting_power = -1
	applied.clear()

func draw_reward() -> int:
	var roll := rng.randi_range(1, 100)
	for i in range(REWARDS.size()):
		roll -= int(REWARDS[i].weight)
		if roll <= 0:
			return i
	return REWARDS.size()-1

func expire_and_claim(run) -> void:
	for id in item_end.keys():
		if run.elapsed >= float(item_end[id]):
			run.run_items.erase(id)
			item_end.erase(id)
	if run.dead or run.leader_index() < 0:
		return
	if awaiting_power >= 0 and run.transform_left <= 0.0:
		if run.perk_kind == awaiting_power:
			run.perk_left = minf(run.perk_left,POWER_SECONDS)
		awaiting_power = -1
	var index := 0
	while index < pending.size():
		if apply_reward(run,pending[index]):
			pending.remove_at(index)
		else:
			index += 1

func apply_reward(run, selection: int) -> bool:
	var reward: Dictionary = REWARDS[selection]
	var id: String = reward.id
	if reward.has("kind") or id == "frenzy":
		if not run.power_eligible():
			return false
	if reward.has("kind"):
		var kind: int = reward.kind
		# Borrow this power for its normal transformation without editing the save.
		var borrowed: bool = kind not in run.power_owned
		if borrowed:
			run.power_owned.append(kind)
		run.grant_perk(kind)
		if borrowed:
			run.power_owned.erase(kind)
		awaiting_power = kind
	elif id == "frenzy":
		run.boost_left = FRENZY_SECONDS
		run.boost_warning_tick = 4
		run.mark_power_collected()
		run.bonuses += 1
		var m: Dictionary = run.members[run.leader_index()]
		run.events.append({"type":"boost","x":m.x,"y":m.y-65})
	else:
		if not run.run_items.has(id) or item_end.has(id):
			run.run_items[id] = true
			item_end[id] = run.elapsed+ITEM_SECONDS
		run.bonuses += 1
	applied.append({"selection":selection})
	return true
