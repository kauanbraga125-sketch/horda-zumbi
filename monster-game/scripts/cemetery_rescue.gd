extends "res://scripts/cemetery_tomb_intro.gd"

const SCORE := "ossuary_rescue"
const KEYS_SCORE := "ossuary_keys"
const DURATION := 22.10
const RESCUE_START := 5.64
const ARRIVAL_BLEND := 1.08
const ARRIVAL_CENTER := Vector2(815, 410)
const ARRIVAL_ZOOM := 1.48
const TOMB_WIDTH := 352.0
const FAILED_OPENING_END := 13.84
const KEY_SHOT := 3.58
const TURN_AT := [4.38, 4.78, 5.28]
const LID_REBOUND := 7.20
const SEAL_BREAK := 6.91
const LID_DROP := 9.17
const LEAP := 9.43
const LAND := 10.61
const JAW_SHOT := 11.61
const JAW_CLICK := 14.55
const SCRAPE := 16.19
const RUN_AT := 19.34
const OPEN_LATCH_SHIFT := Vector2(-10, 14)
const HERO_FOOT := Vector2(777.0, 535.0)
const HERO_HEIGHT := 124.0
const ATLAS_BODY := Rect2(0, 0, 384, 288)
const ATLAS_JAW := Rect2(384, 0, 48, 32)
const IDLE_FOOT := Vector2(192, 244)
const JAW_ANCHOR := Vector2(252, 136)
const SKELETON_TINT := Color("ddc9d9")
const STONE := Color("c1a9ac")
const SUBTITLES := [
	[6.33, 8.07, "— Trouxemos os selos."],
	[14.85, 15.93, "— Pronto."],
	[16.25, 17.59, "Metal raspando na pedra"],
	[17.80, 19.46, "— Agora corre."],
]
const KEY_SUBTITLES := [
	[1.20, 3.43, "— Trouxemos as três chaves."],
	[7.47, 8.79, "— A tampa tá presa!"],
	[8.95, 10.54, "— As chaves funcionaram."],
	[10.64, 13.47, "— Desfaçam os três selos. Eles prendem a tampa."],
]

var key_ring: Texture2D
var jaw_atlas: Texture2D
var arrival_cast: Array[Dictionary] = []
var trying_keys := false
var opening_at := RESCUE_START
var music_key := SCORE

func begin(g) -> void:
	_begin(g, false)

func begin_key_attempt(g) -> void:
	_begin(g, true)

func _begin(g, with_keys: bool) -> void:
	trying_keys = with_keys
	opening_at = 0.0 if trying_keys else RESCUE_START
	elapsed = opening_at
	fade_start = FAILED_OPENING_END if trying_keys else DURATION
	_capture_arriving_horde(g)
	_load_chamber(g)
	var art = g.scenery.cemetery_art
	key_ring = art.landscape("historia/chaves")
	jaw_atlas = art.landscape("historia/resgate/mandibula")
	music_key = KEYS_SCORE if trying_keys else SCORE
	if not g.sound.clips.has(music_key):
		var clip := "tumba-selada.ogg" if trying_keys else "resgate.ogg"
		g.sound.clips[music_key] = AudioStreamOggVorbis.load_from_file(
			"res://assets/audio/cemiterio/" + clip)

func _capture_arriving_horde(g) -> void:
	arrival_cast.clear()
	var tomb: Dictionary = g.runner.cemetery_mission.scene_target
	var foot := Vector2(tomb.x, tomb.y)
	var scale := TOMB_WIDTH / float(g.cemetery_view.TOMB_WIDTH)
	var members: Array = g.runner.members.filter(func(member: Dictionary): return not member.falling)
	members.sort_custom(func(a: Dictionary, b: Dictionary): return float(a.x) > float(b.x))
	for i in range(mini(members.size(), 3)):
		var member: Dictionary = members[i]
		arrival_cast.append({
			"foot": TOMB + (Vector2(member.x, member.y) - foot) * scale,
			"phase": float(member.run_phase),
			"state": g.animation_state(member),
			"time": float(g.runner.elapsed),
			"height": 112.0 * scale,
			"kind": int(member.kind),
			"landing": float(member.land_left),
			"air_time": float(member.air_time),
			"vertical_speed": float(member.vy),
		})

func arrival_alpha() -> float:
	return smoothstep(opening_at, opening_at + ARRIVAL_BLEND, elapsed)

func arrival_projection(view: Rect2) -> Transform2D:
	var fit := minf(view.size.x / SIZE.x, view.size.y / SIZE.y)
	var frame := Rect2(view.get_center() - SIZE * fit * 0.5, SIZE * fit)
	return _project(frame, fit, ARRIVAL_CENTER, ARRIVAL_ZOOM)

func paint(g) -> void:
	var canvas: Node2D = g.paint_target
	var view: Rect2 = g.full_rect()
	var fit := minf(view.size.x / SIZE.x, view.size.y / SIZE.y)
	var frame := Rect2(view.get_center() - SIZE * fit * 0.5, SIZE * fit)
	var camera := _key_camera(frame, fit) if trying_keys else _rescue_camera(frame, fit)
	canvas.draw_set_transform_matrix(camera)
	canvas.draw_texture_rect(chamber, Rect2(Vector2.ZERO, SIZE), false)
	_paint_atmosphere(canvas)
	_paint_arrival_mist(canvas)
	if not trying_keys:
		_paint_lantern(canvas)
	_paint_grille(canvas, camera, smoothstep(0.48, 1.57, elapsed))
	canvas.draw_set_transform_matrix(camera)
	if trying_keys:
		_paint_key_attempt(g, camera)
	else:
		_paint_sarcophagus(g, camera)
	_paint_zombies(g, camera)
	if not trying_keys:
		_paint_skeleton(g, camera)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	_paint_matte(canvas, view, frame, fit)
	_paint_rescue_titles(canvas, frame, fit)
	_paint_curtain(g, view, "cemetery_tomb_scene_skip", opening_at, false)

func _paint_arrival_mist(canvas: Node2D) -> void:
	var age := clampf((elapsed - opening_at) / ARRIVAL_BLEND, 0.0, 1.0)
	if age >= 1.0:
		return
	var opacity := sin(age * PI)
	_halo(canvas, Vector2(850 - 210 * age, 523), Vector2(640, 145), Color(0.52, 0.58, 0.53, opacity * 0.27))
	for i in range(17):
		var drift := Vector2(cos(i * 2.4) * (29.0 + i * 9.0), -18.0 - 20.0 * absf(sin(i)))
		var point := Vector2(880 + sin(i * 1.8) * 240.0, 487 + cos(i * 2.3) * 53.0) + drift * age
		canvas.draw_circle(point, 0.8 + (i % 3) * 0.35, Color(0.99, 0.82, 0.58, opacity * 0.42), true, -1, true)

func _key_camera(frame: Rect2, fit: float) -> Transform2D:
	if elapsed < KEY_SHOT:
		var move := smoothstep(0.0, KEY_SHOT, elapsed)
		return _project(frame, fit, ARRIVAL_CENTER.lerp(Vector2(830, 416), move), ARRIVAL_ZOOM + 0.11 * move)
	var move := smoothstep(KEY_SHOT, FAILED_OPENING_END, elapsed)
	var hit := _knock_rebound([LID_REBOUND])
	var center := Vector2(894, 439).lerp(Vector2(902, 441), move) + Vector2(0, hit * 1.5)
	return _project(frame, fit, center, 2.06 + move * 0.25)

func _rescue_camera(frame: Rect2, fit: float) -> Transform2D:
	if elapsed < 8.55:
		var move := smoothstep(KEY_SHOT, 8.55, elapsed)
		var push := smoothstep(RESCUE_START + ARRIVAL_BLEND * 0.72, 7.54, elapsed)
		var center := ARRIVAL_CENTER.lerp(Vector2(894, 439).lerp(Vector2(924, 452), move), push)
		return _project(frame, fit, center, lerpf(ARRIVAL_ZOOM, 2.10 + 0.28 * move, push))
	if elapsed < JAW_SHOT:
		var move := smoothstep(8.55, JAW_SHOT, elapsed)
		var hit := _knock_rebound([LID_DROP])
		return _project(frame, fit, Vector2(892, 409 + hit * 2).lerp(Vector2(824, 432), move), 1.60 + 0.11 * move)
	if elapsed < RUN_AT:
		var move := smoothstep(JAW_SHOT, RUN_AT, elapsed)
		return _project(frame, fit, Vector2(742, 446).lerp(Vector2(738, 428), move), 2.11 - 0.14 * move)
	var chase := smoothstep(RUN_AT, DURATION, elapsed)
	return _project(frame, fit, Vector2(756, 404).lerp(Vector2(875, 423), chase), 1.48 + 0.12 * chase)

func _paint_sarcophagus(g, camera: Transform2D) -> void:
	var canvas: Node2D = g.paint_target
	var body := _paint_tomb_base(canvas)
	var cold := _interval(SEAL_BREAK - 0.32, SEAL_BREAK + 0.15, 8.68, 10.23)
	_halo(canvas, Vector2(TOMB.x - 39, body.position.y + 27), Vector2(266, 112),
		Color(0.40, 0.68, 0.68, 0.50 * cold))
	if elapsed >= 8.60 and elapsed < LEAP:
		var rise := smoothstep(8.60, LEAP, elapsed)
		var foot := Vector2(858, lerpf(573.0, 501.0, rise))
		_paint_peek(g, canvas, foot, body.position.y + body.size.y * 0.42)
	var slide := smoothstep(7.44, LID_DROP, elapsed)
	var lift := sin(slide * PI) * 30.0
	var pressure := _interval(7.10, 7.45, 7.51, 7.95)
	var lid_hit := _knock_rebound([LID_DROP])
	var cap := Vector2(TOMB.x + slide * 208.0, body.position.y + 21.0 + slide * 76.0)
	cap.y -= lift + pressure * 5.0 + lid_hit * 3.3
	var tilt := slide * 0.14 - 0.06 * sin(slide * PI) + lid_hit * 0.007
	if slide > 0.30:
		_halo(canvas, Vector2(cap.x + 45, 534), Vector2(280, 25),
			Color(0.07, 0.04, 0.08, slide * 0.68))
	_sprite(canvas, camera, lid, cap, _scaled(lid, 351.0), tilt, Color("d4bac0"))
	for i in range(3):
		_paint_latch(canvas, camera, i, 1.0, 0.0)
	_paint_seal_break(g, camera)
	_paint_debris(canvas, Vector2(1110, 529), elapsed - LID_DROP, 27, Color("c9a08b"))
	_paint_debris(canvas, HERO_FOOT - Vector2(0, 5), elapsed - LAND, 17, Color("9f849d"))

func _paint_tomb_base(canvas: Node2D) -> Rect2:
	var size := _scaled(tomb_base, TOMB_WIDTH)
	var body := Rect2(TOMB - Vector2(size.x * 0.5, size.y), size)
	_halo(canvas, TOMB + Vector2(5, 1), Vector2(380, 46), Color(0.065, 0.040, 0.085, 0.89))
	canvas.draw_texture_rect(tomb_base, body, false, STONE)
	return body

func _paint_key_attempt(g, camera: Transform2D) -> void:
	var canvas: Node2D = g.paint_target
	var body := _paint_tomb_base(canvas)
	var strain := _key_pull()
	var recoil := _knock_rebound([LID_REBOUND])
	var center := Vector2(TOMB.x, body.position.y + 21.0 - strain * 8.0) + Vector2(recoil * 2.1, recoil * 2.4)
	_sprite(canvas, camera, lid, center, _scaled(lid, 351.0),
		strain * 0.022 + recoil * 0.013, Color("d4bac0"))
	_paint_keys(canvas, camera)
	var sparks := _interval(6.56, 7.23, 7.36, 8.15)
	var seal := smoothstep(LID_REBOUND, 7.72, elapsed) * (0.53 + sin(elapsed * 3.7) * 0.075)
	for i in range(3):
		_paint_seal(g, camera, i, _seal_seat(i), 34.0, maxf(sparks, seal), 0.0)
	_paint_debris(canvas, Vector2(778, 454), elapsed - LID_REBOUND, 12, Color("a4d0b9"), 0.67)

func _key_pull() -> float:
	return _interval(6.05, 6.74, 7.04, LID_REBOUND + 0.09)

func _paint_peek(g, canvas: Node2D, foot: Vector2, rim: float) -> void:
	var sprite: HordeSkeletonApprovedSprite = g.actor.skeleton_approved
	var tile := HordeSkeletonApprovedSprite.TILE_SIZE
	var frame := HordeSkeletonApprovedSprite.frame_for("idle", 0.0, elapsed, 0.0, -1.0, 0.0)
	var columns := HordeSkeletonApprovedSprite.COLUMNS
	var clip := HordeSkeletonApprovedSprite.SHEETS.idle
	var scale := HERO_HEIGHT / float(clip.visible_height)
	var anchor := Vector2(float(clip.center_x), HordeSkeletonApprovedSprite.foot_anchor_for("idle", frame))
	var origin := foot - anchor * scale
	# Clip to the rim so the body emerges from inside the stone.
	var height := clampf((rim - origin.y) / scale, 0.0, tile.y)
	if height > 0.0:
		var region := Rect2(Vector2(frame % columns, floori(float(frame) / columns)) * tile,
			Vector2(tile.x, height))
		canvas.draw_texture_rect_region(sprite.atlases.idle,
			Rect2(origin, region.size * scale), region, SKELETON_TINT)

func _socket(index: int) -> Vector2:
	return TOMB + Vector2(-112 + index * 76, -59 + index * 1.5)

func _paint_latch(canvas: Node2D, camera: Transform2D, index: int, unlocked: float, gleam: float) -> void:
	var point := _socket(index)
	var size := _scaled(lock_plate, 40.0)
	var light: Color = LOCK_COLORS[index]
	_halo(canvas, point + Vector2(0, 3), Vector2(51, 50), Color(0.09, 0.052, 0.065, 0.84))
	if unlocked > 0.0:
		var slot := point + Vector2(3, -4)
		canvas.draw_line(slot - Vector2(8, 0), slot + Vector2(8, 0), Color("231824"), 5.4, true)
		canvas.draw_line(slot - Vector2(8, 2.8), slot + Vector2(8, -2.8), Color("a68159"), 1.1, true)
	_sprite(canvas, camera, lock_plate, point + OPEN_LATCH_SHIFT * unlocked, size,
		unlocked * 0.34, Color("b9abad").lerp(light, gleam * 0.72))
	_halo(canvas, point, Vector2(75, 53), Color(light, gleam * 0.60))

func _paint_keys(canvas: Node2D, camera: Transform2D) -> void:
	var key_tile := key_ring.get_size() / Vector2(3.0, 1.0)
	for i in range(3):
		var point := _socket(i)
		var beat := float(TURN_AT[i])
		var turn := smoothstep(beat - 0.06, beat + 0.19, elapsed)
		var gleam := _interval(beat - 0.20, beat + 0.02, beat + 0.10, beat + 0.53)
		var color: Color = LOCK_COLORS[i]
		_paint_latch(canvas, camera, i, turn, gleam)
		if elapsed < 2.25 or elapsed > 6.18:
			continue
		var start := Vector2(696 + i * 6.0, 467.0 - i * 14.0)
		var stage := smoothstep(2.25 + i * 0.12, 3.15 + i * 0.12, elapsed)
		var approach := smoothstep(beat - 0.56, beat - 0.06, elapsed)
		var prepared := start.lerp(point + Vector2(-15.0, -55.0), stage)
		prepared.y -= 4.0 * sin(elapsed * 4.4 + i)
		var position := prepared.lerp(point + Vector2(-6.0, -13.0) + OPEN_LATCH_SHIFT * turn, approach)
		var angle := lerpf(-0.12, 1.14, approach) - 1.08 * turn
		var size := key_tile * (lerpf(43.0, 36.0, approach) / key_tile.y)
		var opacity := (
			smoothstep(2.25 + i * 0.12, 2.62 + i * 0.12, elapsed)
			* (1.0 - smoothstep(5.66, 6.18, elapsed))
		)
		_halo(canvas, position, Vector2(58, 58), Color(color, 0.20 * opacity))
		canvas.draw_set_transform_matrix(camera * Transform2D(angle, position))
		canvas.draw_texture_rect_region(key_ring, Rect2(-size * 0.5, size),
			Rect2(Vector2(key_tile.x * i, 0.0), key_tile), Color(Color.WHITE, opacity))
		canvas.draw_set_transform_matrix(camera)

func _seal_seat(index: int) -> Vector2:
	return _socket(index) + Vector2(8, -21)

func _paint_seal(g, camera: Transform2D, index: int, point: Vector2, size: float, strength: float, angle: float) -> void:
	if strength <= 0.0:
		return
	var light: Color = g.cemetery_view.SEAL_COLORS[index]
	_halo(g.paint_target, point, Vector2(64, 63), Color(light, strength * 0.53))
	g.cemetery_view.atlas(g, "selos", 3, index, point, size, Color(Color.WHITE, strength), angle, false, camera)

func _paint_seal_break(g, camera: Transform2D) -> void:
	for i in range(3):
		var seat := _seal_seat(i)
		var start := 6.16 + 0.10 * i
		var fracture := SEAL_BREAK + 0.065 * i
		var arrival := smoothstep(start, fracture - 0.05, elapsed)
		var seal_time := elapsed - fracture
		var loose := smoothstep(start, start + 0.17, elapsed)
		var fade := 1.0 - smoothstep(fracture, fracture + 0.30, elapsed)
		_paint_seal(g, camera, i, seat, 34.0, 0.55 * (1.0 - arrival), 0.0)
		var origin := Vector2(704.0 + i * 8.0, 466.0 - i * 13.0)
		var point := origin.lerp(seat, arrival) - Vector2(0, sin(arrival * PI) * (37 + i * 11.0))
		var swell := maxf(0.0, sin(clampf((elapsed - fracture + 0.13) / 0.42, 0, 1) * PI))
		_paint_seal(g, camera, i, point, lerpf(42.0, 35.0, arrival) + 6.0 * swell,
			loose * fade, sin(arrival * PI) * (0.16 - i * 0.15))
		var color: Color = g.cemetery_view.SEAL_COLORS[i]
		_paint_debris(g.paint_target, seat, seal_time, 17, color, 1.17)

func _paint_debris(canvas: Node2D, origin: Vector2, age: float, count: int,
		color: Color, spread: float = 1.0) -> void:
	if age < 0.0 or age > 1.22:
		return
	for i in range(count):
		var direction := i * 2.399 + origin.x * 0.041
		var motion := Vector2(cos(direction) * (19.0 + i * 3.8), -20.0 - absf(sin(direction)) * 56.0)
		var point := origin + (motion * age + Vector2(0, 55 * age * age)) * spread
		var fade := 1.0 - smoothstep(0.52, 1.22, age)
		canvas.draw_circle(point, 0.8 + (i % 4) * 0.36, Color(color, fade * 0.76), true, -1, true)
	_halo(canvas, origin - Vector2(0.0, age * 18.0), Vector2(80 + age * 100.0, 24 + age * 36.0),
		Color(color, (1.0 - smoothstep(0.08, 0.95, age)) * 0.28))

func _stairs(x: float) -> float:
	return 473.0 + 26.0 * smoothstep(544.0, 582.0, x) + 35.0 * smoothstep(603.0, 655.0, x)

func _paint_zombies(g, camera: Transform2D) -> void:
	var canvas: Node2D = g.paint_target
	for i in range(arrival_cast.size() - 1, -1, -1):
		var entry := arrival_cast[i]
		var first: Vector2 = entry.foot
		var settled_at := opening_at + ARRIVAL_BLEND * 0.87
		var walk := smoothstep(settled_at + i * 0.09, opening_at + 2.4 + i * 0.14, elapsed)
		var leave := smoothstep(RUN_AT + 0.20 + i * 0.14, DURATION + 0.27 + i * 0.17, elapsed)
		var x := lerpf(first.x, 705.0 - 59 * i, walk) + leave * 571.0
		var trying_lid := trying_keys and i == 0 and elapsed >= 6.19 and elapsed < LID_REBOUND + 0.06
		if trying_keys and i == 0:
			x += _key_pull() * 29.0 - 8.2 * _knock_rebound([LID_REBOUND])
		var foot := Vector2(x, lerpf(first.y, _stairs(x) + (1 - i) * 2.2, walk))
		var moving := (walk > 0.004 and walk < 0.995) or leave > 0.004
		var startled := _interval(SCRAPE + i * 0.09, SCRAPE + 0.16 + i * 0.09, SCRAPE + 0.26, SCRAPE + 0.72)
		var height := lerpf(entry.height, 108.0 - i * 3.0 - startled * 4.5, walk)
		var reverse := elapsed > SCRAPE + 0.21 + i * 0.12 and elapsed < RUN_AT - 0.06
		canvas.draw_set_transform_matrix(camera)
		_halo(canvas, foot, Vector2(81, 16), Color(0.09, 0.05, 0.08, 0.68))
		if elapsed < settled_at:
			g.actor.paint(canvas, int(entry.kind), camera * foot, height * camera.x.length(),
				float(entry.phase), str(entry.state), float(entry.time), float(entry.landing), Color.WHITE,
				false, 1.0, true, float(entry.air_time), float(entry.vertical_speed))
			continue
		var pose := "push" if trying_lid else ("run" if moving else "idle")
		g.actor.paint(canvas, int(entry.kind), camera * (foot - Vector2(0, startled * 5)), height * camera.x.length(),
			float(entry.phase) + (x - first.x) / 109.0, pose, elapsed + i * 0.56, 0.0,
			Color.WHITE.lerp(Color("e0c4cb"), walk), reverse)

func _paint_skeleton(g, camera: Transform2D) -> void:
	if elapsed < LEAP:
		return
	var canvas: Node2D = g.paint_target
	var flight := clampf((elapsed - LEAP) / (LAND - LEAP), 0.0, 1.0)
	var depart := smoothstep(RUN_AT, DURATION + 0.10, elapsed)
	var foot := Vector2(858, 501).lerp(HERO_FOOT, flight) + Vector2(depart * 615, 0)
	foot.y -= 90.0 * sin(flight * PI)
	canvas.draw_set_transform_matrix(camera)
	_halo(canvas, Vector2(foot.x, HERO_FOOT.y), Vector2(95.0, 17.0),
		Color(0.08, 0.054, 0.09, 0.74 - sin(flight * PI) * 0.31))
	if elapsed >= LAND and elapsed < JAW_CLICK + 0.30:
		_paint_jaw_gag(canvas, camera, foot)
		return
	var state := "idle"
	if flight < 1.0:
		state = "rise" if flight < 0.37 else ("fly" if flight < 0.60 else "fall")
	elif depart > 0.004:
		state = "run"
	var reverse := (flight >= 1.0 and elapsed >= SCRAPE + 0.15 and elapsed < RUN_AT) or flight < 1.0
	var flinch := _interval(SCRAPE, SCRAPE + 0.13, SCRAPE + 0.29, SCRAPE + 0.75)
	g.actor.paint(canvas, 1, camera * (foot - Vector2(0, flinch * 4.0)),
		(HERO_HEIGHT - flinch * 5.0) * camera.x.length(), foot.x / 49.0,
		state, elapsed, 0.0, SKELETON_TINT, reverse, elapsed - LEAP, flight * 465.0)

func _paint_jaw_gag(canvas: Node2D, camera: Transform2D, foot: Vector2) -> void:
	var scale := HERO_HEIGHT / 181.0
	var surprise := _interval(LAND, LAND + 0.11, LAND + 0.20, LAND + 0.58)
	var stoop := _interval(12.08, 12.72, 13.23, 14.42)
	var snap := _knock_rebound([JAW_CLICK])
	var tilt := 0.29 * stoop - 0.10 * surprise - 0.058 * snap
	var body := Transform2D(tilt, Vector2(scale, scale * (1.0 - 0.19 * stoop - 0.09 * surprise)), 0.0, foot)
	canvas.draw_set_transform_matrix(camera * body)
	canvas.draw_texture_rect_region(jaw_atlas, Rect2(-IDLE_FOOT, ATLAS_BODY.size), ATLAS_BODY, SKELETON_TINT)
	var socket := body * (JAW_ANCHOR - IDLE_FOOT)
	var fall := clampf((elapsed - LAND) / 0.87, 0.0, 1.0)
	var floor_point := foot + Vector2(62, -5)
	var jaw := socket.lerp(floor_point, fall * fall)
	jaw.y -= sin(fall * PI) * 22.0
	var bounce := (
		maxf(0.0, sin((elapsed - LAND - 0.66) * 13.2))
		* (1.0 - smoothstep(LAND + 0.82, LAND + 1.46, elapsed))
	)
	jaw.y -= 11.0 * bounce * smoothstep(0.62, 0.80, fall)
	var lift := smoothstep(12.95, JAW_CLICK, elapsed)
	jaw = jaw.lerp(socket + Vector2(0, snap * 1.3), lift)
	jaw += Vector2(16.0, -23.0) * sin(lift * PI)
	var jaw_angle := lerpf(-fall * 1.25 + bounce * 0.38, tilt, lift) + sin(lift * PI) * 0.75
	var jaw_pose := Transform2D(jaw_angle, Vector2.ONE * scale, 0.0, jaw)
	canvas.draw_set_transform_matrix(camera)
	_halo(canvas, floor_point + Vector2(0, 5), Vector2(34, 11),
		Color(0.12, 0.07, 0.10, 0.76 * fall * (1.0 - lift)))
	canvas.draw_set_transform_matrix(camera * jaw_pose)
	canvas.draw_texture_rect_region(jaw_atlas, Rect2(-ATLAS_JAW.size * 0.5, ATLAS_JAW.size), ATLAS_JAW, SKELETON_TINT)
	canvas.draw_set_transform_matrix(camera)
	_halo(canvas, socket, Vector2(55, 43), Color(1.0, 0.77, 0.52, maxf(0, snap) * 0.29))

func _paint_lantern(canvas: Node2D) -> void:
	var glimpse := _interval(SCRAPE - 0.25, SCRAPE + 0.42, SCRAPE + 1.9, SCRAPE + 2.74)
	if glimpse <= 0.0:
		return
	var travel := smoothstep(SCRAPE - 0.25, SCRAPE + 2.53, elapsed)
	var shadow := Vector2(360.0 + travel * 82.0, 341.0 + sin(travel * 9.0) * 5.0)
	_halo(canvas, shadow, Vector2(240, 182), Color(1.0, 0.61, 0.24, glimpse * 0.30))
	_halo(canvas, shadow + Vector2(48, 75), Vector2(86, 226), Color(0.07, 0.03, 0.08, glimpse * 0.37))

func _paint_rescue_titles(canvas: Node2D, frame: Rect2, fit: float) -> void:
	var title_alpha := _interval(opening_at + ARRIVAL_BLEND, opening_at + 1.43, opening_at + 2.69, opening_at + 3.33)
	if title_alpha > 0.0:
		var title_at := frame.position + Vector2(38, 98) * fit
		var size := maxi(15, roundi(32.0 * fit))
		var title := "A tumba selada" if trying_keys else "O resgate no Ossuário"
		canvas.draw_string_outline(TITLE_FONT, title_at, title, HORIZONTAL_ALIGNMENT_LEFT,
			-1, size, 4, Color(INK, title_alpha * 0.88))
		canvas.draw_string(TITLE_FONT, title_at, title, HORIZONTAL_ALIGNMENT_LEFT,
			-1, size, Color(CREAM, title_alpha))
	for line: Array in KEY_SUBTITLES if trying_keys else SUBTITLES:
		var alpha := _interval(line[0], line[0] + 0.17, line[1] - 0.15, line[1])
		if alpha <= 0.0:
			continue
		var value: String = line[2]
		var size := maxi(13, roundi((29.0 if value.begins_with("—") else 23.0) * fit))
		var width := DIALOGUE_FONT.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var center := Vector2(frame.get_center().x - width * 0.5, frame.end.y - 30.0 * fit)
		canvas.draw_string(DIALOGUE_FONT, center, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(CREAM, alpha))
