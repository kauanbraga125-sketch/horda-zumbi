extends RefCounted

const GRID := Vector2i(24, 26)
# Cloth guides are the neck seam, tail centerline, neck centerline and falloff.
const SCARVES: Array[Vector4] = [
	Vector4(216, 174, 160, 57), Vector4(193, 177, 160, 58),
	Vector4(223, 193, 167, 60), Vector4(248, 218, 196, 57),
	Vector4(229, 209, 178, 61), Vector4(213, 176, 145, 59),
	Vector4(229, 179, 157, 53), Vector4(236, 243, 207, 62),
]
const BRIMS: Array[Vector2] = [
	Vector2(237, 124), Vector2(208, 142), Vector2(267, 156), Vector2(310, 180),
	Vector2(257, 145), Vector2(243, 136), Vector2(259, 173), Vector2(263, 197),
]

var _frames: Array[Dictionary] = []
var _indices := PackedInt32Array()
var _colors := PackedColorArray()
var _origins: Array[Vector2] = []
var _scarves: Array[Vector4] = SCARVES
var _brims: Array[Vector2] = BRIMS
var _pinned_cel := 3
var _wave := 0.0
var _wind := 1.0
var _lean := 0.0
var _compression := 0.0
var _hat := 0.0

func configure(regions: Array[Rect2], origins: Array[Vector2], atlas_size: Vector2, tint: Color,
		scarves: Array[Vector4] = SCARVES, brims: Array[Vector2] = BRIMS, pinned_cel := 3) -> void:
	_origins = origins
	_scarves = scarves
	_brims = brims
	_pinned_cel = pinned_cel
	_frames.clear()
	_indices.clear()
	var pitch := GRID.x + 1
	for row in GRID.y:
		for column in GRID.x:
			var index := row * pitch + column
			_indices.append_array([index, index + 1, index + pitch, index + 1, index + pitch + 1, index + pitch])
	_colors.resize(pitch * (GRID.y + 1))
	_colors.fill(tint)
	for cel in regions.size():
		var rect := regions[cel]
		var points := PackedVector2Array()
		var uv := PackedVector2Array()
		var weights := PackedVector4Array()
		for row in range(GRID.y + 1):
			for column in range(GRID.x + 1):
				var point := rect.size * Vector2(float(column) / GRID.x, float(row) / GRID.y)
				points.append(point)
				var sample := point.clamp(Vector2(0.5, 0.5), rect.size - Vector2(0.5, 0.5))
				uv.append((rect.position + sample) / atlas_size)
				weights.append(influences(point, cel))
		_frames.append({"points": points, "uv": uv, "weights": weights})

func reset() -> void:
	_wave = 0.0
	_wind = 1.0
	_lean = 0.0
	_compression = 0.0
	_hat = 0.0

func advance(delta: float, speed: float, rise: float, landing: float, tilt: float) -> void:
	_wind = lerpf(_wind, clampf(speed / 312.0, 0.35, 1.53), 1.0 - exp(-delta * 6.0))
	_wave += delta * (6.6 + 3.35 * _wind)
	var target_lean := clampf((speed - 306.0) * 0.030, -7.0, 13.0)
	target_lean += sin(_wave * 0.51) * 2.9 + tilt * 28.0
	_lean = lerpf(_lean, target_lean, 1.0 - exp(-delta * 9.0))
	var target_compression := 4.1 * sin(_wave * 0.48 + 0.5) + landing * 15.0
	target_compression -= clampf(rise, -155.0, 155.0) * 0.039
	_compression = lerpf(_compression, target_compression, 1.0 - exp(-delta * 12.0))
	var target_hat := 0.138 * sin(_wave * 0.63 - 0.84) - _lean * 0.009 - tilt * 0.54
	_hat = lerpf(_hat, target_hat, 1.0 - exp(-delta * 15.0))

func influences(point: Vector2, cel: int) -> Vector4:
	var guide := _scarves[cel]
	var scarf_run := clampf((guide.x - point.x) / (guide.x - 29.0), 0.0, 1.0)
	var scarf_y := lerpf(guide.z, guide.y, scarf_run)
	var cloth := 1.0 - smoothstep(guide.w * 0.56, guide.w, absf(point.y - scarf_y))
	var brim := _brims[cel]
	var crown := smoothstep(5.0, 100.0, brim.y - point.y)
	crown *= 1.0 - smoothstep(76.0, 143.0, absf(point.x - brim.x))
	var torso := smoothstep(82.0, 304.0, _origins[cel].y - point.y)
	# The shoveling cel is pinned on the ground at the spade, below the soft regions.
	if cel == _pinned_cel:
		torso *= 0.16
	return Vector4(torso, pow(scarf_run, 1.16) * cloth, scarf_run, crown)

func deform(point: Vector2, weight: Vector4, cel: int) -> Vector2:
	var bent := point + Vector2(_lean, _compression) * weight.x
	if weight.y > 0.001:
		var phase := _wave - 5.1 * weight.z
		var flutter := sin(phase) * (15.0 + 14.0 * _wind) + sin(phase * 1.69 + 0.7) * 6.2
		bent += Vector2(cos(phase) * 5.4 - _wind * 3.1, flutter - _wind * 4.0) * weight.y
	if weight.w > 0.001:
		var crown := point - _brims[cel]
		bent += Vector2(-crown.y, crown.x) * (_hat * weight.w)
	return bent

func attachment(point: Vector2, cel: int) -> Vector2:
	return deform(point, influences(point, cel), cel)

func paint(canvas: Node2D, atlas: Texture2D, cel: int, basis: Transform2D) -> void:
	var frame := _frames[cel]
	var points: PackedVector2Array = frame.points
	var weights: PackedVector4Array = frame.weights
	var vertices := PackedVector2Array()
	vertices.resize(points.size())
	for index in points.size():
		vertices[index] = basis * (deform(points[index], weights[index], cel) - _origins[cel])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _indices, vertices, _colors,
		frame.uv, PackedInt32Array(), PackedFloat32Array(), atlas.get_rid())
