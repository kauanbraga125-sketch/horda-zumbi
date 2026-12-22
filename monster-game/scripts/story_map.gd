extends RefCounted

const Festa=preload("res://scripts/reliquias_mapa.gd")
const Artwork = preload("res://scripts/story_map_atmosphere.gd")
const CemeteryMission = preload("res://scripts/cemetery_mission.gd")
const Campaign = preload("res://scripts/story_campaign.gd")
const Decor = preload("res://scripts/story_decor.gd")
const CREAM := Color("fff0cc")
const GOLD := Color("ffc464")
const MINT := Color("a0efca")
const PLUM := Color("2b193d")
const INK := Color("1b122a")
const CEMETERY_START := Vector2(277, 743)
const CEMETERY_APPROACH = [Vector2(341, 822), Vector2(307, 802), Vector2(272, 786),
	Vector2(253, 769), Vector2(261, 757), CEMETERY_START]
const DESTINATIONS = [
	{"area": 0, "label": "CEMITÉRIO", "pin": Vector2(157, 683)},
	{"area": 1, "label": "CIDADE", "pin": Vector2(458, 450)},
	{"area": 2, "label": "INDÚSTRIA", "pin": Vector2(662, 275)},
	{"area": MonsterCatalog.VALE_ANOMALIAS, "label": "PORTÃO DO CHEFE", "pin": Vector2(1018, 323)},
]
const ROADS = [
	[CEMETERY_START, Vector2(314, 710), Vector2(356, 672), Vector2(406, 631),
		Vector2(456, 602), Vector2(478, 568), Vector2(457, 537), Vector2(432, 515)],
	[Vector2(432, 515), Vector2(467, 553), Vector2(518, 580), Vector2(585, 563),
		Vector2(646, 536), Vector2(714, 507), Vector2(790, 481), Vector2(836, 460),
		Vector2(859, 432), Vector2(874, 397)],
	[Vector2(874, 397), Vector2(890, 376), Vector2(925, 370), Vector2(963, 368), Vector2(1006, 373)],
]
enum Notice { NONE, ARRIVAL, LOCKED, ORBIT, TOWER }

var atmosphere := Artwork.new()
var opening := preload("res://scripts/story_opening.gd").new()
var tomb_intro := preload("res://scripts/cemetery_tomb_intro.gd").new()
var opening_starts_keys := false
var landmark_style := StyleBoxFlat.new()
var cemetery_approach: Curve2D
var roads: Array[Curve2D] = []
var offsets := PackedFloat32Array([0.0])
var notice := Notice.NONE
var selected := 0
var time := 0.0
var distance := 0.0
var travel_from := 0.0
var travel_elapsed := 0.0
var travel_duration := 0.0
var facing := 1.0
var bridge_open := 0.0
var bridge_used := false
var camera := Artwork.SIZE * 0.5
var zoom := 1.0

func _init() -> void:
	landmark_style.bg_color = Color(0.11, 0.067, 0.16, 0.93)
	landmark_style.border_color = Color(0.74, 0.58, 0.39, 0.88)
	landmark_style.set_border_width_all(1)
	landmark_style.set_corner_radius_all(7)
	landmark_style.shadow_color = Color(0.035, 0.02, 0.08, 0.68)
	landmark_style.shadow_offset = Vector2(0, 2)
	landmark_style.shadow_size = 3
	cemetery_approach = _build_road(CEMETERY_APPROACH)
	for points in ROADS:
		var road := _build_road(points)
		roads.append(road)
		offsets.append(offsets[-1] + road.get_baked_length())

func _build_road(points: Array) -> Curve2D:
	var road := Curve2D.new()
	road.bake_interval = 5.0
	for i in range(points.size()):
		var point: Vector2 = points[i]
		var before: Vector2 = points[maxi(i - 1, 0)]
		var after: Vector2 = points[mini(i + 1, points.size() - 1)]
		var tangent := (after - before).normalized()
		road.add_point(point, -tangent * point.distance_to(before) * 0.22,
			tangent * point.distance_to(after) * 0.22)
	return road

func attach(parent: Node2D) -> void:
	atmosphere.attach(parent)
	opening.attach(parent)

func set_screen(g) -> void:
	var visible: bool = g.screen == "story_map"
	if visible:
		_update_projection(g.full_rect())
	atmosphere.set_visible(visible)
	opening.set_visible(g.screen == "story_opening")

func moving() -> bool:
	return travel_duration > 0.0

func is_available(g, index: int) -> bool:
	return index >= 0 and index < DESTINATIONS.size() and index <= int(g.data.story.cleared)

func open_city_offer(g) -> void:
	if not is_available(g, Campaign.CITY_CHAPTER):
		return
	selected = Campaign.CITY_CHAPTER
	travel_duration = 0.0
	distance = offsets[selected]
	bridge_used = true
	notice = Notice.ARRIVAL
	g.change_screen("story_map")

func point_at(progress: float) -> Vector2:
	if progress < 0.0:
		return cemetery_approach.sample_baked(cemetery_approach.get_baked_length() + progress, true)
	if progress > offsets[-1]:
		var tail: Array = ROADS[-1]
		var end: Vector2 = tail[-1]
		var before: Vector2 = tail[-2]
		return end + before.direction_to(end) * (progress - offsets[-1])
	for i in range(roads.size()):
		if progress <= offsets[i + 1]:
			return roads[i].sample_baked(progress - offsets[i], true)
	return roads[-1].sample_baked(roads[-1].get_baked_length())

func update(g, delta: float) -> void:
	if g.screen == "story_opening":
		if opening.update(g.full_rect(), delta):
			if opening_starts_keys:
				tomb_intro.begin(g)
				g.change_screen("cemetery_tomb_intro")
		return
	if g.screen == "cemetery_tomb_intro":
		if tomb_intro.update(delta):
			g.start_cemetery_mission(CemeteryMission.Act.KEYS)
			_reveal_gameplay(g)
		return
	time += delta
	if moving():
		travel_elapsed = minf(travel_elapsed + delta, travel_duration)
		var t := travel_elapsed / travel_duration
		distance = lerpf(travel_from, offsets[selected], smoothstep(0.0, 1.0, t))
		if distance >= offsets[1] * 0.35:
			bridge_used = true
		if t >= 1.0:
			travel_duration = 0.0
			notice = Notice.ARRIVAL if is_available(g, selected) else Notice.LOCKED
			g.sound.play("ui_confirm", -16)
	bridge_open = move_toward(bridge_open, 1.0 if bridge_used else 0.0, delta * 2.4)
	var focused := moving() or notice == Notice.ARRIVAL
	var center := Artwork.SIZE * 0.5
	var target := center.lerp(point_at(distance), 0.22) if focused else center
	camera = camera.lerp(target, 1.0 - exp(-delta * 4.6))
	zoom = lerpf(zoom, 1.12 if focused else 1.0, 1.0 - exp(-delta * 3.7))
	_update_projection(g.full_rect())

func _reveal_gameplay(g) -> void:
	if g.screen == "run":
		notice = Notice.NONE
		opening.reveal_run(g)
	else:
		g.change_screen("story_map")

func _begin_opening(g, starts_keys: bool) -> void:
	opening_starts_keys = starts_keys
	opening.begin(g)
	g.change_screen("story_opening")

func _update_projection(view: Rect2) -> void:
	var scale := maxf(view.size.x / Artwork.SIZE.x, view.size.y / Artwork.SIZE.y) * zoom
	var size := Artwork.SIZE * scale
	var origin := view.get_center() - camera * scale
	origin.x = clampf(origin.x, view.end.x - size.x, view.position.x)
	origin.y = clampf(origin.y, view.end.y - size.y, view.position.y)
	atmosphere.update(Rect2(origin, size), time)

func _select(g, index: int) -> void:
	if moving() or notice != Notice.NONE or index < 0 or index >= DESTINATIONS.size():
		return
	selected = index
	if not is_available(g, index):
		notice = Notice.LOCKED
		g.sound.play("ui_denied", -16)
		return
	g.sound.play("ui_confirm", -16)
	var remaining := offsets[selected] - distance
	if absf(remaining) < 1.0:
		notice = Notice.ARRIVAL
		return
	facing = signf(remaining)
	travel_from = distance
	travel_elapsed = 0.0
	travel_duration = clampf(absf(remaining) / 217.0, 0.52, 4.5)

func action(g, key: String) -> bool:
	if g.screen == "story_opening":
		match key:
			"story_opening_skip": opening.skip()
			"back": g.change_screen("story_map")
		return true
	if g.screen == "cemetery_tomb_intro":
		match key:
			"cemetery_tomb_skip": tomb_intro.skip()
			"back": g.change_screen("story_map")
		return true
	if key == "story_map_open" and g.screen == "home":
		g.sound.play("ui_confirm", -15)
		g.change_screen("story_map")
		return true
	if g.screen != "story_map":
		return false
	match key:
		"back", "map_back", "map_cancel":
			g.sound.play("ui_back", -15)
			if notice != Notice.NONE:
				notice = Notice.NONE
			else:
				travel_duration = 0.0
				g.change_screen("home")
		"torre_jogar":
			if notice==Notice.TOWER:g.vigia_diaria.iniciar(g)
		"torre_receber":
			if notice==Notice.TOWER:g.vigia_diaria.pagar(g)
		"rever_portao":
			if notice==Notice.ARRIVAL and selected==Campaign.GATE_CHAPTER:g.rever_portao()
		"map_start":
			if notice == Notice.ARRIVAL and is_available(g, selected):
				if selected == Campaign.CITY_CHAPTER and Campaign.city_needs_purchase(g.data):
					return true
				notice = Notice.NONE
				if selected == 0:
					g.change_screen("prepare")
				else:
					g.story.open(g, selected)
		"map_buy_city":
			if notice == Notice.ARRIVAL and selected == Campaign.CITY_CHAPTER and is_available(g, selected) \
					and MonsterCatalog.CITY_AREA not in g.data.areas and g.buy_area(MonsterCatalog.CITY_AREA):
				g.show_toast("CIDADE COMPRADA", 1.2)
		"map_cemetery_story":
			if notice == Notice.ARRIVAL and selected == 0 and is_available(g, selected):
				var progress: int = g.cemetery_progress()
				if progress == CemeteryMission.Act.COMPLETE:
					notice = Notice.NONE
					g.story.open(g)
				else:
					g.enter_cemetery_story(progress)
		"map_market":
			if notice == Notice.LOCKED:
				notice = Notice.NONE
				g.sound.play("ui_confirm", -14)
				g.open_market(2, 2)
				g.previous_page = "story_map"
		"map_free_play":
			if notice in [Notice.LOCKED, Notice.ARRIVAL]:
				notice = Notice.NONE
				g.sound.play("ui_confirm", -14)
				g.change_screen("prepare")
		"map_boss": _select(g, Campaign.GATE_CHAPTER)
		"map_orbit", "map_tower":
			if not moving() and notice == Notice.NONE:
				g.sound.play("ui_confirm", -19)
				notice = {"map_orbit": Notice.ORBIT, "map_tower": Notice.TOWER}[key]
		_:
			if not key.begins_with("map_destination_"):
				return false
			_select(g, int(key.trim_prefix("map_destination_")))
	return true

func paint(g) -> void:
	var canvas: Node2D = g.paint_target
	var view: Rect2 = g.full_rect()
	atmosphere.paint(canvas, time)
	Festa.povo(canvas,atmosphere,time)
	_paint_trail(canvas)
	atmosphere.paint_bridge(canvas, bridge_open)
	_paint_horde(g)
	_paint_landmarks(g, view)
	_paint_header(g, view)
	if notice != Notice.NONE:
		_paint_notice(g, view)

func _paint_trail(canvas: Node2D) -> void:
	var end := offsets[selected] if moving() else maxf(offsets[1], distance)
	var start := travel_from if moving() else 0.0
	var low := minf(start, end)
	var high := maxf(start, end)
	for i in range(1, floori((high - low) / 22.0) + 1):
		var along := low + i * 22.0
		var shimmer := 0.5 + 0.5 * cos(time * 6.2 - along * 0.050 * facing)
		var at := atmosphere.project(point_at(along))
		canvas.draw_circle(at, 4.8 * atmosphere.scale, Color(1.0, 0.65, 0.27, 0.12 * shimmer))
		canvas.draw_circle(at, 2.5 * atmosphere.scale, Color(1.0, 0.76, 0.38, 0.46 + 0.30 * shimmer))

func _paint_horde(g) -> void:
	var canvas: Node2D = g.paint_target
	for slot in range(2, -1, -1):
		var offset := distance - float(slot) * 40.0 * facing
		var trail_position := point_at(offset)
		var direction := point_at(offset + 5.0 * facing) - point_at(offset - 5.0 * facing)
		var lane := direction.normalized().orthogonal() * float([0.0, 5.0, -5.0][slot])
		var foot := atmosphere.project(trail_position + lane)
		var scale: float = atmosphere.scale
		canvas.draw_set_transform(foot + Vector2(0, 1.5 * scale), 0.0, Vector2(1.0, 0.28))
		canvas.draw_circle(Vector2.ZERO, (12.5 - slot) * scale, Color(0.08, 0.055, 0.12, 0.44))
		canvas.draw_set_transform(Vector2.ZERO)
		if moving():
			var step := fposmod(time * 2.4 + slot * 0.37, 1.0)
			var puff := foot - direction.normalized() * (4.0 + step * 9.0) * scale
			canvas.draw_circle(puff, (2.0 + step * 4.0) * scale, Color(0.92, 0.73, 0.55, (1.0 - step) * 0.24))
		var kind := 1 if slot == 2 and 1 in g.data.owned else 0
		var tint: Color = [Color.WHITE, Color("e6e2cc"), Color("d1d5bd")][slot]
		g.actor.paint(canvas, kind, foot, (58.0 - slot * 2.0) * scale, time * 2.9 + slot * 0.27,
			"run" if moving() else "idle", time, 0.0, tint, direction.x < 0.0)

func _paint_landmarks(g, view: Rect2) -> void:
	var selectable := notice == Notice.NONE and not moving()
	for i in range(DESTINATIONS.size()):
		var destination: Dictionary = DESTINATIONS[i]
		var point := atmosphere.project(destination.pin)
		var available := is_available(g, i)
		var icon := point - Vector2(0, 11)
		var title := str(destination.label)
		if i == Campaign.CITY_CHAPTER and Campaign.city_needs_purchase(g.data):
			title += " · " + HordeMarket.amount(int(MonsterCatalog.AREAS[MonsterCatalog.CITY_AREA].price))
		var rect := _landmark_rect(g, view, point + Vector2(0, 10), title)
		var hit := rect.grow(4.0).merge(Rect2(icon - Vector2(22, 22), Vector2(44, 44)))
		var key := "map_destination_" + str(i)
		var hovered: bool = selectable and hit.has_point(g.get_local_mouse_position())
		var pronto:bool=i<int(g.data.story.cleared)
		var cor:=MINT if pronto else (GOLD if available else Color("9683b1"))
		rect=rect.grow_individual(25,8,12,8)
		rect.position.x=clampf(rect.position.x,view.position.x+12.,view.end.x-rect.size.x-12.)
		rect.position.y=clampf(rect.position.y,view.position.y+84.,view.end.y-rect.size.y-9.)
		hit=hit.merge(rect)
		g.home_menu.slab(g,rect,Color("19303c") if pronto else PLUM,Color.WHITE if hovered else cor,12.,4.)
		var centro:=rect.position+Vector2(21,rect.size.y*.5)
		g.paint_target.draw_circle(centro,20.,INK)
		g.paint_target.draw_arc(centro,19.,0.,TAU,34,cor,2.,true)
		if available:g.home_menu.label(g,str(i+1),centro+Vector2(0,7),23,cor,true,32,true)
		else:Festa.arte(g.paint_target,"reliquias",3,centro,27.)
		if pronto:g.paint_target.draw_polyline(PackedVector2Array([centro+Vector2(8,11),centro+Vector2(13,17),centro+Vector2(22,7)]),cor,3.,true)
		g.home_menu.label(g,title,rect.get_center()+Vector2(16,7),20,CREAM,true,rect.size.x-54,true,2)
		if selectable:
			g.home_menu.register(g, hit, key)
	var p:Vector2=atmosphere.project(Vector2(1207,687))
	var selo:=Rect2(clampf(p.x-126.,view.position.x+8.,view.end.x-260.),clampf(p.y,view.position.y+85.,view.end.y-74.),252.,60.)
	var aberta:bool=g.data.story.cleared>=1
	var livre:bool=g.vigia_diaria.livre(g)
	g.home_menu.slab(g,selo,Color("0f3647") if livre else PLUM,Festa.GELO if livre else GOLD,13,4)
	var centro:=selo.get_center()+Vector2(16,0)
	g.home_menu.label(g,"TORRE DA VIGIA",centro+Vector2(0,-1),21,CREAM,true,188,true)
	var estado:="DESAFIO DIÁRIO" if livre else ("VOLTE AMANHÃ" if aberta else "CONCLUA O CAPÍTULO 1")
	if g.vigia_diaria.pendente>=0:estado="RECEBER PRÊMIO"
	g.home_menu.label(g,estado,centro+Vector2(0,19),16,MINT if livre else GOLD,true,194,true)
	var marca:=selo.position+Vector2(29,30)
	if aberta:Festa.gema(g.paint_target,marca,24.,time)
	else:Festa.arte(g.paint_target,"reliquias",3,marca,34.)
	if selectable:
		g.home_menu.register(g,selo,"map_tower")
		g.home_menu.register(g, Rect2(atmosphere.project(Vector2(692, 125)), Vector2(52, 51)), "map_orbit")
		g.home_menu.register(g, Rect2(atmosphere.project(Vector2(1132, 484)), Vector2(156, 198) * atmosphere.scale), "map_tower")

func _landmark_rect(g, view: Rect2, top: Vector2, title: String) -> Rect2:
	var font: Font = g.home_menu.label_font
	var width := ceilf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x) + 30.0
	var x := clampf(top.x - width * 0.5, view.position.x + 16.0, view.end.x - width - 16.0)
	return Rect2(x, top.y, width, 30.0)

func _paint_landmark_label(g, rect: Rect2, title: String, hovered: bool) -> void:
	var font: Font = g.home_menu.label_font
	var baseline := rect.get_center() + Vector2(0, (font.get_ascent(19) - font.get_descent(19)) * 0.5)
	g.paint_target.draw_style_box(landmark_style, rect)
	g.home_menu.label(g, title, baseline, 19, GOLD if hovered else CREAM, true, -1, false, 1)

func _paint_marker(canvas: Node2D, center: Vector2, available: bool, hovered: bool) -> void:
	var radius := 13.5
	var rim := MINT if available else GOLD
	canvas.draw_circle(center + Vector2(0, 1), radius + 0.4, Color(INK, 0.74), false, 3.6, true)
	canvas.draw_circle(center, radius, Color(INK, 0.27), true, -1.0, true)
	canvas.draw_circle(center, radius, Color(rim, 0.98 if hovered else 0.83), false, 1.8, true)
	canvas.draw_arc(center, 10.3, 3.56, 4.58, 12, Color(rim.lightened(0.55), 0.55), 1.4, true)
	if not available:
		canvas.draw_arc(center - Vector2(0, 1.5), 3.55, PI, TAU, 12, rim, 1.6, true)
		canvas.draw_rect(Rect2(center + Vector2(-4.8, -1.5), Vector2(9.6, 7.6)), rim)
		canvas.draw_circle(center + Vector2(0, 2.15), 1.12, INK, true, -1.0, true)

func _paint_header(g, view: Rect2) -> void:
	_small_control(g, Rect2(view.position + Vector2(22, 21), Vector2(107, 49)), "VOLTAR", "map_back", 24)
	_small_control(g, Rect2(view.position + Vector2(143, 21), Vector2(162, 49)), "CAPÍTULOS", "story_open", 23, true)
	_small_control(g, Rect2(view.get_center().x - 182, view.position.y + 15, 364, 65), "MAPA DA HORDA", "", 36)
	g.story_view.paint_energy(g, Rect2(view.end.x - 294, view.position.y + 22, 271, 63))

func _small_control(g, rect: Rect2, title: String, key: String, size: int, primary := false) -> void:
	var face := rect
	if not key.is_empty() and g.pressed_button == key:
		face.position.y += 2
	var style: StyleBoxTexture = g.home_menu.play_style if primary else g.home_menu.panel_style
	g.paint_target.draw_style_box(style, face)
	g.home_menu.label(g, title, face.get_center() + Vector2(0, size * 0.34), size, CREAM, true, rect.size.x - 23, false, 3)
	if not key.is_empty():
		g.home_menu.register(g, rect, key)

func _paint_notice(g, view: Rect2) -> void:
	if notice == Notice.ARRIVAL and selected == Campaign.CITY_CHAPTER:
		if MonsterCatalog.CITY_AREA in g.data.areas:
			_paint_city_ready(g, view)
		else:
			_paint_city_offer(g, view)
		return
	var card := Rect2(view.end.x - 418.0, view.get_center().y - 92.0, 390.0, 213.0)
	var final_disponivel:=notice==Notice.ARRIVAL and selected==Campaign.GATE_CHAPTER and int(g.data.story.cleared)>Campaign.GATE_CHAPTER
	if final_disponivel:card.size.y+=54
	var cemetery_arrival := notice == Notice.ARRIVAL and selected == 0
	var title := str(DESTINATIONS[selected].label)
	var body := "Deseja iniciar?"
	var extra := ""
	match notice:
		Notice.ARRIVAL:
			if selected == 0:
				var progress: int = g.cemetery_progress()
				body = CemeteryMission.TITLES[progress] if progress < CemeteryMission.Act.COMPLETE else "Capítulo concluído"
				extra = "A horda quer saber por que acordou." if progress == CemeteryMission.Act.KEYS else "Retome a história do cemitério."
				if g.cemetery_keys_ready():
					extra = "Chaves reunidas. Vá até o Ossuário."
				elif progress == CemeteryMission.Act.SEALS:
					var seals: int = CemeteryMission.count_found(g.cemetery_seals())
					extra = "Vá até o Ossuário." if seals == CemeteryMission.KEY_COUNT else "%d de %d selos guardados." % [seals, CemeteryMission.KEY_COUNT]
				card.size.y += 52.0
			elif selected == 2:
				extra = "O Vulto ligou as máquinas da fábrica."
			elif selected == Campaign.GATE_CHAPTER:
				extra = "Traga três aliados e enfrente o Vulto."
				if final_disponivel:
					body="Mundo 1 concluído"
					extra="Reveja as cenas ou jogue de novo."
		Notice.LOCKED:
			body = "Capítulo fechado"
			extra = "Conclua a Indústria para entrar." if selected == Campaign.GATE_CHAPTER else "Complete o capítulo anterior."
		Notice.ORBIT:
			title = "SINAL ORBITAL"
			body = "A antena está captando algo."
			extra = "O sinal vem de fora da atmosfera."
		Notice.TOWER:
			title="TORRE DA VIGIA"
			if g.data.story.cleared<1:
				body="Torre fechada"
				extra="Conclua o Capítulo 1 para entrar."
			elif g.vigia_diaria.pendente>=0:
				body="Prêmio pendente"
				extra=g.vigia_diaria.ultimo
			elif g.vigia_diaria.livre(g):
				body="Uma tentativa por dia"
				extra="Diamantes × túneis concluídos (mín. 1)"
			else:
				body="Volte amanhã"
				extra=g.vigia_diaria.ultimo if g.vigia_diaria.dia_resultado==g.vigia_diaria.hoje() else "A tentativa de hoje já foi usada."
	g.home_menu.slab(g, card, Color("211530"), Color("c49b69"), 18, 6)
	g.home_menu.corners(g, card)
	var center := card.get_center().x
	g.home_menu.label(g, title, Vector2(center, card.position.y + 43), 32, CREAM, true, 345, true, 3)
	g.home_menu.label(g, body, Vector2(center, card.position.y + 91), 25, CREAM, true, 346)
	if not extra.is_empty():
		g.home_menu.label(g, extra, Vector2(center, card.position.y + 121), 19, MINT, true, 346)
	var y := card.end.y - 61.0
	if final_disponivel:_small_control(g,Rect2(card.position.x+16,y-52,358,46),"REVER AS CENAS","rever_portao",22,true)
	if cemetery_arrival:
		var cost: int = g.story.entry_cost(g.data, "cemetery_pass", g.cemetery_progress(), g.cemetery_progress())
		var entry := "JOGAR HISTÓRIA · %d ENERGIA" % cost if cost > 0 else "RETOMAR HISTÓRIA"
		if g.cemetery_progress() == CemeteryMission.Act.COMPLETE:
			entry = "VER CAPÍTULOS"
		_small_control(g, Rect2(card.position.x + 16, y - 52.0, 358, 46), entry, "map_cemetery_story", 22, true)
		_small_control(g, Rect2(card.position.x + 16, y, 146, 46), "VOLTAR", "map_cancel", 22)
		_small_control(g, Rect2(card.position.x + 170, y, 204, 46), "FREE PLAY", "map_start", 23)
	elif notice==Notice.TOWER and (g.vigia_diaria.livre(g) or g.vigia_diaria.pendente>=0):
		_small_control(g,Rect2(card.position.x+16,y,145,46),"VOLTAR","map_cancel",22)
		if g.vigia_diaria.pendente>=0:_small_control(g,Rect2(card.position.x+169,y,205,46),"RECEBER","torre_receber",22,true)
		else:_small_control(g,Rect2(card.position.x+169,y,205,46),"JOGAR","torre_jogar",22,true)
	elif notice == Notice.LOCKED and selected == Campaign.GATE_CHAPTER:
		_small_control(g, Rect2(center - 82, y, 164, 46), "VOLTAR", "map_cancel", 23)
	elif notice == Notice.ARRIVAL or notice == Notice.LOCKED:
		_small_control(g, Rect2(card.position.x + 16, y, 146, 46),
			"VOLTAR" if notice == Notice.ARRIVAL else "MODO LIVRE",
			"map_cancel" if notice == Notice.ARRIVAL else "map_free_play", 23)
		_small_control(g, Rect2(card.position.x + 170, y, 204, 46),
			"INICIAR" if notice == Notice.ARRIVAL else "VER NO MERCADO",
			"map_start" if notice == Notice.ARRIVAL else "map_market", 24, true)
	else:
		_small_control(g, Rect2(center - 82, y, 164, 46), "VOLTAR", "map_cancel", 23)

func _paint_city_offer(g, view: Rect2) -> void:
	var card := Rect2(view.end.x - 446, view.get_center().y - 151, 416, 306)
	var center := card.get_center().x
	var top := card.position.y
	var left := card.position.x + 20.0
	var width := card.size.x - 40.0
	var price := int(MonsterCatalog.AREAS[MonsterCatalog.CITY_AREA].price)
	var balance := int(g.data.wallet)
	var can_play := not Campaign.city_needs_purchase(g.data)
	Decor.frame(g, card, Color("211530"), Color("c49b69"), true)
	g.home_menu.label(g, "CIDADE", Vector2(center, top + 48), 34, CREAM, true, 345, true, 3)
	var subtitle := "Adicione à rota do modo livre" if can_play else "Capítulo 2 disponível para compra"
	g.home_menu.label(g, subtitle, Vector2(center, top + 78), 20, MINT, true, width)
	var price_box := Rect2(left + 22, top + 93, width - 44, 40)
	g.panel(price_box, PLUM, Color("a78051"), 9)
	g.scenery.sprite(g.paint_target, g.art.items[1], Vector2(price_box.position.x + 50, top + 113), 28)
	g.home_menu.label(g, "%s MOEDAS" % HordeMarket.amount(price), Vector2(center + 13, top + 120), 23, GOLD)
	var status := "Saldo de %s moedas" % HordeMarket.amount(balance)
	if balance < price:
		status += " · Faltam %s" % HordeMarket.amount(price - balance)
	g.home_menu.label(g, status, Vector2(center, top + 158), 17, CREAM, true, width)
	var buy := Rect2(left, top + 175, width, 53)
	if balance >= price:
		Decor.button(g, buy, "COMPRAR CIDADE", "map_buy_city", 24, "gold")
	else:
		g.market.status_stamp(g, buy, "COMPRAR CIDADE", Color("b9aac6"))
	var nav_y := top + 244
	var nav_width := (width - (16.0 if can_play else 8.0)) / (3.0 if can_play else 2.0)
	_small_control(g, Rect2(left, nav_y, nav_width, 43), "VOLTAR", "map_cancel", 20)
	_small_control(g, Rect2(left + nav_width + 8, nav_y, nav_width, 43), "MODO LIVRE", "map_free_play", 20)
	if can_play:
		_small_control(g, Rect2(left + 2 * (nav_width + 8), nav_y, nav_width, 43), "HISTÓRIA", "map_start", 20)

func _paint_city_ready(g, view: Rect2) -> void:
	var card := Rect2(view.end.x - 446, view.get_center().y - 123, 416, 246)
	var center := card.get_center().x
	var top := card.position.y
	Decor.frame(g, card, Color("281c36"), Color("c49b69"), true)
	g.home_menu.label(g, "CIDADE", Vector2(center, top + 51), 35, CREAM, true, 338, true, 3)
	Decor.plaque(g, Rect2(card.position + Vector2(22, 67), Vector2(card.size.x - 44, 42)), "gaveta")
	g.home_menu.label(g, "A RUA SEM LUZ", Vector2(center, top + 94), 22, CREAM, true, 344)
	g.home_menu.label(g, "Capítulo 2 disponível", Vector2(center, top + 142), 20, MINT, true, 344)
	Decor.button(g, Rect2(card.position + Vector2(22, 169), Vector2(125, 51)), "VOLTAR", "map_cancel", 20)
	Decor.button(g, Rect2(card.position + Vector2(158, 166), Vector2(235, 56)), "VER CAPÍTULO 2", "map_start", 23, "gold")
