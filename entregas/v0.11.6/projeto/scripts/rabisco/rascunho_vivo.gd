extends Node2D
## Directs the roller, pavement sketches, and handoff to actual horde members.

const Flight = preload("rabisco_voo.gd")
const InkShader = preload("tinta_viva.gdshader")
const INK := Color("#42edda")
const LIGHT := Color("#cafff1")
const DARK := Color("#163e4e")
const FIRST := .60
const BETWEEN_PAIRS := .58
const BETWEEN_PARTNERS := .245
const TRACE_TIME := .194
const REGULAR_JOIN := .90
const LAST_JOIN := 1.16
const PAINT_FINISH := FIRST + 3 * BETWEEN_PAIRS + BETWEEN_PARTNERS + TRACE_TIME
const LIFT := 112.0
const STAMP := [
	Vector2(-35, 0), Vector2(-32, -12), Vector2(-17, -33),
	Vector2(-25, -41), Vector2(-28, -58), Vector2(-38, -67),
	Vector2(-41, -81), Vector2(-33, -93), Vector2(-42, -99),
	Vector2(-25, -97), Vector2(-16, -106), Vector2(-7, -99),
	Vector2(7, -109), Vector2(29, -102), Vector2(43, -91),
	Vector2(45, -80), Vector2(37, -68), Vector2(26, -64),
	Vector2(40, -54), Vector2(39, -45), Vector2(19, -49),
	Vector2(16, -36), Vector2(24, -22), Vector2(33, -12),
	Vector2(42, -7), Vector2(41, 0), Vector2(27, 2),
	Vector2(12, -7), Vector2(6, -17), Vector2(-4, -16),
	Vector2(-13, -1), Vector2(-35, 0),
]

var game
var run
var rig: Flight
var pavement: Node2D
var accents: Node2D
var bodies: Node2D
var clock := 0.0
var wing_clock := 0.0
var age := -1.0
var joined_ids: Array[int] = []
var marks: Array[Dictionary] = []
var input_used := false
var pull_visible := false
var roller_connected := false

func setup(host, atlas: String) -> bool:
	game = host
	run = host.runner
	pavement = Node2D.new()
	pavement.z_index = 1
	pavement.draw.connect(paint_pavement)
	add_child(pavement)
	bodies = Node2D.new()
	bodies.z_index = 4
	add_child(bodies)
	accents = Node2D.new()
	accents.z_index = 6
	accents.draw.connect(paint_accents)
	add_child(accents)
	rig = Flight.new()
	if not rig.load_art(atlas):
		rig.free()
		return false
	rig.scale = Vector2.ONE * .309
	rig.z_index = 5
	add_child(rig)
	pose_bird()
	return true

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and tap(event):
		get_viewport().set_input_as_handled()

func tap(event: InputEventScreenTouch) -> bool:
	if not event.pressed or game.screen != "run" or run.dead or input_used or run.leader_index() < 0:
		return false
	var point: Vector2 = game.world_canvas.to_local(event.position)
	if point.distance_to(rig.position) > 79.0:
		return false
	return cast()

func cast() -> bool:
	if input_used or run.dead or run.leader_index() < 0:
		return false
	input_used = true
	age = 0.0
	var first := to_world(leader()).x + 436.0
	for i in range(8):
		var pair := floori(i / 2.0)
		var side := i % 2
		var x := first + 177.0 * pair + 80.0 * side
		var local_x := x - float(run.world_px)
		var ground := Vector2(x, run.ground_y(local_x))
		var made := FIRST + BETWEEN_PAIRS * pair + BETWEEN_PARTNERS * side
		var avatar := Node2D.new()
		var material := ShaderMaterial.new()
		material.shader = InkShader
		avatar.material = material
		avatar.visible = false
		bodies.add_child(avatar)
		var mark := {
			"n": i, "foot": ground, "at": made, "actor": avatar, "kind": int(run.members[run.leader_index()].kind),
			"arrived": false, "rung": false, "scale": Vector2.ONE, "pose": "idle", "stride": i * .167,
			"body_foot": Vector2.ZERO, "rotation": 0.0, "ink": 1.0, "skip": false,
		}
		marks.append(mark)
		avatar.draw.connect(paint_actor.bind(mark))
	game.show_toast("RABISCO • RASCUNHO VIVO", .94)
	game.sound.play("space_energy", -17)
	return true

func leader() -> Vector2:
	var lead: int = run.leader_index()
	if lead < 0:
		return Vector2(run.ANCHOR, run.FLOOR)
	return Vector2(run.members[lead].x, run.members[lead].y)

func to_world(local: Vector2) -> Vector2:
	return local + Vector2(float(run.world_px), 0)

func to_street(point: Vector2) -> Vector2:
	return point - Vector2(float(run.world_px), 0)

func tick(dt: float) -> void:
	clock += dt
	if age >= 0.0:
		age += dt
	wing_clock += dt * (1.26 if age > .25 and age < PAINT_FINISH else 1.0)
	if age >= 0:
		for mark in marks:
			update_stamp(mark)
		if joined_ids.size() == 8 and not bool(marks[-1].get("confirmed", false)):
			marks[-1].confirmed = true
			game.show_toast("+8 MONSTROS NA HORDA", 1.32)
			game.sound.play("recruit", -14)
	pose_bird()
	pavement.queue_redraw()
	accents.queue_redraw()

func sketch_pixel(pixel: Vector2, n: int) -> Vector2:
	var spread := .80 + float(n % 3) * .035
	return Vector2(pixel.x * spread + pixel.y * .21, pixel.y * .279)

func outline_at(mark: Dictionary, portion: float) -> Vector2:
	var cursor := clampf(portion, 0.0, 1.0) * (STAMP.size() - 1)
	var i := clampi(floori(cursor), 0, STAMP.size() - 2)
	var pixel: Vector2 = Vector2(STAMP[i]).lerp(Vector2(STAMP[i + 1]), cursor - i)
	return Vector2(mark.foot) + sketch_pixel(pixel, int(mark.n))

func roller_at(time: float) -> Vector2:
	for i in marks.size():
		var mark := marks[i]
		var start := float(mark.at)
		var end := start + TRACE_TIME
		if time <= end:
			return outline_at(mark, (time - start) / TRACE_TIME)
		if i + 1 < marks.size() and time < float(marks[i + 1].at):
			var transfer := smoothstep(end, float(marks[i + 1].at), time)
			var point := outline_at(mark, 1.0).lerp(outline_at(marks[i + 1], 0.0), transfer)
			return point - Vector2(0, 11.0 * sin(transfer * PI))
	return outline_at(marks[-1], 1.0)

func pose_bird() -> void:
	var foot := leader()
	var home := Vector2(clampf(minf(foot.x, float(run.ANCHOR)) - 36.0, float(run.view_left) + 106.0, float(run.view_right) - 99.0),
		maxf(float(run.view_top) + 132.0, foot.y - 203.0))
	rig.set_flight(wing_clock)
	if age < 0.0:
		rig.position = home
		rig.rotation = 0.0
		return
	var dive := smoothstep(.19, FIRST, age)
	var float_up := smoothstep(PAINT_FINISH + .02, PAINT_FINISH + .71, age)
	var blend := dive * (1.0 - float_up)
	var at := to_street(roller_at(age))
	var brake := sin(age * 12.0) * .042
	rig.rotation = blend * (.12 + brake)
	var touch := (rig.roller_contact() * rig.scale.x).rotated(rig.rotation)
	rig.position = (home + Vector2(9.0 * sin(PI * dive), -13.0 * sin(PI * dive))).lerp(at - touch, blend)
	if age >= FIRST and age <= PAINT_FINISH and blend > .99:
		roller_connected = roller_connected or at.distance_to(rig.position + touch) < 1.5

func update_stamp(mark: Dictionary) -> void:
	var t := age - float(mark.at)
	var avatar: Node2D = mark.actor
	if t < .04 or mark.arrived or mark.skip:
		return
	var n := int(mark.n)
	if not mark.rung and t >= TRACE_TIME:
		mark.rung = true
		if n % 2 == 0:
			game.sound.play("guard", -26)
	var last_age := age - float(marks[-1].at)
	var join_age := t if n < 6 else last_age
	var deadline := REGULAR_JOIN if n < 6 else LAST_JOIN
	var lift := smoothstep(.177, .57, t)
	var settle := 1.0 - smoothstep(.51, .77, t)
	var vault := lift * settle
	var pull := smoothstep(.34, .59, last_age) * (1.0 - smoothstep(.72, .94, last_age))
	var hop := Flight.bell(t, .44, .61, .78) * 22.0
	var travel := 31.0 * smoothstep(.60, REGULAR_JOIN, t)
	var scale_y := lerpf(.168, 1.0, lift) + vault * .12
	var rotation := -vault * .14
	if n == 6:
		rotation += pull * .24
		travel = 24.0 * smoothstep(.41, .79, t) + 21.0 * pull
		hop += Flight.bell(last_age, .64, .79, .99) * 12.0
	elif n == 7:
		var snag := 1.0 - smoothstep(.67, .80, last_age)
		scale_y = lerpf(scale_y, minf(scale_y, .81), snag)
		travel = 12.0 * pull + 35.0 * smoothstep(.64, .97, last_age)
		rotation = -.156 * pull + .18 * Flight.bell(last_age, .67, .78, 1.02)
		hop = 24.0 * Flight.bell(last_age, .65, .80, 1.05)
		pull_visible = pull_visible or Flight.bell(last_age, .36, .60, .79) > .69
	var landing := Vector2(mark.foot) + Vector2(travel, -hop)
	var opacity := smoothstep(.065, .235, t)
	mark.body_foot = to_street(landing)
	mark.ink = 1.0 - smoothstep(.32, .75 if n != 7 else .88, t)
	mark.scale = Vector2(1.05 - .108 * vault, scale_y)
	mark.rotation = rotation
	mark.pose = "idle" if lift < .72 else ("rise" if hop > 7.0 else "run")
	mark.stride = n * .173 + maxf(0.0, t - .45) * 1.95
	if n == 6 and last_age > .34 and last_age < .67:
		mark.pose = "capture"
		mark.stride = clampf((last_age - .34) / .33, 0.0, 1.0)
	avatar.visible = opacity > .006
	avatar.position = mark.body_foot
	avatar.rotation = rotation
	avatar.scale = mark.scale
	avatar.modulate = Color(1, 1, 1, opacity)
	avatar.material.set_shader_parameter("tinta", mark.ink)
	avatar.material.set_shader_parameter("brilho", Flight.bell(t, .11, .25, .40))
	avatar.queue_redraw()
	if join_age >= deadline:
		join_horde(mark)

func join_horde(mark: Dictionary) -> void:
	var avatar: Node2D = mark.actor
	var before: int = run.members.size()
	var foot := Vector2(mark.body_foot)
	foot.y = run.ground_y(foot.x)
	if run.has_floor(foot.x) and before < run.MAX_HORDE:
		run.add_member(int(mark.kind), false, foot)
	if run.members.size() == before + 1:
		var member: Dictionary = run.members[-1]
		member.run_phase = mark.stride
		member.reform_hold_until = float(run.elapsed) + .07
		joined_ids.append(int(member.id))
		mark.arrived = true
		if int(mark.n) % 2 == 1:
			game.sound.play("land", -19)
	else:
		mark.skip = true
	avatar.hide()

func paint_actor(mark: Dictionary) -> void:
	var avatar: Node2D = mark.actor
	game.actor.paint(avatar, int(mark.kind), Vector2.ZERO, LIFT, mark.stride, mark.pose,
		clock, 0.0, Color.WHITE, false, .82, true)

func paint_pavement() -> void:
	for mark in marks:
		var t := age - float(mark.at)
		if t < 0.0 or t >= 1.43:
			continue
		var fade := 1.0 - smoothstep(.72, 1.43, t)
		var progress := clampf(t / TRACE_TIME, 0.0, 1.0)
		var points := PackedVector2Array()
		var count := maxi(2, ceili(progress * 45.0))
		for i in range(count + 1):
			points.append(to_street(outline_at(mark, progress * i / float(count))))
		if progress >= .999:
			var fill := PackedVector2Array()
			var anchor := to_street(Vector2(mark.foot))
			for i in range(STAMP.size() - 1):
				fill.append(anchor + sketch_pixel(STAMP[i], int(mark.n)))
			pavement.draw_colored_polygon(fill, Color(DARK, fade * .30))
		pavement.draw_polyline(points, Color(INK, fade * .19), 8.4, true)
		pavement.draw_polyline(points, Color(INK, fade * .86), 3.2, true)
		pavement.draw_polyline(points, Color(LIGHT, fade * .40), 1.3, true)
		var p := to_street(Vector2(mark.foot))
		for i in range(5):
			var spread := Vector2(sin(i * 9.8 + int(mark.n)) * (23 + t * 22.0), -3 + sin(i * 3.0) * 6.0)
			pavement.draw_circle(p + spread, 1.2 + i % 3, Color(INK, fade * .61), true, -1.0, true)

func paint_accents() -> void:
	if age < 0.0:
		var seal := rig.position - Vector2(12, 65)
		accents.draw_circle(seal, 15.0, Color("#14353d"), true, -1.0, true)
		accents.draw_arc(seal, 15.0, 0.0, TAU, 28, INK, 2.2, true)
		accents.draw_line(seal + Vector2(-5, 5), seal + Vector2(4, -4), LIGHT, 3.0, true)
		accents.draw_line(seal + Vector2(2, -7), seal + Vector2(7, -2), LIGHT, 3.0, true)
		return
	if age < .74:
		var amount := Flight.bell(age, .02, .23, .74)
		var tank := rig.position + Vector2(-16, -31)
		for i in range(9):
			var unit := Vector2.from_angle(TAU * i / 9.0 + age * 5.0)
			spark(tank + unit * (16.0 + age * 43.0), 4.7 - 3.0 * age, unit.angle(), amount * .80)
	for mark in marks:
		var t := age - float(mark.at)
		if t >= 0 and t < .74:
			var point := to_street(Vector2(mark.foot))
			var flash := Flight.bell(t, .04, .24, .71)
			for i in range(9):
				var side := 2.0 * float(i % 2) - 1.0
				var at := point + Vector2(side * (6.0 + i * 7.0) * t * 2.4, -sin(t * PI / .74) * (9.0 + i * 5.3))
				accents.draw_circle(at, 1.8 + i % 3, Color(LIGHT if i % 4 == 0 else INK, flash), true, -1.0, true)
		if t >= 0.0 and t < TRACE_TIME:
			var point := to_street(outline_at(mark, t / TRACE_TIME))
			accents.draw_circle(point, 16.5, Color(INK, .20), true, -1.0, true)
			accents.draw_circle(point, 5.1, Color(LIGHT, .86), true, -1.0, true)
			spark(point, 12.6, t * 16.0, .84)
	paint_pull()

func paint_pull() -> void:
	if marks.size() != 8:
		return
	var age_last := age - float(marks[7].at)
	var pull := Flight.bell(age_last, .36, .60, .79)
	if pull <= .002:
		return
	var last: Dictionary = marks[7]
	var helper: Dictionary = marks[6]
	var foot := to_street(Vector2(last.foot))
	var caught := Vector2(last.body_foot) + Vector2(-4, -4)
	var thread := PackedVector2Array([foot, foot.lerp(caught, .41) + Vector2(0, -7 * pull), caught])
	accents.draw_polyline(thread, Color(DARK, pull), 8.8, true)
	accents.draw_polyline(thread, Color(INK, pull), 3.7, true)
	var from := Vector2(helper.body_foot) + Vector2(23, -45).rotated(float(helper.rotation))
	var toward := Vector2(last.body_foot) + Vector2(-18, -42).rotated(float(last.rotation))
	var hand := from.lerp(toward, .55) - Vector2(0.0, 9.0 * pull)
	var arm := PackedVector2Array([from, hand, toward])
	accents.draw_polyline(arm, Color("#201829", pull), 10.3, true)
	accents.draw_polyline(arm, Color("#b4cb56", pull), 6.0, true)
	accents.draw_circle(hand, 6.4, Color("#d4dd85", pull), true, -1.0, true)

func spark(at: Vector2, size: float, angle: float, alpha: float) -> void:
	var ray := Vector2.from_angle(angle) * size
	var small := ray.orthogonal() * .35
	accents.draw_colored_polygon(PackedVector2Array([at-ray, at-small, at+ray, at+small]), Color(LIGHT, alpha))
