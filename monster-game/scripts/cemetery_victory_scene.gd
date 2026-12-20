extends RefCounted

const Motion = preload("res://scripts/coveiro_motion.gd")
const SpriteRig = preload("res://scripts/coveiro_surf_sprite.gd")
const Props = preload("res://scripts/coveiro_feints_view.gd")
const TITLE_FONT = preload("res://assets/fonts/Cinzel-Variable.ttf")
const DIALOGUE_FONT = preload("res://assets/fonts/Lora-Variable.ttf")
const MUSIC := "cemetery_fourth_knock"
const ART := "historia/quarta-batida/"
const SIZE := Vector2(1280, 720)
const DURATION := 20.4
const GROUND_CONTACT := 0.77
const KNOCK := 6.84
const CITY_IN := 10.16
const CITY_OUT := 16.04
const DEPART := 18.67
const STEP_IN := 157.0
const STEP_OUT := 76.0
const INK := Color("090916")
const CREAM := Color("fff1da")
const GOLD := Color("ffd08e")
const GHOST := Color("9aeadf")
const CUES := [
	[1.75, 4.38, "HORDA", "Bati três vezes na tumba pra pedir ajuda.", "O esqueleto bateu três vezes pedindo ajuda."],
	[4.52, 6.34, "COVEIRO", "Escutem. Lá vem de novo."],
	[6.74, 7.48, "", "Uma batida oca"],
	[7.60, 10.30, "COVEIRO", "Fechei o portão pra ninguém seguir esse som."],
	[10.64, 13.62, "COVEIRO", "O sino da cidade tocou antes de vocês acordarem."],
	[13.70, 16.50, "COVEIRO", "O Túnel 6 leva até lá."],
	[16.65, 19.55, "HORDA", "Quem tocou aquele sino? Vamos descobrir.", "Quem tocou aquele sino? Vamos descobrir."],
]

var elapsed := 0.0
var cast: Array[Dictionary] = []
var city: Texture2D
var fallen: Texture2D
var coffin: Texture2D
var rig := SpriteRig.new()
var lead_x := HordeRun.ANCHOR
var boss_foot := Vector2.ZERO
var lamp_origin := Vector2.ZERO
var lamp_end := Vector2.ZERO
var has_skeleton := false

func load_art(game) -> void:
	if fallen == null:
		var art = game.scenery.cemetery_art
		fallen = art.landscape(ART + "coveiro-derrotado")
		city = art.landscape(ART + "cidade-distante")
		coffin = art.landscape("historia/coveiro-movimento/tampa-da-vala")
		if fallen != null:
			var size := fallen.get_size()
			rig.configure([Rect2(Vector2.ZERO, size)], [size * Vector2(0.53, 0.994)], size,
				Color("f1e7fa"), [Vector4(size.x * 0.45, size.y * 0.52, size.y * 0.46, size.y * 0.135)],
				[size * Vector2(0.44, 0.30)])
	if not game.sound.clips.has(MUSIC):
		game.sound.clips[MUSIC] = AudioStreamOggVorbis.load_from_file("res://assets/audio/cemiterio/quarta-batida.ogg")

func begin(game) -> void:
	load_art(game)
	elapsed = 0.0
	rig.reset()
	var runner = game.runner
	var ride: Motion = game.coveiro_battle.coveiro
	lead_x = runner.member_x(runner.leader_index())
	boss_foot = Vector2(ride.x + 39.0, ride.floor_y)
	lamp_origin = ride.sprite_origin() + Vector2(-17.0, -42.0)
	lamp_end = Vector2(lerpf(lead_x + STEP_IN, boss_foot.x, 0.57), boss_foot.y - 18.0)
	game.flash = 0.0
	game.shake = 0.0
	cast.clear()
	has_skeleton = false
	for i in runner.members.size():
		var member: Dictionary = runner.members[i]
		if member.falling:
			continue
		var kind := int(member.kind)
		if kind == 1:
			has_skeleton = true
		cast.append({
			"index": i, "foot": Vector2(runner.member_x(i), float(member.y) - runner.member_depth(i)),
			"floor": runner.ground_y(member.x) - runner.member_depth(i), "kind": kind,
			"phase": float(member.run_phase), "state": game.animation_state(member),
			"landing": float(member.land_left), "air": float(member.air_time), "vy": float(member.vy),
		})
	cast.sort_custom(func(a: Dictionary, b: Dictionary): return a.floor < b.floor or (a.floor == b.floor and a.foot.x < b.foot.x))

func skip() -> void:
	elapsed = DURATION

func update(game, dt: float) -> bool:
	if elapsed >= DURATION:
		return true
	var before := elapsed
	elapsed += dt
	var runner = game.runner
	# Civilians left on the road can finish running out of shot during the slowdown.
	for entity: Dictionary in runner.entities:
		if not entity.taken and entity.state == "normal" and entity.kind in ["civilian", "police"]:
			entity.x += float(entity.vx) * dt
	runner.update_civilians(dt)
	var ride: Motion = game.coveiro_battle.coveiro
	if elapsed < GROUND_CONTACT + 0.05:
		ride.ride_toward(dt, runner.world_px, boss_foot.x + 11.0, boss_foot.y, 0.0, Motion.Pose.GLANCE)
	var recoil := exp(-maxf(0.0, elapsed - GROUND_CONTACT) * 9.2)
	rig.advance(dt, 102.0 + 186.0 * recoil, 0.0, recoil * 0.72, recoil * 0.10)
	if before < GROUND_CONTACT and elapsed >= GROUND_CONTACT:
		game.effects.dust(boss_foot, 15, 1.3)
		game.effects.spark(boss_foot - Vector2(11, 8), Color("dfa5ff"), 19)
	if before < 1.06 and elapsed >= 1.06:
		game.effects.spark(lamp_end + Vector2(0, 13), GOLD, 8)
	if before < KNOCK and elapsed >= KNOCK:
		game.effects.spark(lamp_end - Vector2(0, 18), GHOST, 23)
	return elapsed >= DURATION

func _horde_shift() -> float:
	var approach := 1.0 - (1.0 - clampf(elapsed / 1.04, 0.0, 1.0)) ** 2.35
	return STEP_IN * approach + STEP_OUT * smoothstep(DEPART, DURATION, elapsed)

func resume_horde(game) -> void:
	var runner = game.runner
	for figure in cast:
		var member: Dictionary = runner.members[figure.index]
		member.x = float(member.x) + _horde_shift()
		member.y = runner.ground_y(member.x)
		member.vy = 0.0
		member.run_phase = float(figure.phase) + 1.3 + (DURATION - DEPART) * 1.28
		member.land_left = 0.0
		member.jump_queue.clear()
		member.jump_at = -1.0
		member.jump_delay = -1.0
		member.air_time = -1.0

func camera(base: Transform2D, view: Rect2) -> Transform2D:
	var fit := minf(view.size.x / SIZE.x, view.size.y / SIZE.y)
	var blend := smoothstep(0.08, 1.40, elapsed) * (1.0 - smoothstep(DEPART, DURATION - 0.03, elapsed))
	var zoom := lerpf(base.x.length(), fit * 1.81, blend)
	var focus := Vector2(lerpf(lead_x + STEP_IN, boss_foot.x, 0.54), boss_foot.y)
	var shudder := _pulse(GROUND_CONTACT, 0.31) * sin(elapsed * 62.0)
	var at := view.get_center() + Vector2(4.0, 229.0 + 3.2 * shudder) * fit
	return Transform2D(0.0, Vector2.ONE * zoom, 0.0, (base * focus).lerp(at, blend) - focus * zoom)

func paint_world(game) -> void:
	var canvas: Node2D = game.paint_target
	var run = game.runner
	var halt := elapsed >= 1.04 and elapsed < DEPART
	var fade_lamp := 1.0 - smoothstep(DEPART, DURATION, elapsed)
	var lamp := _lantern_position()
	var halo := _pulse(KNOCK, 1.47)
	var look := 1.0 - smoothstep(9.22, 10.30, elapsed)
	for figure in cast:
		var foot: Vector2 = figure.foot
		var settle := smoothstep(0, 0.62, elapsed)
		foot.x += _horde_shift()
		foot.y = lerpf(foot.y, figure.floor, settle)
		if halt:
			foot.y -= 2.5 * _pulse(KNOCK, 0.46) * sin((elapsed - KNOCK) * 14.0)
		var phase := float(figure.phase) + minf(1.0, elapsed) * 1.3 + maxf(0.0, elapsed - DEPART) * 1.28
		var state := "idle" if halt else ("run" if settle > 0.8 else str(figure.state))
		var warm := clampf((1.0 - foot.distance_to(lamp) / 480.0) * (0.23 + 0.26 * halo), 0.0, 0.40)
		var tint := Color.WHITE.lerp(Color("b0eaf7") if elapsed > KNOCK else Color("ffdda8"), warm)
		game.cemetery_view.shadow(game, Vector2(foot.x, figure.floor + 1.0), 48.0)
		game.actor.paint(canvas, figure.kind, foot, 112.0, phase, state, run.elapsed + elapsed,
			float(figure.landing) * (1.0 - settle), tint, false, 1.0, true, figure.air, figure.vy,
			run.cosmetics_for(run.members[int(figure.index)], int(figure.kind)))
	if elapsed < GROUND_CONTACT:
		game.coveiro_battle.coveiro.paint(game)
	elif fallen != null:
		_paint_fallen(game)
	var contact := _pulse(GROUND_CONTACT, 1.0)
	game.cemetery_view.halo(game, boss_foot - Vector2(22.0, 9.0),
		Vector2(180, 49) * (1.0 + 0.20 * contact), Color("b88ecf", 0.40 * contact))
	var strength := fade_lamp * (0.36 + 0.10 * sin(elapsed * 27.0) + 0.70 * halo * look)
	_paint_lantern(game, lamp, strength)
	if elapsed > KNOCK and elapsed < CITY_IN + 0.25:
		_paint_echo(game, lamp, halo, look)

func _paint_fallen(game) -> void:
	var canvas: Node2D = game.paint_target
	var land := _pulse(GROUND_CONTACT, 0.60)
	var skid := 1.0 - (1.0 - clampf((elapsed - GROUND_CONTACT) / 0.80, 0.0, 1.0)) ** 3
	var board := boss_foot + Vector2(14.0 * skid, -8.0 - 5.0 * land)
	var retire := smoothstep(DEPART - 0.18, DURATION - 0.03, elapsed)
	if coffin != null and retire < 1.0:
		canvas.draw_set_transform(board, -0.08 - 0.14 * land)
		canvas.draw_texture_rect(coffin, Rect2(-60, -7, 120, 14), false, Color("c8abc5", 1.0 - retire))
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var foot := boss_foot + Vector2(14.0 * skid + retire * 172.0, -7.0 + 4.0 * land)
	if retire <= 0.0:
		game.cemetery_view.shadow(game, foot + Vector2(0, 10), 128.0)
		var scale := 141.0 / fallen.get_height()
		rig.paint(canvas, fallen, 0, Transform2D(-0.046 * land, Vector2.ONE * scale, 0.0, foot))
	elif retire < 1.0:
		var image_size := fallen.get_size() * (141.0 / fallen.get_height())
		canvas.draw_texture_rect(fallen, Rect2(foot - image_size * Vector2(0.53, 0.994), image_size),
			false, Color("f1e7fa", 1.0 - retire))

func _lantern_position() -> Vector2:
	var drop := clampf((elapsed - 0.17) / 0.92, 0.0, 1.0)
	var glide := 1.0 - (1.0 - drop) ** 2.52
	var arc := 37.0 * sin(PI * drop) + 9.0 * _pulse(0.87, 0.36) * sin((elapsed - 0.87) * 13.0)
	var lift := sin(PI * smoothstep(KNOCK - 0.1, CITY_IN + 0.13, elapsed)) * 38.0
	return lamp_origin.lerp(lamp_end, glide) - Vector2(0, arc + lift)

func _paint_lantern(game, at: Vector2, strength: float) -> void:
	var cold := smoothstep(KNOCK - 0.02, KNOCK + 0.21, elapsed)
	var fade := 1.0 - smoothstep(DEPART - 0.08, DURATION - 0.03, elapsed)
	var color := GOLD.lerp(GHOST, cold)
	var angle := -TAU * smoothstep(0.17, 1.06, elapsed) + 0.16 * sin(elapsed * 13.0) * _pulse(0.86, 0.82)
	if fade <= 0.0:
		return
	game.cemetery_view.halo(game, at + Vector2(0, 2), Vector2(105, 94), Color(color, strength * 0.62))
	var tint := Color("f8d39b").lerp(Color("8de6ed"), cold)
	tint.a = fade * smoothstep(0.17, 0.45, elapsed)
	game.coveiro_battle.feints_view.paint_sprite(game.paint_target, Props.LANTERN, at, 36.0, angle, tint)
	game.cemetery_view.halo(game, at, Vector2(42, 35), Color(color, strength * 0.63))

func _paint_echo(game, lamp: Vector2, halo: float, look: float) -> void:
	var canvas: Node2D = game.paint_target
	var age := elapsed - KNOCK
	for index in range(3):
		var growth := clampf((age - index * 0.22) / 1.09, 0.0, 1.0)
		var reach := lerpf(11.0, 121.0, growth)
		var center := lamp + Vector2(0, -5.0 - 25.0 * growth)
		canvas.draw_arc(center, reach, -2.93, -0.15, 32, Color(GHOST, 0.51 * sin(PI * growth)), 1.5, true)
	var light := smoothstep(KNOCK + 0.12, KNOCK + 0.96, elapsed) * look
	game.cemetery_view.halo(game, lamp + Vector2(91, -97), Vector2(306, 211), Color(GHOST, 0.34 * light))
	for i in range(21):
		var seed := 2.618 * float(i)
		var phase := fposmod(age * (0.45 + (i % 7) * 0.03) + seed, 1.0)
		var point := lamp + Vector2(156.0 * phase + sin(seed) * 12.0,
			-164.0 * phase + sin(phase * 7.0 + seed) * (7.0 + 21.0 * phase))
		canvas.draw_circle(point, 0.53 + pow(sin(seed), 2) * 1.24, Color(GHOST, (light + halo * 0.15) * sin(PI * phase)), true, -1, true)

func paint(game) -> void:
	var canvas: Node2D = game.paint_target
	var view: Rect2 = game.full_rect()
	var fit := minf(view.size.x / SIZE.x, view.size.y / SIZE.y)
	var frame := Rect2(view.get_center() - SIZE * fit * 0.5, SIZE * fit)
	var city_alpha := _interval(CITY_IN - 0.40, CITY_IN + 0.55, CITY_OUT - 0.34, CITY_OUT + 0.30)
	if city_alpha > 0.0 and city != null:
		_paint_city(game, view, city_alpha)
	var film := _interval(0.0, 0.66, DURATION - 0.97, DURATION)
	var top := (frame.position.y - view.position.y + 46.0 * fit) * film
	var bottom := (view.end.y - frame.end.y + 86.0 * fit) * film
	canvas.draw_rect(view, Color(INK, film * 0.13))
	canvas.draw_rect(Rect2(view.position, Vector2(view.size.x, top)), INK)
	canvas.draw_rect(Rect2(view.position.x, view.end.y - bottom, view.size.x, bottom), INK)
	var title := _interval(0.96, 1.54, 3.38, 4.11)
	if title > 0.0:
		var mark := frame.position + Vector2(28, 32) * fit
		canvas.draw_string(TITLE_FONT, mark, "A quarta batida", HORIZONTAL_ALIGNMENT_LEFT,
			-1, maxi(13, roundi(22.0 * fit)), Color(GOLD, title))
	_paint_caption(game, frame, fit)
	if elapsed < DURATION - 0.36:
		var button := Rect2(view.end.x - 102.0, view.position.y + 10.0, 85.0, 32.0)
		game.home_menu.slab(game, button, Color(0.10, 0.07, 0.15, 0.93), Color("7b687c"), 7, 1)
		game.text("PULAR", button.get_center() + Vector2(0, 5), 14, CREAM, true, true)
		game.home_menu.register(game, button.grow(7.0), "cemetery_victory_skip")

func _paint_city(game, view: Rect2, opacity: float) -> void:
	var canvas: Node2D = game.paint_target
	var travel := smoothstep(CITY_IN - 0.31, CITY_OUT, elapsed)
	var cover := maxf(view.size.x / city.get_width(), view.size.y / city.get_height())
	var size := city.get_size() * cover * (1.025 + 0.091 * travel)
	var panorama := Rect2(view.get_center() - size * 0.5 + Vector2(-38, 8) * travel * cover, size)
	var dim := smoothstep(12.54, 13.56, elapsed)
	var level := lerpf(1.0, 0.68, dim)
	canvas.draw_rect(view, Color(INK, opacity * 0.49))
	canvas.draw_texture_rect(city, panorama, false, Color(level, level * 0.98, level * 1.07, opacity))
	var clock_face := panorama.position + size * Vector2(0.6953, 0.3835)
	var echo := 0.69 * _pulse(13.21, 1.66) + 0.17 * dim
	var scale := view.size.y / SIZE.y
	game.cemetery_view.halo(game, clock_face, Vector2(101, 112) * scale, Color(GHOST, opacity * echo * 0.81))
	game.cemetery_view.halo(game, clock_face, Vector2(36, 34) * scale, Color("baf4fa", opacity * echo * 0.87))
	canvas.draw_circle(clock_face, 3.1 * scale, Color("e5fff9", opacity * echo), true, -1, true)
	var route := panorama.position + size * Vector2(0.769, 0.692)
	game.cemetery_view.halo(game, route, Vector2(51, 32) * scale, Color(GHOST, opacity * _pulse(13.37, 1.5) * 0.39))
	for i in 7:
		var n := float(i)
		var where := panorama.position + Vector2(size.x * (0.09 + n * 0.13 + 0.047 * sin(travel * PI + i)),
			size.y * (0.61 + 0.17 * sin(i * 1.8 + travel * 0.7)))
		game.cemetery_view.halo(game, where, Vector2(305 + 41 * cos(n), 64 + 20 * sin(n)) * scale,
			Color(0.53, 0.68, 0.87, opacity * (0.13 + 0.08 * sin(i + elapsed * 0.65))))
	# A trace of the lantern runs across the change of shot.
	var wipe := _pulse(CITY_IN - 0.18, 0.73) * 0.18
	canvas.draw_rect(view, Color(GHOST, wipe))

func _paint_caption(game, frame: Rect2, fit: float) -> void:
	var canvas: Node2D = game.paint_target
	var center := frame.get_center().x
	for cue in CUES:
		var opacity := _interval(cue[0], cue[0] + 0.16, cue[1] - 0.16, cue[1])
		if opacity <= 0.0:
			continue
		var speaker: String = cue[2]
		var line: String = cue[3]
		var ink := GOLD if speaker == "COVEIRO" else GHOST
		if speaker == "HORDA":
			speaker = "ESQUELETO" if has_skeleton else speaker
			if not has_skeleton:
				line = cue[4]
		if not speaker.is_empty():
			game.text(speaker, Vector2(center, frame.end.y - 56.0 * fit),
				maxi(12, roundi(14.0 * fit)), Color(ink, opacity), true, true, 1)
		var width := frame.size.x * 0.92
		var font_size := maxi(16, roundi((22.0 if speaker.is_empty() else 28.0) * fit))
		canvas.draw_string(DIALOGUE_FONT, Vector2(center - width * 0.5, frame.end.y - 24.0 * fit),
			line, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color(CREAM, opacity))

func _interval(open: float, showed: float, fading: float, end: float) -> float:
	return smoothstep(open, showed, elapsed) * (1.0 - smoothstep(fading, end, elapsed))

func _pulse(at: float, release: float) -> float:
	var age := (elapsed - at) / release
	return 0.0 if age < 0.0 else exp(-5.1 * age)
