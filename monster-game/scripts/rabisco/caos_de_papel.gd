extends Node2D
## A single ground-run activation. Attach to the game's world_canvas and call setup.

const Flight = preload("rabisco_voo.gd")
const Ink = preload("rabiscos_de_papel.gd")
const PEOPLE := Ink.Sketch.PEOPLE
const CAR := Ink.Sketch.CAR
const PLANE := Ink.Sketch.PLANE
const TOTAL := 12
const CAR_NEED := int(MonsterCatalog.VEHICLES.car.need)
const SHAPE_TIMES := [Vector2(.58, 1.45), Vector2(2.91, 3.72), Vector2(5.71, 6.57)]

var game
var run: HordeRun
var rig: Flight
var ink_floor: Node2D
var figures: Node2D
var accent: Node2D
var stages: Array[Dictionary] = []
var civilians: Array[Dictionary] = []
var splashes: Array[Dictionary] = []
var joined_ids: Array[int] = []
var captured: Array[int] = [0, 0, 0]
var age := -1.0
var clock := 0.0
var wing_time := 0.0
var scroll_speed := 305.0
var flip_effort := 0
var wing_clearance := 0.0
var tip_seen: Array[bool] = [false, false, false]
var plane_callout := false

func setup(host, atlas: String) -> bool:
	game = host
	run = host.runner
	rig = Flight.new()
	if not rig.load_art(atlas):
		rig.free()
		return false
	ink_floor = new_layer(1, paint_stencils)
	figures = new_layer(3, paint_figures)
	accent = new_layer(5, paint_accents)
	rig.scale = Vector2.ONE * .309
	rig.z_index = 4
	add_child(rig)
	pose_bird(0)
	return true

func new_layer(layer: int, render: Callable) -> Node2D:
	var canvas := Node2D.new()
	canvas.z_index = layer
	canvas.draw.connect(render)
	add_child(canvas)
	return canvas

func _input(event: InputEvent) -> void:
	if not playable() or age >= 0.0:
		return
	if event is InputEventScreenTouch and event.pressed:
		press(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		press(event.position)

func press(screen_point: Vector2) -> void:
	var touch := get_global_transform_with_canvas().affine_inverse() * screen_point
	if touch.distance_to(rig.position) <= 78:
		get_viewport().set_input_as_handled()
		cast()

func playable() -> bool:
	return (is_instance_valid(game) and rig != null and game.screen == "run" and game.intro_left <= 0.0
		and not run.dead and not run.sky.active and not run.sewer.active and not run.space.active
		and not run.bird.rescue_pending())

func _physics_process(dt: float) -> void:
	if playable():
		tick(dt)

func lead() -> Vector2:
	var index := run.leader_index()
	if index < 0:
		return Vector2(run.ANCHOR, run.FLOOR)
	return Vector2(run.members[index].x, run.members[index].y)

func road(x: float) -> float:
	return run.ground_y(x - run.world_px)

func street(point: Vector2) -> Vector2:
	return point - Vector2(run.world_px, 0)

func cast() -> void:
	age = 0.0
	scroll_speed = maxf(220, run.last_effective_speed)
	var origin := lead().x + float(run.world_px)
	var offsets := [1.83 * scroll_speed + 29, 3.82 * scroll_speed + 153, 6.86 * scroll_speed + 224]
	for kind in SHAPE_TIMES.size():
		var timing: Vector2 = SHAPE_TIMES[kind]
		var x: float = origin + float(offsets[kind])
		stages.append({
			"kind": kind, "anchor": Vector2(x, road(x)), "begin": timing.x, "lift": timing.y,
			"layout": Ink.trace(kind), "released": false, "push": 0.0, "broken": -1.0, "impact": Vector2.ZERO,
		})
	game.show_toast("RABISCO • CAOS DE PAPEL", 1.45)
	game.sound.play("space_energy", -17)

func tick(dt: float) -> void:
	if rig == null:
		return
	clock += dt
	if age >= 0.0:
		age += dt
		update_stages(dt)
		update_people(dt)
		for i in range(splashes.size() - 1, -1, -1):
			if age - float(splashes[i].born) > float(splashes[i].duration):
				splashes.remove_at(i)
	pose_bird(dt)
	ink_floor.queue_redraw()
	figures.queue_redraw()
	accent.queue_redraw()

func update_stages(dt: float) -> void:
	for stage in stages:
		var live_age := age - float(stage.lift)
		if live_age < 0.0:
			continue
		if int(stage.kind) == PEOPLE and not stage.released:
			stage.released = true
			for i in range(2):
				var start_x := Vector2(stage.anchor).x + (-51.0 if i == 0 else 50.0)
				passenger(PEOPLE, i, Vector2(start_x, road(start_x)), scroll_speed * (.27 + i * .055), 0)
		elif int(stage.kind) == CAR:
			update_car(stage, dt, live_age)
		elif int(stage.kind) == PLANE:
			update_plane(stage, live_age)

func update_car(stage: Dictionary, dt: float, live_age: float) -> void:
	var source: Vector2 = stage.anchor
	var x := street(source).x
	if stage.broken >= 0.0:
		if not stage.released and age - float(stage.broken) >= .24:
			stage.released = true
			for i in range(4):
				var start := source + Vector2(-25 + i * 29, -48)
				passenger(CAR, i, start, scroll_speed * (.44 + .07 * i), .59 + .06 * (i % 2))
		return
	if live_age < .23 or not run.has_floor(x):
		return
	var edge := x - Ink.CAR_WIDTH * .50
	var grounded := run.grounded_strength()
	var force := grounded * run.member_force() * run.bird.vehicle_multiplier()
	var near := absf(lead().x - edge) <= 64.0
	if near and grounded > 0 and lead().y >= source.y - 24.0:
		if stage.push <= 0:
			game.sound.play("metal_push", -19)
		stage.push += dt
		for member in run.members:
			if not member.falling and absf(float(member.x) - edge) < 120 and absf(float(member.y) - source.y) < 18:
				member.push_left = .15
		if stage.push >= .21 and force >= CAR_NEED:
			flip_effort = force
			break_stage(stage, source - Vector2(0, 42), "car_crash")
	else:
		stage.push = maxf(0, float(stage.push) - dt * 2)

func flight_origin(stage: Dictionary) -> Vector2:
	var time := maxf(0.0, age - float(stage.lift))
	var takeoff := smoothstep(0.04, .62, time)
	var source: Vector2 = stage.anchor
	var x := source.x + scroll_speed * .23 * time
	return Vector2(x, road(x) - lerpf(32.0, 157.0, takeoff) + 7.0 * sin(time * 6.3) * takeoff)

func flight_pitch(stage: Dictionary) -> float:
	var time := age - float(stage.lift)
	return -.17 * Flight.bell(time, .02, .39, .75) + sin(time * 5.3) * .052

func update_plane(stage: Dictionary, live_age: float) -> void:
	if stage.broken >= 0.0:
		if not stage.released and age - float(stage.broken) >= .17:
			stage.released = true
			var origin: Vector2 = stage.impact
			for i in range(6):
				var x := -77.0 + i * 34.0
				passenger(PLANE, i, origin + Vector2(x, 11 - (i % 3) * 15),
					scroll_speed * (.56 + (i % 3) * .04), 1.12 + i * .11)
		return
	if live_age < .55:
		return
	var origin := flight_origin(stage)
	var wing := street(origin) + Ink.WING.rotated(flight_pitch(stage))
	var ahead := wing.x - lead().x
	if not plane_callout and ahead > 120.0 and ahead < 286.0:
		plane_callout = true
		game.sound.play("guard", -21)
	var target := Rect2(wing - Vector2(55, 19), Vector2(110, 41))
	for member in run.members:
		var lift := run.ground_y(member.x) - float(member.y)
		if member.falling or lift < 28:
			continue
		var silhouette := Rect2(Vector2(member.x - 21, member.y - 95), Vector2(48, 86))
		if target.intersects(silhouette):
			wing_clearance = lift
			break_stage(stage, origin, "glass_break")
			return

func break_stage(stage: Dictionary, impact: Vector2, effect: String) -> void:
	stage.broken = age
	stage.impact = impact
	splash(impact, .52, 81.0)
	game.sound.play(effect, -16)
	game.shake = maxf(game.shake, 3.2)

func passenger(source: int, variant: int, start: Vector2, speed: float, fall_time: float) -> void:
	civilians.append({
		"source": source, "variant": variant, "at": age, "fall": fall_time, "start": start,
		"foot": start, "x": start.x, "speed": speed, "caught": false, "gone": false,
	})

func update_people(dt: float) -> void:
	for person in civilians:
		if person.caught or person.gone:
			continue
		var t := age - float(person.at)
		var duration := float(person.fall)
		var x := float(person.x) + float(person.speed) * dt
		person.x = x
		var y := road(x)
		if duration > 0 and t < duration:
			var p := t / duration
			y = lerpf(Vector2(person.start).y, y, p) - (33.0 if int(person.source) == CAR else 12.0) * sin(PI * p)
			x += 9.0 * sin(t * 4.6 + float(person.variant))
		else:
			y -= absf(sin(t * 11 + float(person.variant) * 2)) * 4.5
		person.foot = Vector2(x, y)
		var local_foot := street(person.foot)
		if local_foot.x < run.view_left - 100:
			person.gone = true
		elif t >= maxf(.20, duration * .48) and run.members.size() < run.MAX_HORDE:
			try_capture(person, local_foot)

func try_capture(person: Dictionary, foot: Vector2) -> void:
	var body := foot - Vector2(0, 44)
	var source := int(person.source)
	var in_air := float(person.fall) > age - float(person.at)
	for member in run.members:
		if member.falling or body.distance_squared_to(Vector2(member.x, member.y - 49)) > 45.0 * 45.0:
			continue
		if in_air and source == PLANE and run.ground_y(member.x) - float(member.y) < 18:
			continue
		var human := {"kind": "civilian", "taken": false, "state": "normal", "group": -1, "x": foot.x, "y": foot.y,
			"rescued": source != PEOPLE, "from_vehicle": source != PEOPLE}
		var count := run.members.size()
		person.caught = true
		run.complete_capture(human, foot)
		if run.members.size() > count:
			captured[source] += 1
			joined_ids.append(int(run.members[-1].id))
			splash(Vector2(person.foot) - Vector2(0, 41), .36, 38)
			if joined_ids.size() == TOTAL:
				game.show_toast("+12 REFORÇOS NA HORDA", 1.5)
		return

func splash(at: Vector2, duration: float, size: float) -> void:
	splashes.append({"point": at, "born": age, "duration": duration, "size": size, "seed": splashes.size()})

func pose_bird(dt: float) -> void:
	var home := Vector2(minf(lead().x, float(run.ANCHOR)) - 39.0, lead().y - 208)
	var flight_ratio := 0.0
	var draw_stage: Dictionary = {}
	for stage in stages:
		if age > float(stage.begin) - .34 and age < float(stage.lift) + .52:
			draw_stage = stage
			var dive := smoothstep(float(stage.begin) - .34, float(stage.begin), age)
			flight_ratio = dive * (1.0 - smoothstep(float(stage.lift), float(stage.lift) + .52, age))
			break
	wing_time += dt * lerpf(1.0, 1.28, flight_ratio)
	rig.set_flight(wing_time)
	rig.rotation = (.10 + sin(age * 16.0) * .035) * flight_ratio
	rig.position = home
	if draw_stage.is_empty():
		return
	var progress := progress_of(draw_stage)
	var tip := street(Vector2(draw_stage.anchor) + Ink.trace_tip(draw_stage.layout, progress))
	var attached := (rig.roller_contact() * rig.scale.x).rotated(rig.rotation)
	rig.position = home.lerp(tip - attached, flight_ratio)
	var is_drawing := progress > 0.0 and progress < 1.0
	if is_drawing and (rig.position + attached).distance_to(tip) < 1.5:
		tip_seen[int(draw_stage.kind)] = true

func progress_of(stage: Dictionary) -> float:
	return clampf(inverse_lerp(float(stage.begin), float(stage.lift), age), 0.0, 1.0)

func paint_stencils() -> void:
	for stage in stages:
		var progress := progress_of(stage)
		if progress <= 0.0:
			continue
		var fade := 1.0 - smoothstep(float(stage.lift) + .12, float(stage.lift) + .76, age)
		if fade > 0.0:
			ink_floor.draw_set_transform(street(stage.anchor))
			Ink.paint_trace(ink_floor, stage.layout, progress, fade)
	ink_floor.draw_set_transform(Vector2.ZERO)

func paint_figures() -> void:
	for stage in stages:
		var elapsed := age - float(stage.lift)
		if elapsed < 0.0:
			continue
		match int(stage.kind):
			CAR: paint_car(stage, elapsed)
			PLANE: paint_plane(stage, elapsed)
	for person in civilians:
		if not person.caught and not person.gone:
			paint_person(person)
	figures.draw_set_transform(Vector2.ZERO)

func paint_car(stage: Dictionary, elapsed: float) -> void:
	var point := street(stage.anchor)
	if point.x < run.view_left - 150.0:
		return
	var rise := smoothstep(0, .33, elapsed)
	var rocking := float(stage.push) * .65 + sin(clock * 12.0) * .019 * rise
	var body := Vector2(1, lerpf(.33, 1.0, rise))
	var opacity := smoothstep(0, .10, elapsed)
	if stage.broken >= 0.0:
		var crush := clampf((age - float(stage.broken)) / .61, 0, 1)
		if crush >= 1.0:
			return
		point += Vector2(105.0 * crush, -117.0 * sin(crush * PI))
		rocking += crush * TAU * .74
		body *= Vector2(1.0 - .45 * crush, 1.0 - .76 * crush)
		opacity *= 1.0 - smoothstep(.47, 1.0, crush)
	else:
		point.y -= sin(elapsed * 15.0) * 1.7 * rise
	figures.draw_set_transform(point, rocking, body)
	Ink.paint_car(figures, clock * 5.0, opacity)

func paint_plane(stage: Dictionary, elapsed: float) -> void:
	var center := street(flight_origin(stage))
	if center.x < run.view_left - 160:
		return
	var pitch := flight_pitch(stage)
	var stretch := Vector2(1, lerpf(.31, 1.0, smoothstep(.02, .54, elapsed)))
	var opacity := smoothstep(0, .13, elapsed)
	if stage.broken >= 0.0:
		var t := clampf((age - float(stage.broken)) / .66, 0, 1)
		if t >= 1.0:
			return
		center = street(stage.impact) + Vector2(133 * t, -67 * sin(t * PI) + 113 * t * t)
		pitch += t * 4.51
		stretch *= Vector2(1.0 - .56 * t, 1.0 - .67 * t)
		opacity *= 1.0 - smoothstep(.51, 1.0, t)
	figures.draw_set_transform(center, pitch, stretch)
	Ink.paint_plane(figures, elapsed * 52.0, opacity)

func paint_person(person: Dictionary) -> void:
	var elapsed := age - float(person.at)
	var source := int(person.source)
	var rise := smoothstep(0.0, .31, elapsed) if source == PEOPLE else 1.0
	var float_ratio := clampf((float(person.fall) - elapsed) * 3.1, 0, 1)
	var sway := sin(elapsed * 6 + float(person.variant) * 1.4)
	var sway_scale := 1.0 - .43 * float_ratio
	figures.draw_set_transform(street(person.foot), sway * .086 * float_ratio, Vector2(.97, lerpf(.32, 1, rise)))
	if source == PLANE:
		var opened := smoothstep(.13, .31, elapsed) * float_ratio
		if opened > .08:
			Ink.paint_chute(figures, opened, sway * 9, opened)
	Ink.paint_person(figures, elapsed * 15.0 * sway_scale + float(person.variant) * 2.7,
		int(person.variant), float_ratio, smoothstep(0.0, .15, elapsed))

func paint_accents() -> void:
	if age < 0.0:
		var seal := rig.position + Vector2(-10, -67)
		accent.draw_circle(seal, 14, Color(Ink.EDGE, .94), true, -1.0, true)
		accent.draw_arc(seal, 14, 0.0, TAU, 28, Ink.INK, 2.1, true)
		Ink.line(accent, PackedVector2Array([seal + Vector2(-5,5),seal + Vector2(5,-5)]), 2.3, .93)
		return
	for stage in stages:
		var progress := progress_of(stage)
		if progress <= 0 or progress >= 1:
			continue
		var tip := street(Vector2(stage.anchor) + Ink.trace_tip(stage.layout, progress))
		accent.draw_circle(tip, 14, Color(Ink.INK, .19), true, -1.0, true)
		accent.draw_circle(tip, 4.4, Color(Ink.SHINE, .91), true, -1.0, true)
		Ink.splash(accent, tip, .2 + fposmod(age * 5, .55), int(stage.kind), 19)
	for burst in splashes:
		Ink.splash(accent, street(burst.point), (age - float(burst.born)) / float(burst.duration), int(burst.seed), float(burst.size))
	if not plane_callout or stages[PLANE].broken >= 0.0:
		return
	var plane := stages[PLANE]
	var center := street(flight_origin(plane))
	var wing := center + Ink.WING.rotated(flight_pitch(plane))
	var distance := wing.x - lead().x
	var alpha := smoothstep(-38, 58, distance) * (.62 + .37 * sin(age * 14.0) ** 2)
	if alpha > .02:
		var up := wing + Vector2(0, -92 - sin(age * 10.0) * 5)
		Ink.line(accent, PackedVector2Array([up + Vector2(-11,-4),up,up + Vector2(11,-4)]), 3.8, alpha)
		Ink.line(accent, PackedVector2Array([up + Vector2(-8,4),up + Vector2(0,8),up + Vector2(8,4)]), 2.5, alpha * .74)
