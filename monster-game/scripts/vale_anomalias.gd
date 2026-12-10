extends RefCounted
## The whole course is laid out in one coordinate system. The three painted
## background planes move at different rates, while the raceway uses collision coordinates.

const ART := "res://assets/art/vale-panoramico/"
const PANORAMA_RATE := 0.145
const RIDGE_RATE := 0.28
const LANDMARK_RATE := 0.58
const FOREGROUND_RATE := 1.12
const TUNNEL_BLEND := 234.0
const TOWN_START := 0.263
const LAKE_START := 0.495
const LAKE_END := 0.748
const FLOOR := HordeRun.FLOOR
const WATER_BACK := FLOOR - 113.0
const WATER_NEAR := FLOOR + 25.0
const BRIDGE_TILE_WIDTH := 327.0
const BRIDGE_TILE_HEIGHT := 69.0
const CABIN := [&"cabana", 0.080, 15.0, 269.0, Color("ffead3")]
const TOWN := [&"cidade", 0.335, 13.0, 230.0, Color("f2dce0")]
const WOODS := [&"pinhal", 0.883, -2.0, 347.0, Color("a1a6bd")]

# Entries use a route fraction, depth relative to the road, height and light.
const RIDGES := [
	[&"crista", -0.018, 57.0, 142.0, Color("ddc0be")],
	[&"colina", 0.10, 60.0, 166.0, Color("d9c5ac")],
	[&"crista", 0.245, 70.0, 138.0, Color("dec7cd")],
	[&"torre", 0.325, 67.0, 217.0, Color("ebc7be")],
	[&"colina", 0.460, 66.0, 142.0, Color("c9a8ad")],
	[&"mata", 0.820, 62.0, 203.0, Color("abc0cd")],
	[&"mata", 0.962, 53.0, 228.0, Color("96aabd")],
	[&"crista", 1.105, 68.0, 159.0, Color("9bacc9")],
]
const LANDMARKS := [
	[&"arvores", -0.024, 4.0, 309.0, Color("f1d3b8")],
	CABIN,
	[&"arvores", 0.164, 1.0, 299.0, Color("f8d7b9")],
	[&"rocha", 0.221, 14.0, 175.0, Color("cbb2ad")],
	[&"relogio", 0.250, 18.0, 213.0, Color("dfbfbe")],
	TOWN,
	[&"lojas", 0.415, 17.0, 188.0, Color("ddc3bd")],
	[&"rocha", 0.467, 3.0, 136.0, Color("baa6aa")],
	[&"cais", 0.503, 24.0, 165.0, Color("e8cdc0")],
	[&"margem", 0.766, 22.0, 191.0, Color("b5bdcb")],
	[&"arvores", 0.796, 1.0, 264.0, Color("afb2be")],
	WOODS,
	[&"margem", 0.957, 13.0, 223.0, Color("8e9eb5")],
	[&"arvores", 1.011, -3.0, 313.0, Color("9fadc9")],
]
const FOREGROUND := [
	[&"samambaias", 0.025, 44.0, 45.0, Color("bd9e80")],
	[&"raizes", 0.126, 62.0, 73.0, Color("b9a58e")],
	[&"samambaias", 0.182, 36.0, 44.0, Color("a9958a")],
	[&"pedra", 0.252, 68.0, 79.0, Color("ad96ac")],
	[&"samambaias", 0.444, 50.0, 59.0, Color("ac9693")],
	[&"junco", 0.493, 69.0, 91.0, Color("ada3b6")],
	[&"junco", 0.751, 61.0, 80.0, Color("8398ae")],
	[&"raizes", 0.803, 62.0, 74.0, Color("8c8fa6")],
	[&"flores", 0.909, 44.0, 63.0, Color("97a2bd")],
	[&"raizes", 0.992, 62.0, 79.0, Color("8c99b3")],
]

var panorama: Texture2D
var regions: Dictionary = {}
var surfaces: Dictionary = {}
var glow := GradientTexture2D.new()

func paint_actor_contact(_canvas: Node2D, _run: HordeRun, _foot: Vector2, _surface_y: float,
		_width: float, _clip: Rect2) -> bool:
	return false

func _init() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.53), Color(1, 1, 1, 0)])
	glow.gradient = gradient
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1, 0.5)
	panorama = load_art("panorama")
	var sheets := {}
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ART + "atlas.json"))
	for key in layout:
		var cell: Array = layout[key]
		var sheet: String = cell[0]
		if not sheets.has(sheet):
			sheets[sheet] = load_art(sheet)
		regions[StringName(key)] = {
			"texture": sheets[sheet],
			"region": Rect2(cell[1], cell[2], cell[3], cell[4]),
			"base": float(cell[5]) if cell.size() > 5 else 1.0,
		}
	var painting := panorama.get_image()
	var water_sample := Rect2i(1411, 508, 347, 66)
	surfaces[&"water"] = repeat_surface(painting.get_region(water_sample))
	for key in [&"trilha", &"rua", &"bosque"]:
		var art: Dictionary = regions[key]
		var source: Texture2D = art.texture
		var crop := Rect2i(art.region)
		crop.size.y = roundi(crop.size.y * 0.23)
		surfaces[key] = repeat_surface(source.get_image().get_region(crop))

func repeat_surface(image: Image) -> CanvasTexture:
	var texture := CanvasTexture.new()
	texture.diffuse_texture = ImageTexture.create_from_image(image)
	texture.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	texture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return texture

func load_art(name: String) -> Texture2D:
	var image := Image.new()
	var path := ART + name + ".webp"
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Arte do Vale ausente: " + path)
		return null
	return ImageTexture.create_from_image(image)

func journey_bounds(run: HordeRun, right: float) -> Vector2:
	if run.is_story_course() and run.area() == MonsterCatalog.VALE_ANOMALIAS:
		return Vector2(0, float(run.story_course.meters) * 30.0)
	for i in range(run.tunnels.size() - 1, -1, -1):
		var tunnel := run.tunnels[i]
		if int(tunnel.to) != MonsterCatalog.VALE_ANOMALIAS:
			continue
		var entrance := float(tunnel.entry) + float(tunnel.length)
		if entrance > run.world_px + maxf(0.0, right - HordeRun.ANCHOR):
			continue
		var length := HordeTuning.tunnel_interval(HordeDirector.stage_speed(int(tunnel.number)))
		if i + 1 < run.tunnels.size():
			length = maxf(1.0, float(run.tunnels[i + 1].entry) - entrance)
		return Vector2(entrance, length)
	return Vector2(0, HordeTuning.TUNNEL_DISTANCE)

func visible_ground(run: HordeRun, left: float, right: float) -> Vector2:
	if MonsterCatalog.VALE_ANOMALIAS not in run.route:
		return Vector2.ZERO
	var bounds := journey_bounds(run, right)
	if bounds.x == 0.0 and run.area() != MonsterCatalog.VALE_ANOMALIAS:
		return Vector2.ZERO
	var start := HordeRun.ANCHOR + bounds.x - float(run.world_px)
	return Vector2(start, start + bounds.y) if start < right and start + bounds.y > left else Vector2.ZERO

func screen_x(travel: float, length: float, at: float, rate: float) -> float:
	return HordeRun.ANCHOR + (at * length - travel) * rate

func panorama_box(view: Rect2, travel: float, length: float) -> Rect2:
	var top := minf(-30.0, view.position.y - 18.0)
	var height := maxf(view.end.y + 12.0, FLOOR + 138.0) - top
	var width := maxf(panorama.get_width() * height / panorama.get_height(), view.size.x + length * PANORAMA_RATE + 95.0)
	var margin := (width - view.size.x - length * PANORAMA_RATE) * 0.5
	return Rect2(view.position.x - margin - clampf(travel, 0.0, length) * PANORAMA_RATE, top, width, height)

func paint(canvas: Node2D, run: HordeRun, time: float, view: Rect2, left: float, right: float,
		paint_exit := Callable()) -> void:
	var clip := view.intersection(Rect2(left, view.position.y, right - left, view.size.y))
	if not clip.has_area():
		return
	var bounds := journey_bounds(run, view.end.x)
	var travel := float(run.world_px) - bounds.x
	var backdrop := panorama_box(view, travel, bounds.y)
	var dusk := smoothstep(LAKE_END, 1.0, travel / bounds.y)
	var sky_light := Color.WHITE.lerp(Color("939db9"), dusk * 0.69)
	draw_clipped(canvas, panorama, backdrop, clip, Rect2(Vector2.ZERO, panorama.get_size()), sky_light)
	paint_waterfall(canvas, backdrop, clip, time)
	for ridge in RIDGES:
		paint_site(canvas, ridge, clip, travel, bounds.y, RIDGE_RATE)
	paint_lake(canvas, clip, travel, bounds.y, time)
	paint_bank(canvas, clip, travel, bounds.y, &"trilha")
	paint_bank(canvas, clip, travel, bounds.y, &"rua")
	paint_bank(canvas, clip, travel, bounds.y, &"bosque")
	for place in LANDMARKS:
		var box := paint_site(canvas, place, clip, travel, bounds.y, LANDMARK_RATE)
		if box.intersects(clip):
			paint_window_lights(canvas, place[0], box, clip, time)
			if paint_exit.is_valid() and place == TOWN:
				paint_exit.call(canvas, MonsterCatalog.VALE_ANOMALIAS, 2, clip)
			elif paint_exit.is_valid() and place == WOODS:
				paint_exit.call(canvas, MonsterCatalog.VALE_ANOMALIAS, 3, clip)
	paint_air(canvas, clip, travel, time)

func paint_waterfall(canvas: Node2D, backdrop: Rect2, clip: Rect2, time: float) -> void:
	for i in range(7):
		var phase := fposmod(time * 0.8 + float(i) * 0.23, 1.0)
		var at := backdrop.position + backdrop.size * Vector2(0.606 + float(i % 4) * 0.0011 + 0.006 * phase, 0.505 + 0.17 * phase)
		if clip.has_point(at):
			canvas.draw_line(at, at + Vector2(0.8, 3.0 + phase * 6.0),
				Color(0.8, 0.99, 0.95, 0.20 * sin(phase * PI)), 1.25, true)

func paint_site(canvas: Node2D, site: Array, clip: Rect2, travel: float, length: float, rate: float) -> Rect2:
	var foot := Vector2(screen_x(travel, length, float(site[1]), rate), FLOOR - float(site[2]))
	var art: Dictionary = regions[site[0]]
	var box := sprite_box(art, foot, float(site[3]))
	if not box.intersects(clip):
		return box
	var width := box.size.x
	light(canvas, foot - Vector2(0, 3), Vector2(width * 0.98, minf(25.0, width * 0.09)),
		Color(0.15, 0.11, 0.17, 0.57), clip)
	draw_clipped(canvas, art.texture, box, clip, art.region, site[4])
	return box

func paint_window_lights(canvas: Node2D, key: StringName, box: Rect2, clip: Rect2, time: float) -> void:
	var windows: Array[Vector2]
	match key:
		&"cabana":
			windows = [Vector2(0.47, 0.69), Vector2(0.52, 0.25)]
		&"cidade":
			windows = [Vector2(0.22, 0.60), Vector2(0.51, 0.39), Vector2(0.78, 0.58)]
		&"relogio":
			windows = [Vector2(0.40, 0.149), Vector2(0.72, 0.72)]
		&"lojas":
			windows = [Vector2(0.28, 0.68), Vector2(0.62, 0.64)]
		&"cais":
			windows = [Vector2(0.27, 0.56)]
		_:
			return
	for i in range(windows.size()):
		var anchor := box.position + box.size * windows[i]
		var pulse := 0.19 + 0.038 * sin(time * 6.9 + i * 2.0)
		light(canvas, anchor, Vector2(55, 45), Color(1.0, 0.51, 0.17, pulse), clip)

func water_edges(travel: float, length: float, depth: float) -> Vector2:
	var shore := clampf(depth, 0.0, 1.0)
	var rate := lerpf(RIDGE_RATE, 1.0, shore)
	var left := screen_x(travel, length, LAKE_START - lerpf(0.027, 0.039, shore), rate) - sin(shore * PI) * 35.0
	var right := screen_x(travel, length, LAKE_END + lerpf(0.012, 0.026, shore), rate) + sin(shore * PI) * 46.0
	return Vector2(left, right)

func paint_lake(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float) -> void:
	var back := water_edges(travel, length, 0.0)
	var front := water_edges(travel, length, 1.0)
	if maxf(back.y, front.y) + 85.0 < clip.position.x or minf(back.x, front.x) - 85.0 > clip.end.x:
		return
	var bottom := maxf(clip.end.y, WATER_NEAR)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var depth_range := bottom - WATER_BACK
	for row in range(8):
		var d := float(row) / 7.0
		var y := lerpf(WATER_BACK, bottom, d)
		var edges := water_edges(travel, length, (y - WATER_BACK) / (WATER_NEAR - WATER_BACK))
		var tone := Color("eee4e1").lerp(Color("788998"), d)
		var mist := smoothstep(0.0, 0.18, d)
		for col in range(4):
			var x: float = [edges.x - 40.0, edges.x + 54.0, edges.y - 54.0, edges.y + 40.0][col]
			x = clampf(x, clip.position.x, clip.end.x)
			points.append(Vector2(x, y))
			var shore := smoothstep(edges.x - 40.0, edges.x + 54.0, x) * (1.0 - smoothstep(edges.y - 54.0, edges.y + 40.0, x))
			colors.append(Color(tone, mist * shore))
			var surface_u := (x - HordeRun.ANCHOR) / (322.0 + 176.0 * d) + travel * RIDGE_RATE / 322.0
			uvs.append(Vector2(surface_u - time * 0.012, (y - WATER_BACK) / depth_range))
	draw_surface(canvas, 4, points, colors, uvs, surfaces[&"water"])
	paint_ripples(canvas, clip, travel, length, time)
	paint_island(canvas, clip, travel, length, 0.595, 0.18, 78.0)
	paint_island(canvas, clip, travel, length, 0.716, 0.24, 111.0)

func paint_bank(canvas: Node2D, clip: Rect2, travel: float, length: float, role: StringName) -> void:
	const BANK_TOP := FLOOR - 85.0
	const BANK_BOTTOM := FLOOR + 18.0
	const COLUMNS := 9
	var plane := clip.intersection(Rect2(clip.position.x, BANK_TOP, clip.size.x, BANK_BOTTOM - BANK_TOP))
	if not plane.has_area():
		return
	var town_x := screen_x(travel, length, TOWN_START - 0.045, LANDMARK_RATE)
	var bank_top := water_edges(travel, length, (plane.position.y - WATER_BACK) / (WATER_NEAR - WATER_BACK))
	var bank_bottom := water_edges(travel, length, (plane.end.y - WATER_BACK) / (WATER_NEAR - WATER_BACK))
	var right_bank := role == &"bosque"
	if right_bank and minf(bank_top.y, bank_bottom.y) > plane.end.x + 60.0:
		return
	if not right_bank and maxf(bank_top.x, bank_bottom.x) < plane.position.x - 65.0:
		return
	if role == &"rua" and town_x - 138.0 > plane.end.x:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var tint := Color("b8baaf") if right_bank else Color("d3c2b4")
	for row in range(7):
		var y := lerpf(plane.position.y, plane.end.y, float(row) / 6.0)
		var d := (y - BANK_TOP) / (BANK_BOTTOM - BANK_TOP)
		var shores := water_edges(travel, length, (y - WATER_BACK) / (WATER_NEAR - WATER_BACK))
		var edge := shores.y if right_bank else shores.x
		var left := maxf(plane.position.x, edge - 45.0) if right_bank else plane.position.x
		var right := plane.end.x if right_bank else minf(plane.end.x, edge + 42.0)
		left = clampf(left, plane.position.x, plane.end.x)
		right = clampf(right, left, plane.end.x)
		for col in range(COLUMNS):
			var x := lerpf(left, right, float(col) / (COLUMNS - 1))
			var wet_edge := smoothstep(-43.0, 55.0, x - edge) if right_bank else 1.0 - smoothstep(-48.0, 40.0, x - edge)
			var paved := smoothstep(town_x - 137.0, town_x + 137.0, x) * 0.79 if role == &"rua" else 1.0
			var slope := smoothstep(0.01, 0.69, d) * wet_edge * paved
			points.append(Vector2(x, y))
			colors.append(Color(tint, slope))
			var ground_u := (x - HordeRun.ANCHOR) / lerpf(410.0, 560.0, d) + travel * LANDMARK_RATE / 560.0
			uvs.append(Vector2(ground_u, 0.03 + d * 0.92))
	draw_surface(canvas, COLUMNS, points, colors, uvs, surfaces[role])

func draw_surface(canvas: Node2D, columns: int, points: PackedVector2Array, colors: PackedColorArray,
		uvs: PackedVector2Array, texture: Texture2D) -> void:
	var triangles := PackedInt32Array()
	var rows := points.size() / columns
	for row in range(rows - 1):
		for col in range(columns - 1):
			var a := row * columns + col
			if points[a].x == points[a + 1].x and points[a + columns].x == points[a + columns + 1].x:
				continue
			triangles.append_array(PackedInt32Array([a, a + 1, a + columns + 1, a, a + columns + 1, a + columns]))
	if not triangles.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points, colors, uvs,
			PackedInt32Array(), PackedFloat32Array(), texture.get_rid())

func paint_ripples(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float) -> void:
	for row in range(6):
		var depth := 0.20 + 0.15 * float(row)
		var y := lerpf(WATER_BACK, WATER_NEAR, depth)
		var edges := water_edges(travel, length, depth)
		var water := band(clip, edges.x + 24.0, edges.y - 24.0)
		if not water.has_area():
			continue
		var rate := lerpf(RIDGE_RATE, 1.0, depth)
		var offset := travel * rate - time * (1.8 + 3.0 * depth) + row * 83.7
		var size := Vector2(143.0 + 61.0 * depth, 3.0 + 2.0 * depth)
		for i in range(floori((water.position.x + offset) / 220.0), ceili((water.end.x + offset) / 220.0) + 1):
			var x := i * 220.0 - offset + sin(i * 2.3 + row) * 51.0
			var alpha := 0.16 + sin(time * 1.6 + i * 1.2 + row) * 0.095
			light(canvas, Vector2(x, y + sin(i * 4.2 + row) * 7.2), size,
				Color(0.66, 0.86, 0.88, alpha), water)

func paint_island(canvas: Node2D, clip: Rect2, travel: float, length: float, at: float, depth: float, height: float) -> void:
	var rate := lerpf(RIDGE_RATE, 1.0, depth)
	var foot := Vector2(screen_x(travel, length, at, rate), lerpf(WATER_BACK, WATER_NEAR, depth) + 8.0)
	var island: Dictionary = regions[&"ilha"]
	var box := sprite_box(island, foot, height)
	light(canvas, foot - Vector2(0, 4), Vector2(box.size.x * 1.17, 9), Color(0.71, 0.85, 0.85, 0.31), clip)
	draw_clipped(canvas, island.texture, box, clip, island.region, Color("c1c4d2"))

func paint_air(canvas: Node2D, clip: Rect2, travel: float, time: float) -> void:
	for i in range(13):
		var phase := time * 0.62 + float(i) * 2.496
		var x := fposmod(i * 136.0 - travel * 0.39 + 19.0 * sin(phase), 1830.0) - 175.0
		var at := Vector2(x, FLOOR - 26.0 - float(i % 5) * 34.7 + cos(phase) * 11.0)
		if clip.has_point(at):
			var blink := 0.17 + 0.23 * smoothstep(-0.3, 0.91, sin(phase * 2.7))
			light(canvas, at, Vector2(11, 9), Color(1, 0.78, 0.41, blink * 0.40), clip)
			canvas.draw_circle(at, 1.25, Color(1, 0.88, 0.57, blink), true, -1.0, true)

func paint_foreground(canvas: Node2D, run: HordeRun, clip: Rect2) -> void:
	if run.sewer.active or run.inside_tunnel():
		return
	var span := visible_ground(run, clip.position.x - 190.0, clip.end.x + 190.0)
	if span == Vector2.ZERO:
		return
	var travel := HordeRun.ANCHOR - span.x
	var foreground := clip if run.is_story_course() else band(clip, span.x, span.y)
	for item in FOREGROUND:
		var x := screen_x(travel, span.y - span.x, float(item[1]), FOREGROUND_RATE)
		var foot := Vector2(x, run.ground_y(x) + float(item[2]))
		var sprite: Dictionary = regions[item[0]]
		var box := sprite_box(sprite, foot, float(item[3]))
		if box.intersects(foreground) and run.has_floor(x):
			draw_clipped(canvas, sprite.texture, box, foreground, sprite.region, item[4])

func bill_exits(run: HordeRun, _view: Rect2) -> Array[Dictionary]:
	return [
		{"area": run.area(), "layer": 2, "door": Rect2(0.572, 0.567, 0.092, 0.346), "kind": "hinge"},
		{"area": run.area(), "layer": 3, "door": Rect2(0.263, 0.748, 0.107, 0.195), "kind": "roots"},
	]

func bill_exit_geometry(run: HordeRun, view: Rect2, exit: Dictionary) -> Dictionary:
	var bounds := journey_bounds(run, view.end.x)
	var site := TOWN if int(exit.layer) == 2 else WOODS
	var sprite: Dictionary = regions[site[0]]
	var foot := Vector2(screen_x(run.world_px - bounds.x, bounds.y, site[1], LANDMARK_RATE), FLOOR - site[2])
	var box := sprite_box(sprite, foot, site[3])
	var art: Rect2 = sprite.region
	var door: Rect2 = exit.door
	return {"box": Rect2(box.position + door.position * box.size, door.size * box.size),
		"source": Rect2(art.position + door.position * art.size, door.size * art.size),
		"texture": sprite.texture, "rate": LANDMARK_RATE}

func paint_ground(canvas: Node2D, run: HordeRun, clip: Rect2, span: Vector2, offset: float,
		tunnel_edges := true) -> void:
	var distance := span.y - span.x
	var town := span.x + TOWN_START * distance
	var bridge := span.x + LAKE_START * distance
	var coast := span.x + LAKE_END * distance
	var path := Rect2(clip.position, Vector2(clip.size.x, maxf(1.0, clip.size.y)))
	var entry := Vector2(span.x, span.x + TUNNEL_BLEND) if tunnel_edges else Vector2.ZERO
	var exit := Vector2(span.y - TUNNEL_BLEND, span.y) if tunnel_edges else Vector2.ZERO
	var into_town := Vector2(town - 108.0, town + 108.0)
	var onto_bridge := Vector2(bridge - 70.0, bridge + 66.0)
	var from_bridge := Vector2(coast - 68.0, coast + 102.0)
	paint_bridge_spans(canvas, run, band(path, onto_bridge.x, from_bridge.y), offset)
	paint_tiles(canvas, &"trilha", band(path, path.position.x, into_town.y), offset, 181.0, 384.0, entry, into_town)
	paint_tiles(canvas, &"rua", band(path, into_town.x, onto_bridge.y), offset, 181.0, 350.0,
		into_town, Vector2.ZERO)
	paint_tiles(canvas, &"bosque", band(path, from_bridge.x, path.end.x), offset, 181.0, 395.0, from_bridge, exit)

func paint_bridge_spans(canvas: Node2D, run: HordeRun, rect: Rect2, offset: float,
		deck_tint := Color.WHITE, deck_height := 38.0) -> void:
	if not rect.has_area():
		return
	for section in bridge_sections(run, rect.position.x, rect.end.x, rect.position.y):
		paint_bridge(canvas, band(rect, section.x, section.y), offset, deck_tint, deck_height)

func bridge_sections(run: HordeRun, left: float, right: float, floor_y: float) -> Array[Vector2]:
	if right <= left:
		return []
	var openings: Array[Vector2] = []
	for entity in run.entities:
		if entity.taken or (entity.kind != "gap" and not (entity.kind == "collapse" and entity.get("collapsed", false))):
			continue
		var x := float(entity.x)
		if x < right and x + float(entity.width) > left and absf(float(entity.y) - floor_y) < 3.0:
			openings.append(Vector2(x, x + float(entity.width)))
	openings.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var sections: Array[Vector2] = []
	var start := left
	for hole in openings:
		if hole.x > start:
			sections.append(Vector2(start, hole.x))
		start = maxf(start, hole.y)
	if right > start:
		sections.append(Vector2(start, right))
	return sections

func paint_bridge(canvas: Node2D, rect: Rect2, offset: float, deck_tint: Color, deck_height: float) -> void:
	if not rect.has_area():
		return
	var y := rect.position.y
	if rect.size.y > 34.0:
		for i in range(floori((rect.position.x + offset) / 270.0) - 1, ceili((rect.end.x + offset) / 270.0)):
			var x := i * 270.0 - offset
			var a := maxf(rect.position.x, x)
			var b := minf(rect.end.x, x + 270.0)
			if b <= a:
				continue
			var slope := minf(0.42, (rect.size.y - 28.0) / 270.0)
			var crossing := Vector2(a, y + 21.0 + (a - x) * slope)
			var end := Vector2(b, y + 21.0 + (b - x) * slope)
			canvas.draw_line(crossing, end, Color("382936"), 15.0, true)
			canvas.draw_line(crossing - Vector2(0, 4), end - Vector2(0, 4), Color("76514c"), 2.5, true)
			var pile := rect.intersection(Rect2(x, y + 12.0, 24.0, rect.size.y - 12.0))
			if pile.has_area():
				canvas.draw_rect(pile, Color("50383f"))
				canvas.draw_rect(Rect2(pile.position, Vector2(minf(5.0, pile.size.x), pile.size.y)), Color("957365"))
	var deck := rect.intersection(Rect2(rect.position, Vector2(rect.size.x, deck_height)))
	paint_tiles(canvas, &"tabuas", deck, offset, BRIDGE_TILE_HEIGHT, BRIDGE_TILE_WIDTH,
		Vector2.ZERO, Vector2.ZERO, deck_tint)

func is_bridge_gap(run: HordeRun, rect: Rect2, right: float) -> bool:
	if not rect.has_area() or run.area() != MonsterCatalog.VALE_ANOMALIAS or run.inside_tunnel():
		return false
	var route := journey_bounds(run, right)
	var travel := float(run.world_px) - route.x
	var a := (travel + rect.position.x - HordeRun.ANCHOR) / route.y
	var b := (travel + rect.end.x - HordeRun.ANCHOR) / route.y
	return a >= LAKE_START and b <= LAKE_END

func paint_bridge_gap(canvas: Node2D, run: HordeRun, rect: Rect2, right: float) -> bool:
	if not is_bridge_gap(run, rect, right): return false
	var thickness := minf(4.0, rect.size.x * 0.5)
	for x in [rect.position.x, rect.end.x - thickness]:
		canvas.draw_rect(Rect2(x, rect.position.y, thickness, minf(rect.size.y, 36.0)), Color("aa764d"))
	return true

func paint_tiles(canvas: Node2D, role: StringName, clip: Rect2, offset: float, height: float,
		width: float, fade_in := Vector2.ZERO, fade_out := Vector2.ZERO, tint := Color.WHITE) -> void:
	if not clip.has_area():
		return
	var art: Dictionary = regions[role]
	for i in range(floori((clip.position.x + offset) / width), ceili((clip.end.x + offset) / width)):
		var tile := Rect2(i * width - offset, clip.position.y, width, height)
		var visible := tile.intersection(clip)
		if not visible.has_area():
			continue
		if fade_in == Vector2.ZERO and fade_out == Vector2.ZERO:
			draw_clipped(canvas, art.texture, tile, clip, art.region, tint)
			continue
		var points: Array[float] = [visible.position.x, visible.end.x]
		for ramp in [fade_in, fade_out]:
			if ramp == Vector2.ZERO:
				continue
			for step in range(7):
				var x := lerpf(ramp.x, ramp.y, float(step) / 6.0)
				if x > visible.position.x and x < visible.end.x:
					points.append(x)
		points.sort()
		var source: Rect2 = art.region
		var texture: Texture2D = art.texture
		for j in range(points.size() - 1):
			var a := points[j]
			var b := points[j + 1]
			if b - a < 0.07:
				continue
			var opacity_a := fade_at(a, fade_in, fade_out)
			var opacity_b := fade_at(b, fade_in, fade_out)
			var vertices := PackedVector2Array([Vector2(a, visible.position.y), Vector2(b, visible.position.y),
				Vector2(b, visible.end.y), Vector2(a, visible.end.y)])
			var left_tint := Color(tint, tint.a * opacity_a)
			var right_tint := Color(tint, tint.a * opacity_b)
			var colors := PackedColorArray([left_tint, right_tint, right_tint, left_tint])
			var uvs := PackedVector2Array()
			for at in vertices:
				uvs.append((source.position + (at - tile.position) * source.size / tile.size) / texture.get_size())
			canvas.draw_polygon(vertices, colors, uvs, texture)

func fade_at(x: float, fade_in: Vector2, fade_out: Vector2) -> float:
	var rise := 1.0 if fade_in == Vector2.ZERO else smoothstep(fade_in.x, fade_in.y, x)
	var fall := 1.0 if fade_out == Vector2.ZERO else 1.0 - smoothstep(fade_out.x, fade_out.y, x)
	return rise * fall

func paint_thumbnail(canvas: Node2D, clip: Rect2) -> void:
	var source := Rect2(0, 0, panorama.get_width() * 0.54, panorama.get_height())
	canvas.draw_texture_rect_region(panorama, clip, source)
	var cabin: Dictionary = regions[&"cabana"]
	var foot := clip.position + clip.size * Vector2(0.51, 0.94)
	draw_clipped(canvas, cabin.texture, sprite_box(cabin, foot, clip.size.y * 0.73), clip, cabin.region)

func sprite_box(art: Dictionary, foot: Vector2, height: float) -> Rect2:
	var region: Rect2 = art.region
	var size := region.size * (height / region.size.y)
	return Rect2(foot - size * Vector2(0.5, art.base), size)

func light(canvas: Node2D, at: Vector2, size: Vector2, tone: Color, clip: Rect2) -> void:
	draw_clipped(canvas, glow, Rect2(at - size * 0.5, size), clip, Rect2(Vector2.ZERO, glow.get_size()), tone)

func band(clip: Rect2, left: float, right: float) -> Rect2:
	return clip.intersection(Rect2(left, clip.position.y, maxf(0.0, right - left), clip.size.y))

func draw_clipped(canvas: Node2D, texture: Texture2D, dest: Rect2, clip: Rect2, source: Rect2, tint := Color.WHITE) -> void:
	var visible := dest.intersection(clip)
	if not visible.has_area():
		return
	var scale := source.size / dest.size
	var sample := Rect2(source.position + (visible.position - dest.position) * scale, visible.size * scale)
	canvas.draw_texture_rect_region(texture, visible, sample, tint, false, true)
