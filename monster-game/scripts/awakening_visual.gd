extends RefCounted

const Rules = preload("res://scripts/awakening.gd")
const Depth = preload("res://scripts/awakening_depth.gd")
const Lightning = preload("res://scripts/awakening_lightning.gd")
const INK := Color("16132c")
const TEAL := Color("2bffc2")
const MINT := Color("d8ffe1")
const BLUE := Color("32a7eb")
const VIOLET := Color("a67bff")
const GOLD := Color("ffd277")
const HAND_PIVOT := Vector2(0.69, 0.86)
const PALM := Vector2(0.815, 0.552)
const SEAL_HEIGHT := 91.0
const SEAL_BURST := 0.70
const SEAL_CENTER := Vector2(0.53, 0.57)
const SEAL_EDGE := [
	Vector2(0, 0), Vector2(0.56, 0), Vector2(1, 0), Vector2(1, 0.46),
	Vector2(1, 1), Vector2(0.45, 1), Vector2(0, 1), Vector2(0, 0.53),
]
const SEAL_CRACK := [
	Vector2(0.31, 0.35), Vector2(0.57, 0.29), Vector2(0.77, 0.28), Vector2(0.78, 0.45),
	Vector2(0.79, 0.73), Vector2(0.48, 0.79), Vector2(0.24, 0.78), Vector2(0.24, 0.50),
]

var depth := Depth.new()
var hands: Node2D
var hand_material: ShaderMaterial
var showing := false
var apparition_age := 0.0
var seal: Texture2D
var hand: Texture2D
var glow := GradientTexture2D.new()

func _init() -> void:
	glow.width = 64
	glow.height = 64
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0, 0.42, 1])
	glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.37), Color(1, 1, 1, 0)])

func attach(g) -> void:
	depth.attach(g)
	hands = Node2D.new()
	hand_material = ShaderMaterial.new()
	hand_material.shader = preload("res://scripts/awakening_wraith.gdshader")
	hand_material.set_shader_parameter("flame", 1.0)
	hands.material = hand_material
	hands.hide()
	g.world_canvas.add_child(hands)
	hands.draw.connect(paint_hands.bind(g))

func sync(g) -> void:
	var r = g.runner
	var power = r.awakening
	var transforming: bool = r.awakening_transforming()
	if transforming:
		apparition_age = (r.transform_progress() - Rules.SEAL_BREAK_PROGRESS) * r.transform_duration
	else:
		apparition_age = (1.0 - Rules.SEAL_BREAK_PROGRESS) * r.transform_duration + power.age
	var emerging := transforming and apparition_age >= 0.0
	showing = g.screen in ["run", "pause", "results", "revive"] and (power.visible() or emerging) \
		and not r.sewer.active and not r.space.active and not r.sky.active
	depth.sync(g, showing, 1.0 if emerging else opacity(power), apparition_age)
	hands.visible = showing and power.bursts.any(func(impact): return float(impact.vehicle_width) > 0.0)
	if hands.visible:
		hand_material.set_shader_parameter("clock", float(power.age))
		hand_material.set_shader_parameter("force", depth.force)
		hands.queue_redraw()

func seal_art() -> Texture2D:
	if seal == null:
		seal = Depth.image_texture("selo.webp")
	return seal

func halo(c: Node2D, at: Vector2, size: Vector2, tint: Color) -> void:
	c.draw_texture_rect(glow, Rect2(at - size * 0.5, size), false, tint)

func icon(g, at: Vector2, height: float, luminous := true) -> void:
	var texture := seal_art()
	if texture == null:
		return
	var c: Node2D = g.paint_target
	var t := float(g.ui_time)
	if luminous:
		halo(c, at, Vector2(1.68, 1.64) * height, Color(TEAL, 0.36 + 0.09 * sin(t * 4.0)))
	var dimensions := texture.get_size() * (height / texture.get_height())
	c.draw_set_transform(at, sin(t * 2.5) * 0.07 if luminous else 0.0)
	c.draw_texture_rect(texture, Rect2(-0.5 * dimensions, dimensions), false)
	c.draw_set_transform(Vector2.ZERO)
	if luminous:
		for i in 6:
			var cycle := fposmod(t * (0.85 + (i % 3) * 0.09) + i * 0.379, 1.0)
			var a := i * 2.399 + t * 0.6
			var mote := at + Vector2(cos(a) * (0.42 + cycle * 0.20), 0.29 - cycle * 0.89) * height
			c.draw_circle(mote, 1.1 + (i % 3) * 0.55, Color(MINT, sin(cycle * PI) * 0.81), true, -1.0, true)

func pickup(g, at: Vector2, floor_y: float) -> void:
	var c: Node2D = g.paint_target
	var ground := Vector2(at.x, floor_y - 3.0)
	halo(c, ground, Vector2(122.0, 27.0), Color(TEAL, 0.72))
	icon(g, at, SEAL_HEIGHT)

func paint_collection(g) -> void:
	var r = g.runner
	if not r.awakening_transforming():
		return
	var progress: float = r.transform_progress()
	var cue := Rules.SEAL_BREAK_PROGRESS
	var burst: float = (progress - cue) * r.transform_duration * 0.62
	if burst >= SEAL_BURST:
		return
	var texture := seal_art()
	if texture == null:
		return
	var c: Node2D = g.paint_target
	var windup := smoothstep(0.0, cue, progress)
	var at: Vector2 = r.awakening.seal_world - Vector2(r.world_px, 46.0 * windup)
	var size := texture.get_size() * (SEAL_HEIGHT / texture.get_height()) * (1.0 + 0.16 * windup)
	var center := at + (SEAL_CENTER - Vector2(0.5, 0.5)) * size
	if progress < cue:
		halo(c, center, Vector2(166, 153) * (0.74 + 0.26 * windup), Color(TEAL, 0.35 + windup * 0.46))
		c.draw_texture_rect(texture, Rect2(at - size * 0.5, size), false)
		var crack := smoothstep(0.08, cue, progress)
		for i in SEAL_EDGE.size():
			var knee: Vector2 = at + (SEAL_CRACK[i] - Vector2(0.5, 0.5)) * size
			var edge: Vector2 = at + (SEAL_EDGE[i] - Vector2(0.5, 0.5)) * size
			var line := PackedVector2Array([center, center.lerp(knee, crack), center.lerp(edge, crack * crack)])
			c.draw_polyline(line, Color(TEAL, crack * 0.77), 4.0, true)
			c.draw_polyline(line, Color(MINT, crack), 1.5, true)
		return

	var pulse := 1.0 - smoothstep(0.0, 0.47, burst)
	var travel := 1.0 - exp(-4.9 * burst)
	halo(c, center, Vector2(174, 151) * (1.0 + travel), Color(TEAL, pulse * 0.84))
	halo(c, center, Vector2(96, 88) * (0.88 + travel), Color(MINT, pulse * pulse * 0.96))
	c.draw_set_transform(center, -0.16, Vector2(1.0, 0.73))
	c.draw_arc(Vector2.ZERO, 38.0 + travel * 121.0, 0.0, TAU, 48, Color(TEAL, pulse * 0.44), 6.0, true)
	c.draw_arc(Vector2.ZERO, 38.0 + travel * 121.0, 0.0, TAU, 48, Color(MINT, pulse * 0.85), 2.0, true)
	c.draw_arc(Vector2.ZERO, 25.0 + travel * 101.0, 1.6, 5.95, 32, Color(VIOLET, pulse * 0.62), 2.0, true)
	c.draw_set_transform(Vector2.ZERO)
	paint_seal_shards(c, texture, at, size, burst)
	for i in 15:
		var direction := Vector2.from_angle(i * 2.399)
		var mote := center + direction * (20.0 + travel * (67.0 + 13.0 * (i % 4)))
		mote.y += (180.0 * burst - 52.0) * burst
		var bright := 1.0 - smoothstep(0.07 + 0.025 * (i % 4), 0.56, burst)
		var thickness := 1.3 + 0.7 * (i % 3)
		c.draw_line(mote - direction * (6.0 + 10.0 * pulse), mote, Color(TEAL, bright * 0.72), thickness, true)
		c.draw_circle(mote, thickness, Color(GOLD if i % 4 == 0 else MINT, bright), true, -1.0, true)

func paint_seal_shards(c: Node2D, texture: Texture2D, at: Vector2, size: Vector2, age: float) -> void:
	var spread := 1.0 - exp(-4.2 * age)
	var alpha := 1.0 - smoothstep(0.27, SEAL_BURST, age)
	for i in SEAL_EDGE.size():
		var next := (i + 1) % SEAL_EDGE.size()
		var uvs := PackedVector2Array([SEAL_CENTER, SEAL_CRACK[i], SEAL_EDGE[i], SEAL_EDGE[next], SEAL_CRACK[next]])
		var pivot: Vector2 = (SEAL_EDGE[i] + SEAL_EDGE[next] + SEAL_CRACK[i] + SEAL_CRACK[next]) * 0.25
		var away := (pivot - SEAL_CENTER).normalized()
		var throw := away * (104.0 + 17.0 * (i % 3)) * spread
		throw.y += 230.0 * age * age - 53.0 * age
		var turn := (2.1 + 0.41 * (i % 3)) * age * (1.0 if i % 2 == 0 else -1.0)
		var origin := at + (pivot - Vector2(0.5, 0.5)) * size + throw
		var points := PackedVector2Array()
		for uv in uvs:
			points.append(origin + ((uv - pivot) * size).rotated(turn))
		c.draw_polygon(points, PackedColorArray([Color(Color.WHITE, alpha)]), uvs, texture)
		var cuts := PackedVector2Array([points[2], points[1], points[0], points[4], points[3]])
		c.draw_polyline(cuts, Color(INK, alpha), 3.4, true)
		c.draw_polyline(cuts, Color(MINT, alpha * (1.0 - 0.67 * spread)), 1.6, true)

func paint_charge(c: Node2D, foot: Vector2, height: float, progress: float) -> void:
	var strength := smoothstep(0.07, 0.47, progress) * (1.0 - smoothstep(0.73, 1.0, progress))
	if strength < 0.008:
		return
	var at := foot - Vector2(0.0, height * 0.48)
	halo(c, at, Vector2(1.24, 1.64) * height, Color(TEAL, strength * 0.53))
	c.draw_set_transform(at, -0.22, Vector2(1.0, 0.60))
	var phase := progress * TAU * 2.0
	c.draw_arc(Vector2.ZERO, height * 0.46, phase, phase + 2.7, 20, Color(MINT, strength * 0.84), 2.1, true)
	c.draw_arc(Vector2.ZERO, height * 0.51, phase + PI, phase + PI + 2.1, 18, Color(VIOLET, strength * 0.74), 1.8, true)
	c.draw_set_transform(Vector2.ZERO)

func opacity(power) -> float:
	return 1.0 if power.active() else smoothstep(0.0, Rules.FADE_SECONDS, float(power.fading))

func graves(g, c: Node2D) -> void:
	if not showing:
		return
	var r = g.runner
	var power = r.awakening
	var t := apparition_age
	if t > 2.15:
		return
	for i in 7:
		var delay := i * 0.092
		if t < delay:
			continue
		var x := float(power.spawn_world) - float(r.world_px) - 205.0 + i * 147.0
		var at := Vector2(x, r.ground_y(x) - (112.0 if i % 2 == 0 else 43.0))
		var age := t - delay
		var power_in := smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(0.75, 1.55, age))
		halo(c, at, Vector2(241, 62), Color(TEAL, power_in * 0.84))
		var rise := smoothstep(0.0, 0.82, age)
		halo(c, at - Vector2(0, 92.0 * rise), Vector2(121, 242) * (0.48 + rise * 0.52),
			Color(TEAL, 0.49 * power_in))
		c.draw_set_transform(at, 0.0, Vector2(1, 0.25))
		c.draw_circle(Vector2.ZERO, 43.0, Color(INK, 0.84 * power_in), true, -1.0, true)
		c.draw_arc(Vector2.ZERO, 42.0 + sin(t * 9.0) * 2.0, 0.1, TAU - 0.3, 30,
			Color(TEAL, 0.58 * power_in), 3.5, true)
		c.draw_set_transform(Vector2.ZERO)
		for j in 5:
			var a := 0.66 + 0.33 * j + i * 2.2
			var rock := at + Vector2(cos(a) * 62.0, sin(a) * 13.0) * power_in
			c.draw_polyline(PackedVector2Array([at, at.lerp(rock, 0.5) + Vector2(0, -2.6), rock]),
				Color(TEAL, power_in * (0.44 + 0.12 * (j % 3))), 1.8, true)
		embers(c, at, age, i * 7.0, power_in, 145.0)

func paint_hands(g) -> void:
	var r = g.runner
	var power = r.awakening
	for impact in power.bursts:
		var width := float(impact.vehicle_width)
		if width <= 0.0:
			continue
		var x := float(impact.x) - float(r.world_px)
		var y := float(impact.y)
		if x < r.view_left - 350.0 or x > r.view_right + 210.0:
			continue
		if hand == null:
			hand = Depth.image_texture("mao.webp")
		if hand == null:
			return
		var age := float(power.age) - float(impact.age)
		var alpha := smoothstep(0.0, 0.073, age) * (1.0 - smoothstep(0.39, 0.82, age))
		hands.draw_set_transform_matrix(hand_pose(Vector2(x, y), width, age))
		hands.draw_texture_rect(hand, Rect2(-HAND_PIVOT, Vector2.ONE), false,
			Color(1.0, 1.0, 1.0, alpha))
		hands.draw_set_transform(Vector2.ZERO)

static func hand_pose(at: Vector2, width: float, age: float) -> Transform2D:
	var reach := smoothstep(0.0, 0.21, age)
	var follow := smoothstep(0.18, 0.73, age)
	var length := clampf(255.0 + width * 0.70, 328.0, 605.0)
	var size := Vector2(length, length * (0.41 + reach * 0.23)) * (0.68 + reach * 0.32)
	var origin := at + Vector2(width * 0.048 + follow * 80.0, -3.0 - follow * 45.0)
	var turn := lerpf(0.24, -0.16, reach) + follow * 0.28
	return Transform2D(turn, size, 0.0, origin)

func paint_road(g) -> void:
	if not showing:
		return
	var c: Node2D = g.paint_target
	var r = g.runner
	var power = r.awakening
	for wave in power.waves:
		var tip := float(wave.front) - float(r.world_px)
		var reach := minf(690.0 if wave.strong else 370.0, float(wave.front) - float(wave.from))
		var fade := 1.0 - 0.69 * smoothstep(0.80, 1.0, inverse_lerp(float(wave.from), float(wave.limit), float(wave.front)))
		if reach <= 0.0 or tip < r.view_left or tip - reach > r.view_right:
			continue
		var at := Vector2(tip, r.ground_y(tip) - 9.0)
		var size := Vector2(273, 73) if wave.strong else Vector2(195, 46)
		halo(c, at - Vector2(22, 0), size, Color(TEAL, 0.96 * fade))
		paint_ribbons(c, r, tip, reach, bool(wave.strong), fade)
		Lightning.road(c, r, wave, reach, fade, float(power.age))
	for impact in power.bursts:
		var at := Vector2(float(impact.x) - float(r.world_px), float(impact.y) - 3.0)
		var passed := float(power.age) - float(impact.age)
		var fade := 1.0 - smoothstep(0.0, 0.82, passed)
		var width := (87.0 if impact.strong else 56.0) + passed * 160.0
		var vehicle_width := float(impact.vehicle_width)
		var seed := float(impact.x) * 0.019
		halo(c, at - Vector2(0, 15), Vector2(width * 2.0, width * 0.64), Color(TEAL, fade * 0.95))
		if vehicle_width > 0.0:
			var flash := sin(clampf(passed / 0.34, 0.0, 1.0) * PI)
			halo(c, at - Vector2(-6, 20), Vector2(width * 1.42, width * 0.88), Color(MINT, flash * 0.75))
			var palm := hand_pose(at + Vector2(0, 3), vehicle_width, passed) * (PALM - HAND_PIVOT)
			Lightning.impact(c, at, palm, passed, seed)
		Lightning.fissures(c, at, width, passed, seed, fade)
		embers(c, at, passed, float(impact.x) * 0.009, fade, 131.0 if impact.strong else 90.0)
	if not power.active() and power.fading > 0.0:
		var lead: int = r.leader_index()
		if lead >= 0:
			var x := float(r.members[lead].x)
			var progress := Rules.FADE_SECONDS - float(power.fading)
			for i in 4:
				var at := Vector2(x - 148.0 + i * 110.0, r.ground_y(x) - 66.0)
				embers(c, at, progress, i * 13.5, opacity(power) * 0.72, 98.0)

func paint_ribbons(c: Node2D, r, tip: float, reach: float, strong: bool, opacity_value: float) -> void:
	var amplitude := 82.0 if strong else 47.0
	var time := float(r.awakening.age)
	for ribbon in 4:
		var crest := PackedVector2Array()
		var trough := PackedVector2Array()
		var height := amplitude * (0.62 + ribbon * 0.15)
		for i in 23:
			var u := float(i) / 22.0
			var x := tip - reach * (1.0 - u)
			var bend := 0.44 + 0.56 * absf(sin(u * 5.1 - time * 10.5 + ribbon * 1.17))
			var y := float(r.ground_y(x)) - 9.0
			y -= height * sin(u * PI) * bend
			var breadth := (12.0 + ribbon * 2.0) * sin(u * PI)
			crest.append(Vector2(x, y - breadth * 0.34))
			if i > 0 and i < 22:
				trough.append(Vector2(x, y + breadth))
		trough.reverse()
		var plume := crest.duplicate()
		plume.append_array(trough)
		var coat: Color = [VIOLET, BLUE, TEAL, MINT][ribbon]
		c.draw_colored_polygon(plume, Color(coat, opacity_value * (0.20 + ribbon * 0.072)))
		c.draw_polyline(crest, Color(coat, opacity_value * (0.59 + ribbon * 0.11)), 2.2 + ribbon * 0.48, true)

func embers(c: Node2D, at: Vector2, t: float, phase: float, strength: float, height: float) -> void:
	var climb := clampf(t / 0.92, 0.0, 1.0)
	for i in 10:
		var angle := i * 2.399 + phase
		var tip := at + Vector2(cos(angle) * (9.0 + 68.0 * climb), -height * sin(climb * 1.71) * (0.23 + (i % 4) * 0.17))
		var r := 1.7 + float(i % 3)
		c.draw_polyline(PackedVector2Array([tip + Vector2(-10.0 * cos(angle), 6.0), tip]),
			Color(VIOLET if i % 4 == 0 else TEAL, 0.59 * strength), r, true)
		c.draw_circle(tip, r, Color(GOLD if i % 4 == 0 else MINT, 0.96 * strength), true, -1.0, true)

func hud(g, rect: Rect2) -> void:
	var power = g.runner.awakening
	var c: Node2D = g.paint_target
	var tint := TEAL.lerp(MINT, 0.5 + 0.5 * sin(float(g.ui_time) * 8.0)) if power.left < 3.0 else TEAL
	g.home_menu.slab(g, rect, Color("211b37"), tint, 12, 3)
	icon(g, rect.position + Vector2(38, 38), 53.0, false)
	g.home_menu.label(g, MonsterCatalog.AWAKENING_NAME, rect.position + Vector2(74, 29), 19, tint, false, rect.size.x - 82.0)
	var count := int(power.flipped)
	var detail := "%d s  ·  %d %s" % [ceili(power.left), count, "VEÍCULO VIRADO" if count == 1 else "VEÍCULOS VIRADOS"]
	g.home_menu.label(g, detail, rect.position + Vector2(74, 51), 16, g.CREAM, false, rect.size.x - 82.0)
	var bar := Rect2(rect.position + Vector2(74, 60), Vector2(rect.size.x - 92.0, 5.0))
	c.draw_rect(bar, Color("3b2d4c"))
	bar.size.x *= float(power.left) / float(power.duration)
	c.draw_rect(bar, tint)
