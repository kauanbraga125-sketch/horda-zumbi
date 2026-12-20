extends RefCounted

const GOLD := Color("ffbd4d")
const IVORY := Color("fff0ac")
const COPPER := Color("cb692b")
const SHADOW := Color("3c1a23")
const Rules = preload("res://scripts/scrap_jackpot.gd")
const Mint = preload("res://scripts/scrap_jackpot_mint.gd")
const Footprints = preload("res://scripts/scrap_jackpot_footprints.gd")
const IMPACT_TIME := 1.80

var glow := GradientTexture2D.new()
var cog := PackedVector2Array()
var impacts: Array[Dictionary] = []
var mint := Mint.new()
var footprints := Footprints.new()

func _init() -> void:
	glow.width = 96
	glow.height = 96
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0, 0.34, 1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.38), Color(1, 1, 1, 0)])
	for i in 8:
		for j in 4:
			var a := (float(i) + float(j) * 0.25) * TAU / 8.0
			cog.append(Vector2.from_angle(a) * (1.0 if j == 1 or j == 2 else 0.78))

func add_impact(run, event: Dictionary) -> void:
	var beat := event.duplicate()
	beat.world = float(run.world_px) + float(event.x)
	beat.start = float(run.elapsed)
	impacts.append(beat)

func reset() -> void:
	impacts.clear()
	footprints.clear()

func update(run, sound) -> void:
	footprints.update(float(run.elapsed))
	while not impacts.is_empty() and float(run.elapsed) - float(impacts[0].start) >= IMPACT_TIME:
		impacts.pop_front()
	for beat in impacts:
		if not beat.get("released", false) and float(run.elapsed) - float(beat.start) >= Mint.release_at(beat):
			beat.released = true
			sound.play("coin", -13 if beat.jackpot else -23)

func halo(canvas: Node2D, p: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_texture_rect(glow, Rect2(p - size * 0.5, size), false, color)

func gear(g, p: Vector2, radius: float, angle: float, alpha := 1.0) -> void:
	var c: Node2D = g.paint_target
	c.draw_set_transform(p + Vector2(0, radius * 0.08), angle, Vector2.ONE * (radius + 2.0))
	c.draw_colored_polygon(cog, Color(SHADOW, alpha))
	c.draw_set_transform(p, angle, Vector2.ONE * radius)
	c.draw_colored_polygon(cog, Color(COPPER, alpha))
	c.draw_set_transform(p, angle, Vector2.ONE * (radius * 0.91))
	c.draw_colored_polygon(cog, Color(GOLD, alpha))
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(p, radius * 0.65, Color(SHADOW, alpha), true, -1.0, true)
	c.draw_arc(p, radius * 0.70, 0.0, TAU, 32, Color(IVORY, alpha * 0.87), 1.8, true)
	var face: Texture2D = g.art.items[1]
	var size := Vector2.ONE * radius * 1.27
	c.draw_set_transform(p, angle * 0.35)
	c.draw_texture_rect(face, Rect2(-size * 0.5, size), false, Color(1, 1, 1, alpha))
	c.draw_set_transform(Vector2.ZERO)

func pickup(g, point: Vector2, floor_y: float) -> void:
	var c: Node2D = g.paint_target
	var clock: float = g.runner.elapsed
	halo(c, Vector2(point.x, floor_y - 2.0), Vector2(115, 24), Color(GOLD, 0.6))
	halo(c, point, Vector2(142, 148), Color(GOLD, 0.46 + 0.14 * sin(clock * 5.0)))
	gear(g, point, 35.0, clock * 1.45)
	for i in 6:
		var a := clock * (1.5 + i * 0.05) + i * TAU / 6.0
		c.draw_circle(point + Vector2(cos(a) * 46.0, sin(a) * 41.0), 2.2, IVORY, true, -1.0, true)

func charge_gleam(run) -> float:
	if run.scrap.transforming(run):
		var p: float = run.transform_progress()
		return smoothstep(0.26, 0.57, p)
	if run.scrap.active():
		return smoothstep(0.0, 0.38, float(run.scrap.left))
	return 0.0

func bronze_tint(strength: float, alpha: float) -> Color:
	# The modulation pair selects the skin palette in the foreground shader.
	return Color(strength, 192.0 / 255.0, 233.0 / 255.0, alpha)

func paint_cast(g) -> void:
	var r = g.runner
	if not r.scrap.transforming(r) or r.leader_index() < 0:
		return
	var c: Node2D = g.paint_target
	var progress: float = r.transform_progress()
	var from: Vector2 = r.scrap.pickup_world - Vector2(r.world_px, 0.0)
	var x: float = float(r.members[r.leader_index()].x) + 67.0
	var ground := Vector2(x, r.ground_y(x) - 4.0)
	var rise := smoothstep(0.0, 0.25, progress)
	var strike := smoothstep(0.26, Rules.STAMP_PROGRESS, progress)
	var linger := 1.0 - smoothstep(0.62, 0.88, progress)
	var impact := smoothstep(0.38, 0.47, progress) * (1.0 - smoothstep(0.54, 0.79, progress))
	var at := from.lerp(ground - Vector2(0, 167.0), rise).lerp(ground - Vector2(0, 33.0), strike)
	halo(c, at, Vector2(247, 233) * (0.68 + 0.32 * rise), Color(GOLD, linger * 0.61))
	gear(g, at, 38.0 + 24.0 * rise, progress * TAU * 1.25, linger)
	if impact <= 0.002:
		return
	ground_ring(c, ground, 36.0 + smoothstep(0.39, 0.77, progress) * 169.0, impact)
	for i in 16:
		var direction := Vector2.from_angle(i * 2.399)
		var drift := smoothstep(0.4, 0.77, progress)
		var tip := ground + Vector2(direction.x * 180.0 * drift, -absf(direction.y) * 132.0 * drift)
		c.draw_line(tip - Vector2(direction.x * 16.0, -5.0), tip, Color(IVORY, impact), 2.3, true)

func ground_ring(c: Node2D, at: Vector2, radius: float, alpha: float) -> void:
	halo(c, at, Vector2(radius * 2.25, radius * 0.45), Color(GOLD, alpha * 0.71))
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.24))
	c.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(COPPER, alpha * 0.83), 8.0, true)
	c.draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(IVORY, alpha), 3.0, true)
	c.draw_set_transform(Vector2.ZERO)

func stride(g, foot: Vector2, height: float, phase: float, index: int, strength: float, grounded: bool) -> void:
	var c: Node2D = g.paint_target
	var at := foot - Vector2(0, height * 0.46)
	halo(c, at, Vector2(1.30, 1.3) * height, Color(GOLD, strength * 0.25))
	var spin := float(g.runner.elapsed) * 6.0 + index * 0.5
	if index < 3:
		c.draw_set_transform(at, -0.27, Vector2(1.0, 0.56))
		c.draw_arc(Vector2.ZERO, height * 0.48, spin, spin + 1.4, 16, Color(GOLD, strength * 0.84), 2.6, true)
		c.draw_arc(Vector2.ZERO, height * 0.51, spin + PI, spin + PI + 0.8, 12, Color(IVORY, strength * 0.63), 2.0, true)
		c.draw_set_transform(Vector2.ZERO)
	if not grounded or index >= 7:
		return
	halo(c, foot, Vector2(101, 22), Color(GOLD, strength * 0.37))
	for j in 2:
		var t := fposmod(phase * 1.7 + j * 0.18, 1.0)
		var tip := foot + Vector2(-12.0 - t * (84.0 + j * 9.0), -7.0 - sin(t * PI) * (5.0 + j * 3.0))
		var alpha := sin(t * PI) * strength
		c.draw_line(tip - Vector2(8.0 + j * 3.0, -1), tip, Color(GOLD, alpha), 1.9, true)
		c.draw_circle(tip, 1.9, Color(IVORY, alpha), true, -1.0, true)

func next_target(run) -> Dictionary:
	if not run.scrap.ready_to_discharge():
		return {}
	var target: Dictionary = {}
	var best := INF
	for entity in run.entities:
		if entity.taken or (not MonsterCatalog.VEHICLES.has(entity.kind) and entity.kind != "bomb"):
			continue
		var edge := float(entity.x) - float(entity.width) * 0.5
		if edge < run.ANCHOR - 30.0 or edge >= best:
			continue
		target = entity
		best = edge
	return target

func mark(g, entity: Dictionary) -> void:
	var c: Node2D = g.paint_target
	var z := float(entity.get("height", 60.0))
	var p := Vector2(float(entity.x) - float(entity.width) * 0.24, float(entity.y) - z * 0.43)
	halo(c, p, Vector2(120, 100), Color(GOLD, 0.55 + sin(float(g.runner.elapsed) * 10.0) * 0.16))
	gear(g, p, 17.0, 0.0, 0.88)

func paint_road(g) -> void:
	var r = g.runner
	footprints.paint(g.paint_target, r, glow)
	for beat in impacts:
		var at := Vector2(float(beat.world) - float(r.world_px), float(beat.y))
		var extent := float(beat.width) * 0.5 + 175.0
		if at.x + extent >= float(r.view_left) and at.x - extent <= float(r.view_right):
			mint.paint(g, beat, at, float(r.elapsed) - float(beat.start))

func paint_impacts(g) -> void:
	var c: Node2D = g.paint_target
	var r = g.runner
	for beat in impacts:
		var age := float(r.elapsed) - float(beat.start)
		var centre := Vector2(float(beat.world) - float(r.world_px), float(beat.y))
		var jackpot := bool(beat.jackpot)
		var at := centre - Vector2(float(beat.width) * (0.36 if jackpot else 0.13), 0.0)
		if centre.x + float(beat.width) < float(r.view_left) or centre.x - float(beat.width) > float(r.view_right):
			continue
		var flash := 1.0 - smoothstep(0.065, 0.41 if jackpot else 0.30, age)
		var expansion := 1.0 - exp(-4.7 * age)
		var splash := 1.0 - smoothstep(0.07, 0.58 if jackpot else 0.36, age)
		var scale := 1.0 if jackpot else 0.64
		halo(c, at, Vector2(310, 258) * (0.73 + expansion) * scale, Color(GOLD, flash * 0.92))
		halo(c, at, Vector2(123, 125) * scale, Color(IVORY, flash * 0.98))
		ground_ring(c, Vector2(at.x, float(beat.floor_y) - 3.0), (36.0 + 164.0 * expansion) * scale, splash)
		if flash > 0.01:
			gear(g, at, (35.0 + 16.0 * expansion) * scale, -0.16 + age * 0.62, flash)
		for i in (24 if jackpot else 9):
			var direction := Vector2.from_angle(i * 2.399)
			var t := minf(age, 0.75)
			var tip := at + Vector2((84.0 + (i % 5) * 25.0) * direction.x * t, -absf(direction.y) * 270.0 * t + 210.0 * t * t)
			var fade := 1.0 - smoothstep(0.08 + (i % 3) * 0.06, 0.72, age)
			c.draw_line(tip - Vector2(direction.x * 15.0, -6.0) * scale, tip, Color(GOLD, fade), 3.0 * scale, true)
			if jackpot and i % 3 == 0:
				var plate := PackedVector2Array([Vector2(-7,-5),Vector2(8,-3),Vector2(9,5),Vector2(-5,6)])
				c.draw_set_transform(tip, age * (2.5 + i * 0.18))
				c.draw_colored_polygon(plate, Color(COPPER, fade * 0.96))
				c.draw_polyline(PackedVector2Array([plate[0],plate[1],plate[2]]), Color(IVORY, fade), 2.0, true)
				c.draw_set_transform(Vector2.ZERO)
		var label := smoothstep(0.13, 0.26, age) * (1.0 - smoothstep(0.93, 1.39, age))
		if label > 0.002:
			g.text("+%d" % int(beat.amount), at - Vector2(0, 69.0 + 65.0 * expansion),
				32 if jackpot else 23, Color(IVORY, label), true, true, 0)

func hud(g, box: Rect2) -> void:
	var c: Node2D = g.paint_target
	var p = g.runner.scrap
	var ready: bool = p.ready_to_discharge()
	var edge := IVORY if ready else GOLD
	g.home_menu.slab(g, box, Color("392438"), edge, 12, 3)
	gear(g, box.position + Vector2(37, 37), 22.0, 0.0)
	g.home_menu.label(g, Rules.TITLE, box.position + Vector2(70, 27), 21, edge, false, box.size.x - 80.0)
	var detail := "JACKPOT PRONTO" if ready else ("JACKPOT GASTO" if p.spent else "%d s  ·  NÍVEL %d" % [ceili(float(p.left)), int(p.level)])
	g.home_menu.label(g, detail, box.position + Vector2(70, 51), 16, IVORY, false, box.size.x - 84.0)
	if int(p.level) == 4:
		for i in Rules.REQUIRED_MARKS:
			var at := box.position + Vector2(245 + 18 * i, 45)
			c.draw_circle(at, 5.0, edge if i < int(p.marks) else Color("695065"), true, -1.0, true)
	var bar := Rect2(box.position + Vector2(70, 61), Vector2(box.size.x - 86.0, 5.0))
	c.draw_rect(bar, Color("594053"))
	bar.size.x *= float(p.left) / float(p.duration)
	c.draw_rect(bar, edge)
