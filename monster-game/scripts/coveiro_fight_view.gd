extends RefCounted

const Fight = preload("res://scripts/coveiro_fight.gd")
const ART := "historia/coveiro-movimento/estilhaco-lunar"
const PHASE_NAMES := ["RITUAL DO COVEIRO", "FÚRIA DO COVEIRO", "ÚLTIMO RITUAL"]
const PHASE_INK := [Color("f6d8a5"), Color("ffb28c"), Color("e3bfff")]
const DARK := Color("251831")
const EMPTY := Color("4a364e")

var _shard: Texture2D

func load_art(art) -> bool:
	_shard = art.landscape(ART)
	return _shard != null

func paint_atmosphere(game, fight: Fight, opacity := 1.0) -> void:
	if fight.level == 1:
		return
	var canvas: Node2D = game.paint_target
	var view: Rect2 = game.scenery.view_rect()
	var time: float = game.runner.elapsed
	var track: float = game.runner.world_px
	var strength := opacity * smoothstep(0.15, 1.7, time - fight.round_started)
	var ink: Color = PHASE_INK[fight.level - 1]
	var haze: Texture2D = game.scenery.cemetery_art.mist_texture()
	var tint := Color(0.20, 0.055, 0.14, strength * 0.30) if fight.level == 2 else Color(0.082, 0.045, 0.21, strength * 0.34)
	canvas.draw_rect(view.grow(8.0), tint)
	for i in 6:
		var x := view.position.x + fposmod(i * 283.0 - track * (0.11 + (i % 2) * 0.06), view.size.x + 320.0) - 150.0
		var y := 530.0 + 27.0 * sin(i * 2.5 + time * 1.18)
		canvas.draw_texture_rect(haze, Rect2(x - 210.0, y - 40.0, 420.0, 87.0), false, Color(ink, strength * 0.14))
	for i in 22:
		var drift := fposmod(i * 0.426 + time * 0.49, 1.0)
		var x := view.position.x + fposmod(i * 91.0 + 76.0 * drift - track * 0.22, view.size.x)
		var y := 565.0 - 355.0 * drift
		var particle_alpha := sin(drift * PI) * strength * 0.55
		canvas.draw_line(Vector2(x, y), Vector2(x - 4.8, y + 3.2), Color(ink, particle_alpha), 1.45, true)

func paint_world(game, fight: Fight, boss: Vector2) -> void:
	var clock: float = game.runner.elapsed
	if fight.shielded:
		paint_shield(game, boss, clock)
	match fight.state:
		Fight.State.PICKUP:
			paint_pickup(game, fight, clock)
		Fight.State.COUNTER:
			paint_counter(game, fight, boss, clock)

func paint_shield(game, center: Vector2, clock: float) -> void:
	var canvas: Node2D = game.paint_target
	var width := 90.0 + 3.0 * sin(clock * 5.0)
	var height := 81.0 + 2.0 * sin(clock * 5.0 + 0.6)
	game.cemetery_view.halo(game, center, Vector2(width * 2.18, height * 2.1), Color(Fight.LILAC, 0.18))
	canvas.draw_set_transform(center, -0.10, Vector2(1, height / width))
	canvas.draw_arc(Vector2.ZERO, width, 0.0, TAU, 58, Color(Fight.LILAC, 0.38), 3.5, true)
	for index in 5:
		var orbit := clock * 0.94 + index * TAU / 5.0
		canvas.draw_arc(Vector2.ZERO, width, orbit, orbit + 0.73, 15, Color(Fight.LILAC, 0.86), 2.4, true)
		var glyph := Vector2.from_angle(orbit) * width
		canvas.draw_colored_polygon(PackedVector2Array([glyph + Vector2(-5, 0), glyph + Vector2(0, -7),
			glyph + Vector2(5, 0), glyph + Vector2(0, 7)]), Color(Fight.LUNAR, 0.83))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_pickup(game, fight: Fight, clock: float) -> void:
	var canvas: Node2D = game.paint_target
	var point := fight.shard_point(game.runner)
	var age := clock - fight.state_started
	var reveal := smoothstep(0.0, 0.30, age)
	var halo := Vector2(121, 132) * (0.92 + 0.08 * sin(clock * 7.3))
	game.cemetery_view.halo(game, point, halo, Color(Fight.LUNAR, 0.66 * reveal))
	var foot := Vector2(point.x, game.runner.ground_y(point.x) - 2.0)
	game.cemetery_view.halo(game, foot, Vector2(102, 18), Color(Fight.LUNAR, reveal * 0.54))
	var launch := foot - Vector2(Fight.SHARD_TAKEOFF[fight.level - 1], 0.0)
	game.cemetery_view.halo(game, launch, Vector2(73, 14), Color(Fight.GOLD, reveal * 0.44))
	for i in 2:
		var line := launch - Vector2(0.0, 7.0 + i * 6.0)
		canvas.draw_polyline(PackedVector2Array([line + Vector2(-5, 3), line, line + Vector2(5, 3)]),
			Color(Fight.GOLD, reveal * 0.87), 1.6, true)
	for i in 7:
		var move := fposmod(clock * 1.7 + i * 0.142, 1.0)
		var gleam := point + Vector2(30.0 * cos(move * TAU + i), 39.0 - 65.0 * move)
		canvas.draw_line(gleam, gleam + Vector2(-2.0, 5.0), Color(Fight.LUNAR, reveal * sin(move * PI) * 0.85), 1.65, true)
	paint_shard(canvas, point, 62.0 * lerpf(0.32, 1.0, reveal), clock, reveal)
	if point.x > HordeRun.ANCHOR + 52.0:
		game.text("ESTILHAÇO LUNAR", point + Vector2(0, -52.0), 17, Color(Fight.LUNAR, reveal), true, true, 3)

func paint_counter(game, fight: Fight, boss: Vector2, clock: float) -> void:
	var canvas: Node2D = game.paint_target
	var age := clock - fight.state_started
	var scroll := Vector2(game.runner.world_px, 0)
	if age < Fight.HIT_AT:
		var progress := age / Fight.HIT_AT
		var origin := fight.launch_world - scroll
		var target := fight.counter_target(boss)
		var tip := Vector2.ZERO
		var streak := PackedVector2Array()
		var colors := PackedColorArray()
		for i in 13:
			var ratio := i / 12.0
			var t := maxf(0.0, progress - (1.0 - ratio) * 0.32)
			tip = origin.lerp(target, t) - Vector2(0, sin(t * PI) * 83.0)
			streak.append(tip)
			colors.append(Color(Fight.LUNAR, ratio * 0.88))
		canvas.draw_polyline_colors(streak, colors, 9.0, true)
		canvas.draw_polyline(streak, Color(Fight.LUNAR, 0.90), 2.3, true)
		game.cemetery_view.halo(game, tip, Vector2(116.0, 95.0), Color(Fight.LUNAR, 0.85))
		paint_shard(canvas, tip, 52.0, clock, 1.0)
		return
	if fight.hit == Fight.Hit.NONE:
		return
	var pop := age - Fight.HIT_AT
	var alpha := 1.0 - smoothstep(0.10, 1.03, pop)
	var center := fight.impact_world - scroll
	var violet := fight.hit == Fight.Hit.SHIELD
	var ink := Fight.LILAC if violet else Fight.LUNAR
	var radius := (75.0 if violet else 24.0) + pop * (104.0 if violet else 149.0)
	game.cemetery_view.halo(game, center, Vector2(191, 173), Color(ink, alpha * 0.87))
	canvas.draw_arc(center, radius, 0.0, TAU, 48, Color(ink, alpha * 0.73), 2.0, true)
	for i in 16:
		var direction := Vector2.from_angle(i * TAU / 16.0 + sin(i * 1.5) * 0.17)
		var tip := center + direction * radius * (0.72 + (i % 4) * 0.13) + Vector2(0, 60.0 * pop * pop)
		var shard_size := 6.0 + float(i % 4) * 2.0
		var normal := direction.orthogonal() * shard_size * 0.42
		canvas.draw_colored_polygon(PackedVector2Array([tip + direction * shard_size, tip + normal, tip - direction * shard_size, tip - normal]),
			Color(Fight.GOLD if i % 4 == 0 else ink, 0.93 * alpha))

func paint_shard(canvas: Node2D, point: Vector2, height: float, time: float, alpha: float) -> void:
	var size := Vector2(_shard.get_width() * height / _shard.get_height(), height)
	canvas.draw_set_transform(point, 0.13 * sin(time * 6.1))
	canvas.draw_texture_rect(_shard, Rect2(-size * 0.5, size), false, Color(1, 1, 1, alpha))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_combo(game, wave) -> void:
	var eta: float = wave.time_to_leader(game.runner)
	if eta > 0.11 and eta <= 0.63:
		var point := Vector2(HordeRun.ANCHOR + 89.0, HordeRun.FLOOR - 209.0)
		game.text("PULO CURTO!", point, 21, Fight.GOLD, true, true, 3)

func paint_road_warning(game) -> void:
	for entity: Dictionary in game.runner.entities:
		if entity.kind != "collapse" or not entity.get("armed", false) or entity.get("collapsed", false):
			continue
		game.text("CHÃO CEDE!", Vector2(float(entity.x) + float(entity.width) * 0.5, float(entity.y) - 44.0),
			19, Fight.GOLD, true, true, 3)

func paint_hud(game, fight: Fight) -> void:
	var view: Rect2 = game.full_rect()
	var canvas: Node2D = game.paint_target
	var top := 20.0 if view.size.x >= 1210.0 else 107.0
	var left := view.end.x - 401.0
	var panel := Rect2(left, view.position.y + top, 273.0, 82.0)
	var color: Color = PHASE_INK[fight.level - 1]
	game.home_menu.slab(game, panel, DARK, color.darkened(0.32), 11, 3)
	game.text("COVEIRO", panel.position + Vector2(15, 26), 21, Fight.GOLD, true, false, 2)
	game.text("NÍVEL %d/3" % fight.level, panel.position + Vector2(166, 25), 15, color, true, false, 2)
	for i in Fight.MAX_HEALTH:
		var bar := Rect2(panel.position + Vector2(17.0 + 81.0 * i, 40.0), Vector2(73.0, 14.0))
		canvas.draw_rect(bar, Color("140b20"))
		canvas.draw_rect(bar.grow(-2.0), color if i < fight.health else EMPTY)
		if i < fight.health:
			canvas.draw_line(bar.position + Vector2(3, 3), bar.position + Vector2(70, 3), Color.WHITE * Color(1, 1, 1, 0.45), 1.0)
	if fight.level == 3:
		var label := "RODADA 1/2  •  ESCUDO ATIVO" if fight.shielded else "RODADA 2/2  •  ESCUDO QUEBRADO"
		game.text(label, panel.position + Vector2(15, 74), 13, Fight.LILAC, true, false, 1)
	else:
		game.text("%d / %d PV" % [fight.health, Fight.MAX_HEALTH], panel.position + Vector2(16, 74), 13, color, true, false, 1)
	paint_notice(game, fight, view)

func paint_notice(game, fight: Fight, view: Rect2) -> void:
	var clock: float = game.runner.elapsed
	var point := Vector2(view.get_center().x, view.position.y + view.size.y * 0.27)
	var round_age := clock - fight.round_started
	if fight.state == Fight.State.COUNTER and fight.hit != Fight.Hit.NONE:
		var names := ["", "ACERTOU!  −1 PV", "ESCUDO QUEBRADO!", "GOLPE FINAL!"]
		var show := clock - fight.state_started - Fight.HIT_AT
		game.text(names[fight.hit], point, 34, Fight.LUNAR if fight.hit != Fight.Hit.SHIELD else Fight.LILAC, true, true, 4)
		if fight.hit == Fight.Hit.SHIELD and show > 0.15:
			game.text("MAIS UMA RODADA", point + Vector2(0, 31), 16, Fight.GOLD, true, true, 3)
	elif fight.state == Fight.State.PICKUP:
		game.text("PEGUE O ESTILHAÇO LUNAR!", point, 26, Fight.LUNAR, true, true, 4)
	elif clock - fight.missed_at < 1.65:
		game.text("ESTILHAÇO PERDIDO. OUTRO VEM AÍ!", point, 22, Fight.GOLD, true, true, 3)
	elif round_age < 1.66:
		var alpha := smoothstep(0.01, 0.17, round_age) * (1.0 - smoothstep(1.18, 1.66, round_age))
		var title: String = PHASE_NAMES[fight.level - 1]
		if fight.level == 3:
			title = "QUEBRE O ESCUDO" if fight.shielded else "AGORA É O GOLPE FINAL"
		game.text(title, point, 31, Color(PHASE_INK[fight.level - 1], alpha), true, true, 4)

func paint_result(game, fight: Fight, victory: bool) -> void:
	var view: Rect2 = game.full_rect()
	var center := view.get_center()
	game.paint_target.draw_rect(view.grow(4.0), Color(0.05, 0.018, 0.10, 0.55))
	game.home_menu.slab(game, Rect2(center - Vector2(282, 120), Vector2(564, 236)), DARK, Color("b388c6"), 17, 3)
	var title := "COVEIRO VENCIDO!" if victory else "A HORDA CAIU"
	var note := "3 PONTOS DE VIDA E ESCUDO DESTRUÍDOS" if victory else "NÍVEL %d  •  %d PV DO COVEIRO" % [fight.level, fight.health]
	if not victory and fight.level == 3 and not fight.shielded:
		note = "ÚLTIMO NÍVEL  •  ESCUDO QUEBRADO"
	game.text(title, center + Vector2(0, -55), 41, Fight.GOLD if victory else Fight.LILAC, true, true, 4)
	game.text(note, center + Vector2(0, -13), 18, Fight.LUNAR, true, true, 2)
	game.button(Rect2(center + Vector2(-155, 30), Vector2(310, 54)), "JOGAR DE NOVO" if victory else "TENTAR RODADA DE NOVO",
		"retry", Color("75508f"), -2, 19)
