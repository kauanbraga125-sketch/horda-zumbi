extends RefCounted

const DELAY := 0.53
const INTERVAL := 0.24
const ROAD := 0.51
const JOIN := 1.02
const DURATION := 2.34
const GOLD := Color("ffd687")

var run: HordeRun
var scenery: HordeScene
var used: Array[int] = []
var exit: Dictionary = {}
var civilians: Array[Dictionary] = []
var age := 0.0

func bind(course: HordeRun, world: HordeScene) -> void:
	run = course
	scenery = world
	scenery.paint_bill_exit = paint_place

func close() -> void:
	scenery.paint_bill_exit = Callable()
	scenery = null
	run = null

func active() -> bool:
	return not exit.is_empty()

func choose_exit(lead: float) -> Dictionary:
	var choice: Dictionary = {}
	var best := INF
	for option in scenery.bill_exits(run):
		var plot := scenery.bill_exit_geometry(run, option)
		var box: Rect2 = plot.box
		var x := box.get_center().x
		var drift := maxf(run.speed, 0.0) * float(plot.rate) * (DELAY + 2 * INTERVAL + ROAD)
		var landing_x := x - 36.0 - drift
		if x < lead + 145.0 or x > scenery.view_right - 68.0 or landing_x < lead + 35.0:
			continue
		var level := run.ground_y(landing_x) - box.end.y
		var minimum_level := -8.0 if run.area() == MonsterCatalog.VALE_ANOMALIAS else 6.0
		if level < minimum_level or level > 131.0 or not run.safe_world_position(run.world_px + x):
			continue
		if not safe_route(lead, x, float(plot.rate)): continue
		var score := absf(landing_x - lead - 170.0)
		if score < best:
			choice = option
			best = score
	return choice

func safe_route(lead: float, x: float, drift: float) -> bool:
	var speed := maxf(run.speed, 0.0)
	var road := x - 36.0 + speed * (1.0 - drift) * (DELAY + ROAD)
	var join := lead + 25.0 + speed * (DELAY + JOIN)
	var left := minf(road, join) - 32.0
	var right := maxf(road + 2.0 * INTERVAL * speed * (1.0 - drift), join + 2.0 * INTERVAL * speed) + 32.0
	if not run.terrain.safe_span(run.world_px + left, run.world_px + right): return false
	for gap in run.physics_gaps:
		if not gap.taken and gap.x < right and gap.x + gap.width > left: return false
	return true

func offer(lead: float) -> bool:
	if active() or run.area() in used: return false
	for tunnel in run.tunnels:
		var distance := float(tunnel.entry) - float(run.world_px)
		if distance < 0.0: continue
		if distance < maxf(run.speed, 365.0) * (DURATION + 1.1): return false
		break
	exit = choose_exit(lead)
	if not active(): return false
	age = 0.0
	for index in range(3):
		civilians.append({"variant": index, "road_world": INF, "foot": Vector2.ZERO, "height": 0.0,
			"alpha": 0.0, "joined": false})
	return true

func step(dt: float) -> void:
	if not active(): return
	age += dt
	var head := run.leader_index()
	if head < 0 or run.dead or age >= DURATION or run.area() != int(exit.area) or run.inside_tunnel() \
			or run.sky.active or run.space.active or run.sewer.active:
		exit.clear()
		civilians.clear()
		return
	var plot := scenery.bill_exit_geometry(run, exit)
	var door: Rect2 = plot.box
	var threshold := Vector2(door.get_center().x, door.end.y - 1.0)
	var lead := float(run.members[head].x)
	for person in civilians:
		if person.joined: continue
		var t := age - DELAY - int(person.variant) * INTERVAL
		if t < 0.0: continue
		var down := smoothstep(0.23, ROAD, t)
		var verge := smoothstep(0.0, 0.23, t)
		var x := threshold.x - 36.0
		var foot := threshold.lerp(Vector2(x, run.ground_y(x)), down)
		foot.x -= verge * (1.0 - down) * 19.0
		person.alpha = smoothstep(0.015, 0.16, t)
		person.height = lerpf(clampf(door.size.y * 1.18, 42.0, 65.0), 88.0, smoothstep(0.0, JOIN, t))
		if t >= ROAD:
			if is_inf(float(person.road_world)): person.road_world = x + run.world_px
			x = lerpf(float(person.road_world) - run.world_px, lead + 25.0, smoothstep(ROAD, JOIN, t))
			if not run.has_floor(x) or not run.civilian_floor_safe(x, 18.0):
				person.joined = true
				continue
			foot = Vector2(x, run.ground_y(x))
		person.foot = foot
		if t >= JOIN:
			person.joined = true
			if int(exit.area) not in used: used.append(int(exit.area))
			run.complete_capture({"kind": "civilian", "taken": false, "state": "normal", "rescued": false,
				"group": -1, "x": foot.x, "y": foot.y, "capture_kind": run.recruit_kind()}, foot)

func bill_point(rest: Vector2) -> Vector2:
	if not active(): return rest
	var plot := scenery.bill_exit_geometry(run, exit)
	var box: Rect2 = plot.box
	var ease := smoothstep(0.0, 0.42, age) * (1.0 - smoothstep(1.15, DURATION, age))
	return rest.lerp(box.get_center() - Vector2(58.0, 83.0), ease * 0.83)

func paint_place(canvas: Node2D, area: int, layer: int, clip: Rect2) -> void:
	if not active() or area != int(exit.area) or layer != int(exit.layer): return
	var plot := scenery.bill_exit_geometry(run, exit)
	var box: Rect2 = plot.box
	if box.intersects(clip): paint_door(canvas, clip, plot)
	for person in civilians:
		if person.joined or float(person.alpha) <= 0.0 or not clip.has_point(person.foot): continue
		var foot: Vector2 = person.foot
		var height := float(person.height)
		var tint := Color(1.0, 0.91, 0.83, float(person.alpha))
		var time := age + int(person.variant) * 0.18
		preload("bill_cofre_arte.gd").shadow(canvas, foot, height * 0.24, tint.a * 0.46)
		match int(person.variant):
			0: scenery.art.civil.paint(canvas, {"state":"normal", "civil_clip":"corrida", "civil_time":time, "civil_flip":true}, foot, height, tint)
			1: scenery.art.woman.paint(canvas, {"woman_clip":"run", "woman_time":time, "woman_reverse":true}, foot, height, tint)
			2: scenery.art.worker.paint(canvas, {"worker_clip":"defesa", "worker_time":time, "state":"normal"}, foot, height, tint)

func paint_door(c: Node2D, clip: Rect2, plot: Dictionary) -> void:
	var box: Rect2 = plot.box
	var opening := smoothstep(0.12, 0.54, age) * (1.0 - smoothstep(1.48, 2.03, age))
	c.draw_rect(box.intersection(clip), Color(0.09, 0.06, 0.12, opening * 0.96))
	var panel := box
	match str(exit.kind):
		"stone": panel.position.x -= box.size.x * opening * 0.76
		"shutter": panel.position.y -= box.size.y * opening
		"roots": panel.size.x *= 1.0 - opening
		_: panel.size.x *= 1.0 - opening * 0.87
	var part := panel.intersection(clip).intersection(box)
	if part.has_area():
		var source: Rect2 = plot.source
		var uv := Rect2((part.position - panel.position) / panel.size, part.size / panel.size)
		c.draw_texture_rect_region(plot.texture, part, Rect2(source.position + uv.position * source.size, uv.size * source.size))
	if opening <= 0.02: return
	c.draw_line(Vector2(box.position.x, box.end.y), box.end, Color(GOLD, opening * 0.35), 2.2, true)
	for i in range(7):
		var t := fposmod(age * 0.78 + float(i) / 7.0, 1.0)
		var at := box.get_center() + Vector2(sin(t * TAU + i) * box.size.x * 0.55, 8.0 - 40.0 * t)
		if clip.has_point(at): c.draw_circle(at, 1.3 + float(i % 2), Color(GOLD, opening * 0.4 * sin(PI * t)))
