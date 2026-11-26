extends RefCounted

const Art = preload("res://scripts/hiper_art.gd")
const Catalog = preload("res://scripts/bird_catalog.gd")
const ID := "blefe_farsa"
const POWER_SCALE := .468
const WINGBEAT := [0, 1, 2, 3, 5]
const FLIGHT_LOOP := 5.15
const BLUE := Color("57baff")
const RED := Color("ff617d")
const INKS := [BLUE, RED]
const WARMUP := .58
const PROJECTION_SECONDS := 6.0
const DESCENT := WARMUP + PROJECTION_SECONDS
const JOIN_SECONDS := 1.12
const STAGGER := .085
const GHOST_HEIGHT := 83.0

var time := 0.0
var wing_clock := 0.0
var draw_point := Vector2.ZERO
var tilt := 0.0
var pose := 0
var next_activation_at := Catalog.CINEMA_INTERVAL
var cast_age := -1.0
var kinds: Array[int] = []
var landed := 0
var added := 0
var diverted := 0
var hits := 0
var last_hit := -INF
var last_join := -INF
var flashes: Array[Dictionary] = []


func on_street(run) -> bool:
	return not run.dead and not run.sky.active and not run.sewer.active and not run.space.active and not run.bird.rescue_pending()


func start_projection(run, level: int) -> bool:
	if cast_age >= 0.0 or not on_street(run) or run.leader_index() < 0:
		return false
	var amount := mini(Catalog.cinema_reinforcements(level), run.MAX_HORDE - run.members.size())
	if amount <= 0:
		return false
	kinds.clear()
	for _i in range(amount):
		kinds.append(run.recruit_kind())
	cast_age = 0.0
	landed = 0
	added = 0
	diverted = 0
	hits = 0
	last_hit = -INF
	last_join = -INF
	run.events.append({"type": "bird_windup"})
	return true


func pulse(phase: float, start: float, peak: float, finish: float) -> float:
	return smoothstep(start, peak, phase) * (1.0 - smoothstep(peak, finish, phase))


func advance_flight(point: Vector2, delta: float) -> void:
	time += delta
	var phase := fposmod(time, FLIGHT_LOOP)
	var blefe := pulse(phase, 1.43, 1.69, 2.02)
	var farsa := pulse(phase, 1.76, 1.99, 2.29)
	var sag := pulse(phase, 1.97, 2.34, 2.80)
	var rebound := pulse(phase, 2.35, 2.88, 3.27)
	wing_clock += delta * (21.7 - 6.0 * sag + 9.0 * rebound)
	var beat := sin(wing_clock * TAU / WINGBEAT.size() - .7)
	draw_point = point + Vector2(
		4.7 * sin(time * TAU * .64) - 20.0 * blefe + 21.0 * farsa - 14.0 * sag + 8.0 * rebound,
		4.7 * sin(time * TAU * 1.26) + 1.5 * beat + 4.0 * maxf(blefe, farsa) + 29.0 * sag - 12.0 * rebound
	)
	tilt = .024 * sin(time * TAU * .90) - .119 * blefe + .137 * farsa
	tilt += .043 * (sag + rebound) * sin(time * TAU * 6.0)
	pose = int(WINGBEAT[posmod(floori(wing_clock), WINGBEAT.size())])
	if phase >= 1.54 and phase < 1.77:
		pose = 6
	elif phase >= 1.83 and phase < 2.07:
		pose = 7
	elif phase >= 2.16 and phase < 2.36:
		pose = 8
	elif pose == 3 and phase >= .43 and phase < .73:
		pose = 4


func advance(slot, run, delta: float) -> void:
	advance_flight(slot.point,delta)
	for i in range(flashes.size() - 1, -1, -1):
		if time - float(flashes[i].at) > .49:
			flashes.remove_at(i)
	if not on_street(run):
		return
	if float(run.elapsed) + .00001 >= next_activation_at and start_projection(run, slot.level):
		next_activation_at = float(run.elapsed) + Catalog.CINEMA_INTERVAL
	if cast_age < 0.0:
		return
	var was := cast_age
	cast_age += delta
	var strain := smoothstep(.05, WARMUP, cast_age) * (1.0 - smoothstep(DESCENT, DESCENT + 1.14, cast_age))
	var kick := pulse(cast_age, DESCENT - .1, DESCENT + .24, DESCENT + .68)
	draw_point += Vector2(16.0 * strain - 16.0 * kick, -14.0 * strain + 15.0 * kick + sin(time * 16.0) * strain * 2.1)
	tilt += .045 * sin(time * 10.2) * strain + .12 * kick
	if was < WARMUP and cast_age >= WARMUP:
		run.events.append({"type": "cinema_on"})
	while landed < kinds.size() and fall_progress(landed) >= 1.0:
		land_reinforcement(run)
	if landed == kinds.size() and cast_age >= DESCENT + JOIN_SECONDS + STAGGER * kinds.size() + .80:
		cast_age = -1.0


func projection_live() -> bool:
	return cast_age >= WARMUP and cast_age < DESCENT


func redirect_shot(run, shot: Dictionary) -> void:
	if not projection_live() or not on_street(run):
		return
	var index := mini(kinds.size() - 1, 2 + diverted % 2)
	var target := projected_foot(run, index) - Vector2(0, 47)
	var origin := Vector2(shot.x, shot.y)
	var travel := clampf(origin.distance_to(target) / 960.0, .20, .42)
	var velocity := (target - origin) / travel
	shot.vx = velocity.x + run.speed
	shot.vy = velocity.y
	shot.cinema_hit_at = run.elapsed + travel
	shot.cinema_ink = INKS[index % 2]
	diverted += 1


func update_shots(run) -> void:
	if diverted == 0:
		return
	for shot: Dictionary in run.entities:
		if not shot.taken and shot.has("cinema_hit_at") and run.elapsed >= float(shot.cinema_hit_at):
			shot.taken = true
			hits += 1
			last_hit = time
			flash_at(run, Vector2(shot.x, shot.y), shot.cinema_ink)


func fall_progress(index: int) -> float:
	return clampf((cast_age - DESCENT - STAGGER * index) / JOIN_SECONDS, 0.0, 1.0)


func projected_foot(run, index: int) -> Vector2:
	var lead: int = run.leader_index()
	if lead < 0:
		return draw_point
	var lane := index % 2
	var column := floori(index / 2.0)
	var lead_x := float(run.members[lead].x)
	var x := minf(lead_x + 404.0 + lane * 37.0, run.view_right - 68.0) - column * 66.0
	var y: float = run.ground_y(lead_x) - (248.0 if lane == 0 else 145.0)
	return Vector2(x + 4.1 * sin(time * 2.5 + index * 1.8), y + 3.0 * sin(time * 6.6 + index * 2.0))


func landing_foot(run, index: int) -> Vector2:
	var x: float = run.slot_x(run.members.size() + index - landed)
	return Vector2(x, run.ground_y(x))


func ghost_foot(run, index: int) -> Vector2:
	var foot := projected_foot(run, index)
	if cast_age < WARMUP + .37:
		var launch := smoothstep(WARMUP, WARMUP + .37, cast_age)
		return (lens(index % 2) + Vector2(15, 34)).lerp(foot, launch)
	var progress := fall_progress(index)
	return foot.lerp(landing_foot(run, index), smoothstep(0, 1, progress)) - Vector2(0, 24.0 * sin(progress * PI))


func land_reinforcement(run) -> void:
	var foot := landing_foot(run, landed)
	# Pass a normal position to the native horde and let the runner handle collisions.
	var count: int = run.members.size()
	if count < run.MAX_HORDE and run.leader_index() >= 0:
		if not run.has_floor(foot.x):
			var lead: Dictionary = run.members[run.leader_index()]
			foot = Vector2(lead.x, lead.y - 20.0)
		run.add_member(kinds[landed], true, foot - Vector2(0, 7))
		if run.members.size() > count:
			added += 1
			last_join = time
			flash_at(run, foot - Vector2(0, 8), INKS[landed % 2])
	landed += 1


func flash_at(run, point: Vector2, ink: Color) -> void:
	flashes.append({"x": run.world_px + point.x, "y": point.y, "at": time, "ink": ink})


func lens(lane: int) -> Vector2:
	var local := Vector2(-12.0 if lane == 0 else 12.0, -2.0 if lane == 0 else 3.0) * POWER_SCALE
	return draw_point + local.rotated(tilt)


func ghost_strength(index: int) -> float:
	var phase := smoothstep(WARMUP, WARMUP + .32, cast_age)
	var solid := smoothstep(.62, .96, fall_progress(index))
	var flicker := .89 + .088 * sin(time * 13.0 + index)
	return phase * (1.0 - solid) * flicker


func paint_ghosts(g, canvas: Node2D) -> void:
	var run = g.runner
	if not on_street(run) or cast_age < WARMUP:
		return
	for i in range(landed, kinds.size()):
		var height := lerpf(GHOST_HEIGHT, 112.0, fall_progress(i))
		var color: Color = INKS[i % 2]
		g.actor.paint(canvas, kinds[i], ghost_foot(run, i), height,
			time * 1.43 + i * .17, "run", time, 0.0, Color(color, ghost_strength(i)))


func paint_beams(run, c: Node2D) -> void:
	if cast_age < WARMUP or cast_age > DESCENT + .32:
		return
	var power := smoothstep(WARMUP, WARMUP + .34, cast_age) * (1.0 - smoothstep(DESCENT, DESCENT + .32, cast_age))
	for lane in range(mini(2, kinds.size())):
		var direction := (projected_foot(run, lane) - lens(lane)).normalized()
		var start := lens(lane) + direction * 8.0
		var end := projected_foot(run, lane) - Vector2(-21.0, GHOST_HEIGHT * .5)
		var width := 43.0 + 7.0 * sin(time * 19.0 + lane)
		c.draw_colored_polygon(PackedVector2Array([
			start + Vector2(0, -3), end + Vector2(0, -width),
			end + Vector2(0, width), start + Vector2(0, 3)
		]), Color(INKS[lane], .18 * power))
		c.draw_line(start, end, Color(INKS[lane].lightened(.29), .26 * power), 2.1, true)
		for i in range(6):
			var p := fposmod(time * .95 + (i + .5) / 6.0, 1.0)
			var dust := start.lerp(end, p) + Vector2(0, width * .72 * p * sin(i * 2.8 + time * 12.0))
			c.draw_circle(dust, 1.8 + p, Color(INKS[lane].lightened(.38), sin(p * PI) * power * .75), true, -1.0, true)


func active_pose() -> int:
	if cast_age < WARMUP:
		return 0 if cast_age < .28 else 1
	if time - last_hit < .22:
		return 3
	if cast_age < DESCENT:
		return 1 + posmod(floori(cast_age * 12.0), 2)
	return 4 if cast_age < DESCENT + .38 else 5


func paint(g) -> void:
	var run = g.runner
	if not on_street(run):
		return
	var c: Node2D = g.paint_target
	var powered := cast_age >= 0.0 and cast_age < DESCENT + 1.2
	if powered:
		paint_beams(run, c)
	Art.paint(c, ID, draw_point, tilt, active_pose() if powered else pose, powered)
	if projection_live():
		for lane in range(2):
			var shine := .80 + .14 * sin(time * 23.0 + lane)
			c.draw_circle(lens(lane), 13.0, Color(INKS[lane], .26 * shine), true, -1.0, true)
			c.draw_circle(lens(lane), 5.0, Color(INKS[lane].lightened(.44), shine), true, -1.0, true)
	if cast_age >= DESCENT:
		for i in range(landed, kinds.size()):
			var progress := fall_progress(i)
			if progress < .62:
				continue
			g.actor.paint(c, kinds[i], ghost_foot(run, i), lerpf(GHOST_HEIGHT, 112, progress),
				time * 1.43 + i * .17, "run", time, 0.0, Color(1, 1, 1, smoothstep(.62, .96, progress)))
	paint_flashes(g, c)


func paint_flashes(g, c: Node2D) -> void:
	for flash in flashes:
		var age := (time - float(flash.at)) / .49
		var point := Vector2(float(flash.x) - g.runner.world_px, flash.y)
		var ink: Color = flash.ink
		c.draw_circle(point, lerpf(5.0, 40.0, age), Color(ink, .82 * (1.0 - age)), false, 2.5, true)
		for i in range(8):
			var ray := Vector2.from_angle(i * TAU / 8.0 + .15)
			var p := point + ray * lerpf(8.0, 49.0, age)
			c.draw_line(p, p + ray * (7.0 - 4.0 * age), Color(ink.lightened(.38), .94 * (1.0 - age)), 2.5, true)
	if added > 0 and landed == kinds.size() and time - last_join < 1.07:
		var age := (time - last_join) / 1.07
		var lead: int = g.runner.leader_index()
		if lead < 0:
			return
		var unit: Dictionary = g.runner.members[lead]
		var point := Vector2(unit.x - 143.0, unit.y - 143.0 - 22.0 * age)
		var opacity := 1.0 - smoothstep(.44, 1.0, age)
		var label := "+%d" % added
		c.draw_string_outline(g.art.title_font, point, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 7, Color(.13, .08, .19, opacity))
		c.draw_string(g.art.title_font, point, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, .91, .61, opacity))
