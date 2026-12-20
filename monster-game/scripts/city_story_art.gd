extends RefCounted

const Course = preload("res://scripts/city_story_course.gd")
const INK := Color("120f20")
const BRASS := Color("be8754")
const METAL := Color("39354d")
const ON := Color("8bf3c1")

static func atmosphere(g) -> void:
	var run = g.runner
	if run.pursuit.active: return
	if not run.story_course.has("city_stage"):
		return
	var tower_route := bool(run.story_course.get("tower_route", false))
	if tower_route and (run.inside_tunnel() or run.completed_tunnels > Course.ARRIVAL_TUNNEL):
		return
	var stage := int(run.story_course.city_stage)
	var tint: Color = Course.STAGES[stage].tint
	var rect: Rect2 = g.scenery.view_rect()
	var canvas: Node2D = g.paint_target
	if stage == 0:
		canvas.draw_rect(rect, Color(0.07, 0.04, 0.14, 0.20))
	elif stage >= 2:
		canvas.draw_rect(rect, Color(tint, 0.08))
	var offset := float(run.world_px)
	var start := floori((rect.position.x + offset) / 540.0)
	var finish := floori((rect.end.x + offset) / 540.0)
	var age := -1.0
	if stage == Course.AVENUE and g.city_tunnel_scene.street_signal_at >= 0.0:
		age = run.elapsed - g.city_tunnel_scene.street_signal_at
	var previous := Vector2.ZERO
	var extra := 1 if stage == Course.AVENUE else 0
	for i in range(start - extra, finish + 1 + extra):
		var x := float(i) * 540.0 - offset + 123.0
		var ground := float(run.ground_y(x)) - 2.0
		var height := 180.0 + float(posmod(i * 7, 3)) * 24.0
		var foot := Vector2(x, ground)
		var top := foot - Vector2(0, height)
		var lens := top + Vector2(28, 3)
		if stage == Course.AVENUE:
			if previous != Vector2.ZERO:
				wire(canvas, previous, top, age, run.pursuit.active)
			previous = top
		var lit := 0.65 + sin(float(g.ui_time) * 3.0 + 2.0 * i) * 0.18
		if stage == 0 and not tower_route and int(run.coins) < int(run.story_course.target):
			lit *= 0.23
		elif stage == 2:
			lit *= 0.69 + 0.10 * run.city_signals.size()
		canvas.draw_line(foot, top, INK, 9.0, true)
		canvas.draw_line(foot - Vector2(2, 8), top - Vector2(2, 0), METAL, 2.0, true)
		canvas.draw_line(top, lens, INK, 7.0, true)
		canvas.draw_colored_polygon(PackedVector2Array([
			lens, foot + Vector2(95, -4), foot + Vector2(-42, -5),
		]), Color(tint, lit * 0.08))
		canvas.draw_circle(lens, 22, Color(tint, lit * 0.11), true, -1.0, true)
		canvas.draw_circle(lens, 6, Color(tint.lightened(0.25), lit), true, -1.0, true)

static func wire(canvas: Node2D, start: Vector2, end: Vector2, age: float, red := false) -> void:
	var line := PackedVector2Array()
	for i in 21:
		var u := i / 20.0
		line.append(start.lerp(end, u) + Vector2(0.0, 129.0 * u * (1.0 - u)))
	canvas.draw_polyline(line, INK, 4.5, true)
	canvas.draw_polyline(line, Color("ce242a") if red else Color("745547"), 2.9 if red else 1.4, true)
	var box := end + Vector2(0, 36)
	canvas.draw_rect(Rect2(box - Vector2(13, 16), Vector2(26, 32)), INK)
	canvas.draw_rect(Rect2(box - Vector2(11, 14), Vector2(22, 28)), BRASS, false, 1.4)
	for j in 3:
		canvas.draw_line(box + Vector2(-7, 1 + j * 3), box + Vector2(7, 1 + j * 3), METAL, 1.6)
	var power := 0.0
	if age >= 0.0 and age <= 2.24:
		for start_time in [0.0, 0.36, 0.72, 1.0, 1.50]:
			var t: float = (age - start_time) / 0.69
			if t < 0.0 or t > 1.0:
				continue
			var pulse := start.lerp(end, t) + Vector2(0.0, 129.0 * t * (1.0 - t))
			canvas.draw_circle(pulse, 10.0, Color("ffbd80", 0.29), true, -1.0, true)
			canvas.draw_circle(pulse, 3.5, Color("fff5bd"), true, -1.0, true)
			power = maxf(power, t)
	var lamp := box - Vector2(0, 7)
	canvas.draw_circle(lamp, 3.4, Color("962b29").lerp(Color("ffde85"), power), true, -1.0, true)
	if power > 0.0:
		canvas.draw_circle(lamp, 18.0, Color("ff7c44", power * 0.32), true, -1.0, true)

static func paint_signal(canvas: Node2D, point: Vector2, time: float, color: Color, scale: float) -> void:
	var bob := sin(time * 3.8) * 3.5 * scale
	var at := point + Vector2(0, bob)
	var pulse := 0.68 + 0.32 * sin(time * 6.0)
	for i in 3:
		canvas.draw_circle(at, (36.0 + 9.0 * i) * scale,
			Color(color, (0.10 - 0.026 * i) * pulse), true, -1.0, true)
	for arc in 2:
		var angle := time * (1.1 + 0.28 * arc) + PI * arc
		canvas.draw_arc(at, (33.0 + 6.0 * arc) * scale, angle, angle + 1.32, 22,
			Color(color, (0.40 - 0.13 * arc) * pulse), 2.0 * scale, true)
	var body := PackedVector2Array([
		at + Vector2(-23, -8) * scale, at + Vector2(-13, -17) * scale,
		at + Vector2(13, -17) * scale, at + Vector2(23, -8) * scale,
		at + Vector2(23, 10) * scale, at + Vector2(15, 16) * scale,
		at + Vector2(-16, 16) * scale, at + Vector2(-23, 10) * scale,
	])
	canvas.draw_colored_polygon(body, INK)
	body.append(body[0])
	canvas.draw_polyline(body, BRASS, 3.1 * scale, true)
	canvas.draw_set_transform(at, 0.0, Vector2(1.0, 0.37))
	canvas.draw_circle(Vector2.ZERO, 18.5 * scale, METAL, true, -1.0, true)
	canvas.draw_circle(Vector2.ZERO, (14.0 + pulse * 3.0) * scale, Color(color, 0.78),
		true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_line(at + Vector2(2, -16) * scale, at + Vector2(-7, -34) * scale,
		Color("d3a67d"), 3.0 * scale, true)
	canvas.draw_circle(at + Vector2(-7, -34) * scale, 4.2 * scale, color.lightened(0.28), true, -1.0, true)

static func entity(g, item: Dictionary) -> void:
	var canvas: Node2D = g.paint_target
	var at := Vector2(item.x, item.y)
	var time := float(g.ui_time)
	var index := int(g.runner.story_course.city_stage)
	var color: Color = Course.STAGES[index].tint
	if item.kind == Course.RELAY:
		if index==Course.FINAL:
			g.torre.arte.fusivel(g,at,false)
			return
		paint_signal(canvas, at, time, color, 1.0)
		g.home_menu.label(g, "FUSÍVEL" if index == Course.FINAL else "ANTENA",
			at + Vector2(0, -49), 16, color)
	else:
		var mark := at - Vector2(0, 137)
		canvas.draw_line(at, mark, INK, 8, true)
		canvas.draw_line(at - Vector2(2, 5), mark, BRASS.darkened(0.38), 2, true)
		var r := Rect2(mark - Vector2(104, 25), Vector2(208, 38))
		g.home_menu.slab(g, r, INK, color.darkened(0.34), 8, 2)
		g.home_menu.label(g, str(item.message), r.get_center() + Vector2(0, 6), 19, color, true, 187)

static func cargo(g, item: Dictionary) -> void:
	var at := Vector2(float(item.x) - float(item.width) * 0.27, float(item.y) - float(item.height) * 0.63)
	if g.torre.ligada:
		g.torre.arte.fusivel(g,at,true)
	else:paint_signal(g.paint_target, at, float(g.ui_time), ON, 0.62)

static func paint_exit(g, chapter: Dictionary, x: float, done: bool) -> void:
	var canvas: Node2D = g.paint_target
	var foot := Vector2(x, g.runner.ground_y(x))
	var color: Color = chapter.tint if done else Color("ff9377")
	var stage := int(g.story.city_attempt)
	if stage == Course.FINAL:
		g.torre.arte.painel_rua(g,foot,done)
	else:
		for pole in [-1.0, 1.0]:
			var offset := Vector2(float(pole) * 84, 0)
			canvas.draw_line(foot + offset, foot + offset - Vector2(0, 125), INK, 9, true)
			canvas.draw_line(foot + offset - Vector2(1, 6), foot + offset - Vector2(1, 126),
				BRASS.darkened(0.28), 2, true)
		var sign := Rect2(foot - Vector2(98, 129), Vector2(196, 49))
		g.home_menu.slab(g, sign, INK, BRASS, 10, 3)
		g.home_menu.label(g, str(chapter.exit), sign.get_center() + Vector2(0, 7), 23, color)
		canvas.draw_circle(sign.get_center() + Vector2(0, -34), 7.0, color, true, -1.0, true)

static func gate(g, foot: Vector2, charged: bool, color: Color) -> void:
	var canvas: Node2D = g.paint_target
	var at := foot - Vector2(0, 240)
	var time := float(g.ui_time)
	var distance := maxf(0.0, foot.x - HordeRun.ANCHOR)
	var open := (1.0 - smoothstep(50.0, 535.0, distance)) if charged else 0.0
	var width := 288.0
	canvas.draw_rect(Rect2(at - Vector2(width * 0.5, 0), Vector2(width, 240)), Color("19132972"))
	for side in [-1.0, 1.0]:
		var x := foot.x + float(side) * width * 0.5
		var pier := Rect2(Vector2(x - 19, foot.y - 226), Vector2(38, 226))
		g.home_menu.slab(g, pier, METAL, BRASS, 8, 3)
		for row in 4:
			var notch := Vector2(x, foot.y - 29.0 - float(row) * 48.0)
			canvas.draw_line(notch - Vector2(14, 0), notch + Vector2(14, 0), INK, 3, true)
		canvas.draw_circle(Vector2(x, at.y + 21), 26.0,
			Color(color, 0.11 + sin(time * 7.0) * 0.03), true, -1.0, true)
		canvas.draw_circle(Vector2(x, at.y + 21), 7.0, color, true, -1.0, true)
	var door := Rect2(Vector2(at.x - 122.0, at.y + 51.0), Vector2(244.0, 189.0 * (1.0 - open)))
	if door.size.y >= 2.0:
		canvas.draw_rect(door, Color("211d31"))
		canvas.draw_rect(door, Color("a87951"), false, 3.0)
		for i in 10:
			var dx := 12.0 + float(i) * 24.0
			var gap := Vector2(door.position.x + dx, door.position.y + 3.0)
			canvas.draw_line(gap, gap + Vector2(0, door.size.y - 6.0), Color("51455d"), 4.0, true)
		canvas.draw_line(Vector2(door.position.x, door.end.y - 7.0), door.end - Vector2(0, 7.0),
			Color(color, 0.76), 4.0, true)
	var sign := Rect2(at - Vector2(134, 27), Vector2(268, 65))
	g.home_menu.slab(g, sign, INK, BRASS, 13, 4)
	g.home_menu.label(g, str(g.runner.story_course.exit), sign.get_center() + Vector2(0, 9), 25, color, true, 244)
	for i in 2:
		var lamp := sign.get_center() + Vector2(-13.0 + 26.0 * i, 46.0)
		canvas.draw_circle(lamp, 6.0, ON if g.runner.city_signals.has(i) else Color("754555"),
			true, -1.0, true)
