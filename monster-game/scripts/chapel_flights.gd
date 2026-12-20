extends RefCounted

const SpriteMesh = preload("res://scripts/chapel_sprite_mesh.gd")
const ART := "capela-depth/criaturas/"
const FLIGHTS := [
	{"image": "serpente", "start": 2.65, "duration": 11.9, "from": Vector2(2187, 158),
		"to": Vector2(567, 137), "width": 525.0, "height": 187.0, "period": 2.03, "tail": 0.18},
	{"image": "arraia", "start": 8.25, "duration": 11.1, "from": Vector2(2050, 124),
		"to": Vector2(585, 152), "width": 483.0, "height": 178.0, "period": 1.62, "tail": 0.13},
]
const BANDS := [0.0, 0.21, 0.42, 0.61, 0.81, 1.0]

# Coordinates are in the painted panorama. Each strip keeps the flight behind the masonry.
const SKYLINE := [
	Vector2(0, 329), Vector2(79, 325), Vector2(98, 240), Vector2(126, 174), Vector2(154, 220),
	Vector2(175, 340), Vector2(223, 331), Vector2(252, 309), Vector2(301, 315), Vector2(337, 353),
	Vector2(362, 211), Vector2(399, 96), Vector2(421, 131), Vector2(451, 237), Vector2(470, 418),
	Vector2(542, 443), Vector2(554, 289), Vector2(572, 83), Vector2(592, 8), Vector2(605, 68),
	Vector2(627, 44), Vector2(676, 10), Vector2(699, 16), Vector2(744, 64), Vector2(764, 82),
	Vector2(790, 24), Vector2(808, 104), Vector2(809, 295), Vector2(846, 349), Vector2(896, 338),
	Vector2(915, 307), Vector2(964, 298), Vector2(1007, 315), Vector2(1048, 300), Vector2(1101, 246),
	Vector2(1141, 305), Vector2(1190, 267), Vector2(1248, 235), Vector2(1301, 206), Vector2(1376, 177),
	Vector2(1426, 184), Vector2(1474, 228), Vector2(1539, 295), Vector2(1571, 425), Vector2(1612, 389),
	Vector2(1659, 351), Vector2(1699, 363), Vector2(1751, 447), Vector2(1835, 426), Vector2(1873, 329),
	Vector2(1908, 232), Vector2(1928, 261), Vector2(1963, 420), Vector2(2057, 360), Vector2(2077, 258),
	Vector2(2109, 171), Vector2(2134, 241), Vector2(2160, 301), Vector2(2172, 315),
]

func paint(painter, canvas: Node2D, art_space: Transform2D, clip: Vector2, time: float) -> void:
	var horizon := (clip - Vector2.ONE * art_space.origin.x) / art_space.x.x
	for flight in FLIGHTS:
		var age := time - float(flight.start)
		var progress := age / float(flight.duration)
		if progress <= 0.0 or progress >= 1.0:
			continue
		var phase := age * TAU / float(flight.period)
		var p: Vector2 = flight.from.lerp(flight.to, progress)
		p.y += sin(progress * TAU) * 18.0 + sin(phase + 0.67) * 11.0
		var size := Vector2(flight.width, flight.height)
		var bounds := Rect2(p - size * 0.5, size)
		var a := maxf(bounds.position.x, maxf(0.0, horizon.x))
		var b := minf(bounds.end.x, minf(2172.0, horizon.y))
		if b <= a:
			continue
		var sprite: Texture2D = painter.landscape(ART + str(flight.image))
		if sprite == null:
			continue
		var mesh := flight_mesh(bounds, Vector2(a, b), art_space, phase, float(flight.tail))
		var visible := smoothstep(0.02, 0.21, progress) * (1.0 - smoothstep(0.79, 1.0, progress))
		mesh.draw(canvas, sprite, Color(0.83, 0.89, 0.77, visible * 0.83))

static func wing_curve(u: float, v: float, phase: float, tail_strength: float) -> float:
	var wing := smoothstep(0.06, 0.40, u) * (1.0 - smoothstep(0.73, 0.98, u))
	var stroke := phase - u * 3.8
	var fin := v - 0.52
	var flap := fin * (1.0 + wing * 0.44 * sin(stroke))
	var curl := wing * 0.14 * pow(absf(fin) * 1.9, 1.3) * sin(stroke + 0.88)
	var tail := smoothstep(0.57, 0.99, u) * tail_strength * sin(phase * 1.12 - u * 10.0)
	var head := (1.0 - smoothstep(0.08, 0.42, u)) * 0.054 * sin(phase + u * 4.2)
	return 0.52 + flap + curl + tail + head

func flight_mesh(bounds: Rect2, crop: Vector2, art_space: Transform2D, phase: float, tail: float) -> SpriteMesh:
	var mesh := SpriteMesh.new()
	var cuts := PackedFloat32Array([crop.x, crop.y])
	for i in range(1, 15):
		var x := bounds.position.x + bounds.size.x * i / 15.0
		if x > crop.x and x < crop.y:
			cuts.append(x)
	for ledge: Vector2 in SKYLINE:
		if ledge.x > crop.x and ledge.x < crop.y:
			cuts.append(ledge.x)
	cuts.sort()

	var ridge := 0
	for i in range(cuts.size() - 1):
		var a := cuts[i]
		var b := cuts[i + 1]
		if b - a < 0.001:
			continue
		while SKYLINE[ridge + 1].x < (a + b) * 0.5:
			ridge += 1
		var ledge: Vector2 = SKYLINE[ridge]
		var far_ledge: Vector2 = SKYLINE[ridge + 1]
		var roof_a := lerpf(ledge.y, far_ledge.y, inverse_lerp(ledge.x, far_ledge.x, a))
		var roof_b := lerpf(ledge.y, far_ledge.y, inverse_lerp(ledge.x, far_ledge.x, b))
		var u0 := (a - bounds.position.x) / bounds.size.x
		var u1 := (b - bounds.position.x) / bounds.size.x
		var top_a := bounds.position.y + bounds.size.y * wing_curve(u0, 0.0, phase, tail)
		var top_b := bounds.position.y + bounds.size.y * wing_curve(u1, 0.0, phase, tail)
		for j in range(BANDS.size() - 1):
			var v0: float = BANDS[j]
			var v1: float = BANDS[j + 1]
			var bottom_a := bounds.position.y + bounds.size.y * wing_curve(u0, v1, phase, tail)
			var bottom_b := bounds.position.y + bounds.size.y * wing_curve(u1, v1, phase, tail)
			if top_a <= roof_a or top_b <= roof_b:
				mesh.add_quad(PackedVector2Array([art_space * Vector2(a, top_a), art_space * Vector2(b, top_b),
					art_space * Vector2(b, bottom_b), art_space * Vector2(a, bottom_a)]),
					PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]),
					PackedFloat32Array([roof_a - top_a, roof_b - top_b, roof_b - bottom_b, roof_a - bottom_a]))
			top_a = bottom_a
			top_b = bottom_b
	return mesh
