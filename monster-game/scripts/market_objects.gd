extends RefCounted

const ART := "res://assets/art/mercado_objetos/"
const REFERENCE := Vector2(1774.0, 887.0)
const IVORY := Color("fff0cd")
const LILAC := Color("e1cbea")
const MINT := Color("91edcc")
const BIRDS = preload("res://scripts/bird_catalog.gd")
const FIRST_ITEM := "coin_magnet"
const FILTERS := ["TODOS", "AJUDAS", "PODER INICIAL"]
const RELICS := {
	"coin_magnet": "ima", "power_harvester": "colheita",
	"power_spectral": "manto", "coin_bombs": "bombas",
}
const DESCRIPTION := {
	"coin_magnet": "Atrai moedas próximas durante a corrida.",
	"power_harvester": "O caçador alado traz civis para sua horda.",
	"power_spectral": "Protege de dois impactos. Pule os buracos.",
	"coin_bombs": "25% das bombas terrestres viram 12 moedas.",
	"coin_cars": "25% dos veículos virados rendem 25 moedas extras.",
	"double_coins": "Moedas em dobro nesta corrida. Até ×4 com Frenesi.",
	"power_fly": "Comece a corrida como Super Fly.",
	"power_mask": "Comece a corrida como Mascarado.",
}

var selected_key := FIRST_ITEM
var selected_at := -1.0
var filter_index := 0
var plaques: Dictionary = {}
var relics: Dictionary = {}

func reset() -> void:
	filter_index = 0
	selected_key = FIRST_ITEM
	selected_at = -1.0

func filter_by(index: int) -> bool:
	if index < 0 or index >= FILTERS.size() or index == filter_index:
		return false
	filter_index = index
	selected_key = "power_harvester" if index == 2 else FIRST_ITEM
	selected_at = -1.0
	return true

func accepts(opening_power: bool) -> bool:
	return filter_index == 0 or opening_power == (filter_index == 2)

func load_art() -> void:
	if not plaques.is_empty():
		return
	for key in ["gaveta", "selecionada", "compra"]:
		var art := texture(key)
		var style := StyleBoxTexture.new()
		style.texture = art
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			style.set_texture_margin(side, 23)
		plaques[key] = style
	for key in RELICS:
		relics[key] = texture(RELICS[key])

func texture(name: String) -> Texture2D:
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(ART + name + ".webp")) == OK:
		return ImageTexture.create_from_image(image)
	push_error("Arte do Mercado ausente: " + name)
	return null

func selected(entries: Array[Dictionary]) -> Dictionary:
	for item in entries:
		if item.key == selected_key:
			return item
	return entries[0]

func select(entries: Array[Dictionary], key: String, time: float) -> void:
	if selected_key == key:
		return
	for item in entries:
		if item.key == key:
			selected_key = key
			selected_at = time
			return

func layout(view: Rect2) -> Dictionary:
	var scale := view.size / REFERENCE
	var tabs: Array[Rect2] = []
	for i in 5:
		tabs.append(place(view, scale, Rect2(65, 202 + i * 79.0, 281, 74)))
	return {
		"view": view, "scale": scale, "unit": minf(scale.x, scale.y),
		"heading": view.position + Vector2(429, 153) * scale,
		"filters": place(view, scale, Rect2(406, 224, 545, 55)),
		"grid": place(view, scale, Rect2(399, 288, 560, 431)),
		"gap": 10.0 * scale.y, "row_height": 112.0 * scale.y,
		"rail": place(view, scale, Rect2(966, 294, 8, 419)),
		"tabs": tabs, "back": place(view, scale, Rect2(65, 619, 281, 76)),
		"wallet": place(view, scale, Rect2(1343, 54, 379, 77)),
		"stage": place(view, scale, Rect2(1156, 151, 347, 263)),
		"item_title": place(view, scale, Rect2(1044, 527, 542, 51)),
		"description": place(view, scale, Rect2(1061, 579, 508, 43)),
		"stock": place(view, scale, Rect2(1044, 623, 542, 34)),
		"buy": place(view, scale, Rect2(1088, 663, 466, 86)),
	}

func place(view: Rect2, scale: Vector2, rect: Rect2) -> Rect2:
	return Rect2(view.position + rect.position * scale, rect.size * scale)

func paint(g, d: Dictionary, entries: Array[Dictionary], titles: Array) -> void:
	load_art()
	var unit: float = d.unit
	g.home_menu.label(g, "OBJETOS", d.heading, roundi(58.0 * unit), IVORY, false, 420.0 * d.scale.x, false, 4)
	paint_tabs(g, d, titles)
	paint_wallet(g, d.wallet, unit)
	paint_filters(g, d.filters, FILTERS, filter_index, unit)
	paint_scroll(g, d)
	paint_showcase(g, d, selected(entries))
	for index in entries.size():
		var row: Rect2 = g.market.row_rect(index, d)
		g.market.register_visible(g, row, d.grid, "market_object_" + str(entries[index].key))

func paint_tabs(g, d: Dictionary, titles: Array, selected_tab := 0) -> void:
	var unit: float = d.unit
	for i in titles.size():
		var tab: Rect2 = d.tabs[i]
		var action := "market_tab_%d" % i
		var face: Rect2 = g.market.pressed(g, tab, action)
		g.paint_target.draw_style_box(plaques.selecionada if i == selected_tab else plaques.gaveta, face)
		var at := face.position + Vector2(51.0 * d.scale.x, face.size.y * 0.5)
		match i:
			0: paint_icon(g, {"key": "coin_magnet", "index": 10}, at, Vector2(59, 49) * unit)
			1: g.scenery.sprite(g.paint_target, g.home_menu.menu_zombie.face, at, 49.0 * unit)
			2: g.hub.hat(g.paint_target, at, 48.0 * unit, "coveiro")
			3: g.scenery.sprite(g.paint_target, g.market.sprites.church, at, 49.0 * unit)
			4:
				if BIRDS.has_access(g.data):
					g.birds_ui.art.egg(g.paint_target, 0, Rect2(at - Vector2(20, 27) * unit, Vector2(40, 54) * unit), g.ui_time)
				else:
					HordeMarket.lock_icon(g.paint_target, at, 1.34 * unit, g.GOLD)
		var offset: float = 90.0 * d.scale.x
		var color: Color = g.GOLD if i == selected_tab else IVORY
		g.home_menu.label(g, titles[i], Vector2(face.position.x + offset, at.y + 9.0 * unit),
			roundi(27.0 * unit), color, false, face.size.x - offset - 13.0 * unit)
		g.home_menu.register(g, tab, action)
	var back: Rect2 = d.back
	var face: Rect2 = g.market.pressed(g, back, "back")
	g.paint_target.draw_style_box(plaques.gaveta, face)
	var center := face.get_center()
	var arrow := face.position + Vector2(51.0 * d.scale.x, face.size.y * 0.5)
	g.paint_target.draw_polyline(PackedVector2Array([arrow + Vector2(5, -10) * unit,
		arrow + Vector2(-5, 0) * unit, arrow + Vector2(5, 10) * unit]), IVORY, 4.0 * unit, true)
	g.home_menu.label(g, "VOLTAR", center + Vector2(12.0 * unit, 10.0 * unit),
		roundi(30.0 * unit), IVORY, true, face.size.x - 85.0 * unit)
	g.home_menu.register(g, back, "back")

func paint_wallet(g, rect: Rect2, unit: float, shown_eyes := -1) -> void:
	g.paint_target.draw_style_box(plaques.gaveta, rect)
	var middle := rect.position + Vector2(rect.size.x * 0.53, rect.size.y * 0.5)
	g.paint_target.draw_line(middle - Vector2(0, 17.0 * unit), middle + Vector2(0, 17.0 * unit),
		Color("926f86"), 1.5 * unit, true)
	g.scenery.sprite(g.paint_target, g.art.items[1], Vector2(rect.position.x + 35.0 * unit, middle.y), 37.0 * unit)
	g.hub.eye(g, middle + Vector2(43.0 * unit, 0), 35.0 * unit)
	var font_size := roundi(35.0 * unit)
	g.home_menu.label(g, HordeMarket.amount(int(g.data.wallet)), Vector2(rect.position.x + 67.0 * unit, middle.y + 11.0 * unit),
		font_size, g.GOLD, false, middle.x - rect.position.x - 81.0 * unit)
	var balance := int(g.data.eyes) if shown_eyes < 0 else shown_eyes
	g.home_menu.label(g, HordeMarket.amount(balance), middle + Vector2(73.0, 11.0) * unit, font_size,
		LILAC, false, rect.end.x - middle.x - 84.0 * unit)

func paint_scroll(g, d: Dictionary) -> void:
	if g.market.max_scroll <= 0:
		return
	var rail: Rect2 = d.rail
	var full := float(d.grid.size.y) + float(g.market.max_scroll)
	var height := rail.size.y * float(d.grid.size.y) / full
	g.panel(rail, Color("4d394b"), Color("29192c"), 3, 0, false)
	var top := (rail.size.y - height) * float(g.market.scroll) / float(g.market.max_scroll)
	var thumb := Rect2(rail.position + Vector2(0.0, top), Vector2(rail.size.x, height))
	g.panel(thumb, Color("d6b8d6"), Color("e0c4de"), 3, 0, false)

func paint_filters(g, bar: Rect2, labels: Array, selected: int, unit: float) -> void:
	var gap := 12.0 * unit
	var width := (bar.size.x - gap * (labels.size() - 1)) / labels.size()
	for index in labels.size():
		var action := "market_filter_%d" % index
		var rect := Rect2(bar.position + Vector2(index * (width + gap), 0), Vector2(width, bar.size.y))
		var face: Rect2 = g.market.pressed(g, rect, action)
		var active := index == selected
		g.paint_target.draw_style_box(plaques.selecionada if active else plaques.gaveta, face)
		text_block(g, labels[index], face.grow(-8.0 * unit), roundi(27.0 * unit),
			1, g.GOLD if active else IVORY, true)
		g.home_menu.register(g, rect, action)

func paint_row(g, d: Dictionary, item: Dictionary, row: Rect2) -> void:
	var active := str(item.key) == selected_key
	var face: Rect2 = g.market.pressed(g, row, "market_object_" + str(item.key))
	g.paint_target.draw_style_box(plaques.selecionada if active else plaques.gaveta, face)
	var unit: float = d.unit
	var center := face.get_center()
	var locked := not str(item.requires).is_empty()
	var icon_width: float = 146.0 * d.scale.x
	paint_icon(g, item, Vector2(face.position.x + icon_width * 0.55, center.y),
		Vector2(icon_width * 0.80, face.size.y * 0.86), Color("c3afc3") if locked else Color.WHITE)
	var price_width: float = 126.0 * d.scale.x
	var title := Rect2(face.position + Vector2(icon_width, 8.0 * d.scale.y),
		Vector2(face.size.x - icon_width - price_width - 4.0 * unit, face.size.y - 16.0 * d.scale.y))
	text_block(g, str(item.name), title, roundi(31.0 * unit), 2, IVORY, false)
	if locked:
		var point := Vector2(face.end.x - price_width * 0.55, center.y)
		HordeMarket.lock_icon(g.paint_target, point + Vector2(0, -12) * unit, 1.1 * unit, g.GOLD)
		text_block(g, "BLOQUEADO", Rect2(point + Vector2(-57, 8) * unit,
			Vector2(114, 23) * unit), roundi(17.0 * unit), 1, LILAC, true)
	else:
		price(g, int(item.price), Vector2(face.end.x - 22.0 * unit, center.y), roundi(32.0 * unit), unit)

func paint_showcase(g, d: Dictionary, item: Dictionary) -> void:
	var unit: float = d.unit
	var stage: Rect2 = d.stage
	var time := float(g.ui_time)
	var age := clampf((time - selected_at) / 0.25, 0.0, 1.0)
	var bob := sin(time * 2.25) * 5.0 * unit
	var shift := (1.0 - smoothstep(0.0, 1.0, age)) * 12.0 * unit
	var pedestal := Vector2(stage.get_center().x, stage.end.y + 9.0 * unit)
	paint_motes(g, pedestal, time, unit)
	paint_icon(g, item, stage.get_center() + Vector2(0.0, bob + shift), stage.size * lerpf(0.94, 1.0, age))
	text_block(g, str(item.name), d.item_title, roundi(37.0 * unit), 1, IVORY, true)
	text_block(g, DESCRIPTION.get(item.key, item.description), d.description, roundi(25.0 * unit), 2, LILAC, true)
	text_block(g, str(item.status), d.stock, roundi(24.0 * unit), 1, MINT if item.ready else LILAC, true)
	if str(item.requires).is_empty():
		paint_purchase(g, d.buy, item, unit)
	else:
		paint_locked(g, d.buy, str(item.requires), unit)

func paint_locked(g, rect: Rect2, requirement: String, unit: float) -> void:
	g.paint_target.draw_style_box(plaques.gaveta, rect)
	HordeMarket.lock_icon(g.paint_target, Vector2(rect.position.x + 42.0 * unit,
		rect.get_center().y), 1.47 * unit, g.GOLD)
	var inset := rect.grow(-10.0 * unit)
	inset.position.x += 58.0 * unit
	inset.size.x -= 60.0 * unit
	text_block(g, requirement, inset, roundi(24.0 * unit), 3, LILAC, false)

func paint_motes(g, pedestal: Vector2, time: float, unit: float) -> void:
	for i in 11:
		var progress := fposmod(time * 0.37 + i * 0.191, 1.0)
		var drift := sin(time * 1.6 + i) * 12.0
		var offset := Vector2(cos(i * 2.4) * (54.0 + 79.0 * progress) + drift, -84.0 * progress)
		var opacity := 0.5 * sin(progress * PI)
		var radius := (1.8 + 0.65 * (i % 3)) * unit
		g.paint_target.draw_circle(pedestal + offset * unit, radius, Color(MINT, opacity), true, -1.0, true)

func paint_purchase(g, rect: Rect2, item: Dictionary, unit: float) -> void:
	if bool(item.full):
		g.paint_target.draw_style_box(plaques.gaveta, rect)
		text_block(g, "ESTOQUE CHEIO", rect.grow(-15.0 * unit), roundi(32.0 * unit), 1, LILAC, true)
		return
	var face: Rect2 = g.market.pressed(g, rect, str(item.action))
	g.paint_target.draw_style_box(plaques.compra, face)
	var center := face.get_center()
	var separator := center + Vector2(face.size.x * 0.067, 0)
	g.paint_target.draw_line(separator - Vector2(0, 16.0 * unit), separator + Vector2(0, 16.0 * unit),
		Color("83401f"), 2.0 * unit, true)
	var label_rect := Rect2(face.position + Vector2(22.0 * unit, 0), Vector2(separator.x - face.position.x - 37.0 * unit, face.size.y))
	text_block(g, "COMPRAR", label_rect, roundi(37.0 * unit), 1, Color("30150e"), true, 0)
	price(g, int(item.price), Vector2(face.end.x - 53.0 * unit, center.y), roundi(41.0 * unit), unit)
	g.home_menu.register(g, rect, str(item.action))

func paint_tall_action(g, rect: Rect2, title: String, action: String, cost: int, unit: float,
		currency := "coins") -> void:
	var face: Rect2 = g.market.pressed(g, rect, action)
	g.paint_target.draw_style_box(plaques.compra, face)
	var title_box := face.grow(-8.0 * unit)
	if cost > 0:
		title_box.position.y += 5.0 * unit
		title_box.size.y = face.size.y * 0.42
	text_block(g, title, title_box, roundi(37.0 * unit), 1, Color("33180e"), true, 0)
	if cost > 0:
		var size := roundi(41.0 * unit)
		var font: Font = g.home_menu.label_font
		var width := font.get_string_size(HordeMarket.amount(cost), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var edge := Vector2(face.get_center().x + 0.5 * (width + 41.0 * unit),
			face.position.y + face.size.y * 0.69)
		price(g, cost, edge, size, unit, currency)
	g.home_menu.register(g, rect, action)

func price(g, cost: int, edge: Vector2, size: int, unit: float, currency := "coins") -> void:
	var amount := HordeMarket.amount(cost)
	var font: Font = g.home_menu.label_font
	var width := font.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var icon := edge - Vector2(width + 24.0 * unit, 0)
	if currency == "eyes":
		g.hub.eye(g, icon, 33.0 * unit)
	else:
		g.scenery.sprite(g.paint_target, g.art.items[1], icon, 32.0 * unit)
	g.home_menu.label(g, amount, edge + Vector2(-width, (font.get_ascent(size) - font.get_descent(size)) * 0.5),
		size, IVORY, false, -1.0, false, 3)

func paint_icon(g, item: Dictionary, center: Vector2, space: Vector2, tint: Color = Color.WHITE) -> void:
	load_art()
	var art: Texture2D = relics.get(str(item.key))
	if art == null:
		g.hub.object_icon(g, int(item.index), center, minf(space.x, space.y))
		return
	var fit := minf(space.x / art.get_width(), space.y / art.get_height())
	var size := art.get_size() * fit
	g.paint_target.draw_texture_rect(art, Rect2(center - size * 0.5, size), false, tint)

func text_block(g, value: String, box: Rect2, size: int, limit: int, tint: Color, centered: bool,
		outline := 2) -> void:
	var font: Font = g.home_menu.label_font
	var lines: PackedStringArray = word_lines(value, font, size, box.size.x)
	while size > 12 and (lines.size() > limit or lines.size() * font.get_height(size) > box.size.y):
		size -= 1
		lines = word_lines(value, font, size, box.size.x)
	var leading := font.get_height(size)
	var y := box.get_center().y - (lines.size() - 1) * leading * 0.5
	y += (font.get_ascent(size) - font.get_descent(size)) * 0.5
	var x := box.get_center().x if centered else box.position.x
	for line in lines:
		g.home_menu.label(g, line, Vector2(x, y), size, tint, centered, box.size.x, false, outline)
		y += leading

func word_lines(value: String, font: Font, size: int, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	if "\n" in value:
		for paragraph in value.split("\n", false):
			lines.append_array(word_lines(paragraph, font, size, width))
		return lines
	for word in value.split(" ", false):
		var candidate := line + " " + word if not line.is_empty() else word
		if not line.is_empty() and font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			lines.append(line)
			line = word
		else:
			line = candidate
	if not line.is_empty():
		lines.append(line)
	return lines
