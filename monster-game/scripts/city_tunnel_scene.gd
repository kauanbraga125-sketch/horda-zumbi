extends RefCounted

const Course = preload("res://scripts/city_story_course.gd")
const Visuals = preload("res://scripts/city_tunnel_scene_art.gd")
const ART := "historia/ultima-badalada/"
const SCREEN := "city_tunnel_scene"
const MUSIC := "arrival_city"
const FILM := Vector2(1280.0, 720.0)
const INK := Color("080b15")
const CREAM := Color("fff0dc")
const AMBER := Color("ffc890")
const TITLE := preload("res://assets/fonts/Cinzel-Variable.ttf")
const CAPTION := preload("res://assets/fonts/Lora-Variable.ttf")
const ENTRANCE_TIME := 11.02
const REVEAL_TIME := 12.10
const ORDER := 0.41
const ANSWER := 4.56
const CONTACT := 7.32
const WIDE := 7.61
const MOTOR := 7.71
const PACK_START := 475.0
const PACK_SPEED := 505.0
const PACK_WIDTH := 365.0
const LAST_STEP := 1009.0
const GATE_DOWN := 9.68
const BELL := 0.84
const WINDOW_LIGHT := 1.66
const LIA_CLOSE := 3.63
const RADIO_CLOSE := 6.88
const ECHO := 9.46
const ECHO_LINE := "Pai? Tá tão escuro aqui..."
const LIA := Color("ffd39a")
const RADIO := Color("99d9e3")
const PARTS := ["ordem", "eco_lia", "controle", "vidro", "ferrolho"]
const ENTRANCE_LINES := [
	[ORDER, 2.75, "Rádio", "Feche o túnel e eu solto sua filha.", RADIO],
	[2.83, 4.48, "Vigia", "Quero ouvir a Lia.", AMBER],
	[ANSWER, 6.65, "Lia  ·  rádio", ECHO_LINE, RADIO],
	[6.72, 8.55, "Vigia", "Vocês não vão passar!", AMBER],
]
const REVEAL_LINES := [
	[1.8, 3.54, "Voz na torre", "Ei! Aqui em cima!", LIA],
	[LIA_CLOSE + 0.05, 6.78, "Lia", "Avisem meu pai! Aquela voz não é minha!", LIA],
	[RADIO_CLOSE + 0.03, 9.16, "Lia", "Cortaram os fios ontem.", LIA],
	[ECHO, 11.72, "Rádio", ECHO_LINE, RADIO],
]
const ENTRANCE_CUES := [
	[0.08, "car_approach_1", -21.0],
	[ORDER, "torre_ordem", -10.0],
	[2.86, "civil_new_2", -15.0],
	[ANSWER, "torre_eco_lia", -9.0],
	[6.76, "civil_new_4", -14.0],
	[CONTACT, "torre_controle", -7.0],
	[MOTOR, "sewer_gate", -16.0],
	[8.53, "land", -22.0],
	[GATE_DOWN, "torre_ferrolho", -5.0],
	[GATE_DOWN + 0.12, "metal_push", -18.0],
]
const REVEAL_CUES := [
	[0.23, "land", -22.0],
	[BELL, "chapel_bell", -9.0],
	[WINDOW_LIGHT, "torre_vidro", -9.0],
	[LIA_CLOSE, "bone_clack", -26.0],
	[RADIO_CLOSE, "metal_push", -28.0],
	[ECHO, "torre_eco_lia", -9.0],
]

var entrance: Texture2D
var guard: Texture2D
var grille: Texture2D
var plaza: Texture2D
var lia: Texture2D
var radio: Texture2D
var cast: Array[Dictionary] = []
var elapsed := 0.0
var revealing := false
var entrance_played := false
var street_signal_at := -1.0

func reset() -> void:
	cast.clear()
	elapsed = 0.0
	revealing = false
	entrance_played = false
	street_signal_at = -1.0

func enter(game, number: int) -> bool:
	if entrance_played or number != Course.TOWER_EXIT or not game.runner.story_course.get("tower_route", false):
		return false
	if game.runner.dead or not game.city_chase.truck.ready():
		return false
	if entrance == null:
		var art = game.scenery.cemetery_art
		entrance = art.landscape(ART + "entrada-do-tunel")
		guard = art.landscape(ART + "vigia-controle")
		grille = art.landscape(ART + "grade-do-sino")
	if entrance == null or guard == null or grille == null:
		return false
	entrance_played = begin(game, false)
	return entrance_played

func reveal(game) -> bool:
	if not game.runner.story_course.get("tower_route", false) or game.runner.completed_tunnels != Course.TOWER_EXIT:
		return false
	if plaza == null:
		plaza = game.scenery.cemetery_art.landscape(ART + "praca-da-torre")
		lia = game.scenery.cemetery_art.landscape(ART + "lia-na-torre")
		radio = game.scenery.cemetery_art.landscape(ART + "radio-partido")
	return plaza != null and lia != null and radio != null and begin(game, true)

func begin(game, at_exit: bool) -> bool:
	cast.clear()
	var run: HordeRun = game.runner
	for member: Dictionary in run.members:
		if member.falling or member.get("agourinho_hidden", false):
			continue
		var kind := int(member.kind)
		cast.append({"kind": kind, "id": member.id, "rank": member.formation_rank,
			"phase": member.run_phase, "wear": run.cosmetics_for(member, kind)})
	cast.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.rank) < int(b.rank))
	if cast.is_empty():
		return false
	if not game.sound.clips.has(MUSIC):
		game.sound.clips[MUSIC] = AudioStreamOggVorbis.load_from_file("res://assets/audio/cemiterio/chegada-cidade.ogg")
	for clip in PARTS:
		load_cue(game.sound, clip)
	elapsed = 0.0
	revealing = at_exit
	return true

func load_cue(sound, clip: String) -> void:
	var key := "torre_" + clip
	if not sound.clips.has(key):
		var bytes := FileAccess.get_file_as_bytes("res://assets/audio/torre/" + clip + ".bin")
		sound.clips[key] = AudioStreamOggVorbis.load_from_buffer(bytes)

func street_signal(game) -> void:
	var run: HordeRun = game.runner
	if street_signal_at >= 0.0 or int(run.story_course.get("city_stage", -1)) != Course.AVENUE:
		return
	if run.cars < int(run.story_course.target):
		return
	# This stage can also be loaded directly from a checkpoint.
	street_signal_at = run.elapsed
	load_cue(game.sound, "eco_lia")
	game.sound.play("torre_eco_lia", -11.0)

func duration() -> float:
	return REVEAL_TIME if revealing else ENTRANCE_TIME

func skip() -> void:
	elapsed = duration()

func update(game, dt: float) -> bool:
	var last := elapsed
	elapsed = minf(elapsed + dt, duration())
	for cue in REVEAL_CUES if revealing else ENTRANCE_CUES:
		if last < float(cue[0]) and elapsed >= float(cue[0]):
			game.sound.play(str(cue[1]), float(cue[2]))
	if not revealing and game.sound.enabled:
		var drive := 1.0 - smoothstep(0.28, 0.87, elapsed)
		game.sound.set_loop(game.sound.engine, "engine_loop", elapsed < GATE_DOWN,
			lerpf(-34.0, -19.0, drive))
	return elapsed >= duration()

func paint_passage(game) -> void:
	var run: HordeRun = game.runner
	if not run.story_course.get("tower_route", false) or run.entered_tunnels != Course.TOWER_EXIT or not run.inside_tunnel():
		return
	var tunnel: Dictionary = run.tunnels.back()
	var mouth := HordeRun.ANCHOR + float(tunnel.entry) - float(run.world_px)
	var right := minf(float(game.scenery.view_right), mouth + float(tunnel.length))
	var left := maxf(float(game.scenery.view_left), mouth)
	var canvas: Node2D = game.paint_target
	var mist: Texture2D = game.scenery.cemetery_art.mist_texture()
	var ground := HordeRun.FLOOR
	for i in range(1, floori(float(tunnel.length) / 340.0) + 1):
		var x := mouth + i * 340.0
		if x < left + 80.0 or x > right - 80.0:
			continue
		var wick := 0.66 + 0.21 * sin(game.ui_time * 6.0 + i * 3.0)
		var beam := PackedVector2Array([Vector2(x - 9.0, 205.0), Vector2(x + 9.0, 205.0),
			Vector2(x + 75.0, ground), Vector2(x - 75.0, ground)])
		canvas.draw_colored_polygon(beam, Color("f7bd8b", wick * 0.07))
		canvas.draw_texture_rect(mist, Rect2(x - 63.0, ground - 18.0, 126.0, 39.0),
			false, Color("ffc495", wick * 0.24))
		var life := fposmod(game.ui_time * 0.81 + i * 0.37, 1.0)
		Visuals.ripple(canvas, Vector2(x + 21.0, ground + 14.0), 2.0 + life * 31.0,
			Color("acceda", (1.0 - life) * 0.27))

func truck_foot() -> Vector2:
	var brake := 1.0 - pow(1.0 - clampf(elapsed / 1.13, 0.0, 1.0), 2.0)
	var spring := maxf(0.0, elapsed - 0.93)
	var y := 640.0 + sin(spring * 18.0) * exp(-spring * 5.0) * 5.0
	return Vector2(lerpf(168.0, 421.0, brake), y)

func camera(view: Rect2) -> Transform2D:
	var focus: Vector2
	var zoom: float
	var shake := 0.0
	if not revealing:
		if elapsed < 2.77:
			var approach := smoothstep(0.0, 2.79, elapsed)
			zoom = lerpf(1.46, 2.33, approach)
			focus = truck_foot() + Vector2(lerpf(220.0, -34.0, approach), -118.0)
		elif elapsed < WIDE:
			var push := smoothstep(2.77, CONTACT, elapsed)
			zoom = lerpf(3.02, 3.53, push)
			focus = truck_foot() + Vector2(lerpf(-92.0, -80.0, push), -131.0)
		else:
			var chase := smoothstep(WIDE, GATE_DOWN + 0.39, elapsed)
			zoom = lerpf(1.055, 1.45, smoothstep(WIDE + 0.91, GATE_DOWN + 0.44, elapsed))
			focus = Vector2(lerpf(665, 890, chase), lerpf(381, 395, chase) + sin(PI * chase) * 15.0)
			shake = impact(GATE_DOWN, 0.32)
	elif elapsed < LIA_CLOSE:
		var approach := smoothstep(1.30, LIA_CLOSE + 0.36, elapsed)
		zoom = lerpf(1.025, 2.17, approach)
		focus = Vector2(lerpf(644, 945, approach), lerpf(365, 344, approach))
		shake = impact(BELL, 0.41) * 0.28
	elif elapsed < RADIO_CLOSE:
		var push := smoothstep(LIA_CLOSE, RADIO_CLOSE, elapsed)
		zoom = lerpf(1.008, 1.135, push)
		focus = Vector2(lerpf(640, 697, push), lerpf(360, 323, push))
	else:
		var pull := smoothstep(RADIO_CLOSE, ECHO, elapsed)
		var jolt := impact(ECHO, 0.20)
		zoom = lerpf(1.015, 1.0, pull) + 0.009 * jolt
		focus = Vector2(622.0 + 18.0 * pull, 375.0 - 15.0 * pull)
		shake = jolt * 0.38
	var scale := minf(view.size.x / FILM.x, view.size.y / FILM.y) * zoom
	var edge := FILM * (0.5 / zoom)
	focus = focus.clamp(edge, FILM - edge)
	var at := view.get_center() - focus * scale
	if revealing and elapsed >= RADIO_CLOSE:
		# Expose the two severed ends above the lower matte.
		at.y -= 42.0 * scale
	at += Vector2(sin(elapsed * 66.0) * 4.2, sin(elapsed * 87.0) * 5.5) * shake
	return Transform2D(0.0, Vector2.ONE * scale, 0.0, at)

func paint(game) -> void:
	var canvas: Node2D = game.paint_target
	var view: Rect2 = game.full_rect()
	var mist: Texture2D = game.scenery.cemetery_art.mist_texture()
	var shot := camera(view)
	canvas.draw_rect(view, INK)
	canvas.draw_set_transform_matrix(shot)
	if revealing and elapsed >= LIA_CLOSE:
		var insert := elapsed >= RADIO_CLOSE
		canvas.draw_texture_rect(radio if insert else lia, Rect2(Vector2.ZERO, FILM), false)
		Visuals.window_shot(canvas, mist, elapsed, insert, elapsed - ECHO)
	else:
		canvas.draw_texture_rect(plaza if revealing else entrance, Rect2(Vector2.ZERO, FILM), false)
		Visuals.fog(canvas, mist, elapsed, revealing)
		if revealing:
			Visuals.tower(canvas, mist, elapsed, WINDOW_LIGHT, BELL)
		else:
			Visuals.receiver(canvas, mist, elapsed - CONTACT - 0.11, elapsed >= GATE_DOWN)
			paint_truck(game, canvas, shot)
		if revealing or elapsed >= WIDE:
			canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
			paint_cast(game, canvas, shot, mist)
		canvas.draw_set_transform_matrix(shot)
		if not revealing:
			Visuals.gate(canvas, mist, grille, elapsed, MOTOR, GATE_DOWN)
		Visuals.rain(canvas, elapsed, revealing)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	paint_overlay(game, canvas, view)

func paint_truck(game, canvas: Node2D, shot: Transform2D) -> void:
	var foot := truck_foot()
	var lamps := lerpf(1.0, 0.23, smoothstep(GATE_DOWN, GATE_DOWN + 0.34, elapsed))
	var throttle := lerpf(0.86, 0.08, smoothstep(0.0, 1.18, elapsed))
	var truck = game.city_chase.truck
	var mist: Texture2D = game.scenery.cemetery_art.mist_texture()
	var clock_progress := smoothstep(ANSWER - 0.24, CONTACT, elapsed)
	truck.paint(game, canvas, shot, foot, elapsed, foot.x, lamps, throttle, 0.0, 1.0, true,
		-1, truck.CARRIED_CRATE_HEIGHT, "", true, clock_progress, paint_guard.bind(mist))

func paint_guard(canvas: Node2D, cab: Transform2D, rail: Rect2, mist: Texture2D) -> void:
	var power := maxf(Visuals.transmission(elapsed - ORDER), Visuals.transmission(elapsed - ANSWER))
	Visuals.guard(canvas, cab, rail, guard, mist, elapsed - CONTACT, power)

func paint_cast(game, canvas: Node2D, shot: Transform2D, mist: Texture2D) -> void:
	var row_count := clampi(ceili(cast.size() / 7.0), 1, 3)
	var columns := ceili(cast.size() / float(row_count))
	var span := 299.0 if revealing else PACK_WIDTH
	var spacing := minf(68.0, span / maxf(1.0, float(columns - 1)))
	for row in row_count:
		for i in range(cast.size() - 1, -1, -1):
			if i % row_count != row:
				continue
			var figure: Dictionary = cast[i]
			var offset := floorf(float(i) / row_count) * spacing
			var stride := float(figure.phase) + elapsed * 1.92 + i * 0.171
			var foot: Vector2
			var height: float
			var opacity: float
			var state := "run"
			if revealing:
				var pace := smoothstep(0.0, 2.05 + offset * 0.0014, elapsed)
				foot = Vector2(-88.0 + 706.0 * pace - offset - row * 23.0, 633.0 + row * 10.0)
				height = 79.0 + row * 8.0
				opacity = smoothstep(-45.0, 65.0, foot.x)
				if pace > 0.97:
					state = "idle"
			else:
				var x := PACK_START + PACK_SPEED * (elapsed - WIDE) - offset - row * 22.0
				var depth := smoothstep(817.0, 973.0, x)
				foot = Vector2(x, lerpf(623.0 + row * 10.0, 579.0 + row * 4.0, depth))
				height = lerpf(105.0 + row * 9.0, 63.0, depth)
				opacity = 1.0 - smoothstep(941.0, LAST_STEP, x)
			if opacity < 0.01:
				continue
			var screen_foot := shot * foot
			var image_scale := shot.x.length()
			var shadow := Vector2(height * 0.75, 14.0) * image_scale
			canvas.draw_texture_rect(mist, Rect2(screen_foot - shadow * 0.5, shadow), false, Color("080819", opacity * 0.75))
			var tint := Color("adbed6") if revealing else Color("ded0c7").lerp(Color("8593a9"), smoothstep(815.0, LAST_STEP, foot.x))
			tint = tint.darkened((row_count - 1 - row) * 0.115)
			tint.a = opacity
			game.actor.paint(canvas, figure.kind, screen_foot, height * image_scale, stride, state,
				elapsed, 0, tint, false, 1.0, true, -1.0, 0.0, figure.wear)

func paint_overlay(game, canvas: Node2D, view: Rect2) -> void:
	var size := FILM * minf(view.size.x / FILM.x, view.size.y / FILM.y)
	var screen := Rect2(view.get_center() - size * 0.5, size)
	var pad := screen.position - view.position
	if pad.x > 0.01:
		canvas.draw_rect(Rect2(view.position, Vector2(pad.x, view.size.y)), INK)
		canvas.draw_rect(Rect2(Vector2(screen.end.x, view.position.y), Vector2(pad.x, view.size.y)), INK)
	var bottom := screen.end.y - 44.0
	canvas.draw_rect(Rect2(view.position, Vector2(view.size.x, pad.y + 38.0)), INK)
	canvas.draw_rect(Rect2(Vector2(view.position.x, bottom), Vector2(view.size.x, pad.y + 44.0)), INK)
	for line in REVEAL_LINES if revealing else ENTRANCE_LINES:
		if elapsed < line[0] or elapsed > line[1]:
			continue
		var alpha := smoothstep(line[0], line[0] + 0.09, elapsed) * (1.0 - smoothstep(line[1] - 0.09, line[1], elapsed))
		var floor_y := bottom - 8.0
		var x := view.get_center().x
		for i in 18:
			var a := pow(float(i + 1) / 18.0, 1.65) * 0.97 * alpha
			canvas.draw_rect(Rect2(screen.position.x, bottom - 126.0 + 7.0 * i, size.x, 7.1), Color(INK, a))
		var tint := Color(line[4], alpha)
		var name := str(line[2]).to_upper()
		centered(canvas, TITLE, name, Vector2(x, floor_y - 41), 21, tint)
		var w := TITLE.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x * 0.5 + 15
		for side in [-1, 1]:
			var point := Vector2(x + side * w, floor_y - 48)
			canvas.draw_line(point, point + Vector2(52 * side, 0), Color(tint, alpha * 0.60), 1.0)
			canvas.draw_circle(point, 2.1, tint)
		centered(canvas, CAPTION, str(line[3]), Vector2(x, floor_y), 32, Color(CREAM, alpha))
		break
	var start_fade := 1.0 - smoothstep(0.0, 0.28 if not revealing else 0.46, elapsed)
	var end_fade := smoothstep(duration() - 0.36, duration(), elapsed)
	canvas.draw_rect(view, Color(INK, maxf(start_fade, end_fade)))
	if elapsed > 0.16 and elapsed < duration() - 0.35:
		var button := Rect2(screen.end.x - 122.0, screen.position.y + 4.0, 102.0, 31.0)
		game.home_menu.slab(game, button, Color("151b28", 0.94), Color("8d7f77", 0.83), 7.0, 1.0)
		game.text("PULAR", button.get_center() + Vector2(0.0, 5.0), 15, CREAM, true, true)
		game.home_menu.register(game, button.grow(6.0), "city_tunnel_skip")

func centered(canvas: Node2D, font: Font, words: String, anchor: Vector2, pixels: int, color: Color) -> void:
	var origin := anchor - Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x * 0.5, 0)
	canvas.draw_string_outline(font, origin, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, 4, Color(INK, color.a))
	canvas.draw_string(font, origin, words, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels, color)

func impact(at: float, length: float) -> float:
	return 0.0 if elapsed < at else 1.0 - smoothstep(0.0, length, elapsed - at)
