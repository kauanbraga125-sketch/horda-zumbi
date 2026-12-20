extends RefCounted

const TRUCK_LEAD := 542.0
const APPROACH := 920.0
const DEPARTURE := 720.0
const RELEASE_LEAD := 272.0
const BLAST_TIME := 0.14
const HATCH_TIME := 0.32
const HOUND_SIZE := Vector2(158.0, 96.0)
const HOUND_SPEED := 1140.0
const HOUND_ARM_TIME := 0.38
const HEAVY_REBOUNDS := 2
const MIDNIGHT_CUE := 356.0
const MIDNIGHT_HOLD := 1080.0
const MIDNIGHT_LINE := 1300.0
const GRAVITY := HordeBalance.GRAVITY
const PROFILES := [
	{"item": "duck", "mode": "jump", "size": 78.0, "throw": Vector2(-220, 165), "elasticity": 0.30,
		"shape": Vector2(46, 35), "kick": Vector2(-48, -215), "life": 1.60, "rebounds": 2, "item_elasticity": 0.52},
	{"item": "spring", "mode": "under", "size": 86.0, "throw": Vector2(-575, -560), "elasticity": 0.26,
		"shape": Vector2(38, 51), "kick": Vector2(-36, -393), "life": 2.12, "rebounds": 3, "item_elasticity": 0.62},
	{"item": "alarm", "mode": "jump", "size": 96.0, "throw": Vector2(-221, 96), "elasticity": 0.32,
		"shape": Vector2(45, 43), "kick": Vector2(-139, -119), "life": 1.75, "rebounds": 1, "item_elasticity": 0.28},
	{"item": "bomb", "mode": "fuse", "size": 72.0, "throw": Vector2(-142, 121),
		"fuse": 0.68, "radius": 107.0, "rebounds": 1, "item_elasticity": 0.29},
	{"item": "bomb", "mode": "fuse", "size": 80.0, "throw": Vector2(-237, -97),
		"fuse": 0.79, "radius": 122.0, "rebounds": 2, "item_elasticity": 0.35},
	{"item": "heavy", "mode": "jump", "size": 82.0, "throw": Vector2(-170, 185),
		"midnight": true, "elasticity": 0.34},
	{"item": "clock", "mode": "clock", "size": 84.0, "throw": Vector2(-77, 116),
		"midnight": true, "fuse": 1.28, "radius": 125.0, "roll": 365.0,
		"rebounds": 1, "item_elasticity": 0.26},
	{"item": "cage", "mode": "under", "size": 86.0, "throw": Vector2(-305, -597), "midnight": true},
]

var shots: Array[Dictionary] = []
var bodies: Array[Dictionary] = []
var gaps: Array[Vector2] = []
var midnight: Array[Dictionary] = []
var next_shot := 0
var midnight_line_played := false

func reset() -> void:
	shots.clear()
	bodies.clear()
	gaps.clear()
	midnight.clear()
	next_shot = 0
	midnight_line_played = false

func prepare(run, release_hand: Callable) -> bool:
	for e in run.entities:
		if e.kind == "gap":
			gaps.append(Vector2(run.world_px + float(e.x), run.world_px + float(e.x) + float(e.width)))
		if not e.has("city_cargo_profile"):
			continue
		var profile: Dictionary = PROFILES[int(e.city_cargo_profile)]
		var mark := float(run.world_px) + float(e.x)
		e.kind = "city_cargo_waiting"
		e.city_cargo_box = Rect2()
		e.city_cargo_phase = "waiting"
		var shot := {
			"entity": e, "profile": profile, "released": false, "warned": false,
			"hand": release_hand.call(float(profile.size)), "release": mark - float(run.ANCHOR) - RELEASE_LEAD
		}
		shots.append(shot)
		if profile.get("midnight", false):
			midnight.append(shot)
	return not shots.is_empty()

func visible_throw(world: float) -> Dictionary:
	if not midnight.is_empty():
		var arrival := float(midnight.front().release) - world
		var departure := float(midnight.back().release) + MIDNIGHT_HOLD - world
		if arrival < APPROACH and departure > -DEPARTURE:
			var current: Dictionary = midnight.back()
			for shot in midnight:
				if world < float(shot.release) + 325.0:
					current = shot
					break
			return truck_view(current, world, arrival, departure, false)
	for i in shots.size():
		var shot: Dictionary = shots[i]
		if shot.profile.get("midnight", false) or (shot.entity.taken and not shot.released):
			continue
		var distance := float(shot.release) - world
		if distance <= -DEPARTURE or (i > 0 and distance >= APPROACH):
			continue
		return truck_view(shot, world, distance, distance, i == 0)
	return {}

func truck_view(shot: Dictionary, world: float, arrival: float, departure: float, first: bool) -> Dictionary:
	return {"distance": float(shot.release) - world, "arrival": arrival, "departure": departure,
		"released": shot.released, "first": first, "size": float(shot.profile.size),
		"item": str(shot.profile.item), "mode": str(shot.profile.mode), "midnight": shot.profile.get("midnight", false)}

func rear_framing() -> float:
	for body in bodies:
		if body.profile.item != "cage":
			continue
		match body.entity.city_cargo_phase:
			"crate": return smoothstep(0.38, 0.82, float(body.age))
			"hatch": return 1.0
			"hound": return 1.0 - smoothstep(-50.0, 190.0, float(body.entity.x))
	return 0.0

func advance(run, dt: float, world_step: float) -> void:
	for i in range(bodies.size() - 1, -1, -1):
		var body: Dictionary = bodies[i]
		if body.entity.taken and body.entity.city_cargo_phase == "crate" and body.profile.item == "cage":
			body.entity.taken = false
			body.danger = false
			body.payload_danger = bool(body.entity.get("city_cargo_danger", false))
		if body.entity.taken:
			if body.entity.city_cargo_phase == "crate":
				break_open(run, body, bool(body.entity.get("city_cargo_danger", false)))
			elif body.entity.city_cargo_phase == "bomb":
				body.danger = false
				detonate(run, body)
				continue
			bodies.remove_at(i)
		elif not move_body(run, body, dt):
			bodies.remove_at(i)
	while next_shot < shots.size():
		var shot: Dictionary = shots[next_shot]
		var distance := float(shot.release) - float(run.world_px)
		if shot.profile.get("midnight", false) and not shot.warned and distance <= MIDNIGHT_CUE:
			shot.warned = true
			run.events.append({"type": "city_midnight_bell", "item": str(shot.profile.item),
				"opening": shot == midnight.front()})
		if distance > 0.0:
			break
		next_shot += 1
		if shot.entity.taken:
			continue
		var body := launch(run, shot)
		var spent := dt * clampf((run.world_px - float(shot.release)) / maxf(world_step, 0.001), 0.0, 1.0)
		if move_body(run, body, spent):
			bodies.append(body)
	if not midnight_line_played and not midnight.is_empty() and run.world_px >= float(midnight.back().release) + MIDNIGHT_LINE:
		midnight_line_played = true
		run.events.append({"type": "city_midnight_line"})

func launch(run, shot: Dictionary) -> Dictionary:
	var profile: Dictionary = shot.profile
	var size := Vector2.ONE * float(profile.size)
	var foot_x := float(shot.release) + float(run.ANCHOR) + TRUCK_LEAD
	var hand: Vector2 = shot.hand
	var point := Vector2(foot_x, run.terrain.floor_at(foot_x)) + hand
	var phase := "bomb" if profile.has("fuse") else "crate"
	var body: Dictionary = {
		"entity": shot.entity, "profile": profile, "position": point,
		"size": size, "velocity": profile.throw,
		"angle": -0.12, "spin": -3.65 if phase == "bomb" else -2.65, "impacts": 0, "grounded": false,
		"age": 0.0, "squash": 0.0, "danger": true
	}
	shot.released = true
	shot.entity.kind = phase
	shot.entity.city_cargo_phase = phase
	shot.entity.city_cargo_item = profile.item
	shot.entity.city_cargo_mode = profile.mode
	effect(run, "city_cargo_launch", point, profile.item)
	return body

func collide(run, e: Dictionary, member: int, protected: bool) -> void:
	if e.city_cargo_phase == "hound":
		if protected:
			return
		var victim: Dictionary = run.members[member]
		var id := int(victim.id)
		if not e.city_hound_hits.has(id) and run.damage(member, "city_hound"):
			e.city_hound_hits[id] = true
			if float(e.city_cargo_age) - float(e.get("city_hound_bite_at", -1.0)) >= 0.16:
				e.city_hound_bite_at = e.city_cargo_age
			run.events.append({"type": "city_hound_bite", "x": victim.x, "y": float(victim.y) - 53.0})
		return
	if e.city_cargo_phase == "bomb":
		e.city_cargo_detonate = true
		e.city_cargo_danger = not protected
		e.city_cargo_box = Rect2()
	elif protected or run.damage(member, e.kind):
		e.taken = true
		e.city_cargo_danger = not protected

func move_body(run, body: Dictionary, dt: float) -> bool:
	var e: Dictionary = body.entity
	var profile: Dictionary = body.profile
	var phase := str(e.city_cargo_phase)
	var pos: Vector2 = body.position
	if phase == "hound":
		return move_hound(run, body, dt)
	if phase == "opened":
		body.age = float(body.age) + dt
		sync_entity(run, body)
		e.taken = float(body.age) >= 0.52
		return not e.taken
	if phase == "hatch":
		body.age = float(body.age) + dt
		sync_entity(run, body)
		if float(body.age) < HATCH_TIME:
			return true
		e.city_cargo_phase = "opened"
		body.age = 0.0
		var start := pos + Vector2(float(body.size.x) * 0.32, float(body.size.y) * 0.5)
		spawn_hound(run, profile, start, bool(body.get("payload_danger", true)))
		effect(run, "city_hound_release", start, "hound")
		return true
	if phase == "blast":
		body.blast_left = float(body.blast_left) - dt
		e.x = pos.x - run.world_px
		e.taken = float(body.blast_left) <= 0.0
		return not e.taken
	if phase == "bomb" and e.get("city_cargo_detonate", false):
		body.danger = bool(e.city_cargo_danger)
		detonate(run, body)
		return true
	var velocity: Vector2 = body.velocity
	var size: Vector2 = body.size
	var angle := float(body.angle)
	body.age = float(body.age) + dt
	body.squash = maxf(0.0, float(body.squash) - dt)
	var remaining := dt
	while remaining > 0.00001:
		var step := minf(remaining, 1.0 / 120.0)
		remaining -= step
		var ground := support(run, pos.x + velocity.x * step)
		if body.grounded and not is_inf(ground):
			velocity.x = move_toward(velocity.x, float(profile.get("roll", 0.0)), 180.0 * step)
			pos.x += velocity.x * step
			if phase == "bomb" or profile.item == "alarm":
				angle += velocity.x * step / (size.y * 0.5)
			else:
				angle = move_toward(angle, 0.0, 4.0 * step)
			var support_radius := size.y * 0.5 if phase == "bomb" else extents(size, angle).y
			pos.y = ground - support_radius
			continue
		body.grounded = false
		pos += velocity * step + Vector2(0.0, 0.5 * GRAVITY * step * step)
		velocity.y += GRAVITY * step
		angle += float(body.spin) * step
		var radius := size.y * 0.5 if phase == "bomb" else extents(size, angle).y
		if velocity.y < 0.0 or pos.y + radius < ground:
			continue
		pos.y = ground - radius
		body.impacts = int(body.impacts) + 1
		body.squash = 0.14
		if phase == "crate":
			if profile.item == "cage":
				body.position = Vector2(pos.x, ground - size.y * 0.5)
				body.velocity = Vector2.ZERO
				body.angle = 0.0
				body.age = 0.0
				e.city_cargo_phase = "hatch"
				sync_entity(run, body)
				effect(run, "city_midnight_hatch", Vector2(pos.x, ground), profile.item)
				return true
			if profile.item == "heavy" and (int(body.impacts) > HEAVY_REBOUNDS or velocity.y < 65.0):
				velocity.y = 0.0
				body.grounded = true
				continue
			if profile.item != "heavy" and (int(body.impacts) >= 2 or velocity.y < 124.0):
				body.position = pos
				body.velocity = velocity
				body.angle = angle
				break_open(run, body, true)
				return false
			effect(run, "city_cargo_bounce", Vector2(pos.x, ground), profile.item)
		elif phase == "bomb" and int(body.impacts) == 1:
			effect(run, "city_cargo_bomb_land", Vector2(pos.x, ground), profile.item)
			if profile.has("roll"):
				velocity = Vector2(profile.roll, 0.0)
				body.grounded = true
				continue
		elif phase == "content" and int(body.impacts) == 1:
			effect(run, "city_cargo_item_bounce", Vector2(pos.x, ground), profile.item)
		velocity.x *= 0.66 if phase == "crate" else (0.84 if phase == "bomb" or profile.item == "alarm" else 0.77)
		velocity.y *= -float(profile.elasticity if phase == "crate" else profile.item_elasticity)
		body.spin = float(body.spin) * -0.53
		if phase != "crate" and (absf(velocity.y) < 55.0 or int(body.impacts) >= int(profile.rebounds)):
			body.grounded = true
			velocity.y = 0.0
	body.position = pos
	body.velocity = velocity
	body.angle = angle
	var behind := pos.x - float(run.world_px) < -660.0
	if phase == "crate" and profile.item == "heavy":
		behind = pos.x - float(run.world_px) + extents(size, angle).x + 36.0 < float(run.view_left)
	if pos.y > float(run.FLOOR) + 195.0 or behind or (phase == "content" and float(body.age) >= float(profile.life)):
		e.taken = true
		return false
	if phase == "bomb" and float(body.age) >= float(profile.fuse):
		detonate(run, body)
		return true
	sync_entity(run, body)
	return true

func break_open(run, body: Dictionary, danger: bool) -> void:
	var e: Dictionary = body.entity
	var profile: Dictionary = body.profile
	var pos: Vector2 = body.position
	var floor_y := support(run, pos.x)
	if is_inf(floor_y):
		floor_y = run.terrain.floor_at(pos.x)
	e.taken = true
	run.events.append({"type": "city_cargo_break", "x": pos.x - run.world_px, "y": pos.y,
		"floor_y": floor_y, "size": float(profile.size), "angle": float(body.angle),
		"item": str(profile.item)})
	if profile.item != "heavy":
		spawn_payload(run, profile, pos - Vector2(0.0, 8.0), danger)

func spawn_payload(run, profile: Dictionary, position: Vector2, danger: bool) -> void:
	var size: Vector2 = profile.shape
	var item: Dictionary = run.add_entity("crate", position.x - run.world_px, position.y, 0, size.x)
	item.city_cargo_phase = "content"
	item.city_cargo_item = profile.item
	item.city_cargo_mode = "jump"
	var kick: Vector2 = profile.kick
	var payload := {"entity": item, "profile": profile, "position": position,
		"size": size, "velocity": kick, "angle": -0.18, "spin": -4.6 if profile.item == "alarm" else -1.3,
		"impacts": 0, "grounded": false, "age": 0.0, "squash": 0.0, "danger": danger}
	sync_entity(run, payload)
	bodies.append(payload)

func spawn_hound(run, profile: Dictionary, position: Vector2, danger: bool) -> void:
	var e: Dictionary = run.add_entity("city_hound", position.x - run.world_px, position.y, 0, HOUND_SIZE.x)
	e.city_cargo_phase = "hound"
	e.city_cargo_item = "hound"
	e.city_cargo_mode = "hound"
	e.city_cargo_size = HOUND_SIZE
	e.city_hound_hits = {}
	var body := {"entity": e, "profile": profile, "position": position, "age": 0.0,
		"speed": float(run.speed) + 152.0, "step_at": 0.16, "danger": danger}
	move_hound(run, body, 0.0)
	bodies.append(body)

func move_hound(run, body: Dictionary, dt: float) -> bool:
	var e: Dictionary = body.entity
	var position: Vector2 = body.position
	body.age = float(body.age) + dt
	body.speed = move_toward(float(body.speed), HOUND_SPEED, dt * 1450.0)
	position.x += float(body.speed) * dt
	var ground: float = run.terrain.floor_at(position.x)
	var hop := 0.0
	for gap in gaps:
		if position.x >= gap.x and position.x < gap.y:
			var across := (position.x - gap.x) / (gap.y - gap.x)
			hop = 218.0 * across * (1.0 - across)
			break
	position.y = ground - hop
	body.position = position
	e.x = position.x - run.world_px
	e.y = position.y
	e.vx = body.speed
	e.city_cargo_age = body.age
	e.city_cargo_alpha = 1.0
	e.city_cargo_box = Rect2(-48.0, -57.0, 116.0, 56.0) if body.danger and float(body.age) >= HOUND_ARM_TIME else Rect2()
	if float(body.age) >= float(body.step_at) and hop < 4.0:
		body.step_at = float(body.age) + 0.18
		effect(run, "city_hound_paw", position - Vector2(47.0, 0.0), "hound")
	e.taken = float(e.x) - HOUND_SIZE.x * 0.5 > maxf(float(run.view_right), float(run.ANCHOR) + 360.0) + 20.0
	return not e.taken

func detonate(run, body: Dictionary) -> void:
	var e: Dictionary = body.entity
	var point: Vector2 = body.position
	var radius := float(body.profile.radius)
	body.blast_left = BLAST_TIME
	e.taken = false
	e.city_cargo_phase = "blast"
	e.x = point.x - run.world_px
	e.y = point.y
	e.vx = 0.0
	e.width = 2.0 * radius
	e.city_cargo_box = Rect2(-radius, -78.0, 2.0 * radius, 136.0) if body.danger else Rect2()
	run.events.append({"type": "city_cargo_explode", "x": e.x, "y": e.y, "radius": radius, "item": str(body.profile.item)})

func sync_entity(run, body: Dictionary) -> void:
	var e: Dictionary = body.entity
	var phase := str(e.city_cargo_phase)
	var point: Vector2 = body.position
	var size: Vector2 = body.size
	var radius := extents(size, float(body.angle))
	e.x = point.x - run.world_px
	e.y = point.y
	e.vx = body.velocity.x
	e.width = radius.x * 2.0
	e.city_cargo_size = size
	e.city_cargo_angle = body.angle
	e.city_cargo_squash = body.squash
	e.city_cargo_age = body.age
	e.city_cargo_alpha = 1.0
	if phase == "content":
		e.city_cargo_alpha = clampf((float(body.profile.life) - float(body.age)) / 0.26, 0.0, 1.0)
	elif phase == "opened":
		e.city_cargo_alpha = 1.0 - smoothstep(0.16, 0.52, float(body.age))
	if phase == "bomb":
		e.city_cargo_fuse_left = maxf(0.0, float(body.profile.fuse) - float(body.age))
		e.city_cargo_radius = body.profile.radius
		e.city_cargo_grounded = body.grounded
		if body.profile.item == "clock":
			var count := clampi(ceili(3.0 * float(e.city_cargo_fuse_left) / float(body.profile.fuse)), 1, 3)
			if count != int(e.get("city_cargo_count", 0)):
				e.city_cargo_count = count
				effect(run, "city_midnight_tick", point, "clock")
	var bound := radius * 0.84
	if phase == "bomb":
		bound = size * 0.38
	var timed_bomb: bool = phase == "bomb" and body.profile.item == "clock"
	var armed: bool = phase not in ["hatch", "opened"] and not timed_bomb and (phase != "content" or float(body.age) > 0.18)
	e.city_cargo_box = Rect2(-bound, 2.0 * bound) if body.danger and armed and e.city_cargo_alpha > 0.35 else Rect2()

func support(run, world_x: float) -> float:
	for gap in gaps:
		if world_x >= gap.x and world_x < gap.y:
			return INF
	return run.terrain.floor_at(world_x)

static func extents(size: Vector2, angle: float) -> Vector2:
	var c := absf(cos(angle))
	var s := absf(sin(angle))
	return Vector2(size.x * c + size.y * s, size.x * s + size.y * c) * 0.5

static func effect(run, kind: String, pos: Vector2, item: String) -> void:
	run.events.append({"type": kind, "x": pos.x - run.world_px, "y": pos.y, "item": item})
