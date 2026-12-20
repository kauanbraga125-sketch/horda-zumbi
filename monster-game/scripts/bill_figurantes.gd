extends RefCounted

const Paint = preload("bill_cofre_arte.gd")
const GOLD := Color("ffdd8e")
const PURPLE := Color("ca7bff")
const FIRST_EXIT := 0.79
const EXIT_STEP := 0.25
const LAND_TIME := 0.48

var run: HordeRun
var cash
var mode := ""
var age := 0.0
var area := -1
var vehicle: Dictionary = {}
var vehicle_world := 0.0
var passengers := 0
var released := 0
var shadows := 0
var copy_variant := 0
var people: Array[Dictionary] = []
var focus := Vector2.ZERO
var copy_origin := INF

func bind(course: HordeRun, vault) -> void:
	run = course
	cash = vault

func active() -> bool:
	return not mode.is_empty()

func next_vehicle(letter: bool) -> Dictionary:
	var first := run.leader_index()
	if first < 0: return {}
	var lead := float(run.members[first].x)
	var target: Dictionary = {}
	var best := INF
	for entity in run.entities:
		if entity.taken or not MonsterCatalog.VEHICLES.has(entity.kind) or entity.passengers.is_empty(): continue
		if letter and entity.kind not in ["bus", "truck"]: continue
		if float(entity.x) < lead + 148.0 or float(entity.x) > float(run.view_right) + 120.0: continue
		if float(entity.x) < best:
			best = float(entity.x)
			target = entity
	return target

func start_vehicle(kind: String, entity: Dictionary) -> void:
	start(kind)
	vehicle = entity
	vehicle_world = float(entity.x) + float(run.world_px)
	passengers = entity.passengers.size() if kind == "letra" else mini(3, entity.passengers.size())
	released = 0
	vehicle.bill_scene = true
	run.entities.erase(vehicle)
	run.physics_surfaces.erase(vehicle)

func start_shadow() -> void:
	start("sombra")
	shadows = 0

func start_copy(variant: int) -> void:
	start("duas")
	copy_variant = variant
	copy_origin = INF
	released = 0

func start(kind: String) -> void:
	mode = kind
	age = 0.0
	area = run.area()

func stop(restore: bool) -> void:
	if not vehicle.is_empty():
		vehicle.erase("bill_scene")
		if restore and not vehicle.taken and float(vehicle.x) >= float(run.view_left) - 120.0:
			vehicle.y = run.ground_y(vehicle.x)
			vehicle.tilt = 0.0
			run.entities.append(vehicle)
			run.physics_surfaces.append(vehicle)
		vehicle = {}
	people.clear()
	mode = ""

func step(g, dt: float) -> void:
	if not active(): return
	age += dt
	var index := run.leader_index()
	if index < 0 or run.dead or run.area() != area or run.inside_tunnel() or run.sky.active or run.space.active or run.sewer.active:
		stop(not run.dead and not run.sky.active and not run.space.active and not run.sewer.active)
		return
	var lead := float(run.members[index].x)
	match mode:
		"marionete", "letra": step_vehicle(g, lead)
		"sombra": step_shadow(g, lead, int(run.members[index].kind))
		"duas": step_copy(g, lead)
	advance_passengers(g)

func step_vehicle(g, lead: float) -> void:
	var last_exit := FIRST_EXIT + float(passengers - 1) * EXIT_STEP
	var hanging := lift(0.25, 0.80, last_exit + 0.38, last_exit + 1.15)
	vehicle.x = vehicle_world - float(run.world_px)
	if mode == "marionete":
		vehicle.x += hanging * clampf(lead + 440.0 - float(vehicle.x), -45.0, 325.0)
	vehicle.y = run.ground_y(float(vehicle.x)) - (hanging * 110.0 if mode == "marionete" else 0.0)
	vehicle.tilt = sin(age * 6.0) * hanging * 0.13 if mode == "marionete" else 0.0
	focus = Vector2(vehicle.x, vehicle.y - float(vehicle.height) * 0.78)
	while released < passengers and age >= FIRST_EXIT + released * EXIT_STEP:
		var origin := Vector2(vehicle.x - float(vehicle.width) * 0.204, vehicle.y - float(vehicle.height) * 0.15)
		if mode == "letra":
			var panel := door_region()
			origin = Vector2(vehicle.x + float(vehicle.width) * (panel.get_center().x - 0.5),
				vehicle.y - float(vehicle.height) * (1.0 - panel.end.y + 0.022))
		var lane_at: float = lead + 118.0 + float(run.speed) * LAND_TIME + released * 37.0
		if not toss(origin, lane_at, int(vehicle.passengers[0]), true): break
		vehicle.passengers.pop_front()
		released += 1
		g.sound.play("land", -20)
	if age >= last_exit + 1.43 and people.is_empty():
		# Seats that were not released stay on the original vehicle.
		stop(released < passengers or not vehicle.passengers.is_empty())

func step_shadow(g, lead: float, kind: int) -> void:
	focus = Vector2(lead + 71.0, run.ground_y(lead + 71.0))
	while shadows < 2 and age >= 1.02 + shadows * 0.27:
		var x: float = lead + 31.0 + shadows * 27.0
		if not run.has_floor(x): break
		var foot := Vector2(x, run.ground_y(x))
		run.add_member(kind, true, foot)
		g.effects.spark(foot - Vector2(0, 40.0), PURPLE, 13)
		shadows += 1
	if age > 2.08: stop(false)

func step_copy(g, lead: float) -> void:
	if is_inf(copy_origin):
		var candidate: float = cash.lane(lead + 315.0)
		if not is_inf(candidate): copy_origin = candidate + float(run.world_px)
	if not is_inf(copy_origin):
		var road := copy_origin - float(run.world_px)
		focus = Vector2(road, run.ground_y(road) - 128.0)
		if released == 0 and age >= 0.36 and toss(focus + Vector2(0, 23.0), maxf(road + float(run.speed) * 0.40, lead + 176.0), copy_variant, false):
			released = 1
			g.effects.spark(focus, PURPLE, 14)
	if age > 1.75 and people.is_empty(): stop(false)

func toss(origin: Vector2, target: float, variant: int, passenger: bool) -> bool:
	var end: float = cash.lane(target)
	if is_inf(end): return false
	var shift := Vector2(run.world_px, 0.0)
	people.append({"from": origin + shift, "to": Vector2(end, run.ground_y(end)) + shift,
		"at": age, "expires": age + LAND_TIME + 0.34, "variant": variant, "passenger": passenger})
	return true

func advance_passengers(g) -> void:
	for person in people:
		if age - float(person.at) < LAND_TIME: continue
		var dest: Vector2 = person.to
		var lane_at: float = cash.lane(dest.x - float(run.world_px))
		if is_inf(lane_at):
			if age >= float(person.expires):
				if person.passenger and not vehicle.is_empty(): vehicle.passengers.append(person.variant)
				person.done = true
			continue
		var body: Dictionary = cash.spawn_person(lane_at, int(person.variant), false)
		body.bill_reward = true
		body.rescued = person.passenger
		body.from_vehicle = person.passenger
		g.effects.dust(Vector2(lane_at, body.y), 8, 0.7)
		person.done = true
	people = people.filter(func(person): return not person.get("done", false))

func lift(a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, age) * (1.0 - smoothstep(c, d, age))

func bird_point(rest: Vector2) -> Vector2:
	if not active(): return rest
	var pull := smoothstep(0.0, 0.38, age)
	if mode in ["marionete", "letra"]:
		return rest.lerp(focus - Vector2(85.0, 47.0), pull * 0.80)
	return rest.lerp(focus - Vector2(54.0, 163.0 if mode == "sombra" else 36.0), pull * 0.58)

func paint(g, bird: Vector2) -> void:
	if not active(): return
	var c: Node2D = g.paint_target
	var view: Rect2 = g.scenery.view_rect()
	var name := ""
	var line := ""
	match mode:
		"marionete":
			paint_strings(c, bird, focus)
			g.draw_vehicle(vehicle)
			name = "MARIONETE DO CAOS"
			line = "Última parada. Todo mundo desce."
		"letra":
			g.draw_vehicle(vehicle)
			paint_door(g)
			name = "LETRA MIÚDA"
			line = "Você devia ter lido o contrato."
			if age > 0.57:
				g.text("DESEMBARQUE", focus - Vector2(0.0, 56.0), 19, GOLD, true, true, 4)
		"sombra":
			paint_shadows(g)
			name = "SOMBRA REBELDE"
			line = "Até as sombras conseguiram. Querem uma medalha?"
		"duas":
			paint_crack(c, focus)
			name = "DUAS VERSÕES DOS FATOS"
			line = "Duas testemunhas. Nenhuma confiável."
	for person in people: paint_person(g, person)
	var alpha := lift(0.08, 0.30, 1.30, 1.88)
	var centre := Vector2(view.get_center().x + 45.0, view.position.y + 184.0)
	g.text(name, centre, 22, Color(GOLD, alpha), true, true, 5)
	g.text(line, centre + Vector2(0, 29.0), 19, Color(Paint.CREAM, alpha), true, true, 4)

func paint_strings(c: Node2D, bird: Vector2, roof: Vector2) -> void:
	var alpha := lift(0.08, 0.44, FIRST_EXIT + passengers * EXIT_STEP, FIRST_EXIT + passengers * EXIT_STEP + 0.65)
	for i in range(4):
		var hook := roof + Vector2((i - 1.5) * float(vehicle.width) * 0.22, 7.0)
		var knot := bird + Vector2((i - 1.5) * 19.0, 22.0)
		var wire := PackedVector2Array([knot, knot.lerp(hook, 0.61) + Vector2(sin(age * 12 + i) * 9.0, 4.0), hook])
		c.draw_polyline(wire, Color(GOLD, alpha * 0.90), 2.6, true)
		c.draw_circle(hook, 4.0, Color(PURPLE, alpha), true, -1.0, true)

func door_region() -> Rect2:
	return Rect2(0.435, 0.218, 0.169, 0.685) if vehicle.kind == "bus" else Rect2(0.133, 0.277, 0.13, 0.53)

func paint_door(g) -> void:
	var closing := FIRST_EXIT + passengers * EXIT_STEP + 0.24
	var opening := lift(0.44, 0.73, closing, closing + 0.29)
	if opening < 0.01: return
	var c: Node2D = g.paint_target
	var spec: Dictionary = MonsterCatalog.VEHICLES[vehicle.kind]
	var tex: AtlasTexture = g.art.vehicles[int(spec.icon)]
	var size := Vector2(vehicle.width, vehicle.height)
	var top_left := Vector2(vehicle.x - size.x * 0.5, vehicle.y - size.y)
	var normal := door_region()
	var box := Rect2(top_left + size * normal.position, size * normal.size)
	c.draw_rect(box, Color(0.073, 0.042, 0.060, opening))
	var source := Rect2(tex.region.position + tex.region.size * normal.position, tex.region.size * normal.size)
	var half := box.size.x * 0.5
	var slide := half * 0.87 * opening
	for i in range(2):
		var offset := float(i) * half + (-slide if i == 0 else slide)
		var leaf := Rect2(box.position + Vector2(offset, 0), Vector2(half, box.size.y))
		var visible := leaf.intersection(box)
		if not visible.has_area(): continue
		var uv := Rect2(source.position + Vector2(float(i) * source.size.x * 0.5, 0), Vector2(source.size.x * 0.5, source.size.y))
		uv.position.x += (visible.position.x - leaf.position.x) / half * uv.size.x
		uv.size.x *= visible.size.x / half
		c.draw_texture_rect_region(tex.atlas, visible, uv)
	c.draw_line(box.end - Vector2(box.size.x, 2), box.end - Vector2(0, 2), Color(GOLD, opening * 0.55), 2.0, true)

func paint_shadows(g) -> void:
	var c: Node2D = g.paint_target
	var index := run.leader_index()
	if index < 0: return
	for i in range(2):
		var p := clampf((age - 0.20 - i * 0.23) / 0.83, 0.0, 1.0)
		if p <= 0.0 or p >= 1.0: continue
		var x := focus.x + lerpf(-110.0 + i * 41.0, -40.0 + i * 27.0, p)
		var foot := Vector2(x, run.ground_y(x) - sin(PI * p) * (113.0 + i * 38.0))
		Paint.shadow(c, Vector2(x, run.ground_y(x)), 38.0, 0.65 * sin(PI * p))
		g.actor.paint(c, int(run.members[index].kind), foot, 104.0, age * 8.0, "run", age, 0, Color(0.38, 0.23, 0.50, sin(PI * p)))

func paint_crack(c: Node2D, point: Vector2) -> void:
	if point == Vector2.ZERO: return
	var alpha := lift(0.0, 0.27, 0.67, 1.35)
	var fork := PackedVector2Array()
	for i in range(7):
		var x := (-1.0 if i % 2 == 0 else 1.0) * (9.0 + 2.0 * i)
		fork.append(point + Vector2(x, i * 21.0 - 68.0) * alpha)
	c.draw_polyline(fork, Color("301047"), 17.5 * alpha, true)
	c.draw_polyline(fork, Color(PURPLE, alpha), 4.1, true)
	c.draw_circle(point, 52.0 * alpha, Color(PURPLE, alpha * 0.09), true, -1.0, true)

func paint_person(g, person: Dictionary) -> void:
	var p := clampf((age - float(person.at)) / LAND_TIME, 0.0, 1.0)
	var a: Vector2 = person.from
	var b: Vector2 = person.to
	var foot := a.lerp(b, smoothstep(0.0, 1.0, p)) - Vector2(run.world_px, 28.0 * sin(PI * p))
	var height := lerpf(63.0, 105.0, p)
	var tint := Color(1.0, 0.91, 0.85, smoothstep(0.0, 0.22, p))
	var tilt := -0.24 * sin(PI * p)
	var c: Node2D = g.paint_target
	Paint.shadow(c, Vector2(foot.x, run.ground_y(foot.x)), 21.0, p * 0.39)
	match int(person.variant):
		0: g.art.civil.paint(c, {"state":"normal", "civil_clip":"corrida", "civil_time":age, "civil_flip":true}, foot, height, tint, tilt)
		1: g.art.woman.paint(c, {"woman_clip":"run", "woman_time":age, "woman_reverse":true}, foot, height, tint, tilt)
		2: g.art.worker.paint(c, {"worker_clip":"defesa", "worker_time":age, "state":"normal"}, foot, height, tint, tilt)
