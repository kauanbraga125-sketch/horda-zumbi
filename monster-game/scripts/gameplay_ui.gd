class_name HordeGameplayUI
extends RefCounted

var ground_texture: AtlasTexture

func _init() -> void :
	ground_texture = AtlasTexture.new()
	ground_texture.atlas = preload("res://assets/art/gameplay-ground-v83.png")
	ground_texture.region = Rect2(0, 94, 2172, 552)
	ground_texture.filter_clip = true

func hud_layout(view: Rect2) -> Dictionary:
	var left = view.position.x + 28
	var top = view.position.y + 20
	var widths = [190.0, 168.0, 154.0, 170.0]
	var counters: Array[Rect2] = []
	for width in widths:
		counters.append(Rect2(left, top, width, 78))
		left += width + 12
	var pause_rect = Rect2(view.end.x - 100, top, 72, 76)
	return {"counters": counters, "pause": pause_rect, 
		"location": Vector2(view.position.x + 32, top + 107), 
		"effect": Rect2(pause_rect.position.x - 332, top, 308, 78)}

func counter_target(g, index: int) -> Vector2:
	if g.runner.sky.active and index == 2:
		return g.runner.sky.visual.soul_target(g.full_rect())
	if g.runner.space.active:
		var d = g.runner.space.visual.layout(g.full_rect())
		return d.coins.get_center() if index==3 else d.horde.get_center()
	var rect: Rect2 = hud_layout(g.full_rect()).counters[index]
	return rect.position + Vector2(39, 52)

func glyph(g, kind: String, point: Vector2, size: float, color: Color) -> void :
	match kind:
		"pause":
			for x in [-0.23, 0.1]:
				g.draw_rect(Rect2(point + Vector2(x * size, - size * 0.35), Vector2(size * 0.15, size * 0.7)), color)
		"play":
			g.draw_colored_polygon(PackedVector2Array([point + Vector2(-0.3, -0.4) * size, 
				point + Vector2(0.38, 0) * size, point + Vector2(-0.3, 0.4) * size]), color)
		"retry":
			g.draw_arc(point, size * 0.34, -0.6, 4.7, 28, color, maxf(3, size * 0.11), true)
			g.draw_colored_polygon(PackedVector2Array([point + Vector2(0, -0.53) * size, 
				point + Vector2(0.31, -0.31) * size, point + Vector2(-0.04, -0.1) * size]), color)
		"home":
			g.draw_colored_polygon(PackedVector2Array([point + Vector2(-0.48, -0.04) * size, 
				point + Vector2(0, -0.48) * size, point + Vector2(0.48, -0.04) * size, 
				point + Vector2(0.34, -0.04) * size, point + Vector2(0.34, 0.4) * size, 
				point + Vector2(0.1, 0.4) * size, point + Vector2(0.1, 0.09) * size, 
				point + Vector2(-0.1, 0.09) * size, point + Vector2(-0.1, 0.4) * size, 
				point + Vector2(-0.34, 0.4) * size, point + Vector2(-0.34, -0.04) * size]), color)
		"check":
			g.draw_polyline(PackedVector2Array([point + Vector2(-0.31, -0.01) * size, 
				point + Vector2(-0.07, 0.23) * size, point + Vector2(0.35, -0.25) * size]), color, maxf(2.5, size * 0.14), true)
		"distance":
			var origin = point - Vector2(size * 0.3, size * 0.42)
			g.draw_line(origin - Vector2(0, 2), origin + Vector2( - size * 0.06, size * 0.93), color, 2.5, true)
			var cell = size * 0.17
			g.draw_rect(Rect2(origin, Vector2(cell * 4, cell * 3)), color)
			for row in range(3):
				for col in range(4):
					if (row + col) % 2 == 0: g.draw_rect(Rect2(origin + Vector2(col, row) * cell, Vector2.ONE * cell), Color("31203f"))

func hud(g) -> void :
	if g.runner.sky.active:
		g.runner.sky.visual.hud(g, g.runner)
		return
	if g.runner.sewer.active:
		g.runner.sewer.visual.hud(g,g.runner.sewer);return
	if g.runner.space.active:
		g.runner.space.paint_hud(g)
		return
	var d = hud_layout(g.full_rect())
	var labels = ["DISTÂNCIA", "HORDA", "ALMAS", "MOEDAS"]
	var horde_size: int = g.runner.active_count() + g.runner.unleashed.visible_reinforcements(g.runner)
	var values = [str(g.runner.distance()) + " m", str(horde_size), str(g.runner.souls), str(g.runner.coins)]
	for i in range(4):
		var rect: Rect2 = d.counters[i]
		g.home_menu.slab(g, rect, Color("21152e"), Color("bd915b"), 12, 3)
		g.home_menu.label(g, labels[i], rect.position + Vector2(15, 23), 15, g.MINT, false, rect.size.x - 28)
		var centre = rect.position + Vector2(37, 52)
		if i == 0: glyph(g, "distance", centre, 30, g.CREAM)
		elif i == 1:
			if g.runner.webbound.active(): g.webbound_view.portrait(g, centre)
			elif g.runner.underbite.active(): g.underbite_view.icon(g.paint_target, centre, 23.0)
			elif g.runner.grave_grinder.active(): g.grinder_view.icon(g.paint_target, centre, 23.0, g.ui_time)
			elif g.runner.unleashed.active(): g.unleashed_view.icon(g, centre, 23.0)
			elif g.runner.gravewing.active(): g.gravewing_view.portrait(g, centre)
			elif g.runner.titan.active(): g.titan_view.portrait(g, centre)
			elif g.runner.bone_spring.active(): g.bone_view.portrait(g, centre)
			else: g.scenery.sprite(g, g.actor.zombie.portrait, centre + Vector2(0, sin(g.ui_time * 2.5) * 1.5), 47, Color.WHITE, sin(g.ui_time * 2.5) * 0.045)
		elif i == 2: g.animated_soul(centre, 44, g.ui_time)
		else: g.scenery.sprite(g, g.art.items[1], centre + Vector2(0, sin(g.ui_time * 2) * 1.4), 39 + g.coin_pulse * 3, Color.WHITE, sin(g.ui_time * 1.8) * 0.035)
		var inset = 62 if i == 0 else 69
		g.home_menu.label(g, values[i], rect.position + Vector2(inset, 62), 30, g.GOLD if i >= 2 else g.CREAM, false, rect.size.x - inset - 12)
	g.hub.eye(g, d.counters[3].position + Vector2(29, 103), 27)
	g.home_menu.label(g, str(g.data.eyes), d.counters[3].position + Vector2(54, 112), 22, Color("dda7ff"), false, 100)
	var pause_rect: Rect2 = d.pause
	g.home_menu.slab(g, pause_rect, Color("493053"), Color("bd915b"), 12, 4)
	glyph(g, "pause", pause_rect.get_center(), 40, g.CREAM)
	g.home_menu.register(g, pause_rect, "pause")
	var area: Dictionary = MonsterCatalog.AREAS[g.runner.area()]
	var location := str(area.name).to_upper()
	if g.lab_active:
		location = "TESTE  •  " + g.LAB_LABELS[g.LAB_KINDS.find(g.lab_kind)]
	elif not g.runner.is_story_course() and g.runner.fabrica.visivel(g.runner) >= 0:
		location = preload("res://scripts/industria/roteiro.gd").NOMES[g.runner.fabrica.visivel(g.runner)].to_upper()
	elif g.runner.city_district() >= 0:
		location = str(g.runner.Distritos.BAIRROS[g.runner.city_district()][1]).to_upper()
	elif g.runner.cemetery.active and g.runner.cemetery.sector >= 0:
		location += "  •  " + g.runner.cemetery.location().to_upper()
	elif g.runner.pursuit.active or g.runner.story_course.has("city_alley_after"):
		location += "  •  " + g.scenery.CityStreets.location(g.runner)
	elif g.runner.is_story_course():
		location += "  •  CAPÍTULO " + str(int(g.story.attempt) + 1)
	if not g.lab_active and not g.runner.is_story_course() and not g.runner.cemetery_mission.active() and g.runner.tunnel_number() > 0 and not g.runner.inside_tunnel():
		if g.runner.fabrica.visivel(g.runner)>=0:
			location += "  •  APÓS O " + g.industria.piso.placa(g.runner.tunnel_number())
		else: location += "  •  TÚNEL " + str(g.runner.tunnel_number())
	if g.runner.fabrica.visivel(g.runner)>=0 and g.runner.inside_tunnel() and not g.runner.space.active:
		location += "  •  " + g.industria.piso.placa(g.runner.tunnel_number())
	g.home_menu.label(g, location, d.location, 19, area.color, false, 680)
	if g.lab_active and g.lab_kind == "sky" and not g.runner.sky.pending:
		var retry = Rect2(pause_rect.end.x - 182.0, pause_rect.end.y + 12.0, 182.0, 41.0)
		g.button(retry, "TENTAR DE NOVO", "lab_sky_restart", Color("513c67"), -2, 16)
	var effect: Rect2 = d.effect
	if g.runner.space.active:
		g.runner.space.paint_hud(g)
	elif g.runner.awakening.active(): g.awakening_view.hud(g, effect)
	elif g.runner.scrap.active(): g.scrap_view.hud(g, effect)
	elif g.runner.bone_spring.active(): g.bone_view.hud(g, effect)
	elif g.runner.titan.active(): g.titan_view.hud(g, effect)
	elif g.runner.gravewing.active(): g.gravewing_view.hud(g, effect)
	elif g.runner.webbound.active(): g.webbound_view.hud(g, effect)
	elif g.runner.underbite.active(): g.underbite_view.hud(g, effect)
	elif g.runner.grave_grinder.active(): g.grinder_view.hud(g, effect)
	elif g.runner.unleashed.active(): g.unleashed_view.hud(g, effect)
	elif g.runner.blessings.active(): g.runner.blessings.paint_hud(g,effect)
	elif g.runner.perk_left > 0:
		g.home_menu.slab(g, effect, Color("33203f"), Color("a582bd"), 12, 3)
		g.scenery.sprite(g, g.art.power(g.runner.perk_kind, g.ui_time), effect.position + Vector2(35, 41), 51)
		g.home_menu.label(g, "SUPER FLY" if g.runner.perk_kind == 3 else "MASCARADO", effect.position + Vector2(71, 29), 20, g.MINT, false, effect.size.x - 84)
		var power_note = "ESCUDO " + str(g.runner.shields) if g.runner.shields > 0 else "PODER ATIVO"
		if g.runner.perk_kind == 2:

			power_note = "FORÇA %d  (%d × %d)" % [g.runner.active_count() * g.runner.member_force(), g.runner.active_count(), g.runner.member_force()]
		if g.runner.bird.sinaleiro_slot() != null:
			power_note = "%d s  •  %s" % [ceili(g.runner.perk_left), power_note]
		g.home_menu.label(g, power_note, effect.position + Vector2(72, 53), 17, g.CREAM, false, effect.size.x - 84)

	elif g.runner.boost_left > 0:
		g.home_menu.slab(g, effect, Color("483142"), Color("d2a35c"), 12, 3)
		g.scenery.sprite(g, g.actor.zombie.portrait, effect.position + Vector2(35, 41), 48)
		g.home_menu.label(g, "FRENESI", effect.position + Vector2(72, 36), 24, g.GOLD, false, effect.size.x - 84)
		var boost_note := "IMPLACÁVEL" if g.runner.boost_protected() else "ACELERAÇÃO"
		if g.runner.bird.sinaleiro_slot() != null:
			boost_note = "%d s  •  %s" % [ceili(g.runner.boost_left), boost_note]
		g.home_menu.label(g, boost_note, effect.position + Vector2(73, 61), 18, g.CREAM, false)
	var apito_bird = g.runner.bird.apito_slot()
	if apito_bird!=null and apito_bird.apito.power_left>0:
		var extra = 84.0 if (g.runner.blessings.active() or g.runner.awakening.active() or g.runner.scrap.active() or g.runner.bone_spring.active() or g.runner.titan.active() or g.runner.gravewing.active() or g.runner.webbound.active() or g.runner.underbite.active() or g.runner.grave_grinder.active() or g.runner.unleashed.active() or g.runner.perk_left>0 or g.runner.boost_left>0) else 0.0
		var rect = Rect2(effect.position+Vector2(75,extra),Vector2(233,61))
		g.home_menu.slab(g,rect,Color("513421"),Color("efad54"),12,3)
		g.home_menu.label(g,"APITO  •  FORÇA ×2",rect.get_center()+Vector2(0,3),20,g.GOLD)
		g.paint_target.draw_rect(Rect2(rect.position+Vector2(18,47),Vector2(197*apito_bird.apito.power_left/3.0,3)),Color("ffca67"))
	if g.runner.inside_tunnel() and not g.runner.space.active and g.runner.fabrica.visivel(g.runner)<0:
		var number: int = g.runner.tunnel_number()
		var description := "TÚNEL %d" % number
		if g.runner.cemetery.active and not g.runner.cemetery.mixed_route:
			if g.runner.cemetery_mission.act == HordeRun.CemeteryMission.Act.TUNNEL:
				description = "TÚNEL %d DE %d" % [number, HordeRun.CemeteryMission.CITY_TUNNEL]
			else:
				description = "TÚNEL %d DE %d" % [g.runner.cemetery.tunnel_slot(number), g.runner.cemetery.SECTORS.size()]
		g.home_menu.label(g, description, Vector2(g.full_rect().get_center().x, d.location.y + 43), 24, g.GOLD)
	for car in g.runner.entities:
		if g.runner.tutorial_hints() and car.kind == "car" and car.rushing and car.warned and not car.taken and car.x > HordeRun.ANCHOR:
			var warn = Rect2(g.full_rect().end.x - 370, d.location.y + 26, 292, 52)
			g.home_menu.slab(g, warn, Color("6c2f39"), g.GOLD, 12, 3)
			g.home_menu.label(g, "CARRO!  PULE!", warn.get_center() + Vector2(0, 10), 26, g.GOLD)
			break

	if g.runner.tutorial_hints() and g.runner.elapsed < 7 and not g.runner.space.active and g.toast_left <= 0:
		g.home_menu.slab(g, Rect2(405, g.full_rect().position.y + 107, 711, 74), Color("241a32"), g.GOLD, 12, 2)
		g.wrapped("TOQUE PARA PULAR. SEGURE PARA IR MAIS LONGE. TOQUE DE NOVO AO POUSAR.", Vector2(425, g.full_rect().position.y + 135), 670, 19, g.CREAM, 2)
	elif not g.torre.ligada and not g.runner.pursuit.active and g.runner.speech_left > 0 and not g.runner.speech_text.is_empty() and g.toast_left <= 0: dialogue(g)
	if g.lab_active and g.lab_kind != "space":
		g.button(Rect2(g.full_rect().end.x - 226, g.full_rect().end.y - 64, 205, 43), "OCULTAR COLISÕES" if g.lab_hitboxes else "COLISÕES", "lab_hitboxes", Color("513c67"), -2, 17)
		if g.lab_kind == "powers":
			for i in range(4):
				g.button(Rect2(30 + i * 215, g.full_rect().end.y - 64, 202, 43), ["FRENESI", "SUPER FLY", "MASCARADO", "PROTEÇÃO: " + ("SIM" if int(g.runner.levels.get("frenzy", 0)) > 0 else "NÃO")][i], "lab_power_" + ["boost", "fly", "mask", "upgrade"][i], Color("4c786a"), -2, 17)

func pause_layout(view: Rect2) -> Dictionary:
	var size = Vector2(clampf(view.size.x * 0.86, 1120, 1480), clampf(view.size.y * 0.81, 568, 700))
	var frame = Rect2(view.get_center() - size * 0.5, size)
	var body = Rect2(frame.position + Vector2(28, 128), frame.size - Vector2(56, 156))
	var right_width = clampf(body.size.x * 0.3, 302, 405)
	var gap = 14.0
	var row_height = (body.size.y - gap * 2) / 3.0
	var rows: Array[Rect2] = []
	for i in range(3): rows.append(Rect2(body.position + Vector2(0, i * (row_height + gap)), Vector2(body.size.x - right_width - 24, row_height)))
	var x = body.end.x - right_width
	var first = clampf(row_height * 0.82, 92, 112)
	var other = clampf(row_height * 0.7, 78, 94)
	var small = 62.0
	var space = (body.size.y - first - other * 2 - small) / 3.0
	var resume = Rect2(x, body.position.y, right_width, first)
	var retry = Rect2(x, resume.end.y + space, right_width, other)
	var home = Rect2(x, retry.end.y + space, right_width, other)
	var settings = Rect2(x, body.end.y - small, right_width, small)
	return {"frame": frame, "rows": rows, "resume": resume, "retry": retry, "home": home, "settings": settings}

func action_button(g, rect: Rect2, label: String, action: String, kind: String, primary: bool = false) -> void :
	var face = rect
	if g.pressed_button == action: face.position.y += 3
	if primary: g.draw_texture_rect(g.home_menu.play_texture, face, false)
	else: g.home_menu.slab(g, face, Color("533b65"), Color("a781a3"), 13, 5)
	var icon_point = Vector2(face.position.x + 40, face.get_center().y)
	if kind == "settings": g.home_menu.gear(g, icon_point, 15, 0)
	else: glyph(g, kind, icon_point, 34 if primary else 29, g.CREAM)
	var text_size = 28 if primary else (20 if kind == "settings" else 25)
	g.home_menu.label(g, label, face.get_center() + Vector2(16, text_size * 0.35), text_size, g.CREAM, true, face.size.x - 93)
	g.home_menu.register(g, rect, action)

func running_icon(g, point: Vector2, height: float) -> void :
	for i in range(3):
		var at = point + Vector2( - height * 0.42, - height * (0.27 - i * 0.22))
		g.draw_line(at - Vector2(height * (0.2 + i * 0.05), 0), at, g.GOLD * Color(1, 1, 1, 0.8), 3, true)
	g.actor.paint(g, 0, point + Vector2(5, height * 0.5), height, g.ui_time * 0.85, "run", g.ui_time, 0, Color.WHITE, false, 0, false)

func pause(g) -> void :
	g.draw_rect(g.full_rect(), Color(0.025, 0.012, 0.055, 0.64))
	var d = pause_layout(g.full_rect())
	var frame: Rect2 = d.frame
	g.draw_style_box(g.home_menu.panel_style, frame)
	g.home_menu.corners(g, frame.grow(-3), Color("f6c46f"))
	g.home_menu.label(g, "PAUSA", frame.position + Vector2(32, 62), 47, g.GOLD, false, 370, true, 3)
	var challenges:bool=g.runner.pursuit.active and g.runner.pursuit.extra.show_goals
	if g.runner.pursuit.active:
		g.button(Rect2(frame.position+Vector2(266,31),Vector2(256,57)),"VER MISSÕES" if challenges else "VER DESAFIOS","avenue_goals",Color("524266"),-2,19)
	if g.runner.fabrica.ativo:
		g.home_menu.label(g,"O SEGUNDO TURNO   •   CAPÍTULO 3", frame.position + Vector2(34, 96), 21, g.MINT, false, frame.size.x - 430)
	elif challenges:
		g.home_menu.label(g,"AVENIDA TRAVADA  •  DESAFIOS OPCIONAIS",frame.position+Vector2(34,109),20,g.MINT,false,frame.size.x-430)
	else:
		g.home_menu.label(g, "MISSÕES DA FUGA • CAPÍTULO " + str(int(g.data.mission_tier) + 1), frame.position + Vector2(34, 96), 21, g.MINT, false, frame.size.x - 430)
	var chip_y = frame.position.y + 37
	var souls = Rect2(frame.end.x - 217, chip_y, 183, 48)
	var level = Rect2(souls.position.x - 137, chip_y, 123, 48)
	g.home_menu.slab(g, level, Color("25192f"), Color("8b6c8b"), 10, 2)
	g.home_menu.label(g, "NÍVEL " + str(g.data.player_level), level.get_center() + Vector2(0, 8), 20, g.CREAM, true, level.size.x - 20)
	g.home_menu.slab(g, souls, Color("25192f"), Color("8b6c8b"), 10, 2)
	g.animated_soul(souls.position + Vector2(25, 24), 39, g.ui_time)
	g.home_menu.label(g, str(g.runner.souls) + " ALMAS", souls.position + Vector2(49, 32), 22, g.MINT, false, souls.size.x - 60)
	if g.runner.fabrica.ativo:
		g.industria.pausa(g,d.rows)
	elif challenges:
		preload("res://scripts/avenue_challenges.gd").progress(g,d.rows)
	else:
		var missions = MonsterCatalog.active_missions(int(g.data.mission_tier),g.data)
		for i in range(3):
			var mission: Dictionary = missions[i]
			var row: Rect2 = d.rows[i]
			var count = mini(int(mission.target), maxi(0, int(g.data.mission_progress.get(mission.id, 0))))
			var done = mission.key in g.data.claimed
			g.views.card(g, row, done)
			var icon_point = Vector2(row.position.x + 53, row.get_center().y)
			if mission.stat == "boost": running_icon(g, icon_point, 76)
			else: g.views.mission_icon(g, mission, icon_point, 74)
			var text_x = row.position.x + 110
			g.home_menu.label(g, mission.title, Vector2(text_x, row.position.y + row.size.y * 0.29), 24, g.GOLD, false, row.size.x - 236)
			var status = "CONCLUÍDA" if done else "FALTAM " + str(maxi(0, int(mission.target) - count)) + (" M" if mission.stat in ["distance", "boost"] else "")
			var status_y = row.position.y + row.size.y * 0.54
			if done:
				g.draw_circle(Vector2(text_x + 10, status_y - 6), 12, g.MINT)
				glyph(g, "check", Vector2(text_x + 10, status_y - 6), 16, Color("24483b"))
			g.home_menu.label(g, status, Vector2(text_x + (30 if done else 0), status_y), 19, g.MINT if done else g.GOLD, false, row.size.x - 245)
			var bar = Rect2(text_x, row.end.y - 28, row.size.x - 325, 12)
			g.progress_bar(bar, float(count) / maxf(1, float(mission.target)), g.MINT if done else g.GOLD)
			g.home_menu.label(g, str(count) + " / " + str(mission.target) + (" m" if mission.stat in ["distance", "boost"] else ""), Vector2(bar.end.x + 12, bar.position.y + 12), 16, g.MINT if done else g.CREAM, false, 90)
			g.animated_soul(Vector2(row.end.x - 100, row.position.y + row.size.y * 0.47), 40, g.ui_time + i)
			g.home_menu.label(g, "+" + str(mission.ritual), Vector2(row.end.x - 75, row.position.y + row.size.y * 0.47 + 9), 25, g.MINT, false, 66)
	action_button(g, d.resume, "CONTINUAR", "resume", "play", true)
	action_button(g, d.retry, "RECOMEÇAR", "retry", "retry")
	action_button(g, d.home, "MENU", "home", "home")
	action_button(g, d.settings, "CONFIGURAÇÕES", "settings", "settings")

func ground(g, offset: float, terrain_run: HordeRun = null) -> void:
	var run: HordeRun = g.runner if terrain_run == null else terrain_run
	var exiting = run.sewer.active and run.sewer.phase == "exit"
	var descending = run.sewer.active and run.sewer.phase == "entry"
	var bank_start: float = run.sewer.exit_bank(run) if exiting else -INF
	var lift: float = run.sewer.exit_rise(run)-run.sewer.EXIT_ELEVATION if exiting else 0.0
	var left: float = maxf(g.scenery.view_left, bank_start)
	var right: float = g.scenery.view_right
	var edge: float = g.scenery.road_end(run)
	var resume: float = g.scenery.road_resume(run)
	var has_opening = not is_inf(edge)
	var cut_pits: bool = terrain_run == null and g.paint_target == g.pit_view.road
	var vale_span: Vector2 = Vector2.ZERO
	if not run.sewer.active and not has_opening:
		vale_span = g.art.vale.visible_ground(run, left, right)
	for segment in run.terrain.segments:
		var start = maxf(left, float(segment.start)-offset)
		var end = minf(right, float(segment.end)-offset)
		var floor_y = HordeRun.FLOOR-float(segment.height)+lift
		var spans: Array = [Vector2(start, end)]
		if has_opening:
			spans = [Vector2(start,minf(end,edge)),Vector2(maxf(start,resume),end)]
		if cut_pits:
			spans = g.pit_view.cut_ground(spans)
		for span in spans:
			var x1 = float(span.x)
			var x2 = float(span.y)
			if x1 >= x2: continue
			var near_lip = has_opening and absf(x2-edge)<.1
			var far_lip = has_opening and absf(x1-resume)<.1
			var exit_lip = exiting and absf(x1-bank_start)<.1
			var body_bottom = g.scenery.view_bottom
			if has_opening:
				body_bottom = maxf(body_bottom+run.sewer.entry_drop(),floor_y+192.0)
			if far_lip or (has_opening and x1>=resume):
				body_bottom = minf(body_bottom,floor_y+run.sewer.encounter.ROAD_THICKNESS)
			if exiting: body_bottom = maxf(body_bottom,floor_y+192.0)
			var bank = PackedVector2Array()
			if near_lip:
				bank = HordeTerrainArt.sewer_bank_outline(x1,edge,floor_y,body_bottom)
			elif far_lip or exit_lip:
				bank = HordeTerrainArt.sewer_bank_outline(x2,resume if far_lip else bank_start,floor_y,body_bottom,true)
			ground_span(g, run, offset, x1, x2, floor_y, body_bottom, bank, vale_span)
			if near_lip: HordeTerrainArt.sewer_lip(g,edge,floor_y)
			if far_lip: HordeTerrainArt.pit_edge(g,resume,floor_y,true)
		if float(segment.height)>0:
			for i in range(2):
				var elevation_edge = float(segment.start if i==0 else segment.end)-offset
				if elevation_edge<left or elevation_edge>right: continue
				if has_opening and elevation_edge>edge and elevation_edge<resume: continue
				HordeTerrainArt.elevation(g,elevation_edge,floor_y,float(segment.height),i==1)

func ground_span(g, run: HordeRun, offset: float, start: float, end: float, floor_y: float, bottom: float, bank: PackedVector2Array, vale_span: Vector2) -> void:
	if bank.is_empty() and not run.sewer.active and not run.space.active and run.fabrica.visivel(run)>=0:
		var faixa: Vector2 = g.industria.piso.limite(run,start,end)
		if faixa.y>faixa.x:
			var metal: Texture2D = g.industria.textura("maquinas")
			if metal != null:
				if start<faixa.x: stone_span(g,offset,start,faixa.x,floor_y,bottom,bank)
				g.industria.piso.plataforma(g.paint_target,metal,offset,faixa.x,faixa.y,floor_y,bottom)
				if g.paint_target==g.pit_view.road:
					for abertura in g.pit_view.openings:
						if absf(abertura.position.y-floor_y)>.1: continue
						if absf(faixa.y-abertura.position.x)<.1:
							g.industria.piso.borda(g.paint_target,metal,faixa.y,floor_y,false,faixa.y-faixa.x)
						if absf(faixa.x-abertura.end.x)<.1:
							g.industria.piso.borda(g.paint_target,metal,faixa.x,floor_y,true,faixa.y-faixa.x)
				if faixa.y<end: stone_span(g,offset,faixa.y,end,floor_y,bottom,bank)
				return
	if vale_span != Vector2.ZERO and bank.is_empty() and run.is_story_course() and run.area() == MonsterCatalog.VALE_ANOMALIAS:
		g.art.vale.paint_ground(g.paint_target, run,
			Rect2(start, floor_y, end - start, bottom - floor_y), vale_span, offset, false)
		return
	var left := maxf(start, vale_span.x)
	var right := minf(end, vale_span.y)
	if vale_span == Vector2.ZERO or right <= left or not bank.is_empty():
		stone_span(g, offset, start, end, floor_y, bottom, bank)
		return
	var fade: float = g.art.vale.TUNNEL_BLEND
	var left_band := minf(end, vale_span.x + fade)
	var right_band := maxf(start, vale_span.y - fade)
	if start < left_band: stone_span(g, offset, start, left_band, floor_y, bottom, bank)
	if right_band < end: stone_span(g, offset, right_band, end, floor_y, bottom, bank)
	g.art.vale.paint_ground(g.paint_target, run, Rect2(left, floor_y, right - left, bottom - floor_y), vale_span, offset)

func stone_span(g, offset: float, start: float, end: float, floor_y: float, bottom: float, bank: PackedVector2Array) -> void:
	var height = 192.0
	var width = ground_texture.get_width()*height/ground_texture.get_height()
	var body_rect = Rect2(start,floor_y,end-start,maxf(0.0,bottom-floor_y))
	if bank.is_empty(): g.paint_target.draw_rect(body_rect,Color("20172f"))
	else: HordeTerrainArt.sewer_bank_piece(g.paint_target,body_rect,bank)
	for tile in range(floori((start+offset)/width),ceili((end+offset)/width)):
		var tile_x = tile*width-offset
		var x1 = maxf(start,tile_x)
		var x2 = minf(end,tile_x+width)
		var source = ground_texture.region
		source.position.x += (x1-tile_x)/width*ground_texture.region.size.x
		source.size.x = (x2-x1)/width*ground_texture.region.size.x
		var y = floor_y
		var first = true
		while y<bottom-.01:
			var sample = source
			if not first: sample.position.y += 70.0;sample.size.y -= 70.0
			var row_height = height*sample.size.y/ground_texture.region.size.y
			var length = minf(row_height,bottom-y)
			sample.size.y *= length/row_height
			var dest = Rect2(x1,y,x2-x1,length)
			if bank.is_empty(): g.paint_target.draw_texture_rect_region(ground_texture.atlas,dest,sample)
			else: HordeTerrainArt.sewer_bank_piece(g.paint_target,dest,bank,ground_texture.atlas,sample)
			y += length
			first = false

func dialogue(g) -> void :
	var rect = Rect2(405, g.full_rect().position.y + 107, 711, 74)
	g.home_menu.slab(g, rect, Color("241a32"), Color("b99362"), 12, 2)
	var rig = clampi(int(g.runner.speech_npc), 0, g.art.rigs.size() - 1)
	var destination: = Rect2(rect.position + Vector2(8, 8), Vector2(62, 56))
	var speech_age: float = maxf(0.0, HordeBalance.SPEECH_DURATION - g.runner.speech_left)
	if rig == 5:
		g.paint_target.draw_texture_rect(preload("res://assets/art/soldier_v100/portrait.png"), destination, false)
	elif rig == 4 and g.art.civil.frames.has("susto_inicio_fuga"):

		var clip: = "susto_inicio_fuga" if speech_age < 1.0 else "parado_nervoso"
		var age: float = speech_age if speech_age < 1.0 else speech_age - 1.0
		var frame: int = HordeCivilSprite.sample(clip, age)
		var tile: AtlasTexture = g.art.civil.frames[clip][frame]
		var crop: = Rect2(tile.region.position + Vector2(180, 38), Vector2(340, 292))
		g.paint_target.draw_texture_rect_region(tile.atlas, destination, crop)
	elif rig == 6 and g.art.woman.atlases.has("startle"):

		var clip: = "startle" if speech_age < 1.0 else "idle"
		var age: float = speech_age if speech_age < 1.0 else speech_age - 1.0
		var frame: int = HordeCivilWomanSprite.sample(clip, age)
		var source: Texture2D = g.art.woman.atlases[clip]
		var crop: = Rect2(Vector2(float(frame % 6) * 256.0 + 50.0, float(int(frame / 6)) * 256.0 + 12.0), Vector2(156, 156))
		g.paint_target.draw_texture_rect_region(source, destination, crop)
	else:
		var portrait = g.art.civil.portrait if rig == 4 else g.art.rigs[rig][0]
		g.paint_target.draw_texture_rect(portrait, destination, false)
	g.wrapped(g.runner.speech_text, rect.position + Vector2(84, 30), 605, 21, g.CREAM, 2)
