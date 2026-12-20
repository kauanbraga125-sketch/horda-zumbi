extends RefCounted

const REFERENCE := Vector2(1774.0, 887.0)
const TREASURE := Vector2(681, 403)
const LAUNCH := Vector2(694, 352)
const WALLET_DIAMOND := Vector2(1590, 54)
const DIAMOND = preload("res://assets/art/v169/diamond.webp")
const IVORY := Color("fff0cd")
const MINT := Color("98f6df")
const AQUA := Color("62eaf2")
const FLIGHT_START := 0.52
const FLIGHT_TIME := 0.86
const FLIGHT_STAGGER := 0.095
const CLAIM_TIME := 2.04

var opened_at := -1.0
var claimed_at := -10.0
var credited := 0
var glow := GradientTexture2D.new()

func _init() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.32, 0.68, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.60),
		Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
	glow.gradient = gradient
	glow.width = 128
	glow.height = 128
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)

func sync_open(time: float, visible: bool) -> void:
	if not visible:
		opened_at = -1.0
	elif opened_at < 0.0:
		opened_at = time

func celebrate(time: float, amount: int) -> void:
	claimed_at = time
	credited = amount

func light(time: float, available: bool) -> Vector2:
	var age := time - claimed_at
	var recoil := (1.0 - smoothstep(0.0, 0.49, age)) * sin(age * 31.0) * 9.0
	var brightness := 0.52 if available else 0.09
	brightness += (1.0 - smoothstep(0.06, 1.2, age)) * 0.91
	return Vector2(brightness, recoil)

func layout(view: Rect2) -> Dictionary:
	var scale := view.size / REFERENCE
	var tabs: Array[Rect2] = []
	for index in 5:
		tabs.append(place(view, scale, Rect2(64, 199 + index * 85, 326, 73)))
	return {
		"view": view, "scale": scale, "unit": minf(scale.x, scale.y),
		"tabs": tabs, "back": place(view, scale, Rect2(76, 788, 285, 64)),
		"wallet": place(view, scale, Rect2(1353, 22, 377, 61)),
		"heading": view.position + Vector2(537, 132) * scale,
		"daily_title": place(view, scale, Rect2(492, 200, 382, 81)),
		"daily_value": place(view, scale, Rect2(482, 564, 405, 51)),
		"daily_when": place(view, scale, Rect2(482, 612, 405, 39)),
		"daily_button": place(view, scale, Rect2(521, 690, 328, 86)),
		"graves_title": place(view, scale, Rect2(980, 202, 582, 53)),
		"pairs": place(view, scale, Rect2(1100, 490, 336, 32)),
		"progress_label": place(view, scale, Rect2(975, 527, 601, 42)),
		"instructions": place(view, scale, Rect2(981, 615, 579, 29)),
		"sale": place(view, scale, Rect2(981, 646, 579, 29)),
		"graves_button": place(view, scale, Rect2(1068, 690, 400, 86)),
	}

func place(view: Rect2, scale: Vector2, rect: Rect2) -> Rect2:
	return Rect2(view.position + rect.position * scale, rect.size * scale)

func paint(g, art, d: Dictionary, daily: Dictionary, graves: Dictionary, titles: Array) -> void:
	var canvas: Node2D = g.paint_target
	var time: float = g.ui_time
	var unit: float = d.unit
	var age := time - claimed_at
	var available: bool = daily.ready
	var delivered := clampi(floori((age - FLIGHT_START - FLIGHT_TIME) / FLIGHT_STAGGER) + 1, 0, credited)
	var reserved := credited - delivered if age >= 0.0 and age < CLAIM_TIME else 0
	art.load_art()
	g.home_menu.label(g, titles[3], d.heading, roundi(66.0 * unit), IVORY, false, 468.0 * d.scale.x, false, 4)
	art.paint_tabs(g, d, titles, 3)
	art.paint_wallet(g, d.wallet, unit, int(g.data.eyes) - reserved)

	var stage := Transform2D(Vector2(d.scale.x, 0), Vector2(0, d.scale.y), d.view.position)
	canvas.draw_set_transform_matrix(stage)
	paint_treasure(canvas, stage, time, age, available)
	paint_spirits(g, canvas, time, graves.ready)
	paint_gauge(canvas, time, float(graves.progress))
	canvas.draw_set_transform(Vector2.ZERO)

	var title: Rect2 = d.daily_title
	var half := Vector2(title.size.x, title.size.y * 0.5)
	art.text_block(g, "PRESENTE DA", Rect2(title.position, half), roundi(39.0 * unit), 1, IVORY, true)
	art.text_block(g, "MADRUGADA", Rect2(title.position + Vector2(0, half.y), half), roundi(39.0 * unit), 1, IVORY, true)
	art.text_block(g, "+5 DIAMANTES", d.daily_value, roundi(38.0 * unit), 1,
		MINT if available else Color("b6a5c8"), true)
	art.text_block(g, "A cada 24 horas" if available else str(daily.status), d.daily_when,
		roundi(26.0 * unit), 1, IVORY, true)
	action(g, art, d.daily_button, str(daily.button).to_upper(), daily.action, unit, available, available, false)

	art.text_block(g, "PRÊMIOS DO CEMITÉRIO", d.graves_title, roundi(42.0 * unit), 1, IVORY, true)
	if bool(graves.ready):
		g.home_menu.slab(g, d.pairs, Color("18342f"), Color("7cbd96"), 8.0 * unit, 2.0 * unit)
		art.text_block(g, str(graves.pairs), d.pairs.grow(-4.0 * unit), roundi(22.0 * unit), 1, MINT, true)
	art.text_block(g, str(graves.status), d.progress_label, roundi(29.0 * unit), 1, IVORY, true)
	art.text_block(g, "Limpe as lápides para revelar os prêmios.", d.instructions,
		roundi(23.0 * unit), 1, IVORY, true)
	art.text_block(g, "Ou venda o par fechado por 180 moedas.", d.sale,
		roundi(23.0 * unit), 1, IVORY, true)
	action(g, art, d.graves_button, str(graves.button).to_upper(), graves.action, unit, true, false, graves.ready)

	if age >= FLIGHT_START and age < CLAIM_TIME:
		canvas.draw_set_transform_matrix(stage)
		paint_flight(canvas, stage, age)
		canvas.draw_set_transform(Vector2.ZERO)

func action(g, art, rect: Rect2, title: String, id: String, unit: float,
		enabled: bool, gold: bool, gleam: bool) -> void:
	var canvas: Node2D = g.paint_target
	var face: Rect2 = g.market.pressed(g, rect, id)
	var style: StyleBoxTexture = art.plaques.compra if enabled else art.plaques.gaveta
	canvas.draw_style_box(style, face)
	var inside := face.grow_individual(-21.0 * unit, -12.0 * unit, -21.0 * unit, -16.0 * unit)
	if enabled and not gold:
		g.home_menu.slab(g, inside, Color("124452"), Color("327780"), 8.0 * unit, 2.0 * unit)
	if gold or gleam:
		var phase := fposmod(float(g.ui_time) * 0.53, 1.0)
		var at := Vector2(lerpf(inside.position.x + 22.0 * unit, inside.end.x - 22.0 * unit, phase),
			inside.position.y + 6.0 * unit)
		halo(canvas, at, Vector2(86, 14) * unit, Color(1.0, 0.92, 0.64, sin(phase * PI) * 0.45))
	var ink := Color("35180e") if gold else IVORY if enabled else Color("bfa9cf")
	art.text_block(g, title, face.grow(-13.0 * unit), roundi(36.0 * unit), 1, ink, true, 0 if gold else 2)
	if enabled:
		g.home_menu.register(g, rect, id)

func paint_gauge(canvas: Node2D, time: float, amount: float) -> void:
	var track := Rect2(1018, 573, 504, 31)
	var points := bevel(track.grow(3.0), 8.0)
	canvas.draw_colored_polygon(points, Color("351d27"))
	canvas.draw_colored_polygon(bevel(track, 7.0), Color("bd7941"))
	canvas.draw_colored_polygon(bevel(track.grow(-4), 5.0), Color("201122"))
	canvas.draw_line(track.position + Vector2(9, 1), track.position + Vector2(track.size.x - 9, 1),
		Color("ffcc81"), 1.6, true)
	var fill := track.grow(-6)
	fill.size.x *= clampf(amount, 0.0, 1.0) * smoothstep(0.0, 0.8, time - opened_at)
	if fill.size.x <= 1.0:
		return
	var cut := minf(4.0, fill.size.x * 0.36)
	canvas.draw_colored_polygon(bevel(fill, cut), Color("23c7c5"))
	canvas.draw_rect(Rect2(fill.position + Vector2(cut, 4), Vector2(fill.size.x - 2.0 * cut, 3.0)), Color("aaf8ea"))
	var shine := fill.position.x + fill.size.x * fposmod(time * 0.62, 1.0)
	var start := maxf(fill.position.x + cut, shine - 21.0)
	var end := minf(fill.end.x - cut, shine + 21.0)
	if end > start:
		canvas.draw_rect(Rect2(start, fill.position.y + 3, end - start, fill.size.y - 6), Color(0.80, 1, 1, 0.25))

func bevel(rect: Rect2, cut: float) -> PackedVector2Array:
	var p := rect.position
	var e := rect.end
	return PackedVector2Array([p + Vector2(cut, 0), Vector2(e.x - cut, p.y),
		Vector2(e.x, p.y + cut), e - Vector2(0, cut), e - Vector2(cut, 0),
		Vector2(p.x + cut, e.y), Vector2(p.x, e.y - cut), p + Vector2(0, cut)])

func paint_treasure(canvas: Node2D, stage: Transform2D, time: float, age: float, available: bool) -> void:
	var rising := age >= 0.0 and age < FLIGHT_START
	if available or rising:
		var bob := TREASURE + Vector2(sin(time * 1.7) * 4.0, sin(time * 2.75) * 8.0)
		var point := bob.lerp(LAUNCH, smoothstep(0.0, FLIGHT_START, age)) if rising else bob
		var source := TREASURE + Vector2(0, 63)
		for i in 7:
			var angle := -PI * 0.5 + (i - 3) * 0.31 + sin(time * 1.6 + i) * 0.076
			var extent := 125.0 + 22.0 * cos(i * 1.9 + time * 2.1)
			var light := Color(0.21, 0.77, 1, 0.11 + 0.032 * sin(time * 2.8 + i))
			canvas.draw_polygon(PackedVector2Array([source, source + Vector2.from_angle(angle - 0.12) * extent,
				source + Vector2.from_angle(angle + 0.12) * extent]),
				PackedColorArray([light, Color(light, 0.0), Color(light, 0.0)]))
		halo(canvas, point + Vector2(0, 14), Vector2(303, 240), Color(0.19, 0.71, 1, 0.42))
		for i in 12:
			var life := fposmod(time * 0.76 + i * 0.341, 1.0)
			var drift := Vector2(sin(i * 2.4 + life * 4.0) * (23 + life * 91), -126.0 * life)
			var at := TREASURE + Vector2(0, 45) + drift
			var opacity := sin(life * PI) * 0.70
			halo(canvas, at, Vector2(16, 16), Color(AQUA, opacity * 0.42))
			canvas.draw_circle(at, 1.2 + float(i % 3) * 0.5, Color(MINT, opacity), true, -1.0, true)
		diamond(canvas, stage, point, 131.0 + sin(time * 2.35) * 3.0, sin(time * 1.85) * 0.084)
		star(canvas, point + Vector2(39, -28), 5.0 + 8.0 * pow(maxf(0.0, sin(time * 3.15)), 4.0), Color("fff5cb"))
	if age >= 0.0 and age < 0.90:
		var fade := 1.0 - smoothstep(0.18, 0.90, age)
		var origin := TREASURE + Vector2(0, 49)
		halo(canvas, origin, Vector2(312, 120), Color(0.36, 0.86, 1, fade * 0.68))
		for i in 16:
			var direction := Vector2.from_angle(PI + i * TAU / 16.0)
			var at := origin + direction * (32.0 + age * (140.0 + (i % 3) * 23.0))
			at.y -= age * 65.0
			star(canvas, at, (3.8 + (i % 4)) * fade, Color(MINT if i % 2 else Color("ffd68a"), fade))

func paint_spirits(g, canvas: Node2D, time: float, ready: bool) -> void:
	var centers := [Vector2(1057, 428), Vector2(1282, 401), Vector2(1492, 414)]
	for i in centers.size():
		var phase := time * (1.45 + i * 0.14) + i * 2.1
		var center: Vector2 = centers[i]
		var head := spirit_point(center, phase)
		for j in range(18, 0, -1):
			var taper := 1.0 - float(j) / 19.0
			var tail := spirit_point(center, phase - j * 0.12)
			var next := spirit_point(center, phase - (j - 1) * 0.12)
			canvas.draw_line(tail, next, Color(AQUA, 0.22 * taper), 13.0 * taper + 1.0, true)
			canvas.draw_line(tail, next, Color(MINT, 0.61 * taper), 3.9 * taper + 0.7, true)
		var width := 65.0 if ready else 52.0
		halo(canvas, head, Vector2.ONE * width, Color(AQUA, 0.58))
		var soul: Texture2D = g.art.soul(time + i * 0.13)
		var size := soul.get_size() * (32.0 / soul.get_height())
		canvas.draw_texture_rect(soul, Rect2(head - size * 0.5, size), false, Color(0.81, 1, 1, 0.82))

func spirit_point(center: Vector2, time: float) -> Vector2:
	return center + Vector2(cos(time) * 42.0, sin(time * 1.7) * 18.0 + sin(time) * 12.0)

func paint_flight(canvas: Node2D, stage: Transform2D, age: float) -> void:
	for i in credited:
		var t := (age - FLIGHT_START - i * FLIGHT_STAGGER) / FLIGHT_TIME
		if t < 0.0 or t > 1.0:
			continue
		var mid := Vector2(1030 + i * 32.0, 106 - i * 24.0)
		var position := flight_point(mid, t)
		for j in range(8, 0, -1):
			var trail := flight_point(mid, maxf(0.0, t - j * 0.021))
			halo(canvas, trail, Vector2.ONE * (34.0 - j * 2.1), Color(AQUA, 0.22 - j * 0.020))
		diamond(canvas, stage, position, lerpf(47.0 if i == 0 else 31.0, 18.0, t), t * 1.18)
	var hit := age - (FLIGHT_START + FLIGHT_TIME)
	if hit >= 0.0 and credited > 0:
		var fade := 1.0 - smoothstep(0.09, 0.62, hit)
		halo(canvas, WALLET_DIAMOND, Vector2(142, 88), Color(0.38, 0.94, 1, 0.67 * fade))
		for i in 8:
			var direction := Vector2.from_angle(i * TAU / 8.0)
			star(canvas, WALLET_DIAMOND + direction * (14.0 + hit * 56.0),
				(7.0 - (i % 3)) * fade, Color(MINT, fade))

func flight_point(mid: Vector2, t: float) -> Vector2:
	return LAUNCH.lerp(mid, t).lerp(mid.lerp(WALLET_DIAMOND, t), t)

func diamond(canvas: Node2D, stage: Transform2D, center: Vector2, height: float, angle: float) -> void:
	var size := DIAMOND.get_size() * (height / DIAMOND.get_height())
	canvas.draw_set_transform_matrix(stage * Transform2D(angle, center))
	canvas.draw_texture_rect(DIAMOND, Rect2(-size * 0.5, size), false)
	canvas.draw_set_transform_matrix(stage)

func halo(canvas: Node2D, center: Vector2, size: Vector2, tint: Color) -> void:
	canvas.draw_texture_rect(glow, Rect2(center - size * 0.5, size), false, tint)

func star(canvas: Node2D, center: Vector2, radius: float, tint: Color) -> void:
	if radius < 0.5:
		return
	var points := PackedVector2Array()
	for i in 8:
		var length := radius if i % 2 == 0 else radius * 0.20
		points.append(center + Vector2.from_angle(i * PI * 0.25) * length)
	canvas.draw_colored_polygon(points, tint)
