extends RefCounted

const Rules = preload("res://scripts/gravewing.gd")
const ATLAS := "res://assets/art/gravewing/parts.webp"
const GOLD := Color("ffd668")
const MINT := Color("9ffeaa")
const INK := Color("20202a")
const ORANGE := Color("ff7d31")
const VIOLET := Color("c18bff")
const COSTUME_ATLAS := "res://assets/art/gravewing/costume.webp"
const ANIMATION_ATLAS := "res://assets/art/gravewing/animacao.webp"
const FESTIVAL_ATLAS := "res://assets/art/gravewing/festival.webp"
const WIND := Color("b5f0df")
const HEM_PIVOT := Vector2(0.52, 0.97)
const CLOTH_COLUMNS := [0.0, 0.33, 0.66, 1.0]
const CLOTH_ROWS := [0.0, 0.49, 1.0]
const HEAD_COLUMNS := [0.0, 0.59, 0.83, 1.0]
const HEAD_ROWS := [0.0, 0.33, 0.57, 1.0]
enum { HEAD, BAFO, CLOTH_A, CLOTH_B, NECK, ASCENT, SQUINT, DIVE, TAIL, CHARGE, GRIN, GUST }
const PARTS := [Rect2(123, 0, 716, 446), Rect2(955, 0, 714, 445),
	Rect2(130, 448, 672, 437), Rect2(969, 450, 670, 437),
	Rect2(28, 467, 789, 365), Rect2(116, 3, 681, 433),
	Rect2(965, 3, 696, 434), Rect2(116, 449, 684, 432),
	Rect2(43, 455, 930, 420), Rect2(124, 0, 715, 445),
	Rect2(951, 0, 714, 446), Rect2(1025, 490, 700, 326)]

var texture: ImageTexture
var costume: ImageTexture
var animation: ImageTexture
var festival: ImageTexture
var halo := GradientTexture2D.new()
var fire := preload("res://scripts/gravewing_fire_view.gd").new(halo)
var wakes: Array[Dictionary] = []

func _init() -> void:
	var pixels := Image.new()
	if pixels.load_webp_from_buffer(FileAccess.get_file_as_bytes(ATLAS)) == OK:
		texture = ImageTexture.create_from_image(pixels)
	var cloth := Image.new()
	if cloth.load_webp_from_buffer(FileAccess.get_file_as_bytes(COSTUME_ATLAS)) == OK:
		costume = ImageTexture.create_from_image(cloth)
	var frames := Image.new()
	if frames.load_webp_from_buffer(FileAccess.get_file_as_bytes(ANIMATION_ATLAS)) == OK:
		animation = ImageTexture.create_from_image(frames)
	var details := Image.new()
	if details.load_webp_from_buffer(FileAccess.get_file_as_bytes(FESTIVAL_ATLAS)) == OK:
		festival = ImageTexture.create_from_image(details)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0, 0.43, 1])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	halo.width = 96
	halo.height = 96
	halo.gradient = gradient
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1, 0.5)

func mix(run) -> float:
	if run.gravewing.transforming(run):
		return smoothstep(0.27, 0.77, run.transform_progress())
	if run.gravewing.active():
		return 1.0
	return 1.0 - smoothstep(0.0, 0.27, float(run.elapsed) - float(run.gravewing.ended_at))

func atlas_for(index: int) -> ImageTexture:
	if index <= CLOTH_B: return texture
	if index == NECK: return costume
	return animation if index <= DIVE else festival

func part(canvas: Node2D, index: int, at: Vector2, size: Vector2, pivot: Vector2, angle: float, color: Color) -> void:
	var atlas := atlas_for(index)
	if atlas == null: return
	canvas.draw_set_transform(at, angle)
	canvas.draw_texture_rect_region(atlas, Rect2(-pivot * size, size), PARTS[index], color)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func glow(canvas: Node2D, at: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_texture_rect(halo, Rect2(at - size * 0.5, size), false, color)

func icon(g, point: Vector2, height: float, alpha := 1.0) -> void:
	var canvas: Node2D = g.paint_target
	glow(canvas, point, Vector2.ONE * height * 1.38, Color(MINT, alpha * 0.53))
	part(canvas, HEAD, point, Vector2(1.27, 0.96) * height, Vector2(0.50, 0.54),
		sin(float(g.ui_time) * 4.4) * 0.06, Color(Color.WHITE, alpha))

func portrait(g, point: Vector2) -> void:
	part(g.paint_target, HEAD, point, Vector2(49, 41), Vector2(0.5, 0.56), 0.0, Color.WHITE)

func pickup(g, point: Vector2, floor_y: float) -> void:
	var c: Node2D = g.paint_target
	var twist := float(g.ui_time) * 2.6
	glow(c, Vector2(point.x, floor_y - 4), Vector2(112, 21), Color(MINT, 0.56))
	for i in range(4):
		var phase := twist + float(i) * TAU / 4.0
		c.draw_circle(point + Vector2(cos(phase) * 51, sin(phase) * 36), 2.6, GOLD, true, -1, true)
	icon(g, point - Vector2(0, 10), 89)

func market_pose(g, point: Vector2, height: float, level: int) -> void:
	var c: Node2D = g.paint_target
	var phase := float(g.ui_time) * 1.6
	var lead := point + Vector2(height * 0.07, height * 0.42)
	var rear := lead - Vector2(height * 0.34, 0)
	for i in range(2):
		var foot := lead if i == 0 else rear
		g.actor.paint(c, 0, foot, height * 0.68, phase + i * 0.34, "run", float(g.ui_time))
	cloth_flutter(c, TAIL, rear - Vector2(0, height * 0.10), Vector2(0.72, 0.69) * height,
		sin(phase * TAU) * 0.04, Color.WHITE, phase * TAU, 0.44)
	part(c, NECK, lead - Vector2(height * 0.10, height * 0.11), Vector2(0.51, 0.68) * height,
		HEM_PIVOT, sin(phase * TAU) * 0.040, Color.WHITE)
	icon(g, point + Vector2(height * 0.27, -height * 0.18), height * 0.68)
	if level >= 2:
		var flame := point + Vector2(height * 0.65, -height * 0.04)
		glow(c, flame, Vector2(0.31, 0.22) * height, Color(ORANGE, 0.69))
		c.draw_circle(flame, height * 0.030, GOLD, true, -1, true)

func paint_cast(g) -> void:
	var run = g.runner
	var index: int = run.leader_index()
	if index < 0 or not run.gravewing.transforming(run): return
	var c: Node2D = g.paint_target
	var progress: float = run.transform_progress()
	var foot := Vector2(run.members[index].x, run.members[index].y)
	var center := foot + Vector2(8, -114)
	var source: Vector2 = run.gravewing.pickup_world - Vector2(float(run.world_px), 0)
	var charge := sin(progress * PI)
	icon(g, source.lerp(center, smoothstep(0.03, 0.44, progress)), lerpf(80, 143, progress),
		1.0 - smoothstep(0.38, 0.65, progress))
	glow(c, center, Vector2(337, 255), Color(VIOLET, charge * 0.60))
	for i in range(2):
		var radius := 45.0 + progress * 92.0 + i * 16.0
		c.draw_set_transform(foot + Vector2(0, -4), 0, Vector2(1, 0.24))
		c.draw_arc(Vector2.ZERO, radius, progress * TAU * (1.0 - i * 2.0), progress * TAU * (1.0 - i * 2.0) + 4.8,
			24, Color(MINT if i == 0 else GOLD, charge * 0.65), 2.5, true)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
	for member: Dictionary in run.members:
		if member.falling: continue
		var order := float(member.formation_rank)
		var start := Vector2(member.x, member.y - 47.0)
		var strand := PackedVector2Array()
		for j in range(11):
			var t := float(j) / 10.0
			strand.append(start.lerp(center, t) + Vector2(-14, -46) * sin(t * PI) * cos(t * 5.0 - progress * 13.0 + order))
		c.draw_polyline(strand, Color(MINT, charge * 0.53), 2.2, true)
		c.draw_circle(strand[clampi(floori(progress * 16.0 - order * 0.3), 0, 10)], 2.9, Color(GOLD, charge), true, -1, true)

func cloth_quad(c: Node2D, atlas: ImageTexture, region: Rect2, corners: PackedVector2Array, color: Color) -> void:
	var dimensions := atlas.get_size()
	var uv_start := region.position / dimensions
	var uv_end := region.end / dimensions
	var uv := PackedVector2Array([uv_start, Vector2(uv_end.x, uv_start.y), uv_end, Vector2(uv_start.x, uv_end.y)])
	c.draw_polygon(corners, PackedColorArray([color]), uv, atlas)

func paint_mesh(c: Node2D, panel: int, points: PackedVector2Array, columns: Array, rows: Array, color: Color) -> void:
	var atlas := atlas_for(panel)
	if atlas == null: return
	var region: Rect2 = PARTS[panel]
	var width := columns.size()
	for row in range(rows.size() - 1):
		for col in range(width - 1):
			var start := Vector2(columns[col], rows[row])
			var end := Vector2(columns[col + 1], rows[row + 1])
			var strip := Rect2(region.position + region.size * start, region.size * (end - start))
			var index := row * width + col
			cloth_quad(c, atlas, strip, PackedVector2Array([
				points[index], points[index + 1], points[index + width + 1], points[index + width]
			]), color)

func cloth_flutter(c: Node2D, panel: int, at: Vector2, size: Vector2, angle: float, color: Color, clock: float, force: float) -> void:
	var pivot := Rules.TAIL_PIVOT if panel == TAIL else HEM_PIVOT
	var points := PackedVector2Array()
	for v: float in CLOTH_ROWS:
		for u: float in CLOTH_COLUMNS:
			var phase := clock - u * 5.7 - v * 1.5
			var fold := sin(phase)
			var crest := 1.0 - smoothstep(0.0, 0.49, v)
			var hem := smoothstep(0.49, 1.0, v)
			var sway := Vector2(-2.5 + fold * 2.5, fold * 5.0) * crest
			sway += Vector2(-4.2 + sin(phase + 0.8) * 4.1, -4.2 + fold * 5.0) * hem
			if panel == TAIL:
				# The wide seam follows the carrier. The soft taper and flags flutter toward the free end.
				var loose := (1.0 - u) * (1.0 - u)
				sway = sway * 0.57 + Vector2(-4.0 + fold * 2.5, fold * 13.5 + sin(phase * 1.55) * 5.0) * loose
			points.append((Vector2(u, v) - pivot) * size + sway * force)
	c.draw_set_transform(at, angle)
	paint_mesh(c, panel, points, CLOTH_COLUMNS, CLOTH_ROWS, color)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func head_flutter(c: Node2D, panel: int, at: Vector2, size: Vector2, angle: float, color: Color, clock: float, force: float) -> void:
	var points := PackedVector2Array()
	for v: float in HEAD_ROWS:
		for u: float in HEAD_COLUMNS:
			var whisker := smoothstep(0.57, 0.93, u) * (1.0 - smoothstep(0.12, 0.57, v))
			var wave := clock - u * 6.3 - v * 2.4
			var sway := Vector2(cos(wave) * 4.6, sin(wave) * 7.2) * whisker * force
			points.append((Vector2(u, v) - Rules.HEAD_PIVOT) * size + sway)
	c.draw_set_transform(at, angle)
	paint_mesh(c, panel, points, HEAD_COLUMNS, HEAD_ROWS, color)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func wind_curls(c: Node2D, at: Vector2, clock: float, rank: int, force: float, alpha: float) -> void:
	for i in range(2):
		var p := fposmod(clock * (1.06 + i * 0.17) + rank * 0.23 + i * 0.49, 1.0)
		var fade := sin(p * PI) * force * alpha
		var lead := at + Vector2(32.0 - 91.0 * p, 10.0 * i - 5.0 * sin(p * PI))
		var span := 26.0 + 38.0 * p
		var strand := PackedVector2Array()
		for j in range(8):
			var t := float(j) / 7.0
			strand.append(lead + Vector2(-span * t, sin(t * PI) * (6.0 + 7.0 * i) + t * 3.0))
		c.draw_polyline(strand, Color(WIND if i == 0 else Color("ffe5ab"), fade * 0.70), 2.0 if i == 0 else 1.3, true)
		c.draw_circle(lead + Vector2(3, -1), 1.9, Color(GOLD, fade * 0.64), true, -1, true)

func jump_wake(g, point: Vector2, landing: bool) -> void:
	var run = g.runner
	if wakes.size() >= 8:
		wakes.pop_front()
	wakes.append({"time": float(run.elapsed), "point": point + Vector2(float(run.world_px), 0), "landing": landing})
	for i in range(3):
		var spread := (float(i) - 1.0) * 23.0
		var drift := Vector2(spread * 1.85 - 22.0, -35.0 if landing else -95.0 - i * 16.0)
		g.effects.add("fuba_wind", point + Vector2(spread, -6.0 - i * 5.0), drift,
			Color(WIND if i % 2 == 0 else GOLD, 0.76), 31.0 + i * 11.0, 0.27 + i * 0.045)
	g.effects.spark(point + Vector2(0, -5), Color("e7e8a0"), 6 if landing else 9)

func paint_wakes(c: Node2D, elapsed: float, scroll: float, alpha: float) -> void:
	for wake in wakes:
		var landing: bool = wake.landing
		var p := (elapsed - float(wake.time)) / (0.62 if landing else 0.50)
		if p < 0.0 or p >= 1.0: continue
		var point: Vector2 = wake.point - Vector2(scroll, 0.0)
		var fade := (1.0 - smoothstep(0.18, 1.0, p)) * alpha
		var growth := smoothstep(0.0, 1.0, p)
		var at := point + Vector2(22.0 - growth * 29.0, -10.0 - growth * (15.0 if landing else 49.0))
		var size := Vector2(125.0, 43.0) if landing else Vector2(96.0, 50.0)
		part(c, GUST, at, size * lerpf(0.64, 1.28, growth), Vector2(0.5, 0.5),
			0.08 if landing else -0.39, Color(Color.WHITE, fade * (0.94 if landing else 0.78)))
		c.draw_set_transform(point + Vector2(0, -3), 0.0, Vector2(1.0, 0.18))
		c.draw_arc(Vector2.ZERO, (25.0 if landing else 15.0) + growth * 76.0, 0.11, 5.9,
			26, Color(GOLD if landing else WIND, fade * 0.56), 2.6, true)
		c.draw_set_transform_matrix(Transform2D.IDENTITY)

func expression(member: Dictionary, elapsed: float, dive: bool) -> int:
	var landing := elapsed - float(member.landed_at)
	var vertical := float(member.vy)
	if dive: return DIVE
	if float(member.air_pose) > 0.27 or absf(vertical) > 164.0:
		if vertical > 158.0: return DIVE
		if vertical < -126.0 or float(member.air_time) < 0.26: return ASCENT
		return GRIN
	if float(member.landed_at) >= 0.0:
		if landing >= 0.0 and landing < 0.15: return SQUINT
		if landing >= 0.15 and landing < 0.34: return GRIN
	var blink := fposmod(elapsed + float(member.id) * 0.13, 2.07)
	if blink > 1.87 and blink < 1.985: return SQUINT
	return GRIN if sin(elapsed * 2.3 + float(member.id) * 0.33) > 0.77 else HEAD

func paint(g, alpha: float) -> void:
	if alpha <= 0.0: return
	var run = g.runner
	var chain := Rules.costume_carriers(run)
	if chain.is_empty(): return
	var c: Node2D = g.paint_target
	var dragon: Rules = run.gravewing
	var lead_member: Dictionary = run.members[chain[0]]
	var age: float = run.elapsed
	var clock := age * 15.0 + float(run.world_px) * 0.010
	var assembling := dragon.transforming(run)
	var busy := dragon.breath_left > 0.0
	var impact_age := age - dragon.wave_started_at
	var impact := lerpf(0.75, 1.0, smoothstep(0.0, 0.05, impact_age)) * (1.0 - smoothstep(0.05, 0.27, impact_age))
	var last := chain.size() - 1
	var wind := clampf(float(run.speed) / 620.0, 0.33, 0.94)
	paint_wakes(c, age, float(run.world_px), alpha)
	# Each fabric panel keeps its own anchor and silhouette when the carriers separate.
	for i in range(last, -1, -1):
		var member: Dictionary = run.members[chain[i]]
		var fraction := float(i) / maxi(1, last)
		var at := Rules.costume_hem(member)
		var arrival := 1.0 - smoothstep(0.0, 0.30, age - float(member.get("gravewing_joined", -INF)))
		var light := pow(maxf(0.0, sin(clock - i * 0.80)), 5.0) * 0.15
		if dragon.breath_left > 0.0:
			var flame_move := (Rules.BREATH_TIME - dragon.breath_left) * 4.5
			light += maxf(0.0, 1.0 - absf(flame_move - (1.0 - fraction)) * 3.2) * 0.56
		light += impact * (1.0 - fraction) * 0.35
		var panel_alpha := alpha
		var progress := 1.0
		if assembling:
			progress = run.transform_progress()
			panel_alpha *= smoothstep(0.22 + fraction * 0.20, 0.68 + fraction * 0.17, progress)
		var color := Color.WHITE.lerp(Color("a5b5ac"), fraction * 0.37).lerp(GOLD, light).lerp(MINT, arrival * 0.33)
		var air := float(member.air_pose)
		var fold_clock := clock - float(member.id) * 0.72 - i * 1.13
		var launch := 0.0
		var landing := age - float(member.landed_at)
		if float(member.last_jump_at) >= 0.0 and float(member.vy) < 0.0:
			launch = 1.0 - smoothstep(0.0, 0.38, age - float(member.last_jump_at))
		var settle := sin(landing * 17.0) * (1.0 - smoothstep(0.0, 0.27, landing)) if float(member.landed_at) >= 0.0 else 0.0
		var gust := wind + air * 0.70 + launch * 0.44 + 0.16 * sin(fold_clock)
		var angle := Rules.costume_angle(member)
		if i == last:
			var tail_alpha := panel_alpha * smoothstep(0.36, 0.73, progress)
			cloth_flutter(c, TAIL, at, Rules.tail_size(i), angle, Color(color, tail_alpha),
				fold_clock, gust + settle * 0.22)
			wind_curls(c, Rules.tail_tip(member, i) - Vector2(7, 8), age, i + 3,
				(0.68 + air * 0.38) * gust, tail_alpha)
			if last > 0: continue
		var panel := CLOTH_A if i % 2 == 0 else CLOTH_B
		var size := Rules.costume_size(i)
		if i == 0:
			panel = NECK
			size = Vector2(124, 151) - Vector2(0, 12.0) * impact
			at.x -= 14.0
		cloth_flutter(c, panel, at + Vector2(0, settle * 2.9), size, angle + settle * 0.02,
			Color(color, panel_alpha), fold_clock, gust)
		if i % 3 == 0:
			wind_curls(c, at - Vector2(4.0, size.y * (0.36 + air * 0.37)), age, i, gust * (0.52 + air * 0.45), panel_alpha)
		if arrival > 0.01:
			glow(c, at - Vector2(0, 45), Vector2(70, 62), Color(MINT, panel_alpha * arrival * 0.72))
	var pose := expression(lead_member, age, dragon.diving)
	if assembling and run.transform_progress() > 0.56: pose = ASCENT
	if busy:
		var spent := Rules.BREATH_TIME - dragon.breath_left
		pose = CHARGE if spent < 0.053 else BAFO
		fire.paint_breath(c, dragon.mouth(lead_member), dragon.aim(lead_member), dragon.breath_left, alpha)
	var footfall := age - float(lead_member.landed_at)
	var recoil := 0.0
	if not busy and float(lead_member.landed_at) >= 0.0 and footfall >= 0.0 and footfall < 0.21:
		recoil = sin(footfall / 0.21 * PI)
	var stomp := 0.0 if busy else impact
	if stomp > 0.36:
		pose = SQUINT
	var anticipation := 0.0 if busy else 1.0 - smoothstep(0.0, 0.21, float(lead_member.air_time))
	anticipation *= clampf(-float(lead_member.vy) / 300.0, 0.0, 1.0)
	var anchor := dragon.head_anchor(lead_member) + Vector2(1.0, 6.0) * recoil + Vector2(4.0, 14.0) * stomp
	var deformation := Vector2(0.033, -0.062) * recoil + Vector2(-0.014, 0.041) * anticipation
	deformation += Vector2(0.069, -0.094) * stomp
	var size := Rules.HEAD_SIZE * (Vector2.ONE + deformation)
	var tilt := dragon.head_angle(lead_member) + recoil * 0.054 - anticipation * 0.041 + stomp * 0.089
	var mask_light := Color.WHITE.lerp(Color("ffddb0"), stomp * 0.23)
	head_flutter(c, pose, anchor, size, tilt, Color(mask_light, alpha),
		clock, wind + float(lead_member.air_pose) * 0.54)
	fire.paint_impact(c, dragon.wave_world - Vector2(float(run.world_px), 0.0), impact_age)

func hud(g, rect: Rect2) -> void:
	var dragon: Rules = g.runner.gravewing
	g.home_menu.slab(g, rect, Color("20343b"), MINT, 12, 2)
	portrait(g, rect.position + Vector2(31.0, 38.0))
	g.text("GRAVEWING", rect.position + Vector2(62, 30), 20, MINT, true, false, 2)
	var caption := "%d s  ·  %d ELOS" % [ceili(dragon.left), maxi(0, g.runner.active_count() - 1)]
	if dragon.thermal_available: caption = "CORRENTE TÉRMICA"
	g.text(caption, rect.position + Vector2(62, 51), 14, GOLD, true, false, 1)
	g.paint_target.draw_rect(Rect2(rect.position + Vector2(62.0, 61.0),
		Vector2((rect.size.x - 77.0) * clampf(dragon.left / dragon.duration, 0.0, 1.0), 4.0)), ORANGE)
