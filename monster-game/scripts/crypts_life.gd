extends RefCounted

const SpriteMesh = preload("res://scripts/chapel_sprite_mesh.gd")
const Water = preload("res://scripts/crypts_water.gd")
const ART := "criptas-depth/vida/"
const EEL := Vector2(0.072, 0.319)
const DUCK := Vector2(0.294, 0.551)
const SUB := Vector2(0.626, 0.946)
const NEWTS := [
	{"interval": Vector2(0.445, 0.663), "from": 0.15, "to": 0.88, "depth": 0.875, "width": 98.0},
	{"interval": Vector2(0.479, 0.714), "from": 0.18, "to": 0.92, "depth": 0.849, "width": 73.0},
	{"interval": Vector2(0.736, 0.913), "from": 0.86, "to": 0.46, "depth": 0.877, "width": 83.0},
]

static func progress(section: float, interval: Vector2) -> float:
	return inverse_lerp(interval.x, interval.y, section)

static func visibility(phase: float) -> float:
	return smoothstep(0.0, 0.13, phase) * (1.0 - smoothstep(0.86, 1.0, phase))

static func swim_frame(clock: float, rate: float) -> int:
	return posmod(floori(clock * rate), 4)

static func duck_reveal(phase: float) -> float:
	return smoothstep(0.36, 0.54, phase)

func paint_underwater(painter, canvas: Node2D, water: Water, panorama: Rect2, clip: Vector2,
		floor_y: float, section: float, clock: float) -> void:
	paint_eel(painter, canvas, water, panorama, clip, floor_y, progress(section, EEL), clock)
	paint_sub(painter, canvas, water, panorama, clip, floor_y, progress(section, SUB), clock)
	for index in range(NEWTS.size()):
		var lane: Dictionary = NEWTS[index]
		paint_newt(painter, canvas, water, panorama, clip, floor_y, progress(section, lane.interval), lane, index, clock)

func paint_eel(painter, canvas: Node2D, water: Water, panorama: Rect2, clip: Vector2,
		floor_y: float, phase: float, clock: float) -> void:
	var alpha := visibility(phase)
	if alpha <= 0.006:
		return
	var sprite: Texture2D = painter.landscape(ART + "enguia")
	if sprite == null:
		return
	var beat := sin(clock * 2.7)
	var center := project(panorama, Vector2(lerpf(0.075, 0.675, phase), 0.851 + 0.011 * sin(phase * TAU)))
	center.y += beat * 5.3
	var size := atlas_size(sprite, 4, 242.0, 83.0)
	var lure := center + Vector2(size.x * 0.37, -size.y * 0.27 + beat * 2.4)
	var halo := Rect2(lure - Vector2(31.0, 21.0), Vector2(62.0, 42.0))
	paint_piece(canvas, sprite, center, size, 4, swim_frame(clock, 4.9), 1.0, beat * 0.047,
		clip, floor_y - 3.0, Color(0.92, 1.0, 1.0, alpha * 0.95))
	painter.draw_clipped(canvas, painter.mist_texture(), halo, Color(0.96, 0.64, 0.29, alpha * (0.26 + 0.09 * beat)), clip.x, clip.y)
	var surface := project(panorama, Vector2(0.0, 0.815)).y
	paint_bubbles(canvas, water, center + Vector2(size.x * 0.35, -size.y * 0.08), surface, 1.0, clip, alpha, clock, 2)
	water.wake(canvas, Vector2(center.x - 10.0, surface), 1.0, clip, clock, alpha * 0.45)

func paint_newt(painter, canvas: Node2D, water: Water, panorama: Rect2, clip: Vector2,
		floor_y: float, phase: float, lane: Dictionary, index: int, clock: float) -> void:
	var alpha := visibility(phase)
	if alpha <= 0.006:
		return
	var sprite: Texture2D = painter.landscape(ART + "tritao")
	if sprite == null:
		return
	var direction := signf(float(lane.to) - float(lane.from))
	var cycle := clock * (4.7 + index * 0.52) + index * 2.8
	var puff := index == 2 and phase > 0.34 and phase < 0.69
	var wiggle := sin(cycle * 0.68)
	var climb := 0.066 * smoothstep(0.51, 0.92, phase) if index == 2 else 0.0
	var center := project(panorama, Vector2(lerpf(float(lane.from), float(lane.to), phase), float(lane.depth) - climb))
	center.y += wiggle * 6.0
	var frame := 3 if puff else posmod(floori(cycle), 3)
	var size := atlas_size(sprite, 4, float(lane.width), 45.0)
	paint_piece(canvas, sprite, center, size, 4, frame, direction, wiggle * 0.11,
		clip, floor_y - 3.0, Color(0.76, 0.96, 0.91, alpha * 0.90))
	var surface := project(panorama, Vector2(0.0, 0.811 if index != 0 else 0.847)).y
	paint_bubbles(canvas, water, center + Vector2(direction * size.x * 0.30, -1.0), surface,
		direction, clip, alpha * (0.94 if puff else 0.58), clock, 5 + index * 3)

func paint_sub(painter, canvas: Node2D, water: Water, panorama: Rect2, clip: Vector2,
		floor_y: float, phase: float, clock: float) -> void:
	var alpha := visibility(phase)
	if alpha <= 0.006:
		return
	var hull: Texture2D = painter.landscape(ART + "submarino")
	var screw: Texture2D = painter.landscape(ART + "helice")
	if hull == null or screw == null:
		return
	var roll := sin(clock * 2.09) * 0.061
	var center := project(panorama, Vector2(lerpf(0.273, 1.008, phase), 0.853 + 0.010 * sin(phase * TAU)))
	center.y += sin(clock * 2.8) * 5.1
	var size := atlas_size(hull, 1, 157.0, 62.0)
	var screw_at := center + Vector2(-size.x * 0.50, size.y * 0.10).rotated(roll)
	var light_at := center + Vector2(size.x * 0.41, size.y * 0.12).rotated(roll)
	var lumens := 0.25 + 0.08 * sin(clock * 4.1) + 0.045 * sin(clock * 12.9)
	var beam := Rect2(light_at - Vector2(9.0, 17.0), Vector2(149.0, 34.0))
	painter.draw_clipped(canvas, painter.mist_texture(), beam, Color(0.74, 0.90, 0.49, alpha * lumens), clip.x, clip.y)
	paint_piece(canvas, screw, screw_at, Vector2(27.0, 27.0), 1, 0, 1.0, clock * 14.7,
		clip, floor_y - 3.0, Color(0.77, 0.91, 0.83, alpha * 0.87))
	paint_piece(canvas, hull, center, size, 1, 0, 1.0, roll, clip, floor_y - 3.0, Color(0.91, 0.96, 0.75, alpha * 0.97))
	var surface := project(panorama, Vector2(0.0, 0.820)).y
	paint_bubbles(canvas, water, screw_at, surface, 1.0, clip, alpha, clock * 1.37, 14)

func paint_surface(painter, canvas: Node2D, water: Water, panorama: Rect2, clip: Vector2, section: float, clock: float) -> void:
	var phase := progress(section, DUCK)
	var alpha := visibility(phase)
	if alpha <= 0.006:
		return
	var toy: Texture2D = painter.landscape(ART + "patinho")
	var fin: Texture2D = painter.landscape(ART + "barbatana")
	if toy == null or fin == null:
		return
	var reveal := duck_reveal(phase)
	var afloat := project(panorama, Vector2(lerpf(0.828, 0.191, phase), 0.878))
	afloat.y += sin(clock * 2.5) * 2.7
	var bob := sin(clock * 5.4) * 3.9
	var duck_size := atlas_size(toy, 1, 67.0, 54.0)
	var fin_size := atlas_size(fin, 1, 44.0, 37.0)
	var duck_center := afloat + Vector2(0.0, duck_size.y * lerpf(0.64, -0.30, reveal) + bob * reveal)
	var slip := smoothstep(0.67, 0.88, phase)
	var fin_center := afloat + Vector2(duck_size.x * 0.25 + 37.0 * slip,
		lerpf(-fin_size.y * 0.42, -duck_size.y * 0.62, reveal) + bob * reveal + 18.0 * slip)
	water.wake(canvas, afloat + Vector2(11.0, 1.0), -1.0, clip, clock, alpha)
	paint_piece(canvas, toy, duck_center, duck_size, 1, 0, -1.0,
		(0.047 * sin(clock * 5.1) + 0.13 * sin(reveal * PI)) * reveal,
		clip, afloat.y + 1.9, Color(0.98, 0.98, 0.80, alpha))
	paint_piece(canvas, fin, fin_center, fin_size, 1, 0, 1.0, sin(clock * 5.1) * 0.106 + slip * 0.74,
		clip, afloat.y + 1.3, Color(0.72, 0.87, 0.87, alpha * (1.0 - smoothstep(0.78, 0.98, phase))))
	var splash := smoothstep(0.34, 0.49, phase) * (1.0 - smoothstep(0.49, 0.63, phase))
	water.ring(canvas, afloat, Vector2(24.0 + reveal * 20.0, 4.0 + reveal * 4.0), clip,
		Color(0.59, 0.89, 0.92, splash * alpha * 0.68), 1.5)
	var shine := Rect2(afloat - Vector2(48.0, -2.0), Vector2(95.0, 17.0))
	painter.draw_clipped(canvas, painter.mist_texture(), shine, Color(0.72, 0.58, 0.18, alpha * reveal * 0.41), clip.x, clip.y)

func paint_bubbles(canvas: Node2D, water: Water, origin: Vector2, surface: float, direction: float,
		clip: Vector2, alpha: float, clock: float, seed: int) -> void:
	var rise := maxf(15.0, origin.y - surface)
	for index in range(6):
		var phase := fposmod(clock * (0.44 + index * 0.025) + index * 0.161 + seed * 0.29, 1.0)
		var pos := origin + Vector2(-direction * phase * (34.0 + index * 4.3) + sin(clock * 4.2 + index) * 3.0,
			-phase * rise + float(index % 3) * 2.7)
		var radius := 1.25 + 0.63 * float(index % 4) + 0.53 * phase
		if pos.x - radius <= clip.x or pos.x + radius >= clip.y:
			continue
		var strength := sin(phase * PI) * alpha
		if phase > 0.90:
			water.ring(canvas, pos, Vector2(8.0 + phase * 7.0, 2.7), clip,
				Color(0.60, 0.91, 0.94, strength), 1.1)
		else:
			canvas.draw_circle(pos, radius, Color(0.56, 0.85, 0.90, strength * 0.92), false, 1.1, true)

func project(panorama: Rect2, uv: Vector2) -> Vector2:
	return panorama.position + panorama.size * uv

func atlas_size(texture: Texture2D, cols: int, width: float, max_height: float) -> Vector2:
	var aspect := texture.get_size() / Vector2(cols, 1)
	return Vector2(width, minf(max_height, aspect.y * width / aspect.x))

func paint_piece(canvas: Node2D, sprite: Texture2D, center: Vector2, size: Vector2,
		columns: int, frame: int, direction: float, rotation: float, clip: Vector2, floor_y: float, tint: Color) -> void:
	if center.x + size.x * 0.61 <= clip.x or center.x - size.x * 0.61 >= clip.y:
		return
	var cut := 1.0 / columns
	var pose := Transform2D(rotation, Vector2(direction, 1.0), 0.0, center)
	var mesh := SpriteMesh.new()
	mesh.add_sprite(Rect2(-size * 0.5, size), pose, Rect2(frame * cut, 0.0, cut, 1.0), clip, floor_y)
	mesh.draw(canvas, sprite, tint)
