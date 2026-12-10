class_name HordeExperimentVessel
extends Node2D

const Art = preload("res://scripts/progression_art.gd")
const Liquid = preload("res://scripts/experiment_liquid.gdshader")
const SHATTER_AT := 0.33

var liquid: ColorRect
var frame: TextureRect
var rect := Rect2()
var pane := Rect2()
var age := 0.0
var stage := ""
var t := 0.0
var tone := Color.WHITE

func _init() -> void:
	z_index = 2
	frame = TextureRect.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.texture = Art.texture("ampola")
	add_child(frame)
	liquid = ColorRect.new()
	liquid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := ShaderMaterial.new()
	paint.shader = Liquid
	liquid.material = paint
	add_child(liquid)

func place(box: Rect2) -> void:
	var tex := frame.texture
	var size := tex.get_size() * minf(box.size.x / tex.get_width(), box.size.y / tex.get_height())
	rect = Rect2(box.get_center() - size * 0.5, size)
	pane = Rect2(rect.position + rect.size * Vector2(0.094, 0.268), rect.size * Vector2(0.814, 0.570))
	frame.position = rect.position
	frame.size = rect.size
	liquid.position = pane.position
	liquid.size = pane.size

func animate(p: HordeExperimentPresentation, clock: float) -> void:
	stage = p.stage()
	age = p.elapsed
	t = p.portion()
	tone = HordeExperimentArt.variant(p.shown_level).color
	var crack := smoothstep(SHATTER_AT - 0.06, SHATTER_AT + 0.11, t) if stage == "react" else 0.0
	var opacity := 1.0 - crack
	if stage == "award":
		opacity = 0.0
	elif stage == "reset":
		opacity = smoothstep(0.0, 1.0, t)
	var shake := 0.0
	if stage == "react":
		shake = (1.0 - crack) * smoothstep(0, 0.28, t) * clampf(rect.size.y / 220.0, 0.4, 1.4)
	frame.modulate.a = opacity
	liquid.modulate.a = opacity
	position = Vector2(sin(age * 118.0) * 5.5, sin(age * 79.0) * 1.7) * shake
	var paint: ShaderMaterial = liquid.material
	paint.set_shader_parameter("amount", p.amount())
	paint.set_shader_parameter("liquid", tone)
	paint.set_shader_parameter("clock", clock)
	paint.set_shader_parameter("energy", p.energy() * 0.83)
	queue_redraw()

func inlet() -> Vector2:
	return Vector2(rect.get_center().x, rect.position.y + rect.size.y * 0.095)

func award_origin() -> Vector2:
	return rect.get_center() + Vector2(0.0, rect.size.y * 0.02)

func _draw() -> void:
	if rect.size.y <= 1.0:
		return
	var unit := rect.size.y / 290.0
	var center := award_origin()
	var flash := 0.0
	if stage == "react":
		flash = smoothstep(0.22, 0.40, t) * (1.0 - smoothstep(0.49, 0.93, t))
	elif stage == "award":
		flash = (1.0 - smoothstep(0.0, 0.70, age)) * 0.19
	Art.light(self, center, Vector2(208, 310) * unit, Color(tone, 0.16 + flash * 0.68))

func burst(c: Node2D, p: HordeExperimentPresentation) -> void:
	if p.stage() == "react" and p.portion() <= SHATTER_AT + 0.05:
		stress_lines(c, p.portion())
	var life: float = (p.portion() - SHATTER_AT) * 0.86 if p.stage() == "react" else p.elapsed + 0.58 if p.stage() == "award" else -1.0
	if life < 0.0 or life >= 1.18:
		return
	var unit := rect.size.y / 290.0
	var center := award_origin()
	var flash := sin(smoothstep(0.0, 0.50, life) * PI)
	Art.light(c, center, Vector2(263, 280) * unit, Color(tone.lerp(Color.WHITE, 0.46), flash * 0.79))
	for index in 3:
		var side := float(index - 1)
		Art.draw(c, "bruma", center + Vector2(side * (43.0 + life * 99.0), 14.0 - life * 116.0 + index * 10.0) * unit,
			(42.0 + life * 65.0) * unit, Color(tone, flash * (0.32 if index == 1 else 0.41)), side * 0.6)
	metal_fragment(c, Rect2(0.29, 0.0, 0.42, 0.268), life, Vector2(31, -190), 1.25)
	metal_fragment(c, Rect2(0.0, 0.848, 1.0, 0.152), life, Vector2(-42, 20), -0.24)
	for index in 5:
		var angle := index * TAU / 5.0 - 0.6
		var direction := Vector2(cos(angle), sin(angle))
		var side := signf(direction.x)
		var fragment := center + (direction * (18.0 + life * (146.0 + 16.0 * index))
			+ Vector2(0, life * life * 214.0)) * unit
		var alpha := smoothstep(0.00, 0.08, life) * (1.0 - smoothstep(0.29, 0.87, life))
		Art.draw(c, "vidro", fragment, (24.0 + index % 3 * 9.0) * unit,
			Color(tone.lerp(Color.WHITE, 0.67), alpha), angle + life * side * 3.7)
	for index in 21:
		var side := -1.0 if index % 2 == 0 else 1.0
		var launch := (91.0 + (index * 29 % 87)) * side
		var gravity := life * life * 260.0 - life * float(70 + index * 37 % 167)
		var point := center + Vector2(launch * life, gravity) * unit
		var alpha := smoothstep(0.0, 0.10, life) * (1.0 - smoothstep(0.43, 1.12, life))
		if index < 12:
			Art.draw(c, "vidro", point, (9.0 + index % 4 * 4.0) * unit,
				Color(tone.lerp(Color.WHITE, 0.66), alpha), index * 2.4 + life * side * 5.8)
		else:
			c.draw_circle(point, maxf(1.0, (2.5 + index % 4) * unit), Color(tone.lightened(0.56), alpha), true, -1.0, true)

func stress_lines(c: Node2D, phase: float) -> void:
	var growth := smoothstep(0.08, SHATTER_AT, phase)
	if growth <= 0.0:
		return
	var origin := pane.position + pane.size * Vector2(0.53, 0.54) + position
	var alpha := growth * (1.0 - smoothstep(SHATTER_AT, SHATTER_AT + 0.05, phase))
	var branches := [
		[Vector2(-0.13, -0.13), Vector2(-0.27, -0.14), Vector2(-0.34, -0.31)],
		[Vector2(0.09, -0.08), Vector2(0.24, -0.13), Vector2(0.32, -0.33)],
		[Vector2(-0.12, 0.09), Vector2(-0.22, 0.23), Vector2(-0.37, 0.28)],
		[Vector2(0.15, 0.04), Vector2(0.26, 0.11), Vector2(0.42, 0.08)],
		[Vector2(0.05, 0.19), Vector2(0.17, 0.25), Vector2(0.19, 0.43)],
	]
	for branch in branches:
		var points := PackedVector2Array([origin])
		for node in branch:
			points.append(origin + pane.size * Vector2(node) * growth)
		c.draw_polyline(points, Color(tone, alpha * 0.48), 4.0, true)
		c.draw_polyline(points, Color(tone.lerp(Color.WHITE, 0.86), alpha * 0.82), 1.15, true)

func metal_fragment(c: Node2D, region: Rect2, life: float, speed: Vector2, spin: float) -> void:
	var unit := rect.size.y / 290.0
	var size := rect.size * region.size
	var origin := rect.position + rect.size * region.get_center()
	var offset := (speed * life + Vector2(0.0, 270.0 * life * life)) * unit
	var fade := smoothstep(0.01, 0.08, life) * (1.0 - smoothstep(0.38, 0.83, life))
	var texture_size := frame.texture.get_size()
	c.draw_set_transform(origin + offset, life * spin, Vector2.ONE)
	c.draw_texture_rect_region(frame.texture, Rect2(-size * 0.5, size),
		Rect2(texture_size * region.position, texture_size * region.size), Color(1.0, 1.0, 1.0, fade))
	c.draw_set_transform(Vector2.ZERO)
