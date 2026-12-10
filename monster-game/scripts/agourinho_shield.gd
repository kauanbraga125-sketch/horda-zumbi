extends RefCounted
## Drawn in course coordinates, so the dome follows both grounded and airborne members.

const MINT := Color("73f6d9")
const LILAC := Color("bd88ff")
const HIGHLIGHT := Color("e9fff5")
const FADE_SECONDS := .43
const SEGMENTS := 48


static func bounds(run) -> Rect2:
	var first := Vector2(INF, INF)
	var last := Vector2(-INF, -INF)
	for member: Dictionary in run.members:
		if member.falling:
			continue
		var foot := Vector2(member.x, member.y)
		first = first.min(foot)
		last = last.max(foot)
	if not first.is_finite():
		return Rect2()
	var upper_left := first - Vector2(53.0, 137.0)
	var lower_right := last + Vector2(53.0, 10.0)
	return Rect2(upper_left, lower_right - upper_left)


static func rim_point(dome: Rect2, position: float) -> Vector2:
	var theta := PI * (1.0 - position)
	var lateral := cos(theta)
	var x := dome.get_center().x + signf(lateral) * pow(absf(lateral), .64) * dome.size.x * .5
	var y := dome.end.y - pow(maxf(0.0, sin(theta)), .58) * dome.size.y
	return Vector2(x, y)


static func paint(canvas: Node2D, area: Rect2, age: float, remaining: float) -> void:
	if not area.has_area():
		return
	var growth := smoothstep(0.0, .20, age)
	var strength := (.45 + .55 * growth) * lerpf(.64, 1.0, smoothstep(0.0, .24, remaining))
	var dome := area
	dome.position.y = lerpf(area.end.y - area.size.y * .28, area.position.y, growth)
	dome.size.y = area.end.y - dome.position.y

	var rim := PackedVector2Array()
	for i in range(SEGMENTS + 1):
		rim.append(rim_point(dome, float(i) / SEGMENTS))
	canvas.draw_colored_polygon(rim, Color(.39, .64, .98, .071 * strength))
	canvas.draw_line(rim[0], rim[-1], Color(MINT, .21 * strength), 2.4, true)
	canvas.draw_polyline(rim, Color(LILAC, .15 * strength), 16.0, true)
	canvas.draw_polyline(rim, Color(MINT, .22 * strength), 8.0, true)
	canvas.draw_polyline(rim, Color(MINT, .75 * strength), 2.8, true)

	# Short reflections travel along the membrane.
	for i in range(3):
		var centre := fposmod(age * .83 + float(i) / 3.0, 1.0)
		var reflection := PackedVector2Array()
		var start := maxf(0.0, centre - .052)
		var finish := minf(1.0, centre + .052)
		for step in range(8):
			var t := lerpf(start, finish, float(step) / 7.0)
			reflection.append(rim_point(dome, t) + Vector2(0, -1.6))
		var alpha := sin(centre * PI) * strength
		canvas.draw_polyline(reflection, Color(HIGHLIGHT, .91 * alpha), 3.1, true)

	# Motes lift from the arc, leaving the silhouettes inside easy to read.
	for i in range(13):
		var t := fposmod(float(i) * .171 + age * .31, 1.0)
		var life := fposmod(age * 1.72 + float(i) * .395, 1.0)
		var base := rim_point(dome, t)
		var outward := (base - Vector2(dome.get_center().x, dome.end.y)).normalized()
		var point := base + outward * (3.0 + life * 24.0)
		var alpha := sin(life * PI) * strength * minf(1.0, age * 7.0)
		canvas.draw_line(point, point - outward * (3.0 + life * 4.0), Color(LILAC, .76 * alpha), 1.5, true)
		canvas.draw_circle(point, 1.25 + float(i % 3) * .29, Color(HIGHLIGHT, .92 * alpha), true, -1.0, true)


static func paint_fragments(canvas: Node2D, dome: Rect2, age: float) -> void:
	if not dome.has_area():
		return
	var life := clampf(age / FADE_SECONDS, 0.0, 1.0)
	var opacity := pow(1.0 - life, 1.4)
	var centre := Vector2(dome.get_center().x, dome.end.y)
	for i in range(17):
		var t := (float(i) + .5) / 17.0
		var start := rim_point(dome, t)
		var outward := (start - centre).normalized()
		var axis := (rim_point(dome, minf(1.0, t + .008)) - start).normalized()
		var point := start + outward * (life * lerpf(30.0, 63.0, float(i % 5) / 4.0))
		point.y += 12.0 * life * life
		var tip := point + axis.rotated(.7 * life * (1.0 if i % 2 == 0 else -1.0)) * lerpf(15.0, 2.0, life)
		var color := LILAC if i % 3 == 0 else MINT
		canvas.draw_line(point, tip, Color(color, .80 * opacity), lerpf(2.8, .8, life), true)
		canvas.draw_circle(point, lerpf(2.2, .6, life), Color(HIGHLIGHT, .90 * opacity), true, -1.0, true)
