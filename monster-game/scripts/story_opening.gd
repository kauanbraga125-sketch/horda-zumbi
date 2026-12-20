extends RefCounted

const MUSIC := "cemetery_opening"
const ART = preload("res://assets/art/story_opening/first_call.webp")
const SCORE = preload("res://assets/audio/story_opening/first_call.ogg")
const COMPOSITION = preload("res://scripts/story_opening.gdshader")
const TITLE_FONT = preload("res://assets/fonts/Cinzel-Variable.ttf")
const STORY_FONT = preload("res://assets/fonts/Lora-Variable.ttf")
const INK := Color("0b0815")
const CREAM := Color("fff1d6")
const END_OF_STORY := 14.55
const FADE := 0.55
const CAPTIONS = [
	[0.65, ["O sino da capela estava mudo havia anos."]],
	[3.0, ["Um sino tocou do outro lado do rio.", "O da capela respondeu sozinho."]],
	[5.85, ["O primeiro zumbi saiu da terra.", "Então ouviu três batidinhas na cova vizinha."]],
	[8.7, ["— Vem. A gente vai junto."]],
	[10.65, ["A névoa escondeu a ponte.", "As batidas ecoaram no cemitério."]],
]

var stage: ColorRect
var material: ShaderMaterial
var elapsed := 0.0
var fade_start := END_OF_STORY

func attach(parent: Node2D) -> void:
	material = ShaderMaterial.new()
	material.shader = COMPOSITION
	material.set_shader_parameter("illustration", ART)
	stage = ColorRect.new()
	stage.material = material
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.show_behind_parent = true
	stage.hide()
	parent.add_child(stage)

func begin(g) -> void:
	elapsed = 0.0
	fade_start = END_OF_STORY
	g.sound.clips[MUSIC] = SCORE
	_update_stage(g.full_rect())

func set_visible(visible: bool) -> void:
	stage.visible = visible

func skip() -> void:
	fade_start = minf(fade_start, elapsed)

func update(view: Rect2, delta: float) -> bool:
	elapsed += delta
	_update_stage(view)
	return elapsed >= fade_start + FADE

func _opacity() -> float:
	return smoothstep(0.0, 0.60, elapsed) * (1.0 - smoothstep(fade_start, fade_start + FADE, elapsed))

func _update_stage(view: Rect2) -> void:
	stage.position = view.position
	stage.size = view.size
	var awakening := smoothstep(5.30, 6.15, elapsed)
	var bridge := smoothstep(10.1, 11.0, elapsed)
	material.set_shader_parameter("age", elapsed)
	material.set_shader_parameter("opacity", _opacity())
	material.set_shader_parameter("view_aspect", view.size.x / view.size.y)
	material.set_shader_parameter("panel_light", Vector3(1.0 - awakening * 0.27,
		0.34 + awakening * (0.66 - bridge * 0.21), 0.29 + bridge * 0.71))

func paint(g) -> void:
	var view: Rect2 = g.full_rect()
	var canvas: Node2D = g.paint_target
	var alpha := _opacity()
	var center := view.get_center()
	_centered(canvas, TITLE_FONT, "Acorde a Horda", Vector2(center.x, view.position.y + 53), 35, Color(CREAM, alpha))
	for i in range(CAPTIONS.size() - 1, -1, -1):
		var start: float = CAPTIONS[i][0]
		if elapsed < start:
			continue
		var end: float = CAPTIONS[i + 1][0] if i + 1 < CAPTIONS.size() else END_OF_STORY + FADE
		var caption_alpha := alpha * smoothstep(start, start + 0.14, elapsed) * (1.0 - smoothstep(end - 0.12, end, elapsed))
		var lines: Array = CAPTIONS[i][1]
		for line_index in range(lines.size()):
			var baseline := view.end.y - 47.0 - (lines.size() - 1 - line_index) * 34.0
			_centered(canvas, STORY_FONT, lines[line_index], Vector2(center.x, baseline), 26, Color(CREAM, caption_alpha))
		break
	if elapsed < fade_start:
		var button := Rect2(view.end.x - 127, view.position.y + 25, 100, 46)
		g.panel(button, Color("231931"), Color("997e66"), 9, 1, false)
		g.text("PULAR", button.get_center() + Vector2(0, 6), 17, CREAM, true, true)
		g.home_menu.register(g, button, "story_opening_skip")

func _centered(canvas: Node2D, font: Font, value: String, at: Vector2, size: int, color: Color) -> void:
	at.x -= font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	canvas.draw_string_outline(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(INK, color.a * 0.90))
	canvas.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func reveal_run(g, tint := INK, duration := 0.42) -> void:
	var veil := ColorRect.new()
	var view: Rect2 = g.full_rect()
	veil.color = tint
	veil.position = view.position
	veil.size = view.size
	veil.z_index = 5
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(veil)
	var tween := veil.create_tween()
	tween.tween_property(veil, "modulate:a", 0.0, duration)
	tween.tween_callback(veil.queue_free)
