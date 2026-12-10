extends Node2D

const Assets = preload("special_bird_art.gd")
## A malha anima a arte original. As patas articuladas seguem o pedivela.

const DURATION := 3.2
const SOURCE_SIZE := Vector2(1536.0, 1024.0)
const ORIGIN := Vector2(774.0, 510.0)
const COLUMNS := 76
const ROWS := 52
const CHANNELS := 9
const WING_NEAR := Vector2(642.0, 310.0)
const WING_FAR := Vector2(1039.0, 399.0)
const NECK := Vector2(1012.0, 262.0)
const CRANK := Vector2(867.0, 788.0)
const BACK_CRANK := Vector2(928.0, 778.0)
const FLAME_SIZE := Vector2(299.0, 159.0)
const PLATE = preload("turbina_placa.gdshader")
const FIRE = preload("turbina_fogo.gdshader")
const PEDAL_PIVOT := Vector2(747.0, 975.0)
const SHIN_END := Vector2(659.0, 903.0)
const FOOT := [
	Vector2(639, 895), Vector2(675, 892), Vector2(693, 905), Vector2(724, 900),
	Vector2(755, 881), Vector2(784, 876), Vector2(801, 897), Vector2(817, 925),
	Vector2(817, 944), Vector2(818, 978), Vector2(808, 991), Vector2(737, 1010),
	Vector2(646, 988), Vector2(640, 952), Vector2(653, 937), Vector2(638, 924),
]
const LIMB_UV := [
	Vector2(775, 514), Vector2(743, 551), Vector2(706, 593), Vector2(668, 634),
	Vector2(636, 666), Vector2(612, 692), Vector2(601, 706), Vector2(609, 728),
	Vector2(625, 766), Vector2(641, 818), Vector2(653, 863), SHIN_END,
]

var sprite: Texture2D
var source_points := PackedVector2Array()
var coordinates := PackedVector2Array()
var vertices := PackedVector2Array()
var triangles := PackedInt32Array()
var weights := PackedFloat32Array()
var seconds := 0.0
var lean := 0.0
var drift := Vector2.ZERO
var upper_bellow := 0.0
var lower_bellow := 0.0
var throttle := 0.0
var boost_heat := 0.0
var boost_pitch := 0.0
var stumble := 0.0
var pedal_phase := 0.0
var near_pedal := Vector2.ZERO
var far_pedal := Vector2.ZERO
var plate: Node2D
var foreground: Node2D
var flame_nodes: Array[ColorRect] = []


func configure(source_path: String = Assets.BASE + "turbina/turbina.webp.bin") -> bool:
	sprite = Assets.texture(source_path,true)
	if sprite == null or sprite.get_size() != SOURCE_SIZE:
		return false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for row in range(ROWS + 1):
		for column in range(COLUMNS + 1):
			var uv := Vector2(float(column) / COLUMNS, float(row) / ROWS)
			var point := uv * SOURCE_SIZE
			coordinates.append(uv)
			source_points.append(point)
			weights.append_array(influences(point))
			if row < ROWS and column < COLUMNS:
				var a := row * (COLUMNS + 1) + column
				var b := a + COLUMNS + 1
				triangles.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	vertices.resize(source_points.size())
	var mask := Image.new()
	var mask_path: String = Assets.BASE + "turbina/turbina_placa.svg.bin"
	if mask.load_svg_from_string(FileAccess.get_file_as_string(mask_path)) != OK:
		return false
	plate = Node2D.new()
	var surface := ShaderMaterial.new()
	surface.shader = PLATE
	surface.set_shader_parameter("coverage", ImageTexture.create_from_image(mask))
	plate.material = surface
	plate.draw.connect(draw_body)
	add_child(plate)
	foreground = Node2D.new()
	foreground.draw.connect(draw_front)
	add_child(foreground)
	for index in range(2):
		var flame := ColorRect.new()
		flame.size = FLAME_SIZE
		flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var flame_material := ShaderMaterial.new()
		flame_material.shader = FIRE
		flame_material.set_shader_parameter("channel", float(index) * 1.8)
		flame.material = flame_material
		add_child(flame)
		move_child(flame, index)
		flame_nodes.append(flame)
	set_pose(0.0)
	return true


static func envelope(value: float, left: float, start: float, end: float, right: float) -> float:
	return smoothstep(left, start, value) * (1.0 - smoothstep(end, right, value))


static func pulse(value: float, start: float, peak: float, end: float) -> float:
	return smoothstep(start, peak, value) * (1.0 - smoothstep(peak, end, value))


func influences(point: Vector2) -> PackedFloat32Array:
	var x := point.x
	var y := point.y
	var wing_near := envelope(y, 91.0, 115.0, 265.0, 347.0) * (1.0 - smoothstep(583.0, 686.0, x))
	var wing_far := envelope(y, 276.0, 309.0, 425.0, 477.0) * smoothstep(1017.0, 1132.0, x)
	var head := smoothstep(956.0, 1260.0, x) * (1.0 - smoothstep(258.0, 344.0, y))
	var scarf := envelope(x, 430.0, 486.0, 734.0, 1034.0) * (1.0 - smoothstep(94.0, 147.0, y))
	var upper := envelope(y, 264.0, 356.0, 505.0, 606.0) * (1.0 - smoothstep(387.0, 578.0, x))
	var lower := envelope(y, 539.0, 606.0, 766.0, 863.0) * (1.0 - smoothstep(405.0, 604.0, x))
	var eyelid := 1.0 - smoothstep(.38, 1.42, ((point - Vector2(1354.0, 165.0)) / Vector2(57.0, 44.0)).length())
	var tail := envelope(x, 347.0, 432.0, 583.0, 705.0) * envelope(y, 165.0, 208.0, 315.0, 372.0)
	return PackedFloat32Array([wing_near, wing_far, head, scarf, upper, lower, eyelid, tail, (1028.0 - x) / 89.0])


func set_pose(clock: float) -> void:
	seconds = fposmod(clock, DURATION)
	var a := seconds * TAU / DURATION
	var anticipation := pulse(seconds, 1.16, 1.45, 1.71)
	stumble = pulse(seconds, 1.45, 1.93, 2.39) * (1.0 - boost_heat)
	var recovery := pulse(seconds, 1.92, 2.40, 2.96)
	var sputter := pulse(seconds, 1.38, 1.64, 2.06) * (1.0 - boost_heat)
	pedal_phase = 5.0 * a + .47 * sin(a - .7) - .76 * stumble + .48 * recovery + 2.1
	var flap := 8.0 * a + .62 * sin(2.0 * a) + recovery * 1.18
	var effort := sin(flap - .60)
	var sweep := .80 * effort + .20 * sin(2.0 * flap - .8)
	var wing_1 := -.129 - .300 * sweep - .106 * recovery
	var wing_2 := .102 + .277 * sin(flap - .82) + .10 * recovery
	var neck_turn := -.04 * cos(flap - .39) + .091 * stumble - .077 * recovery
	var neck_shift := Vector2(-27.0 * anticipation + 36.0 * recovery, -18.0 * cos(flap - .39))
	var orbit := Vector2(165.0 * cos(pedal_phase), 129.0 * sin(pedal_phase))
	near_pedal = CRANK + orbit
	far_pedal = BACK_CRANK - orbit * .91
	var flash := .5 + .5 * sin(2.0 * pedal_phase + 1.9)
	upper_bellow = 33.0 * cos(pedal_phase + .26) + 8.0 * recovery
	lower_bellow = 35.0 * cos(pedal_phase + PI + .26) + 5.0 * recovery
	throttle = clampf(.66 + .27 * recovery - .56 * sputter + .14 * flash, .10, 1.0)
	lean = .045 * sin(3.0 * a + .55) + .17 * stumble - .13 * recovery
	lean += .026 * (stumble + recovery) * sin(16.0 * a)
	drift = Vector2(28.0 * sin(2.0 * a) - 81.0 * stumble + 62.0 * recovery,
		22.0 * sin(3.0 * a - .43) + 161.0 * stumble - 99.0 * recovery - 25.0 * anticipation)
	throttle = lerpf(throttle, .99, boost_heat)
	lean = lerpf(lean, -.035, boost_heat) + boost_pitch
	drift *= lerpf(1.0, .40, boost_heat)
	var blink := maxf(pulse(seconds, .66, .744, .831), pulse(seconds, 1.58, 1.69, 1.805))
	for index in source_points.size():
		var p := source_points[index]
		var k := index * CHANNELS
		var q := p
		q += ((p - WING_NEAR).rotated(wing_1) - (p - WING_NEAR)) * weights[k]
		q += ((p - WING_FAR).rotated(wing_2) - (p - WING_FAR)) * weights[k + 1]
		q += (((p - NECK).rotated(neck_turn) - (p - NECK)) + neck_shift) * weights[k + 2]
		q.y += (23.0 * sin(6.0 * a - weights[k + 8]) + 8.0 * sin(12.0 * a - weights[k + 8] * .72)) * weights[k + 3]
		q.x += upper_bellow * weights[k + 4] + lower_bellow * weights[k + 5]
		q.y += -blink * (p.y - 167.0) * weights[k + 6] * .63
		q.y += 9.0 * sin(flap - .42) * weights[k + 7]
		vertices[index] = point_in_pose(q)
	for index in range(2):
		var flame := flame_nodes[index]
		var outlet := point_in_pose(nozzle(index))
		flame.rotation = lean
		flame.position = outlet - Vector2(FLAME_SIZE.x, FLAME_SIZE.y * .5).rotated(lean)
		var material := flame.material as ShaderMaterial
		material.set_shader_parameter("phase", a)
		material.set_shader_parameter("power", clampf(throttle + .10 * cos(pedal_phase + index * PI), .07, 1.0))
	queue_redraw()
	plate.queue_redraw()
	foreground.queue_redraw()


func nozzle(index: int) -> Vector2:
	return Vector2(218.0 + upper_bellow, 440.0) if index == 0 else Vector2(209.0 + lower_bellow, 700.0)


func point_in_pose(point: Vector2) -> Vector2:
	return (point - ORIGIN).rotated(lean) + drift


func wisps() -> void:
	var strength := clampf((throttle + .44) * 1.35, .0, .78)
	for exhaust in range(2):
		var outlet := nozzle(exhaust)
		var cough := seconds - 1.49 - exhaust * .118
		var puff_opacity := pulse(cough, .0, .11, .48) * (1.0 - boost_heat)
		if puff_opacity > .0:
			for puff in range(4):
				var drift_x := 315.0 * cough + puff * 11.0
				var offset := Vector2(-27.0 - drift_x, 3.0 - 164.0 * cough + 12.0 * sin(puff * 1.97))
				var point := point_in_pose(outlet + offset)
				draw_circle(point, 10.0 + 37.0 * cough + puff * 1.7,
					Color(.30, .22, .36, .21 * puff_opacity), true, -1.0, true)
		for index in range(7):
			var life := fposmod(seconds / DURATION * 11.0 + index * .137 + exhaust * .23, 1.0)
			var offset := Vector2(-172.0 - 131.0 * life - float(index % 3) * 7.0,
				sin(float(index) * 2.34 + life * 2.8) * (7.0 + 25.0 * life))
			var opacity := strength * sin(life * PI) * (1.0 - .42 * life)
			var head := point_in_pose(outlet + offset)
			draw_line(head, head - Vector2(5.0 + 16.0 * life, lean * 14.0), Color(.39, .96, .82, opacity), 2.6 + 2.0 * life, true)


func knee_position(hip: Vector2, ankle: Vector2, upper: float, lower: float, bend: float) -> Vector2:
	var direction := (ankle - hip).normalized()
	var distance := clampf(hip.distance_to(ankle), absf(upper - lower) + 1.0, upper + lower - 1.0)
	var axis := (upper * upper - lower * lower + distance * distance) / (2.0 * distance)
	var height := sqrt(maxf(0.0, upper * upper - axis * axis))
	return hip + direction * axis + Vector2(-direction.y, direction.x) * bend * height


func draw_arm(canvas: CanvasItem, start: Vector2, end: Vector2, width: float, dark: bool) -> void:
	var a := point_in_pose(start)
	var b := point_in_pose(end)
	var ink := Color("#281918")
	var shadow := Color("#704022") if not dark else Color("#583020")
	var brass := Color("#b87d35") if not dark else Color("#8a532a")
	var gleam := Color("#edc071") if not dark else Color("#b98149")
	canvas.draw_line(a, b, ink, width + 10.0, true)
	canvas.draw_circle(b, (width + 10.0) * .5, ink, true, -1.0, true)
	canvas.draw_line(a, b, shadow, width, true)
	canvas.draw_line(a - Vector2(0, 2), b - Vector2(0, 2), brass, width * .65, true)
	canvas.draw_line(a - Vector2(0, 5), b - Vector2(0, 5), gleam, 3.0, true)
	canvas.draw_circle(b, width * .29, brass, true, -1.0, true)
	canvas.draw_circle(b, width * .13, ink, true, -1.0, true)


func draw_leg(canvas: CanvasItem, hip: Vector2, ankle: Vector2, front: bool) -> void:
	var knee := knee_position(hip, ankle, 253.0 if front else 196.0, 207.0 if front else 194.0, 1.0 if front else -1.0)
	var before := knee.lerp(hip, .16)
	var after := knee.lerp(ankle, .20)
	var samples := PackedVector2Array([hip, hip.lerp(before, .22), hip.lerp(before, .48),
		hip.lerp(before, .72), before, before.lerp(knee, .42).lerp(knee.lerp(after, .42), .42),
		before.lerp(knee, .75).lerp(knee.lerp(after, .75), .75), after,
		after.lerp(ankle, .24), after.lerp(ankle, .52), after.lerp(ankle, .80), ankle])
	var positions := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var ink := Color("#2a1b1a")
	var tint := Color(.99, .96, .87, 1.0) if front else Color(.70, .64, .58, 1.0)
	for index in samples.size():
		var previous := maxi(index - 1, 0)
		var next := mini(index + 1, samples.size() - 1)
		var axis := (samples[next] - samples[previous]).normalized()
		var normal := Vector2(axis.y, -axis.x)
		var source_axis: Vector2 = (LIMB_UV[next] - LIMB_UV[previous]).normalized()
		var source_normal := Vector2(source_axis.y, -source_axis.x)
		var progress := float(index) / float(samples.size() - 1)
		var radius := lerpf(27.0, 14.5, progress) * (1.0 if front else .84)
		if index == 0:
			radius *= .52
		var sample_center := samples[index]
		var center := point_in_pose(sample_center)
		if index > 0:
			canvas.draw_line(point_in_pose(samples[index - 1]), center, ink, radius * 2.0 + 8.6, true)
		canvas.draw_circle(center, radius + 4.3, ink, true, -1.0, true)
		for lane in range(-1, 2):
			positions.append(point_in_pose(sample_center + normal * radius * lane))
			uvs.append((LIMB_UV[index] + source_normal * float(lane) * 10.5) / SOURCE_SIZE)
			colors.append(tint.darkened(.20) if lane == -1 else (tint.darkened(.08) if lane == 1 else tint))
		if index + 1 < samples.size():
			for column in range(2):
				var a := index * 3 + column
				indices.append_array(PackedInt32Array([a, a + 1, a + 3, a + 1, a + 4, a + 3]))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, positions,
		colors, uvs, PackedInt32Array(), PackedFloat32Array(), sprite.get_rid())


func draw_pedal(canvas: CanvasItem, contact: Vector2, front: bool) -> void:
	var foot_tilt := -.11 * cos(pedal_phase + (0.0 if front else PI)) - lean * .60
	var size := .93 if front else .80
	var heel := contact + (SHIN_END - PEDAL_PIVOT).rotated(foot_tilt) * size
	var hip := Vector2(775.0, 526.0) if front else Vector2(973.0, 568.0)
	draw_leg(canvas, hip, heel, front)
	var colors := PackedColorArray([Color.WHITE if front else Color(.78, .71, .64, 1.0)])
	var destination := PackedVector2Array()
	var uvs := PackedVector2Array()
	for uv: Vector2 in FOOT:
		destination.append(point_in_pose(contact + (uv - PEDAL_PIVOT).rotated(foot_tilt) * size))
		uvs.append(uv / SOURCE_SIZE)
	canvas.draw_polygon(destination, colors, uvs, sprite)


func draw_body() -> void:
	RenderingServer.canvas_item_add_triangle_array(plate.get_canvas_item(), triangles, vertices,
		PackedColorArray([Color.WHITE]), coordinates, PackedInt32Array(), PackedFloat32Array(), sprite.get_rid())


func draw_front() -> void:
	draw_arm(foreground, CRANK, near_pedal, 25.0, false)
	foreground.draw_circle(point_in_pose(CRANK), 25.0, Color("#322120"), true, -1.0, true)
	foreground.draw_circle(point_in_pose(CRANK), 19.5, Color("#b57937"), true, -1.0, true)
	var ridge := point_in_pose(CRANK + Vector2(cos(pedal_phase), sin(pedal_phase)) * 11.0)
	foreground.draw_circle(ridge, 5.2, Color("#f2c674"), true, -1.0, true)
	draw_pedal(foreground, near_pedal, true)


func _draw() -> void:
	if sprite == null:
		return
	wisps()
	draw_arm(self, Vector2(568, 695), CRANK, 43.0, true)
	draw_arm(self, CRANK, BACK_CRANK, 28.0, true)
	draw_arm(self, BACK_CRANK, far_pedal, 23.0, true)
	draw_pedal(self, far_pedal, false)
