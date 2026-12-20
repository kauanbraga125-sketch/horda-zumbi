extends RefCounted

const SpriteMesh = preload("res://scripts/chapel_sprite_mesh.gd")
const Motion = preload("res://scripts/mausoleums_motion.gd")
const ART := "colina-depth/"
const DRACULA_PERCH := Vector2(0.381, 0.352)
const DRACULA_ARRIVAL := Vector2(0.136, 0.188)
const DRACULA_CHANGE := Vector2(0.216, 0.239)
const BAT_PASS := Vector2(0.230, 0.554)
const BAT_MOON_PASS := 0.466
const BAT_ORIGIN := Vector2(0.0, -31.0)
const PHANTOM_PASS := Vector2(0.331, 0.674)
const PHANTOM_TRACK := Vector2(0.987, 0.155)
const MASK_PAUSE := Vector2(0.407, 0.551)
const TOMB_SITE := 0.813
const TOMB_ART := "ossuario-depth/sarcofago"
const TOMB_RIM := 0.322
const TOMB_CENTER := 0.220

static func walk_fraction(phase: float) -> float:
	var pause := MASK_PAUSE.y - MASK_PAUSE.x
	return (phase - clampf(phase - MASK_PAUSE.x, 0.0, pause)) / (1.0 - pause)

static func phantom_frame(phase: float, clock: float) -> int:
	if phase >= MASK_PAUSE.x and phase < MASK_PAUSE.y:
		return 2
	if phase >= MASK_PAUSE.y and phase < MASK_PAUSE.y + 0.047:
		return 3
	return posmod(floori(clock * 4.8), 2)

static func phantom_x(panorama: Rect2, section: float, length: float, pan_travel: float, speed: float) -> float:
	var travelled := section - PHANTOM_PASS.x
	var duration := PHANTOM_PASS.y - PHANTOM_PASS.x
	var displacement := speed * length
	var origin := panorama.position.x + pan_travel * travelled + panorama.size.x * PHANTOM_TRACK.x
	var path := panorama.size.x * (PHANTOM_TRACK.y - PHANTOM_TRACK.x) + (displacement - pan_travel) * duration
	return origin + path * walk_fraction(travelled / duration) - displacement * travelled

static func bride_rise(distance: float) -> float:
	return smoothstep(-1210.0, -245.0, distance) * (1.0 - smoothstep(460.0, 1480.0, distance))

static func bride_frame(rise: float) -> int:
	return mini(3, floori(rise * 4.0))

static func bat_track(panorama: Rect2, clip: Vector2, section: float, travel: float) -> Vector2:
	var departure := panorama.position + panorama.size * DRACULA_PERCH + BAT_ORIGIN
	var moon := panorama.position + panorama.size * Motion.MOON + Vector2(0.0, 9.0)
	# Leave room for both wings at the crossing, including narrower mobile views.
	var camera_delta := (section - BAT_MOON_PASS) * travel
	moon.x = clampf(moon.x + camera_delta, clip.x + 76.0, clip.y - 83.0) - camera_delta
	if section <= BAT_MOON_PASS:
		var approach := clampf(inverse_lerp(BAT_PASS.x, BAT_MOON_PASS, section), 0.0, 1.0)
		var arc := sin(PI * approach)
		return departure.lerp(moon, smoothstep(0.0, 1.0, approach)) - Vector2(24.0, 69.0) * arc * (1.0 - approach)
	var climb := smoothstep(BAT_MOON_PASS, BAT_PASS.y, section)
	return moon.lerp(Vector2(moon.x - 112.0, panorama.position.y - 62.0), climb)

func paint_dracula(painter, canvas: Node2D, panorama: Rect2, clip: Vector2, section: float, clock: float, travel: float) -> void:
	if section < DRACULA_ARRIVAL.x or section >= BAT_PASS.y:
		return
	var changes := smoothstep(DRACULA_CHANGE.x, DRACULA_CHANGE.y, section)
	var wings_out := smoothstep(BAT_PASS.x, DRACULA_CHANGE.y, section)
	var boots := panorama.position + panorama.size * DRACULA_PERCH
	var cloak := boots + BAT_ORIGIN
	if changes < 0.998:
		var figure: Texture2D = painter.landscape(ART + "dracula")
		if figure != null:
			var arrives := smoothstep(DRACULA_ARRIVAL.x, DRACULA_ARRIVAL.y, section)
			var mask := Vector2(maxf(clip.x, boots.x - 29.0), clip.y)
			var step := Vector2(-48.0, -2.0) * (1.0 - arrives)
			var shade := Rect2(boots + step - Vector2(19.0, 3.0), Vector2(38.0, 9.0))
			painter.draw_clipped(canvas, painter.mist_texture(), shade, Color(0.04, 0.05, 0.095, 0.68 * (1.0 - changes)), mask.x, mask.y)
			var frame := 1 if section > 0.201 else 0
			var size := atlas_size(figure, 2, 57.0, 59.0)
			var scale := Vector2(lerpf(1.0, 0.30, changes), lerpf(1.0, 0.62, changes))
			var pose := Transform2D(sin(clock * 3.2) * 0.017, scale, 0.0, cloak + step)
			var bounds := Rect2(Vector2(-size.x * 0.5, -size.y - BAT_ORIGIN.y + 1.0), size)
			draw_sprite(canvas, figure, pose, bounds, 2, frame, mask, boots.y + 1.0, Color(0.88, 0.91, 0.97, 0.98 * (1.0 - wings_out)))
	var fold := sin(PI * changes)
	if fold > 0.002:
		var swirl := Rect2(cloak - Vector2(24.0, 19.0), Vector2(48.0, 38.0))
		painter.draw_clipped(canvas, painter.mist_texture(), swirl, Color(0.39, 0.19, 0.32, 0.52 * fold), clip.x, clip.y)
	if wings_out > 0.002:
		var wings: Texture2D = painter.landscape(ART + "morcego")
		if wings != null:
			var phase := clampf(inverse_lerp(BAT_PASS.x, BAT_PASS.y, section), 0.0, 1.0)
			var pos := bat_track(panorama, clip, section, travel)
			var beat := clock * 24.0
			pos.y += sin(beat * 0.5) * sin(phase * PI) * 3.7
			var size := atlas_size(wings, 2, lerpf(63.0, 48.0, phase), 56.0) * lerpf(0.46, 1.0, wings_out)
			var pose := Transform2D(-0.14 * sin(phase * TAU) + sin(beat) * 0.038, pos)
			var bounds := Rect2(-size * 0.5, size)
			draw_sprite(canvas, wings, pose, bounds, 2, 1 if sin(beat) > 0.0 else 0, clip, INF,
				Color(0.90, 0.94, 1.0, wings_out))

func paint_phantom(painter, canvas: Node2D, foot: Vector2, clip: Vector2, phase: float, clock: float) -> void:
	if foot.x < clip.x - 65.0 or foot.x > clip.y + 65.0:
		return
	var figure: Texture2D = painter.landscape(ART + "fantasma")
	if figure == null:
		return
	var frame := phantom_frame(phase, clock)
	var pulse := sin(clock * (2.7 if frame == 2 else 7.9))
	var size := atlas_size(figure, 4, 88.0, 103.0)
	var shade := Rect2(foot - Vector2(size.x * 0.51, 5.0), Vector2(size.x * 1.02, 13.0))
	painter.draw_clipped(canvas, painter.mist_texture(), shade, Color(0.044, 0.046, 0.082, 0.86), clip.x, clip.y)
	var pose := Transform2D(pulse * 0.031, Vector2(-1.0, 1.0), 0.0, foot)
	draw_sprite(canvas, figure, pose, Rect2(Vector2(-size.x * 0.5, -size.y + 2.0), size),
		4, frame, clip, foot.y + 4.0, Color("e8d5df"))

func paint_bride(painter, canvas: Node2D, tomb: Rect2, clip: Vector2, tint: Color, distance: float, clock: float) -> void:
	var rise := bride_rise(distance)
	if rise <= 0.002:
		return
	var character: Texture2D = painter.landscape(ART + "noiva")
	var stone: Texture2D = painter.landscape(TOMB_ART)
	if character == null or stone == null:
		return
	var rim := tomb.position.y + tomb.size.y * TOMB_RIM
	var center := tomb.position.x + tomb.size.x * TOMB_CENTER
	var size := atlas_size(character, 4, tomb.size.x * 0.37, 99.0)
	var lean := sin(clock * 2.3) * 0.039 * rise
	var lift := clampf(rise + 0.022 * sin(clock * 4.6) * rise, 0.0, 1.0)
	var pose := Transform2D(lean, Vector2(center, rim))
	var aperture := Vector2(maxf(clip.x, tomb.position.x + tomb.size.x * 0.034),
		minf(clip.y, tomb.position.x + tomb.size.x * 0.416))
	var pulse := lift * (0.53 + 0.32 * sin(clock * 8.9) * sin(clock * 8.9))
	var halo := Rect2(Vector2(center - 56.0, rim - 55.0), Vector2(112.0, 92.0))
	painter.draw_clipped(canvas, painter.mist_texture(), halo, Color(0.43, 0.71, 1.0, pulse * 0.52), clip.x, clip.y)
	var body := Rect2(Vector2(-size.x * 0.5, -size.y * lift), size)
	draw_sprite(canvas, character, pose, body, 4, bride_frame(rise), aperture, rim + 3.0, Color("e5edfb"))
	# The stone lip occludes her waist until she sits upright.
	var lip := SpriteMesh.new()
	var front := Rect2(tomb.position.x, rim, tomb.size.x, tomb.end.y - rim)
	lip.add_sprite(front, Transform2D.IDENTITY, Rect2(0.0, TOMB_RIM, 1.0, 1.0 - TOMB_RIM), clip, INF)
	lip.draw(canvas, stone, tint)
	for index in range(3):
		var age := fposmod(clock * 1.31 + index * 0.319, 1.0)
		var spark := Vector2(center + (index - 1) * 18.0 + sin(age * 4.0 + index) * 7.0, rim - 44.0 * age)
		if spark.x > clip.x + 2.0 and spark.x < clip.y - 2.0:
			canvas.draw_line(spark, spark + Vector2(1.7 + 2.2 * age, -4.0 * age),
				Color(0.68, 0.85, 1.0, pulse * sin(age * PI) * 0.81), 1.25, true)

func atlas_size(texture: Texture2D, count: int, width: float, max_height: float) -> Vector2:
	var proportion := texture.get_size() / Vector2(count, 1.0)
	return Vector2(width, minf(max_height, width * proportion.y / proportion.x))

static func draw_sprite(canvas: Node2D, texture: Texture2D, pose: Transform2D, bounds: Rect2, cells: int, cel: int,
		clip: Vector2, floor_y: float, tint: Color) -> void:
	if clip.y <= clip.x:
		return
	var mesh := SpriteMesh.new()
	var slice := 1.0 / cells
	mesh.add_sprite(bounds, pose, Rect2(cel * slice, 0.0, slice, 1.0), clip, floor_y)
	mesh.draw(canvas, texture, tint)
