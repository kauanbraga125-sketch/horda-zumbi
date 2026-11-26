extends RefCounted

const Feints = preload("res://scripts/coveiro_feints.gd")
const ART := "historia/coveiro-movimento/lanterna-e-sino"
const LANTERN := Rect2(239, 70, 454, 717)
const BELL := Rect2(1040, 118, 573, 661)

var _atlas: Texture2D

func load_art(art) -> bool:
	_atlas = art.landscape(ART)
	return _atlas != null and _atlas.get_size() == Vector2(1774, 887)

func paint(game, attack: Feints, coveiro, spell: int) -> void:
	var bell := spell == Feints.Kind.BELL
	var phase: float = coveiro.age
	var clock: float = game.runner.elapsed
	if spell >= 0 and phase >= Feints.WINDUP_AT and phase < Feints.CAST_AT:
		paint_windup(game, coveiro, bell, clock)
	if attack.active:
		if attack.kind == Feints.Kind.BELL:
			paint_bell(game, attack)
		else:
			paint_lanterns(game, attack)
	paint_hint(game, attack, clock)

func paint_windup(game, coveiro, bell: bool, clock: float) -> void:
	var canvas: Node2D = game.paint_target
	var point: Vector2 = coveiro.throw_point()
	var color := Feints.VIOLET if bell else Feints.GOLD
	var charge := smoothstep(Feints.WINDUP_AT, Feints.CAST_AT, float(coveiro.age))
	game.cemetery_view.halo(game, point, Vector2.ONE * lerpf(24.0, 71.0, charge), Color(color, 0.72))
	for i in 6:
		var angle := clock * 11.0 + i * TAU / 6.0
		var grain := point + Vector2(cos(angle) * 23.0, sin(angle) * 14.0) * (1.0 - charge * 0.42)
		canvas.draw_line(grain, grain + Vector2(-5.0, -2.0), Color(color, 0.65 + 0.28 * charge), 1.7, true)
	var title := "SINO DE VOLTA" if bell else "LANTERNAS ESPELHO"
	game.text(title, Vector2(coveiro.x, coveiro.floor_y - 172.0), 18, color, true, true, 3)

func paint_lanterns(game, attack: Feints) -> void:
	var canvas: Node2D = game.paint_target
	var clock := attack.age
	var track: float = game.runner.world_px
	var opacity := attack.opacity()
	var opacity_mirror := opacity * smoothstep(0.08, 0.24, clock)
	var warm := 1.0 - smoothstep(0.10, 0.36, clock)
	var shadow := Color(Feints.ICE.lerp(Feints.GOLD, warm), opacity_mirror)
	for is_mirror in [true, false]:
		var head := attack.mirror if is_mirror else attack.point
		var color := shadow if is_mirror else Color(Feints.GOLD, opacity)
		var ribbon := PackedVector2Array()
		var inks := PackedColorArray()
		for i in 12:
			var progress := float(i) / 11.0
			var delay := (1.0 - progress) * 0.27
			var sample := attack.lantern_position(track, is_mirror, maxf(0.0, clock - delay))
			ribbon.append(sample)
			inks.append(Color(color, color.a * progress * 0.74))
		canvas.draw_polyline_colors(ribbon, inks, 6.5, true)
		canvas.draw_polyline_colors(ribbon, inks, 1.5, true)
		game.cemetery_view.halo(game, head, Vector2(67.0, 74.0), Color(color, color.a * 0.61))
		if not is_mirror and head.y > attack.floor_y - 44.0:
			game.cemetery_view.halo(game, Vector2(head.x, attack.floor_y + 1.0), Vector2(89, 16), Color(color, color.a * 0.49))
		var flicker := 0.71 + 0.14 * sin(clock * 43.0)
		var tint := Color(0.58, 0.84, 1.38, opacity_mirror * flicker) if is_mirror else Color(1, 1, 1, opacity)
		var scale := lerpf(0.26, 1.0, smoothstep(0.01, 0.19, clock))
		paint_sprite(canvas, LANTERN, head, 64.0 * scale, 0.19 * sin(clock * 9.0 + (1.6 if is_mirror else 0.0)), tint)
		for i in 5:
			var flow := fposmod(clock * 2.94 + i * 0.212, 1.0)
			var point := head + Vector2(13.0 + flow * 68.0, 7.0 + sin(clock * 10.5 + i) * 8.0 - 18.0 * flow)
			canvas.draw_circle(point, 1.5, Color(color, color.a * sin(flow * PI)), true, -1.0, true)

func paint_bell(game, attack: Feints) -> void:
	var canvas: Node2D = game.paint_target
	var elapsed := attack.age
	var alpha := attack.opacity()
	var point := attack.point
	var return_age := elapsed - Feints.BELL_RETURN_AT
	var turn_age := elapsed - Feints.BELL_TURN_AT
	var turning := turn_age >= 0.0 and return_age < 0.0
	var angle := -elapsed * 6.3 if return_age < 0.0 else return_age * 13.2
	var threat := Color(Feints.VIOLET, alpha)
	game.cemetery_view.halo(game, point, Vector2(88.0, 81.0), Color(threat, alpha * 0.55))
	if turning or return_age >= 0.0:
		var strength := alpha * lerpf(0.32, 0.79, smoothstep(0.03, 0.45, turn_age))
		var contact := Vector2(point.x, attack.floor_y - 1.0)
		game.cemetery_view.halo(game, contact, Vector2(128, 23), Color(Feints.VIOLET, strength))
		for i in 5:
			var center := contact + Vector2(-i * 20.0, sin(elapsed * 8.6 + i * 0.86) * 3 - 3)
			var brightness := strength * (1.0 - i * 0.17)
			canvas.draw_polyline(PackedVector2Array([center + Vector2(-9, -5), center,
				center + Vector2(-9, 5)]), Color(Feints.ICE, brightness), 1.8, true)
		if turn_age < 0.75:
			for i in 2:
				var spread := clampf((turn_age - i * 0.17) / 0.58, 0.0, 1.0)
				canvas.draw_arc(Vector2(attack.turn_x - 16, attack.floor_y - 87), lerpf(24, 91, spread),
					-1.24, 1.24, 26, Color(Feints.VIOLET, sin(spread * PI) * 0.78), 2.3, true)
	var trail_dir := -1.0 if return_age >= 0.0 else 1.0
	for i in 9:
		var flow := fposmod(elapsed * 2.6 + i * 0.12, 1.0)
		var spark := point + Vector2(trail_dir * (29.0 + flow * 87.0), sin(i * 2.1 + elapsed * 13.0) * 15.0)
		canvas.draw_line(spark, spark + Vector2(trail_dir * 6.5, -1.0), Color(Feints.ICE, sin(flow * PI) * alpha), 1.65, true)
	var height := 65.0 * lerpf(0.32, 1.0, smoothstep(0.0, 0.14, elapsed))
	if return_age >= 0.0:
		var lip := (absf(cos(angle)) + absf(sin(angle)) * BELL.size.x / BELL.size.y) * height * 0.5
		point.y = minf(point.y, attack.floor_y - lip + 1.0)
	paint_sprite(canvas, BELL, point, height, angle, Color(1, 1, 1, alpha))

func paint_sprite(canvas: Node2D, region: Rect2, center: Vector2, height: float, angle: float, tint: Color) -> void:
	var size := region.size * height / region.size.y
	canvas.draw_set_transform(center, angle)
	canvas.draw_texture_rect_region(_atlas, Rect2(-size * 0.5, size), region, tint, false, true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_hint(game, attack: Feints, clock: float) -> void:
	var run = game.runner
	var point := Vector2(run.ANCHOR + 12.0, run.FLOOR - 239.0)
	var remaining := clock - attack.result_at
	if remaining >= 0.0 and remaining < 0.61:
		game.text("DESVIOU!", point + Vector2(0, 73 - 16 * remaining), 18,
			Color(Feints.ICE, 1.0 - smoothstep(0.35, 0.61, remaining)), true, true, 2)
	elif attack.active and attack.kind != Feints.Kind.BELL and attack.age > 0.22 and attack.age < 0.65:
		game.text("OLHE A CHAMA!", point, 18, Feints.GOLD, true, true, 3)
	elif attack.kind == Feints.Kind.BELL and not game.jump_held:
		var eta := attack.time_to_bell_return(run)
		if eta >= 0.42 and eta < 0.67:
			game.text("SEGURE O PULO!", point, 20, Feints.VIOLET, true, true, 3)
