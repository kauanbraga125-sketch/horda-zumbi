extends Node2D

const Power = preload("tita_de_papel.gd")
const Paper := Color("ffedcd")
const Mint := Color("80fae1")
const Cyan := Color("27dada")
const Edge := Color("18111f")

const TORSO := Rect2(15, 5, 610, 519)
const ARM_NEAR := Rect2(646, 14, 373, 517)
const ARM_FAR := Rect2(1055, 111, 466, 334)
const LEG_NEAR := Rect2(51, 607, 445, 354)
const LEG_FAR := Rect2(579, 617, 386, 333)
const FRAGMENT := Rect2(1240, 650, 174, 108)
const SHELL_SIZE := Vector2(331, 285)
const SHELL_TL := Vector2(-145, -328)
const OUTLINE := [
	Vector2(-82,-8),Vector2(-94,-46),Vector2(-164,-52),Vector2(-209,-73),
	Vector2(-212,-112),Vector2(-177,-176),Vector2(-156,-245),Vector2(-165,-266),
	Vector2(-105,-298),Vector2(-49,-319),Vector2(41,-314),Vector2(86,-325),
	Vector2(130,-316),Vector2(181,-290),Vector2(168,-257),Vector2(181,-221),
	Vector2(159,-191),Vector2(139,-187),Vector2(198,-172),Vector2(239,-148),
	Vector2(228,-119),Vector2(196,-103),Vector2(138,-111),Vector2(110,-82),
	Vector2(111,-39),Vector2(135,-25),Vector2(127,-8),Vector2(35,-6),
	Vector2(24,-35),Vector2(-27,-70),Vector2(-46,-44),Vector2(-18,-23),
	Vector2(-27,-8),Vector2(-82,-8),
]
const BELLY_SKETCH := [
	Vector2(-104,-123),Vector2(-82,-156),Vector2(-31,-174),Vector2(33,-175),
	Vector2(91,-157),Vector2(119,-131),Vector2(105,-99),Vector2(65,-79),
	Vector2(9,-73),Vector2(-49,-77),Vector2(-88,-93),Vector2(-104,-123),
]
const FRACTURE := [
	Vector2(135,-139), Vector2(103,-146), Vector2(78,-134), Vector2(54,-154),
	Vector2(18,-149), Vector2(3,-174), Vector2(-19,-180),
]

var game
var run: HordeRun
var p: Power
var sheet: ImageTexture
var sketch := Curve2D.new()
var scraps: Array[Dictionary] = []
var flares: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var previous_stride := -1

func setup(host, atlas: String) -> bool:
	game = host
	run = host.runner
	p = run.papel
	var pixels := Image.load_from_file(atlas)
	if pixels == null or pixels.get_size() != Vector2i(1536, 1024):
		return false
	sheet = ImageTexture.create_from_image(pixels)
	texture_filter = TEXTURE_FILTER_LINEAR
	for position in OUTLINE:
		sketch.add_point(position)
	sketch.bake_interval = 2.5
	rng.seed = 2617
	return true

func reset() -> void:
	p = run.papel
	scraps.clear()
	flares.clear()
	previous_stride = -1

func advance(dt: float) -> void:
	for i in range(scraps.size() - 1, -1, -1):
		var s := scraps[i]
		s.age += dt
		s.point += Vector2(s.vx, s.vy) * dt
		s.vy += 270.0 * dt
		s.angle += s.spin * dt
		if s.age >= s.life:
			scraps.remove_at(i)
	for i in range(flares.size() - 1, -1, -1):
		flares[i].age += dt
		if flares[i].age >= flares[i].life:
			flares.remove_at(i)
	if p.phase == Power.Phase.RUN and p.grounded:
		var stride := floori(p.clock * 3.5)
		if stride != previous_stride:
			previous_stride = stride
			var foot: Vector2 = p.foot() + Vector2(-52.0 if stride % 2 == 0 else 39.0, 1.0)
			game.effects.dust(foot, 3, .69)
			emit_tiles(foot, 4, 0.0, 95.0, .35)
	queue_redraw()

func at(raw: Vector2) -> Vector2:
	return raw - Vector2(run.world_px, 0)

func pen_foot() -> Vector2:
	var lead := run.leader_index()
	return Vector2(Power.BODY_X - 28.0, run.ground_y(Power.BODY_X)) if lead < 0 \
		else Vector2(Power.BODY_X - 28.0, float(run.members[lead].y))

func sketch_point() -> Vector2:
	return pen_foot() + sketch.sample_baked(sketch.get_baked_length() * smoothstep(.06, .87, p.age))

func scatter(point: Vector2, kind: String) -> void:
	match kind:
		"form":
			emit_tiles(point - Vector2(0, 132), 26, 30, 235, .68)
			halo("form", point - Vector2(10, 102), .47)
		"zap":
			emit_tiles(point, 10, 34, 145, .42, Cyan)
		"burn":
			emit_tiles(point, 24, 56, 252, .65, Mint)
			halo("burn", point, .67)
		"rip":
			emit_tiles(point, 18, 70, 220, .79)
			halo("rip", point, .67)
		"jump":
			emit_tiles(point, 11, 0, 164, .50)
		"land":
			emit_tiles(point, 14, 12, 200, .53)
		"end":
			emit_tiles(point - Vector2(0, 137), 44, 100, 280, .96)
			halo("form", point - Vector2(0, 111), .53)
		"fall":
			emit_tiles(point - Vector2(0, 92), 36, 70, 235, .85)
			halo("fall", point, .69)

func halo(kind: String, point: Vector2, life: float) -> void:
	flares.append({"kind": kind, "point": point + Vector2(run.world_px, 0), "age": 0.0, "life": life})

func emit_tiles(point: Vector2, count: int, w: float, speed: float, life: float, color := Paper) -> void:
	for i in count:
		var v := Vector2.RIGHT.rotated(rng.randf_range(-2.9, -.17)) * rng.randf_range(speed * .25, speed)
		var angle := rng.randf_range(-PI, PI)
		var scale_ := rng.randf_range(.22, 1.0)
		scraps.append({"point": point + Vector2(run.world_px + rng.randf_range(-w, w),
			rng.randf_range(-w * .63, w * .49)), "vx": v.x, "vy": v.y, "angle": angle,
			"spin": rng.randf_range(-11.0, 11.0), "age": 0.0, "life": life * rng.randf_range(.59, 1.22),
			"size": lerpf(4.0, 26.0, pow(scale_, 1.75)), "tone": color, "type": i % 4})

func _draw() -> void:
	if sheet == null or p == null or game.screen not in ["run", "pause"]:
		return
	paint_flares()
	match p.phase:
		Power.Phase.DRAW:
			paint_sketch()
		Power.Phase.RUN, Power.Phase.FALL:
			paint_body()
		Power.Phase.SHRED:
			var old := p.exit_point
			var progress := p.age / Power.EXIT_SECONDS
			paint_figure(old, maxf(0.0, 1.0 - p.age / .31), 0.0,
				Vector2.ONE.lerp(Vector2(1.25, .69), progress), false)
			paint_horde(Transform2D(0.0, old), 1.0)
	paint_scraps()

func paint_sketch() -> void:
	var base := pen_foot()
	var t := p.age
	var fill := smoothstep(.62, .92, t)
	if fill > 0:
		paint_figure(base, .66 * fill, -.025 + .029 * fill, Vector2(.92, .96).lerp(Vector2.ONE, fill), false)
	var length := sketch.get_baked_length() * smoothstep(.06, .87, t)
	var line := PackedVector2Array()
	for i in range(ceili(length / 9.0) + 1):
		var d := minf(length, float(i) * 9.0)
		line.append(base + sketch.sample_baked(d) + Vector2(sin(d * .14) * 2.1, cos(d * .22) * 1.6))
	if line.size() > 1:
		ink(line, (1.0 - .63 * fill) * smoothstep(0, .22, t))
	if t > .51:
		var belly := PackedVector2Array()
		for j in range(mini(BELLY_SKETCH.size(), ceili((t - .51) * 29.0))):
			belly.append(base + BELLY_SKETCH[j])
		if belly.size() > 1:
			ink(belly, (1 - .7 * fill) * .83)
		var eye := base + Power.EYE_OFFSET
		var traced := smoothstep(.56, .75, t)
		draw_arc(eye, 19, -PI * .7, lerpf(-PI * .7, TAU - PI * .7, traced), 28, Color(Mint, .58), 2.1, true)
	var tip := sketch_point()
	draw_circle(tip, 14 + 5 * sin(t * 33), Color(Mint, .13), true, -1, true)
	draw_circle(tip, 4.5, Color(Paper, .92), true, -1, true)
	for i in 7:
		var k := t * 13.0 + i
		var offset := Vector2.RIGHT.rotated(i * 2.39996 + t * 6.0) * (11.0 + fposmod(k, 1.0) * 24.0)
		draw_line(tip + offset * .81, tip + offset, Color(Mint, .8 - fposmod(k, 1.0) * .6), 1.5, true)

func ink(points: PackedVector2Array, opacity: float) -> void:
	draw_polyline(points, Color(Edge, opacity * .87), 8.5, true)
	draw_polyline(points, Color(Paper, opacity * .91), 2.6, true)
	var line := PackedVector2Array()
	for i in points.size():
		line.append(points[i] + Vector2(2.9 + sin(i * .99) * .83, -2.4))
	draw_polyline(line, Color(Mint, opacity * .53), 1.4, true)

func paint_body() -> void:
	var foot := p.foot()
	var tilt := torso_tilt()
	var start := smoothstep(0.0, .29, p.age) if p.phase == Power.Phase.RUN else 1.0
	var shape := Vector2(1.0 + sin(p.age * 29.0) * .05 * (1.0 - start), .92 + .08 * start)
	if p.phase == Power.Phase.RUN:
		var ground := run.ground_y(Power.BODY_X)
		var gap := not run.has_floor(Power.BODY_X)
		if not gap:
			var weight := clampf(1.0 - (ground - foot.y) / 400.0, .38, 1.0)
			oval(Vector2(foot.x, ground + 2), Vector2(116, 8) * weight, Color(Edge, .48 * weight))
		paint_figure(foot, 1.0, tilt, shape, true)
		paint_laser()
	else:
		var ease := smoothstep(0, .54, p.age)
		var fold := smoothstep(.03, .31, p.age)
		foot.x = lerpf(Power.BODY_X - 28, Power.BODY_X + 30 - (run.world_px - p.death_world) * .49, fold)
		paint_figure(foot + Vector2(0, 131 * fold), 1.0 - smoothstep(.22, .49, p.age), tilt + .43 * fold,
			Vector2(1.0 - .55 * fold, 1.0 - .19 * ease), true)

func torso_tilt() -> float:
	var tilt := sin(p.clock * TAU * 1.75 - .8) * .031
	var recoil := 1.0 - smoothstep(0.0, .22, maxf(0.0, p.beam_age)) if p.beam_age >= 0 else 0.0
	return tilt - .062 * recoil - .071 * (1.0 - smoothstep(0, .27, p.rip_age)) \
		+ clampf(float(p.body.vy) / 4400.0, -.13, .14) * float(not p.grounded)

func paint_figure(foot: Vector2, opacity: float, tilt: float, shape: Vector2, with_horde: bool) -> void:
	if opacity <= .001:
		return
	var stride := p.clock * TAU * 1.75
	var walking := p.grounded and p.phase != Power.Phase.FALL
	var push := -float(p.body.vy) / 610.0 if not walking else 0.0
	var bump := 1.0 - smoothstep(0, .22, p.rip_age)
	var hint := p.charge() * .20
	var figure := Transform2D(tilt, shape, 0, foot)
	var base := figure * Vector2(0, sin(stride * 2.0) * 3.8 if walking else -5.0)
	figure.origin = base
	var bright := Color(1.0, 1.0 - .19 * bump, 1.0 - .25 * bump, opacity)
	limb(ARM_FAR, figure, Vector2(91, -249), Vector2(175, 129), Vector2(.14, .15),
		.11 + sin(stride + .7) * (.22 if walking else .12) - .28 * hint - .19 * push, bright.darkened(.19))
	leg(LEG_FAR, figure, stride + PI, walking, false, push, Color(.68, .60, .62, opacity))
	leg(LEG_NEAR, figure, stride, walking, true, push, bright)
	paint_aperture(figure, opacity)
	draw_set_transform(base, tilt, shape)
	draw_texture_rect_region(sheet, Rect2(SHELL_TL, SHELL_SIZE), TORSO, bright)
	draw_set_transform(Vector2.ZERO)
	if with_horde:
		paint_horde(figure, opacity)
	limb(ARM_NEAR, figure, Vector2(-95, -250), Vector2(163, 224), Vector2(.76, .11),
		- .22 + sin(stride + .50) * (.22 if walking else .14) + clampf(push * .34, -.28, .28) + .31 * bump, bright)
	if with_horde and p.rip_age < .85:
		paint_rip(figure)

func limb(region: Rect2, body: Transform2D, pivot: Vector2, size: Vector2, socket: Vector2, angle: float, tint: Color) -> void:
	draw_set_transform(body * pivot, body.get_rotation() + angle, body.get_scale())
	draw_texture_rect_region(sheet, Rect2(-socket * size, size), region, tint)
	draw_set_transform(Vector2.ZERO)

func leg(region: Rect2, body: Transform2D, gait: float, walking: bool, near: bool, rise: float, color: Color) -> void:
	var swing := sin(gait)
	var lift := maxf(0, cos(gait))
	var foot := Vector2(-41 if near else 43, 0.0)
	var size := Vector2(137, 127) if near else Vector2(123, 120)
	var sole := Vector2(.52, .99) if near else Vector2(.49, .98)
	var steep := .0
	if walking:
		foot += Vector2(swing * 35.0, -pow(lift, 1.65) * 37.0)
		steep = swing * .17
	else:
		foot += Vector2(18.0 if near else -24.0, -20.0 - (24.0 if near else 8.0) * maxf(0, rise))
		steep = -.22 if near else .31
	var anchor := body * foot
	draw_set_transform(anchor, body.get_rotation() + steep, body.get_scale())
	draw_texture_rect_region(sheet, Rect2(-sole * size, size), region, color)
	draw_set_transform(Vector2.ZERO)

func paint_aperture(body: Transform2D, opacity: float) -> void:
	var hole := body * Vector2(3, -127)
	oval(hole, body.get_scale() * Vector2(120, 67), Color(.077, .052, .111, opacity * .94), body.get_rotation())
	oval(hole + Vector2(4, 18), body.get_scale() * Vector2(115, 41), Color(.176, .114, .207, opacity * .94), body.get_rotation())
	oval(hole + Vector2(1, 42), body.get_scale() * Vector2(100, 18), Color(.30, .23, .27, opacity * .58), body.get_rotation())
	for row in 4:
		var y := -155.0 + row * 23.0
		var width := 87.0 + sin(row * .9) * 17
		draw_line(body * Vector2(-width, y), body * Vector2(width, y - row * .8),
			Color(Paper, opacity * (.039 + row * .013)), 1.1, true)

func paint_horde(body: Transform2D, opacity: float) -> void:
	var leaving := p.phase == Power.Phase.SHRED
	var boarding := p.phase == Power.Phase.RUN and p.age < .49
	var members := run.members if leaving else p.faces
	var count := members.size()
	if count == 0:
		return
	var columns := mini(6, count)
	var rows := ceili(float(count) / columns)
	var visible_rows := mini(rows, 3)
	for display_row in range(visible_rows - 1, -1, -1):
		var row_count := mini(columns, count - display_row * columns)
		var h := 75.0 if count <= 4 else (58.0 if count <= 12 else 43.0)
		var spacing := 49.0 if row_count <= 4 else 34.0
		for col in row_count:
			var m := members[display_row * columns + row_count - 1 - col]
			var x := (col - (row_count - 1) * .5) * spacing + 8 - 4 * display_row
			var y := -77.0 - display_row * (26.0 if count <= 12 else 21.0) - absf(x) * .063
			var tint := Color(.92, .93, .84, opacity) if display_row == 0 else Color(.67, .64, .69, opacity)
			var feet := body * Vector2(x, y)
			var height := h * body.get_scale().y
			var gait := "run"
			if boarding:
				var entry: Vector2 = p.entry_feet.get(int(m.id), Vector2(m.x, m.y))
				var wait := float(row_count - 1 - col) * .031
				var draw_in := smoothstep(wait, .38 + wait, p.age)
				feet = entry.lerp(feet, draw_in)
				feet.y -= sin(draw_in * PI) * (18.0 + col * 3.2)
				height = lerpf(112.0, height, draw_in)
			elif leaving:
				var leave := smoothstep(.02, .45 - col * .018, p.age)
				feet = feet.lerp(Vector2(m.x, m.y), leave)
				height = lerpf(height, 112.0, leave)
				tint = tint.lerp(Color.WHITE, leave)
			elif p.phase == Power.Phase.FALL:
				gait = "fall"
			var kind := int(m.kind)
			var costume: Array = run.cosmetics_for(m, kind)
			game.actor.paint(self, kind, feet, height, float(m.run_phase) + col * .10, gait,
				run.elapsed, 0.0, tint, false, 1.0, true, -1.0, 0.0, costume)
	if leaving:
		return
	var lower := PackedVector2Array()
	for i in 16:
		var a := lerpf(.18, PI - .21, float(i) / 15.0)
		lower.append(body * (Vector2(1, -127) + Vector2(cos(a) * 113.0, sin(a) * 60.0)))
	draw_polyline(lower, Color(Edge, opacity * .81), 6.8, true)
	draw_polyline(lower, Color(Paper, opacity * .48), 1.7, true)
	if count > columns * visible_rows:
		label(str(count), body * Vector2(93, -163), Color(Paper, opacity), 22)

func paint_rip(body: Transform2D) -> void:
	var flash := 1.0 - smoothstep(.18, .85, p.rip_age)
	var split := PackedVector2Array()
	for i in FRACTURE.size():
		var v: Vector2 = FRACTURE[i]
		split.append(body * (v + Vector2(0, sin(i * 1.93 - p.rip_age * 27) * (3.0 + flash * 3))))
	ink(split, flash * .91)
	draw_line(split[2], body * Vector2(68, -111), Color(Edge, .85 * flash), 2.7, true)
	draw_line(split[5], body * Vector2(2, -193), Color(Paper, .68 * flash), 2.2, true)

func paint_laser() -> void:
	var eye := p.eye()
	var charge := p.charge()
	if charge > 0:
		var tip := eye.direction_to(p.aim_point)
		for i in 9:
			var theta := float(i) * TAU / 9.0 - p.clock * 10.0
			var ray := Vector2.RIGHT.rotated(theta)
			var outer := (24.0 + 25.0 * (1 - charge)) * (1.0 + .08 * sin(p.clock * 26 + i))
			draw_line(eye + ray * outer, eye + ray * (outer * .67), Color(Mint, charge * .67), 1.9, true)
		draw_arc(eye, 18 + 8 * charge, -.54 + p.clock * 7, 3.42 + p.clock * 7, 28,
			Color(Mint, charge * .79), 2.3, true)
		draw_circle(eye, (8.0 + charge * 7), Color(Mint, charge * .44), true, -1, true)
		draw_circle(eye + tip * 2.0, 5.3 + charge * 3.0, Color(Paper, charge * .72), true, -1, true)
	if p.beam_age < 0.0:
		return
	var end := p.beam_endpoint()
	if end.distance_squared_to(eye) < 4:
		return
	var t := p.beam_age / Power.BEAM_SECONDS
	var fade := 1.0 - smoothstep(.51, 1.0, t)
	var normal := p.eye().direction_to(end).orthogonal()
	var spine := PackedVector2Array()
	for i in 14:
		var blend := i / 13.0
		var drift := sin(blend * 27.0 - t * 9.0) * sin(blend * PI) * 7.0 * fade
		spine.append(eye.lerp(end, blend) + normal * drift)
	draw_polyline(spine, Color("66f5e2").darkened(.20) * Color(1, 1, 1, fade * .18), 58.0 * fade + 1.0, true)
	draw_polyline(spine, Color(Cyan, .32 * fade), 35.0 * fade + 1.0, true)
	draw_polyline(spine, Color(Mint, .86 * fade), 14.0 * fade + 1.0, true)
	draw_polyline(spine, Color("fff5dc") * Color(1, 1, 1, .98 * fade), 4.0 * fade + .55, true)
	for j in [-1.0, 1.0]:
		var fringe := PackedVector2Array()
		for i in spine.size():
			var x := float(i) / (spine.size() - 1)
			fringe.append(spine[i] + normal * j * (11.0 + cos(x * 31 - t * 28) * 8.0) * sin(PI * x) * fade)
		draw_polyline(fringe, Color(Mint, .64 * fade), 1.5 + 1.1 * fade, true)
	draw_circle(eye, 36 * fade + 1, Color(Mint, .26 * fade), true, -1, true)
	draw_circle(eye, 12 * fade + 1, Color(Paper, .98 * fade), true, -1, true)

func paint_flares() -> void:
	for f in flares:
		var t := float(f.age) / float(f.life)
		var fade := 1.0 - t
		var point := at(f.point)
		var radius := 9.0 + smoothstep(0, .92, t) * (120.0 if f.kind == "form" else 72.0)
		var tint := Mint if f.kind == "burn" else Paper
		if f.kind == "form":
			oval(point, Vector2(radius, radius * .72), Color(Mint, .15 * fade))
		if f.kind == "rip":
			label("−1", point + Vector2(8.0, -55.0 - 52.0 * t), Color("ffba97", fade), 37)
		elif f.kind in ["burn", "form"]:
			draw_arc(point, radius, t * 1.3, TAU - .14 + t, 32, Color(tint, fade * .66), 2.0 + fade, true)
			for i in 9:
				var direction := Vector2.RIGHT.rotated(i * TAU / 9.0 + .17)
				draw_line(point + direction * (radius * .56), point + direction * (radius * .95),
					Color(tint, .78 * fade), 2.0, true)

func paint_scraps() -> void:
	for s in scraps:
		var point := at(s.point)
		var life := 1.0 - float(s.age) / float(s.life)
		var size := float(s.size)
		var tint: Color = s.tone
		tint.a = smoothstep(0, .44, life) * .92
		if s.type == 0 and size > 9.5:
			draw_set_transform(point, s.angle, Vector2.ONE)
			draw_texture_rect_region(sheet, Rect2(Vector2(-size, -size * .52), Vector2(2 * size, 1.04 * size)),
				FRAGMENT, tint)
			draw_set_transform(Vector2.ZERO)
		else:
			var points := PackedVector2Array([Vector2(-.66, -.27), Vector2(.48, -.44), Vector2(1, -.04),
				Vector2(.36, .34), Vector2(-.40, .49), Vector2(-.18, .03)])
			for i in points.size():
				points[i] = point + (points[i] * Vector2(size, size * (.68 + .22 * sin(s.angle)))).rotated(s.angle)
			draw_colored_polygon(points, tint)
			draw_line(points[0], points[1], Color(Edge, .63 * life), 1.0, true)

func oval(point: Vector2, radius: Vector2, tint: Color, turn := 0.0) -> void:
	draw_set_transform(point, turn, radius)
	draw_circle(Vector2.ZERO, 1.0, tint)
	draw_set_transform(Vector2.ZERO)

func label(value: String, point: Vector2, color: Color, size: int) -> void:
	var font: Font = game.art.title_font
	var origin := point - Vector2(font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * .5, 0)
	draw_string_outline(font, origin, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(Edge, color.a))
	draw_string(font, origin, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
