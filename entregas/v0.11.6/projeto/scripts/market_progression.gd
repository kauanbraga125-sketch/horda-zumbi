extends RefCounted

const FIRST_ROWS := [0, 3, 2, 1]
const Economy = preload("res://scripts/campaign_economy.gd")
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
}
const DONE := Color("9de3c6")
const NEXT := Color("ffc671")
const LATER := Color("a79ab7")
const STONE := Color("302136")
const INK := Color("211224")

var selected_row := 0
var selected_level := -1
var selected_at := -1.0

func reset() -> void:
	selected_row = 0
	selected_level = -1
	selected_at = -1.0

func rows(data: Dictionary) -> Array[Dictionary]:
	var order := FIRST_ROWS.duplicate()
	var by_kind := {
		0: row("Zumbi", 0, MonsterCatalog.MONSTERS[0].description, true, 0, "", ""),
		1: row("Esqueleto", 1, "Civis capturados têm 30% de chance de virar esqueleto.",
			1 in data.owned, int(MonsterCatalog.SKIN_PRICES[1]), "skin_1", Economy.skeleton(data)),
	}
	for power in MonsterCatalog.POWERS:
		var kind := int(power.kind)
		by_kind[kind] = row(power.name.capitalize(), kind, power.description, kind in data.power_owned,
			int(power.price), "power_buy_%d" % kind, Economy.power(data, kind))
		if kind not in order:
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
		for step in entry.steps:
			entry.level += int(step.done)
		result.append(entry)
	return result

func row(title: String, kind: int, description: String, owned: bool, price: int, action: String, requires: String) -> Dictionary:
	var base := {
		"name": title, "description": description, "price": price, "action": action, "done": owned, "requires": requires,
		"effect": "Início" if kind == 0 else "Liberado" if kind == 1 and owned else "Base" if owned else "Liberar",
	}
	return {
		"key": "trilha_%d" % kind, "name": title, "kind": kind, "index": kind, "level": 0,
		"illustration": "monster" if kind <= 1 else "power", "steps": [base], "next": -1,
	}

func append_steps(data: Dictionary, entry: Dictionary, item: Dictionary, level: int, action: String) -> void:
	var owned := bool(entry.steps[0].done)
	for n in int(item.max):
		var title := str(item.name).capitalize()
		var done := owned and level > n
		entry.steps.append({
			"name": title, "description": item.description, "effect": EFFECTS.get(item.id, title),
			"price": MonsterCatalog.upgrade_cost(item, n), "action": action, "done": done,
			"requires": "" if done else Economy.upgrade(data, item, n),
		})

func candidate(entry: Dictionary, index: int) -> Dictionary:
	var step: Dictionary = entry.steps[index]
	var requirement := str(step.requires)
	var available := index == int(entry.next) and requirement.is_empty()
	var heading := "%s · NÍVEL %d" % [entry.name, index + 1]
	var status := ""
	if bool(step.done):
		status = "BENEFÍCIO ATIVO"
	elif not requirement.is_empty():
		status = requirement
	elif not available:
		status = "CONCLUA O NÍVEL %d PARA AVANÇAR" % (int(entry.next) + 1)
	return {
		"key": "%s_%d" % [entry.key, index], "name": step.name, "description": step.description,
		"heading": heading, "status": status, "preview_only": not available, "price": step.price,
		"action": step.action, "full": not available, "illustration": entry.illustration,
		"index": entry.index, "kind": entry.kind, "currency": "coins",
	}

func layout(view: Rect2, surfaces) -> Dictionary:
	var d: Dictionary = surfaces.layout(view)
	var scale: Vector2 = d.scale
	d.heading = view.position + Vector2(452.0, 156.0) * scale
	d.grid = surfaces.place(view, scale, Rect2(398, 219, 805, 516))
	d.row_height = 164.0 * scale.y
	d.gap = 12.0 * scale.y
	d.rail = surfaces.place(view, scale, Rect2(1212, 232, 8, 488))
	d.stage = surfaces.place(view, scale, Rect2(1334, 224, 264, 226))
	d.stage_header = surfaces.place(view, scale, Rect2(1343, 176, 249, 49))
	d.item_title = surfaces.place(view, scale, Rect2(1290, 541, 356, 44))
	d.description = surfaces.place(view, scale, Rect2(1292, 587, 352, 48))
	d.buy = surfaces.place(view, scale, Rect2(1295, 641, 346, 105))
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
	var gated := not str(step.requires).is_empty()
	var header := "REQUISITO DA TRILHA" if gated else "PRÓXIMA MELHORIA" if available else "BENEFÍCIO DA TRILHA"
	canvas.draw_style_box(surfaces.plaques.gaveta, d.stage_header)
	surfaces.text_block(g, header, d.stage_header.grow(-8.0 * unit), roundi(22.0 * unit),
		1, surfaces.IVORY, true)
	paint_stage(g, d.stage, entry, unit, surfaces)
	surfaces.text_block(g, str(choice.heading).to_upper(), d.item_title, roundi(34.0 * unit),
		1, surfaces.IVORY, true)
	var benefit := str(step.description)
	if step.effect == "+1 zumbi":
		benefit = "+1 zumbi no início da corrida."
	surfaces.text_block(g, benefit, d.description, roundi(23.0 * unit), 3, surfaces.LILAC, true)

	var button: Rect2 = d.buy
	if available:
		surfaces.paint_tall_action(g, button, "LIBERAR" if index == 0 else "MELHORAR",
			str(choice.action), int(choice.price), unit)
		return
	var status := "TRILHA COMPLETA" if int(entry.next) < 0 and index == entry.steps.size() - 1 else str(choice.status)
	canvas.draw_style_box(surfaces.plaques.gaveta, button)
	if gated:
		HordeMarket.lock_icon(canvas, Vector2(button.get_center().x, button.position.y + 23.0 * unit), unit, NEXT)
		button.position.y += 25 * unit
		button.size.y -= 25 * unit
	surfaces.text_block(g, status, button.grow(-12.0 * unit), roundi(23.0 * unit), 3,
		DONE if bool(step.done) else LATER, true)

func paint_stage(g, stage: Rect2, entry: Dictionary, unit: float, surfaces) -> void:
	var t := float(g.ui_time)
	var kind := int(entry.kind)
	var center := stage.get_center()
	var foot := Vector2(center.x, stage.end.y - 1.0 * unit)
	var entering := 1.0 - smoothstep(0.0, 0.35, t - selected_at)
	var x_shift := entering * 14.0 * unit
	surfaces.paint_motes(g, foot, t, unit)
	if kind <= 2:
		g.paint_target.draw_set_transform(foot + Vector2(0, -1.0 * unit), 0.0, Vector2(1.0, 0.20))
		g.paint_target.draw_circle(Vector2.ZERO, 57.0 * unit, Color(INK, 0.30), true, -1.0, true)
		g.paint_target.draw_set_transform(Vector2.ZERO)
		g.actor.paint(g.paint_target, kind, foot + Vector2(x_shift, 0), stage.size.y * 0.93,
			t * 0.7, "idle", t, 0.0, Color.WHITE, false, 1.0, false)
		return
	var bob := sin(t * 2.8) * 6.0 * unit
	var height := minf(stage.size.y * 0.81, stage.size.x * 0.66)
	g.market.illustration(g, entry, center + Vector2(x_shift, bob + 16.0 * unit), height)

func track(rect: Rect2, count: int, scale: Vector2) -> Rect2:
	var x := rect.position.x + 145.0 * scale.x
	var width := minf(rect.end.x - x - 18.0 * scale.x, float(count) * 93.0 * scale.x)
	return Rect2(Vector2(x, rect.position.y + 55.0 * scale.y), Vector2(width, 94.0 * scale.y))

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
	var portrait := Rect2(row_rect.position + Vector2(17, 17) * scale, Vector2(112, 130) * scale)
	var border := Color("ae7346") if focused else Color("6c4769")
	g.home_menu.slab(g, portrait, INK, border, 13.0 * unit, 2.0 * unit)
	var art_height := 88.0 if int(entry.kind) == 3 else 105.0
	g.market.illustration(g, entry, portrait.get_center(), art_height * unit)
	var total: int = entry.steps.size()
	var current := int(entry.level)
	var title_point := row_rect.position + Vector2(159, 46) * scale
	g.home_menu.label(g, str(entry.name).to_upper(), title_point, roundi(34.0 * unit),
		surfaces.IVORY, false, row_rect.end.x - title_point.x - 113.0 * scale.x)
	g.home_menu.label(g, "%d/%d" % [current, total],
		Vector2(row_rect.end.x - 55.0 * scale.x, title_point.y), roundi(29.0 * unit),
		DONE if current > 0 else LATER, true, 76.0 * scale.x)
	var route := track(row_rect, total, scale)
	var w := route.size.x / float(total)
	var y := route.position.y + 35.0 * scale.y
	for i in range(total - 1):
		var a := Vector2(route.position.x + (i + 0.5) * w, y)
		var b := a + Vector2(w, 0)
		var lit := bool(entry.steps[i + 1].done)
		canvas.draw_line(a, b, Color("1a111e"), 7.0 * unit, true)
		canvas.draw_line(a - Vector2(0, 1.0) * unit, b - Vector2(0, 1.0) * unit,
			DONE.darkened(0.47) if lit else Color("795c70"), 2.1 * unit, true)
	for level in total:
		var selected := focused and level == level_index(entry)
		var point := Vector2(route.position.x + (level + 0.5) * w, y)
		if g.pressed_button == "market_step_%d_%d" % [index, level]:
			point.y += 2.0
		paint_seal(g, entry.steps[level], point, w, level,
			level == int(entry.next), selected, unit)

func paint_seal(g, step: Dictionary, point: Vector2, width: float, index: int,
		next: bool, selected: bool, unit: float) -> void:
	var canvas: Node2D = g.paint_target
	var crest_size := Vector2(minf(width * 0.76, 49.0 * unit), 49.0 * unit)
	var crest := Rect2(point - crest_size * 0.5, crest_size)
	var done := bool(step.done)
	var locked := not str(step.requires).is_empty()
	next = next and not locked
	var edge := DONE.darkened(0.20) if done else NEXT if next else Color("806485")
	var fill := Color("26443a") if done else Color("583529") if next else STONE
	var ink := DONE if done else NEXT if next else LATER
	if next or selected:
		var glow := (0.15 + 0.075 * sin(float(g.ui_time) * 3.3 + index)) if next else 0.28
		canvas.draw_colored_polygon(g.home_menu.shape(crest.grow((5.0 if selected else 3.3) * unit),
			13.0 * unit), Color(NEXT if next else DONE if done else LATER, glow))
	canvas.draw_colored_polygon(g.home_menu.shape(crest, 11.0 * unit), edge)
	canvas.draw_colored_polygon(g.home_menu.shape(crest.grow(-2.5 * unit), 8.5 * unit), fill)
	var top := point.y - crest.size.y * 0.5 + 4.2 * unit
	canvas.draw_line(Vector2(point.x - 10.0 * unit, top), Vector2(point.x + 10.0 * unit, top),
		Color(edge, 0.58), 1.0 * unit, true)
	if done:
		canvas.draw_polyline(PackedVector2Array([point + Vector2(-9, 0) * unit, point + Vector2(-2, 6) * unit,
			point + Vector2(9, -7) * unit]), DONE, 3.2 * unit, true)
	elif locked:
		HordeMarket.lock_icon(canvas, point, 0.79 * unit, LATER)
	else:
		g.home_menu.label(g, str(index + 1), point + Vector2(0, 8.0 * unit),
			roundi(27.0 * unit), ink, true, crest_size.x - 5.0 * unit)
	g.home_menu.label(g, str(step.effect), point + Vector2(0, 44.0 * unit), roundi(18.0 * unit),
		ink, true, width - 3.5 * unit, false, 1)
