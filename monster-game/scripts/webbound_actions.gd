extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

enum Cel {
	BRACE, WRIST_FLICK, WEB_SHOT, GRIP, PULL, HARD_PULL, RELEASE, LAND, READY,
	REACH_UP, HANG, TUCK, ROLL, OPEN, DEEP_LAND,
}

const ATLAS := "res://assets/art/webbound/poses.webp"
const CELL := Vector2i(448, 448)
const COLUMNS := 5
const ORIGIN := Vector2(224, 401)
const SCALE := 0.40
const HANDS := [
	Vector2(325, 266), Vector2(365, 223), Vector2(410, 200),
	Vector2(327, 253), Vector2(294, 247), Vector2(269, 242),
	Vector2(358, 220), Vector2(349, 309), Vector2(320, 262),
	Vector2(405, 97), Vector2(335, 62), Vector2(332, 75),
	Vector2(282, 331), Vector2(358, 223), Vector2(365, 383),
]

var atlas: ImageTexture

func _init() -> void:
	var pixels := Image.new()
	if pixels.load_webp_from_buffer(FileAccess.get_file_as_bytes(ATLAS)) == OK:
		atlas = ImageTexture.create_from_image(pixels)

static func frame_rect(index: int) -> Rect2i:
	var row := floori(float(index) / COLUMNS)
	return Rect2i(Vector2i(index % COLUMNS, row) * CELL, CELL)

static func hand(foot: Vector2, index: int, angle := 0.0) -> Vector2:
	return foot + ((HANDS[index] - ORIGIN) * SCALE).rotated(angle)

static func shoot_frame(age: float) -> int:
	if age < 0.038: return Cel.BRACE
	if age < 0.080: return Cel.WRIST_FLICK
	return Cel.WEB_SHOT

static func pull_frame(progress: float, lead: bool) -> int:
	if progress < 0.13: return Cel.WRIST_FLICK if lead else Cel.BRACE
	if lead and progress < 0.31: return Cel.WEB_SHOT
	if progress < 0.47: return Cel.GRIP
	if progress < 0.72: return Cel.PULL
	return Cel.HARD_PULL

static func rescue_frame(progress: float) -> int:
	if progress < 0.18: return Cel.REACH_UP
	if progress < 0.41: return Cel.HANG
	if progress < 0.61: return Cel.TUCK
	if progress < 0.88: return Cel.ROLL
	return Cel.OPEN

static func rescue_angle(progress: float) -> float:
	if progress < 0.61:
		return sin(progress * TAU) * -0.115
	return smoothstep(0.61, 0.88, progress) * TAU

static func rescue_foot(foot: Vector2, angle: float, progress: float) -> Vector2:
	if progress < 0.61: return foot
	var centre := Vector2(0, 49)
	return foot - centre + centre.rotated(angle)

func paint(canvas: Node2D, foot: Vector2, index: int, alpha: float, angle := 0.0) -> void:
	var destination := Rect2(-ORIGIN * SCALE, Vector2(CELL) * SCALE)
	canvas.draw_set_transform(foot, angle)
	ForegroundOutline.region(canvas, atlas, destination, Rect2(frame_rect(index)), Color(Color.WHITE, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
