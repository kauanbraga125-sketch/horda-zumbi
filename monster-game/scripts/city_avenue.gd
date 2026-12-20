extends RefCounted

const ART := "historia/avenida-travada/"
const SKYLINE := "historia/quarta-batida/cidade-distante"
const STREET := "historia/chegada-cidade/rua"
const CLOCK_UV := Vector2(0.695, 0.382)
const Traffic = preload("res://scripts/city_avenue_traffic.gd")
const Lights = preload("res://scripts/city_avenue_lights.gd")
const Details = preload("res://scripts/city_avenue_details.gd")
const References = preload("res://scripts/city_avenue_references.gd")
const AvenueSky = preload("res://scripts/city_avenue_sky.gd")
const AvenueSwing = preload("res://scripts/city_avenue_swing.gd")
const FACADE_SCROLL := 0.32
const TRACK_SCROLL := 0.45
const TRAM_SCROLL := 0.53
const WALL_Y := 479.0
const WALK_Y := 492.0
const TRACK_Y := 522.0
const CURB_Y := 536.0
const WIRE_Y := 383.0
const FACADE_WIDTH := 1016.0
const BLOCK_WIDTH := 2215.0
const STATION_OFFSET := 1121.0
const STATION_PERCH := Vector2(FACADE_WIDTH * 0.70, 275.0)
const STATION_BARREL := Vector2(190.0, 489.0)
const STATION_ROOF := Vector2(FACADE_WIDTH * 0.32, 272.0)
const BEACON_FOOT := Vector2(FACADE_WIDTH * 0.914, 337.5)
const SWING_ROOFS := [
	Vector2(FACADE_WIDTH * 0.893, 212.0),
	Vector2(STATION_OFFSET + FACADE_WIDTH * 0.230, 237.0),
	Vector2(STATION_OFFSET + FACADE_WIDTH * 0.500, 219.0),
	Vector2(STATION_OFFSET + FACADE_WIDTH * 0.790, 230.0),
]
const FACADE_LEAD := 143.0
const TRAM_WIDTH := 418.0
const PAVEMENT := Rect2(710.0, 566.0, 454.0, 23.0)
const STONE := Rect2(710.0, 590.0, 454.0, 18.0)
const ROAD := Rect2(710.0, 611.0, 454.0, 82.0)

var skyline: Texture2D
var pavement: Texture2D
var arches: Texture2D
var station: Texture2D
var tram: Texture2D
var stairs: Texture2D
var traffic := Traffic.new()
var lights := Lights.new()
var details := Details.new()
var references := References.new(details)
var sky_cameos := AvenueSky.new()
var swinger := AvenueSwing.new()

func load_art(art) -> bool:
	if skyline == null:
		skyline = art.landscape(SKYLINE)
	if pavement == null:
		pavement = art.landscape(STREET)
	if arches == null:
		arches = art.landscape(ART + "arcadas")
	if station == null:
		station = art.landscape(ART + "estacao")
	if tram == null:
		tram = art.landscape(ART + "bonde")
	if stairs == null:
		stairs = art.landscape(ART + "escadaria")
	return (skyline != null and pavement != null and arches != null and station != null and tram != null
		and stairs != null and traffic.load_art(art) and lights.load_art(art) and details.load_art(art)
		and references.load_art(art) and sky_cameos.load_art(art) and swinger.load_art(art))

func reset() -> void:
	lights.reset()

func update(scenery, run: HordeRun) -> void:
	var after := int(run.story_course.get("city_avenue_after", -1))
	if after < 0 or after + 1 >= run.tunnels.size():
		return
	var tunnel := run.tunnels[after]
	var start := float(tunnel.entry) + float(tunnel.length)
	var end := float(run.tunnels[after + 1].entry)
	if run.world_px >= start and run.world_px < end:
		lights.update(scenery, run.world_px - start, end - start)

func paint(scenery, canvas: Node2D, run: HordeRun, view: Rect2, clip: Rect2,
		travelled: float, length: float, time: float) -> void:
	var art = scenery.cemetery_art
	if not load_art(art):
		scenery.paint_outside(canvas, run, time, MonsterCatalog.CITY_AREA, clip.position.x, clip.end.x)
		return
	var progress := clampf(travelled / length, 0.0, 1.0)
	var panorama := paint_sky(art, canvas, view, clip, progress, time)
	var clock := panorama.position + panorama.size * CLOCK_UV
	sky_cameos.paint_horizon(art, canvas, view, clip, clock, travelled, length, time)
	var beacon_at := length * Lights.BEACON_MARK
	var at_beacon := travelled - beacon_at
	var projector := station_anchor(travelled, beacon_at, BEACON_FOOT, 460.0)
	lights.paint_beacon(art, canvas, view, clip, projector, at_beacon, time)
	lights.paint_glider(art, canvas, view, clip, at_beacon, time)
	var at_kong := length * References.KONG_MARK
	var perch := station_anchor(travelled, at_kong, STATION_PERCH, 825.0)
	references.paint_kong(art, canvas, view, clip, perch, travelled - at_kong, time)
	var lamps := paint_facades(art, canvas, clip, travelled, time)
	lights.paint_projector(art, canvas, view, clip, projector, at_beacon, time)
	var at_courier := length * References.COURIER_MARK
	var roof_foot := station_anchor(travelled, at_courier, STATION_ROOF, 905.0)
	references.paint_courier(art, canvas, clip, roof_foot, travelled - at_courier, time)
	sky_cameos.paint_flight(art, canvas, view, clip, travelled, length, time)
	var swing_at := length * AvenueSwing.MARK
	swinger.paint(art, canvas, view, clip, swing_rooftops(view, travelled, swing_at),
		(travelled - swing_at) / AvenueSky.PACE)
	paint_pavement(canvas, clip, travelled)
	lights.paint_reflections(art, canvas, clip, lamps, time)
	lights.paint_steam(art, canvas, clip, travelled, TRACK_SCROLL, time)
	references.paint_barrel(art, canvas, clip, station_anchor(travelled, length * References.BARREL_MARK, STATION_BARREL, 775.0))
	references.paint_balloons(art, canvas, clip, travelled - length * References.CLOWN_MARK, FACADE_SCROLL, time)
	paint_walkers(scenery, canvas, view, clip, travelled, time)
	paint_wires(canvas, clip, travelled)
	var past_flood := travelled - length * References.FLOOD_MARK
	details.paint_flood(art, canvas, clip, Vector2(830.0 - past_flood * TRACK_SCROLL, 522.0),
		past_flood / References.PACE, time)
	traffic.paint_parked(art, canvas, clip, travelled * TRACK_SCROLL, time)
	lights.paint_power_boxes(art, canvas, clip, travelled, length, FACADE_SCROLL, time)
	references.paint_street(art, canvas, view, clip, travelled, length, FACADE_SCROLL, TRACK_SCROLL,
		float(Lights.POWER_MARKS[-1]), time)
	traffic.paint_safari(art, canvas, view, clip, travelled - length * Traffic.SAFARI_START, time)
	traffic.paint_ghost_chase(art, canvas, view, clip, travelled - length * Traffic.WAGON_START, time)
	paint_tram(art, canvas, view, clip, travelled - length * 0.118, time)
	paint_tram(art, canvas, view, clip, travelled - length * 0.598, time + 3.0)
	details.paint_signals(art, canvas, clip, travelled * TRACK_SCROLL, time)
	paint_city_glow(canvas, clip)
	paint_rain(canvas, clip, travelled, time)

func paint_roof_access(art, canvas: Node2D, view: Rect2, clip: Rect2, exit_x: float, time: float) -> void:
	if not load_art(art):
		return
	paint_sky(art, canvas, view, clip, 1.0, time)
	var size := stairs.get_size() * (535.0 / stairs.get_width())
	var foot := Vector2(exit_x + 82.0, WALK_Y)
	var bounds := Rect2(foot - Vector2(0.0, size.y * 0.985), size)
	art.draw_clipped(canvas, station, Rect2(exit_x + 500.0, WALL_Y - 296.0, 1060.0, 329.0),
		Color("8188a0"), clip.position.x, clip.end.x)
	art.draw_clipped(canvas, stairs, bounds, Color("d6e8ff"), clip.position.x, clip.end.x)
	paint_pavement(canvas, clip, -exit_x, false)
	var pulse := 0.76 + 0.24 * sin(time * 3.4)
	for uv in [Vector2(0.377, 0.61), Vector2(0.565, 0.27)]:
		halo(art, canvas, clip, bounds.position + bounds.size * uv, Vector2(152.0, 123.0),
			Color(0.20, 0.85, 1.0, 0.37 * pulse))
	paint_city_glow(canvas, clip)
	paint_rain(canvas, clip, -exit_x, time)

func paint_sky(art, canvas: Node2D, view: Rect2, clip: Rect2, progress: float, time: float) -> Rect2:
	canvas.draw_rect(clip, Color("131d34"))
	var width := maxf(view.size.x * 1.78, lerpf(1810.0, 2420.0, progress))
	var size := skyline.get_size() * (width / skyline.get_width())
	var clock := Vector2(view.position.x + view.size.x * lerpf(0.805, 0.72, progress),
		view.position.y + lerpf(122.0, 135.0, progress))
	var panorama := Rect2(clock - size * CLOCK_UV, size)
	art.draw_clipped(canvas, skyline, panorama, Color("b1b7d6"), clip.position.x, clip.end.x)
	halo(art, canvas, clip, clock, Vector2(96.0, 91.0),
		Color(1.0, 0.71, 0.35, 0.15 + 0.05 * sin(time * 3.0)))
	halo(art, canvas, clip, Vector2(clock.x - 240.0, WALL_Y - 94.0),
		Vector2(1460.0, 206.0), Color(0.23, 0.34, 0.52, 0.29))
	halo(art, canvas, clip, Vector2(clock.x - 206.0, view.position.y + view.size.y * 0.44),
		Vector2(1530.0, 209.0), Color("e89965", 0.15))
	return panorama

func paint_city_glow(canvas: Node2D, clip: Rect2) -> void:
	var left := clip.position.x
	var right := clip.end.x
	var top := clip.position.y
	var bottom := clip.end.y
	var haze := lerpf(top, bottom, 0.56)
	var amber := Color("ffc080")
	var distant := Color(amber, 0.018)
	var windows := Color("ea9c5c", 0.060)
	var street := Color("d9875b", 0.027)
	canvas.draw_polygon(PackedVector2Array([
		Vector2(left, top), Vector2(right, top), Vector2(right, haze), Vector2(left, haze),
	]), PackedColorArray([distant, distant, windows, windows]))
	canvas.draw_polygon(PackedVector2Array([
		Vector2(left, haze), Vector2(right, haze), Vector2(right, bottom), Vector2(left, bottom),
	]), PackedColorArray([windows, windows, street, street]))

func paint_facades(art, canvas: Node2D, clip: Rect2, travelled: float, time: float) -> Array[Vector2]:
	var drift := travelled * FACADE_SCROLL + FACADE_LEAD
	var first := floori((clip.position.x + drift) / BLOCK_WIDTH) - 1
	var last := floori((clip.end.x + drift) / BLOCK_WIDTH)
	var lamps: Array[Vector2] = []
	for tile in range(first, last + 1):
		var x := tile * BLOCK_WIDTH - drift
		paint_building(art, canvas, clip, arches, x, 0.974, Color("c3c2d1"), time + tile, lamps)
		paint_building(art, canvas, clip, station, x + STATION_OFFSET, 0.896, Color("c3c0cc"), time + tile + 2.0, lamps)
	return lamps

func station_anchor(travelled: float, event_at: float, local_anchor: Vector2, expected_x: float) -> Vector2:
	var x := STATION_OFFSET + local_anchor.x
	var block := roundf((event_at * FACADE_SCROLL + FACADE_LEAD + expected_x - x) / BLOCK_WIDTH)
	return Vector2(x + block * BLOCK_WIDTH - travelled * FACADE_SCROLL - FACADE_LEAD, local_anchor.y)

func swing_rooftops(view: Rect2, travelled: float, event_at: float) -> PackedVector2Array:
	var first: Vector2 = SWING_ROOFS[0]
	var start_x := view.position.x + view.size.x * 0.24
	var block := roundf((event_at * FACADE_SCROLL + FACADE_LEAD + start_x - first.x) / BLOCK_WIDTH)
	var offset := Vector2(block * BLOCK_WIDTH - travelled * FACADE_SCROLL - FACADE_LEAD, 0.0)
	var roofs := PackedVector2Array()
	for hook: Vector2 in SWING_ROOFS:
		roofs.append(offset + hook)
	return roofs

func paint_building(art, canvas: Node2D, clip: Rect2, tex: Texture2D, x: float,
		baseline: float, tint: Color, time: float, lamps: Array[Vector2]) -> void:
	if x > clip.end.x or x + FACADE_WIDTH < clip.position.x:
		return
	var size := Vector2(FACADE_WIDTH, FACADE_WIDTH * tex.get_height() / tex.get_width() * 0.89)
	var bounds := Rect2(x, WALL_Y - size.y * baseline, size.x, size.y)
	art.draw_clipped(canvas, tex, bounds, tint, clip.position.x, clip.end.x)
	for i in 2:
		var lamp := Vector2(x + size.x * (0.270 + i * 0.418), WALL_Y - 62.0)
		lamps.append(lamp)
		var light := 0.24 + 0.058 * sin(time * 4.3 + i * 3.17) + 0.030 * sin(time * 9.0)
		halo(art, canvas, clip, lamp, Vector2(145.0, 128.0), Color(1.0, 0.58, 0.28, light))

func paint_pavement(canvas: Node2D, clip: Rect2, travelled: float, with_tracks := true) -> void:
	var left := clip.position.x
	var width := clip.size.x
	var drift := travelled * TRACK_SCROLL
	surface(canvas, Rect2(left, WALL_Y, width, 17.0), PAVEMENT, travelled * FACADE_SCROLL, Color("99aabd"))
	if with_tracks:
		surface(canvas, Rect2(left, 496.0, width, 32.0), ROAD, drift, Color("8695ac"))
		for i in range(floori((left + drift) / 62.0), ceili((clip.end.x + drift) / 62.0)):
			var x := i * 62.0 - drift
			if x < left + 3.0 or x > clip.end.x - 4.0:
				continue
			canvas.draw_line(Vector2(x - 2.0, 502.0), Vector2(x + 3.0, 524.0), Color("43445b"), 3.0, true)
		for y in [505.0, TRACK_Y]:
			canvas.draw_line(Vector2(left, y + 2.0), Vector2(clip.end.x, y + 2.0), Color("202b3d"), 3.5)
			canvas.draw_line(Vector2(left, y), Vector2(clip.end.x, y), Color("9faabd"), 1.45, true)
	else:
		surface(canvas, Rect2(left, 496.0, width, 32.0), PAVEMENT, drift, Color("899eaf"))
	surface(canvas, Rect2(left, 528.0, width, 8.0), STONE, drift, Color("8391a8"))
	surface(canvas, Rect2(left, CURB_Y, width, HordeRun.FLOOR - CURB_Y), ROAD, travelled, Color("566a80"))
	for i in range(floori((left + travelled) / 259.0), ceili((clip.end.x + travelled) / 259.0)):
		var a := maxf(left, i * 259.0 - travelled)
		var b := minf(clip.end.x, i * 259.0 - travelled + 91.0)
		if b > a:
			canvas.draw_line(Vector2(a, 554.0), Vector2(b, 554.0), Color("a18d60a2"), 2.0, true)

func surface(canvas: Node2D, lane: Rect2, sample: Rect2, drift: float, tint: Color) -> void:
	const WIDTH := 400.0
	var first := floori((lane.position.x + drift) / WIDTH)
	var last := floori((lane.end.x + drift) / WIDTH)
	for tile in range(first, last + 1):
		var x := tile * WIDTH - drift
		var a := maxf(lane.position.x, x)
		var b := minf(lane.end.x, x + WIDTH)
		if b <= a:
			continue
		var region := Rect2(sample.position.x + (a - x) * sample.size.x / WIDTH,
			sample.position.y, (b - a) * sample.size.x / WIDTH, sample.size.y)
		canvas.draw_texture_rect_region(pavement, Rect2(a, lane.position.y, b - a, lane.size.y), region, tint)

func paint_walkers(scenery, canvas: Node2D, view: Rect2, clip: Rect2, travelled: float, time: float) -> void:
	var art = scenery.cemetery_art
	var span := maxf(1840.0, view.size.x + 480.0)
	for i in 4:
		var reverse := i % 3 != 1
		var pace := (-88.0 if reverse else 96.0) + float(i) * 7.0
		var x := view.position.x - 228.0 + fposmod(i * 457.0 + time * pace - travelled * FACADE_SCROLL, span)
		var foot := Vector2(x, WALK_Y - 3.0 + float(i % 2) * 3.0)
		if not clip.grow(98.0).has_point(foot):
			continue
		halo(art, canvas, clip, foot, Vector2(43.0, 8.0), Color(0.016, 0.023, 0.039, 0.73))
		scenery.city_alley.motion.paint_person(scenery, canvas, i % 2, foot, 0.81, time * 1.12 + i * 0.49,
			reverse, Color("9aaac1"))

func paint_wires(canvas: Node2D, clip: Rect2, travelled: float) -> void:
	canvas.draw_line(Vector2(clip.position.x, WIRE_Y), Vector2(clip.end.x, WIRE_Y),
		Color("292f44"), 1.8, true)
	var drift := travelled * TRACK_SCROLL
	for i in range(floori((clip.position.x + drift) / 615.0), ceili((clip.end.x + drift) / 615.0)):
		var x := i * 615.0 - drift
		if x < clip.position.x + 4.0 or x > clip.end.x - 18.0:
			continue
		canvas.draw_line(Vector2(x, 529.0), Vector2(x, WIRE_Y - 23.0), Color("1b2638"), 5.3, true)
		canvas.draw_line(Vector2(x, WIRE_Y - 22.0), Vector2(x + 15.0, WIRE_Y), Color("46566c"), 2.4, true)

func paint_tram(art, canvas: Node2D, view: Rect2, clip: Rect2, past_departure: float, time: float) -> void:
	var x := view.end.x + TRAM_WIDTH * 0.5 - past_departure * TRAM_SCROLL
	var foot := Vector2(x, TRACK_Y)
	if not clip.grow(TRAM_WIDTH * 0.60).has_point(foot):
		return
	var size := tram.get_size() * (TRAM_WIDTH / tram.get_width())
	halo(art, canvas, clip, foot, Vector2(TRAM_WIDTH, 21.0), Color(0.013, 0.025, 0.039, 0.88))
	var head := foot - Vector2(size.x * 0.462, size.y * 0.29)
	halo(art, canvas, clip, head - Vector2(52.0, 3.0), Vector2(208.0, 82.0), Color(1.0, 0.77, 0.37, 0.33))
	halo(art, canvas, clip, Vector2(head.x - 46.0, TRACK_Y + 8.0), Vector2(207.0, 35.0),
		Color(1.0, 0.72, 0.32, 0.29 + 0.035 * sin(time * 6.0)))
	canvas.draw_set_transform(foot, 0.0, Vector2(-1.0, 1.0))
	canvas.draw_texture_rect(tram, Rect2(-Vector2(size.x * 0.5, size.y * 0.99), size), false, Color("d4d8e9"))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var pole := Vector2(x + size.x * 0.338, WIRE_Y)
	var current := maxf(0.0, sin(time * 5.3 + x * 0.009))
	var spark := pow(current, 17.0)
	halo(art, canvas, clip, pole, Vector2(36.0, 27.0), Color(0.31, 0.74, 1.0, spark * 0.78))
	if spark > 0.14:
		for i in 4:
			var out := Vector2(5.0 + i * 4.0, (float(i) - 1.7) * 4.0)
			canvas.draw_line(pole + out * (1.0 - spark), pole + out,
				Color(0.68, 0.89, 1.0, spark), 1.25, true)
	for i in 5:
		var window := foot + Vector2((i - 2) * 48, -73.0)
		halo(art, canvas, clip, window, Vector2(51.0, 40.0),
			Color(1.0, 0.57, 0.21, 0.16 + 0.04 * sin(time * 6.3 + i)))

func paint_rain(canvas: Node2D, clip: Rect2, travelled: float, time: float) -> void:
	for i in 51:
		var x := fposmod(i * 152.3 - travelled * 0.49 + time * 52.0, 1770.0) - 158.0
		var top := clip.position.y
		var height := maxf(1.0, CURB_Y - top)
		var y := top + fposmod(i * 94.7 + time * (338.0 + (i % 5) * 35.0), height)
		if x >= clip.position.x + 8.0 and x <= clip.end.x - 8.0:
			canvas.draw_line(Vector2(x, y), Vector2(x + 3.4, y + 12.6), Color(0.66, 0.75, 0.91, 0.15), 1.0, true)

func halo(art, canvas: Node2D, clip: Rect2, center: Vector2, size: Vector2, tint: Color) -> void:
	art.draw_clipped(canvas, art.mist_texture(), Rect2(center - size * 0.5, size),
		tint, clip.position.x, clip.end.x)
