extends RefCounted

const Truck = preload("res://scripts/city_chase_truck.gd")
const Cargo = preload("res://scripts/city_cargo.gd")
const CargoArt = preload("res://scripts/city_cargo_art.gd")
const TITLE = preload("res://assets/fonts/Cinzel-Variable.ttf")
const CAPTION = preload("res://assets/fonts/Lora-Variable.ttf")
const SCREEN := "city_chase_scene"
const MUSIC := "arrival_city"
const REVISION := 5
const SHOUT_CUT := 4.44
const REPLY_CUT := 6.99
const PEDAGIO_CUT := 8.59
const CUT := 10.36
const DURATION := 13.02
const SHOUT_FIRST_POSE := 0.79
const SHOUT_LAST_POSE := 2.52
const LAUNCH_BEAT := CUT - 0.79
const STREET_FOOT := Vector2(1213.0, 639.0)
const FILM_SIZE := Vector2(1280.0, 720.0)
const INK := Color("100e19")
const CREAM := Color("fff1db")
const GOLD := Color("ffc897")
const DIALOGUE := [
	[1.18, 4.25, "ESQUELETO", "O sino tocou e tudo apagou.\nA resposta tá na torre.", Color("a9dbec"), "voice_skeleton", -10.0],
	[SHOUT_CUT + 0.12, REPLY_CUT - 0.14, "VIGIA", "Acelera pelo beco!\nVou fechar o caminho da torre!", GOLD, "civil_new_2", -12.0],
	[REPLY_CUT + 0.11, PEDAGIO_CUT - 0.12, "ZUMBI", "Valeu pelo atalho!", Color("cedd98"), "zombie_chuckle_2", -13.0],
	[PEDAGIO_CUT + 0.13, CUT - 0.13, "VIGIA", "Então toma o pedágio!", GOLD, "civil_new_4", -12.0],
]
const EFFECTS := [
	[0.25, "chapel_bell", -17.0],
	[0.73, "car_approach_1", -23.0],
	[SHOUT_CUT + 0.92, "metal_push", -11.0],
	[SHOUT_CUT + 1.54, "metal_push", -13.0],
	[REPLY_CUT + 1.03, "bone_clack", -22.0],
	[LAUNCH_BEAT + 0.13, "car_approach_2", -10.0],
]

var truck := Truck.new()
var street: Texture2D
var elapsed := 0.0
var active := false
var rear_pan := 0.0

func prepare(game, opening: bool) -> bool:
	active = false
	rear_pan = 0.0
	elapsed = DURATION
	if not game.runner.story_course.get("tower_route", false):
		return false
	if not truck.load_art(game.scenery.cemetery_art):
		return false
	active = game.runner.city_cargo.prepare(game.runner, truck.release_hand)
	if not active or not opening:
		return false
	if street == null:
		street = game.scenery.cemetery_art.landscape(HordeScene.CITY_ARRIVAL_ART)
	if street == null:
		return false
	if not game.sound.clips.has(MUSIC):
		game.sound.clips[MUSIC] = AudioStreamOggVorbis.load_from_file("res://assets/audio/cemiterio/chegada-cidade.ogg")
	elapsed = 0.0
	return true

func skip() -> void:
	elapsed = DURATION

func sees_live_street() -> bool:
	return elapsed >= CUT

func horde_entrance() -> float:
	return 1.0 - smoothstep(CUT + 0.25, DURATION - 0.14, elapsed)

func update(game, dt: float) -> bool:
	if elapsed >= DURATION:
		return true
	var before := elapsed
	elapsed = minf(elapsed + dt, DURATION)
	for cue in DIALOGUE:
		if before < float(cue[0]) and elapsed >= float(cue[0]):
			game.sound.play(str(cue[5]), float(cue[6]))
	for cue in EFFECTS:
		if before < float(cue[0]) and elapsed >= float(cue[0]):
			game.sound.play(str(cue[1]), float(cue[2]))
	if game.sound.clips.get("engine_loop") != null:
		var surge := smoothstep(LAUNCH_BEAT - 0.11, CUT + 0.10, elapsed)
		game.sound.set_loop(game.sound.engine, "engine_loop", elapsed > 0.74, lerpf(-30.0, -14.0, surge))
	return elapsed >= DURATION

func camera(base: Transform2D, view: Rect2) -> Transform2D:
	if not sees_live_street():
		return base
	var zoom := base.x.length() * 1.27
	var point := Vector2(HordeRun.ANCHOR + 383.0, HordeRun.FLOOR - 118.0)
	var focus := view.position + view.size * Vector2(0.51, 0.53)
	var close := Transform2D(0.0, Vector2.ONE * zoom, 0.0, focus - point * zoom)
	var anchor := Vector2(HordeRun.ANCHOR, HordeRun.FLOOR)
	var screen_anchor := base * anchor
	var street_zoom := minf(base.x.length(), road_zoom_limit(view.end.x - screen_anchor.x))
	var street_view := Transform2D(0.0, Vector2.ONE * street_zoom, 0.0, screen_anchor - anchor * street_zoom)
	return close.interpolate_with(street_view, smoothstep(CUT + 0.13, DURATION - 0.22, elapsed))

func road_framing(run) -> float:
	var shot: Dictionary = run.city_cargo.visible_throw(run.world_px)
	if shot.is_empty():
		return 0.0
	return (1.0 - smoothstep(280.0, 710.0, float(shot.arrival))) * (1.0 - smoothstep(65.0, 530.0, -float(shot.departure)))

func road_zoom_limit(room_on_right: float) -> float:
	return (room_on_right - 33.0) / (Cargo.TRUCK_LEAD + Truck.WIDTH * 0.5)

func paint_road(game, canvas: Node2D) -> void:
	if not active:
		return
	if game.screen == SCREEN:
		if not sees_live_street():
			return
		var pull := smoothstep(CUT, DURATION, elapsed)
		var frame := roundi(lerpf(0.0, float(truck.throw_ready), smoothstep(CUT + 0.07, DURATION - 0.44, elapsed)))
		var foot := Vector2(HordeRun.ANCHOR + lerpf(390.0, Cargo.TRUCK_LEAD, pull), HordeRun.FLOOR)
		var profile: Dictionary = Cargo.PROFILES[0]
		truck.paint(game, canvas, Transform2D.IDENTITY, foot, elapsed, 291.0 + 221.0 * pull,
			1.0, 0.76, 0.0, 1.0, false, frame, float(profile.size), str(profile.item))
		return
	if not game.runner.story_course.get("tower_route", false):
		return
	var world: float = game.runner.world_px
	var shot: Dictionary = game.runner.city_cargo.visible_throw(world)
	if shot.is_empty():
		return
	var distance := float(shot.distance)
	var arrive := 0.0 if shot.first else smoothstep(340.0, Cargo.APPROACH, float(shot.arrival)) * 690.0
	var depart := smoothstep(30.0, Cargo.DEPARTURE, -float(shot.departure)) * 880.0
	var x := HordeRun.ANCHOR + Cargo.TRUCK_LEAD + arrive + depart
	var frame := truck.throw_release
	if shot.released:
		frame = roundi(lerpf(float(truck.throw_release), float(truck.throw_frames.size() - 1), smoothstep(0.0, 370.0, -distance)))
	elif shot.first:
		frame = floori(lerpf(float(truck.throw_ready), float(truck.throw_release), 1.0 - smoothstep(0.0, 300.0, distance)))
	else:
		frame = floori(lerpf(0.0, float(truck.throw_release), 1.0 - smoothstep(0.0, 720.0, distance)))
	var foot := Vector2(x, game.runner.ground_y(x))
	var time := DURATION + float(game.runner.elapsed)
	var chime := 1.0 - smoothstep(0.0, 140.0, Cargo.MIDNIGHT_CUE - distance) if shot.midnight and distance <= Cargo.MIDNIGHT_CUE else 0.0
	truck.paint(game, canvas, Transform2D.IDENTITY, foot, time, 512.0 + world + x - Cargo.TRUCK_LEAD,
		1.0, lerpf(0.76, 1.0, smoothstep(0.0, 400.0, depart)), 0.0, 1.0, shot.released,
		clampi(frame, 0, truck.throw_frames.size() - 1), float(shot.size), str(shot.item), bool(shot.midnight), chime)
	if not shot.released:
		paint_cue(game, foot + Vector2(-132.0, -237.0), str(shot.mode), 1.0 - smoothstep(270.0, 420.0, distance))

func paint_cargo(game, canvas: Node2D, e: Dictionary) -> void:
	var phase := str(e.city_cargo_phase)
	if phase in ["waiting", "blast"]:
		return
	var point := Vector2(e.x, e.y)
	var size: Vector2 = e.city_cargo_size
	var alpha := float(e.city_cargo_alpha)
	var floor_y: float = game.runner.city_cargo.support(game.runner, game.runner.world_px + point.x)
	if not is_inf(floor_y):
		var clearance := 0.0 if phase == "hound" else size.y * 0.5
		var altitude := maxf(0.0, floor_y - point.y - clearance)
		var shadow := lerpf(0.64, 0.23, smoothstep(0.0, 160.0, altitude)) * alpha
		var mist: Texture2D = game.scenery.cemetery_art.mist_texture()
		canvas.draw_texture_rect(mist, Rect2(point.x - size.x * 0.62, floor_y - 6.0, size.x * 1.24, 12.0),
			false, Color("121424", shadow))
		if phase == "bomb" and altitude < 84.0:
			var early_warning := 0.94 if e.city_cargo_mode == "clock" else 0.54
			var danger := 1.0 - smoothstep(0.12, early_warning, float(e.city_cargo_fuse_left))
			canvas.draw_set_transform(Vector2(point.x, floor_y - 5.0), 0.0, Vector2(1.0, 0.17))
			canvas.draw_circle(Vector2.ZERO, float(e.city_cargo_radius), Color("a6402f", danger * 0.22), true)
			canvas.draw_arc(Vector2.ZERO, float(e.city_cargo_radius), 0.0, TAU, 48, Color("ff9059", danger * 0.85), 3.0, true)
			canvas.draw_set_transform(Vector2.ZERO)
	match phase:
		"crate", "hatch", "opened":
			var opening := 0.0
			if phase == "hatch":
				opening = smoothstep(0.0, Cargo.HATCH_TIME, float(e.city_cargo_age))
			elif phase == "opened":
				opening = 1.0
			truck.crate(game, canvas, Transform2D.IDENTITY, point, size.y, float(e.city_cargo_angle),
				str(e.city_cargo_item), alpha, opening)
		"bomb":
			var clock: bool = e.city_cargo_mode == "clock"
			var danger := 1.0 - smoothstep(0.0, 1.28 if clock else 0.72, float(e.city_cargo_fuse_left))
			if clock:
				var rotation := sin(float(e.city_cargo_angle)) * 0.25 if e.city_cargo_grounded else float(e.city_cargo_angle)
				truck.midnight_art.bomb(canvas, Transform2D.IDENTITY, point, size.y, rotation, float(game.runner.elapsed), danger)
				var count := int(e.city_cargo_count)
				var label := "1  •  PULE" if count == 1 else str(count)
				paint_label(game, point - Vector2(0.0, size.y * 1.0), label, 25, Color("ffe09b"))
				return
			CargoArt.bomb(canvas, game.art.props[0], Transform2D.IDENTITY, point, size.y,
				float(e.city_cargo_angle), float(game.runner.elapsed), danger)
		"content":
			CargoArt.paint(canvas, e)
		"hound":
			var age := float(e.city_cargo_age)
			truck.midnight_art.hound(canvas, point, size.y, age, float(e.get("city_hound_bite_at", -1.0)))
			if point.x < HordeRun.ANCHOR + 96.0:
				var visible_x := maxf(point.x, game.scenery.view_left + 100.0)
				paint_label(game, Vector2(visible_x, point.y - size.y - 10.0), "CÃO DE CORDA • PULE", 18, Color("ffc378"))
	if phase in ["crate", "bomb"]:
		var fade := 1.0 - smoothstep(0.28, 0.58, float(e.city_cargo_age))
		paint_cue(game, point - Vector2(0.0, size.y * 0.66 + 16.0), str(e.city_cargo_mode), fade)

func paint_cue(game, at: Vector2, mode: String, opacity: float) -> void:
	if opacity <= 0.0:
		return
	var label := "PULE"
	var tint := Color("ffe1a0", opacity)
	match mode:
		"under":
			label = "POR BAIXO"
			tint = Color("b2edf1", opacity)
		"fuse":
			label = "PULE A BOMBA"
			tint = Color("ffac73", opacity)
		"clock":
			label = "BOMBA DE PAVIO"
			tint = Color("ffcd88", opacity)
	paint_label(game, at, label, 18, tint)

func paint_label(game, at: Vector2, label: String, pixels: int, tint: Color) -> void:
	var font: Font = game.art.title_font
	var left := at - Vector2(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, pixels).x * 0.5, 0.0)
	var canvas: Node2D = game.paint_target
	canvas.draw_string_outline(font, left, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, pixels, 3, Color("1c112b", tint.a))
	canvas.draw_string(font, left, label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, pixels, tint)

func horde_shot() -> bool:
	return (elapsed >= 1.08 and elapsed < SHOUT_CUT) or (elapsed >= REPLY_CUT and elapsed < PEDAGIO_CUT)

func horde_foot() -> Vector2:
	var approach := clampf(elapsed / LAUNCH_BEAT, 0.0, 1.0)
	var chase := smoothstep(LAUNCH_BEAT, CUT, elapsed)
	return Vector2(lerpf(685.0, 967.0, approach) + chase * 74.0, STREET_FOOT.y + 5.0)

func photo_pose() -> float:
	if elapsed < SHOUT_CUT:
		return lerpf(0.04, SHOUT_FIRST_POSE, smoothstep(0.38, 3.9, elapsed))
	if elapsed < REPLY_CUT:
		var shout := inverse_lerp(SHOUT_CUT, REPLY_CUT, elapsed)
		return lerpf(SHOUT_FIRST_POSE, SHOUT_LAST_POSE, shout)
	return lerpf(SHOUT_LAST_POSE, 3.86, smoothstep(REPLY_CUT, CUT, elapsed))

func photo_camera(view: Rect2, foot: Vector2, surge: float) -> Transform2D:
	var fit := maxf(view.size.x / FILM_SIZE.x, view.size.y / FILM_SIZE.y)
	var focus: Vector2
	var zoom: float
	if horde_shot():
		var reply := elapsed >= REPLY_CUT
		focus = horde_foot() + Vector2(-58.0, -79.0)
		zoom = fit * (2.31 if reply else lerpf(1.98, 2.29, smoothstep(1.08, SHOUT_CUT, elapsed)))
	elif elapsed < 1.08:
		focus = foot + Vector2(63.0, -88.0)
		zoom = fit * lerpf(1.42, 1.57, smoothstep(0.0, 1.08, elapsed))
	else:
		var lean := smoothstep(SHOUT_CUT, REPLY_CUT, elapsed)
		focus = foot + Vector2(-89.0 + lean * 23.0, -124.0)
		zoom = fit * lerpf(2.70 + lean * 0.07, 1.46, surge)
	var jolt := sin(elapsed * 59.0) * sin(PI * surge) * 3.6
	var offset := view.get_center() - focus * zoom + Vector2(jolt, -jolt * 0.7)
	offset = offset.clamp(view.end - street.get_size() * zoom, view.position)
	return Transform2D(0.0, Vector2.ONE * zoom, 0.0, offset)

func paint(game) -> void:
	var view: Rect2 = game.full_rect()
	var canvas: Node2D = game.paint_target
	if not sees_live_street():
		var surge := smoothstep(LAUNCH_BEAT, CUT, elapsed)
		var foot := STREET_FOOT + Vector2(176.0 * surge, 0.0)
		var shot := photo_camera(view, foot, surge)
		var headlight := smoothstep(0.50, 0.78, elapsed)
		var lamps := headlight * (0.90 + sin(elapsed * 28.0) * (1.0 - smoothstep(0.75, 1.30, elapsed)) * 0.22)
		canvas.draw_rect(view, INK)
		canvas.draw_set_transform_matrix(shot)
		canvas.draw_texture_rect(street, Rect2(Vector2.ZERO, street.get_size()), false, Color("646378"))
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
		paint_fog(game, canvas, shot)
		paint_pursuers(game, canvas, shot)
		truck.paint(game, canvas, shot, foot, elapsed, foot.x - STREET_FOOT.x, lamps, surge,
			photo_pose(), smoothstep(REPLY_CUT + 0.37, LAUNCH_BEAT + 0.12, elapsed), false)
		paint_rain(canvas, view, lamps, 1.0)
	else:
		paint_rain(canvas, view, 0.0, 1.0 - smoothstep(CUT + 0.62, DURATION, elapsed))
	var dark := 1.0 - smoothstep(0.03, 0.55, elapsed)
	var cut := smoothstep(CUT - 0.22, CUT, elapsed) * (1.0 - smoothstep(CUT, CUT + 0.33, elapsed))
	canvas.draw_rect(view, Color(INK, maxf(dark, cut) * 0.98))
	paint_titles(game, canvas, view)

func paint_pursuers(game, canvas: Node2D, shot: Transform2D) -> void:
	var scale := shot.x.length()
	var lead := horde_foot()
	var mist: Texture2D = game.scenery.cemetery_art.mist_texture()
	# The two leading silhouettes carry the exchange from the city arrival.
	for i in range(2, -1, -1):
		var ground := lead + Vector2(-i * 65.0, 3.0 * i)
		var kind := 1 if i == 0 else 0
		truck.part(canvas, shot, mist, ground + Vector2(0, 1.5), Vector2(66, 14), 0.0, Color("101222", 0.86))
		game.actor.paint(canvas, kind, shot * ground, (116.0 - i * 4.0) * scale,
			elapsed * 1.85 + i * 0.22, "run", elapsed, 0, Color("b8b8da"))

func paint_fog(game, canvas: Node2D, shot: Transform2D) -> void:
	var mist: Texture2D = game.scenery.cemetery_art.mist_texture()
	for i in 5:
		var x := 591.0 + i * 242.0 + sin(elapsed * 0.73 + i * 0.82) * 46.0
		var center := Vector2(x, 568.0 + float(i % 3) * 12.0)
		truck.part(canvas, shot, mist, center, Vector2(348.0 + float(i % 2) * 149, 32.0),
			0.0, Color("899cba", 0.12 + i % 2 * 0.04))

func paint_rain(canvas: Node2D, view: Rect2, lamps: float, opacity: float) -> void:
	for i in 44:
		var x := fposmod(i * 91.7 - elapsed * (62.0 + i % 7 * 8.0), view.size.x + 41.0)
		var y := fposmod(i * 129.4 + elapsed * (361.0 + i % 4 * 23.0), view.size.y + 30.0)
		var point := view.position + Vector2(x - 21.0, y - 14.0)
		var patter := 0.12 + float(i % 5) * 0.013 + lamps * 0.057
		canvas.draw_line(point, point + Vector2(-4.3, 13.0 + float(i % 3) * 3.0),
			Color("adc7e4", patter * opacity), 1.0, true)

func paint_titles(game, canvas: Node2D, view: Rect2) -> void:
	var fit := minf(view.size.x / FILM_SIZE.x, view.size.y / FILM_SIZE.y)
	var matte := smoothstep(0.0, 0.3, elapsed) * (1.0 - smoothstep(DURATION - 1.05, DURATION, elapsed))
	canvas.draw_rect(Rect2(view.position, Vector2(view.size.x, 46.0 * fit * matte)), INK)
	canvas.draw_rect(Rect2(view.position.x, view.end.y - 112.0 * fit * matte,
		view.size.x, 112.0 * fit * matte), INK)

	var title := smoothstep(0.34, 0.73, elapsed) * (1.0 - smoothstep(1.48, 2.10, elapsed))
	if title > 0.006:
		center_at(canvas, TITLE, "Cidade em Caos", Vector2(view.get_center().x, view.position.y + 35.0 * fit),
			roundi(25.0 * fit), Color(GOLD, title))

	for cue in DIALOGUE:
		var from: float = cue[0]
		var to: float = cue[1]
		var opacity := smoothstep(from - 0.07, from + 0.11, elapsed) * (1.0 - smoothstep(to - 0.16, to, elapsed))
		if opacity <= 0.006:
			continue
		var lines: PackedStringArray = String(cue[3]).split("\n")
		var line_y := view.end.y - (17.0 + (lines.size() - 1) * 29.0) * fit
		center_at(canvas, TITLE, str(cue[2]), Vector2(view.get_center().x, line_y - 33.0 * fit),
			maxi(15, roundi(16.0 * fit)), Color(cue[4], opacity))
		for line in lines:
			center_at(canvas, CAPTION, line, Vector2(view.get_center().x, line_y),
				maxi(19, roundi(28.0 * fit)), Color(CREAM, opacity))
			line_y += 29.0 * fit

	var stage := smoothstep(CUT + 0.24, CUT + 0.75, elapsed) * (1.0 - smoothstep(DURATION - 0.64, DURATION, elapsed))
	if stage > 0.006:
		letter(canvas, TITLE, "A Rua Sem Luz", view.position + Vector2(49.0, 105.0) * fit,
			roundi(34.0 * fit), Color(GOLD, stage))
	var skip_button := Rect2(view.end.x - 118.0, view.position.y + 7.0, 98.0, 32.0)
	if elapsed < DURATION - 0.84:
		game.home_menu.slab(game, skip_button, Color("221a2a", 0.89), Color("9a8073", 0.80), 6.0, 1.0)
		game.text("PULAR", skip_button.get_center() + Vector2(0.0, 5.0), 14, CREAM, true, true)
		game.home_menu.register(game, skip_button.grow(6.0), "city_chase_skip")

func center_at(canvas: Node2D, font: Font, value: String, center: Vector2, size: int, tint: Color) -> void:
	var width := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	letter(canvas, font, value, center - Vector2(width * 0.5, 0.0), size, tint)

func letter(canvas: Node2D, font: Font, value: String, pos: Vector2, size: int, tint: Color) -> void:
	canvas.draw_string_outline(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(INK, tint.a))
	canvas.draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, tint)
