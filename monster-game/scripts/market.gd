class_name HordeMarket
extends RefCounted

const Progression = preload("res://scripts/market_progression.gd")
const ObjectsView = preload("res://scripts/market_objects.gd")
const Ambience = preload("res://scripts/market_ambience.gd")
const AccessoriesView = preload("res://scripts/market_accessories.gd")
const RewardsView = preload("res://scripts/market_rewards.gd")
const AviaryView = preload("res://scripts/market_aviary.gd")
const Economy = preload("res://scripts/campaign_economy.gd")
const Campaign = preload("res://scripts/story_campaign.gd")
const Distritos = preload("res://scripts/cidade_livre.gd")
const CITY_STREETS := [
	["rua", "A Rua Sem Luz", "Incluída na Cidade. Também aparece na rotação do modo livre.", "Na rota"],
	["beco", "Beco das Oficinas", "Oficinas e fundições. Incluído na rota da Cidade.", "Na rota"],
	["avenida", "Avenida Travada", "Atravesse o trânsito aos pés da torre. Incluída na rota da Cidade.", "Na rota"],
]
var discovery_open := false
const SHEET = preload("res://assets/art/market-art-v82.png")
const TITLES := ["OBJETOS", "MELHORIAS", "ACESSÓRIOS", "RECOMPENSAS", "AVES MALDITAS"]
const FILTERS := ["ZUMBIS", "ESQUELETOS", "CENÁRIOS"]
const SLOT_LABELS := {
	"head": "Chapéu",
	"neck": "Acessório de pescoço",
	"body": "Visual de corpo",
	"face": "Acessório de rosto",
}
const FAINT := Color("b9aac6")

var category := 0
var scroll := 0.0
var max_scroll := 0.0
var accessory_filter := 0
var sprites: Dictionary = {}
var thumbnails: Dictionary = {}
var cached_entries: Array[Dictionary] = []
var cache_key := -1
var progression := Progression.new()
var objects_view := ObjectsView.new()
var accessories_view := AccessoriesView.new()
var rewards_view := RewardsView.new()
var aviary_view := AviaryView.new()
var ambience := Ambience.new()
static var lock_texture: ImageTexture

func _init() -> void:
	var regions := {
		"magnet": Rect2(390, 606, 378, 364), "potion": Rect2(768, 598, 384, 378),
		"church": Rect2(1152, 590, 384, 390),
	}
	for key in regions:
		var texture := AtlasTexture.new()
		texture.atlas = SHEET
		texture.region = regions[key]
		texture.filter_clip = true
		sprites[key] = texture

func open(tab: int = 0) -> void:
	category = clampi(tab, 0, TITLES.size() - 1)
	scroll = 0.0
	max_scroll = 0.0
	if category == 0:
		objects_view.reset()
	elif category == 1:
		progression.reset()
	elif category == 2:
		accessories_view.reset()

func sync_backdrop(g) -> void:
	var scene := 1 if category == 4 else category
	var place: Dictionary = {}
	if g.screen == "market" and category == 2:
		if accessory_filter == 2:
			place = accessories_view.selected(items(g.data))
		else:
			scene = 1
	ambience.sync(g, scene)
	var showing_rewards: bool = g.screen == "market" and category == 3
	rewards_view.sync_open(g.ui_time, showing_rewards)
	if showing_rewards:
		var available := HordeMeta.daily_available(g.data, int(Time.get_unix_time_from_system()))
		ambience.treasure(rewards_view.light(g.ui_time, available))
	accessories_view.sync_window(g.full_rect(), place)

func select_object(data: Dictionary, key: String, time: float) -> void:
	if category == 0:
		objects_view.select(items(data), key, time)

func select_upgrade(data: Dictionary, action: String, time: float) -> void:
	if category != 1:
		return
	var parts := action.trim_prefix("market_step_").split("_")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		progression.select(items(data), int(parts[0]), int(parts[1]), time)

func select_accessory(data: Dictionary, key: String, time: float) -> void:
	if category == 2:
		accessories_view.select(items(data), key, time)

func filter_by(index: int) -> void:
	if category == 0:
		if not objects_view.filter_by(index):
			return
	elif category == 1:
		if not progression.filter_by(index):
			return
	elif category == 2:
		if index < 0 or index >= FILTERS.size() or index == accessory_filter:
			return
		accessories_view.reset()
		accessory_filter = index
	else:
		return
	scroll = 0.0
	max_scroll = 0.0

func focus_upgrade(g, kind: int) -> void:
	filter_by(Progression.group_for(kind))
	var entries := items(g.data)
	var index := entries.find_custom(func(entry: Dictionary) -> bool: return int(entry.kind) == kind)
	if index < 0:
		return
	progression.select(entries, index, -1, g.ui_time)
	var d := layout(g.full_rect())
	sync_scroll(entries.size(), d)
	scroll = clampf(index * (d.row_height + d.gap), 0.0, max_scroll)

func layout(view: Rect2) -> Dictionary:
	if category == 0:
		return objects_view.layout(view)
	if category == 1:
		return progression.layout(view, objects_view)
	if category == 2:
		return accessories_view.layout(view, objects_view)
	if category == 4:
		return objects_view.layout(view)
	return rewards_view.layout(view)


func items(data: Dictionary) -> Array[Dictionary]:
	var now := int(Time.get_unix_time_from_system())
	var wait_minutes := maxi(0, ceili((int(data.daily_claim_at) + 86400 - now) / 60.0)) if category == 3 else 0
	var signature := hash([category, accessory_filter, objects_view.filter_index, progression.group,
		data.stock, data.prepared_items, data.cosmetics,
		data.active_cosmetics, data.levels, data.owned, data.power_owned, data.power_levels,
		data.areas, data.cemetery_scenarios, data.get("industrial_scenarios", []), data.story.get("industrial_done",0), data.get("city_scenarios", []), data.story.get("city_cleared", 0), wait_minutes, data.graves.size(), int(data.altar_souls),
		data.story.cleared, data.story.chapter_pass, data.player_level, data.get("bird_access", false)])
	if signature == cache_key:
		return cached_entries
	cache_key = signature
	var result: Array[Dictionary] = []
	match category:
		0:
			var starters: Array[Dictionary] = []
			for item in HordeMeta.OBJECTS:
				var opening_power: bool = item.id.begins_with("power_")
				if not objects_view.accepts(opening_power):
					continue
				var stock := int(data.stock.get(item.id, 0))
				var prepared: bool = item.id in data.prepared_items
				var state := "Estoque %d" % stock
				if prepared:
					state += "  ·  Na próxima corrida"
				var entry := {
					"key": item.id, "name": item.name, "description": item.description,
					"status": state, "ready": prepared, "price": item.price, "full": stock >= 9999,
					"requires": Economy.object_requirement(data, item.id),
					"button": "Estoque cheio" if stock >= 9999 else "Comprar",
					"action": "object_buy_" + item.id, "illustration": "object", "index": item.icon,
				}
				if opening_power:
					starters.append(entry)
				else:
					result.append(entry)
			result.append_array(starters)
		1:
			result = progression.rows(data)
		2:
			result = accessories(data)
		3:
			var available := HordeMeta.daily_available(data, now)
			var hours := floori(wait_minutes / 60.0)
			var minutes := wait_minutes % 60
			var wait := "Volte em %d min" % minutes
			if hours > 0:
				wait = "Volte em %d h" % hours
				if minutes > 0:
					wait += " %d min" % minutes
			result.append({
				"key": "daily", "name": "Presente da Madrugada", "description": "Ganhe 5 diamantes a cada 24 horas.",
				"status": "+5 diamantes disponíveis" if available else wait, "ready": available, "price": 0,
				"full": not available, "button": "Resgatar" if available else "Resgatado", "action": "daily_eyes",
				"illustration": "eye", "index": 0,
			})
			var count: int = data.graves.size()
			var progress_text := "%d / %d almas para o próximo par" % [int(data.altar_souls), HordeMeta.ALTAR_TARGET]
			var ready_text := "1 par à espera" if count == 1 else "%d pares à espera" % count
			result.append({
				"key": "graves", "name": "Prêmios do Cemitério",
				"description": "Limpe as lápides para descobrir os prêmios ou venda o par fechado por 180 moedas.",
				"status": progress_text, "pairs": ready_text,
				"progress": float(data.altar_souls) / HordeMeta.ALTAR_TARGET, "ready": count > 0, "price": 0,
				"full": false, "button": "Ver lápides", "action": "graves_open", "illustration": "grave", "index": 0,
			})
		4:
			result.append(aviary_view.offer(data))
	cached_entries = result
	return result

func accessories(data: Dictionary) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if accessory_filter == 2:
		var streets := city_streets(data)
		var city_open := int(data.story.cleared) >= Campaign.CITY_CHAPTER
		if city_open:
			entries.append_array(streets)
		for index in HordeMeta.CemeteryCourse.SECTORS.size():
			var sector: Dictionary = HordeMeta.CemeteryCourse.SECTORS[index]
			var on_route: bool = index == 0 or index in data.cemetery_scenarios
			entries.append({
				"key": "cemetery%d" % index, "name": sector.name, "description": sector.description,
				"status": "", "ready": on_route, "price": sector.price,
				"requires": Economy.sector(data, index),
				"full": on_route, "button": "Na rota" if on_route else "Liberar",
				"action": "cemetery_area_%d" % index, "illustration": "cemetery_sector", "index": index,
			})
		for i in range(1, MonsterCatalog.AREAS.size()):
			var area: Dictionary = MonsterCatalog.AREAS[i]
			var on_route: bool = i in data.areas
			var city := i == MonsterCatalog.CITY_AREA
			entries.append({
				"key": "area%d" % i, "name": area.name, "description": area.description,
				"status": "", "ready": on_route, "price": area.price, "requires": Economy.area(data, i),
				"full": on_route, "button": "Ver no mapa" if city else "Liberar",
				"action": "city_offer" if city else "area_%d" % i, "illustration": "area", "index": i,
			})
			if i == 2:
				const F = Campaign.Fabrica
				for id in F.NOMES.size():
					var liberado: bool = id in data.get("industrial_scenarios",[])
					entries.append({"key":"industrial_%d"%id, "name":F.NOMES[id], "description":F.DESCRICOES[id],
						"status":"Na rota" if liberado else "", "ready":liberado, "price":F.PRECO[id],
						"requires":F.requisito(data,id), "full":liberado, "button":"Liberar",
						"action":"industrial_area_%d"%id, "illustration":"city_district", "index":id,
						"art":"industria/trecho%d"%id})
			if city and not city_open:
				entries.append_array(streets)
		return entries
	for item in HordeMeta.COSMETICS:
		if int(item.kind) != accessory_filter:
			continue
		var owned: bool = item.id in data.cosmetics
		var active: bool = item.id in data.active_cosmetics
		var slot: String = SLOT_LABELS.get(item.slot, "Acessório")
		entries.append({
			"key": item.id, "name": item.name, "description": slot,
			"status": "Equipado" if active else "Na coleção" if owned else "",
			"ready": active, "price": 0 if owned else item.price, "currency": item.currency,
			"requires": Economy.cosmetic(data, item),
			"full": false, "button": "Tirar" if active else "Equipar" if owned else "Comprar",
			"action": "cosmetic_" + item.id, "illustration": "cosmetic", "index": item.icon,
		})
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var band_a := int(not str(a.requires).is_empty()) * 2 + int(a.currency == "eyes")
		var band_b := int(not str(b.requires).is_empty()) * 2 + int(b.currency == "eyes")
		return band_a < band_b if band_a != band_b else int(a.price) < int(b.price))
	return entries

func city_streets(data: Dictionary) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var requires := city_route_requirement(data)
	var for_sale := Campaign.city_needs_purchase(data)
	for i in CITY_STREETS.size():
		var street: Array = CITY_STREETS[i]
		entries.append({
			"key": "city_" + str(street[0]), "name": street[1], "description": street[2],
			"status": "No mapa" if for_sale else street[3], "ready": requires.is_empty() and not for_sale, "price": 0,
			"requires": requires, "full": false, "button": "Ver no mapa" if for_sale else "Abrir rota",
			"action": "city_market_route", "illustration": "city_district", "index": i,
			"art": "historia/mercado-da-cidade/" + str(street[0]),
		})
	for i in range(Distritos.ACESSO, Distritos.BAIRROS.size()):
		var ficha: Array = Distritos.BAIRROS[i]
		var na_rota: bool = i in data.get("city_scenarios", [])
		entries.append({
			"key": "city_" + str(ficha[0]), "name": ficha[1], "description": ficha[4],
			"status": "Na rota" if na_rota else "", "ready": na_rota, "price": ficha[3],
			"requires": Distritos.requisito(data,i), "full": na_rota, "button":"Liberar",
			"action":"city_area_%d" % i, "illustration":"city_district", "index": i,
			"art": "livre/" + str(ficha[0]),
		})
	return entries

static func city_route_requirement(data: Dictionary) -> String:
	return "Conclua o Cemitério na História" if int(data.story.cleared) < Campaign.CITY_CHAPTER else ""

func sync_scroll(count: int, d: Dictionary) -> void:
	if category >= 3:
		max_scroll = 0.0
		scroll = 0.0
		return
	var rows := ceili(count / float(d.get("columns", 1)))
	max_scroll = maxf(0.0, rows * (d.row_height + d.gap) - d.gap - d.grid.size.y)
	scroll = clampf(scroll, 0.0, max_scroll)

func row_rect(index: int, d: Dictionary) -> Rect2:
	var grid: Rect2 = d.grid
	var columns := int(d.get("columns", 1))
	var spacing := float(d.get("column_gap", 0.0))
	var width := (grid.size.x - (columns - 1) * spacing) / columns
	var offset := Vector2((index % columns) * (width + spacing),
		floori(index / float(columns)) * (d.row_height + d.gap) - scroll)
	return Rect2(grid.position + offset, Vector2(width, d.row_height))

func scroll_by(delta: float) -> void:
	scroll = clampf(scroll + delta, 0.0, max_scroll)

func action_at(g, point: Vector2) -> String:
	for i in range(g.buttons.size() - 1, -1, -1):
		if g.buttons[i].rect.has_point(point):
			return str(g.buttons[i].action)
	return ""

func purchase_item(data: Dictionary, action: String) -> Dictionary:
	for item in items(data):
		if category == 1:
			var next := int(item.next)
			if next >= 0 and str(item.steps[next].action) == action and str(item.steps[next].requires).is_empty():
				return progression.candidate(item, next)
		elif str(item.action) == action and not bool(item.full) and str(item.get("requires", "")).is_empty():
			return item
	return {}

static func lock_icon(canvas: Node2D, at: Vector2, u: float, ink: Color) -> void:
	if lock_texture == null:
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/mercado/cadeado.webp")) != OK:
			return
		lock_texture = ImageTexture.create_from_image(image)
	var size := lock_texture.get_size() * (30.0 * u / lock_texture.get_height())
	var tint := Color.WHITE.lerp(ink, 0.35)
	canvas.draw_texture_rect(lock_texture, Rect2(at - size * 0.5, size), false, tint)

func discovery_action(g, action: String) -> bool:
	if g.screen != "market" or not discovery_open:
		return false
	if action not in ["market_discovery_skin", "market_discovery_routes", "market_discovery_close", "back"]:
		return true
	g.data.story.market_intro = false
	if not g.save_game():
		g.data.story.market_intro = true
		g.show_toast("Não foi possível salvar. Tente novamente.")
		return true
	discovery_open = false
	g.sound.play("ui_confirm", -14)
	if action == "market_discovery_skin":
		open(1)
		focus_upgrade(g, 1)
	elif action == "market_discovery_routes":
		open(2)
		filter_by(2)
		select_accessory(g.data, "cemetery1", g.ui_time)
	return true

func discovery_buttons(center: Vector2) -> Array[Dictionary]:
	return [
		{"rect": Rect2(center + Vector2(-311, 83), Vector2(290, 52)), "action": "market_discovery_skin",
			"label": "VER ESQUELETO", "fill": Color("4c7164"), "size": 20},
		{"rect": Rect2(center + Vector2(21, 83), Vector2(290, 52)), "action": "market_discovery_routes",
			"label": "VER CENÁRIOS", "fill": Color("4c7164"), "size": 20},
		{"rect": Rect2(center + Vector2(-104, 148), Vector2(208, 38)), "action": "market_discovery_close",
			"label": "EXPLORAR DEPOIS", "fill": Color("503656"), "size": 16},
	]

func register_discovery(g) -> void:
	g.buttons.clear()
	for control in discovery_buttons(g.full_rect().get_center()):
		g.home_menu.register(g, control.rect, control.action)

func paint_discovery(g) -> void:
	if g.screen != "market" or not discovery_open:
		return
	var view: Rect2 = g.full_rect()
	var center := view.get_center()
	var canvas: Node2D = g.paint_target
	canvas.draw_rect(view, Color(0.048, 0.023, 0.077, 0.82))
	var box := Rect2(center - Vector2(366, 204), Vector2(732, 408))
	objects_view.load_art()
	canvas.draw_style_box(objects_view.plaques.gaveta, box)
	g.home_menu.corners(g, box)
	g.home_menu.label(g, "CAPÍTULO 1 CONCLUÍDO", center + Vector2(0, -152), 22, g.MINT)
	g.home_menu.label(g, "NOVIDADES NO MERCADO", center + Vector2(0, -105), 40, g.GOLD)
	g.pages.lines(g, "Cenários e personagens novos disponíveis no Mercado.",
		Rect2(center + Vector2(-294, -87), Vector2(588, 49)), 21, g.CREAM, true, 2)
	for i in 2:
		var x := center.x - 166 + i * 332
		var art_center := Vector2(x, center.y + 29)
		var token := {"illustration": "monster", "kind": 1} if i == 0 else {"illustration": "cemetery_sector", "index": 1}
		illustration(g, token, art_center, 86)
	for control in discovery_buttons(center):
		var rect: Rect2 = pressed(g, control.rect, control.action)
		var fill: Color = control.fill
		g.home_menu.slab(g, rect, fill, fill.lightened(0.42), 10, 3)
		g.home_menu.label(g, control.label, rect.get_center() + Vector2(0, control.size * 0.35),
			control.size, g.CREAM, true, rect.size.x - 16)

func register_visible(g, rect: Rect2, clip: Rect2, action: String) -> void:
	var visible := rect.intersection(clip)
	if visible.size.y >= minf(36.0, rect.size.y) and visible.size.x >= minf(35.0, rect.size.x):
		g.home_menu.register(g, visible, action)

func paint(g) -> void:
	var d := layout(g.full_rect())
	var entries := items(g.data)
	sync_scroll(entries.size(), d)
	if category == 0:
		objects_view.paint(g, d, entries, TITLES)
		return
	if category == 1:
		objects_view.load_art()
		g.home_menu.label(g, TITLES[1], d.heading, roundi(57.0 * d.unit),
			objects_view.IVORY, false, 420.0 * d.scale.x, false, 4)
		objects_view.paint_tabs(g, d, TITLES, 1)
		objects_view.paint_wallet(g, d.wallet, d.unit)
		objects_view.paint_filters(g, d.filters, Progression.FILTERS, progression.group, d.unit)
		objects_view.paint_scroll(g, d)
		progression.paint_showcase(g, d, entries[progression.selected_row], objects_view)
		progression.register(g, entries, d)
		return
	if category == 2:
		objects_view.load_art()
		g.home_menu.label(g, TITLES[2], d.heading, roundi(57.0 * d.unit),
			objects_view.IVORY, false, 450.0 * d.scale.x, false, 4)
		objects_view.paint_tabs(g, d, TITLES, 2)
		objects_view.paint_wallet(g, d.wallet, d.unit)
		objects_view.paint_scroll(g, d)
		objects_view.paint_filters(g, d.filters, FILTERS, accessory_filter, d.unit)
		accessories_view.paint_showcase(g, d, accessories_view.selected(entries), objects_view)
		accessories_view.register(g, entries, d)
		return
	if category == 4:
		aviary_view.paint(g, objects_view, d, entries[0], TITLES)
		return
	rewards_view.paint(g, objects_view, d, entries[0], entries[1], TITLES)

func paint_rows(g) -> void:
	if category >= 3:
		return
	var d := layout(g.full_rect())
	var entries := items(g.data)
	sync_scroll(entries.size(), d)
	objects_view.load_art()
	var focus := str(accessories_view.selected(entries).key) if category == 2 else ""
	for i in entries.size():
		var rect := row_rect(i, d)
		if not rect.intersects(d.grid):
			continue
		var item := entries[i]
		if category == 0:
			objects_view.paint_row(g, d, item, rect)
			continue
		if category == 1:
			progression.paint_row(g, d, item, i, rect, objects_view)
			continue
		if category == 2:
			accessories_view.paint_card(g, d, item, rect, str(item.key) == focus, objects_view)


func pressed(g, rect: Rect2, action: String) -> Rect2:
	if g.pressed_button == action:
		rect.position.y += 2.0
	return rect

func status_stamp(g, rect: Rect2, value: String, tint: Color) -> void:
	g.panel(rect.grow(-2.0), Color("21182d"), Color(tint, 0.36), 9, 1, false)
	g.home_menu.label(g, value, rect.get_center() + Vector2(0, 6.0), 16, tint, true, rect.size.x - 18.0)

static func amount(number: int) -> String:
	var digits := str(number)
	var result := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			result += "."
		result += digits[i]
	return result

func wrapped(g, value: String, point: Vector2, width: float, size: int, lines: int = 2) -> void:
	var font: Font = g.home_menu.label_font
	var line := ""
	var row := 0
	for word in value.split(" "):
		var candidate := line + " " + word if not line.is_empty() else word
		if font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and not line.is_empty():
			g.home_menu.label(g, line, point + Vector2(0, row * (size + 3)), size, FAINT, false, width, false, 1)
			row += 1
			if row >= lines:
				return
			line = word
		else:
			line = candidate
	if not line.is_empty():
		g.home_menu.label(g, line, point + Vector2(0, row * (size + 3)), size, FAINT, false, width, false, 1)

func illustration(g, item: Dictionary, point: Vector2, height: float) -> void:
	match item.illustration:
		"object": objects_view.paint_icon(g, item, point, Vector2(1.30, 1.0) * height)
		"eye": g.hub.eye(g, point, height * 0.78)
		"grave": g.scenery.sprite(g.paint_target, g.hub.grave_texture, point, height)
		"aviary": g.birds_ui.art.draw(g.paint_target, "crate_0", Rect2(point - Vector2(0.65, 0.5) * height, Vector2(1.3, 1.0) * height))
		"monster":
			g.actor.paint(g.paint_target, item.kind, point + Vector2(0, height * 0.48), height, g.ui_time * 0.7,
				"idle", g.ui_time, 0, Color.WHITE, false, 1, false)
		"power":
			var kind := int(item.kind)
			if kind == MonsterCatalog.AWAKENING_POWER:
				g.awakening_view.icon(g, point, height)
			elif kind == MonsterCatalog.SCRAP_JACKPOT_POWER:
				g.scrap_view.gear(g, point, height * 0.44, sin(float(g.ui_time) * 2.2) * 0.10)
			elif kind == MonsterCatalog.BONE_SPRING_POWER:
				g.bone_view.icon(g, point, height)
			elif kind == MonsterCatalog.PATCHWORK_TITAN_POWER:
				g.titan_view.icon(g, point, height)
			elif kind == MonsterCatalog.GRAVEWING_POWER:
				g.gravewing_view.icon(g, point, height)
			elif kind == MonsterCatalog.WEBBOUND_POWER:
				g.webbound_view.icon(g.paint_target, point, height * 0.40, float(g.ui_time), 1.0)
			elif kind == MonsterCatalog.UNDERBITE_POWER:
				g.underbite_view.icon(g.paint_target, point, height * 0.40)
			elif kind == MonsterCatalog.GRAVE_GRINDER_POWER:
				g.grinder_view.icon(g.paint_target, point, height * 0.40, g.ui_time)
			elif kind == MonsterCatalog.HORDE_UNLEASHED_POWER:
				g.unleashed_view.icon(g, point, height * 0.43)
			elif kind >= 5:
				g.adventure_art.power(g.paint_target, kind, point, height, g.ui_time)
			else:
				g.actor.paint(g.paint_target, kind, point + Vector2(0, height * 0.48), height, g.ui_time * 0.7,
					"fly" if kind == 3 else "idle", g.ui_time, 0, Color.WHITE, false, 1, false)
		"area", "cemetery_sector", "city_district":
			var size := Vector2(height * 1.16, height * 0.68)
			var stamp := Rect2(point - size * 0.5, size)
			accessories_view.paint_region(g, g.paint_target, stamp, item)

func preview(g, item: Dictionary, point: Vector2, height: float) -> void:
	var key := str(item.key)
	if not thumbnails.has(key):
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/v169/" + key + ".webp")) == OK:
			thumbnails[key] = ImageTexture.create_from_image(image)
		else:
			thumbnails[key] = null
	var texture: Texture2D = thumbnails[key]
	if texture != null:
		var size := texture.get_size() * minf(height / texture.get_height(), height * 1.30 / texture.get_width())
		g.paint_target.draw_texture_rect(texture, Rect2(point - size * 0.5, size), false)
	else:
		g.hub.hat(g.paint_target, point, height * 0.86, key)
