extends RefCounted
## The vault counts its own physical pickups. Captures use the ordinary civilian flow.

const Art = preload("bill_cofre_arte.gd")
const GOAL := 12
const PAYOUT := 20
const COINS_PER_SACK := 6
const CROWD_SIZE := 3
const RELEASE_AFTER := 0.38
const TOSS_SECONDS := 0.50
const REWARD_TOSS_START := 0.44
const REWARD_INTERVAL := 0.30

var run: HordeRun
var slot
var spent := false
var rolling := false
var paid := false
var area := -1
var age := 0.0
var reveal := -1.0
var foot := Vector2.ZERO
var wheel := 0.0
var last_world := 0.0
var last_trail := -INF
var collected := 0
var spilled := 0
var minted: Array[Dictionary] = []
var crew: Array[Dictionary] = []
var coin_flights: Array[Dictionary] = []
var people_in_air: Array[Dictionary] = []
var trails: Array[Dictionary] = []

func bind(course: HordeRun, owner_slot) -> void:
	run = course
	slot = owner_slot

func activate(g) -> bool:
	if spent or run.inside_tunnel() or not street_open():
		return false
	var head := run.leader_index()
	if head < 0: return false
	var x := float(run.members[head].x)
	if absf(float(run.members[head].y) - run.ground_y(x)) > 20.0 or is_inf(lane(x + 240.0)):
		return false
	spent = true
	rolling = true
	area = run.area()
	last_world = run.world_px
	var edge := float(run.view_right) + 128.0
	foot = Vector2(edge, run.ground_y(edge) - 1.0)
	g.sound.play("metal_push", -9.0)
	return true

func street_open() -> bool:
	return not (run.dead or run.sky.active or run.space.active or run.sewer.active)

func lane(x: float) -> float:
	for i in range(9):
		var point := x + i * 41.0
		if run.has_floor(point) and run.civilian_floor_safe(point, 23.0):
			return point
	return INF

func step(g, dt: float) -> void:
	if not rolling: return
	age += dt
	if not street_open() or run.leader_index() < 0 or run.area() != area or run.inside_tunnel():
		stop()
		return
	var lead := float(run.members[run.leader_index()].x)
	if reveal >= 0.0: reveal += dt
	var leaving := reveal > 2.38 or (reveal < 0.0 and age > 3.0 and not can_fill(lead))
	var preferred := minf(float(run.view_right) - 139.0, lead + 555.0)
	var shoulder := lane(preferred)
	var next_x := foot.x + dt * 620.0 if leaving else move_toward(foot.x, shoulder if not is_inf(shoulder) else preferred, dt * 1020.0)
	var dx := next_x - foot.x + float(run.world_px) - last_world
	wheel = fposmod(wheel + dx / 26.0, TAU)
	foot.x = next_x
	foot.y = run.ground_y(foot.x) - 1.0
	last_world = run.world_px
	if leaving and foot.x > run.view_right + 150.0:
		stop()
		return

	if age >= 0.61 and age < 2.10 and crew.size() < CROWD_SIZE:
		add_crew(lead)
	for person in crew:
		if person.state != "converted" or person.get("dinheiro_spilled", false):
			continue
		person.dinheiro_spilled = true
		drop_sack(g, person, lead)

	advance_coins()
	for event in run.events:
		if event.get("dinheiro_vivo", false) and event.get("physical_pickup", false):
			collected += 1
			trails.append({"origin": Vector2(run.world_px + float(event.x), event.y), "at": age})
	trails = trails.filter(func(t): return age - float(t.at) < 0.43)
	if reveal < 0.0 and not leaving and collected >= GOAL:
		reveal = 0.0
		g.sound.play("ritual_fill", -13.0)
	if reveal >= RELEASE_AFTER and not paid:
		paid = true
		run.gain_pickup_coins(PAYOUT)
		run.events.append({"type": "coin", "amount": PAYOUT, "x": foot.x - 82, "y": foot.y - 159})
		g.sound.play("smash", -9.0)
		g.sound.play("space_discovery", -15.0)
		g.shake = maxf(g.shake, 4.5)
	while reveal >= REWARD_TOSS_START + spilled * REWARD_INTERVAL and spilled < CROWD_SIZE:
		launch_person(lead)
		spilled += 1
	advance_people(g)

func can_fill(lead: float) -> bool:
	var potential := collected
	for person in crew:
		if not person.get("dinheiro_spilled", false) and (person.state == "converted" or (not person.taken and float(person.x) >= lead - 180.0)):
			potential += COINS_PER_SACK
	for coin in minted:
		if not coin.taken and (float(coin.x) >= lead - 180.0 or float(run.elapsed) < float(coin.pickup_after)):
			potential += 1
	return potential >= GOAL

func add_crew(lead: float) -> void:
	var row_x := lead + 204.0
	if not crew.is_empty(): row_x = maxf(row_x, float(crew.back().x) + 124.0)
	while crew.size() < CROWD_SIZE:
		var x := lane(row_x)
		if is_inf(x): return
		crew.append(spawn_person(x, crew.size() % 2, true))
		row_x = x + 124.0

func spawn_person(x: float, variant: int, carries_money: bool) -> Dictionary:
	var entity := run.add_entity("civilian", x, run.ground_y(x), variant, 70.0, true)
	entity.dinheiro_sack = carries_money
	if variant == 0:
		entity.civil_clip = "corrida"
		entity.civil_time = 0.0
		HordeRun.civil_turn(entity, false)
	elif variant == 1:
		entity.woman_clip = "run"
		entity.woman_time = 0.0
	if variant < 2:
		entity.vx = 59.0
		entity.flee_speed = 59.0
		entity.pose = "run"
	return entity

func drop_sack(g, person: Dictionary, lead: float) -> void:
	var point := Vector2(person.x, person.y - 59.0)
	g.effects.spark(point, Color("ffc965"), 17)
	g.sound.play("glass_break", -21.0)
	var origin := Vector2(run.world_px + point.x, point.y)
	for i in range(COINS_PER_SACK):
		var target := maxf(float(run.world_px) + lead + 118.0, last_trail + 56.0)
		var x := lane(target - float(run.world_px))
		if not is_inf(x): target = x + float(run.world_px)
		var dest := Vector2(target, run.ground_y(target - float(run.world_px)) - 48.0 - 5.0 * float(i % 2))
		var duration := 0.29 + float(i) * 0.037
		var coin := run.add_entity("coin", point.x, point.y, 0, 48.0, true)
		coin.dinheiro_vivo = true
		minted.append(coin)
		coin.pickup_after = float(run.elapsed) + duration
		coin_flights.append({"entity": coin, "from": origin, "to": dest, "at": float(run.elapsed), "duration": duration, "index": i})
		last_trail = target

func advance_coins() -> void:
	for flight in coin_flights:
		var p := clampf((float(run.elapsed) - float(flight.at)) / float(flight.duration), 0.0, 1.0)
		var start: Vector2 = flight.from
		var finish: Vector2 = flight.to
		var point := start.lerp(finish, p) - Vector2(0, sin(p * PI) * (40.0 + flight.index * 8.0))
		flight.entity.x = point.x - float(run.world_px)
		flight.entity.y = point.y
	coin_flights = coin_flights.filter(func(f): return float(run.elapsed) < float(f.entity.pickup_after))

func settle_coin(flight: Dictionary) -> void:
	if flight.entity.taken: return
	var point: Vector2 = flight.to
	flight.entity.x = point.x - float(run.world_px)
	flight.entity.y = point.y
	flight.entity.pickup_after = run.elapsed

func launch_person(lead: float) -> void:
	var future := maxf(foot.x - 138.0 + spilled * 79.0, lead + 208.0 + float(run.speed) * TOSS_SECONDS)
	var x := lane(future)
	if is_inf(x): x = future
	var pose := Art.rig(foot, age, reveal, 1.0)
	var origin: Vector2 = pose.mouth
	var end := Vector2(x + float(run.world_px), run.ground_y(x))
	origin.x += float(run.world_px)
	people_in_air.append({"from": origin, "to": end, "at": age, "variant": spilled})

func advance_people(g) -> void:
	for actor in people_in_air:
		if age - float(actor.at) < TOSS_SECONDS: continue
		var point: Vector2 = actor.to
		var x := lane(point.x - float(run.world_px))
		if not is_inf(x):
			spawn_person(x, int(actor.variant), false)
			g.effects.dust(Vector2(x, run.ground_y(x)), 8, 0.64)
	people_in_air = people_in_air.filter(func(a): return age - float(a.at) < TOSS_SECONDS)

func stop() -> void:
	for flight in coin_flights:
		settle_coin(flight)
	rolling = false
	crew.clear()
	trails.clear()
	coin_flights.clear()
	minted.clear()
	people_in_air.clear()

func bird_point(rest: Vector2) -> Vector2:
	if not rolling: return rest
	var cue := smoothstep(0.02, 0.47, age) * (1.0 - smoothstep(1.02, 1.61, age))
	var laugh := smoothstep(0.0, 0.32, reveal) * (1.0 - smoothstep(1.02, 1.87, reveal))
	var point := foot + Vector2(-245.0, -224.0 - 55.0 * laugh)
	return rest.lerp(point, 0.80 * maxf(cue, laugh))

func paint(g) -> void:
	if not rolling or not run.has_floor(foot.x): return
	var c: Node2D = g.paint_target
	var count := mini(collected, GOAL)
	var pose := Art.rig(foot, age, reveal, float(count) / float(GOAL))
	var eye: Vector2 = pose.eye
	var gaze := Vector2(slot.point)
	for trail in trails:
		gaze = paint_trail(c, trail, eye)
	Art.paint(g, foot, pose, age, reveal, wheel, count, GOAL, gaze)
	for actor in people_in_air:
		paint_airborne(g, actor)
	if age < 1.54:
		var alpha := smoothstep(0.22, 0.52, age) * (1.0 - smoothstep(1.22, 1.54, age))
		g.text("DINHEIRO VIVO", foot + Vector2(0, -286.0), 25, Color(Art.CREAM, alpha), true, true, 4)
	if reveal >= 0.33 and reveal < 2.18:
		var alpha := smoothstep(0.33, 0.55, reveal) * (1.0 - smoothstep(1.89, 2.18, reveal))
		var x := clampf(foot.x - 273.0, float(run.view_left) + 196.0, float(run.view_right) - 196.0)
		var y := maxf(float(run.view_top) + 142.0, foot.y - 321.0)
		g.text("Eu disse que era dinheiro vivo.", Vector2(x, y), 22, Color(Art.CREAM, alpha), true, true, 4)

func paint_trail(c: Node2D, trail: Dictionary, eye: Vector2) -> Vector2:
	var point: Vector2 = trail.origin - Vector2(run.world_px, 0.0)
	var p := clampf((age - float(trail.at)) / 0.43, 0.0, 1.0)
	for i in range(5):
		var t := maxf(0.0, p - float(i) * 0.042)
		var spark := point.lerp(eye, t) - Vector2(0, sin(PI * t) * 48.0)
		var alpha := (1.0 - float(i) * 0.13) * sin(PI * maxf(0.01, p))
		c.draw_circle(spark, 4.2 - i * 0.55, Color(Art.GOLD, alpha), true, -1.0, true)
	return point

func paint_airborne(g, actor: Dictionary) -> void:
	var p := clampf((age - float(actor.at)) / TOSS_SECONDS, 0.0, 1.0)
	var a: Vector2 = actor.from
	var b: Vector2 = actor.to
	var point := a.lerp(b, p) - Vector2(run.world_px, sin(p * PI) * 57.0)
	var h := lerpf(48.0, 109.0, smoothstep(0.0, 0.83, p))
	var tilt := -0.43 * sin(p * PI)
	var tint := Color(1, 0.93, 0.95, smoothstep(0.0, 0.13, p))
	var c: Node2D = g.paint_target
	Art.shadow(c, Vector2(point.x, run.ground_y(point.x)), 23.0, 0.40 * p)
	match int(actor.variant):
		0: g.art.civil.paint(c, {"state": "normal", "civil_clip": "corrida", "civil_time": p, "civil_flip": true}, point, h, tint, tilt)
		1: g.art.woman.paint(c, {"woman_clip": "run", "woman_time": p, "woman_reverse": true}, point, h, tint, tilt)
		2: g.art.worker.paint(c, {"worker_clip": "defesa", "worker_time": p, "state": "normal"}, point, h, tint, tilt)
