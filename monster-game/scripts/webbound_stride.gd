extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

const ATLAS := "res://assets/art/webbound/corrida-gemini.webp"
const CELL_SIZE := Vector2i(288, 352)
const COLUMNS := 7
const FRAME_COUNT := 28
const ORIGIN := Vector2(186, 330)
const SCALE := 0.40
const CYCLE_LENGTH := 160.0
# Contact centroids measured in each cel. The airborne cels keep their
# original height above the common floor line in the video.
const CONTACTS := [
	-1.0, 186.3, 186.0, 171.0, 153.5, 138.5, 123.8, 112.5, 102.8, 88.5, 72.5,
	-1.0, -1.0, -1.0, -1.0, 190.5, 186.0, 177.5, 160.0, 142.0, 126.0, 119.0,
	103.0, 87.0, 72.0, -1.0, -1.0, -1.0,
]

var atlas: ImageTexture

func _init() -> void:
	var pixels := Image.new()
	if pixels.load_webp_from_buffer(FileAccess.get_file_as_bytes(ATLAS)) == OK:
		atlas = ImageTexture.create_from_image(pixels)

func ready() -> bool:
	return atlas != null

static func frame_index(distance: float) -> int:
	var phase := fposmod(distance, CYCLE_LENGTH) / CYCLE_LENGTH
	return mini(floori(phase * FRAME_COUNT), FRAME_COUNT - 1)

static func frame_rect(index: int) -> Rect2i:
	var column := index % COLUMNS
	var row := floori(float(index) / COLUMNS)
	return Rect2i(Vector2i(column, row) * CELL_SIZE, CELL_SIZE)

func paint(c: Node2D, run, member: Dictionary, foot: Vector2, tint: Color) -> void:
	var distance := float(run.world_px) + foot.x + float(int(member.id) % 7) * 19.5
	var index := frame_index(distance)
	var pos := foot + Vector2(17.0, 0.0)
	var contact: float = CONTACTS[index]
	if contact >= 0.0 and int(member.roof_id) < 0:
		var x := pos.x + (contact - ORIGIN.x) * SCALE
		if run.has_floor(x):
			pos.y += clampf(float(run.ground_y(x)) - float(member.get("surface_y", foot.y)), -16.0, 16.0)
	var destination := Rect2(pos - ORIGIN * SCALE, Vector2(CELL_SIZE) * SCALE)
	ForegroundOutline.region(c, atlas, destination, Rect2(frame_rect(index)), tint)

func portrait(canvas: Node2D, at: Vector2) -> void:
	if not ready(): return
	var region := Rect2(Vector2(frame_rect(9).position) + Vector2(118, 26), Vector2(135, 126))
	canvas.draw_texture_rect_region(atlas, Rect2(at - Vector2(25, 24), Vector2(50, 48)), region)
