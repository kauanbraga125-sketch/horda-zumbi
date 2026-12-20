extends RefCounted

const Crossing = preload("res://scripts/coveiro_crossing.gd")
const MINT := Color("a4f5e4")
const PLUM := Color("b587fc")
const GOLD := Color("ffdb9f")

func paint_road(game, crossing: Crossing, offset: float) -> void:
	var view = game.scenery
	var edge := crossing.left - offset
	var far_edge := crossing.right - offset
	if edge > float(view.view_right) + 75.0 or far_edge < float(view.view_left) - 75.0:
		return
	var clock: float = game.runner.elapsed
	var age := clock - crossing.opened_at
	if age < 0.0:
		var approach: float = edge - game.runner.ANCHOR
		if approach < 860.0:
			paint_cracks(game, edge, crossing.bank_y, 1.0 - smoothstep(630.0, 860.0, approach))
		return
	paint_pit(game, edge, far_edge, crossing.bank_y, offset, age)
	for lid in crossing.decoys:
		if clock >= lid.thrown_at and clock - lid.fading_at < 0.48:
			paint_lid(game, crossing.atlas, lid, offset, clock, true)
	for lid in crossing.lids:
		if clock >= lid.thrown_at and clock - lid.fading_at < 0.48:
			paint_lid(game, crossing.atlas, lid, offset, clock)

func paint_cracks(game, edge: float, y: float, strength: float) -> void:
	for branch in 5:
		var x := edge + float(branch) * 39.0
		var fissure := PackedVector2Array([Vector2(x - 19, y), Vector2(x - 8, y + 7),
			Vector2(x + 1, y + 12), Vector2(x - 4, y + 23), Vector2(x + 9, y + 34)])
		game.paint_target.draw_polyline(fissure, Color("171024"), 4.0 * strength + 1.0, true)
		game.paint_target.draw_polyline(fissure, Color(PLUM, strength * 0.8), 1.15, true)
		game.cemetery_view.halo(game, Vector2(x, y + 12), Vector2(55, 23), Color(PLUM, strength * 0.35))

func paint_pit(game, edge: float, far_edge: float, y: float, offset: float, age: float) -> void:
	var view = game.scenery
	var canvas: Node2D = game.paint_target
	var left := maxf(edge, float(view.view_left) - 8.0)
	var right := minf(far_edge, float(view.view_right) + 8.0)
	if right > left:
		var bottom := maxf(y + 160.0, float(view.view_bottom) + 8.0)
		var points := PackedVector2Array([Vector2(left, y), Vector2(right, y), Vector2(right, bottom), Vector2(left, bottom)])
		canvas.draw_polygon(points, PackedColorArray([Color("221b36"), Color("221b36"), Color("08091b"), Color("08091b")]))
		paint_ridge(canvas, left, right, y + 30.0, y + 94.0, offset, Color("29253e"))
		paint_ridge(canvas, left, right, y + 82.0, bottom, offset + 81.0, Color("0d1228"))
		var haze: Texture2D = view.cemetery_art.mist_texture()
		for i in range(floori((left + offset) / 218.0) - 1, ceili((right + offset) / 218.0) + 1):
			var center := Vector2(float(i) * 218.0 - offset + 46.0 * sin(age * 0.74 + i * 1.83),
				y + 59.0 + 19.0 * sin(age * 0.82 + i * 2.8))
			var mist := Rect2(center - Vector2(153, 37), Vector2(306, 74))
			var visible := mist.intersection(Rect2(left, y, right - left, bottom - y))
			if not visible.has_area():
				continue
			var crop := Rect2((visible.position - mist.position) / mist.size * haze.get_size(),
				visible.size / mist.size * haze.get_size())
			canvas.draw_texture_rect_region(haze, visible, crop, Color("528f95", 0.28))
			var rise := fposmod(age * 0.45 + i * 0.47, 1.0)
			var mote := center + Vector2(51.0 * sin(age + i), 43.0 - 82.0 * rise)
			if mote.x > left and mote.x < right:
				canvas.draw_circle(mote, 1.7, Color(MINT, sin(rise * PI) * 0.48), true, -1.0, true)
	if edge >= float(view.view_left) - 64.0:
		HordeTerrainArt.pit_edge(game, edge, y, false)
	if far_edge <= float(view.view_right) + 64.0:
		HordeTerrainArt.pit_edge(game, far_edge, game.runner.ground_y(far_edge), true)
	if age < 0.66 and right > left:
		paint_debris(game, edge, far_edge, y, age)

func paint_ridge(canvas: Node2D, left: float, right: float, y: float, bottom: float, offset: float, tint: Color) -> void:
	var points := PackedVector2Array()
	var samples := ceili((right - left) / 27.0)
	for index in range(samples + 1):
		var x := minf(left + index * 27.0, right)
		var u := x + offset
		var height := 11.0 * sin(u * 0.017) + 9.0 * sin(u * 0.055)
		points.append(Vector2(x, y + height))
	points.append(Vector2(right, bottom))
	points.append(Vector2(left, bottom))
	canvas.draw_colored_polygon(points, tint)

func paint_debris(game, edge: float, far_edge: float, floor_y: float, age: float) -> void:
	for index in 15:
		var x := edge + 12.0 + index * 51.0
		if x >= far_edge or x < game.scenery.view_left - 28.0 or x > game.scenery.view_right + 28.0:
			continue
		var fall := maxf(0.0, age - index * 0.018)
		if fall == 0.0:
			continue
		var drop := 440.0 * fall * fall - 23.0 * fall
		var point := Vector2(x + sin(index * 2.9) * fall * 64.0, floor_y + drop)
		HordeTerrainArt.sewer_chip(game, index, point, 11.0 + 10.0 * absf(sin(index * 1.6)),
			fall * sin(index * 2.3) * 4.0, 1.0 - smoothstep(0.32, 0.66, fall))
		game.cemetery_view.halo(game, point, Vector2(58, 24), Color(PLUM, 0.27 * (1.0 - age / 0.66)))

func flight_point(lid: Crossing.Lid, progress: float, deck: float) -> Vector2:
	return lid.from.lerp(Vector2(lid.center, deck), progress) - Vector2(0, 58.0 * sin(progress * PI))

func paint_lid(game, atlas: Texture2D, lid: Crossing.Lid, offset: float, clock: float, is_decoy := false) -> void:
	var canvas: Node2D = game.paint_target
	var age := clock - lid.thrown_at
	var flight := clampf(age / Crossing.FLIGHT_TIME, 0.0, 1.0)
	var lock_age := age - Crossing.FLIGHT_TIME
	var fall := maxf(0.0, clock - lid.fading_at)
	var alpha := 1.0 - smoothstep(0.06, 0.48, fall)
	var deck := lid.deck_y(clock)
	var from_scroll := Vector2(offset, 0)
	var dissolve_y := -54.0 * fall if is_decoy else 298.0 * fall * fall
	var point := flight_point(lid, flight, deck) - from_scroll + Vector2(0, dissolve_y)
	if point.x < game.scenery.view_left - 128.0 or point.x > game.scenery.view_right + 128.0:
		return
	var size := Vector2(lid.width, lid.width * 0.121) * lerpf(0.35, 1.0, smoothstep(0.0, 0.62, flight))
	var angle := lerpf(-0.61, 0.0, flight) - 1.04 * sin(flight * PI) + fall * 0.92
	var pulse_color := PLUM if is_decoy else MINT
	var spectral := smoothstep(0.12, 0.53, flight) if is_decoy else 0.0
	alpha *= lerpf(1.0, 0.63 + 0.13 * sin(clock * 30.0), spectral)
	if flight < 1.0:
		var swoosh := PackedVector2Array()
		var inks := PackedColorArray()
		for i in 10:
			var tail := float(i) / 9.0
			swoosh.append(flight_point(lid, maxf(0.0, flight - (1.0 - tail) * 0.43), deck) - from_scroll)
			inks.append(Color(PLUM, tail * 0.85))
		canvas.draw_polyline_colors(swoosh, inks, 8.0, true)
		canvas.draw_polyline(swoosh, Color(pulse_color, 0.63 * flight), 1.7, true)
		var target := Vector2(lid.center - offset, deck)
		paint_ring(canvas, target, lid.width * lerpf(0.22, 0.45, flight), Color(pulse_color, flight * 0.53))
	else:
		game.cemetery_view.halo(game, point + Vector2(0, size.y * 0.54), Vector2(size.x * 1.14, 24), Color(pulse_color, 0.31 * alpha))
		for i in 5:
			var life := fposmod(clock * 1.26 + i * 0.18 + lid.index * 0.21, 1.0)
			var height := -24.0 * life if is_decoy else 8.0 + 24.0 * life
			var mote := point + Vector2((i - 2) * size.x * 0.188 - 9.0 * life, height)
			canvas.draw_circle(mote, 1.35, Color(pulse_color, sin(life * PI) * alpha * 0.79), true, -1.0, true)
		if lock_age < 0.36:
			paint_ring(canvas, point + Vector2(0, 4), lid.width * (0.42 + lock_age),
				Color(pulse_color, alpha * 0.94 * (1.0 - lock_age / 0.36)))
	var green := lerpf(lerpf(0.91, 1.0, flight), 0.78, spectral)
	var tint := Color(lerpf(1.0, 0.66, spectral), green, lerpf(1.0, 1.5, spectral), alpha)
	canvas.draw_set_transform(point, angle)
	canvas.draw_texture_rect(atlas, Rect2(-size.x * 0.5, -size.y * 0.56, size.x, size.y), false, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_ring(canvas: Node2D, point: Vector2, radius: float, tint: Color) -> void:
	var ring := PackedVector2Array()
	for i in 25:
		var angle := float(i) * TAU / 24.0
		ring.append(point + Vector2(radius * cos(angle), radius * 0.13 * sin(angle)))
	canvas.draw_polyline(ring, tint, 1.7, true)

func paint_throw(game, coveiro) -> void:
	if coveiro.throw_cel not in [0, 1, 2]:
		return
	var point: Vector2 = coveiro.throw_point()
	var clock: float = game.runner.elapsed
	var pulse := 0.68 + 0.32 * sin(clock * 23.0)
	game.cemetery_view.halo(game, point, Vector2(49, 37), Color(PLUM, 0.84 * pulse))
	for index in 5:
		var angle := clock * 9.2 + float(index) * TAU / 5.0
		var star := point + Vector2(cos(angle) * 16.0, sin(angle) * 11.0)
		game.paint_target.draw_line(star, star + Vector2(-4.0, 1.0), Color(GOLD, pulse), 1.6, true)

func paint_feedback(game, crossing: Crossing) -> void:
	var run = game.runner
	var elapsed: float = run.elapsed
	var to_edge: float = crossing.left - float(run.world_px) - run.ANCHOR
	var point := Vector2(run.ANCHOR + 36.0, crossing.bank_y - 159.0)
	if elapsed >= crossing.cleared_at and elapsed - crossing.cleared_at < 1.83:
		game.text("TRAVESSIA CONCLUÍDA!", point, 22, MINT, true, true, 3)
	elif to_edge < 475.0 and to_edge > 54.0:
		game.text("PULE NAS TAMPAS!", point, 21, GOLD, true, true, 3)
	elif not crossing.decoys.is_empty():
		var decoy_age := elapsed - crossing.decoys[0].thrown_at
		if decoy_age >= 0.25 and decoy_age < 0.98:
			game.text("SIGA O BRONZE!", point + Vector2(0, -95), 18, GOLD, true, true, 3)
