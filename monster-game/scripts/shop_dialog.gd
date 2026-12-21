extends RefCounted

var item: Dictionary = {}
var committing := false
var success: Dictionary = {}
var success_left := 0.0

func is_open() -> bool:
	return not item.is_empty()

func action(g, action_name: String) -> bool:
	if action_name == "shop_cancel" or (action_name == "back" and is_open()):
		item.clear()
		g.sound.play("ui_back")
		return true
	if action_name == "shop_confirm":
		if is_open() and not bool(item.get("preview_only", false)) and missing(g) == 0:
			commit(g)
		return true
	if committing or g.screen not in ["market", "evolution"] or is_open():
		return is_open()
	var candidate: Dictionary = g.market.purchase_item(g.data, action_name)
	if candidate.is_empty() or int(candidate.price) <= 0:
		return false
	open_choice(g, candidate)
	return true

func open_choice(g, chosen: Dictionary) -> void:
	item = chosen.duplicate(true)
	success_left = 0.0
	g.sound.play("ui_confirm")

func commit(g) -> void:
	var chosen := item
	item = {}
	var latest: Dictionary = g.market.purchase_item(g.data, str(chosen.action))
	if latest.get("key", "") != chosen.key or int(latest.get("price", -1)) != int(chosen.price):
		g.show_toast("O item mudou. Confira o valor atualizado.")
		return
	var before: Dictionary = g.data.duplicate(true)
	committing = true
	g.perform_action(str(chosen.action))
	committing = false
	if g.data != before:
		success = chosen
		success_left = 0.8
		g.toast_left = 0.0

func button_rect(center: Vector2, side: int) -> Rect2:
	return Rect2(center + Vector2(-132.0 if side == 0 else 25.0 if side > 0 else -290.0, 174.0),
		Vector2(265.0, 52.0))

func missing(g) -> int:
	var premium := str(item.get("currency", "coins")) == "eyes"
	var funds := int(g.data.eyes if premium else g.data.wallet)
	return maxi(0, int(item.price) - funds)

func press(g, point: Vector2) -> void:
	var center: Vector2 = g.full_rect().get_center()
	if bool(item.get("preview_only", false)):
		if button_rect(center, 0).has_point(point):
			action(g, "shop_cancel")
	elif button_rect(center, 1).has_point(point):
		action(g, "shop_confirm")
	elif button_rect(center, -1).has_point(point):
		action(g, "shop_cancel")

func update(dt: float) -> void:
	success_left = maxf(0.0, success_left - dt)

func paint(g) -> void:
	if not is_open() and success_left <= 0.0:
		return
	var view: Rect2 = g.full_rect()
	var center := view.get_center()
	var canvas: Node2D = g.paint_target
	var chosen := item if is_open() else success
	canvas.draw_rect(view, Color(0.025, 0.01, 0.05, 0.82))
	var box := Rect2(center - Vector2(330, 244), Vector2(660, 488))
	if g.screen == "market" and g.market.category != 3:
		g.market.objects_view.load_art()
		canvas.draw_style_box(g.market.objects_view.plaques.gaveta, box)
	else:
		g.home_menu.slab(g, box, Color("30203f"), g.GOLD, 20.0, 4.0)
	var is_scenery := str(chosen.illustration) in ["area", "cemetery_sector"]
	var heading := str(chosen.get("heading", "ADICIONAR À SUA ROTA?" if is_scenery else "CONFIRMAR COMPRA"))
	g.home_menu.label(g, heading.to_upper() if is_open() else "COMPRA CONCLUÍDA!", center + Vector2(0, -195),
		30, g.GOLD, true, 610.0)
	g.home_menu.label(g, str(chosen.name), center + Vector2(0, -154), 26, g.CREAM, true, 610.0)
	if chosen.illustration == "aviary":
		g.market.aviary_view.confirmacao(g, center + Vector2(0,-41), not is_open())
	elif chosen.illustration == "cosmetic":
		g.market.preview(g, chosen, center + Vector2(0, -42), 153.0)
	else:
		g.market.illustration(g, chosen, center + Vector2(0, -42), 153.0)
	var description := str(chosen.description)
	if chosen.illustration == "cosmetic" and is_open():
		description += ". O item fica equipado após a compra."
	g.market.wrapped(g, description, center + Vector2(-260, 70), 520.0, 20, 2)
	if is_open():
		var premium := str(chosen.get("currency", "coins")) == "eyes"
		var price := HordeMarket.amount(int(chosen.price)) + (" DIAMANTES" if premium else " MOEDAS")
		if bool(chosen.get("preview_only", false)):
			g.home_menu.label(g, str(chosen.status), center + Vector2(0, 140), 21, g.MINT, true, 550.0)
			paint_button(g, button_rect(center, 0), "VOLTAR", Color("493655"), Color("a98aaf"))
		else:
			var deficit := missing(g)
			if deficit > 0:
				price += "  ·  FALTAM " + HordeMarket.amount(deficit)
			g.home_menu.label(g, price, center + Vector2(0, 140), 24, g.GOLD if deficit == 0 else g.CORAL, true, 550.0)
			paint_button(g, button_rect(center, -1), "VOLTAR", Color("493655"), Color("a98aaf"))
			if deficit > 0:
				g.market.status_stamp(g, button_rect(center, 1), "SALDO INSUFICIENTE", Color("c5a6c5"))
			else:
				paint_button(g, button_rect(center, 1), "CONFIRMAR", Color("346459"), Color("87b8a1"))
	else:
		var t := 1.0 - success_left
		for i in 16:
			var point := center + Vector2.from_angle(i * 2.399) * (60.0 + t * 155.0)
			canvas.draw_circle(point, 2.0 + (i % 3), Color(g.GOLD, success_left))
		var result := "BENEFÍCIO ATIVO" if chosen.has("heading") else "ADICIONADO À SUA ROTA" if is_scenery \
			else "EQUIPADO NA HORDA" if chosen.illustration == "cosmetic" else "GUARDADO NO INVENTÁRIO"
		if chosen.illustration == "aviary":
			result = "ACESSO PERMANENTE LIBERADO"
		g.home_menu.label(g, result, center + Vector2(0, 165), 20, g.MINT, true, 590.0)

func paint_button(g, rect: Rect2, label: String, fill: Color, rim: Color) -> void:
	var color: Color = g.CREAM
	if g.screen == "market" and g.market.category != 3:
		var confirming := label == "CONFIRMAR"
		var plaques: Dictionary = g.market.objects_view.plaques
		g.paint_target.draw_style_box(plaques.compra if confirming else plaques.gaveta, rect)
		if confirming:
			color = Color("33180e")
	else:
		g.home_menu.slab(g, rect, fill, rim, 12.0, 3.0)
	var contorno := 0 if g.screen == "market" and g.market.category == 4 and label == "CONFIRMAR" else 2
	g.home_menu.label(g, label, rect.get_center() + Vector2(0, 7.0), 22, color, true, rect.size.x - 24.0, false, contorno)
