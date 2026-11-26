extends RefCounted

const SpriteMesh = preload("res://scripts/chapel_sprite_mesh.gd")
const ART := "ossuario-depth/vida/"
const SHADOW_PASS := Vector2(0.047, 0.298)
const SHADOW_TRACK := Vector2(0.245, 0.747)
const SHADOW_BAYS := [Vector2(0.270, 0.385), Vector2(0.421, 0.546), Vector2(0.583, 0.714)]
const MUMMY_PASS := Vector2(0.603, 0.914)
const MUMMY_TRACK := Vector2(0.990, 0.202)
const MUMMY_PAUSE := Vector2(0.345, 0.500)
const MUMMY_FLOOR := 0.849
const BOOK_SITE := 0.468
const BOOK_REST := Vector2(0.631, 0.265)

static func shadow_frame(phase: float, clock: float) -> int:
	if phase > 0.40 and phase < 0.57:
		return 2
	return [0, 1, 0, 3][posmod(floori(clock * 4.8), 4)]

static func mummy_frame(phase: float, clock: float) -> int:
	if phase >= MUMMY_PAUSE.x and phase < MUMMY_PAUSE.y:
		return 3
	if phase >= 0.26 and phase < MUMMY_PAUSE.x:
		return 2
	return posmod(floori(clock * 7.6), 2)

static func book_wake(distance: float) -> float:
	return smoothstep(-1180.0, -410.0, distance) * (1.0 - smoothstep(590.0, 1710.0, distance))

static func book_frame(wake: float, clock: float) -> int:
	if wake < 0.09:
		return 0
	if wake < 0.56:
		return 1
	return [1, 2, 2, 3, 0][posmod(floori(clock * 5.1), 5)]

func paint_shadow(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, section: float, clock: float) -> void:
	var phase := inverse_lerp(SHADOW_PASS.x, SHADOW_PASS.y, section)
	if phase <= 0.0 or phase >= 1.0:
		return
	var sprite: Texture2D = painter.landscape(ART + "sombra")
	if sprite == null:
		return
	var edge := smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.89, 1.0, phase))
	var reach := sin(phase * PI)
	var foot := panorama.position + panorama.size * Vector2(lerpf(SHADOW_TRACK.x, SHADOW_TRACK.y, phase), 0.747)
	var size := Vector2(121.0 + 23.0 * reach, 184.0 + 22.0 * reach)
	var lean := sin(clock * 2.6) * 0.035
	var frame := shadow_frame(phase, clock)
	var pose := Transform2D(lean, foot)
	var silhouette := SpriteMesh.new()
	for bay: Vector2 in SHADOW_BAYS:
		var left := maxf(clip.x, panorama.position.x + bay.x * panorama.size.x)
		var right := minf(clip.y, panorama.position.x + bay.y * panorama.size.x)
		if left >= right or foot.x + size.x * 0.65 < left or foot.x - size.x * 0.65 > right:
			continue
		var bay_center := panorama.position.x + panorama.size.x * (bay.x + bay.y) * 0.5
		var light_center := Vector2(bay_center, foot.y - size.y * 0.47)
		var glow_size := Vector2(panorama.size.x * (bay.y - bay.x) * 1.24, size.y * 1.40)
		var glow := Rect2(light_center - glow_size * 0.5, glow_size)
		painter.draw_clipped(canvas, painter.mist_texture(), glow, Color(0.90, 0.58, 0.36, edge * 0.29), left, right)
		silhouette.add_sprite(Rect2(Vector2(-size.x * 0.5, -size.y + 3.0), size), pose,
			Rect2(frame * 0.25, 0.0, 0.25, 1.0), Vector2(left, right), foot.y)
	silhouette.draw(canvas, sprite, Color(0.89, 0.85, 1.0, edge * 0.94))

func paint_mummy(painter, canvas: Node2D, foot: Vector2, clip: Vector2, phase: float, clock: float) -> void:
	if foot.x < clip.x - 64.0 or foot.x > clip.y + 64.0:
		return
	var sprite: Texture2D = painter.landscape(ART + "mumia")
	if sprite == null:
		return
	var frame := mummy_frame(phase, clock)
	var paused := frame == 3
	var flutter := sin(clock * (3.7 if paused else 11.0))
	var size := Vector2(91.0, minf(61.0, 364.0 * sprite.get_height() / sprite.get_width()))
	var shade := Rect2(foot - Vector2(39.0, 4.0), Vector2(78.0, 15.0))
	painter.draw_clipped(canvas, painter.mist_texture(), shade, Color(0.060, 0.037, 0.067, 0.74), clip.x, clip.y)
	if foot.x >= clip.x + 42.0 and foot.x <= clip.y - 52.0:
		var cloth := PackedVector2Array([
			foot + Vector2(24.0, -9.0),
			foot + Vector2(36.0, -5.0 - 3.0 * flutter),
			foot + Vector2(46.0, -4.0 + 2.0 * flutter),
		])
		canvas.draw_polyline(cloth, Color("8d7e71"), 2.0, true)
	var pose := Transform2D(flutter * (0.027 if paused else 0.041), Vector2(-1.0, 1.0), 0.0, foot)
	paint_atlas(canvas, sprite, pose, size, frame, clip, foot.y + 4.0, Color(0.88, 0.78, 0.79))

func paint_book(painter, canvas: Node2D, rest: Vector2, clip: Vector2, width: float,
		travelled_from_site: float, clock: float) -> void:
	if rest.x < clip.x - 64.0 or rest.x > clip.y + 64.0:
		return
	var sprite: Texture2D = painter.landscape(ART + "grimorio")
	if sprite == null:
		return
	var wake := book_wake(travelled_from_site)
	var frame := book_frame(wake, clock)
	var size := Vector2(width, minf(63.0, 4.0 * width * sprite.get_height() / sprite.get_width()))
	var lean := wake * (sin(clock * 7.2) * 0.06 + (0.091 if frame == 2 else 0.0))
	var light_level := wake * (0.53 + 0.47 * sin(clock * 5.0) * sin(clock * 5.0))
	var light_at := rest - Vector2(0.0, 22.0)
	var halo := Rect2(light_at - Vector2(67.0, 43.0), Vector2(134.0, 86.0))
	painter.draw_clipped(canvas, painter.mist_texture(), halo, Color(0.77, 0.29, 0.54, light_level * 0.35), clip.x, clip.y)
	paint_atlas(canvas, sprite, Transform2D(lean, rest), size, frame, clip, rest.y + 4.0, Color(1.0, 0.93, 0.88))
	for index in range(4):
		var age := fposmod(clock * (0.61 + 0.05 * index) + index * 0.243, 1.0)
		var paper := light_at + Vector2((10.0 + 6.0 * index) * age - 5.0, -38.0 * age + 12.0 * age * age)
		if paper.x - 4.0 > clip.x and paper.x + 4.0 < clip.y:
			var tilt := Vector2(3.0, 0.65).rotated(clock * 3.4 + index)
			canvas.draw_line(paper - tilt, paper + tilt, Color(0.87, 0.73, 0.59, sin(PI * age) * light_level * 0.80), 1.9, true)

func paint_atlas(canvas: Node2D, sprite: Texture2D, pose: Transform2D, size: Vector2, frame: int, clip: Vector2,
		floor_y: float, tint: Color) -> void:
	var mesh := SpriteMesh.new()
	var bounds := Rect2(Vector2(-size.x * 0.5, -size.y + 2.8), size)
	mesh.add_sprite(bounds, pose, Rect2(float(frame) * 0.25, 0.0, 0.25, 1.0), clip, floor_y)
	mesh.draw(canvas, sprite, tint)
