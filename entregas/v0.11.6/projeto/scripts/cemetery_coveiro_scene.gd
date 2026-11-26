extends RefCounted

const Motion = preload("res://scripts/coveiro_motion.gd")
const SIZE := Vector2(1280, 720)
const MUSIC := "cemetery_gate_encounter"
const DURATION := 13.9
const GATE_CLOSE := 1.63
const ARRIVE := 4.45
const CLOSE_SHOT := 4.95
const WIDE_SHOT := 8.62
const TAKEOFF := 10.35
const NIGHT := Color("090713")
const AMBER := Color("ffc575")
const LUNAR := Color("a3eee2")
const LINES := [
	[0.37, 2.62, "ESQUELETO", "A saída! Eu lembrava dela maior."],
	[4.94, 8.34, "COVEIRO", "Três selos. Ouvi cada um quebrar."],
	[8.64, 10.54, "ESQUELETO", "Pode pôr na conta dos mortos."],
	[10.76, 13.26, "COVEIRO", "Querem passar? Então me alcancem."],
]

var elapsed := 0.0
var gate: Dictionary = {}
var portrait: Texture2D
var portrait_backdrop: Texture2D
var caption_font: Font

func load_art(game) -> void:
	if portrait == null:
		portrait = game.cemetery_view.texture(game, "coveiro-movimento/retrato")
		portrait_backdrop = game.scenery.cemetery_art.landscape("colina")
		caption_font = SystemFont.new()
		caption_font.font_names = PackedStringArray(["Georgia", "Liberation Serif", "DejaVu Serif"])
	if not game.sound.clips.has(MUSIC):
		game.sound.clips[MUSIC] = AudioStreamOggVorbis.load_from_file("res://assets/audio/cemiterio/encontro.ogg")

func begin(game) -> void:
	elapsed = 0.0
	var runner = game.runner
	gate = runner.cemetery_mission.scene_target
	runner.entities.assign([gate])
	runner.tunnels.assign(runner.tunnels.filter(func(tunnel: Dictionary): return tunnel.completed))
	runner.dead = false
	runner.bird_route_blocked = true
	runner.speech_left = 0.0
	game.effects.clear()
	game.flash = 0.0
	game.perfect_left = 0.0
	game.shake = 0.0
	var ride: Motion = game.coveiro_battle.coveiro
	ride.reset(runner.world_px, runner.ANCHOR, runner.ground_y(runner.ANCHOR))
	ride.x = 1370.0
	ride.height = 118.0

func skip() -> void:
	elapsed = DURATION

func update(game, dt: float) -> bool:
	if elapsed >= DURATION:
		return true
	var before := elapsed
	elapsed += dt
	var runner = game.runner
	var slow := lerpf(1.0, 0.08, smoothstep(0.0, 1.55, elapsed))
	var sprint := smoothstep(TAKEOFF + 0.15, DURATION - 0.25, elapsed)
	runner.advance(dt * lerpf(slow, 1.0, sprint), false)
	gate.open_fraction = 1.0 - smoothstep(GATE_CLOSE - 0.51, GATE_CLOSE, elapsed)

	var ride: Motion = game.coveiro_battle.coveiro
	var approach := smoothstep(1.85, ARRIVE, elapsed)
	var target := lerpf(1370.0, runner.ANCHOR + 366.0, approach)
	target = lerpf(target, runner.ANCHOR + Motion.FAR, sprint)
	var arc := sin(PI * smoothstep(TAKEOFF, TAKEOFF + 1.52, elapsed))
	var height := 118.0 * (1.0 - approach) + 53.0 * arc
	var stance := Motion.Pose.GLANCE if elapsed < TAKEOFF + 0.26 else Motion.Pose.GLIDE
	ride.ride_toward(dt, runner.world_px, target, runner.ground_y(target), height, stance)
	for cue in [[GATE_CLOSE, "metal_push", -11], [2.68, "creeper_wing", -22],
			[ARRIVE, "land", -18], [TAKEOFF + 0.18, "creeper_wing", -15]]:
		if before < cue[0] and elapsed >= cue[0]:
			game.sound.play(cue[1], cue[2])
	if before < ARRIVE and elapsed >= ARRIVE:
		game.effects.spark(Vector2(ride.x, ride.floor_y - 6.0), Color("b38fff"), 22)
	if before < TAKEOFF + 0.18 and elapsed >= TAKEOFF + 0.18:
		game.effects.spark(ride.sprite_origin() - Vector2(45, -8), LUNAR, 19)
	return elapsed >= DURATION

func park_ride(game) -> void:
	gate.open_fraction = 0.0
	var runner = game.runner
	var ride: Motion = game.coveiro_battle.coveiro
	if elapsed >= DURATION and ride.x > runner.ANCHOR + Motion.FAR + 15.0:
		ride.reset(runner.world_px, runner.ANCHOR, runner.ground_y(runner.ANCHOR))

func camera(base: Transform2D, view: Rect2, anchor: float, floor_y: float) -> Transform2D:
	var fit := minf(view.size.x / SIZE.x, view.size.y / SIZE.y)
	var settle := smoothstep(0.0, 1.55, elapsed)
	var release := smoothstep(TAKEOFF + 0.45, DURATION - 0.05, elapsed)
	var amount := settle * (1.0 - release)
	var zoom := lerpf(base.x.length(), fit * 1.16, amount)
	var shot := view.get_center() + Vector2(-106, 232) * fit
	var focus := Vector2(anchor + 78.0, floor_y)
	return Transform2D(0.0, Vector2.ONE * zoom, 0.0, (base * focus).lerp(shot, amount) - focus * zoom)

func paint_world(game) -> void:
	var ride: Motion = game.coveiro_battle.coveiro
	if elapsed >= 1.85:
		ride.paint(game)
	var reveal := smoothstep(1.88, 3.18, elapsed) * (1.0 - smoothstep(4.03, CLOSE_SHOT, elapsed))
	if reveal > 0.0:
		var lantern := ride.sprite_origin() - Vector2(12, 53)
		game.cemetery_view.halo(game, lantern, Vector2(122, 97), Color(AMBER, reveal * 0.54))

func paint(game) -> void:
	var canvas: Node2D = game.paint_target
	var view: Rect2 = game.full_rect()
	var fit := minf(view.size.x / SIZE.x, view.size.y / SIZE.y)
	var frame := Rect2(view.get_center() - SIZE * fit * 0.5, SIZE * fit)
	var clip_alpha := smoothstep(0.0, 0.76, elapsed) * (1.0 - smoothstep(12.99, DURATION, elapsed))
	var close := smoothstep(CLOSE_SHOT - 0.24, CLOSE_SHOT + 0.23, elapsed) * (1.0 - smoothstep(WIDE_SHOT - 0.31, WIDE_SHOT + 0.22, elapsed))
	if close > 0.0 and portrait != null:
		_paint_portrait(game, frame, fit, close)
	if clip_alpha <= 0.0:
		return
	canvas.draw_rect(view, Color(NIGHT, clip_alpha * 0.15))
	var top := maxf(0.0, (frame.position.y - view.position.y + 56.0 * fit) * clip_alpha)
	var bottom := maxf(0.0, (view.end.y - frame.end.y + 89.0 * fit) * clip_alpha)
	canvas.draw_rect(Rect2(view.position, Vector2(view.size.x, top)), NIGHT)
	canvas.draw_rect(Rect2(view.position.x, view.end.y - bottom, view.size.x, bottom), NIGHT)
	var title := smoothstep(1.72, 2.28, elapsed) * (1.0 - smoothstep(3.34, 4.19, elapsed))
	if title > 0.0:
		canvas.draw_string(caption_font, frame.position + Vector2(35, 35) * fit,
			"Do outro lado do portão", HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(15, roundi(fit * 23)), Color(AMBER, title))
	_paint_caption(game, frame, fit)
	if elapsed < DURATION - 0.38:
		var button := Rect2(view.end.x - 102.0, view.position.y + 13.0, 85.0, 32.0)
		game.home_menu.slab(game, button, Color(0.10, 0.07, 0.15, 0.93), Color("796883"), 7, 1)
		game.text("PULAR", button.get_center() + Vector2(0, 5), 14, game.CREAM, true, true)
		game.home_menu.register(game, button.grow(7.0), "cemetery_coveiro_skip")

func _paint_portrait(game, frame: Rect2, fit: float, alpha: float) -> void:
	var canvas: Node2D = game.paint_target
	var time := elapsed - CLOSE_SHOT
	var p := smoothstep(0.0, WIDE_SHOT - CLOSE_SHOT, time)
	canvas.draw_rect(game.full_rect(), Color(NIGHT, alpha))
	if portrait_backdrop != null:
		var panorama := Rect2(frame.position - Vector2(107.0 + 28.0 * p, 49.0) * fit,
			Vector2(frame.size.x + 196.0 * fit, frame.size.y + 90.0 * fit))
		canvas.draw_texture_rect(portrait_backdrop, panorama, false, Color(0.29, 0.30, 0.53, alpha))
	var halo = game.cemetery_view
	halo.halo(game, frame.position + Vector2(672, 367) * fit, Vector2(850, 660) * fit, Color(0.36, 0.21, 0.46, alpha * 0.62))
	var height := (627.0 + 33.0 * p) * fit
	var size := portrait.get_size() * (height / float(portrait.get_height()))
	var center := frame.position + Vector2(748.0 + 11.0 * p, 399.0 + sin(time * 2.7) * 3.0) * fit
	var tilt := 0.020 * sin(time * 2.3) - 0.017 * p
	canvas.draw_set_transform(center, tilt)
	canvas.draw_texture_rect(portrait, Rect2(-size * 0.5, size), false, Color(1.0, 0.94, 0.92, alpha))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var lamp := center + (size * Vector2(-0.333, 0.082)).rotated(tilt)
	var pulse := 0.66 + 0.15 * sin(time * 7.2) + 0.08 * sin(time * 13.9)
	halo.halo(game, lamp, Vector2(286, 239) * fit, Color(AMBER, pulse * alpha * 0.53))
	halo.halo(game, lamp, Vector2(94, 106) * fit, Color("ffe6a4", pulse * alpha * 0.68))
	for i in range(26):
		var seed := i * 1.618
		var age := fposmod(time * (0.25 + (i % 5) * 0.037) + seed, 1.0)
		var spark := lamp + Vector2(sin(seed * 2.6 + age * 3.2) * (13.0 + age * 162.0), -18.0 - age * (82.0 + (i % 7) * 16.0)) * fit
		canvas.draw_circle(spark, (1.0 + 0.9 * sin(seed) ** 2) * fit,
			Color(AMBER.lerp(LUNAR, 0.6 if i % 5 == 0 else 0.0), alpha * sin(PI * age) ** 2 * 0.83), true, -1, true)

func _paint_caption(game, frame: Rect2, fit: float) -> void:
	var canvas: Node2D = game.paint_target
	var center := frame.get_center().x
	for line in LINES:
		var strength := smoothstep(line[0], line[0] + 0.19, elapsed) * (1.0 - smoothstep(line[1] - 0.19, line[1], elapsed))
		if strength <= 0.0:
			continue
		var color := AMBER if line[2] == "COVEIRO" else LUNAR
		game.text(line[2], Vector2(center, frame.end.y - 55.0 * fit), maxi(12, roundi(14.0 * fit)), Color(color, strength), true, true)
		var width := frame.size.x * 0.89
		canvas.draw_string(caption_font, Vector2(center - width * 0.5, frame.end.y - 20.0 * fit), line[3],
			HORIZONTAL_ALIGNMENT_CENTER, width, maxi(16, roundi(27.0 * fit)), Color("fff1dc", strength))
