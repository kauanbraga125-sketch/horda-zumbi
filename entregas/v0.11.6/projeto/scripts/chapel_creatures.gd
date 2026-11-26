extends RefCounted

const SpriteMesh = preload("res://scripts/chapel_sprite_mesh.gd")
const ART := "capela-depth/criaturas/"
const UV := Rect2(0, 0, 1, 1)

# Origins match gravestones, stonework and brush in the panorama.
const NESTS := [
	{"lip": Vector2(919, 598), "cue": 0.63, "orbit": Vector2(1030, 443), "radius": Vector2(142, 42), "height": 39.0, "pace": 0.67},
	{"lip": Vector2(1166, 577), "cue": 1.97, "orbit": Vector2(1388, 352), "radius": Vector2(154, 56), "height": 43.0, "pace": 0.54},
	{"lip": Vector2(484, 577), "cue": 3.31, "orbit": Vector2(933, 461), "radius": Vector2(167, 38), "height": 34.0, "pace": 0.73},
	{"lip": Vector2(1067, 599), "cue": 4.49, "orbit": Vector2(1203, 279), "radius": Vector2(131, 45), "height": 36.0, "pace": 0.61},
	{"lip": Vector2(1508, 606), "cue": 5.47, "orbit": Vector2(1620, 466), "radius": Vector2(176, 54), "height": 37.0, "pace": 0.58},
]

static func patrol_point(nest: Dictionary, index: int, age: float) -> Vector2:
	var phase := age * float(nest.pace) + float(index) * 1.72
	var radius: Vector2 = nest.radius
	var patrol: Vector2 = nest.orbit + Vector2(cos(phase) * radius.x + sin(phase * 2.0) * 18.0,
		sin(phase) * radius.y + cos(phase * 2.0) * 16.0)
	var opening: Vector2 = nest.lip
	return opening.lerp(patrol, smoothstep(1.43, 7.0, age))

func paint_eyes(painter, canvas: Node2D, art_space: Transform2D, clip: Vector2, time: float) -> void:
	if time < float(NESTS[0].cue):
		return
	var body: Texture2D = painter.landscape(ART + "olho")
	var wing: Texture2D = painter.landscape(ART + "asa")
	if body == null or wing == null:
		return
	for i in range(NESTS.size()):
		var nest: Dictionary = NESTS[i]
		var age := time - float(nest.cue)
		if age <= 0.0:
			continue
		var opening: Vector2 = art_space * nest.lip
		var depth := art_space.y.y
		paint_warning(painter, canvas, opening, clip, depth, age, i)
		if age < 0.62:
			continue
		var height := float(nest.height) * depth
		var lift := smoothstep(0.63, 1.91, age)
		var flight := art_space * patrol_point(nest, i, age)
		var hover := sin(age * 4.9 + float(i) * 1.8) * 8.0 * depth * smoothstep(1.48, 2.62, age)
		var point := flight + Vector2(0.0, height * (0.74 - 1.74 * lift) + hover)
		if point.x + height * 1.6 <= clip.x or point.x - height * 1.6 >= clip.y:
			continue
		var body_size := body.get_size() * height / float(body.get_height())
		var wing_size := wing.get_size() * (height * 0.95 / float(wing.get_width()))
		var visible := smoothstep(0.62, 1.24, age)
		var glow_size := Vector2(height * 2.14, height * 1.68)
		var glow := Rect2(point - glow_size * 0.5, glow_size)
		painter.draw_clipped(canvas, painter.mist_texture(), glow, Color(0.80, 0.62, 0.29, visible * lift * 0.27), clip.x, clip.y)
		var unfold := smoothstep(0.87, 1.92, age)
		var flap := sin(age * (13.3 + float(i) * 0.47) + float(i))
		for side in [-1.0, 1.0]:
			var root := point + Vector2(side * body_size.x * 0.39, -height * 0.07)
			var angle: float = side * lerpf(0.70, -0.27 + flap * 0.53, unfold)
			var scale := Vector2(side * lerpf(0.36, 1.0, unfold), 0.86 + 0.14 * flap * unfold)
			paint_piece(canvas, wing, Rect2(Vector2(-2.0, -wing_size.y * 0.78), wing_size),
				Transform2D(angle, scale, 0.0, root), clip, opening.y, Color(0.87, 0.92, 0.83, visible))
		var blink := fposmod(age + float(i) * 0.43, 2.55)
		var eyelid := 1.0 - 0.59 * (smoothstep(2.27, 2.36, blink) - smoothstep(2.39, 2.52, blink)) * unfold
		var bank := (patrol_point(nest, i, age + 0.1).x - patrol_point(nest, i, age).x) * 0.012
		paint_piece(canvas, body, Rect2(-body_size * 0.5, body_size),
			Transform2D(clampf(bank, -0.19, 0.19) + flap * unfold * 0.06, Vector2(1.0, eyelid), 0.0, point),
			clip, opening.y, Color(0.94, 0.96, 0.86, visible))

func paint_warning(painter, canvas: Node2D, opening: Vector2, clip: Vector2, depth: float, age: float, index: int) -> void:
	if age >= 1.14 or opening.x < clip.x + 23.0 * depth or opening.x > clip.y - 23.0 * depth:
		return
	var flare := smoothstep(0.02, 0.57, age) * (1.0 - smoothstep(0.73, 1.14, age))
	var center := opening - Vector2(0, 5) * depth
	painter.draw_clipped(canvas, painter.mist_texture(), Rect2(center - Vector2(29, 12) * depth, Vector2(58, 24) * depth),
		Color(0.90, 0.68, 0.31, flare * 0.63), clip.x, clip.y)
	canvas.draw_circle(center, 2.6 * depth, Color(0.99, 0.78, 0.39, flare * 0.9), true, -1.0, true)
	for i in range(4):
		var lift := clampf((age - 0.17 - float(i) * 0.07) / 0.59, 0.0, 1.0)
		var wisp := center + Vector2(sin(float(i + index) * 2.5) * 20.0 * lift, -lift * (17.0 + 5.0 * i)) * depth
		canvas.draw_circle(wisp, 1.25 * depth, Color(0.89, 0.73, 0.41, flare * sin(lift * PI) * 0.79), true, -1.0, true)

func paint_piece(canvas: Node2D, texture: Texture2D, bounds: Rect2, pose: Transform2D, clip: Vector2, lip: float, color: Color) -> void:
	var mesh := SpriteMesh.new()
	mesh.add_sprite(bounds, pose, UV, clip, lip)
	mesh.draw(canvas, texture, color)
