extends RefCounted

const START_ENERGY := 2
const DAILY_ENERGY := 3
const REFILL_ENERGY := 3
const REFILL_COST := 5
const MISSION_COST := 1
const CEMETERY_COMPLETE := 5
const AVIARY_LEVEL := 5
const MAX_BALANCE := 9999999
const CHAPTER_NAMES := ["Cemitério", "Cidade", "Indústria", "Portão do Chefe"]
const CEMETERY_REWARDS := [Vector2i(400, 1), Vector2i(600, 2), Vector2i(800, 2),
	Vector2i(1100, 3), Vector2i(1500, 4)]
const CHAPTER_REWARDS := [Vector2i.ZERO, Vector2i(1800, 5), Vector2i(2300, 6),
	Vector2i(3700, 9)]

# The City purchase is part of entering chapter 2. Later regions join the route after their chapters.
const AREA_GATES := [Vector2i.ZERO, Vector2i(1, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(4, 0)]
const SECTOR_GATES := [Vector2i.ZERO, Vector2i(1, 0), Vector2i(1, 0), Vector2i(1, 3), Vector2i(1, 5)]
const OBJECT_GATES := {
	"coin_bombs": Vector2i(0, 2),
	"coin_cars": Vector2i(0, 3),
	"bonus_time": Vector2i(0, 3),
	"double_horde": Vector2i(0, 4),
	"double_coins": Vector2i(0, 5),
	"power_shield": Vector2i(0, 2),
	"power_boost": Vector2i(2, 6),
}
const OBJECT_POWERS := {"power_mask": 2, "power_harvester": 5, "power_spectral": 6}
const POWER_GATES := {
	2: Vector2i(1, 3),
	5: Vector2i(1, 0),
	6: Vector2i(0, 4),
	7: Vector2i(4, 8),
	8: Vector2i(3, 6),
	9: Vector2i(1, 0),
	MonsterCatalog.SCRAP_JACKPOT_POWER: Vector2i(0, 4),
	MonsterCatalog.BONE_SPRING_POWER: Vector2i(0, 3),
	MonsterCatalog.PATCHWORK_TITAN_POWER: Vector2i(0, 4),
	MonsterCatalog.GRAVEWING_POWER: Vector2i(0, 5),
	MonsterCatalog.WEBBOUND_POWER: Vector2i(0, 5),
	MonsterCatalog.UNDERBITE_POWER: Vector2i(0, 5),
	MonsterCatalog.GRAVE_GRINDER_POWER: Vector2i(0, 5),
	MonsterCatalog.HORDE_UNLEASHED_POWER: Vector2i(0, 6),
}
const RANKS := {
	"horde": [Vector2i.ZERO, Vector2i(0, 2), Vector2i(1, 0)],
	"perk": [Vector2i(0, 3), Vector2i(1, 4), Vector2i(2, 0)],
	"frenzy": [Vector2i(2, 6)],
	"fly_time": [Vector2i.ZERO, Vector2i(0, 3), Vector2i(1, 4)],
	"mask_force": [Vector2i(0, 4), Vector2i(0, 5), Vector2i(2, 5)],
	"mask_shield": [Vector2i(2, 5)],
	"mask_size": [Vector2i(2, 7)],
	"mask_revive": [Vector2i(4, 9)],
	"scrap_bomb": [Vector2i(0, 5)],
	"scrap_heavy": [Vector2i(0, 7)],
	"scrap_jackpot": [Vector2i(0, 9)],
	"bone_bounce": [Vector2i(0, 4)],
	"bone_bite": [Vector2i(0, 6)],
	"bone_time": [Vector2i(0, 8)],
	"titan_rose": [Vector2i(0, 5)],
	"titan_lilac": [Vector2i(0, 7)],
	"titan_overload": [Vector2i(0, 9)],
	"gravewing_ember": [Vector2i(0, 6)],
	"gravewing_thermal": [Vector2i(0, 8)],
	"gravewing_wave": [Vector2i(0, 10)],
	"webbound_swing": [Vector2i(0, 6)],
	"webbound_cocoons": [Vector2i(0, 8)],
	"webbound_brood": [Vector2i(0, 10)],
	"grinder_saw": [Vector2i(0, 6)],
	"grinder_turbo": [Vector2i(0, 8)],
	"grinder_time": [Vector2i(0, 10)],
	"unleashed_climb": [Vector2i(0, 7)],
	"unleashed_weight": [Vector2i(0, 9)],
	"unleashed_slam": [Vector2i(0, 11)],
	"unleashed_time": [Vector2i(0, 13)],
	"underbite_echo": [Vector2i(0, 6)],
	"underbite_bite": [Vector2i(0, 8)],
	"underbite_escape": [Vector2i(0, 10)],
}
const COSMETIC_GATES := {
	"coveiro": Vector2i(1, 0), "bruxa": Vector2i(0, 3), "z_straw": Vector2i(0, 2),
	"z_adventure": Vector2i(1, 0), "z_nightmare": Vector2i(2, 0),
	"z_sorcerer": Vector2i(0, 5), "z_electric": Vector2i(2, 5), "z_pirate": Vector2i(0, 4),
	"z_goggles": Vector2i(0, 3), "z_hockey": Vector2i(2, 0), "z_clown": Vector2i(2, 0),
	"z_scientist": Vector2i(2, 0), "z_vampire": Vector2i(2, 5),
	"z_scarf": Vector2i(0, 2), "z_chain": Vector2i(0, 2),
	"s_chaos": Vector2i.ZERO, "s_north": Vector2i(0, 5), "s_wizard": Vector2i(2, 0),
	"s_striped": Vector2i(2, 0), "s_ice": Vector2i(4, 8), "s_ghostpirate": Vector2i(0, 7),
	"s_space": Vector2i(3, 6), "s_crown": Vector2i.ZERO, "s_goth": Vector2i.ZERO,
	"s_plague": Vector2i(2, 5), "s_comic": Vector2i(0, 5), "s_silver": Vector2i(0, 4),
	"s_punk": Vector2i.ZERO, "s_vest": Vector2i(0, 3), "s_bat": Vector2i(2, 0),
	"s_hourglass": Vector2i(2, 0),
}

static func gate(data: Dictionary, needs: Vector2i) -> String:
	var campaign := int(data.story.cleared)
	var rank := int(data.player_level)
	var lines := PackedStringArray()
	if campaign < needs.x:
		lines.append("História · Conclua %s" % CHAPTER_NAMES[needs.x - 1])
	if rank < needs.y:
		lines.append("Horda · Chegue ao nível %d" % needs.y)
	return "\n".join(lines)

static func area(data: Dictionary, index: int) -> String:
	if index == 3 and data.story.get("legacy_airport", false): return ""
	return "" if index in data.areas else gate(data, AREA_GATES[index])

static func sector(data: Dictionary, index: int) -> String:
	return "" if index in data.cemetery_scenarios else gate(data, SECTOR_GATES[index])

static func skeleton(data: Dictionary) -> String:
	return "" if 1 in data.owned else gate(data, Vector2i(1, 0))

static func power(data: Dictionary, kind: int) -> String:
	return "" if kind in data.power_owned else gate(data, POWER_GATES.get(kind, Vector2i.ZERO))

static func object_requirement(data: Dictionary, id: String) -> String:
	if id in OBJECT_POWERS:
		return power(data, OBJECT_POWERS[id])
	return gate(data, OBJECT_GATES.get(id, Vector2i.ZERO))

static func aviary(data: Dictionary) -> String:
	if int(data.story.cleared) >= 1 or int(data.player_level) >= AVIARY_LEVEL:
		return ""
	return "Chegue ao nível %d da Horda\nou conclua o Cemitério na História" % AVIARY_LEVEL

static func upgrade(data: Dictionary, item: Dictionary, step: int) -> String:
	var kind := int(item.get("kind", -1))
	if MonsterCatalog.ORDERED_POWER_UPGRADES.has(kind):
		var rank: int = MonsterCatalog.ORDERED_POWER_UPGRADES[kind].find(str(item.id))
		if rank >= MonsterCatalog.ordered_power_level(kind, data.power_levels):
			return "Compre a melhoria anterior"
	var rules: Array = RANKS.get(item.id, [])
	var need: Vector2i = rules[step] if step < rules.size() else Vector2i.ZERO
	return gate(data, need)

static func cosmetic(data: Dictionary, item: Dictionary) -> String:
	if item.id in data.cosmetics:
		return ""
	if int(item.kind) == 1 and 1 not in data.owned:
		return "Compre o Esqueleto nas Melhorias" if skeleton(data).is_empty() else skeleton(data)
	return gate(data, COSMETIC_GATES.get(item.id, Vector2i.ZERO))

static func pay_reward(data: Dictionary, value: Vector2i) -> Vector2i:
	var coins := mini(value.x, MAX_BALANCE - int(data.wallet))
	var gems := mini(value.y, MAX_BALANCE - int(data.eyes))
	data.wallet += coins
	data.eyes += gems
	return Vector2i(coins, gems)

static func local_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60

static func day(now: int, offset: int) -> int:
	return floori(float(now + offset) / 86400.0)

static func daily_available(state: Dictionary, now: int, offset: int) -> bool:
	return int(state.claim_day) < day(now, offset) and int(state.energy) <= MAX_BALANCE - DAILY_ENERGY

static func daily_countdown(now: int, offset: int) -> String:
	var seconds := 86400 - posmod(now + offset, 86400)
	return "%02d:%02d:%02d" % [seconds / 3600, (seconds % 3600) / 60, seconds % 60]
