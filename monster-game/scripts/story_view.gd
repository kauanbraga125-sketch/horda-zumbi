extends RefCounted

const Book = preload("story_campaign.gd")
const Decor = preload("res://scripts/story_decor.gd")
const Economy = preload("res://scripts/campaign_economy.gd")
const PropArt = preload("res://scripts/progression_art.gd")
const Cemetery = preload("res://scripts/cemetery_mission.gd")
const CityArt = preload("res://scripts/city_story_art.gd")
const VALE_COVER := preload("res://assets/art/vale-anomalias/fundo.png")
const INK := Color("161020")
const PANEL := Color("261b33")
const PLUM_TONE := Color("33203f")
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

var shown_at := 0.0
var chapter_changed_at := 0.0

func enter(g) -> void:
	shown_at = float(g.ui_time)
	chapter_changed_at = shown_at

func update_result(g, dt: float) -> void:
	var won := false
	var reward := Vector2i.ZERO
	if g.screen == "cemetery_result":
		won = bool(g.runner.cemetery_mission.won)
		reward = g.cemetery_reward
	elif g.screen == "story_result":
		won = bool(g.story.outcome.get("won", false))
		reward = g.story.outcome.get("reward", Vector2i.ZERO)
	else:
		return
	if not won:
		return
	var age := float(g.ui_time) - shown_at
	if reward.x > 0 and age >= 0.66 and age - dt < 0.66:
		g.sound.results_one_shot("result_coin", 0.98, -17)
	if reward.y > 0 and age >= 0.99 and age - dt < 0.99:
		g.sound.results_one_shot("result_reward", 1.12, -16)

func paint_menu(g) -> void:
	var view: Rect2 = g.full_rect()
	var time := float(g.ui_time)
	var wide := minf(view.size.x, 1440.0)
	var page := Rect2(view.get_center().x - wide * 0.5, view.position.y, wide, view.size.y)
	var background := Decor.texture("telas_historia/selecao")
	if background != null:
		g.paint_target.draw_texture_rect(background, view, false)
	else:
		g.home_menu.backdrop(g, view)
	var left := page.position.x + page.size.x * 0.043
	var right := page.end.x - page.size.x * 0.043
	var top := page.position.y
	var bottom := view.end.y
	var row_width := page.size.x * 0.308
	var content_left := left + row_width + page.size.x * 0.037
	var content_width := right - content_left
	var chapter: int = g.story.selected
	var state: Dictionary = g.data.story
	paint_menu_scene(g, view, content_left, chapter, time)
	var title := Rect2(left - 6, top + view.size.y * 0.169, row_width + 12, 56)
	Decor.plaque(g, title, "gaveta")
	g.home_menu.label(g, "MODO HISTÓRIA", title.get_center() + Vector2(0, 12), 39, IVORY, true, title.size.x - 32, true, 4)
	paint_energy(g, Rect2(right - 406, top + 18, 406, 50))
	var diamonds := Rect2(right - 151, top + 76, 151, 36)
	Decor.plaque(g, diamonds, "gaveta")
	g.hub.eye(g, diamonds.position + Vector2(26, 18), 22)
	g.home_menu.label(g, HordeMarket.amount(int(g.data.eyes)), diamonds.position + Vector2(52, 25), 22, IVORY, false, 84)
	var row_top := title.end.y + 14.0
	var row_step := minf(68.0, (view.size.y * 0.742 - row_top + top) / Book.CHAPTERS.size())
	for index in Book.CHAPTERS.size():
		var row := Rect2(left, row_top + row_step * index, row_width, row_step - 9.0)
		paint_row(g, row, index, int(state.cleared), chapter)
	g.home_menu.label(g, "Mundo 1  ·  %d de %d concluídos" % [state.cleared, Book.CHAPTERS.size()],
		Vector2(left + 6, row_top + row_step * Book.CHAPTERS.size() + 13), 17, Decor.MINT, false, row_width)
	var details := Rect2(content_left, top + view.size.y * 0.247, content_width, view.size.y * 0.552)
	paint_chapter(g, details, chapter)
	var footer := bottom - 89.0
	var back_width := minf(185.0, row_width * 0.47)
	Decor.button(g, Rect2(left - 1, footer + 12, back_width, 54), "‹  VOLTAR", "back", 22)
	Decor.button(g, Rect2(left + back_width + 12, footer + 12, back_width, 54), "FREE PLAY", "story_free_play", 20, "green")
	var cost := entry_energy(g, chapter)
	var progress := int(g.cemetery_progress()) if chapter == 0 else int(state.cleared)
	var title_text := "JOGAR · %d ENERGIA" % cost if cost > 0 else ("REVISITAR · GRÁTIS" if chapter < progress and chapter != 0 else "RETOMAR · GRÁTIS")
	if chapter == 0 and progress == Economy.CEMETERY_COMPLETE:
		title_text = "VER CENÁRIOS"
	elif chapter == Book.CITY_CHAPTER and Book.city_needs_purchase(g.data):
		title_text = "VER CIDADE NO MAPA"
	elif chapter == Book.CITY_CHAPTER:
		var phase: int = g.story.city_selection + 1
		if cost > 0:
			title_text = "JOGAR FASE %d · %d ENERGIA" % [phase, cost]
		elif phase <= int(state.city_cleared):
			title_text = "REJOGAR FASE %d" % phase
		else:
			title_text = "JOGAR FASE %d" % phase
	Decor.button(g, Rect2(content_left + 12, footer, content_width - 24, 71), title_text, "story_start", 39, "gold")
	var fade := 1.0 - smoothstep(0.0, 0.24, time - shown_at)
	if fade > 0.001:
		g.paint_target.draw_rect(view, Color(0.03, 0.014, 0.06, fade * 0.64))

func entry_energy(g, chapter: int) -> int:
	var cleared := int(g.data.story.cleared)
	if chapter == 0:
		var progress := int(g.cemetery_progress())
		return 0 if progress == Economy.CEMETERY_COMPLETE else Book.entry_cost(g.data, "cemetery_pass", progress, progress)
	return Book.entry_cost(g.data, "chapter_pass", chapter, cleared)

func paint_menu_scene(g, view: Rect2, left: float, index: int, time: float) -> void:
	var canvas: Node2D = g.paint_target
	if index != Book.CITY_CHAPTER:
		var portrait := Rect2(left + 125, view.position.y, view.end.x - left - 125, view.size.y * 0.416)
		var chapter_art: Texture2D = VALE_COVER if index == Book.GATE_CHAPTER else \
			Decor.texture("mercado_acessorios/" + str(["cemiterio", "cidade", "industria"][index]))
		if chapter_art != null:
			cover(canvas, chapter_art, portrait)
			shade(canvas, portrait, Color("20102751"), Color("201027ec"))
			var rim := Rect2(portrait.position, Vector2(portrait.size.x * 0.33, portrait.size.y))
			canvas.draw_polygon(PackedVector2Array([rim.position, Vector2(rim.end.x, rim.position.y), rim.end, Vector2(rim.position.x, rim.end.y)]),
				PackedColorArray([Color("201027"), Color("20102700"), Color("20102700"), Color("201027")]))
			var seam := Rect2(portrait.position.x, portrait.end.y - 84, portrait.size.x, 84)
			shade(canvas, seam, Color("210d3000"), Color("210d30ff"))
	for point in [Vector2(0.059, 0.119), Vector2(0.359, 0.119)]:
		Decor.lamp(canvas, view.position + view.size * point, 85.0, time + point.x * 15.0)
	if index == Book.CITY_CHAPTER:
		for point in [Vector2(0.54, 0.165), Vector2(0.64, 0.171), Vector2(0.728, 0.287), Vector2(0.853, 0.267), Vector2(0.955, 0.263)]:
			Decor.lamp(canvas, view.position + view.size * point, 22.0, time + point.x * 20.0, 0.63)
	var veil := view.position + view.size * Vector2(0.52 + sin(time * 0.20) * 0.14, 0.82 + cos(time * 0.19) * 0.044)
	PropArt.light(canvas, veil, Vector2(view.size.x * 0.77, 148), Color("8c64c131"))
	var particles := Rect2(view.position + Vector2(26, 68), view.size - Vector2(52, 130))
	Decor.motes(canvas, particles, time, Color("fdc78c78"), 20)

func paint_energy(g, rect: Rect2) -> void:
	var now := Book.time_now()
	var ready := Book.daily_available(g.data.story, now)
	var time := float(g.ui_time)
	var center := rect.get_center()
	Decor.plaque(g, rect, "selecionada" if ready else "gaveta")
	var at := Vector2(rect.position.x + 30, center.y)
	var shine := 0.29 + 0.08 * sin(time * 3.3)
	PropArt.light(g.paint_target, at, Vector2(73, 66), Color(GOLD, shine))
	PropArt.draw(g.paint_target, "energia", at, minf(38, rect.size.y - 12))
	var count_width := maxf(35.0, rect.size.x - 201)
	var energy_text := "ENERGIA  " + HordeMarket.amount(int(g.data.story.energy))
	g.home_menu.label(g, energy_text, at + Vector2(24, 7), 19 if rect.size.x < 300.0 else 23, GOLD, false, count_width)
	var width := minf(162.0, rect.size.x * 0.455)
	var button := Rect2(rect.end.x - width - 8, center.y - 19, width, 38)
	g.home_menu.register(g, Rect2(rect.position, Vector2(button.position.x - rect.position.x, rect.size.y)), "story_energy")
	Decor.button(g, button, "RESGATAR +%d" % Economy.DAILY_ENERGY if ready else "RECARGA",
		"story_claim" if ready else "story_energy", 17, "green" if ready else "purple")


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

func paint_row(g, rect: Rect2, index: int, cleared: int, selected: int) -> void:
	var opened := index <= cleared
	var current := selected == index
	var awaiting_purchase := index == Book.CITY_CHAPTER and Book.city_needs_purchase(g.data)
	Decor.plaque(g, rect, "selecionada" if current else "gaveta", Color.WHITE if opened else Color("b9a6c9"))
	if current:
		var shimmer := 0.11 + sin(float(g.ui_time) * 3.7) * 0.04
		PropArt.light(g.paint_target, rect.get_center(), Vector2(rect.size.x * 0.92, rect.size.y * 1.27), Color(GOLD, shimmer))
	var origin := rect.position + Vector2(30.0, rect.size.y * 0.5)
	var accent := GOLD if current else Color("bd91af")
	g.paint_target.draw_circle(origin, 18.0, Color("26142c"), true, -1.0, true)
	g.paint_target.draw_circle(origin, 18.0, accent.darkened(0.20), false, 2.0, true)
	g.home_menu.label(g, str(index + 1), origin + Vector2(0, 8), 23, accent, true, 34)
	g.home_menu.label(g, Economy.CHAPTER_NAMES[index], rect.position + Vector2(58, rect.size.y * 0.65),
		23, IVORY if opened else Color("c6accb"), false, rect.size.x - 106, false, 3)
	var icon := Vector2(rect.end.x - 27, origin.y)
	if index < cleared:
		g.gameplay_ui.glyph(g, "check", icon, 22, MINT)
	elif not opened or awaiting_purchase:
		HordeMarket.lock_icon(g.paint_target, icon, 0.61, Color("ccacc5"))
	if opened:
		g.home_menu.register(g, rect, "story_chapter_" + str(index))

func paint_chapter(g, rect: Rect2, index: int) -> void:
	var chapter: Dictionary = Book.CHAPTERS[index]
	var time := float(g.ui_time)
	var shift := 9.0 * (1.0 - smoothstep(0.0, 0.26, time - chapter_changed_at))
	var head := rect.position + Vector2(shift, 37)
	g.home_menu.label(g, str(chapter.name).to_upper(), head, 48, IVORY, false, rect.size.x - 18, true, 5)
	var divider := Rect2(head + Vector2(2, 15), Vector2(minf(387.0, rect.size.x * 0.7), 3.0))
	paint_divider(g, divider)
	var y := rect.position.y + 91.0
	if index == Book.INDUSTRIA:
		paint_fabrica(g,Rect2(Vector2(rect.position.x,y),Vector2(rect.size.x,343)))
		return
	if index == Book.CITY_CHAPTER and not Book.city_needs_purchase(g.data):
		paint_city_chapter(g, Rect2(Vector2(rect.position.x, y), Vector2(rect.size.x, 343.0)))
		return
	var note := "%s · %d m" % [Book.goal_text(chapter), chapter.meters]
	var reward: Vector2i = Economy.CHAPTER_REWARDS[index]
	var cemetery_step := int(g.cemetery_progress())
	var city_offer := index == Book.CITY_CHAPTER and Book.city_needs_purchase(g.data)
	if index == 0:
		if cemetery_step < Economy.CEMETERY_COMPLETE:
			note = "Missão %d de 5 · %s" % [cemetery_step + 1, Cemetery.TITLES[cemetery_step]]
			reward = Economy.CEMETERY_REWARDS[cemetery_step]
		else:
			note = "Cemitério concluído"
	elif index < int(g.data.story.cleared):
		reward = Vector2i.ZERO
	g.home_menu.label(g, note, Vector2(rect.position.x + 3, y), 27, IVORY, false, rect.size.x - 6, false, 4)
	var cards := Rect2(rect.position.x, y + 30.0, rect.size.x, 153.0)
	if index == 0:
		paint_cemetery_cards(g, cards, cemetery_step)
	elif city_offer:
		Decor.frame(g, cards, PLUM_TONE, Color("c38754"), true)
		HordeMarket.lock_icon(g.paint_target, cards.position + Vector2(38, 48), 0.96, GOLD)
		g.home_menu.label(g, "CIDADE DISPONÍVEL PARA COMPRA", cards.position + Vector2(63, 55), 25, GOLD, false, cards.size.x - 95)
		g.pages.lines(g, "Compre a Cidade no mapa para abrir este capítulo e incluí-la na rota do Modo Livre.",
			Rect2(cards.position + Vector2(26, 74), Vector2(cards.size.x - 52, 58)), 21, IVORY, false, 2)
	else:
		var gap := 13.0
		var width := (cards.size.x - 2 * gap) / Book.DIFFICULTIES.size()
		var cost := entry_energy(g, index)
		for level in Book.DIFFICULTIES.size():
			var card := Rect2(cards.position + Vector2(level * (width + gap), 0), Vector2(width, cards.size.y))
			paint_difficulty(g, card, level, cost, int(g.story.difficulty) == level)
	var bar := Rect2(cards.position.x + 3.0, cards.end.y + 19.0, cards.size.x - 6, 58.0)
	if reward != Vector2i.ZERO:
		paint_prize_bar(g, bar, reward)
	elif index < int(g.data.story.cleared):
		Decor.plaque(g, bar, "gaveta")
		g.gameplay_ui.glyph(g, "check", bar.position + Vector2(33, 28), 19, MINT)
		g.home_menu.label(g, "CAPÍTULO CONCLUÍDO", bar.position + Vector2(57, 36), 23, MINT, false, bar.size.x - 80)

func paint_fabrica(g, rect: Rect2) -> void:
	const F = Book.Fabrica
	var sel: int = g.story.fase_fabrica
	var feito: int = F.etapa(g.data)
	g.home_menu.label(g,"O SEGUNDO TURNO     ·     %d/3 FASES" % feito,rect.position,21,GOLD,false,rect.size.x)
	for i in 3:
		var box := Rect2(rect.position+Vector2(0,15+i*50),Vector2(rect.size.x,45))
		Decor.plaque(g,box,"selecionada" if sel == i else "gaveta")
		g.home_menu.label(g,"%02d   %s" % [i+1,F.TITULOS[i]],box.position+Vector2(20,30),21,IVORY if i<=feito else MUTED,false,box.size.x-85)
		if i < feito: g.gameplay_ui.glyph(g,"check",box.end-Vector2(31,22),19,MINT)
		if i > feito: HordeMarket.lock_icon(g.paint_target,box.end-Vector2(31,22),.57,MUTED)
		else: g.home_menu.register(g,box,"story_fabrica_%d" % i)
	g.pages.lines(g,F.MISSOES[sel],Rect2(rect.position+Vector2(4,173),Vector2(rect.size.x-8,49)),19,IVORY,false,2)
	var largura := (rect.size.x - 24.0) / 3.0
	for i in 3:
		Decor.button(g,Rect2(rect.position+Vector2(i*(largura+12),228),Vector2(largura,40)),Book.DIFFICULTIES[i],"story_level_%d"%i,19,"gold" if g.story.difficulty==i else "green")
	if feito < 3: paint_prize_bar(g,Rect2(rect.position+Vector2(3,279),Vector2(rect.size.x-6,55)),Economy.CHAPTER_REWARDS[2])

func paint_city_chapter(g, rect: Rect2) -> void:
	var selected: int = g.story.city_selection
	var completed := int(g.data.story.city_cleared)
	var chapter: Dictionary = Book.City.load_course(selected, g.story.difficulty)
	g.home_menu.label(g, "%d/%d FASES   ·   %s" % [completed, Book.City.STAGES.size(), chapter.objective],
		rect.position + Vector2(3, 0), 24, IVORY, false, rect.size.x - 6, false, 4)
	var width := (rect.size.x - 13.0) * 0.5
	for index in Book.City.STAGES.size():
		var level: Dictionary = Book.City.STAGES[index]
		var face := Rect2(rect.position + Vector2(float(index % 2) * (width + 13.0), 21.0 + 71.0 * (index >> 1)),
			Vector2(width, 63))
		var accessible := index <= completed
		Decor.plaque(g, face, "selecionada" if index == selected else "gaveta",
			Color.WHITE if accessible else Color("ab9cba"))
		var at := face.position + Vector2(30, 30)
		var tint: Color = level.tint if accessible else MUTED
		g.paint_target.draw_circle(at, 16.0, INK, true, -1.0, true)
		g.paint_target.draw_circle(at, 16.0, Color(tint, 0.75), false, 1.8, true)
		g.home_menu.label(g, str(index + 1), at + Vector2(0, 7), 21, tint)
		g.home_menu.label(g, str(level.name), face.position + Vector2(54, 26), 22,
			IVORY if accessible else MUTED, false, face.size.x - 91)
		g.home_menu.label(g, str(level.objective), face.position + Vector2(54, 48), 16,
			tint, false, face.size.x - 91)
		if index < completed:
			g.gameplay_ui.glyph(g, "check", Vector2(face.end.x - 22, at.y), 17, MINT)
		elif not accessible:
			HordeMarket.lock_icon(g.paint_target, Vector2(face.end.x - 22, at.y), 0.58, MUTED)
		if accessible:
			g.home_menu.register(g, face, "story_city_%d" % index)
	var brief := Rect2(rect.position + Vector2(3, 165), Vector2(rect.size.x - 6, 52))
	g.pages.lines(g, "%d m  ·  %s" % [chapter.meters, chapter.brief], brief, 19, IVORY, false, 2)
	var difficulty_width := (rect.size.x - 24.0) / Book.DIFFICULTIES.size()
	for index in Book.DIFFICULTIES.size():
		var control := Rect2(rect.position + Vector2(index * (difficulty_width + 12.0), 228.0),
			Vector2(difficulty_width, 40.0))
		Decor.button(g, control, Book.DIFFICULTIES[index], "story_level_%d" % index, 19,
			"gold" if g.story.difficulty == index else "green")
	if completed < Book.City.STAGES.size():
		paint_prize_bar(g, Rect2(rect.position + Vector2(3, 279),
			Vector2(rect.size.x - 6, 55)), Economy.CHAPTER_REWARDS[Book.CITY_CHAPTER])

func paint_divider(g, rect: Rect2) -> void:
	var center := rect.get_center()
	g.paint_target.draw_rect(rect, Color("a86433"))
	var span := Vector2(rect.size.x * 0.32, 0)
	g.paint_target.draw_line(center - span, center + span, GOLD, 1.7, true)
	var ornament := PackedVector2Array([center + Vector2(-8, 0), center + Vector2(0, -5),
		center + Vector2(8, 0), center + Vector2(0, 5)])
	g.paint_target.draw_colored_polygon(ornament, GOLD)

func paint_difficulty(g, rect: Rect2, level: int, cost: int, selected: bool) -> void:
	var colors := [Color("37675a"), Color("78542e"), Color("723849")]
	var lines := ["Menos perigos", "Ritmo padrão", "Mais perigos"]
	var tone: Color = colors[level]
	var action := "story_level_%d" % level
	var face := rect
	if g.pressed_button == action:
		face.position.y += 3.0
	var over := rect.has_point(g.get_local_mouse_position())
	var rim := GOLD if selected else Color("92667a")
	if selected:
		PropArt.light(g.paint_target, face.get_center(), face.size * 1.20,
			Color(GOLD, 0.20 + 0.045 * sin(float(g.ui_time) * 4.4)))
	Decor.frame(g, face, tone.darkened(0.62 if selected else 0.72), rim.lightened(0.10) if over else rim, selected)
	var banner := Rect2(face.position + Vector2(10, 12), Vector2(face.size.x - 20, 39))
	Decor.frame(g, banner, tone, tone.lightened(0.38))
	g.home_menu.label(g, Book.DIFFICULTIES[level], banner.get_center() + Vector2(0, 8), 26, IVORY, true, banner.size.x - 24, true, 3)
	var at := Vector2(face.get_center().x, face.position.y + 80)
	var cost_label := "%d ENERGIA" % cost if cost > 0 else "GRÁTIS"
	if cost > 0:
		PropArt.draw(g.paint_target, "energia", at - Vector2(65, 3), 25)
	g.home_menu.label(g, cost_label, at + Vector2(7 if cost > 0 else 0, 5), 22, GOLD, true, face.size.x - 35)
	paint_divider(g, Rect2(face.position + Vector2(23, 104), Vector2(face.size.x - 46, 2)))
	g.home_menu.label(g, lines[level], Vector2(at.x, face.end.y - 19), 18, IVORY, true, face.size.x - 25)
	g.home_menu.register(g, rect, action)

func paint_cemetery_cards(g, rect: Rect2, progress: int) -> void:
	Decor.frame(g, rect, PLUM_TONE, Color("ae8059"), true)
	var in_progress := progress < Economy.CEMETERY_COMPLETE
	var note: String = CEMETERY_BRIEFS[progress] if in_progress else "O Esqueleto e os novos cenários estão no Mercado."
	g.pages.lines(g, note, Rect2(rect.position + Vector2(23, 25), Vector2(rect.size.x - 46, 54)), 23, IVORY, false, 2)
	var span := minf(68.0, rect.size.x * 0.122)
	for step in Economy.CEMETERY_COMPLETE:
		var at := rect.position + Vector2(25 + step * (span + 7), 94)
		var tint := MINT if step < progress else (GOLD if step == progress else EDGE)
		g.paint_target.draw_rect(Rect2(at, Vector2(span, 5)), tint)
	if in_progress:
		g.home_menu.label(g, "A missão iniciada pode ser retomada grátis.", rect.position + Vector2(24, 130), 17, MUTED, false, rect.size.x - 48)

func paint_prize_bar(g, rect: Rect2, reward: Vector2i) -> void:
	Decor.plaque(g, rect, "selecionada")
	var tag := Rect2(rect.position + Vector2(11, 8), Vector2(rect.size.x * 0.51 - 14, rect.size.y - 16))
	Decor.frame(g, tag, Color("31564b"), Color("8cab94"))
	g.home_menu.label(g, "PRÊMIO DA PRIMEIRA VITÓRIA", tag.get_center() + Vector2(0, 7), 22, IVORY, true, tag.size.x - 24)
	var coin := Vector2(rect.position.x + rect.size.x * 0.585, rect.get_center().y)
	var eye := Vector2(rect.position.x + rect.size.x * 0.809, rect.get_center().y)
	g.scenery.sprite(g.paint_target, g.art.items[1], coin, 36.0)
	g.hub.eye(g, eye, 32.0)
	g.home_menu.label(g, HordeMarket.amount(reward.x), coin + Vector2(27, 8), 30, GOLD, false, rect.size.x * 0.15)
	g.home_menu.label(g, HordeMarket.amount(reward.y), eye + Vector2(27, 8), 28, Color("e1c1ff"), false, rect.size.x * 0.122)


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
	var time := float(g.ui_time)
	var now := Book.time_now()
	var ready := Book.daily_available(g.data.story, now)
	var balance := int(g.data.eyes)
	var energy := int(g.data.story.energy)
	var canvas: Node2D = g.paint_target
	g.buttons.clear()
	canvas.draw_rect(view, Color(0.035, 0.018, 0.054, 0.69))
	var width := minf(view.size.x - 60.0, 906.0)
	var box := Rect2(center - Vector2(width * 0.5, 275), Vector2(width, 550))
	Decor.frame(g, box, Color("42334f"), Color("dab16d"), true)
	var head := Rect2(box.position + Vector2(79, 33), Vector2(box.size.x - 158, 55))
	Decor.plaque(g, head, "selecionada")
	var charm := head.position + Vector2(24, 27)
	PropArt.light(canvas, charm, Vector2(96, 96), Color(GOLD, 0.37 + 0.08 * sin(time * 4.0)))
	PropArt.draw(canvas, "energia", charm, 70, Color.WHITE, sin(time * 2.6) * 0.035)
	g.home_menu.label(g, "ENERGIA DA HISTÓRIA", head.get_center() + Vector2(9, 9), 34, IVORY, true, head.size.x - 75, true, 3)
	var totals := Rect2(head.position.x, head.end.y + 19, head.size.x, 53)
	Decor.plaque(g, totals, "gaveta")
	var left_counter := totals.position + Vector2(31, 28)
	var right_counter := Vector2(totals.get_center().x + 34, left_counter.y)
	PropArt.draw(canvas, "energia", left_counter, 29)
	g.hub.eye(g, right_counter, 27)
	g.home_menu.label(g, "%s ENERGIA%s" % [HordeMarket.amount(energy), "" if energy == 1 else "S"],
		left_counter + Vector2(23, 7), 24, GOLD, false, totals.size.x * 0.42)
	g.home_menu.label(g, "%s DIAMANTE%s" % [HordeMarket.amount(balance), "" if balance == 1 else "S"],
		right_counter + Vector2(24, 7), 23, IVORY, false, totals.size.x * 0.40)
	var gap := 22.0
	var card_w := (box.size.x - 74.0 - gap) * 0.5
	var daily := Rect2(box.position.x + 37, totals.end.y + 20, card_w, 253)
	var paid := Rect2(daily.end.x + gap, daily.position.y, card_w, daily.size.y)
	paint_refill_card(g, daily, "RESGATE DIÁRIO", Color("385955"), Color("84b5a0"))
	paint_refill_card(g, paid, "RECARGA", Color("664e35"), Color("c4a268"))
	g.home_menu.label(g, "+%d ENERGIAS GRÁTIS" % Economy.DAILY_ENERGY, daily.get_center() + Vector2(0, -25), 25, GOLD, true, daily.size.x - 34)
	g.home_menu.label(g, "+%d ENERGIAS" % Economy.REFILL_ENERGY, paid.get_center() + Vector2(13, -25), 25, GOLD, true, paid.size.x - 34)
	PropArt.draw(canvas, "energia", paid.get_center() + Vector2(-109, -35), 32)
	var daily_button := Rect2(daily.position.x + 30, daily.position.y + 129, card_w - 60, 54)
	var refill_button := Rect2(paid.position.x + 30, paid.position.y + 129, card_w - 60, 54)
	Decor.button(g, daily_button, "RESGATAR +%d" % Economy.DAILY_ENERGY if ready else "RESGATADO HOJE",
		"story_claim" if ready else "", 22, "green" if ready else "disabled")
	var allowed := balance >= Economy.REFILL_COST and energy <= Economy.MAX_BALANCE - Economy.REFILL_ENERGY
	Decor.button(g, refill_button, "COMPRAR POR %d DIAMANTES" % Economy.REFILL_COST if allowed else "%d DIAMANTES" % Economy.REFILL_COST,
		"story_refill_confirm" if allowed else "", 21, "gold" if allowed else "disabled")
	if not ready:
		g.home_menu.label(g, "Próximo resgate em " + Economy.daily_countdown(now, Economy.local_offset()),
			daily.get_center() + Vector2(0, 87), 18, MINT, true, daily.size.x - 34)
	if not allowed:
		var reason := "Diamantes insuficientes" if balance < Economy.REFILL_COST else "Energia no limite"
		g.home_menu.label(g, reason, paid.get_center() + Vector2(0, 85), 18, MUTED, true, paid.size.x - 34)
	Decor.button(g, Rect2(center.x - 111, box.end.y - 65, 222, 47), "VOLTAR", "story_refill_cancel", 22)
	if g.toast_left > 0.0:
		var response := Rect2(box.end.x - 277, box.end.y - 62, 239, 42)
		Decor.plaque(g, response, "selecionada")
		g.home_menu.label(g, str(g.toast), response.get_center() + Vector2(0, 6), 17, GOLD, true, response.size.x - 22)

func paint_refill_card(g, rect: Rect2, title: String, tone: Color, rim: Color) -> void:
	Decor.frame(g, rect, Decor.PLUM, rim)
	var bar := Rect2(rect.position + Vector2(18, 14), Vector2(rect.size.x - 36, 38))
	Decor.frame(g, bar, tone, rim)
	g.home_menu.label(g, title, bar.get_center() + Vector2(0, 7), 23, IVORY, true, bar.size.x - 24, true)


func paint_hud(g) -> void:
	var chapter: Dictionary = g.story.current_course(g.runner)
	var view: Rect2 = g.full_rect()
	if int(g.story.city_attempt) >= 0:
		paint_city_hud(g, view, chapter)
		return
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

func paint_city_hud(g, view: Rect2, chapter: Dictionary) -> void:
	if g.runner.sinal.ativo:
		g.telhados.hud(g,view)
		return
	if g.torre.ligada:
		g.torre.arte.hud_rota(g,view)
		return
	var phase: int = g.story.city_attempt + 1
	var panel := Rect2(view.position.x + 28, view.end.y - 84.0, 410.0, 64.0)
	var value := mini(Book.tally(g.runner, chapter), int(chapter.target))
	var tint: Color = chapter.tint
	g.panel(panel, Color("191327ef"), Color(tint, 0.72), 10, 2, false)
	g.home_menu.label(g, "01   /   SUBESTAÇÃO" if g.torre.ligada else "FASE %d/%d  ·  %s" % [phase, Book.City.STAGES.size(), str(chapter.name).to_upper()],
		panel.position + Vector2(14, 23), 17, tint, false, panel.size.x - 28)
	g.home_menu.label(g, "%s  %d/%d" % [chapter.counter, value, chapter.target], panel.position + Vector2(14, 48),
		19, MINT if value == int(chapter.target) else IVORY, false, 232)
	var progress := "%d / %d m" % [mini(g.runner.distance(), int(chapter.meters)), chapter.meters]
	if chapter.get("tower_route", false) or chapter.get("avenue_run", false):
		progress = "TÚNEIS %d/%d" % [Book.City.tunnels_crossed(g.runner), Book.City.TOWER_TUNNELS]
	g.home_menu.label(g, progress,
		Vector2(panel.end.x - 66, panel.position.y + 47), 16, IVORY, true, 104)
	g.progress_bar(Rect2(panel.position + Vector2(13, 54), Vector2(panel.size.x - 26, 4)),
		clampf(float(g.runner.distance()) / float(chapter.meters), 0.0, 1.0), tint)

func paint_exit(g) -> void:
	if g.torre.ligada:return
	if g.runner.area() == MonsterCatalog.VALE_ANOMALIAS:
		return
	var chapter: Dictionary = g.story.current_course(g.runner)
	var finish := float(chapter.meters) * 30.0
	if chapter.get("tower_route", false) or chapter.get("avenue_run", false):
		var passage: Dictionary = g.runner.tunnels[-1]
		finish = float(passage.entry) + float(passage.length)
	var x := HordeRun.ANCHOR + finish - float(g.runner.world_px)
	if x < g.scenery.view_left - 80.0 or x > g.scenery.view_right + 80.0:
		return
	if int(g.story.city_attempt) >= 0:
		CityArt.paint_exit(g, chapter, x, Book.tally(g.runner, chapter) >= int(chapter.target))
		return
	var foot := Vector2(x, g.runner.ground_y(x))
	var c: Node2D = g.paint_target
	c.draw_line(foot, foot - Vector2(0, 126), Color("15101f"), 7.0, true)
	c.draw_line(foot - Vector2(0, 5), foot - Vector2(0, 122), GOLD, 2.0, true)
	var r := Rect2(foot - Vector2(53, 124), Vector2(106, 37))
	g.panel(r, Color("2d2242"), GOLD, 8, 2)
	g.home_menu.label(g, "SAÍDA", r.get_center() + Vector2(0, 7), 21, IVORY)

func paint_result(g) -> void:
	var chapter: Dictionary = g.story.current_course(g.runner)
	var result: Dictionary = g.story.outcome
	var won := bool(result.won)
	var city_step: int = g.story.city_attempt
	if result.has("etapa") and not won:
		var info := "%d m     ·     %d túneis    ·    %d/3" % [result.distance, result.tuneis, result.goal]
		checkpoint(g,"A HORDA CAIU",Book.Fabrica.TITULOS[result.etapa],Book.Fabrica.MISSOES[result.etapa], info,
			Vector2i.ZERO,false,false,"TENTAR DE NOVO","story_continue","",bool(result.get("save_pending",false)))
		return
	if result.has("medals"):
		preload("res://scripts/avenue_challenges.gd").result(g, result)
		return
	var details := "%d / %d m  ·  %s  %d/%d" % [result.distance, chapter.meters, Book.goal_text(chapter), result.goal, chapter.target]
	if result.has("etapa"): details = "%d m   ·   %d túneis   ·   3 fases" % [result.distance, result.tuneis]
	if result.get("resgate",false):details="%d voltas  ·  3 trancas  ·  %d na horda  ·  Lia resgatada" % [result.voltas,result.survivors.size()]
	if city_step >= 0 and (city_step < Book.City.FINAL or not won):
		var summary := str(chapter.ending) if won else "Cumpra o objetivo e chegue à saída com a horda."
		if result.has("telhados"):
			summary = "O Vigia desliga o rádio. A voz continua. Vem da subestação." if won else "Acenda três antenas e chegue ao fim com cinco integrantes."
			details = "%d/4 antenas  ·  %d na horda  ·  %d/3 fitas  ·  %d/4 extras" % [result.goal,result.horda,result.fitas,(String.num_int64(result.telhados,2)).count("1")]
		var titulo:="FASE %d CONCLUÍDA" % (city_step + 1) if won else "TENTATIVA ENCERRADA"
		if result.get("no_canal",false):
			titulo="FASE FALHOU"
			summary="O guardião escapou com a torre. Desvie dos ataques e salte quando a janela acender." if result.eco_perdido else "A horda caiu no canal. Pule as brasas e fique no chão quando o raio vier por cima."
			var contagem:="1 erro" if result.recuos==1 else "%d erros" % result.recuos
			details="Eco da Torre   %d/%d     ·     %s     ·     %d m" % [result.eco,result.meta_eco,contagem,result.distance]
		checkpoint(g, titulo,
			str(chapter.name), summary, details, Vector2i.ZERO, won, false,
			"PRÓXIMA FASE" if won else "TENTAR DE NOVO", "story_continue", "",
			bool(result.get("save_pending", false)))
		if result.has("telhados"):
			var meio:Vector2=g.full_rect().get_center()
			var metas:=["4 ANTENAS","20 NA HORDA","SEM SER PEGO","3 FITAS"]
			for i in metas.size():
				var feito:bool=(int(result.telhados) & (1 << i))!=0
				var tom:=MINT if feito else MUTED
				var centro:=meio+Vector2(-264.+176.*i,72.)
				var caixa:=Rect2(centro-Vector2(84,18),Vector2(168,36))
				g.panel(caixa,Color("153030") if feito else INK,Color(tom,.6),7,1.5,false)
				var ponto:=centro-Vector2(68,0)
				if feito:
					g.paint_target.draw_polyline(PackedVector2Array([ponto+Vector2(-6,0),ponto+Vector2(-2,5),ponto+Vector2(7,-5)]),tom,3.,true)
				else:
					g.paint_target.draw_circle(ponto,5.,tom,false,1.5,true)
				g.home_menu.label(g,metas[i],centro+Vector2(9,6),16,tom,true,132)
		return
	var all_clear: bool = won and g.story.attempt == Book.CHAPTERS.size() - 1
	var title := "MUNDO 1 CONCLUÍDO" if all_clear else "CAPÍTULO CONCLUÍDO" if won else "TENTATIVA ENCERRADA"
	var body: String = chapter.ending if won else "Chegue à saída com as duas metas cumpridas."
	var cost := 0 if all_clear else Book.entry_cost(g.data, "chapter_pass", g.story.attempt + int(won), int(g.data.story.cleared))
	var call := "VOLTAR AOS CAPÍTULOS" if all_clear else continuation_label(cost, won)
	if result.has("etapa") and g.has_meta("previa_cap3"): call = "ESCOLHER FASE"
	if won and not bool(result.get("save_pending", false)):
		var caption := str(Book.CHAPTERS[g.story.attempt].name)
		chapter_victory(g, int(g.story.attempt) + 1, caption, body, result.get("reward", Vector2i.ZERO),
			call, "story_continue")
		return
	checkpoint(g, title, str(chapter.name), body, details, result.get("reward", Vector2i.ZERO), won, won and not all_clear,
		call, "story_continue", "", bool(result.get("save_pending", false)))

func mission_victory(g, objective: String, next: String, reward: Vector2i, action: String,
		cost: int, pending: bool) -> void:
	var view: Rect2 = g.full_rect()
	var canvas: Node2D = g.paint_target
	var center := view.get_center().x
	var time := float(g.ui_time)
	var age := maxf(0.0, time - shown_at)
	var top := view.position.y
	canvas.draw_rect(view, Color(0.041, 0.015, 0.078, 0.27 + smoothstep(0.0, 0.6, age) * 0.17))
	PropArt.light(canvas, view.get_center() - Vector2(0, 20), Vector2(990, 660), Color("1a102578"))
	var rise := 15.0 * (1.0 - smoothstep(0.0, 0.51, age))
	var pulse := smoothstep(0.02, 0.32, age)
	var pop := sin(smoothstep(0.03, 0.75, age) * PI) * 5.0
	Decor.seal(g, Vector2(center, top + 111 + rise), (49.0 + pop) * maxf(0.50, pulse), time, pulse)
	var intro := smoothstep(0.12, 0.50, age)
	if intro > 0.025:
		g.home_menu.label(g, "MISSÃO CONCLUÍDA", Vector2(center, top + 223 + rise), 58,
			Color(IVORY, intro), true, view.size.x - 90, true, 6)
		g.home_menu.label(g, objective, Vector2(center, top + 264 + rise), 32,
			Color(MINT, intro), true, view.size.x - 100, false, 4)
		var title_line := Vector2(center, top + 253 + rise)
		for side in [-1.0, 1.0]:
			canvas.draw_line(title_line + Vector2(side * 203, 0), title_line + Vector2(side * 328, 0), Color(GOLD, intro * 0.72), 2.0, true)
	if reward != Vector2i.ZERO:
		var award := Rect2(center - 285, top + 306, 570, 104)
		var reveal := smoothstep(0.46, 0.74, age)
		if reveal > 0.02:
			award.position.y += (1.0 - reveal) * 14.0
			Decor.plaque(g, award, "gaveta", Color(1, 1, 1, reveal))
			for index in 2:
				var step := smoothstep(0.63 + index * 0.22, 0.90 + index * 0.22, age)
				paint_victory_award(g, Rect2(award.position + Vector2(index * 283, 5), Vector2(283, 94)),
					int(reward[index]), index != 0, step, true)
			canvas.draw_line(award.get_center() - Vector2(0, 35), award.get_center() + Vector2(0, 35), Color("9c724c"), 2, true)
	var saved := Vector2(center, top + 453)
	if age >= 1.02:
		if not pending:
			g.gameplay_ui.glyph(g, "check", saved - Vector2(78, 7), 18, MINT)
		g.home_menu.label(g, "Salvamento pendente" if pending else "Progresso salvo", saved, 21,
			GOLD if pending else MINT, true, 480, false, 3)
	var next_row := Rect2(center - 304, view.end.y - 188, 608, 55)
	Decor.plaque(g, next_row, "gaveta")
	g.home_menu.label(g, "A seguir: " + next, next_row.get_center() + Vector2(0, 9), 25, IVORY, true, next_row.size.x - 36, false, 4)
	var footer := view.end.y - 98
	Decor.button(g, Rect2(center - 304, footer, 227, 57), "MAIS TARDE", "story_stop", 23)
	Decor.button(g, Rect2(center - 61, footer, 365, 57), continuation_label(cost, true), action, 26, "gold")

func paint_victory_award(g, rect: Rect2, value: int, gem: bool, shown: float, horizontal := false) -> void:
	if shown < 0.025 or value <= 0:
		return
	var center := rect.get_center()
	var at := rect.position + Vector2(rect.size.x * 0.20, rect.size.y * 0.50)
	var tone := Color("e1b4ff") if gem else GOLD
	PropArt.light(g.paint_target, at, Vector2(90, 81), Color(tone, 0.27 * shown))
	if gem:
		g.hub.eye(g, at, 46.0 * shown)
	else:
		g.scenery.sprite(g.paint_target, g.art.items[1], at, 54.0 * shown)
	var labels := center + Vector2(25.0 if horizontal else 19.0, 0.0)
	var total := int(round(lerpf(0, float(value), shown)))
	g.home_menu.label(g, "+" + HordeMarket.amount(total), labels + Vector2(0, 1), 38,
		Color(tone, shown), true, rect.size.x * 0.58, true, 4)
	var detail := ("DIAMANTE" if value == 1 else "DIAMANTES") if gem else ("MOEDA" if value == 1 else "MOEDAS")
	g.home_menu.label(g, detail, labels + Vector2(0, 27), 18, Color(IVORY, shown), true, rect.size.x * 0.61, false, 3)

func chapter_victory(g, chapter: int, subtitle: String, message: String, reward: Vector2i,
		primary: String, action: String, market_action := "", tunnel: Texture2D = null) -> void:
	var view: Rect2 = g.full_rect()
	var center := view.get_center().x
	var top := view.position.y
	var time := float(g.ui_time)
	var age := maxf(0.0, time - shown_at)
	var canvas: Node2D = g.paint_target
	if tunnel != null:
		paint_tunnel_scene(g, view, tunnel, age, time)
	else:
		canvas.draw_rect(view, Color("1a122855"))
	shade(canvas, Rect2(view.position, Vector2(view.size.x, 177)), Color("130c20dc"), Color("130c2000"))
	shade(canvas, Rect2(view.position.x, view.end.y - 197, view.size.x, 197), Color("10071900"), Color("100719ef"))
	var complete := chapter == Book.CHAPTERS.size()
	var title := "MUNDO 1 CONCLUÍDO" if complete else "CAPÍTULO %d CONCLUÍDO" % chapter
	var offset := 15.0 * (1.0 - smoothstep(0.12, 0.52, age))
	var head := Rect2(center - 351, top + 34 - offset, 702, 77)
	PropArt.light(canvas, head.get_center(), Vector2(754, 160), Color("eea74c3a"))
	Decor.plaque(g, head, "selecionada")
	g.home_menu.label(g, title, head.get_center() + Vector2(0, 13), 47, GOLD, true, 660, true, 5)
	var strip := Rect2(center - 222, head.end.y + 1, 444, 38)
	Decor.plaque(g, strip, "gaveta")
	g.home_menu.label(g, subtitle, strip.get_center() + Vector2(0, 8), 24, IVORY, true, 404, false, 3)
	if reward != Vector2i.ZERO:
		for index in 2:
			var shown := smoothstep(0.57 + index * 0.31, 0.92 + index * 0.31, age)
			if shown < 0.025 or int(reward[index]) <= 0:
				continue
			var card := Rect2(view.position + Vector2(36.0 - (1.0 - shown) * 22.0, 211 + index * 117), Vector2(250, 103))
			Decor.plaque(g, card, "gaveta", Color(1, 1, 1, shown))
			g.home_menu.corners(g, card, Color("c89049"))
			paint_victory_award(g, card, int(reward[index]), index != 0, shown)
	var ribbon := Rect2(center - 350, view.end.y - 190, 700, 72)
	Decor.plaque(g, ribbon, "selecionada")
	var tag := ribbon.grow(-9)
	if tunnel != null:
		var thumbnail := Rect2(ribbon.position + Vector2(12, 10), Vector2(208, ribbon.size.y - 20))
		var sample := tunnel.get_size()
		canvas.draw_texture_rect_region(tunnel, thumbnail, Rect2(sample * Vector2(0.435, 0.22), sample * Vector2(0.48, 0.28)))
		tag.position.x += 211
		tag.size.x -= 211
	Decor.frame(g, tag, Color("284e3f"), Color("a6bc81"))
	g.home_menu.label(g, message, tag.get_center() + Vector2(0, 9), 26, MINT, true, tag.size.x - 24, false, 4)
	var y := view.end.y - 96
	var left := center - 488
	Decor.button(g, Rect2(left, y, 243, 61), "MAIS TARDE", "story_stop", 23)
	if not market_action.is_empty():
		Decor.button(g, Rect2(left + 259, y, 255, 61), "VER MERCADO", market_action, 24, "green")
	var main_x := left + (530 if not market_action.is_empty() else 259)
	Decor.button(g, Rect2(main_x, y - 4, center + 488 - main_x, 68), primary, action, 32, "gold")

func paint_tunnel_scene(g, view: Rect2, tunnel: Texture2D, age: float, time: float) -> void:
	var canvas: Node2D = g.paint_target
	var zoom := smoothstep(0.0, 3.2, age) * 0.058
	var dimensions := tunnel.get_size()
	var fit := maxf(view.size.x / dimensions.x, view.size.y / dimensions.y)
	var size := dimensions * fit * (1.0 + zoom)
	var camera := Rect2(view.position - (size - view.size) * Vector2(0.57, 0.34), size)
	canvas.draw_texture_rect(tunnel, camera, false)
	var lamps: Array[Vector2] = [Vector2(0.306, 0.311), Vector2(0.92, 0.191), Vector2(0.524, 0.459),
		Vector2(0.585, 0.507), Vector2(0.641, 0.53), Vector2(0.832, 0.465), Vector2(0.887, 0.408)]
	for index in lamps.size():
		var lamp := camera.position + camera.size * lamps[index]
		var wake := smoothstep(0.18 + index * 0.19, 0.50 + index * 0.19, age)
		Decor.lamp(canvas, lamp, 86.0 if index < 2 else 35.0, time + index * 0.37, wake)
		if wake < 0.96:
			PropArt.light(canvas, lamp, Vector2(115, 152) if index < 2 else Vector2(49, 62), Color("1b0e34", (1.0 - wake) * 0.94))
	var formation: Array[int] = g.city_arrival.formation()
	var shown := mini(formation.size(), 8)
	for index in range(shown - 1, -1, -1):
		var distance := smoothstep(0.0, 4.0 + index * 0.14, maxf(0, age - index * 0.12))
		var depth := clampf(0.06 + distance * 0.65 + index * 0.045, 0.0, 0.90)
		var spread := float(index % 3) * 0.044
		var route_start := Vector2(0.326 + spread, 0.746 - index * 0.015)
		var route_end := Vector2(0.762 - spread * 0.17, 0.577 + spread * 0.22)
		var point := camera.position + camera.size * route_start.lerp(route_end, depth)
		var height := lerpf(151.0, 44.0, depth)
		PropArt.light(canvas, point + Vector2(0, 3), Vector2(height * 0.70, 12), Color("180827b7"))
		g.actor.paint(canvas, formation[index], point, height, age * 1.35 + index * 0.24,
			"run" if age < 4.0 else "idle", time, 0, Color("e0bed0"))
	Decor.motes(canvas, Rect2(view.position + Vector2(view.size.x * 0.28, 137), Vector2(view.size.x * 0.56, 373)),
		time, Color("ffcd8a7a"), 23)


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
