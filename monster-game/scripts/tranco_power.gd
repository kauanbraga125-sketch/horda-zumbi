extends RefCounted

const Art = preload("res://scripts/hiper_art.gd")
const Catalog = preload("res://scripts/bird_catalog.gd")
const ID := "tranco"
const SCALE := .46
const WINGBEAT := [0, 4, 1, 2, 3, 5]
const LOOP_SECONDS := 4.8
const CAPACITY := Catalog.TRANCO_CAPACITY
const POWER_JARS := [
	Vector2(-27, -74), Vector2(-31, -59), Vector2(-29, -59),
	Vector2(-27, -48), Vector2(-30, -63), Vector2(-35, -61),
]
const FLIGHT_JARS := [
	Vector2(-24, -58), Vector2(-30, -55), Vector2(-27, -55),
	Vector2(-28, -55), Vector2(-26, -52), Vector2(-30, -54),
	Vector2(-24, -56), Vector2(-28, -49), Vector2(-26, -57),
]
const PICKUPS := {
	"crystal": {"id": 3, "label": "Super Fly", "color": Color("c997ff")},
	"mask": {"id": 2, "label": "Mascarado", "color": Color("f6a56c")},
	"harvester": {"id": 5, "label": "Caçador Noturno", "color": Color("e3a3ee")},
	"spectral": {"id": 6, "label": "Manto Espectral", "color": Color("7ae4e4")},
	"shield": {"id": -1, "label": "Escudo", "color": Color("82dce9"), "icon": 2},
	"boost": {"id": -1, "label": "Frenesi", "color": Color("ffc66a"), "icon": 5},
}
const PULL_END := .83
const DROP_END := .65

enum Action { FLIGHT, INHALE, RELEASE }

var stored: Array[String] = []
var time := 0.0
var wing_clock := 0.0
var pose := 0
var draw_point := Vector2.ZERO
var tilt := 0.0
var action := Action.FLIGHT
var action_age := 0.0
var payload := ""
var target_world := Vector2.ZERO
var release_slot := -1
var settled := false
var drawer_open := false
var drawer_alpha := 0.0
var tap_at := Vector2.ZERO
var tap_light := 0.0
var world_target := {}


func on_street(run) -> bool:
	return not run.dead and not run.sky.active and not run.sewer.active and not run.space.active and not run.bird.rescue_pending()


func available_pickup(run) -> Dictionary:
	if stored.size() >= CAPACITY or action != Action.FLIGHT or not run.power_eligible():
		return {}
	var leader: int = run.leader_index()
	if leader < 0:
		return {}
	var start := float(run.members[leader].x) + 47.0
	var end := float(run.view_right) - 18.0
	var target := {}
	for entity: Dictionary in run.entities:
		if entity.taken or entity.x < start or entity.x > end or not PICKUPS.has(entity.kind):
			continue
		var kind := int(PICKUPS[entity.kind].id)
		if kind >= 0 and kind not in run.power_owned:
			continue
		target = entity
		end = float(entity.x)
	return target


func eligible_release(run) -> bool:
	return action == Action.FLIGHT and run.power_eligible() and run.leader_index() >= 0


func start_pull(run, entity: Dictionary) -> void:
	if entity.is_empty():
		return
	payload = str(entity.kind)
	target_world = Vector2(run.world_px + entity.x, entity.y)
	entity.taken = true
	begin(Action.INHALE)
	run.events.append({"type": "bird_windup"})


func start_release(run, index: int) -> void:
	if not eligible_release(run):
		return
	release_slot = index
	payload = stored[index]
	begin(Action.RELEASE)


func begin(next_action: Action) -> void:
	drawer_open = false
	action = next_action
	action_age = 0.0
	settled = false


func advance_flight(point: Vector2, delta: float) -> void:
	time += delta
	var phase := fposmod(time, LOOP_SECONDS)
	var stumble := smoothstep(2.22, 2.57, phase) * (1.0 - smoothstep(2.57, 2.98, phase))
	var rebound := smoothstep(2.48, 2.99, phase) * (1.0 - smoothstep(2.99, 3.30, phase))
	draw_point = point + Vector2(
		4.6 * sin(time * TAU * .63) - 18.0 * stumble + 7.0 * rebound,
		5.1 * sin(time * TAU * 1.35) + 28.0 * stumble - 14.0 * rebound
	)
	tilt = .053 * sin(time * TAU * .85) + .215 * stumble - .158 * rebound
	wing_clock += delta * (26.0 - 15.0 * stumble + 14.0 * rebound)
	pose = int(WINGBEAT[posmod(floori(wing_clock), WINGBEAT.size())])
	if phase >= 2.29 and phase < 2.47:
		pose = 7
	elif phase >= 2.47 and phase < 2.56:
		pose = 8
	elif pose == 4 and phase >= .68 and phase < .92:
		pose = 6


func advance(slot, run, delta: float) -> void:
	advance_flight(slot.point,delta)
	if not on_street(run):
		drawer_open = false
	drawer_alpha = move_toward(drawer_alpha, 1.0 if drawer_open else 0.0, delta * 7.0)
	tap_light = maxf(0.0, tap_light - delta)
	world_target = available_pickup(run) if drawer_open else {}
	if action == Action.FLIGHT:
		return
	action_age += delta
	if action == Action.INHALE:
		var lean := smoothstep(0.0, .28, action_age) * (1.0 - smoothstep(.73, 1.13, action_age))
		var recoil := smoothstep(.74, .89, action_age) * (1.0 - smoothstep(.89, 1.15, action_age))
		draw_point += Vector2(60.0 * lean - 22.0 * recoil, 18.0 * lean - 12.0 * recoil)
		tilt += -.09 * lean + .16 * recoil + sin(action_age * 62.0) * .032 * lean
		if not settled and action_age >= PULL_END:
			stored.append(payload)
			settled = true
			run.events.append({"type": "tranco_store"})
	else:
		var throw := smoothstep(.10, .30, action_age) * (1.0 - smoothstep(.31, .95, action_age))
		draw_point += Vector2(37.0 * throw, -20.0 * throw)
		tilt -= .19 * throw
		if not settled and action_age >= DROP_END:
			if run.power_eligible() and run.leader_index() >= 0 and run.collect_bonus_pickup(payload, draw_point):
				stored.remove_at(release_slot)
			settled = true
	if action_age >= (1.14 if action == Action.INHALE else .98):
		action = Action.FLIGHT


func slot_rect(g, slot: int) -> Rect2:
	var origin: Vector2 = g.full_rect().position + Vector2(34, 149)
	return Rect2(origin + Vector2(138.0 * slot, 0), Vector2(130, 74))


func press(g, ui_point: Vector2) -> bool:
	var run = g.runner
	if not on_street(run):
		return false
	var world_point: Vector2 = g.world_canvas.transform.affine_inverse() * ui_point
	if not accept_tap(g, run, ui_point, world_point):
		return false
	tap_at = ui_point
	tap_light = .33
	return true


func accept_tap(g, run, ui_point: Vector2, world_point: Vector2) -> bool:
	if drawer_open:
		for index in range(CAPACITY):
			if not slot_rect(g, index).has_point(ui_point):
				continue
			if index < stored.size():
				start_release(run, index)
			elif index == stored.size():
				start_pull(run, available_pickup(run))
			return true
	var bounds := Transform2D(tilt, draw_point) * Rect2(-Vector2(170, 112) * SCALE, Art.FLIGHT_TILE * SCALE)
	if bounds.has_point(world_point):
		if action == Action.FLIGHT:
			if stored.is_empty():
				start_pull(run, available_pickup(run))
			else:
				drawer_open = not drawer_open
		return true
	drawer_open = false
	return false


func draw_icon(g, canvas: Node2D, key: String, centre: Vector2, size: float, opacity: float = 1.0) -> void:
	var spec: Dictionary = PICKUPS[key]
	var kind := int(spec.id)
	if kind in [5, 6]:
		var frame := int(time * 6.0) % 4
		var cell := int([0, 1, 2, 1][frame]) if kind == 5 else 8 + frame
		g.runner.blessings.art.sprite(canvas, "helpers", cell, centre, size, 0.0, Color(1, 1, 1, opacity))
		return
	var texture: Texture2D = g.art.power(kind, time) if kind >= 2 else g.art.items[int(spec.icon)]
	var dims := texture.get_size()
	var box := dims * (size / maxf(dims.x, dims.y))
	canvas.draw_texture_rect(texture, Rect2(centre - box * .5, box), false, Color(1.0, 1.0, 1.0, opacity))


func paint_drawer(g) -> void:
	if not on_street(g.runner):
		return
	if drawer_alpha > 0.0:
		for index in range(CAPACITY):
			var rect := slot_rect(g, index)
			var is_pull := index == stored.size() and not world_target.is_empty()
			var key := stored[index] if index < stored.size() else (str(world_target.kind) if is_pull else "")
			var opacity := drawer_alpha if key.is_empty() or eligible_release(g.runner) else drawer_alpha * .48
			var ink: Color = Color("86ddcc") if is_pull else (PICKUPS[key].color if not key.is_empty() else Color("806581"))
			g.draw_rect(rect.grow(2.5), Color(.07, .043, .11, .88 * drawer_alpha), true)
			g.draw_rect(rect, Color(.16, .106, .23, .94 * drawer_alpha), true)
			g.draw_rect(rect, Color(ink, opacity * .74), false, 1.7, true)
			if key.is_empty():
				g.draw_circle(rect.get_center(), 6.4, Color(ink, drawer_alpha * .37), false, 1.5, true)
				continue
			draw_icon(g, g, key, rect.position + Vector2(65, 26), 42.0, opacity)
			var label := "Puxar cristal" if is_pull else str(PICKUPS[key].label)
			g.draw_string(g.art.body_font, rect.position + Vector2(4, 63), label,
				HORIZONTAL_ALIGNMENT_CENTER, 122.0, 14, Color(.97, .91, .80, opacity))
	if tap_light > 0.0:
		var phase := 1.0 - tap_light / .33
		g.draw_circle(tap_at, lerpf(11.0, 29.0, phase), Color(.95, .81, .57, .8 * (1.0 - phase)), false, 2.5, true)


func power_pose() -> int:
	if action == Action.INHALE:
		if action_age < .22:
			return 0
		if action_age >= .76:
			return 3
		return 1 + posmod(floori(action_age * 14.0), 2)
	if action == Action.RELEASE:
		return 3 if action_age > .70 else 4 + posmod(floori(action_age * 13.0), 2)
	return -1


func paint(g) -> void:
	if not on_street(g.runner):
		return
	var c: Node2D = g.paint_target
	var index := power_pose()
	var jar: Vector2 = POWER_JARS[index] if index >= 0 else FLIGHT_JARS[pose]
	var mouth := draw_point + ((jar + Vector2(0, -22)) * SCALE).rotated(tilt)
	paint_transit(g, c, mouth)
	if index < 0:
		c.draw_set_transform(draw_point, tilt, Vector2.ONE * SCALE)
		paint_sputter(c, fposmod(time, LOOP_SECONDS))
		c.draw_set_transform(Vector2.ZERO)
	Art.paint(c, ID, draw_point, tilt, index if index >= 0 else pose, index >= 0)
	paint_jar(c, jar)
	paint_shock(c, mouth)


func paint_jar(c, jar: Vector2) -> void:
	if stored.is_empty():
		return
	c.draw_set_transform(draw_point, tilt, Vector2.ONE * SCALE)
	for i in range(stored.size()):
		var ink: Color = PICKUPS[stored[i]].color
		var dot := jar + Vector2((i - (stored.size() - 1) * .5) * 13.0, 5.0 + sin(time * 6.1 + i * 1.6) * 4.0)
		c.draw_circle(dot, 11.0, Color(ink, .28), true, -1.0, true)
		c.draw_circle(dot, 5.4, Color(ink.lightened(.22), .9), true, -1.0, true)
		c.draw_circle(dot - Vector2(1.1, 1.3), 2.2, Color("#fff4da"), true, -1.0, true)
	c.draw_set_transform(Vector2.ZERO)


func curve(start: Vector2, finish: Vector2, t: float, lift: float) -> Vector2:
	var handle := (start + finish) * .5 - Vector2(0.0, lift)
	return start.lerp(handle, t).lerp(handle.lerp(finish, t), t)


func paint_transit(g, c, mouth: Vector2) -> void:
	if action == Action.FLIGHT or settled:
		return
	var ink: Color = PICKUPS[payload].color
	var start := mouth
	var finish := Vector2.ZERO
	var progress := 0.0
	var lift := 0.0
	var size := 0.0
	if action == Action.INHALE:
		start = target_world - Vector2(g.runner.world_px, 0) + Vector2(0, 6 * sin(time * 4.4))
		finish = mouth
		progress = smoothstep(.19, PULL_END, action_age)
		lift = 75.0
		size = lerpf(76.0, 14.0, pow(progress, 1.8))
	else:
		if action_age < .09:
			return
		var lead: int = g.runner.leader_index()
		if lead < 0:
			return
		var member: Dictionary = g.runner.members[lead]
		finish = Vector2(member.x, member.y - 53.0)
		progress = smoothstep(.09, DROP_END, action_age)
		lift = 65.0
		size = lerpf(23.0, 57.0, progress)
	var point := curve(start, finish, progress, lift)
	var power := sin(progress * PI)
	for strand in range(2):
		var trail := PackedVector2Array()
		for i in range(13):
			var line_t := clampf(progress - (12.0 - i) * .024, 0.0, 1.0)
			var spiral := sin(line_t * 22.0 + time * 15.0 + strand * PI)
			trail.append(curve(start, finish, line_t, lift) + Vector2(0, 13.0 * spiral * power))
		c.draw_polyline(trail, Color(ink, .30 * power), 7.0 - 3.0 * strand, true)
	for i in range(7):
		var dust_t := clampf(progress - i * .032, 0.0, 1.0)
		var dust := curve(start, finish, dust_t, lift) + Vector2(0, sin(i * 2.7 + time * 13) * 16.0 * power)
		c.draw_circle(dust, 1.6 + .16 * i, Color(ink.lightened(.32), .8 * power), true, -1.0, true)
	c.draw_circle(point, size * .7, Color(ink, .12 + .11 * power), true, -1.0, true)
	draw_icon(g, c, payload, point, size)


func paint_shock(c, mouth: Vector2) -> void:
	if action != Action.INHALE or not settled:
		return
	var life := clampf((action_age - PULL_END) / .27, 0.0, 1.0)
	var ink: Color = PICKUPS[payload].color
	c.draw_circle(mouth, lerpf(7.0, 34.0, life), Color(ink, .72 * (1.0 - life)), false, 2.3, true)
	for i in range(6):
		var ray := Vector2.from_angle(i * TAU / 6.0 + .2)
		var p := mouth + ray * lerpf(11.0, 40.0, life)
		c.draw_line(p, p + ray * 6.0, Color(ink.lightened(.45), 1.0 - life), 2.4, true)


func paint_sputter(c, phase: float) -> void:
	var age := phase - 2.27
	if age < 0.0 or age >= .42:
		return
	var vent := Vector2(-57.0, -17.0)
	for i in range(3):
		var progress := clampf((age - i * .026) / .30, 0.0, 1.0)
		var direction := Vector2(-1.0, -.15 - .29 * i)
		var path := direction * progress * (90.0 + 14.0 * i)
		var tip := vent + path + Vector2(0.0, 26.0) * progress * progress
		c.draw_line(tip, tip - direction * lerpf(10.0, 3.0, progress),
			Color(1.0, .65 + .05 * i, .23, sin(PI * progress)), 2.45, true)
	for i in range(2):
		var progress := clampf((age - .055 * i) / .42, 0.0, 1.0)
		var centre := vent + Vector2(-63.0 - 15.0 * i, -43.0) * progress
		c.draw_circle(centre, 3.0 + 8.0 * progress,
			Color(.50, .43, .61, .27 * sin(PI * progress)), true, -1.0, true)
