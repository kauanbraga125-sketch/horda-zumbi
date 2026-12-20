extends RefCounted

const Water = preload("res://scripts/crypts_water.gd")
const Life = preload("res://scripts/crypts_life.gd")
const ART := "criptas-depth/"
const PANORAMA_TRAVEL := 1050.0
const DISTANT_SPEED := 0.15
const MIDDLE_SPEED := 0.29
const NEAR_SPEED := 1.0
const NEAR_SPACING := 850.0
const DISTANT_WATER := 0.815
const MIDDLE_WATER := 0.880
const WALKWAY_HEIGHT := 65.0
const MASONRY_OVERLAP := 12.0
const SEATS := {"fundacao-degraus": 0.23, "fundacao-ruina": 0.61}

const HEIGHTS := {"pilastra": 139.0, "correntes": 81.0, "sarcofago": 88.0, "arco": 160.0}
const DISTANT_SITES := [
	{"at": 0.14, "width": 245.0, "footing": "fundacao-ruina", "pieces": [["arco", 0.0]]},
	{"at": 0.42, "width": 340.0, "footing": "fundacao-degraus", "pieces": [["pilastra", -92.0], ["correntes", 46.0]]},
	{"at": 0.69, "width": 226.0, "footing": "fundacao-ruina", "pieces": [["sarcofago", 0.0]]},
	{"at": 0.94, "width": 225.0, "footing": "fundacao-degraus", "pieces": [["arco", 0.0]]},
]
const MIDDLE_SITES := [
	{"at": 0.075, "width": 325.0, "footing": "fundacao-degraus", "pieces": [["pilastra", -85.0], ["sarcofago", 50.0]]},
	{"at": 0.171, "width": 245.0, "footing": "fundacao-ruina", "pieces": [["correntes", 0.0]]},
	{"at": 0.281, "width": 270.0, "footing": "fundacao-ruina", "pieces": [["arco", 0.0]]},
	{"at": 0.405, "width": 240.0, "footing": "fundacao-degraus", "pieces": [["sarcofago", 0.0]]},
	{"at": 0.495, "width": 265.0, "footing": "fundacao-ruina", "pieces": [["correntes", 0.0]]},
	{"at": 0.597, "width": 335.0, "footing": "fundacao-degraus", "pieces": [["arco", -65.0], ["sarcofago", 72.0]]},
	{"at": 0.695, "width": 219.0, "footing": "fundacao-ruina", "pieces": [["pilastra", 0.0]]},
	{"at": 0.809, "width": 246.0, "footing": "fundacao-degraus", "pieces": [["correntes", 0.0]]},
	{"at": 0.923, "width": 317.0, "footing": "fundacao-degraus", "pieces": [["pilastra", -83.0], ["sarcofago", 48.0]]},
]
const NEAR := [
	{"image": "laje", "footing": "fundacao-ruina", "height": 39.0, "width": 315.0, "offset": -22.0},
	{"image": "grelha", "footing": "fundacao-degraus", "height": 38.0, "width": 343.0, "offset": 11.0},
	{"image": "juncos", "footing": "fundacao-ruina", "height": 42.0, "width": 295.0, "offset": 36.0},
	{"image": "friso", "footing": "fundacao-degraus", "height": 41.0, "width": 336.0, "offset": -28.0},
]
var water := Water.new()
var life := Life.new()

static func water_region(panorama: Rect2, clip: Vector2, water_y: float) -> Rect2:
	return Rect2(clip.x, water_y, clip.y - clip.x, maxf(0.0, panorama.end.y - water_y))

static func footing_at(center: float, water_y: float, width: float, scale: float) -> Rect2:
	var height := clampf(width * 0.17, 40.0 * scale, 54.0 * scale)
	return Rect2(center - width * 0.5, water_y - height * 0.73, width, height)

static func seat_at(footing: Rect2, kind: String) -> float:
	return footing.position.y + footing.size.y * float(SEATS[kind])

func paint_midground(painter, canvas: Node2D, run, panorama: Rect2, span: Dictionary, floor_y: float,
		progress: float, clock: float) -> void:
	var clip := Vector2(span.left, span.right)
	var distance := float(run.world_px) - float(span.start)
	paint_ripples(painter, canvas, panorama, clip, distance, clock)
	paint_sites(painter, canvas, run, panorama, span, clock, true)
	life.paint_underwater(painter, canvas, water, panorama, clip, floor_y, progress, clock)
	water.paint_drips(canvas, panorama, clip, clock)
	paint_sites(painter, canvas, run, panorama, span, clock, false)

func paint_sites(painter, canvas: Node2D, run, panorama: Rect2, span: Dictionary, clock: float, distant: bool) -> void:
	var left := float(span.left)
	var right := float(span.right)
	var distance := float(run.world_px) - float(span.start)
	var length := float(span.length)
	var anchor := float(run.ANCHOR)
	var speed := DISTANT_SPEED if distant else MIDDLE_SPEED
	var scale := 0.63 if distant else 1.0
	var level := DISTANT_WATER if distant else MIDDLE_WATER
	var wall_tint := Color("95b0b2") if distant else Color("c2d2ce")
	var plan := DISTANT_SITES if distant else MIDDLE_SITES
	for i in range(plan.size()):
		var site: Dictionary = plan[i]
		var width := float(site.width) * scale
		var x := anchor + (float(site.at) * length - distance) * speed
		if x + width * 0.56 <= left or x - width * 0.56 >= right:
			continue
		var edge := minf(x - (anchor - distance), anchor - distance + length - x)
		var opacity := smoothstep(width * 0.39, width * 0.5 + 95.0, edge)
		if opacity <= 0.01:
			continue
		var footing_kind: String = site.footing
		var footing: Texture2D = painter.landscape(ART + footing_kind)
		if footing == null:
			continue
		var surface := panorama.position.y + panorama.size.y * (level + 0.010 * sin(i * 2.17))
		var deck := footing_at(x, surface, width, scale)
		var seat_y := seat_at(deck, footing_kind)
		var submerged := water_region(panorama, Vector2(left, right), surface)
		if not submerged.has_area():
			continue
		var tint := Color(wall_tint, opacity)
		var occupants: Array[Dictionary] = []
		for piece: Array in site.pieces:
			var key: String = piece[0]
			var sprite: Texture2D = painter.landscape(ART + key)
			if sprite == null:
				continue
			var height := float(HEIGHTS[key]) * scale
			var size := sprite.get_size() * height / sprite.get_height()
			var feet := Vector2(x + float(piece[1]) * scale, seat_y + 3.0 * scale)
			var bounds := Rect2(feet - Vector2(size.x * 0.5, size.y), size)
			occupants.append({"sprite": sprite, "bounds": bounds})

		paint_reflection(canvas, footing, deck, submerged, opacity, clock, i)
		for placement in occupants:
			paint_reflection(canvas, placement.sprite, placement.bounds, submerged, opacity, clock, i)
		# The damp face of each landing continues beyond the waterline.
		draw_region(canvas, footing, deck, submerged, Color(0.49, 0.77, 0.78, opacity * 0.46))
		var dry := Rect2(left, deck.position.y, right - left, surface - deck.position.y + 0.75)
		draw_region(canvas, footing, deck, dry, tint)
		for placement in occupants:
			var bounds: Rect2 = placement.bounds
			var support := Rect2(bounds.position.x - 5.0, bounds.end.y - 5.0, bounds.size.x + 10.0, 11.0 * scale)
			painter.draw_clipped(canvas, painter.mist_texture(), support, Color(0.06, 0.11, 0.12, opacity * 0.66), left, right)
			painter.draw_clipped(canvas, placement.sprite, bounds, tint, left, right)
		var foam := Rect2(x - width * 0.52, surface - 1.5, width * 1.04, 5.2)
		painter.draw_clipped(canvas, painter.mist_texture(), foam, Color(0.44, 0.72, 0.73, opacity * 0.29), left, right)

func paint_reflection(canvas: Node2D, texture: Texture2D, source_rect: Rect2, water: Rect2,
		opacity: float, clock: float, seed: int) -> void:
	const FORESHORTENING := 0.48
	const BANDS := 7
	var start := water.position.y
	var near := start + maxf(0.0, start - source_rect.end.y) * FORESHORTENING
	var far := minf(water.end.y, minf(start + 67.0, start + (start - source_rect.position.y) * FORESHORTENING))
	if far <= near:
		return
	var pixels := texture.get_size()
	for i in range(BANDS):
		var y0 := lerpf(near, far, float(i) / BANDS)
		var y1 := lerpf(near, far, float(i + 1) / BANDS)
		var depth := (y0 - start) / 67.0
		var wobble := sin(clock * 2.1 + i * 1.8 + seed * 1.4) * (1.7 + 5.0 * depth)
		var origin := source_rect.position.x + wobble
		var a := maxf(water.position.x, origin)
		var b := minf(water.end.x, origin + source_rect.size.x)
		if b <= a:
			continue
		var row := (start - (y1 - start) / FORESHORTENING - source_rect.position.y) / source_rect.size.y
		var band := (y1 - y0) / FORESHORTENING / source_rect.size.y
		var source := Rect2((a - origin) / source_rect.size.x * pixels.x, row * pixels.y,
			(b - a) / source_rect.size.x * pixels.x, band * pixels.y)
		canvas.draw_set_transform(Vector2(0.0, y0 + y1), 0.0, Vector2(1.0, -1.0))
		canvas.draw_texture_rect_region(texture, Rect2(a, y0, b - a, y1 - y0 + 0.4), source,
			Color(0.47, 0.74, 0.75, opacity * 0.46 * (1.0 - depth) * (1.0 - depth)))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_region(canvas: Node2D, texture: Texture2D, bounds: Rect2, crop: Rect2, tint: Color) -> void:
	var visible := bounds.intersection(crop)
	if not visible.has_area():
		return
	var pixels := texture.get_size()
	var source := Rect2((visible.position - bounds.position) / bounds.size * pixels, visible.size / bounds.size * pixels)
	canvas.draw_texture_rect_region(texture, visible, source, tint)

func paint_ripples(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, distance: float, clock: float) -> void:
	const SPACING := 143.0
	var drift := distance * 0.106 + clock * 7.0
	for index in range(floori((clip.x + drift) / SPACING) - 1, ceili((clip.y + drift) / SPACING) + 1):
		var phase := clock * 1.3 + index * 1.97
		var crest := 0.5 + 0.5 * sin(phase)
		var x := index * SPACING - drift + 23.0 * cos(phase * 0.67)
		var y := panorama.position.y + panorama.size.y * (0.893 + 0.021 * sin(index * 2.13))
		var width := 48.0 + crest * 82.0
		var glint := Rect2(x - width * 0.5, y, width, 2.1 + crest * 2.0)
		painter.draw_clipped(canvas, painter.mist_texture(), glint, Color(0.36, 0.67, 0.71, 0.05 + crest * 0.10), clip.x, clip.y)

static func walkway_bounds(center: float, floor_y: float, width: float) -> Rect2:
	return Rect2(center - width * 0.5, floor_y + MASONRY_OVERLAP - WALKWAY_HEIGHT, width, WALKWAY_HEIGHT)

func paint_walkway(painter, canvas: Node2D, run, span: Dictionary, clock: float) -> void:
	var left := float(span.left)
	var right := float(span.right)
	var distance := float(run.world_px) - float(span.start)
	var length := float(span.length)
	var opacity := smoothstep(-160.0, 345.0, distance) * (1.0 - smoothstep(length - 385.0, length + 125.0, distance))
	if opacity <= 0.01:
		return
	var clip := Vector2(left, right)
	# These extensions belong to the bridge, so they move with the playable tiles.
	var origin := float(run.ANCHOR) + 379.0 - distance * NEAR_SPEED
	for index in range(floori((left - origin) / NEAR_SPACING) - 1, ceili((right - origin) / NEAR_SPACING) + 1):
		var item: Dictionary = NEAR[posmod(index, NEAR.size())]
		var x := origin + index * NEAR_SPACING + 74.0 * sin(index * 2.37)
		var width := float(item.width)
		if x + width * 0.5 <= left or x - width * 0.5 >= right:
			continue
		var floor_contact: Vector2 = painter.prop_contact(run, x, width * 0.5)
		var visibility := opacity * floor_contact.y
		if visibility <= 0.01:
			continue
		var deck := walkway_bounds(x, floor_contact.x, width)
		var footing_kind: String = item.footing
		var footing: Texture2D = painter.landscape(ART + footing_kind)
		var sprite: Texture2D = painter.landscape(ART + str(item.image))
		if footing == null or sprite == null:
			continue
		var tall := float(item.height) * (0.96 + 0.07 * cos(index * 1.61))
		var size := sprite.get_size() * tall / sprite.get_height()
		var bottom := seat_at(deck, footing_kind) + 4.0
		var center_x := x + float(item.offset)
		var bounds := Rect2(Vector2(center_x - size.x * 0.5, bottom - tall), size)
		var drift := clock * 0.91 + index * 1.17
		var glint := Rect2(x - width * 0.50 + sin(drift) * 6.0, deck.position.y + 9.0, width * 0.83, 4.0)
		painter.draw_clipped(canvas, painter.mist_texture(), glint, Color(0.31, 0.65, 0.73, visibility * 0.37), left, right)
		var water_side := Vector2(deck.position.x - 9.0 + 9.0 * cos(drift * 0.71), deck.position.y + 35.0)
		water.ring(canvas, water_side, Vector2(24.0 + 7.0 * sin(drift), 2.5), clip,
			Color(0.43, 0.74, 0.79, visibility * (0.17 + 0.13 * sin(drift))), 1.1)
		painter.draw_clipped(canvas, footing, deck, Color(Color("b0c5c2"), visibility), left, right)
		var shadow := Rect2(center_x - size.x * 0.57, bottom - 6.0, size.x * 1.14, 12.0)
		painter.draw_clipped(canvas, painter.mist_texture(), shadow, Color(0.02, 0.07, 0.09, visibility * 0.71), left, right)
		painter.draw_clipped(canvas, sprite, bounds, Color(Color("b8c9c3"), visibility), left, right)
