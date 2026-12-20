extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")
const INK := "272029"

static func bomb(canvas: Node2D, texture: Texture2D, shot: Transform2D, point: Vector2,
		height: float, angle: float, time: float, urgency: float) -> void:
	var pulse := (0.5 + 0.5 * sin(time * (16.0 + 21.0 * urgency))) * urgency
	var tint := Color.WHITE.lerp(Color("ff9158"), pulse * 0.65)
	var size := texture.get_size() * (height / texture.get_height())
	var fuse := Vector2(height * 0.13, -height * 0.43)
	canvas.draw_set_transform_matrix(shot * Transform2D(angle, Vector2.ONE, 0.0, point))
	ForegroundOutline.sprite(canvas, texture, Rect2(-size * 0.5, size), tint)
	canvas.draw_circle(fuse, 9.0 + pulse * 8.0, Color("ff9146", 0.21 + pulse * 0.2), true, -1, true)
	canvas.draw_circle(fuse, 3.0 + pulse * 2.0, Color("fff3ad"), true, -1, true)
	for i in 5:
		var ray := Vector2.from_angle(time * 15.0 + i * TAU / 5.0)
		canvas.draw_line(fuse + ray * 5.0, fuse + ray * (10.0 + pulse * 8.0), Color("ffae53", 0.86), 1.6, true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

static func stamp(canvas: Node2D, item: String, height: float, alpha: float) -> void:
	var at := Vector2(height * 0.14, height * 0.11)
	var radius := height * 0.13
	canvas.draw_circle(at, radius + 1.8, Color("544032", alpha), true, -1, true)
	canvas.draw_circle(at, radius, Color("e6cf98", alpha), true, -1, true)
	match item:
		"duck":
			canvas.draw_circle(at + Vector2(-2, -1), radius * 0.42, Color("493c2c", alpha), true, -1, true)
			canvas.draw_circle(at + Vector2(2, 2), radius * 0.47, Color("493c2c", alpha), true, -1, true)
		"spring":
			for i in 3:
				var y := -3.0 + i * 3.0
				canvas.draw_line(at + Vector2(-3, y + 1.5), at + Vector2(3, y), Color("314f5e", alpha), 1.7, true)
		"alarm":
			canvas.draw_arc(at, radius * 0.61, 0.0, TAU, 20, Color("493c2c", alpha), 1.4, true)
			canvas.draw_polyline(PackedVector2Array([at + Vector2(0, -4), at, at + Vector2(3, -2)]), Color("493c2c", alpha), 1.15, true)

static func paint(canvas: Node2D, e: Dictionary) -> void:
	var size: Vector2 = e.city_cargo_size
	var alpha := float(e.city_cargo_alpha)
	var squash := clampf(float(e.city_cargo_squash) / 0.14, 0.0, 1.0)
	var scale := size / 100.0 * Vector2(1.0 + squash * 0.13, 1.0 - squash * 0.15)
	var angle := float(e.city_cargo_angle)
	var centre := Vector2(float(e.x), float(e.y) + size.y * squash * 0.055)
	match str(e.city_cargo_item):
		"duck":
			canvas.draw_set_transform(centre, clampf(angle, -0.29, 0.29), scale)
			duck(canvas, alpha)
		"spring":
			canvas.draw_set_transform(centre, clampf(angle, -0.36, 0.36), scale)
			spring(canvas, alpha)
		"alarm":
			canvas.draw_set_transform(centre, angle, scale)
			alarm(canvas, squash, alpha)
	canvas.draw_set_transform(Vector2.ZERO)

static func duck(canvas: Node2D, alpha: float) -> void:
	outline(canvas, [Vector2(-42, 9), Vector2(-33, -9), Vector2(-12, -16), Vector2(16, -9),
		Vector2(38, -23), Vector2(44, -7), Vector2(45, 9), Vector2(36, 25),
		Vector2(12, 36), Vector2(-13, 35), Vector2(-34, 26)], "e9a43b", alpha)
	canvas.draw_circle(Vector2(-22, -19), 22, Color(INK, alpha), true, -1, true)
	canvas.draw_circle(Vector2(-22, -19), 18.5, Color("ffd46c", alpha), true, -1, true)
	outline(canvas, [Vector2(-48, -17), Vector2(-37, -22), Vector2(-27, -17),
		Vector2(-29, -8), Vector2(-44, -7)], "f18e52", alpha)
	canvas.draw_circle(Vector2(-29, -24), 4.2, Color(INK, alpha), true, -1, true)
	canvas.draw_circle(Vector2(-30, -25), 1.5, Color("fff1bc", alpha), true, -1, true)
	canvas.draw_arc(Vector2(11, 8), 17, 0.4, 2.5, 15, Color("a7663d", alpha), 3.5, true)

static func spring(canvas: Node2D, alpha: float) -> void:
	var coil := PackedVector2Array()
	for i in 25:
		var progress := float(i) / 24.0
		coil.append(Vector2(sin(progress * TAU * 4.0) * 32.0, -33.0 + progress * 66.0))
	canvas.draw_polyline(coil, Color(INK, alpha), 15.0, true)
	canvas.draw_polyline(coil, Color("82c5c2", alpha), 8.5, true)
	canvas.draw_polyline(coil, Color("ecf1c8", alpha), 2.8, true)
	for y in [-39.0, 37.0]:
		canvas.draw_rect(Rect2(-35.0, y - 6.0, 70.0, 12.0), Color(INK, alpha))
		canvas.draw_rect(Rect2(-31.0, y - 4.0, 62.0, 8.0), Color("bb8067", alpha))

static func alarm(canvas: Node2D, bounce: float, alpha: float) -> void:
	canvas.draw_line(Vector2(-22, 29), Vector2(-31, 43), Color(INK, alpha), 8, true)
	canvas.draw_line(Vector2(22, 29), Vector2(31, 43), Color(INK, alpha), 8, true)
	for side in [-1.0, 1.0]:
		var bell := Vector2(side * 27, -29)
		canvas.draw_circle(bell, 15, Color(INK, alpha), true, -1, true)
		canvas.draw_circle(bell, 10.5, Color("dda754", alpha), true, -1, true)
		if bounce > 0.0:
			canvas.draw_arc(bell, 19 + 6 * (1.0 - bounce), -2.7, -0.42, 10, Color("ffe1a2", alpha * bounce), 2.2, true)
	canvas.draw_circle(Vector2.ZERO, 39, Color(INK, alpha), true, -1, true)
	canvas.draw_circle(Vector2.ZERO, 34, Color("b97656", alpha), true, -1, true)
	canvas.draw_circle(Vector2.ZERO, 27, Color("ebd8a5", alpha), true, -1, true)
	for i in 12:
		var notch := Vector2.from_angle(i * TAU / 12.0)
		canvas.draw_line(notch * 20.0, notch * 23.5, Color("73574a", alpha), 2.0, true)
	canvas.draw_line(Vector2.ZERO, Vector2(0, -19), Color(INK, alpha), 4.0, true)
	canvas.draw_line(Vector2(0, -2), Vector2(-2, -13), Color("9e463c", alpha), 3.0, true)
	canvas.draw_circle(Vector2.ZERO, 3.5, Color(INK, alpha), true, -1, true)

static func outline(canvas: Node2D, points: Array, tone: String, alpha: float) -> void:
	var path := PackedVector2Array(points)
	canvas.draw_colored_polygon(path, Color(tone, alpha))
	path.append(path[0])
	canvas.draw_polyline(path, Color(INK, alpha), 4.2, true)
