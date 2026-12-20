extends RefCounted

const SpriteMesh = preload("res://scripts/chapel_sprite_mesh.gd")
const ART := "capela-depth/criaturas/"
const RISE_TIME := 1.36
const DIG_TIME := 2.16
const DIVE_START := 1.12
const DIVE_END := 1.76
const RUN_SOLE := 116.0
const DIG_SOLE := 146.0
const TINT := Color(0.90, 0.96, 0.85, 0.97)

# This profile traces the gravel path in the painted courtyard.
const SOIL := [
	Vector2(0, 653), Vector2(424, 652), Vector2(548, 649), Vector2(688, 651),
	Vector2(820, 650), Vector2(947, 651), Vector2(1062, 649), Vector2(1180, 652),
	Vector2(1367, 648), Vector2(1492, 649), Vector2(1584, 650), Vector2(1737, 648),
	Vector2(1868, 651), Vector2(2172, 652),
]
const CROSSINGS := [
	{"cue": 0.92, "from": 936.0, "to": 1168.0, "stride": 3.55, "height": 48.0},
	{"cue": 3.78, "from": 544.0, "to": 952.0, "stride": 3.45, "height": 51.0},
	{"cue": 6.10, "from": 1118.0, "to": 1564.0, "stride": 3.75, "height": 46.0},
	{"cue": 8.86, "from": 724.0, "to": 1165.0, "stride": 3.55, "height": 52.0},
	{"cue": 11.47, "from": 960.0, "to": 1423.0, "stride": 3.85, "height": 46.0},
	{"cue": 13.55, "from": 1179.0, "to": 1687.0, "stride": 4.05, "height": 49.0},
]

static func soil_y(x: float) -> float:
	for i in range(1, SOIL.size()):
		var right: Vector2 = SOIL[i]
		if x <= right.x:
			var left: Vector2 = SOIL[i - 1]
			return lerpf(left.y, right.y, clampf(inverse_lerp(left.x, right.x, x), 0.0, 1.0))
	return SOIL[-1].y

static func yard_position(crossing: Dictionary, age: float) -> Vector2:
	var progress := clampf((age - RISE_TIME) / float(crossing.stride), 0.0, 1.0)
	var travel := lerpf(progress, smoothstep(0.0, 1.0, progress), 0.24)
	var x := lerpf(float(crossing.from), float(crossing.to), travel)
	return Vector2(x, soil_y(x))

static func digging_frame(time: float) -> int:
	if time < 0.22:
		return 0
	if time >= DIVE_START:
		return 3
	return 1 + posmod(floori((time - 0.22) * 8.6), 2)

static func dirt_open(time: float) -> float:
	return smoothstep(0.16, 1.22, time) * (1.0 - smoothstep(1.56, DIG_TIME, time))

func paint(painter, canvas: Node2D, art_space: Transform2D, clip: Vector2, time: float) -> void:
	if time < float(CROSSINGS[0].cue) or time >= 21.2:
		return
	var running: Texture2D = painter.landscape(ART + "corredores")
	var digging: Texture2D = painter.landscape(ART + "escavacao")
	var soil: Texture2D = painter.landscape(ART + "terra-escavada")
	if running == null or digging == null or soil == null:
		return
	for i in range(CROSSINGS.size()):
		var crossing: Dictionary = CROSSINGS[i]
		var age := time - float(crossing.cue)
		var stride_end := RISE_TIME + float(crossing.stride)
		if age <= 0.0 or age >= stride_end + DIG_TIME:
			continue
		var height := float(crossing.height) * art_space.y.y
		var foot := art_space * yard_position(crossing, age)
		if foot.x + height * 1.6 <= clip.x or foot.x - height * 1.6 >= clip.y:
			continue
		if age < RISE_TIME:
			paint_emergence(painter, canvas, running, digging, soil, foot, height, clip, age, i)
		elif age < stride_end:
			var stride := (age - RISE_TIME) * (3.10 + float(i % 3) * 0.19)
			paint_shadow(painter, canvas, foot, height, clip, 1.0)
			paint_pose(canvas, running, posmod(floori(stride * 4.0) + 1, 4), RUN_SOLE, foot,
				height, 0.0, clip, foot.y + 1.0)
		else:
			paint_dig(painter, canvas, digging, soil, foot, height, clip, age - stride_end, i)

func paint_emergence(painter, canvas: Node2D, running: Texture2D, digging: Texture2D, soil: Texture2D,
		foot: Vector2, height: float, clip: Vector2, age: float, seed: int) -> void:
	var opening := smoothstep(0.10, 0.52, age) * (1.0 - smoothstep(0.89, RISE_TIME, age))
	var lift := smoothstep(0.43, 1.18, age)
	paint_opening(canvas, soil, foot, height, opening, clip, false)
	paint_shadow(painter, canvas, foot, height, clip, lift)
	var anchor := foot + Vector2(0.0, height * (1.0 - lift))
	if age < 1.17:
		paint_pose(canvas, digging, 0, DIG_SOLE, anchor, height, 0.0, clip, foot.y + 1.0)
	else:
		paint_pose(canvas, running, 1, RUN_SOLE, foot, height, 0.0, clip, foot.y + 1.0)
	paint_opening(canvas, soil, foot, height, opening, clip, true)
	paint_clods(canvas, foot, height, clip, age - 0.37, seed, false)

func paint_dig(painter, canvas: Node2D, digging: Texture2D, soil: Texture2D, foot: Vector2,
		height: float, clip: Vector2, time: float, seed: int) -> void:
	var mouth := foot + Vector2(height * 0.24, 0.0)
	var opening := dirt_open(time)
	var dive := smoothstep(DIVE_START, DIVE_END, time)
	var scratch := smoothstep(0.14, 0.24, time) * (1.0 - smoothstep(0.98, DIVE_START, time))
	var shove := (0.02 + 0.055 * sin((time - 0.19) * TAU * 4.3)) * scratch
	var anchor := foot + Vector2(height * (shove + 0.28 * dive), height * dive * 1.31)
	paint_opening(canvas, soil, mouth, height, opening, clip, false)
	paint_shadow(painter, canvas, foot, height, clip, (1.0 - dive) * (1.0 - opening * 0.52))
	paint_pose(canvas, digging, digging_frame(time), DIG_SOLE, anchor, height,
		0.28 * dive + 0.045 * scratch * cos(time * TAU * 4.3), clip, foot.y + 2.0)
	paint_opening(canvas, soil, mouth, height, opening, clip, true)
	paint_clods(canvas, mouth, height, clip, time - 0.20, seed, true)

func paint_pose(canvas: Node2D, sheet: Texture2D, frame: int, sole: float, anchor: Vector2,
		height: float, angle: float, clip: Vector2, floor_y: float) -> void:
	var scale := height / float(sheet.get_height())
	var half := float(sheet.get_width()) * 0.125
	var bounds := Rect2(-half * scale, -sole * scale, 2.0 * half * scale, height)
	var pose := Transform2D(angle, anchor)
	var mesh := SpriteMesh.new()
	mesh.add_sprite(bounds, pose, Rect2(frame * 0.25, 0.0, 0.25, 1.0), clip, floor_y)
	mesh.draw(canvas, sheet, TINT)

func paint_shadow(painter, canvas: Node2D, foot: Vector2, height: float, clip: Vector2, strength: float) -> void:
	var size := Vector2(1.49, 0.26) * height
	var shape := Rect2(foot - size * Vector2(0.54, 0.46), size)
	painter.draw_clipped(canvas, painter.mist_texture(), shape,
		Color(0.05, 0.083, 0.057, strength * 0.83), clip.x, clip.y)

func paint_opening(canvas: Node2D, soil: Texture2D, foot: Vector2, height: float, amount: float,
		clip: Vector2, near_lip: bool) -> void:
	if amount < 0.01:
		return
	var size := Vector2(lerpf(0.60, 1.94, amount), lerpf(0.055, 0.54, amount)) * height
	var bounds := Rect2(foot - size * Vector2(0.50, 0.72), size)
	var lip := 0.73 if near_lip else 0.0
	var a := maxf(bounds.position.x, clip.x)
	var b := minf(bounds.end.x, clip.y)
	if b <= a:
		return
	var source := Rect2((a - bounds.position.x) / size.x, lip, (b - a) / size.x, 1.0 - lip)
	source = Rect2(source.position * soil.get_size(), source.size * soil.get_size())
	var dest := Rect2(a, bounds.position.y + size.y * lip, b - a, size.y * (1.0 - lip))
	canvas.draw_texture_rect_region(soil, dest, source, Color(0.88, 0.95, 0.86, smoothstep(0.01, 0.27, amount)))

func paint_clods(canvas: Node2D, foot: Vector2, height: float, clip: Vector2, time: float, seed: int, backward: bool) -> void:
	for i in range(12):
		var onset := float(i / 2) * 0.145
		var progress := (time - onset) / (0.42 + 0.04 * float(i % 3))
		if progress <= 0.0 or progress >= 1.0:
			continue
		var direction := -1.0 if backward or i % 2 == 0 else 1.0
		var reach := 0.56 + 0.17 * float((i + seed) % 4)
		var loft := 0.29 + 0.10 * float((i * 3 + seed) % 4)
		var position := foot + Vector2(direction * progress * reach, -sin(progress * PI) * loft) * height
		var size := (0.042 + 0.011 * float(i % 3)) * height
		if position.x - size < clip.x or position.x + size > clip.y:
			continue
		var opacity := smoothstep(0.0, 0.12, progress) * (1.0 - smoothstep(0.68, 1.0, progress))
		var rock := PackedVector2Array([position + Vector2(-1.1, -0.3) * size, position + Vector2(0.12, -1.0) * size,
			position + Vector2(1.04, -0.12) * size, position + Vector2(0.47, 0.75) * size])
		canvas.draw_colored_polygon(rock, Color(0.46, 0.43, 0.31, opacity * 0.97))
		canvas.draw_line(rock[0], rock[1], Color(0.69, 0.66, 0.49, opacity * 0.75), 0.65, true)
