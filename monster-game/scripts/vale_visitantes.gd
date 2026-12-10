extends RefCounted

const ATLAS := preload("res://assets/art/vale-anomalias/correndo.png")
const LIMBS := preload("res://assets/art/vale-anomalias/calcados.png")
const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const NAMES := ["pesquisador", "irmã", "mecanico", "guia", "porco", "gnomo"]
const LEG_NAMES := ["calca_1a", "calca_1b", "sapato_1", "calca_2a", "calca_2b", "sapato_2"]
const STRIDE := 62.0
const STANCE := 0.58
const THIGH := 18.5
const SHIN := 17.5
const LIGHT := Color("ead4bd")

var sprites: Array[AtlasTexture] = []
var limbs: Array[AtlasTexture] = []

func _init() -> void:
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/vale-anomalias/atlas.json"))
	for key in NAMES: sprites.append(atlas_part(ATLAS, layout[key]))
	for key in LEG_NAMES: limbs.append(atlas_part(LIMBS, layout[key]))

func atlas_part(sheet: Texture2D, r: Array) -> AtlasTexture:
	var sprite := AtlasTexture.new()
	sprite.atlas = sheet
	sprite.region = Rect2(r[0], r[1], r[2], r[3])
	sprite.filter_clip = true
	return sprite

func explorers(canvas: Node2D, clip: Rect2, at: Vector2, distance: float, time: float) -> void:
	var guide := at + Vector2(56.0, 0.0)
	var sister := at - Vector2(63.0, 0.0)
	if fits_point(clip, guide, 51.0):
		var hip := paint_runner(canvas, 0, guide, distance)
		var turn := smoothstep(0.22, 0.84, sin(time * 2.2 - 0.38))
		if turn > 0.0:
			journal(canvas, hip + Vector2(-14.0, -7.0), turn, time)
	if fits_point(clip, sister, 52.0):
		paint_runner(canvas, 1, sister, distance + STRIDE * 0.38)

func paint_runner(canvas: Node2D, kind: int, foot: Vector2, distance: float) -> Vector2:
	var cycle := distance / STRIDE
	var bob := 1.6 + 1.6 * cos(cycle * TAU * 2.0 - 0.27)
	var hip := foot + Vector2(-1.0, -32.0 - bob)
	shadow(canvas, foot, 25.0)
	for i in range(2):
		var phase := fposmod(cycle + i * 0.5, 1.0)
		var stride_width := STRIDE * STANCE
		var shift := stride_width * 0.5 - phase * STRIDE
		var lift := 0.0
		var toe_angle := 0.0
		if phase >= STANCE:
			var swing := (phase - STANCE) / (1.0 - STANCE)
			shift = lerpf(-stride_width * 0.5, stride_width * 0.5, smoothstep(0.0, 1.0, swing))
			lift = 13.0 * sin(swing * PI)
			toe_angle = 0.20 * sin(swing * TAU)
		var side := -4.0 if i == 0 else 3.0
		var ankle := foot + Vector2(shift + side, -6.2 - lift)
		var shade := LIGHT.darkened(0.27) if i == 0 else LIGHT
		paint_leg(canvas, kind, hip + Vector2(side, 0), ankle, toe_angle, shade)
	canvas.draw_set_transform(hip, 0.055 + sin(cycle * TAU) * 0.025)
	paint_body(canvas, kind, Vector2(0, 4.0), 77.0 if kind == 0 else 74.0, LIGHT)
	canvas.draw_set_transform(Vector2.ZERO)
	return hip

func paint_leg(canvas: Node2D, kind: int, root: Vector2, ankle: Vector2, angle: float, tint: Color) -> void:
	# Keep the ankle at its contact point and solve the knee from the two lengths.
	var axis := (ankle - root).normalized()
	var reach := clampf(root.distance_to(ankle), 2.0, THIGH + SHIN - 0.25)
	var along := (THIGH * THIGH - SHIN * SHIN + reach * reach) / (2.0 * reach)
	var bend := sqrt(maxf(0.0, THIGH * THIGH - along * along))
	var knee := root + axis * along - axis.orthogonal() * bend
	bone(canvas, limbs[kind * 3], root, knee, 13.4, tint)
	bone(canvas, limbs[kind * 3 + 1], knee, ankle, 10.3, tint)
	canvas.draw_set_transform(ankle, angle)
	canvas.draw_texture_rect(limbs[kind * 3 + 2], Rect2(-6.4, -3.0, 18.3, 9.2), false, tint)
	canvas.draw_set_transform(Vector2.ZERO)

func bone(canvas: Node2D, texture: AtlasTexture, start: Vector2, end: Vector2, width: float, tint: Color) -> void:
	var delta := end - start
	canvas.draw_set_transform(start, delta.angle() - PI * 0.5)
	canvas.draw_texture_rect(texture, Rect2(-width * 0.5, -3.4, width, delta.length() + 6.0), false, tint)

func stall_keeper(canvas: Node2D, clip: Rect2, foot: Vector2, time: float, kind: int) -> void:
	if not fits_point(clip, foot, 54.0): return
	var hip := foot - Vector2(0.0, 36.0)
	var beat := 2.25 if kind == 3 else 4.6
	canvas.draw_set_transform(hip + Vector2(0, sin(time * beat) * 2.0), sin(time * beat) * 0.033)
	paint_body(canvas, kind, Vector2.ZERO, 73.0, LIGHT.darkened(0.06))
	canvas.draw_set_transform(Vector2.ZERO)
	if kind == 3:
		var phase := fposmod(time + 1.8, 7.6)
		if phase < 3.8: speech(canvas, foot - Vector2(0, 134), "25 moedas por susto!", phase, clip)
	else:
		var strike := smoothstep(0.86, 1.0, cos(time * beat))
		if strike > 0.0:
			for i in range(5):
				var ray := Vector2.from_angle(float(i) * 1.256 - 0.9)
				var at := hip + Vector2(30.0, -23.0)
				canvas.draw_line(at + ray * 3.0, at + ray * (6.0 + strike * 8.0), Color(1.0, 0.72, 0.35, strike), 1.5, true)

func pig(canvas: Node2D, clip: Rect2, foot: Vector2, time: float) -> void:
	if not fits_point(clip, foot, 30.0): return
	var breathing := sin(time * 2.7) * 0.026
	shadow(canvas, foot, 17.0)
	canvas.draw_set_transform(foot, 0, Vector2(1.0 - breathing * 0.5, 1.0 + breathing))
	paint_body(canvas, 4, Vector2.ZERO, 40.0, LIGHT)
	canvas.draw_set_transform(Vector2.ZERO)

func peek(canvas: Node2D, stump: Rect2, clip: Rect2, time: float) -> void:
	var open := smoothstep(0.16, 0.81, sin(time * 2.08))
	if open <= 0.01: return
	var sprite := sprites[5]
	var source := sprite.region
	source.size.y *= 0.61
	var size := source.size * 0.10
	var at := Vector2(stump.get_center().x + 3.0, stump.position.y + 14.0 - open * 22.0)
	var dest := Rect2(at - Vector2(size.x * 0.5, size.y * 0.57), size)
	if not clip.encloses(dest): return
	canvas.draw_texture_rect_region(ATLAS, dest, source, LIGHT, false, true)

func paint_body(canvas: Node2D, kind: int, foot: Vector2, height: float, tint: Color) -> void:
	var texture := sprites[kind]
	var size := texture.get_size() * (height / texture.get_height())
	canvas.draw_texture_rect(texture, Rect2(foot - Vector2(size.x * 0.5, size.y), size), false, tint)

func journal(canvas: Node2D, at: Vector2, open: float, time: float) -> void:
	var wing := 7.0 + 7.0 * open
	var hinge := at + Vector2(0.0, 1.0)
	var cover := PackedVector2Array([at + Vector2(-wing, -10), at + Vector2(-2, -5), at + Vector2(wing, -9), at + Vector2(wing - 1.0, 5), hinge + Vector2(0.0, 8.0), at + Vector2(-wing, 2)])
	canvas.draw_colored_polygon(cover, Color("623f4b"))
	var shake := sin(time * 16.0) * open * 2.0
	var left := PackedVector2Array([at + Vector2(-wing + 1.0, -10.0), hinge - Vector2(0.0, 6.0), hinge + Vector2(0.0, 5.0), at + Vector2(-wing + 1.0, 1.0)])
	var right := PackedVector2Array([hinge - Vector2(0.0, 6.0), at + Vector2(wing - 2.0, -10.0 + shake), at + Vector2(wing - 2.0, 3.0 + shake * 0.5), hinge + Vector2(0.0, 5.0)])
	canvas.draw_colored_polygon(left, Color("e4bd7c"))
	canvas.draw_colored_polygon(right, Color("f3d39b"))
	canvas.draw_line(at + Vector2(3, -2), at + Vector2(wing - 4.0, -4.0 + shake), Color("92654b"), 1.0, true)

func speech(canvas: Node2D, at: Vector2, line: String, phase: float, clip: Rect2) -> void:
	var width := FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var box := Rect2(at - Vector2(width * 0.5 + 8, 19), Vector2(width + 16, 24))
	if not clip.encloses(box): return
	var alpha := smoothstep(0.0, 0.35, phase) * (1.0 - smoothstep(3.3, 3.8, phase))
	canvas.draw_rect(box, Color(0.22, 0.12, 0.16, alpha * 0.87))
	canvas.draw_string(FONT, at - Vector2(width * 0.5, 2), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.84, 0.66, alpha))

func shadow(canvas: Node2D, at: Vector2, radius: float) -> void:
	canvas.draw_set_transform(at + Vector2(3.0, -0.5), 0.0, Vector2(1.0, 0.16))
	canvas.draw_circle(Vector2.ZERO, radius, Color(0.19, 0.12, 0.18, 0.42), true, -1.0, true)
	canvas.draw_set_transform(Vector2.ZERO)

func fits_point(clip: Rect2, at: Vector2, padding: float) -> bool:
	var margin := Vector2.ONE * padding
	return clip.encloses(Rect2(at - margin, margin * 2.0))
