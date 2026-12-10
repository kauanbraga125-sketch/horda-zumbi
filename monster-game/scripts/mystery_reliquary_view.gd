extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")
const BRASS := Color("d79c5e")
const HIGHLIGHT := Color("fff0b0")
const AMETHYST := Color("71508e")
const INK := Color("231627")
const JADE := Color("89f2ca")
const LIGHT := Vector3(-0.49, 0.76, 0.67)
const RIM := [
	Vector2(-0.62, -0.85), Vector2(0.62, -0.85), Vector2(0.85, -0.62), Vector2(0.85, 0.62),
	Vector2(0.62, 0.85), Vector2(-0.62, 0.85), Vector2(-0.85, 0.62), Vector2(-0.85, -0.62),
]
const BASE := [Vector2(-0.78, 0.77), Vector2(-0.62, 1.0), Vector2(-0.16, 1.0), Vector2(-0.045, 0.94)]
const COVER := [Vector2(0.04, 0.94), Vector2(0.15, 1.03), Vector2(0.30, 1.03), Vector2(0.57, 0.80), Vector2(0.71, 0.56)]
const TITLES := {
	"crystal": "SUPER FLY", "mask": "MASCARADO", "shield": "ESCUDO", "boost": "FRENESI",
	"harvester": "CAÇADOR NOTURNO", "spectral": "MANTO ESPECTRAL",
	"awakening": MonsterCatalog.AWAKENING_NAME, "scrap_jackpot": MonsterCatalog.SCRAP_JACKPOT_NAME,
	"bone_spring": MonsterCatalog.BONE_SPRING_NAME, "patchwork_titan": MonsterCatalog.PATCHWORK_TITAN_NAME,
	"gravewing": MonsterCatalog.GRAVEWING_NAME, "webbound": MonsterCatalog.WEBBOUND_NAME,
	"underbite": MonsterCatalog.UNDERBITE_NAME, "grave_grinder": MonsterCatalog.GRAVE_GRINDER_NAME,
	"horde_unleashed": MonsterCatalog.HORDE_UNLEASHED_NAME,
	"alien_power": "SIMBIONTE CÓSMICO", "orbital_power": "ESCUDO ORBITAL",
}

var opened: Array[Dictionary] = []

func reset() -> void:
	opened.clear()

func open_at(run, point: Vector2, reward: String, in_space: bool, time: float) -> void:
	if opened.size() >= 6:
		opened.pop_front()
	var offset := 0.0 if in_space else float(run.world_px)
	opened.append({"point": point + Vector2(offset, 0.0), "reward": reward,
		"at": float(run.elapsed), "phase": time, "space": in_space})

func project(point: Vector3, center: Vector2, size: float) -> Vector2:
	return center + Vector2(point.x, -point.y) * size * (5.8 / (5.8 - point.z))

func vertex(corner: int, ring: Vector2) -> Vector3:
	var edge: Vector2 = RIM[corner % RIM.size()]
	return Vector3(edge.x * ring.y, ring.x, edge.y * ring.y)

func build_section(faces: Array[Dictionary], rings: Array, rotation: Basis, offset: Vector3) -> void:
	for belt in range(rings.size() - 1):
		var low: Vector2 = rings[belt]
		var high: Vector2 = rings[belt + 1]
		for side in range(RIM.size()):
			var a := vertex(side, low)
			var b := vertex(side + 1, low)
			var c := vertex(side + 1, high)
			var d := vertex(side, high)
			var normal := rotation * (d - a).cross(b - a).normalized()
			if normal.z <= 0.0:
				continue
			var points := PackedVector3Array([rotation * a + offset, rotation * b + offset,
				rotation * c + offset, rotation * d + offset])
			var quartz := belt >= 2 and rings.size() == COVER.size()
			var color := AMETHYST.lightened(0.19) if quartz else (AMETHYST.darkened(0.18) if belt == 1 else BRASS.darkened(0.16 + belt * 0.05))
			faces.append({"points": points, "depth": (points[0].z + points[2].z) * 0.5, "color": color,
				"normal": normal, "panel": belt == 1 and side % 2 == 0, "crown": false})
	var last: Vector2 = rings[-1]
	var normal := rotation * Vector3.UP
	if normal.z > 0.0:
		var vertices := PackedVector3Array()
		for side in range(RIM.size()):
			vertices.append(rotation * vertex(side, last) + offset)
		faces.append({"points": vertices, "depth": (rotation * Vector3(0, last.x, 0) + offset).z,
			"color": AMETHYST.lightened(0.13) if rings.size() == COVER.size() else BRASS.darkened(0.12),
			"normal": normal, "panel": false, "crown": true})

func quadrilateral(points: PackedVector2Array, u: float, v: float) -> Vector2:
	return points[0].lerp(points[1], u).lerp(points[3].lerp(points[2], u), v)

func projected_area(points: PackedVector2Array) -> float:
	var area := 0.0
	var origin := points[0]
	for index in range(1, points.size() - 1):
		area += (points[index] - origin).cross(points[index + 1] - origin)
	return absf(area) * 0.5

func inset_panel(c: Node2D, points: PackedVector2Array, alpha: float, light: float, pulse: float) -> void:
	var inner := PackedVector2Array()
	for p in [Vector2(0.13, 0.14), Vector2(0.87, 0.14), Vector2(0.87, 0.86), Vector2(0.13, 0.86)]:
		inner.append(quadrilateral(points, p.x, p.y))
	c.draw_colored_polygon(inner, Color(INK.lerp(AMETHYST, light * 0.45), alpha))
	inner.append(inner[0])
	c.draw_polyline(inner, Color(BRASS, alpha * (0.54 + light * 0.28)), 1.4, true)
	for corner in range(4):
		c.draw_circle(inner[corner], 1.65, Color(HIGHLIGHT, alpha * 0.87), true, -1, true)
	var jewel := PackedVector2Array()
	for p in [Vector2(0.50, 0.84), Vector2(0.67, 0.52), Vector2(0.50, 0.19), Vector2(0.33, 0.52)]:
		jewel.append(quadrilateral(points, p.x, p.y))
	c.draw_colored_polygon(jewel, Color(JADE.darkened(0.39 - pulse * 0.23), alpha))
	c.draw_colored_polygon(PackedVector2Array([jewel[0], jewel[1], jewel[2]]),
		Color(JADE.lightened(pulse * 0.25), alpha * 0.86))
	var eye := quadrilateral(points, 0.50, 0.56)
	c.draw_circle(eye, 2.8, Color(INK, alpha), true, -1, true)
	c.draw_line(eye, quadrilateral(points, 0.50, 0.34), Color(INK, alpha), 2.2, true)

func section_outline(c: Node2D, rings: Array, rotation: Basis, offset: Vector3,
		center: Vector2, size: float, alpha: float) -> void:
	var points := PackedVector2Array()
	for ring in rings:
		for corner in range(RIM.size()):
			points.append(project(rotation * vertex(corner, ring) + offset, center, size))
	c.draw_polyline(Geometry2D.convex_hull(points), Color(ForegroundOutline.INK, alpha), 6.2, true)

func draw_reliquary(c: Node2D, center: Vector2, size: float, time: float, reveal: float, alpha: float) -> void:
	var pulse := 0.62 + sin(time * 4.6) * 0.32
	var yaw := time * 1.57 + 0.77
	var tilt := Basis(Vector3.RIGHT, 0.31 + cos(time * 2.61) * 0.075) * Basis(Vector3.UP, yaw)
	var lift := smoothstep(0.0, 0.43, reveal)
	var crown := Basis(Vector3.BACK, -lift * 0.57) * tilt
	var crown_offset := Vector3(lift * 0.20, lift * 1.20, lift * 0.15)
	var faces: Array[Dictionary] = []
	build_section(faces, BASE, tilt, Vector3.ZERO)
	build_section(faces, COVER, crown, crown_offset)
	faces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.depth < b.depth)
	for shadow in range(4):
		var radius := size * (1.17 + shadow * 0.24 + pulse * 0.08)
		c.draw_circle(center, radius, Color(JADE, alpha * (0.09 - shadow * 0.017)), true, -1, true)
	if lift > 0.005:
		var core := center - Vector2(0.0, size * lift * 0.60)
		c.draw_circle(core, size * (0.35 + pulse * 0.08), Color(JADE, 0.40 * alpha * lift), true, -1, true)
		c.draw_circle(core, size * 0.17, Color(HIGHLIGHT, alpha * lift), true, -1, true)
	if ForegroundOutline.enabled(c):
		section_outline(c, BASE, tilt, Vector3.ZERO, center, size, alpha)
		section_outline(c, COVER, crown, crown_offset, center, size, alpha)
	for face in faces:
		var vertices := PackedVector2Array()
		for point in face.points:
			vertices.append(project(point, center, size))
		var area := projected_area(vertices)
		# At a grazing angle, subpixel faces and their inlays cannot be triangulated reliably.
		if area < 0.6:
			continue
		var normal: Vector3 = face.normal
		var light := clampf(normal.dot(LIGHT), 0.0, 1.0)
		var shade: Color = Color(INK.lerp(face.color, 0.50 + light * 0.50), alpha)
		c.draw_colored_polygon(vertices, shade)
		var perimeter := vertices.duplicate()
		perimeter.append(vertices[0])
		c.draw_polyline(perimeter, Color(INK, alpha), 3.0, true)
		c.draw_line(vertices[-1], vertices[vertices.size() - 2],
			Color(BRASS.lerp(HIGHLIGHT, light * 0.63), alpha), 1.65, true)
		if bool(face.panel) and area >= 9.0:
			inset_panel(c, vertices, alpha, light, pulse)
		elif bool(face.crown):
			var top := Vector2.ZERO
			for p in vertices:
				top += p / float(vertices.size())
			var etched := PackedVector2Array()
			for p in vertices:
				etched.append(top.lerp(p, 0.66))
			etched.append(etched[0])
			c.draw_polyline(etched, Color(HIGHLIGHT, alpha * 0.77), 1.5, true)

func pickup(g, point: Vector2, time: float, with_shadow := true, opacity := 1.0) -> void:
	var c: Node2D = g.paint_target
	var pulse := 0.53 + sin(time * 4.6) * 0.28
	var bob := sin(time * 3.7) * 8.0 + sin(time * 6.3) * 2.0
	var center := point + Vector2(0.0, bob)
	if with_shadow:
		var ground := Vector2(point.x, g.runner.ground_y(point.x) - 1.0)
		c.draw_set_transform(ground, 0.0, Vector2(39.0, 7.0))
		c.draw_circle(Vector2.ZERO, 1.0 + pulse * 0.08, Color(JADE, opacity * 0.23), true, -1, true)
		c.draw_arc(Vector2.ZERO, 0.9, time * 1.4, time * 1.4 + 3.8, 35,
			Color(HIGHLIGHT, opacity * 0.55), 0.065, true)
		c.draw_set_transform(Vector2.ZERO)
	for i in range(6):
		var spin := time * (0.79 + i * 0.032) + i * TAU / 6.0
		var mote := center + Vector2(cos(spin) * (53.0 + i % 2 * 7.0),
			sin(spin) * 28.0 - 5.0 - i % 2 * 16.0)
		c.draw_circle(mote, 3.4, Color(JADE, opacity * 0.24), true, -1, true)
		c.draw_circle(mote, 1.55, Color(HIGHLIGHT, opacity * 0.86), true, -1, true)
	draw_reliquary(c, center, 39.0 if with_shadow else 30.0, time, 0.0, opacity)

func paint_open(g, in_space := false) -> void:
	var run = g.runner
	var c: Node2D = g.paint_target
	for i in range(opened.size() - 1, -1, -1):
		var animation := opened[i]
		var time := float(run.elapsed) - float(animation.at)
		if time < 0.0 or time >= 1.43:
			opened.remove_at(i)
			continue
		if bool(animation.space) != in_space:
			continue
		var offset := 0.0 if in_space else float(run.world_px)
		var center: Vector2 = animation.point - Vector2(offset, smoothstep(0.0, 0.58, time) * 27.0)
		var reveal := smoothstep(0.13, 0.69, time)
		var brightness := smoothstep(0.13, 0.28, time) * (1.0 - smoothstep(0.48, 0.94, time))
		var flash := PackedVector2Array([center + Vector2(-23, 2), center + Vector2(23, 2),
			center + Vector2(54, -112), center + Vector2(-54, -112)])
		c.draw_polygon(flash, PackedColorArray([Color(JADE, brightness * 0.67),
			Color(JADE, brightness * 0.67), Color(JADE, 0.0), Color(JADE, 0.0)]))
		for ray in range(12):
			var angle := TAU / 12.0 * ray + float(animation.phase) * 0.12
			var burst := Vector2.from_angle(angle) * (reveal * 99.0)
			c.draw_line(center + burst * 0.74, center + burst, Color(HIGHLIGHT, brightness * 0.82), 2.0, true)
		var alpha := 1.0 - smoothstep(0.66, 1.10, time)
		draw_reliquary(c, center, 39.0 + sin(reveal * PI) * 8.0,
			float(animation.phase) + time * 0.45, reveal, alpha)
		var label_alpha := smoothstep(0.29, 0.44, time) * (1.0 - smoothstep(1.00, 1.40, time))
		if label_alpha > 0.01:
			var label := str(TITLES.get(animation.reward, "PODER REVELADO"))
			var label_at := center - Vector2(0.0, 78.0 + reveal * 20.0)
			var text_width: float = g.art.body_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			var bounds := Rect2(label_at - Vector2(text_width * 0.5 + 12.0, 22.0),
				Vector2(text_width + 24.0, 30.0))
			g.panel(bounds, Color(INK, label_alpha * 0.9), Color(BRASS, label_alpha * 0.9), 8, 1, false)
			g.text(label, label_at, 18, Color(HIGHLIGHT, label_alpha), true, true, 1)
