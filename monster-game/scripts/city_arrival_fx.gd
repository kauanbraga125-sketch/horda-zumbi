extends RefCounted

const CART_HIT := 4.55
const CLOCK := Vector2(1604, 181)
const WARM := Color("ffd090")
const COOL := Color("aaecf0")
const INK := Color("141222")

var cart: Texture2D

static func pulse(clock: float, start: float, lifetime: float) -> float:
	var age := clock - start
	return exp(-4.0 * age / lifetime) if age >= 0 else 0.0

func paint_tunnel_mist(game, shot: Transform2D, clock: float, alpha: float) -> void:
	var scale := shot.x.length()
	var tunnel := smoothstep(0.20, 1.04, clock) * (1.0 - smoothstep(2.7, 4.54, clock))
	if tunnel <= 0.0:
		return
	for i in 5:
		var breeze := fposmod(clock * 0.27 + i * 0.26, 1.0)
		var point := Vector2(198.0 + breeze * 340.0, 592.0 + 17.0 * sin(i * 3.1 + breeze))
		game.cemetery_view.halo(game, shot * point, Vector2(247 + 99 * breeze, 38 + 31 * breeze) * scale,
			Color(0.53, 0.67, 0.75, sin(PI * breeze) * tunnel * 0.15 * alpha))

func paint_clock(canvas: Node2D, shot: Transform2D, clock: float, alpha: float, bell: float) -> void:
	var scale := shot.x.length()
	var t := clock - bell
	var tension := smoothstep(-0.82, -0.18, t) * (1.0 - smoothstep(-0.10, 0.0, t))
	var snap := smoothstep(-0.13, 0.13, t)
	var recoil := sin(19.0 * maxf(t, 0.0)) * exp(-maxf(t, 0.0) * 6.5)
	var center := shot * CLOCK
	var ink := Color("312430").lerp(Color("123044"), snap)
	var hour := Vector2.UP.rotated(lerpf(-0.28, 0.0, snap) - tension * 0.18 - recoil * 0.085)
	var minute := Vector2.UP.rotated(lerpf(-1.03, 0.0, snap) - tension * 0.38 + recoil * 0.25)
	canvas.draw_line(center - hour * 1.6 * scale, center + hour * 7.0 * scale, Color(ink, alpha), 1.75 * scale, true)
	canvas.draw_line(center - minute * 2.4 * scale, center + minute * 11.6 * scale, Color(ink, alpha), 1.25 * scale, true)
	canvas.draw_circle(center, 1.36 * scale, Color(ink, alpha), true, -1.0, true)
	for i in 6:
		var flight := t - 0.09 - 0.076 * i
		if flight <= 0.0 or flight > 2.4:
			continue
		var flank := -1.0 if i % 2 == 0 else 1.0
		var point := CLOCK + Vector2(flank * (37.0 + flight * (49.0 + 7.0 * i)),
			-39.0 - flight * (20.0 + 4.0 * i) + sin(flight * 7.0 + i) * 6.0)
		var flap := sin(flight * 28.0 + i) * 5.4
		var opacity := alpha * smoothstep(0.0, 0.15, flight) * (1.0 - smoothstep(1.6, 2.4, flight))
		canvas.draw_polyline(PackedVector2Array([shot * (point + Vector2(-8.0, flap)), shot * (point + Vector2(-4.0, -1.8)),
			shot * (point + Vector2(0.0, 2.0)), shot * (point + Vector2(4.0, -1.8)), shot * (point + Vector2(8.0, flap))]),
			Color("060814", opacity), 2.0 * scale, true)

func paint_cart(game, shot: Transform2D, center: Vector2, clock: float, alpha: float) -> void:
	if cart == null:
		return
	var canvas: Node2D = game.paint_target
	var age := maxf(0.0, clock - CART_HIT)
	var roll := 1.0 - exp(-age * 1.22)
	var exposed := smoothstep(CART_HIT - 0.04, CART_HIT + 0.39, clock)
	var tipping := (-0.32 * exposed + 0.17 * sin(age * 9.4) * exp(-age * 2.8)) * (1.0 - 0.24 * roll)
	var foot := center + Vector2(267.0 * roll, -4.0 * absf(sin(age * 13.0)) * exp(-age * 2.0))
	var scale := shot.x.length()
	var size := cart.get_size() * (143.0 / cart.get_height()) * scale
	game.cemetery_view.shadow(game, shot * (foot + Vector2(24, 4)), 180.0 * scale)
	var tint := Color("f3d2ad").lerp(Color("77a1af"), smoothstep(13.24, 14.45, clock))
	canvas.draw_set_transform(shot * foot, tipping)
	canvas.draw_texture_rect(cart, Rect2(-size * Vector2(0.31, 0.978), size), false, Color(tint, alpha))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_street_action(game, shot: Transform2D, center: Vector2, clock: float, opacity: float,
		claimed: Array[int]) -> void:
	var canvas: Node2D = game.paint_target
	paint_fruit(game, shot, center, clock, opacity, claimed)
	paint_debris(canvas, shot, clock, opacity)

func paint_fruit(game, shot: Transform2D, cart_foot: Vector2, clock: float, opacity: float,
		claimed: Array[int]) -> void:
	var age := clock - CART_HIT
	if age < 0.0 or age > 5.4:
		return
	var canvas: Node2D = game.paint_target
	var scale := shot.x.length()
	var away := 1.0 - smoothstep(4.0, 5.4, age)
	for i in 14:
		if i in claimed:
			continue
		var lag := i * 0.014
		var position := fruit_position(cart_foot, clock, i)
		var ground := cart_foot.y + 11 + 4.0 * float(i % 5)
		var radius := fruit_radius(i) * scale
		var alpha := away * opacity * smoothstep(lag, lag + 0.09, age)
		game.cemetery_view.halo(game, shot * Vector2(position.x, ground + 2.5),
			Vector2(radius * 3.4, radius * 1.10), Color(INK, alpha * 0.76))
		paint_orange(canvas, shot * position, radius, alpha)

static func fruit_position(cart_foot: Vector2, clock: float, index: int) -> Vector2:
	var t := maxf(clock - CART_HIT - index * 0.014, 0.0)
	var launch := Vector2(cart_foot.x + sin(index * 1.91) * 37.0, cart_foot.y - 69.0)
	var direction := 1.0 if index % 4 != 0 else -1.0
	var reach := (71.0 + index * 13.0) * direction
	var ground := cart_foot.y + 11.0 + 4.0 * float(index % 5)
	var arc := minf(t, 0.63)
	var landed := maxf(t - 0.63, 0.0)
	var bounce := fposmod(landed, 0.34) / 0.34
	var above := (1.0 - arc / 0.63) * (ground - launch.y + sin(PI * arc / 0.63) * (52.0 + index * 1.7))
	above += sin(PI * bounce) * exp(-landed * 2.85) * 19.0
	var x := launch.x + reach * (0.86 * t if t < 0.63 else 0.54 + 0.38 * (1.0 - exp(-landed * 1.1)))
	return Vector2(x, ground - above)

static func fruit_radius(index: int) -> float:
	return 3.5 + 0.64 * float(index % 5)

static func paint_orange(canvas: Node2D, point: Vector2, radius: float, alpha: float) -> void:
	canvas.draw_circle(point, radius * 1.26, Color(INK, alpha), true, -1.0, true)
	canvas.draw_circle(point, radius, Color("cf7327", alpha), true, -1.0, true)
	canvas.draw_circle(point + Vector2(-0.24, -0.36) * radius, radius * 0.55, Color(WARM, alpha * 0.8), true, -1.0, true)

func paint_debris(canvas: Node2D, shot: Transform2D, clock: float, opacity: float) -> void:
	var t := clock - CART_HIT
	var remaining := 1.0 - t / 1.08
	if t >= 0.0 and remaining >= 0.15:
		for i in 15:
			var speed := Vector2(61 + i * 11, -57 - 9 * (i % 5)).rotated(float(i % 3) * 0.51)
			var center := Vector2(955, 601) + speed * t + Vector2(0, 165 * t * t)
			var edge := Vector2(9, -3).rotated(t * 9.1 + i * 2.5) * remaining
			canvas.draw_polygon(PackedVector2Array([shot * center, shot * (center + edge),
				shot * (center + edge.rotated(1.53))]),
				PackedColorArray([Color(WARM, opacity * remaining * remaining)]))
	for i in range(17):
		var wind := clampf((clock - 4.6 - i * 0.33) / (1.72 + float(i % 4) * 0.39), 0.0, 1.0)
		if wind <= 0.0 or wind >= 1.0:
			continue
		var point := Vector2(620 + i * 69.2 + 169.0 * wind, 619 - 91.0 * sin(PI * wind) - 22.0 * sin(wind * 13.0 + i))
		var angle := 11.0 * wind + i * 0.14
		var horizontal := Vector2(8.6 + float(i % 4) * 2.0, 0).rotated(angle)
		var vertical := Vector2(0, 3.8).rotated(angle)
		canvas.draw_colored_polygon(PackedVector2Array([
			shot * (point - horizontal - vertical), shot * (point + horizontal - vertical),
			shot * (point + horizontal + vertical), shot * (point - horizontal + vertical),
		]), Color("e8d9b1", 0.70 * sin(PI * wind) * opacity))

func paint_rain(canvas: Node2D, shot: Transform2D, clock: float, alpha: float) -> void:
	for i in 60:
		var grain := fposmod(clock * (0.82 + (i % 4) * 0.11) + i * 0.6371, 1.0)
		var x := fposmod(i * 167.09 - grain * (178.0 + float(i % 7) * 7.0), 2172.0)
		var start := Vector2(x, -20 + grain * 744.0)
		var dash := Vector2(-4.5, 12) * (0.68 + float(i % 4) * 0.22)
		canvas.draw_line(shot * start, shot * (start + dash), Color(COOL, 0.12 * alpha * sin(PI * grain)), 1, true)

func paint_footsteps(canvas: Node2D, shot: Transform2D, point: Vector2, direction: float, age: float, alpha: float) -> void:
	var cycle := fposmod(age * 4.5, 1.0)
	for i in 3:
		var splash := fposmod(cycle + i * 0.18, 1.0)
		var center := point + Vector2(-direction * (14 + 22 * splash), 2.0)
		var edge := Vector2(-direction * (7 + 4 * i) * splash, -7.0 * sin(PI * splash))
		canvas.draw_line(shot * center, shot * (center + edge), Color(COOL, alpha * 0.31 * (1.0 - splash)), 1.3, true)

func paint_startle(canvas: Node2D, at: Vector2, zoom: float, age: float, alpha: float) -> void:
	var flash := sin(PI * clampf(age / 0.78, 0.0, 1.0))
	for i in 3:
		var bloom := Vector2.from_angle(-2.62 + i * 1.06)
		var begin := at + bloom * (15.0 + age * 21.0) * zoom
		var end := begin + bloom * (7.5 + i) * zoom
		canvas.draw_line(begin, end, Color(INK, alpha * flash), 5.0 * zoom, true)
		canvas.draw_line(begin, end, Color("ffdfb1", alpha * flash), 2.0 * zoom, true)
