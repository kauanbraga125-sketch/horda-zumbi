extends RefCounted

const ChapelCreatures = preload("res://scripts/chapel_creatures.gd")
const ChapelCrawlers = preload("res://scripts/chapel_crawlers.gd")
const ChapelFlights = preload("res://scripts/chapel_flights.gd")
const SOURCE_SIZE := Vector2(2172, 724)
const WAKE_PROGRESS := 0.31
const CHIMES := [0.25, 1.72, 3.20]
const BELL_PATCH := Rect2(620, 142, 134, 131)
const BELL := Vector2(686, 215)
const WINDOW := Vector2(1394, 447)
const DOOR := Vector2(694, 605)
const CANDLES := [
	Vector2(331, 574), Vector2(592, 584), Vector2(804, 588),
	Vector2(1194, 602), Vector2(1501, 591), Vector2(1869, 584),
]
const BAT_COUNT := 11

var creatures := ChapelCreatures.new()
var crawlers := ChapelCrawlers.new()
var flights := ChapelFlights.new()
var section_start := -INF
var age := -1.0
var next_chime := 0

func reset() -> void:
	section_start = -INF
	age = -1.0
	next_chime = 0

func advance(start: float, progress: float, dt: float) -> int:
	if section_start != start:
		reset()
		section_start = start
	if age < 0.0 and progress < WAKE_PROGRESS:
		return 0
	age = maxf(0.0, age) + dt
	var tolls := 0
	while next_chime < CHIMES.size() and age >= float(CHIMES[next_chime]):
		next_chime += 1
		tolls += 1
	return tolls

func time_for(start: float) -> float:
	return age if start == section_start else -1.0

static func project(panorama: Rect2, point: Vector2) -> Vector2:
	return panorama.position + point / SOURCE_SIZE * panorama.size

static func art_transform(panorama: Rect2) -> Transform2D:
	var scale := panorama.size / SOURCE_SIZE
	return Transform2D(Vector2(scale.x, 0.0), Vector2(0.0, scale.y), panorama.position)

static func glass_intensity(time: float) -> float:
	var build := smoothstep(0.23, 0.69, time) * (1.0 - smoothstep(5.7, 9.4, time))
	var pulse := 0.0
	for strike: float in CHIMES:
		var since := time - strike
		if since >= 0.0:
			pulse = maxf(pulse, exp(-since * 3.1))
	return build * (0.46 + 0.52 * pulse)

func paint_backdrop(painter, canvas: Node2D, picture: Texture2D, panorama: Rect2, span: Dictionary, clock: float) -> void:
	var clip := Vector2(span.left, span.right)
	var time := time_for(float(span.start))
	var scale := panorama.size / SOURCE_SIZE
	var glass := glass_intensity(time)
	flights.paint(painter, canvas, art_transform(panorama), clip, time)
	paint_bell(canvas, picture, panorama, clip, time)
	for i in range(CANDLES.size()):
		var flicker := 0.71 + 0.19 * sin(clock * 6.5 + i * 2.6) + 0.08 * sin(clock * 12.1 + i)
		var base := project(panorama, CANDLES[i])
		var hue := Color("ffc56e").lerp(Color("c592ff"), glass * 0.66)
		light(painter, canvas, base, Vector2(84, 72) * scale, Color(hue, 0.25 * flicker), clip)
		flame(canvas, base, flicker, clock * 2.9 + i, hue, clip)
	if glass > 0.001:
		light(painter, canvas, project(panorama, WINDOW), Vector2(264, 360) * scale,
			Color(0.84, 0.48, 1.0, glass * 0.45), clip)
		light(painter, canvas, project(panorama, Vector2(1393, 329)), Vector2(139, 127) * scale,
			Color(1.0, 0.76, 0.50, glass * 0.40), clip)
		light(painter, canvas, project(panorama, DOOR - Vector2(0, 42)), Vector2(116, 154) * scale,
			Color(0.55, 0.37, 1.0, glass * 0.38), clip)
	paint_bats(canvas, panorama, clip, time)

func paint_courtyard(painter, canvas: Node2D, panorama: Rect2, span: Dictionary) -> void:
	var time := time_for(float(span.start))
	if time < 0.0:
		return
	var clip := Vector2(span.left, span.right)
	var scenery_space := art_transform(panorama)
	crawlers.paint(painter, canvas, scenery_space, clip, time)
	creatures.paint_eyes(painter, canvas, scenery_space, clip, time)

func light(painter, canvas: Node2D, point: Vector2, size: Vector2, color: Color, clip: Vector2) -> void:
	painter.draw_clipped(canvas, painter.mist_texture(), Rect2(point - size * 0.5, size), color, clip.x, clip.y)

func flame(canvas: Node2D, base: Vector2, flicker: float, clock: float, color: Color, clip: Vector2) -> void:
	if base.x < clip.x + 5.0 or base.x > clip.y - 5.0:
		return
	var lift := 5.3 * flicker + 2.7
	var drift := sin(clock) * 1.6
	var shape := PackedVector2Array([base + Vector2(-2.6, 0), base + Vector2(-2.2, -lift * 0.55),
		base + Vector2(drift, -lift), base + Vector2(2.5, -lift * 0.64), base + Vector2(2.3, 0)])
	canvas.draw_colored_polygon(shape, Color(color, 0.76))
	canvas.draw_circle(base + Vector2(0, -2.4), 1.65, Color("fff1c6"), true, -1.0, true)

static func swing(time: float) -> float:
	var force := 0.0
	for strike: float in CHIMES:
		var since := time - strike + 0.24
		if since >= 0.0 and since < 1.56:
			force += sin(since * 8.4) * exp(-since * 1.75) * 27.0
	return force

func paint_bell(canvas: Node2D, picture: Texture2D, panorama: Rect2, clip: Vector2, time: float) -> void:
	var displacement := swing(time)
	if absf(displacement) < 0.08:
		return
	var bounds := Rect2(project(panorama, BELL_PATCH.position), BELL_PATCH.size / SOURCE_SIZE * panorama.size)
	if bounds.position.x < clip.x or bounds.end.x > clip.y:
		return
	# The outer rows and columns keep their coordinates, so the masonry meets
	# the original painting exactly while the bronze and clapper swing inside.
	const COLUMNS := 6
	const ROWS := 7
	var vertices := PackedVector2Array()
	var samples := PackedVector2Array()
	for row in range(ROWS + 1):
		var v := float(row) / ROWS
		var hanging := smoothstep(0.08, 0.74, v) * (1.0 - smoothstep(0.85, 1.0, v))
		for column in range(COLUMNS + 1):
			var u := float(column) / COLUMNS
			var edge := sin(PI * u)
			var source := BELL_PATCH.position + BELL_PATCH.size * Vector2(u, v)
			vertices.append(project(panorama, source))
			source.x -= displacement * edge * hanging
			samples.append(source / SOURCE_SIZE)
	var white := PackedColorArray([Color.WHITE])
	for row in range(ROWS):
		for column in range(COLUMNS):
			var a := row * (COLUMNS + 1) + column
			var b := a + COLUMNS + 1
			canvas.draw_polygon(PackedVector2Array([vertices[a], vertices[a + 1], vertices[b + 1], vertices[b]]),
				white, PackedVector2Array([samples[a], samples[a + 1], samples[b + 1], samples[b]]), picture)

func paint_bats(canvas: Node2D, panorama: Rect2, clip: Vector2, time: float) -> void:
	for i in range(BAT_COUNT):
		var flight := time - 1.50 - float(i) * 0.095
		var lifetime := 2.3 + float(i % 4) * 0.27
		if flight <= 0.0 or flight >= lifetime:
			continue
		var direction := -1.0 if i % 3 == 0 else 1.0
		var source := BELL + Vector2((100.0 + i * 12.0) * flight * direction,
			-68.0 * flight + 18.0 * sin(flight * 4.0 + i) - float(i % 4) * 9.0)
		var point := project(panorama, source)
		if point.x < clip.x + 18.0 or point.x > clip.y - 18.0:
			continue
		var size := 0.64 + (i % 4) * 0.24
		var flap := 6.4 * sin(time * (13.5 + float(i % 4)) + i * 1.9)
		var visible := smoothstep(0.0, 0.21, flight) * (1.0 - smoothstep(lifetime - 0.46, lifetime, flight))
		var shape := PackedVector2Array([Vector2(-14, flap), Vector2(-10, flap - 2), Vector2(-4, 1),
			Vector2(-2, -2), Vector2(0, 0), Vector2(2, -2), Vector2(4, 1), Vector2(10, flap - 2),
			Vector2(14, flap), Vector2(7, 4), Vector2(3, 3), Vector2(0, 6), Vector2(-3, 3), Vector2(-7, 4)])
		for j in range(shape.size()):
			shape[j] = point + shape[j] * size
		canvas.draw_colored_polygon(shape, Color(0.091, 0.065, 0.155, 0.95 * visible))
