extends RefCounted

enum Group { STREET, HORDE, SPACE }

const FILTERS := ["PODERES DA PISTA", "HORDA", "ESPAÇO"]
const STREET_ORDER := [
	MonsterCatalog.HORDE_UNLEASHED_POWER, MonsterCatalog.GRAVE_GRINDER_POWER,
	MonsterCatalog.UNDERBITE_POWER, MonsterCatalog.WEBBOUND_POWER, MonsterCatalog.GRAVEWING_POWER,
	MonsterCatalog.PATCHWORK_TITAN_POWER, MonsterCatalog.BONE_SPRING_POWER,
	MonsterCatalog.SCRAP_JACKPOT_POWER, MonsterCatalog.AWAKENING_POWER, 3, 2, 5, 6,
]
const ROMAN := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
const Economy = preload("res://scripts/campaign_economy.gd")
const Showcase = preload("res://scripts/market_power_display.gd")
const DURATIONS := {
	MonsterCatalog.HORDE_UNLEASHED_POWER: preload("res://scripts/horde_unleashed.gd").DURATIONS,
	MonsterCatalog.GRAVE_GRINDER_POWER: preload("res://scripts/grave_grinder.gd").DURATIONS,
	MonsterCatalog.UNDERBITE_POWER: preload("res://scripts/underbite.gd").DURATION,
	MonsterCatalog.WEBBOUND_POWER: preload("res://scripts/webbound.gd").DURATION,
	MonsterCatalog.GRAVEWING_POWER: preload("res://scripts/gravewing.gd").DURATION,
	MonsterCatalog.PATCHWORK_TITAN_POWER: preload("res://scripts/patchwork_titan.gd").DURATION,
}
const EFFECTS := {
	"horde": "+1 zumbi",
	"perk": "+2 s",
	"frenzy": "Proteção",
	"fly_time": "+3 s",
	"mask_time": "+3 s",
	"mask_force": "+Força",
	"mask_shield": "Escudo",
	"mask_size": "Titã",
	"mask_revive": "Resgate",
	"creeper_time": "+4 s",
	"creeper_rate": "Mais ágil",
	"spectral_time": "+2 s",
	"alien_time": "+2 s",
	"orbital_time": "+2 s",
	"scrap_bomb": "1 bomba",
	"scrap_heavy": "Pesados",
	"scrap_jackpot": "Jackpot",
	"bone_bounce": "Vértebra",
	"bone_bite": "Mordida",
	"bone_time": "+5 s",
	"titan_rose": "Laser rosa",
	"titan_lilac": "Laser lilás",
	"titan_overload": "Sobrecarga",
	"gravewing_ember": "Bafo",
	"gravewing_thermal": "Impulso",
	"gravewing_wave": "Onda de fogo",
	"webbound_swing": "Balanço",
	"webbound_cocoons": "2 recrutas",
	"webbound_brood": "+3 força",
	"underbite_echo": "Puxa moedas",
	"underbite_bite": "Virar carros",
	"underbite_escape": "Resgate",
	"grinder_saw": "Serra aérea",
	"grinder_turbo": "Propulsores",
	"grinder_time": "+5 s",
}
const DONE := Color("9de3c6")
const NEXT := Color("ffc671")
const LATER := Color("b4a1bc")
const STONE := Color("302136")
const INK := Color("211224")

var selected_row := 0
var selected_level := -1
var selected_at := -1.0
var group: int = Group.STREET

func reset() -> void:
	group = Group.STREET
	reset_selection()

func reset_selection() -> void:
	selected_row = 0
	selected_level = -1
	selected_at = -1.0

func filter_by(index: int) -> bool:
	if index < 0 or index >= FILTERS.size() or group == index:
		return false
	group = index
	reset_selection()
	return true

static func group_for(kind: int) -> int:
	if kind in [0, 1]:
		return Group.HORDE
	return Group.SPACE if kind in [7, 8] else Group.STREET

func rows(data: Dictionary) -> Array[Dictionary]:
	var by_kind := {
		0: row("Zumbi", 0, MonsterCatalog.MONSTERS[0].description, true, 0, "", ""),
		1: row("Esqueleto", 1, "Civis capturados têm 30% de chance de virar esqueleto.",
			1 in data.owned, int(MonsterCatalog.SKIN_PRICES[1]), "skin_1", Economy.skeleton(data)),
	}
	var order: Array = [0, 1] if group == Group.HORDE else [8, 7] if group == Group.SPACE else STREET_ORDER.duplicate()
	for power in MonsterCatalog.POWERS:
		var kind := int(power.kind)
		by_kind[kind] = row(power.name.capitalize(), kind, power.description, kind in data.power_owned,
			int(power.price), "power_buy_%d" % kind, Economy.power(data, kind))
		if group_for(kind) == group and kind not in order:
			order.append(kind)
	for index in MonsterCatalog.UPGRADES.size():
		var item: Dictionary = MonsterCatalog.UPGRADES[index]
		append_steps(data, by_kind[0], item, int(data.levels.get(item.id, 0)), "buy_%d" % index)
	for index in MonsterCatalog.POWER_UPGRADES.size():
		var item: Dictionary = MonsterCatalog.POWER_UPGRADES[index]
		append_steps(data, by_kind[int(item.kind)], item, int(data.power_levels.get(item.id, 0)), "power_upgrade_%d" % index)
	var result: Array[Dictionary] = []
	for kind in order:
		var entry: Dictionary = by_kind[kind]
		entry.next = entry.steps.find_custom(func(step: Dictionary) -> bool: return not step.done)
		for level in entry.steps.size():
			var step: Dictionary = entry.steps[level]
			entry.level += int(step.done)
			var duration := duration_text(entry, level)
			if kind == MonsterCatalog.HORDE_UNLEASHED_POWER or (level == 0 and not duration.is_empty()):
				step.effect = duration
		result.append(entry)
	return result

func row(title: String, kind: int, description: String, owned: bool, price: int, action: String, requires: String) -> Dictionary:
	var base := {
		"name": title, "description": description, "price": price, "action": action, "done": owned, "requires": requires,
		"effect": "Início" if kind == 0 else "Liberado" if kind == 1 and owned else "Base",
	}
	return {
		"key": "trilha_%d" % kind, "name": title, "kind": kind, "index": kind, "level": 0,
		"illustration": "monster" if kind <= 1 else "power", "steps": [base], "next": -1,
	}

func append_steps(data: Dictionary, entry: Dictionary, item: Dictionary, level: int, action: String) -> void:
	var owned := bool(entry.steps[0].done)
	for n in int(item.max):
		var title := str(item.name).capitalize()
		if int(entry.kind) == MonsterCatalog.HORDE_UNLEASHED_POWER:
			title = "Duração %s" % rank_label(entry.steps.size())
		var done := owned and level > n
		entry.steps.append({
			"name": title, "description": item.description, "effect": EFFECTS.get(item.id, title),
			"price": MonsterCatalog.upgrade_cost(item, n), "action": action, "done": done,
			"requires": "" if done else Economy.upgrade(data, item, n), "id": item.id,
		})

static func duration_text(entry: Dictionary, index: int) -> String:
	var durations: Array = DURATIONS.get(int(entry.kind), [])
	return "%d s" % int(durations[index]) if index >= 0 and index < durations.size() else ""

static func rank_label(index: int) -> String:
	return ROMAN[index] if index < ROMAN.size() else str(index + 1)

static func requirement(entry: Dictionary, index: int) -> String:
	var step: Dictionary = entry.steps[index]
	if step.done:
		return ""
	if index == int(entry.next):
		return str(step.requires)
	if int(entry.next) == 0:
		return "Libere %s primeiro" % entry.name
	return "Conclua o nível %s primeiro" % rank_label(index - 1)

func candidate(entry: Dictionary, index: int) -> Dictionary:
	var step: Dictionary = entry.steps[index]
	var gate := requirement(entry, index)
	var available := index == int(entry.next) and gate.is_empty()
	return {
		"key": "%s_%d" % [entry.key, index], "name": step.name, "description": step.description,
		"heading": "%s · NÍVEL %s" % [entry.name, rank_label(index)],
		"status": "BENEFÍCIO ATIVO" if step.done else gate, "requires": gate,
		"preview_only": not available, "price": step.price, "action": step.action,
		"full": not available, "illustration": entry.illustration, "index": entry.index,
		"kind": entry.kind, "currency": "coins",
	}

func layout(view: Rect2, surfaces) -> Dictionary:
	var d: Dictionary = surfaces.layout(view)
	var scale: Vector2 = d.scale
	d.heading = view.position + Vector2(452.0, 156.0) * scale
	d.filters = surfaces.place(view, scale, Rect2(407, 218, 791, 57))
	d.grid = surfaces.place(view, scale, Rect2(398, 284, 805, 460))
	d.row_height = 142.0 * scale.y
	d.gap = 10.0 * scale.y
	d.rail = surfaces.place(view, scale, Rect2(1212, 294, 8, 441))
	d.stage = surfaces.place(view, scale, Rect2(1334, 224, 264, 226))
	d.stage_header = surfaces.place(view, scale, Rect2(1309, 176, 316, 44))
	d.item_title = surfaces.place(view, scale, Rect2(1280, 533, 374, 40))
	d.rank = surfaces.place(view, scale, Rect2(1290, 575, 354, 30))
	d.description = surfaces.place(view, scale, Rect2(1284, 610, 366, 69))
	d.buy = surfaces.place(view, scale, Rect2(1291, 684, 352, 73))
	return d

func level_index(entry: Dictionary) -> int:
	if selected_level >= 0:
		return selected_level
	return int(entry.next) if int(entry.next) >= 0 else entry.steps.size() - 1

func select(entries: Array[Dictionary], index: int, level: int, time: float) -> void:
	if index < 0 or index >= entries.size():
		return
	var entry := entries[index]
	if level < -1 or level >= entry.steps.size():
		return
	var focus := -1 if level == int(entry.next) else level
	if index == selected_row and focus == selected_level:
		return
	selected_row = index
	selected_level = focus
	selected_at = time

func paint_showcase(g, d: Dictionary, entry: Dictionary, surfaces) -> void:
	var unit: float = d.unit
	var canvas: Node2D = g.paint_target
	var index := level_index(entry)
	var choice := candidate(entry, index)
	var step: Dictionary = entry.steps[index]
	var available := not bool(choice.preview_only)
	var gated := not str(choice.requires).is_empty()
	var header := "FORMAÇÃO INICIAL"
	if group == Group.STREET:
		header = "RELÍQUIA MISTERIOSA"
	elif group == Group.SPACE:
		header = "PODER ESPACIAL"
	canvas.draw_style_box(surfaces.plaques.gaveta, d.stage_header)
	surfaces.text_block(g, header, d.stage_header.grow(-8.0 * unit), roundi(23.0 * unit),
		1, DONE if group == Group.STREET else surfaces.IVORY, true)
	paint_stage(g, d.stage, entry, unit, surfaces)
	surfaces.text_block(g, str(entry.name).to_upper(), d.item_title, roundi(33.0 * unit),
		1, surfaces.IVORY, true)

	var duration := duration_text(entry, index)
	var rank := "NÍVEL %s" % rank_label(index)
	if not duration.is_empty():
		rank += "  ·  " + duration
	elif index > 0:
		rank += "  ·  " + str(step.effect)
	surfaces.text_block(g, rank, d.rank, roundi(25.0 * unit), 1,
		DONE if step.done else NEXT if available else LATER, true)
	var benefit := str(Showcase.DESCRIPTIONS.get(step.get("id", ""), step.description))
	if step.effect == "+1 zumbi":
		benefit = "+1 zumbi no início da corrida."
	if int(entry.kind) == MonsterCatalog.HORDE_UNLEASHED_POWER:
		if index == 0:
			benefit = "Chame 30 reforços. Segure para subir, solte para cruzar o abismo e toque na descida para esmagar."
		else:
			var added := int(DURATIONS[entry.kind][index] - DURATIONS[entry.kind][index - 1])
			benefit = "Mais %d s por ativação. Os 30 reforços já vêm no nível I." % added
	surfaces.text_block(g, benefit, d.description, roundi(24.0 * unit), 3, surfaces.LILAC, true)

	var button: Rect2 = d.buy
	if available:
		paint_purchase(g, button, "LIBERAR" if index == 0 else "MELHORAR", choice, surfaces, unit)
		return
	var complete: bool = entry.steps.size() > 1 and int(entry.next) < 0 and index == entry.steps.size() - 1
	var status := "TRILHA COMPLETA" if complete else str(choice.status)
	if gated:
		surfaces.paint_locked(g, button, status.replace("\n", "  ·  "), unit)
		return
	canvas.draw_style_box(surfaces.plaques.gaveta, button)
	surfaces.text_block(g, status, button.grow(-12.0 * unit), roundi(23.0 * unit), 3,
		DONE if bool(step.done) else LATER, true)

func paint_purchase(g, rect: Rect2, title: String, choice: Dictionary, surfaces, unit: float) -> void:
	var action := str(choice.action)
	var face: Rect2 = g.market.pressed(g, rect, action)
	var cost := int(choice.price)
	g.paint_target.draw_style_box(surfaces.plaques.compra, face)
	var label := face.grow(-16.0 * unit)
	if cost > 0:
		var divider := face.position + Vector2(face.size.x * 0.52, face.size.y * 0.5)
		label.size.x = divider.x - label.position.x - 8.0 * unit
		g.paint_target.draw_line(divider - Vector2(0, 15) * unit, divider + Vector2(0, 15) * unit,
			Color("83401f"), 2.0 * unit, true)
		surfaces.price(g, cost, Vector2(face.end.x - 26.0 * unit, divider.y), roundi(34.0 * unit), unit)
	surfaces.text_block(g, title, label, roundi(31.0 * unit), 1, Color("30150e"), true, 0)
	g.home_menu.register(g, rect, action)

func paint_stage(g, stage: Rect2, entry: Dictionary, unit: float, surfaces) -> void:
	var time := float(g.ui_time)
	var age := time if selected_at < 0.0 else time - selected_at
	var kind := int(entry.kind)
	var center := stage.get_center()
	var foot := Vector2(center.x, stage.end.y - unit)
	var x_shift := (1.0 - smoothstep(0.0, 0.35, age)) * 14.0 * unit
	surfaces.paint_motes(g, foot, time, unit)
	if kind <= 2:
		g.paint_target.draw_set_transform(foot - Vector2(0, unit), 0.0, Vector2(1.0, 0.20))
		g.paint_target.draw_circle(Vector2.ZERO, 57.0 * unit, Color(INK, 0.30), true, -1.0, true)
		g.paint_target.draw_set_transform(Vector2.ZERO)
		g.actor.paint(g.paint_target, kind, foot + Vector2(x_shift, 0), stage.size.y * 0.93,
			time * 0.7, "idle", time, 0.0, Color.WHITE, false, 1.0, false)
		return
	var height := minf(stage.size.y * 0.81, stage.size.x * 0.66)
	var point := center + Vector2(x_shift, sin(time * 2.8) * 6.0 * unit + 16.0 * unit)
	var level := level_index(entry)
	match kind:
		MonsterCatalog.HORDE_UNLEASHED_POWER:
			Showcase.unleashed(g, stage, unit, age)
		MonsterCatalog.GRAVE_GRINDER_POWER:
			if not Showcase.grinder(g, foot, unit, age, level):
				g.market.illustration(g, entry, point, height)
		MonsterCatalog.BONE_SPRING_POWER:
			g.bone_view.market_pose(g, point, height, level + 1)
		MonsterCatalog.PATCHWORK_TITAN_POWER:
			g.titan_view.market_pose(g, point, height, level + 1)
		MonsterCatalog.GRAVEWING_POWER:
			g.gravewing_view.market_pose(g, point, height, level + 1)
		_:
			g.market.illustration(g, entry, point, height)

func track(rect: Rect2, count: int, scale: Vector2) -> Rect2:
	var x := rect.position.x + 145.0 * scale.x
	var width := minf(rect.end.x - x - 18.0 * scale.x, float(count) * 110.0 * scale.x)
	return Rect2(Vector2(x, rect.position.y + 43.0 * scale.y), Vector2(width, 88.0 * scale.y))

func register(g, entries: Array[Dictionary], d: Dictionary) -> void:
	var scale: Vector2 = d.scale
	for index in entries.size():
		var entry := entries[index]
		var row_rect: Rect2 = g.market.row_rect(index, d)
		if not row_rect.intersects(d.grid):
			continue
		g.market.register_visible(g, row_rect, d.grid, "market_step_%d_-1" % index)
		var route := track(row_rect, entry.steps.size(), scale)
		var step_width := route.size.x / float(entry.steps.size())
		for level in entry.steps.size():
			var seal := Rect2(route.position + Vector2(step_width * level, 0), Vector2(step_width, route.size.y))
			g.market.register_visible(g, seal, d.grid, "market_step_%d_%d" % [index, level])

func paint_row(g, d: Dictionary, entry: Dictionary, index: int, rect: Rect2, surfaces) -> void:
	var canvas: Node2D = g.paint_target
	var scale: Vector2 = d.scale
	var unit: float = d.unit
	var focused := index == selected_row
	var row_rect: Rect2 = g.market.pressed(g, rect, "market_step_%d_-1" % index)
	canvas.draw_style_box(surfaces.plaques.selecionada if focused else surfaces.plaques.gaveta, row_rect)
	var portrait := Rect2(row_rect.position + Vector2(17, 15) * scale, Vector2(112, 112) * scale)
	var border := Color("ae7346") if focused else Color("6c4769")
	g.home_menu.slab(g, portrait, INK, border, 13.0 * unit, 2.0 * unit)
	var art_height := 86.0 if int(entry.kind) == 3 else 97.0
	g.market.illustration(g, entry, portrait.get_center(), art_height * unit)
	var total: int = entry.steps.size()
	var current := int(entry.level)
	var title_point := row_rect.position + Vector2(159, 40) * scale
	g.home_menu.label(g, str(entry.name).to_upper(), title_point, roundi(34.0 * unit),
		surfaces.IVORY, false, row_rect.end.x - title_point.x - 105.0 * scale.x)
	if current > 0:
		g.home_menu.label(g, "%d/%d" % [current, total],
			Vector2(row_rect.end.x - 55.0 * scale.x, title_point.y), roundi(27.0 * unit),
			DONE, true, 76.0 * scale.x)
	elif str(entry.steps[0].requires).is_empty():
		surfaces.price(g, int(entry.steps[0].price), Vector2(row_rect.end.x - 24.0 * unit,
			title_point.y - 10.0 * unit), roundi(25.0 * unit), unit)
	else:
		HordeMarket.lock_icon(canvas, Vector2(row_rect.end.x - 42.0 * scale.x,
			title_point.y - 10.0 * unit), unit, NEXT)
	var route := track(row_rect, total, scale)
	var width := route.size.x / float(total)
	var y := route.position.y + 33.0 * scale.y
	for level in range(total - 1):
		var a := Vector2(route.position.x + (level + 0.5) * width, y)
		var b := a + Vector2(width, 0)
		var lit := bool(entry.steps[level + 1].done)
		canvas.draw_line(a, b, Color("1a111e"), 7.0 * unit, true)
		canvas.draw_line(a - Vector2(0, unit), b - Vector2(0, unit),
			DONE.darkened(0.47) if lit else Color("795c70"), 2.1 * unit, true)
	for level in total:
		var point := Vector2(route.position.x + (level + 0.5) * width, y)
		if g.pressed_button == "market_step_%d_%d" % [index, level]:
			point.y += 2.0
		paint_seal(g, entry.steps[level], point, width, level, not requirement(entry, level).is_empty(),
			level == int(entry.next), focused and level == level_index(entry), unit)

func paint_seal(g, step: Dictionary, point: Vector2, width: float, index: int,
		locked: bool, next: bool, selected: bool, unit: float) -> void:
	var canvas: Node2D = g.paint_target
	var crest_size := Vector2(minf(width * 0.76, 49.0 * unit), 49.0 * unit)
	var crest := Rect2(point - crest_size * 0.5, crest_size)
	var done := bool(step.done)
	var ready := next and not locked
	var edge := DONE.darkened(0.20) if done else NEXT if ready else Color("806485")
	var fill := Color("26443a") if done else Color("583529") if ready else STONE
	var ink := DONE if done else NEXT if ready else LATER
	if ready or selected:
		var glow := 0.26 + 0.08 * sin(float(g.ui_time) * 3.3) if selected else 0.20
		canvas.draw_colored_polygon(g.home_menu.shape(crest.grow((5.0 if selected else 3.3) * unit),
			13.0 * unit), Color(NEXT if selected or ready else ink, glow))
	canvas.draw_colored_polygon(g.home_menu.shape(crest, 11.0 * unit), NEXT if selected else edge)
	canvas.draw_colored_polygon(g.home_menu.shape(crest.grow(-2.5 * unit), 8.5 * unit), fill)
	var font_size := roundi((25.0 if index < 5 else 20.0) * unit)
	g.home_menu.label(g, rank_label(index), point + Vector2(0, 8.0) * unit,
		font_size, ink, true, crest_size.x - 8.0 * unit)
	var badge := point + Vector2(crest.size.x * 0.40, -crest.size.y * 0.40)
	if done:
		canvas.draw_circle(badge, 9.0 * unit, Color("254b41"), true, -1, true)
		canvas.draw_polyline(PackedVector2Array([badge + Vector2(-4, 0) * unit, badge + Vector2(-1, 3) * unit,
			badge + Vector2(4, -4) * unit]), DONE, 2.0 * unit, true)
	elif locked:
		HordeMarket.lock_icon(canvas, badge, 0.66 * unit, LATER)
	g.home_menu.label(g, str(step.effect), point + Vector2(0, 45.0 * unit), roundi(19.0 * unit),
		ink, true, width - 4.0 * unit, false, 1)
