extends RefCounted

const Sprites = preload("res://scripts/bone_spring_sprites.gd")
const Rules = preload("res://scripts/bone_spring.gd")
const IVORY := Color("fff1d2")
const LILAC := Color("e6b1ff")
const VIOLET := Color("a351ff")
const PINK := Color("f04eff")
const INK := Color("30163c")
const KICK_FX := 0.49
const BITE_FX := 0.57
const STEP_FX := 0.46
const STEP_RANKS := 8
const SMOKE_COLOR := Color("c4b7d5")

var sprites := Sprites.new()
var glow := GradientTexture2D.new()
var step_smoke: ImageTexture
var bites: Array[Dictionary] = []
var steps: Array[Dictionary] = []
var previous_contacts: Dictionary = {}

func _init() -> void:
	glow.width = 64
	glow.height = 64
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0.0, 0.34, 1.0])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(Color.WHITE, 0.57), Color(Color.WHITE, 0.0)])
	step_smoke = make_step_smoke()

func make_step_smoke() -> ImageTexture:
	const SIZE := Vector2i(96, 56)
	var image := Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 4131
	noise.frequency = 0.057
	noise.fractal_octaves = 3
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			var uv := ((Vector2(x, y) + Vector2.ONE * 0.5) / Vector2(SIZE)) * 2.0 - Vector2.ONE
			var wave := noise.get_noise_2d(x, y)
			var detail := noise.get_noise_2d(x * 2.4 + 47.0, y * 2.4)
			var body := (uv * Vector2(1.10, 1.18)).length() + 0.27 * wave + 0.08 * detail
			var cover := (1.0 - smoothstep(0.36, 1.0, body)) * (0.64 + 0.36 * smoothstep(-0.46, 0.49, wave))
			var shade := clampf(0.78 + wave * 0.30 + detail * 0.11 - uv.y * 0.13, 0.43, 1.0)
			image.set_pixel(x, y, Color(shade, shade, shade, cover))
	return ImageTexture.create_from_image(image)

func reset() -> void:
	bites.clear()
	steps.clear()
	previous_contacts.clear()

func note_bite(run, point: Vector2) -> void:
	if bites.size() >= 4:
		bites.pop_front()
	bites.append({"at": float(run.elapsed), "world": point + Vector2(float(run.world_px), 0.0)})

func strength(run, rank: int) -> float:
	if run.bone_spring.transforming(run):
		var delay := minf(0.09, rank * 0.016)
		return smoothstep(Rules.REVEAL_PROGRESS + delay - 0.03, Rules.REVEAL_PROGRESS + delay + 0.21, run.transform_progress())
	if run.bone_spring.active():
		return 1.0
	return 1.0 - smoothstep(0.0, 0.44, float(run.elapsed) - float(run.bone_spring.ended_at))

func on_surface(member: Dictionary, support: Dictionary) -> bool:
	return bool(support.solid) and not member.falling and absf(float(member.vy)) < 1.0 \
		and absf(float(member.y) - float(support.y)) < 2.0

func cycle_on_surface(run, member: Dictionary, roof: int, unit := 1.0) -> float:
	var distance := float(run.world_px) + float(member.x)
	if roof >= 0:
		for entity in run.physics_surfaces:
			if int(entity.id) == roof:
				distance = float(member.x) - float(entity.x) + roof * Sprites.STEP_CYCLE
				break
	return Sprites.road_cycle(distance / unit, int(member.id))

func toe_contact(motion: Vector3) -> Vector2:
	var roll := Sprites.sole_edge(motion.z).x if absf(motion.z) > 0.055 else 0.0
	return Vector2(motion.x + roll, motion.y)

func can_plant(run, point: Vector2, roof: int) -> bool:
	var support: Dictionary = run.member_floor({"x": point.x, "y": point.y})
	return bool(support.solid) and int(support.roof) == roof and absf(float(support.y) - point.y) <= 1.5

func supported_shoes(run, foot: Vector2, roof: int, unit: float, cycle: float, state: String) -> PackedVector3Array:
	var shoes := PackedVector3Array()
	for i in range(2):
		var motion := Sprites.foot_motion(cycle, state, i == 1, 0.0)
		if is_zero_approx(motion.y) and not can_plant(run, foot + toe_contact(motion) * unit, roof):
			motion = Vector3(motion.x * 0.67, -11.0, 0.15 if i == 1 else -0.19)
		shoes.append(motion)
	if shoes[0].y < 0.0 and shoes[1].y < 0.0:
		# Preserve one visible contact at a curb, a pit lip or the edge of a roof.
		var planted := 0 if absf(shoes[0].x) < absf(shoes[1].x) else 1
		shoes[planted] = Vector3.ZERO
	return shoes

func track_steps(run, sound) -> void:
	if not run.bone_spring.active() and steps.is_empty() and previous_contacts.is_empty():
		return
	var clock: float = run.elapsed
	while not steps.is_empty() and clock - float(steps[0].at) >= STEP_FX:
		steps.pop_front()
	if not run.bone_spring.active() or run.dead or run.bird.rescue_pending():
		previous_contacts.clear()
		return
	var next_contacts := {}
	for member in run.members:
		if int(member.formation_rank) >= STEP_RANKS or member.get("agourinho_hidden", false) or member.push_left > 0.0:
			continue
		var surface: Dictionary = run.member_floor(member)
		if not on_surface(member, surface) or int(surface.roof) >= 0:
			continue
		var cycle := cycle_on_surface(run, member, -1)
		var beat := floori(cycle * 2.0)
		var id := int(member.id)
		next_contacts[id] = beat
		var landed_now := float(member.landed_at) >= 0.0 and clock - float(member.landed_at) <= 0.025
		if int(previous_contacts.get(id, beat)) == beat and not (landed_now and not previous_contacts.has(id)):
			continue
		var foot := Vector2(member.x, surface.y)
		var shoes := supported_shoes(run, foot, -1, 1.0, cycle, "run")
		var index := 1 if posmod(beat, 2) == 0 else 0
		if not is_zero_approx(shoes[index].y):
			index = 1 - index
		if not is_zero_approx(shoes[index].y):
			continue
		var point := foot + toe_contact(shoes[index])
		if steps.size() >= 28:
			steps.pop_front()
		steps.append({"at": clock, "world": point + Vector2(float(run.world_px), 0.0), "seed": id + beat, "land": landed_now})
		if int(member.formation_rank) == 0:
			sound.play("bone_clack", -29 if not landed_now else -22)
	previous_contacts = next_contacts

func paint_steps(g) -> void:
	var c: Node2D = g.paint_target
	var run = g.runner
	for step in steps:
		var t := (float(run.elapsed) - float(step.at)) / STEP_FX
		if t >= 1.0:
			continue
		var point: Vector2 = step.world - Vector2(float(run.world_px), 0.0)
		if not can_plant(run, point, -1):
			continue
		var fade := 1.0 - smoothstep(0.02, 0.90, t)
		var size := 1.3 if bool(step.land) else 1.0
		c.draw_texture_rect(glow, Rect2(point - Vector2(25.0, 3.0) * size, Vector2(50.0, 7.0) * size), false, Color(VIOLET, fade * 0.50))
		var trace := PackedVector2Array([Vector2(-19.0, 1.9), Vector2(-11.0, 0.6), Vector2(-6.0, 1.9), Vector2(4.0, 0.1)])
		for i in range(trace.size()):
			trace[i] = point + trace[i] * size
		c.draw_polyline(trace, Color(PINK, fade * 0.70), 2.1, true)
		c.draw_polyline(trace, Color(LILAC, fade * 0.75), 1.0, true)
		for i in range(2):
			var jitter := sin(float(step.seed) * 1.86 + i * 2.4)
			var drift := Vector2(-3.0 - (20.0 + i * 7.0) * t + jitter * 4.0, -1.5 - (12.0 + i * 6.0) * sin(t * PI * 0.73)) * size
			var at := point + drift
			c.draw_line(at, at + Vector2(-4.0, 1.5) * (1.0 - t), Color(LILAC, fade * 0.70), 1.15, true)
			c.draw_circle(at, (1.5 if i == 0 else 1.0) * (1.0 - t * 0.4), Color(IVORY, fade * 0.85), true, -1.0, true)

func paint_step_smoke(g) -> void:
	var canvas: Node2D = g.paint_target
	var run = g.runner
	for step in steps:
		var point: Vector2 = step.world - Vector2(float(run.world_px), 0.0)
		if not can_plant(run, point, -1):
			continue
		var progress := (float(run.elapsed) - float(step.at)) / STEP_FX
		var size := 1.26 if bool(step.land) else 1.0
		for lobe in range(2):
			var t := (progress - lobe * 0.12) / (1.0 - lobe * 0.12)
			if t < 0.0 or t >= 1.0:
				continue
			var variance := sin(float(step.seed) * 2.31 + lobe * 3.0)
			var grow := smoothstep(0.0, 1.0, t)
			var width := (24.0 + grow * 42.0 + 5.0 * variance) * size
			var height := (14.0 + grow * 17.0) * size
			var center := point + Vector2(-lobe * 12.0 - t * (20.0 + 6.0 * variance), -height * 0.39 - 7.0 * t)
			var opacity := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.37, 1.0, t))
			canvas.draw_set_transform(center, 0.10 * variance * t, Vector2(1.0 if variance > 0.0 else -1.0, 1.0))
			canvas.draw_texture_rect(step_smoke, Rect2(Vector2(width, height) * -0.5, Vector2(width, height)),
				false, Color(SMOKE_COLOR, opacity * (0.80 if lobe == 0 else 0.58)))
			canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_shoe_shadows(canvas: Node2D, foot: Vector2, shoes: PackedVector3Array, unit: float, opacity: float) -> void:
	for motion: Vector3 in shoes:
		if not is_zero_approx(motion.y):
			continue
		var point := foot + (toe_contact(motion) + Vector2(2.0, 0.7)) * unit
		var width := 21.0 if absf(motion.z) < 0.055 else 14.0
		canvas.draw_texture_rect(glow, Rect2(point - Vector2(width, 3.5) * unit, Vector2(2.0 * width, 7.0) * unit),
			false, Color(0.046, 0.019, 0.076, opacity * 0.92))

func lantern_warmth(g, chest: Vector2) -> float:
	var run = g.runner
	if run.area() != 0 or run.inside_tunnel() or (run.cemetery.active and run.cemetery.sector > 0):
		return 0.0
	var warmth := 0.0
	for i in range(3):
		var lantern := HordeScene.cemetery_lantern(float(run.world_px), i)
		if lantern.x + 53.0 > g.scenery.road_end(run) or not HordeScene.lampiao_apoiado(run,lantern.x):
			continue
		var light := lantern + Vector2(23., 27.+run.ground_y(lantern.x)-HordeRun.FLOOR)
		var range_to_light := Vector2(1.0, 1.42) * (light - chest)
		var flicker := 0.88 + 0.12 * sin(float(run.elapsed) * 8.0 + i * 1.3)
		warmth = maxf(warmth, (1.0 - smoothstep(22.0, 155.0, range_to_light.length())) * flicker)
	return warmth

func halo(canvas: Node2D, point: Vector2, radius: float, alpha: float) -> void:
	var spread := Vector2.ONE * radius
	canvas.draw_texture_rect(glow, Rect2(point - spread, 2.0 * spread), false, Color(VIOLET, alpha * 0.65))
	canvas.draw_texture_rect(glow, Rect2(point - spread * 0.60, spread * 1.20), false, Color(PINK, alpha * 0.41))

func orbit(canvas: Node2D, point: Vector2, radius: float, aspect: float, angle: float, alpha: float) -> void:
	canvas.draw_set_transform(point, 0.0, Vector2(1.0, aspect))
	canvas.draw_arc(Vector2.ZERO, radius, angle, angle + TAU, 44, Color(VIOLET, 0.21 * alpha), 7.0, true)
	canvas.draw_arc(Vector2.ZERO, radius, angle, angle + 3.6, 28, Color(LILAC, alpha * 0.92), 2.5, true)
	canvas.draw_arc(Vector2.ZERO, radius - 6.0, angle + 3.9, angle + 5.8, 15, Color(PINK, alpha), 2.1, true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func burst(canvas: Node2D, point: Vector2, size: float, age: float, alpha: float) -> void:
	halo(canvas, point, size * 1.30, alpha)
	for i in range(11):
		var axis := Vector2.from_angle(i * TAU / 11.0 - 0.1)
		var reach := size * (0.7 if i % 2 == 0 else 1.48)
		var tip := point + axis * reach * (0.36 + 0.84 * age)
		canvas.draw_line(tip - axis * reach * 0.38, tip, Color(LILAC if i % 3 == 0 else PINK, alpha), 2.5, true)
	if age > 0.5:
		return
	var star := PackedVector2Array()
	for i in range(8):
		var axis := Vector2.from_angle(i * PI / 4.0 - 0.2)
		star.append(point + axis * size * (0.64 if i % 2 == 0 else 0.14))
	canvas.draw_colored_polygon(star, Color(IVORY, alpha))

func icon(g, point: Vector2, size: float, alpha := 1.0) -> void:
	var c: Node2D = g.paint_target
	var clock: float = g.ui_time
	halo(c, point, size * 0.66, alpha)
	orbit(c, point + Vector2(0.0, size * 0.05), size * 0.48, 0.83, clock * 2.15, alpha * 0.64)
	sprites.skull(c, point - Vector2(size * 0.29, -size * 0.07), size * 0.78,
		0.09 * sin(clock * 3.7), 0.24 + 0.10 * sin(clock * 5.4), Color(Color.WHITE, alpha))

func pickup(g, point: Vector2, floor_y: float) -> void:
	var c: Node2D = g.paint_target
	var clock: float = g.runner.elapsed
	orbit(c, Vector2(point.x, floor_y - 2.0), 48.0, 0.25, clock * 1.8, 0.69)
	icon(g, point - Vector2(0.0, 12.0), 96.0)
	for i in range(7):
		var angle := clock * 2.1 + i * TAU / 7.0
		var speck := point - Vector2(0.0, 12.0) + Vector2(cos(angle) * 48.0, sin(angle) * 43.0)
		c.draw_circle(speck, 1.5 + (i % 3) * 0.5, LILAC, true, -1.0, true)

func paint_cast(g) -> void:
	var r = g.runner
	var lead: int = r.leader_index()
	if not r.bone_spring.transforming(r) or lead < 0:
		return
	var c: Node2D = g.paint_target
	var p: float = r.transform_progress()
	var from: Vector2 = r.bone_spring.pickup_world - Vector2(float(r.world_px), 0.0)
	var foot := Vector2(r.members[lead].x, r.members[lead].y)
	var arrive := smoothstep(0.0, 0.30, p)
	var split := smoothstep(0.32, 0.47, p)
	var gone := smoothstep(0.55, 0.83, p)
	var center := from.lerp(foot + Vector2(99.0, -163.0), arrive) + Vector2(0.0, -22.0 * sin(PI * arrive))
	var alpha := 1.0 - gone
	var width := 77.0 + 49.0 * arrive + 16.0 * split
	halo(c, center, width * 1.04, alpha)
	orbit(c, center, 54.0 + 22.0 * split, 0.88, -p * TAU * 1.6, alpha * 0.83)
	sprites.skull(c, center - Vector2(width * 0.32, 0.0), width,
		-0.16 + 0.36 * split, 0.12 + 0.73 * split, Color(Color.WHITE, alpha))
	for i in range(8):
		var spread := i / 7.0
		var angle := spread * TAU + 1.7 * p
		var at := center + Vector2.from_angle(angle) * (32.0 + 74.0 * split)
		var finish := foot + Vector2(-156.0 * spread + 14.0, -38.0 - 64.0 * (i % 3) / 3.0)
		at = at.lerp(finish, gone)
		sprites.vertebra(c, at, 9.0 + 12.0 * split, angle, Color(IVORY, alpha))
	if p >= Rules.REVEAL_PROGRESS:
		var t := clampf((p - Rules.REVEAL_PROGRESS) / 0.24, 0.0, 1.0)
		burst(c, center + Vector2(19, 7), 35.0, t, 1.0 - t)
		orbit(c, foot - Vector2(30, 2), 54.0 + 117.0 * t, 0.24, -t * TAU, (1.0 - t) * 0.78)

func paint_member(g, member: Dictionary, foot: Vector2, height: float, phase: float, state: String, rank: int, tint: Color) -> void:
	var r = g.runner
	var c: Node2D = g.paint_target
	var clock: float = r.elapsed
	var kick_age := clock - float(member.get("bone_kick_at", -INF))
	var bite_age := clock - float(member.get("bone_bite_at", -INF))
	var kick := 1.0 - smoothstep(0.0, KICK_FX, kick_age)
	var bite := 1.0 - smoothstep(0.0, 0.32, bite_age)
	var support: Dictionary = r.member_floor(member)
	var unit := height / 112.0
	var shoes := PackedVector3Array()
	var jump: Sprites.JumpPose
	var jumps := int(member.air_jumps)
	if kick > 0.0 and jumps == 2 and not member.falling:
		if bool(member.get("bone_kick_lead", false)) and bite <= 0.0:
			paint_kick(c, foot, kick_age / KICK_FX, float(support.y), tint.a)
		elif kick_age < 0.18 and rank < 8:
			burst(c, foot + Vector2(-9, -8), 12.0, kick_age / 0.18, (1.0 - kick_age / 0.18) * tint.a * 0.59)
	if r.bone_spring.transforming(r):
		var p: float = r.transform_progress()
		var charge := sin(PI * tint.a) * (1.0 - smoothstep(0.72, 0.9, p))
		if charge > 0.0:
			orbit(c, foot - Vector2(0, 49), 42.0, 0.55, -p * TAU * 2.0 + rank, charge)
		state = "rise"
	elif on_surface(member, support):
		foot.y = float(support.y)
		phase = cycle_on_surface(r, member, int(support.roof), unit)
		shoes = supported_shoes(r, foot, int(support.roof), unit, phase, state)
		paint_shoe_shadows(c, foot, shoes, unit, tint.a)
	else:
		if not member.falling and jumps > 0:
			var age := maxf(0.0, clock - float(member.last_jump_at))
			var spring_age := kick_age if jumps == 2 else bite_age if jumps == 3 else INF
			var clearance := maxf(0.0, float(support.y) - float(member.y))
			var identity := int(member.id)
			phase = cycle_on_surface(r, member, int(support.roof), unit)
			jump = Sprites.jump_pose(age, spring_age, float(member.vy), clearance, int(member.wave_id), identity, jumps == 2)
			state = "run"
			if rank < 6:
				if jumps == 2:
					var center := foot + Sprites.FLIP_CENTER * unit
					paint_flip_wake(c, center, jump.flip_angle, kick_age / Sprites.FLIP_SECONDS, unit,
						tint.a * (1.0 if bool(member.get("bone_kick_lead", false)) else 0.61))
				else:
					paint_jump_wake(c, foot, minf(age, spring_age), clearance, identity, jumps > 1, tint.a)
		elif state in ["run", "push", "panic"]:
			state = "rise" if float(member.vy) < 0.0 else "fall"
		if r.bone_spring.level >= 3 and r.bone_spring.active() and rank == 0 and jumps == 2 and float(member.vy) > 80.0:
			paint_roof_warning(g, foot)
	var warmth := lantern_warmth(g, foot - Vector2(7.0, 62.0) * unit)
	sprites.runner(c, foot, height, phase, state, clock, float(member.land_left), maxf(kick, bite),
		int(member.id), tint, shoes, warmth, jump)

func paint_flip_wake(canvas: Node2D, center: Vector2, angle: float, phase: float, unit: float, opacity: float) -> void:
	if phase >= 1.0 or angle <= 0.0:
		return
	var fade := smoothstep(0.08, 0.29, phase) * (1.0 - smoothstep(0.68, 1.0, phase)) * opacity
	var tip := angle + 1.04
	var sweep := lerpf(0.80, 2.92, smoothstep(0.08, 0.58, phase))
	var outside := PackedVector2Array()
	var inside := PackedVector2Array()
	var trace := PackedVector2Array()
	var outer_colors := PackedColorArray()
	var inner_colors := PackedColorArray()
	for i in range(17):
		var t := i / 16.0
		var axis := Vector2.from_angle(tip - sweep * (1.0 - t))
		var radius := lerpf(54.0, 38.0, t) * unit
		var edge := sin(t * PI)
		var width := (0.55 + 4.9 * edge * t) * unit
		outside.append(center + axis * (radius + width))
		inside.append(center + axis * (radius - width))
		trace.append(center + axis * radius)
		outer_colors.append(Color(VIOLET.lerp(PINK, t), fade * edge * 0.48))
		inner_colors.append(Color(LILAC.lerp(IVORY, t), fade * edge * 0.93))
	canvas.draw_polyline(trace, Color(VIOLET, fade * 0.25), 10.0 * unit, true)
	inside.reverse()
	inner_colors.reverse()
	outside.append_array(inside)
	outer_colors.append_array(inner_colors)
	canvas.draw_polygon(outside, outer_colors)
	for i in range(3):
		var at := trace[4 + i * 4]
		var radial := (at - center).normalized()
		var spark := at + radial * (6.0 + 13.0 * phase + 2.0 * i) * unit
		var trailing := radial.rotated(-PI * 0.5) * (5.0 + 2.0 * i) * unit
		canvas.draw_line(spark, spark + trailing, Color(PINK, fade * 0.58), 1.25 * unit, true)
		canvas.draw_circle(spark, (1.2 + 0.32 * i) * unit, Color(IVORY, fade * 0.83), true, -1.0, true)

func paint_jump_wake(canvas: Node2D, foot: Vector2, age: float, clearance: float,
		identity: int, boosted: bool, opacity: float) -> void:
	const DURATION := 0.33
	if age >= DURATION:
		return
	var phase := age / DURATION
	var fade := smoothstep(0.0, 0.18, phase) * (1.0 - smoothstep(0.43, 1.0, phase)) * opacity
	var reach := lerpf(0.55, 1.0, smoothstep(0.0, 0.65, phase))
	var length := (83.0 if boosted else 48.0) * reach
	var drop := clampf(clearance - 4.0, 0.0, 38.0 if boosted else 23.0) * reach
	var start := foot + Vector2(-15.0, -9.0)
	var ribbon := PackedVector2Array()
	var edge := PackedVector2Array()
	for i in range(15):
		var t := i / 14.0
		var turn := sin(t * (4.9 if boosted else 3.1) - phase * 2.2) * sin(t * PI)
		var point := start + Vector2(-length * t, drop * t + (13.0 if boosted else 5.0) * turn)
		point.y = minf(point.y, foot.y + drop)
		ribbon.append(point)
		edge.append(point - Vector2(2.0, sin(t * PI) * (5.0 if boosted else 2.3)))
	canvas.draw_polyline(ribbon, Color(VIOLET, fade * 0.30), 8.0 if boosted else 5.0, true)
	canvas.draw_polyline(ribbon, Color(LILAC, fade * (0.83 if boosted else 0.63)), 2.05 if boosted else 1.35, true)
	canvas.draw_polyline(edge, Color(PINK, fade * 0.50), 1.2, true)
	for i in range(5 if boosted else 3):
		var drift := sin(identity * 1.93 + i * 2.1)
		var point := ribbon[6 + i * 2] + Vector2(3.0 * drift, -6.0 - 4.0 * drift)
		var size := (1.0 + (i % 3) * 0.4) * (1.15 - 0.40 * phase)
		canvas.draw_line(point - Vector2(4.0 * size, -size), point, Color(PINK, fade * 0.54), 1.25, true)
		canvas.draw_circle(point, size, Color(IVORY, fade * 0.82), true, -1.0, true)

func paint_kick(c: Node2D, foot: Vector2, phase: float, support_y: float, opacity: float) -> void:
	var extend := smoothstep(0.0, 0.32, phase)
	var fade := (1.0 - smoothstep(0.31, 0.92, phase)) * opacity * 0.58
	var length := minf(10.0 + 52.0 * extend, maxf(10.0, support_y - foot.y - 20.0))
	var hinge := foot + Vector2(-36.0 - phase * 48.0, length)
	var root := foot + Vector2(-8.0, -4.0)
	chain(c, root, hinge, 4, 15.0, -0.68, fade)
	sprites.skull(c, hinge, 32.0 + extend * 12.0, 0.25 + phase * 0.64,
		0.20 + 0.31 * sin(PI * phase), Color(Color.WHITE, fade))
	burst(c, root, 18.0, phase, fade * (1.0 - phase))

func chain(canvas: Node2D, start: Vector2, end: Vector2, links: int, width: float, bend: float, alpha: float) -> void:
	var ribbon := PackedVector2Array()
	var axis := end - start
	var side := -axis.orthogonal().normalized()
	for i in range(18):
		var t := i / 17.0
		ribbon.append(start.lerp(end, t) + side * sin(PI * t) * bend * minf(74.0, axis.length()))
	canvas.draw_polyline(ribbon, Color(VIOLET, alpha * 0.52), 9.0, true)
	canvas.draw_polyline(ribbon, Color(LILAC, alpha * 0.75), 2.2, true)
	for i in range(1, links + 1):
		var t := i / float(links + 1)
		var at := start.lerp(end, t) + side * sin(PI * t) * bend * minf(74.0, axis.length())
		sprites.vertebra(canvas, at, width * (0.72 + t * 0.28), axis.angle() + t * 1.28, Color(Color.WHITE, alpha))

func paint_roof_warning(g, foot: Vector2) -> void:
	var r = g.runner
	var c: Node2D = g.paint_target
	for e in r.physics_surfaces:
		if e.taken or not MonsterCatalog.VEHICLES.has(e.kind):
			continue
		var roof := HordeBalance.surface(e)
		var gap := roof.position.y - foot.y
		var ahead := foot.x + float(r.speed) * 0.13
		if gap < 0.0 or gap > 75.0 or ahead < roof.position.x or foot.x > roof.end.x:
			continue
		var open := 1.0 - smoothstep(4.0, 75.0, gap)
		var hinge := foot + Vector2(-36.0, -25.0)
		chain(c, foot - Vector2(8.0, 7.0), hinge, 3, 19.0, 0.82, open * 0.9)
		sprites.skull(c, hinge, 77.0, 0.33, 0.84 - open * 0.26, Color(Color.WHITE, open * 0.90))
		return

func paint_aftermath(g) -> void:
	var r = g.runner
	var c: Node2D = g.paint_target
	paint_step_smoke(g)
	if not r.bone_spring.shot.is_empty():
		var shot: Dictionary = r.bone_spring.shot
		var progress := clampf(float(shot.age) / float(shot.duration), 0.0, 1.0)
		var trace := PackedVector2Array()
		for i in range(11):
			var previous := maxf(0.0, progress - (10 - i) * 0.027)
			trace.append(r.bone_spring.shot_position(previous) - Vector2(float(r.world_px), 0.0))
		var at: Vector2 = trace[-1]
		c.draw_polyline(trace, Color(VIOLET, 0.76), 9.0, true)
		c.draw_polyline(trace, LILAC, 2.6, true)
		halo(c, at, 31.0, 0.82)
		sprites.vertebra(c, at, 30.0, progress * TAU * 1.45, Color.WHITE)
	for hit in bites:
		var age := float(r.elapsed) - float(hit.at)
		if age >= BITE_FX:
			continue
		var p := age / BITE_FX
		var impact: Vector2 = hit.world - Vector2(float(r.world_px), 0.0)
		var snap := smoothstep(0.0, 0.15, p)
		var fly := smoothstep(0.26, 0.92, p)
		var alpha := 1.0 - smoothstep(0.53, 1.0, p)
		var hinge := impact + Vector2(-66.0 + 48.0 * fly, -34.0 - 83.0 * fly)
		var upper := hinge + Vector2(-48.0 + 69.0 * fly, -71.0 - 15.0 * fly)
		halo(c, impact, 61.0 + 72.0 * p, alpha * 0.88)
		chain(c, upper, hinge, 6, 30.0 * (1.0 - fly * 0.3), 1.05, alpha)
		sprites.skull(c, hinge, 121.0 * (1.0 - fly * 0.26), 0.24 - fly * 0.45,
			lerpf(0.57, 0.09, snap) + 0.48 * fly, Color(Color.WHITE, alpha))
		burst(c, impact, 42.0, p, alpha * (1.0 - 0.58 * p))

func market_pose(g, point: Vector2, height: float, level: int) -> void:
	var c: Node2D = g.paint_target
	var clock: float = g.ui_time
	var foot := point + Vector2(-height * 0.15, height * 0.41 + 5.0 * sin(clock * 3.8))
	sprites.runner(c, foot, height * 0.84, clock * 0.9, "idle", clock, 0.0, 0.0, 0, Color.WHITE)
	var at := point + Vector2(height * 0.34, -height * 0.13)
	if level == 2:
		sprites.vertebra(c, at + Vector2(0, -8 * sin(clock * 5.0)), height * 0.27, clock, Color.WHITE)
	else:
		icon(g, at, height * 0.51)

func portrait(g, point: Vector2) -> void:
	var beat := sin(float(g.ui_time) * 2.5)
	sprites.part(g.paint_target, Sprites.HEAD, point + Vector2(0, beat * 1.5),
		Vector2(44.0, 36.4), Vector2(0.5, 0.5), beat * 0.045, Color.WHITE)

func hud(g, box: Rect2) -> void:
	var c: Node2D = g.paint_target
	var p = g.runner.bone_spring
	g.home_menu.slab(g, box, INK, LILAC, 12, 3)
	icon(g, box.position + Vector2(35, 36), 48.0)
	g.home_menu.label(g, MonsterCatalog.BONE_SPRING_NAME, box.position + Vector2(69, 27), 21, LILAC, false, box.size.x - 81.0)
	var detail := "%d s  ·  TOQUE NO AR" % ceili(float(p.left))
	g.home_menu.label(g, detail, box.position + Vector2(69, 51), 16, IVORY, false, box.size.x - 81.0)
	var bar := Rect2(box.position + Vector2(69, 61), Vector2(box.size.x - 85.0, 5.0))
	c.draw_rect(bar, Color("5e3c74"))
	bar.size.x *= float(p.left) / float(p.duration)
	c.draw_rect(bar, LILAC if float(p.left) > 3.0 else PINK)
