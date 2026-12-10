extends RefCounted

const LIFE := 1.42
const LIMIT := 40
const PALE := Color("ffebb3")
const GOLD := Color("ffba48")
const COPPER := Color("c27432")
var sole := PackedVector2Array([
	Vector2(-13, 1), Vector2(-11, -3), Vector2(-5, -3.5), Vector2(0, -1.8),
	Vector2(6, -4.2), Vector2(11, -3), Vector2(12, 1), Vector2(9, 4),
	Vector2(1, 3.5), Vector2(-6, 1.9), Vector2(-10, 3.5),
])
var lids := PackedVector2Array([
	Vector2(-13, 0), Vector2(-7, -4), Vector2(0, -5.2), Vector2(7, -3.8),
	Vector2(13, 0), Vector2(7, 3), Vector2(0, 4), Vector2(-7, 3),
])
var sole_edge := sole.slice(1, 6)
var eye_edge := lids.slice(0, 5)

var prints: Array[Dictionary] = []
var previous: Dictionary = {}
var blink_count := 0

func clear() -> void:
	prints.clear()
	previous.clear()
	blink_count = 0

func step(run, event: Dictionary) -> void:
	if not event.has("scrap_rank"):
		return
	var phase := int(event.scrap_phase)
	var lane := int(event.scrap_rank)
	var side := 1.0 if phase % 2 == 0 else -1.0
	var p := Vector2(float(run.world_px) + float(event.x) + side * 8.0, float(event.y) + 2.4 + side * 1.8)
	var now := float(run.elapsed)
	var last: Dictionary = previous.get(lane, {})
	var trace := 0.0
	if lane == 0 and not last.is_empty():
		var last_pos: Vector2 = last.point
		var spacing := p.x - last_pos.x
		if spacing > 17.0 and spacing < 132.0 and absf(p.y - last_pos.y) < 9.0 and now - float(last.time) < 0.48:
			if run.has_floor((p.x + last_pos.x) * 0.5 - float(run.world_px)):
				trace = minf(spacing - 4.0, 69.0)
	var last_lane := mini(2, int(run.active_count()) - 1)
	var blinking := lane == last_lane and posmod(phase, 3) == 0
	if blinking:
		blink_count += 1
	prints.append({"point": p, "time": now, "trace": trace, "side": side, "eye": blinking})
	previous[lane] = {"point": p, "time": now}
	if prints.size() > LIMIT:
		prints.pop_front()

func update(clock: float) -> void:
	while not prints.is_empty() and clock - float(prints[0].time) >= LIFE:
		prints.pop_front()

func paint(c: Node2D, run, glow: Texture2D) -> void:
	var now := float(run.elapsed)
	for track in prints:
		var p: Vector2 = track.point - Vector2(run.world_px, 0.0)
		if p.x < float(run.view_left) - 37.0 or p.x > float(run.view_right) + 83.0:
			continue
		var age := now - float(track.time)
		var alpha := 1.0 - smoothstep(0.40, LIFE, age)
		var flare := 1.0 - smoothstep(0.045, 0.36, age)
		c.draw_texture_rect(glow, Rect2(p - Vector2(30, 10), Vector2(60, 20)), false, Color(GOLD, alpha * (0.43 + 0.35 * flare)))
		var trace := float(track.trace)
		if trace > 0.0:
			var end := p - Vector2(trace, 0.6)
			c.draw_line(end, p, Color(COPPER, alpha * 0.61), 3.0, true)
			c.draw_line(end.lerp(p, 0.29), p - Vector2(5, 0), Color(GOLD, alpha * 0.70), 1.5, true)
			c.draw_line(end.lerp(p, 0.67) - Vector2(0, 3), p - Vector2(10, 2), Color(PALE, alpha * 0.64), 1.0, true)
		c.draw_set_transform(p, float(track.side) * 0.09)
		c.draw_colored_polygon(sole, Color(GOLD, 0.89 * alpha))
		c.draw_polyline(sole_edge, Color(PALE, alpha), 1.4, true)
		c.draw_line(Vector2(-9, 0), Vector2(2, 1.2), Color(COPPER, 0.78 * alpha), 1.8, true)
		for toe in 3:
			c.draw_circle(Vector2(15.5 - float(toe) * 1.6, -2.4 + toe * 2.5), 2.2 - toe * 0.27,
				Color(PALE if toe == 0 else GOLD, alpha * 0.96), true, -1.0, true)
		c.draw_set_transform(Vector2.ZERO)
		if track.eye:
			paint_eye(c, p, age, alpha)
		if flare > 0.0:
			for i in 3:
				var spark := p + Vector2(-12.0 + i * 12.0 - age * 30.0, -3.0 - age * (21.0 + i * 13.0))
				c.draw_line(spark - Vector2(5.0 + age * 19.0, -2.4), spark, Color(PALE, flare * 0.85), 1.7, true)

func paint_eye(c: Node2D, p: Vector2, age: float, alpha: float) -> void:
	var opening := smoothstep(0.15, 0.30, age) * (1.0 - smoothstep(0.64, 0.83, age))
	if opening < 0.01:
		return
	var at := p - Vector2(1.0, 3.6 + 8.0 * opening)
	c.draw_set_transform(at, -0.16, Vector2(1.0, opening))
	c.draw_colored_polygon(lids, Color(PALE, alpha * 0.91))
	c.draw_polyline(eye_edge, Color(COPPER, alpha), 1.6, true)
	var iris := Vector2(3.4 * sin(age * TAU * 0.64), -0.3)
	c.draw_circle(iris, 4.2, Color(GOLD, alpha), true, -1.0, true)
	c.draw_circle(iris, 2.6, Color(0.16, 0.045, 0.05, alpha), true, -1.0, true)
	c.draw_circle(iris - Vector2(0.9, 1.1), 0.9, Color(PALE, alpha), true, -1.0, true)
	c.draw_set_transform(Vector2.ZERO)
