extends "res://scripts/vale_encontros.gd"
## Chapter 5 scenery, from the first clearing to the far side of the lake.

const StoryBook = preload("res://scripts/story_campaign.gd")
const CLEARING_ART := "res://assets/art/vale-clareira/"
const FAR_SCROLL := 0.28
const MEADOW_SCROLL := 0.42
const CABIN_SCROLL := 0.57
const GROVE_BOUNDS := Rect2(-190.0, 78.0, 2310.0, 519.0)
const TOWN_BOUNDS := Rect2(1810.0, FLOOR - 496.0, 1700.0, 488.0)
const TOWN_PAVING := Vector2(2860.0, 3250.0)
const STREET_TILE_WIDTH := 350.0
const FOREST_TILE_WIDTH := 395.0
const BRIDGE_ENTRY := Vector2(-137.0, 66.0)
const BRIDGE_EXIT := Vector2(-68.0, 102.0)
const BRIDGE_TINT := Color("c3b5a8")
const BRIDGE_DEPTH := 57.0
const DOCK_ROUTE := 0.575
const DOCK_HEIGHT := 165.0
const DOCK_HEIGHT_ABOVE_TRACK := 42.0
const DOCK_LAND_END := 0.639
const DOCK_PILES := [0.713, 0.901, 0.962]
const DOCK_TWINS := [&"foto_0", &"foto_1", &"foto_2"]
const DOCK_KEEPER := [&"cais_0", &"cais_1", &"cais_2"]
const TWINS_LENS := Vector2(0.489, 0.323)
const DOCK_BOARDS := Rect2(0.424, 0.652, 0.544, 0.049)
const DOCK_FRONT_POSTS := [Rect2(0.524, 0.481, 0.032, 0.227), Rect2(0.699, 0.520, 0.036, 0.182)]
const STATION_DOOR := Rect2(0.519, 0.648, 0.054, 0.202)
const TOWN_TINT := Color("ded0c9")
const STREET_TINT := Color("d0c2c2")
const MARKET_WINDOW := Rect2(0.708, 0.670, 0.122, 0.132)
const MARKET_MULLIONS := [0.000, 0.247, 0.498, 0.752, 1.000]
const COFFEE_POSES := [&"cafe_0", &"cafe_1", &"cafe_2"]
const SHERIFF_POSES := [&"xerife_0", &"xerife_1", &"xerife_2"]
const DEPUTY_POSES := [&"ajudante_0", &"ajudante_1", &"ajudante_2"]
const COFFEE_CUP: Array[Vector2] = [Vector2(0.835, 0.361), Vector2(0.703, 0.267), Vector2(0.853, 0.264)]
const FLASHLIGHT: Array[Vector2] = [Vector2(0.376, 0.751), Vector2(0.940, 0.424), Vector2(0.931, 0.246)]
const PANORAMA_TINT := Color("c4cbdc")
const GROVE_TINT := Color("dbd4ce")
const REAR_TREES := [
	[&"cedros_sombrios", 569.0, 232.0, Color("aab3ad")],
	[&"pinhal_seco", 1381.0, 250.0, Color("9fa8a3")],
]
const CABIN_X := 790.0
const CABIN_Y := FLOOR - 16.0
const CABIN_HEIGHT := 270.0
const TRACK_HEIGHT := 209.0
const TRACK_PERIOD := 489.0
const SOIL_PERIOD := 390.0
const TRAIL_BACK := 119.0
const TRAIL_ROWS := 12
const TRAIL_LIP := 24.0
const TRAIL_CONTACT_UV := 0.060
const TRAIL_LIP_UV := 0.117
const TRAIL_BACK_TINT := Color(0.70, 0.72, 0.71)
# Match the trail at the join after the backdrop has received the world tint.
const TRAIL_CONTACT_TINT := Color(0.622, 0.637, 0.656)
const TRAIL_LIP_TINT := Color(0.79, 0.77, 0.74)
const WINDOW_ANCHORS := [Vector2(0.285, 0.484), Vector2(0.605, 0.319), Vector2(0.457, 0.745)]
const LANTERN_ANCHOR := Vector2(0.799, 0.720)
const CORD_START := Vector2(0.406, 0.653)
const CORD_END := Vector2(0.748, 0.651)
const BUNTING_COLORS := [Color("b96245"), Color("dfab59"), Color("628e82"), Color("b97c99")]
const TWINS_ALERT_AT := 265.0
const TWINS_RUN_AT := 363.0
const TWINS_HIDE_AT := 775.0
const TWINS_STRIDE := [3, 4, 5, 4]
const TWINS_FRAMES := [&"dupla_0", &"dupla_1", &"dupla_2", &"dupla_3", &"dupla_4", &"dupla_5"]
# Horizontal sole positions relative to each frame's registration point and height.
const TWINS_SOLES := [
	[-0.315, -0.127, 0.122, 0.319],
	[-0.295, -0.119, 0.145, 0.340],
	[-0.377, -0.150, 0.079, 0.329],
	[-0.125, 0.355],
	[-0.351, 0.161],
	[-0.178, 0.397],
]
const MOTH_WINGS := [&"mariposa_0", &"mariposa_1"]
# Ground contacts in the painted forest. A station and its props share this map.
const TWINS_GROUND := Vector2(613.0, 553.0)
const WORKSHOP_GROUND := Vector2(1289.0, 556.0)
const COUNTER_GROUND := Vector2(1114.0, 631.0)
const ATTENDANT_GROUND := Vector2(1510.0, 543.0)
const MAP_GROUND := Vector2(1595.0, 530.0)
const FROG_GROUND := Vector2(2073.0, 571.0)
const EYE_STONE_GROUND := Vector2(705.0, 556.0)
const SPECIMEN_GROUND := Vector2(1722.0, 531.0)
const WATCHER_SPOT := Vector2(1905.0, 387.0)
# These smaller props sit on the top of the cutaway, before the drop.
const EDGE_PROPS := [
	[&"samambaias", -42.0, 21.0, 18.0, Color("c5ad8f")],
	[&"samambaias", 689.0, 21.0, 18.0, Color("a89770")],
	[&"rochas", 1246.0, 19.0, 13.0, Color("a89a7e")],
	[&"samambaias", 2140.0, 22.0, 14.0, Color("9e906b")],
	[&"samambaias", 2844.0, 22.0, 18.0, Color("9f8d6b")],
]

var clearing_backdrop: Texture2D
var east_backdrop: Texture2D
var meadow: Texture2D
var grove_art: ImageTexture
var town_art: Texture2D
var dock_bank: Texture2D
var track_material: CanvasTexture
var soil_material: CanvasTexture
var street_material: CanvasTexture
var bridge_material: CanvasTexture
var forest_material: CanvasTexture
var mist_texture: Texture2D
var trail_indices := PackedInt32Array()
var decorations: Dictionary = {}

func prepare_story() -> void:
	if clearing_backdrop != null:
		return
	clearing_backdrop = clearing_texture("panorama")
	east_backdrop = clearing_texture("panorama-leste")
	meadow = clearing_texture("clareira")
	grove_art = clearing_texture("bosque-enraizado")
	town_art = clearing_texture("rua-principal")
	dock_bank = clearing_texture("margem-cais")
	night_panorama = clearing_texture("floresta-noturna")
	prepare_night_machine(clearing_texture("maquina-do-vale"))
	prepare_lake()
	var track := clearing_texture("trilha").get_image()
	# The original sheet has a gray border before the first painted soil row.
	track_material = repeat_surface(track.get_region(Rect2i(0, 4, track.get_width(), track.get_height() - 4)))
	var grove := grove_art.get_image()
	soil_material = repeat_surface(grove.get_region(Rect2i(688, 448, 616, 116)))
	street_material = surfaces[&"rua"].duplicate() as CanvasTexture
	street_material.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var forest: Dictionary = regions[&"bosque"]
	forest_material = repeat_surface(forest.texture.get_image().get_region(Rect2i(forest.region)))
	var planks: Dictionary = regions[&"tabuas"]
	bridge_material = repeat_surface(planks.texture.get_image().get_region(Rect2i(planks.region)))
	bridge_material.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	# The last cedar overlaps the first roots in the town painting.
	var grove_right := grove.get_width() - 1
	for x in range(grove_right - 103, grove_right + 1):
		var opacity := 1.0 - smoothstep(grove_right - 103, grove_right, x)
		for y in range(grove.get_height()):
			var pixel := grove.get_pixel(x, y)
			grove.set_pixel(x, y, Color(pixel, pixel.a * opacity))
	grove_art.update(grove)
	mist_texture = make_mist_texture()
	for row in range(TRAIL_ROWS):
		var a := row * 2
		trail_indices.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	var sheets := {
		"casa": clearing_texture("cabana"),
		"props": clearing_texture("vegetacao"),
		"dupla": clearing_texture("dupla"),
		"equipe": clearing_texture("equipe"),
		"curiosidades": clearing_texture("curiosidades"),
		"trilha_props": clearing_texture("trilha_props"),
		"mistérios": clearing_texture("misterios"),
		"cidade_props": clearing_texture("cidade-props"),
		"cidade_moradores": clearing_texture("cidade-moradores"),
		"cidade_passeio": clearing_texture("cidade-passeio"),
		"elenco_cais": clearing_texture("elenco-cais"),
		"fauna_lago": clearing_texture("fauna-lago"),
		"serpente_lago": clearing_texture("serpente-lago"),
		"ilhas_lago": clearing_texture("ilhas-lago"),
		"pescadores_lago": clearing_texture("pescadores-lago"),
		"floresta_props": clearing_texture("floresta-props"),
		"floresta_gnomos_urso": clearing_texture("floresta-gnomos-urso"),
		"floresta_formas_voo": clearing_texture("floresta-formas-voo"),
		"floresta_lendas": clearing_texture("floresta-lendas"),
		"vale_convidados": clearing_texture("vale-convidados"),
		"vale_vultos": clearing_texture("vale-vultos"),
		"lago_distante": clearing_texture("lago-distante"),
	}
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CLEARING_ART + "atlas.json"))
	for key in layout:
		var cell: Array = layout[key]
		decorations[StringName(key)] = {
			"texture": sheets[cell[0]],
			"region": Rect2(cell[1], cell[2], cell[3], cell[4]),
			"base": float(cell[5]),
			"pivot_x": float(cell[6]) if cell.size() > 6 else 0.5,
			"height_scale": float(cell[4]) / float(cell[7]) if cell.size() > 7 else 1.0,
		}

func clearing_texture(name: String) -> ImageTexture:
	var image := Image.new()
	var path := CLEARING_ART + name + ".webp"
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		push_error("Arte da clareira ausente: " + path)
		return null
	return ImageTexture.create_from_image(image)

func make_mist_texture() -> Texture2D:
	const WIDTH := 256
	const HEIGHT := 80
	var noise := FastNoiseLite.new()
	noise.seed = 1879
	noise.frequency = 0.027
	noise.fractal_octaves = 4
	var image := Image.create_empty(WIDTH, HEIGHT, false, Image.FORMAT_RGBA8)
	for y in range(HEIGHT):
		var v := float(y) / (HEIGHT - 1)
		for x in range(WIDTH):
			var u := float(x) / (WIDTH - 1)
			var billow := noise.get_noise_2d(x * 0.65, y * 0.91)
			var curl := noise.get_noise_2d(x * 1.74 + 147.0, y * 2.07 + 263.0)
			var center := 0.49 + billow * 0.27 + sin(u * TAU * 1.75) * 0.095
			var envelope := smoothstep(0.0, 0.17, u) * (1.0 - smoothstep(0.82, 1.0, u))
			var vertical_fade := smoothstep(0.0, 0.12, v) * (1.0 - smoothstep(0.88, 1.0, v))
			var density := smoothstep(-0.43, 0.36, billow * 0.73 + curl * 0.27)
			var radius := lerpf(0.25, 0.43, density)
			var thickness := 1.0 - smoothstep(0.037, radius, absf(v - center))
			var shade := 0.76 + 0.24 * smoothstep(-0.40, 0.42, curl + (0.48 - v) * 0.46)
			var alpha := envelope * vertical_fade * thickness * lerpf(0.34, 0.99, density)
			image.set_pixel(x, y, Color(shade, shade, shade, alpha))
	return ImageTexture.create_from_image(image)

func paint(canvas: Node2D, run: HordeRun, time: float, view: Rect2, left: float, right: float,
		paint_exit := Callable()) -> void:
	if not story_scenery(run):
		super.paint(canvas, run, time, view, left, right, paint_exit)
		return
	var clip := band(view, left, right)
	if not clip.has_area():
		return
	var route := journey_bounds(run, right)
	var travel := float(run.world_px) - route.x
	var meters := travel / 30.0
	var clock: float = run.elapsed
	var size := clearing_backdrop.get_size() * (720.0 / 768.0)
	var backdrop := Rect2(Vector2(-76.0 - travel * FAR_SCROLL, -81.0), size)
	var dusk := smoothstep(LAKE_END, 1.0, travel / route.y)
	var sky_tint := PANORAMA_TINT.lerp(Color("8494be"), dusk * 0.63)
	draw_clipped(canvas, clearing_backdrop, backdrop, clip,
		Rect2(Vector2.ZERO, clearing_backdrop.get_size()), sky_tint)
	var east := Rect2(Vector2(backdrop.end.x, backdrop.position.y), east_backdrop.get_size() * (720.0 / 768.0))
	draw_clipped(canvas, east_backdrop, east, clip, Rect2(Vector2.ZERO, east_backdrop.get_size()), sky_tint)
	for ridge in RIDGES:
		if float(ridge[1]) > LAKE_END:
			paint_site(canvas, ridge, clip, travel, route.y, RIDGE_RATE)
	var clearing := Rect2(-154.0 - travel * MEADOW_SCROLL, FLOOR - 175.0, 2860.0, 188.0)
	draw_clipped(canvas, meadow, clearing, clip, Rect2(Vector2.ZERO, meadow.get_size()), Color("b6babc"))
	for tree in REAR_TREES:
		var base := Vector2(float(tree[1]) - travel * MEADOW_SCROLL, FLOOR - 141.0)
		paint_detail(canvas, tree[0], base, tree[2], clip, tree[3], 0.0, false)
	paint_mist_band(canvas, clip, travel * 0.45 - time * 23.0, time, FLOOR - 147.0,
		Vector2(1130, 247), Color(0.31, 0.33, 0.40, 0.88))
	var tower := Vector2(1086.0 - travel * MEADOW_SCROLL, FLOOR - 154.0)
	paint_detail(canvas, &"caixa_dagua", tower, 182.0, clip, Color("b0aaa6"))
	var hillside := Vector2(1920.0 - travel * MEADOW_SCROLL, FLOOR - 159.0)
	paint_detail(canvas, &"casas_encosta", hillside, 251.0, clip, Color("aeb3b3"), 0.0, false)
	paint_mist_band(canvas, clip, travel * 0.46 + time * 14.0 - 381.0, time, FLOOR - 132.0,
		Vector2(870, 142), Color(0.67, 0.57, 0.53, 0.69))
	var span := visible_ground(run, view.position.x, view.end.x)
	var bridge_x := HordeRun.ANCHOR + route.y * LAKE_START - travel
	var coast_x := HordeRun.ANCHOR + route.y * LAKE_END - travel
	var onto_bridge := Vector2.ONE * bridge_x + BRIDGE_ENTRY
	var from_bridge := Vector2.ONE * coast_x + BRIDGE_EXIT
	paint_trail_back(canvas, run, band(clip, clip.position.x, onto_bridge.y))
	paint_canyon_lake(canvas, clip, travel, route.y, clock, decorations)
	paint_lake_mist(canvas, clip, travel, route.y, clock)
	paint_bank(canvas, clip, travel, route.y, &"bosque")
	paint_night_background(canvas, clip, travel, route.y, decorations)
	var charged := StoryBook.tally(run, run.story_course) >= int(run.story_course.target)
	paint_night_machine(canvas, clip, travel, route.y, clock, charged, mist_texture)
	var dock_foot := Vector2(screen_x(travel, route.y, DOCK_ROUTE, LANDMARK_RATE), FLOOR - DOCK_HEIGHT_ABOVE_TRACK)
	var dock := sprite_box(regions[&"cais"], dock_foot, DOCK_HEIGHT)
	paint_dock_bank(canvas, dock, clip)
	paint_street_and_bridge_surface(canvas, run, clip, span, onto_bridge, from_bridge)
	var town := town_box(travel)
	var market_clock := fposmod(clock + 2.75, 4.15)
	if town.intersects(clip):
		draw_clipped(canvas, town_art, town, clip, Rect2(Vector2.ZERO, town_art.get_size()), TOWN_TINT)
		paint_town_lights(canvas, town, clip, clock, market_clock)
		paint_town_hauntings(canvas, clip, town, meters, clock, decorations)
		if paint_exit.is_valid():
			paint_exit.call(canvas, MonsterCatalog.VALE_ANOMALIAS, 2, clip)
	var grove := GROVE_BOUNDS
	grove.position.x -= travel * CABIN_SCROLL
	paint_grove(canvas, grove, clip)
	var trail_haze := 1.0 - smoothstep(LAKE_START - 0.066, LAKE_START + 0.042, travel / route.y)
	if trail_haze > 0.01:
		paint_mist_band(canvas, clip, travel * 0.68 - clock * 21.0 + 94.0, clock, FLOOR - 53.0,
			Vector2(990, 88), Color(0.63, 0.52, 0.43, 0.37 * trail_haze))
	paint_hidden_details(canvas, grove, clip, clock)
	paint_moth(canvas, travel, clip, clock)
	paint_canopy_light(canvas, grove_point(grove, TWINS_GROUND + Vector2(37.0, 8.0)), 0.73, clip, clock)
	paint_canopy_light(canvas, grove_point(grove, ATTENDANT_GROUND + Vector2(24.0, -2.0)), 0.78, clip, clock + 2.1)
	paint_twins(canvas, grove, travel, clip, clock)
	paint_attendant(canvas, grove, travel, clip)
	paint_stump_frog(canvas, grove, travel, clip)
	paint_workbench(canvas, grove, clip, clock)
	paint_workshop_surprise(canvas, clip, grove_point(grove, WORKSHOP_GROUND),
		grove_point(grove, Vector2(1384.0, 595.0)), meters, clock, decorations, mist_texture)
	paint_cabin(canvas, travel, clip, time)
	paint_ticket_seller(canvas, grove, travel, clip, clock)
	if town.intersects(clip):
		paint_town_details(canvas, town, clip, clock, market_clock)
		paint_town_guests(canvas, clip, town, meters, clock, decorations)
	paint_dock_cabin(canvas, dock, clip, clock, travel / route.y)
	for place in LANDMARKS:
		if place[0] == &"cais" or float(place[1]) <= LAKE_START or float(place[1]) >= float(WOODS[1]):
			continue
		var box := paint_site(canvas, place, clip, travel, route.y, LANDMARK_RATE)
		if box.intersects(clip):
			paint_window_lights(canvas, place[0], box, clip, time)
	paint_night_clearings(canvas, clip, travel, route.y, clock, decorations, mist_texture)
	if paint_exit.is_valid():
		paint_exit.call(canvas, MonsterCatalog.VALE_ANOMALIAS, 3, clip)
	paint_bridge_approach(canvas, bridge_x, clip, clock)
	paint_clearing_air(canvas, travel, clip, time)

func paint_story_manifestation(canvas: Node2D, run: HordeRun, clip: Rect2) -> void:
	if not story_scenery(run) or not clip.has_area():
		return
	var route := journey_bounds(run, clip.end.x)
	paint_bill_manifestation(canvas, clip, float(run.world_px) - route.x, route.y, float(run.elapsed))

func play_story_cues(audio: HordeSound, previous: float, run: HordeRun) -> void:
	var finish := float(run.story_course.meters)
	for cue: Array in [
		[34.0, "explosion", -23.0], [110.0, "space_discovery", -24.0],
		[127.0, "glass_break", -23.0], [finish * lerpf(BILL_BEGIN, BILL_END, 0.23), "space_discovery", -14.0],
		[finish * lerpf(BILL_BEGIN, BILL_END, 0.41), "transform_mask", -16.0],
	]:
		var threshold := float(cue[0]) * 30.0
		if previous < threshold and float(run.world_px) >= threshold:
			audio.play(cue[1], cue[2])

func paint_dock_bank(canvas: Node2D, dock: Rect2, clip: Rect2) -> void:
	# The bank overlaps the town's last wall behind the cabin and tapers before the outer pilings.
	var bank := Rect2(dock.position.x - 176.0, dock.end.y - 93.0, 382.0, 98.0)
	if not bank.intersects(clip):
		return
	light(canvas, bank.get_center() + Vector2(23.0, 29.0), Vector2(345.0, 24.0),
		Color(0.15, 0.23, 0.25, 0.44), clip)
	draw_clipped(canvas, dock_bank, bank, clip, Rect2(Vector2.ZERO, dock_bank.get_size()), Color("beb2a7"))

func paint_dock_cabin(canvas: Node2D, dock: Rect2, clip: Rect2, time: float, progress: float) -> void:
	if not dock.grow(24.0).intersects(clip):
		return
	var art: Dictionary = regions[&"cais"]
	var foundation := dock.position + dock.size * Vector2(0.325, 0.931)
	light(canvas, foundation, Vector2(dock.size.x * 0.60, 21.0), Color(0.17, 0.13, 0.118, 0.62), clip)
	var water_y := dock.position.y + dock.size.y * 0.873 + 0.9 * sin(time * 2.55)
	var shore_x := dock.position.x + dock.size.x * DOCK_LAND_END
	var upper := Rect2(dock.position, Vector2(dock.size.x, water_y - dock.position.y))
	var lower := clip.intersection(Rect2(dock.position.x, water_y, dock.size.x, dock.end.y - water_y))
	draw_clipped(canvas, art.texture, dock, clip.intersection(upper), art.region, Color("e8cdc0"))
	draw_clipped(canvas, art.texture, dock, band(lower, dock.position.x, shore_x), art.region, Color("e8cdc0"))
	draw_clipped(canvas, art.texture, dock, band(lower, shore_x, dock.end.x), art.region, Color(0.49, 0.72, 0.74, 0.40))
	paint_window_lights(canvas, &"cais", dock, clip, time)
	for pile: float in DOCK_PILES:
		var waterline := Vector2(dock.position.x + dock.size.x * pile, water_y)
		var swell := sin(time * 3.02 + pile * 31.0)
		light(canvas, waterline + Vector2(swell * 1.2, 7.0), Vector2(14.0, 21.0),
			Color(0.10, 0.26, 0.30, 0.49), clip)
		light(canvas, waterline + Vector2(swell * 1.5, 0.5), Vector2(30.0 + swell * 4.0, 3.6),
			Color(0.63, 0.87, 0.87, 0.42 + 0.07 * swell), clip)
		light(canvas, waterline + Vector2(5.0, 4.0 + swell), Vector2(21.0, 2.5),
			Color(0.58, 0.86, 0.90, 0.19), clip)
	paint_dock_visitors(canvas, dock, clip, time, progress)
	for post: Rect2 in DOCK_FRONT_POSTS:
		var near_post := Rect2(dock.position + dock.size * post.position, dock.size * post.size)
		draw_clipped(canvas, art.texture, dock, clip.intersection(near_post), art.region, Color("e8cdc0"))

func paint_lake_mist(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float) -> void:
	# Follow the western bank, where the two painted hillsides overlap.
	var edge := canyon_edges(travel, length, 0.035).x
	var drift := sin(time * 0.81) * 49.0
	var source := Rect2(Vector2.ZERO, mist_texture.get_size())
	var veil := Rect2(edge - 315.0 + drift, LAKE_HORIZON - 87.0, 774.0, 150.0)
	draw_clipped(canvas, mist_texture, veil, clip, source, Color(0.64, 0.72, 0.78, 0.56))
	veil = Rect2(edge - 139.0 - drift * 0.59, LAKE_HORIZON - 6.0, 436.0, 107.0)
	draw_clipped(canvas, mist_texture, veil, clip, source, Color(0.61, 0.77, 0.81, 0.39))

func paint_dock_visitors(canvas: Node2D, dock: Rect2, clip: Rect2, time: float, progress: float) -> void:
	var deck := clip.intersection(Rect2(dock.position + dock.size * DOCK_BOARDS.position, dock.size * DOCK_BOARDS.size))
	var keeper_foot := dock.position + dock.size * Vector2(0.491, 0.674)
	var rope := fposmod(time * 0.86, 1.0)
	var keeper_pose := 2 if progress > 0.545 and progress < 0.653 else (1 if rope > 0.48 else 0)
	paint_boot_shadows(canvas, keeper_foot, 78.0, [-0.095, 0.096], 0.125, deck)
	paint_detail(canvas, DOCK_KEEPER[keeper_pose], keeper_foot, 78.0, clip, Color("dcc2ad"), 0.0, false)

	var twins_foot := dock.position + dock.size * Vector2(0.802, 0.687)
	var twins_pose := 0 if progress < 0.532 else (1 if progress < 0.620 else 2)
	paint_boot_shadows(canvas, twins_foot, 61.0, [-0.314, -0.118, 0.117, 0.316], 0.105, deck)
	var twins := paint_detail(canvas, DOCK_TWINS[twins_pose], twins_foot, 61.0, clip, Color("e6c6ab"), 0.0, false)
	if twins_pose != 1 or not twins.intersects(clip):
		return
	var flash_age := minf(absf(progress - 0.563), absf(progress - 0.608))
	var flash := 1.0 - smoothstep(0.0007, 0.0035, flash_age)
	if flash <= 0.0:
		return
	var lens := twins.position + twins.size * TWINS_LENS
	light(canvas, lens, Vector2(42.0, 33.0), Color(1.0, 0.94, 0.66, flash), clip)
	light(canvas, lens - Vector2(0.0, 0.5), Vector2(10.0, 13.0), Color(1.0, 1.0, 0.94, flash), clip)
	light(canvas, lens + Vector2(83.0, 17.0), Vector2(170.0, 48.0), Color(0.95, 0.91, 0.63, flash * 0.26), clip)

func story_scenery(run: HordeRun) -> bool:
	return run.is_story_course() and run.area() == MonsterCatalog.VALE_ANOMALIAS

func town_box(travel: float) -> Rect2:
	var box := TOWN_BOUNDS
	box.position.x -= travel * CABIN_SCROLL
	return box

func town_point(town: Rect2, at: Vector2) -> Vector2:
	return town.position + town.size * at

func paint_town_lights(canvas: Node2D, town: Rect2, clip: Rect2, time: float, market_clock: float) -> void:
	var beacon := town_point(town, Vector2(0.529, 0.019))
	var flash := smoothstep(0.74, 0.98, sin(time * TAU * 0.81))
	light(canvas, beacon, Vector2(62.0, 59.0), Color(1.0, 0.27, 0.19, flash * 0.68), clip)
	if flash > 0.01 and clip.has_point(beacon):
		canvas.draw_circle(beacon, 2.0, Color(1.0, 0.74, 0.58, flash), true, -1.0, true)
	for anchor: Vector2 in [Vector2(0.349, 0.687), Vector2(0.505, 0.654), Vector2(0.595, 0.654)]:
		var source := town.position + town.size * anchor
		var strength := 0.45 + 0.06 * sin(time * 7.2 + anchor.x * 20.0)
		light(canvas, source, Vector2(58.0, 48.0), Color(1.0, 0.61, 0.29, strength), clip)
		light(canvas, Vector2(source.x + 11.0, FLOOR - 19.0), Vector2(97.0, 24.0),
			Color(0.98, 0.65, 0.30, strength * 0.43), clip)

	var window := Rect2(town_point(town, MARKET_WINDOW.position), town.size * MARKET_WINDOW.size)
	var window_clip := clip.intersection(window)
	if not window_clip.has_area():
		return
	var ghost := smoothstep(1.16, 1.51, market_clock) * (1.0 - smoothstep(2.42, 2.76, market_clock))
	if ghost < 0.01:
		return
	var center := window.position + window.size * Vector2(0.55, 0.57)
	var drift := smoothstep(1.35, 2.71, market_clock)
	var figure := window.position + window.size * Vector2(lerpf(0.17, 0.84, drift), 0.48)
	# Keep the original wooden frames in front of the apparition.
	for i in range(MARKET_MULLIONS.size() - 1):
		var pane := band(window_clip, window.position.x + window.size.x * MARKET_MULLIONS[i] + 3.0,
			window.position.x + window.size.x * MARKET_MULLIONS[i + 1] - 3.0)
		light(canvas, center, window.size * Vector2(1.12, 0.98), Color(0.34, 0.73, 0.60, 0.67 * ghost), pane)
		light(canvas, figure + Vector2(0.0, 18.0), Vector2(60.0, 79.0), Color(0.033, 0.068, 0.067, ghost), pane)
		light(canvas, figure - Vector2(0.0, 8.0), Vector2(34.0, 39.0), Color(0.026, 0.045, 0.045, ghost), pane)
		for side in [-1.0, 1.0]:
			light(canvas, figure + Vector2(side * 5.4, -8.0), Vector2(8.0, 4.0),
				Color(0.81, 0.97, 0.57, ghost * 0.94), pane)

func paint_town_details(canvas: Node2D, town: Rect2, clip: Rect2, time: float, market_clock: float) -> void:
	var statue := town_point(town, Vector2(0.424, 0.932))
	paint_detail(canvas, &"monumento", statue, 145.0, clip, Color("c8bba2"))
	var lamp := town_point(town, Vector2(0.682, 0.938))
	var lamp_box := paint_detail(canvas, &"poste_calcada", lamp, 175.0, clip, Color("cbb8a6"))
	var bulb := lamp_box.position + lamp_box.size * Vector2(0.749, 0.255)
	var trouble := smoothstep(1.76, 1.92, market_clock) * (1.0 - smoothstep(2.51, 2.73, market_clock))
	var flicker := 1.0 - trouble * (0.40 + 0.54 * smoothstep(-0.08, 0.47, sin(time * 34.0)))
	var shine := (0.62 + 0.075 * sin(time * 7.2)) * flicker
	light(canvas, bulb, Vector2(119.0, 123.0), Color(1.0, 0.67, 0.27, shine * 0.66), clip)
	light(canvas, bulb, Vector2(29.0, 35.0), Color(1.0, 0.77, 0.34, shine), clip)
	light(canvas, lamp + Vector2(23.0, 1.0), Vector2(145.0, 27.0), Color(1.0, 0.67, 0.24, shine * 0.45), clip)
	var counter := town_point(town, Vector2(0.310, 0.791))
	var radio := paint_detail(canvas, &"radio_retro", counter, 14.0, clip, Color("d0a975"), 0.0, false)
	light(canvas, radio.get_center(), Vector2(15.0, 10.0), Color(1.0, 0.69, 0.28, 0.31), clip)
	paint_town_residents(canvas, town, clip, time, market_clock)

func paint_town_residents(canvas: Node2D, town: Rect2, clip: Rect2, time: float, market_clock: float) -> void:
	var cafe_foot := town_point(town, Vector2(0.270, 0.940))
	var sip := fposmod(time + 3.42, 3.75)
	var cafe_pose := 1 if sip > 1.12 and sip < 2.03 else (2 if sip >= 2.03 and sip < 2.82 else 0)
	var cafe := paint_town_resident(canvas, COFFEE_POSES[cafe_pose], cafe_foot, 104.0, clip, Color("e7c9ab"))
	if cafe.intersects(clip):
		var cup := cafe.position + cafe.size * COFFEE_CUP[cafe_pose]
		for i in range(3):
			var drift := fposmod(time * 0.83 + float(i) / 3.0, 1.0)
			var wisp := cup + Vector2(sin(time * 3.8 + i) * 2.5, -drift * 18.0)
			light(canvas, wisp, Vector2(7.0, 9.0) * (0.6 + drift), Color(0.94, 0.84, 0.70, 0.49 * sin(drift * PI)), clip)

	var sheriff_pose := 0 if market_clock < 1.05 or market_clock > 3.43 else (1 if market_clock < 2.36 else 2)
	var sheriff_foot := town_point(town, Vector2(0.618, 0.935))
	var sheriff := sprite_box(decorations[SHERIFF_POSES[sheriff_pose]], sheriff_foot, 115.0)
	if sheriff.intersects(clip):
		var torch := sheriff.position + sheriff.size * FLASHLIGHT[sheriff_pose]
		if sheriff_pose != 0:
			var direction := Vector2(133.0, -25.0 if sheriff_pose == 2 else 8.0)
			var point := torch + direction
			var beam := PackedVector2Array([torch, point - Vector2(0.0, 25.0), point, point + Vector2(0.0, 25.0)])
			var beam_colors := PackedColorArray([Color(1.0, 0.86, 0.49, 0.33), Color(1.0, 0.83, 0.43, 0.0),
				Color(1.0, 0.83, 0.43, 0.16), Color(1.0, 0.83, 0.43, 0.0)])
			canvas.draw_polygon(beam, beam_colors)
			light(canvas, point, Vector2(75.0, 62.0), Color(1.0, 0.82, 0.43, 0.18), clip)
		paint_town_resident(canvas, SHERIFF_POSES[sheriff_pose], sheriff_foot, 115.0, clip, Color("e2c9b1"))
		light(canvas, torch, Vector2(25.0, 24.0), Color(1.0, 0.86, 0.57, 0.53), clip)

	var deputy_pose := 0 if market_clock < 1.72 or market_clock > 3.70 else (1 if market_clock < 2.27 else 2)
	var deputy_foot := town_point(town, Vector2(0.847, 0.929))
	paint_town_resident(canvas, DEPUTY_POSES[deputy_pose], deputy_foot, 111.0, clip, Color("dcc4a8"))

func paint_town_resident(canvas: Node2D, frame: StringName, foot: Vector2, height: float, clip: Rect2,
		tint: Color) -> Rect2:
	var asset: Dictionary = decorations[frame]
	var box := sprite_box(asset, foot, height)
	if box.intersects(clip):
		paint_boot_shadows(canvas, foot, height, [-0.12, 0.12], 0.184, clip)
		draw_clipped(canvas, asset.texture, box, clip, asset.region, tint)
	return box

func paint_bridge_approach(canvas: Node2D, bridge_x: float, clip: Rect2, time: float) -> void:
	if bridge_x < clip.position.x - 455.0 or bridge_x > clip.end.x:
		return
	var ramp := Vector2(bridge_x + 194.0, FLOOR - 41.0)
	paint_detail(canvas, &"mureta_ponte", ramp, 61.0, clip, Color("b1a395"))
	var sign := Vector2(bridge_x + 379.0, FLOOR - 44.0)
	paint_detail(canvas, &"placa_peixe", sign, 91.0, clip, Color("c6b4a0"))
	var mist := Rect2(bridge_x - 161.0 + sin(time * 0.71) * 31.0, FLOOR - 101.0, 672.0, 104.0)
	draw_clipped(canvas, mist_texture, mist, clip, Rect2(Vector2.ZERO, mist_texture.get_size()),
		Color(0.51, 0.67, 0.68, 0.24))
	var eyes := ramp + Vector2(73.0, -12.0)
	var glimpse := smoothstep(0.38, 0.92, sin(time * 1.98)) * smoothstep(0.03, 0.10, absf(sin(time * 4.8)))
	for i in [-1.0, 1.0]:
		var at := eyes + Vector2(i * 7.8, i * 0.8)
		light(canvas, at, Vector2(14.0, 8.0), Color(0.58, 0.95, 0.73, 0.82 * glimpse), clip)

func paint_street_and_bridge_surface(canvas: Node2D, run: HordeRun, clip: Rect2, span: Vector2,
		onto_bridge: Vector2, from_bridge: Vector2) -> void:
	var paving := TOWN_PAVING + Vector2.ONE * (span.x - HordeRun.ANCHOR)
	var offset: float = run.world_px
	var start := maxf(clip.position.x, onto_bridge.x)
	var end := minf(clip.end.x, from_bridge.y)
	for section in bridge_sections(run, start, end, FLOOR):
		paint_road_top(canvas, band(clip, section.x, section.y), offset, bridge_material, BRIDGE_TILE_WIDTH,
			Vector2.ZERO, Vector2.ZERO, BRIDGE_TINT)
	start = maxf(clip.position.x, paving.x)
	end = minf(clip.end.x, onto_bridge.y)
	for section in bridge_sections(run, start, end, FLOOR):
		paint_road_top(canvas, band(clip, section.x, section.y), offset, street_material, STREET_TILE_WIDTH,
			paving, onto_bridge, STREET_TINT)
	# The forest texture covers the deck at the landing, matching the cutaway below.
	start = maxf(clip.position.x, from_bridge.x)
	var woods_tint := night_soil(HordeRun.ANCHOR - span.x, span.y - span.x)
	for section in bridge_sections(run, start, clip.end.x, FLOOR):
		paint_road_top(canvas, band(clip, section.x, section.y), offset, forest_material, FOREST_TILE_WIDTH,
			from_bridge, Vector2.ZERO, woods_tint, 0.124)

func paint_road_top(canvas: Node2D, clip: Rect2, offset: float, material: CanvasTexture, period: float,
		fade_in: Vector2, fade_out: Vector2, tint: Color, sample_depth := 0.54) -> void:
	const DEPTH := 56.0
	var apron := clip.intersection(Rect2(clip.position.x, FLOOR - DEPTH, clip.size.x, DEPTH))
	if not apron.has_area():
		return
	var columns := road_columns(apron, fade_in, fade_out)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	for row in range(7):
		var y := lerpf(apron.position.y, apron.end.y, float(row) / 6.0)
		var depth := clampf((FLOOR - y) / DEPTH, 0.0, 1.0)
		var shade := tint.darkened(depth * 0.23)
		for x in columns:
			points.append(Vector2(x, y))
			var opacity := fade_at(x, fade_in, fade_out) * (1.0 - smoothstep(0.69, 1.0, depth))
			colors.append(Color(shade, opacity))
			uv.append(Vector2((x + offset) / period, depth * sample_depth))
	draw_surface(canvas, columns.size(), points, colors, uv, material)

func road_columns(clip: Rect2, fade_in: Vector2, fade_out: Vector2) -> Array[float]:
	var columns: Array[float] = [clip.position.x, clip.end.x]
	for ramp: Vector2 in [fade_in, fade_out]:
		if ramp == Vector2.ZERO:
			continue
		for step in range(8):
			var x := lerpf(ramp.x, ramp.y, float(step) / 7.0)
			if x > clip.position.x and x < clip.end.x:
				columns.append(x)
	columns.sort()
	return columns

func grove_point(grove: Rect2, source: Vector2) -> Vector2:
	return grove.position + source * grove.size / grove_art.get_size()

func paint_grove(canvas: Node2D, grove: Rect2, clip: Rect2) -> void:
	const RIM_START := 0.80
	var core := Rect2(grove.position, Vector2(grove.size.x, grove.size.y * RIM_START))
	var source := Rect2(Vector2.ZERO, grove_art.get_size() * Vector2(1.0, RIM_START))
	draw_clipped(canvas, grove_art, core, clip, source, GROVE_TINT)
	var rim := Rect2(grove.position + Vector2(0.0, core.size.y),
		Vector2(grove.size.x, grove.size.y - core.size.y))
	paint_grove_patch(canvas, grove, rim, clip, 1.0, 0.0)

func paint_grove_patch(canvas: Node2D, grove: Rect2, patch: Rect2, clip: Rect2,
		top_alpha: float, bottom_alpha: float) -> void:
	var visible := patch.intersection(grove).intersection(clip)
	if not visible.has_area():
		return
	var start := (visible.position - grove.position) / grove.size
	var end := (visible.end - grove.position) / grove.size
	var top := Color(GROVE_TINT, lerpf(top_alpha, bottom_alpha,
		(visible.position.y - patch.position.y) / patch.size.y))
	var bottom := Color(GROVE_TINT, lerpf(top_alpha, bottom_alpha,
		(visible.end.y - patch.position.y) / patch.size.y))
	var points := PackedVector2Array([visible.position, Vector2(visible.end.x, visible.position.y), visible.end,
		Vector2(visible.position.x, visible.end.y)])
	var uvs := PackedVector2Array([start, Vector2(end.x, start.y), end, Vector2(start.x, end.y)])
	canvas.draw_polygon(points, PackedColorArray([top, top, bottom, bottom]), uvs, grove_art)

func paint_root_contact(canvas: Node2D, grove: Rect2, foot: Vector2, width: float, clip: Rect2) -> void:
	# Bring the actual leaf litter in front of the lowest part of the shoes.
	var patch := Rect2(foot.x - width * 0.5, foot.y - 3.0, width, 7.0)
	paint_grove_patch(canvas, grove, patch, clip, 0.0, 0.58)

func paint_hidden_details(canvas: Node2D, grove: Rect2, clip: Rect2, time: float) -> void:
	var stone := grove_point(grove, EYE_STONE_GROUND)
	var stone_box := paint_detail(canvas, &"pedra_olho", stone, 38.0, clip, Color("d6cbb0"))
	paint_root_contact(canvas, grove, stone, stone_box.size.x, clip)
	var seal := stone_box.position + stone_box.size * Vector2(0.55, 0.40)
	var rune_pulse := 0.11 + 0.13 * smoothstep(0.05, 0.94, sin(time * 4.1))
	light(canvas, seal, Vector2(22.0, 13.0), Color(0.92, 0.69, 0.42, rune_pulse), clip)

	var box_foot := grove_point(grove, SPECIMEN_GROUND)
	var specimen := paint_detail(canvas, &"frasco_vagalume", box_foot, 43.0, clip, Color("c7c2ad"))
	paint_root_contact(canvas, grove, box_foot, specimen.size.x, clip)
	var firefly := specimen.position + specimen.size * Vector2(0.49, 0.36)
	var pulse := 0.24 + 0.12 * sin(time * 8.1) + 0.06 * sin(time * 14.2)
	light(canvas, firefly, Vector2(30.0, 27.0), Color(0.51, 0.94, 0.73, pulse), clip)
	light(canvas, box_foot + Vector2(2.0, 1.0), Vector2(49.0, 13.0), Color(0.49, 0.79, 0.52, pulse * 0.44), clip)

	var watcher := grove_point(grove, WATCHER_SPOT)
	var visibility := smoothstep(4.88, 5.14, time) * (1.0 - smoothstep(5.82, 6.0, time))
	visibility *= smoothstep(0.015, 0.085, absf(time - 5.54))
	if visibility <= 0.001 or not clip.has_point(watcher):
		return
	light(canvas, watcher, Vector2(52.0, 34.0), Color(0.08, 0.091, 0.074, 0.73), clip)
	for side in [-1.0, 1.0]:
		var eye := watcher + Vector2(side * 6.4, side * 0.8)
		light(canvas, eye, Vector2(15.0, 10.0), Color(0.82, 0.82, 0.39, visibility * 0.35), clip)
		if clip.has_point(eye):
			canvas.draw_circle(eye, 1.55, Color(0.92, 0.86, 0.46, visibility * 0.85), true, -1.0, true)

func paint_canopy_light(canvas: Node2D, foot: Vector2, scale: float, clip: Rect2, time: float) -> void:
	if not clip.grow(160.0).has_point(foot):
		return
	var pulse := 0.16 + 0.045 * sin(time * 1.1)
	var beam_size := Vector2(91.0, 338.0) * scale
	var origin := foot + Vector2(34.0, -105.0) * scale
	canvas.draw_set_transform(origin, 0.31)
	canvas.draw_texture_rect(glow, Rect2(-beam_size * 0.5, beam_size), false, Color(1.0, 0.83, 0.51, pulse))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	light(canvas, foot, Vector2(126.0, 34.0) * scale, Color(1.0, 0.80, 0.47, pulse * 0.95), clip)
	for index in range(5):
		var phase := fposmod(time * 0.31 + index * 0.217, 1.0)
		var at := foot + Vector2(7.0 + phase * 75.0 + sin(time * 1.2 + index * 3.0) * 17.0,
			-28.0 - 112.0 * phase) * scale
		if clip.has_point(at):
			var opacity := sin(phase * PI) * 0.49
			canvas.draw_circle(at, 1.1, Color(1.0, 0.87, 0.59, opacity), true, -1.0, true)

func paint_detail(canvas: Node2D, frame: StringName, foot: Vector2, height: float, clip: Rect2,
		tint := Color.WHITE, lift := 0.0, grounded := true) -> Rect2:
	var asset: Dictionary = decorations[frame]
	var box := sprite_box(asset, foot - Vector2(0, lift), height * float(asset.height_scale))
	box.position.x += (0.5 - float(asset.pivot_x)) * box.size.x
	if box.intersects(clip):
		if grounded:
			paint_contact_shadow(canvas, foot, box.size.x, clip)
		draw_clipped(canvas, asset.texture, box, clip, asset.region, tint)
	return box

func paint_twins(canvas: Node2D, grove: Rect2, travel: float, clip: Rect2, time: float) -> void:
	if travel >= TWINS_HIDE_AT:
		return
	var dash := maxf(0.0, travel - TWINS_RUN_AT)
	var approach := smoothstep(0.0, 205.0, dash)
	var foot := grove_point(grove, TWINS_GROUND + Vector2(dash * 0.78, 78.0 * approach))
	var frame := 0
	var lift := 0.0
	if dash > 0.0:
		# The path descends to the cabin's side wall before the actors pass behind it.
		frame = TWINS_STRIDE[floori(dash / 25.0) % TWINS_STRIDE.size()]
		lift = 1.6 * absf(sin(dash * TAU / 100.0))
	elif travel >= TWINS_ALERT_AT:
		frame = 2
	elif fposmod(time, 1.24) > 0.42:
		frame = 1
	var height := lerpf(76.0, 81.0, approach)
	paint_boot_shadows(canvas, foot, height, TWINS_SOLES[frame], 0.14, clip)
	if dash > 0.0:
		paint_running_dust(canvas, foot, dash, clip)
	paint_detail(canvas, TWINS_FRAMES[frame], foot, height, clip, Color("ebd4ae"), lift, false)
	paint_root_contact(canvas, grove, foot, height * 0.81, clip)
	if travel < TWINS_ALERT_AT:
		var pages := foot + Vector2(-0.09, -0.49) * height
		var glow_strength := 0.24 + 0.11 * sin(time * 6.0)
		light(canvas, pages, Vector2(39.0, 28.0), Color(1.0, 0.79, 0.35, glow_strength), clip)

func paint_running_dust(canvas: Node2D, foot: Vector2, dash: float, clip: Rect2) -> void:
	var step := fposmod(dash, 52.0) / 52.0
	for index in range(3):
		var age := step + index * 0.18
		if age < 1.0:
			var dust := foot - Vector2(24.0 + age * 40.0 + index * 7.0, age * 6.0)
			light(canvas, dust, Vector2(10.0 + age * 15.0, 4.0 + age * 5.0),
				Color(0.90, 0.70, 0.44, (1.0 - age) * 0.31), clip)

func paint_ticket_seller(canvas: Node2D, grove: Rect2, travel: float, clip: Rect2, time: float) -> void:
	var foot := grove_point(grove, COUNTER_GROUND)
	var gesture := fposmod(time + 0.04, 2.28)
	var pose := &"tio_1" if gesture >= 0.52 and gesture < 1.36 else &"tio_0"
	if travel >= 688.0 and travel < 828.0:
		pose = &"tio_2"
	paint_boot_shadows(canvas, foot, 105.0, [-0.15, 0.14], 0.22, clip)
	paint_detail(canvas, pose, foot, 105.0, clip, Color("efcfaa"), 0.0, false)
	var counter := foot + Vector2(5.0, 8.0)
	var box := paint_detail(canvas, &"balcao", counter, 55.0, clip, Color("e2c39f"))
	paint_root_contact(canvas, grove, counter, box.size.x, clip)

func paint_workbench(canvas: Node2D, grove: Rect2, clip: Rect2, time: float) -> void:
	var foot := grove_point(grove, WORKSHOP_GROUND)
	var gesture := fposmod(time + 0.23, 1.92)
	var kick := gesture >= 1.18 and gesture < 1.49
	var pose := &"mecanico_2" if kick else (&"mecanico_1" if gesture < 1.18 else &"mecanico_0")
	var bench_foot := foot + Vector2(27.0, 9.0)
	paint_detail(canvas, &"lenha", foot + Vector2(-63.0, -6.0), 28.0, clip, Color("c6af8d"))
	paint_boot_shadows(canvas, foot, 93.0, [-0.16, 0.16], 0.23, clip)
	paint_boot_shadows(canvas, bench_foot, 60.0, [-0.57, 0.56], 0.23, clip)
	paint_detail(canvas, pose, foot, 93.0, clip, Color("ebcdaa"), 0.0, false)
	paint_root_contact(canvas, grove, foot, 54.0, clip)
	var bench := paint_detail(canvas, &"bancada", bench_foot, 60.0, clip, Color("e5c8a3"), 0.0, false)
	paint_root_contact(canvas, grove, bench_foot, bench.size.x, clip)
	var bulb := bench.position + bench.size * Vector2(0.65, 0.075)
	light(canvas, bulb, Vector2(33.0, 33.0), Color(0.46, 0.94, 0.61, 0.26 + 0.08 * sin(time * 10.0)), clip)
	light(canvas, Vector2(bulb.x, bench_foot.y), Vector2(76.0, 21.0), Color(0.59, 0.75, 0.33, 0.17), clip)
	if kick:
		var age := (gesture - 1.18) / 0.31
		for index in range(5):
			var velocity := Vector2.from_angle(-PI + float(index) * PI / 4.0)
			var point := bulb + velocity * (5.0 + age * 21.0)
			if clip.has_point(point):
				canvas.draw_line(point, point + velocity * 3.7, Color(1.0, 0.85, 0.41, (1.0 - age) * 0.86), 1.4, true)

func paint_attendant(canvas: Node2D, grove: Rect2, travel: float, clip: Rect2) -> void:
	var foot := grove_point(grove, ATTENDANT_GROUND)
	var map_foot := grove_point(grove, MAP_GROUND)
	var map := paint_detail(canvas, &"mapa_trilha", map_foot, 96.0, clip, Color("dfc69d"))
	paint_root_contact(canvas, grove, map_foot, map.size.x, clip)
	var pose := &"atendente_0"
	if travel >= 1240.0 and travel < 1425.0:
		pose = &"atendente_1"
	elif travel >= 1515.0 and travel < 1705.0:
		pose = &"atendente_2"
	const HEIGHT := 84.0
	paint_boot_shadows(canvas, foot, HEIGHT, [-0.105, 0.105], 0.16, clip)
	paint_detail(canvas, pose, foot, HEIGHT, clip, Color("e5caa4"), 0.0, false)
	paint_root_contact(canvas, grove, foot, 37.0, clip)

func paint_moth(canvas: Node2D, travel: float, clip: Rect2, time: float) -> void:
	var point := Vector2(998.0 - travel * 0.40 + time * 29.0 + sin(time * 2.43) * 39.0,
		FLOOR - 222.0 + sin(time * 2.01) * 33.0)
	var frame: StringName = MOTH_WINGS[floori(time * 13.0) % MOTH_WINGS.size()]
	var pulse := 0.29 + 0.11 * sin(time * 6.7)
	light(canvas, point, Vector2(100.0, 79.0), Color(0.84, 1.0, 0.53, pulse), clip)
	paint_detail(canvas, frame, point, 39.0, clip, Color("efd8c4"), 0.0, false)

func paint_stump_frog(canvas: Node2D, grove: Rect2, travel: float, clip: Rect2) -> void:
	var escape := clampf((travel - 1182.0) / 555.0, 0.0, 1.0)
	var first_hop := smoothstep(0.03, 0.36, escape)
	var last_hop := smoothstep(0.53, 0.89, escape)
	var foot := grove_point(grove, FROG_GROUND - Vector2(60.0, 3.0) * (first_hop + last_hop))
	var hop := 22.0 * (sin(first_hop * PI) + sin(last_hop * PI))
	paint_detail(canvas, &"sapo", foot, 53.0, clip, Color("ddc398"), hop)
	paint_root_contact(canvas, grove, foot, 63.0, clip)

func paint_contact_shadow(canvas: Node2D, foot: Vector2, width: float, clip: Rect2) -> void:
	light(canvas, foot - Vector2(0, 2), Vector2(width * 1.09, clampf(width * 0.14, 8.0, 24.0)),
		Color(0.23, 0.14, 0.075, 0.60), clip)
	light(canvas, foot - Vector2(0, 1), Vector2(width * 0.72, clampf(width * 0.07, 5.0, 11.0)),
		Color(0.15, 0.086, 0.049, 0.63), clip)

func paint_boot_shadows(canvas: Node2D, foot: Vector2, height: float, soles: Array, width: float, clip: Rect2) -> void:
	if not clip.grow(height).has_point(foot):
		return
	for index: float in soles:
		var sole := foot + Vector2(index * height, 0.5)
		var length := width * height
		light(canvas, sole + Vector2(-5, 1.8), Vector2(length + 17.0, 12.0),
			Color(0.23, 0.15, 0.07, 0.66), clip)
		light(canvas, sole, Vector2(length + 2.0, 5.0),
			Color(0.16, 0.095, 0.052, 0.86), clip)

func paint_actor_contact(canvas: Node2D, run: HordeRun, foot: Vector2, surface_y: float, width: float,
		clip: Rect2) -> bool:
	if not story_scenery(run):
		return false
	if is_equal_approx(surface_y, run.ground_y(foot.x)) and not run.has_floor(foot.x):
		return true
	var gap := maxf(0.0, surface_y - foot.y)
	var grounded := 1.0 - smoothstep(3.0, 18.0, gap)
	var cast_scale := lerpf(1.0, 0.56, smoothstep(12.0, 225.0, gap))
	var contact := Vector2(foot.x, surface_y)
	light(canvas, contact + Vector2(-3.0, 1.2), Vector2(width + 11.0, 12.0) * cast_scale,
		Color(0.22, 0.136, 0.063, 0.64 * cast_scale), clip)
	if grounded > 0.0:
		light(canvas, contact - Vector2(0, 0.8), Vector2(width * 0.85, 5.0),
			Color(0.15, 0.092, 0.04, grounded * 0.83), clip)
	return true

func paint_mist_band(canvas: Node2D, clip: Rect2, scroll: float, time: float,
		y: float, size: Vector2, tint: Color) -> void:
	var space := size.x * 0.63
	var first := floori((clip.position.x + scroll - size.x) / space)
	var end := ceili((clip.end.x + scroll) / space) + 1
	var source := Rect2(Vector2.ZERO, mist_texture.get_size())
	for index in range(first, end):
		var phase := time * 0.47 + index * 2.27
		var x := index * space - scroll + sin(phase) * 24.0
		var billow := Rect2(Vector2(x, y - size.y * 0.5 + cos(phase * 0.8) * size.y * 0.15), size)
		var color := tint
		color.a *= 0.88 + 0.12 * sin(phase)
		draw_clipped(canvas, mist_texture, billow, clip, source, color)

func paint_cabin(canvas: Node2D, travel: float, clip: Rect2, time: float) -> void:
	var foot := Vector2(CABIN_X - travel * CABIN_SCROLL, CABIN_Y)
	var asset: Dictionary = decorations[&"cabana"]
	var box := sprite_box(asset, foot, CABIN_HEIGHT)
	if not box.grow(130).intersects(clip):
		return
	light(canvas, foot - Vector2(0.0, 3.0), Vector2(box.size.x * 1.11, 28.0), Color(0.22, 0.115, 0.075, 0.65), clip)
	draw_clipped(canvas, asset.texture, box, clip, asset.region, Color("d6c9b9"))
	for i in range(WINDOW_ANCHORS.size()):
		var window := box.position + box.size * Vector2(WINDOW_ANCHORS[i])
		var glow_strength := 0.25 + 0.054 * sin(time * 4.7 + i * 2.2)
		light(canvas, window, Vector2(48.0, 46.0), Color(1.0, 0.66, 0.28, glow_strength), clip)
	var lantern := box.position + box.size * LANTERN_ANCHOR
	var flicker := 0.40 + 0.061 * sin(time * 8.2) + 0.037 * sin(time * 17.0)
	light(canvas, lantern, Vector2(53.0, 61.0), Color(1.0, 0.63, 0.24, flicker), clip)
	light(canvas, lantern + Vector2(28.0, 29.0), Vector2(205.0, 99.0),
		Color(1.0, 0.72, 0.28, flicker * 0.56), clip)
	light(canvas, Vector2(lantern.x, foot.y - 2.0), Vector2(103.0, 18.0),
		Color(1.0, 0.63, 0.21, flicker * 0.48), clip)
	var haze := Rect2(lantern.x - 69.0 + sin(time * 1.37) * 12.0, foot.y - 94.0, 242.0, 72.0)
	draw_clipped(canvas, mist_texture, haze, clip, Rect2(Vector2.ZERO, mist_texture.get_size()),
		Color(1.0, 0.755, 0.30, 0.39 + flicker * 0.32))
	draw_bunting(canvas, box, clip, time)

func draw_bunting(canvas: Node2D, box: Rect2, clip: Rect2, time: float) -> void:
	var start := box.position + box.size * CORD_START
	var end := box.position + box.size * CORD_END
	var rope := PackedVector2Array()
	for i in range(13):
		var u := float(i) / 12.0
		rope.append(start.lerp(end, u) + Vector2(0.0, sin(u * PI) * 8.2))
	for i in range(rope.size() - 1):
		if clip.has_point(rope[i]) and clip.has_point(rope[i + 1]):
			canvas.draw_line(rope[i], rope[i + 1], Color("634532"), 1.35, true)
	for i in range(6):
		var u := (i + 0.63) / 6.2
		var at := start.lerp(end, u) + Vector2(0, sin(u * PI) * 8.2)
		var tip := at + Vector2(2.0 + sin(time * 3.7 + i * 1.25) * 2.6, 10.0 + sin(time * 3.4 + i) * 1.6)
		if not clip.has_point(at) or not clip.has_point(tip):
			continue
		canvas.draw_colored_polygon(PackedVector2Array([at - Vector2(5.0, 0), at + Vector2(5.0, 0), tip]),
			BUNTING_COLORS[i % BUNTING_COLORS.size()])

func paint_clearing_air(canvas: Node2D, travel: float, clip: Rect2, time: float) -> void:
	for i in range(18):
		var drift := time * 0.87 + i * 2.195
		var x := fposmod(i * 111.0 - travel * 0.56 + sin(drift) * 13.0, 1980.0) - 190.0
		var point := Vector2(x, FLOOR - 38.0 - (i % 5) * 24.0 + cos(drift * 0.76) * 11.0)
		if clip.has_point(point):
			var glimmer := 0.16 + 0.44 * smoothstep(-0.35, 0.87, sin(drift * 2.7))
			light(canvas, point, Vector2(14.0, 14.0), Color(1.0, 0.65, 0.25, glimmer * 0.44), clip)
			canvas.draw_circle(point, 1.3, Color(1.0, 0.87, 0.53, glimmer), true, -1.0, true)

func paint_ground(canvas: Node2D, run: HordeRun, clip: Rect2, span: Vector2, offset: float,
		tunnel_edges := true) -> void:
	if not story_scenery(run):
		super.paint_ground(canvas, run, clip, span, offset, tunnel_edges)
		return
	var paving := TOWN_PAVING + Vector2.ONE * (span.x - HordeRun.ANCHOR)
	var distance := span.y - span.x
	var onto_bridge := Vector2.ONE * (span.x + LAKE_START * distance) + BRIDGE_ENTRY
	var from_bridge := Vector2.ONE * (span.x + LAKE_END * distance) + BRIDGE_EXIT
	var exit := Vector2(span.y - TUNNEL_BLEND, span.y) if tunnel_edges else Vector2.ZERO
	paint_dirt_ground(canvas, band(clip, clip.position.x, paving.y), offset)
	paint_bridge_spans(canvas, run, band(clip, onto_bridge.x, from_bridge.y), offset, BRIDGE_TINT, BRIDGE_DEPTH)
	var street := band(clip, paving.x, onto_bridge.y)
	for section in bridge_sections(run, street.position.x, street.end.x, clip.position.y):
		paint_tiles(canvas, &"rua", band(street, section.x, section.y), offset, 181.0, STREET_TILE_WIDTH,
			paving, onto_bridge, STREET_TINT)
	paint_forest_ground(canvas, band(clip, from_bridge.x, clip.end.x), offset,
		from_bridge, exit, night_soil(HordeRun.ANCHOR - span.x, distance))

func paint_forest_ground(canvas: Node2D, clip: Rect2, offset: float, fade_in: Vector2, fade_out: Vector2,
		tint: Color) -> void:
	const DEPTH := 181.0
	if not clip.has_area():
		return
	# The path and cutaway share a mirrored texture, including the row at shoe level.
	var columns := road_columns(clip, fade_in, fade_out)
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	for depth: float in [0.0, minf(clip.size.y, DEPTH)]:
		for x in columns:
			points.append(Vector2(x, clip.position.y + depth))
			colors.append(Color(tint, fade_at(x, fade_in, fade_out)))
			uv.append(Vector2((x + offset) / FOREST_TILE_WIDTH, depth / DEPTH))
	draw_surface(canvas, columns.size(), points, colors, uv, forest_material)

func paint_dirt_ground(canvas: Node2D, clip: Rect2, offset: float) -> void:
	if not clip.has_area():
		return
	var top := minf(TRAIL_LIP, clip.size.y)
	var surface := Rect2(clip.position, Vector2(clip.size.x, top))
	draw_trail_strip(canvas, surface, offset, TRAIL_CONTACT_UV,
		lerpf(TRAIL_CONTACT_UV, TRAIL_LIP_UV, top / TRAIL_LIP),
		TRAIL_CONTACT_TINT, TRAIL_LIP_TINT, track_material, TRACK_PERIOD)
	var face := Rect2(clip.position + Vector2(0, top), Vector2(clip.size.x, clip.size.y - top))
	if face.has_area():
		draw_trail_strip(canvas, face, offset, TRAIL_LIP_UV,
			minf(1.0, TRAIL_LIP_UV + face.size.y / TRACK_HEIGHT),
			TRAIL_LIP_TINT, TRAIL_LIP_TINT, track_material, TRACK_PERIOD)
	draw_trail_strip(canvas, surface, offset, 0.72, lerpf(0.72, 1.0, top / TRAIL_LIP),
		Color(0.90, 0.89, 0.90, 0.45), Color(0.90, 0.89, 0.90, 0.0), soil_material, SOIL_PERIOD)

func paint_trail_back(canvas: Node2D, run: HordeRun, clip: Rect2) -> void:
	# The dirt is one ground surface. It approaches the same UV and color at
	# the collision line, with smaller texture features and less scroll at depth.
	var offset: float = run.world_px
	for segment: Dictionary in run.terrain.segments:
		var start := maxf(clip.position.x, float(segment.start) - offset)
		var end := minf(clip.end.x, float(segment.end) - offset)
		if end <= start or not is_zero_approx(float(segment.height)):
			continue
		var points := PackedVector2Array()
		var samples := PackedVector2Array()
		var colors := PackedColorArray()
		var soil_samples := PackedVector2Array()
		var soil_colors := PackedColorArray()
		for row in range(TRAIL_ROWS + 1):
			var near := float(row) / TRAIL_ROWS
			var y := FLOOR - TRAIL_BACK * (1.0 - near)
			var perspective := lerpf(0.52, 1.0, near)
			var u_offset := offset * perspective
			var period := TRACK_PERIOD * perspective
			var v := TRAIL_CONTACT_UV * near
			var tint := Color(TRAIL_BACK_TINT, smoothstep(0.03, 0.78, near))
			points.append(Vector2(start, y))
			points.append(Vector2(end, y))
			samples.append(Vector2((start + u_offset) / period, v))
			samples.append(Vector2((end + u_offset) / period, v))
			colors.append(tint)
			colors.append(tint)
			var soil_period := SOIL_PERIOD * perspective
			var soil_tint := Color(1.0, 1.0, 1.0, 0.45 * smoothstep(0.13, 0.83, near))
			soil_samples.append(Vector2((start + u_offset) / soil_period, near * 0.72))
			soil_samples.append(Vector2((end + u_offset) / soil_period, near * 0.72))
			soil_colors.append(soil_tint)
			soil_colors.append(soil_tint)
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), trail_indices, points,
			colors, samples, PackedInt32Array(), PackedFloat32Array(), track_material.get_rid())
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), trail_indices, points,
			soil_colors, soil_samples, PackedInt32Array(), PackedFloat32Array(), soil_material.get_rid())

func draw_trail_strip(canvas: Node2D, strip: Rect2, offset: float, start_v: float, end_v: float,
		back_color: Color, front_color: Color, material: CanvasTexture, period: float) -> void:
	var a := (strip.position.x + offset) / period
	var b := (strip.end.x + offset) / period
	var points := PackedVector2Array([strip.position, Vector2(strip.end.x, strip.position.y), strip.end,
		Vector2(strip.position.x, strip.end.y)])
	var uvs := PackedVector2Array([Vector2(a, start_v), Vector2(b, start_v), Vector2(b, end_v), Vector2(a, end_v)])
	canvas.draw_polygon(points, PackedColorArray([back_color, back_color, front_color, front_color]), uvs, material)

func paint_foreground(canvas: Node2D, run: HordeRun, clip: Rect2) -> void:
	if not story_scenery(run):
		super.paint_foreground(canvas, run, clip)
		return
	if run.sewer.active or run.inside_tunnel():
		return
	var route := journey_bounds(run, clip.end.x)
	var travel := float(run.world_px) - route.x
	for item in EDGE_PROPS:
		var x := float(item[1]) - travel
		var ground := run.ground_y(x)
		var foot := Vector2(x, ground + float(item[2]))
		var asset: Dictionary = decorations[item[0]]
		var box := sprite_box(asset, foot, item[3])
		if not box.intersects(clip) or not run.has_floor(x):
			continue
		var base_radius := box.size.x * 0.40
		if not run.has_floor(x - base_radius) or not run.has_floor(x + base_radius):
			continue
		if absf(run.ground_y(x - base_radius) - ground) > 3.0 or absf(run.ground_y(x + base_radius) - ground) > 3.0:
			continue
		paint_contact_shadow(canvas, foot, box.size.x, clip)
		if item[0] != &"samambaias" or not clip.encloses(box.grow(6.0)):
			draw_clipped(canvas, asset.texture, box, clip, asset.region, item[4])
			continue
		var angle := sin(run.elapsed * 2.35 + float(item[1]) * 0.087) * 0.038
		canvas.draw_set_transform(foot, angle)
		canvas.draw_texture_rect_region(asset.texture, Rect2(box.position - foot, box.size), asset.region, item[4], false, true)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var entrance := HordeRun.ANCHOR + LAKE_START * route.y - travel
	var reeds := Vector2(entrance + 113.0, FLOOR + 77.0)
	var reed_art: Dictionary = regions[&"junco"]
	draw_clipped(canvas, reed_art.texture, sprite_box(reed_art, reeds, 55.0), clip, reed_art.region, Color("99a3ae"))
	var east_shore := screen_x(travel, route.y, LAKE_END - 0.01, FOREGROUND_RATE)
	if east_shore < clip.end.x:
		super.paint_foreground(canvas, run, band(clip, east_shore, clip.end.x))

func bill_exits(run: HordeRun, view: Rect2) -> Array[Dictionary]:
	var exits := super.bill_exits(run, view)
	if story_scenery(run):
		exits[0].door = STATION_DOOR
		exits[1].door = NIGHT_HOLLOW_DOOR
	return exits

func bill_exit_geometry(run: HordeRun, view: Rect2, exit: Dictionary) -> Dictionary:
	if not story_scenery(run):
		return super.bill_exit_geometry(run, view, exit)
	var door: Rect2 = exit.door
	if int(exit.layer) == 3:
		var route := journey_bounds(run, view.end.x)
		var hollow := night_hollow_box(float(run.world_px) - route.x, route.y, decorations)
		var asset: Dictionary = decorations[&"oco_noturno"]
		var source: Rect2 = asset.region
		return {"box": Rect2(hollow.position + door.position * hollow.size, door.size * hollow.size),
			"source": Rect2(source.position + door.position * source.size, door.size * source.size),
			"texture": asset.texture, "rate": NIGHT_SCROLL}
	var town := town_box(float(run.world_px))
	return {"box": Rect2(town.position + door.position * town.size, door.size * town.size),
		"source": Rect2(door.position * town_art.get_size(), door.size * town_art.get_size()),
		"texture": town_art, "rate": CABIN_SCROLL}
