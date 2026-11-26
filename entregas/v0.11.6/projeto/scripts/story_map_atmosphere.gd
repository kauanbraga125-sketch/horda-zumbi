extends RefCounted

const LANDSCAPE = preload("res://assets/art/story_map/vale.webp")
const RIVER_MASK = preload("res://assets/art/story_map/river-mask.png")
const WATER = preload("res://scripts/story_map_water.gdshader")
const Wildlife = preload("res://scripts/story_map_wildlife.gd")
const SIZE := Vector2(1672, 941)

var background: ColorRect
var material: ShaderMaterial
var wildlife := Wildlife.new()
var projection := Rect2(Vector2.ZERO, SIZE)
var scale := 1.0

func attach(parent: Node2D) -> void:
	material = ShaderMaterial.new()
	material.shader = WATER
	material.set_shader_parameter("landscape", LANDSCAPE)
	material.set_shader_parameter("river_mask", RIVER_MASK)
	background = ColorRect.new()
	background.material = material
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.show_behind_parent = true
	background.hide()
	parent.add_child(background)

func set_visible(value: bool) -> void:
	background.visible = value

func update(rect: Rect2, age: float) -> void:
	projection = rect
	scale = rect.size.x / SIZE.x
	background.position = rect.position
	background.size = rect.size
	material.set_shader_parameter("age", age)

func project(point: Vector2) -> Vector2:
	return projection.position + point * scale

func paint(canvas: Node2D, age: float) -> void:
	for i in range(14):
		var travel := fposmod(age * (0.05 + i * 0.004) + i * 0.267, 1.0)
		var center := Vector2(41.0 + fposmod(i * 221.0, 1530.0), 128.0 + fposmod(i * 173.0, 752.0))
		var point := project(center + Vector2(sin(travel * TAU + i) * 22.0, -travel * 35.0))
		var alpha := sin(travel * PI) * 0.48
		canvas.draw_circle(point, 3.8 * scale, Color(1.0, 0.75, 0.38, alpha * 0.15), true, -1.0, true)
		canvas.draw_circle(point, 1.2 * scale, Color(1.0, 0.88, 0.60, alpha), true, -1.0, true)
	wildlife.paint(canvas, self, age)

func paint_bridge(canvas: Node2D, amount: float) -> void:
	var left := Vector2(426, 603)
	var right := Vector2(497, 596)
	for half in range(2):
		var hinge := left if half == 0 else right
		var center := left.lerp(right, 0.5)
		var post := hinge.lerp(center, 1.0 - amount * 0.82) - Vector2(0, amount * (26.0 if half == 0 else 13.0))
		for height in [6.0, 28.0]:
			var offset := Vector2(0, height)
			canvas.draw_line(project(hinge - offset), project(post - offset), Color("433446"), 3.6 * scale, true)
		for i in range(6):
			var foot := hinge.lerp(post, i / 5.0)
			var top := foot - Vector2(0, 36.0 + sin(i * 0.49) * 3.0)
			canvas.draw_line(project(foot), project(top), Color("1f1b30"), 3.0 * scale, true)
			canvas.draw_line(project(foot + Vector2(1.0, -1.0)), project(top + Vector2(1.0, 2.0)),
				Color("63516a"), 1.1 * scale, true)
