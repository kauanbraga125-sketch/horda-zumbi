extends "res://scripts/vale_lago.gd"
## The machine lives in the clearing behind the race surface.

const BillArt = preload("res://scripts/bird_art.gd")
const MACHINE_SIZE := Vector2(1536, 1024)
const MACHINE_HEIGHT := 432.0
const FIELD_COLUMNS := 15
# Source coordinates of the aperture, extended under the metal lip.
const FIELD_PROFILE: Array[Vector3] = [
	Vector3(765, 1130, 355), Vector3(746, 1150, 369),
	Vector3(732, 1158, 388), Vector3(728, 1163, 412),
	Vector3(740, 1151, 436), Vector3(756, 1135, 463),
	Vector3(771, 1119, 487), Vector3(790, 1105, 514),
	Vector3(806, 1091, 539), Vector3(823, 1076, 565),
	Vector3(841, 1060, 592), Vector3(857, 1045, 618),
	Vector3(875, 1030, 643), Vector3(891, 1017, 669),
	Vector3(905, 1002, 692), Vector3(921, 988, 714),
	Vector3(934, 972, 736),
]
const MACHINE_COILS: Array[Vector2] = [Vector2(538, 67), Vector2(1287, 414)]
const MACHINE_CONTACTS: Array[Vector2] = [Vector2(963, 256), Vector2(1150, 437)]
const FIELD_DARK := Color("101b3c")
const FIELD_VIOLET := Color("7864c3")
const FIELD_CYAN := Color("65cddb")
const FIELD_WHITE := Color("d5fefa")
const BILL_BEGIN := 0.922
const BILL_END := 0.994

var night_machine: Texture2D
var machine_mesh := PackedInt32Array()

func prepare_night_machine(frame: Texture2D) -> void:
	night_machine = frame
	for row in range(FIELD_PROFILE.size() - 1):
		for column in range(FIELD_COLUMNS - 1):
			var a := row * FIELD_COLUMNS + column
			var b := a + FIELD_COLUMNS
			machine_mesh.append_array(PackedInt32Array([a, a + 1, b + 1, a, b + 1, b]))

func machine_point(box: Rect2, source: Vector2) -> Vector2:
	return box.position + source * box.size / MACHINE_SIZE

func night_machine_box(travel: float, length: float) -> Rect2:
	var foot := Vector2(screen_x(travel, length, 0.99, 0.65) + 276.0, FLOOR - 39.0)
	var size := MACHINE_SIZE * (MACHINE_HEIGHT / MACHINE_SIZE.y)
	return Rect2(foot - size * Vector2(0.51, 0.94), size)

func bill_progress(travel: float, length: float) -> float:
	return (travel / length - BILL_BEGIN) / (BILL_END - BILL_BEGIN)

func bill_dread(phase: float) -> float:
	return smoothstep(0.30, 0.52, phase) * (1.0 - smoothstep(0.71, 0.98, phase))

func paint_night_machine(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float,
		charged: bool, mist: Texture2D) -> void:
	var bank := night_machine_box(travel, length)
	if not bank.grow(220.0).intersects(clip):
		return
	var foot := bank.position + bank.size * Vector2(0.51, 0.94)
	var power := smoothstep(0.876, 0.967, travel / length) * (1.0 if charged else 0.27)
	var dread := bill_dread(bill_progress(travel, length))
	var pulse := 0.81 + 0.12 * sin(time * 4.7) + 0.07 * sin(time * 9.3)
	var core := machine_point(bank, Vector2(944, 493))
	light(canvas, core + Vector2(0.0, -54.0), Vector2(902.0, 692.0), Color(0.36, 0.56, 0.84, 0.27 * power), clip)
	light(canvas, foot + Vector2(18.0, 2.0), Vector2(bank.size.x * 1.12, 49.0), Color(0.05, 0.09, 0.12, 0.83), clip)
	paint_machine_field(canvas, bank, clip, time, maxf(dread * 0.9, power * pulse), dread)
	draw_clipped(canvas, night_machine, bank, clip, Rect2(Vector2.ZERO, night_machine.get_size()), Color("aabacb"))
	paint_machine_coils(canvas, bank, clip, time, maxf(power, dread * 0.82), dread)
	light(canvas, core + Vector2(-4.0, 1.0), Vector2(344.0, 248.0), Color(0.32, 0.72, 0.94, 0.30 * power * pulse), clip)
	light(canvas, Vector2(core.x - 65.0, foot.y - 20.0), Vector2(535.0, 92.0), Color(0.39, 0.82, 0.86, 0.47 * power), clip)
	for index in range(3):
		var drift := sin(time * (0.57 + index * 0.13) + index * 1.84)
		var size_mist := Vector2(637.0 - 63.0 * index, 101.0 + 19.0 * index)
		var at := Vector2(foot.x + drift * 77.0 + 53.0 * index, foot.y - 17.0 - 29.0 * index)
		var veil := Rect2(at - size_mist * 0.5, size_mist)
		var color := Color(0.49, 0.60, 0.72).lerp(Color(0.50, 0.81, 0.89), power * 0.75)
		color = color.lerp(Color("9a617c"), dread * 0.72)
		draw_clipped(canvas, mist, veil, clip, Rect2(Vector2.ZERO, mist.get_size()), Color(color, 0.50 - 0.073 * index))

func paint_machine_field(canvas: Node2D, box: Rect2, clip: Rect2, time: float, power: float, dread: float) -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for row in range(FIELD_PROFILE.size()):
		var band_edges := FIELD_PROFILE[row]
		var v := (band_edges.z - FIELD_PROFILE[0].z) / (FIELD_PROFILE[-1].z - FIELD_PROFILE[0].z)
		for column in range(FIELD_COLUMNS):
			var u := float(column) / (FIELD_COLUMNS - 1)
			var at := Vector2(lerpf(band_edges.x, band_edges.y, u), band_edges.z)
			points.append(machine_point(box, at))
			colors.append(machine_current_color(u, v, time, power, dread))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), machine_mesh, points, colors)
	for index in range(23):
		var age := fposmod(float(index) * 0.618 + time * (0.34 + float(index % 5) * 0.05), 1.0)
		var y := lerpf(14.8, 1.9, age)
		var edges := FIELD_PROFILE[floori(y)].lerp(FIELD_PROFILE[ceili(y)], fposmod(y, 1.0))
		var u := 0.51 + 0.31 * sin(index * 2.399 + time * (0.41 + 0.10 * float(index % 3)))
		var at := machine_point(box, Vector2(lerpf(edges.x, edges.y, u), edges.z))
		if clip.has_point(at):
			var alpha := sin(age * PI) * power
			canvas.draw_circle(at, 0.7 + float(index % 3) * 0.38, Color(FIELD_WHITE, alpha), true, -1.0, true)
			if index % 3 == 0:
				light(canvas, at, Vector2(17.0, 15.0), Color(FIELD_CYAN, alpha * 0.56), clip)

func machine_current_color(u: float, v: float, time: float, power: float, dread: float) -> Color:
	# A deep slow fold and a finer diagonal wave give the field two moving depths.
	var bend := 0.52 + 0.16 * sin(v * 6.7 + time * 1.63)
	var folds := sin((u - bend) * 15.0 + v * 6.4 - time * 2.8)
	var fine := sin(u * 31.0 - v * 16.0 + time * 3.9 + 2.2 * sin(v * 7.0 + time))
	var seam := smoothstep(0.51, 0.99, folds * 0.72 + fine * 0.28)
	var basin := (1.0 - smoothstep(0.04, 0.49, absf(u - bend))) * (1.0 - smoothstep(0.38, 0.96, v))
	var shade := FIELD_VIOLET.lerp(FIELD_CYAN, 0.53 + 0.40 * sin(v * 8.0 + time * 1.5))
	shade = shade.lerp(Color("eb6c63"), dread * 0.88)
	var field := FIELD_DARK.lerp(Color("361126"), dread).lerp(shade, (0.16 + 0.62 * basin + 0.19 * seam) * power)
	return field.lerp(FIELD_WHITE.lerp(Color("ffc08c"), dread), seam * basin * power * 0.84)

func paint_machine_coils(canvas: Node2D, box: Rect2, clip: Rect2, time: float, power: float, dread: float) -> void:
	var corona := FIELD_CYAN.lerp(Color("ff885d"), dread)
	var filament := FIELD_WHITE.lerp(Color("ffe7b2"), dread)
	for i in range(MACHINE_COILS.size()):
		var head := machine_point(box, MACHINE_COILS[i])
		var socket := machine_point(box, MACHINE_CONTACTS[i])
		var charge := smoothstep(0.42, 0.92, sin(time * 3.0 + i * 2.7)) * power
		light(canvas, head, Vector2(62.0, 73.0), Color(corona, 0.28 * power + 0.51 * charge), clip)
		light(canvas, socket, Vector2(62.0, 38.0), Color(FIELD_VIOLET, 0.61 * charge), clip)
		if charge < 0.17:
			continue
		var arc := PackedVector2Array()
		for step in range(13):
			var u := float(step) / 12.0
			var wiggle := sin(u * PI) * (9.0 * sin(step * 2.78 + time * 34.0) - 37.0)
			arc.append(head.lerp(socket, u) + Vector2(0.0, wiggle))
		canvas.draw_polyline(arc, Color(corona, charge * 0.44), 6.0, true)
		canvas.draw_polyline(arc, Color(filament, charge * 0.81), 1.6, true)

func paint_vale_burst(canvas: Node2D, clip: Rect2, at: Vector2, age: float, reach: float, tint: Color) -> void:
	if age <= 0.0 or age >= 1.0 or not clip.grow(reach * 1.4).has_point(at):
		return
	var shock := (1.0 - age) * (1.0 - age)
	var spread := reach * (1.0 - pow(1.0 - age, 2.3))
	light(canvas, at, Vector2.ONE * (reach * 0.86 + spread), Color(tint, shock * 0.70), clip)
	light(canvas, at, Vector2.ONE * (reach * 0.38 + spread * 0.29), Color(tint.lightened(0.44), shock * 0.92), clip)
	canvas.draw_arc(at, maxf(1.0, spread * 0.77), 0.0, TAU, 36, Color(tint, shock * 0.69), 2.1, true)
	for i in range(17):
		var angle := i * 2.399 + float(i % 4) * 0.19
		var direction := Vector2.from_angle(angle)
		var speed := lerpf(0.35, 1.14, fposmod(float(i) * 0.371, 1.0))
		var bit := at + direction * spread * speed + Vector2(0.0, reach * age * age * 0.34)
		var tail := bit - direction * reach * (0.05 + 0.14 * shock)
		if clip.has_point(bit):
			canvas.draw_line(tail, bit, Color(tint, (1.0 - age) * 0.72), 1.0 + shock * 2.0, true)
			canvas.draw_circle(bit, 0.9 + shock * 1.65, Color(tint.lightened(0.57), (1.0 - age) * 0.94), true, -1.0, true)

func paint_bill_manifestation(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float) -> void:
	var phase := bill_progress(travel, length)
	if phase < 0.0 or phase > 1.0:
		return
	var core := machine_point(night_machine_box(travel, length), Vector2(944, 493))
	var dread := bill_dread(phase)
	var blink := smoothstep(0.32, 0.408, phase) * (1.0 - smoothstep(0.43, 0.54, phase))
	# One eased closing and opening of the scene, beneath the gameplay HUD.
	canvas.draw_rect(clip, Color(0.11, 0.024, 0.075, dread * 0.45 + blink * 0.44))
	if blink > 0.01:
		var lid := clip.size.y * blink * 0.325
		paint_bill_lid(canvas, clip, lid, blink, false)
		paint_bill_lid(canvas, clip, lid, blink, true)
	light(canvas, core + Vector2(-102.0, -47.0), Vector2(758.0, 462.0), Color(0.78, 0.18, 0.19, dread * 0.40), clip)
	paint_vale_burst(canvas, clip, core, (phase - 0.13) / 0.55, 152.0, Color("e7bb75"))
	paint_bill_fissures(canvas, core, time, phase, dread)

	var out := smoothstep(0.12, 0.59, phase)
	var gone := smoothstep(0.77, 0.955, phase)
	var visibility := smoothstep(0.105, 0.25, phase) * (1.0 - gone)
	var floating := core + Vector2(-151.0 * out - gone * 42.0, 10.0 - 106.0 * out - gone * 20.0)
	floating.y += out * 6.0 * sin(time * 12.0)
	var height := lerpf(58.0, 192.0, out) * (1.0 - gone * 0.33)
	var gold := Color("ffcf7b").lerp(Color("f67165"), dread)
	light(canvas, floating, Vector2(229.0, 217.0) * out, Color(gold, visibility * 0.47), clip)
	light(canvas, Vector2(floating.x, FLOOR - 24.0), Vector2(223.0, 26.0), Color(gold, visibility * 0.25), clip)
	if visibility > 0.01:
		var rage := smoothstep(0.43, 0.54, phase)
		if rage < 0.999:
			BillArt.paint_bill(canvas, floating, height, time, Color(1.0, 0.96, 0.91, visibility * (1.0 - rage)))
		if rage > 0.001:
			var angry := BillArt.special_texture("bill_portal_raiva", "res://assets/art/bird_powers/bill/raiva.webp")
			var size := angry.get_size() * (height / angry.get_height())
			var form := Rect2(floating - size * 0.5, size)
			draw_clipped(canvas, angry, form, clip, Rect2(Vector2.ZERO, angry.get_size()), Color(1.0, 0.96, 0.88, visibility * rage))
	paint_bill_omens(canvas, clip, floating, time, dread)
	paint_vale_burst(canvas, clip, floating, (phase - 0.73) / 0.27, 146.0, Color("ffd082"))

func paint_bill_fissures(canvas: Node2D, core: Vector2, time: float, phase: float, dread: float) -> void:
	var split := smoothstep(0.413, 0.527, phase) * (1.0 - smoothstep(0.72, 0.92, phase))
	if split < 0.015:
		return
	var directions: Array[Vector2] = [Vector2(-394.0, -98.0), Vector2(-305.0, 145.0), Vector2(201.0, -159.0)]
	for i in range(directions.size()):
		var vein := PackedVector2Array()
		for j in range(11):
			var along := float(j) / 10.0
			var drift := sin(along * PI) * (18.0 * sin(i * 2.1 + j * 3.6) + sin(time * 8.0 + j) * 4.0)
			vein.append(core + directions[i] * (along * lerpf(0.19, 1.0, split)) + Vector2(drift * 0.40, drift))
		canvas.draw_polyline(vein, Color(0.71, 0.18, 0.28, split * 0.32), 9.0, true)
		canvas.draw_polyline(vein, Color(1.0, 0.46, 0.26, split * dread * 0.75), 1.8, true)
		var spur := PackedVector2Array([vein[6], vein[7] + Vector2(-8.0, -12.0) * split, vein[8] + Vector2(-34.0, -31.0) * split])
		canvas.draw_polyline(spur, Color(0.98, 0.55, 0.34, split * dread * 0.50), 1.1, true)

func paint_bill_lid(canvas: Node2D, clip: Rect2, depth: float, alpha: float, bottom: bool) -> void:
	var edge := clip.end.y if bottom else clip.position.y
	var inner := edge + depth * (-1.0 if bottom else 1.0)
	var points := PackedVector2Array([Vector2(clip.position.x, edge), Vector2(clip.end.x, edge),
		Vector2(clip.end.x, inner), Vector2(clip.position.x, inner)])
	var ink := Color(0.035, 0.010, 0.044, alpha * 0.89)
	canvas.draw_polygon(points, PackedColorArray([ink, ink, Color(ink, 0.0), Color(ink, 0.0)]))

func paint_bill_omens(canvas: Node2D, clip: Rect2, source: Vector2, time: float, dread: float) -> void:
	if dread < 0.015:
		return
	for i in range(6):
		var orbit := time * (0.36 + i * 0.028) + i * 2.399
		var point := source + Vector2(cos(orbit) * (91.0 + i * 35.0), sin(orbit) * (46.0 + i * 12.0))
		if not clip.grow(18.0).has_point(point):
			continue
		var radius := 8.0 + float(i % 3) * 3.0
		var glyph := PackedVector2Array([point + Vector2(-radius, 0.0), point + Vector2(0.0, -radius * 0.42),
			point + Vector2(radius, 0.0), point + Vector2(0.0, radius * 0.42), point + Vector2(-radius, 0.0)])
		light(canvas, point, Vector2.ONE * radius * 3.5, Color(0.97, 0.20, 0.32, dread * 0.35), clip)
		canvas.draw_polyline(glyph, Color(1.0, 0.64, 0.37, dread * 0.70), 1.4, true)
		canvas.draw_line(point - Vector2(0.0, 3.0), point + Vector2(0.0, 3.0), Color(1.0, 0.83, 0.49, dread * 0.91), 2.3, true)
