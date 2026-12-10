extends RefCounted

const ART := "historia/avenida-travada/"
const ARRIVAL := "historia/chegada-cidade/parodias/"
const ArrivalFrames = preload("res://scripts/city_arrival_cameos.gd")
const CELL := Vector2(448.0, 448.0)
const RUN_CELL := Vector2(192.0, 192.0)
const RUN_PIVOT := Vector2(96.0, 182.0)
const RUN_ROWS := [0, 1, 3, 2]
const PACE := 555.0
const BARREL_MARK := 0.048
const CLOWN_MARK := 0.112
const FLOOD_MARK := 0.199
const COURIER_MARK := 0.303
const KONG_MARK := 0.915
const TURTLE_FEET := [419.0, 415.0, 430.0, 427.0]

var sidewalk: Texture2D
var turtles: Texture2D
var turtle_run: Texture2D
var visitors: Texture2D
var roof: Texture2D
var clown: Texture2D
var dog: Texture2D
var arrival := ArrivalFrames.new()
var details

func _init(street_details) -> void:
	details = street_details

func load_art(art) -> bool:
	if sidewalk == null:
		sidewalk = art.landscape(ART + "referencias-da-calcada")
	if turtles == null:
		turtles = art.landscape(ART + "tartarugas-da-galeria")
	if turtle_run == null:
		turtle_run = art.landscape(ART + "tartarugas-corrida")
	if visitors == null:
		visitors = art.landscape(ART + "van-disco-e-agentes")
	if roof == null:
		roof = art.landscape(ART + "gorila-e-biplanos")
	if clown == null:
		clown = art.landscape(ARRIVAL + "palhaco")
	if dog == null:
		dog = art.landscape(ARRIVAL + "cachorro")
	return (sidewalk != null and turtles != null and turtle_run != null
		and visitors != null and roof != null and clown != null and dog != null)

func paint_street(art, canvas: Node2D, view: Rect2, clip: Rect2, travelled: float,
		length: float, sidewalk_scroll: float, track_scroll: float, last_burst: float, time: float) -> void:
	paint_van(art, canvas, view, clip, travelled - length * 0.413, time)
	paint_turtles(art, canvas, clip, travelled - length * 0.553, track_scroll)
	paint_visitors(art, canvas, view, clip, travelled - length * 0.646, track_scroll, time)
	paint_automaton(art, canvas, clip, travelled - length * last_burst, sidewalk_scroll, time)

func paint_barrel(art, canvas: Node2D, clip: Rect2, foot: Vector2) -> void:
	if not clip.grow(58.0).has_point(foot):
		return
	halo(art, canvas, clip, foot, Vector2(58.0, 9.0), Color("1d151e", 0.86))
	halo(art, canvas, clip, foot - Vector2(0.0, 31.0), Vector2(104.0, 94.0), Color(1.0, 0.62, 0.32, 0.22))
	stamp(canvas, sidewalk, 0, foot, Vector2(224.0, 414.0), 0.203, Color("dfcccd"), 0.0)

func paint_balloons(art, canvas: Node2D, clip: Rect2, past: float, scroll: float, time: float) -> void:
	var drain := Vector2(556.0 - past * scroll, 491.0)
	if not clip.grow(109.0).has_point(drain):
		return
	var age := past / PACE
	details.paint_shaft(canvas, drain, 46.0)
	var emerge := smoothstep(-0.58, 0.29, age)
	var hide := smoothstep(1.95, 3.10, age)
	var out := emerge * (1.0 - hide)
	var bottom := Rect2(clip.position, Vector2(clip.size.x, drain.y + 1.0 - clip.position.y))
	var foot := drain + Vector2(-0.5, 13.5 + 70.0 * (1.0 - out))
	halo(art, canvas, clip, drain - Vector2(0.0, 18.0), Vector2(83.0, 59.0), Color(0.75, 0.16, 0.22, 0.19 * out))
	var face := mini(5, floori(smoothstep(0.04, 2.57, age) * 6.0))
	for i in 3:
		var ascent := age + 0.68 - i * 0.28
		if ascent < 0.0:
			continue
		var raise := smoothstep(0.0, 0.77, ascent)
		var let_go := maxf(0.0, age - 1.43 - i * 0.17)
		var knot := drain + Vector2((i - 1.0) * 21.0 + 18.0 * let_go + sin(time * 3.4 + i) * 5.3,
			-10.0 - (51.0 + i * 11.0) * raise - let_go * 70.0)
		if not clip.grow(44.0).has_point(knot):
			continue
		var tied := drain + Vector2(9.0, -8.0 * out - 2.0)
		var loose := knot + Vector2(-8.0 - minf(9.0, let_go * 5.0), 24.0)
		var end := tied.lerp(loose, smoothstep(0.0, 0.26, let_go))
		var bend := knot.lerp(end, 0.49) + Vector2(sin(time * 4.1 + i) * 4.0, 0.0)
		canvas.draw_polyline(PackedVector2Array([knot, bend, end]), Color("d8a6a4", raise * 0.86), 1.0, true)
		halo(art, canvas, clip, knot - Vector2(0.0, 15.0), Vector2(52.0, 52.0), Color(0.91, 0.12, 0.24, 0.21))
		arrival.paint_cel(canvas, Transform2D.IDENTITY, clown, 6, knot, Vector2(42.0, 43.0),
			Color("fff2fa", raise), bottom)
	arrival.paint_cel(canvas, Transform2D.IDENTITY, clown, face, foot, Vector2(78.0, 78.0), Color("d2cfdf"), bottom)
	details.paint_shaft_edge(canvas, drain, 46.0)

func paint_courier(art, canvas: Node2D, clip: Rect2, foot: Vector2, past: float, time: float) -> void:
	if not clip.grow(160.0).has_point(foot):
		return
	var age := past / PACE
	var active := smoothstep(-1.25, -0.20, age) * (1.0 - smoothstep(2.72, 4.0, age))
	var green := Color("61dca9")
	halo(art, canvas, clip, foot - Vector2(0.0, 52.0), Vector2(166.0, 117.0), Color(green, active * 0.30))
	halo(art, canvas, clip, foot + Vector2(1.0, 0.5), Vector2(106.0, 11.0), Color(green, active * 0.37))
	if active > 0.001:
		for col in 9:
			for row in 4:
				var flow := fposmod(time * (39.0 + col * 2.8) + row * 23.0 + col * 31.0, 100.0)
				var at := Vector2(foot.x + (col - 4) * 12.5, foot.y - 105.0 + flow)
				if clip.has_point(at):
					canvas.draw_line(at, at + Vector2(1.0 + row % 2 * 1.0, 3.0 + (col + row) % 4),
						Color(green, active * (0.64 - row * 0.12)), 1.45, true)
	var dodge := age > 0.14 and age < 1.87
	var pose := 3 if dodge else 2
	var pivot := Vector2(224.0, 389.0 if dodge else 419.0)
	halo(art, canvas, clip, foot, Vector2(63.0, 8.0), Color(0.013, 0.020, 0.032, 0.85))
	stamp(canvas, sidewalk, pose, foot, pivot, 0.183, Color("cadcde"), 0.0)
	if age < -0.15 or age > 2.08:
		return
	for i in 5:
		var trail := clampf((age - float(i) * 0.089 + 0.18) / 1.85, 0.0, 1.0)
		var at := foot + Vector2(117.0 - trail * 231.0, -68.0 + i * 3.7)
		var light := green if i > 1 else (Color("f96d6f") if i == 0 else Color("65b9fa"))
		halo(art, canvas, clip, at + Vector2(11.0, 0.0), Vector2(44.0, 13.0), Color(light, active * 0.49))
		canvas.draw_line(at - Vector2(4.0, 0.0), at + Vector2(4.0, 0.0), Color(light, active * 0.83), 3.0, true)

func paint_van(art, canvas: Node2D, view: Rect2, clip: Rect2, past: float, time: float) -> void:
	var axle := Vector2(view.end.x + 111.0 - past * 0.53, 506.0)
	var paws := axle - Vector2(161.0 + sin(time * 4.1) * 6.0, 6.0)
	if not clip.grow(155.0).has_point(axle) and not clip.grow(80.0).has_point(paws):
		return
	halo(art, canvas, clip, axle, Vector2(208.0, 13.0), Color(0.014, 0.022, 0.029, 0.86))
	halo(art, canvas, clip, axle - Vector2(131.0, 13.0), Vector2(162.0, 47.0), Color(1.0, 0.78, 0.45, 0.27))
	stamp(canvas, visitors, 0, axle, Vector2(224.0, 324.0), 0.553, Color("c5d6e0"), sin(time * 8.7) * 0.019)
	var gait := posmod(floori(past / 29.0), 6)
	halo(art, canvas, clip, paws, Vector2(68.0, 10.0), Color(0.017, 0.019, 0.032, 0.81))
	arrival.paint_cel(canvas, Transform2D.IDENTITY, dog, gait, paws + Vector2(0.0, -3.3 * absf(sin(time * 10.0))),
		Vector2(83.0, 83.0), Color("d3cad7"), clip, true)

func paint_turtles(art, canvas: Node2D, clip: Rect2, past: float, scroll: float) -> void:
	var drain := Vector2(954.0 - past * scroll, 504.0)
	var age := past / PACE
	var near := clip.grow(115.0).has_point(drain)
	if near:
		details.paint_shaft(canvas, drain, 65.0)
		details.paint_sewer_steam(canvas, drain, age, false)
	var top := Rect2(clip.position, Vector2(clip.size.x, drain.y + 1.5 - clip.position.y))
	for i in 4:
		var step := age - i * 0.30
		if step < -0.15:
			continue
		var rise := smoothstep(-0.15, 0.28, step)
		var land := smoothstep(0.13, 0.64, step)
		var hop := sin(PI * clampf((step - 0.08) / 0.57, 0.0, 1.0)) * 34.0
		var running := maxf(0.0, step - 0.56)
		var distance := 133.0 * running
		var floor_y := lerpf(drain.y, 495.0 + float(i % 2) * 3.0, land)
		var stride := floori(distance / 11.8) % 4
		var stride_lift := 2.4 if running > 0.05 and (stride == 1 or stride == 3) else 0.0
		var foot := Vector2(drain.x - 45.0 * land - distance,
			floor_y + (1.0 - rise) * 71.0 - hop - stride_lift)
		if not clip.grow(81.0).has_point(foot):
			continue
		halo(art, canvas, clip, Vector2(foot.x, floor_y), Vector2(58.0 - hop * 0.38, 8.0),
			Color(0.012, 0.019, 0.027, rise * 0.78))
		if step < 0.43:
			var pivot := Vector2(224.0, float(TURTLE_FEET[i]))
			stamp_clipped(canvas, turtles, i, foot, pivot, 0.184, Color("d0dfdf"), top)
		else:
			var source := Rect2(Vector2(stride, RUN_ROWS[i]) * RUN_CELL, RUN_CELL)
			var scale := 0.438 if i % 2 == 0 else 0.423
			canvas.draw_texture_rect_region(turtle_run, Rect2(foot - RUN_PIVOT * scale, RUN_CELL * scale),
				source, Color("cddcde"))
	if near:
		details.paint_shaft_edge(canvas, drain, 65.0)
		details.paint_lid(canvas, drain, 65.0, age)
		details.paint_sewer_steam(canvas, drain, age, true)

func paint_visitors(art, canvas: Node2D, view: Rect2, clip: Rect2, past: float, scroll: float, time: float) -> void:
	var foot := Vector2(893.0 - past * scroll, 506.0)
	if not clip.grow(231.0).has_point(foot):
		return
	var age := past / PACE
	var arrival_height := 1.0 - smoothstep(-1.18, 0.27, age)
	var retreat := smoothstep(1.85, 3.46, age)
	var craft := Vector2(foot.x + 33.0 + retreat * 90.0,
		view.position.y + 121.0 - 176.0 * (arrival_height + retreat) + sin(time * 5.0) * 7.0)
	var beam := smoothstep(-0.34, 0.34, age) * (1.0 - smoothstep(1.87, 2.51, age))
	var glint := exp(-absf(age - 0.97) * 17.0)
	if beam > 0.001:
		var source := craft + Vector2(4.0, 24.0)
		canvas.draw_polygon(PackedVector2Array([source - Vector2(10.0, 0.0), source + Vector2(14.0, 0.0),
			foot + Vector2(50.0, 2.0), foot - Vector2(41.0, 0.0)]), PackedColorArray([
			Color(0.54, 0.92, 1.0, beam * 0.38), Color(0.52, 0.92, 1.0, beam * 0.38),
			Color(0.40, 0.82, 0.92, beam * 0.09), Color(0.40, 0.82, 0.92, beam * 0.13),
		]))
		for i in 9:
			var float_up := fposmod(time * 0.88 + i * 0.17, 1.0)
			var spark := foot.lerp(source, float_up) + Vector2(sin(i * 2.37 + time * 3.2) * (36.0 - float_up * 25.0), 0.0)
			if clip.has_point(spark):
				canvas.draw_circle(spark, 1.2 + i % 3 * 0.24, Color(0.67, 0.92, 1.0, sin(float_up * PI) * beam), true, -1.0, true)
	if clip.grow(119.0).has_point(craft):
		halo(art, canvas, clip, craft + Vector2(2.0, 18.0), Vector2(209.0, 97.0),
			Color(0.24, 0.75, 1.0, 0.53 + 0.08 * sin(time * 11.0)))
		stamp(canvas, visitors, 1, craft, Vector2(224.0, 224.0), 0.435, Color("ccddee"), sin(time * 4.1) * 0.057)
	halo(art, canvas, clip, foot, Vector2(77.0, 9.0), Color(0.014, 0.022, 0.040, 0.86))
	stamp(canvas, visitors, 2, foot, Vector2(214.0, 438.0), 0.205, Color("d1dded"), 0.0)
	halo(art, canvas, clip, foot - Vector2(15.2, 78.0), Vector2(95.0, 88.0),
		Color(0.73, 0.91, 1.0, glint * 0.87))

func paint_automaton(art, canvas: Node2D, clip: Rect2, past: float, scroll: float, time: float) -> void:
	var age := past / PACE
	if age < 0.39 or age > 5.9:
		return
	var step := maxf(0.0, age - 0.46)
	var foot := Vector2(831.0 - past * scroll - step * (69.0 + 14.0 * step), 494.0)
	if not clip.grow(93.0).has_point(foot):
		return
	var reveal := smoothstep(0.39, 1.17, age)
	var pivot := Vector2(211.0, 433.0)
	var tilt := sin(time * 10.5) * 0.054
	halo(art, canvas, clip, foot, Vector2(98.0, 11.0), Color(0.010, 0.016, 0.028, 0.83 * reveal))
	stamp(canvas, visitors, 3, foot, pivot, 0.310, Color("cbd0dd", reveal), tilt)
	var eye := foot + (Vector2(130.0, 57.0) - pivot).rotated(tilt) * 0.310
	var warning := reveal * (0.70 + 0.30 * sin(time * 12.0))
	halo(art, canvas, clip, eye, Vector2(48.0, 36.0), Color(1.0, 0.17, 0.16, warning * 0.69))
	halo(art, canvas, clip, foot + Vector2(1.0, -21.0), Vector2(147.0, 53.0),
		Color(0.37, 0.35, 0.46, 0.26 * (1.0 - reveal)))

func paint_kong(art, canvas: Node2D, view: Rect2, clip: Rect2, perch: Vector2, past: float, time: float) -> void:
	var age := past / PACE
	var climb := smoothstep(-2.00, -0.55, age)
	var drop := smoothstep(1.98, 3.75, age)
	var exposed := climb * (1.0 - drop)
	if exposed > 0.001 and clip.grow(117.0).has_point(perch):
		var roar := age >= -0.50 and age < 1.35
		var foot := perch + Vector2(sin(time * 2.3) * 3.2, 105.0 * (1.0 - exposed))
		halo(art, canvas, clip, foot - Vector2(20.0, 85.0), Vector2(204.0, 183.0),
			Color(0.49, 0.65, 1.0, exposed * 0.31))
		stamp(canvas, roof, 1 if roar else 0, foot, Vector2(224.0, 414.0 if roar else 377.0),
			0.395, Color("c9d1e0"), sin(time * 2.6) * 0.016)
	if age < -1.95 or age > 5.4:
		return
	var left_plane := Vector2(perch.x + 422.0 - past * 0.51,
		view.position.y + 116.0 + sin(age * 1.1) * 24.0)
	var right_plane := Vector2(perch.x - 706.0 + past * 0.79,
		view.position.y + 107.0 + cos(age * 1.34) * 19.0)
	paint_biplane(art, canvas, clip, left_plane, 2, time, 0.22 + sin(age * 2.2) * 0.19)
	paint_biplane(art, canvas, clip, right_plane, 3, time + 0.18, -0.17 + sin(age * 2.1) * 0.14)

func paint_biplane(art, canvas: Node2D, clip: Rect2, at: Vector2, frame: int, time: float, bank: float) -> void:
	if not clip.grow(91.0).has_point(at):
		return
	stamp(canvas, roof, frame, at, Vector2(224.0, 228.0), 0.255, Color("a4aec8"), bank)
	var tip := at + Vector2(-39.0 if frame == 2 else 39.0, 2.0).rotated(bank)
	var beacon := pow(0.5 + sin(time * 9.0) * 0.5, 5.0)
	halo(art, canvas, clip, tip, Vector2(32.0, 21.0), Color(1.0, 0.67, 0.30, beacon * 0.78))


func stamp(canvas: Node2D, art: Texture2D, frame: int, at: Vector2, pivot: Vector2,
		scale: float, tint: Color, tilt: float) -> void:
	var source := Vector2(float(frame % 2), floorf(frame * 0.5)) * CELL
	canvas.draw_set_transform(at, tilt, Vector2.ONE * scale)
	canvas.draw_texture_rect_region(art, Rect2(-pivot, CELL), Rect2(source, CELL), tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func stamp_clipped(canvas: Node2D, art: Texture2D, frame: int, at: Vector2, pivot: Vector2,
		scale: float, tint: Color, clip: Rect2) -> void:
	var source := Vector2(float(frame % 2), floorf(frame * 0.5)) * CELL
	var full := Rect2(at - pivot * scale, CELL * scale)
	var visible := full.intersection(clip)
	if visible.has_area():
		canvas.draw_texture_rect_region(art, visible,
			Rect2(source + (visible.position - full.position) / scale, visible.size / scale), tint)

func halo(art, canvas: Node2D, clip: Rect2, at: Vector2, size: Vector2, tint: Color) -> void:
	if tint.a > 0.004:
		art.draw_clipped(canvas, art.mist_texture(), Rect2(at - size * 0.5, size), tint, clip.position.x, clip.end.x)
