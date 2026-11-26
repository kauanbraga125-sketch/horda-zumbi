extends RefCounted

const ART := "res://assets/art/mercado_acessorios/"
const REFERENCE := Vector2(1774, 887)
const OPENING := Rect2(1264, 144, 392, 373)
const PAINTINGS := ["cemiterio", "cidade", "industria", "aeroporto"]
const INK := Color("211322")

var selected_key := ""
var selected_at := -1.0
var paintings: Dictionary = {}
var window: Node2D
var window_item: Dictionary = {}
var window_rect := Rect2()
var spotlight := GradientTexture2D.new()

func _init() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	gradient.colors = PackedColorArray([Color("9d6a6255"), Color("8a52612b"), Color("6b3f6600")])
	spotlight.gradient = gradient
	spotlight.fill = GradientTexture2D.FILL_RADIAL
	spotlight.fill_from = Vector2(0.5, 0.28)
	spotlight.fill_to = Vector2(0.96, 0.81)

func attach(game: Node2D) -> void:
	window = Node2D.new()
	window.z_index = -4
	window.hide()
	game.add_child(window)
	window.draw.connect(func(): paint_window(game))

func reset() -> void:
	selected_key = ""
	selected_at = -1.0

func selected(entries: Array[Dictionary]) -> Dictionary:
	for item in entries:
		if str(item.key) == selected_key:
			return item
	return entries[0]

func select(entries: Array[Dictionary], key: String, time: float) -> void:
	if key == selected_key:
		return
	for entry in entries:
		if str(entry.key) == key:
			selected_key = key
			selected_at = time
			return

func sync_window(view: Rect2, item: Dictionary) -> void:
	window.visible = not item.is_empty()
	if item.is_empty():
		return
	window_item = item
	var scale := view.size / REFERENCE
	window_rect = Rect2(view.position + OPENING.position * scale, OPENING.size * scale)
	window.queue_redraw()

func layout(view: Rect2, surfaces) -> Dictionary:
	var d: Dictionary = surfaces.layout(view)
	var scale: Vector2 = d.scale
	d.heading = view.position + Vector2(450, 153) * scale
	d.grid = surfaces.place(view, scale, Rect2(398, 294, 808, 454))
	d.columns = 2
	d.column_gap = 13.0 * scale.x
	d.row_height = 218.0 * scale.y
	d.gap = 12.0 * scale.y
	d.rail = surfaces.place(view, scale, Rect2(1215, 307, 8, 423))
	d.stage = surfaces.place(view, scale, Rect2(1333, 225, 264, 226))
	d.item_title = surfaces.place(view, scale, Rect2(1290, 527, 357, 47))
	d.description = surfaces.place(view, scale, Rect2(1292, 573, 352, 62))
	d.buy = surfaces.place(view, scale, Rect2(1294, 639, 350, 106))
	return d

func paint_filters(g, d: Dictionary, labels: Array, surfaces) -> void:
	var unit: float = d.unit
	var scale: Vector2 = d.scale
	for index in labels.size():
		var rect: Rect2 = surfaces.place(d.view, scale, Rect2(411 + 272 * index, 203, 259, 60))
		var action := "market_filter_%d" % index
		var face: Rect2 = g.market.pressed(g, rect, action)
		var active: bool = g.market.accessory_filter == index
		g.paint_target.draw_style_box(surfaces.plaques.selecionada if active else surfaces.plaques.gaveta, face)
		surfaces.text_block(g, labels[index], face.grow(-11.0 * unit), roundi(29.0 * unit),
			1, g.GOLD if active else surfaces.IVORY, true)
		g.home_menu.register(g, rect, action)

func register(g, entries: Array[Dictionary], d: Dictionary) -> void:
	for index in entries.size():
		var cell: Rect2 = g.market.row_rect(index, d)
		g.market.register_visible(g, cell, d.grid, "market_accessory_" + str(entries[index].key))

func paint_card(g, d: Dictionary, item: Dictionary, rect: Rect2, active: bool, surfaces) -> void:
	var unit: float = d.unit
	var face: Rect2 = g.market.pressed(g, rect, "market_accessory_" + str(item.key))
	var area := str(item.illustration) in ["area", "cemetery_sector"]
	var amount := int(item.price)
	var locked := not str(item.requires).is_empty()
	var picture := Rect2(face.position + Vector2(12.0, 12.0) * d.scale,
		Vector2(face.size.x - 24.0 * d.scale.x, 144.0 * d.scale.y))
	var canvas: Node2D = g.paint_target
	canvas.draw_style_box(surfaces.plaques.selecionada if active else surfaces.plaques.gaveta, face)
	if area:
		paint_region(g, canvas, picture, item)
	else:
		g.home_menu.slab(g, picture, Color("25172f"), Color("604258"), 8.0 * unit, 1.5 * unit)
		canvas.draw_texture_rect(spotlight, picture.grow(-3.0 * unit), false)
		g.market.preview(g, item, picture.get_center(), 112.0 * unit)
	if locked:
		canvas.draw_rect(picture, Color(0.08, 0.04, 0.13, 0.36))
		var lock_plate := Rect2(picture.end - Vector2(43, 38) * unit, Vector2(36, 31) * unit)
		g.home_menu.slab(g, lock_plate, INK, Color("b58568"), 6 * unit, 1.5 * unit)
		HordeMarket.lock_icon(canvas, lock_plate.get_center(), 0.77 * unit, g.GOLD)
	canvas.draw_line(Vector2(picture.position.x, picture.end.y), picture.end,
		Color("b07c59"), 1.9 * unit, true)
	var bar := Rect2(picture.position.x + 13.0 * unit, picture.end.y,
		picture.size.x - 26.0 * unit, face.end.y - picture.end.y - 8.0 * unit)
	var value_width := 112.0 * unit
	var label := Rect2(bar.position, Vector2(bar.size.x - value_width - 6.0 * unit, bar.size.y))
	surfaces.text_block(g, str(item.name).to_upper(), label, roundi(28.0 * unit), 2, surfaces.IVORY, false)
	var value := Rect2(Vector2(bar.end.x - value_width, bar.position.y + 7.0 * unit),
		Vector2(value_width, bar.size.y - 14.0 * unit))
	if locked:
		surfaces.text_block(g, "BLOQUEADO", value, roundi(17.0 * unit), 1, surfaces.LILAC, true)
	elif bool(item.full) or amount == 0:
		var state := str(item.status).to_upper()
		if area:
			state = "NA ROTA" if bool(item.full) else "GRÁTIS"
		var color: Color = surfaces.MINT if bool(item.ready) else surfaces.LILAC
		g.home_menu.slab(g, value, INK, Color(color, 0.72), 7.0 * unit, 1.3 * unit)
		surfaces.text_block(g, state, value.grow(-5.0 * unit), roundi(18.0 * unit), 1, color, true)
	else:
		surfaces.price(g, amount, Vector2(value.end.x, bar.get_center().y), roundi(26.0 * unit),
			unit * 0.8, str(item.get("currency", "coins")))
	var rim: PackedVector2Array = g.home_menu.shape(face.grow(-5.0 * unit), 13.0 * unit)
	rim.append(rim[0])
	if active:
		canvas.draw_polyline(rim, Color("d07e3670"), 5.0 * unit, true)
	canvas.draw_polyline(rim, Color("ffd685") if active else Color("925f6199"), 1.8 * unit, true)

func paint_showcase(g, d: Dictionary, item: Dictionary, surfaces) -> void:
	var unit: float = d.unit
	var area := str(item.illustration) in ["area", "cemetery_sector"]
	if not area:
		paint_fitting_room(g, d.stage, item, unit, surfaces)
	surfaces.text_block(g, str(item.name).to_upper(), d.item_title, roundi(34.0 * unit),
		2, surfaces.IVORY, true)
	var caption := str(item.description)
	if not area and str(item.status) != "":
		caption += "  ·  " + str(item.status)
	surfaces.text_block(g, caption, d.description, roundi(23.0 * unit), 3,
		surfaces.MINT if not area and bool(item.ready) else surfaces.LILAC, true)
	if bool(item.full):
		g.paint_target.draw_style_box(surfaces.plaques.gaveta, d.buy)
		surfaces.text_block(g, "NA ROTA", d.buy, roundi(31.0 * unit), 1, surfaces.MINT, true)
		return
	if not str(item.requires).is_empty():
		var buy: Rect2 = d.buy
		g.paint_target.draw_style_box(surfaces.plaques.gaveta, buy)
		HordeMarket.lock_icon(g.paint_target, Vector2(buy.get_center().x, buy.position.y + 24.0 * unit), unit, g.GOLD)
		var requirement := Rect2(buy.position + Vector2(12, 31) * unit, Vector2(buy.size.x - 24 * unit, buy.size.y - 38 * unit))
		surfaces.text_block(g, str(item.requires), requirement, roundi(24.0 * unit), 3, surfaces.LILAC, true)
		return
	surfaces.paint_tall_action(g, d.buy, str(item.button).to_upper(), str(item.action),
		int(item.price), unit, str(item.get("currency", "coins")))

func paint_fitting_room(g, stage: Rect2, item: Dictionary, unit: float, surfaces) -> void:
	var t := float(g.ui_time)
	var foot := Vector2(stage.get_center().x, stage.end.y)
	var shift := (1.0 - smoothstep(0.0, 0.28, t - selected_at)) * 12.0 * unit
	surfaces.paint_motes(g, foot, t, unit)
	g.paint_target.draw_set_transform(foot - Vector2(0, 2.0 * unit), 0.0, Vector2(1.0, 0.20))
	g.paint_target.draw_circle(Vector2.ZERO, 57.0 * unit, Color(INK, 0.30), true, -1.0, true)
	g.paint_target.draw_set_transform(Vector2.ZERO)
	g.actor.paint(g.paint_target, int(g.market.accessory_filter), foot + Vector2(shift, 0),
		stage.size.y * 0.78, t * 0.7, "idle", t, 0.0, Color.WHITE, false, 1.0, false, -1.0, 0.0, [item.key])

func paint_window(g) -> void:
	var pan := sin(float(g.ui_time) * 0.49) * 11.0
	paint_region(g, window, window_rect, window_item, pan)

func paint_region(g, canvas: Node2D, rect: Rect2, item: Dictionary, pan := 0.0) -> void:
	var index := int(item.index)
	var cemetery := str(item.illustration) == "cemetery_sector"
	if not cemetery and index == MonsterCatalog.VALE_ANOMALIAS:
		g.art.vale.paint_thumbnail(canvas, rect)
		return
	var texture: Texture2D
	if cemetery and index > 0:
		var sector: Dictionary = HordeMeta.CemeteryCourse.SECTORS[index]
		texture = g.scenery.cemetery_art.landscape(str(sector.art))
	else:
		texture = painting(index)
	if texture == null:
		return
	var size := texture.get_size()
	var scale := maxf(rect.size.x / size.x, rect.size.y / size.y)
	var sample := rect.size / scale
	var margin := (size - sample) * 0.5
	var x := clampf(margin.x + pan, 0.0, margin.x * 2.0)
	canvas.draw_texture_rect_region(texture, rect, Rect2(Vector2(x, margin.y), sample))

func painting(index: int) -> Texture2D:
	if not paintings.has(index):
		var file := ART + str(PAINTINGS[index]) + ".webp"
		var picture := Image.new()
		var result := picture.load_webp_from_buffer(FileAccess.get_file_as_bytes(file))
		assert(result == OK, "Paisagem do Mercado ausente: " + file)
		paintings[index] = ImageTexture.create_from_image(picture)
	return paintings[index]
