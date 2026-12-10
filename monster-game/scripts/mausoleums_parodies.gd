extends RefCounted

const Cameos = preload("res://scripts/mausoleums_cameos.gd")
const ART := "colina-depth/"
const TELEVISION_AT := 0.363
const FLOWER_AT := 0.769
const CLOWN_AT := 0.968
const TELEVISION_DEPTH := 0.902
const FLOWER_DEPTH := 0.863
const TELEVISION_ACT := Vector2(-2410.0, -275.0)
const FLOWER_ACT := Vector2(-2795.0, -475.0)
const CLOWN_ACT := Vector2(-2150.0, -305.0)
const TELEVISION_CUES := [0.13, 0.25, 0.43, 0.75, 0.86, 0.94]
const FLOWER_CUES := [0.16, 0.33, 0.63, 0.76, 0.88, 0.95]
const CLOWN_CUES := [0.16, 0.33, 0.59, 0.77, 0.92]
const CELS := [0, 1, 2, 3, 2, 1, 0]
const CLOWN_CELS := [0, 1, 2, 3, 1, 0]
const BULBS := [
	Vector3(0.342, 0.810, 0.0), Vector3(0.462, 0.808, 0.31),
	Vector3(0.634, 0.781, 0.56), Vector3(0.736, 0.766, 0.82),
]
const LIGHTS := [Color("e65a52"), Color("ffcf70"), Color("9ad391"), Color("7ab7f2")]

static func cue_frame(phase: float, cues: Array, frames: Array = CELS) -> int:
	for index in range(cues.size()):
		if phase < float(cues[index]):
			return frames[index]
	return frames[-1]

func paint_television(painter, canvas: Node2D, foot: Vector2, clip: Vector2, distance: float, clock: float) -> void:
	var texture: Texture2D = fixture(painter, "televisor", foot, clip)
	if texture == null:
		return
	var phase := inverse_lerp(TELEVISION_ACT.x, TELEVISION_ACT.y, distance)
	var frame := cue_frame(phase, TELEVISION_CUES)
	var bounds := fixture_bounds(texture, foot, 104.0)
	var screen := bounds.position + bounds.size * Vector2(0.545, 0.555)
	var signal_strength := 0.42 + 0.21 * sin(clock * 14.0) + 0.14 * sin(clock * 31.0)
	var halo := Rect2(screen - Vector2(57.0, 42.0), Vector2(114.0, 84.0))
	painter.draw_clipped(canvas, painter.mist_texture(), halo, Color(0.24, 0.76, 0.65, signal_strength * 0.44), clip.x, clip.y)
	draw_fixture(painter, canvas, texture, bounds, foot, clip, frame, Color("c2d1d9"))
	if frame <= 1 and screen.x - 20.0 > clip.x and screen.x + 20.0 < clip.y:
		for index in range(3):
			var y := screen.y - 11.0 + fposmod(clock * 22.0 + 6.9 * index, 21.0)
			var x := screen.x - 18.0 + 4.0 * sin(clock * 25.0 + index)
			var intensity := 0.19 + 0.19 * sin(clock * 21.0 - index)
			canvas.draw_line(Vector2(x, y), Vector2(x + 26.0 + 6.0 * sin(index), y), Color(0.53, 0.96, 0.78, intensity), 1.0, true)
	if frame == 3:
		var aerial := bounds.position + bounds.size * Vector2(0.683, 0.11)
		for index in range(3):
			var age := fposmod(clock * 2.7 + index * 0.39, 1.0)
			var glint := aerial + Vector2((index - 1) * 10.0 * age, -7.0 - 13.0 * age)
			if glint.x - 2.0 > clip.x and glint.x + 2.0 < clip.y:
				canvas.draw_circle(glint, 1.25, Color(0.70, 0.99, 0.87, sin(PI * age) * 0.85), true, -1.0, true)

func paint_flower(painter, canvas: Node2D, foot: Vector2, clip: Vector2, distance: float, clock: float) -> void:
	var texture: Texture2D = fixture(painter, "flor-da-cripta", foot, clip)
	if texture == null:
		return
	var phase := inverse_lerp(FLOWER_ACT.x, FLOWER_ACT.y, distance)
	var frame := cue_frame(phase, FLOWER_CUES)
	var bounds := fixture_bounds(texture, foot, 112.0)
	var base: Texture2D = painter.landscape(ART + "pouso")
	if base != null:
		var landing := Rect2(foot - Vector2(42.0, 7.0), Vector2(84.0, 14.0))
		painter.draw_clipped(canvas, base, landing, Color("778e9b"), clip.x, clip.y)
	draw_fixture(painter, canvas, texture, bounds, foot, clip, frame, Color("adc0d3"))
	for index in range(BULBS.size()):
		var bulb: Vector3 = BULBS[index]
		var point := bounds.position + bounds.size * Vector2(bulb.x, bulb.y)
		var light: Color = LIGHTS[index]
		var blink := smoothstep(0.25, 0.64, sin(clock * 6.8 + bulb.z * TAU))
		var glow := blink * (0.50 if frame < 2 else 0.96)
		var halo := Rect2(point - Vector2(11.0, 10.0), Vector2(22.0, 20.0))
		painter.draw_clipped(canvas, painter.mist_texture(), halo, Color(light, glow * 0.76), clip.x, clip.y)
		if point.x - 2.0 > clip.x and point.x + 2.0 < clip.y:
			canvas.draw_circle(point, 1.5, Color(light.lightened(0.22), glow), true, -1.0, true)
	if frame == 3:
		var mouth := bounds.position + bounds.size * Vector2(0.42, 0.31)
		var age := smoothstep(0.63, 0.76, phase)
		for index in range(6):
			var fleck := mouth + Vector2(-18.0 - 48.0 * age, (index - 2) * (1.7 + 3.8 * age)) + Vector2(sin(float(index)) * 16.0 * age, -13.0 * sin(PI * age))
			if fleck.x - 2.0 > clip.x and fleck.x + 2.0 < clip.y:
				canvas.draw_circle(fleck, 1.1 + 0.4 * sin(index), Color(0.99, 0.83, 0.52, sin(PI * age) * 0.78), true, -1.0, true)

func paint_clown(painter, canvas: Node2D, foot: Vector2, clip: Vector2, distance: float, clock: float) -> void:
	var phase := inverse_lerp(CLOWN_ACT.x, CLOWN_ACT.y, distance)
	var texture: Texture2D = fixture(painter, "bueiro", foot, clip)
	if texture == null:
		return
	var frame := cue_frame(phase, CLOWN_CUES, CLOWN_CELS)
	var bounds := fixture_bounds(texture, foot, 113.0)
	draw_fixture(painter, canvas, texture, bounds, foot, clip, frame, Color("b8c5d8"))
	var lift := smoothstep(0.59, 1.42, phase)
	var grab := smoothstep(0.25, 0.36, phase) * (1.0 - smoothstep(0.56, 0.65, phase))
	var pull := smoothstep(0.51, 0.58, phase) * (1.0 - smoothstep(0.58, 0.75, phase))
	var drift := Vector2(-173.0, -420.0) * lift
	var breeze := Vector2(8.0 * sin(clock * 2.3), 4.2 * sin(clock * 2.9 + 0.7))
	var knot := foot + Vector2(-bounds.size.x * 0.25 - 4.0, -121.0 + 14.0 * pull) + drift + breeze
	var hand := foot + Vector2(-bounds.size.x * lerpf(0.02, 0.29, grab), lerpf(-23.0, -93.0, grab))
	var loose := smoothstep(0.57, 0.75, phase)
	var string_end := hand.lerp(knot + Vector2(13.0, 37.0), loose)
	if phase > -0.23 and knot.x - 18.0 > clip.x and knot.x + 18.0 < clip.y:
		paint_balloon(canvas, knot, string_end, clock)

func paint_balloon(canvas: Node2D, knot: Vector2, string_end: Vector2, clock: float) -> void:
	var bend := Vector2(9.0 + 3.0 * sin(clock * 4.1), 3.0)
	var string := PackedVector2Array([knot, knot.lerp(string_end, 0.38) + bend, string_end])
	canvas.draw_polyline(string, Color("c4adaa"), 1.0, true)
	canvas.draw_set_transform(knot, 0.09 * sin(clock * 2.3), Vector2(1.0, 1.22))
	canvas.draw_circle(Vector2(0.0, -12.5), 12.7, Color("741937"), true, -1.0, true)
	canvas.draw_circle(Vector2(-1.2, -14.4), 11.1, Color("bd3046"), true, -1.0, true)
	canvas.draw_circle(Vector2(-4.0, -17.5), 6.0, Color("d64451"), true, -1.0, true)
	canvas.draw_circle(Vector2(-5.1, -19.6), 2.7, Color("ec8991"), true, -1.0, true)
	canvas.draw_circle(Vector2(0.1, 0.0), 2.4, Color("9a3746"), true, -1.0, true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func fixture(painter, name: String, foot: Vector2, clip: Vector2) -> Texture2D:
	if foot.x + 85.0 < clip.x or foot.x - 85.0 > clip.y:
		return null
	return painter.landscape(ART + name)

func fixture_bounds(texture: Texture2D, foot: Vector2, height: float) -> Rect2:
	var size := Vector2(texture.get_width() * 0.25 / texture.get_height(), 1.0) * height
	return Rect2(foot - Vector2(size.x * 0.5, size.y - 1.0), size)

func draw_fixture(painter, canvas: Node2D, texture: Texture2D, bounds: Rect2, foot: Vector2, clip: Vector2,
		frame: int, tint: Color) -> void:
	var size := Vector2(bounds.size.x * 1.11, 16.0)
	var shadow := Rect2(foot - Vector2(size.x * 0.5, 5.0), size)
	painter.draw_clipped(canvas, painter.mist_texture(), shadow, Color(0.034, 0.052, 0.074, 0.83), clip.x, clip.y)
	Cameos.draw_sprite(canvas, texture, Transform2D.IDENTITY, bounds, 4, frame, clip, foot.y + 2.0, tint)
