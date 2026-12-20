extends RefCounted

enum Particle { SPARK, STONE, HAZE }

const VIOLET := Color("ab68ff")
const LILAC := Color("dfb7ff")
const AQUA := Color("9ff2f5")
const AMBER := Color("ffc475")
const WAKE_LIFE := 0.52
const PARTICLE_CAP := 80
const GRAVITY := [128.0, 224.0, -12.0]
const FISSURES := [
	[Vector2(0, 1), Vector2(-10, 4), Vector2(-21, 2), Vector2(-32, 7), Vector2(-48, 5)],
	[Vector2(0, 1), Vector2(10, 3), Vector2(21, 2), Vector2(36, 6)],
	[Vector2(-12, 4), Vector2(-16, 8), Vector2(-25, 10)],
]
const COFFIN := [Vector2(-36, -2), Vector2(-23, -7), Vector2(19, -5),
	Vector2(34, 0), Vector2(19, 5), Vector2(-23, 7), Vector2(-36, -2)]

var _wake: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _marks: Array[Dictionary] = []
var _time := 0.0
var _wake_tick := 0.0
var _spark_tick := 0.0
var _random := RandomNumberGenerator.new()

func reset() -> void:
	_wake.clear()
	_particles.clear()
	_marks.clear()
	_time = 0.0
	_wake_tick = 0.0
	_spark_tick = 0.0
	_random.seed = 74693

func advance(delta: float, tail: Vector2, floor_y: float, power: float) -> void:
	_time += delta
	while not _wake.is_empty() and _time - float(_wake[0].born) > WAKE_LIFE:
		_wake.pop_front()
	_wake_tick -= delta
	if _wake_tick <= 0.0:
		_wake_tick = 0.031
		if _wake.is_empty() or tail.distance_squared_to(Vector2(_wake[-1].point)) > 4.0:
			_wake.append({"point": tail, "floor": floor_y, "born": _time, "power": power})
	_spark_tick -= delta
	if _spark_tick <= 0.0:
		_spark_tick = lerpf(0.13, 0.064, power)
		var drift := Vector2(_random.randf_range(-48.0, -19.0), _random.randf_range(-27.0, -8.0))
		add_particle(Particle.SPARK, tail, drift, AQUA if _random.randf() < 0.34 else LILAC,
			_random.randf_range(1.0, 1.75), 0.27, floor_y)

	for index in range(_particles.size() - 1, -1, -1):
		var item := _particles[index]
		if _time - float(item.born) >= float(item.life):
			_particles.remove_at(index)
			continue
		var point: Vector2 = item.point
		var velocity: Vector2 = item.velocity
		velocity.y += float(GRAVITY[int(item.kind)]) * delta
		point += velocity * delta
		if point.y > float(item.floor) and velocity.y > 0.0:
			point.y = float(item.floor)
			velocity.y *= -0.28
			velocity.x *= 0.72
		item.point = point
		item.velocity = velocity
	for index in range(_marks.size() - 1, -1, -1):
		if _time - float(_marks[index].born) > float(_marks[index].life):
			_marks.remove_at(index)

func add_particle(kind: Particle, point: Vector2, velocity: Vector2, ink: Color, size: float,
		life: float, floor_y: float) -> void:
	if _particles.size() >= PARTICLE_CAP:
		_particles.pop_front()
	_particles.append({"kind": kind, "point": point, "velocity": velocity, "ink": ink,
		"size": size, "life": life, "born": _time, "floor": floor_y, "spin": _random.randf_range(-8.0, 8.0)})

func shovel(point: Vector2) -> void:
	_marks.append({"point": point, "born": _time, "life": 0.70, "land": false})
	for index in 12:
		var direction := Vector2.from_angle(_random.randf_range(-2.94, -0.22))
		add_particle(Particle.SPARK, point, direction * _random.randf_range(78.0, 158.0),
			AMBER if index % 3 == 0 else LILAC, _random.randf_range(1.05, 2.1),
			_random.randf_range(0.21, 0.43), point.y)
	for index in 5:
		var drift := Vector2(_random.randf_range(-65.0, 66.0), _random.randf_range(-74.0, -35.0))
		add_particle(Particle.STONE, point, drift, Color("9b91ad"), 2.9, 0.41, point.y)

func lift(tail: Vector2, floor_y: float) -> void:
	for index in 9:
		var drift := Vector2(_random.randf_range(-100.0, -28.0), _random.randf_range(-53.0, -13.0))
		add_particle(Particle.SPARK, tail + Vector2(_random.randf_range(-7.0, 3.0), 0), drift,
			AQUA if index % 3 == 0 else LILAC, _random.randf_range(1.05, 2.15), 0.36, floor_y)
	for index in 4:
		var drift := Vector2(-75.0 + index * 8.0, -11.0 - index * 6.0)
		add_particle(Particle.HAZE, tail, drift, VIOLET, 14.0 + index * 2.0, 0.39, floor_y)

func land(point: Vector2) -> void:
	_marks.append({"point": point, "born": _time, "life": 0.64, "land": true})
	for side: float in [-1.0, 1.0]:
		for index in 6:
			var start := point + Vector2(side * _random.randf_range(15.0, 45.0), -2.0)
			var drift := Vector2(side * _random.randf_range(42.0, 124.0), _random.randf_range(-43.0, -11.0))
			add_particle(Particle.HAZE, start, drift * 0.53, VIOLET.lerp(Color("c6b3ae"), index * 0.14),
				_random.randf_range(11.0, 19.0), _random.randf_range(0.29, 0.52), point.y)
			add_particle(Particle.SPARK, start, drift, AMBER if index % 3 == 0 else LILAC,
				_random.randf_range(1.1, 1.9), 0.26, point.y)

func paint_below(game, track: float, floor_point: Vector2, height: float, power: float) -> void:
	var canvas: Node2D = game.paint_target
	var grounded := 1.0 - smoothstep(7.0, 52.0, height)
	game.cemetery_view.halo(game, floor_point + Vector2(-4, 3), Vector2(142, 19), Color(VIOLET, power * grounded * 0.38))
	for mark in _marks:
		var point := Vector2(mark.point) - Vector2(track, 0)
		var age := _time - float(mark.born)
		var fade := pow(1.0 - clampf(age / float(mark.life), 0.0, 1.0), 1.45)
		if mark.land:
			paint_landing(game, point, age, fade)
		else:
			paint_shovel(game, point, age, fade)

	var path := PackedVector2Array()
	var threads := PackedVector2Array()
	var glow := PackedColorArray()
	var light := PackedColorArray()
	var filament := PackedColorArray()
	for index in _wake.size():
		var segment := _wake[index]
		var age := _time - float(segment.born)
		var progress := clampf(age / WAKE_LIFE, 0.0, 1.0)
		var fade := pow(1.0 - progress, 1.3) * float(segment.power)
		var point := Vector2(segment.point) - Vector2(track, 0)
		var ground_y := float(segment.floor)
		if index % 3 == 0 and ground_y - point.y < 26.0:
			game.cemetery_view.halo(game, Vector2(point.x, ground_y + 3), Vector2(68, 11), Color(VIOLET, 0.11 * fade))
		point.y -= age * 9.0
		path.append(point)
		threads.append(point + Vector2(0, (3.0 + 4.5 * progress) * sin(progress * TAU * 1.6)))
		glow.append(Color(VIOLET, 0.40 * fade))
		light.append(Color(LILAC, 0.79 * fade))
		filament.append(Color(AQUA, 0.61 * fade))
	if path.size() > 1:
		canvas.draw_polyline_colors(path, glow, 9.0, true)
		canvas.draw_polyline_colors(path, light, 2.15, true)
		canvas.draw_polyline_colors(threads, filament, 1.3, true)

func paint_shovel(game, point: Vector2, age: float, fade: float) -> void:
	var canvas: Node2D = game.paint_target
	var open := smoothstep(0.0, 0.17, age)
	var flash := 1.0 - smoothstep(0.01, 0.16, age)
	game.cemetery_view.halo(game, point + Vector2(0, 2), Vector2(83, 22), Color(VIOLET, 0.47 * fade))
	game.cemetery_view.halo(game, point - Vector2(0, 2), Vector2(29, 23), Color(AMBER, 0.82 * flash))
	for branch in FISSURES:
		var path := PackedVector2Array()
		for offset: Vector2 in branch:
			path.append(point + offset * maxf(0.01, open))
		canvas.draw_polyline(path, Color(VIOLET, 0.56 * fade), 4.8, true)
		canvas.draw_polyline(path, Color(LILAC, 0.91 * fade), 1.15, true)

func paint_landing(game, point: Vector2, age: float, fade: float) -> void:
	var canvas: Node2D = game.paint_target
	var radius := lerpf(25.0, 113.0, smoothstep(0.0, 0.48, age))
	var center := point + Vector2(0, 4)
	var ring := PackedVector2Array()
	for index in 28:
		var angle := TAU * float(index) / 27.0
		ring.append(center + Vector2(radius * cos(angle), radius * 0.105 * sin(angle)))
	game.cemetery_view.halo(game, center, Vector2(radius * 2.2, 24), Color(VIOLET, 0.39 * fade))
	canvas.draw_polyline(ring, Color(VIOLET, 0.58 * fade), 5.2, true)
	canvas.draw_polyline(ring, Color(AQUA, 0.85 * fade), 1.35, true)

	# The board's coffin-shaped seal flashes onto the paving as it lands.
	var stamp := PackedVector2Array()
	for offset: Vector2 in COFFIN:
		stamp.append(center + offset)
	var ink := Color(LILAC, 0.86 * fade * smoothstep(0.01, 0.085, age))
	canvas.draw_polyline(stamp, ink, 1.6, true)
	canvas.draw_line(center + Vector2(-12, 0), center + Vector2(12, 0), ink, 1.55, true)
	canvas.draw_line(center + Vector2(4, -4), center + Vector2(4, 4), ink, 1.55, true)

func paint_rim(game, rim: PackedVector2Array, lantern: Vector2, power: float) -> void:
	var canvas: Node2D = game.paint_target
	canvas.draw_polyline(rim, Color(VIOLET, 0.43 * power), 4.5, true)
	canvas.draw_polyline(rim, Color(LILAC, 0.74 * power), 1.25, true)
	var pulse := fposmod(_time * 1.4, 1.0) * 2.0
	var segment := mini(1, floori(pulse))
	var hot := rim[segment].lerp(rim[segment + 1], pulse - segment)
	game.cemetery_view.halo(game, hot, Vector2(30, 12), Color(AQUA, 0.74 * power))
	game.cemetery_view.halo(game, lantern, Vector2(27, 30), Color(AMBER, 0.26 * power + 0.16))
	for end in [rim[0], rim[2]]:
		game.cemetery_view.halo(game, end, Vector2(18, 11), Color(LILAC, 0.53 * power))
		canvas.draw_circle(end, 1.25, Color(AQUA, 0.80 * power), true, -1.0, true)

func paint_particles(game, track: float) -> void:
	var canvas: Node2D = game.paint_target
	for item in _particles:
		var point := Vector2(item.point) - Vector2(track, 0)
		var age := _time - float(item.born)
		var progress := clampf(age / float(item.life), 0.0, 1.0)
		var fade := pow(1.0 - progress, 1.35)
		var size := float(item.size)
		var ink: Color = item.ink
		match int(item.kind):
			Particle.SPARK:
				var velocity: Vector2 = item.velocity
				var streak := velocity.limit_length(88.0) * (0.053 + 0.027 * fade)
				canvas.draw_line(point, point - streak, Color(ink, 0.76 * fade), size, true)
				canvas.draw_circle(point, 0.85 * size * fade, Color(ink.lightened(0.52), fade), true, -1.0, true)
			Particle.STONE:
				var edge := Vector2.from_angle(age * float(item.spin)) * size
				var triangle := PackedVector2Array([point + edge, point + edge.orthogonal(), point - edge * 0.83])
				canvas.draw_colored_polygon(triangle, Color(ink, fade))
			Particle.HAZE:
				game.cemetery_view.halo(game, point, Vector2(2.8, 1.55) * size * (1.0 + progress * 0.45), Color(ink, 0.32 * fade))
