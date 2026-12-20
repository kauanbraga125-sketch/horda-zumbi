extends Node2D
## Fixed-camera encounter rendered over the paused run.

const Scenery = preload("ceu_de_papel_arte.gd")
const Aircraft = preload("aeronaves_de_papel.gd")
const Events = preload("eventos_ceu_de_papel.gd")
const Reactions = preload("reacoes_de_papel.gd")
const LENGTH := 10.0
const EXTRA := 3.0
const FOLD := .61
const SURFACE := 590.0
const SIZE := Vector2(1280, 720)
const DECK := 553.0
const CAPTURE_RADIUS := 103.0
const DENTURE_RADIUS := 53.0
const GLASS_RADIUS := 41.0

signal completed(amount: int)

enum Phase { HIDDEN, OPENING, PLAY, CLOSING }
enum Descent { WAITING, FALLING, CAPTURED, ESCAPED, SUNK }
enum Hazard { BAT, CLOUD }

var host
var backdrop: Node2D
var action: Node2D
var folding: Node2D
var phase := Phase.HIDDEN
var phase_age := 0.0
var elapsed := 0.0
var deadline := LENGTH
var sky: ImageTexture
var people: Array[Dictionary] = []
var flights: Array[Dictionary] = []
var clocks: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var specials := Events.new()
var event_rng := RandomNumberGenerator.new()
var caught := 0
var guided := 0
var committed := 0
var gained := 0
var hits := 0
var bite_started := -9.0
var bite_pos := Vector2.ZERO
var begin_tear := Vector2(640, 400)
var pen := -9
var stroke := PackedVector2Array()
var current := PackedVector2Array()
var current_left := 0.0
var serial := 0

func setup(game) -> bool:
	host = game
	visible = false
	var path := "res://assets/art/bird_powers/rabisco/ceu_macabro.png"
	var page := Image.load_from_file(path)
	if page == null:
		return false
	page.generate_mipmaps()
	sky = ImageTexture.create_from_image(page)
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	event_rng.randomize()
	backdrop = Node2D.new()
	backdrop.draw.connect(paint_backdrop)
	add_child(backdrop)
	action = Node2D.new()
	action.draw.connect(paint_action)
	add_child(action)
	folding = Node2D.new()
	folding.draw.connect(paint_fold)
	add_child(folding)
	return true

func start(tear: Vector2) -> void:
	begin_tear = tear
	phase = Phase.OPENING
	phase_age = 0.0
	elapsed = 0.0
	deadline = LENGTH
	people.clear()
	flights.clear()
	clocks.clear()
	hazards.clear()
	stroke.clear()
	current.clear()
	current_left = 0.0
	pen = -9
	caught = 0
	guided = 0
	committed = 0
	gained = 0
	hits = 0
	serial = 0
	bite_started = -9.0
	add_flight(Aircraft.Kind.PLANE, .86, 575.0, 111.0, 1.0)
	add_flight(Aircraft.Kind.HELICOPTER, 2.83, 1048.0, 125.0, -1.0)
	add_flight(Aircraft.Kind.PLANE, 4.94, 626.0, 108.0, 1.0)
	specials.reset(event_rng)
	add_mover(clocks, 0, 1.7, 2.93, Vector2(183,282), Vector2(361,254), 19.0)
	add_mover(clocks, 0, 6.35, 2.89, Vector2(1155,165), Vector2(983,191), 17.0)
	add_mover(hazards, Hazard.BAT, .94, 3.28, Vector2(-76,291), Vector2(1356,294), 19.0)
	add_mover(hazards, Hazard.CLOUD, 3.29, 5.65, Vector2(1294,441), Vector2(-112,458), 14.0)
	add_mover(hazards, Hazard.BAT, 5.43, 3.69, Vector2(1353,281), Vector2(-76,331), 23.0)
	add_mover(hazards, Hazard.BAT, 9.84, 3.25, Vector2(-81,288), Vector2(1361,342), 22.0)
	add_mover(hazards, Hazard.CLOUD, 11.15, 5.10, Vector2(-122,435), Vector2(1340,420), 14.0)
	add_mover(hazards, Hazard.BAT, 13.12, 3.56, Vector2(1344,285), Vector2(-79,312), 21.0)
	visible = true
	configure_view()
	backdrop.visible = false
	action.visible = false
	backdrop.queue_redraw()
	folding.queue_redraw()

func add_flight(kind: int, jump: float, x: float, y: float, direction: float) -> void:
	var flight := {
		"id": flights.size(), "kind": kind, "jump": jump, "x": x, "y": y, "direction": direction,
		"appear": maxf(0, jump - 1.10), "speed": 258.0 if kind == Aircraft.Kind.PLANE else 250.0,
	}
	flights.append(flight)
	drop_person(flight, jump)
	drop_person(flight, jump + Aircraft.JUMP_SPACING)

func drop_person(flight: Dictionary, time: float) -> void:
	var index := people.size()
	var exit := Aircraft.chute_exit(flight, time)
	var pos := exit + Vector2(0, 40)
	people.append({
		"id": index, "point": pos, "exit": exit, "flight": int(flight.id), "born": time,
		"state": Descent.WAITING, "open": 0.0, "changed": 0.0,
		"flow": Vector2.ZERO, "flow_left": 0.0, "mark": -1, "resolution": Vector2.ZERO,
		"snag": 0.0, "shove": float(flight.direction) * 87.0, "damage": -9.0, "event_mark": -1,
		"facing": float(flight.direction),
		"tear_at": -9.0, "tear_origin": Vector2.ZERO, "tear_side": 1.0, "deck_x": 0.0,
		"denture_bite": false, "bite_played": false,
	})

func add_mover(group: Array[Dictionary], kind: int, time: float, span: float, source: Vector2,
		destination: Vector2, sway: float) -> void:
	group.append({
		"kind": kind, "at": time, "span": span, "source": source, "destination": destination,
		"sway": sway, "claimed": false, "claim_time": -9.0, "claim_point": Vector2.ZERO,
	})

func in_sky(item: Dictionary) -> bool:
	return elapsed >= float(item.at) and elapsed < float(item.at) + float(item.span)

func motion_of(item: Dictionary) -> Vector2:
	var phase_time := elapsed - float(item.at)
	var progress := clampf(phase_time / float(item.span), 0, 1)
	return Vector2(item.source).lerp(item.destination, progress) + Vector2(0, float(item.sway) * sin(phase_time * 4.07))

func collect_clock(point: Vector2) -> bool:
	for clock in clocks:
		if clock.claimed or not in_sky(clock) or point.distance_squared_to(motion_of(clock)) > GLASS_RADIUS * GLASS_RADIUS:
			continue
		clock.claimed = true
		clock.claim_point = motion_of(clock)
		clock.claim_time = elapsed
		if gained == 0:
			add_flight(Aircraft.Kind.HELICOPTER, deadline - 1.19, 664.0, 123.0, -1.0)
		else:
			add_flight(Aircraft.Kind.PLANE, deadline - 1.19, 508.0, 110.0, 1.0)
		deadline += EXTRA
		gained += 1
		host.sound.play("challenge", -17)
		return true
	return false

func configure_view() -> void:
	var window := get_viewport_rect().size
	var fit := minf(window.x / SIZE.x, window.y / SIZE.y)
	scale = Vector2.ONE * fit
	position = (window - scale * SIZE) * .5

func mouths_x(time: float) -> float:
	return 640.0 + 269.0 * sin(time * .77 - 1.65)

func boat_x(time: float) -> float:
	return 642.0 + 418.0 * sin(.69 * time + 2.31)

func advance(dt: float) -> void:
	if phase == Phase.HIDDEN:
		return
	configure_view()
	phase_age += dt
	match phase:
		Phase.OPENING:
			backdrop.visible = phase_age >= FOLD * .45
			action.visible = backdrop.visible
			if phase_age >= FOLD:
				phase = Phase.PLAY
				phase_age = 0.0
		Phase.PLAY:
			elapsed += dt
			current_left = maxf(0, current_left - dt)
			advance_events(dt)
			for person in people:
				advance_person(person, dt)
			update_reaction_sounds()
			if elapsed >= deadline:
				close()
		Phase.CLOSING:
			backdrop.visible = phase_age <= FOLD * .56
			action.visible = backdrop.visible
			if action.visible:
				update_reaction_sounds()
			if phase_age >= FOLD:
				phase = Phase.HIDDEN
				visible = false
				completed.emit(caught)
				return
	action.queue_redraw()
	folding.queue_redraw()

func close() -> void:
	phase = Phase.CLOSING
	phase_age = 0.0
	pen = -9
	stroke.clear()
	host.sound.play("power_end", -18)

func advance_events(dt: float) -> void:
	var candidates: Array[Vector2] = []
	for person in people:
		var point: Vector2 = person.point
		if int(person.state) == Descent.FALLING and point.y < DECK - 155.0:
			candidates.append(point + Vector2(float(person.shove) * .2, -86.0))
		elif int(person.state) == Descent.WAITING and float(person.born) < elapsed + .50:
			candidates.append(point + Vector2(float(person.facing) * 21.0, -117.0))
	var cue := specials.advance(elapsed, deadline, candidates)
	if not cue.is_empty():
		host.sound.play(cue, -21)
	if specials.sneeze_due(elapsed-dt, elapsed):
		host.sound.play("space_dash",-16)

func advance_person(person: Dictionary, dt: float) -> void:
	var t := elapsed - float(person.born)
	if int(person.state) == Descent.WAITING and t >= 0.0:
		person.state = Descent.FALLING
	if int(person.state) != Descent.FALLING:
		return
	var point: Vector2 = person.point
	var scraped := float(person.snag)
	var opened := smoothstep(.08, .68, t) * (1.0 - .82 * smoothstep(0, .19, scraped))
	person.open = opened
	check_current(person, point - Vector2(0, 64.0))
	var canopy := point - Vector2(0, 88.0)
	check_hazards(person, canopy)
	check_special(person, canopy)
	person.flow_left = maxf(0, float(person.flow_left) - dt)
	person.snag = maxf(0, float(person.snag) - dt)
	person.shove = move_toward(float(person.shove), 0.0, dt * 180.0)
	var wind := Vector2(person.flow) * smoothstep(0.0, .22, float(person.flow_left))
	var index := int(person.id)
	var fall := lerpf(220.0, 128.0 + (index % 3) * 6.0, opened)
	var velocity := Vector2(sin(t * 3.05 + index * 1.3) * 12.0 + wind.x * 265.0 + float(person.shove), fall + wind.y * 25.0)
	var next := point + velocity * dt
	next.x = clampf(next.x, 92.0, 1188.0)
	person.point = next
	if point.y < DECK and next.y >= DECK and absf(next.x - boat_x(elapsed)) < 73.0:
		resolve(person, Descent.ESCAPED, Vector2(next.x, DECK))
	elif next.y >= SURFACE - 24.0:
		var jaw := mouths_x(elapsed)
		if absf(next.x - jaw) <= CAPTURE_RADIUS:
			resolve(person, Descent.CAPTURED, Vector2(next.x, SURFACE - 8.0))
		elif absf(next.x - specials.denture_x(elapsed, jaw)) <= DENTURE_RADIUS:
			resolve(person, Descent.CAPTURED, Vector2(next.x, SURFACE - 8.0), true)
		elif next.y >= SURFACE + 4.0:
			resolve(person, Descent.SUNK, Vector2(next.x, SURFACE))

func check_special(person: Dictionary, canopy: Vector2) -> void:
	var event := specials.current
	if event.is_empty() or int(person.event_mark) == int(event.serial) or float(person.open) < .43:
		return
	var pulse := specials.impulse(canopy, elapsed)
	if pulse.is_zero_approx():
		return
	person.event_mark = int(event.serial)
	person.damage = elapsed
	person.flow_left = 0.0
	person.shove = pulse.x
	person.snag = pulse.y
	specials.effects[int(event.kind)] += 1
	if int(event.kind) == Events.Kind.HAND:
		tear_canopy(person, canopy)
		host.sound.play("glass_break",-21)

func check_hazards(person: Dictionary, canopy: Vector2) -> void:
	if elapsed - float(person.damage) < .78 or float(person.open) < .38:
		return
	for obstacle in hazards:
		if not in_sky(obstacle):
			continue
		var delta := canopy - motion_of(obstacle)
		var bat := int(obstacle.kind) == Hazard.BAT
		var body := Vector2(40, 27) if bat else Vector2(74, 31)
		if (delta / body).length_squared() > 1:
			continue
		hits += 1
		person.damage = elapsed
		person.flow_left = 0.0
		person.snag = .61 if bat else .18
		person.shove = signf(float(obstacle.destination.x) - float(obstacle.source.x)) * (64.0 if bat else 158.0)
		if bat:
			tear_canopy(person, canopy)
		host.sound.play("glass_break" if bat else "space_dash", -26)
		return

func tear_canopy(person: Dictionary, canopy: Vector2) -> void:
	person.tear_at = elapsed
	person.tear_origin = canopy - Vector2(0,10)
	person.tear_side = signf(float(person.shove))

func check_current(person: Dictionary, point: Vector2) -> void:
	if current_left <= 0.0 or int(person.mark) == serial or current.size() < 2:
		return
	for i in range(1, current.size()):
		var a := current[i - 1]
		var b := current[i]
		if point.distance_squared_to(Geometry2D.get_closest_point_to_segment(point, a, b)) <= 31.0 * 31.0:
			person.flow = (b - a).normalized()
			person.flow_left = 1.17
			person.mark = serial
			guided += 1
			return

func resolve(person: Dictionary, outcome: int, point: Vector2, extra_jaw: bool = false) -> void:
	person.state = outcome
	person.resolution = point
	person.changed = elapsed
	if outcome == Descent.CAPTURED:
		caught += 1
		person.denture_bite = extra_jaw
		if extra_jaw:
			specials.effects[Events.Kind.DENTURE] += 1
			specials.bite_at = elapsed
		else:
			bite_started = elapsed
			bite_pos = point
	elif outcome == Descent.ESCAPED:
		var deck := Scenery.boat_pose(boat_x(elapsed), elapsed, DECK)
		person.deck_x = (deck.affine_inverse() * point).x
		host.sound.play("land", -24)
	else:
		host.sound.play("sewer_splash", -27)

func reaction_age(person: Dictionary) -> float:
	var turn := phase_age if phase == Phase.CLOSING else 0.0
	return elapsed - float(person.changed) + turn

func update_reaction_sounds() -> void:
	for person in people:
		if int(person.state) != Descent.CAPTURED or person.bite_played or reaction_age(person) < Reactions.BITE:
			continue
		person.bite_played = true
		host.sound.play("sewer_splash", -15)
		host.sound.play("soul_capture", -19)

func on_input(event: InputEvent) -> bool:
	if phase == Phase.HIDDEN:
		return false
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_BACK] and phase == Phase.PLAY:
			close()
		return true
	if event is InputEventScreenTouch:
		if event.pressed:
			start_stroke(event.index, event.position)
		elif event.index == pen:
			if event.canceled:
				stroke.clear()
				pen = -9
			else:
				release_stroke(event.position)
		return true
	if event is InputEventScreenDrag:
		if event.index == pen:
			extend_stroke(event.position)
		return true
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				start_stroke(-1, event.position)
			elif pen == -1:
				release_stroke(event.position)
		return true
	if event is InputEventMouseMotion:
		if pen == -1:
			extend_stroke(event.position)
		return true
	return false

func paper_position(screen: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen

func start_stroke(id: int, screen: Vector2) -> void:
	if phase != Phase.PLAY:
		return
	var point := paper_position(screen)
	if collect_clock(point) or pen != -9 or not Rect2(52, 86, 1176, SURFACE - 106).has_point(point):
		return
	pen = id
	stroke = PackedVector2Array([point])

func extend_stroke(screen: Vector2) -> void:
	var point := paper_position(screen).clamp(Vector2(52, 86), Vector2(1228, SURFACE - 20))
	if stroke.size() < 88 and point.distance_to(stroke[-1]) > 9:
		stroke.append(point)

func release_stroke(screen: Vector2) -> void:
	extend_stroke(screen)
	pen = -9
	if stroke.size() >= 2 and stroke[0].distance_to(stroke[-1]) >= 46:
		current = stroke.duplicate()
		current_left = 1.48
		serial += 1
		committed += 1
		host.sound.play("guard", -26)
	stroke.clear()

func paint_backdrop() -> void:
	Scenery.paint_sky(backdrop, SIZE, sky)

func paint_action() -> void:
	var t := elapsed
	Scenery.paint_surface(action, t, SURFACE)
	Scenery.paint_rescue_boat(action, boat_x(t), t, DECK)
	var jaw := mouths_x(t)
	for person in people:
		if int(person.state) == Descent.CAPTURED:
			paint_captured(person, jaw)
	var bite := t - bite_started + (phase_age if phase == Phase.CLOSING else 0.0)
	Scenery.paint_horde(action, jaw, t, SURFACE, bite, bite_pos.x)
	Scenery.paint_drifting_paper(action, t)
	for flight in flights:
		Aircraft.draw(action, flight, t)
	for obstacle in hazards:
		if in_sky(obstacle):
			var pace := t - float(obstacle.at)
			Scenery.paint_obstacle(action, motion_of(obstacle), int(obstacle.kind), pace,
				signf(float(obstacle.destination.x) - float(obstacle.source.x)))
	specials.paint(action, t, SURFACE, jaw, host.art.title_font)
	for person in people:
		paint_person(person)
	if current_left > 0:
		Scenery.paint_current(action, current, t, smoothstep(0, .40, current_left))
	if stroke.size() >= 2:
		Scenery.paint_current(action, stroke, t, .84)
	for clock in clocks:
		if clock.claimed:
			var time := elapsed - float(clock.claim_time)
			if time < 1.15:
				Scenery.paint_added_time(action, host.art.title_font, clock.claim_point, time)
		elif in_sky(clock):
			Scenery.paint_hourglass(action, motion_of(clock), t - float(clock.at),
				float(clock.at) + float(clock.span) - t, host.art.title_font)
	Scenery.paint_hud(action, host.art.title_font, host.art.body_font, caught, people.size(), deadline - t, deadline,
		committed == 0 and t < 4.4, t)

func paint_captured(person: Dictionary, jaw: float) -> void:
	var age := reaction_age(person)
	var contact: Vector2 = person.resolution
	if age < Reactions.BITE + .045:
		var target := lerpf(jaw, contact.x, .78)
		if person.denture_bite:
			var extra := specials.denture_x(elapsed, jaw)
			target = contact.x if is_inf(extra) else extra
		Reactions.eaten(action, person.point, Vector2(target, SURFACE-16), age, int(person.id))

func paint_person(person: Dictionary) -> void:
	var index := int(person.id)
	var point: Vector2 = person.point
	var t := elapsed - float(person.born)
	match int(person.state):
		Descent.FALLING:
			var sway := sin(t * 5.9 + index * 1.37)
			var tilt := sway * .095 + Vector2(person.flow).x * smoothstep(0.0, .40, float(person.flow_left)) * .19
			var leap := 1.0 - smoothstep(0, .32, t)
			tilt += float(person.facing) * leap * .31
			var rip := elapsed - float(person.tear_at)
			if rip < Reactions.RIP_LENGTH:
				tilt += sin(rip*28.0)*.20*(1.0-smoothstep(.23,.78,rip))
			action.draw_set_transform(point, tilt, Vector2.ONE * lerpf(1.0,.78,leap))
			if rip < Reactions.RIP_LENGTH:
				Reactions.torn_chute(action, rip, sway*8.0, index)
			elif float(person.open) > .08:
				Scenery.paint_chute(action, float(person.open), sway * 8.0, smoothstep(.10, .35, t), index)
			Scenery.paint_person(action, t * 5.8 + index * 2.2, index, .83, smoothstep(0, .095, t))
			action.draw_set_transform(Vector2.ZERO)
			if rip < Reactions.RIP_LENGTH:
				Reactions.scraps(action, person.tear_origin, rip, float(person.tear_side), index)
			var hit := elapsed - float(person.damage)
			if hit < .49:
				Scenery.paint_impact(action, point - Vector2(0, 92), hit / .49)
		Descent.CAPTURED:
			var age := reaction_age(person) - Reactions.BITE
			if age >= 0:
				Scenery.paint_fallen_chute(action, person.resolution, age, index, true)
		Descent.SUNK:
			Scenery.paint_fallen_chute(action, person.resolution, reaction_age(person), index, false)
		Descent.ESCAPED:
			var age := reaction_age(person)
			var deck := Scenery.boat_pose(boat_x(elapsed), elapsed, DECK)
			var x := float(person.deck_x)
			x = lerpf(x, -49.0 if x < -14.0 else 43.0, smoothstep(.14,.49,age))
			Reactions.painted_landing(action, deck, x, person.resolution, age, index)

func paint_fold() -> void:
	if phase == Phase.OPENING or phase == Phase.CLOSING:
		Scenery.paint_page_turn(folding, SIZE, begin_tear, phase_age / FOLD, phase == Phase.CLOSING)
