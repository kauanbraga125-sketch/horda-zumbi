extends RefCounted

const Mission = preload("res://scripts/cemetery_mission.gd")
const Campaign = preload("res://scripts/story_campaign.gd")
const Decor = preload("res://scripts/story_decor.gd")
const ART := "historia/"
const COLORS := [Color("ffc774"), Color("70efcb"), Color("ffa181")]
const SEAL_COLORS := [Color("ffbf66"), Color("79e4ce"), Color("d3a1ff")]
const BONE := Color("d6b0fb")
const STONE := Color("d9c5c9")
const TOMB_WIDTH := 257.0
const KEY_TRAVEL_TIME := 0.97
const WON := ["Chaves reunidas", "O esqueleto está livre", "A horda saiu!", "O Coveiro foi vencido!", "Túnel 6 atravessado"]
const NEXT := ["Procure os selos pelos caminhos do cemitério.",
	"O esqueleto entrou na coleção e pode liderar a horda.",
	"O Coveiro espera do outro lado do portão.",
	"A passagem para a cidade está adiante.",
	"As luzes da cidade estão do outro lado."]
const NEXT_MISSIONS := ["Encontre os selos", "Ache uma saída", "Enfrente o Coveiro", "Chegue ao Túnel 6"]

func texture(g, name: String) -> Texture2D:
	return g.scenery.cemetery_art.landscape(ART + name)

func atlas(g, name: String, cells: int, index: int, center: Vector2, height: float, tint: Color = Color.WHITE,
		angle: float = 0.0, reverse: bool = false, projection: Transform2D = Transform2D.IDENTITY) -> void:
	var image := texture(g, name)
	if image == null:
		return
	var tile := image.get_size() / Vector2(cells, 1.0)
	var size := tile * height / tile.y
	var canvas: Node2D = g.paint_target
	var pose := Transform2D(angle, Vector2(-1.0 if reverse else 1.0, 1.0), 0.0, center)
	canvas.draw_set_transform_matrix(projection * pose)
	canvas.draw_texture_rect_region(image, Rect2(-size * 0.5, size), Rect2(Vector2(tile.x * index, 0.0), tile), tint)
	canvas.draw_set_transform_matrix(projection)

func halo(g, point: Vector2, size: Vector2, tint: Color) -> void:
	var mist: Texture2D = g.scenery.cemetery_art.mist_texture()
	g.paint_target.draw_texture_rect(mist, Rect2(point - size * 0.5, size), false, tint)

func shadow(g, foot: Vector2, width: float) -> void:
	halo(g, foot + Vector2(0.0, 2.0), Vector2(width, maxf(13.0, width * 0.10)), Color(0.02, 0.027, 0.06, 0.82))

func paint_entity(g, e: Dictionary) -> void:
	var point := Vector2(e.x, e.y)
	var time: float = g.runner.elapsed
	match e.kind:
		"chapter_key":
			var color: Color = COLORS[int(e.variant)]
			point.y += 5.0 * sin(time * 3.9 + float(e.variant))
			halo(g, point, Vector2(98, 91), Color(color, 0.51))
			atlas(g, "chaves", 3, int(e.variant), point, 63.0, Color.WHITE, sin(time * 2.9) * 0.095)
			orbit(g, point, color, time, 28.0, 0.78)
		"chapter_seal":
			paint_seal(g, e, point, time)
		"chapter_tomb":
			paint_tomb(g, point)
		"chapter_exit":
			paint_gate(g, e, point, time)

func paint_vehicle_contact(g, e: Dictionary) -> void:
	var foot := Vector2(e.x, e.y)
	var width := float(e.width)
	shadow(g, foot, width * 0.89)
	for side: float in [-1.0, 1.0]:
		halo(g, foot + Vector2(side * width * 0.22, -1.0), Vector2(width * 0.35, 15.0), Color(0.044, 0.035, 0.068, 0.63))

func paint_vehicle_key(g, e: Dictionary) -> void:
	var index := int(e.chapter_key_index)
	var color: Color = COLORS[index]
	var point := Mission.vehicle_key_anchor(e)
	var age: float = g.runner.elapsed
	var pin := point + Vector2(4.0, -14.0).rotated(float(e.tilt))
	var canvas: Node2D = g.paint_target
	halo(g, point, Vector2(51, 48), Color(color, 0.23 + 0.09 * sin(age * 4.4)))
	canvas.draw_line(pin, point, Color("805c48"), 2.4, true)
	canvas.draw_circle(pin, 2.4, Color("b79667"), true, -1, true)
	atlas(g, "chaves", 3, index, point, 36.0, Color.WHITE, float(e.tilt) * 0.7 + sin(age * 4.1) * 0.05)

func orbit(g, point: Vector2, color: Color, time: float, radius: float, strength: float) -> void:
	for i in range(4):
		var angle := time * 2.2 + float(i) * TAU * 0.25
		var spark := point + Vector2(cos(angle), sin(angle) * 0.72) * radius
		var pulse := 0.45 + 0.55 * sin(angle * 1.61) ** 2
		g.paint_target.draw_circle(spark, 1.35 + 1.3 * pulse, Color(color, strength * pulse), true, -1, true)

func paint_seal(g, e: Dictionary, socket: Vector2, time: float) -> void:
	var index := int(e.variant)
	var bounds := Mission.seal_bounds(socket, index)
	var pedestal := texture(g, "selo-escadaria" if index == 1 else "selo-baixo")
	var foot := Vector2(bounds.get_center().x, bounds.end.y - 2.0)
	shadow(g, foot, bounds.size.x * 1.10)
	halo(g, foot + Vector2(9, -4), Vector2(bounds.size.x * 0.91, 14.0), Color(0.061, 0.036, 0.067, 0.64))
	if pedestal != null:
		g.paint_target.draw_texture_rect(pedestal, bounds, false, STONE)
	var color: Color = SEAL_COLORS[index]
	var age := time - float(e.get("engaged_at", time))
	var lift := smoothstep(0.04, Mission.LOCK_TIME, age)
	var fade := 1.0 - smoothstep(0.38, Mission.LOCK_TIME + 0.10, age)
	var point := socket - Vector2(0.0, 4.0 + lift * 42.0 + sin(time * 3.9 + index) * 2.5)
	var shine := (0.28 + 0.07 * sin(time * 4.7 + index)) * fade
	halo(g, point, Vector2(82.0, 78.0), Color(color, shine + sin(lift * PI) * 0.25))
	if fade > 0.0:
		var size := lerpf(58.0 if index == 1 else 53.0, 32.0, lift)
		atlas(g, "selos", 3, index, point, size, Color(Color.WHITE, fade), sin(time * 2.8 + index) * 0.058 + lift * 0.28)
		orbit(g, point, color, time, size * 0.53, 0.51 * fade)

func paint_tomb(g, foot: Vector2) -> void:
	var base := texture(g, "tumba")
	var lid := texture(g, "tampa")
	if base == null or lid == null:
		return
	var scale := TOMB_WIDTH / 352.0
	var size := base.get_size() * (TOMB_WIDTH / base.get_width())
	var bounds := Rect2(foot - Vector2(size.x * 0.5, size.y - 2.0), size)
	shadow(g, foot, 284.0)
	g.paint_target.draw_texture_rect(base, bounds, false, STONE)
	var lid_size := lid.get_size() * (351.0 * scale / lid.get_width())
	var top := Vector2(foot.x, bounds.position.y + 21.0 * scale)
	g.paint_target.draw_texture_rect(lid, Rect2(top - lid_size * 0.5, lid_size), false, STONE)
	var lock := texture(g, "fecho-bronze")
	if lock != null:
		var opened: bool = g.runner.cemetery_mission.act == Mission.Act.SEALS
		for i in range(3):
			var point := foot + Vector2(-112 + i * 76, -59 + i * 1.5) * scale
			if opened:
				var slot := point + Vector2(3, -4) * scale
				g.paint_target.draw_line(slot - Vector2(7, 0) * scale, slot + Vector2(7, 0) * scale,
					Color("211721"), 3.9 * scale, true)
			var shift := Vector2(-10, 14) * scale if opened else Vector2.ZERO
			g.scenery.sprite(g.paint_target, lock, point + shift, 42.0 * scale, Color("b9abad"),
				0.34 if opened else 0.0)
			if opened:
				var mark := point + Vector2(8, -21) * scale
				halo(g, mark, Vector2(43, 40) * scale, Color(SEAL_COLORS[i], 0.26))
				atlas(g, "selos", 3, i, mark, 32.0 * scale, Color(0.86, 0.93, 0.89, 0.56))

func paint_gate(g, gate: Dictionary, foot: Vector2, time: float) -> void:
	var arch := texture(g, "arco")
	var grille := texture(g, "grade")
	if arch == null or grille == null:
		return
	var lead: int = g.runner.leader_index()
	var x: float = g.runner.ANCHOR if lead < 0 else float(g.runner.members[lead].x)
	var openness := float(gate.get("open_fraction", 1.0 - smoothstep(110.0, 455.0, foot.x - x)))
	var size := arch.get_size() * (411.0 / arch.get_width())
	shadow(g, foot, 465.0)
	halo(g, foot - Vector2(0.0, 143.0), Vector2(252.0, 271.0), Color(0.89, 0.64, 0.35, 0.46 * openness))
	var contraction := cos(openness * 1.43)
	for direction: float in [-1.0, 1.0]:
		var hinge := foot + Vector2(direction * 115.0, -2.0)
		g.paint_target.draw_set_transform(hinge, -direction * openness * 0.11, Vector2(-direction * contraction, 1.0))
		g.paint_target.draw_texture_rect(grille, Rect2(0, -211, 116, 211), false)
		g.paint_target.draw_set_transform_matrix(Transform2D.IDENTITY)
	g.paint_target.draw_texture_rect(arch, Rect2(foot - Vector2(size.x * 0.5, size.y - 3.0), size), false)
	for side: float in [-1.0, 1.0]:
		var flame := foot + Vector2(side * 148.0, -129.0)
		halo(g, flame, Vector2(102.0, 106.0), Color(1.0, 0.69, 0.29, 0.37 + 0.07 * sin(time * 9.0 + side)))

func paint_hud(g) -> void:
	var mission = g.runner.cemetery_mission
	var view: Rect2 = g.full_rect()
	var panel := Rect2(view.position + Vector2(25.0, 132.0), Vector2(444.0, 79.0))
	var color := BONE
	if mission.act == Mission.Act.KEYS:
		color = COLORS[maxi(0, mission.target_index)]
	elif mission.final_stretch:
		color = COLORS[2]
	g.home_menu.slab(g, panel, Color(0.10, 0.057, 0.15, 0.94), Color(color, 0.75), 12, 2)
	var hint: String = mission.objective_hint(g.runner.elapsed) if mission.act != Mission.Act.ESCAPE else ""
	var title: String = Mission.TITLES[mission.act]
	match mission.act:
		Mission.Act.SEALS:
			title = "Colete os selos  %d/%d" % [mission.count, Mission.KEY_COUNT]
		Mission.Act.ESCAPE:
			var seconds := ceili(mission.remaining(g.runner.elapsed))
			title = "Ache uma saída   %02d:%02d" % [seconds / 60, seconds % 60] if seconds > 0 else "Portão à frente"
			hint = "Sobreviva até o portão aparecer" if seconds > 0 else "Corra através do portão"
			if mission.final_stretch and seconds > 0:
				hint = "Reta final · atenção às armadilhas"
		Mission.Act.TUNNEL:
			hint = "Passagens atravessadas   %d/%d" % [g.runner.completed_tunnels, Mission.CITY_TUNNEL]
	if mission.heading_to_tomb():
		var at_ossuary: bool = int(g.runner.cemetery.sector) == Mission.Course.OSSUARY and not g.runner.inside_tunnel()
		title = "Chegue à tumba" if at_ossuary else "Vá até o Ossuário"
	g.home_menu.label(g, title.to_upper(), panel.position + Vector2(15, 28), 19, g.CREAM, false, 402)
	g.home_menu.label(g, hint, panel.position + Vector2(15, 58), 17, Color(color.lightened(0.22)), false, 398 if mission.act == Mission.Act.ESCAPE else 324)
	if mission.act in [Mission.Act.ESCAPE, Mission.Act.TUNNEL]:
		var progress := clampf(g.runner.elapsed / Mission.ESCAPE_SECONDS, 0.0, 1.0)
		if mission.act == Mission.Act.TUNNEL:
			progress = float(g.runner.completed_tunnels) / Mission.CITY_TUNNEL
		g.draw_rect(Rect2(panel.position + Vector2(15, 67), Vector2(409, 3)), Color("413551"))
		g.draw_rect(Rect2(panel.position + Vector2(15, 67), Vector2(409 * progress, 3)), color)
	else:
		var key_age: float = g.runner.elapsed - mission.reward_at
		for i in range(Mission.KEY_COUNT):
			var pt := panel.position + Vector2(350 + 29 * i, 52)
			if mission.act == Mission.Act.SEALS:
				seal_marker(g, pt, i, mission.has_found(i), 23.0)
			else:
				var in_flight: bool = i == mission.reward_key and key_age < KEY_TRAVEL_TIME
				atlas(g, "chaves", 3, i, pt, 25.0, Color.WHITE if mission.has_found(i) and not in_flight else Color("797086"))
				if in_flight:
					paint_key_reward(g, pt, i, key_age)

func seal_marker(g, at: Vector2, index: int, collected: bool, size: float) -> void:
	var tint := Color("7e7489")
	if collected:
		tint = Color.WHITE
		halo(g, at, Vector2.ONE * size * 1.72, Color(SEAL_COLORS[index], 0.55))
	atlas(g, "selos", 3, index, at, size, tint)

func paint_key_reward(g, slot: Vector2, index: int, age: float) -> void:
	var origin: Vector2 = g.runner.cemetery_mission.reward_origin - Vector2(g.runner.world_px, 0)
	var start: Vector2 = g.world_to_ui(origin)
	var rise := smoothstep(0.0, 0.23, age)
	var travel := smoothstep(0.17, KEY_TRAVEL_TIME, age)
	var point := (start - Vector2(17.0, 53.0) * rise).lerp(slot, travel)
	point.y -= sin(PI * travel) * 63.0
	var color: Color = COLORS[index]
	halo(g, point, Vector2(86.0, 71.0) * lerpf(1.0, 0.43, travel), Color(color, lerpf(0.66, 0.20, travel)))
	atlas(g, "chaves", 3, index, point, lerpf(54.0 + sin(rise * PI) * 17.0, 25.0, travel),
		Color.WHITE, sin(rise * PI) * 0.72 + sin(travel * PI) * 0.18)

func paint_result(g) -> void:
	var mission = g.runner.cemetery_mission
	var won := bool(mission.won)
	var complete := won and int(mission.act) == Mission.Act.TUNNEL
	if complete and not g.cemetery_save_pending:
		var city := Decor.texture("telas_historia/tunel-seis")
		var purchase := Campaign.city_needs_purchase(g.data)
		g.story_view.chapter_victory(g, 1, WON[mission.act],
			"CIDADE DISPONÍVEL PARA COMPRA" if purchase else "CAPÍTULO 2 DISPONÍVEL", g.cemetery_reward,
			"VER CIDADE NO MAPA" if purchase else "VER CAPÍTULO 2", "cemetery_continue", "cemetery_market", city)
		return
	var title := "CAPÍTULO 1 CONCLUÍDO" if complete else "MISSÃO CONCLUÍDA" if won else "A HORDA CAIU"
	var body := str(NEXT[mission.act]) if won else "Você pode tentar esta missão de novo."
	if complete:
		body = "Cenários e personagens novos disponíveis no Mercado."
	elif not won and mission.act == Mission.Act.SEALS and mission.count > 0:
		body = "%d de %d selos guardados para a próxima tentativa." % [mission.count, Mission.KEY_COUNT]
	elif not won and mission.act == Mission.Act.KEYS and mission.heading_to_tomb():
		body = "As três chaves estão guardadas. Retome a ida ao Ossuário."
	var cost := 0
	if complete:
		cost = g.story.entry_cost(g.data, "chapter_pass", 1, int(g.data.story.cleared))
	else:
		var next := int(mission.act) + int(won)
		cost = g.story.entry_cost(g.data, "cemetery_pass", next, next)
	if won and not complete:
		g.story_view.mission_victory(g, WON[mission.act], NEXT_MISSIONS[mission.act], g.cemetery_reward,
			"cemetery_continue", cost, g.cemetery_save_pending)
		return
	g.story_view.checkpoint(g, title, str(WON[mission.act]) if won else Mission.TITLES[mission.act],
		body, "", g.cemetery_reward, won, won, g.story_view.continuation_label(cost, won), "cemetery_continue",
		"cemetery_market" if complete else "", g.cemetery_save_pending)
