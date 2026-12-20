extends RefCounted

const Art = preload("res://scripts/progression_art.gd")
const GOLD := Color("ffce79")
const IVORY := Color("fff2d4")
const MINT := Color("a9efd0")
const FOREST := Color("254e43")
const PLUM := Color("302039")

static var textures: Dictionary = {}

static func texture(path: String) -> Texture2D:
	if not textures.has(path):
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/" + path + ".webp")) != OK:
			return null
		textures[path] = ImageTexture.create_from_image(image)
	return textures[path]

static func plaque(g, rect: Rect2, key: String, tint := Color.WHITE) -> void:
	if tint.a <= 0.0:
		return
	var parts = g.market.objects_view
	parts.load_art()
	var style: StyleBoxTexture = parts.plaques[key]
	if tint == Color.WHITE:
		g.paint_target.draw_style_box(style, rect)
		return
	var colored := style.duplicate() as StyleBoxTexture
	colored.modulate_color = tint
	g.paint_target.draw_style_box(colored, rect)

static func frame(g, rect: Rect2, tone: Color, rim: Color, decorative := false) -> void:
	g.home_menu.slab(g, rect, tone, rim, 13, 5)
	if decorative:
		g.home_menu.corners(g, rect, rim.lightened(0.16))

static func button(g, bounds: Rect2, title: String, action: String, size: int, style := "purple") -> void:
	var rect := bounds
	var mouse: Vector2 = g.get_local_mouse_position()
	if not action.is_empty() and g.pressed_button == action:
		rect.position.y += 3
	var bright := not action.is_empty() and bounds.has_point(mouse)
	var text_color := IVORY
	if style == "gold" or style == "purple":
		plaque(g, rect, "compra" if style == "gold" else "gaveta", Color(1.12, 1.1, 1.06) if bright else Color.WHITE)
		text_color = Color("2c160f") if style == "gold" else IVORY
	else:
		var tone := FOREST if style == "green" else Color("30263d")
		frame(g, rect, tone.lightened(0.09) if bright else tone, Color("91b9a5") if style == "green" else Color("6f5c76"))
		if style == "disabled":
			text_color = Color("b5a9bd")
	var center := rect.get_center() + Vector2(0, size * 0.33)
	if style == "gold":
		var font: Font = g.home_menu.label_font
		while size > 13 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > rect.size.x - 24:
			size -= 1
		var baseline := center - Vector2(font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5, 0.0)
		g.paint_target.draw_string(font, baseline + Vector2(0, 1.4), title, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("ffd18d"))
		g.paint_target.draw_string(font, baseline, title, HORIZONTAL_ALIGNMENT_LEFT, -1, size, text_color)
	else:
		g.home_menu.label(g, title, center, size, text_color, true, rect.size.x - 24, false, 3)
	if not action.is_empty():
		g.home_menu.register(g, bounds, action)

static func seal(g, at: Vector2, radius: float, time: float, strength := 1.0) -> void:
	if strength <= 0.0:
		return
	var canvas: Node2D = g.paint_target
	var shimmer := (0.28 + 0.06 * sin(time * 3.8)) * strength
	Art.light(canvas, at, Vector2.ONE * radius * 4.2, Color(MINT, shimmer))
	canvas.draw_circle(at + Vector2(0, 3), radius + 3.0, Color(0.03, 0.01, 0.05, 0.8 * strength), true, -1, true)
	canvas.draw_circle(at, radius + 2.0, Color("392725", strength), true, -1, true)
	canvas.draw_circle(at, radius, Color(GOLD, strength), false, 3.0, true)
	canvas.draw_circle(at, radius - 5.0, Color(FOREST, strength), true, -1, true)
	Art.light(canvas, at - Vector2(0, radius * 0.21), Vector2.ONE * radius * 1.4, Color("96f3b8", 0.87 * strength))
	canvas.draw_arc(at, radius - 4.5, -PI, TAU, 34, Color("78ccab", 0.80 * strength), 1.8, true)
	g.gameplay_ui.glyph(g, "check", at, radius * 1.15, Color(IVORY, strength))

static func lamp(canvas: Node2D, at: Vector2, radius: float, time: float, weight := 1.0) -> void:
	var flicker := 0.33 + sin(time * 6.4) * 0.055 + sin(time * 11.1) * 0.04
	Art.light(canvas, at, Vector2(radius * 1.46, radius * 1.9), Color(1.0, 0.49, 0.14, flicker * weight))
	Art.light(canvas, at, Vector2(radius * 0.48, radius * 0.77), Color(1.0, 0.78, 0.30, 0.35 * weight))

static func motes(canvas: Node2D, bounds: Rect2, time: float, color: Color, count: int) -> void:
	for index in count:
		var life := fposmod(time * (0.08 + index % 3 * 0.021) + index * 0.618, 1.0)
		var across := fposmod(index * 0.371 + life * 0.19, 1.0)
		var at := bounds.position + Vector2(across, 1.0 - life) * bounds.size
		var glow := sin(life * PI) * color.a
		canvas.draw_circle(at, 0.9 + index % 4 * 0.44, Color(color, glow), true, -1.0, true)
		if index % 4 == 0:
			Art.light(canvas, at, Vector2.ONE * 22.0, Color(color, glow * 0.4))
