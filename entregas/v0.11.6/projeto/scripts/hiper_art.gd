extends RefCounted

const FLIGHT_TILE := Vector2(324, 222)
const TRANCO := [Vector2(170, 112), .46, Vector2(336, 324), Vector2(170, 154), .46]
const TWINS := [Vector2(168.6, 165), .52, Vector2(330, 324), Vector2(169.8, 216), .468]
static var atlas_cache: Dictionary = {}


static func atlas(id: String, powered: bool = false) -> Texture2D:
	var path := "res://assets/art/%s/%s.webp" % [id, "power" if powered else "flight"]
	if not atlas_cache.has(path):
		var image := Image.new()
		var error := image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))
		assert(error == OK, path)
		atlas_cache[path] = ImageTexture.create_from_image(image)
	return atlas_cache[path]


static func warm(id: String) -> void:
	atlas(id)
	atlas(id, true)


static func paint(c: Node2D, id: String, point: Vector2, angle: float, frame: int, powered: bool = false, tint: Color = Color.WHITE) -> void:
	var spec := TRANCO if id == "tranco" else TWINS
	var tile := Vector2(spec[2]) if powered else FLIGHT_TILE
	var pivot := Vector2(spec[3] if powered else spec[0])
	var scale := float(spec[4] if powered else spec[1])
	c.draw_set_transform(point, angle, Vector2.ONE * scale)
	var origin := Vector2(frame % 3, floori(frame / 3.0)) * tile
	c.draw_texture_rect_region(atlas(id, powered), Rect2(-pivot, tile), Rect2(origin, tile), tint)
	c.draw_set_transform(Vector2.ZERO)


static func portrait(c: Node2D, id: String, rect: Rect2, time: float, tint: Color = Color.WHITE) -> void:
	var order := [0, 1, 2, 3, 5] if id == "blefe_farsa" else [0, 4, 1, 2, 3, 5]
	var frame := int(order[posmod(floori(time * 16.0), order.size())])
	var size := FLIGHT_TILE * minf(rect.size.x / FLIGHT_TILE.x, rect.size.y / FLIGHT_TILE.y)
	var origin := Vector2(frame % 3, floori(frame / 3.0)) * FLIGHT_TILE
	c.draw_texture_rect_region(atlas(id), Rect2(rect.get_center() - size * .5, size), Rect2(origin, FLIGHT_TILE), tint)
