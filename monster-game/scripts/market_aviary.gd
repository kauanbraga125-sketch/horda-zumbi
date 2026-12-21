extends RefCounted

const Catalog = preload("res://scripts/bird_catalog.gd")
const Workshop = preload("res://scripts/aviary_workshop.gd")
const INK := Color("25182e")
const BRASS := Color("a37e58")

var light := GradientTexture2D.new()
var backdrop: Texture2D

func _init() -> void:
	light.width = 128
	light.height = 128
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.gradient = Gradient.new()
	light.gradient.colors = PackedColorArray([Color("346a644b"), Color("346a6400")])

func offer(data: Dictionary) -> Dictionary:
	var owned := Catalog.has_access(data)
	return {
		"key": "aviary_access", "name": "Ninho das Aves Malditas", "illustration": "aviary",
		"description": "Acesso permanente ao ninho, à coleção e à bancada de fusão.",
		"price": Catalog.ACCESS_PRICE, "currency": "eyes", "ready": owned, "full": owned,
		"action": "bird_access_buy", "requires": "" if owned else Catalog.Economy.aviary(data),
	}

func paint(g, surfaces, d: Dictionary, item: Dictionary, titles: Array) -> void:
	surfaces.load_art()
	var unit: float = d.unit
	var view: Rect2 = d.view
	var scale: Vector2 = d.scale
	var canvas: Node2D = g.paint_target
	surfaces.paint_tabs(g, d, titles, 4)
	surfaces.paint_wallet(g, d.wallet, unit)
	g.home_menu.label(g, titles[4], d.heading, roundi(57.0 * unit), surfaces.IVORY,
		false, 620.0 * scale.x, false, 4)

	var panel: Rect2 = surfaces.place(view, scale, Rect2(396, 212, 1262, 539))
	canvas.draw_style_box(surfaces.plaques.gaveta, panel)
	var stage: Rect2 = surfaces.place(view, scale, Rect2(421, 237, 557, 489))
	var owned := bool(item.ready)
	var requirement := str(item.requires)
	paint_stage(g, stage, unit, owned, requirement.is_empty())
	var line_x := view.position.x + 1002.0 * scale.x
	canvas.draw_line(Vector2(line_x, stage.position.y + 22.0 * unit), Vector2(line_x, stage.end.y - 22.0 * unit),
		Color("7f5872"), 1.5 * unit, true)

	var badge: Rect2 = surfaces.place(view, scale, Rect2(1055, 273, 537, 44))
	var state := "ACESSO LIBERADO" if owned else "ACESSO PERMANENTE" if requirement.is_empty() else "ACESSO BLOQUEADO"
	var tint: Color = surfaces.MINT if owned else g.GOLD
	surfaces.text_block(g, state, badge, roundi(22.0 * unit), 1, tint, true)
	var title: Rect2 = surfaces.place(view, scale, Rect2(1044, 316, 559, 58))
	surfaces.text_block(g, "NINHO DAS AVES", title, roundi(45.0 * unit), 1, surfaces.IVORY, true)
	var description: Rect2 = surfaces.place(view, scale, Rect2(1055, 390, 537, 94))
	surfaces.text_block(g, "Colecione, funda e equipe até duas aves para ajudar a horda.",
		description, roundi(28.0 * unit), 2, surfaces.LILAC, true)
	var main: Rect2 = surfaces.place(view, scale, Rect2(1055, 510, 537, 105))
	if owned:
		surfaces.paint_tall_action(g, main, "ENTRAR NO NINHO", "birds_open", 0, unit)
	elif requirement.is_empty():
		surfaces.paint_tall_action(g, main, "LIBERAR ACESSO", str(item.action), int(item.price), unit, "eyes")
	else:
		surfaces.paint_locked(g, main, requirement, unit)
	var note: Rect2 = surfaces.place(view, scale, Rect2(1055, 649, 537, 56))
	var nota := "Caixa Maldita · %d diamantes por abertura" % Catalog.PRICE
	if not owned:
		nota = "Acesso permanente por %d diamantes" % Catalog.ACCESS_PRICE if not requirement.is_empty() else "Compra única  •  Suas aves ficam com você"
	surfaces.text_block(g, nota,
		note, roundi(23.0 * unit), 2, surfaces.LILAC, true)

func paint_stage(g, rect: Rect2, unit: float, owned: bool, ready: bool) -> void:
	var canvas: Node2D = g.paint_target
	g.home_menu.slab(g, rect, INK, BRASS, 12.0 * unit, 2.0 * unit)
	var workshop = g.birds_ui.workshop
	if backdrop == null:
		backdrop = workshop.load_webp(Workshop.BACKDROP)
	var t := float(g.ui_time)
	var inset := rect.grow(-7.0 * unit)
	canvas.draw_texture_rect_region(backdrop, inset, Rect2(1172, 76, 659, 578), Color("ae8fa8"))
	canvas.draw_texture_rect(light, inset, false, Color(1, 1, 1, 0.78 + 0.18 * sin(t * 1.8)))
	var center := rect.get_center()
	for i in 16:
		var progress := fposmod(t * (0.22 + float(i % 4) * 0.035) + i * 0.1618, 1.0)
		var at := center + Vector2(sin(i * 4.15 + t) * (117.0 + 23.0 * progress), 122.0 - 229.0 * progress) * unit
		canvas.draw_circle(at, (1.4 + 0.45 * float(i % 3)) * unit,
			Color("aaf8c8") * Color(1, 1, 1, sin(PI * progress) * 0.65), true, -1.0, true)
	canvas.draw_set_transform(center + Vector2(0, 151) * unit, 0.0, Vector2(1.0, 0.125))
	canvas.draw_circle(Vector2.ZERO, 167.0 * unit, Color("0e091ab8"), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
	var nest := Rect2(center - Vector2(155, 209) * unit, Vector2(310, 366) * unit)
	var tint := Color.WHITE if owned else Color("c0a8c7") if ready else Color("9e849d")
	canvas.draw_texture_rect(workshop.nest_art(), nest, false, tint)
	if owned:
		g.birds_ui.art.egg(canvas, 0, Rect2(center + Vector2(-42, -111) * unit, Vector2(84, 102) * unit), t)
	else:
		var sway := sin(t * 1.4) * (3.0 if ready else 1.0)
		HordeMarket.lock_icon(canvas, center + Vector2(sway, 10) * unit, 4.9 * unit, g.GOLD)
# A compra abre o Ninho. A arte da Caixa Maldita é reservada aos sorteios.
func confirmacao(g, p: Vector2, aberto: bool) -> void:
	var c = g.paint_target
	var t: float = g.ui_time
	var foco := p - Vector2(24.,0.)
	c.draw_texture_rect(light,Rect2(foco-Vector2(129,110),Vector2(258,220)),false)
	c.draw_texture_rect(g.birds_ui.workshop.nest_art(),Rect2(foco-Vector2(74,87),Vector2(148,174)),false)
	if aberto:
		g.birds_ui.art.egg(c,0,Rect2(foco+Vector2(-22,-39),Vector2(44,53)),t)
	else:
		HordeMarket.lock_icon(c, foco+Vector2(0,14), 2.45, g.GOLD)
	var pos := p + Vector2(91.+12.*cos(t*2.8),-8.+9.*sin(t*4.3))
	g.industria.ave(c,pos,111.,t,true)

