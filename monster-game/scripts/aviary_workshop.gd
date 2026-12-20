extends RefCounted

const BACKDROP := "res://assets/art/aviario_mercado/oficina.webp"
const NEST := "res://assets/art/aviario_mercado/ninho.webp"
const POLES := "res://assets/art/aviario_mercado/poleiros/"
const AMBIENCE = preload("res://scripts/aviary_workshop_ambience.gdshader")
const REFERENCE := Vector2(1870, 841)
const PERCH_HEIGHT := 0.611
const SOURCE_PERCH := 0.538
const MINT := Color("8dfff1")
const GOLD := Color("ffd278")
const Catalog = preload("res://scripts/bird_catalog.gd")
# Each position is measured on the new perched illustration, including the props hanging below it.
const ACCENTS := {
	"ferrugem": [Vector2(0.907, 0.25), Color("28ffc4")],
	"estatica": [Vector2(0.64, 0.424), Color("80ff9d")],
	"sinaleiro": [Vector2(0.539, 0.88), Color("fcb743")],
	"tranco": [Vector2(0.267, 0.263), Color("50bfb2")],
	"carbono": [Vector2(0.365, 0.292), Color("ffb049")],
}

var room: Sprite2D
var nest_texture: ImageTexture
var poses: Dictionary = {}
var supports: Dictionary = {}

func attach(g) -> void:
	room = Sprite2D.new()
	room.centered = false
	room.z_index = -3
	room.hide()
	var environment := ShaderMaterial.new()
	environment.shader = AMBIENCE
	room.material = environment
	g.add_child(room)

func sync(g) -> void:
	room.visible = g.screen == "birds"
	if not room.visible:
		return
	if room.texture == null:
		room.texture = load_webp(BACKDROP)
		nest_art()
		supports = JSON.parse_string(FileAccess.get_file_as_string(POLES + "apoios.json"))
	var view: Rect2 = g.full_rect()
	room.position = view.position
	room.scale = view.size / REFERENCE
	room.material.set_shader_parameter("clock", float(g.ui_time))

func load_webp(path: String, mipmaps := false) -> ImageTexture:
	var image := Image.new()
	var loaded := image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
	assert(loaded == OK, "Arte do aviário ausente: " + path)
	if mipmaps:
		image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func nest_art() -> ImageTexture:
	if nest_texture == null:
		nest_texture = load_webp(NEST)
	return nest_texture

func pose_texture(id: String) -> Texture2D:
	if id=="maquinista":
		supports[id]=[.52,.85]
		return preload("res://scripts/avenue_challenges.gd").owl_texture()
	if not poses.has(id):
		var sprite := CanvasTexture.new()
		sprite.diffuse_texture = load_webp(POLES + id + ".webp", true)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		poses[id] = sprite
	return poses[id]

func portrait(c: Node2D, id: String, rect: Rect2, tint := Color.WHITE) -> void:
	var texture := pose_texture(id)
	var size := texture.get_size() * minf(rect.size.x / texture.get_width(), rect.size.y / texture.get_height())
	c.draw_texture_rect(texture, Rect2(rect.get_center() - size / 2.0, size), false, tint)

func nest(g, art, chamber: Rect2, id: String, index: int, landing: float) -> void:
	var canvas: Node2D = g.paint_target
	var texture_size := nest_texture.get_size()
	var seam := roundf(texture_size.y * SOURCE_PERCH)
	var shelf := chamber.size.y * PERCH_HEIGHT
	canvas.draw_texture_rect_region(nest_texture, Rect2(chamber.position, Vector2(chamber.size.x, shelf)),
		Rect2(0, 0, texture_size.x, seam))
	canvas.draw_texture_rect_region(nest_texture, Rect2(chamber.position + Vector2(0, shelf),
		Vector2(chamber.size.x, chamber.size.y - shelf)), Rect2(0, seam, texture_size.x, texture_size.y - seam))
	var time := float(g.ui_time) + index * 1.37
	var lantern := chamber.position + chamber.size * Vector2(0.496, 0.201)
	var glow := 0.18 + sin(time * 4.5) * 0.055 + sin(time * 8.9) * 0.035
	art.portrait_light(canvas, lantern, chamber.size * Vector2(0.37, 0.19), Color(GOLD, glow))
	for i in 5:
		var t := fposmod(time * (0.27 + i * 0.018) + i * 0.29, 1.0)
		var at := chamber.position + chamber.size * Vector2(0.072 + 0.013 * sin(i * 2.2 + t * 5.0), lerpf(0.502, 0.389, t))
		canvas.draw_circle(at, chamber.size.y * (0.0048 - i * 0.00033), Color(MINT, sin(t * PI) * 0.66), true, -1.0, true)
	if not id.is_empty():
		perched(canvas, art, chamber, id, time, landing)
	var drift := fposmod(time * 0.31, 1.0)
	var highlight := chamber.position + chamber.size * Vector2(0.773, lerpf(0.29, 0.53, drift))
	art.portrait_light(canvas, highlight, chamber.size * Vector2(0.18, 0.14), Color(MINT, sin(drift * PI) * 0.21))
	for i in 5:
		var t := fposmod(time * 0.25 + i * 0.23, 1.0)
		var at := chamber.position + chamber.size * Vector2(0.22 + i * 0.13 + 0.017 * sin(8.0 * t), lerpf(0.72, 0.29, t))
		canvas.draw_circle(at, chamber.size.y * 0.0029, Color(GOLD if i % 2 else MINT, sin(t * PI) * 0.64), true, -1.0, true)

func perch_fit(chamber: Rect2, id: String) -> Dictionary:
	var bird := pose_texture(id)
	var support: Array = supports[id]
	var feet := Vector2(support[0], support[1])
	var source := bird.get_size()
	var perch := chamber.position + chamber.size * Vector2(0.488, PERCH_HEIGHT + 0.010)
	var span := chamber.size * Vector2(0.258, 0.346)
	var top := span.y / (source.y * feet.y)
	var bottom := chamber.size.y * 0.155 / (source.y * maxf(0.01, 1.0 - feet.y))
	var width := span.x / (source.x * maxf(feet.x, 1.0 - feet.x))
	return {"texture": bird, "size": source * minf(minf(top, bottom), width), "at": perch, "pivot": feet}

func perched(canvas: Node2D, art, chamber: Rect2, id: String, time: float, landing: float) -> void:
	var pose := perch_fit(chamber, id)
	var perch: Vector2 = pose.at
	art.portrait_light(canvas, perch + Vector2(0, 2), chamber.size * Vector2(0.28, 0.048), Color(0.06, 0.022, 0.09, 0.70))
	var approach := clampf(landing / 0.65, 0, 1)
	var drop := smoothstep(0.17, 1.0, approach) * chamber.size.y * 0.097
	var settle := sin(smoothstep(0.0, 0.33, approach) * PI) * 0.065
	var species := Catalog.IDS.find(id)
	var breath := sin(time * (2.12 + (species % 5) * 0.34) + species * 1.17)
	var twitch := pow(maxf(0.0, sin(time * 1.43 + species * 2.2)), 6.0)
	# Scale around the measured midpoint of the claws, which stays on the perch even at rest.
	canvas.draw_set_transform(perch - Vector2(approach * chamber.size.x * 0.041, drop), approach * 0.108,
		Vector2(1.0 - breath * 0.012 + settle * 0.48, 1.0 + breath * 0.026 - twitch * 0.015 - settle))
	var size: Vector2 = pose.size
	var pivot: Vector2 = pose.pivot
	canvas.draw_texture_rect(pose.texture, Rect2(-size * pivot, size), false)
	if ACCENTS.has(id):
		var accent: Array = ACCENTS[id]
		var marked: Vector2 = accent[0]
		var tint: Color = accent[1]
		art.portrait_light(canvas, (marked - pivot) * size, size * Vector2(0.16, 0.16), Color(tint, 0.25 * twitch))
	canvas.draw_set_transform(Vector2.ZERO)
	if approach > 0.0 and approach < 0.42:
		for i in 9:
			var life := 1.0 - approach / 0.42
			var direction := Vector2.from_angle(TAU * i / 9.0)
			var p := perch + direction * chamber.size.y * (0.036 + life * 0.127)
			canvas.draw_circle(p, (1.5 + i % 3) * (1.0 - life), Color(GOLD, (1.0 - life) * 0.83), true, -1.0, true)

func chest(g, art, bounds: Rect2) -> void:
	var canvas: Node2D = g.paint_target
	var time: float = g.ui_time
	var displayed: Rect2 = art.draw(canvas, "crate_0", bounds, Color.WHITE, sin(time * 1.8) * 0.009)
	var pulse := 0.15 + 0.23 * pow(maxf(0, sin(time * 2.68)), 3)
	art.portrait_light(canvas, displayed.position + displayed.size * Vector2(0.63, 0.58),
		displayed.size * Vector2(0.42, 0.44), Color(0.91, 0.38, 1.0, pulse))
	for i in 7:
		var t := fposmod(time * 0.29 + i * 0.187, 1.0)
		var p := displayed.position + displayed.size * Vector2(0.52 + sin(t * 5.7 + i * 2.4) * (0.09 + 0.29 * t), lerpf(0.70, 0.06, t))
		canvas.draw_circle(p, 1.4 + 0.47 * (i % 3), Color(GOLD if i % 2 else Color("eaa7ff"), sin(t * PI) * 0.65), true, -1.0, true)
