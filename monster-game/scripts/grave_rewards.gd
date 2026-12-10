extends RefCounted

const SCENE := "res://assets/art/premios_cemiterio/clareira.webp"
const CHAIN := "res://assets/art/premios_cemiterio/corrente.webp"
const AMBIENCE = preload("res://scripts/grave_rewards_ambience.gdshader")
const MUD_SHADER = preload("res://scripts/grave_mud.gdshader")
const REFERENCE := Vector2(1855, 848)
const FACES := [Rect2(595, 292, 214, 199), Rect2(1035, 294, 212, 197)]
const LOCKS := [Vector2(703, 402), Vector2(1141, 404)]
const CHAIN_SIZE := Vector2(259, 106)
const MINT := Color("9efdeb")
const AQUA := Color("42eef4")
const IVORY := Color("fff0cb")
const AMBER := Color("ffd477")
const BREAK_AT := 0.38
const OPENED_AT := 1.09
const FACE_READY := 0.79
const CELLS_WIDE := 12
const CELLS_HIGH := 16
const CLEAN_TARGET := HordeMeta.GRAVE_CLEAN_TARGET

var background: Sprite2D
var foreground: Node2D
var chain: ImageTexture
var mud: Array[ColorRect] = []
var masks: Array[String] = ["", ""]
var revealed_at: Array[float] = [-10.0, -10.0]
var awards: Array[String] = ["", ""]
var dust: Array[Vector3] = []
var shown_pair := -1
var opening_at := -10.0
var arrived_at := -1.0
var played_break := false

func attach(g) -> void:
	background = Sprite2D.new()
	background.centered = false
	background.z_index = -3
	background.hide()
	var atmosphere := ShaderMaterial.new()
	atmosphere.shader = AMBIENCE
	background.material = atmosphere
	g.add_child(background)
	for side in 2:
		var patch := ColorRect.new()
		patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		patch.z_index = 1
		var material := ShaderMaterial.new()
		material.shader = MUD_SHADER
		patch.material = material
		patch.hide()
		g.add_child(patch)
		mud.append(patch)
	foreground = Node2D.new()
	foreground.z_index = 2
	foreground.hide()
	foreground.draw.connect(paint_foreground.bind(g))
	g.add_child(foreground)

func load_texture(path: String) -> ImageTexture:
	var image := Image.new()
	var loaded := image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
	assert(loaded == OK, "Arte das lápides ausente: " + path)
	return ImageTexture.create_from_image(image)

func pair_index(g) -> int:
	if g.data.graves.is_empty():
		return -1
	var focus := int(g.hub.graves_focus)
	if focus >= 0:
		for index in g.data.graves.size():
			if int(g.data.graves[index].id) == focus:
				return index
	return 0

func pair_at(g) -> Dictionary:
	var index := pair_index(g)
	return {} if index < 0 else g.data.graves[index]

func stage_transform(view: Rect2) -> Transform2D:
	var scale := view.size / REFERENCE
	return Transform2D(Vector2(scale.x, 0), Vector2(0, scale.y), view.position)

func scratch_rect(view: Rect2, side: int) -> Rect2:
	var face: Rect2 = FACES[side]
	return stage_transform(view) * face

func update(g) -> void:
	var visible: bool = g.screen == "graves"
	background.visible = visible
	foreground.visible = visible
	if not visible:
		arrived_at = -1.0
		dust.clear()
		for patch in mud:
			patch.hide()
		return
	if background.texture == null:
		background.texture = load_texture(SCENE)
		chain = load_texture(CHAIN)
	var view: Rect2 = g.full_rect()
	var time: float = g.ui_time
	if arrived_at < 0.0:
		arrived_at = time
	background.position = view.position
	background.scale = view.size / REFERENCE
	background.material.set_shader_parameter("clock", time)
	var pair := pair_at(g)
	var id := int(pair.get("id", -1))
	if id != shown_pair:
		shown_pair = id
		opening_at = time if not pair.is_empty() and not bool(pair.started) else -10.0
		played_break = false
		revealed_at.assign([-10.0, -10.0])
		awards.assign(["", ""])
		dust.clear()
	var age := time - opening_at
	if not played_break and not pair.is_empty() and age >= BREAK_AT and age < OPENED_AT:
		played_break = true
		g.sound.play("challenge", -10)
	background.material.set_shader_parameter("unlock_light",
		sin(PI * clampf((age - BREAK_AT) / 0.65, 0, 1)) if not pair.is_empty() else 0.0)
	for side in 2:
		update_mud(view, side, pair, age)
	while not dust.is_empty() and time - dust[0].z > 0.64:
		dust.pop_front()
	foreground.queue_redraw()

func update_mud(view: Rect2, side: int, pair: Dictionary, age: float) -> void:
	var patch := mud[side]
	patch.visible = not pair.is_empty() and age >= FACE_READY and not bool(pair.claimed[side])
	if not patch.visible:
		return
	var face := scratch_rect(view, side)
	patch.position = face.position
	patch.size = face.size
	var key := "%d:%d" % [int(pair.id), pair.clean[side].size()]
	if key == masks[side]:
		return
	masks[side] = key
	var mask := Image.create(CELLS_WIDE, CELLS_HIGH, false, Image.FORMAT_RGBA8)
	mask.fill(Color.BLACK)
	for n in pair.clean[side]:
		mask.set_pixel(int(n) % CELLS_WIDE, floori(float(n) / CELLS_WIDE), Color.WHITE)
	patch.material.set_shader_parameter("cleaned", ImageTexture.create_from_image(mask))

func scrape(view: Rect2, point: Vector2, time: float) -> void:
	if not dust.is_empty() and time - dust[-1].z < 0.034:
		return
	var at := stage_transform(view).affine_inverse() * point
	dust.append(Vector3(at.x, at.y, time))

func reward(side: int, time: float, message: String) -> void:
	revealed_at[side] = time
	awards[side] = message

func draw_label(g, stage: Transform2D, value: String, at: Vector2, size: float, width: float,
		tint := IVORY, centered := true) -> void:
	var unit := minf(stage.x.x, stage.y.y)
	g.home_menu.label(g, value, stage * at, roundi(size * unit), tint, centered, width * stage.x.x, false, 3)

func paint(g) -> void:
	var view: Rect2 = g.full_rect()
	var stage := stage_transform(view)
	var time: float = g.ui_time
	var pair := pair_at(g)
	draw_label(g, stage, "OS PRÊMIOS DO CEMITÉRIO", Vector2(592, 137), 69, 946)
	var unit := minf(stage.x.x, stage.y.y)
	g.scenery.sprite(g.paint_target, g.art.items[1], stage * Vector2(1345, 97), 47.0 * unit)
	g.hub.eye(g, stage * Vector2(1586, 97), 43.0 * unit)
	var coins := int(g.data.wallet)
	var diamonds := int(g.data.eyes)
	if g.hub.graves_from == "results":
		var rewards: HordeExperimentPresentation = g.hub.result_ui.presentation
		coins = rewards.wallet(coins)
		diamonds = rewards.wallet(diamonds, "eyes")
	draw_label(g, stage, HordeMarket.amount(coins), Vector2(1376, 111), 39, 170, AMBER, false)
	draw_label(g, stage, HordeMarket.amount(diamonds), Vector2(1618, 111), 39, 118, Color("e7c1ff"), false)

	var art = g.market.objects_view
	art.load_art()
	var canvas: Node2D = g.paint_target
	canvas.draw_set_transform_matrix(stage)
	paint_spirits(g, canvas, time)
	canvas.draw_set_transform(Vector2.ZERO)
	var back := stage * Rect2(90, 707, 379, 96)
	var automatic: bool = g.hub.graves_focus >= 0
	var claimed := not pair.is_empty() and bool(pair.claimed[0]) and bool(pair.claimed[1])
	action(g, art, back, "LIMPAR DEPOIS" if automatic and not claimed else "‹  VOLTAR", "back", unit, false)
	if pair.is_empty():
		paint_locked(g, stage, time)
		action(g, art, stage * Rect2(1387, 706, 390, 98), "JOGAR", "play", unit, true)
		return

	var age := time - opening_at
	if age >= FACE_READY:
		for side in 2:
			paint_prize(g, art, stage, side, pair)
	paint_progress(g, stage, pair, age, time)
	var right := stage * Rect2(1387, 706, 390, 98)
	if claimed:
		action(g, art, right, "PRÓXIMO PAR" if not automatic and g.data.graves.size() > 1 else "CONCLUIR", "graves_next", unit, true)
	elif not automatic and not bool(pair.started) and not bool(pair.claimed[0]) and not bool(pair.claimed[1]):
		action(g, art, right, "VENDER · 180", "graves_sell", unit, false)

func paint_locked(g, stage: Transform2D, time: float) -> void:
	var goal := int(HordeMeta.ALTAR_TARGET)
	var souls := clampi(int(g.data.altar_souls), 0, goal - 1)
	var count := "%d / %d ALMAS" % [souls, goal]
	var unit := minf(stage.x.x, stage.y.y)
	g.animated_soul(stage * Vector2(746, 636), 70.0 * unit, time)
	draw_label(g, stage, count, Vector2(960, 653), 46, 548)
	var canvas: Node2D = g.paint_target
	canvas.draw_set_transform_matrix(stage)
	var show := smoothstep(0.0, 0.70, time - arrived_at)
	draw_meter(g, canvas, Rect2(588, 673, 677, 44), show * float(souls) / goal, time)
	canvas.draw_set_transform(Vector2.ZERO)
	var remaining := goal - souls
	var hint := "Falta 1 alma para liberar o par." if remaining == 1 else "Faltam %d almas para liberar o par." % remaining
	draw_label(g, stage, hint, Vector2(927, 760), 34, 680)

func paint_progress(g, stage: Transform2D, pair: Dictionary, age: float, time: float) -> void:
	var both := bool(pair.claimed[0]) and bool(pair.claimed[1])
	var title := "PAR RESGATADO" if both else "PASSE O DEDO PARA LIMPAR"
	if age < OPENED_AT:
		title = "PAR LIBERADO"
	draw_label(g, stage, title, Vector2(927, 653), 43, 702, MINT if both or age < OPENED_AT else IVORY)
	for side in 2:
		var progress := minf(1.0, float(pair.clean[side].size()) / CLEAN_TARGET)
		var claimed := bool(pair.claimed[side])
		var x := 752.0 + float(side) * 355.0
		var caption := "RESGATADA" if claimed else "%d%% limpa" % floori(progress * 100.0)
		var canvas: Node2D = g.paint_target
		canvas.draw_set_transform_matrix(stage)
		draw_meter(g, canvas, Rect2(x - 147.0, 682, 294, 24), 1.0 if claimed else progress, time + side * 0.39)
		canvas.draw_set_transform(Vector2.ZERO)
		draw_label(g, stage, caption, Vector2(x, 747), 28, 301, MINT if claimed else IVORY)
	if g.data.graves.size() > 1:
		draw_label(g, stage, "%d PARES GUARDADOS" % g.data.graves.size(), Vector2(1550, 186), 25, 450, MINT)

func paint_prize(g, art, stage: Transform2D, side: int, pair: Dictionary) -> void:
	var face: Rect2 = stage * FACES[side]
	var unit := minf(stage.x.x, stage.y.y)
	var anchor := face.position + face.size * Vector2(0.5, 0.34)
	var prize: Dictionary = pair.rewards[side]
	g.market.rewards_view.halo(g.paint_target, face.get_center(), face.size * Vector2(0.93, 0.86),
		Color(0.075, 0.045, 0.12, 0.72))
	match str(prize.type):
		"eyes": g.hub.eye(g, anchor, 72.0 * unit)
		"coins": g.scenery.sprite(g.paint_target, g.art.items[1], anchor, 73.0 * unit)
		"object":
			for item in HordeMeta.OBJECTS:
				if item.id == prize.id:
					g.hub.object_icon(g, item.icon, anchor, 64.0 * unit)
					break
		"cosmetic": g.hub.hat(g.paint_target, anchor, 100.0 * unit, str(prize.id))
		_: draw_label(g, stage, "×", FACES[side].get_center() - Vector2(0, 25), 53, 120, g.CORAL)
	var box := Rect2(face.position + face.size * Vector2(0.12, 0.55), face.size * Vector2(0.76, 0.34))
	var message := str(prize.label) if awards[side].is_empty() else awards[side]
	art.text_block(g, message.to_upper(), box, roundi(24.0 * unit), 2, IVORY, true)

func action(g, art, rect: Rect2, title: String, id: String, unit: float, gold: bool) -> void:
	var face: Rect2 = g.market.pressed(g, rect, id)
	g.paint_target.draw_style_box(art.plaques.compra if gold else art.plaques.gaveta, face)
	if gold:
		var phase := fposmod(float(g.ui_time) * 0.53, 1.0)
		var sheen := face.position + Vector2(face.size.x * lerpf(0.13, 0.87, phase), 15.0 * unit)
		g.market.rewards_view.halo(g.paint_target, sheen, Vector2(110, 15) * unit,
			Color(1, 0.94, 0.59, 0.52 * sin(phase * PI)))
	art.text_block(g, title, face.grow(-17.0 * unit), roundi(42.0 * unit), 1,
		Color("37170a") if gold else IVORY, true, 0 if gold else 2)
	g.home_menu.register(g, rect, id)

func draw_meter(g, canvas: Node2D, track: Rect2, amount: float, time: float) -> void:
	var cut := minf(10.0, track.size.y * 0.28)
	canvas.draw_colored_polygon(g.home_menu.shape(track.grow(3), cut), Color("2a1320"))
	canvas.draw_colored_polygon(g.home_menu.shape(track, cut), Color("b47639"))
	canvas.draw_colored_polygon(g.home_menu.shape(track.grow(-4), cut - 3), Color("1e1024"))
	canvas.draw_line(track.position + Vector2(cut, 1), track.position + Vector2(track.size.x - cut, 1),
		Color("ffda93"), 2.0, true)
	var fill := track.grow(-7)
	fill.size.x *= clampf(amount, 0.0, 1.0)
	if fill.size.x <= 2.0:
		return
	var pinch := minf(fill.size.y * 0.42, fill.size.x * 0.30)
	canvas.draw_colored_polygon(g.home_menu.shape(fill, pinch), Color("29d7d7"))
	var inside := fill.grow_individual(-pinch, -3, -pinch, -3)
	canvas.draw_rect(Rect2(inside.position, Vector2(inside.size.x, 3.0)), Color("b3ffef"))
	var shine := inside.position.x + inside.size.x * fposmod(time * 0.62, 1.0)
	var left := maxf(inside.position.x, shine - 21.0)
	var right := minf(inside.end.x, shine + 21.0)
	if right > left:
		canvas.draw_rect(Rect2(left, inside.position.y, right - left, inside.size.y), Color(0.86, 1, 1, 0.29))

func paint_spirits(g, canvas: Node2D, time: float) -> void:
	var origins := [Vector2(441, 469), Vector2(916, 405), Vector2(1397, 499)]
	for i in origins.size():
		var origin: Vector2 = origins[i]
		var phase := time * (1.20 + i * 0.1) + float(i) * 2.1
		var head := spirit_path(origin, phase)
		for j in range(18, 0, -1):
			var taper := 1.0 - float(j) / 19.0
			var a := spirit_path(origin, phase - j * 0.102)
			var b := spirit_path(origin, phase - (j - 1) * 0.102)
			canvas.draw_line(a, b, Color(AQUA, 0.18 * taper), 14.0 * taper + 1.0, true)
			canvas.draw_line(a, b, Color(MINT, 0.55 * taper), 3.5 * taper + 0.8, true)
		g.market.rewards_view.halo(canvas, head, Vector2(84, 80), Color(AQUA, 0.71))
		var ghost: Texture2D = g.art.soul(time + i * 0.19)
		var size := ghost.get_size() * (43.0 / ghost.get_height())
		canvas.draw_texture_rect(ghost, Rect2(head - size * 0.5, size), false, Color(0.69, 1, 1, 0.92))

func spirit_path(origin: Vector2, age: float) -> Vector2:
	return origin + Vector2(cos(age) * 49.0, sin(age * 1.7) * 28.0 + sin(age) * 18.0)

func paint_foreground(g) -> void:
	if g.screen != "graves" or chain == null:
		return
	var view: Rect2 = g.full_rect()
	var stage := stage_transform(view)
	var time: float = g.ui_time
	var pair := pair_at(g)
	var canvas := foreground
	canvas.draw_set_transform_matrix(stage)
	for side in 2:
		var age := time - opening_at - 0.11 * side
		if pair.is_empty() or age < BREAK_AT:
			paint_lock(g, canvas, stage, side, time, age, not pair.is_empty())
		elif age < OPENED_AT:
			paint_falling(g, canvas, stage, side, age - BREAK_AT)
		var reward_age := time - revealed_at[side]
		if reward_age >= 0.0 and reward_age < 1.45:
			paint_reveal(g, canvas, FACES[side].get_center(), reward_age)
	paint_dust(canvas, time)
	canvas.draw_set_transform(Vector2.ZERO)
	if g.hub.brush_down:
		var at: Vector2 = g.hub.brush_point
		for side in 2:
			if not pair.is_empty() and not bool(pair.claimed[side]) and scratch_rect(view, side).has_point(at):
				var unit := minf(stage.x.x, stage.y.y)
				g.hub.polish.draw(canvas, "props", 3, at + Vector2(18, -19) * unit, Vector2.ONE * 70.0 * unit,
					Color.WHITE, sin(time * 25) * 0.13)
				break

func paint_lock(g, canvas: Node2D, stage: Transform2D, side: int, time: float, age: float, unlocking: bool) -> void:
	var point: Vector2 = LOCKS[side]
	var offset := sin(time * 2.3 + side) * 0.013
	if unlocking:
		offset += sin(age * 40.0) * clampf(age / BREAK_AT, 0.0, 1.0) * 0.058
	canvas.draw_set_transform_matrix(stage * Transform2D(offset, point))
	canvas.draw_texture_rect(chain, Rect2(-CHAIN_SIZE * 0.5, CHAIN_SIZE), false)
	canvas.draw_set_transform_matrix(stage)
	var blink := pow(maxf(0.0, sin(time * 2.8 + side)), 7.0)
	g.market.rewards_view.halo(canvas, point + Vector2(20, 18), Vector2(75, 59), Color(AMBER, blink * 0.32))
	g.market.rewards_view.star(canvas, point + Vector2(20, 18), 6.0 * blink, Color(IVORY, blink))

func paint_falling(g, canvas: Node2D, stage: Transform2D, side: int, age: float) -> void:
	var point: Vector2 = LOCKS[side]
	var t := clampf(age / (OPENED_AT - BREAK_AT), 0.0, 1.0)
	var fade := 1.0 - smoothstep(0.53, 1.0, t)
	var width := CHAIN_SIZE.x * 0.5
	var half := Vector2(width, CHAIN_SIZE.y)
	var source_width := chain.get_width() * 0.5
	for piece in 2:
		var direction := -1.0 if piece == 0 else 1.0
		var center := point + Vector2(direction * (width * 0.5 + t * 45), -t * 20.0 + t * t * 160.0)
		canvas.draw_set_transform_matrix(stage * Transform2D(direction * (0.14 + 0.92 * t), center))
		var source := Rect2(piece * source_width, 0, source_width, chain.get_height())
		canvas.draw_texture_rect_region(chain, Rect2(-half * 0.5, half), source, Color(1, 1, 1, fade))
	canvas.draw_set_transform_matrix(stage)
	var spark := point + Vector2(0, 20)
	g.market.rewards_view.halo(canvas, spark, Vector2(127, 112), Color(0.49, 1, 0.88, fade * fade * 0.84))
	for i in 12:
		var bolt := Vector2.from_angle(i * TAU / 12.0)
		var at := spark + bolt * (13.0 + t * (75.0 + 14.0 * (i % 3))) + Vector2(0, t * t * 58.0)
		g.market.rewards_view.star(canvas, at, (4.0 + i % 4) * fade, Color(AMBER if i % 2 else MINT, fade))

func paint_reveal(g, canvas: Node2D, center: Vector2, age: float) -> void:
	var fade := 1.0 - smoothstep(0.07, 1.45, age)
	g.market.rewards_view.halo(canvas, center, Vector2(259, 231), Color(0.97, 0.75, 0.31, fade * 0.52))
	for i in 15:
		var dir := Vector2.from_angle(i * TAU / 15.0 + age * 0.28)
		var at := center + dir * (32.0 + age * (53.0 + i % 3 * 13.0)) - Vector2(0, age * 28.0)
		g.market.rewards_view.star(canvas, at, fade * (4.0 + i % 5), Color(AMBER if i % 2 else MINT, fade))

func paint_dust(canvas: Node2D, time: float) -> void:
	for fleck in dust:
		var age := time - fleck.z
		var opacity := 1.0 - smoothstep(0.0, 0.64, age)
		for i in 4:
			var angle := i * 2.16 + fleck.z * 19.0
			var offset := Vector2.from_angle(angle) * (4.0 + age * (23.0 + i * 14.0)) - Vector2(0, age * 18.0)
			canvas.draw_circle(Vector2(fleck.x, fleck.y) + offset, (5.2 - i * 0.9) * opacity,
				Color(0.81, 0.60, 0.30, opacity * 0.88), true, -1.0, true)
