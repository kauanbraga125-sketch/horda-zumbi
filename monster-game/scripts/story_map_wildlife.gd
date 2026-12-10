extends RefCounted

const CEMETERY = preload("res://assets/art/story_map/cemetery-animations.webp")
const GRAVES := [Vector2(109, 704), Vector2(276, 683), Vector2(179, 857)]
const PIVOTS := [Vector2(96,164), Vector2(96,164), Vector2(96,104), Vector2(96,92), Vector2(96,170)]

func paint(canvas: Node2D, art, age: float) -> void:
	var stone := Vector2(148 + sin(age * 0.70) * 25, 853 + sin(age * 0.70) * 8)
	_sprite(canvas, art, stone, 0, age * 4.0, 0.68, Color.WHITE, cos(age * 0.70) < 0.0)
	var jaw := Vector2(376, 786)
	_sprite(canvas, art, jaw, 1, age * 2.8, 0.63, Color("c8bed6"))
	var flyer := Vector2(275 + sin(age * 0.58) * 124, 432 + cos(age * 0.76) * 21)
	_sprite(canvas, art, flyer, 2, age * 8.0, 0.54, Color(0.64, 0.58, 0.73, 0.84), cos(age * 0.58) < 0.0)
	for i in range(2):
		var center := Vector2(257, 636) if i == 0 else Vector2(73, 793)
		center += Vector2(16.0 * sin(age * 0.8 + i * 2.4), 10.0 * cos(age * 1.23 + i * 1.9))
		_sprite(canvas, art, center, 3, age * 4.8 + i, 0.59 if i == 0 else 0.43,
			Color(0.82, 1.0, 0.94, 0.79 + sin(age * 1.7 + i) * 0.12))
	for i in range(GRAVES.size()):
		var phase := fposmod(age + i * 1.47, 7.6)
		var lift := smoothstep(0.2, 1.15, phase) * (1.0 - smoothstep(3.2, 4.2, phase))
		if lift > 0.015:
			_hand(canvas, art, GRAVES[i], phase, lift)

func _sprite(canvas: Node2D, art, anchor: Vector2, row: int, motion: float,
	size: float, tint: Color, flipped := false) -> void:
	var frame := posmod(floori(motion), 4)
	var ratio: float = art.scale * size
	var pivot: Vector2 = PIVOTS[row] * ratio
	var extent := Vector2(192, 192) * ratio
	var point: Vector2 = art.project(anchor)
	canvas.draw_set_transform(point, 0.0, Vector2(-1.0 if flipped else 1.0, 1.0))
	canvas.draw_texture_rect_region(CEMETERY, Rect2(-pivot, extent),
		Rect2(Vector2(frame, row) * 192.0, Vector2(192, 192)), tint)
	canvas.draw_set_transform(Vector2.ZERO)

func _hand(canvas: Node2D, art, grave: Vector2, phase: float, lift: float) -> void:
	var ratio: float = art.scale * 0.54
	var frame := posmod(floori(phase * 5.0), 4)
	var rise := 49.0 * lift
	var point: Vector2 = art.project(grave)
	var top := 94.0
	var source := Rect2(frame * 192.0, 768.0 + top + 49.0 - rise, 192.0, rise)
	var dest := Rect2(point - Vector2(96.0, rise) * ratio, Vector2(192.0, rise) * ratio)
	canvas.draw_texture_rect_region(CEMETERY, dest, source, Color(0.92, 1.0, 0.96, 0.95))
