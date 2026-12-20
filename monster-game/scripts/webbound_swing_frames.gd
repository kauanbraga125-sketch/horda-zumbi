extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

const Swing := preload("res://scripts/webbound_swing.gd")
const ATLAS := "res://assets/art/webbound/web-swing.webp"
const CELL := Vector2i(448, 360)
const COLUMNS := 6
const ORIGIN := Vector2(226, 316)
const SCALE := 0.40

# Each position was measured on its complete sprite after removing the original line.
const HANDS := [
	Vector2(305, 77), Vector2(305, 79), Vector2(306, 82), Vector2(315, 187), Vector2(361, 138),
	Vector2(359, 99), Vector2(376, 84), Vector2(382, 86), Vector2(387, 77), Vector2(390, 83),
	Vector2(392, 87), Vector2(390, 90), Vector2(387, 94), Vector2(384, 98), Vector2(382, 100),
	Vector2(381, 100), Vector2(385, 101), Vector2(392, 103), Vector2(400, 105), Vector2(404, 106),
	Vector2(405, 106), Vector2(406, 107), Vector2(406, 107), Vector2(381, 94), Vector2(355, 82),
	Vector2(343, 80), Vector2(349, 100), Vector2(356, 133), Vector2(353, 167), Vector2(336, 185),
]

var atlas: ImageTexture

func _init() -> void:
	var image := Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(ATLAS)) == OK:
		atlas = ImageTexture.create_from_image(image)

static func frame(swing: Dictionary) -> int:
	var age := float(swing.age)
	if float(swing.released_at) >= 0.0:
		var p := clampf((age - float(swing.released_at)) / Swing.EXIT_TIME, 0.0, 1.0)
		return 23 + mini(6, floori(p * 7.0))
	if Swing.latched(swing):
		return 7 + mini(15, floori(Swing.progress(swing) * 16.0))
	return mini(6, floori(age / float(swing.cast_time) * 7.0))

static func hand(foot: Vector2, index: int) -> Vector2:
	return foot + (HANDS[index] - ORIGIN) * SCALE

func paint(canvas: Node2D, foot: Vector2, index: int, alpha: float, angle := 0.0) -> void:
	var cell := Vector2i(index % COLUMNS, floori(float(index) / COLUMNS))
	var source := Rect2(Vector2(cell * CELL), Vector2(CELL))
	var destination := Rect2(-ORIGIN * SCALE, Vector2(CELL) * SCALE)
	canvas.draw_set_transform(foot, angle)
	ForegroundOutline.region(canvas, atlas, destination, source, Color(Color.WHITE, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
