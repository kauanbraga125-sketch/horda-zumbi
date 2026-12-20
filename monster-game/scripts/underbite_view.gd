extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")

const Rules := preload("res://scripts/underbite.gd")
const CELL := Vector2i(416, 196)
const ORIGIN := Vector2(302, 173)
const FRAMES := 24
const SCALE := 0.86
const STRIDE_PX := 284.0
const AMBER := Color("ffc578")
const SAND := Color("d49a58")
const INK := Color("291b27")

var atlas: ImageTexture
var exit_offsets: Array = []
var earth := preload("res://scripts/underbite_earth.gd").new()
var bite := preload("res://scripts/underbite_bite.gd").new()
var coins: Array[Dictionary] = []
var last_coin_stamp := -1

func _init() -> void:
	var source := Image.new()
	if source.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/underbite/poses.webp")) == OK:
		atlas = ImageTexture.create_from_image(source)
	var metadata = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/underbite/poses.json"))
	if metadata is Dictionary: exit_offsets = metadata.get("exit_offsets", [])

func mix(run) -> float:
	if atlas == null: return 0.0
	if run.underbite.transforming(run): return smoothstep(0.36, 0.66, run.transform_progress())
	return 1.0 if run.underbite.busy() else smoothstep(0.0, 0.22, run.underbite.left)

static func cell(index: int) -> Rect2:
	return Rect2(Vector2(Vector2i(index % 8, floori(float(index) / 8.0)) * CELL), Vector2(CELL))

func sprite(c: Node2D, index: int, at: Vector2, tint: Color, pitch := 0.0) -> void:
	if atlas == null: return
	c.draw_set_transform(at, pitch)
	ForegroundOutline.region(c, atlas, Rect2(-ORIGIN * SCALE, Vector2(CELL) * SCALE), cell(index), tint)
	c.draw_set_transform(Vector2.ZERO)

func paint_member(g, member: Dictionary, foot: Vector2, tint: Color) -> void:
	var run = g.runner
	var power: Rules = run.underbite
	var c: Node2D = g.paint_target
	var path: Dictionary = power.journeys.get(int(member.id), {})
	if not path.is_empty() and float(run.elapsed) >= float(path.start):
		var age := float(run.elapsed) - float(path.start)
		var reveal := Rules.DIVE_TIME + float(path.travel)
		if age < Rules.DIVE_TIME:
			var frame := mini(FRAMES - 1, floori(age / Rules.DIVE_TIME * FRAMES))
			sprite(c, FRAMES + frame, foot, tint)
		elif age >= reveal:
			var attacks: bool = int(member.id) == int(power.route.leader) and not power.route.vehicle.is_empty()
			var beat := (age - reveal) / Rules.BITE_TIME if attacks else 0.0
			if attacks and beat >= 0.16:
				if beat < 0.94:
					bite.paint(g, foot, beat, power.route.vehicle, tint)
				else:
					sprite(c, 0, foot, tint)
				return
			var timeline := beat * 2.26 if attacks else (age - reveal) / Rules.RISE_TIME
			var frame := mini(FRAMES - 1, floori(timeline * FRAMES))
			var shift := float(exit_offsets[frame]) * SCALE if frame < exit_offsets.size() else 0.0
			var at := Vector2(float(power.route.exit) - float(run.world_px) + shift, foot.y)
			sprite(c, FRAMES * 2 + frame, at, tint)
		return
	if power.transforming(run):
		sprite(c, 0, foot, tint)
		return
	var distance := float(run.world_px) + foot.x - float(member.get("underbite_stride_origin", int(member.id) * 37.0))
	var frame := floori(fposmod(distance, STRIDE_PX) / STRIDE_PX * FRAMES)
	var altitude := float(member.get("surface_y", foot.y)) - foot.y
	var shadow := Vector2(foot.x - 72.0, float(member.get("surface_y", foot.y)) + 3.0)
	c.draw_set_transform(shadow, 0, Vector2(131.0 - clampf(altitude * 0.4, 0, 73.0), 8.0))
	c.draw_circle(Vector2.ZERO, 1.0, Color(0.04, 0.018, 0.04, 0.42 - clampf(altitude * 0.002, 0, 0.31)), true, -1, true)
	c.draw_set_transform(Vector2.ZERO)
	if altitude > 6.0:
		var pitch := clampf(float(member.vy) / 2300.0, -0.27, 0.23)
		sprite(c, 8 if float(member.vy) < -145.0 else 0, foot, tint, pitch)
	else:
		var left := float(run.ground_y(foot.x - 27.0))
		var right := float(run.ground_y(foot.x + 27.0))
		sprite(c, frame, foot, tint, clampf(atan2(right - left, 54.0), -0.18, 0.18))

func reset_effects() -> void:
	earth.reset()
	coins.clear()
	last_coin_stamp = -1

func note(run, point: Vector2, strength: float) -> void:
	earth.note(run, point, strength)

func note_coin(run, point: Vector2, sink: Vector2, stamp: int) -> bool:
	var offset := Vector2(float(run.world_px), 0)
	coins.append({"from": point + offset, "sink": sink + offset, "time": float(run.elapsed)})
	if coins.size() > 24: coins.pop_front()
	if stamp == last_coin_stamp: return false
	last_coin_stamp = stamp
	return true

func paint_road(g) -> void:
	earth.paint_road(g)

func paint_debris(g) -> void:
	earth.paint_debris(g)
	var run = g.runner
	var offset := Vector2(float(run.world_px), 0)
	for i in range(coins.size() - 1, -1, -1):
		var record := coins[i]
		var p := (float(run.elapsed) - float(record.time)) / 0.53
		if p >= 1.0 or p < 0.0:
			coins.remove_at(i)
			continue
		var from: Vector2 = record.from - offset
		var sink: Vector2 = record.sink - offset - Vector2(0, 13)
		var at := from.lerp(sink, smoothstep(0.04, 0.98, p)) - Vector2(0, sin(PI * p) * 22.0)
		var opacity := 1.0 - smoothstep(0.84, 1.0, p)
		earth.cloud(g.paint_target, at, Vector2(53, 52), Color(AMBER, opacity * 0.58))
		g.floating_item(1, at, lerpf(31.0, 14.0, p), Color(Color.WHITE, opacity))
		for x in range(4):
			var trailing := clampf(p - 0.065 * (x + 1), 0.0, 1.0)
			var dot := from.lerp(sink, smoothstep(0.04, 0.98, trailing)) - Vector2(0, sin(PI * trailing) * 22.0)
			g.paint_target.draw_circle(dot, 2.1 - x * 0.23, Color(AMBER, opacity * (1.0 - x * 0.16)), true, -1, true)

func icon(c: Node2D, point: Vector2, radius: float, alpha: float = 1.0) -> void:
	c.draw_circle(point, radius, Color(INK, alpha * 0.94), true, -1, true)
	c.draw_arc(point, radius, 0.0, TAU, 36, Color(AMBER, alpha * 0.90), 2.3, true)
	if atlas == null: return
	var source := cell(0)
	source.position += Vector2(278, 101)
	source.size = Vector2(79, 69)
	var size := radius * 1.56
	c.draw_texture_rect_region(atlas, Rect2(point - Vector2(0.5, 0.43) * size, Vector2(size, size * 0.87)),
		source, Color(Color.WHITE, alpha))

func pickup(g, point: Vector2, floor_y: float) -> void:
	icon(g.paint_target, point, 37.0)
	earth.ridge(g.paint_target, Vector2(point.x, floor_y - 1.0), 106.0, 15.0, float(g.ui_time), Color(0.93, 0.83, 0.80, 0.94))

func paint_cast(g) -> void:
	var run = g.runner
	if not run.underbite.transforming(run): return
	var lead: int = run.leader_index()
	if lead < 0: return
	var p: float = run.transform_progress()
	var member: Dictionary = run.members[lead]
	var c: Node2D = g.paint_target
	var from: Vector2 = run.underbite.pickup_world - Vector2(float(run.world_px), 0.0)
	var end := Vector2(member.x, float(member.y) - 55.0)
	icon(c, from.lerp(end, smoothstep(0.0, 0.48, p)), lerpf(36.0, 63.0, p), 1.0 - smoothstep(0.4, 0.69, p))
	for m: Dictionary in run.members:
		if m.falling: continue
		var at := Vector2(m.x, m.y)
		var flash := sin(clampf((p - 0.25) / 0.75, 0.0, 1.0) * PI)
		earth.ridge(c, at, lerpf(65.0, 158.0, p), 17.0 + sin(PI * p) * 24.0, float(run.elapsed), Color(0.98, 0.83, 0.76, flash))
		for i in range(5):
			var angle := p * TAU + i * TAU / 5.0
			var dust := at + Vector2(cos(angle) * (54.0 + p * 38.0), -14.0 - absf(sin(angle)) * 77.0 * p)
			c.draw_circle(dust, 3.5 + i * 0.9, Color(AMBER, flash * 0.82), true, -1, true)

func hud(g, rect: Rect2) -> void:
	var power: Rules = g.runner.underbite
	var ready: bool = power.available(g.runner)
	g.home_menu.slab(g, rect, Color("3e2a35"), AMBER if ready else SAND, 12, 2)
	icon(g.paint_target, rect.position + Vector2(35, 37), 23.0)
	g.text(MonsterCatalog.UNDERBITE_NAME, rect.position + Vector2(67, 29), 20, AMBER, true, false, 2)
	var state := "%d s" % ceili(power.left)
	if power.busy():
		var action_name := "FUGA PROFUNDA" if power.route.rescue else ("MORDIDA" if power.bite_progress(g.runner) >= 0.0 else "ESCAVANDO")
		state += "  ·  " + action_name
	g.text(state, rect.position + Vector2(67, 54), 14, g.CREAM, true, false, 1)
	if ready:
		var action := Rect2(rect.end - Vector2(100, 67), Vector2(88, 53))
		g.home_menu.slab(g, action, Color("785036"), AMBER, 8, 2)
		g.home_menu.label(g, "ESCAVAR", action.get_center() + Vector2(0, 6), 15, g.CREAM)
	g.paint_target.draw_rect(Rect2(rect.position + Vector2(67, 65),
		Vector2((rect.size.x - 84.0) * clampf(power.left / power.duration, 0.0, 1.0), 3.5)), AMBER)
	g.home_menu.register(g, rect, "underbite_dig")
