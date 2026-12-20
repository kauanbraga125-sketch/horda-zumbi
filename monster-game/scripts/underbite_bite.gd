extends RefCounted

const Earth := preload("res://scripts/underbite_earth.gd")
const Rules := preload("res://scripts/underbite.gd")
const SKIN := Color("ba665e")
const RIM := Color("f1b08c")
const SHADE := Color("371c23")

var poses: Array[ImageTexture] = []

func _init() -> void:
	for name in ["mordida-preparo", "mordida-aberta", "mordida-fecho"]:
		poses.append(Earth.load_sprite(name))

func pose(c: Node2D, point: Vector2, progress: float, tint: Color) -> Rect2:
	var index := 0 if progress < 0.34 else (1 if progress < 0.70 else 2)
	var image := poses[index]
	if image == null: return Rect2()
	var size := image.get_size() * (0.49 if index != 2 else 0.525)
	var uncover := smoothstep(0.17, 0.34, progress)
	var brace := sin(PI * smoothstep(0.65, 0.91, progress))
	var at := point - Vector2(size.x * 0.79, size.y * (0.54 + 0.46 * uncover) + 12.0 * brace)
	var full := Rect2(at, size)
	var height := minf(size.y, point.y + 4.0 - at.y)
	var region := Rect2(Vector2.ZERO, Vector2(image.get_width(), image.get_height() * height / size.y))
	c.draw_texture_rect_region(image, Rect2(at, Vector2(size.x, height)), region, tint)
	return full

func whip(c: Node2D, mouth: Vector2, target: Vector2, reach: float, energy: float, index: int) -> void:
	if reach < 0.025 or energy < 0.01: return
	var tip := mouth.lerp(target, reach)
	var delta := tip - mouth
	var normal := delta.normalized().orthogonal()
	var dark := PackedVector2Array()
	var rim := PackedVector2Array()
	var opposite := PackedVector2Array()
	for segment in range(13):
		var p := float(segment) / 12.0
		var curve := sin(PI * p) * (19.0 + 7.0 * absf(index - 1)) + sin(p * TAU) * (index - 1) * 7.0
		var spine := mouth + delta * p + normal * curve * reach
		var thickness := lerpf(9.7 - index * 1.4, 1.7, p) * (0.82 + sin(PI * p) * 0.23)
		dark.append(spine - normal * thickness)
		opposite.append(spine + normal * thickness)
		rim.append(spine - normal * thickness * 0.41)
	opposite.reverse()
	dark.append_array(opposite)
	c.draw_colored_polygon(dark, Color(SHADE, energy))
	c.draw_polyline(rim, Color(SKIN, energy), 6.8 - index * 0.8, true)
	c.draw_polyline(rim, Color(RIM, energy * 0.73), 1.7, true)
	var tangent := delta.normalized()
	var prong := PackedVector2Array([tip - tangent * 11.0 + normal * 3.5,
		tip + tangent * 5.0, tip - tangent * 2.0 - normal * 7.0, tip - tangent * 8.0])
	c.draw_colored_polygon(prong, Color(RIM.darkened(0.19), energy * reach))

func paint(g, foot: Vector2, progress: float, car: Dictionary, tint: Color) -> void:
	var c: Node2D = g.paint_target
	var body := pose(c, foot, progress, tint)
	if not body.has_area() or progress < 0.35 or progress > 0.74: return
	var reach := smoothstep(0.35, Rules.BITE_HIT - 0.035, progress)
	var recoil := smoothstep(Rules.BITE_HIT, 0.75, progress)
	var mouth := body.position + body.size * Vector2(0.831, 0.415)
	var body_y := float(car.y) - 46.0 - 113.0 * sin(recoil * PI * 0.5)
	for i in range(3):
		var snap := (i - 1) * 7.0
		var anchor := Vector2(float(car.x) + (i - 1) * float(car.width) * 0.255 + recoil * 23.0, body_y + snap)
		whip(c, mouth + Vector2((i - 1) * 5.0, snap), anchor, reach * (1.0 - recoil * 0.93),
			tint.a * (1.0 - recoil * 0.85), i)
