extends RefCounted

const ART := "historia/avenida-travada/"
const GHOST_ART := "historia/chegada-cidade/parodias/gosma"
const GhostFrames = preload("res://scripts/city_arrival_cameos.gd")
const STOPS := 1260.0
const SEDAN_WIDTH := 151.0
const BUS_WIDTH := 236.0
const PARK_Y := 501.0
const CELL := Vector2(448.0, 448.0)
const RAPTOR_FEET := [351.0, 352.0, 316.0, 333.0]
const SAFARI_START := 0.232
const WAGON_START := 0.480

var sedan: Texture2D
var bus: Texture2D
var safari: Texture2D
var wagon: Texture2D
var raptor: Texture2D
var ghost: Texture2D
var ghosts := GhostFrames.new()

func load_art(art) -> bool:
	if sedan == null:
		sedan = art.landscape(ART + "seda-antigo")
	if bus == null:
		bus = art.landscape(ART + "onibus-antigo")
	if safari == null:
		safari = art.landscape(ART + "jipe-safari")
	if wagon == null:
		wagon = art.landscape(ART + "perua-espectral")
	if raptor == null:
		raptor = art.landscape(ART + "raptor")
	if ghost == null:
		ghost = art.landscape(GHOST_ART)
	return sedan != null and bus != null and safari != null and wagon != null and raptor != null and ghost != null

func paint_parked(art, canvas: Node2D, clip: Rect2, drift: float, time: float) -> void:
	drift += 435.0
	var first := floori((clip.position.x + drift - 295.0) / STOPS)
	var last := ceili((clip.end.x + drift + 135.0) / STOPS)
	for tile in range(first, last + 1):
		var bay := tile * STOPS - drift
		var has_bus := posmod(tile, 3) == 1
		park(art, canvas, clip, sedan, Vector2(bay, PARK_Y), SEDAN_WIDTH, 0.969,
			Color("9faac3"), time + tile * 0.34)
		var spacing := 225.0 if has_bus else 185.0
		park(art, canvas, clip, bus if has_bus else sedan, Vector2(bay + spacing, PARK_Y),
			BUS_WIDTH if has_bus else SEDAN_WIDTH, 0.968, Color("828ca8"), time + tile * 0.34 + 0.43)

func park(art, canvas: Node2D, clip: Rect2, texture: Texture2D, at: Vector2, width: float, ground: float,
		tint: Color, pulse: float) -> void:
	if not clip.grow(width * 0.68).has_point(at):
		return
	vehicle(art, canvas, clip, texture, at, width, ground, tint)
	var brake := 0.28 + 0.37 * smoothstep(0.61, 0.74, fposmod(pulse * 1.19, 1.0))
	halo(art, canvas, clip, at + Vector2(width * 0.44, -width * 0.15), Vector2(28.0, 18.0),
		Color(1.0, 0.32, 0.19, brake))
	halo(art, canvas, clip, at + Vector2(width * 0.42, 11.0), Vector2(37.0, 26.0),
		Color(0.95, 0.39, 0.20, brake * 0.44))

func paint_safari(art, canvas: Node2D, view: Rect2, clip: Rect2, progress: float, time: float) -> void:
	var jeep := Vector2(view.end.x + 80.0 - progress * 0.55, 507.0)
	var predator := jeep + Vector2(207.0 - clampf(progress * 0.020, 0.0, 62.0), -4.0)
	if not clip.grow(159.0).has_point(jeep) and not clip.grow(150.0).has_point(predator):
		return
	if clip.grow(155.0).has_point(jeep):
		halo(art, canvas, clip, jeep + Vector2(-103.0, -8.0), Vector2(156.0, 31.0),
			Color(1.0, 0.74, 0.35, 0.44))
		vehicle(art, canvas, clip, safari, jeep, 173.0, 0.991, Color("d9dded"))
		paint_splash(art, canvas, clip, jeep + Vector2(51.0, -3.0), time)
	if clip.grow(150.0).has_point(predator):
		var gait := posmod(floori(progress / 43.0), 4)
		var frame: int = [0, 2, 1, 3][gait]
		var lift := 8.0 if frame == 2 else 0.0
		halo(art, canvas, clip, predator - Vector2(7.0, 0.0), Vector2(159.0, 14.0),
			Color(0.011, 0.017, 0.030, 0.74))
		stamp(canvas, raptor, frame, predator - Vector2(0.0, lift), Vector2(232.0, RAPTOR_FEET[frame]),
			0.55, Color("b3c5ca"), sin(time * 8.0) * 0.020)
		if frame == 0 or frame == 1:
			paint_splash(art, canvas, clip, predator + Vector2(12.0, -1.0), time)

func paint_ghost_chase(art, canvas: Node2D, view: Rect2, clip: Rect2, progress: float, time: float) -> void:
	var foot := Vector2(view.end.x + 132.0 - progress * 0.54, 509.0)
	var quarry := foot - Vector2(160.0 + sin(time * 2.9) * 18.0, 66.0 + sin(time * 5.7) * 22.0)
	if not clip.grow(142.0).has_point(foot) and not clip.grow(92.0).has_point(quarry):
		return
	if clip.grow(143.0).has_point(foot):
		var beacon := 0.48 + 0.38 * pow(0.5 + 0.5 * sin(time * 13.0), 1.6)
		halo(art, canvas, clip, foot + Vector2(-25.0, -84.0), Vector2(183.0, 94.0),
			Color(0.23, 0.71, 1.0, beacon * 0.51))
		halo(art, canvas, clip, foot + Vector2(-13.0, 9.0), Vector2(173.0, 30.0),
			Color(0.21, 0.62, 0.99, beacon * 0.44))
		vehicle(art, canvas, clip, wagon, foot, 199.0, 0.968, Color("e0e5f5"))
		halo(art, canvas, clip, foot + Vector2(-27.0, -70.0), Vector2(94.0, 52.0),
			Color(0.27, 0.83, 1.0, beacon * 0.46))
		paint_splash(art, canvas, clip, foot + Vector2(59.0, -3.0), time)
	halo(art, canvas, clip, quarry - Vector2(0.0, 21.0), Vector2(137.0, 101.0),
		Color(0.32, 0.88, 0.62, 0.35))
	ghosts.paint_cel(canvas, Transform2D.IDENTITY, ghost, posmod(floori(time * 13.0), 4),
		quarry, Vector2(103.0, 94.0), Color(0.81, 1.0, 0.90, 0.91), clip, true)

func paint_splash(art, canvas: Node2D, clip: Rect2, base: Vector2, time: float) -> void:
	for i in 5:
		var age := fposmod(time * 4.5 + i * 0.196, 1.0)
		var p := base + Vector2(age * (16.0 + i * 9.0), -sin(age * PI) * (5.0 + i * 1.7))
		if clip.has_point(p):
			canvas.draw_line(p, p + Vector2(5.0, 1.0), Color(0.55, 0.69, 0.83, 0.50 * (1.0 - age)), 1.25, true)
	halo(art, canvas, clip, base + Vector2(14.0, 4.0), Vector2(62.0, 13.0), Color(0.47, 0.64, 0.82, 0.23))

func vehicle(art, canvas: Node2D, clip: Rect2, texture: Texture2D,
		at: Vector2, width: float, ground: float, tint: Color) -> void:
	var size := texture.get_size() * (width / texture.get_width())
	halo(art, canvas, clip, at, Vector2(width, 13.0), Color(0.009, 0.014, 0.026, 0.87))
	art.draw_clipped(canvas, texture, Rect2(at - size * Vector2(0.5, ground), size), tint,
		clip.position.x, clip.end.x)

func stamp(canvas: Node2D, texture: Texture2D, frame: int, at: Vector2, pivot: Vector2,
		scale: float, tint: Color, tilt: float) -> void:
	var origin := Vector2(float(frame % 2), floorf(frame * 0.5)) * CELL
	canvas.draw_set_transform(at, tilt, Vector2.ONE * scale)
	canvas.draw_texture_rect_region(texture, Rect2(-pivot, CELL), Rect2(origin, CELL), tint)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func halo(art, canvas: Node2D, clip: Rect2, at: Vector2, size: Vector2, tint: Color) -> void:
	art.draw_clipped(canvas, art.mist_texture(), Rect2(at - size * 0.5, size), tint, clip.position.x, clip.end.x)
