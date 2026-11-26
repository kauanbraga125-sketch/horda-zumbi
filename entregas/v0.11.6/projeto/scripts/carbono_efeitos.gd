extends Node2D

const Shield = preload("res://scripts/agourinho_shield.gd")
const Copies = preload("catalogo_copias.gd")
const GOLD := Color("ffdc8a")
const PAPER := Color("f5dbac")
const CREAM := Color("fff4dd")
const CYAN := Color("84f4ed")
const PINK := Color("f387cd")
const INK := Color("291d2f")

var source
var show_notes := true
var clock := 0.0
var tone := GOLD
var run
var game

func _draw() -> void:
	if not is_instance_valid(source):
		return
	clock = source.time
	tone = source.effect_color
	run = source.run
	game = source.game
	var point: Vector2 = source.rig.position
	var outlet := point + Vector2(-25.0, -25.0)
	var progress := clock - float(source.printed_at)
	if source.state == source.State.PRINTING:
		paint_scan(source.partner_point(), outlet, progress)
		var ease := smoothstep(.10, .55, progress)
		var slide := outlet + Vector2(-24.0, -63.0) * ease
		paper(slide, lerpf(.19, -.15, ease), lerpf(.15, 1.0, ease), 1.0, source.card)
	elif source.state == source.State.READY:
		var rest := outlet + Vector2(-24.0, -63.0 + sin(clock * 6.0) * 4.0)
		draw_arc(rest, 31.0 + sin(clock * 6.0) * 2.0, .15, 2.60, 18, Color(tone, .37), 2, true)
		draw_arc(rest, 31.0, 3.41, 5.97, 18, Color(CYAN, .48), 2, true)
		paper(rest, -.15 + .057 * sin(clock * 4.0), 1.0, 1.0, source.card)
	elif source.state == source.State.JAMMED:
		var age := clock - float(source.pressed_at)
		var feed := smoothstep(.02, .39, age)
		var rest := outlet + Vector2(-24.0, -63.0) * (1.0 - feed)
		paper(rest + Vector2(sin(age * 110.0) * 7.0, 0), .64 * feed, 1.0 - .83 * feed, 1.0 - smoothstep(.33, .44, age), source.card)
		evaporate(outlet, fposmod(age * 1.8, .62), .62, 46.0, 13)
	if source.state != source.State.SPENT:
		return
	var a: float = source.effect_age()
	if a < .68:
		shock(outlet, a, .68, 105.0)
		evaporate(outlet, a, .68, 95.0, 19)
	paint_effect(a, point)

func paint_scan(a: Vector2, b: Vector2, age: float) -> void:
	var alpha := sin(clampf(age / .59, 0, 1) * PI)
	if alpha <= .01:
		return
	var charge := a.lerp(b, smoothstep(.07, .49, age))
	zigzag(a, b, Color(CYAN, alpha * .55), .9, 7)
	for i in range(3):
		var radius := 19.0 + 16.0 * fposmod(age * 2.0 + i * .33, 1.0)
		draw_arc(charge, radius, -1.0 + i, 1.26 + i, 18, Color(tone, alpha * .67), 1.8, true)
	var scan_y := lerpf(-45.0, 16.0, smoothstep(0, .58, age))
	draw_line(a + Vector2(-44, scan_y), a + Vector2(44, scan_y), Color(CYAN, alpha), 2, true)

func paper(point: Vector2, rotation: float, size: float, alpha: float, id: String) -> void:
	if size <= 0.0 or alpha <= .01:
		return
	draw_set_transform(point, rotation, Vector2.ONE * size)
	var border := PackedVector2Array([Vector2(-17,-25), Vector2(12,-24), Vector2(23,-15),
		Vector2(18,22), Vector2(5,20), Vector2(-8,25), Vector2(-21,20),
		Vector2(-17,6), Vector2(-21,-4), Vector2(-17,-25)])
	draw_colored_polygon(border, Color(INK, alpha))
	draw_set_transform(point + Vector2(-1.5,-2.2) * size, rotation, Vector2.ONE * size * .84)
	draw_colored_polygon(border, Color(PAPER, alpha))
	draw_polyline(border, Color(GOLD.darkened(.29), alpha), 1.9, true)
	draw_colored_polygon(PackedVector2Array([Vector2(12,-24),Vector2(23,-15),Vector2(11,-13)]), Color(CREAM, alpha))
	draw_polyline(PackedVector2Array([Vector2(-17,6),Vector2(4,5),Vector2(12,19)]), Color("b7927d", alpha * .57), 1.2, true)
	for i in range(3):
		draw_line(Vector2(-11,10+i*3), Vector2(2-i*1.5,10+i*3), Color(INK, alpha * .32), 1.3, true)
	var label := {"pipoco":"$", "toc_toc":"!", "fuba":"↗", "goteira":"Ⅱ", "apito":"×",
		"fiapo":"↓","lastro":"↑","dimitri":"●","estatica":"◐","ferrugem":"ϟ",
		"sinaleiro":"+", "tranco":"◇", "blefe_farsa":"≋", "agourinho":"8", "turbina":"»"}
	var name := str(label.get(id, ""))
	draw_string(ThemeDB.fallback_font, Vector2(-10,3), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color(INK, alpha))
	draw_string(ThemeDB.fallback_font, Vector2(-11,2), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color(tone.darkened(.42), alpha))
	draw_set_transform(Vector2.ZERO)

func shock(point: Vector2, age: float, length: float, extent: float) -> void:
	if age < 0.0 or age >= length:
		return
	var t := age / length
	var r := 8.0 + extent * (1.0 - pow(1.0 - t, 2.35))
	var fade := pow(1.0 - t, 1.12)
	draw_arc(point + Vector2(3, -2), r, .05, 4.24, 35, Color(PINK, .40 * fade), 4.7, true)
	draw_arc(point, r - 4.0, .83, 6.11, 44, Color(tone, .76 * fade), 2.8, true)
	draw_arc(point, r + 4.0, 4.7, 6.1, 16, Color(CYAN, .8 * fade), 2.2, true)

func evaporate(point: Vector2, age: float, length: float, extent: float, count: int) -> void:
	if age < 0.0 or age >= length:
		return
	var t := age / length
	for i in range(count):
		var axis := Vector2.RIGHT.rotated(float(i) * 2.41)
		var at := point + axis * (11.0 + t * extent * (.36 + .66 * fposmod(i * .36,1.0))) + Vector2(4.0 * sin(i + 8.0*t),-15.0*t+38.0*t*t)
		var alpha := (1.0 - t) * (.53 + .39 * fposmod(i * .61,1.0))
		var w := (2.0 + 7.0 * fposmod(i * .38,1.0)) * (1.0 - .74 * t)
		var color := [tone, CYAN, PINK, PAPER][i % 4] as Color
		draw_line(at, at - axis * w * 2.2, Color(color, alpha * .48), 2.0, true)
		draw_colored_polygon(PackedVector2Array([at+axis*w, at+axis.orthogonal()*w*.44,
			at-axis*w, at-axis.orthogonal()*w*.44]), Color(color,alpha))

func zigzag(a: Vector2, b: Vector2, c: Color, width: float, segments: int) -> void:
	var n := (b - a).normalized().orthogonal()
	var points := PackedVector2Array([a])
	for i in range(1, segments):
		var u := float(i) / float(segments)
		var flicker := sin(i * 6.7 + floor(clock * 29) * 2.37)
		points.append(a.lerp(b, u) + n * flicker * (5.0 + 10.0 * sin(u * PI)))
	points.append(b)
	draw_polyline(points, Color(c, c.a * .25), width * 4.5, true)
	draw_polyline(points, c, width, true)

func world_point() -> Vector2:
	return Vector2(float(source.hit_world.x) - float(run.world_px), float(source.hit_world.y))

func lead_point(point: Vector2) -> Vector2:
	var member: Dictionary = source.leader()
	return point + Vector2(0, 157) if member.is_empty() else Vector2(member.x, member.y)

func paint_effect(a: float, point: Vector2) -> void:
	var leader := lead_point(point)
	var jet := point + Vector2(57, -9)
	match String(source.card):
		"pipoco":
			if a < .48:
				var t := smoothstep(0, .48, a)
				var coin := jet.lerp(leader + Vector2(91,-43), t) + Vector2(0, -44 * sin(t * PI))
				draw_set_transform(coin, .19 * sin(t * 9), Vector2(.2 + .8 * absf(cos(t * TAU)),1))
				draw_circle(Vector2.ZERO, 13, GOLD)
				draw_arc(Vector2.ZERO, 11, 0, TAU, 24, Color("ad682d"), 1.9, true)
				draw_string(ThemeDB.fallback_font, Vector2(-4,5), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("9d5d30"))
				draw_set_transform(Vector2.ZERO)
				evaporate(coin, a, .54, 30.0, 8)
		"toc_toc", "ferrugem":
			paint_strike(a, jet)
		"fuba":
			if source.applied:
				var age := clock - float(source.trace.applied_at)
				var dust := world_point()
				shock(dust, age, .59, 59.0)
				if age < .58:
					for i in range(3):
						var y := age*79.0 + i * 9.0
						draw_arc(dust + Vector2(0, -y + 11), 21 + y*.37, .18, 2.95, 24, Color(tone, 1.0-age/.59), 2.4, true)
			elif a < 1.2:
				shock(jet, a, 1.2, 61.0)
		"goteira":
			var alpha := 1.0 - smoothstep(.83, 1.65, a)
			if alpha > .01:
				for i in range(5):
					var life := a - i * .105
					var r := 15.0 + maxf(0.0, life) * 230.0
					if life > 0:
						draw_arc(source.origin, r, .18, 1.76, 42, Color(tone, source.world_rate() * alpha * .67), 2.8, true)
						draw_arc(source.origin + Vector2(8, -4), r, .28, 1.61, 40, Color(PINK, alpha * .35), 1.8, true)
		"apito":
			if source.apito_active():
				for i in range(run.members.size()):
					var m: Dictionary = run.members[i]
					if m.falling:
						continue
					var foot := Vector2(m.x,m.y)
					var alpha := smoothstep(0.0, .18, a) * (1.0 - smoothstep(2.62, 3.0, a))
					var pulse := fposmod(a * .67 + i * .091,1.0)
					draw_arc(foot - Vector2(0, 27), 26.0 + 18.0 * pulse, PI *.05, PI*.95, 24, Color(tone, alpha * (1.0-pulse)*.82), 3.1,true)
					if i % 2 == 0:
						chevron(foot + Vector2(-8, -112.0 - 21 * pulse), alpha * (1.0 - pulse))
				shock(leader - Vector2(50,88), a, .78, 181.0)
		"fiapo":
			if not source.delivery.is_empty() and not source.delivery.taken and source.delivery.get("airdrop",false):
				var pos := Vector2(source.delivery.x, source.delivery.y - 86.0)
				var ribbon := -.1 + sin(a * 12.0) * .16
				draw_set_transform(pos + Vector2(0,-35), ribbon, Vector2.ONE)
				draw_colored_polygon(PackedVector2Array([Vector2(-44,9),Vector2(-32,-18),Vector2(12,-30),Vector2(40,1),Vector2(5,8),Vector2(-7,2)]),Color(PAPER,.89))
				draw_polyline(PackedVector2Array([Vector2(-44,9),Vector2(-32,-18),Vector2(12,-30),Vector2(40,1)]),Color(tone,.92),2.7,true)
				draw_line(Vector2(-44,9),Vector2(2,44),Color(GOLD,.79),1.6,true)
				draw_line(Vector2(40,1),Vector2(2,44),Color(GOLD,.79),1.6,true)
				draw_set_transform(Vector2.ZERO)
		"lastro":
			paint_launch(a, jet)
		"dimitri":
			paint_balloon(a, jet, leader)
		"sinaleiro":
			paint_lamp(a, point)
		"tranco":
			paint_vial(a, jet, leader)
		"blefe_farsa":
			paint_projections(a, point)
		"agourinho":
			paint_revive(a, point)
		_:
			pass

func chevron(at: Vector2, alpha: float) -> void:
	var points := PackedVector2Array([at+Vector2(-13,5),at+Vector2(0,-5),at+Vector2(13,5)])
	draw_polyline(points, Color(PINK, alpha * .55), 5.6, true)
	draw_polyline(points, Color(GOLD, alpha), 2.6, true)

func paint_strike(a: float, jet: Vector2) -> void:
	if source.strike.is_empty():
		return
	var impact := Vector2(source.strike.x, source.strike.y - float(source.strike.get("height",70))*.5)
	if source.applied:
		impact = world_point()
		var passed := clock - float(source.trace.applied_at)
		shock(impact, passed, .57, 79.0 if source.trace.hit else 37.0)
		evaporate(impact, passed, .65, 89.0 if source.trace.hit else 42.0, 17)
	if source.card == "ferrugem":
		if a < .72:
			var build := smoothstep(.10, .69, a)
			var pulse := .30 + .70 * absf(sin(a * 16.0))
			draw_arc(jet, 8.0 + 23.0 * build, 0, TAU, 30, Color(tone, pulse*.82), 3.3, true)
			if a < .20 or a > .32 and a < .48 or a > .63:
				zigzag(jet, jet.lerp(impact, build), Color(tone, build * .79), 1.8, 9)
		elif source.applied and clock - float(source.trace.applied_at) < .26:
			var alpha := 1.0 - smoothstep(.09, .26, clock - float(source.trace.applied_at))
			zigzag(jet, impact, Color(tone, alpha), 4.1, 14)
			zigzag(jet + Vector2(0, 5), impact, Color(PINK, alpha * .57), 1.8, 19)
	elif a < .71:
		var swipe := smoothstep(.31, .56, a)
		var p := jet.lerp(impact, swipe)
		draw_arc(p, 22.0+14.0*swipe, -.75, 1.54, 19, Color(tone, sin(swipe*PI)*.85), 3, true)
		draw_arc(p+Vector2(-14,7), 23, -.66, 1.25, 16, Color(PINK, .46*sin(swipe*PI)), 2, true)

func paint_launch(a: float, jet: Vector2) -> void:
	if source.parry_prompt and not source.shot.is_empty():
		var bullet := Vector2(source.shot.x, source.shot.y)
		var gap := absf(float(bullet.x) - float(lead_point(jet).x) - 137.0)
		var radius := 16.0 + minf(29.0, gap * .12)
		draw_arc(bullet, radius, -.65, TAU - .90, 28, Color(tone,.87), 2.5, true)
		draw_circle(bullet, 3.7, CREAM)
	if not source.ricochet.is_empty():
		var shot := Vector2(float(source.ricochet.world) - float(run.world_px), float(source.ricochet.y))
		var fade := 1.0 - smoothstep(.29,.48,clock - float(source.ricochet.born))
		draw_line(shot-Vector2(59,0),shot-Vector2(9,0),Color(PINK,fade*.67),4.4,true)
		draw_line(shot-Vector2(40,0),shot,Color(CYAN,fade),2.9,true)
		draw_circle(shot,3.6,Color(CREAM,fade))
	if source.parried and a < 1.14:
		shock(world_point(), a-.45, .68, 83.0)
	if source.pad_world < 0.0 or run.sky.active or source.effect_age() > .30 and not source.waiting:
		return
	var pad_x: float = source.pad_world - run.world_px
	var pad := Vector2(pad_x, run.ground_y(pad_x))
	var t := smoothstep(.30, .77, a)
	if t < .01:
		return
	run.sky.visual.warm()
	var stock: Texture2D = run.sky.visual.sprites.pad
	if stock != null:
		draw_set_transform(pad + Vector2(0, 8), sin(a * 28.0) * .047, Vector2(t, t))
		draw_texture_rect(stock, Rect2(-105.0,-80.0,210.0,80), false, Color(.78,.89,1.0,t))
		draw_set_transform(Vector2.ZERO)
	zigzag(jet, pad + Vector2(0, -46.0), Color(CYAN, .75 * sin(t * PI * .89)), 2.2, 11)

func paint_balloon(a: float, jet: Vector2, lead: Vector2) -> void:
	if not source.applied or clock - float(source.trace.get("applied_at",clock)) < .32:
		var age := minf(a, .92)
		var t := smoothstep(.03,.86,age)
		var pos := jet.lerp(lead+Vector2(270,-149),t)+Vector2(4.0*sin(17.0*t),-28*sin(PI*t))
		var size := lerpf(8.0, 36.0, pow(t,.74))
		var burst := smoothstep(.82,.92,age) if source.applied else .05
		if burst < .99:
			draw_set_transform(pos,.15*sin(12*t),Vector2(1.0,1.18))
			draw_circle(Vector2.ZERO,size,Color(INK,1.0-burst))
			draw_circle(Vector2(-1.8,-1.3),size*.91,Color(tone.darkened(.32),1.0-burst))
			draw_circle(Vector2(-3.0,-3.4),size*.83,Color(tone,1.0-burst))
			draw_arc(Vector2(-3,-2),size*.71,3.19,4.46,20,Color(CREAM,(1.0-burst)*.81),size*.13,true)
			draw_colored_polygon(PackedVector2Array([Vector2(0,size*.85),Vector2(5,size*1.15),Vector2(-5,size*1.2)]),Color(tone,(1.0-burst)*.97))
			draw_polyline(PackedVector2Array([Vector2(0,size*1.07),Vector2(-6,size*1.40),Vector2(7,size*1.56),Vector2(5,size*1.74)]),Color(PAPER,(1.0-burst)*.85),2.1,true)
			draw_set_transform(Vector2.ZERO)
	if source.applied:
		var elapsed := clock - float(source.trace.applied_at)
		var launch := lead + Vector2(270,-149)
		shock(launch, elapsed, .61, 113)
		evaporate(launch, elapsed, .67, 114.0, 24)
		var prize := {"mask":2,"fly":3}
		var id := int(prize.get(source.trace.get("bonus",""),-1))
		if id >= 0 and elapsed < .86:
			var at := launch + Vector2(0,-39.0*smoothstep(0,.50,elapsed))
			var opacity := smoothstep(0,.13,elapsed)*(1.0-smoothstep(.55,.86,elapsed))
			var art: Texture2D = game.art.power(id,clock)
			if art != null:
				draw_texture_rect(art, Rect2(at - Vector2.ONE * 25, Vector2.ONE * 50), false, Color(1,1,1,opacity))

func paint_lamp(a: float, point: Vector2) -> void:
	if not source.applied or clock - float(source.trace.applied_at) > 1.8:
		return
	var age := clock - float(source.trace.applied_at)
	var lamp := point + Vector2(100.0, 5.0) - Vector2(0, 46.0 - 46.0 * sin(clampf(age / 1.8,0,1)*PI))
	var fade := 1.0 - smoothstep(1.16,1.8,age)
	draw_set_transform(lamp,-.18+.12*sin(age*11),Vector2.ONE)
	draw_rect(Rect2(-18,-30,36,64),Color(INK,fade))
	draw_rect(Rect2(-18,-30,36,64),Color(GOLD,fade*.72),false,1.9)
	for i in range(3):
		var lit := i == (0 if fposmod(age,.43)<.13 else 1)
		var current := Color("fa6976") if i==0 else Color("ffdf7e") if i==1 else Color("8efab4")
		draw_circle(Vector2(0,-17+17*i),8.0,Color(current,fade*(.95 if lit else .22)))
		if lit:
			draw_circle(Vector2(0,-17+17*i),11.5,Color(current,fade*.20))
	draw_set_transform(Vector2.ZERO)
	shock(lamp, age, .68, 69)

func paint_vial(a: float, jet: Vector2, lead: Vector2) -> void:
	if a > 1.40:
		return
	var t := smoothstep(.0,.49,a)
	var vial := jet.lerp(lead+Vector2(78,-80),t)+Vector2(0,-49*sin(t*PI))
	var age := clock - float(source.trace.get("applied_at", clock))
	if not source.applied or age < .17:
		var fade := 1.0 - smoothstep(.0,.17,age)
		draw_set_transform(vial, -.26 + 1.0 * sin(t*PI),Vector2.ONE)
		draw_circle(Vector2.ZERO,19.0,Color(INK,fade))
		draw_circle(Vector2.ZERO,16.0,Color(tone.darkened(.43),fade))
		draw_arc(Vector2.ZERO,16.0,0,TAU,30,Color(tone,fade*.92),2.7,true)
		draw_rect(Rect2(-9,-21,18,7),Color(GOLD,fade))
		draw_polyline(PackedVector2Array([Vector2(8,-14),Vector2(2,-4),Vector2(6,2),Vector2(-2,12)]),Color(CREAM,fade),2.2,true)
		draw_set_transform(Vector2.ZERO)
	if source.applied:
		shock(vial, age, .56, 96)
		evaporate(vial, age, .59, 81, 17)

func paint_projections(a: float, point: Vector2) -> void:
	var requested := int(source.trace.get("requested",0))
	var arrived := int(source.trace.get("added",0))
	if a > 1.9 or requested <= 0:
		return
	var glow := smoothstep(.08,.24,a)*(1.0-smoothstep(1.1,1.78,a))
	var irregular := .59 + .41 * absf(sin(a*29.1))
	for i in range(arrived,requested):
		var t := smoothstep(.17 + i * .12, .72 + i * .13, a)
		var x: float = float(run.slot_x(run.members.size() + i - arrived))
		var foot := Vector2(x,run.ground_y(x)) + Vector2(15.0*sin(i*1.3), -137.0) * (1.0 - t)
		var beam := foot - Vector2(0,45.0)
		var width := 7.0 + 36.0*t
		var color := tone if i%2==0 else PINK
		if glow > .02:
			draw_colored_polygon(PackedVector2Array([point+Vector2(-28,-25),beam+Vector2(-width,15),beam+Vector2(width,15)]),Color(color,glow*irregular*.12))
			zigzag(point + Vector2(-25, -24), beam, Color(color,glow * .57), 1.6, 7)
		if t > 0.0:
			game.actor.paint(self, 0, foot + Vector2(4.0,-1.0),
				101.0, clock * 1.43 + i * .17, "run", clock, 0.0, Color(PINK, glow * .36))
			game.actor.paint(self, 0, foot, 101.0, clock * 1.43 + i * .17, "run", clock, 0.0, Color(tone, glow * irregular))

func paint_revive(a: float, point: Vector2) -> void:
	if source.revival.phase == "ritual":
		var previous: Node2D = game.paint_target
		game.paint_target = self
		source.revival.paint(game, {"point": point, "clock":clock, "level":1})
		game.paint_target = previous
		var center: Vector2 = source.revival.foot - Vector2(0, 108)
		var age: float = source.revival.age
		if age > .78:
			evaporate(center, fposmod(age, .70), .70, 95, 16)
	elif source.revival.phase == "shield":
		Shield.paint(self, Shield.bounds(run), source.revival.shield_age, run.hit_grace)
	elif source.revival.fragments_age >= 0.0:
		Shield.paint_fragments(self, source.revival.fragments_bounds, source.revival.fragments_age)
	elif a < 1.0:
		shock(point, a, 1.0, 82.0)

func paint_hud() -> void:
	if not show_notes or not is_instance_valid(source) or source.card.is_empty() or source.game.screen != "run" or source.game.intro_left > 0.0:
		return
	var canvas: Node2D = source.hud
	var host = source.game
	var key := str(source.card)
	if source.state == source.State.SPENT and not source.ritual_pending() and source.effect_age() > Copies.duration(key) + 1.4:
		return
	var title := "Cópia · " + Copies.title(key)
	var information := Copies.detail(key)
	if source.state == source.State.PRINTING:
		information = "Imprimindo a habilidade"
	elif source.state == source.State.READY:
		information = "Toque no Carbono para usar"
	elif source.state == source.State.JAMMED:
		information = "A copiadora engasgou!"
	elif key == "agourinho" and source.ritual_go:
		information = "Armado para a última queda"
	elif key == "tranco" and source.trace.has("bonus"):
		var names := {"crystal":"Super Fly","mask":"Mascarado","harvester":"Caçador Noturno",
			"spectral":"Manto Espectral","boost":"Frenesi","shield":"Escudo"}
		information = str(names.get(source.trace.bonus, source.trace.bonus)) + " · cópia mais curta"
	elif key == "estatica" and is_instance_valid(source.fog) and source.fog.copy_style:
		information = "Nevoeiro em negativo"
	elif key == "sinaleiro" and source.trace.has("extra"):
		information = "+%s s de bônus" % str(source.trace.extra)
	elif key == "dimitri" and source.trace.has("bonus"):
		information = str(source.Dimitri.REWARDS[int(source.reward_index)].name) + " · cópia mais curta"
	elif key == "toc_toc" and source.trace.has("hit"):
		information = "Bomba estourou!" if source.trace.hit else "A bicada falhou!"
	elif key == "apito" and int(source.trace.get("force",0)) == 4:
		information = "4 empurram com força de 6"
	var font: Font = ThemeDB.fallback_font
	var width := maxf(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x,
		font.get_string_size(information, HORIZONTAL_ALIGNMENT_LEFT,-1,17).x) + 47.0
	var view: Rect2 = host.full_rect()
	var y := 136.0 if key == "lastro" else 104.0
	var p := Vector2(view.end.x - width - 37.0, view.position.y + y)
	var box := PackedVector2Array([p,p+Vector2(width-9.0,0),p+Vector2(width,9.0),
		p+Vector2(width,59.0),p+Vector2(0,59.0),p])
	canvas.draw_colored_polygon(box, Color("211829", .91))
	canvas.draw_polyline(box, Color(source.effect_color, .61), 1.6, true)
	canvas.draw_rect(Rect2(p + Vector2(0,3), Vector2(4,53)), source.effect_color)
	canvas.draw_string(font, p + Vector2(15,24), title, HORIZONTAL_ALIGNMENT_LEFT,-1,21, CREAM)
	canvas.draw_string(font, p + Vector2(15,46), information,HORIZONTAL_ALIGNMENT_LEFT,-1,17,source.effect_color)
