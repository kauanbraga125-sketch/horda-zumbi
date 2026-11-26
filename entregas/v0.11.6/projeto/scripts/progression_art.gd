extends RefCounted

const PATH := "res://assets/art/progresso/"
static var sprites: Dictionary = {}
static var aura: GradientTexture2D

static func texture(name: String) -> Texture2D:
	if not sprites.has(name):
		var source := Image.new()
		var loaded := source.load_webp_from_buffer(FileAccess.get_file_as_bytes(PATH + name + ".webp"))
		assert(loaded == OK, "Arte do progresso ausente: " + name)
		sprites[name] = ImageTexture.create_from_image(source)
	return sprites[name]

static func draw(canvas: Node2D, name: String, point: Vector2, height: float,
		tint := Color.WHITE, angle := 0.0) -> void:
	if tint.a < 0.01:
		return
	var img := texture(name)
	var size := img.get_size() * (height / img.get_height())
	canvas.draw_set_transform(point, angle)
	canvas.draw_texture_rect(img, Rect2(-size * 0.5, size), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)

static func light(canvas: Node2D, at: Vector2, size: Vector2, color: Color) -> void:
	if aura == null:
		var gradient := Gradient.new()
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		aura = GradientTexture2D.new()
		aura.width = 128
		aura.height = 128
		aura.gradient = gradient
		aura.fill = GradientTexture2D.FILL_RADIAL
		aura.fill_from = Vector2(0.5, 0.5)
		aura.fill_to = Vector2(1.0, 0.5)
	canvas.draw_texture_rect(aura, Rect2(at - size * 0.5, size), false, color)
