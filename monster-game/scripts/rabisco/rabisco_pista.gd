extends Node2D
## Preview controller for a touch-drawn route. All route points are in world space.

const Flight = preload("rabisco_voo.gd")
const SURFACE = preload("asfalto.gdshader")
const INK := Color("#46f2dc")
const PALE := Color("#ddfff1")
const DRAW_SECONDS := 3.0
const SLOW_RATE := .14
const WINDUP := .22
const PAINT_END := 1.73
const RUN_START := .40
const RUN_SPEED := 372.0
const WIDTH := 27.0
const SAMPLE_STEP := 6.5
enum Phase { READY, DRAW, RIDE, DONE }

var phase := Phase.READY
var clock := 0.0
var wing_clock := 0.0
var age := 0.0
var progress := 0.0
var painted := 0.0
var finger := -1
var game
var run
var rig: Flight
var brush: Node2D
var surface: Node2D
var actors: Node2D
var draft := PackedVector2Array()
var route := Curve2D.new()
var length := 0.0
var riders: Array[Dictionary] = []
var max_lag := 0.0
var hidden_keys: Dictionary = {}
var has_inverted := false
var furthest_erase := 0.0

func setup(host, art_path: String) -> bool:
	game = host
	run = host.runner
	surface = Node2D.new()
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	surface.material = material
	surface.z_index = 2
	surface.draw.connect(paint_surface)
	add_child(surface)
	actors = Node2D.new()
	actors.z_index = 4
	add_child(actors)
	brush = Node2D.new()
	brush.z_index = 6
	brush.draw.connect(paint_fx)
	add_child(brush)
	rig = Flight.new()
	if not rig.load_art(art_path):
		rig.free()
		return false
	rig.scale = Vector2.ONE * .312
	rig.z_index = 5
	add_child(rig)
	pose_bird()
	return true

func speed_factor() -> float:
	return SLOW_RATE if phase == Phase.DRAW else 1.0

func relative(point: Vector2) -> Vector2:
	return point - Vector2(float(run.world_px), 0.0)

func world(point: Vector2) -> Vector2:
	return point + Vector2(float(run.world_px), 0.0)

func lead_foot() -> Vector2:
	var lead: int = run.leader_index()
	if lead < 0:
		return Vector2(run.ANCHOR, run.FLOOR)
	return Vector2(run.members[lead].x, run.members[lead].y)

func input(event: InputEvent) -> bool:
	if phase >= Phase.RIDE or game.screen != "run" or run.dead:
		return false
	if event is InputEventScreenTouch:
		var point: Vector2 = game.world_canvas.to_local(event.position)
		if phase == Phase.READY and event.pressed and point.distance_to(rig.position) <= 79.0:
			begin_draw()
			return true
		if phase != Phase.DRAW:
			return false
		if event.pressed and finger < 0 and point.distance_to(lead_foot()) < 140.0:
			finger = event.index
			push_point(point)
		elif not event.pressed and event.index == finger:
			push_point(point)
			commit()
		return true
	if event is InputEventScreenDrag and phase == Phase.DRAW and event.index == finger:
		push_point(game.world_canvas.to_local(event.position))
		return true
	return false

func begin_draw() -> void:
	phase = Phase.DRAW
	age = 0.0
	draft = PackedVector2Array([world(lead_foot())])
	game.show_toast("DESENHE A PISTA", 1.35)
	game.sound.play("space_energy", -22)

func clear_mask() -> void:
	for rider in riders:
		var member: Dictionary = rider.member
		if not hidden_keys.get(member.id, false):
			member.erase("agourinho_hidden")

func push_point(local: Vector2) -> void:
	if draft.size() >= 160:
		return
	local.x = clampf(local.x, float(game.scenery.view_left) + 17.0, float(game.scenery.view_right) - 21.0)
	local.y = clampf(local.y, float(game.scenery.view_top) + 74.0, float(game.scenery.view_bottom) - 30.0)
	var point := world(local)
	if draft[-1].distance_to(point) > 6.5:
		draft.append(point)

func commit() -> void:
	finger = -1
	if draft.size() < 7 or draft[0].distance_to(draft[-1]) < 125.0:
		phase = Phase.READY
		game.toast_left = 0
		return
	# The opening of the stroke is pinned to the feet when the gesture ends.
	var start := world(lead_foot())
	var points := PackedVector2Array([start])
	var index := 1
	while index < draft.size() - 1 and draft[index].x < start.x + 14.0:
		index += 1
	for i in range(index, draft.size()):
		points.append(draft[i])
	var last := points.size() - 1
	route.clear_points()
	route.bake_interval = 4.0
	for i in points.size():
		var previous := points[maxi(0, i - 1)]
		var following := points[mini(last, i + 1)]
		var tangent := (following - previous).normalized()
		if i == 0:
			tangent = Vector2.RIGHT
		elif i == last:
			tangent = Vector2.RIGHT
		var inset := tangent * minf(21.0, points[i].distance_to(previous) * .36)
		var outset := tangent * minf(21.0, points[i].distance_to(following) * .36)
		route.add_point(points[i], -inset, outset)
	length = route.get_baked_length()
	if length <= 125.0:
		phase = Phase.READY
		game.toast_left = 0
		return
	make_riders(start.x)
	phase = Phase.RIDE
	age = 0.0
	painted = 0.0
	progress = 0.0
	game.toast_left = 0.0
	game.sound.play("space_dash", -13)
	game.shake = 1.4

func make_riders(lead_x: float) -> void:
	var order: Array = run.members.duplicate()
	order.sort_custom(func(a, b): return float(a.x) > float(b.x))
	for member in order:
		if member.falling:
			continue
		var canvas := Node2D.new()
		actors.add_child(canvas)
		canvas.draw.connect(paint_member.bind(canvas, member))
		var lag := maxf(0.0, lead_x - world(Vector2(member.x, 0)).x)
		max_lag = maxf(max_lag, lag)
		riders.append({"member": member, "canvas": canvas, "lag": lag})
		hidden_keys[member.id] = member.get("agourinho_hidden", false)
		member.agourinho_hidden = true

func tick(dt: float) -> bool:
	clock += dt
	age += dt
	var wing_rate := .75 if phase == Phase.DRAW else 1.0
	if phase == Phase.RIDE:
		wing_rate += .28 * (1.0 - smoothstep(PAINT_END, PAINT_END + .68, age))
	wing_clock += wing_rate * dt
	if phase == Phase.DRAW and age >= DRAW_SECONDS:
		commit()
	var owns_step := phase == Phase.RIDE
	if owns_step:
		ride(dt)
	pose_bird()
	surface.queue_redraw()
	brush.queue_redraw()
	return owns_step

func at(distance: float) -> Vector2:
	if distance <= 0.0:
		return route.get_point_position(0) + Vector2(distance, 0)
	if distance >= length:
		return route.get_point_position(route.point_count - 1) + Vector2(distance - length, 0)
	return route.sample_baked(distance, true)

func direction(distance: float) -> Vector2:
	return (at(distance + 4.5) - at(distance - 4.5)).normalized()

func ride(dt: float) -> void:
	run.elapsed += dt
	var paint_age := clampf((age - WINDUP) / (PAINT_END - WINDUP), 0.0, 1.0)
	painted = length * (paint_age + .11 * sin(PI * paint_age))
	var seconds := maxf(0.0, age - RUN_START)
	progress = minf(RUN_SPEED * seconds, painted + RUN_SPEED * maxf(0.0, age - PAINT_END))
	var lead := at(progress)
	var scroll := clampf(lead.x - float(run.world_px) - float(run.ANCHOR) - 31.0, 0.0, dt * 478.0)
	run.world_px += scroll
	for entity in run.entities:
		entity.x += float(entity.vx) * dt - scroll
	for rider in riders:
		var distance := progress - float(rider.lag)
		var foot := relative(at(distance))
		var tangent := direction(distance)
		var canvas: Node2D = rider.canvas
		var member: Dictionary = rider.member
		member.x = foot.x
		member.y = foot.y
		member.vy = 0.0
		member.run_phase += dt * 1.74
		canvas.position = foot
		canvas.rotation = tangent.angle()
		has_inverted = has_inverted or absf(canvas.rotation) > 2.75
		canvas.queue_redraw()
	collect_coins()
	furthest_erase = maxf(furthest_erase, maxf(0, progress - max_lag - 63.0))
	if progress - max_lag >= length + 65.0:
		finish()

func collect_coins() -> void:
	for entity in run.entities:
		if entity.taken or entity.kind != "coin":
			continue
		for rider in riders:
			var canvas: Node2D = rider.canvas
			var body := canvas.position + Vector2(0, -52).rotated(canvas.rotation)
			if body.distance_squared_to(Vector2(entity.x, entity.y)) > 43.0 * 43.0:
				continue
			entity.taken = true
			var amount: int = run.bird.coin_multiplier()
			run.gain_pickup_coins(amount)
			run.collect_coin_row(entity)
			run.events.append({"type": "coin", "amount": amount, "x": entity.x, "y": entity.y, "physical_pickup": true})
			break

func finish() -> void:
	phase = Phase.DONE
	for rider in riders:
		var member: Dictionary = rider.member
		if not hidden_keys[member.id]:
			member.erase("agourinho_hidden")
		member.roof_id = -1
		member.surface_y = run.ground_y(member.x)
		rider.canvas.queue_free()
	riders.clear()
	hidden_keys.clear()
	run.rebuild_surfaces()

func pose_bird() -> void:
	var leader := lead_foot() if riders.is_empty() else Vector2(riders[0].member.x, riders[0].member.y)
	var home := Vector2(maxf(float(run.view_left) + 116.0, leader.x - 43.0), maxf(226.0, leader.y - 208.0))
	if phase == Phase.RIDE and not riders.is_empty():
		var clearance := 1.0 - smoothstep(263.0, 403.0, leader.y)
		home.x += 177.0 * clearance
		home.x = minf(home.x, float(run.view_right) - 100.0)
		home.y = lerpf(home.y, 240.0, clearance)
	if phase == Phase.DRAW:
		var windup := smoothstep(0.0, .43, age)
		rig.set_flight(wing_clock)
		rig.position = home + Vector2(26, 8) * windup
		rig.rotation = -.14 * windup
		return
	rig.set_flight(wing_clock)
	var blend := 0.0
	var angle := 0.0
	var target := home
	if phase == Phase.RIDE:
		var approach := smoothstep(0.0, WINDUP, age)
		blend = approach * (1.0 - smoothstep(PAINT_END, PAINT_END + .68, age))
		angle = direction(painted).angle()
		var contact := rig.roller_contact() * rig.scale.x
		target = relative(at(painted)) - contact.rotated(lerp_angle(0.0, angle, blend))
	rig.position = home.lerp(target, blend)
	rig.rotation = lerp_angle(0.0, angle, blend)

func paint_member(canvas: Node2D, member: Dictionary) -> void:
	var kind := int(member.kind)
	canvas.draw_set_transform(Vector2(0, 4), 0.0, Vector2(20, 3))
	canvas.draw_circle(Vector2.ZERO, 1.0, Color(.03, .04, .09, .31))
	canvas.draw_set_transform(Vector2.ZERO)
	game.actor.paint(canvas, kind, Vector2.ZERO, 110.0, member.run_phase, "run", run.elapsed,
		0.0, Color.WHITE, false, 1.0, true, -1.0, 0.0, run.cosmetics_for(member, kind))

func paint_surface() -> void:
	if phase != Phase.RIDE or painted <= 1.0:
		return
	var erase := maxf(0.0, progress - max_lag - 62.0)
	var first := minf(painted, erase)
	if painted - first < 1.0:
		return
	var count := maxi(1, ceili((painted - first) / SAMPLE_STEP))
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in range(count + 1):
		var s := lerpf(first, painted, i / float(count))
		var p := relative(at(s))
		var tangent := direction(s)
		var side := Vector2(-tangent.y, tangent.x)
		var alpha := smoothstep(first, first + 49.0, s) if erase > 0.1 else 1.0
		var width := WIDTH * (.44 + .56 * smoothstep(0.0, 29.0, painted - s)) if age < PAINT_END else WIDTH
		points.append_array(PackedVector2Array([p, p + side * width]))
		uvs.append_array(PackedVector2Array([Vector2(s / 68.0, 0), Vector2(s / 68.0, 1)]))
		colors.append_array(PackedColorArray([Color(1, 1, 1, alpha), Color(1, 1, 1, alpha)]))
		if i < count:
			var j := i * 2
			indices.append_array(PackedInt32Array([j, j+1, j+2, j+2, j+1, j+3]))
	RenderingServer.canvas_item_add_triangle_array(surface.get_canvas_item(), indices, points, colors,
		uvs, PackedInt32Array(), PackedFloat32Array(), RID())

func paint_fx() -> void:
	if phase == Phase.READY or phase == Phase.DRAW:
		var badge := rig.position + Vector2(9, -66)
		var alpha := .85 if phase == Phase.READY else .72
		var remaining := 1.0 if phase == Phase.READY else 1.0 - minf(1, age / DRAW_SECONDS)
		brush.draw_circle(badge, 14.0, Color("#153034", alpha), true, -1.0, true)
		brush.draw_arc(badge, 15.1, -PI / 2.0, -PI / 2.0 + TAU * remaining, 28, Color(INK, .89), 2.1, true)
		brush.draw_line(badge + Vector2(-6, 4), badge + Vector2(5, -5), PALE, 3.3, true)
	if phase == Phase.DRAW and not draft.is_empty():
		var line := PackedVector2Array()
		for point in draft:
			line.append(relative(point))
		if line.size() > 1:
			brush.draw_polyline(line, Color(INK, .22), 15.0, true)
			brush.draw_polyline(line, Color(INK, .84), 4.3, true)
			for i in range(1, line.size(), 3):
				brush.draw_circle(line[i], 1.8, PALE, true, -1.0, true)
		var cursor := line[-1]
		brush.draw_circle(cursor, 13.0, Color(INK, .28), true, -1.0, true)
		brush.draw_circle(cursor, 4.7, PALE, true, -1.0, true)
		brush.draw_arc(cursor, 15.8 + 1.8 * sin(clock * 12), 0.0, TAU, 24, Color(INK, .84), 1.5, true)
	if phase != Phase.RIDE:
		return
	if age > WINDUP and age < PAINT_END + .32 and painted > 1.0:
		var end := relative(at(painted))
		var fade := 1.0 - smoothstep(PAINT_END, PAINT_END + .32, age)
		brush.draw_circle(end, 20.0, Color(INK, .20 * fade), true, -1.0, true)
		for i in range(17):
			var t := fposmod((age - WINDUP) * 4.1 + i * .147, 1.0)
			var s := maxf(0.0, painted - 115.0 * t)
			var point := relative(at(s))
			var normal := direction(s).rotated(PI / 2.0)
			var offset := sin(i * 14.2) * (9.0 + 37.0 * t)
			var color := Color(INK if i % 5 != 0 else Color("#ffe18d"), fade * sin(PI * t))
			brush.draw_circle(point + normal * offset, 1.4 + 3.8 * (1.0 - t), color, true, -1.0, true)
	var erase := progress - max_lag - 44.0
	if erase > 6.0 and erase < length + 45.0:
		for i in range(10):
			var t := fposmod(age * 2.8 + i * .161, 1.0)
			var s := clampf(erase - (10.0 + t * 42.0), 0.0, length)
			var p := relative(at(s)) + direction(s).rotated(PI / 2.0) * (8.0 + 47.0 * t)
			var alpha := (.58 if i % 2 == 0 else .33) * sin(PI * t)
			brush.draw_circle(p, 1.3 + 3.0 * (1.0 - t), Color(INK, alpha), true, -1.0, true)
