extends RefCounted

const ENABLED := &"foreground_outline"
const INK := Color("09060b")
const PADDING := 0.09

static var quads: Dictionary = {}

static func enabled(canvas: Node2D) -> bool:
	return canvas.has_meta(ENABLED)

static func sprite(canvas: Node2D, texture: Texture2D, rect: Rect2, tint := Color.WHITE) -> void:
	if not enabled(canvas):
		canvas.draw_texture_rect(texture, rect, false, tint)
		return
	if texture is AtlasTexture:
		if texture.margin != Rect2():
			canvas.draw_texture_rect(texture, rect, false, tint)
			return
		region(canvas, texture.atlas, rect, texture.region, tint)
	else:
		draw_quad(canvas, texture, rect, Rect2(Vector2.ZERO, Vector2.ONE), tint)

static func region(canvas: Node2D, sheet: Texture2D, rect: Rect2, source: Rect2, tint := Color.WHITE) -> void:
	if not enabled(canvas):
		canvas.draw_texture_rect_region(sheet, rect, source, tint)
		return
	var size := sheet.get_size()
	draw_quad(canvas, sheet, rect, Rect2(source.position / size, source.size / size), tint)

static func draw_quad(canvas: Node2D, texture: Texture2D, rect: Rect2, bounds: Rect2, tint: Color) -> void:
	if tint.a <= 0.0 or not rect.has_area() or not bounds.has_area():
		return
	if not quads.has(bounds):
		quads[bounds] = make_quad(bounds)
	var transform := Transform2D(Vector2(rect.size.x, 0.0), Vector2(0.0, rect.size.y), rect.position)
	canvas.draw_mesh(quads[bounds], texture, transform, tint)

static func make_quad(bounds: Rect2) -> ArrayMesh:
	# Give each frame room for the outline, and pass its UV limits to the
	# shader so padding never samples a neighbouring frame from the atlas.
	var vertices := PackedVector2Array([
		Vector2(-PADDING, -PADDING), Vector2(1.0 + PADDING, -PADDING),
		Vector2(1.0 + PADDING, 1.0 + PADDING), Vector2(-PADDING, 1.0 + PADDING),
	])
	var uvs := PackedVector2Array()
	var frame_limits := PackedFloat32Array()
	for point in vertices:
		uvs.append(bounds.position + point * bounds.size)
		frame_limits.append_array([bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_CUSTOM0] = frame_limits
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	var format := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)
	return mesh
