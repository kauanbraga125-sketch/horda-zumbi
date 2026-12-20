extends RefCounted

const FX = preload("res://scripts/city_arrival_fx.gd")
const Fire = preload("res://scripts/city_arrival_fire.gd")
const Cameos = preload("res://scripts/city_arrival_cameos.gd")
const CivilianArt = preload("res://scripts/sewer_art.gd")
const TITLE_FONT = preload("res://assets/fonts/Cinzel-Variable.ttf")
const DIALOGUE_FONT = preload("res://assets/fonts/Lora-Variable.ttf")
const LIGHTING = preload("res://scripts/city_arrival.gdshader")
const MUSIC := "arrival_city"
const ART := "historia/chegada-cidade/"
const DURATION := 19.4
const DISSOLVE_END := 1.07
const VIEW_SIZE := Vector2(1280, 720)
const STREET_HEIGHT := 612.0
const BELL := 13.24
const INK := Color("0b0815")
const EXIT_SMOKE := Color("261820")
const CREAM := Color("fff1d4")
const AMBER := Color("ffd196")
const CYAN := Color("afeef2")
const CART := Vector2(882, 603)
const PEOPLE := [
	# Variant, x, ground, height, walking speed, moment of recognition, escape direction.
	[1, 1010.0, 564.0, 65.0, -17.0, 5.62, 1.0],
	[0, 1302.0, 561.0, 67.0, 20.0, 6.90, 1.0],
	[1, 1503.0, 583.0, 72.0, -21.0, 7.66, -1.0],
	[2, 1902.0, 590.0, 83.0, -31.0, 9.85, 1.0],
	[2, 844.0, 604.0, 103.0, 0.0, 3.77, 1.0],
	[1, 731.0, 609.0, 105.0, -20.0, 3.17, 1.0],
	[0, 555.0, 621.0, 108.0, -11.0, 2.54, 1.0],
	[0, 1229.0, 636.0, 122.0, -31.0, 5.61, -1.0],
	[1, 1512.0, 649.0, 126.0, -20.0, 7.48, 1.0],
	[2, 1935.0, 635.0, 111.0, -26.0, 9.24, 1.0],
]
const DIALOGUE := [
	[1.48, 2.85, "MORADOR", "Ouviu isso?"],
	[4.56, 6.32, "FEIRANTE", "Minhas laranjas!"],
	[7.05, 8.75, "MORADORA", "Corre! É uma horda!"],
	[16.11, 18.25, "HORDA", "O sino! Veio daquela torre."],
]
const SOUNDS := [
	[2.57, "civil_male", -12.0],
	[3.18, "civil_female", -16.0],
	[4.52, "metal_push", -13.0],
	[4.67, "civil_worker", -15.0],
	[5.94, "city_scream", -14.0],
	[7.30, "civil_female", -14.0],
	[Fire.FIRST_BREAK, "glass_break", -11.0],
	[9.61, "city_scream", -21.0],
	[Fire.SECOND_BREAK, "glass_break", -14.0],
]

var elapsed := 0.0
var shot := Transform2D.IDENTITY
var cast: Array[Dictionary] = []
var street: Sprite2D
var lighting: ShaderMaterial
var props := FX.new()
var fire := Fire.new()
var cameos := Cameos.new()

func attach(game) -> void:
	street = Sprite2D.new()
	street.name = "RuaDaChegada"
	street.centered = false
	street.z_index = -1
	street.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	lighting = ShaderMaterial.new()
	lighting.shader = LIGHTING
	lighting.set_shader_parameter("lantern_centers", Vector4(Fire.LANTERNS[0].x, Fire.LANTERNS[0].y, Fire.LANTERNS[1].x, Fire.LANTERNS[1].y))
	lighting.set_shader_parameter("clock_center", FX.CLOCK)
	street.material = lighting
	street.hide()
	game.add_child(street)

func load_art(game) -> void:
	if street.texture == null:
		var art = game.scenery.cemetery_art
		street.texture = art.landscape(HordeScene.CITY_ARRIVAL_ART)
		props.cart = art.landscape(ART + "carroca")
		fire.atlas = art.landscape(ART + "lampioes-e-fogo")
		cameos.load_art(art, ART)
		if fire.atlas == null:
			push_error("Missing city arrival lantern and fire sprites.")
	if not game.sound.clips.has(MUSIC):
		game.sound.clips[MUSIC] = AudioStreamOggVorbis.load_from_file("res://assets/audio/cemiterio/chegada-cidade.ogg")

func begin(game) -> void:
	elapsed = 0.0
	load_art(game)
	cast.clear()
	var run: HordeRun = game.runner
	for member: Dictionary in run.members:
		if member.falling:
			continue
		cast.append({"kind": int(member.kind), "rank": int(member.formation_rank), "phase": float(member.run_phase),
			"wear": run.cosmetics_for(member, int(member.kind))})
	cast.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.rank < b.rank)

func formation() -> Array[int]:
	var result: Array[int] = []
	for figure in cast:
		result.append(figure.kind)
	return result

func skip() -> void:
	elapsed = DURATION

func tunnel_visible() -> bool:
	return elapsed < DISSOLVE_END

func update(game, dt: float) -> bool:
	if elapsed >= DURATION:
		return true
	var previous := elapsed
	elapsed += dt
	if tunnel_visible():
		game.runner.world_px += game.runner.speed * dt * 0.65
		game.runner.elapsed += dt
		for member: Dictionary in game.runner.members:
			member.run_phase += 1.7 * dt
	for cue in SOUNDS:
		if previous < cue[0] and elapsed >= cue[0]:
			game.sound.play(cue[1], cue[2])
	return elapsed >= DURATION

func sync(game) -> void:
	street.visible = game.screen == "city_arrival_scene"
	if not street.visible or street.texture == null:
		return
	shot = camera(game.full_rect(), street.texture.get_size())
	if tunnel_visible():
		var exit_x: float = game.scenery.city_tunnel_exit(game.runner)
		var world_street: Rect2 = game.scenery.city_arrival_rect(exit_x)
		var opening := Transform2D(0.0, Vector2.ONE * HordeScene.CITY_ARRIVAL_SCALE, 0.0, world_street.position)
		var linked: Transform2D = game.world_canvas.transform * opening
		shot = linked.interpolate_with(shot, smoothstep(0.20, DISSOLVE_END, elapsed))
	street.position = shot.origin
	street.scale = Vector2.ONE * shot.x.length()
	street.modulate.a = smoothstep(0.10, DISSOLVE_END, elapsed)
	lighting.set_shader_parameter("scene_time", elapsed)
	lighting.set_shader_parameter("blackout", smoothstep(BELL + 0.11, BELL + 1.45, elapsed))
	lighting.set_shader_parameter("bell_age", elapsed - BELL)
	lighting.set_shader_parameter("lantern_ages", Fire.ages(elapsed))

func camera(view: Rect2, art_size: Vector2) -> Transform2D:
	var fit := maxf(view.size.x / VIEW_SIZE.x, view.size.y / VIEW_SIZE.y)
	var chase := smoothstep(4.20, 12.6, elapsed)
	var close := window(2.43, 3.38, 4.06, 5.52)
	var tower := window(12.26, 13.04, 15.38, 16.52)
	var zoom := fit * (1.09 + 0.26 * close + 1.04 * tower)
	var focus := Vector2(644.0 + 818.0 * chase, 384.0)
	focus = focus.lerp(Vector2(1604, 194), tower)
	var shake := FX.pulse(elapsed, FX.CART_HIT, 0.43) * 4.8 + FX.pulse(elapsed, BELL, 0.78) * 4.4
	var offset := view.get_center() + Vector2(cos(elapsed * 62.0), sin(elapsed * 41.0)) * shake * fit - focus * zoom
	offset = offset.clamp(view.end - art_size * zoom, view.position)
	return Transform2D(0.0, Vector2.ONE * zoom, 0.0, offset)

func window(start: float, up: float, down: float, stop: float) -> float:
	return smoothstep(start, up, elapsed) * (1.0 - smoothstep(down, stop, elapsed))

func paint(game) -> void:
	var canvas: Node2D = game.paint_target
	var view: Rect2 = game.full_rect()
	var alpha := smoothstep(0.22, DISSOLVE_END, elapsed)
	var glow := window(0.08, 0.35, 0.63, 1.16)
	if alpha > 0.0:
		props.paint_tunnel_mist(game, shot, elapsed, alpha)
		props.paint_clock(canvas, shot, elapsed, alpha, BELL)
		cameos.paint_sidewalk(game, shot, elapsed, alpha)
		for person in PEOPLE:
			if person[2] <= 604.0:
				paint_person(game, person, alpha)
		props.paint_cart(game, shot, CART, elapsed, alpha)
		fire.paint(game, shot, elapsed, alpha)
		cameos.paint_ghost(game, shot, CART, elapsed, alpha)
		for index in range(cast.size() - 1, -1, -1):
			paint_member(game, cast[index], index, alpha)
		for person in PEOPLE:
			if person[2] > 604.0:
				paint_person(game, person, alpha)
		props.paint_street_action(game, shot, CART, elapsed, alpha, cameos.claimed_fruit(elapsed))
		cameos.paint_near(game, shot, CART, elapsed, alpha)
		props.paint_rain(canvas, shot, elapsed, alpha)
	if glow > 0.0:
		canvas.draw_rect(view, Color(0.56, 0.77, 0.81, glow * 0.33))
	paint_overlay(game, canvas, view)

func paint_member(game, figure: Dictionary, index: int, alpha: float) -> void:
	var first_steps := 106.0 * smoothstep(0.21, 2.51, elapsed)
	var forward := 876.0 * smoothstep(4.04, 13.65, elapsed) + 153.0 * smoothstep(17.16, DURATION, elapsed)
	var foot := Vector2(310.0 + first_steps + forward - 48.0 * (index % 9) - 15.0 * floori(index / 9.0),
		STREET_HEIGHT - 3.5 * floori(index / 9.0))
	if foot.x > 1750.0 or foot.x < 75.0:
		return
	var emerge := smoothstep(206.0, 285.0, foot.x)
	var pause := (elapsed >= 2.55 and elapsed < 4.01) or (elapsed >= 13.7 and elapsed < 17.17)
	var lift := index * 0.10
	var jump_start := 5.62 + lift
	var jump_age := clampf((elapsed - jump_start) / 0.76, 0.0, 1.0)
	var hop := sin(PI * jump_age) * (46.0 - minf(index * 3.0, 19.0))
	var scale := shot.x.length()
	game.cemetery_view.shadow(game, shot * foot, 53.0 * scale)
	var tone := Color("fce7ca").lerp(Color("82b3bf"), smoothstep(BELL + 0.10, BELL + 1.15, elapsed))
	tone.a = alpha * emerge
	var state := "idle" if pause else "run"
	if hop > 1.5:
		state = "rise" if jump_age < 0.5 else "fall"
	game.actor.paint(game.paint_target, figure.kind, shot * (foot - Vector2(0, hop)), 112.0 * scale,
		float(figure.phase) + elapsed * 1.68, state, elapsed, 0, tone, false, 1.0, true,
		jump_age * 0.76 if hop > 1.5 else -1.0, -260.0 * cos(PI * jump_age), figure.wear)

func paint_person(game, person: Array, opacity: float) -> void:
	var age := elapsed - float(person[5])
	var dir := float(person[6])
	var stroll := float(person[4])
	var kind := int(person[0])
	var scale := shot.x.length()
	var height := float(person[3]) * scale
	var takeoff := maxf(age - 0.62, 0.0)
	var sprint := 254.0 if person[2] > 604.0 else 189.0
	var x := float(person[1]) + stroll * minf(elapsed, float(person[5]))
	x += dir * (sprint * (takeoff - 0.21 * (1.0 - exp(-takeoff * 5.0))) + 9.5 * smoothstep(0.04, 0.60, age))
	if x < 12.0 or x > 2160.0:
		return
	var floor_foot := Vector2(x, person[2])
	var jump := sin(PI * clampf(age / 0.62, 0.0, 1.0)) * (20.0 if person[2] > 604.0 else 11.0)
	var foot := shot * (floor_foot - Vector2(0, jump))
	var reversed := dir < 0.0 if age > 0.63 else stroll < 0.0
	var city_light := smoothstep(BELL, BELL + 1.40, elapsed)
	var shade := Color("ffdbb1").lerp(Color("8cbfc8"), city_light)
	if person[2] <= 590.0:
		shade = shade.darkened(0.23)
	shade.a = opacity * smoothstep(12.0, 65.0, x) * (1.0 - smoothstep(2025.0, 2159.0, x))
	game.cemetery_view.shadow(game, shot * floor_foot, 38.0 * scale)
	var tilt := (1.0 - smoothstep(0.0, 0.62, age)) * 0.12 * jump / 20.0
	if kind == 0:
		var clip := "corrida" if age >= 0.62 or (age < 0 and absf(stroll) > 0.0) else "parado_nervoso"
		var relative := elapsed * 0.64 if age < 0 else maxf(0, age)
		game.art.civil.paint(game.paint_target, {"civil_clip": clip, "civil_time": relative, "civil_flip": reversed}, foot, height, shade, tilt)
	elif kind == 1:
		var clip := "startle" if age >= 0.0 and age < 0.63 else "run"
		var relative := elapsed * 0.50 if age < 0 else age * 1.25
		game.art.woman.paint(game.paint_target, {"woman_clip": clip, "woman_time": relative, "woman_reverse": reversed}, foot, height, shade, tilt)
	else:
		var pose := takeoff * 1.02
		if age < 0.0:
			pose = elapsed * 0.44 if absf(stroll) > 0.0 else 1.1 / 13.0
		elif takeoff == 0.0:
			pose = 2.1 / 13.0
		CivilianArt.runner_new(game.paint_target, 1, foot, height, pose, shade, tilt, reversed)
	if age >= 0 and age <= 0.78 and person[2] > 604.0:
		props.paint_startle(game.paint_target, foot - Vector2(0, height + 15 * scale), scale, age, opacity)
	elif takeoff > 0 and person[2] >= 604.0:
		props.paint_footsteps(game.paint_target, shot, floor_foot, dir, takeoff, opacity)

func paint_overlay(game, canvas: Node2D, view: Rect2) -> void:
	var fit := minf(view.size.x / VIEW_SIZE.x, view.size.y / VIEW_SIZE.y)
	var black := smoothstep(0.0, 0.66, elapsed)
	var matin := 44.0 * fit * black
	canvas.draw_rect(Rect2(view.position, Vector2(view.size.x, matin)), INK)
	canvas.draw_rect(Rect2(view.position.x, view.end.y - 74.0 * fit * black, view.size.x, 74.0 * fit * black), INK)
	for cue in DIALOGUE:
		var opacity := window(cue[0], cue[0] + 0.14, cue[1] - 0.14, cue[1])
		if opacity <= 0:
			continue
		var speaker: String = cue[2]
		if speaker == "HORDA" and formation().has(1):
			speaker = "ESQUELETO"
		game.text(speaker, Vector2(view.get_center().x, view.end.y - 48 * fit), maxi(12, roundi(13.0 * fit)),
			Color(CYAN if cue[2] == "HORDA" else AMBER, opacity), true, true, 1)
		canvas.draw_string(DIALOGUE_FONT, Vector2(view.position.x, view.end.y - 17.0 * fit),
			cue[3], HORIZONTAL_ALIGNMENT_CENTER, view.size.x, maxi(17, roundi(26.0 * fit)), Color(CREAM, opacity))
	var title := window(15.82, 16.70, 18.36, 19.24)
	if title > 0:
		canvas.draw_string(TITLE_FONT, view.position + Vector2(29, 30) * fit, "A rua sem luz",
			HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(16, roundi(24.0 * fit)), Color(AMBER, title))
	var fade := smoothstep(18.68, DURATION, elapsed)
	if fade > 0.0:
		canvas.draw_rect(view, Color(EXIT_SMOKE, fade))
	if elapsed < 18.65:
		var rect := Rect2(view.end.x - 105, view.position.y + 7, 85, 30)
		game.home_menu.slab(game, rect, Color("21182d"), Color("83717a"), 7.0, 1.0)
		game.text("PULAR", rect.get_center() + Vector2(0, 5), 14, CREAM, true, true)
		game.home_menu.register(game, rect.grow(6), "city_arrival_skip")
