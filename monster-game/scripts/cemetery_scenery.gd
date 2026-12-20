extends RefCounted

const Course = preload("res://scripts/cemetery_course.gd")
const ChapelMotion = preload("res://scripts/chapel_motion.gd")
const ChapelFog = preload("res://scripts/chapel_fog.gd")
const CryptsScenery = preload("res://scripts/crypts_scenery.gd")
const OssuaryScenery = preload("res://scripts/ossuary_scenery.gd")
const HillScenery = preload("res://scripts/mausoleums_scenery.gd")
const ART := "res://assets/art/cemiterio/"
const LANDSCAPE_SPEED := 0.16
const CHAPEL_TRAVEL := 672.0
const NEAR_SPEED := 0.57
const FOREGROUND_SPEED := 1.06
const CHAPEL_MIDGROUND := ["cerca", "lapides", "folhagem", "cerca", "lapides", "cerca"]
const CHAPEL_FOREGROUND := ["pedras", "folhagem", "pedras", "folhagem", "folhagem", "pedras", "folhagem", "pedras"]
var landscapes: Dictionary = {}
var mist: GradientTexture2D
var chapel := ChapelMotion.new()
var chapel_fog := ChapelFog.new()
var crypts := CryptsScenery.new()
var ossuary := OssuaryScenery.new()
var hill := HillScenery.new()

func landscape(key: String, mipmaps: bool = true) -> Texture2D:
	if not landscapes.has(key):
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(ART + key + ".webp")) != OK:
			push_error("Cenário do cemitério ausente: " + key)
			return null
		if key.begins_with("capela-depth/") or key.begins_with("historia/") or key.begins_with(CryptsScenery.ART) \
				or key.begins_with(OssuaryScenery.ART) or key.begins_with(HillScenery.ART):
			image.fix_alpha_edges()
			if mipmaps:
				image.generate_mipmaps()
			var detail := CanvasTexture.new()
			detail.diffuse_texture = ImageTexture.create_from_image(image)
			detail.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if mipmaps else CanvasItem.TEXTURE_FILTER_LINEAR
			landscapes[key] = detail
		else:
			landscapes[key] = ImageTexture.create_from_image(image)
	return landscapes[key]

static func panorama_rect(view: Rect2, picture: Texture2D, floor_y: float, travelled: float, length: float,
		travel_limit: float = CHAPEL_TRAVEL) -> Rect2:
	var ratio := float(picture.get_width()) / picture.get_height()
	var height := floor_y + 37.0 - view.position.y
	var travel := minf(length * LANDSCAPE_SPEED, travel_limit)
	var width := maxf(height * ratio, view.size.x + travel + 100.0)
	var overscan := (width - view.size.x - travel) * 0.5
	var x := view.position.x - overscan - clampf(travelled / length, 0.0, 1.0) * travel
	return Rect2(x, view.position.y, width, height)

func paint(scene, canvas: Node2D, run, time: float, span: Dictionary) -> void:
	var sector := int(span.sector)
	var place: Dictionary = Course.SECTORS[sector]
	var left := float(span.left)
	var right := float(span.right)
	var view: Rect2 = scene.view_rect()
	var length := float(span.length)
	var travelled := float(run.world_px) - float(span.start)
	var floor_y: float = run.FLOOR
	var picture: Texture2D = null if sector == 0 else landscape(place.art)
	if picture == null:
		scene.paint_outside(canvas, run, time, 0, left, right)
		return
	canvas.draw_rect(Rect2(left, view.position.y, right - left, view.size.y), Color("2b2139"))
	if sector == Course.CRYPTS:
		var crypts_panorama := panorama_rect(view, picture, floor_y, travelled, length, CryptsScenery.PANORAMA_TRAVEL)
		var clip := Vector2(left, right)
		var section := travelled / length
		crypts.water.paint_panorama(scene, canvas, picture, crypts_panorama, clip, time)
		paint_mist(canvas, run, time, Color(0.31, 0.58, 0.64, 0.19), floor_y - 125.0, left, right, 0.09, 1.45)
		crypts.paint_midground(self, canvas, run, crypts_panorama, span, floor_y, section, time)
		paint_mist(canvas, run, time, Color(0.22, 0.50, 0.54, 0.20), floor_y - 44.0, left, right, 0.21)
		crypts.life.paint_surface(self, canvas, crypts.water, crypts_panorama, clip, section, time)
		crypts.paint_walkway(self, canvas, run, span, time)
		return
	if sector == Course.OSSUARY:
		var ossuary_panorama := panorama_rect(view, picture, floor_y, travelled, length, OssuaryScenery.PANORAMA_TRAVEL)
		scene.clip_texture(canvas, picture, ossuary_panorama, left, right)
		ossuary.paint(self, canvas, run, ossuary_panorama, span, time)
		return
	if sector == Course.HILL:
		var hillside := panorama_rect(view, picture, floor_y, travelled, length, HillScenery.PANORAMA_TRAVEL)
		hill.motion.paint_backdrop(canvas, picture, hillside, Vector2(left, right))
		hill.paint(self, canvas, run, hillside, span, time)
		return
	if sector != Course.CHAPEL:
		paint_repeated(canvas, picture, view, floor_y, travelled, left, right)
		paint_mist(canvas, run, time, Color(place.fog, 0.22), floor_y - 42.0, left, right)
		return
	var destination := panorama_rect(view, picture, floor_y, travelled, length)
	var clip := Vector2(left, right)
	scene.clip_texture(canvas, picture, destination, left, right)
	chapel.paint_backdrop(self, canvas, picture, destination, span, time)
	chapel_fog.paint_background(self, canvas, view, clip, floor_y, travelled, time)
	chapel.paint_courtyard(self, canvas, destination, span)
	paint_chapel_props(scene, canvas, run, span, false)
	chapel_fog.paint_low(self, canvas, clip, floor_y, travelled, time)

func paint_repeated(canvas: Node2D, picture: Texture2D, view: Rect2, floor_y: float, travelled: float, left: float, right: float) -> void:
	var height := floor_y + 35.0 - view.position.y
	var width := maxf(view.size.x, picture.get_width() * height / picture.get_height())
	var start := view.get_center().x - width * 0.5 - travelled * LANDSCAPE_SPEED
	for tile in range(floori((left - start) / width), ceili((right - start) / width)):
		var tile_left := start + tile * width
		var a := maxf(left, tile_left)
		var b := minf(right, tile_left + width)
		var mirrored := posmod(tile, 2) == 1
		var source_left := (tile_left + width - b) if mirrored else (a - tile_left)
		var source := Rect2(source_left / width * picture.get_width(), 0.0,
			(b - a) / width * picture.get_width(), picture.get_height())
		if mirrored:
			canvas.draw_set_transform(Vector2(a + b, 0.0), 0.0, Vector2(-1.0, 1.0))
		canvas.draw_texture_rect_region(picture, Rect2(a, view.position.y, b - a, height), source)
		if mirrored:
			canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

static func prop_contact(run, x: float, half_width: float) -> Vector2:
	var absolute: float = run.world_px + x
	var floor_y: float = run.ground_y(x)
	var clearance := -1.0
	for section in run.terrain.segments:
		if absolute >= float(section.start) and absolute < float(section.end):
			clearance = minf(absolute - float(section.start), float(section.end) - absolute)
			break
	if clearance < half_width:
		return Vector2(floor_y, 0.0)
	for entity in run.entities:
		if entity.taken or (entity.kind != "gap" and not (entity.kind == "collapse" and entity.get("collapsed", false))):
			continue
		var edge := maxf(float(entity.x) - x, x - float(entity.x) - float(entity.width))
		clearance = minf(clearance, edge)
	return Vector2(floor_y, smoothstep(half_width, half_width + 30.0, clearance))

func paint_chapel_props(scene, canvas: Node2D, run, span: Dictionary, foreground: bool) -> void:
	var travelled := float(run.world_px) - float(span.start)
	var lineup := CHAPEL_FOREGROUND if foreground else CHAPEL_MIDGROUND
	var speed := FOREGROUND_SPEED if foreground else NEAR_SPEED
	var spacing := 760.0 if foreground else 575.0
	var origin: float = run.ANCHOR - travelled * speed + spacing * 0.23
	var left := float(span.left)
	var right := float(span.right)
	var color := Color("819683") if foreground else Color("b5c3aa")
	for i in range(floori((left - origin) / spacing) - 1, ceili((right - origin) / spacing) + 1):
		var x := origin + i * spacing + 84.0 * sin(i * 2.8 + 1.0)
		var name: String = lineup[posmod(i, lineup.size())]
		var sprite := landscape("capela-depth/" + name)
		if sprite == null:
			continue
		var height := (57.0 if foreground else 112.0) + 14.0 * sin(i * 2.1 + 1.0)
		var size := sprite.get_size() * (height / sprite.get_height())
		if x + size.x * 0.5 <= left or x - size.x * 0.5 >= right:
			continue
		var contact := prop_contact(run, x, size.x * 0.48)
		if contact.y <= 0.001:
			continue
		var base := contact.x + (68.0 if foreground else 5.0)
		var destination := Rect2(Vector2(x - size.x * 0.5, base - height), size)
		var shadow := Rect2(x - size.x * 0.51, base - 11.0, size.x * 1.02, 17.0)
		draw_clipped(canvas, mist_texture(), shadow, Color(0.10, 0.071, 0.16, contact.y * 0.63), left, right)
		var tint := Color(color, contact.y)
		if name == "folhagem" and destination.position.x > left + 8.0 and destination.end.x < right - 8.0:
			canvas.draw_set_transform(Vector2(x, base), sin(float(scene.clock) * 1.7 + i * 1.3) * 0.042)
			canvas.draw_texture_rect(sprite, Rect2(Vector2(-size.x * 0.5, -size.y), size), false, tint)
			canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			draw_clipped(canvas, sprite, destination, tint, left, right)
		if name == "lapides" and not foreground:
			var wick := destination.position + destination.size * Vector2(0.724, 0.73)
			var flicker := 0.76 + 0.23 * sin(float(scene.clock) * 8.1 + i * 2.4)
			chapel.light(self, canvas, wick, Vector2(55, 50), Color(1.0, 0.58, 0.22, 0.24 * contact.y * flicker), Vector2(left, right))

func paint_chapel_glass(scene, canvas: Node2D, run, span: Dictionary) -> void:
	var intensity := ChapelMotion.glass_intensity(chapel.time_for(float(span.start)))
	if intensity <= 0.001:
		return
	var picture := landscape("capela")
	if picture == null:
		return
	var panorama := panorama_rect(scene.view_rect(), picture, run.FLOOR, float(run.world_px) - float(span.start), float(span.length))
	var center := ChapelMotion.project(panorama, ChapelMotion.WINDOW).x - 22.0
	var colors := [Color("ffc67e"), Color("c98cff"), Color("eed2ff"), Color("9479ff"), Color("ffb872")]
	var clip := Vector2(span.left, span.right)
	for i in range(colors.size()):
		var x := center + float(i - 2) * 28.0
		if x <= clip.x + 23.0 or x >= clip.y - 23.0:
			continue
		var contact := prop_contact(run, x, 22.0)
		var strength := intensity * contact.y
		if strength <= 0.001:
			continue
		var point := Vector2(x, contact.x + 5.0 + float(i % 2) * 3.0)
		var shape := PackedVector2Array([point + Vector2(-23, -2), point + Vector2(3, -4),
			point + Vector2(21, 3), point + Vector2(-3, 8)])
		chapel.light(self, canvas, point, Vector2(94, 31), Color(colors[i], strength * 0.26), clip)
		canvas.draw_colored_polygon(shape, Color(colors[i], strength * 0.29))

func paint_threshold(canvas: Node2D, run, x: float, colour: Color, left: float, right: float) -> void:
	var rect := Rect2(x - 202.0, run.FLOOR - 196.0, 404.0, 218.0)
	draw_clipped(canvas, mist_texture(), rect, Color(colour, 0.32), left, right)

func mist_texture() -> GradientTexture2D:
	if mist == null:
		var profile := Gradient.new()
		profile.offsets = PackedFloat32Array([0.0, 0.39, 0.74, 1.0])
		profile.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.2), Color.TRANSPARENT])
		mist = GradientTexture2D.new()
		mist.gradient = profile
		mist.width = 256
		mist.height = 64
		mist.fill = GradientTexture2D.FILL_RADIAL
		mist.fill_from = Vector2(0.5, 0.5)
		mist.fill_to = Vector2(1.0, 0.5)
	return mist

func paint_mist(canvas: Node2D, run, time: float, colour: Color, y: float, left: float, right: float,
		rate: float = 0.43, spread: float = 1.0) -> void:
	var texture := mist_texture()
	var drift := float(run.world_px) * rate + time * 17.0
	for index in range(floori((left + drift) / 410.0) - 1, ceili((right + drift) / 410.0) + 1):
		var x := index * 410.0 - drift
		var height := (95.0 + 24.0 * sin(time * 0.54 + index * 2.1)) * spread
		var fog := Rect2(x - 285.0, y - height * 0.5 + 22.0 * sin(index), 570.0, height)
		draw_clipped(canvas, texture, fog, colour, left, right)

func draw_clipped(canvas: Node2D, texture: Texture2D, dest: Rect2, colour: Color, left: float, right: float) -> void:
	var a := maxf(left, dest.position.x)
	var b := minf(right, dest.end.x)
	if b <= a:
		return
	var source := Rect2((a - dest.position.x) / dest.size.x * texture.get_width(), 0.0,
		(b - a) / dest.size.x * texture.get_width(), texture.get_height())
	canvas.draw_texture_rect_region(texture, Rect2(a, dest.position.y, b - a, dest.size.y), source, colour)
