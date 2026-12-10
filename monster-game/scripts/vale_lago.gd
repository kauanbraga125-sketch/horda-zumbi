extends "res://scripts/vale_anomalias.gd"
## Animated lake between the town and the eastern forest.

const LAKE_HORIZON := FLOOR - 218.0
const LAKE_FOREGROUND := FLOOR + 56.0
const FAR_SHORE_HEIGHT := 311.0
const FAR_SHORE_Y := LAKE_HORIZON + 17.0
const CASCADE_HEAD := Vector2(0.823, 0.431)
const CASCADE_FOOT := Vector2(0.816, 0.955)
const ISLANDS := [
	[&"ilha", 0.780, 0.20, Vector2(68.0, 44.0), Color("9bb2ba")],
	[&"ilha_rosto", 0.687, 0.28, Vector2(164.0, 118.0), Color("a0aeb9")],
	[&"ilha_castor", 0.630, 0.354, Vector2(279.0, 129.0), Color("b5bec0")],
	[&"ilha_pesca", 0.733, 0.48, Vector2(311.0, 146.0), Color("bcc3bb")],
]
const BEAVER_LEDGE := Vector2(0.34, 0.855)
const LOOKOUT_MECHANIC := Vector2(0.398, 0.794)
const LOOKOUT_UNCLE := Vector2(0.681, 0.803)
const ROCK_FISSURES: Array[Vector2] = [Vector2(0.311, 0.777), Vector2(0.706, 0.775)]
const MECHANIC_LIGHT: Array[Vector2] = [Vector2(0.858, 0.326), Vector2(0.943, 0.390), Vector2(0.925, 0.115)]
const SERPENT_FRAMES := [&"serpente_0", &"serpente_1", &"serpente_2"]
const SERPENT_EYES: Array[Vector2] = [Vector2(0.787, 0.217), Vector2(0.775, 0.102), Vector2(0.851, 0.318)]
const BEAVER_FRAMES := [&"castor_0", &"castor_1", &"castor_2"]
const SWIMMER_FRAMES := [&"nadador_0", &"nadador_1", &"nadador_2"]
const LOOKOUT_MECHANIC_FRAMES := [&"vigia_0", &"vigia_1", &"vigia_2"]
const LOOKOUT_UNCLE_FRAMES := [&"isca_0", &"isca_1", &"isca_2"]

var lake_face: CanvasTexture
var far_shore: Texture2D

func prepare_lake() -> void:
	lake_face = repeat_surface(load_art("agua-lago").get_image())
	far_shore = load_art("encosta-lago")

func canyon_edges(travel: float, length: float, depth: float) -> Vector2:
	var d := clampf(depth, 0.0, 1.0)
	var perspective := pow(d, 1.12)
	var rate := lerpf(0.42, 1.0, perspective)
	var left := screen_x(travel, length, lerpf(0.536, LAKE_START - 0.031, d), rate)
	var right := screen_x(travel, length, lerpf(0.813, LAKE_END + 0.024, d), rate)
	return Vector2(left - sin(d * PI) * 37.0, right + sin(d * PI) * 44.0)

func paint_canyon_lake(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float, cast: Dictionary) -> void:
	var far := canyon_edges(travel, length, 0.0)
	var near := canyon_edges(travel, length, 1.0)
	if minf(far.x, near.x) > clip.end.x + 138.0 or maxf(far.y, near.y) < clip.position.x - 138.0:
		return
	paint_water_plane(canvas, clip, travel, length, time)
	var shore := Rect2(far.x - 105.0, FAR_SHORE_Y - FAR_SHORE_HEIGHT, far.y - far.x + 210.0, FAR_SHORE_HEIGHT)
	var land := Rect2(Vector2.ZERO, far_shore.get_size())
	paint_water_reflection(canvas, far_shore, land, shore, clip, 135.0, 0.48, time)
	draw_clipped(canvas, far_shore, shore, clip, land, Color("c4c7d5"))
	paint_cascade(canvas, shore, clip, time)
	paint_canyon_ripples(canvas, clip, travel, length, time)
	paint_distant_lake(canvas, clip, travel, length, time, cast)
	var progress := travel / length
	paint_lake_shadow(canvas, clip, travel, length, time, progress)
	for site: Array in ISLANDS:
		var island := paint_canyon_island(canvas, clip, travel, length, site, time, cast)
		if not island.grow(106.0).intersects(clip):
			continue
		match site[0]:
			&"ilha_castor":
				paint_lake_beaver(canvas, clip, island, progress, time, cast)
			&"ilha_rosto":
				paint_island_eyes(canvas, clip, island, progress, time)
			&"ilha_pesca":
				paint_fishing_lookout(canvas, clip, island, progress, time, cast)
	paint_lake_serpent(canvas, clip, travel, length, time, cast)
	paint_lake_swimmer(canvas, clip, travel, length, time, cast)

func paint_distant_lake(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float, cast: Dictionary) -> void:
	var progress := travel / length
	var edges := canyon_edges(travel, length, 0.15)
	var water := band(clip, edges.x + 22.0, edges.y - 12.0)
	if not water.has_area():
		return
	var watch := Vector2(screen_x(travel, length, 0.680, 0.42), LAKE_HORIZON + 22.0)
	var hut: Dictionary = cast[&"mirante_distante"]
	var terrace := lake_actor_box(hut, watch, 77.0)
	paint_at_waterline(canvas, hut, terrace, watch.y, water, Color("8797a8"), time, 0.32)
	var cabin_lamp := terrace.position + terrace.size * Vector2(0.645, 0.334)
	light(canvas, cabin_lamp, Vector2(28.0, 32.0), Color(1.0, 0.67, 0.33, 0.47 + 0.10 * sin(time * 1.91)), water)

	var reef_at := Vector2(screen_x(travel, length, 0.751, 0.447), LAKE_HORIZON + 39.0)
	var reef: Dictionary = cast[&"recife_lanterna"]
	var rocks := lake_actor_box(reef, reef_at, 56.0)
	paint_at_waterline(canvas, reef, rocks, reef_at.y, water, Color("8294a9"), time, 0.39)
	var beacon := rocks.position + rocks.size * Vector2(0.573, 0.273)
	light(canvas, beacon, Vector2(32.0, 26.0), Color(1.0, 0.71, 0.31, 0.38 + 0.18 * sin(time * 2.42)), water)
	light(canvas, reef_at + Vector2(0.0, 6.0), Vector2(109.0, 3.0), Color(0.67, 0.86, 0.89, 0.30), water)

	var drift := smoothstep(0.505, 0.751, progress)
	var boat_at := Vector2(screen_x(travel, length, 0.586, 0.50) + 79.0 * drift - 24.0, LAKE_HORIZON + 59.0)
	var boat: Dictionary = cast[&"barco_lanterna"]
	var hull := lake_actor_box(boat, boat_at + Vector2(0.0, sin(time * 1.41) * 2.0), 43.0)
	if hull.grow(40.0).intersects(water):
		paint_at_waterline(canvas, boat, hull, boat_at.y, water, Color("a5bdc1"), time, 0.41)
		var lantern := hull.position + hull.size * Vector2(0.048, 0.278)
		var glow_alpha := 0.66 + 0.18 * sin(time * 3.76)
		light(canvas, lantern, Vector2(38.0, 36.0), Color(0.99, 0.67, 0.37, glow_alpha), water)
		light(canvas, Vector2(lantern.x + sin(time * 2.0) * 2.0, boat_at.y + 8.0), Vector2(31.0, 9.0),
			Color(1.0, 0.76, 0.41, glow_alpha * 0.48), water)
		paint_lake_wake(canvas, boat_at + Vector2(-15.0, 0.0), hull.size.x * 0.89, 0.28, water, time * 0.72)

	var life := clampf((progress - 0.584) / 0.113, 0.0, 1.0)
	var surfaced := sin(life * PI)
	if surfaced < 0.01:
		return
	var waterline := Vector2(screen_x(travel, length, 0.718, 0.49) + 52.0 * life, LAKE_HORIZON + 52.0)
	var creature: Dictionary = cast[&"sombra_do_lago"]
	var current := lake_actor_box(creature, waterline + Vector2(0.0, 39.0 * (1.0 - surfaced)), 39.0)
	paint_at_waterline(canvas, creature, current, waterline.y, water, Color(0.58, 0.73, 0.81, surfaced * 0.84), time, 0.30)
	paint_lake_wake(canvas, waterline, maxf(88.0, current.size.x), surfaced * 0.44, water, time * 0.82)

func paint_water_plane(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float) -> void:
	const ROWS := 14
	const COLUMNS := 6
	var top := maxf(LAKE_HORIZON, clip.position.y)
	var bottom := clip.end.y
	if bottom <= top:
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	for row in range(ROWS):
		var y := lerpf(top, bottom, float(row) / (ROWS - 1))
		var d := clampf((y - LAKE_HORIZON) / (LAKE_FOREGROUND - LAKE_HORIZON), 0.0, 1.0)
		var edge := canyon_edges(travel, length, d)
		var feather := lerpf(105.0, 49.0, d)
		var tone := Color(1.32, 1.38, 1.52).lerp(Color(0.82, 0.93, 1.04), d)
		var distance_haze := smoothstep(0.0, 0.055, d)
		var span := lerpf(490.0, 980.0, d)
		var swash := sin(y * 0.071 + time * 1.23) * lerpf(3.0, 12.5, d)
		for col in range(COLUMNS):
			var x := lerpf(edge.x + feather, edge.y - feather, float(col - 1) / (COLUMNS - 3))
			if col == 0:
				x = edge.x - feather
			elif col == COLUMNS - 1:
				x = edge.y + feather
			x = clampf(x, clip.position.x, clip.end.x)
			var shore_fade := smoothstep(edge.x - feather, edge.x + feather, x)
			shore_fade *= 1.0 - smoothstep(edge.y - feather, edge.y + feather, x)
			points.append(Vector2(x, y))
			colors.append(Color(tone, distance_haze * shore_fade))
			var u := (x + travel * 0.48 + swash) / span - time * lerpf(0.012, 0.034, d)
			var v := 0.17 + sqrt(d) * 1.46 + 0.029 * sin(time * 0.97 - d * 5.6)
			uvs.append(Vector2(u, v))
	draw_surface(canvas, COLUMNS, points, colors, uvs, lake_face)

func paint_water_reflection(canvas: Node2D, texture: Texture2D, source: Rect2, object: Rect2, clip: Rect2,
		reflection_height: float, strength: float, time: float) -> void:
	var mirror := Rect2(object.position.x, object.end.y - 1.0, object.size.x, reflection_height)
	var visible := mirror.intersection(clip)
	if not visible.has_area():
		return
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	const ROWS := 12
	for row in range(ROWS):
		var y := lerpf(visible.position.y, visible.end.y, float(row) / (ROWS - 1))
		var d := (y - mirror.position.y) / mirror.size.y
		var sway := sin(d * 18.0 - time * 1.85) * d * 10.0 + sin(d * 54.0 + time * 1.50) * d * 3.6
		var alpha := (1.0 - smoothstep(0.19, 1.0, d)) * (0.88 + 0.12 * sin(d * 86.0 + time))
		var tint := Color(0.56, 0.82, 0.92, strength * alpha)
		for x in [visible.position.x, visible.end.x]:
			var sample_x := clampf((x - mirror.position.x + sway) / mirror.size.x, 0.0, 1.0)
			var sample := source.position + source.size * Vector2(sample_x, lerpf(0.995, 0.05, d))
			points.append(Vector2(x, y))
			uvs.append(sample / texture.get_size())
			colors.append(tint)
	draw_surface(canvas, 2, points, colors, uvs, texture)

func paint_canyon_island(canvas: Node2D, clip: Rect2, travel: float, length: float, site: Array,
		time: float, cast: Dictionary) -> Rect2:
	var depth: float = site[2]
	var x := screen_x(travel, length, site[1], lerpf(RIDGE_RATE, 1.0, depth))
	var y := lerpf(FAR_SHORE_Y + 20.0, LAKE_FOREGROUND, depth)
	var art: Dictionary = cast.get(site[0], regions[&"ilha"])
	var size: Vector2 = site[3]
	var box := Rect2(Vector2(x, y) - size * Vector2(0.5, art.base), size)
	if not box.grow(65.0).intersects(clip):
		return box
	light(canvas, Vector2(x, y), Vector2(box.size.x * 1.12, 14.0), Color(0.14, 0.31, 0.37, 0.56), clip)
	paint_water_reflection(canvas, art.texture, art.region, box, clip, size.y * 0.38, 0.46, time)
	draw_clipped(canvas, art.texture, box, clip, art.region, site[4])
	light(canvas, Vector2(x + 9.0, y + 0.9), Vector2(box.size.x * 0.84, 3.8),
		Color(0.48, 0.81, 0.83, 0.35 + 0.06 * sin(time * 2.1)), clip)
	paint_lake_wake(canvas, Vector2(x + 4.0, y + 1.0), box.size.x * 0.71, 0.31, clip, time + site[1] * 7.3)
	return box

func paint_island_eyes(canvas: Node2D, clip: Rect2, island: Rect2, progress: float, time: float) -> void:
	var presence := smoothstep(0.611, 0.638, progress) * (1.0 - smoothstep(0.686, 0.717, progress))
	if presence < 0.01:
		return
	var blink := smoothstep(0.06, 0.18, absf(fposmod(time + 0.54, 1.49) - 0.28))
	var shine := presence * blink * (0.76 + 0.24 * sin(time * 6.2))
	for opening in ROCK_FISSURES:
		var eye := island.position + island.size * opening
		light(canvas, eye, Vector2(28.0, 18.0), Color(0.44, 0.83, 0.63, shine * 0.43), clip)
		light(canvas, eye, Vector2(11.0, 4.8), Color(0.65, 0.97, 0.61, shine), clip)
		light(canvas, Vector2(eye.x + 4.0 * sin(time * 2.0), island.end.y + 6.0), Vector2(35.0, 5.0),
			Color(0.41, 0.87, 0.62, shine * 0.37), clip)

func paint_lake_shadow(canvas: Node2D, clip: Rect2, travel: float, length: float,
		time: float, progress: float) -> void:
	var trace := smoothstep(0.669, 0.699, progress) * (1.0 - smoothstep(0.728, 0.75, progress))
	if trace <= 0.01:
		return
	var sweep := smoothstep(0.668, 0.749, progress)
	var x := screen_x(travel, length, 0.740, 0.65) - sweep * 251.0
	var surface := Vector2(x, lerpf(LAKE_HORIZON, LAKE_FOREGROUND, 0.49) + sin(time * 2.91) * 3.5)
	if not clip.grow(208.0).has_point(surface):
		return
	for part in range(5):
		var tail := Vector2(float(part) * 38.0, sin(time * 3.9 - float(part) * 0.84) * (5.0 + part * 2.0))
		var width := 99.0 - part * 14.0
		light(canvas, surface + tail, Vector2(width, 29.0 - part * 4.1),
			Color(0.034, 0.12, 0.15, trace * (0.69 - part * 0.075)), clip)
	paint_lake_wake(canvas, surface - Vector2(9.0, 8.0), 124.0, trace * 0.52, clip, time + 0.39)

func paint_fishing_lookout(canvas: Node2D, clip: Rect2, island: Rect2, progress: float,
		time: float, cast: Dictionary) -> void:
	var alert := progress > 0.665 and progress < 0.714
	var mechanic_pose := 2 if alert else (1 if sin(time * 2.8) > -0.30 else 0)
	var uncle_pose := 2 if alert else (1 if sin(time * 2.67 + 1.32) > 0.61 else 0)
	var mechanic: Dictionary = cast[LOOKOUT_MECHANIC_FRAMES[mechanic_pose]]
	var uncle: Dictionary = cast[LOOKOUT_UNCLE_FRAMES[uncle_pose]]
	var mechanic_foot := island.position + island.size * LOOKOUT_MECHANIC
	var uncle_foot := island.position + island.size * LOOKOUT_UNCLE
	var box := lake_actor_box(mechanic, mechanic_foot, 73.0)
	var other := lake_actor_box(uncle, uncle_foot, 67.0)
	if box.intersects(clip):
		var origin := box.position + box.size * MECHANIC_LIGHT[mechanic_pose]
		var aim := Vector2(134.0, -35.0 if mechanic_pose == 2 else 14.0 + sin(time * 3.1) * 7.0)
		var pulse := 0.43 + 0.12 * sin(time * 7.3) + 0.07 * sin(time * 19.0)
		if mechanic_pose > 0:
			var beam := PackedVector2Array([origin, origin + aim - Vector2(0.0, 22.0), origin + aim,
				origin + aim + Vector2(0.0, 22.0)])
			var tint := Color(1.0, 0.82, 0.40, pulse)
			var falloff := PackedColorArray([tint, Color(tint, 0.0), Color(tint, pulse * 0.30), Color(tint, 0.0)])
			canvas.draw_polygon(beam, falloff)
		light(canvas, mechanic_foot, Vector2(45.0, 8.0), Color(0.13, 0.14, 0.122, 0.71), clip)
		draw_clipped(canvas, mechanic.texture, box, clip, mechanic.region, Color("d2c0ae"))
		light(canvas, origin, Vector2(23.0, 20.0), Color(1.0, 0.86, 0.52, pulse + 0.17), clip)
	if other.intersects(clip):
		light(canvas, uncle_foot, Vector2(42.0, 7.0), Color(0.15, 0.14, 0.115, 0.69), clip)
		draw_clipped(canvas, uncle.texture, other, clip, uncle.region, Color("d4bda9"))
		if uncle_pose != 0:
			var lure := other.position + other.size * Vector2(0.850, 0.342)
			var spark := smoothstep(0.76, 0.98, sin(time * 5.4))
			light(canvas, lure, Vector2(17.0, 15.0), Color(1.0, 0.73, 0.33, spark * 0.71), clip)

func paint_lake_serpent(canvas: Node2D, clip: Rect2, travel: float, length: float,
		time: float, cast: Dictionary) -> void:
	var progress := travel / length
	if progress < 0.555 or progress > 0.694:
		return
	var course := smoothstep(0.566, 0.685, progress)
	var x := screen_x(travel, length, 0.663, 0.64) + (course - 0.5) * 128.0
	var surface := Vector2(x, lerpf(LAKE_HORIZON, LAKE_FOREGROUND, 0.555) + 1.4 * sin(time * 2.8))
	if not clip.grow(220.0).has_point(surface):
		return
	var disturbance := smoothstep(0.555, 0.592, progress) * (1.0 - smoothstep(0.665, 0.694, progress))
	light(canvas, surface + Vector2(-27.0, 15.0), Vector2(285.0, 41.0),
		Color(0.065, 0.13, 0.16, disturbance * 0.71), clip)
	var rise := smoothstep(0.584, 0.617, progress) * (1.0 - smoothstep(0.649, 0.680, progress))
	if rise > 0.002:
		var frame := 0 if progress < 0.611 else (1 if progress < 0.652 else 2)
		var asset: Dictionary = cast[SERPENT_FRAMES[frame]]
		var base := surface + Vector2(0.0, 173.0 * (1.0 - rise) + 23.0)
		var box := lake_actor_box(asset, base, 188.0)
		paint_at_waterline(canvas, asset, box, surface.y, clip, Color("bdc8bd"), time, 0.54)
		var iris := box.position + box.size * SERPENT_EYES[frame]
		if iris.y < surface.y - 4.0:
			var pulse := 0.63 + 0.13 * sin(time * 9.0) + 0.08 * sin(time * 24.0)
			light(canvas, iris, Vector2(39.0, 32.0), Color(1.0, 0.55, 0.18, pulse * 0.73), clip)
			light(canvas, iris, Vector2(11.0, 11.0), Color(1.0, 0.80, 0.43, pulse), clip)
	paint_lake_wake(canvas, surface, 213.0, disturbance * (0.63 + rise * 0.34), clip, time)
	paint_lake_splash(canvas, surface, (progress - 0.597) / 0.029, 1.0, clip)
	paint_lake_splash(canvas, surface + Vector2(27.0, 2.0), (progress - 0.663) / 0.028, 0.79, clip)

func paint_lake_swimmer(canvas: Node2D, clip: Rect2, travel: float, length: float,
		time: float, cast: Dictionary) -> void:
	var progress := travel / length
	if progress < 0.619 or progress > 0.673:
		return
	var dive := smoothstep(0.651, 0.672, progress)
	var height := 95.0
	var x := screen_x(travel, length, 0.697, 0.58) + dive * 57.0 + sin(time * 2.7) * 6.0
	var surface := Vector2(x, lerpf(LAKE_HORIZON, LAKE_FOREGROUND, 0.425) + 1.35 * sin(time * 4.2))
	if not clip.grow(120.0).has_point(surface):
		return
	var emerge := smoothstep(0.619, 0.632, progress) * (1.0 - dive)
	var pose := 0 if progress < 0.635 else (1 if progress < 0.651 else 2)
	var asset: Dictionary = cast[SWIMMER_FRAMES[pose]]
	var box := lake_actor_box(asset, surface + Vector2(0.0, lerpf(height + 4.0, 36.0, emerge)), height)
	paint_at_waterline(canvas, asset, box, surface.y, clip, Color("b2d3cc"), time, 0.21)
	paint_lake_wake(canvas, surface, 74.0, emerge * 0.85, clip, time + 0.5)
	paint_lake_splash(canvas, surface, (progress - 0.653) / 0.020, 0.35, clip)

func paint_lake_beaver(canvas: Node2D, clip: Rect2, island: Rect2, progress: float, time: float,
		cast: Dictionary) -> void:
	if progress > 0.606:
		return
	var foot := island.position + island.size * BEAVER_LEDGE
	var jump := smoothstep(0.574, 0.602, progress)
	var pose := 0 if progress < 0.562 and sin(time * 10.0) > -0.32 else 1
	if progress >= 0.574:
		pose = 2
	var asset: Dictionary = cast[BEAVER_FRAMES[pose]]
	var landing := Vector2(island.position.x - 22.0, island.end.y + 1.0)
	var move := foot.lerp(landing + Vector2(-16.0, 45.0), jump)
	move.y -= 23.0 * sin(jump * PI)
	var box := lake_actor_box(asset, move, 34.0)
	if jump < 0.03:
		light(canvas, foot, Vector2(31.0, 6.0), Color(0.11, 0.19, 0.16, 0.64), clip)
	paint_at_waterline(canvas, asset, box, landing.y, clip, Color("d1c7b6"), time, 0.45)
	paint_lake_splash(canvas, landing, (progress - 0.590) / 0.016, 0.36, clip)

func lake_actor_box(art: Dictionary, foot: Vector2, height: float) -> Rect2:
	var box := sprite_box(art, foot, height * float(art.height_scale))
	box.position.x += (0.5 - float(art.pivot_x)) * box.size.x
	return box

func paint_at_waterline(canvas: Node2D, asset: Dictionary, box: Rect2, water_y: float, clip: Rect2,
		tint: Color, time: float, reflection: float) -> void:
	var exposed := Rect2(box.position, Vector2(box.size.x, clampf(water_y - box.position.y, 0.0, box.size.y)))
	if not exposed.has_area():
		return
	var source: Rect2 = asset.region
	var visible_source := Rect2(source.position, Vector2(source.size.x, source.size.y * exposed.size.y / box.size.y))
	if exposed.end.y >= water_y - 2.5:
		paint_water_reflection(canvas, asset.texture, visible_source, exposed, clip, exposed.size.y * reflection, 0.39, time)
	draw_clipped(canvas, asset.texture, exposed, clip, visible_source, tint)

func paint_lake_wake(canvas: Node2D, at: Vector2, width: float, strength: float, clip: Rect2, time: float) -> void:
	for i in range(3):
		var age := fposmod(time * 0.67 + float(i) / 3.0, 1.0)
		var fade := sin(age * PI) * (1.0 - age * 0.58) * strength
		var size := Vector2(width * lerpf(0.45, 1.42, age), 2.4 + age * 4.0)
		light(canvas, at + Vector2(age * 12.0, 2.0 + age * 20.0), size,
			Color(0.63, 0.92, 0.94, fade * 0.72), clip)

func paint_lake_splash(canvas: Node2D, at: Vector2, age: float, size: float, clip: Rect2) -> void:
	if age <= 0.0 or age >= 1.0:
		return
	var spread := smoothstep(0.0, 0.84, age)
	for i in range(11):
		var side := float(i - 5) / 5.0
		var peak := (53.0 - absf(side) * 27.0) * (0.8 + 0.2 * sin(i * 3.4))
		var drop := at + Vector2(side * (22.0 + spread * 111.0), -sin(age * PI) * peak) * size
		if clip.has_point(drop):
			canvas.draw_circle(drop, maxf(1.1, 3.25 * size * (1.0 - age * 0.67)),
				Color(0.75, 0.94, 0.94, 0.74 * (1.0 - age)), true, -1.0, true)
	var foam := Vector2(168.0 + 110.0 * spread, 6.0 + 8.0 * spread) * size
	light(canvas, at + Vector2(0.0, spread * 10.0), foam, Color(0.65, 0.89, 0.92, 0.66 * (1.0 - age)), clip)

func paint_canyon_ripples(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float) -> void:
	for row in range(9):
		var d := 0.09 + float(row) * 0.104
		var y := lerpf(LAKE_HORIZON + 8.0, LAKE_FOREGROUND, d)
		var edge := canyon_edges(travel, length, d)
		var water := band(clip, edge.x + 55.0, edge.y - 55.0)
		if not water.has_area() or y < clip.position.y - 12.0 or y > clip.end.y + 12.0:
			continue
		var spacing := lerpf(117.0, 249.0, d)
		var drift := travel * lerpf(0.41, 0.89, d) - time * lerpf(4.5, 18.0, d) + row * 103.0
		var first := floori((water.position.x + drift) / spacing) - 1
		var end := ceili((water.end.x + drift) / spacing) + 1
		for i in range(first, end):
			var phase := time * (1.2 + 0.35 * d) + i * 1.43 + row * 2.701
			var x := i * spacing - drift + sin(phase * 0.45) * 29.0
			var p := Vector2(x, y + 7.0 * sin(phase * 0.61) + 2.3 * sin(phase))
			var spread := lerpf(69.0, 182.0, d) * (0.82 + 0.18 * sin(phase + 1.1))
			var gleam := 0.16 + 0.27 * smoothstep(-0.22, 0.88, sin(phase))
			light(canvas, p, Vector2(spread * 1.22, lerpf(3.2, 7.7, d)),
				Color(0.51, 0.80, 0.87, gleam * 0.45), water)
			light(canvas, p + Vector2(spread * 0.13, -1.4), Vector2(spread * 0.59, lerpf(1.9, 4.2, d)),
				Color(0.62, 0.92, 0.92, gleam), water)

func paint_cascade(canvas: Node2D, shore: Rect2, clip: Rect2, time: float) -> void:
	var tip := shore.position + shore.size * CASCADE_HEAD
	var basin := shore.position + shore.size * CASCADE_FOOT
	if not clip.grow(95.0).has_point(basin):
		return
	for drop in range(7):
		var age := fposmod(time * 0.69 + drop * 0.163, 1.0)
		var p := tip.lerp(basin, age) + Vector2(sin(drop * 2.39) * 4.0, 0.0)
		light(canvas, p, Vector2(2.9, 20.0 + age * 13.0),
			Color(0.66, 0.88, 0.92, 0.38 * sin(age * PI)), clip)
	for wave in range(3):
		var age := fposmod(time * 0.66 + float(wave) / 3.0, 1.0)
		light(canvas, basin + Vector2(age * 14.0, 7.0 + age * 20.0), Vector2(34.0 + age * 93.0, 4.0),
			Color(0.62, 0.87, 0.90, 0.38 * (1.0 - age)), clip)
