extends RefCounted

# Curved break through the top third, authored in the egg's texture coordinates.
# Every visible edge in the damaged egg is reused when the cap separates.
const SEAM := [
	Vector2(0.00, 0.436), Vector2(0.065, 0.423), Vector2(0.109, 0.430), Vector2(0.148, 0.411),
	Vector2(0.184, 0.424), Vector2(0.223, 0.412), Vector2(0.256, 0.390), Vector2(0.275, 0.399),
	Vector2(0.307, 0.383), Vector2(0.344, 0.391), Vector2(0.386, 0.368), Vector2(0.415, 0.380),
	Vector2(0.437, 0.374), Vector2(0.475, 0.404), Vector2(0.496, 0.398), Vector2(0.513, 0.417),
	Vector2(0.551, 0.406), Vector2(0.578, 0.431), Vector2(0.607, 0.429), Vector2(0.636, 0.453),
	Vector2(0.676, 0.437), Vector2(0.706, 0.452), Vector2(0.736, 0.425), Vector2(0.758, 0.434),
	Vector2(0.809, 0.416), Vector2(0.835, 0.428), Vector2(0.861, 0.411), Vector2(0.904, 0.427),
	Vector2(0.944, 0.409), Vector2(1.00, 0.416),
]
const BRITTLE := Color("f6d6a6")
const INK := Color("1c1022")
const PRY := Vector2(0.515, 0.415)

var edge_span: Dictionary = {}

func fit(tex: Texture2D, bounds: Rect2) -> Rect2:
	var size := tex.get_size() * minf(bounds.size.x / tex.get_width(), bounds.size.y / tex.get_height())
	return Rect2(bounds.get_center() - size * 0.5, size)

func spans(tex: Texture2D) -> Vector2:
	if edge_span.has(tex):
		return edge_span[tex]
	var image := tex.get_image()
	var limits := Vector2(1.0, 0.0)
	for col in 128:
		var u := col / 127.0
		var y := seam_height(u)
		var pixel := image.get_pixel(roundi(u * (image.get_width() - 1)), roundi(y * (image.get_height() - 1)))
		if pixel.a > 0.88:
			limits.x = minf(limits.x, u)
			limits.y = maxf(limits.y, u)
	edge_span[tex] = limits
	return limits

func seam_height(u: float) -> float:
	for i in range(1, SEAM.size()):
		var finish: Vector2 = SEAM[i]
		if finish.x >= u:
			var start: Vector2 = SEAM[i - 1]
			return lerpf(start.y, finish.y, inverse_lerp(start.x, finish.x, u))
	return SEAM.back().y

func edges(wear: float, span: Vector2) -> Array[PackedVector2Array]:
	var cap := PackedVector2Array()
	var bowl := PackedVector2Array()
	var width := 0.185 * smoothstep(0.0, 1.0, wear) + 0.29 * smoothstep(1.0, 2.0, wear)
	width += 0.18 * smoothstep(2.0, 3.0, wear)
	for i in SEAM.size():
		var p: Vector2 = SEAM[i]
		var ripple := 0.68 + 0.32 * pow(cos(i * 1.91), 2.0)
		var focus := 1.0 - smoothstep(width * 0.52, maxf(0.0005, width), absf(p.x - PRY.x))
		var visible := smoothstep(span.x, span.x + 0.024, p.x) * (1.0 - smoothstep(span.y - 0.024, span.y, p.x))
		var gap := (0.015 + 0.013 * minf(1.0, wear * 0.51)) * focus * ripple
		var center_chip := 0.031 * smoothstep(0.03, 0.88, wear) * (1.0 - smoothstep(0.008, 0.069, absf(p.x - 0.491)))
		var side_chip := 0.022 * smoothstep(1.03, 1.9, wear) * (1.0 - smoothstep(0.002, 0.057, absf(p.x - 0.73)))
		cap.append(p - Vector2(0.0, (gap * 0.63 + center_chip) * visible))
		bowl.append(p + Vector2(0.0, (gap * 0.37 + side_chip) * visible))
	return [cap, bowl]

func mapped(p: Vector2, size: Vector2) -> Vector2:
	return (p - Vector2(0.5, 0.5)) * size

func piece(c: Node2D, tex: Texture2D, size: Vector2, edge: PackedVector2Array,
		upper: bool, opacity: float) -> void:
	if opacity <= 0.002:
		return
	var uv := PackedVector2Array([Vector2.ZERO, Vector2.RIGHT]) if upper else edge.duplicate()
	if upper:
		for i in range(edge.size() - 1, -1, -1):
			uv.append(edge[i])
	else:
		uv.append(Vector2.ONE)
		uv.append(Vector2.DOWN)
	var points := PackedVector2Array()
	for p in uv:
		points.append(mapped(p, size))
	c.draw_polygon(points, PackedColorArray([Color(1, 1, 1, opacity)]), uv, tex)

func seam_inset(c: Node2D, size: Vector2, pair: Array[PackedVector2Array], tint: Color, clock: float,
		opacity: float, impact: float) -> void:
	for i in range(pair[0].size() - 1):
		var first := mapped(pair[0][i], size)
		var last := mapped(pair[0][i + 1], size)
		var below_first := mapped(pair[1][i], size)
		var below_last := mapped(pair[1][i + 1], size)
		var gap := maxf(below_first.y - first.y, below_last.y - last.y)
		if gap <= 0.10:
			continue
		var grain := 0.65 + 0.35 * sin(i * 2.91 + clock * 4.9)
		var hot := INK.lerp(tint, 0.31 + (0.24 + impact * 0.35) * grain)
		var cavity := PackedVector2Array([first, last, below_last, below_first])
		c.draw_primitive(cavity, PackedColorArray([Color(INK, opacity), Color(hot, opacity),
			Color(hot, opacity), Color(INK, opacity)]), PackedVector2Array())

func edge_rim(c: Node2D, size: Vector2, edge: PackedVector2Array, span: Vector2, tint: Color,
		face: float, opacity: float, amount: float, clock: float) -> void:
	if opacity <= 0.002:
		return
	for i in range(edge.size() - 1):
		var x := (edge[i].x + edge[i + 1].x) * 0.5
		if edge[i].x < span.x or edge[i + 1].x > span.y:
			continue
		var wide := 0.17 + 0.29 * smoothstep(1.0, 2.0, amount) + 0.20 * smoothstep(2.0, 3.0, amount)
		var wear := 1.0 - smoothstep(wide * 0.50, wide, absf(x - PRY.x))
		var relief := wear * (0.55 + 0.45 * absf(cos(i * 2.31)))
		if relief < 0.035:
			continue
		var a := mapped(edge[i], size)
		var b := mapped(edge[i + 1], size)
		var exposed := smoothstep(2.0, 2.65, amount)
		var depth := Vector2(0.0, face) * size.y * lerpf(0.0025, 0.0085 + exposed * 0.006, relief)
		var rim := BRITTLE.lerp(tint, 0.37 + 0.12 * sin(clock * 7.4 + i))
		var shade := Color("63434c").lerp(tint.darkened(0.57), 0.59)
		c.draw_primitive(PackedVector2Array([a, b, b + depth, a + depth]),
			PackedColorArray([Color(rim, opacity * relief), Color(rim.lightened(0.19), opacity * relief),
				Color(shade, opacity * relief), Color(shade, opacity * relief)]), PackedVector2Array())

func depict(c: Node2D, art, tex: Texture2D, bounds: Rect2, tint: Color, hits: int, age: float,
		clock: float, opacity := 1.0) -> Vector2:
	var actual := fit(tex, bounds)
	var unit := actual.size.y / 340.0
	var hit := exp(-maxf(age, 0.0) * 12.0) if hits > 0 else 0.0
	var recoil := sin(age * 25.0) * hit * 0.084
	var center := actual.get_center() + Vector2(sin(age * 47.0) * 6.0 * hit, sin(clock * 2.40) * 3.0 - recoil * 95.0) * unit
	var angle := sin(clock * 2.1) * 0.008 + sin(age * 43.0) * 0.045 * hit
	art.portrait_light(c, center, actual.size * Vector2(1.63, 1.43), Color(tint, (0.23 + 0.24 * hit) * opacity))
	c.draw_set_transform(center, angle, Vector2(1.0 + recoil, 1.0 - recoil))
	if hits == 0:
		c.draw_texture_rect(tex, Rect2(-actual.size * 0.5, actual.size), false, Color(1, 1, 1, opacity))
	else:
		var wear := float(hits - 1) + smoothstep(0.0, 0.23, age)
		var span := spans(tex)
		var pair := edges(wear, span)
		seam_inset(c, actual.size, pair, tint, clock, opacity, hit)
		piece(c, tex, actual.size, pair[0], true, opacity)
		piece(c, tex, actual.size, pair[1], false, opacity)
		edge_rim(c, actual.size, pair[0], span, tint, -1.0, opacity, wear, clock)
		edge_rim(c, actual.size, pair[1], span, tint, 1.0, opacity, wear, clock)
	c.draw_set_transform(Vector2.ZERO)
	return center + mapped(PRY, actual.size).rotated(angle)

func cavity(c: Node2D, art, size: Vector2, edge: PackedVector2Array, span: Vector2, tint: Color,
		center: Vector2, height: float, opacity: float) -> void:
	if height <= 0.002 or opacity <= 0.002:
		return
	var surface := PackedVector2Array()
	for p in edge:
		if p.x >= span.x and p.x <= span.y:
			surface.append(center + mapped(p, size))
	if surface.size() < 3:
		return
	var left := surface[0]
	var right := surface[surface.size() - 1]
	var front_count := surface.size()
	for i in range(surface.size() - 2, 0, -1):
		var point := surface[i]
		var t := inverse_lerp(left.x, right.x, point.x)
		var back := lerpf(left.y, right.y, t) - size.y * (0.082 + 0.074 * height) * sin(t * PI)
		surface.append(Vector2(point.x, minf(point.y - size.y * 0.012 * sin(t * PI), back)))
	var shades := PackedColorArray()
	for i in surface.size():
		shades.append(Color(INK.lerp(tint, 0.28 if i < front_count else 0.14), opacity))
	c.draw_polygon(surface, shades)
	var mid := (left + right) * 0.5 - Vector2(0, size.y * 0.055 * height)
	art.portrait_light(c, mid, Vector2((right.x - left.x) * 0.91, size.y * 0.19 * height), Color(tint, opacity * 0.9))

func hatch(c: Node2D, art, workshop, tex: Texture2D, bounds: Rect2, bird_at: Vector2, bird_size: Vector2,
		id: String, tint: Color, t: float, clock: float) -> void:
	var actual := fit(tex, bounds)
	var size := actual.size
	var middle := actual.get_center()
	var span := spans(tex)
	var wear := 2.0 + smoothstep(0.0, 0.25, t)
	var pair := edges(wear, span)
	var lift := smoothstep(0.11, 0.65, t)
	var fade := 1.0 - smoothstep(0.73, 0.99, t)
	var cap_fade := 1.0 - smoothstep(0.55, 0.85, t)
	var drop := maxf(0, t - 0.57)
	var bowl_at := middle + Vector2(0.0, size.y * 0.10 * smoothstep(0.67, 1.0, t))
	var lid_at := middle + size * Vector2(-0.47 * lift, -0.26 * lift + drop * drop * 1.48)
	var flare := sin(smoothstep(0.11, 0.76, t) * PI)
	art.portrait_light(c, middle - Vector2(0, size.y * 0.09), size * (1.55 + 0.35 * lift), Color(tint, 0.25 + 0.35 * flare))
	if lift >= 0.03:
		cavity(c, art, size, pair[1], span, tint, bowl_at, lift, fade)
	else:
		c.draw_set_transform(middle)
		seam_inset(c, size, pair, tint, clock, fade, 1.0)
		c.draw_set_transform(Vector2.ZERO)
	var climb := smoothstep(0.25, 0.86, t)
	var visibility := smoothstep(0.25, 0.43, t)
	if visibility > 0.0:
		var start := middle + Vector2(0, size.y * 0.12)
		var perch := start.lerp(bird_at, climb)
		var portrait_size := bird_size * lerpf(0.52, 1.0, climb)
		var colour := Color("755475").lerp(Color.WHITE, smoothstep(0.38, 0.78, t))
		var tex_bird: Texture2D = workshop.pose_texture(id)
		var portrait := fit(tex_bird, Rect2(perch - portrait_size * 0.5, portrait_size))
		var visible_bottom := lerpf(bowl_at.y - size.y * 0.04, portrait.end.y, smoothstep(0.58, 0.90, t))
		var visible_height := clampf(visible_bottom - portrait.position.y, 0, portrait.size.y)
		if visible_height > 0.0:
			var source := Rect2(Vector2.ZERO, Vector2(tex_bird.get_width(), tex_bird.get_height() * visible_height / portrait.size.y))
			c.draw_texture_rect_region(tex_bird, Rect2(portrait.position, Vector2(portrait.size.x, visible_height)), source,
				Color(colour, visibility))
	c.draw_set_transform(bowl_at)
	piece(c, tex, size, pair[1], false, fade)
	edge_rim(c, size, pair[1], span, tint, 1.0, fade, wear, clock)
	c.draw_set_transform(lid_at, -0.67 * lift)
	piece(c, tex, size, pair[0], true, cap_fade)
	edge_rim(c, size, pair[0], span, tint, -1.0, cap_fade, wear, clock)
	c.draw_set_transform(Vector2.ZERO)
