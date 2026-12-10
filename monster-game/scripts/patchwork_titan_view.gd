extends RefCounted

const Rig = preload("res://scripts/patchwork_titan_rig.gd")
const Rules = preload("res://scripts/patchwork_titan.gd")
const PINK := Color("ff47d2")
const LILAC := Color("bf9aff")
const AMBER := Color("ffc17a")
const WHITE := Color("fff0ff")
const INK := Color("211428")
const MARK_TIME := 0.68

var rig := Rig.new()
var glow := GradientTexture2D.new()
var marks: Array[Dictionary] = []

func _init() -> void:
	glow.width = 64
	glow.height = 64
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.50, 0.50)
	glow.fill_to = Vector2(1.0, 0.50)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(Color.WHITE, 0.38), Color(Color.WHITE, 0)])

func reset() -> void:
	marks.clear()

func note_step(run, point: Vector2, strong: bool) -> void:
	while not marks.is_empty() and float(run.elapsed) - float(marks[0].at) >= MARK_TIME:
		marks.pop_front()
	if marks.size() >= 7:
		marks.pop_front()
	marks.append({"world": point + Vector2(float(run.world_px), 0), "at": float(run.elapsed), "strong": strong})

func mix(run) -> float:
	if run.titan.transforming(run):
		return smoothstep(0.36, 0.67, run.transform_progress())
	if run.titan.active():
		return 1.0
	return 1.0 - smoothstep(0.0, 0.35, float(run.elapsed) - float(run.titan.ended_at))

func halo(canvas: Node2D, at: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_texture_rect(glow, Rect2(at - size * 0.5, size), false, color)

func orbit(canvas: Node2D, at: Vector2, radius: float, turn: float, color: Color) -> void:
	canvas.draw_set_transform(at, 0.0, Vector2(1.0, 0.24))
	canvas.draw_arc(Vector2.ZERO, radius, turn, turn + TAU, 32, Color(color, color.a * 0.22), 6.0, true)
	canvas.draw_arc(Vector2.ZERO, radius, turn, turn + 3.8, 26, color, 2.1, true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func icon(g, point: Vector2, height: float, alpha := 1.0) -> void:
	var c: Node2D = g.paint_target
	halo(c, point, Vector2.ONE * height * 1.4, Color(LILAC, alpha * 0.47))
	rig.part(c, Rig.HEAD, point, Vector2(1.06, 1.0) * height * 0.84, Vector2(0.50, 0.51),
		0.045 * sin(float(g.ui_time) * 3.2), Color(WHITE, alpha))

func pickup(g, point: Vector2, floor_y: float) -> void:
	orbit(g.paint_target, Vector2(point.x, floor_y - 2.0), 44.0, g.ui_time * 1.5, Color(PINK, 0.68))
	icon(g, point - Vector2(0.0, 13.0), 110.0)

func portrait(g, at: Vector2) -> void:
	rig.part(g.paint_target, Rig.HEAD, at, Vector2(47.0, 44.0), Vector2(0.50, 0.51), 0.0, Color.WHITE)

func market_pose(g, point: Vector2, height: float, level: int) -> void:
	var canvas: Node2D = g.paint_target
	var foot := point + Vector2(height * 0.14, height * 0.42)
	var unit := height * 0.96 / Rig.HEIGHT
	var pose := Rig.sample(foot, float(g.ui_time) * 14.0, 0.0, 0.0, true, unit)
	halo(canvas, foot, Vector2(height * 1.13, height * 0.17), Color(LILAC, 0.38))
	rig.paint(canvas, pose, 1.0, 0.0)
	for i in range(mini(2, level - 1)):
		var color := PINK if i == 0 else LILAC
		halo(canvas, pose.eyes[i], Vector2.ONE * height * 0.26, Color(color, 0.62))

func paint_cast(g) -> void:
	var run = g.runner
	var leader: int = run.leader_index()
	if not run.titan.transforming(run) or leader < 0:
		return
	var c: Node2D = g.paint_target
	var t: float = run.transform_progress()
	var foot := Vector2(run.members[leader].x, run.members[leader].y)
	var spark_point := foot + Vector2(9, -190.0)
	var source: Vector2 = run.titan.pickup_world - Vector2(float(run.world_px), 0.0)
	var seal := source.lerp(spark_point, smoothstep(0.0, 0.38, t))
	var dissolve := 1.0 - smoothstep(0.42, 0.64, t)
	icon(g, seal, lerpf(102.0, 165.0, t), dissolve)
	var charge := smoothstep(0.16, 0.39, t) * (1.0 - smoothstep(0.63, 0.92, t))
	halo(c, spark_point, Vector2(263, 293), Color(PINK, charge * 0.37))
	orbit(c, foot - Vector2(0, 3), 64.0 + t * 112.0, -t * 9.0, Color(LILAC, charge * 0.90))
	for i in range(mini(7, run.members.size())):
		var member: Dictionary = run.members[i]
		if member.falling:
			continue
		var from := Vector2(member.x, member.y - 58.0)
		var trail := PackedVector2Array()
		for k in range(11):
			var step := k / 10.0
			var curve := Vector2(1, -0.42) * sin(PI * step) * cos(t * 29.0 + i * 2.1 + step * 5.0) * 24.0
			trail.append(from.lerp(spark_point, step) + curve)
		c.draw_polyline(trail, Color(PINK, charge * 0.24), 8.0, true)
		c.draw_polyline(trail, Color(LILAC, charge * 0.82), 2.0, true)
		c.draw_circle(trail[clampi(roundi(t * 16.0), 0, 10)], 2.4, Color(WHITE, charge), true, -1.0, true)

func paint_road(g) -> void:
	var c: Node2D = g.paint_target
	var run = g.runner
	for mark in marks:
		var age := (float(run.elapsed) - float(mark.at)) / MARK_TIME
		if age >= 1.0:
			continue
		var at: Vector2 = mark.world - Vector2(float(run.world_px), 0.0)
		var fade := 1.0 - smoothstep(0.04, 1.0, age)
		var strong := bool(mark.strong)
		var span := (86.0 if strong else 45.0) + age * (94.0 if strong else 39.0)
		var line := PackedVector2Array([Vector2(-span, 3), Vector2(-span * 0.6, 2), Vector2(-span * 0.37, -2),
			Vector2(-span * 0.17, 2.2), Vector2(0, -0.8), Vector2(span * 0.24, 2), Vector2(span * 0.41, -2), Vector2(span, 2.3)])
		for i in range(line.size()):
			line[i] += at
		halo(c, at, Vector2(2.3 * span, 19.0 if strong else 9.0), Color(PINK, fade * (0.64 if strong else 0.31)))
		c.draw_polyline(line, Color(LILAC, fade * (0.85 if strong else 0.39)), 2.6 if strong else 1.3, true)

func paint(g, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var run = g.runner
	var c: Node2D = g.paint_target
	var leader: int = run.leader_index()
	if leader < 0:
		return
	var pose: Rig.Pose = run.titan.pose
	var spread := 0.0
	if run.titan.transforming(run):
		var p: float = run.transform_progress()
		spread = 1.0 - smoothstep(0.38, 0.79, p)
		pose = Rules.member_pose(run, run.members[leader], lerpf(0.65, 1.0, smoothstep(0.40, 0.86, p)))
	elif pose == null:
		pose = Rules.member_pose(run, run.members[leader])
	var surface := float(run.members[leader].get("surface_y", run.ground_y(pose.foot.x)))
	if run.has_floor(pose.foot.x) or int(run.members[leader].roof_id) >= 0:
		halo(c, Vector2(pose.foot.x, surface + 1.5), Vector2(207, 17) * pose.unit, Color(INK, 0.74 * alpha))
	var excited := 1.0 - smoothstep(0.0, 0.28, float(run.elapsed) - float(run.titan.guard_at))
	rig.paint(c, pose, alpha, excited * 0.74, spread)
	for beam in run.titan.beams:
		paint_laser(c, beam, float(run.elapsed), alpha, float(run.titan.heat_rate()))
	for heat in run.titan.heated.values():
		paint_heat(g, heat)

func paint_laser(canvas: Node2D, beam: Dictionary, clock: float, alpha: float, strength: float) -> void:
	var near := int(beam.lens) == 0
	var color := PINK if near else LILAC
	var start: Vector2 = beam.origin
	var finish: Vector2 = beam.end
	var pulse := (0.94 + 0.06 * sin(clock * 32.0 + int(beam.lens) * 2.6)) * alpha
	var width := 1.0 + (strength - 1.0) * 0.31
	halo(canvas, start, Vector2(94, 80) * width, Color(color, 0.54 * pulse))
	canvas.draw_line(start, finish, Color(color, pulse * 0.13), 19.0 * width, true)
	canvas.draw_line(start, finish, Color(color, pulse * 0.34), 9.1 * width, true)
	canvas.draw_line(start, finish, Color(color, pulse * 0.96), 4.25 * width, true)
	canvas.draw_line(start, finish, Color(WHITE, pulse * 0.95), 1.65 * width, true)
	canvas.draw_circle(start, 4.8 * width, Color(WHITE, pulse), true, -1.0, true)
	if not bool(beam.target) and not bool(beam.road):
		return
	var hit := bool(beam.target)
	halo(canvas, finish, Vector2(69, 56) if hit else Vector2(104, 32), Color(color, 0.85 * pulse))
	var scatter := 6 if hit else 3
	for i in range(scatter):
		var phase := fposmod(clock * (3.4 + i * 0.31) + i * 0.63, 1.0)
		var axis := Vector2.from_angle(-PI * 0.95 + i * 2.81 / float(scatter - 1))
		var point := finish + axis * (11.0 + 31.0 * phase) + Vector2(-9.0 * phase, 8.0 * phase * phase)
		var fade := (1.0 - phase) * pulse
		canvas.draw_line(point - axis * (4.0 + 4.0 * fade), point, Color(AMBER.lerp(color, 0.40), fade), 1.9, true)
		canvas.draw_circle(point, 1.45, Color(WHITE, fade), true, -1.0, true)

func paint_heat(g, heat: Dictionary) -> void:
	var entity: Dictionary = heat.entity
	if entity.taken or float(heat.amount) < 0.07:
		return
	var c: Node2D = g.paint_target
	var r = g.runner
	var rect := HordeCourse.hazard_rect(r, entity)
	rect.position.x -= float(r.world_px)
	var amount := clampf(float(heat.amount), 0.0, 1.0)
	var color := PINK.lerp(AMBER, amount)
	var at := Vector2(rect.get_center().x, rect.position.y - 16.0)
	var width := clampf(rect.size.x * 0.56, 41.0, 87.0)
	halo(c, rect.get_center(), rect.size * Vector2(0.84, 0.92), Color(color, 0.45 * amount))
	c.draw_rect(Rect2(at - Vector2(width * 0.5 + 2.0, 3.5), Vector2(width + 4.0, 7.0)), Color(INK, 0.95))
	c.draw_rect(Rect2(at - Vector2(width * 0.5, 1.5), Vector2(width, 3.0)), Color("50334e"))
	c.draw_rect(Rect2(at - Vector2(width * 0.5, 1.5), Vector2(width * amount, 3.0)), color)

func hud(g, box: Rect2) -> void:
	var c: Node2D = g.paint_target
	var titan = g.runner.titan
	g.home_menu.slab(g, box, INK, Color("dbac76"), 12, 3)
	g.home_menu.label(g, MonsterCatalog.PATCHWORK_TITAN_NAME, box.position + Vector2(63, 26), 19, AMBER, false, box.size.x - 69.0)
	for i in range(2):
		var at := box.position + Vector2(21 + 23 * i, 39)
		var color := PINK if i == 0 else LILAC
		c.draw_circle(at, 9.0, Color("68536b"), true, -1.0, true)
		c.draw_circle(at, 6.7, color if i < titan.lens_count() else Color("37293e"), true, -1.0, true)
		if i < titan.lens_count():
			halo(c, at, Vector2(25, 25), Color(color, 0.80))
			c.draw_circle(at, 3.4, WHITE, true, -1.0, true)
	var note := "%d s  ·  %s" % [ceili(float(titan.left)), "BLINDAGEM" if int(titan.armor) > 0 else "PISÃO" if titan.lens_count() == 0 else "VARREDURA"]
	g.home_menu.label(g, note, box.position + Vector2(64, 49), 15, WHITE, false, box.size.x - 76.0)
	var bar := Rect2(box.position + Vector2(63, 59), Vector2(box.size.x - 75.0, 5.0))
	c.draw_rect(bar, Color("5e3c74"))
	bar.size.x *= float(titan.left) / float(titan.duration)
	c.draw_rect(bar, PINK if int(titan.level) >= 4 else LILAC)
