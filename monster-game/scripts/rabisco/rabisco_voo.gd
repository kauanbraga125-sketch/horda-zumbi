extends Node2D
## Deforms complete poses from a single atlas. The wings stay with the body.

const LOOP := 4.0
const CELL := 512.0
const ANCHOR := Vector2(253, 239)
const GRID := 35
const CHANNELS := 8
const ATLAS_PATH := "res://assets/art/bird_powers/rabisco/rabisco_poses.png"
static var atlas_texture: ImageTexture

var sprite_atlas: ImageTexture
var source := PackedVector2Array()
var vertices := PackedVector2Array()
var triangles := PackedInt32Array()
var samples: Array[PackedVector2Array] = []
var weights := PackedFloat32Array()
var frame := 0
var wobble := Vector2.ZERO

func load_art(path: String) -> bool:
	sprite_atlas = texture(path)
	if sprite_atlas == null:
		return false
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for _i in range(6):
		samples.append(PackedVector2Array())
	for y in range(GRID + 1):
		for x in range(GRID + 1):
			var pixel := Vector2(x, y) * CELL / GRID
			source.append(pixel)
			weights.append_array(influences(pixel))
			for pose in samples.size():
				var tile := Vector2(pose % 3, floori(pose / 3.0))
				samples[pose].append((tile * CELL + pixel) / Vector2(1536, 1024))
			if x < GRID and y < GRID:
				var a := y * (GRID + 1) + x
				var b := a + GRID + 1
				triangles.append_array(PackedInt32Array([a, a+1, b, a+1, b+1, b]))
	vertices.resize(source.size())
	set_flight(0)
	return true

static func texture(path := ATLAS_PATH) -> ImageTexture:
	if atlas_texture == null:
		var image := Image.load_from_file(path)
		if image == null or image.get_size() != Vector2i(1536, 1024):
			return null
		image.generate_mipmaps()
		atlas_texture = ImageTexture.create_from_image(image)
	return atlas_texture

static func portrait(canvas: Node2D, point: Vector2, height: float, time: float, tint: Color) -> void:
	var sheet := texture()
	if sheet == null:
		return
	var pose: int = [0, 1, 2, 1, 3, 4, 5, 3][posmod(floori(time * 4.0), 8)]
	var source_rect := Rect2(pose % 3 * CELL, floori(pose / 3.0) * CELL, CELL, CELL)
	canvas.draw_texture_rect_region(sheet, Rect2(point - Vector2.ONE * height * 0.5, Vector2.ONE * height), source_rect, tint)

static func band(x: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))

static func bell(t: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start, peak, t) * (1.0 - smoothstep(peak, end, t))

static func influences(p: Vector2) -> PackedFloat32Array:
	var head := smoothstep(303.0, 389.0, p.x) * (1.0 - smoothstep(178.0, 243.0, p.y))
	var jaw := smoothstep(356.0, 411.0, p.x) * band(p.y, 150.0, 165.0, 192.0, 215.0)
	var tail := (1.0 - smoothstep(188.0, 244.0, p.x)) * smoothstep(301.0, 420.0, p.y)
	var roller := band(p.x, 265.0, 310.0, 415.0, 443.0) * smoothstep(315.0, 366.0, p.y)
	var kit := band(p.x, 138.0, 193.0, 272.0, 314.0) * band(p.y, 62.0, 89.0, 170.0, 222.0)
	var gauge := 1.0 - smoothstep(.52, 1.54, ((p - Vector2(292, 95)) / Vector2(22, 41)).length())
	var outer_near := (1.0 - smoothstep(96.0, 177.0, p.x)) * (1.0 - smoothstep(401.0, 454.0, p.y))
	var outer_far := smoothstep(358.0, 476.0, p.x) * band(p.y, 190.0, 268.0, 380.0, 412.0)
	return PackedFloat32Array([head, jaw, tail, roller, kit, gauge, outer_near, outer_far])

static func swing(p: Vector2, pivot: Vector2, radians: float) -> Vector2:
	var d := p - pivot
	return d.rotated(radians) - d

func set_flight(clock: float) -> void:
	var t := fposmod(clock, LOOP)
	var loop_phase := t / LOOP * TAU
	var dip := bell(t, 1.33, 1.78, 2.18)
	var recovery := bell(t, 1.91, 2.28, 2.91)
	var cycle := 9.0 * t / LOOP + .20 * sin(loop_phase) + .15 * sin(2.0 * loop_phase - .55) + .28 * dip
	var beat := TAU * cycle
	var phase := fposmod(cycle, 1.0)
	frame = 0
	if phase >= .14 and phase < .30:
		frame = 5 if floori(cycle) in [2, 7] and phase > .167 else 1
	elif phase >= .30 and phase < .49:
		frame = 2
	elif phase >= .49 and phase < .64:
		frame = 3
	elif phase >= .64 and phase < .90:
		frame = 4
	var body_pitch := .029 * sin(beat - .54) + .131 * dip - .113 * recovery
	var head_pitch := .043 * sin(beat - 1.04) - .071 * dip + .058 * recovery
	var tail_pitch := .058 * sin(beat - 1.14) + .167 * dip - .10 * recovery
	var prop_pitch := .172 * sin(beat - 1.55) - .226 * dip + .126 * recovery
	var kit_pitch := -.024 * sin(beat + .42) - .048 * dip + .029 * recovery
	var gauge_pitch := .078 * sin(2.0 * beat + .40) + .103 * dip * sin(3.0 * beat)
	var close_beak := .30 + .28 * sin(beat - .40) + .37 * recovery
	wobble = Vector2(13.0 * sin(loop_phase + .4) - 35.0 * dip + 33.0 * recovery,
		15.0 * cos(beat - .84) + 51.0 * dip - 37.0 * recovery)
	for i in source.size():
		var p := source[i]
		var j := i * CHANNELS
		var q := p
		q += swing(p, Vector2(307, 210), head_pitch) * weights[j]
		q.y -= 25.0 * close_beak * weights[j+1]
		q += swing(p, Vector2(218, 310), tail_pitch) * weights[j+2]
		q += swing(p, Vector2(332, 332), prop_pitch) * weights[j+3]
		q += Vector2(6.0 * sin(beat - 1.02), -8.0 * sin(beat - .68)) * weights[j+3]
		q += swing(p, Vector2(228, 202), kit_pitch) * weights[j+4]
		q += swing(p, Vector2(289, 142), gauge_pitch) * weights[j+5]
		q += Vector2(8.0 * sin(beat - .81), 11.0 * sin(beat + .43 + p.x * .008)) * weights[j+6]
		q += Vector2(-3.0 * sin(beat - .48), 10.0 * sin(beat + .10 + p.x * .009)) * weights[j+7]
		vertices[i] = (q - ANCHOR).rotated(body_pitch) + wobble
	queue_redraw()

func _draw() -> void:
	if sprite_atlas == null:
		return
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), triangles, vertices,
		PackedColorArray([Color.WHITE]), samples[frame], PackedInt32Array(), PackedFloat32Array(), sprite_atlas.get_rid())

func roller_contact() -> Vector2:
	var grid_pos := Vector2(363, 441) * GRID / CELL
	var column := floori(grid_pos.x)
	var row := floori(grid_pos.y)
	var index := row * (GRID + 1) + column
	var top := vertices[index].lerp(vertices[index + 1], grid_pos.x - column)
	var bottom := vertices[index + GRID + 1].lerp(vertices[index + GRID + 2], grid_pos.x - column)
	return top.lerp(bottom, grid_pos.y - row)
