extends RefCounted

const MUSIC := "cemetery_tomb_intro"
const ART := "historia/tres-batidas/"
const INK := Color("0b0815")
const CREAM := Color("fff0d7")
const TITLE_FONT = preload("res://assets/fonts/Cinzel-Variable.ttf")
const DIALOGUE_FONT = preload("res://assets/fonts/Lora-Variable.ttf")
const SIZE := Vector2(1280, 720)
const END := 20.85
const FADE := 0.55
const CLOSE_UP := 5.72
const BACK_TO_HORDE := 14.28
const TOMB := Vector2(918, 533)
const MUFFLED_KNOCKS := [2.72, 3.12, 3.62]
const HAND_KNOCKS := [6.94, 7.29, 7.79]
const LOCK_LIGHTS := [11.35, 12.04, 12.73]
const LOCK_COLORS := [Color("ffcb7d"), Color("9cddc6"), Color("efaf91")]
const CANDLES := [Vector2(357, 225), Vector2(655, 257), Vector2(1186, 276)]
const DIALOGUE := [
	[2.66, 3.95, "Três batidas abafadas"],
	[4.19, 5.54, "— Ouviram isso?"],
	[8.38, 10.55, "— Ei. Aqui embaixo."],
	[11.12, 14.09, "— Tragam as três chaves."],
	[14.41, 17.22, "— Eu sei por onde sair daqui."],
	[17.65, 20.16, "— Segura firme. A gente volta."],
]

var elapsed := 0.0
var fade_start := END
var chamber: Texture2D
var hand: Texture2D
var tomb_base: Texture2D
var lid: Texture2D
var lock_plate: Texture2D
var grille: Texture2D
var diffusion: Texture2D

func begin(g) -> void:
	elapsed = 0.0
	fade_start = END
	_load_chamber(g)
	hand = g.scenery.cemetery_art.landscape(ART + "mao")
	if not g.sound.clips.has(MUSIC):
		g.sound.clips[MUSIC] = AudioStreamOggVorbis.load_from_file(
			"res://assets/audio/cemiterio/tres-batidas.ogg")

func _load_chamber(g) -> void:
	var art = g.scenery.cemetery_art
	chamber = art.landscape(ART + "camara")
	tomb_base = art.landscape("historia/tumba")
	lid = art.landscape("historia/tampa")
	lock_plate = art.landscape("historia/fecho-bronze")
	grille = art.landscape("historia/grade")
	diffusion = art.mist_texture()

func skip() -> void:
	fade_start = minf(fade_start, elapsed)

func update(delta: float) -> bool:
	elapsed += delta
	return elapsed >= fade_start + FADE

func paint(g) -> void:
	var canvas: Node2D = g.paint_target
	var view: Rect2 = g.full_rect()
	var fit := minf(view.size.x / SIZE.x, view.size.y / SIZE.y)
	var frame := Rect2(view.get_center() - SIZE * fit * 0.5, SIZE * fit)
	var camera := _camera(frame, fit)
	canvas.draw_set_transform_matrix(camera)
	canvas.draw_texture_rect(chamber, Rect2(Vector2.ZERO, SIZE), false)
	_paint_atmosphere(canvas)
	_paint_tomb(canvas, camera)
	_paint_horde(g, camera)
	canvas.draw_set_transform_matrix(camera)
	_paint_grille(canvas, camera)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	_paint_matte(canvas, view, frame, fit)
	_paint_titles(canvas, frame, fit)
	_paint_curtain(g, view, "cemetery_tomb_skip")

func _paint_curtain(g, view: Rect2, skip_action: String, opening_at: float = 0.0, fade_in := true) -> void:
	var entry := 1.0 - smoothstep(opening_at, opening_at + 0.56, elapsed) if fade_in else 0.0
	var darken := maxf(entry,
		smoothstep(fade_start, fade_start + FADE, elapsed))
	if darken > 0.0:
		g.paint_target.draw_rect(view, Color(INK, darken))
	if elapsed < fade_start:
		var button := Rect2(view.end.x - 113, view.position.y + 16, 89, 44)
		g.panel(button, Color("201525"), Color("977755"), 8, 1, false)
		g.text("PULAR", button.get_center() + Vector2(0, 6), 17, CREAM, true, true)
		g.home_menu.register(g, button, skip_action)

func _camera(frame: Rect2, fit: float) -> Transform2D:
	var center: Vector2
	var zoom: float
	if elapsed < CLOSE_UP:
		var drift := smoothstep(0.0, CLOSE_UP, elapsed)
		center = Vector2(638, 359).lerp(Vector2(666, 368), drift)
		zoom = lerpf(1.015, 1.12, drift)
	elif elapsed < BACK_TO_HORDE:
		var drift := smoothstep(CLOSE_UP, BACK_TO_HORDE, elapsed)
		center = Vector2(899, 423).lerp(Vector2(923, 450), drift)
		center.y += 1.05 * _knock_rebound(HAND_KNOCKS)
		zoom = lerpf(1.88, 2.31, drift)
	else:
		var drift := smoothstep(BACK_TO_HORDE, END, elapsed)
		center = Vector2(656, 383).lerp(Vector2(635, 360), drift)
		zoom = lerpf(1.13, 1.045, drift)
	return _project(frame, fit, center, zoom)

func _project(frame: Rect2, fit: float, center: Vector2, zoom: float) -> Transform2D:
	var half := SIZE * (0.5 / zoom)
	center = center.clamp(half, SIZE - half)
	var scale := fit * zoom
	return Transform2D(0.0, Vector2.ONE * scale, 0.0, frame.get_center() - center * scale)

func _paint_atmosphere(canvas: Node2D) -> void:
	for i in range(CANDLES.size()):
		var glimmer := 0.5 + 0.24 * sin(elapsed * 6.1 + i * 2.6) + 0.19 * cos(elapsed * 11.9 + i)
		_halo(canvas, CANDLES[i], Vector2(135, 121), Color(1.0, 0.54, 0.22, 0.08 + 0.10 * glimmer))
		_halo(canvas, CANDLES[i], Vector2(22, 34), Color(1.0, 0.80, 0.44, 0.17 * glimmer))
	for i in range(4):
		var x := fposmod(elapsed * (10.0 + i * 2.0) + i * 368.0, 1690.0) - 175.0
		var y := 495.0 + 25.0 * sin(i * 2.4 + elapsed * 0.43)
		_halo(canvas, Vector2(x, y), Vector2(498, 72), Color(0.26, 0.22, 0.37, 0.14))
	for i in range(42):
		var x := fposmod(i * 149.3 + elapsed * (8.0 + i % 5) + sin(elapsed * 0.6 + i) * 10.0, SIZE.x)
		var y := 130.0 + fposmod(i * 93.7 - elapsed * (4.0 + i % 6), 393.0)
		var twinkle := pow(0.5 + 0.5 * sin(elapsed * 1.43 + i * 4.18), 2)
		canvas.draw_circle(Vector2(x, y), 0.65 + float(i % 3) * 0.32,
			Color(0.89, 0.75, 0.64, 0.10 + twinkle * 0.27), true, -1, true)

func _paint_tomb(canvas: Node2D, camera: Transform2D) -> void:
	var base_size := _scaled(tomb_base, 352.0)
	var body := Rect2(TOMB - Vector2(base_size.x * 0.5, base_size.y), base_size)
	var warm_stone := Color("c1a9ac")
	_halo(canvas, TOMB + Vector2(5, 2), Vector2(380, 48), Color(0.065, 0.040, 0.085, 0.89))
	canvas.draw_texture_rect(tomb_base, body, false, warm_stone)
	var bump := _knock_rebound(MUFFLED_KNOCKS) + _knock_rebound(HAND_KNOCKS)
	var rise := _interval(5.95, 6.66, 8.04, 8.74)
	var lid_size := _scaled(lid, 351.0)
	var lid_center := Vector2(TOMB.x, body.position.y + 21.0 - rise * 8.4 - 3.2 * bump)
	var lid_angle := -0.011 * rise + bump * 0.008
	var gap := Vector2(TOMB.x - 20, body.position.y + base_size.y * 0.405)
	_halo(canvas, gap, Vector2(190, 23),
		Color(0.45, 0.73, 0.71, 0.11 + 0.25 * rise + 0.17 * absf(bump)))
	_sprite(canvas, camera, lid, lid_center, lid_size, lid_angle, Color("d4bac0"))
	if rise > 0.0:
		var wrist := Vector2(862, 485 - 25 * rise + 5.5 * bump)
		var size := _scaled(hand, 25.0)
		var pose := Transform2D(-0.41 + 0.74 * bump, wrist)
		canvas.draw_set_transform_matrix(camera * pose)
		canvas.draw_texture_rect(hand, Rect2(-size.x * 0.5, -size.y, size.x, size.y), false,
			Color(0.92, 0.87, 0.86, smoothstep(0.0, 0.34, rise)))
		canvas.draw_set_transform_matrix(camera)
		# The near lip covers the wrist as it slides back into the sarcophagus.
		var lip_fraction := 0.416
		var front := Rect2(body.position + Vector2(0, base_size.y * lip_fraction),
			Vector2(base_size.x, base_size.y * (1.0 - lip_fraction)))
		var source := Rect2(Vector2(0, tomb_base.get_height() * lip_fraction),
			Vector2(tomb_base.get_width(), tomb_base.get_height() * (1.0 - lip_fraction)))
		canvas.draw_texture_rect_region(tomb_base, front, source, warm_stone)
	_paint_locks(canvas)
	for i in range(HAND_KNOCKS.size()):
		_paint_stone_dust(canvas, elapsed - HAND_KNOCKS[i], i)

func _paint_locks(canvas: Node2D) -> void:
	var size := _scaled(lock_plate, 40.0)
	for i in range(3):
		var point := TOMB + Vector2(-112 + i * 76, -59 + i * 1.5)
		var age := elapsed - float(LOCK_LIGHTS[i])
		var glint := smoothstep(-0.10, 0.04, age) * (1.0 - smoothstep(0.06, 0.84, age))
		var lit := smoothstep(0.0, 0.42, age) * 0.30 + glint * 0.47
		var color: Color = LOCK_COLORS[i]
		_halo(canvas, point + Vector2(0, 3), Vector2(51, 50), Color(0.09, 0.052, 0.065, 0.84))
		canvas.draw_texture_rect(lock_plate, Rect2(point - size * 0.5, size), false,
			Color("b9abad").lerp(color, lit))
		_halo(canvas, point - Vector2(5, 10), Vector2(53, 43), Color(color, glint * 0.46))
		if glint > 0.01:
			var spark := point + Vector2(-9, -13) + Vector2(12, -4) * smoothstep(0.0, 0.65, age)
			canvas.draw_line(spark - Vector2(7, 0), spark + Vector2(7, 0), Color(color, glint), 1.0, true)
			canvas.draw_line(spark - Vector2(0, 10), spark + Vector2(0, 10), Color(color, glint), 1.0, true)

func _paint_stone_dust(canvas: Node2D, age: float, knock: int) -> void:
	if age < 0.0 or age > 1.1:
		return
	for i in range(13):
		var seed := i * 2.399 + knock * 1.71
		var delta := Vector2(cos(seed) * (18.0 + i * 3.0), -11.0 - 16.0 * absf(sin(seed)))
		var point := Vector2(848 + 13.0 * sin(seed), 429) + delta * age + Vector2(0, 50 * age * age)
		var alpha := (1.0 - age / 1.1) * (0.45 + 0.25 * sin(seed))
		canvas.draw_circle(point, 0.75 + 0.36 * (i % 3), Color(0.91, 0.74, 0.58, alpha), true, -1, true)

func _paint_horde(g, camera: Transform2D) -> void:
	var canvas: Node2D = g.paint_target
	for i in range(2, -1, -1):
		var stop := 456.0 - i * 91.0
		var enter := smoothstep(-0.32 + i * 0.19, 2.76 + i * 0.10, elapsed)
		var retreat_at := 18.45 + (2 - i) * 0.37
		var retreat := smoothstep(retreat_at, retreat_at + 2.62, elapsed)
		var x := lerpf(42.0 - i * 108.0, stop, enter) - (stop + 90.0) * retreat
		var foot := Vector2(x, 472.0 + (1.0 - i) * 2.0)
		var startled := _interval(3.10 + i * 0.09, 3.24 + i * 0.09, 3.47, 3.97)
		var startled_step := _interval(3.16, 3.32, 3.35, 3.62) * 9.5 if i == 1 else 0.0
		var height := 109.0 - i * 4.0 - startled * (4.0 + i)
		var moving := enter < 0.994 or retreat > 0.005
		var reverse := retreat > 0.0 or (i == 0 and elapsed >= 17.70)
		var phase := x / 106.0
		canvas.draw_set_transform_matrix(camera)
		_halo(canvas, foot + Vector2(-4, 0), Vector2(86, 16), Color(0.085, 0.049, 0.084, 0.69))
		g.actor.paint(canvas, 0, camera * (foot - Vector2(0, startled_step)), height * camera.x.length(), phase,
			"run" if moving else "idle", elapsed + i * 0.54, 0.0, Color("e0c4cb"), reverse)

func _paint_grille(canvas: Node2D, camera: Transform2D, openness: float = 0.0) -> void:
	var size := _scaled(grille, 53.0)
	var foot := Vector2(553, 477)
	_halo(canvas, foot, Vector2(132, 18), Color(0.10, 0.054, 0.08, 0.68))
	for i in range(2):
		var hinge := foot + Vector2((i * 2 - 1) * size.x, 0.0)
		var facing := Vector2((1.0 if i == 0 else -1.0) * cos(openness * 1.25), 1.0)
		canvas.draw_set_transform_matrix(camera * Transform2D(0.0, facing, 0.0, hinge))
		canvas.draw_texture_rect(grille, Rect2(Vector2(0.0, -size.y), size), false, Color("bca0a3"))

func _paint_matte(canvas: Node2D, view: Rect2, frame: Rect2, fit: float) -> void:
	var top := frame.position.y + 42.0 * fit
	var bottom := frame.end.y - 78.0 * fit
	canvas.draw_rect(Rect2(view.position, Vector2(view.size.x, top - view.position.y)), INK)
	canvas.draw_rect(Rect2(Vector2(view.position.x, bottom), Vector2(view.size.x, view.end.y - bottom)), INK)
	if frame.size.x < view.size.x:
		canvas.draw_rect(Rect2(Vector2(view.position.x, top), Vector2(frame.position.x - view.position.x, bottom - top)), INK)
		canvas.draw_rect(Rect2(Vector2(frame.end.x, top), Vector2(view.end.x - frame.end.x, bottom - top)), INK)

func _paint_titles(canvas: Node2D, frame: Rect2, fit: float) -> void:
	var title_alpha := _interval(0.63, 1.22, 2.9, 3.58)
	if title_alpha > 0.0:
		var at := frame.position + Vector2(38, 98) * fit
		var title_size := maxi(15, roundi(33 * fit))
		canvas.draw_string_outline(TITLE_FONT, at, "Três batidas", HORIZONTAL_ALIGNMENT_LEFT,
			-1, title_size, 4, Color(INK, title_alpha * 0.85))
		canvas.draw_string(TITLE_FONT, at, "Três batidas", HORIZONTAL_ALIGNMENT_LEFT,
			-1, title_size, Color(CREAM, title_alpha))
	for line: Array in DIALOGUE:
		var alpha := _interval(line[0], line[0] + 0.17, line[1] - 0.15, line[1])
		if alpha <= 0.0:
			continue
		var size := maxi(13, roundi((23.0 if line[0] == 2.66 else 29.0) * fit))
		var text: String = line[2]
		var width := DIALOGUE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var baseline := frame.end.y - 30.0 * fit
		canvas.draw_string(DIALOGUE_FONT, Vector2(frame.get_center().x - width * 0.5, baseline),
			text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(CREAM, alpha))

func _knock_rebound(beats: Array) -> float:
	var value := 0.0
	for beat: float in beats:
		var age := elapsed - beat
		if age >= 0.0 and age < 0.29:
			value += cos(age * 35.0) * exp(-age * 16.0)
	return value

func _interval(enter: float, visible: float, leave: float, gone: float) -> float:
	return smoothstep(enter, visible, elapsed) * (1.0 - smoothstep(leave, gone, elapsed))

func _scaled(texture: Texture2D, width: float) -> Vector2:
	return texture.get_size() * (width / texture.get_width())

func _halo(canvas: Node2D, point: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_texture_rect(diffusion, Rect2(point - size * 0.5, size), false, color)

func _sprite(canvas: Node2D, camera: Transform2D, texture: Texture2D, center: Vector2,
		size: Vector2, angle: float, color: Color) -> void:
	canvas.draw_set_transform_matrix(camera * Transform2D(angle, center))
	canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false, color)
	canvas.draw_set_transform_matrix(camera)
