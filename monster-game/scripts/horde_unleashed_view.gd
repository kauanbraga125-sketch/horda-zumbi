extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

const Rules := preload("res://scripts/horde_unleashed.gd")
const LIME := Color("c8f45a")
const GOLD := Color("ffd070")
const GREEN := Color("79d874")
const INK := Color("241633")
const ROWS := [9, 8, 6, 4, 3]
const CLIMB_FRAMES := [73, 74, 75, 74]
const SOLES: Array[Vector2] = [Vector2(-91, -22), Vector2(-90, -20), Vector2(-88, -26), Vector2(-90, -20)]
const PALMS: Array[Vector2] = [Vector2(155, -156), Vector2(181, -145), Vector2(136, -143), Vector2(181, -145)]

func origin(run) -> Vector2:
	var lead: int = run.leader_index()
	var foot := Vector2(float(run.ANCHOR), float(run.ground_y(run.ANCHOR)))
	if lead >= 0:
		foot.x = float(run.members[lead].x)
		foot.y = minf(float(run.members[lead].y), float(run.ground_y(foot.x)))
	var span: Dictionary = run.unleashed.span
	if not span.is_empty():
		var far := float(span.far) - float(run.world_px)
		foot.x = minf(foot.x, far + 52.0)
	return foot

func outline(canvas: Node2D, points: PackedVector2Array, light: Color, alpha: float) -> void:
	canvas.draw_polyline(points, Color(INK, alpha * 0.84), 7.2, true)
	canvas.draw_polyline(points, Color(light, alpha * 0.56), 2.35, true)

func fissure(canvas: Node2D, foot: Vector2, radius: float, seed: float, opacity: float) -> void:
	# Each crack stays on the pavement as the column of creatures leaves it.
	for side in [-1.0, 1.0]:
		var points := PackedVector2Array([foot])
		for joint in range(1, 5):
			var offset: float = float(joint) * 0.25
			points.append(foot + Vector2(radius * offset * side,
				sin(seed + float(joint) * 6.2 + side) * 7.0 * (1.0 - offset * 0.48)))
		outline(canvas, points, LIME, opacity)
		var fork := PackedVector2Array([points[2], points[2] + Vector2(side * 12, 11),
			points[2] + Vector2(side * 24, 14)])
		outline(canvas, fork, GREEN, opacity * 0.78)
	canvas.draw_set_transform(foot, 0, Vector2(radius, 9.0))
	canvas.draw_circle(Vector2.ZERO, 1.0, Color(GREEN, opacity * 0.13), true, -1, true)
	canvas.draw_set_transform(Vector2.ZERO)

func paint_road(g) -> void:
	var run = g.runner
	var power: Rules = run.unleashed
	var time := float(run.elapsed)
	var idle := time - power.ended_at
	if not power.active() and not power.transforming(run) and idle >= Rules.RETREAT_SECONDS:
		return
	var foot := origin(run)
	var age := time - power.started_at
	var intensity := lerpf(0.38, 0.94, 1.0 - smoothstep(0.08, 0.88, age)) if power.active() \
		else (smoothstep(0.29, 0.89, run.transform_progress()) if power.transforming(run)
		else 1.0 - smoothstep(0.0, Rules.RETREAT_SECONDS, idle))
	var absolute := float(run.world_px) + foot.x
	var first := floorf((absolute - 294.0) / 62.0) * 62.0
	for i in range(6):
		var anchor := first + i * 62.0
		var x := anchor - float(run.world_px)
		if run.has_floor(x):
			var brightness := 1.0 - smoothstep(225.0, 346.0, absf(foot.x - x))
			fissure(g.paint_target, Vector2(x, float(run.ground_y(x)) + 4.0), 38.0 + (i % 3) * 12.0,
				anchor * 0.034, intensity * brightness * (0.68 + 0.14 * sin(time * 4.5 + i)))
	if power.slam_left > 0.0 and run.has_floor(foot.x + 99.0):
		fissure(g.paint_target, Vector2(foot.x + 108.0, float(run.ground_y(foot.x + 108.0))),
			156.0, time, power.slam_left * 3.6)
	if power.drop_time > 0.0:
		var landing_x := foot.x + float(run.speed) * power.drop_time + 96.0
		if run.has_floor(landing_x):
			var floor := Vector2(landing_x, run.ground_y(landing_x) - 4.0)
			var strength := lerpf(0.40, 0.82, 1.0 - power.drop_time / power.drop_duration)
			landing_mark(g.paint_target, floor, strength, time, GOLD)
	elif not power.next_span.is_empty():
		var edge := Vector2(float(power.next_span.far) - float(run.world_px) + 12.0,
			float(power.next_span.far_y) - 4.0)
		landing_mark(g.paint_target, edge, 0.52, time, LIME)

func landing_mark(c: Node2D, point: Vector2, strength: float, time: float, color: Color) -> void:
	var size := 32.0 + sin(time * 9.0) * 4.0
	c.draw_set_transform(point, 0.0, Vector2(1.0, 0.25))
	c.draw_circle(Vector2.ZERO, size - 4.0, Color(color, strength * 0.18), true, -1, true)
	c.draw_arc(Vector2.ZERO, size, 0.0, TAU, 40, Color(color, strength), 2.7, true)
	c.draw_set_transform(Vector2.ZERO)
	for side in [-1.0, 1.0]:
		var offset := point + Vector2(float(side) * (size + 8.0), 0.0)
		c.draw_polyline(PackedVector2Array([offset - Vector2(0, 8), offset, offset - Vector2(float(side) * 12, 0)]),
			Color(color, strength), 2.3, true)

func zombie_cel(g, frame: int, placement: Transform2D, tint: Color) -> void:
	var cel: Dictionary = g.actor.zombie.frames[frame]
	var c: Node2D = g.paint_target
	c.draw_set_transform_matrix(placement)
	HordeZombieSprite.paint_cel(c, cel, tint)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func climb(g, foot: Vector2, height: float, time: float, lean: float, tint: Color) -> void:
	var frame := 64 + posmod(floori(time * 13.0), 8)
	var scale := height / float(g.actor.zombie.frames[frame].height)
	zombie_cel(g, frame, Transform2D(lean, Vector2.ONE * scale, 0.0, foot), tint)

func worm(g, foot: Vector2, stride: float, height: float, lean: float, tint: Color) -> void:
	var atlas: Texture2D = g.underbite_view.atlas
	if atlas == null:
		g.actor.paint(g.paint_target, 0, foot, height, stride, "run", stride, 0.0, tint)
		return
	var frame := floori(fposmod(stride, 1.0) * 24.0)
	var source := Rect2(Vector2(frame % 8, frame >> 3) * Vector2(416, 196), Vector2(416, 196))
	var scale := height / 261.0
	g.paint_target.draw_set_transform(foot, lean)
	ForegroundOutline.region(g.paint_target, atlas, Rect2(-Vector2(302, 173) * scale,
		Vector2(416, 196) * scale), source, tint)
	g.paint_target.draw_set_transform(Vector2.ZERO)

func paint(g) -> void:
	var run = g.runner
	var power: Rules = run.unleashed
	var time := float(run.elapsed)
	var departing := not power.active() and time - power.ended_at < Rules.RETREAT_SECONDS
	if not power.active() and not power.transforming(run) and not departing:
		return
	var stage := float(run.transform_progress()) if power.transforming(run) else 0.0
	var birth := -0.31 + stage * 0.69 if power.transforming(run) else time - power.started_at + 0.38
	var foot := origin(run)
	var tower := power.raised
	var spanning := not power.span.is_empty()
	var scrolled := float(run.world_px)
	var folded := 1.0 - smoothstep(0.0, 0.18, power.slam_left) if power.slam_left > 0.0 else 1.0
	var pieces: Array[Dictionary] = []
	var index := 0
	for row in range(ROWS.size()):
		var count: int = ROWS[row]
		for column in range(count):
			var i := index
			index += 1
			var variation := fposmod(float(i) * 0.618, 1.0)
			var life := birth - i * 0.025
			var arrive := smoothstep(0.0, 0.39, life)
			if departing:
				arrive = 1.0 - smoothstep(0.08 + variation * 0.22, 0.64 + variation * 0.22, time - power.ended_at)
			if arrive <= 0.005:
				continue
			var across := float(column) / float(maxi(1, count - 1))
			var stacked := smoothstep(float(row) * 0.10 - 0.19, float(row) * 0.10 + 0.47, tower)
			var kind := 1 if i % 7 in [3, 6] else (3 if i % 9 == 4 else (4 if i % 8 == 5 else 0))
			var phase := float(run.world_px) / (104.0 + 27.0 * variation) + variation + row * 0.111
			var wide := lerpf(-298.0, 92.0, across) - row * 10.0 + sin(i * 4.8) * 12.0
			var stacked_x := lerpf(-266.0 + row * 57.0, 84.0 + row * 2.0, across)
			var tumble := power.drop_time > 0.0
			var bend := sin(tower * PI * 0.5) * float(row) * (12.0 if tumble else 3.4)
			var along := lerpf(wide, stacked_x, stacked) + bend
			var x := foot.x + along + sin(phase * TAU) * lerpf(4.0, 8.0, stacked) - (1.0 - arrive) * 36.0
			var y := float(run.ground_y(x))
			var on_floor: bool = run.has_floor(x)
			var lift := row * 57.0 * stacked
			if spanning:
				var absolute := scrolled + x
				var portion := clampf(inverse_lerp(float(power.span.near), float(power.span.far), absolute), 0.0, 1.0)
				var in_gap := absolute > float(power.span.near) and absolute < float(power.span.far)
				if in_gap:
					y = Rules.bridge_y(power.span, absolute) - 6.0
				var compact := smoothstep(0.03, 0.48, portion)
				lift *= lerpf(1.0, 0.29, compact)
			y -= lift + row * 2.5 + sin(phase * TAU + row) * 5.5 * (0.25 + 0.75 * stacked)
			y += (1.0 - arrive) * 37.0 + (1.0 - folded) * 12.0
			if not on_floor and not spanning:
				# Step off the lip only as far as the bodies still on solid ground can support.
				x = foot.x + along * 0.50
				if not run.has_floor(x): continue
				y = float(run.ground_y(x)) - lift + (1.0 - arrive) * 37.0
			var height := lerpf(74.0, 114.0, variation) * lerpf(0.58, 1.0, arrive)
			var tint := Color(0.92 + 0.08 * stacked, 0.94 + 0.06 * stacked, 0.87 + variation * 0.13,
				smoothstep(0.01, 0.73, arrive))
			pieces.append({"foot": Vector2(x, y), "height": height, "kind": kind, "phase": phase,
				"stacked": stacked, "row": row, "tint": tint, "key": y - float(row) * 3.0, "id": i})
	pieces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.key) < float(b.key))
	for row in pieces:
		paint_creature(g, row, time)
	if spanning:
		paint_grips(g, time, power.span)
	if tower > 0.27 or spanning:
		paint_air(g.paint_target, foot, time, maxf(tower, 0.51 if spanning else 0.0))

func paint_creature(g, pose: Dictionary, time: float) -> void:
	var foot: Vector2 = pose.foot
	var tint: Color = pose.tint
	var height: float = pose.height
	var phase: float = pose.phase
	var kind: int = pose.kind
	var stacked: float = pose.stacked
	var index: int = pose.id
	if stacked < 0.10 and g.runner.has_floor(foot.x):
		g.paint_target.draw_set_transform(Vector2(foot.x, g.runner.ground_y(foot.x) + 3), 0, Vector2(17, 4))
		g.paint_target.draw_circle(Vector2.ZERO, 1.0, Color(INK, 0.43 * tint.a), true, -1, true)
		g.paint_target.draw_set_transform(Vector2.ZERO)
	if kind == 4:
		worm(g, foot, phase * 1.12, height, -0.37 * stacked + sin(phase * TAU) * 0.07, tint)
	elif kind == 0 and stacked > 0.32:
		climb(g, foot, height, time + index * 0.113,
			(-0.18 + sin(phase * TAU) * 0.09) * stacked + 0.22 * float(g.runner.unleashed.drop_time > 0.0), tint)
	else:
		var pose_name := "fly" if kind == 3 and (stacked > 0.18 or index % 2 == 0) else "run"
		var bob := sin(time * 14.0 + index * 0.72) * (5.0 if pose_name == "fly" else 0.0)
		var lift := -28.0 + bob if pose_name == "fly" else 0.0
		g.actor.paint(g.paint_target, kind, foot + Vector2(0, lift), height, phase, pose_name,
			time + index * 0.086, 0.0, tint)

func sample(span: Dictionary, near: float, far: float, reach: float, back: float, t: float, time: float) -> Vector2:
	var laid := lerpf(back, (far - near + 10.0) * reach, t)
	var x := near + laid
	var amount := clampf(laid / (far - near), 0.0, 1.0)
	var high := Rules.bridge_height(span)
	var floor := lerpf(float(span.near_y), float(span.far_y), amount)
	var arch := sin(PI * amount) * high
	var pulse := sin(PI * t) * sin(time * 11.0 - t * 4.0) * 5.0
	var stretching := (1.0 - reach) * 105.0 * t
	return Vector2(x, floor - 4.0 - arch - stretching + pulse)

func at_distance(points: PackedVector2Array, lengths: PackedFloat32Array, goal: float) -> Vector2:
	for segment in range(1, lengths.size()):
		if lengths[segment] >= goal:
			var blend := inverse_lerp(lengths[segment - 1], lengths[segment], goal)
			return points[segment - 1].lerp(points[segment], blend)
	return points[-1]

func paint_grips(g, time: float, span: Dictionary) -> void:
	var run = g.runner
	var near := float(span.near) - float(run.world_px)
	var far := float(span.far) - float(run.world_px)
	var arrival := smoothstep(0.0, Rules.GRIP_SECONDS, time - float(span.started))
	var reach := lerpf(0.24, 1.0, arrival)
	var tail := clampf(inverse_lerp(float(span.near), float(span.far), float(span.tail)), 0.0, 1.0)
	var back := lerpf(-22.0, far - near + 7.0, smoothstep(0.52, 1.0, tail))
	var points := PackedVector2Array()
	var lengths := PackedFloat32Array()
	var path_length := 0.0
	for tick in range(21):
		var at := sample(span, near, far, reach, back, float(tick) / 20.0, time)
		if tick > 0:
			path_length += points[-1].distance_to(at)
		points.append(at)
		lengths.append(path_length)
	if path_length < 15.0:
		return
	var links := clampi(roundi(path_length / 103.0), 1, 8)
	var heel := points[0]
	for link in range(links):
		var hand := at_distance(points, lengths, path_length * float(link + 1) / float(links))
		var frame := posmod(floori(time * 8.4 + link * 1.5), CLIMB_FRAMES.size())
		var grip := PALMS[frame] - SOLES[frame]
		var scale := hand.distance_to(heel) / maxf(1.0, grip.length())
		var angle := (hand - heel).angle() - grip.angle()
		var at: Vector2 = hand - PALMS[frame].rotated(angle) * scale
		var weight := smoothstep(0.0, 0.42, arrival + 0.1) * smoothstep(15.0, 66.0, path_length)
		var tint := Color(1.0, 1.0, 0.91 + 0.03 * (link % 3), weight)
		zombie_cel(g, CLIMB_FRAMES[frame], Transform2D(angle, Vector2.ONE * scale, 0.0, at), tint)
		heel = hand
	if bool(span.latched):
		var pulse := maxf(0.0, 1.0 - (time - float(span.started) - Rules.GRIP_SECONDS) * 3.0)
		g.paint_target.draw_circle(points[-1], 12.0 + pulse * 10.0, Color(LIME, pulse * 0.33), true, -1.0, true)

func paint_air(canvas: Node2D, foot: Vector2, time: float, lift: float) -> void:
	for i in range(5):
		var beat := fposmod(time * (0.94 + i * 0.09) + i * 0.22, 1.0)
		var rise := beat * lift * 270.0
		var drift := lerpf(36.0, -272.0, beat)
		var middle := foot + Vector2(drift + i * 18.0, -rise - 26.0 - i * 15.0)
		var glow := sin(beat * PI) * lift
		var trail := PackedVector2Array()
		for j in range(9):
			var s := float(j) / 8.0
			trail.append(middle + Vector2(-s * 66.0, sin(s * PI) * 11.0 + s * 19.0))
		canvas.draw_polyline(trail, Color(GREEN, 0.35 * glow), 3.0, true)
		canvas.draw_circle(middle, 2.0 + glow * 2.7, Color(GOLD if i % 2 == 0 else LIME, glow), true, -1.0, true)

func icon(g, at: Vector2, radius: float) -> void:
	var c: Node2D = g.paint_target
	c.draw_circle(at, radius + 6.0, Color(GREEN, 0.19), true, -1.0, true)
	c.draw_circle(at, radius, INK, true, -1.0, true)
	c.draw_arc(at, radius, 0, TAU, 40, GOLD, 2.2, true)
	var portrait: Texture2D = g.actor.zombie.portrait
	for i in range(3):
		var size: float = radius * (1.02 if i < 2 else 1.20)
		var offset := Vector2(-0.40 if i == 0 else 0.40 if i == 1 else -0.06,
			0.20 if i < 2 else -0.12) * radius
		var tint := Color("b2bdad") if i < 2 else Color.WHITE
		var rect := Rect2(at + offset - Vector2.ONE * size * 0.5, Vector2.ONE * size)
		c.draw_texture_rect(portrait, rect, false, tint)

func pickup(g, at: Vector2) -> void:
	icon(g, at, 36.0)
	fissure(g.paint_target, Vector2(at.x, g.runner.ground_y(at.x)), 70.0, g.ui_time, 0.78)

func hud(g, rect: Rect2) -> void:
	var power: Rules = g.runner.unleashed
	g.home_menu.slab(g, rect, Color("33213a"), GOLD, 12, 2)
	icon(g, rect.position + Vector2(34, 37), 22.0)
	g.text(MonsterCatalog.HORDE_UNLEASHED_NAME, rect.position + Vector2(66, 29), 20, LIME, true, false, 2)
	var action := "SEGURE PARA SUBIR"
	if not power.span.is_empty():
		action = "AGARRANDO A BORDA" if not power.span.latched else "PUXANDO A HORDA"
	elif power.slam_left > 0.0:
		action = "PANCADA!"
	elif power.drop_time > 0.0:
		action = "TOQUE PRA CAIR · SEGURE PRA SUBIR" if not power.fast_drop else "DESCENDO"
	elif not power.next_span.is_empty():
		action = "SOLTE PARA ATRAVESSAR"
	elif power.raised > 0.25:
		action = "TORRE DE MONSTROS"
	g.text("%d s  ·  %s" % [ceili(power.left), action],
		rect.position + Vector2(66, 53), 13, g.CREAM, true, false, 1)
	g.paint_target.draw_rect(Rect2(rect.position + Vector2(66, 66),
		Vector2(maxf(1.0, (rect.size.x - 84.0) * power.left / power.duration), 3.5)), LIME)
