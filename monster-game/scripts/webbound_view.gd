extends RefCounted

const Rules := preload("res://scripts/webbound.gd")
const Swing := Rules.Swing
const Deliveries := Rules.Deliveries
const Actions := preload("res://scripts/webbound_actions.gd")
const VIOLET := Color("cc83ff")
const HOT := Color("f5dbff")
const PLUM := Color("8746e4")
const PINK := Color("ff81be")
const INK := Color("2a123c")
const LAND_TIME := 0.15
const RECRUIT_SIZE := 138.0
const COAT_PIVOT := Vector2(128, 240)
const TIRE_SPAN := {"moto": 0.29, "car": 0.31, "bus": 0.35, "truck": 0.35, "tank": 0.42, "plane": 0.26}

var halo := GradientTexture2D.new()
var actions := Actions.new()
var stride := preload("res://scripts/webbound_stride.gd").new()
var swing_frames := preload("res://scripts/webbound_swing_frames.gd").new()

func _init() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.38, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	halo.width = 96
	halo.height = 96
	halo.gradient = gradient
	halo.fill = GradientTexture2D.FILL_RADIAL
	halo.fill_from = Vector2(0.5, 0.5)
	halo.fill_to = Vector2(1.0, 0.5)

func glow(c: Node2D, at: Vector2, size: Vector2, tint: Color) -> void:
	c.draw_texture_rect(halo, Rect2(at - size * 0.5, size), false, tint)

func mix(run) -> float:
	if run.webbound.transforming(run): return smoothstep(0.32, 0.66, run.transform_progress())
	return smoothstep(0.0, 0.22, run.webbound.left)

func stance_angle(run, member: Dictionary) -> float:
	if int(member.roof_id) >= 0: return 0.0
	var left := float(member.x) - 30.0
	var right := float(member.x) + 30.0
	if not run.has_floor(left) or not run.has_floor(right): return 0.0
	return clampf(atan2(float(run.ground_y(right)) - float(run.ground_y(left)), right - left), -0.21, 0.21)

func pull_progress(run, web: Rules) -> float:
	return clampf((float(run.elapsed) - float(web.tug.start)) / float(web.tug.duration), 0.0, 1.0)

func paint_member(g, member: Dictionary, foot: Vector2, alpha: float) -> void:
	var run = g.runner
	var web: Rules = run.webbound
	var c: Node2D = g.paint_target
	if actions.atlas == null:
		if stride.ready(): stride.paint(c, run, member, foot, Color(Color.WHITE, alpha))
		return
	if int(web.rescuer.get("member", -1)) == int(member.id):
		var p := clampf((float(run.elapsed) - float(web.rescuer.start)) / Rules.RESCUE_TIME, 0, 1)
		var angle := Actions.rescue_angle(p)
		actions.paint(c, Actions.rescue_foot(foot, angle, p), Actions.rescue_frame(p), alpha, angle)
		return
	var swing: Dictionary = member.get("web_swing", {})
	if not swing.is_empty() and swing_frames.atlas != null:
		paint_swing(c, run, member, swing, foot, alpha)
		return
	var id := int(member.id)
	if not web.tug.is_empty() and web.tug.hands.has(id):
		var cel := Actions.pull_frame(pull_progress(run, web), int(web.tug.hands[0]) == id)
		actions.paint(c, foot, cel, alpha, stance_angle(run, member))
		return
	var caller := web.deliveries.caller
	if not caller.is_empty() and id == int(caller.delivery.carrier):
		actions.paint(c, foot, reel_frame(caller.delivery, float(run.elapsed)), alpha, stance_angle(run, member))
		return
	var velocity := float(member.vy)
	var altitude := float(member.get("surface_y", member.y)) - float(member.y)
	if altitude > 4.0 or absf(velocity) > 65.0:
		if velocity > 105.0 and altitude < 42.0:
			actions.paint(c, foot, Actions.Cel.OPEN, alpha)
		elif swing_frames.atlas != null:
			var cel := mini(floori(float(member.air_time) * 9.0), 2) if velocity < -48.0 else swing_frames.HANDS.size() - 1
			swing_frames.paint(c, foot, cel, alpha)
		else:
			actions.paint(c, foot, Actions.Cel.OPEN, alpha)
		return
	var flipped_age := float(run.elapsed) - web.last_flip_at
	if flipped_age < 0.15 and web.last_pullers.has(id):
		var cel := Actions.Cel.RELEASE if flipped_age < 0.086 else Actions.Cel.READY
		actions.paint(c, foot, cel, alpha, stance_angle(run, member))
		return
	var land_age := float(run.elapsed) - float(member.get("landed_at", -INF))
	if land_age >= 0.0 and land_age < LAND_TIME:
		var cel := Actions.Cel.DEEP_LAND if land_age < 0.052 else Actions.Cel.LAND
		actions.paint(c, foot, cel, alpha, stance_angle(run, member))
		return
	if web.transforming(run) and float(run.transform_progress()) < 0.83:
		var cel := Actions.Cel.BRACE if float(run.transform_progress()) < 0.57 else Actions.Cel.READY
		actions.paint(c, foot, cel, alpha, stance_angle(run, member))
		return
	if stride.ready():
		stride.paint(c, run, member, foot, Color(Color.WHITE, alpha))
	else:
		actions.paint(c, foot, Actions.Cel.READY, alpha)

func paint_swing(c: Node2D, run, member: Dictionary, swing: Dictionary, foot: Vector2, alpha: float) -> void:
	var age := float(swing.age)
	var cast_time := float(swing.cast_time)
	var released := float(swing.released_at) >= 0.0
	var exit_age := age - float(swing.released_at) if released else 0.0
	var straighten := smoothstep(0.0, Swing.EXIT_TIME, exit_age)
	var grip_mix := (1.0 - straighten) if Swing.latched(swing) else 0.0
	var pitch := clampf(-0.69 * float(swing.angle) - 0.09, -0.46, 0.22)
	pitch *= grip_mix * smoothstep(cast_time, cast_time + 0.12, age)
	var cel := swing_frames.frame(swing)
	var wrist := swing_frames.hand(Vector2.ZERO, cel).rotated(pitch)
	var pose_foot := foot + (Swing.GRIP - wrist) * grip_mix
	var hand := pose_foot + wrist
	var scroll := Vector2(float(run.world_px), 0.0)
	var anchor: Vector2 = swing.anchor - scroll
	var lead := bool(swing.lead)
	var strength := alpha * (1.0 if lead else 0.54 if int(member.formation_rank) < 5 else 0.25)
	if not released:
		var cast := smoothstep(cast_time * 0.52, cast_time, age)
		var tip := hand.lerp(anchor, cast)
		var cord := strength * smoothstep(0.0, 0.32, cast)
		thread(c, hand, tip, float(run.elapsed), cord, lerpf(8.0, 1.55, cast))
		glow(c, hand, Vector2(47, 39), Color(PINK, cord * 0.61))
		if lead and cast < 1.0:
			glow(c, tip, Vector2(48, 48), Color(PLUM, cord * 0.72))
	else:
		var recoil := smoothstep(0.0, 0.19, exit_age)
		var old_grip: Vector2 = swing.release_grip - scroll
		var free_tip := old_grip.lerp(anchor, recoil)
		thread(c, free_tip, anchor, float(run.elapsed), strength * (1.0 - recoil), 2.0 + recoil * 17.0)
		glow(c, hand, Vector2(54, 43), Color(PINK, strength * (1.0 - straighten) * 0.64))
	swing_frames.paint(c, pose_foot, cel, alpha, pitch)

func thread(c: Node2D, start: Vector2, end: Vector2, elapsed: float, alpha: float, slack := 4.0) -> void:
	if alpha <= 0.01 or start.distance_squared_to(end) < 1.0: return
	var normal := (end - start).normalized().orthogonal()
	var points := PackedVector2Array()
	for i in range(10):
		var p := float(i) / 9.0
		var wave := sin(elapsed * 41.0 - p * 9.0) * sin(p * PI)
		points.append(start.lerp(end, p) + normal * wave * slack)
	c.draw_polyline(points, Color(PLUM, alpha * 0.26), 7.0, true)
	c.draw_polyline(points, Color(VIOLET, alpha * 0.86), 3.15, true)
	c.draw_polyline(points, Color(HOT, alpha * 0.95), 1.12, true)
	var mote := start.lerp(end, fposmod(elapsed * 3.6, 1.0))
	c.draw_circle(mote, 2.25, Color(HOT, alpha * 0.88), true, -1, true)

func mesh(c: Node2D, at: Vector2, radius: Vector2, angle: float, alpha: float) -> void:
	var sides := 8
	var points := PackedVector2Array()
	for i in range(sides):
		var direction := Vector2.from_angle(angle + i * TAU / sides)
		points.append(direction * radius * (1.0 + sin(i * 11.8) * 0.08))
		c.draw_line(at, at + points[i], Color(VIOLET, alpha), 1.5, true)
	for ring: float in [0.28, 0.54, 0.79, 1.0]:
		var rim := PackedVector2Array()
		for i in range(points.size()):
			var first := points[i] * ring
			var next := points[(i + 1) % points.size()] * ring
			rim.append(at + first)
			rim.append(at + (first + next) * 0.39)
		rim.append(rim[0])
		c.draw_polyline(rim, Color(HOT, alpha * (1.0 - ring * 0.33)), 1.45, true)

func icon(c: Node2D, at: Vector2, radius: float, time: float, alpha: float) -> void:
	glow(c, at, Vector2.ONE * radius * 2.9, Color(PLUM, alpha * 0.79))
	c.draw_circle(at, radius * 0.81, Color(INK, alpha * 0.95), true, -1, true)
	mesh(c, at, Vector2.ONE * radius, sin(time * 2.4) * 0.12, alpha)
	c.draw_circle(at + Vector2(0, radius * 0.10), radius * 0.26, Color(INK, alpha), true, -1, true)
	c.draw_circle(at - Vector2(0, radius * 0.17), radius * 0.17, Color(INK, alpha), true, -1, true)
	for side: float in [-1.0, 1.0]:
		for i in range(4):
			var joint := at + Vector2(side * radius * 0.4, (i - 2.1) * radius * 0.24)
			var tip := at + Vector2(side * radius * (0.53 + (1.0 - absf(i - 1.5) / 1.5) * 0.13), (i - 1.4) * radius * 0.25)
			c.draw_polyline(PackedVector2Array([at + Vector2(side * radius * 0.09, 0), joint, tip]),
				Color(INK, alpha), maxf(1.4, radius * 0.071), true)

func pickup(g, point: Vector2, floor_y: float) -> void:
	var c: Node2D = g.paint_target
	glow(c, Vector2(point.x, floor_y - 5.0), Vector2(110, 28), Color(VIOLET, 0.72))
	icon(c, point, 38.0, float(g.ui_time), 1.0)

func paint_cast(g) -> void:
	var run = g.runner
	if not run.webbound.transforming(run): return
	var c: Node2D = g.paint_target
	var web: Rules = run.webbound
	var p: float = run.transform_progress()
	var lead: int = run.leader_index()
	if lead < 0: return
	var member: Dictionary = run.members[lead]
	var center := Vector2(member.x, member.y - 68.0)
	var origin := web.pickup_world - Vector2(float(run.world_px), 0)
	icon(c, origin.lerp(center, smoothstep(0.00, 0.50, p)), lerpf(37.0, 61.0, p), float(run.elapsed),
		1.0 - smoothstep(0.38, 0.68, p))
	var flash := sin(p * PI)
	glow(c, center, Vector2(248, 220), Color(PINK, flash * 0.46))
	mesh(c, center + Vector2(0, 42.0), Vector2(118.0 + 36.0 * p, 35.0 + 35.0 * p), p * 0.84, flash * 0.7)
	for carrier: Dictionary in run.members:
		if carrier.falling: continue
		var to := Vector2(carrier.x, carrier.y - 98.0)
		for i in range(3):
			var direction := Vector2.from_angle(p * TAU + i * TAU / 3.0)
			thread(c, to + direction * (37.0 + i * 9.0), to + direction.orthogonal() * 14.0,
				float(run.elapsed) + i * 0.11, flash * 0.81, 7.5)

func reel_frame(delivery: Dictionary, now: float) -> int:
	var age := now - float(delivery.start)
	if age < Deliveries.CAST_TIME: return Actions.shoot_frame(age)
	var p := Deliveries.progress(delivery, now)
	if p < 0.30: return Actions.Cel.GRIP
	if p < 0.63: return Actions.Cel.PULL
	return Actions.Cel.HARD_PULL if p < 0.95 else Actions.Cel.RELEASE

func delivery_tilt(age: float, progress: float) -> float:
	return (sin(age * 17.0) * 0.14 + 0.33) * sin(progress * PI)

func paint_reel(g) -> void:
	var run = g.runner
	var web: Rules = run.webbound
	var civilian := web.deliveries.caller
	if civilian.is_empty(): return
	var flight: Dictionary = civilian.delivery
	var member: Dictionary = run.member_by_id(int(flight.carrier))
	if member.is_empty(): return
	if int(web.rescuer.get("member", -1)) == int(member.id) or member.has("web_swing"): return
	if not web.tug.is_empty() and web.tug.hands.has(int(member.id)): return
	var now: float = run.elapsed
	var age := now - float(flight.start)
	var cast := smoothstep(0.065, Deliveries.CAST_TIME, age)
	if cast <= 0.0: return
	var p := Deliveries.progress(flight, now)
	var angle := delivery_tilt(age, p)
	var start := Actions.hand(Vector2(member.x, member.y), reel_frame(flight, now), stance_angle(run, member))
	var hook := Vector2(1.0, -114.0) if int(civilian.variant) == 0 else Vector2(-19.0, -58.0)
	var end := Vector2(civilian.x, civilian.y) + hook.rotated(angle)
	var tip := start.lerp(end, cast)
	var tension := 1.0 - smoothstep(0.92, 1.0, p) * 0.42
	var c: Node2D = g.paint_target
	thread(c, start, tip, now, tension * cast, lerpf(8.0, 1.7, cast))
	glow(c, start, Vector2(68.0, 52.0), Color(PINK, cast * tension * 0.63))
	glow(c, tip, Vector2(47.0, 47.0), Color(VIOLET, cast * 0.6))
	if age < Deliveries.CAST_TIME:
		mesh(c, tip, Vector2(16.0, 11.0), now * 6.0, cast * 0.84)

func paint_delivery(g, civilian: Dictionary) -> void:
	var now: float = g.runner.elapsed
	var flight: Dictionary = civilian.delivery
	var age := now - float(flight.start)
	if age < 0.0: return
	var p := Deliveries.progress(flight, now)
	var angle := delivery_tilt(age, p)
	var foot := Vector2(civilian.x, civilian.y)
	var center := foot + Vector2(0.0, -54.0).rotated(angle)
	var c: Node2D = g.paint_target
	var wrapping := smoothstep(0.0, 0.18, age)
	var radius := Vector2(36.0, 44.0) if not flight.extra else Vector2(29.0, 16.0)
	glow(c, center, radius * 4.3, Color(PLUM, wrapping * 0.55))
	for i in range(3):
		var wake := center + Vector2(27.0 + i * 8.0, (i - 1) * 19.0 + sin(age * 23.0 + i) * 5.0)
		thread(c, wake, wake + Vector2(26.0 + i * 11.0, -3.0 - i * 5.0), now, wrapping * sin(p * PI) * 0.60, 2.4)
	match int(civilian.variant):
		1:
			var pose := {"woman_clip": "startle", "woman_time": 0.31 + p * 0.54, "woman_reverse": true}
			g.art.woman.paint(c, pose, foot, 104.0, Color.WHITE, angle)
		2:
			var pose := {"worker_clip": "defesa", "worker_time": 0.15 + p * 0.72}
			g.art.worker.paint(c, pose, foot, 108.0, Color.WHITE, angle)
		_:
			var frame := 12 + mini(3, floori(p * 4.0))
			var pivot := ((Vector2(128, 128) - COAT_PIVOT) * RECRUIT_SIZE / 256.0).rotated(angle)
			g.adventure_art.sprite(c, "civil", frame, foot + pivot, RECRUIT_SIZE, angle)
	var spin := angle * 0.44 + age * 0.68
	mesh(c, center, radius * lerpf(0.68, 1.0, wrapping), spin, wrapping * (0.78 if not flight.extra else 0.63))

func paint_rescue(g) -> void:
	var run = g.runner
	var web: Rules = run.webbound
	if web.rescuer.is_empty() or actions.atlas == null: return
	var member: Dictionary = run.member_by_id(int(web.rescuer.member))
	if member.is_empty(): return
	var p := clampf((float(run.elapsed) - float(web.rescuer.start)) / Rules.RESCUE_TIME, 0, 1)
	var c: Node2D = g.paint_target
	var at := Vector2(member.x, member.y)
	var rim: Vector2 = web.rescuer.rim - Vector2(float(run.world_px), 0.0)
	var angle := Actions.rescue_angle(p)
	var hand := Actions.hand(Actions.rescue_foot(at, angle, p), Actions.rescue_frame(p), angle)
	var cast := smoothstep(0.0, 0.21, p)
	var fade := cast * (1.0 - smoothstep(0.51, 0.61, p))
	thread(c, hand, hand.lerp(rim, cast), float(run.elapsed), fade, lerpf(9.0, 2.5, cast))
	mesh(c, rim, Vector2(29, 11), 0.05, fade)
	glow(c, rim, Vector2(110, 63), Color(VIOLET, fade * 0.62))
	if p > 0.29:
		var trail := (1.0 - smoothstep(0.68, 1.0, p)) * smoothstep(0.29, 0.47, p)
		for i in range(5):
			var offset := Vector2(-19.0 - i * 9.0, 12.0 + i * 8.0)
			thread(c, at + offset, at + offset * 1.48, float(run.elapsed) + i * 0.1, trail * 0.54, 3.0)

func pulled_vehicle_center(at: Vector2, size: Vector2, kind: String, angle: float) -> Vector2:
	var ordinary_y := at.y - size.y * (0.5 + sin(angle) * 0.15)
	var support := size.x * float(TIRE_SPAN.get(kind, 0.31)) * absf(sin(angle))
	support += size.y * (0.31 * absf(cos(angle)) + 0.17)
	return Vector2(at.x, minf(ordinary_y, at.y - support))

func car_anchor(vehicle: Dictionary, index: int, count: int) -> Vector2:
	var p := float(index) / maxi(1, count - 1)
	var offset := Vector2(lerpf(-0.43, 0.42, p) * float(vehicle.width),
		float(vehicle.height) * (0.29 - sin(p * PI) * 0.48))
	var angle := float(vehicle.tilt)
	var center := pulled_vehicle_center(Vector2(vehicle.x, vehicle.y), Vector2(vehicle.width, vehicle.height), str(vehicle.kind), angle)
	return center + offset.rotated(angle)

func chitin(c: Node2D, origin: Vector2, to: Vector2, width: float, taper: float, bend: float, fade: float) -> void:
	var across := (to - origin).normalized().orthogonal()
	var near := PackedVector2Array()
	var far := PackedVector2Array()
	var ridge := PackedVector2Array()
	for i in range(7):
		var p := float(i) / 6.0
		var belly := sin(p * PI)
		var axis := origin.lerp(to, p) + across * belly * bend
		var rim := across * lerpf(width, taper, p) * (0.43 + 0.19 * belly)
		near.append(axis - rim)
		far.append(axis + rim)
		ridge.append(axis - rim * 0.53)
	far.reverse()
	var silhouette := near.duplicate()
	silhouette.append_array(far)
	c.draw_colored_polygon(silhouette, Color("411956", fade))
	silhouette.append(silhouette[0])
	c.draw_polyline(silhouette, Color(VIOLET, fade * 0.84), 2.05, true)
	c.draw_polyline(ridge, Color(PINK, fade * 0.61), 3.3, true)
	for i in [2, 4]:
		var start := near[i].lerp(far[6 - i], 0.25)
		var end := near[i].lerp(far[6 - i], 0.86)
		c.draw_line(start, end, Color(PLUM, fade * 0.67), 2.0, true)

func paint_tug(g) -> void:
	var run = g.runner
	var web: Rules = run.webbound
	if web.tug.is_empty() or actions.atlas == null: return
	var c: Node2D = g.paint_target
	var vehicle: Dictionary = web.tug.vehicle
	var p := pull_progress(run, web)
	var cast := smoothstep(0.05, 0.30, p)
	var clock: float = run.elapsed
	if web.tug.charged:
		var member: Dictionary = run.member_by_id(int(web.tug.hands[0]))
		if not member.is_empty():
			var knot := Vector2(float(member.x) - 25.0, float(member.y) - 70.0)
			glow(c, knot, Vector2(208, 157), Color(PLUM, cast * 0.56))
			for i in range(4):
				var edge := car_anchor(vehicle, i, 4)
				var origin := knot + Vector2(-15.0 * i, 8.0 * i)
				var arch := origin.lerp(edge, 0.37) - Vector2(29.0 + i * 20.0, 75.0 + i * 34.0)
				arch += Vector2(sin(clock * 16.0 + i) * 8.0, sin(clock * 23.0 + i) * 9.0)
				var elbow := origin.lerp(arch, cast)
				var grab := origin.lerp(edge, cast)
				var wrist := origin.lerp(edge + Vector2(-49.0 + i * 4.0, -42.0 - i * 6.0), cast)
				if cast > 0.01:
					chitin(c, origin, elbow, 32.0 - i * 3.0, 16.0, 19.0, cast)
					chitin(c, elbow, wrist, 16.0, 8.0, -17.0, cast)
					chitin(c, wrist, grab, 8.5, 0.9, -13.0, cast)
				glow(c, elbow, Vector2(54, 48), Color(VIOLET, cast * 0.52))
				c.draw_circle(elbow, 5.1, Color(VIOLET, cast), true, -1, true)
				c.draw_circle(elbow - Vector2(1, 2), 2.5, Color(HOT, cast * 0.87), true, -1, true)
				mesh(c, grab, Vector2(25, 23), p * 0.22, cast * 0.73)
	for i in range(web.tug.hands.size()):
		var member: Dictionary = run.member_by_id(int(web.tug.hands[i]))
		if member.is_empty(): continue
		var foot := Vector2(member.x, member.y)
		var hand := Actions.hand(foot, Actions.pull_frame(p, i == 0), stance_angle(run, member))
		var target := car_anchor(vehicle, i % 4, 4)
		var tip := hand.lerp(target, cast)
		thread(c, hand, tip, clock + i * 0.16, cast * 0.92, lerpf(11.0, 1.25, cast))
		if i < 4:
			mesh(c, tip, Vector2(14, 20), p, cast * 0.69)
			glow(c, hand, Vector2(32, 27), Color(PINK, cast * 0.41))
	var number := Vector2(vehicle.x, float(vehicle.y) - float(vehicle.height) - 69.0)
	g.text("%d + %d DE FORÇA" % [web.tug.strength, web.tug.bonus], number, 22, HOT, true, true, 3)

func portrait(g, at: Vector2) -> void:
	stride.portrait(g.paint_target, at)

func hud(g, rect: Rect2) -> void:
	var web: Rules = g.runner.webbound
	g.home_menu.slab(g, rect, Color("342042"), VIOLET, 12, 2)
	icon(g.paint_target, rect.position + Vector2(33, 38), 24, float(g.ui_time), 1)
	g.text("WEBBOUND", rect.position + Vector2(66, 29), 20, HOT, true, false, 2)
	var status := "RESGATE PRONTO" if web.rescue_ready else "RESGATE GASTO"
	if web.brood_ready: status = "BROOD BREAKER PRONTO"
	if not web.deliveries.caller.is_empty(): status = "PUXANDO RECRUTA"
	var leader: int = g.runner.leader_index()
	if web.swing_unlocked() and leader >= 0:
		var member: Dictionary = g.runner.members[leader]
		if member.has("web_swing"):
			status = "WEB SWING"
		elif int(member.air_jumps) > 0:
			status = "SWING PRONTO" if int(member.air_jumps) == 1 else "SWING GASTO"
	g.text("%d s  ·  %s" % [ceili(web.left), status], rect.position + Vector2(66, 51), 14, VIOLET, true, false, 1)
	g.paint_target.draw_rect(Rect2(rect.position + Vector2(66, 63),
		Vector2((rect.size.x - 82.0) * clampf(web.left / web.duration, 0, 1), 4.0)), PINK)
