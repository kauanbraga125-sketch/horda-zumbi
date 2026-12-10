extends RefCounted

const ART := "historia/beco-das-oficinas/"
const ARRIVAL := "historia/chegada-cidade/"
const CAMEOS = preload("res://scripts/city_arrival_cameos.gd")
const ARRIVAL_FX = preload("res://scripts/city_arrival_fx.gd")
const FLY = preload("res://scripts/fly_approved_sprite.gd")
const FIRE = preload("res://scripts/city_arrival_fire.gd")
const Collapse = preload("res://scripts/city_alley_collapse.gd")

const CRASH_PROGRESS := 0.66
const CRASH_SCREEN_X := Collapse.SCREEN_X
const FLY_LAP_SECONDS := 8.7
const CELL := Vector2(448.0, 448.0)
const HUNTER_FEET := Vector2(224.0, 399.0)
const TOAD_FEET := Vector2(224.0, 375.0)
const RESIDENT_HEIGHTS := [94.0, 92.0]
const CART_HEIGHT := 106.0

var impact_played := false
var cameos := CAMEOS.new()
var crash_fire := FIRE.new()
var collapse := Collapse.new()
var ghost: Texture2D
var hunter: Texture2D
var toad: Texture2D
var cart: Texture2D

func load_art(art) -> bool:
	if ghost == null:
		ghost = art.landscape(ARRIVAL + "parodias/gosma")
	if hunter == null:
		hunter = art.landscape(ART + "cacador")
	if toad == null:
		toad = art.landscape(ART + "sapo")
	if cart == null:
		cart = art.landscape(ARRIVAL + "carroca")
	if crash_fire.atlas == null:
		crash_fire.atlas = art.landscape(ARRIVAL + "lampioes-e-fogo")
	var has_tower := collapse.load_art(art)
	return ghost != null and hunter != null and toad != null and cart != null and crash_fire.atlas != null and has_tower

func update(scenery, travelled: float, impact_at: float) -> void:
	if not impact_played and travelled >= impact_at:
		impact_played = true
		scenery.events.append("background_crash")

static func fly_point(phase: float) -> Vector2:
	var dive := maxf(0.0, -sin(phase))
	var x := 760.0 + cos(phase) * 332.0 + sin(phase * 2.0) * 53.0
	var low_pass := (1.0 - smoothstep(605.0, 875.0, x)) * 33.0
	return Vector2(x, 254.0 - sin(phase * 2.0) * 28.0 + pow(dive, 1.45) * 100.0
		+ sin(phase * 5.0) * 8.0 + low_pass)

func paint_fly(scenery, canvas: Node2D, clip: Rect2, time: float) -> void:
	var phase := time * TAU / FLY_LAP_SECONDS + 0.72
	var depth := maxf(0.0, -sin(phase))
	var foot := fly_point(phase)
	if not clip.grow(100.0).has_point(foot):
		return
	var atlas: Texture2D = scenery.actor.fly_approved.textures.get("voo")
	if atlas == null:
		return
	var velocity := fly_point(phase + 0.025) - foot
	var bank := clampf(atan2(velocity.y, maxf(absf(velocity.x), 4.5)), -0.35, 0.34)
	var height := lerpf(74.0, 102.0, depth)
	var frame := FLY.wing_phase(time * 1.13)
	var source := Rect2(Vector2(frame % FLY.COLUMNS, floori(float(frame) / FLY.COLUMNS)) * FLY.CELL, FLY.CELL)
	var shade := Color("9399bb").lerp(Color("c3b5d7"), depth)
	var direction := -1.0 if velocity.x < 0.0 else 1.0
	canvas.draw_set_transform(foot, bank * direction, Vector2(direction, 1.0))
	canvas.draw_texture_rect_region(atlas, FLY.draw_rect(height), source, shade)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_rooftops(scenery, canvas: Node2D, clip: Rect2, travelled: float,
		impact_at: float, time: float, clock_face: Vector2, bell_age: float, yard_y: float, scroll: float) -> void:
	paint_flock(canvas, clip, clock_face, bell_age)
	collapse.paint(scenery, canvas, clip, travelled - impact_at, time, yard_y, scroll, crash_fire)

func paint_flock(canvas: Node2D, clip: Rect2, clock: Vector2, age: float) -> void:
	for index in 7:
		var flight := age - 0.10 - float(index) * 0.083
		if flight <= 0.0 or flight >= 3.1:
			continue
		var direction := -1.0 if index % 3 == 0 else 1.0
		var position := clock + Vector2(direction * (22.0 + flight * (71.0 + index * 5.0)),
			-27.0 - flight * (28.0 + index * 3.4) + sin(flight * 5.5 + index) * 10.0)
		if not clip.has_point(position):
			continue
		var flap := sin(flight * 34.0 + index) * 5.2
		var wing := PackedVector2Array([
			position + Vector2(-10.0, flap), position + Vector2(-5.0, -1.0),
			position + Vector2(0.0, 3.2), position + Vector2(5.0, -1.0),
			position + Vector2(10.0, flap),
		])
		canvas.draw_polyline(wing, Color(0.034, 0.052, 0.085, 0.88), 2.0, true)

func paint_courtyard(scenery, canvas: Node2D, yard: Rect2, clip: Rect2,
		tile: int, time: float, floor_y: float) -> void:
	if not yard.grow(46.0).intersects(clip) or posmod(tile, 3) == 1:
		return
	var phase := fposmod(time * 0.24 + tile * 0.36, 1.0)
	var reverse := posmod(tile, 2) == 0
	var across := 1.0 - phase if reverse else phase
	var foot := Vector2(lerpf(yard.position.x + 22.0, yard.end.x - 22.0, across), floor_y)
	var shade := Color(0.45, 0.49, 0.62, smoothstep(0.0, 0.12, phase) * (1.0 - smoothstep(0.89, 1.0, phase)))
	glow(scenery.cemetery_art, canvas, clip, foot + Vector2(0.0, 1.0),
		Vector2(42.0, 8.0), Color(0.013, 0.018, 0.026, shade.a * 0.80))
	paint_person(scenery, canvas, posmod(tile, 2), foot, 0.82, time, reverse, shade)

func paint_doorway(scenery, canvas: Node2D, facade: Rect2, clip: Rect2, foundry: bool,
		tile: int, time: float, wall_y: float, walk_y: float) -> void:
	if foundry:
		paint_foundry_worker(scenery, canvas, clip, facade, tile, time, wall_y)
	var door_x := facade.position.x + facade.size.x * (0.644 if foundry else 0.621)
	var stride := HordeRun.ANCHOR + 750.0 + posmod(tile, 3) * 66.0 - door_x
	if stride <= 2.0:
		return
	var reverse := not foundry
	var direction := -1.0 if reverse else 1.0
	var depth := smoothstep(0.0, 108.0, stride)
	var foot := Vector2(door_x + direction * maxf(0.0, stride - 25.0) * (0.40 if foundry else 0.32),
		lerpf(wall_y - 1.0, walk_y, depth))
	if not clip.grow(74.0).has_point(foot):
		return
	var warm := exp(-absf(foot.x - door_x) / 112.0)
	var tint := Color("9ca5c5").lerp(Color("e9c093"), warm * (0.45 if foundry else 0.76))
	tint.a = smoothstep(0.0, 36.0, stride)
	glow(scenery.cemetery_art, canvas, clip, foot, Vector2(55.0 * depth + 12.0, 8.0),
		Color(0.019, 0.023, 0.041, 0.67 * tint.a))
	if warm > 0.1:
		glow(scenery.cemetery_art, canvas, clip, foot + Vector2(9.0, 2.0), Vector2(68.0, 15.0),
			Color(1.0, 0.61, 0.32, 0.23 * warm * tint.a))
	var kind := posmod(tile + int(foundry), 2)
	paint_person(scenery, canvas, kind, foot, lerpf(0.86, 1.0, depth),
		time * (1.07 + posmod(tile, 4) * 0.035), reverse, tint)

func paint_foundry_worker(scenery, canvas: Node2D, clip: Rect2, facade: Rect2,
		tile: int, time: float, wall_y: float) -> void:
	var foot := Vector2(facade.position.x + facade.size.x * 0.302, wall_y - 1.0)
	if not clip.grow(62.0).has_point(foot):
		return
	var startled := (HordeRun.ANCHOR + 240.0 - foot.x) / 290.0
	var actor := {"state": "normal", "worker_clip": "defesa" if startled >= 0.0 else "desastrado",
		"worker_time": startled if startled >= 0.0 else time + posmod(tile, 4) * 0.69}
	glow(scenery.cemetery_art, canvas, clip, foot, Vector2(48.0, 6.0), Color(0.033, 0.020, 0.022, 0.64))
	scenery.art.worker.paint(canvas, actor, foot, 80.0, Color("9d8a83"))

func paint_person(scenery, canvas: Node2D, kind: int, foot: Vector2, scale: float,
		time: float, reverse: bool, tint: Color) -> void:
	var height: float = RESIDENT_HEIGHTS[kind] * scale
	match kind:
		0:
			scenery.art.civil.paint(canvas, {"state": "normal", "civil_clip": "corrida",
				"civil_time": time, "civil_flip": reverse}, foot, height, tint)
		1:
			scenery.art.woman.paint(canvas, {"woman_clip": "run", "woman_time": time,
				"woman_reverse": reverse}, foot, height, tint)

func paint_street_cameos(scenery, canvas: Node2D, clip: Rect2, travelled: float,
		length: float, time: float, walk_y: float, sidewalk_scroll: float) -> void:
	var since_chase := travelled - length * 0.19
	var chase := since_chase / 458.0
	if chase >= 0.0 and chase < 3.7:
		paint_chase(scenery, canvas, clip, chase, since_chase * sidewalk_scroll, time, walk_y)
	var crossing := (travelled - length * 0.46) / 458.0
	if crossing >= 0.0 and crossing < 6.3:
		paint_toad_crossing(scenery, canvas, clip, crossing, walk_y)

func paint_chase(scenery, canvas: Node2D, clip: Rect2, age: float, camera_slide: float,
		time: float, walk_y: float) -> void:
	var lane_origin := 1515.0 - camera_slide
	var escape := smoothstep(1.42, 2.08, age)
	var ghost_foot := Vector2(lane_origin - 150.0 * age - 84.0 * escape,
		walk_y - 39.0 - sin(age * 6.6) * 10.0 - sin(escape * PI * 0.75) * 64.0)
	var run_distance := 157.0 * age + 25.0 * age * age
	var hunter_foot := Vector2(lane_origin + 142.0 - run_distance, walk_y)
	var nozzle := hunter_foot - Vector2(49.0, 62.0)
	if clip.grow(90.0).has_point(hunter_foot):
		glow(scenery.cemetery_art, canvas, clip, hunter_foot, Vector2(62.0, 10.0), Color(0.02, 0.02, 0.038, 0.66))
		var step := run_distance / 20.0
		paint_atlas(canvas, hunter, posmod(floori(step), 4), hunter_foot, HUNTER_FEET, 0.275,
			Color("bfb6cb"), true)
		var splash := fposmod(step, 2.0)
		if splash < 0.74:
			for i in 3:
				var drop := hunter_foot + Vector2(11.0 + splash * (17.0 + i * 5.0), -splash * (4.0 + i * 5.0))
				canvas.draw_circle(drop, 1.4, Color(0.53, 0.68, 0.82, (1.0 - splash / 0.74) * 0.64))
	var suction := smoothstep(0.78, 1.13, age) * (1.0 - smoothstep(1.55, 2.09, age))
	if suction > 0.0:
		var target := ghost_foot - Vector2(0.0, 22.0)
		for index in 8:
			var phase := fposmod(age * 1.8 + index * 0.128, 1.0)
			var wave := sin(phase * TAU + time * 15.0) * sin(phase * PI) * 12.0
			var point := target.lerp(nozzle, phase) + Vector2(0.0, wave)
			if clip.has_point(point):
				canvas.draw_circle(point, 2.1 - 0.74 * phase,
					Color(0.42, 0.97, 0.79, 0.74 * suction * sin(phase * PI)), true, -1.0, true)
		glow(scenery.cemetery_art, canvas, clip, nozzle, Vector2(31.0, 28.0),
			Color(0.28, 0.94, 0.67, 0.42 * suction))
	cameos.paint_cel(canvas, Transform2D.IDENTITY, ghost, posmod(floori(time * 14.0), 4), ghost_foot,
		Vector2(109.0, 101.0), Color(0.73, 0.97, 0.84, 0.90), clip, true)
	var fruit := ghost_foot - Vector2(20.0, 27.0)
	if clip.has_point(fruit):
		ARRIVAL_FX.paint_orange(canvas, fruit, 7.8, 0.91)

func paint_toad_crossing(scenery, canvas: Node2D, clip: Rect2, age: float, walk_y: float) -> void:
	if cart != null:
		var cart_foot := Vector2(-220.0 + age * 247.0, walk_y - 4.0)
		if clip.grow(120.0).has_point(cart_foot):
			var size := cart.get_size() * (CART_HEIGHT / cart.get_height())
			glow(scenery.cemetery_art, canvas, clip, cart_foot, Vector2(122.0, 13.0), Color(0.02, 0.023, 0.043, 0.77))
			canvas.draw_set_transform(cart_foot, sin(age * 20.0) * 0.017)
			canvas.draw_texture_rect(cart, Rect2(-size * Vector2(0.31, 0.994), size), false, Color("a9a4b5"))
			canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	var step := fposmod(age * 1.71, 1.0)
	var air := clampf((step - 0.17) / 0.72, 0.0, 1.0)
	var jump := sin(air * PI) * 44.0
	var hop := floorf(age * 1.71) + smoothstep(0.11, 0.98, step)
	var floor_foot := Vector2(1392.0 - hop * 137.0, walk_y + 6.0)
	var foot := floor_foot - Vector2(0.0, jump)
	if not clip.grow(82.0).has_point(foot):
		return
	var cel := 0 if step < 0.17 else (1 if step < 0.36 else (2 if step < 0.76 else 3))
	glow(scenery.cemetery_art, canvas, clip, floor_foot, Vector2(66.0 - jump * 0.48, 9.0),
		Color(0.015, 0.024, 0.040, 0.65 - jump * 0.009))
	paint_atlas(canvas, toad, cel, foot, TOAD_FEET, 0.244, Color("b7c4c4"), true)

func paint_atlas(canvas: Node2D, texture: Texture2D, frame: int, foot: Vector2,
		pivot: Vector2, scale: float, tint: Color, reverse: bool) -> void:
	if texture == null:
		return
	var source := Rect2(Vector2(frame % 2, floori(float(frame) / 2.0)) * CELL, CELL)
	canvas.draw_set_transform(foot, 0.0, Vector2(-scale if reverse else scale, scale))
	canvas.draw_texture_rect_region(texture, Rect2(-pivot, CELL), source, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func glow(art, canvas: Node2D, clip: Rect2, center: Vector2, size: Vector2, tint: Color) -> void:
	if tint.a > 0.01:
		art.draw_clipped(canvas, art.mist_texture(), Rect2(center - size * 0.5, size),
			tint, clip.position.x, clip.end.x)
