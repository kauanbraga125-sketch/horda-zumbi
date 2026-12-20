extends RefCounted

const MARK := 0.863
const CYCLE := 1.20
const ATTACH := 0.40
const APPROACH_ANGLE := -1.10
const RELEASE_ANGLE := 1.08
const ROPE_LENGTHS := [94.0, 96.0, 109.0, 85.0]
const PALE_WEB := Color("e0f0ff")
const ART := "historia/avenida-travada/acrobata-da-teia"
const SOURCE := Vector2(252.0, 300.0)
const WRIST := Vector2(217.0, 24.0)
const DRAW_SCALE := 0.274
const GRID := Vector2i(14, 16)
const MODULATE := Color("d7dbe8")

enum Pose { CAST, CATCH, COIL, LEAP }

# Os pontos acompanham punhos, cotovelos, joelhos e botas no sprite.
const JOINTS := [
	Vector2(216, 31), Vector2(200, 89), Vector2(35, 161), Vector2(83, 153),
	Vector2(24, 275), Vector2(87, 222), Vector2(216, 164), Vector2(175, 249),
]
const RADII := [
	Vector2(53, 66), Vector2(35, 55), Vector2(51, 36), Vector2(35, 32),
	Vector2(56, 55), Vector2(37, 47), Vector2(43, 45), Vector2(48, 58),
]
const MOTION := [
	[Vector2(-43, -5), Vector2(-21, -5), Vector2(-13, 19), Vector2(-9, 8),
		Vector2(13, 4), Vector2(9, 9), Vector2(4, 17), Vector2(6, 11)],
	[Vector2(-11, -15), Vector2(-7, -10), Vector2(19, 15), Vector2(9, 6),
		Vector2(10, 14), Vector2(3, 8), Vector2(5, -8), Vector2(9, 5)],
	[Vector2(-27, 5), Vector2(-15, 9), Vector2(31, 27), Vector2(11, 13),
		Vector2(43, -35), Vector2(19, -19), Vector2(-14, -10), Vector2(-19, -23)],
	[Vector2(11, 35), Vector2(2, 15), Vector2(-12, -11), Vector2(-9, -7),
		Vector2(-12, -9), Vector2(-9, -5), Vector2(13, 17), Vector2(23, -1)],
]

var sprite: Texture2D
var uvs := PackedVector2Array()
var triangles := PackedInt32Array()
var colors := PackedColorArray()
var keyframes: Array[PackedVector2Array] = []
var wrist_positions := PackedVector2Array()

func load_art(art) -> bool:
	if sprite == null:
		sprite = art.landscape(ART)
		if sprite == null:
			return false
		make_mesh()
	return true

func make_mesh() -> void:
	for row in range(GRID.y + 1):
		for col in range(GRID.x + 1):
			uvs.append(Vector2(float(col) / GRID.x, float(row) / GRID.y))
			colors.append(MODULATE)
			if row == GRID.y or col == GRID.x:
				continue
			var a := row * (GRID.x + 1) + col
			var b := a + GRID.x + 1
			triangles.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	for changes: Array in MOTION:
		var frame := PackedVector2Array()
		for uv: Vector2 in uvs:
			frame.append(deform(uv * SOURCE, changes))
		keyframes.append(frame)
		wrist_positions.append(deform(WRIST, changes))

func deform(point: Vector2, changes: Array) -> Vector2:
	var shift := Vector2.ZERO
	var influence := 0.0
	for i in JOINTS.size():
		var distance := ((point - Vector2(JOINTS[i])) / Vector2(RADII[i])).length()
		var weight := 1.0 - smoothstep(0.12, 1.0, distance)
		shift += Vector2(changes[i]) * weight
		influence += weight
	return point + shift / maxf(1.0, influence)

func paint(art, canvas: Node2D, view: Rect2, clip: Rect2, rooftops: PackedVector2Array, age: float) -> void:
	var elapsed := age + 1.46
	if elapsed < 0.0:
		return
	var cycle := floori(elapsed / CYCLE)
	if cycle >= rooftops.size():
		var exit := (elapsed - rooftops.size() * CYCLE) / 1.09
		if exit > 1.0:
			return
		var last := rooftops.size() - 1
		var from := pendulum(rooftops[last], ROPE_LENGTHS[last], RELEASE_ANGLE)
		var out := Vector2(view.end.x + 128.0, view.position.y + view.size.y * 0.148)
		var center := from.lerp(out, smoothstep(0.0, 1.0, exit))
		center.y -= sin(exit * PI) * 47.0
		draw_pose(canvas, clip, Pose.LEAP, Pose.CAST, exit * 0.76, center, lerpf(-0.20, -0.34, exit))
		loose_web(canvas, rooftops[last], from, exit * 1.33)
		return

	var phase := fposmod(elapsed, CYCLE) / CYCLE
	var hook := rooftops[cycle]
	var radius: float = ROPE_LENGTHS[cycle]
	var entry := pendulum(hook, radius, APPROACH_ANGLE)
	var center: Vector2
	var first: Pose
	var second: Pose
	var blend: float
	var lean: float
	var tension: float
	if phase < ATTACH:
		var flight := phase / ATTACH
		var from := Vector2(view.position.x - 106.0, entry.y + 35.0)
		if cycle > 0:
			from = pendulum(rooftops[cycle - 1], ROPE_LENGTHS[cycle - 1], RELEASE_ANGLE)
			loose_web(canvas, rooftops[cycle - 1], from, flight)
		center = from.lerp(entry, smoothstep(0.0, 1.0, flight))
		center.y -= sin(flight * PI) * 46.0
		first = Pose.LEAP
		second = Pose.CAST
		blend = smoothstep(0.19, 0.80, flight)
		lean = lerpf(-0.20, 0.22, flight) - 0.33 * sin(PI * flight)
		tension = smoothstep(0.45, 0.92, flight)
	else:
		var arc := (phase - ATTACH) / (1.0 - ATTACH)
		var angle := lerpf(APPROACH_ANGLE, RELEASE_ANGLE, smoothstep(0.0, 1.0, arc))
		center = pendulum(hook, radius, angle)
		if arc < 0.33:
			first = Pose.CAST
			second = Pose.CATCH
			blend = smoothstep(0.0, 0.33, arc)
		elif arc < 0.76:
			first = Pose.CATCH
			second = Pose.COIL
			blend = smoothstep(0.33, 0.76, arc)
		else:
			first = Pose.COIL
			second = Pose.LEAP
			blend = smoothstep(0.76, 1.0, arc)
		lean = -0.24 * sin(angle)
		tension = 1.0

	var wrist := wrist_positions[first].lerp(wrist_positions[second], blend)
	var hand := project(wrist, center, lean)
	if tension > 0.006:
		var tip := hand.lerp(hook, tension)
		var bow := hand.lerp(tip, 0.48) + Vector2(-3.0, 8.0 * (1.0 - tension))
		var line := PackedVector2Array([hand, bow, tip])
		canvas.draw_polyline(line, Color(PALE_WEB, 0.26), 3.9, true)
		canvas.draw_polyline(line, Color(PALE_WEB, 0.93), 1.27, true)
		if tension >= 0.96 and phase < ATTACH + 0.14 and clip.grow(25.0).has_point(hook):
			var spark := 1.0 - smoothstep(ATTACH, ATTACH + 0.14, phase)
			art.draw_clipped(canvas, art.mist_texture(), Rect2(hook - Vector2(12.0, 8.0), Vector2(24.0, 16.0)),
				Color("e6efff", spark * 0.62), clip.position.x, clip.end.x)
	draw_pose(canvas, clip, first, second, blend, center, lean)

func pendulum(hook: Vector2, length: float, angle: float) -> Vector2:
	return hook + Vector2(sin(angle) * (length + 8.0), cos(angle) * length + 24.0)

func loose_web(canvas: Node2D, hook: Vector2, former_center: Vector2, progress: float) -> void:
	if progress >= 0.40:
		return
	var slack := progress / 0.40
	var hand := project(wrist_positions[Pose.LEAP], former_center, -0.20)
	var tip := hook.lerp(hand, 1.0 - slack * 0.78)
	var droop := hook.lerp(tip, 0.55) + Vector2(-10.0 * slack, 14.0 * slack)
	canvas.draw_polyline(PackedVector2Array([hook, droop, tip]), Color(PALE_WEB, (1.0 - slack) * 0.48), 1.05, true)

func project(point: Vector2, center: Vector2, angle: float) -> Vector2:
	var local := (point - SOURCE * 0.5) * Vector2(-DRAW_SCALE, DRAW_SCALE)
	return center + local.rotated(angle)

func draw_pose(canvas: Node2D, clip: Rect2, first: Pose, second: Pose, blend: float, center: Vector2, angle: float) -> void:
	if not clip.grow(100.0).has_point(center):
		return
	var points := PackedVector2Array()
	points.resize(uvs.size())
	var from := keyframes[first]
	var to := keyframes[second]
	for i in points.size():
		points[i] = project(from[i].lerp(to[i], blend), center, angle)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangles, points, colors, uvs,
		PackedInt32Array(), PackedFloat32Array(), sprite.get_rid())
