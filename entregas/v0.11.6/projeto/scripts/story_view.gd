extends RefCounted

const Book = preload("story_campaign.gd")
const Economy = preload("res://scripts/campaign_economy.gd")
const PropArt = preload("res://scripts/progression_art.gd")
const Cemetery = preload("res://scripts/cemetery_mission.gd")
const VALE_COVER := preload("res://assets/art/vale-anomalias/fundo.png")
const INK := Color("161020")
const PANEL := Color("261b33")
const EDGE := Color("705778")
const MINT := Color("8be1c2")
const GOLD := Color("ffd387")
const IVORY := Color("fff0d6")
const MUTED := Color("bfaacb")
const CEMETERY_BRIEFS := [
	"Reúna as três chaves da Galeria para chegar à tumba.",
	"Abra os três selos do Ossuário e descubra quem está preso na tumba.",
	"Mantenha a horda viva até os portões. O Esqueleto está com você.",
	"Enfrente o Coveiro para seguir até a saída.",
	"Siga o Esqueleto pelo Túnel 6 até a cidade.",
]

func paint_menu(g) -> void:
	var view: Rect2 = g.full_rect()
	g.home_menu.backdrop(g, view)
	g.paint_target.draw_rect(view, Color(0.08, 0.045, 0.112, 0.81))
	var width := minf(1220.0, view.size.x - 88.0)
	var left := view.get_center().x - width * 0.5
	var top := view.position.y
	var bottom := view.end.y
	var head := Vector2(left, top + 62.0)
	g.home_menu.label(g, "MODO HISTÓRIA", head, 44, IVORY, false, width * 0.46, true, 4)
	g.home_menu.label(g, "Sinais do Vale", head + Vector2(2, 35), 23, MINT, false)

	var state: Dictionary = g.data.story
	paint_energy(g, Rect2(left + width - 532.0, top + 25.0, 364.0, 77.0))
	var diamonds := Rect2(left + width - 155.0, top + 25.0, 155.0, 77.0)
	g.panel(diamonds, PANEL, EDGE, 12)
	g.hub.eye(g, diamonds.position + Vector2(30, 39), 32)
	g.home_menu.label(g, "DIAMANTES", diamonds.position + Vector2(52, 27), 14, MUTED, false)
	g.home_menu.label(g, str(g.data.eyes), diamonds.position + Vector2(52, 55), 26, IVORY, false)

	var menu_y := top + 125.0
	var column := width * 0.335
	var sep := 21.0
	var detail := Rect2(left + column + sep, menu_y, width - column - sep, bottom - menu_y - 94.0)
	var list_height := detail.size.y - 49.0
	var row_height := (list_height - 4.0 * 9.0) / 5.0
	for i in range(Book.CHAPTERS.size()):
		var rect := Rect2(left, menu_y + i * (row_height + 9.0), column, row_height)
		paint_row(g, rect, i, int(state.cleared), g.story.selected)
	var count := "%d de %d concluídos" % [state.cleared, Book.CHAPTERS.size()]
	g.home_menu.label(g, count, Vector2(left + 1.0, detail.end.y - 15.0), 18, MINT, false)
	paint_chapter(g, detail, g.story.selected)
	var footer := detail.end.y + 16.0
	g.button(Rect2(left, footer, 153.0, 52.0), "VOLTAR", "back", Color("443452"), -2, 18)
	var primary := Rect2(detail.end.x - minf(390, detail.size.x), footer - 2.0, minf(390, detail.size.x), 58.0)
	var chapter: int = g.story.selected
	var progress := int(g.cemetery_progress()) if chapter == 0 else int(state.cleared)
	var pass_key := "cemetery_pass" if chapter == 0 else "chapter_pass"
	var step := progress if chapter == 0 else chapter
	var cost := Book.entry_cost(g.data, pass_key, step, progress)
	var title := "JOGAR · %d ENERGIA" % cost
	if chapter == 0 and progress == Economy.CEMETERY_COMPLETE:
		title = "VER CENÁRIOS"
	elif cost == 0:
		title = "RETOMAR · GRÁTIS" if step == progress else "REVISITAR · GRÁTIS"
	g.button(primary, title, "story_start", Color("8a582e"), -2, 23)
	g.button(Rect2(primary.position.x - 190, footer, 174, 52), "FREE PLAY", "story_free_play", Color("385a54"), -2, 19)

func paint_energy(g, rect: Rect2) -> void:
	var now := Book.time_now()
	var ready := Book.daily_available(g.data.story, now)
	var hot := 0.22 + 0.08 * sin(float(g.ui_time) * 3.3)
	var center := rect.get_center()
	g.home_menu.slab(g, rect, Color("2c213a"), Color("c19758") if ready else EDGE, 12, 3)
	var at := Vector2(rect.position.x + 28, center.y)
	PropArt.light(g.paint_target, at, Vector2(76, 86), Color(GOLD, hot))
	PropArt.draw(g.paint_target, "energia", at, minf(42, rect.size.y - 12))
	g.home_menu.label(g, "ENERGIA", Vector2(at.x + 25, center.y - 5), 13, MUTED, false)
	g.home_menu.label(g, HordeMarket.amount(int(g.data.story.energy)), Vector2(at.x + 25, center.y + 20),
		25, GOLD, false, rect.size.x * 0.28)
	var action := Rect2(Vector2(rect.end.x - 134, center.y - 20), Vector2(123, 40))
	g.home_menu.register(g, Rect2(rect.position, Vector2(action.position.x - rect.position.x, rect.size.y)), "story_energy")
	g.button(action, "RESGATAR +%d" % Economy.DAILY_ENERGY if ready else "RECARGA", "story_claim" if ready else "story_energy",
		Color("427568") if ready else Color("554065"), -2, 17)

func reward_strip(g, rect: Rect2, reward: Vector2i, compact := false) -> void:
	var c: Node2D = g.paint_target
	g.home_menu.slab(g, rect, Color("332440"), Color("a47c5b"), 10, 2)
	var halves := rect.size.x * 0.5
	for i in 2:
		var center := Vector2(rect.position.x + (i + 0.5) * halves, rect.get_center().y)
		var icon := center - Vector2(minf(59, halves * 0.28), 0)
		if i == 0:
			g.scenery.sprite(c, g.art.items[1], icon, 25.0 if compact else 32.0)
		else:
			g.hub.eye(g, icon, 24.0 if compact else 31.0)
		var amount := "+" + HordeMarket.amount(reward[i])
		g.home_menu.label(g, amount, center + Vector2(12, 8), 24 if compact else 30,
			GOLD if i == 0 else Color("cfaaff"), true, halves * 0.71)
	c.draw_line(Vector2(rect.get_center().x, rect.position.y + 8), Vector2(rect.get_center().x, rect.end.y - 8), EDGE, 1, true)

func paint_row(g, r: Rect2, index: int, cleared: int, selected: int) -> void:
	var chapter: Dictionary = Book.CHAPTERS[index]
	var opened := index <= cleared
	var active_row := selected == index
	var line := MINT if active_row else (EDGE if opened else Color("48344f"))
	var base := Color("38303f") if active_row else (PANEL if opened else INK)
	g.panel(r, base, line, 12, 2)
	if active_row:
		g.paint_target.draw_rect(Rect2(r.position + Vector2(1, 12), Vector2(3, r.size.y - 24)), MINT)
	var origin := r.position + Vector2(29.0, r.size.y * 0.5)
	g.paint_target.draw_circle(origin, 17.0, Color("2e4d49") if active_row else Color("342440"), true, -1.0, true)
	g.home_menu.label(g, str(index + 1), origin + Vector2(0, 6), 18, MINT if active_row else MUTED)
	g.home_menu.label(g, str(chapter.name), r.position + Vector2(59, r.size.y * 0.44), 22, IVORY if opened else Color("aa98b7"), false, r.size.x - 104)
	g.home_menu.label(g, MonsterCatalog.AREAS[int(chapter.area)].name, r.position + Vector2(59, r.size.y * 0.76), 15, MUTED, false, r.size.x - 104)
	var icon := Vector2(r.end.x - 25.0, origin.y)
	if index < cleared:
		g.gameplay_ui.glyph(g, "check", icon, 18.0, MINT)
	elif not opened:
		g.paint_target.draw_arc(icon - Vector2(0, 3), 5, PI, TAU, 14, MUTED, 2, true)
		g.paint_target.draw_rect(Rect2(icon - Vector2(7, 2), Vector2(14, 11)), MUTED)
	if opened: g.home_menu.register(g, r, "story_chapter_" + str(index))

func paint_chapter(g, r: Rect2, index: int) -> void:
	var chapter: Dictionary = Book.CHAPTERS[index]
	var area := int(chapter.area)
	g.panel(r, PANEL, EDGE, 13, 2)
	var banner := Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, r.size.y * 0.47))
	paint_landscape(g, banner, area)
	var darken := Rect2(banner.position + Vector2(0, banner.size.y * 0.27), Vector2(banner.size.x, banner.size.y * 0.73))
	shade(g.paint_target, darken, Color(0.09, 0.044, 0.13, 0.0), Color(0.095, 0.058, 0.134, 0.98))
	g.home_menu.label(g, MonsterCatalog.AREAS[area].name.to_upper(),
		Vector2(r.position.x + 25, banner.end.y - 45), 17, MINT, false, r.size.x - 52, false, 3)
	g.home_menu.label(g, str(chapter.name).to_upper(),
		Vector2(r.position.x + 25, banner.end.y - 10), 34, IVORY, false, r.size.x - 52, false, 4)
	var text_y := banner.end.y + 9.0
	var reward: Vector2i = Economy.CHAPTER_REWARDS[index]
	var note: String = chapter.brief
	var cemetery_step: int = g.cemetery_progress()
	if index == 0:
		if cemetery_step < Economy.CEMETERY_COMPLETE:
			note = "Missão %d de 5 · %s" % [cemetery_step + 1, Cemetery.TITLES[cemetery_step]]
			reward = Economy.CEMETERY_REWARDS[cemetery_step]
		else:
			note = "Cemitério concluído. O Esqueleto e novas rotas estão no Mercado."
	elif index < int(g.data.story.cleared):
		reward = Vector2i.ZERO
	g.pages.lines(g, note, Rect2(r.position.x + 24, text_y, r.size.x - 48, 54), 21, IVORY, false, 2)
	if reward != Vector2i.ZERO:
		g.home_menu.label(g, "PRÊMIO DA PRIMEIRA CONCLUSÃO", Vector2(r.position.x + 24, text_y + 76), 17, MINT,
			false, r.size.x * 0.58)
		reward_strip(g, Rect2(r.end.x - 277, text_y + 55, 252, 43), reward, true)
	if index == 0:
		if cemetery_step < Economy.CEMETERY_COMPLETE:
			g.pages.lines(g, CEMETERY_BRIEFS[cemetery_step],
				Rect2(r.position.x + 24, text_y + 107, r.size.x - 48, 38), 17, MUTED, false, 2)
		var length := 33.0
		for step in Economy.CEMETERY_COMPLETE:
			var bar := Rect2(r.position.x + 25 + step * (length + 7), r.end.y - 63, length, 5)
			var tint := MINT if step < cemetery_step else (GOLD if step == cemetery_step else EDGE)
			g.paint_target.draw_rect(bar, tint)
		g.home_menu.label(g, "Primeira entrada custa energia. A missão iniciada pode ser retomada.",
			Vector2(r.position.x + 24, r.end.y - 28), 17, MUTED, false, r.size.x - 48)
		return
	g.home_menu.label(g, "%s · %s m" % [Book.goal_text(chapter), chapter.meters],
		Vector2(r.position.x + 24, text_y + 127), 17, MINT, false, r.size.x - 48)
	var level_y := r.end.y - 54.0
	g.home_menu.label(g, "DIFICULDADE", Vector2(r.position.x + 24.0, level_y + 24.0), 15, MUTED, false)
	var button_width := (r.size.x - 48 - 138.0 - 16.0) / float(Book.DIFFICULTIES.size())
	for i in range(Book.DIFFICULTIES.size()):
		var button := Rect2(r.position.x + 162.0 + i * (button_width + 8.0), level_y, button_width, 37.0)
		var chosen: bool = i == int(g.story.difficulty)
		g.panel(button, Color("314d48") if chosen else INK, MINT if chosen else EDGE, 9, 2)
		g.home_menu.label(g, Book.DIFFICULTIES[i], button.get_center() + Vector2(0, 6), 16, IVORY if chosen else MUTED)
		g.home_menu.register(g, button, "story_level_" + str(i))

func paint_landscape(g, banner: Rect2, area: int) -> void:
	var canvas: Node2D = g.paint_target
	if area == MonsterCatalog.VALE_ANOMALIAS:
		cover(canvas, VALE_COVER, banner)
		return
	cover(canvas, g.art.sky, banner)
	for layer in range(3):
		var height: float = banner.size.y * [0.70, 0.66, 0.42][layer]
		var dest := Rect2(banner.position.x, banner.end.y - height, banner.size.x, height)
		cover(canvas, g.art.world_layers[area][layer], dest)

func cover(canvas: Node2D, texture: Texture2D, dest: Rect2) -> void:
	var size := texture.get_size()
	var scale := maxf(dest.size.x / size.x, dest.size.y / size.y)
	var cropped := dest.size / scale
	canvas.draw_texture_rect_region(texture, dest, Rect2((size - cropped) * Vector2(0.5, 0.64), cropped))

func shade(canvas: Node2D, r: Rect2, upper: Color, lower: Color) -> void:
	var vertices := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	canvas.draw_polygon(vertices, PackedColorArray([upper, upper, lower, lower]))

func paint_refill(g) -> void:
	var view: Rect2 = g.full_rect()
	var center := view.get_center()
	var now := Book.time_now()
	var ready := Book.daily_available(g.data.story, now)
	var canvas: Node2D = g.paint_target
	g.buttons.clear()
	canvas.draw_rect(view, Color(0.035, 0.018, 0.054, 0.83))
	var box := Rect2(center - Vector2(319, 214), Vector2(638, 428))
	g.home_menu.slab(g, box, Color("30203c"), GOLD, 19, 5)
	g.home_menu.corners(g, box)
	var spot := center - Vector2(0, 132)
	PropArt.light(canvas, spot, Vector2(215, 151), Color(GOLD, 0.31 + 0.07 * sin(g.ui_time * 3.5)))
	PropArt.draw(canvas, "energia", spot + Vector2(0, sin(g.ui_time * 2.4) * 3), 106)
	g.home_menu.label(g, "ENERGIA DA HISTÓRIA", center + Vector2(0, -40), 37, IVORY)
	g.home_menu.label(g, "%s ENERGIA  ·  %s DIAMANTES" % [HordeMarket.amount(int(g.data.story.energy)),
		HordeMarket.amount(int(g.data.eyes))], center + Vector2(0, -2), 19, GOLD)
	var hint := "Resgate hoje. O saldo guardado continua com você." if ready else 		"Próximo resgate em " + Economy.daily_countdown(now, Economy.local_offset())
	g.home_menu.label(g, hint, center + Vector2(0, 33), 19, MINT, true, 594)
	var free := Rect2(center + Vector2(-296, 59), Vector2(284, 60))
	var paid := Rect2(center + Vector2(12, 59), Vector2(284, 60))
	if ready:
		g.button(free, "RESGATAR +%d" % Economy.DAILY_ENERGY, "story_claim", Color("427568"), -2, 23)
	else:
		g.market.status_stamp(g, free, "RESGATADO HOJE", MUTED)
	if int(g.data.eyes) >= Economy.REFILL_COST:
		g.button(paid, "+%d POR %d DIAMANTES" % [Economy.REFILL_ENERGY, Economy.REFILL_COST],
			"story_refill_confirm", Color("8a582e"), -2, 21)
	else:
		g.market.status_stamp(g, paid, "+%d POR %d DIAMANTES" % [Economy.REFILL_ENERGY, Economy.REFILL_COST], MUTED)
	g.button(Rect2(center + Vector2(-112, 140), Vector2(224, 46)), "VOLTAR", "story_refill_cancel", Color("4b3857"), -2, 19)

func paint_hud(g) -> void:
	var chapter: Dictionary = Book.CHAPTERS[g.story.attempt]
	var view: Rect2 = g.full_rect()
	var panel := Rect2(view.position.x + 28, view.end.y - 79.0, 420.0, 59.0)
	g.panel(panel, Color(0.095, 0.056, 0.134, 0.94), EDGE, 10, 2, false)
	var goal := Book.tally(g.runner, chapter)
	var done := goal >= int(chapter.target)
	g.home_menu.label(g, "%d / %d m" % [g.runner.distance(), chapter.meters],
		panel.position + Vector2(13, 24), 17, GOLD, false)
	g.home_menu.label(g, "%s  ·  %d/%d" % [Book.goal_text(chapter), mini(goal, int(chapter.target)), chapter.target],
		panel.position + Vector2(123, 24), 16, MINT if done else IVORY, false, panel.size.x - 139)
	g.progress_bar(Rect2(panel.position + Vector2(13, 37), Vector2(panel.size.x - 26, 8)),
		clampf(float(g.runner.distance()) / float(chapter.meters), 0.0, 1.0), MINT)

func paint_exit(g) -> void:
	var chapter: Dictionary = Book.CHAPTERS[g.story.attempt]
	var x := HordeRun.ANCHOR + float(chapter.meters) * 30.0 - float(g.runner.world_px)
	if x < g.scenery.view_left - 80.0 or x > g.scenery.view_right + 80.0: return
	var foot := Vector2(x, g.runner.ground_y(x))
	var c: Node2D = g.paint_target
	c.draw_line(foot, foot - Vector2(0, 126), Color("15101f"), 7.0, true)
	c.draw_line(foot - Vector2(0, 5), foot - Vector2(0, 122), GOLD, 2.0, true)
	var r := Rect2(foot - Vector2(53, 124), Vector2(106, 37))
	g.panel(r, Color("2d2242"), GOLD, 8, 2)
	g.home_menu.label(g, "SAÍDA", r.get_center() + Vector2(0, 7), 21, IVORY)

func paint_result(g) -> void:
	var chapter: Dictionary = Book.CHAPTERS[g.story.attempt]
	var result: Dictionary = g.story.outcome
	var won := bool(result.won)
	var all_clear: bool = won and g.story.attempt == Book.CHAPTERS.size() - 1
	var title := "HISTÓRIA CONCLUÍDA" if all_clear else "CAPÍTULO CONCLUÍDO" if won else "TENTATIVA ENCERRADA"
	var body: String = chapter.ending if won else "Chegue à saída com as duas metas cumpridas."
	var cost := 0 if all_clear else Book.entry_cost(g.data, "chapter_pass", g.story.attempt + int(won), int(g.data.story.cleared))
	var call := "VOLTAR AOS CAPÍTULOS" if all_clear else continuation_label(cost, won)
	var details := "%d / %d m  ·  %s  %d/%d" % [result.distance, chapter.meters, Book.goal_text(chapter), result.goal, chapter.target]
	checkpoint(g, title, str(chapter.name), body, details, result.get("reward", Vector2i.ZERO), won, won and not all_clear,
		call, "story_continue", "", bool(result.get("save_pending", false)))

func continuation_label(cost: int, won: bool) -> String:
	if not won:
		return "TENTAR DE NOVO · GRÁTIS" if cost == 0 else "TENTAR DE NOVO · %d ENERGIA" % cost
	return "CONTINUAR · %d ENERGIA" % cost if cost > 0 else "CONTINUAR · GRÁTIS"

func checkpoint(g, title: String, subtitle: String, body: String, details: String, reward: Vector2i, won: bool,
		ask: bool, primary: String, action: String, bonus_action: String, pending: bool) -> void:
	var view: Rect2 = g.full_rect()
	var center := view.get_center()
	var color := MINT if won else GOLD
	var canvas: Node2D = g.paint_target
	canvas.draw_rect(view, Color(0.052, 0.027, 0.082, 0.79))
	var box := Rect2(center - Vector2(408, 244), Vector2(816, 488))
	g.home_menu.slab(g, box, PANEL, Color("ba8a59"), 20, 6)
	g.home_menu.corners(g, box)
	PropArt.light(canvas, center + Vector2(0, -145), Vector2(620, 268), Color(color, 0.10))
	g.home_menu.label(g, title, center + Vector2(0, -172), 43, color, true, 750, true, 4)
	g.home_menu.label(g, subtitle, center + Vector2(0, -128), 29, IVORY, true, 741)
	var message := "O avanço aguarda salvamento. Tente avançar novamente." if pending else body
	g.pages.lines(g, message, Rect2(center + Vector2(-350, -103), Vector2(700, 68)), 22, IVORY, true, 2)
	if reward != Vector2i.ZERO:
		reward_strip(g, Rect2(center + Vector2(-217, -21), Vector2(434, 71)), reward)
	elif not details.is_empty():
		g.home_menu.label(g, details, center + Vector2(0, 28), 21, MUTED, true, 716)
	if ask:
		g.home_menu.label(g, "DESEJA CONTINUAR A HISTÓRIA?", center + Vector2(0, 94), 26, IVORY)
	var foot := center.y + 143
	g.button(Rect2(center.x - 373, foot, 218, 57), "MAIS TARDE", "story_stop", Color("503a5b"), -2, 20)
	var left := -139.0
	if not bonus_action.is_empty():
		g.button(Rect2(center.x - 139, foot, 228, 57), "VER MERCADO", bonus_action, Color("4b7564"), -2, 21)
		left = 103.0
	g.button(Rect2(center.x + left, foot, 373 - left, 57), primary, action, Color("8a582e"), -2, 22)
	var chip := Vector2(center.x - 91, center.y + 122)
	PropArt.draw(canvas, "energia", chip, 24.0)
	g.home_menu.label(g, "%s energias guardadas" % HordeMarket.amount(int(g.data.story.energy)),
		chip + Vector2(20, 6), 17, GOLD, false)
