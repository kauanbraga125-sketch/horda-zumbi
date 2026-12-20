extends RefCounted

const ART := "historia/beco-das-oficinas/"
const CITY_SKYLINE := "historia/quarta-batida/cidade-distante"
const STREET := "historia/chegada-cidade/rua"
const PAVEMENT_SAMPLE := Rect2(720, 566, 438, 23)
const CURB_SAMPLE := Rect2(720, 590, 438, 18)
const ROAD_SAMPLE := Rect2(720, 610, 438, 83)
const FIRE = preload("res://scripts/city_arrival_fire.gd")
const Motion = preload("res://scripts/city_alley_motion.gd")
const Parodies = preload("res://scripts/city_alley_parodies.gd")

const SKY_SCROLL := 0.064
const FACADE_SCROLL := 0.65
const FACADE_LEAD := 145.0
const SIDEWALK_SCROLL := 0.88
const WALL_BASE_Y := 505.0
const WALK_Y := 521.0
const COURTYARD_FLOOR_Y := 497.0
const CURB_Y := 540.0
const CURB_HEIGHT := 8.0
const PAVEMENT_WIDTH := 396.0
const FACADE_OVERLAP := 14.0
const WORKSHOP_WIDTH := 1086.0
const FOUNDRY_WIDTH := 948.0
const COURTYARD_WIDTH := 236.0
const PAIR_WIDTH := WORKSHOP_WIDTH + COURTYARD_WIDTH + FOUNDRY_WIDTH
const DUEL_X := WORKSHOP_WIDTH + COURTYARD_WIDTH + FOUNDRY_WIDTH * 0.44
const BELL_POSITION := 0.44
const FACADES := [
	{"name": "oficinas", "offset": 0.0, "width": WORKSHOP_WIDTH,
		"base": 0.954, "ember": Vector2(0.601, 0.914), "chimney": Vector2(0.50, 0.09)},
	{"name": "fundicao", "offset": WORKSHOP_WIDTH + COURTYARD_WIDTH, "width": FOUNDRY_WIDTH,
		"base": 0.969, "ember": Vector2(0.246, 0.850), "chimney": Vector2(0.172, 0.022)},
]
var bell_played := false
var fire := FIRE.new()
var motion := Motion.new()
var parodies := Parodies.new()
var crate: Texture2D

static func active(run: HordeRun) -> bool:
	var passage := int(run.story_course.get("city_alley_after", -1))
	return passage >= 0 and passage + 1 < run.tunnels.size()

static func segment(run: HordeRun) -> Vector2:
	var passage := int(run.story_course.city_alley_after)
	var previous: Dictionary = run.tunnels[passage]
	return Vector2(float(previous.entry) + float(previous.length), float(run.tunnels[passage + 1].entry))

static func impact_position(length: float) -> float:
	var center := WORKSHOP_WIDTH + COURTYARD_WIDTH * 0.5 + FACADE_LEAD - Motion.CRASH_SCREEN_X
	var block := roundf((length * Motion.CRASH_PROGRESS * FACADE_SCROLL - center) / PAIR_WIDTH)
	var aligned := (block * PAIR_WIDTH + center) / FACADE_SCROLL
	if aligned >= length * 0.37 and aligned <= length * 0.86:
		return aligned
	return length * Motion.CRASH_PROGRESS

static func giant_entrance(length: float) -> float:
	var center := WORKSHOP_WIDTH + COURTYARD_WIDTH * 0.5 + FACADE_LEAD - Parodies.GIANT_HEAD_X
	var block := roundf((length * 0.89 * FACADE_SCROLL - center) / PAIR_WIDTH)
	var start := (block * PAIR_WIDTH + center) / FACADE_SCROLL - Parodies.PACE * Parodies.GIANT_ROAR
	return clampf(start, length * 0.71, length * 0.84)

func reset() -> void:
	bell_played = false
	motion.impact_played = false

func paint_crate(scenery, canvas: Node2D, run: HordeRun, entity: Dictionary) -> bool:
	if not active(run):
		return false
	var span := segment(run)
	var box := HordeCourse.hazard_rect(run, entity)
	var distance := box.get_center().x - HordeRun.ANCHOR
	if distance < span.x or distance >= span.y:
		return false
	if crate == null:
		crate = scenery.cemetery_art.landscape(ART + "caixa-oficina")
	if crate == null:
		return false
	box.position.x -= float(run.world_px)
	var shoe := Vector2(box.get_center().x, box.end.y)
	var ahead := shoe.x - HordeRun.ANCHOR
	var warn := 1.0 - smoothstep(170.0, 460.0, ahead)
	var art = scenery.cemetery_art
	art.draw_clipped(canvas, art.mist_texture(),
		Rect2(shoe - Vector2(65.0, 13.0), Vector2(130.0, 20.0)), Color(1.0, 0.59, 0.26, 0.11 + warn * 0.19),
		scenery.view_left, scenery.view_right)
	scenery.cemetery_art.draw_clipped(canvas, scenery.cemetery_art.mist_texture(),
		Rect2(shoe - Vector2(49.0, 4.0), Vector2(98.0, 11.0)), Color(0.025, 0.027, 0.051, 0.81),
		scenery.view_left, scenery.view_right)
	canvas.draw_texture_rect(crate, box, false, Color("fff1db"))
	var brace := box.position + Vector2(8.0, 25.5)
	canvas.draw_rect(Rect2(brace - Vector2(0.0, 1.0), Vector2(59.0, 10.0)), Color(0.15, 0.093, 0.066, 0.82))
	for stripe in 4:
		var point := brace + Vector2(3.0 + stripe * 13.8, 0.0)
		canvas.draw_colored_polygon(PackedVector2Array([
			point + Vector2(4.5, 0.0), point + Vector2(12.0, 0.0),
			point + Vector2(7.0, 8.0), point + Vector2(0.0, 8.0),
		]), Color(1.0, 0.70 + warn * 0.075, 0.30, 0.88 + warn * 0.12))
	return true

func update(scenery, run: HordeRun) -> void:
	var stretch := segment(run)
	if not bell_played and run.world_px >= lerpf(stretch.x, stretch.y, BELL_POSITION):
		bell_played = true
		scenery.events.append("chapel_bell")
	motion.update(scenery, float(run.world_px) - stretch.x, impact_position(stretch.y - stretch.x))

func paint_alley(scenery, canvas: Node2D, run: HordeRun, view: Rect2, left: float, right: float,
		travelled: float, length: float, time: float) -> void:
	var art = scenery.cemetery_art
	var sky: Texture2D = art.landscape(CITY_SKYLINE)
	var backdrop_width := maxf(view.size.x + 96.0, sky.get_width() * 1.23)
	var backdrop_height := backdrop_width * sky.get_height() / sky.get_width()
	var pan_limit := minf(length * SKY_SCROLL, backdrop_width - view.size.x - 64.0)
	var overscan := (backdrop_width - view.size.x - pan_limit) * 0.68
	var backdrop := Rect2(view.position.x - overscan - travelled / length * pan_limit,
		view.position.y - backdrop_height * 0.25, backdrop_width, backdrop_height)
	canvas.draw_rect(Rect2(left, view.position.y, right - left, view.size.y), Color("121d33"))
	art.draw_clipped(canvas, sky, backdrop, Color("a2b0d6"), left, right)
	var horizon := Rect2(left, view.position.y, right - left, CURB_Y + 6.0 - view.position.y)
	var clock_face := backdrop.position + backdrop.size * Vector2(0.695, 0.382)
	var bell_age := (travelled - length * BELL_POSITION) / 457.0
	var burst := 0.0
	if bell_age >= 0.0:
		burst = exp(-bell_age * 4.0)
		art.draw_clipped(canvas, art.mist_texture(), Rect2(clock_face - Vector2(68, 58), Vector2(136, 116)),
			Color(0.93, 0.70, 0.37, 0.35 * burst), left, right)
	if fire.atlas == null:
		fire.atlas = art.landscape("historia/chegada-cidade/lampioes-e-fogo")
	motion.load_art(art)
	parodies.load_art(art)
	parodies.paint_moon_crossing(scenery, canvas, horizon, travelled - length * 0.146, time)
	parodies.paint_broom_chase(art, canvas, horizon, (travelled - length * 0.278) / Parodies.PACE)
	parodies.paint_giant(scenery, canvas, horizon, travelled - giant_entrance(length), time)
	motion.paint_rooftops(scenery, canvas, horizon, travelled, impact_position(length), time, clock_face, bell_age,
		COURTYARD_FLOOR_Y, FACADE_SCROLL)

	var drift := travelled * FACADE_SCROLL - FACADE_LEAD
	var first := floori((left + drift) / PAIR_WIDTH) - 1
	var last := floori((right + drift) / PAIR_WIDTH)
	var fence: Texture2D = art.landscape("capela-depth/cerca")
	var paving: Texture2D = art.landscape(STREET)
	var doorways: Array[Dictionary] = []
	for tile in range(first, last + 1):
		var block_start := tile * PAIR_WIDTH - drift
		var yard := Rect2(block_start + WORKSHOP_WIDTH - 4.0, WALL_BASE_Y - 109.0,
			COURTYARD_WIDTH + 12.0, 111.0)
		var yard_left := maxf(left, yard.position.x)
		var yard_right := minf(right, yard.end.x)
		if yard_right > yard_left:
			var terrace := Rect2(yard_left, COURTYARD_FLOOR_Y - 8.0, yard_right - yard_left, 17.0)
			tile_paving(canvas, paving, terrace, PAVEMENT_SAMPLE, drift, Color("6c7a97"))
			motion.paint_courtyard(scenery, canvas, yard, horizon, tile, time, COURTYARD_FLOOR_Y)
		art.draw_clipped(canvas, fence, yard, Color("8187a5"), left, right)
		for index in FACADES.size():
			var spec: Dictionary = FACADES[index]
			var placement := block_start + float(spec.offset)
			var texture: Texture2D = art.landscape(ART + str(spec.name))
			if texture == null:
				continue
			var w := float(spec.width) + FACADE_OVERLAP
			var height := w * texture.get_height() / texture.get_width() * 0.94
			var bounds := Rect2(placement, WALL_BASE_Y - height * float(spec.base), w, height)
			if placement < right + 440.0 and placement + w > left - 650.0:
				doorways.append({"bounds": bounds, "foundry": index == 1, "tile": tile})
			if placement > right or placement + w < left:
				continue
			art.draw_clipped(canvas, texture, bounds, Color("bfc4d7"), left, right)
			paint_forge(art, canvas, bounds, spec, time + tile * 3.1 + index * 1.17, left, right, burst)

	motion.paint_fly(scenery, canvas, horizon, time)
	var duel_at := Vector2(DUEL_X - drift, WALK_Y - 3.0)
	paint_sidewalk(canvas, paving, left, right, travelled, duel_at.x, drift)
	art.paint_mist(canvas, run, time, Color(0.26, 0.38, 0.52, 0.20),
		WALL_BASE_Y - 13.0, left, right, 0.37, 0.56)
	var walk_plane := Rect2(left, view.position.y, right - left, CURB_Y - view.position.y)
	for doorway in doorways:
		motion.paint_doorway(scenery, canvas, doorway.bounds, walk_plane, doorway.foundry, doorway.tile, time,
			WALL_BASE_Y, WALK_Y)
	motion.paint_street_cameos(scenery, canvas, walk_plane, travelled, length, time, WALK_Y, SIDEWALK_SCROLL)
	parodies.paint_duel(art, canvas, walk_plane, duel_at, time)
	parodies.paint_explorer(art, canvas, walk_plane, (travelled - length * 0.405) / Parodies.PACE, WALK_Y)
	parodies.paint_time_car(scenery, canvas, walk_plane, travelled - length * 0.318, WALK_Y, SIDEWALK_SCROLL, fire)
	paint_rain(canvas, travelled, time, left, right, view.position.y)

func paint_sidewalk(canvas: Node2D, texture: Texture2D, left: float, right: float, travelled: float,
		duel_x: float, facade_drift: float) -> void:
	var drift := travelled * SIDEWALK_SCROLL
	var sidewalk := Rect2(left, WALL_BASE_Y, right - left, CURB_Y - CURB_HEIGHT - WALL_BASE_Y)
	var curb := Rect2(left, sidewalk.end.y, right - left, CURB_HEIGHT)
	var street := Rect2(left, CURB_Y, right - left, HordeRun.FLOOR - CURB_Y)
	tile_paving(canvas, texture, sidewalk, PAVEMENT_SAMPLE, drift, Color("9ba7bc"))
	var doorstep := Rect2(duel_x - 145.0, WALL_BASE_Y, 290.0, 23.0).intersection(sidewalk)
	if doorstep.has_area():
		tile_paving(canvas, texture, doorstep, PAVEMENT_SAMPLE, facade_drift, Color("a7a5b6"))
	tile_paving(canvas, texture, curb, CURB_SAMPLE, drift, Color("9199a9"))
	tile_paving(canvas, texture, street, ROAD_SAMPLE, travelled + 38.0, Color("677788"))

func tile_paving(canvas: Node2D, texture: Texture2D, lane: Rect2, sample: Rect2,
		drift: float, tint: Color) -> void:
	var start := floori((lane.position.x + drift) / PAVEMENT_WIDTH)
	var finish := floori((lane.end.x + drift) / PAVEMENT_WIDTH)
	for tile in range(start, finish + 1):
		var x := PAVEMENT_WIDTH * tile - drift
		var a := maxf(x, lane.position.x)
		var b := minf(x + PAVEMENT_WIDTH, lane.end.x)
		if b <= a:
			continue
		var source := Rect2(sample.position.x + (a - x) / PAVEMENT_WIDTH * sample.size.x,
			sample.position.y, (b - a) / PAVEMENT_WIDTH * sample.size.x, sample.size.y)
		canvas.draw_texture_rect_region(texture, Rect2(a, lane.position.y, b - a, lane.size.y), source, tint)

func paint_forge(art, canvas: Node2D, bounds: Rect2, spec: Dictionary,
		time: float, left: float, right: float, burst: float) -> void:
	var ember: Vector2 = bounds.position + bounds.size * Vector2(spec.ember)
	var chimney: Vector2 = bounds.position + bounds.size * Vector2(spec.chimney)
	var shimmer := 0.76 + 0.24 * sin(time * 7.3) * sin(time * 2.8) + burst * 0.42
	var haze: Texture2D = art.mist_texture()
	art.draw_clipped(canvas, haze, Rect2(ember - Vector2(84, 49), Vector2(168, 101)),
		Color(1.0, 0.51, 0.17, 0.28 * shimmer), left, right)
	if ember.x >= left + 10.0 and ember.x <= right - 10.0:
		fire.paint_flame(canvas, Transform2D.IDENTITY, ember + Vector2(0, 7),
			19.0 + shimmer * 5.0, time * 7.2, 0.85)
	for i in 12:
		var age := fposmod(time * (0.74 + i * 0.027) + i * 0.31, 1.0)
		var point := ember + Vector2(sin(i * 2.31 + age * 2.6) * 20.0 * age,
			-9.0 - age * (34.0 + (i % 5) * 11.0))
		if point.x > left and point.x < right:
			var light := (1.0 - age) * (0.54 + 0.36 * shimmer)
			canvas.draw_line(point, point + Vector2(1.1, -3.9), Color(1.0, 0.60, 0.27, light), 1.3, true)
	for i in 5:
		var age := fposmod(time * 0.24 + i * 0.20, 1.0)
		var center := chimney + Vector2(age * 109.0, -age * 72.0)
		var size := Vector2(45.0 + age * 115.0, 19.0 + age * 33.0)
		art.draw_clipped(canvas, haze, Rect2(center - size * 0.5, size),
			Color(0.44, 0.51, 0.64, 0.25 * sin(age * PI)), left, right)

func paint_rain(canvas: Node2D, travelled: float, time: float, left: float, right: float, top: float) -> void:
	for i in 58:
		var x := fposmod(i * 181.7 - travelled * 0.76 + time * 54.0, 1810.0) - 240.0
		var y := top + fposmod(i * 143.3 + time * (330.0 + (i % 5) * 31.0), maxf(1.0, CURB_Y - top))
		if x >= left + 9 and x <= right - 9:
			canvas.draw_line(Vector2(x, y), Vector2(x + 4.7, y + 13.0),
				Color(0.63, 0.72, 0.87, 0.14), 1.0, true)
