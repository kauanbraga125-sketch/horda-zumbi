extends RefCounted

const Truck = preload("res://scripts/city_chase_truck.gd")
const TITLE = preload("res://assets/fonts/Cinzel-Variable.ttf")
const CAPTION = preload("res://assets/fonts/Lora-Variable.ttf")
const SCREEN := "city_chase_scene"
const MUSIC := "arrival_city"
const REVISION := 3
const SHOUT_CUT := 4.44
const REPLY_CUT := 6.99
const PEDAGIO_CUT := 8.59
const CUT := 10.36
const DURATION := 13.02
const SHOUT_FIRST_POSE := 0.79
const SHOUT_LAST_POSE := 2.52
const LAUNCH_BEAT := CUT - 0.79
const HANDOFF_LEAD := 658.0
const RELEASE_DISTANCE := 476.0
const THROW_SPAN := 218.0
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
var crate_id := -1
var crate_x := 0.0

func prepare(game, opening: bool) -> bool:
	active = false
	crate_id = -1
	elapsed = DURATION
	if not game.runner.story_course.get("tower_route", false):
		return false
	if not truck.load_art(game.scenery.cemetery_art):
		return false
	for entity: Dictionary in game.runner.entities:
		if entity.kind == "crate" and (crate_id < 0 or float(entity.x) < crate_x):
			crate_x = float(entity.x)
			crate_id = int(entity.id)
	if crate_id < 0:
		return false
	active = true
	if not opening:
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

func distance_to_crate(world: float) -> float:
	return crate_x - world - HordeRun.ANCHOR

func hides_crate(run: HordeRun, entity: Dictionary) -> bool:
	return active and int(entity.id) == crate_id and distance_to_crate(run.world_px) > RELEASE_DISTANCE - THROW_SPAN

func update_run(game, previous: float) -> void:
	if not active:
		return
	var before := distance_to_crate(previous)
	var after := distance_to_crate(game.runner.world_px)
	if before > RELEASE_DISTANCE and after <= RELEASE_DISTANCE:
		game.sound.play("metal_push", -15.0)
	var landed := RELEASE_DISTANCE - THROW_SPAN
	if before > landed and after <= landed:
		game.sound.play("bone_clack", -12.0)
		var point := Vector2(crate_x - game.runner.world_px, HordeRun.FLOOR - 9.0)
		game.effects.spark(point, Color("d4a57a"), 7)

func camera(base: Transform2D, view: Rect2) -> Transform2D:
	if not sees_live_street():
		return base
	var zoom := base.x.length() * 1.27
	var point := Vector2(HordeRun.ANCHOR + 383.0, HordeRun.FLOOR - 118.0)
	var focus := view.position + view.size * Vector2(0.51, 0.53)
	var close := Transform2D(0.0, Vector2.ONE * zoom, 0.0, focus - point * zoom)
	return close.interpolate_with(base, smoothstep(CUT + 0.13, DURATION - 0.22, elapsed))

func paint_road(game, canvas: Node2D) -> void:
	if not active:
		return
	if game.screen == SCREEN:
		if not sees_live_street():
			return
		var pull := smoothstep(CUT, DURATION, elapsed)
		var pose := lerpf(3.86, 5.30, smoothstep(CUT + 0.12, DURATION - 0.52, elapsed))
		var foot := Vector2(HordeRun.ANCHOR + lerpf(390.0, HANDOFF_LEAD, pull), HordeRun.FLOOR)
		truck.paint(game, canvas, Transform2D.IDENTITY, foot, elapsed, 291.0 + 221.0 * pull,
			1.0, 0.76, pose, 1.0, false)
		return
	if not game.runner.story_course.get("tower_route", false):
		return
	var world: float = game.runner.world_px
	var distance := distance_to_crate(world)
	var progress := clampf((RELEASE_DISTANCE - distance) / THROW_SPAN, 0.0, 1.0)
	var depart := maxf(0.0, RELEASE_DISTANCE - distance - 62.0)
	if depart >= 1380.0:
		return
	var foot := Vector2(HordeRun.ANCHOR + HANDOFF_LEAD + depart * 0.72, HordeRun.FLOOR)
	var time := DURATION + float(game.runner.elapsed)
	var windup := 1.0 - smoothstep(RELEASE_DISTANCE, RELEASE_DISTANCE + 208.0, distance)
	var ready := 5.30 + (1.0 - cos(float(game.runner.elapsed) * 3.8)) * 0.27
	var pose := lerpf(ready, Truck.RELEASE_POSE, windup)
	if progress > 0.0:
		pose = lerpf(Truck.RELEASE_POSE, 7.75, clampf((RELEASE_DISTANCE - distance) / 390.0, 0.0, 1.0))
	truck.paint(game, canvas, Transform2D.IDENTITY, foot, time, 512.0 + world + depart * 0.72,
		1.0, lerpf(0.77, 1.0, smoothstep(0.0, 399.0, depart)), pose, 1.0, progress > 0.0)
	if progress > 0.0 and progress < 1.0:
		paint_throw(game, canvas, world, progress)

func paint_throw(game, canvas: Node2D, world: float, progress: float) -> void:
	var release_world := crate_x - HordeRun.ANCHOR - RELEASE_DISTANCE
	var release := truck.throw_origin(Vector2(HordeRun.ANCHOR + HANDOFF_LEAD, HordeRun.FLOOR))
	var ground := Vector2(crate_x - world, HordeRun.FLOOR - 36.0)
	var point := Vector2(release.x + release_world - world, release.y).lerp(ground, progress)
	point.y -= sin(PI * progress) * 76.0
	var mist: Texture2D = game.scenery.cemetery_art.mist_texture()
	canvas.draw_texture_rect(mist, Rect2(ground - Vector2(35.0, -31.0), Vector2(70.0, 11.0)),
		false, Color("15171f", lerpf(0.42, 0.83, progress)))
	var crate_size: float = lerpf(Truck.CARRIED_CRATE_HEIGHT, 72.0, progress)
	truck.crate(game, canvas, Transform2D.IDENTITY, point, crate_size, -TAU * progress + 0.012)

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
