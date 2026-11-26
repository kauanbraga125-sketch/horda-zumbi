extends RefCounted

const START_ENERGY := 2
const DAILY_ENERGY := 3
const REFILL_ENERGY := 3
const REFILL_COST := 5
const MISSION_COST := 1
const CEMETERY_COMPLETE := 5
const MAX_BALANCE := 9999999
const CHAPTER_NAMES := ["Cemitério", "Cidade", "Zona Industrial", "Aeroporto", "Vale"]
const CEMETERY_REWARDS := [Vector2i(400, 1), Vector2i(600, 2), Vector2i(800, 2),
	Vector2i(1100, 3), Vector2i(1500, 4)]
const CHAPTER_REWARDS := [Vector2i.ZERO, Vector2i(1800, 5), Vector2i(2300, 6),
	Vector2i(2900, 7), Vector2i(3700, 9)]

# Gates use the campaign chapter count and the Free Play rank independently.
const AREA_GATES := [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 5), Vector2i(4, 7)]
const SECTOR_GATES := [Vector2i.ZERO, Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 3), Vector2i(1, 5)]
const POWER_GATES := {
	2: Vector2i(1, 3),
	5: Vector2i(1, 0),
	6: Vector2i(0, 4),
	7: Vector2i(4, 8),
	8: Vector2i(3, 6),
}
const RANKS := {
	"horde": [Vector2i.ZERO, Vector2i(0, 2), Vector2i(1, 0)],
	"perk": [Vector2i(0, 3), Vector2i(1, 4), Vector2i(2, 0)],
	"frenzy": [Vector2i(2, 6)],
	"fly_time": [Vector2i.ZERO, Vector2i(0, 3), Vector2i(1, 4)],
	"mask_force": [Vector2i(0, 4), Vector2i(0, 5), Vector2i(2, 5)],
	"mask_shield": [Vector2i(2, 5)],
	"mask_size": [Vector2i(3, 7)],
	"mask_revive": [Vector2i(4, 9)],
}
const COSMETIC_GATES := {
	"coveiro": Vector2i(1, 0), "bruxa": Vector2i(0, 3), "z_straw": Vector2i(0, 2),
	"z_adventure": Vector2i(1, 0), "z_nightmare": Vector2i(3, 0),
	"z_sorcerer": Vector2i(0, 5), "z_electric": Vector2i(2, 5), "z_pirate": Vector2i(0, 4),
	"z_goggles": Vector2i(0, 3), "z_hockey": Vector2i(2, 0), "z_clown": Vector2i(2, 0),
	"z_scientist": Vector2i(2, 0), "z_vampire": Vector2i(3, 5),
	"z_scarf": Vector2i(0, 2), "z_chain": Vector2i(0, 2),
	"s_chaos": Vector2i.ZERO, "s_north": Vector2i(0, 5), "s_wizard": Vector2i(2, 0),
	"s_striped": Vector2i(3, 0), "s_ice": Vector2i(4, 8), "s_ghostpirate": Vector2i(0, 7),
	"s_space": Vector2i(3, 6), "s_crown": Vector2i.ZERO, "s_goth": Vector2i.ZERO,
	"s_plague": Vector2i(2, 5), "s_comic": Vector2i(0, 5), "s_silver": Vector2i(0, 4),
	"s_punk": Vector2i.ZERO, "s_vest": Vector2i(0, 3), "s_bat": Vector2i(3, 0),
	"s_hourglass": Vector2i(2, 0),
}

static func gate(data: Dictionary, needs: Vector2i) -> String:
	var campaign := int(data.story.cleared)
	var rank := int(data.player_level)
	var lines := PackedStringArray()
	if campaign < needs.x:
		lines.append("Conclua o capítulo %d · %s" % [needs.x, CHAPTER_NAMES[needs.x - 1]])
	if rank < needs.y:
		lines.append("Chegue ao nível %d no Free Play" % needs.y)
	return "\n".join(lines)

static func area(data: Dictionary, index: int) -> String:
	return "" if index in data.areas else gate(data, AREA_GATES[index])

static func sector(data: Dictionary, index: int) -> String:
	return "" if index in data.cemetery_scenarios else gate(data, SECTOR_GATES[index])

static func skeleton(data: Dictionary) -> String:
	return "" if 1 in data.owned else gate(data, Vector2i(1, 0))

static func power(data: Dictionary, kind: int) -> String:
	return "" if kind in data.power_owned else gate(data, POWER_GATES.get(kind, Vector2i.ZERO))

static func upgrade(data: Dictionary, item: Dictionary, step: int) -> String:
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
