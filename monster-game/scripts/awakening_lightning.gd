extends RefCounted
## World-space sparks follow the same ground and impact point as the shockwave.

const TEAL := Color("2bffc2")
const MINT := Color("e0ffe8")
const VIOLET := Color("9b78ff")
const STONE_STEP := 34.0

static func noise(index: int, seed: float) -> float:
	return 2.0 * fposmod(sin(float(index) * 71.67 + seed) * 9417.53, 1.0) - 1.0

static func spine(canvas: Node2D, points: PackedVector2Array, alpha: float, width: float) -> void:
	canvas.draw_polyline(points, Color(VIOLET, 0.26 * alpha), width * 3.3, true)
	canvas.draw_polyline(points, Color(TEAL, 0.44 * alpha), width * 1.9, true)
	canvas.draw_polyline(points, Color(TEAL, 0.94 * alpha), width, true)
	canvas.draw_polyline(points, Color(MINT, alpha), width * 0.41, true)

static func forks(canvas: Node2D, points: PackedVector2Array, alpha: float, time: float, seed: float, distance: float, stride: int) -> void:
	for index in range(2, points.size() - 1, stride):
		var start := points[index]
		var sign_y := -1.0 if noise(index, seed) < 0.45 else 1.0
		var reach := distance * (0.55 + 0.22 * noise(index, seed + 10.0) + 0.20 * sin(time * 15.0 + index))
		var turn := Vector2(-0.58, sign_y).rotated(0.29 * noise(index, seed + 3.1))
		var elbow := start + turn * reach * 0.57
		var tip := start + turn * reach - Vector2(reach * 0.38, sign_y * 3.0)
		var path := PackedVector2Array([start, elbow, tip])
		canvas.draw_polyline(path, Color(VIOLET, 0.40 * alpha), 5.4, true)
		canvas.draw_polyline(path, Color(MINT, 0.75 * alpha), 1.55, true)

static func road(canvas: Node2D, r, wave: Dictionary, reach: float, alpha: float, time: float) -> void:
	var tip := float(wave.front)
	var origin := tip - reach
	var track := PackedVector2Array()
	var head_x := tip - float(r.world_px)
	var start_x := origin - float(r.world_px)
	var start := Vector2(start_x, r.ground_y(start_x) - 1.0)
	track.append(start)
	var start_stone := ceili(origin / STONE_STEP)
	var end_stone := floori(tip / STONE_STEP)
	var seed := float(wave.from) * 0.045
	var sharpness := 17.0 if wave.strong else 9.0
	for stone in range(start_stone, end_stone + 1):
		var x := float(stone) * STONE_STEP + 9.0 * noise(stone, seed)
		if x < origin + 4.0 or x > tip - 4.0:
			continue
		var u := (x - origin) / reach
		var local_x := x - float(r.world_px)
		var rough := 0.76 * noise(stone, seed + 77.1) + 0.24 * sin(time * 23.0 + float(stone) * 4.2)
		var y := float(r.ground_y(local_x)) - 3.0 + sin(u * PI) * sharpness * rough
		track.append(Vector2(local_x, y))
	var head := Vector2(head_x, r.ground_y(head_x) - 2.0)
	track.append(head)
	if track.size() >= 2:
		spine(canvas, track, alpha, 6.3 if wave.strong else 4.1)
		forks(canvas, track, alpha, time, seed, 39.0 if wave.strong else 24.0, 3)
		canvas.draw_circle(head, 3.5 if wave.strong else 2.2, Color(MINT, alpha), true, -1.0, true)

static func impact(canvas: Node2D, at: Vector2, palm: Vector2, age: float, seed: float) -> void:
	var alpha := smoothstep(0.0, 0.069, age) * (1.0 - smoothstep(0.19, 0.43, age))
	if alpha <= 0.0:
		return
	var guide := palm - at
	var side := guide.orthogonal().normalized()
	var bolt := PackedVector2Array([at])
	for i in range(1, 8):
		var u := float(i) / 8.0
		var bend := noise(i, seed) * 28.0 + sin(age * 30.0 + i * 3.1) * 7.0
		bolt.append(at + guide * u + side * sin(u * PI) * bend)
	bolt.append(palm)
	spine(canvas, bolt, alpha, 6.9)
	forks(canvas, bolt, alpha, age, seed + 4.0, 46.0, 2)
	canvas.draw_circle(palm, 8.0 * alpha, Color(MINT, 0.92 * alpha), true, -1.0, true)

static func fissures(canvas: Node2D, at: Vector2, width: float, age: float, seed: float, alpha: float) -> void:
	var spread := smoothstep(0.0, 0.21, age)
	if spread <= 0.0:
		return
	for index in 3:
		var direction := -1.0 if index != 1 else 1.0
		var length := width * (0.44 + float(index) * 0.14) * spread
		var crack := PackedVector2Array([at])
		for i in range(1, 6):
			var u := float(i) / 5.0
			var x := at.x + u * length * direction
			var y := at.y + u * u * (6.0 + 9.0 * float(index)) + noise(i, seed + index * 11.8) * 8.0 * spread
			crack.append(Vector2(x, y))
		spine(canvas, crack, alpha * (0.65 - index * 0.09), 2.9)
