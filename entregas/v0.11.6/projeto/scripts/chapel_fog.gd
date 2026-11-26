extends RefCounted

const FOG_SIZE := Vector2i(288, 104)
var cloud: ImageTexture
var veil: GradientTexture2D

func mist() -> ImageTexture:
	if cloud == null:
		var noise := FastNoiseLite.new()
		noise.seed = 41621
		noise.frequency = 0.014
		noise.fractal_octaves = 4
		var haze := Image.create_empty(FOG_SIZE.x, FOG_SIZE.y, false, Image.FORMAT_RGBA8)
		for x in range(FOG_SIZE.x):
			var angle := TAU * float(x) / float(FOG_SIZE.x - 1)
			var ring := Vector2(cos(angle), sin(angle)) * 141.0
			for y in range(FOG_SIZE.y):
				var v := float(y) / float(FOG_SIZE.y - 1)
				var edge := smoothstep(0.01, 0.34, v) * (1.0 - smoothstep(0.56, 1.0, v))
				var turbulence := noise.get_noise_3d(ring.x, ring.y, v * 137.0)
				var wisps := noise.get_noise_3d(ring.x * 1.8 + 116.0, ring.y * 1.8, v * 230.0)
				var density := smoothstep(-0.38, 0.46, turbulence + wisps * 0.35)
				haze.set_pixel(x, y, Color(1.0, 1.0, 1.0, edge * density))
		cloud = ImageTexture.create_from_image(haze)
	return cloud

func green_veil() -> GradientTexture2D:
	if veil == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.35, 0.73, 1.0])
		gradient.colors = PackedColorArray([Color(0.08, 0.19, 0.14, 0.29), Color(0.10, 0.25, 0.18, 0.41),
			Color(0.085, 0.22, 0.14, 0.59), Color(0.063, 0.18, 0.105, 0.57)])
		veil = GradientTexture2D.new()
		veil.width = 4
		veil.height = 256
		veil.gradient = gradient
		veil.fill_to = Vector2(0.0, 1.0)
	return veil

func paint_background(painter, canvas: Node2D, view: Rect2, clip: Vector2, floor_y: float, distance: float, time: float) -> void:
	canvas.draw_texture_rect(green_veil(), Rect2(clip.x, view.position.y, clip.y - clip.x, floor_y + 48.0 - view.position.y), false)
	paint_cloud(painter, canvas, clip, floor_y - 365.0 + sin(time * 0.49) * 15.0,
		Vector2(1420, 385), distance * 0.075 + time * 14.0, Color(0.29, 0.50, 0.35, 0.50))
	paint_cloud(painter, canvas, clip, floor_y - 258.0 + sin(time * 0.42 + 2.4) * 17.0,
		Vector2(975, 286), distance * 0.14 + time * 24.0 + 325.0, Color(0.27, 0.52, 0.32, 0.60))

func paint_low(painter, canvas: Node2D, clip: Vector2, floor_y: float, distance: float, time: float) -> void:
	paint_cloud(painter, canvas, clip, floor_y - 136.0 + 8.0 * sin(time * 0.69),
		Vector2(775, 181), distance * 0.31 + time * 34.0 - 570.0, Color(0.30, 0.55, 0.35, 0.41))

func paint_cloud(painter, canvas: Node2D, clip: Vector2, y: float, size: Vector2, drift: float, color: Color) -> void:
	var start := floorf((clip.x + drift) / size.x) * size.x - drift
	var texture := mist()
	for i in range(ceili((clip.y - start) / size.x)):
		painter.draw_clipped(canvas, texture, Rect2(Vector2(start + i * size.x, y), size), color, clip.x, clip.y)
