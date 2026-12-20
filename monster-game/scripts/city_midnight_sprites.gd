extends RefCounted

const Outline = preload("res://scripts/foreground_outline.gd")
const ART := "historia/abertura-cidade/meia-noite/"
const ART_PATH := "res://assets/art/cemiterio/" + ART

var heavy: Texture2D
var cage: Texture2D
var clock: Texture2D
var bomb_skin: Texture2D
var stride_sheet: Texture2D
var stride_cell := Vector2.ZERO
var stride_anchor := Vector2.ZERO
var stride_columns := 0
var stride_start := 0
var stride_loop := 0
var bite_frames := 0
var intro_fps := 24.0
var run_fps := 29.0

func load_art(art) -> bool:
	if ready():
		return true
	heavy = art.landscape(ART + "caixote-pesado", false)
	cage = art.landscape(ART + "jaula-cao", false)
	clock = art.landscape("historia/ultima-badalada/relogio-de-painel")
	bomb_skin = art.landscape(ART + "bomba-pavio", false)
	stride_sheet = art.landscape(ART + "cao-de-corda", false)
	var motion = JSON.parse_string(FileAccess.get_file_as_string(ART_PATH + "cao-de-corda.json"))
	if motion is not Dictionary:
		return false
	stride_cell = Vector2(motion.cell[0], motion.cell[1])
	stride_anchor = Vector2(motion.anchor[0], motion.anchor[1])
	stride_columns = int(motion.columns)
	stride_start = int(motion.start)
	stride_loop = int(motion.loop)
	bite_frames = int(motion.bite)
	intro_fps = float(motion.intro_fps)
	run_fps = float(motion.run_fps)
	return ready()

func ready() -> bool:
	return (heavy != null and cage != null and clock != null and bomb_skin != null and stride_sheet != null
		and stride_columns > 0 and stride_start > 0 and stride_loop > 0 and bite_frames > 0 and stride_anchor.y > 0.0)

func crate(canvas: Node2D, shot: Transform2D, centre: Vector2, height: float,
		angle: float, is_cage: bool, alpha: float, opening: float) -> void:
	var texture := cage if is_cage else heavy
	var size := texture.get_size() * (height / texture.get_height())
	var rect := Rect2(-size * 0.5, size)
	canvas.draw_set_transform_matrix(shot * Transform2D(angle, Vector2.ONE, 0.0, centre))
	Outline.sprite(canvas, texture, rect, Color(Color.WHITE, alpha))
	if is_cage:
		paint_gate(canvas, rect, opening, alpha)
	canvas.draw_set_transform(Vector2.ZERO)

func paint_gate(canvas: Node2D, rect: Rect2, opening: float, alpha: float) -> void:
	var inset := rect.position + rect.size * Vector2(0.184, 0.299)
	var size := rect.size * Vector2(0.543, 0.575)
	var end_x := lerpf(size.x, -size.x * 0.38, opening)
	var tilt := size.y * 0.17 * sin(opening * PI * 0.5)
	var eye := inset + size * Vector2(0.68, 0.37)
	var embers := alpha * (0.64 + 0.36 * opening)
	canvas.draw_circle(eye, 4.8, Color("f5a441", embers * 0.17), true, -1.0, true)
	canvas.draw_circle(eye, 1.8, Color("ffd77d", embers), true, -1.0, true)
	var outline := PackedVector2Array([inset, inset + Vector2(end_x, -tilt),
		inset + Vector2(end_x, size.y + tilt), inset + Vector2(0.0, size.y), inset])
	canvas.draw_polyline(outline, Color("16131a", alpha), 5.2, true)
	canvas.draw_polyline(outline, Color("7c7779", alpha), 2.5, true)
	for index in range(1, 5):
		var fraction := float(index) / 5.0
		var top := inset + Vector2(end_x * fraction, -tilt * fraction)
		var base := inset + Vector2(end_x * fraction, size.y + tilt * fraction)
		canvas.draw_line(top, base, Color("121119", alpha), 5.7, true)
		canvas.draw_line(top, base, Color("888b89", alpha), 2.7, true)
	var latch := inset + Vector2(end_x * 0.90, size.y * 0.55)
	canvas.draw_circle(latch, 4.4, Color("35251b", alpha), true, -1.0, true)
	canvas.draw_circle(latch, 2.7, Color("dba25e", alpha), true, -1.0, true)

func paint_clock(canvas: Node2D, cab: Transform2D, mount: Rect2, time: float, chime: float, final_shot: bool) -> void:
	# Only the hands move. The four screws and contact shadow follow the truck suspension.
	var dial := mount.get_center()
	var radius := mount.size.x * 0.5
	canvas.draw_set_transform_matrix(cab * Transform2D(0.0, dial))
	var frame := Rect2(-mount.size * 0.5, mount.size)
	canvas.draw_texture_rect(clock, frame.grow(0.85), false, Color("100b0c", 0.92))
	canvas.draw_texture_rect(clock, frame, false, Color("e8d8c1"))
	var minutes := fposmod(time * 4.0, 60.0)
	if final_shot:
		minutes = lerpf(51.0, 60.0, chime)
	var minute := Vector2.UP.rotated(minutes * TAU / 60.0)
	var hour := Vector2.UP.rotated((minutes / 60.0 - 1.0) * TAU / 12.0)
	canvas.draw_line(Vector2.ZERO, hour * radius * 0.41, Color("271921"), 2.1, true)
	canvas.draw_line(-minute * 2.0, minute * radius * 0.62, Color("432126"), 1.35, true)
	if not final_shot:
		var second := Vector2.UP.rotated(floorf(time * 6.0) * TAU / 60.0)
		canvas.draw_line(-second * 2.4, second * radius * 0.64, Color("ac3120"), 0.82, true)
	canvas.draw_circle(Vector2.ZERO, 1.65, Color("461f18"), true, -1.0, true)
	canvas.draw_circle(Vector2.ZERO, 0.85, Color("ffdc83"), true, -1.0, true)
	var glow := sin(PI * chime) if final_shot else chime
	if glow > 0.0:
		canvas.draw_arc(Vector2.ZERO, radius * 0.79, 0.0, TAU, 44, Color("ffd588", glow * 0.79), 1.65, true)
	canvas.draw_set_transform(Vector2.ZERO)

func bomb(canvas: Node2D, shot: Transform2D, centre: Vector2, diameter: float,
		angle: float, time: float, urgency: float) -> void:
	var size := bomb_skin.get_size() * (diameter / bomb_skin.get_width())
	var rect := Rect2(-size * Vector2(0.50, 0.638), size)
	var wick := rect.position + size * Vector2(0.853, 0.047)
	var flicker := 0.5 + 0.5 * sin(time * (24.0 + urgency * 24.0))
	canvas.draw_set_transform_matrix(shot * Transform2D(angle, Vector2.ONE, 0.0, centre))
	Outline.sprite(canvas, bomb_skin, rect, Color.WHITE.lerp(Color("ffbf85"), urgency * flicker * 0.38))
	canvas.draw_circle(wick, 9.0 + flicker * 4.5, Color("ff7e38", 0.18 + urgency * 0.22), true, -1.0, true)
	canvas.draw_circle(wick, 2.7 + flicker * 1.5, Color("fff5b4"), true, -1.0, true)
	for index in 4:
		var ray := Vector2.from_angle(time * 18.0 + float(index) * TAU / 4.0)
		var travel := 8.0 + 4.0 * flicker + urgency * 6.0
		canvas.draw_line(wick + ray * 4.3, wick + ray * travel, Color("ffad50", 0.79), 1.65, true)
	canvas.draw_set_transform(Vector2.ZERO)

func hound(canvas: Node2D, foot: Vector2, height: float, age: float, bite_at: float) -> void:
	var elapsed := age - float(stride_start) / intro_fps
	var frame := clampi(floori(age * intro_fps), 0, stride_start - 1)
	if elapsed >= 0.0:
		frame = stride_start + posmod(floori(elapsed * run_fps), stride_loop)
	var bite := floori((age - bite_at) * 29.0)
	if bite >= 0 and bite < bite_frames:
		frame = stride_start + stride_loop + bite
	var index := Vector2(frame % stride_columns, floori(float(frame) / stride_columns))
	var source := Rect2(index * stride_cell, stride_cell)
	var scale := height / stride_anchor.y * lerpf(0.78, 1.0, smoothstep(0.0, 0.22, age))
	var rect := Rect2(foot - stride_anchor * scale, stride_cell * scale)
	Outline.region(canvas, stride_sheet, rect, source, Color("f6ebe1"))
