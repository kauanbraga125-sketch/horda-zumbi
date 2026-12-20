extends RefCounted

const ART := "historia/avenida-travada/"
const PACE := 555.0

enum Sprite { WIZARD, ORB, HOUSE, BALLOONS, CLOUD_RIDER, UMBRELLA, CAPE, FREIGHTER, INTERCEPTOR,
	DRAGON_BODY, DRAGON_WING, DRAGON_FAR_WING, DRAGON_MIST }

const FILES := [
	"bruxo-na-vassoura", "orbe-alado", "casa-voadora", "cacho-de-baloes",
	"viajante-da-nuvem", "viajante-do-guarda-chuva", "heroi-da-capa",
	"cargueiro-estelar", "interceptador-estelar", "dragao-corpo",
	"dragao-asa-perto", "dragao-asa-longe", "dragao-plasma",
]

var sprites: Array[Texture2D] = []

func load_art(art) -> bool:
	while sprites.size() < FILES.size():
		var texture: Texture2D = art.landscape(ART + FILES[sprites.size()])
		if texture == null:
			return false
		sprites.append(texture)
	return true

func paint_horizon(art, canvas: Node2D, view: Rect2, clip: Rect2, clock: Vector2,
		travelled: float, length: float, time: float) -> void:
	paint_wind(art, canvas, view, clip, clock, travelled, time)
	paint_pursuit(art, canvas, view, clip, (travelled - length * 0.393) / PACE, time)
	paint_dragon(art, canvas, view, clip, (travelled - length * 0.256) / PACE, time)
	paint_cloud_rider(art, canvas, view, clip, (travelled - length * 0.610) / PACE, time)
	paint_umbrella(art, canvas, view, clip, (travelled - length * 0.502) / PACE, time)
	paint_house(art, canvas, view, clip, (travelled - length * 0.165) / PACE, time)

func paint_flight(art, canvas: Node2D, view: Rect2, clip: Rect2,
		travelled: float, length: float, time: float) -> void:
	paint_wizard(art, canvas, view, clip, (travelled - length * 0.061) / PACE, time)
	paint_cape(art, canvas, view, clip, (travelled - length * 0.785) / PACE, time)

func paint_wind(art, canvas: Node2D, view: Rect2, clip: Rect2, clock: Vector2, travelled: float, time: float) -> void:
	var drift := travelled * 0.047 + time * 11.0
	for i in 5:
		var wrap := view.size.x + 720.0
		var x := fposmod(i * wrap / 5.0 - drift * (0.9 + 0.13 * i), wrap) - 360.0
		var y := 0.119 + i % 3 * 0.061 + sin(time * 0.36 + i) * 0.012
		var point := place(view, x / view.size.x, y)
		var reach := 395.0 + (i % 3) * 85.0
		glow(art, canvas, clip, point, Vector2(reach, 44.0), Color("7498c1", 0.17))
		glow(art, canvas, clip, point + Vector2(reach * 0.23, -4.0), Vector2(reach * 0.57, 22.0),
			Color("a0bad7", 0.13))
	for i in 22:
		var x := fposmod(i * 151.7 - drift * 0.23, view.size.x + 32.0) - 16.0
		var y := 0.037 + fposmod(i * 0.07437, 0.205)
		var at := place(view, x / view.size.x, y)
		if not clip.has_point(at) or absf(at.x - clock.x) < 51.0:
			continue
		var blink := 0.09 + 0.33 * pow(0.5 + 0.5 * sin(time * (1.20 + i % 5 * 0.24) + i * 2.3), 3.1)
		canvas.draw_circle(at, 0.65 + float(i % 3) * 0.28, Color("b5d6ed", blink), true, -1.0, true)
		if i % 7 == 0:
			glow(art, canvas, clip, at, Vector2(19.0, 15.0), Color("99cbff", blink * 0.49))
	var pass_age := fposmod(travelled / PACE + 1.77, 8.9)
	if pass_age < 1.22:
		var flight := pass_age / 1.22
		var lane := floorf(travelled / (PACE * 8.9))
		var point := place(view, 0.98 - 0.66 * flight, 0.143 + lane * 0.015 + flight * 0.059)
		var fade := sin(PI * flight) * 0.62
		var trail := point + Vector2(124.0, -19.0)
		streak(canvas, clip, trail, point, Color("9fc5f8", fade), 1.1)
		glow(art, canvas, clip, point, Vector2(27.0, 16.0), Color("b5e4ff", fade * 0.51))

func paint_wizard(art, canvas: Node2D, view: Rect2, clip: Rect2, age: float, time: float) -> void:
	var t := (age + 2.86) / 6.16
	if t <= 0.0 or t >= 1.0:
		return
	var bend := sin(t * TAU * 1.08)
	var rider := place(view, 1.16 - 1.38 * t, 0.269 + 0.025 * bend)
	var orb := rider + Vector2(-59.0 - 16.0 * sin(time * 3.4), -14.0 + 11.0 * sin(time * 4.2))
	var gold := Color("ffe29d")
	wake(art, canvas, clip, orb + Vector2(7.0, 4.0), Vector2(63.0, 8.0), gold, 0.51, time * 1.7)
	glow(art, canvas, clip, orb, Vector2(38.0, 25.0), Color(gold, 0.62))
	var glint := 0.78 + 0.22 * sin(time * 24.0)
	draw(canvas, clip, Sprite.ORB, orb, measure(Sprite.ORB, 26.0) * Vector2(glint, 1.0), Color("fff2c6"), -0.11)
	glow(art, canvas, clip, rider, Vector2(118.0, 62.0), Color("9378bf", 0.13))
	stamp(canvas, clip, Sprite.WIZARD, rider, 96.0, Color("cdcada"), -bend * 0.19)

func paint_house(art, canvas: Node2D, view: Rect2, clip: Rect2, age: float, time: float) -> void:
	var t := (age + 3.55) / 7.24
	if t <= 0.0 or t >= 1.0:
		return
	var lift := sin(PI * t)
	var house := place(view, 1.17 - 1.33 * t, 0.294 - lift * 0.030)
	house.y += 4.5 * sin(time * 2.1)
	var size := measure(Sprite.HOUSE, 58.0)
	var canopy_size := measure(Sprite.BALLOONS, 77.0 + sin(time * 2.0) * 2.1)
	var canopy := house - Vector2(7.0 + sin(time * 2.0) * 9.0,
		size.y * 0.35 + canopy_size.y * 0.48 + 11.0)
	var sway := -0.065 * sin(time * 2.0)
	var knot := canopy + Vector2(-3.0, canopy_size.y * 0.47).rotated(sway)
	glow(art, canvas, clip, canopy + Vector2(7.0, 3.0), Vector2(126.0, 95.0), Color("cb8caa", 0.17))
	for i in 3:
		var roof := house + Vector2((i - 1.0) * 11.0, -size.y * 0.25)
		var bow := knot.lerp(roof, 0.52) + Vector2(sin(time * 2.2 + i * 0.2) * 5.0, 0.0)
		if clip.grow(30.0).has_point(bow):
			canvas.draw_polyline(PackedVector2Array([knot, bow, roof]), Color("d6bfd2", 0.82), 1.0, true)
	draw(canvas, clip, Sprite.BALLOONS, canopy, canopy_size, Color("c7b7c7"), sway)
	draw(canvas, clip, Sprite.HOUSE, house, size, Color("b6c0ce"), 0.11 * sin(time * 2.1 + 0.82))
	glow(art, canvas, clip, house + Vector2(8.0, 4.0), Vector2(46.0, 36.0), Color("ffbe83", 0.16))

func paint_dragon(art, canvas: Node2D, view: Rect2, clip: Rect2, age: float, time: float) -> void:
	var t := (age + 3.36) / 7.40
	if t <= 0.0 or t >= 1.0:
		return
	var gust := smoothstep(0.44, 0.80, t)
	var rhythm := time * 12.7 + sin(t * TAU) * 1.4
	var fly := place(view, 1.18 - 1.29 * t - 0.07 * gust, 0.192 - 0.021 * sin(t * TAU * 1.25))
	fly.y += cos(rhythm) * 4.1
	var tilt := 0.19 * cos(t * TAU * 1.22) + cos(rhythm) * 0.050
	var body := measure(Sprite.DRAGON_BODY, 138.0)
	var root := fly + Vector2(7.0, 0.0).rotated(tilt)
	var strike := smoothstep(0.27, 0.35, t) * (1.0 - smoothstep(0.56, 0.66, t))
	glow(art, canvas, clip, fly, Vector2(173.0, 74.0), Color("7695c2", 0.21))
	if strike > 0.006:
		var muzzle := fly + (body * Vector2(-0.465, 0.10)).rotated(tilt)
		var stroke := muzzle + Vector2(-38.0 - 8.0 * sin(time * 12.0), 3.0).rotated(tilt)
		stamp(canvas, clip, Sprite.DRAGON_MIST, stroke, 74.0 + strike * 19.0,
			Color("c8eaff", strike * 0.73), tilt)
		wake(art, canvas, clip, muzzle, Vector2(-82.0, 8.0), Color("87d4f4"), strike * 0.62, time * 2.2)
	wing(canvas, clip, Sprite.DRAGON_FAR_WING, root - Vector2(10.0, 4.0), 84.0, rhythm - 0.63,
		tilt - 0.06, Vector2(0.035, 0.95), Color("899cb4"))
	draw(canvas, clip, Sprite.DRAGON_BODY, fly, body, Color("b6c3d7"), tilt)
	wing(canvas, clip, Sprite.DRAGON_WING, root, 91.0, rhythm, tilt, Vector2(0.044, 0.95), Color("a3b5cc"))

func wing(canvas: Node2D, clip: Rect2, sprite: Sprite, joint: Vector2, width: float, phase: float,
		bank: float, pivot: Vector2, tint: Color) -> void:
	if not clip.grow(115.0).has_point(joint):
		return
	var extent := measure(sprite, width)
	var sweep := sin(phase)
	var pitch := bank + cos(phase) * 0.35
	canvas.draw_set_transform(joint, pitch, Vector2(1.0 - 0.13 * absf(cos(phase)), sweep))
	canvas.draw_texture_rect(sprites[sprite], Rect2(-extent * pivot, extent), false, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_pursuit(art, canvas: Node2D, view: Rect2, clip: Rect2, age: float, time: float) -> void:
	var t := (age + 3.44) / 7.26
	if t <= 0.0 or t >= 1.0:
		return
	var punch := smoothstep(0.54, 0.89, t)
	var ship := place(view, 1.15 - 1.37 * t - 0.10 * punch, 0.213 + sin(t * TAU + 0.1) * 0.022)
	var blue := Color("80dfff")
	var rose := Color("ff83b8")
	var engine := ship + Vector2(51.0, 5.0)
	wake(art, canvas, clip, engine, Vector2(81.0 + punch * 43.0, 7.0), blue, 0.58, time * 2.6)
	glow(art, canvas, clip, engine, Vector2(70.0, 34.0), Color(blue, 0.40))
	for i in 2:
		var chase := ship + Vector2(101.0 + i * 49.0 + sin(time * 3.1 + i) * 12.0,
			-26.0 + i * 46.0 + sin(time * 3.5 + i * 1.8) * 8.0)
		var energy := chase + Vector2(14.0, 1.0)
		glow(art, canvas, clip, energy, Vector2(27.0, 19.0), Color(rose, 0.33))
		wake(art, canvas, clip, energy, Vector2(33.0, 3.0), rose, 0.43, time * 2.3 + i * 0.26)
		stamp(canvas, clip, Sprite.INTERCEPTOR, chase, 46.0 - 9.0 * i, Color("a9b7cc"),
			0.21 * sin(time * 3.5 + i * 0.7))
		var shot := fposmod(time * 1.42 + i * 0.44, 1.0)
		if shot < 0.77 and t > 0.22 and t < 0.75:
			var spark := chase.lerp(ship + Vector2(-33.0, -13.0 - i * 11.0), shot / 0.77)
			streak(canvas, clip, spark + Vector2(15.0, -1.0), spark, Color(rose, 0.70), 1.4)
			glow(art, canvas, clip, spark, Vector2(20.0, 13.0), Color(rose, 0.37))
	stamp(canvas, clip, Sprite.FREIGHTER, ship, 112.0, Color("afbcd2"), 0.19 * cos(t * TAU))

func paint_umbrella(art, canvas: Node2D, view: Rect2, clip: Rect2, age: float, time: float) -> void:
	var t := (age + 3.26) / 7.04
	if t <= 0.0 or t >= 1.0:
		return
	var sway := sin(time * 2.65)
	var drift := place(view, 1.16 - 1.34 * t + 0.021 * sway, 0.244 + 0.025 * sin(PI * t))
	drift.y += sway * 5.8
	var tex := sprites[Sprite.UMBRELLA]
	var width := 89.0 * tex.get_width() / tex.get_height()
	glow(art, canvas, clip, drift - Vector2(5.0, 24.0), Vector2(105.0, 71.0), Color("c994b5", 0.22))
	wake(art, canvas, clip, drift - Vector2(11.0, 25.0), Vector2(64.0, -6.0),
		Color("c9b0d8"), 0.26, time)
	stamp(canvas, clip, Sprite.UMBRELLA, drift, width, Color("cac5cf"), 0.17 * sway)

func paint_cloud_rider(art, canvas: Node2D, view: Rect2, clip: Rect2, age: float, time: float) -> void:
	var t := (age + 3.17) / 6.65
	if t <= 0.0 or t >= 1.0:
		return
	var turn := sin(t * TAU * 1.05)
	var at := place(view, 1.18 - 1.38 * t, 0.220 + turn * 0.025)
	var honey := Color("ffce72")
	glow(art, canvas, clip, at + Vector2(8.0, 7.0), Vector2(148.0, 76.0), Color(honey, 0.23))
	wake(art, canvas, clip, at + Vector2(29.0, 22.0), Vector2(87.0, 8.0), honey, 0.54, time * 2.4)
	for i in 5:
		var puff := fposmod(time * 2.12 + i * 0.211, 1.0)
		var ash := at + Vector2(24.0 + puff * 69.0, 21.0 + sin(puff * PI) * (6.0 + i * 0.9))
		glow(art, canvas, clip, ash, Vector2(35.0, 11.0) * (0.61 + puff * 0.55),
			Color("e4a746", 0.30 * (1.0 - puff)))
	stamp(canvas, clip, Sprite.CLOUD_RIDER, at, 89.0, Color("d6c29f"), turn * -0.16)

func paint_cape(art, canvas: Node2D, view: Rect2, clip: Rect2, age: float, time: float) -> void:
	var t := (age + 2.48) / 5.27
	if t <= 0.0 or t >= 1.0:
		return
	var surge := lerpf(t, t * t, 0.38)
	var at := place(view, -0.19 + 1.44 * surge, 0.287 - 0.088 * sin(PI * t))
	streak(canvas, clip, at - Vector2(155.0, 32.0), at - Vector2(35.0, 3.0), Color("e9868a", 0.39), 1.9)
	wake(art, canvas, clip, at - Vector2(33.0, 0.0), Vector2(-137.0, -15.0), Color("a1dfff"), 0.61, time * 2.1)
	glow(art, canvas, clip, at, Vector2(143.0, 70.0), Color("8dbbe5", 0.22))
	var boost := exp(-pow((t - 0.66) * 12.0, 2.0))
	glow(art, canvas, clip, at - Vector2(29.0, 6.0), Vector2(110.0 + 24.0 * boost, 52.0),
		Color("c6e8ff", 0.57 * boost))
	stamp(canvas, clip, Sprite.CAPE, at, 114.0, Color("d7cede"), -0.23 * cos(PI * t))

func place(view: Rect2, x: float, y: float) -> Vector2:
	return view.position + view.size * Vector2(x, y)

func measure(sprite: Sprite, width: float) -> Vector2:
	var tex := sprites[sprite]
	return tex.get_size() * (width / tex.get_width())

func stamp(canvas: Node2D, clip: Rect2, sprite: Sprite, at: Vector2, width: float, tint: Color, angle: float) -> void:
	draw(canvas, clip, sprite, at, measure(sprite, width), tint, angle)

func draw(canvas: Node2D, clip: Rect2, sprite: Sprite, at: Vector2, extent: Vector2, tint: Color, angle: float,
		pivot := Vector2(0.5, 0.5)) -> void:
	if not clip.grow(maxf(extent.x, extent.y)).has_point(at):
		return
	canvas.draw_set_transform(at, angle)
	canvas.draw_texture_rect(sprites[sprite], Rect2(-extent * pivot, extent), false, tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func wake(art, canvas: Node2D, clip: Rect2, origin: Vector2, span: Vector2, tint: Color,
		strength: float, phase: float) -> void:
	if not clip.grow(span.length() + 24.0).has_point(origin):
		return
	for i in 8:
		var particle := fposmod(phase + i * 0.137, 1.0)
		var at := origin + span * particle + Vector2(0.0, sin(phase * 3.0 + i * 2.7) * (5.0 + 8.0 * particle))
		var alpha := (1.0 - particle) * strength
		if i % 2 == 0:
			glow(art, canvas, clip, at, Vector2(34.0 + particle * 20.0, 11.0), Color(tint, alpha * 0.61))
		streak(canvas, clip, at, at + span.normalized() * (5.0 + particle * 15.0), Color(tint, alpha * 0.78), 1.1)

func streak(canvas: Node2D, clip: Rect2, from: Vector2, to: Vector2, tint: Color, width: float) -> void:
	if clip.grow(15.0).has_point(from) or clip.grow(15.0).has_point(to):
		canvas.draw_line(from, to, tint, width, true)

func glow(art, canvas: Node2D, clip: Rect2, at: Vector2, size: Vector2, tint: Color) -> void:
	art.draw_clipped(canvas, art.mist_texture(), Rect2(at - size * 0.5, size), tint, clip.position.x, clip.end.x)
