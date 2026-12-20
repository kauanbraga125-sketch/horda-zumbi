extends RefCounted

const Catalog = preload("res://scripts/bird_catalog.gd")
const MACHINE_SIZE := Vector2(1000, 487)
const LEFT_PIPE := [Vector2(211, 118), Vector2(218, 103), Vector2(238, 88), Vector2(260, 82),
	Vector2(281, 84), Vector2(300, 95), Vector2(312, 109), Vector2(320, 126), Vector2(322, 137)]
const RIGHT_PIPE := [Vector2(791, 118), Vector2(786, 103), Vector2(765, 88), Vector2(744, 82),
	Vector2(723, 84), Vector2(705, 94), Vector2(698, 100)]
const CHAMBER := Vector2(0.498, 0.486)
const CYAN := Color("79ffe8")
const LILAC := Color("de98ff")
const SOURCES := [CYAN, LILAC]

func paint(g, art, workshop, area: Rect2, ids: Array, ready: bool,
		progress := -1.0, result_id := "") -> Rect2:
	var canvas: Node2D = g.paint_target
	var actual: Rect2 = art.draw(canvas, "fusion", area, Color.WHITE, 0.0, true)
	var clock := float(g.ui_time)
	var unit := minf(actual.size.x / MACHINE_SIZE.x, actual.size.y / MACHINE_SIZE.y)
	var running := progress >= 0.0
	var drive := smoothstep(0.12, 0.48, progress) * (1.0 - smoothstep(0.71, 1.0, progress)) if running else 0.25
	var title := subrect(actual, 0.338, 0.05, 0.325, 0.093)
	caption(g, "FUSÃO", title, 40.0 * unit, g.CREAM)
	for index in 2:
		var id := str(ids[index]) if ids.size() == 2 else ""
		pipe(canvas, actual, index, unit, clock * 0.44 + (progress * 2.6 if running else 0.0), drive)
		capsule(g, art, workshop, actual, id, index, unit, progress)
	var target := Catalog.fusion_result(str(ids[0]), str(ids[1])) if ready else result_id
	vat(canvas, art, workshop, actual, ids, target, unit, clock, progress)
	pressure(canvas, actual, unit, clock, drive, progress)
	if not running and not target.is_empty():
		var rank := Catalog.tier(target)
		caption(g, Catalog.RARITIES[rank], subrect(actual, 0.398, 0.602, 0.205, 0.059), 26.0 * unit, Catalog.COLORS[rank])
	var button_bounds := subrect(actual, 0.322, 0.766, 0.356, 0.154)
	if not ready and not running:
		g.panel(button_bounds.grow(-3.0 * unit), Color("332238"), Color("99713e"), roundi(37 * unit), 2, false)
	var message := "FUNDIR"
	if running:
		message = "CARREGANDO" if progress < 0.27 else "CANALIZANDO" if progress < 0.57 else "FUNDINDO" if progress < 0.83 else "AVE FORMADA"
	caption(g, message, button_bounds.grow(-9.0 * unit), 47.0 * unit if not running else 37.0 * unit,
		g.CREAM if ready or running else Color("bca8c9"))
	return button_bounds

func subrect(rect: Rect2, x: float, y: float, width: float, height: float) -> Rect2:
	return Rect2(rect.position + rect.size * Vector2(x, y), rect.size * Vector2(width, height))

func caption(g, value: String, box: Rect2, size: float, colour: Color) -> void:
	g.market.objects_view.text_block(g, value, box, maxi(9, roundi(size)), 1, colour, true)

func trace(path: Array, t: float) -> Vector2:
	var position := clampf(t, 0.0, 0.9999) * (path.size() - 1)
	var index := floori(position)
	var start: Vector2 = path[index]
	return start.lerp(path[index + 1], position - index)

func pipe(canvas: Node2D, area: Rect2, index: int, unit: float, flow: float, drive: float) -> void:
	if drive <= 0.01:
		return
	# Coordinates follow the centre of the visible glass bends in the machine sprite.
	var path: Array = LEFT_PIPE if index == 0 else RIGHT_PIPE
	var stretch := area.size / MACHINE_SIZE
	for bead in 4:
		var t := fposmod(flow + (bead + index * 0.43) * 0.245, 1.0)
		var ahead := area.position + trace(path, t) * stretch
		var behind := area.position + trace(path, maxf(0, t - 0.06)) * stretch
		var fade := smoothstep(0.0, 0.073, t) * (1.0 - smoothstep(0.88, 1.0, t))
		var light := fade * (0.40 + 0.60 * drive)
		canvas.draw_line(behind, ahead, Color(CYAN, light * 0.53), unit * (3.2 + drive * 2.2), true)
		canvas.draw_circle(ahead, (2.8 + 2.0 * drive) * unit, Color(Color("eefffa"), light), true, -1.0, true)

func capsule(g, art, workshop, area: Rect2, id: String, index: int, unit: float, progress: float) -> void:
	var c: Node2D = g.paint_target
	var running := progress >= 0.0
	var x := 0.16 if index == 0 else 0.841
	var center := area.position + area.size * Vector2(x, 0.505)
	var colour: Color = SOURCES[index]
	var clock := float(g.ui_time) + index * 0.83
	var drain := smoothstep(0.22 + index * 0.042, 0.47 + index * 0.047, progress)
	var buzz := smoothstep(0.0, 0.23, progress) * (1.0 - drain)
	art.portrait_light(c, center, area.size * Vector2(0.147, 0.24), Color(colour, 0.19 + buzz * 0.53))
	if id.is_empty():
		caption(g, str(index + 1), subrect(area, x - 0.061, 0.411, 0.122, 0.175), 72.0 * unit, Color("a0ded7"))
	elif drain < 0.995:
		var lift := area.size * Vector2(0.029 * drain * (1.0 if index == 0 else -1.0), -0.15 * drain)
		var idle := Vector2(sin(clock * 2.4) * 1.8, cos(clock * 3.0) * 4.8) * unit
		var size := area.size * Vector2(0.145, 0.254) * (1.0 - 0.72 * drain)
		var bird_at := center + lift + idle
		workshop.portrait(c, id, Rect2(bird_at - size / 2.0, size), Color(1, 1, 1, 1.0 - drain))
		if buzz > 0.02:
			sparkle(c, bird_at + Vector2(size.x * 0.46, size.y * 0.05), 7.0 * unit, colour, buzz)
	for gem in 3:
		var origin := area.position + area.size * Vector2(x + (gem - 1.0) * 0.0376, 0.707)
		var count := 3 if running and not id.is_empty() else mini(3, Catalog.copies(g.data, id))
		var lit := (1.0 - smoothstep(float(2 - gem) / 3.0, float(3 - gem) / 3.0, drain)) if gem < count else 0.0
		crystal(c, art, origin, 8.8 * unit, colour, lit, clock + gem * 0.84)
	var status: String = "ESCOLHER AVE" if id.is_empty() else Catalog.NAMES[Catalog.IDS.find(id)]
	var nameplate := subrect(area, x - 0.108, 0.758, 0.216, 0.091)
	g.panel(nameplate, Color("261b32"), Color("cf9e5a") if not id.is_empty() else Color("735363"),
		roundi(15.0 * unit), maxi(1, roundi(1.7 * unit)), false)
	caption(g, status, nameplate.grow(-6.5 * unit), 27.0 * unit, g.CREAM if not id.is_empty() else Color("c1acc6"))

func crystal(c: Node2D, art, at: Vector2, radius: float, tint: Color, lit: float, clock: float) -> void:
	c.draw_circle(at, radius, Color("211b28"), true, -1.0, true)
	c.draw_arc(at, radius, 0.0, TAU, 21, Color("d4a05a"), maxf(1.0, radius * 0.16), true)
	if lit > 0.01:
		art.portrait_light(c, at, Vector2.ONE * radius * 3.2, Color(tint, lit * (0.57 + 0.17 * sin(clock * 5.0))))
	var shape := PackedVector2Array([at + Vector2(0, -0.73) * radius, at + Vector2(0.72, -0.10) * radius,
		at + Vector2(0, 0.72) * radius, at + Vector2(-0.72, -0.10) * radius])
	c.draw_colored_polygon(shape, Color("553945").lerp(tint, lit))
	c.draw_colored_polygon(PackedVector2Array([shape[0], shape[1], shape[3]]),
		Color("614655").lerp(tint.lerp(Color.WHITE, 0.58), lit))

func vat(c: Node2D, art, workshop, area: Rect2, ids: Array, result: String,
		unit: float, clock: float, progress: float) -> void:
	var centre := area.position + area.size * CHAMBER
	var running := progress >= 0.0
	var gathering := smoothstep(0.25, 0.64, progress)
	var flash := sin(smoothstep(0.61, 0.87, progress) * PI)
	var haze := (0.12 + 0.34 * gathering - 0.16 * smoothstep(0.80, 1.0, progress)) if running else 0.15
	for i in 4:
		var drift := Vector2(sin(clock * 1.5 + i * 1.57) * 0.043, 0.045 + sin(clock * 1.8 + i * 2.1) * 0.037)
		art.portrait_light(c, centre + drift * area.size, area.size * Vector2(0.185, 0.152),
			Color(SOURCES[i % 2], haze * (0.36 + (i % 3) * 0.12)))
	for i in 9:
		var t := fposmod(clock * (0.22 + gathering * 0.46) + i * 0.147, 1.0)
		var p := Vector2((float(i % 5) - 2.0) * 0.038 + sin(i + t * 6.7) * 0.017, lerpf(0.119, -0.125, t))
		c.draw_circle(centre + area.size * p, unit * (2.3 + (i % 3) * 0.87), Color(SOURCES[i % 2], sin(t * PI) * (0.43 + haze * 0.47)), true, -1.0, true)
	if not running:
		if not result.is_empty():
			workshop.portrait(c, result, subrect(area, 0.414, 0.375, 0.171, 0.214), Color.BLACK)
		else:
			c.draw_arc(centre, unit * 32.0, 0.0, TAU, 42, Color(CYAN, 0.22), maxf(1.3, unit * 2.1), true)
			c.draw_circle(centre, 4.4 * unit, Color(CYAN, 0.38 + sin(clock * 2.0) * 0.16), true, -1.0, true)
		return
	var sources: Array[Vector2] = []
	for i in mini(ids.size(), 2):
		if str(ids[i]).is_empty():
			continue
		var enter := smoothstep(0.32 + i * 0.045, 0.45 + i * 0.035, progress)
		var knot := smoothstep(0.46, 0.70, progress)
		var amount := enter * (1.0 - smoothstep(0.60, 0.76, progress))
		var angle := PI * (i + 1) - 1.15 * enter + knot * TAU * 1.24
		var orbit := Vector2.from_angle(angle) * Vector2(lerpf(0.111, 0.0, knot), lerpf(0.105, 0.0, knot))
		var position := centre + area.size * orbit
		sources.append(position)
		if amount > 0.003:
			var tint: Color = SOURCES[i]
			art.portrait_light(c, position, area.size * Vector2(0.134, 0.228), Color(tint, amount * 0.83))
			var size := area.size * Vector2(0.100, 0.151) * (0.45 + amount * 0.55)
			workshop.portrait(c, str(ids[i]), Rect2(position - size / 2.0, size), Color(tint.lerp(Color.WHITE, 0.25), amount))
			for trail in 4:
				var tail := angle - (0.16 + trail * 0.25)
				var point := centre + Vector2.from_angle(tail) * Vector2(0.105, 0.10) * (1.0 - knot) * area.size
				c.draw_circle(point, unit * (7.0 - trail * 1.4), Color(tint, amount * (0.51 - trail * 0.09)), true, -1.0, true)
	var discharge := smoothstep(0.18, 0.56, progress) * (1.0 - smoothstep(0.71, 0.90, progress))
	if discharge > 0.025:
		var frame := floorf(clock * 14.0)
		var wave := 0.38 + 0.62 * pow(absf(sin(clock * 31.0)), 2.0)
		var start := centre + Vector2(-0.122, 0.010) * area.size
		var end := centre + Vector2(0.122, -0.041) * area.size
		if sources.size() == 2 and progress > 0.47 and progress < 0.68:
			start = sources[0]
			end = sources[1]
		bolt(c, start, end, unit, frame, discharge * wave, CYAN)
		bolt(c, centre + Vector2(-0.067, 0.097) * area.size, centre + Vector2(0.070, -0.102) * area.size,
			unit, frame + 7, discharge * (1.0 - wave * 0.6), LILAC)
	if flash > 0.01:
		art.portrait_light(c, centre, area.size * Vector2(0.249, 0.285), Color(Color("d3c9ff"), flash * 0.87))
		sparkle(c, centre, 46.0 * unit * flash, LILAC, flash)
	if not result.is_empty() and progress >= 0.72:
		var emerging := smoothstep(0.72, 0.85, progress)
		var colour := smoothstep(0.81, 0.995, progress)
		workshop.portrait(c, result, subrect(area, 0.400, 0.364, 0.197, 0.257),
			Color(Color.BLACK.lerp(Color.WHITE, colour), emerging))

func bolt(c: Node2D, start: Vector2, finish: Vector2, unit: float, seed: float, tension: float, tint: Color) -> void:
	var vertices := PackedVector2Array([start])
	var normal := (finish - start).normalized().orthogonal()
	for i in range(1, 8):
		var t := i / 8.0
		var jitter := sin(seed * 4.367 + i * 31.514) * sin(t * PI) * unit * 24.0
		vertices.append(start.lerp(finish, t) + normal * jitter)
	vertices.append(finish)
	c.draw_polyline(vertices, Color(tint, tension * 0.30), 14.0 * unit, true)
	c.draw_polyline(vertices, Color(tint, tension * 0.79), 5.6 * unit, true)
	c.draw_polyline(vertices, Color(1, 1, 1, tension * 0.79), 2.3 * unit, true)

func sparkle(c: Node2D, at: Vector2, radius: float, tint: Color, light: float) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.from_angle(PI * i / 4.0) * radius * (1.0 if i % 2 == 0 else 0.21))
	c.draw_colored_polygon(points, Color(tint.lerp(Color.WHITE, 0.54), light))

func pressure(c: Node2D, area: Rect2, unit: float, clock: float, drive: float, progress: float) -> void:
	var at := area.position + area.size * Vector2(0.652, 0.264)
	var active := clampf(0.13 + drive * 0.87 - smoothstep(0.68, 0.99, progress) * 0.15, 0, 1)
	c.draw_circle(at, 34.0 * unit, Color("e9ac52"), true, -1.0, true)
	var gauge: Array[Color] = [Color("3aaf9b"), Color("e1bf57"), Color("dc6941")]
	for i in 3:
		c.draw_arc(at, 25.0 * unit, -2.84 + float(i) * 0.85, -2.03 + float(i) * 0.85, 12, gauge[i], 8.8 * unit, true)
	var angle := lerpf(-2.68, -0.40, active) + sin(clock * 28.0) * drive * 0.10
	var end := at + Vector2.from_angle(angle) * 28.0 * unit
	c.draw_line(at, end, Color("51303e"), 4.7 * unit, true)
	c.draw_circle(at, 5.2 * unit, Color("895735"), true, -1.0, true)
	c.draw_circle(at - Vector2(1, 1) * unit, 2.3 * unit, Color("ffd995"), true, -1.0, true)
