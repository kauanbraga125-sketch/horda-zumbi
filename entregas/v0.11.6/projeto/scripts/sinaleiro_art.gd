extends RefCounted

const FLIGHT := "res://assets/art/sinaleiro/flight.webp"
const FACES := "res://assets/art/sinaleiro/expressions.webp"
const POSES := "res://assets/art/sinaleiro/flight.json"
const WORLD_SCALE := .66
const RED := 0
const YELLOW := 1
const GREEN := 2
const COLORS := [Color("ff4544"), Color("ffbb2f"), Color("80f57b")]

static var art: Texture2D
static var faces: Texture2D
static var halo: GradientTexture2D
static var poses: Dictionary
static var patch: Rect2
static var tile: Vector2
static var pivot: Vector2
static var base_regions: Array[Rect2] = []


static func load_sprite(path: String) -> Texture2D:
	var image := Image.new()
	var error := image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
	assert(error == OK, path)
	return ImageTexture.create_from_image(image)


static func warm() -> void:
	if art != null: return
	art = load_sprite(FLIGHT)
	faces = load_sprite(FACES)
	poses = JSON.parse_string(FileAccess.get_file_as_string(POSES))
	tile = Vector2(poses.tile[0], poses.tile[1])
	pivot = Vector2(poses.pivot[0], poses.pivot[1])
	var region: Array = poses.patch
	patch = Rect2(region[0], region[1], region[2], region[3])
	base_regions.assign([
		Rect2(0.0, 0.0, tile.x, patch.position.y),
		Rect2(0.0, patch.end.y, tile.x, tile.y - patch.end.y),
		Rect2(0.0, patch.position.y, patch.position.x, patch.size.y),
		Rect2(patch.end.x, patch.position.y, tile.x - patch.end.x, patch.size.y),
	])
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, .24, .53, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,.81), Color(1,1,1,.31), Color(1,1,1,0)])
	halo = GradientTexture2D.new()
	halo.gradient = gradient
	halo.width = 64
	halo.height = 64
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(.5, .5)
	halo.fill_to = Vector2(1.0, .5)


static func portrait(canvas: Node2D, centre: Vector2, size: Vector2, clock: float, tint: Color = Color.WHITE) -> void:
	warm()
	var scale := minf(size.x / tile.x, size.y / tile.y)
	var point := centre + (pivot - tile * .5) * scale
	paint(canvas, point, clock, 0, YELLOW, .45, scale, 0.0, tint)


static func paint(canvas: Node2D, point: Vector2, clock: float, emotion: int, lamp: int,
		intensity: float, scale: float, angle: float = 0.0, tint: Color = Color.WHITE) -> void:
	warm()
	var columns := int(poses.columns)
	var frame := posmod(floori(clock * float(poses.fps) + .00001), int(poses.frames))
	var row := floori(float(frame) / columns)
	var column := frame % columns
	var offset := Vector2(column, row) * tile
	canvas.draw_set_transform(point, angle, Vector2.ONE * scale)
	if emotion == 0:
		canvas.draw_texture_rect_region(art, Rect2(-pivot, tile), Rect2(offset, tile), tint)
	else:
		for region in base_regions:
			if region.has_area():
				canvas.draw_texture_rect_region(art, Rect2(region.position - pivot, region.size),
					Rect2(offset + region.position, region.size), tint)
		var expression := Vector2(column, row + (emotion - 1) * int(poses.rows)) * patch.size
		canvas.draw_texture_rect_region(faces, Rect2(patch.position - pivot, patch.size),
			Rect2(expression, patch.size), tint)
	var lens: Array = poses.lamps[frame][lamp]
	light(canvas, Vector2(lens[0], lens[1]) - pivot, COLORS[lamp], intensity * tint.a)
	if emotion != 0:
		var eye: Array = poses.eyes[frame]
		sweat(canvas, Vector2(eye[0],eye[1]) - pivot, emotion, clock, tint.a)
	canvas.draw_set_transform(Vector2.ZERO)


static func light(canvas: Node2D, centre: Vector2, colour: Color, strength: float) -> void:
	var reach := 28.0 + 19.0 * strength
	canvas.draw_texture_rect(halo, Rect2(centre - Vector2.ONE * reach, Vector2.ONE * reach * 2.0),
		false, Color(colour, strength * .53))
	canvas.draw_texture_rect(halo, Rect2(centre - Vector2.ONE * 11.0, Vector2.ONE * 22.0),
		false, Color(colour.lightened(.21), strength))
	canvas.draw_circle(centre, 3.1 + 2.8 * strength,
		Color(colour.lightened(.69), strength * .76), true, -1, true)


static func sweat(canvas: Node2D, eye: Vector2, emotion: int, clock: float, opacity: float) -> void:
	var progress := fposmod(clock * 3.05, 1.0)
	var origin := eye + Vector2(-26.0 - 17.0 * progress, -13.0 + 12.0 * progress)
	var size := (8.2 if emotion == 2 else 5.4) * (1.0 - .36 * progress)
	var points := PackedVector2Array([origin + Vector2(size * .42, -size), origin + Vector2(-.46, .25) * size,
		origin + Vector2(-.41, .83) * size, origin + Vector2(.29, 1.0) * size,
		origin + Vector2(.68, .39) * size])
	var alpha := (1.0 - smoothstep(.49, .97, progress)) * opacity
	canvas.draw_colored_polygon(points, Color(.69, .94, 1.0, alpha))
