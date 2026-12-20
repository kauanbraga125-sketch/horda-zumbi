extends RefCounted
const Catalog = preload("res://scripts/bird_catalog.gd")
const Workshop = preload("res://scripts/aviary_workshop.gd")
const Hatching = preload("res://scripts/aviary_hatching.gd")
const Fusion = preload("res://scripts/aviary_fusion.gd")
const CRATE_TIME := 2.03
const EGG_BREAK_TIME := 1.52
const FUSION_TIME := 4.65
const REVEAL_READY := 0.70
const FUSION_CUES := [[0.23, "power_warning", -24], [0.48, "ritual_fill", -20], [0.73, "perk", -17]]
const EGG_TITLES := ["OVO CLÁSSICO", "OVO SUPER", "OVO HIPER", "OVO ULTRA", "OVO LENDÁRIO"]
const COLLECTION_COLUMNS := 2
const NO_TOUCH := -2
const SHORT = ["Moedas extras nos Perfects","Avisa quando há perigo","Sabota ameaças no caminho","Última chance • Traz %d monstros de volta","Compra a Rua • Toque com o cofre cheio","Bicada • 20% bomba · 2% veículo","Pulo no Susto • Salva 1 monstro","Câmera lenta • Mais tempo para reagir","Bora, tropa! • Força ×2 por 3 s","+%d s nos bônus • Avisa quando vão acabar","Bônus Engarrafado • Guarda até 3","Horda de Cinema • %d reforços a cada %d s","Rebate tiros • Até 2 viagens","Quatro balões • Bônus variados","Ponte na névoa • 10 s","Carrinhos protegidos • Turbo","Cópia defeituosa • 1 por partida","Nove poderes • Pacto do Olho e Dinheiro Vivo","Titã de Papel • Pista, tinta e recrutas","Mais 3 moedas por fileira perfeita"]
var art = preload("res://scripts/aviary_art.gd").new()
var workshop := Workshop.new()
var hatching := Hatching.new()
var machine := Fusion.new()
var choosing_nest := -1
var selected = 0
var quality := -1
var page = "collection"
var fusion_inputs = ["",""]
var from = "market"
var age = 0.0
var reveal_sound = false
var chest_chime := false
var fusion_cue := 0
var equip_left = [0.0,0.0]
var collection_clip: Control
var collection_canvas: Node2D
var collection: Dictionary = {}
var scroll := 0.0
var scroll_limit := 0.0
var focus_selected := false
var touch_id := NO_TOUCH
var touch_start := Vector2.ZERO
var touch_last := Vector2.ZERO
var touch_action := ""
var touch_moved := false

func attach(g) -> void:
	workshop.attach(g)
	collection_clip = Control.new()
	collection_clip.clip_contents = true
	collection_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	collection_clip.hide()
	g.add_child(collection_clip)
	collection_canvas = Node2D.new()
	collection_clip.add_child(collection_canvas)
	collection_canvas.draw.connect(draw_collection.bind(g))

func hide_collection() -> void:
	if is_instance_valid(collection_clip):
		collection_clip.hide()
	touch_id = NO_TOUCH

func open(g) -> void:
	if not Catalog.has_access(g.data):
		g.open_market(4)
		return
	from = "market" if g.screen=="market" else "home"
	if g.lab_active:g.leave_lab()
	page = "collection"
	fusion_inputs = ["", ""]
	choosing_nest = -1
	var first := str(Catalog.equipped_slots(g.data)[0])
	selected = maxi(0, Catalog.IDS.find(first))
	quality = maxi(0, Catalog.tier(Catalog.IDS[selected]))
	age = 0.0
	reveal_sound = false
	chest_chime = false
	fusion_cue = 0
	scroll = 0.0
	focus_selected = true
	g.change_screen("birds")

func stage(g) -> String:
	var pending: Dictionary = g.data.get("bird_pending",{})
	return str(pending.get("stage","reveal" if int(pending.get("taps",0))>=3 else "egg"))

func fusion_choices(g) -> Array:
	return fusion_inputs if page=="fusion" else Catalog.fusion_pair(g.data,Catalog.IDS[selected])

func open_fusion(g) -> void:
	page = "fusion"
	choosing_nest = -1
	fusion_inputs = Catalog.fusion_pair(g.data, Catalog.IDS[selected])
	scroll = 0.0
	focus_selected = false
	touch_id = NO_TOUCH

func choose_fusion(id: String) -> void:
	var current = fusion_inputs.find(id)
	if current>=0:fusion_inputs[current] = ""
	elif str(fusion_inputs[0]).is_empty():fusion_inputs[0] = id
	else:fusion_inputs[1] = id

func transition(g,value: String) -> bool:
	var before = g.data.duplicate(true)
	g.data.bird_pending.stage = value
	if value=="reveal":Catalog.unlock_receipt(g.data)
	if not g.save_game():g.data = before;age = 0;g.show_toast("NÃO FOI POSSÍVEL SALVAR. TENTE NOVAMENTE.",3);return false
	age = 0;return true

func update(g,dt: float) -> void:
	if g.screen in ["home","birds","market","developer"]:art.warm_step()
	workshop.sync(g)
	if g.screen != "birds":
		return
	age += dt
	for i in range(2):equip_left[i] = maxf(0,float(equip_left[i])-dt)
	var pending: Dictionary = g.data.get("bird_pending",{})
	if pending.is_empty():return
	match stage(g):
		"crate":
			if not chest_chime and age >= 0.53:
				chest_chime = true
				g.sound.play("ritual_fill", -24)
			if age >= CRATE_TIME:
				transition(g, "egg")
		"egg_break":
			if age >= EGG_BREAK_TIME:
				transition(g, "reveal")
		"fusion":
			if fusion_cue < FUSION_CUES.size() and age >= FUSION_TIME * FUSION_CUES[fusion_cue][0]:
				var cue: Array = FUSION_CUES[fusion_cue]
				g.sound.play(cue[1], cue[2])
				fusion_cue += 1
			if age >= FUSION_TIME:
				transition(g, "reveal")
		"reveal":
			if age >= 0.14 and not reveal_sound:
				reveal_sound = true
				g.sound.play("egg_hatch", -14)

func transaction(g,fusion: bool) -> void:
	var before = g.data.duplicate(true)
	var receipt = Catalog.fuse(g.data,str(fusion_inputs[0]),str(fusion_inputs[1])) if fusion else Catalog.roll(g.data,g.reward_rng)
	if receipt.is_empty():g.sound.play("ui_denied");g.show_toast("ESCOLHA DUAS ESPÉCIES DIFERENTES COM 3 BARRAS." if fusion else "VOCÊ PRECISA DE 30 DIAMANTES.",2);return
	if not g.save_game():g.data = before;g.show_toast("NÃO FOI POSSÍVEL SALVAR. TENTE NOVAMENTE.",3);return
	age = 0.0
	reveal_sound = false
	chest_chime = false
	fusion_cue = 0
	g.sound.play("ritual_fill" if fusion else "buy", -20)

func strike(g, counter: String, next_stage: String, sound_key: String, final_sound: String) -> void:
	var pending: Dictionary = g.data.bird_pending
	var taps := int(pending.get(counter, 0))
	if taps >= Catalog.OPEN_TAPS:
		return
	var original: Dictionary = g.data.duplicate(true)
	var broken := taps + 1 == Catalog.OPEN_TAPS
	pending[counter] = taps + 1
	if broken:
		pending.stage = next_stage
	if not g.save_game():
		g.data = original
		g.show_toast("NÃO FOI POSSÍVEL SALVAR. TENTE NOVAMENTE.", 2)
		return
	age = 0.0
	g.sound.play(final_sound if broken else sound_key, -15)

func acknowledge(g) -> bool:
	if stage(g) != "reveal" or age < REVEAL_READY:
		return false
	var before = g.data.duplicate(true);var pending: Dictionary = g.data.bird_pending.duplicate(true)
	Catalog.unlock_receipt(g.data);g.data.bird_pending = {}
	if not g.save_game():g.data = before;return false
	selected = maxi(0,Catalog.IDS.find(str(pending.get("id",""))))
	page = "collection"
	choosing_nest = -1
	quality = Catalog.tier(Catalog.IDS[selected])
	fusion_inputs = ["", ""]
	scroll = 0.0
	focus_selected = true
	age = 0
	return true

func action(g,value: String) -> bool:
	if value == "birds_open":
		g.sound.play("ui_confirm")
		open(g)
		return true
	if value == "bird_access_buy":
		if g.screen != "market" or g.market.category != 4 or Catalog.has_access(g.data):
			return true
		if g.market_denies(Catalog.Economy.aviary(g.data)):
			return true
		var before: Dictionary = g.data.duplicate(true)
		if Catalog.buy_access(g.data):
			g.commit_market(before, "Aves Malditas liberadas.")
		else:
			g.market_denies("Faltam diamantes.")
		return true
	if g.screen!="birds":return false
	if not g.data.bird_pending.is_empty():
		if value=="back":g.sound.play("ui_back");g.change_screen(from);return true
		var current := stage(g)
		if current == "lock" and value == "bird_lock":
			strike(g, "lock_taps", "crate", "metal_push", "glass_break")
		elif current == "egg" and value == "bird_tap":
			strike(g, "taps", "egg_break", "egg_crack", "egg_crack")
		elif value == "bird_done":
			acknowledge(g)
		return true
	if value.begins_with("bird_quality_"):
		var rarity := int(value.trim_prefix("bird_quality_"))
		quality = -1 if quality == rarity else rarity
		scroll = 0.0
		focus_selected = quality >= 0
		if quality >= 0 and Catalog.tier(Catalog.IDS[selected]) != quality:
			for id in Catalog.COLLECTION_ORDER:
				if Catalog.tier(id) == quality:
					selected = Catalog.IDS.find(id)
					break
		g.sound.play("ui_confirm")
		return true
	if value.begins_with("bird_select_"):
		selected = clampi(int(value.trim_prefix("bird_select_")), 0, Catalog.IDS.size() - 1)
		var id: String = Catalog.IDS[selected]
		if page == "fusion":
			if Catalog.fusion_eligible(g.data, id):
				choose_fusion(id)
		elif choosing_nest >= 0:
			if str(Catalog.equipped_slots(g.data)[choosing_nest]) == id:
				g.show_toast("ESTA AVE JÁ ESTÁ NESTE NINHO.", 2)
				return true
			if equip(g, id, choosing_nest):
				choosing_nest = -1
			return true
		g.sound.play("ui_confirm")
		return true
	if value.begins_with("bird_nest_"):
		var slot := int(value.trim_prefix("bird_nest_"))
		if slot in [0, 1]:
			pick_nest(g, slot)
		return true
	if value.begins_with("bird_remove_"):
		var slot := int(value.trim_prefix("bird_remove_"))
		if slot in [0, 1] and equip(g, str(Catalog.equipped_slots(g.data)[slot]), slot):
			choosing_nest = -1
		return true
	if value.begins_with("bird_equip_"):
		equip(g, Catalog.IDS[selected], int(value.trim_prefix("bird_equip_")))
		return true
	match value:
		"back":
			choosing_nest = -1
			g.sound.play("ui_back")
			g.change_screen(from)
		"bird_collection":
			if page != "collection":
				page = "collection"
				scroll = 0.0
				focus_selected = false
				touch_id = NO_TOUCH
				g.sound.play("ui_confirm")
		"bird_fusion":
			if page != "fusion":
				open_fusion(g)
				g.sound.play("ui_confirm")
		"bird_draw":
			choosing_nest = -1
			transaction(g, false)
		"bird_fuse":
			if page == "fusion":
				transaction(g, true)
	return true

func equip(g, id: String, slot: int) -> bool:
	if slot not in [0, 1]:
		return false
	var before: Dictionary = g.data.duplicate(true)
	if not Catalog.equip(g.data, id, slot):
		g.sound.play("ui_denied")
		var occupied: bool = str(Catalog.equipped_slots(g.data)[1 - slot]) == id
		g.show_toast("ESTA ESPÉCIE JÁ ESTÁ NO OUTRO NINHO." if occupied else "REVELE UMA AVE NA CAIXA MALDITA.", 2)
		return false
	if not g.save_game():
		g.data = before
		g.show_toast("NÃO FOI POSSÍVEL SALVAR O NINHO. TENTE DE NOVO.", 2)
		return false
	g.sound.play("ui_confirm")
	equip_left[slot] = 0.65
	return true

func pick_nest(g, slot: int) -> void:
	g.sound.play("ui_confirm")
	if choosing_nest == slot:
		choosing_nest = -1
		return
	choosing_nest = slot
	var equipped: Array = Catalog.equipped_slots(g.data)
	var alternatives: Array = Catalog.COLLECTION_ORDER.filter(func(id):
		return Catalog.available(g.data, id) and id not in equipped)
	if alternatives.is_empty():
		return
	var in_filter := quality < 0 or alternatives.any(func(id): return Catalog.tier(id) == quality)
	if not in_filter:
		quality = Catalog.tier(alternatives[0])
		selected = Catalog.IDS.find(alternatives[0])
		scroll = 0.0
		focus_selected = true

func layout(view: Rect2) -> Dictionary:
	var scale := view.size / Workshop.REFERENCE
	return {
		"view": view, "scale": minf(scale.x, scale.y),
		"title": place(view, scale, Rect2(344, 54, 553, 58)),
		"wallet": place(view, scale, Rect2(1448, 25, 353, 49)),
		"back": place(view, scale, Rect2(63, 19, 189, 64)),
		"tabs": [place(view, scale, Rect2(184, 128, 368, 72)), place(view, scale, Rect2(552, 128, 346, 72))],
		"collection": place(view, scale, Rect2(126, 364, 827, 411)),
		"eggs": place(view, scale, Rect2(128, 220, 824, 127)),
		"nest_prompt": place(view, scale, Rect2(130, 351, 811, 43)),
		"picks": place(view, scale, Rect2(126, 320, 827, 455)),
		"fusion_note": place(view, scale, Rect2(122, 216, 839, 104)),
		"empty": place(view, scale, Rect2(160, 510, 759, 126)),
		"nests": [place(view, scale, Rect2(1043, 116, 350, 427)), place(view, scale, Rect2(1421, 116, 350, 427))],
		"fusion": place(view, scale, Rect2(1024, 152, 780, 394)),
		"crate": place(view, scale, Rect2(1046, 592, 733, 192)),
	}

func place(view: Rect2, scale: Vector2, area: Rect2) -> Rect2:
	return Rect2(view.position + area.position * scale, area.size * scale)

func label(g,value: String,p: Vector2,size: int = 22,colour: Color = Color("fff1d3"),center: bool = true,width: float = -1) -> void:
	g.home_menu.label(g,value,p,size,colour,center,width)

func register(g,rect: Rect2,value: String) -> void:g.buttons.append({"rect":rect,"action":value})

func button(g,rect: Rect2,value: String,action_name: String,enabled: bool = true,size: int = 21) -> void:
	art.frame(g.paint_target,"button",rect,Color.WHITE if enabled else Color(.52,.49,.60))
	label(g,value,rect.get_center()+Vector2(0,size*.34),size,g.CREAM,true,rect.size.x-16)
	if enabled:register(g,rect,action_name)

func bars(g,p: Vector2,count: int,scale: float = 1) -> void:
	for i in range(3):g.panel(Rect2(p+Vector2(i*16*scale,0),Vector2(12,9)*scale),Color("64e9ee") if i<count else Color("21162f"),Color("927ca8"),3,1,false)

func prepare_collection(g, region: Rect2, scale: float, ids: Array) -> void:
	var gap := 12.0 * scale
	var row_width := region.size.x - 13.0 * scale
	var card_size := Vector2((row_width - gap) / 2.0, (region.size.y - gap) / 2.0)
	var cards: Array[Dictionary] = []
	for index in ids.size():
		var column := index % COLLECTION_COLUMNS
		var row := floori(float(index) / COLLECTION_COLUMNS)
		var at := Vector2(column, row) * (card_size + Vector2.ONE * gap)
		cards.append({"id": ids[index], "rect": Rect2(at, card_size)})
	var rows := ceili(float(ids.size()) / COLLECTION_COLUMNS)
	var height := maxf(0.0, rows * (card_size.y + gap) - gap)
	scroll_limit = maxf(0.0, height - region.size.y)
	if focus_selected:
		for card in cards:
			if card.id == Catalog.IDS[selected]:
				var rect: Rect2 = card.rect
				scroll = clampf(scroll, rect.end.y - region.size.y, rect.position.y)
				break
		focus_selected = false
	scroll = clampf(scroll, 0.0, scroll_limit)
	collection = {"region": region, "cards": cards, "height": height, "scale": scale}
	var offset := region.position - Vector2(0, scroll)
	for card in cards:
		var rect: Rect2 = card.rect
		rect.position += offset
		var hit := rect.intersection(region)
		if hit.size.y >= minf(30.0 * scale, rect.size.y) and hit.size.x > 0.0:
			register(g, hit, "bird_select_%d" % Catalog.IDS.find(card.id))
	collection_clip.position = region.position
	collection_clip.size = region.size
	collection_canvas.position = -region.position
	collection_clip.show()
	collection_canvas.queue_redraw()

func draw_collection(g) -> void:
	if not collection_clip.visible:
		return
	var previous: Node2D = g.paint_target
	g.paint_target = collection_canvas
	var region: Rect2 = collection.region
	var scale: float = collection.scale
	var offset := region.position - Vector2(0, scroll)
	for card in collection.cards:
		var rect: Rect2 = card.rect
		rect.position += offset
		if rect.intersects(region):
			paint_card(g, str(card.id), rect, scale)
	if scroll_limit > 0:
		var track := Rect2(region.end.x - 6.0 * scale, region.position.y + 2.0, 5.0 * scale, region.size.y - 4.0)
		var thumb_height := maxf(24.0 * scale, track.size.y * region.size.y / float(collection.height))
		var top := (track.size.y - thumb_height) * scroll / scroll_limit
		g.panel(track, Color("271628"), Color.TRANSPARENT, 3, 0, false)
		g.panel(Rect2(track.position + Vector2(0, top), Vector2(track.size.x, thumb_height)),
			Color("cc8bbf"), Color.TRANSPARENT, 3, 0, false)
	g.paint_target = previous

func paint_card(g, id: String, card: Rect2, scale: float) -> void:
	var canvas: Node2D = g.paint_target
	var index := Catalog.IDS.find(id)
	var colour: Color = Catalog.COLORS[Catalog.tier(id)]
	var known := Catalog.discovered(g.data, id)
	var input := fusion_inputs.find(id) if page == "fusion" else -1
	var chosen: bool = input >= 0 if page == "fusion" else index == selected
	art.frame(canvas, "selected" if chosen else "row", card)
	var center := card.position + card.size * Vector2(0.285, 0.49)
	var size := card.size * Vector2(0.49, 0.88)
	var bob := sin(float(g.ui_time) * 2.6 + index) * (2.6 if chosen else 0.8) * scale if known else 0.0
	var mood := colour if known else Color("9577bf")
	art.portrait_light(canvas, center, size * Vector2(1.45, 1.04), Color(mood, 0.36 if chosen else 0.19))
	var portrait_box := Rect2(center - size * 0.5 + Vector2(0, bob), size)
	if known:
		workshop.portrait(canvas, id, portrait_box)
	else:
		workshop.portrait(canvas, id, portrait_box, Color.BLACK)
	var text: Rect2 = Rect2(card.position + card.size * Vector2(0.505, 0.12), card.size * Vector2(0.45, 0.72))
	var text_art = g.market.objects_view
	if not known:
		paint_lock(canvas, Vector2(text.get_center().x, card.position.y + card.size.y * 0.34), scale)
		var name_box := Rect2(text.position + Vector2(0, text.size.y * 0.43), Vector2(text.size.x, text.size.y * 0.57))
		text_art.text_block(g, "AVE DESCONHECIDA", name_box, roundi(27.0 * scale), 2, g.CREAM, true)
		return
	var name_box := Rect2(text.position, Vector2(text.size.x, text.size.y * 0.43))
	text_art.text_block(g, Catalog.NAMES[index], name_box, roundi(31.0 * scale), 2, g.CREAM, true)
	var slots: Array = Catalog.equipped_slots(g.data)
	var slot := slots.find(id)
	var info: String = bird_detail(g, id)
	var strong := false
	if input >= 0:
		info = "ENTRADA %d" % (input + 1)
		strong = true
	elif slot >= 0 and page == "collection":
		info = "NO NINHO %d" % (slot + 1)
		strong = true
	elif quality < 0 and not chosen and page == "collection":
		info = Catalog.RARITIES[Catalog.tier(id)]
	var info_box := Rect2(text.position + Vector2(0, text.size.y * 0.44), Vector2(text.size.x, text.size.y * 0.47))
	var show_detail := strong and chosen and page == "collection"
	if show_detail:
		info_box.size.y = text.size.y * 0.27
	if strong:
		info_box = info_box.grow(-4.0 * scale)
		g.panel(info_box, Color("1a302c"), Color("46775d"), 8, 1, false)
	text_art.text_block(g, info, info_box, roundi((23.0 if strong else 17.5) * scale), 2,
		g.MINT if strong else colour, true)
	if show_detail:
		var detail := Rect2(text.position + Vector2(0, text.size.y * 0.70), Vector2(text.size.x, text.size.y * 0.30))
		text_art.text_block(g, bird_detail(g, id), detail, roundi(17.0 * scale), 2, colour, true)
	var count := Catalog.copies(g.data, id)
	var groups := clampi(ceili(count / 3.0), 1, 3)
	var anchor := Vector2(text.get_center().x - (groups * 50 - 8) * scale / 2.0, card.end.y - 20.0 * scale)
	for group in groups:
		bars(g, anchor + Vector2(group * 50.0 * scale, 0), clampi(count - group * 3, 0, 3), scale)

func paint_lock(canvas: Node2D, center: Vector2, scale: float) -> void:
	var violet := Color("cda4d6")
	canvas.draw_arc(center - Vector2(0, 3) * scale, 9.0 * scale, PI, TAU, 17, violet, 3.4 * scale, true)
	canvas.draw_rect(Rect2(center - Vector2(13, 3) * scale, Vector2(26, 18) * scale), violet)
	canvas.draw_circle(center + Vector2(0, 4) * scale, 2.7 * scale, Color("35233f"), true, -1.0, true)
	canvas.draw_rect(Rect2(center + Vector2(-1.4, 4) * scale, Vector2(2.8, 5) * scale), Color("35233f"))

func bird_detail(g, id: String) -> String:
	var detail: String = SHORT[Catalog.IDS.find(id)]
	match id:
		"agourinho": return detail % Catalog.AGOURINHO_REVIVE_COUNT
		"sinaleiro": return detail % Catalog.sinaleiro_extra_seconds(Catalog.level(g.data, id))
		"blefe_farsa": return detail % [Catalog.cinema_reinforcements(Catalog.level(g.data, id)), int(Catalog.CINEMA_INTERVAL)]
	return detail

func collection_action_at(g, point: Vector2) -> String:
	for entry in g.buttons:
		if str(entry.action).begins_with("bird_select_") and entry.rect.has_point(point):
			return entry.action
	return ""

func begin_touch(g, point: Vector2, index: int) -> bool:
	var region: Rect2 = collection.region
	if not region.has_point(point):
		return false
	if touch_id == NO_TOUCH:
		touch_id = index
		touch_start = point
		touch_last = point
		touch_action = collection_action_at(g, point)
		touch_moved = false
	return true

func move_touch(point: Vector2, index: int) -> bool:
	if index != touch_id:
		return false
	if not touch_moved and point.distance_to(touch_start) >= 10 * collection.scale:
		touch_moved = true
	if touch_moved:
		scroll = clampf(scroll + touch_last.y - point.y, 0.0, scroll_limit)
		touch_last = point
	return true

func end_touch(g, point: Vector2, index: int, canceled: bool = false) -> bool:
	if touch_id != index:
		return false
	if not canceled:
		move_touch(point, index)
	touch_id = NO_TOUCH
	if not canceled and not touch_moved and not touch_action.is_empty() and collection_action_at(g, point) == touch_action:
		g.perform_action(touch_action)
	return true

func input(g, event: InputEvent) -> bool:
	if not collection_clip.visible or not g.data.get("bird_pending", {}).is_empty():
		return false
	if event is InputEventScreenDrag:
		return move_touch(g.to_local(event.position), event.index)
	if event is InputEventScreenTouch:
		var point: Vector2 = g.to_local(event.position)
		return begin_touch(g, point, event.index) if event.pressed else end_touch(g, point, event.index, event.canceled)
	if event is InputEventMouseMotion:
		return move_touch(g.to_local(event.position), -1)
	if event is InputEventMouseButton:
		var point: Vector2 = g.to_local(event.position)
		if event.button_index == MOUSE_BUTTON_LEFT:
			return begin_touch(g, point, -1) if event.pressed else end_touch(g, point, -1)
		var region: Rect2 = collection.region
		if event.pressed and region.has_point(point) and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1.0
			scroll = clampf(scroll + direction * 120 * collection.scale * maxf(1.0, event.factor), 0.0, scroll_limit)
			return true
	return false

func paint(g) -> void:
	if not workshop.room.visible:
		workshop.sync(g)
	if not g.data.get("bird_pending", {}).is_empty():
		hide_collection()
		hatch(g)
		return
	var d := layout(g.full_rect())
	var scale: float = d.scale
	var text_art = g.market.objects_view
	text_art.load_art()
	text_art.text_block(g, "AVES MALDITAS", d.title, roundi(51.0 * scale), 1, g.GOLD, true)
	paint_plate(g, d.back, "‹ VOLTAR", "back", scale, false)
	paint_wallet(g, d.wallet, scale)
	paint_plate(g, d.tabs[0], "COLEÇÃO", "bird_collection", scale, page == "collection")
	paint_plate(g, d.tabs[1], "FUSÃO", "bird_fusion", scale, page == "fusion")
	if page == "collection":
		paint_eggs(g, d.eggs, scale)
		var region: Rect2 = d.collection
		if choosing_nest >= 0:
			paint_picker(g, d.nest_prompt, scale)
			var extra := float(d.nest_prompt.end.y) + 5.0 * scale - region.position.y
			region.position.y += extra
			region.size.y -= extra
		var ids: Array = Catalog.COLLECTION_ORDER.filter(func(id): return quality < 0 or Catalog.tier(id) == quality)
		prepare_collection(g, region, scale, ids)
		var slots: Array = Catalog.equipped_slots(g.data)
		for index in 2:
			paint_nest(g, d.nests[index], index, str(slots[index]), scale)
	else:
		paint_fusion_choices(g, d, scale)
		var ids := fusion_choices(g)
		var ready := Catalog.can_fuse(g.data, str(ids[0]), str(ids[1]))
		var hit := machine.paint(g, art, workshop, d.fusion, ids, ready)
		if ready:
			register(g, hit, "bird_fuse")
	paint_crate(g, d.crate, scale)

func paint_wallet(g, area: Rect2, scale: float) -> void:
	var mid := area.get_center()
	var coin := area.position + area.size * Vector2(0.055, 0.5)
	var diamond := area.position + area.size * Vector2(0.685, 0.5)
	g.scenery.sprite(g.paint_target, g.art.items[1], coin, 39.0 * scale)
	g.hub.eye(g, diamond, 36.0 * scale)
	label(g, HordeMarket.amount(int(g.data.wallet)), Vector2(coin.x + 28.0 * scale, mid.y + 12.0 * scale),
		roundi(34.0 * scale), g.GOLD, false, diamond.x - coin.x - 50.0 * scale)
	label(g, HordeMarket.amount(int(g.data.eyes)), Vector2(diamond.x + 22.0 * scale, mid.y + 12.0 * scale),
		roundi(34.0 * scale), Color("edc3ff"), false, area.end.x - diamond.x - 25.0 * scale)

func paint_plate(g, rect: Rect2, value: String, id: String, scale: float, gold: bool) -> void:
	var style = g.market.objects_view.plaques.compra if gold else g.market.objects_view.plaques.gaveta
	var face: Rect2 = g.market.pressed(g, rect, id)
	g.paint_target.draw_style_box(style, face)
	g.market.objects_view.text_block(g, value, face.grow(-10.0 * scale), roundi(34.0 * scale), 1,
		Color("391923") if gold else g.CREAM, true, 0 if gold else 2)
	register(g, rect, id)

func paint_picker(g, area: Rect2, scale: float) -> void:
	var slots: Array = Catalog.equipped_slots(g.data)
	var occupied: bool = not str(slots[choosing_nest]).is_empty()
	var text := "ESCOLHA UMA AVE PARA O NINHO %d" % (choosing_nest + 1)
	art.frame(g.paint_target, "row", area)
	var copy := area.grow(-8.0 * scale)
	if occupied:
		copy.size.x -= 130.0 * scale
	g.market.objects_view.text_block(g, text, copy, roundi(22.0 * scale), 1, g.MINT, true)
	if occupied:
		var remove := Rect2(area.end.x - 129.0 * scale, area.position.y + 4.0 * scale,
			124.0 * scale, area.size.y - 8.0 * scale)
		button(g, remove, "RETIRAR", "bird_remove_%d" % choosing_nest, true, roundi(17.0 * scale))

func paint_fusion_choices(g, d: Dictionary, scale: float) -> void:
	var ids: Array = Catalog.COLLECTION_ORDER.filter(func(id): return Catalog.fusion_eligible(g.data, id))
	var note: Rect2 = d.fusion_note
	var header := Rect2(note.position, Vector2(note.size.x, note.size.y * 0.51))
	g.market.objects_view.text_block(g, "ESCOLHA DUAS ESPÉCIES", header, roundi(37.0 * scale), 1, g.GOLD, true)
	var hint := Rect2(note.position + Vector2(0, note.size.y * 0.52), Vector2(note.size.x, note.size.y * 0.46))
	g.market.objects_view.text_block(g, "Cada ave precisa de 3 barras completas.", hint,
		roundi(24.0 * scale), 1, g.MINT, true)
	if ids.is_empty():
		hide_collection()
		g.market.objects_view.text_block(g, "Nenhuma ave pronta para fusão.", d.empty, roundi(28.0 * scale), 2, g.CREAM, true)
		return
	prepare_collection(g, d.picks, scale, ids)

func paint_eggs(g, rect: Rect2, scale: float) -> void:
	var canvas: Node2D = g.paint_target
	var width := rect.size.x / float(Catalog.RARITIES.size())
	for i in Catalog.RARITIES.size():
		var cell := Rect2(rect.position + Vector2(i * width, 0), Vector2(width, rect.size.y))
		var chosen := i == quality
		var centre := cell.get_center()
		if i > 0:
			canvas.draw_line(cell.position + Vector2(0, rect.size.y * 0.29),
				Vector2(cell.position.x, rect.end.y - 8.0 * scale), Color(0.84, 0.47, 0.70, 0.26), 1.1 * scale, true)
		var picture := Rect2(cell.position + cell.size * Vector2(0.15, 0.01), cell.size * Vector2(0.7, 0.68))
		var colour: Color = Catalog.COLORS[i]
		art.portrait_light(canvas, picture.get_center(), picture.size * 1.22, Color(colour, 0.33 if chosen else 0.11))
		art.egg(canvas, i, picture, g.ui_time)
		var caption := Rect2(cell.position + cell.size * Vector2(0.048, 0.686), cell.size * Vector2(0.904, 0.28))
		if chosen:
			g.panel(caption, Color("20392d"), Color("9ce4aa"), 12, 2, false)
		g.market.objects_view.text_block(g, Catalog.RARITIES[i], caption.grow(-4.0 * scale), roundi(26.0 * scale), 1,
			Color("e4ffc7") if chosen else g.CREAM, true)
		register(g, cell, "bird_quality_%d" % i)

func paint_nest(g, chamber: Rect2, index: int, id: String, scale: float) -> void:
	workshop.nest(g, art, chamber, id, index, float(equip_left[index]))
	var top := Rect2(chamber.position + chamber.size * Vector2(0.305, 0.035), chamber.size * Vector2(0.388, 0.113))
	g.market.objects_view.text_block(g, "NINHO %d" % (index + 1), top, roundi(28.0 * scale), 1, Color("402538"), true, 0)
	var button_rect := Rect2(chamber.position + chamber.size * Vector2(0.235, 0.835), chamber.size * Vector2(0.518, 0.105))
	var action := "ESCOLHER AVE" if id.is_empty() else "TROCAR AVE"
	if index == choosing_nest:
		action = "CANCELAR"
	button(g, button_rect, action, "bird_nest_%d" % index, true, roundi(24.0 * scale))

func paint_crate(g, rect: Rect2, scale: float) -> void:
	var canvas: Node2D = g.paint_target
	var box := Rect2(rect.position, rect.size * Vector2(0.382, 1.0))
	workshop.chest(g, art, box)
	var title := Rect2(rect.position + rect.size * Vector2(0.395, 0.064), rect.size * Vector2(0.573, 0.37))
	g.market.objects_view.text_block(g, "CAIXA MALDITA", title, roundi(40.0 * scale), 1, g.GOLD, true)
	var buy := Rect2(rect.position + rect.size * Vector2(0.391, 0.498), rect.size * Vector2(0.582, 0.434))
	var enough: bool = int(g.data.eyes) >= Catalog.PRICE
	art.frame(canvas, "button", buy, Color.WHITE if enough else Color(0.60, 0.55, 0.68))
	var at := buy.get_center()
	label(g, "ABRIR", Vector2(buy.position.x + buy.size.x * 0.31, at.y + 11.0 * scale),
		roundi(31.0 * scale), g.CREAM, true, buy.size.x * 0.48)
	g.hub.eye(g, Vector2(buy.position.x + buy.size.x * 0.63, at.y), 37.0 * scale)
	label(g, str(Catalog.PRICE), Vector2(buy.position.x + buy.size.x * 0.80, at.y + 14.0 * scale),
		roundi(38.0 * scale), g.CREAM, true, buy.size.x * 0.27)
	register(g, buy, "bird_draw")

func hatch(g) -> void:
	var receipt: Dictionary = g.data.bird_pending
	var id := str(receipt.id)
	var rank := Catalog.tier(id)
	var view: Rect2 = g.full_rect()
	var center := view.get_center()
	var c: Node2D = g.paint_target
	var s := view.size.y / 720.0
	var colour: Color = Catalog.COLORS[rank]
	var clock := float(g.ui_time)
	var egg: Texture2D = art.texture("egg_%d" % rank)
	var egg_size := Vector2(320, 356) * s
	var egg_center := center - Vector2(0, 25) * s
	var egg_bounds := Rect2(egg_center - egg_size / 2.0, egg_size)
	var chest_bounds := Rect2(center - Vector2(280, 272) * s, Vector2(520, 438) * s)
	var current := stage(g)
	var opening := clampf(age / CRATE_TIME, 0.0, 1.0) if current == "crate" else 0.0
	var treasure := str(receipt.source) == "draw"

	g.buttons.clear()
	g.market.objects_view.load_art()
	if treasure:
		var light := Hatching.VIOLET if current == "lock" else colour
		if current == "crate":
			light = Hatching.VIOLET.lerp(colour, smoothstep(0.38, 0.99, opening))
		hatching.stage(c, art, view, light, clock)
	else:
		c.draw_rect(view, Color(0.035, 0.018, 0.055, 0.80))
		art.portrait_light(c, center, Vector2(880, 670) * s, Color(colour, 0.20))
	match current:
		"lock":
			hatch_title(g, view, "CAIXA MALDITA", g.GOLD, s, true)
			var hits := int(receipt.get("lock_taps", 0))
			var hit := hatching.lock(c, art, chest_bounds, hits, age, clock)
			register(g, hit.grow(11.0 * s), "bird_lock")
			hatch_progress(g, view, "TOQUE NO CADEADO", hits, g.GOLD, s)
		"crate":
			var start: Vector2 = hatching.opening(c, art, chest_bounds, opening,
				int(receipt.get("lock_taps", 0)) >= Catalog.OPEN_TAPS)
			var rise := smoothstep(0.45, 1.0, opening)
			if rise > 0.0:
				var center_at := start.lerp(egg_center, rise) - Vector2(0, sin(rise * PI) * 84.0 * s)
				var size := egg_size * lerpf(0.24, 1.0, rise)
				hatching.depict(c, art, egg, Rect2(center_at - size / 2.0, size), colour, 0, age, clock,
					smoothstep(0.0, 0.29, rise))
			hatch_title(g, view, "CAIXA MALDITA", g.GOLD, s, true)
		"egg":
			hatch_title(g, view, EGG_TITLES[rank], colour, s, true)
			var hits := int(receipt.taps)
			hatching.depict(c, art, egg, egg_bounds, colour, hits, age, clock)
			register(g, hatching.fit(egg, egg_bounds).grow(9.0 * s), "bird_tap")
			hatch_progress(g, view, "TOQUE NO OVO", hits, colour, s)
		"egg_break":
			var fracture := clampf(age / EGG_BREAK_TIME, 0.0, 1.0)
			var resting := center + Vector2(0, 9 + sin(clock * 2.6) * 4) * s
			hatching.born(c, art, workshop, egg, egg_bounds, resting, Vector2(442, 310) * s,
				id, colour, fracture, clock)
			hatch_title(g, view, EGG_TITLES[rank], colour, s, true)
		"fusion":
			hatch_title(g, view, "FUSÃO DAS AVES", g.GOLD, s)
			machine.paint(g, art, workshop, fusion_stage(view, s),
				receipt.get("inputs", []), false, clampf(age / FUSION_TIME, 0.0, 1.0), id)
		_:
			paint_reward(g, id, str(receipt.source), view, colour, s)
	button(g, Rect2(view.position + Vector2(24 * s, view.size.y - 65 * s), Vector2(158, 43) * s),
		"‹ VOLTAR", "back", true, roundi(18 * s))

func hatch_title(g, view: Rect2, text: String, tint: Color, s: float, treasure := false) -> void:
	var width := minf(view.size.x - 70 * s, (480.0 if treasure else 560.0) * s)
	var box := Rect2(view.get_center().x - width / 2.0,
		view.position.y + (83.0 if treasure else 42.0) * s, width, (55.0 if treasure else 66.0) * s)
	art.frame(g.paint_target, "row", box)
	g.market.objects_view.text_block(g, text, box.grow(-9 * s), roundi(34 * s), 1, tint, true)

func fusion_stage(view: Rect2, s: float) -> Rect2:
	var size := Vector2(minf(view.size.x - 88 * s, 1000 * s), 487 * s)
	return Rect2(view.get_center() - size / 2.0 + Vector2(0, 19 * s), size)

func hatch_progress(g, view: Rect2, text: String, hits: int, tint: Color, s: float) -> void:
	var c: Node2D = g.paint_target
	var center := view.get_center().x
	var prompt := Rect2(center - 159 * s, view.end.y - 125 * s, 318 * s, 48 * s)
	art.frame(c, "row", prompt)
	g.market.objects_view.text_block(g, text, prompt.grow(-7 * s), roundi(23 * s), 1, g.CREAM, true)
	for i in Catalog.OPEN_TAPS:
		var p := Vector2(center + (i - 1) * 45 * s, view.end.y - 55 * s)
		var pulse := exp(-age * 9.5) * 3.8 if i == hits - 1 else 0.0
		machine.crystal(c, art, p, (11 + pulse) * s, tint, float(i < hits), g.ui_time + i * 0.6)

func paint_reward(g, id: String, source: String, view: Rect2, tint: Color, s: float) -> void:
	var c: Node2D = g.paint_target
	var center := view.get_center()
	var rising := smoothstep(0.0, 0.56, age)
	var at := center + Vector2(0, 14 + sin(float(g.ui_time) * 2.6) * 4) * s
	var size := Vector2(442, 310) * s
	if source == "fusion":
		var stage_bounds := fusion_stage(view, s)
		if rising < 0.999:
			art.draw(c, "fusion", stage_bounds, Color(1, 1, 1, 1.0 - rising), 0.0, true)
		size = (stage_bounds.size * Vector2(0.197, 0.257)).lerp(Vector2(480, 324) * s, rising)
	else:
		at.y -= 5.0 * s
	var heading := "FUSÃO CONCLUÍDA!" if source == "fusion" else "AVE REVELADA!"
	hatch_title(g, view, heading, tint, s, source != "fusion")
	art.portrait_light(c, at, size * 1.46, Color(tint, 0.32 + 0.16 * rising))
	for i in 11:
		var phase := fposmod(g.ui_time * 0.27 + i * 0.147, 1.0)
		var angle := float(i) * 2.399 + phase * 0.72
		var distance := lerpf(0.35, 0.60, phase)
		machine.sparkle(c, at + Vector2.from_angle(angle) * size * distance,
			(4.0 + (i % 3) * 1.9) * s, tint, sin(phase * PI) * 0.68)
	workshop.portrait(c, id, Rect2(at - size / 2.0, size))
	var name_y := 115.0 if source == "fusion" else 144.0
	var nameplate := Rect2(center.x - 269 * s, view.position.y + name_y * s, 538 * s, 48 * s)
	g.market.objects_view.text_block(g, Catalog.NAMES[Catalog.IDS.find(id)], nameplate,
		roundi(36 * s), 1, g.CREAM, true)
	bars(g, center + Vector2(-44, 196) * s, posmod(Catalog.copies(g.data, id) - 1, 3) + 1, 2 * s)
	if age >= REVEAL_READY:
		button(g, Rect2(center.x - 150 * s, view.end.y - 78 * s, 300 * s, 51 * s),
			"CONTINUAR", "bird_done", true, roundi(22 * s))
