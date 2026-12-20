extends RefCounted

const Bird = preload("bird_art.gd")
const Ink = preload("bill_cofre_arte.gd")
const PACT_LANDSCAPE := preload("res://assets/art/bird_powers/bill/pacto.webp")
const ANGRY := preload("res://assets/art/bird_powers/bill/raiva.webp")
const PACT_TIME := 8.0
const ENTRY_TIME := 7.35
const DASH_START := 1.03
const DASH_END := 1.99
const DASH_TIME := 3.1
const GOLD := Color("ffdf88")
const PURPLE := Color("cf83ff")

var run: HordeRun
var slot
var mode := ""
var age := 0.0
var sealed := 0
var pact_items: Array[Dictionary] = []
var dash_previous := 0.0
var dash_members := 0

func bind(course: HordeRun, owner_slot) -> void:
	run = course
	slot = owner_slot

func active() -> bool:
	return not mode.is_empty()

func start_pact() -> bool:
	var lead := run.leader_index()
	if lead < 0: return false
	var head := float(run.members[lead].x)
	var first := seal_site(head + maxf(475.0, run.speed * 1.40), 142.0)
	var second := seal_site(head + maxf(975.0, run.speed * 3.25), 171.0)
	if is_inf(first.x) or is_inf(second.x) or second.x - first.x < 245.0: return false
	mode = "pacto"
	age = 0.0
	sealed = 0
	for centre in [first, second]:
		pact_items.append(run.add_entity("bill_selo", centre.x, centre.y, 0, 88.0, true))
		for i in range(4):
			var x: float = centre.x - 154.0 + i * 103.0
			var y: float = centre.y + 30.0 + absf(float(i) - 1.5) * 23.0
			if not HordeCourse.coin_clear(run, Vector2(run.world_px + x, y), false): continue
			pact_items.append(run.add_entity("coin", x, y, 0, 49.0, true))
	return true

func seal_site(x: float, height: float) -> Vector2:
	for i in range(7):
		var point := x + i * 50.0
		if run.has_floor(point) and run.civilian_floor_safe(point, 33.0) and run.safe_world_position(run.world_px + point):
			var at := Vector2(point, run.ground_y(point) - height)
			if HordeCourse.coin_clear(run, at + Vector2(run.world_px, 0.0), false):
				return at
	return Vector2(INF, INF)

func start_dash() -> void:
	mode = "investida"
	age = 0.0
	dash_previous = float(run.view_left) - 145.0
	dash_members = run.recruits

func start_entry() -> void:
	mode = "entrada"
	age = 0.0

func step(g, dt: float) -> void:
	if not active(): return
	if run.dead:
		finish(g, false)
		return
	age += dt
	var on_road: bool = not (run.sky.active or run.space.active or run.sewer.active or run.inside_tunnel())
	match mode:
		"pacto":
			for event in run.events:
				if event.type == "bill_selo":
					sealed += 1
					g.sound.play("ritual_fill", -14)
					g.effects.ring(Vector2(event.x, event.y), PURPLE)
			if age >= PACT_TIME or not on_road: finish(g, true)
		"investida":
			if not on_road or age >= DASH_TIME:
				finish(g, true)
			elif age >= DASH_START and dash_previous < float(run.view_right) + 292.0:
				var x := dash_point().x
				if x > dash_previous:
					sweep(g, dash_previous, x)
					dash_previous = x
		"entrada":
			if age >= ENTRY_TIME or not on_road or run.area() != MonsterCatalog.VALE_ANOMALIAS:
				finish(g, false)

func finish(g, settle: bool) -> void:
	var last := mode
	mode = ""
	for item in pact_items:
		item.taken = true
	pact_items.clear()
	if not settle: return
	if last == "pacto":
		for _index in range(sealed):
			run.add_member(run.recruit_kind())
		if sealed > 0:
			g.show_toast("+%d NA HORDA" % sealed, 1.85)
	elif last == "investida" and run.recruits > dash_members:
		g.show_toast("+%d REFORÇOS" % (run.recruits - dash_members), 1.6)

func sweep(g, left: float, right: float) -> void:
	for object in run.entities:
		if object.taken or float(object.x) < left - 81.0 or float(object.x) > right + 124.0: continue
		if MonsterCatalog.VEHICLES.has(object.kind):
			run.flip_vehicle(object)
		elif object.kind in ["civilian", "soldier", "police"]:
			object.bill_reward = true
			run.complete_capture(object)
		elif object.kind in ["crate", "bomb", "spikes", "bullet", "air_bomb", "helicopter"]:
			object.taken = true
			var point := Vector2(object.x, object.y - 40.0)
			g.effects.spark(point, GOLD, 13)
			g.effects.dust(Vector2(object.x, run.ground_y(object.x)), 7, 0.85)
			g.sound.play("smash", -15)
			g.shake = maxf(g.shake, 4.1)

func dash_point() -> Vector2:
	var p := smoothstep(DASH_START, DASH_END, age)
	var x := lerpf(float(run.view_left) - 142.0, float(run.view_right) + 295.0, p)
	return Vector2(x, HordeRun.FLOOR - 182.0 + sin(PI * p) * 21.0)

func replaces_bird() -> bool:
	return mode in ["investida", "entrada"]

func paint_background(g) -> void:
	if mode != "pacto": return
	var c: Node2D = g.paint_target
	var view: Rect2 = g.scenery.view_rect()
	var strength := smoothstep(0.0, 0.48, age) * (1.0 - smoothstep(PACT_TIME - 0.46, PACT_TIME, age))
	var h := HordeRun.FLOOR - view.position.y + 20.0
	if h <= 0.0: return
	var raw := PACT_LANDSCAPE.get_size()
	var src := Rect2(0, 0, raw.x, raw.y * 0.718)
	var width := maxf(view.size.x * 1.16, h * src.size.x / src.size.y)
	var shift := fposmod(float(run.world_px) * 0.14, width)
	var x0 := floori((view.position.x + shift) / width)
	var x1 := ceili((view.end.x + shift) / width)
	for tile in range(x0, x1 + 1):
		var bounds := Rect2(tile * width - shift, view.position.y, width + 1.0, h)
		if posmod(tile, 2) == 1:
			c.draw_set_transform(Vector2(bounds.end.x, bounds.position.y), 0.0, Vector2(-1, 1))
			c.draw_texture_rect_region(PACT_LANDSCAPE, Rect2(Vector2.ZERO, bounds.size), src, Color(Color.WHITE, strength))
			c.draw_set_transform(Vector2.ZERO)
		else:
			c.draw_texture_rect_region(PACT_LANDSCAPE, bounds, src, Color(Color.WHITE, strength))

func paint(g) -> void:
	match mode:
		"pacto":
			g.text("PACTO DO OLHO   %d/2" % sealed, caption(g, 218.0), 25, GOLD, true, true, 5)
			if age < 2.2:
				g.text("Salte nos selos", caption(g, 248.0), 17, Color("e6bfff"), true, true, 3)
		"investida": paint_dash(g)
		"entrada": paint_entry(g)

func caption(g, height: float) -> Vector2:
	var view: Rect2 = g.scenery.view_rect()
	return Vector2(view.get_center().x + view.size.x * 0.08, view.position.y + height)

func paint_dash(g) -> void:
	var c: Node2D = g.paint_target
	if age < DASH_START:
		var grow := smoothstep(0.0, 0.75, age)
		var pivot := Vector2(lerpf(float(slot.point.x), float(run.view_left) + 275.0, grow), HordeRun.FLOOR - lerpf(161.0, 230.0, grow))
		Bird.paint_bill(c, pivot, lerpf(89.0, 412.0, grow), slot.clock)
		g.text("A preferência é minha. Os passageiros também.", caption(g, 181.0), 23, GOLD, true, true, 4)
	elif age < DASH_END + 0.02:
		var pos := dash_point()
		for i in range(13):
			var rise := 42.0 + i * 6.5
			var y := pos.y - rise + 9.0 * sin(age * 32.0 + i)
			c.draw_line(Vector2(pos.x - (240.0 + i * 20), y + 28.0), Vector2(pos.x + 84, y), Color(GOLD, 0.64 - i * 0.026), 1.5 + 2.0 * (i % 3), true)
		Bird.paint_bill(c, pos, 341.0, slot.clock)
		Ink.burst_lines(c, pos + Vector2(70.0, 30.0), 0.18, 0.8)
	else:
		Bird.paint_bill(c, slot.point, 89.0, slot.clock)

func paint_entry(g) -> void:
	var c: Node2D = g.paint_target
	var view: Rect2 = g.scenery.view_rect()
	var p := smoothstep(0.0, 1.37, age)
	var exit := smoothstep(6.5, ENTRY_TIME, age)
	var anger := smoothstep(2.9, 3.45, age) * (1.0 - smoothstep(5.02, 5.84, age))
	var x := lerpf(view.end.x + 113.0, view.get_center().x + view.size.x * 0.083, p) + exit * view.size.x * 0.55
	var pos := Vector2(x, HordeRun.FLOOR - 236.0 + 12.0 * sin(age * 4.33))
	var flash := sin(PI * smoothstep(0.0, 1.22, age))
	Ink.burst_lines(c, pos, 0.2, flash)
	for i in range(17):
		var t := fposmod(age * 0.28 + float(i) * 0.171, 1.0)
		var haze := pos + Vector2((float(i % 8) - 3.4) * 34.0 - t * 65.0, 42.0 + float(i / 7) * 12.0 - t * 39.0)
		c.draw_circle(haze, 26.0 + t * 36.0, Color(0.61, 0.16, 0.34, anger * 0.11 * sin(PI * t)), true, -1.0, true)
	var shade := Color(Color.WHITE, (1.0 - anger) * (1.0 - exit))
	Bird.paint_bill(c, pos, 179.0, slot.clock, shade)
	if anger > 0.0:
		var size := ANGRY.get_size() * (177.0 / ANGRY.get_height())
		var shake := Vector2(sin(age * 61.0) * 4.0, cos(age * 48.0) * 2.0) * anger
		c.draw_texture_rect(ANGRY, Rect2(pos + shake - size * 0.5, size), false, Color(Color.WHITE, anger))
	if age > 1.15 and age < 3.2:
		g.text("Copia, mas não faz igual, né?", pos - Vector2(0, 108.0), 23, GOLD, true, true, 5)

static func paint_seal(c: Node2D, centre: Vector2, clock: float) -> void:
	var pulse := 1.0 + sin(clock * 7.0) * 0.07
	c.draw_circle(centre, 63.0 * pulse, Color(PURPLE, 0.08), true, -1.0, true)
	var triangle := PackedVector2Array()
	for corner in range(3):
		triangle.append(centre + Vector2.from_angle(-PI * 0.5 + float(corner) * TAU / 3.0) * 57.0 * pulse)
	c.draw_colored_polygon(triangle, Color("341d55"))
	triangle.append(triangle[0])
	c.draw_polyline(triangle, Color("8050c9"), 9.0, true)
	c.draw_polyline(triangle, Color("f2cbff"), 2.8, true)
	c.draw_colored_polygon(Ink.ellipse(centre + Vector2(0, 4.0), Vector2(17.0, 10.0)), GOLD)
	c.draw_colored_polygon(Ink.ellipse(centre + Vector2(0, 4.0), Vector2(3.0, 9.0)), Color("291239"))
