extends Node2D
## Embarca a horda viva em carrinhos protegidos com o desenho nativo dos monstros.

const Assets = preload("special_bird_art.gd")
const Flight = preload("turbina_voo.gd")
const START_SECONDS := 10.0
const CAR_SECONDS := 2.0
const MAX_TOTAL := 20.0
const BUILD := .86
const UNLOAD := 1.06
const CART_WIDTH := 161.0
const COUPLER_PITCH := 151.0
const CART_HEIGHT_STEP := 142.0
const FRONT_HOOK := Vector2(71.5,-38.0)
const CHASSIS_PIN := Vector2(-43.0,-22.0)
const WING_HOOK := Vector2(649.0,735.0)
const MINT := Color("#8efce0")
const GOLD := Color("#ffd88c")
const INK := Color("#221725")
const ART_SIZE := Vector2(1536.0, 1024.0)
const CART_PIVOT := Vector2(752.0, 990.0)

enum Phase { FLIGHT, BOARD, TURBO, LAND }
var initial_seconds := START_SECONDS
var copy_style := false
var phase := Phase.FLIGHT
var phase_age := 0.0
var time := 0.0
var flight_time := 0.0
var remaining := 0.0
var allotted := 0.0
var turbo_start := -1.0
var landed_at := -1.0
var gap_seconds := 0.0
var lift_peak := 0.0
var collisions := 0
var exploded := 0
var vacuumed := 0
var soul_count := 0
var body_impact_at := -4.0
var takeoff_at := -4.0
var last_more := -4.0
var more_value := 0
var held_last := false
var source_used := false
var slot_index := 0
var game
var run
var pilot: Node2D
var timer_hud: Node2D
var cart: Texture2D
var carts: Array[Dictionary] = []
var seats: Dictionary = {}
var columns := 1
var vapor: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var loose_souls: Array[Dictionary] = []
var calm_speed := 0.0
var boosted_speed := 0.0
var pilot_pos := Vector2.ZERO
var pilot_mark := Vector2.ZERO


func bind(host, nest: int) -> bool:
	slot_index = nest
	game = host
	run = game.runner
	cart = Assets.texture(Assets.BASE + "turbina/carrinho.webp.bin",true)
	if cart == null or cart.get_size() != ART_SIZE:
		return false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	game.foreground_canvas.add_child(self)
	pilot = Flight.new()
	add_child(pilot)
	if not pilot.configure():
		return false
	pilot.scale = Vector2.ONE * .114
	pilot_pos = normal_pilot_point()
	pilot.position = pilot_pos
	timer_hud = Node2D.new()
	timer_hud.draw.connect(paint_timer)
	game.add_child(timer_hud)
	return true


func activate(copied: bool = false) -> bool:
	if phase != Phase.FLIGHT or (source_used and not copied) or run.dead or run.active_count() <= 0:
		return false
	if not copied:
		source_used = true
	copy_style = copied
	pilot.visible = not copied
	initial_seconds = 7.0 if copied else START_SECONDS
	landed_at = -1.0
	allotted = 0.0
	remaining = 0.0
	calm_speed = run.speed
	boosted_speed = calm_speed
	pilot_mark = pilot_pos + Vector2(31.0, -12.0)
	var ordered: Array = run.members.filter(func(m): return not m.falling)
	ordered.sort_custom(func(a, b): return float(a.x) > float(b.x))
	grow_layout(ordered.size())
	for m in ordered:
		add_rider(m,false)
	phase = Phase.BOARD
	phase_age = 0.0
	game.sound.play("space_energy", -20)
	game.effects.spark(pilot_mark, GOLD, 8)
	return true


static func layout_size(riders: int) -> Vector2i:
	var count := ceili(float(riders)/2.0)
	var width := count if count <= 5 else ceili(sqrt(2.15 * count))
	return Vector2i(count,maxi(1,width))


func grow_layout(required_riders: int) -> void:
	var size := layout_size(required_riders)
	columns = size.y
	while carts.size() < size.x:
		var index := carts.size()
		var bottom := Vector2(cart_x(index), run.FLOOR - 2.0 - float(lane_of(index))*CART_HEIGHT_STEP)
		carts.append({"location":bottom,"lift":0.0,"angle":0.0,"appear":0.0,
			"riders":[],"joined":time if phase==Phase.TURBO else -10.0})


func add_rider(member: Dictionary, during_turbo: bool) -> void:
	var index := seats.size()
	var wagon := index / 2
	var item := {"cart":wagon,"seat":index%2,"index":index,"member":member,
		"original":Vector2(member.x,member.y),"hidden":bool(member.get("agourinho_hidden",false)),
		"joined":time if during_turbo else -10.0}
	seats[int(member.id)] = item
	carts[wagon].riders.append(item)


func board_recruits() -> void:
	if phase != Phase.TURBO:
		return
	var newcomers: Array = run.members.filter(func(m): return not m.falling and not seats.has(int(m.id)))
	if newcomers.is_empty():
		return
	grow_layout(seats.size()+newcomers.size())
	for m in newcomers:
		add_rider(m,true)


func lane_of(index: int) -> int:
	return index / columns


func cart_x(index: int) -> float:
	return run.ANCHOR - 5.0 - float(index % columns) * COUPLER_PITCH + float(lane_of(index)%2)*31.0


func cart_supported(x: float) -> bool:
	return run.has_floor(x - 45.0) and run.has_floor(x) and run.has_floor(x + 43.0)


func train_supported() -> bool:
	for index in carts.size():
		if not cart_supported(cart_x(index)):
			return false
	return true


func normal_pilot_point() -> Vector2:
	var leader: int = run.leader_index()
	if leader < 0:
		return pilot_pos
	var point := Vector2(float(run.members[leader].x) + 54.0 - 96.0*slot_index, float(run.members[leader].y) - 194.0 - 56.0*slot_index)
	var safe_top: Vector2 = to_local(game.to_global(Vector2(0.0, 173.0)))
	point.y = maxf(point.y, safe_top.y + 65.0)
	return point


func add_soul(x: float, y: float) -> void:
	loose_souls.append({"point": Vector2(x, y), "seed": float(loose_souls.size()) * 1.47})


func before_frame(dt: float, lift_hold: bool) -> void:
	time += dt
	phase_age += dt
	if phase == Phase.FLIGHT:
		if boosted_speed > calm_speed and calm_speed > 0.0:
			boosted_speed = move_toward(boosted_speed, calm_speed, dt * 370.0)
			force_speed(boosted_speed)
		return
	if phase == Phase.BOARD and phase_age >= BUILD:
		phase = Phase.TURBO
		phase_age = 0.0
		turbo_start = time
		remaining = initial_seconds
		allotted = initial_seconds
		if not copy_style:
			run.events.append({"type":"turbina_on","bird":"turbina","seconds":initial_seconds})
		game.sound.play("space_boost", -15)
		add_burst(Vector2(carts[0].location), MINT, .42, 57.0)
		for c in carts:
			game.effects.dust(Vector2(c.location), 9, 1.18)
	if phase == Phase.TURBO:
		remaining = maxf(0.0, remaining - dt)
		if remaining <= .0001 and train_supported():
			remaining = 0.0
			phase = Phase.LAND
			phase_age = 0.0
			game.sound.play("space_return", -23)
	if phase == Phase.TURBO and lift_hold and not held_last:
		takeoff_at = time
		game.sound.play("space_dash", -17)
		add_burst(Vector2(carts[0].location) - Vector2(0, 12.0), MINT, .55, 48.0)
	held_last = phase == Phase.TURBO and lift_hold
	solve_carts(dt)
	var want: float = calm_speed
	if phase == Phase.TURBO:
		want *= 1.57
	elif phase == Phase.BOARD:
		want *= lerpf(1.0, 1.34, smoothstep(.25, BUILD, phase_age))
	boosted_speed = move_toward(boosted_speed, want, dt * (480.0 if phase == Phase.TURBO else 285.0))
	force_speed(boosted_speed)
	run.hit_grace = maxf(float(run.hit_grace), dt * 2.2)
	place_members()
	frame_train()
	if phase == Phase.TURBO:
		check_contacts(dt)
		pull_collectibles(dt)
		if not train_supported():
			gap_seconds += dt


func force_speed(value: float) -> void:
	run.cruise_speed = value
	run.speed = value
	run.last_effective_speed = value


func solve_carts(dt: float) -> void:
	for i in carts.size():
		var row: Dictionary = carts[i]
		var column := i % columns
		var lane := lane_of(i)
		var x: float = cart_x(i)
		var ground: float = run.ground_y(x)
		var target := 0.0
		if not cart_supported(x):
			target = 42.0
		if held_last:
			target = maxf(117.0,151.0-float(column)*5.5)
		var old_lift := float(row.lift)
		var response := maxf(4.45,7.7-float(column)*.62)
		row.lift = lerpf(old_lift,target,1.0-exp(-response*dt))
		lift_peak = maxf(lift_peak,float(row.lift))
		var travel := (float(row.lift)-old_lift)/dt
		var recoil := pulse(time-body_impact_at-float(column)*.048-float(lane)*.027,.0,.075,.34)
		var hop := sin(time*19.0-float(i)*1.9)*2.3
		var entry := smoothstep(0.0,.26,time-float(row.joined))
		var entry_pos := Vector2.ZERO
		var entry_angle := .11*(1.0-entry)
		if phase == Phase.BOARD:
			var delay := minf(.30,float(column)*.054+float(lane)*.036)
			entry = smoothstep(delay,.53+delay*.74,phase_age)
			entry_pos = Vector2((float(column)*81.0-91.0)*(1.0-entry),-sin(entry*PI)*34.0)
			entry_angle = -.25*(1.0-entry)
		elif phase == Phase.LAND:
			entry = 1.0-smoothstep(.60,UNLOAD,phase_age-float(column)*.022)
			entry_pos = Vector2(-81.0*(1.0-entry),23.0*(1.0-entry))
			entry_angle = .12*(1.0-entry)
		var center := Vector2(x-11.0*recoil,ground-2.0-float(row.lift)-float(lane)*CART_HEIGHT_STEP+hop-10.0*recoil)
		row.location = center + entry_pos
		row.angle = clampf(-travel*.00035,-.20,.17)+entry_angle-recoil*.15+sin(time*13.0+i*1.7)*.018
		row.appear = entry


static func pulse(value: float, start: float, peak: float, finish: float) -> float:
	return smoothstep(start, peak, value) * (1.0 - smoothstep(peak, finish, value))


func board_fraction(record: Dictionary) -> float:
	var sequence := float(record.index)/float(maxi(1,seats.size()-1))
	if phase == Phase.BOARD:
		var delay := .106 + sequence*.235
		return smoothstep(delay,delay+.48,phase_age)
	if phase == Phase.LAND:
		var delay := .19 + sequence*.18
		return 1.0-smoothstep(delay,delay+.61,phase_age)
	return smoothstep(0.0,.42,time-float(record.joined))


func rider_position(record: Dictionary) -> Vector2:
	var row: Dictionary = carts[int(record.cart)]
	var sit := Vector2(24.0, -19.0) if int(record.seat) == 0 else Vector2(-29.0, -23.0)
	return Vector2(row.location) + sit.rotated(float(row.angle))


func place_members() -> void:
	for m in run.members:
		var id := int(m.id)
		if not seats.has(id):
			continue
		var record: Dictionary = seats[id]
		var amount: float = board_fraction(record)
		if amount <= .001:
			if phase == Phase.LAND:
				m.agourinho_hidden = record.hidden
			continue
		var foot := rider_position(record)
		var ground := Vector2(record.original)
		if phase == Phase.LAND:
			var index: int = int(record.index)
			var landing_x: float = run.slot_x(index)
			ground = Vector2(landing_x, run.ground_y(landing_x))
		var step := ground.lerp(foot, amount)
		step.y -= sin(amount * PI) * (68.0 if phase == Phase.BOARD else 34.0)
		# Keep native walkers out of the paint pass while their seated pose is visible.
		m.agourinho_hidden = true
		m.x = step.x
		m.y = step.y - 28.0 * amount
		m.vy = 0.0
		m.falling = false
		m.glide_left = maxf(float(m.glide_left), .16)


func after_frame(dt: float) -> void:
	if phase != Phase.FLIGHT:
		board_recruits()
		place_members()
		if phase == Phase.LAND and phase_age >= UNLOAD:
			disembark()
	else:
		for soul in loose_souls:
			soul.point.x -= run.speed * dt
	var pull := normal_pilot_point()
	var heat := 0.0
	var pitch := 0.0
	if phase != Phase.FLIGHT:
		var first: Dictionary = carts[0]
		var linked := Vector2(first.location) + Vector2(159, -130)
		var weight := smoothstep(.06, .70, phase_age) if phase == Phase.BOARD else 1.0
		if phase == Phase.LAND:
			weight = 1.0 - smoothstep(.17, UNLOAD, phase_age)
		var recoil := pulse(time - body_impact_at, 0.0, .09, .37)
		pull = pull.lerp(linked + Vector2(-17.0 * recoil, 8.0 * recoil), weight)
		heat = weight
		pitch = float(first.angle) * .48 - .06 * recoil
	pilot_pos = pilot_pos.lerp(pull, 1.0 - exp(-dt * 9.2))
	pilot.position = pilot_pos
	flight_time += dt * (1.0 + .65 * heat)
	pilot.boost_heat = heat
	pilot.boost_pitch = pitch
	if pilot.visible:
		pilot.set_pose(flight_time)
	frame_train()
	update_vapor(dt)
	queue_redraw()
	timer_hud.queue_redraw()


func frame_train() -> void:
	if carts.is_empty():
		return
	var view: Rect2 = game.full_rect()
	var tight := Rect2(view.position+Vector2(22.0,142.0),view.size-Vector2(44.0,174.0))
	var bounds := Rect2(pilot_pos-Vector2(119,70),Vector2(221,151))
	for row in carts:
		if float(row.appear) <= .045:
			continue
		var point := Vector2(row.location)
		var body := Rect2(point-Vector2(97.0,164.0),Vector2(198.0,178.0))
		bounds = bounds.merge(body)
	for m in run.members:
		var foot := Vector2(m.x,m.y)
		bounds = bounds.merge(Rect2(foot-Vector2(38,119),Vector2(82,129)))
	var zoom := minf(float(game.camera_zoom),minf(tight.size.x/bounds.size.x,tight.size.y/bounds.size.y))
	game.camera_zoom = zoom
	var anchor := Vector2(run.ANCHOR,run.FLOOR)
	var origin: Vector2 = game.CAMERA_ANCHOR-anchor*zoom
	var screen_start := origin+bounds.position*zoom
	var screen_end := origin+bounds.end*zoom
	game.camera_sewer_pan = clampf(0.0,tight.position.x-screen_start.x,tight.end.x-screen_end.x)
	game.camera_ground_shift = clampf(float(game.camera_ground_shift),tight.position.y-screen_start.y,tight.end.y-screen_end.y)
	game.configure_layout()


func close() -> void:
	if phase != Phase.FLIGHT:
		disembark()
	hide()
	if is_instance_valid(timer_hud):
		timer_hud.hide()
		timer_hud.queue_free()
	queue_free()


func disembark() -> void:
	for m in run.members:
		if seats.has(int(m.id)):
			m.agourinho_hidden = seats[int(m.id)].hidden
		m.glide_left = 0.0
		m.land_left = .14
		m.vy = 0.0
	for row in carts:
		game.effects.dust(Vector2(row.location), 6, .95)
		add_burst(Vector2(row.location) - Vector2(0, 10), Color("#e4b98a"), .32, 32.0)
	game.sound.play("heavy_land", -20)
	phase = Phase.FLIGHT
	pilot.show()
	copy_style = false
	phase_age = 0.0
	landed_at = time
	held_last = false
	seats.clear()
	carts.clear()


func contacts(box: Rect2, dt: float) -> bool:
	for row in carts:
		var p := Vector2(row.location)
		var chassis := Rect2(p.x - 58.0, p.y - 75.0, 131.0 + run.speed * dt, 76.0)
		if chassis.intersects(box):
			return true
	return false


func check_contacts(dt: float) -> void:
	for entity in run.entities:
		if entity.taken:
			continue
		var kind := str(entity.kind)
		var vehicle := MonsterCatalog.VEHICLES.has(kind)
		if not vehicle and kind not in ["bomb", "air_bomb"]:
			continue
		var hull: Rect2 = HordeCourse.hazard_rect(run, entity)
		hull.position.x -= float(run.world_px)
		if not contacts(hull, dt):
			continue
		body_impact_at = time
		if vehicle:
			entity.tilt = .37
			run.flip_vehicle(entity)
			collisions += 1
			var gain := minf(CAR_SECONDS, MAX_TOTAL - allotted)
			remaining += gain
			allotted += gain
			if gain > 0.0:
				more_value = roundi(gain)
				last_more = time
			add_burst(Vector2(hull.position.x + 29.0, hull.get_center().y + 16.0), MINT, .50, 60.0)
			game.effects.spark(hull.get_center(), MINT, 10)
		else:
			entity.taken = true
			run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken",0)) + 1
			exploded += 1
			var center := hull.get_center()
			run.events.append({"type":"explosion", "x":center.x, "y":center.y})
			add_burst(center, GOLD, .40, 62.0)


func magnet_target(point: Vector2) -> Vector2:
	var target := Vector2.INF
	var distance := 200.0
	for row in carts:
		var position := Vector2(row.location) + Vector2(11.0, -66.0)
		if point.distance_to(position) < distance:
			distance = point.distance_to(position)
			target = position
	return target


func drift_to(point: Vector2, target: Vector2, dt: float, seed_value: float) -> Vector2:
	var distance := point.distance_to(target)
	var curl := sin(time * 14.4 + seed_value) * minf(distance * .15, 19.0)
	return point.move_toward(target + Vector2(0.0, curl), dt * (365.0 + distance * 2.65))


func pull_collectibles(dt: float) -> void:
	for item in run.entities:
		if str(item.kind) != "coin" or item.taken:
			continue
		var point := Vector2(item.x, item.y)
		var target := magnet_target(point)
		if not target.is_finite():
			continue
		if not item.get("turbina_wind", false):
			item.turbina_wind = true
			vacuumed += 1
		var next := drift_to(point, target, dt, float(item.bob))
		item.x = next.x
		item.y = next.y
	for index in range(loose_souls.size() - 1, -1, -1):
		var soul: Dictionary = loose_souls[index]
		soul.point.x -= run.speed * dt
		var target := magnet_target(soul.point)
		if not target.is_finite():
			continue
		soul.point = drift_to(soul.point, target, dt, float(soul.seed))
		if Vector2(soul.point).distance_to(target) > 19.0:
			continue
		run.souls += 1
		soul_count += 1
		run.events.append({"type":"soul", "kind":0, "x":soul.point.x, "y":soul.point.y})
		add_burst(soul.point, Color("#76e9ff"), .28, 21.0)
		loose_souls.remove_at(index)


func add_burst(point: Vector2,color: Color, life: float, spread: float) -> void:
	bursts.append({"point":point,"color":color,"life":life,"total":life,"spread":spread})


func update_vapor(dt: float) -> void:
	for i in range(bursts.size() - 1, -1, -1):
		var b: Dictionary = bursts[i]
		b.life -= dt
		b.point.x -= run.speed * dt * .64
		if b.life <= 0.0:
			bursts.remove_at(i)
	for i in range(vapor.size() - 1, -1, -1):
		var p: Dictionary = vapor[i]
		p.age += dt
		p.point += Vector2(-run.speed * .71 - 43.0, -5.0 + 14.0 * sin(float(p.seed) + p.age * 13.0)) * dt
		if p.age >= .34:
			vapor.remove_at(i)
	if phase != Phase.TURBO or int(time * 60.0 + .01) % 3 != 0:
		return
	for i in carts.size():
		var point := Vector2(carts[i].location) + Vector2(-61.0, -27.0 + 17.0 * sin(time * 18.0 + float(i) * 2.49))
		vapor.append({"point": point, "seed": float(i) * 1.9 + time * 19.0, "age": 0.0})


func cart_transform(row: Dictionary) -> Transform2D:
	var factor := .88 + .12 * float(row.appear)
	var tr := Transform2D(float(row.angle), Vector2(row.location))
	tr.x *= factor
	tr.y *= factor
	return tr


func paint_cable(a: Vector2,b: Vector2,slack: float,alpha: float) -> void:
	if alpha <= .001:
		return
	var points := PackedVector2Array()
	for k in range(15):
		var u := float(k)/14.0
		points.append(a.lerp(b,u)+Vector2(0.0,4.0*u*(1.0-u)*slack))
	draw_polyline(points,Color("#1d1420",alpha),5.15,true)
	draw_polyline(points,Color("#a27a54",alpha),2.8,true)
	draw_polyline(points,Color("#e1bf94",alpha*.81),.93,true)
	for eye in [a,b]:
		draw_circle(eye,4.1,Color(INK,alpha),true,-1.0,true)
		draw_arc(eye,2.7,-.8,TAU-.8,15,Color("#c6a171",alpha),1.4,true)


func paint_coupler(a: Vector2,b: Vector2,alpha: float) -> void:
	if alpha <= .001:
		return
	draw_line(a,b,Color(INK,alpha),7.2,true)
	draw_line(a,b,Color("#795336",alpha),4.5,true)
	var guide := a.lerp(b,.20)
	var end := a.lerp(b,.81)
	var normal := (b-a).normalized().orthogonal()
	draw_line(guide+normal*.7,end+normal*.7,Color("#ce9d69",alpha),2.2,true)
	for eye in [a,b]:
		draw_circle(eye,4.3,Color(INK,alpha),true,-1.0,true)
		draw_circle(eye,2.75,Color("#c39a65",alpha),true,-1.0,true)
		draw_circle(eye,1.08,Color("#4e3734",alpha),true,-1.0,true)


func paint_links(tension: float) -> void:
	var origin: Vector2 = pilot_pos + pilot.point_in_pose(WING_HOOK)*pilot.scale.x
	var first: Dictionary = carts[0]
	var eye := cart_transform(first)*FRONT_HOOK
	if carts.size() <= columns:
		paint_cable(origin,eye,3.5+10.0*(1.0-tension),tension)
	else:
		var fork := origin.lerp(eye,.42)+Vector2(3.0,-18.0)
		paint_cable(origin,fork,3.5,tension)
		for i in range(0,carts.size(),columns):
			var head: Dictionary = carts[i]
			paint_cable(fork,cart_transform(head)*FRONT_HOOK,3.3,tension*float(head.appear))
	for i in range(1,carts.size()):
		if i%columns==0:
			continue
		var next: Dictionary = carts[i-1]
		var row: Dictionary = carts[i]
		paint_coupler(cart_transform(row)*FRONT_HOOK,cart_transform(next)*CHASSIS_PIN,
			minf(float(row.appear),float(next.appear)))


func paint_wind() -> void:
	var origin := Vector2(carts[0].location) + Vector2(50.0,-40.0)
	var speed := clampf((boosted_speed - calm_speed) / maxf(calm_speed * .50, 1.0), .0, 1.0)
	for k in range(13):
		var p := fposmod(time * (1.40 + (k % 3) * .25) + k * .381, 1.0)
		var x := 61.0 - p * (209.0 + columns * 101.0)
		var y := (k - 6) * 10.0 + sin(p * TAU + float(k) * 1.21) * (4.0 + p * 12.0)
		var at := origin + Vector2(x, y)
		var len := (16.0 + (k % 4) * 6.0) * (1.0 + p * .7)
		var opacity := sin(p * PI) * speed * (.22 if k % 3 == 1 else .43)
		draw_line(at,at - Vector2(len, sin(float(k) * 1.15) * 6.0), Color(MINT, opacity), 1.2 + .5 * (k % 2), true)
		if k % 3 == 0:
			draw_line(at, at - Vector2(len * .33,0), Color("#fff0c0",opacity * .90), 1.0, true)
	for p in vapor:
		var age := float(p.age) / .34
		var fade := sin(age * PI) * .54
		var point := Vector2(p.point)
		draw_line(point,point - Vector2(21 + 18 * age, sin(float(p.seed)) * 7.0),Color("#47c2d0",fade * .52),5.0-age*3.4,true)
		draw_line(point,point - Vector2(11+13*age, sin(float(p.seed)) * 4.0),Color(MINT,fade),1.95,true)


func paint_bursts() -> void:
	for burst in bursts:
		var u := 1.0 - float(burst.life) / float(burst.total)
		var size := lerpf(15.0,float(burst.spread),smoothstep(0,1,u))
		var c := Color(burst.color, (1.0 - u) * .74)
		var p := Vector2(burst.point)
		var coil := PackedVector2Array()
		for i in range(28):
			var a := float(i) / 27.0 * TAU
			coil.append(p + Vector2(cos(a)*size, sin(a)*size*.56).rotated(-.14))
		draw_polyline(coil,c,2.0 + (1.0-u)*1.16,true)
		for dot in range(7):
			var angle := float(dot) * 2.39996
			var direction := Vector2.from_angle(angle)
			var tip := p + direction * (size + dot * .84)
			draw_line(tip,tip+direction*(6.0+7.0*u),c,2.3,true)


func draw_cart(row: Dictionary, crop_only: bool = false) -> void:
	var opacity := float(row.appear)
	if opacity <= .001:
		return
	var scale_factor := CART_WIDTH / ART_SIZE.x
	var base := -CART_PIVOT * scale_factor
	var tint := Color(1.0, 1.0, 1.0, opacity)
	draw_set_transform_matrix(cart_transform(row))
	if crop_only:
		var src := Rect2(0, 338, ART_SIZE.x, 457)
		var target := Rect2(base + src.position * scale_factor, src.size * scale_factor)
		draw_texture_rect_region(cart,target,src,tint)
	else:
		draw_texture_rect(cart, Rect2(base, ART_SIZE * scale_factor), false,tint)
		var distance: float = float(run.world_px)
		for axle in [Vector2(403.0,898.0), Vector2(1017.0,899.0)]:
			var hub: Vector2 = base + axle * scale_factor
			var radius := 7.19
			var angle := distance / (radius + 1.3)
			draw_arc(hub,radius,angle-.43,angle+.37,8,Color("#f8c37c",opacity*.69),1.65,true)
			draw_arc(hub,radius-.8,angle+PI,angle+PI+.80,8,Color("#a7836c",opacity*.72),1.4,true)
	draw_set_transform(Vector2.ZERO)


func paint_members(cart_index: int) -> void:
	var row: Dictionary = carts[cart_index]
	var tilt := float(row.angle)
	var riders: Array = row.riders
	for i in range(riders.size()-1,-1,-1):
		var record: Dictionary = riders[i]
		var m: Dictionary = record.member
		if bool(m.falling):
			continue
		var p := board_fraction(record)
		if p <= .0001:
			continue
		var pose_blend := smoothstep(.35,.80,p)
		var kind := int(m.kind)
		var wear: Array = run.cosmetics_for(m,kind)
		var land := pulse(time - body_impact_at,0.0,.09,.35)
		var crouch := clampf(land * .90 + .12 * sin(time * 10.0 + float(record.index)), .0, 1.0)
		if pose_blend < .999:
			var jump_foot := Vector2(m.x, m.y + 28.0 * p)
			game.actor.paint(self,kind,jump_foot,104.0,float(m.run_phase),"jump",time,0.0,
				Color(1,1,1,1.0-pose_blend),false,1.0,true,.18,-78.0,wear)
		if pose_blend > .001:
			game.actor.paint_rider(self,kind,rider_position(record) + Vector2(0,3.0),108.0,
				time + float(record.index)*.15,tilt,wear,Color(1,1,1,pose_blend),
				int(record.seat),"duck" if crouch > .04 else "ride",crouch)


func paint_souls() -> void:
	for soul in loose_souls:
		var p := Vector2(soul.point) + Vector2(0, sin(time * 9.0 + float(soul.seed)) * 5.0)
		var fx := fposmod(time * 12.0 + float(soul.seed), 6.0)
		draw_circle(p, 19.0 + sin(time * 14.0 + float(soul.seed))*3.0,Color("#4fe9ff",.115),true,-1.0,true)
		var frame: Texture2D = game.art.soul_frames[int(fx)]
		draw_texture_rect(frame,Rect2(p-Vector2(25,25),Vector2(50,50)),false)


func _draw() -> void:
	if not is_instance_valid(game) or cart == null:
		return
	paint_souls()
	paint_bursts()
	if phase == Phase.FLIGHT or carts.is_empty():
		return
	if phase == Phase.BOARD:
		var flash := pulse(phase_age, .0, .11, .39)
		draw_arc(pilot_mark, lerpf(16.0,45.0,smoothstep(.0,.39,phase_age)), -.3, TAU-.3, 35,
			Color(GOLD,flash * .80),2.4,true)
		draw_arc(pilot_mark, lerpf(9.0,27.0,smoothstep(.0,.39,phase_age)), .21, TAU+.21, 31,
			Color(MINT,flash * .62),2.0,true)
	if phase == Phase.TURBO:
		paint_wind()
	var front: Dictionary = carts[0]
	var tension := smoothstep(.3,.70,phase_age) if phase == Phase.BOARD else 1.0
	if phase == Phase.LAND:
		tension = 1.0 - smoothstep(.39,UNLOAD,phase_age)
	paint_links(tension)
	for i in range(carts.size()-1,-1,-1):
		draw_cart(carts[i])
		paint_members(i)
		draw_cart(carts[i],true)
	var word_age := time - last_more
	if word_age >= 0 and word_age < 1.36:
		var opacity := smoothstep(.0,.13,word_age) * (1.0 - smoothstep(.90,1.36,word_age))
		world_label("+%d s" % more_value, Vector2(front.location) + Vector2(29,-137-29*word_age),27,Color(GOLD,opacity))


func world_label(value: String, pos: Vector2, size: int, color: Color) -> void:
	var font: Font = game.art.body_font
	var align := pos - Vector2(font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.50,0)
	draw_string_outline(font,align,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(INK,color.a))
	draw_string(font,align,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)


func paint_timer() -> void:
	if phase not in [Phase.TURBO,Phase.LAND]:
		return
	var rect := Rect2(838,21,282,65)
	var alpha := 1.0 if phase == Phase.TURBO else 1.0 - smoothstep(.08,.60,phase_age)
	var more := pulse(time-last_more,.0,.18,.77)
	var accent := MINT.lerp(GOLD,more)
	var canvas := timer_hud
	canvas.draw_rect(rect,Color("#1b1329",alpha*.96),true)
	canvas.draw_rect(rect,Color("#5b3b51",alpha),false,2)
	canvas.draw_rect(rect.grow(-3),Color(accent,alpha*.76),false,1.6)
	var body: Font = game.art.body_font
	canvas.draw_string(body,rect.position+Vector2(15,23),"TURBO",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color(accent,alpha))
	var label := "%02d s" % ceili(remaining)
	var span := body.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	canvas.draw_string(body,Vector2(rect.end.x-span-16,rect.position.y+27),label,
		HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("#fff2d4",alpha))
	var track := Rect2(rect.position+Vector2(15,43),Vector2(rect.size.x-30,8))
	canvas.draw_rect(track,Color("#46334b",alpha),true)
	track.size.x *= clampf(remaining / maxf(allotted,1.0),0.0,1.0)
	canvas.draw_rect(track,Color(accent,alpha),true)
