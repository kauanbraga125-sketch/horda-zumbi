extends RefCounted

var vertices := PackedVector2Array()
var samples := PackedVector2Array()
var triangles := PackedInt32Array()

func add_quad(points: PackedVector2Array, uvs: PackedVector2Array, clearance: PackedFloat32Array) -> void:
	var first := vertices.size()
	# Each piece is convex and crosses at most one edge of the scenery mask.
	for i in range(4):
		var previous := (i + 3) % 4
		var before := clearance[previous]
		var after := clearance[i]
		if (before < 0.0 and after > 0.0) or (before > 0.0 and after < 0.0):
			var split := before / (before - after)
			vertices.append(points[previous].lerp(points[i], split))
			samples.append(uvs[previous].lerp(uvs[i], split))
		if after >= 0.0:
			vertices.append(points[i])
			samples.append(uvs[i])
	if vertices.size() - first < 3:
		vertices.resize(first)
		samples.resize(first)
		return
	add_triangle_fan(first)

func add_sprite(bounds: Rect2, pose: Transform2D, uv: Rect2, limits: Vector2, floor_y: float) -> void:
	var points := PackedVector2Array([pose * bounds.position, pose * Vector2(bounds.end.x, bounds.position.y),
		pose * bounds.end, pose * Vector2(bounds.position.x, bounds.end.y)])
	var texture_points := PackedVector2Array([uv.position, Vector2(uv.end.x, uv.position.y),
		uv.end, Vector2(uv.position.x, uv.end.y)])
	var polygon := PackedVector4Array()
	for i in range(4):
		polygon.append(Vector4(points[i].x, points[i].y, texture_points[i].x, texture_points[i].y))
	for edge: Vector3 in [Vector3(1.0, 0.0, -limits.x), Vector3(-1.0, 0.0, limits.y), Vector3(0.0, -1.0, floor_y)]:
		polygon = clip_sprite_edge(polygon, edge)
		if polygon.size() < 3:
			return
	var first := vertices.size()
	for point: Vector4 in polygon:
		vertices.append(Vector2(point.x, point.y))
		samples.append(Vector2(point.z, point.w))
	add_triangle_fan(first)

static func clip_sprite_edge(polygon: PackedVector4Array, edge: Vector3) -> PackedVector4Array:
	var result := PackedVector4Array()
	var previous := polygon[-1]
	var before := edge.dot(Vector3(previous.x, previous.y, 1.0))
	for point: Vector4 in polygon:
		var after := edge.dot(Vector3(point.x, point.y, 1.0))
		if (before < 0.0 and after > 0.0) or (before > 0.0 and after < 0.0):
			result.append(previous.lerp(point, before / (before - after)))
		if after >= 0.0:
			result.append(point)
		previous = point
		before = after
	return result

func add_triangle_fan(first: int) -> void:
	for i in range(first + 1, vertices.size() - 1):
		triangles.append(first)
		triangles.append(i)
		triangles.append(i + 1)

func draw(canvas: Node2D, texture: Texture2D, color: Color) -> void:
	if triangles.is_empty():
		return
	var colors := PackedColorArray()
	colors.resize(vertices.size())
	colors.fill(color)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, vertices, colors,
		samples, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
