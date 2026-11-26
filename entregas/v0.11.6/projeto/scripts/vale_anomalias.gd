extends RefCounted

const VALLEY := preload("res://assets/art/vale-anomalias/fundo.png")
const MUSEUM := preload("res://assets/art/vale-anomalias/museu.png")
const PINES := preload("res://assets/art/vale-anomalias/pinheiros.png")
const PROPS := preload("res://assets/art/vale-anomalias/achados.png")
const TERRAIN := preload("res://assets/art/vale-anomalias/terreno.png")
const BANKS := preload("res://assets/art/vale-anomalias/apoios.png")
const SCREENS := preload("res://assets/art/vale-anomalias/passagens.png")
const FONT := preload("res://assets/fonts/LilitaOne-Regular.ttf")
const BACKDROPS := [
	VALLEY,
	preload("res://assets/art/vale-anomalias/desfiladeiro.png"),
	preload("res://assets/art/vale-anomalias/vila.png"),
	preload("res://assets/art/vale-anomalias/bosque.png"),
]
const HORIZONS := [0.75, 0.66, 0.77, 0.76]
const BOUNDARIES := [0.0, 0.23, 0.50, 0.74, 1.0]
const TILE_INDICES := [0, 3, 1, 2]
const PINE_TINTS := [Color("cfb495"), Color("be9bac"), Color("a58a9f"), Color("71849b")]
const PASSAGES := ["saida", "paredao", "pilar", "cedros"]
const PASSAGE_FOG := [Color("bb9b85"), Color("dcaa94"), Color("b7a0b8"), Color("8b96ac")]
const BANK_NAMES := ["terra_apoio", "pedra_apoio", "pedra_apoio", "musgo_apoio"]
const BILL_EXITS := {
	2: {"door": Rect2(0.512, 0.618, 0.033, 0.129), "kind": "hinge"},
	3: {"door": Rect2(0.855, 0.638, 0.047, 0.115), "kind": "roots"},
}
const VERGE_RATE := 0.76
const VERGE_Y := HordeRun.FLOOR - 41.0
const TUNNEL_BLEND := 234.0
const PROP_NAMES := ["torre", "maquina", "portal", "placa", "toco", "monstro", "terra_apoio", "pedra_apoio", "musgo_apoio", "bilheteria", "bancada", "cerca"]

var haze := GradientTexture2D.new()
var visitors := preload("res://scripts/vale_visitantes.gd").new()
var prop_regions: Dictionary

func _init() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.53), Color(1, 1, 1, 0)])
	haze.gradient = gradient
	haze.fill = GradientTexture2D.FILL_RADIAL
	haze.fill_from = Vector2(0.5, 0.5)
	haze.fill_to = Vector2(1.0, 0.5)
	var atlas = JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/vale-anomalias/atlas.json"))
	for name in PROP_NAMES + PASSAGES:
		var r: Array = atlas[name]
		prop_regions[name] = Rect2(r[0], r[1], r[2], r[3])

func journey_bounds(run: HordeRun, right: float) -> Vector2:
	if run.is_story_course() and run.area() == MonsterCatalog.VALE_ANOMALIAS:
		return Vector2(0.0, float(run.story_course.meters) * 30.0)
	for i in range(run.tunnels.size() - 1, -1, -1):
		var tunnel := run.tunnels[i]
		if int(tunnel.to) != MonsterCatalog.VALE_ANOMALIAS: continue
		var exit := float(tunnel.entry) + float(tunnel.length)
		if exit > run.world_px + maxf(0.0, right - HordeRun.ANCHOR): continue
		var length := HordeTuning.tunnel_interval(HordeDirector.stage_speed(int(tunnel.number)))
		if i + 1 < run.tunnels.size():
			length = maxf(1.0, float(run.tunnels[i + 1].entry) - exit)
		return Vector2(exit, length)
	return Vector2(0, HordeTuning.TUNNEL_DISTANCE)

func section(progress: float) -> int:
	for i in range(BACKDROPS.size() - 1, 0, -1):
		if progress >= BOUNDARIES[i]: return i
	return 0

func visible_ground(run: HordeRun, left: float, right: float) -> Vector2:
	if MonsterCatalog.VALE_ANOMALIAS not in run.route: return Vector2.ZERO
	var bounds := journey_bounds(run, right)
	var start := HordeRun.ANCHOR + bounds.x - float(run.world_px)
	if bounds.x == 0.0 and run.area() != MonsterCatalog.VALE_ANOMALIAS: return Vector2.ZERO
	if start > right or start + bounds.y < left: return Vector2.ZERO
	return Vector2(start, start + bounds.y)

func chapter_clip(clip: Rect2, screen_start: float, length: float, chapter: int) -> Rect2:
	var left := clip.position.x if chapter == 0 else maxf(clip.position.x, screen_start + length * float(BOUNDARIES[chapter]))
	var right := clip.end.x if chapter == BACKDROPS.size() - 1 else minf(clip.end.x, screen_start + length * float(BOUNDARIES[chapter + 1]))
	return Rect2(left, clip.position.y, maxf(0.0, right - left), clip.size.y)

func bill_exits(run: HordeRun, view: Rect2) -> Array[Dictionary]:
	var bounds := journey_bounds(run, view.end.x)
	var chapter := section((run.world_px - bounds.x) / bounds.y)
	if not BILL_EXITS.has(chapter): return []
	var exit: Dictionary = BILL_EXITS[chapter].duplicate()
	exit.area = MonsterCatalog.VALE_ANOMALIAS
	exit.layer = chapter
	return [exit]

func bill_exit_geometry(run: HordeRun, view: Rect2, exit: Dictionary) -> Dictionary:
	var bounds := journey_bounds(run, view.end.x)
	var chapter := int(exit.layer)
	var backdrop := landscape_rect(view, chapter, (run.world_px - bounds.x) / bounds.y)
	var door: Rect2 = exit.door
	var texture: Texture2D = BACKDROPS[chapter]
	var rate := 0.13 * view.size.x / (bounds.y * (float(BOUNDARIES[chapter + 1]) - float(BOUNDARIES[chapter])))
	return {"box": Rect2(backdrop.position + backdrop.size * door.position, backdrop.size * door.size),
		"source": Rect2(texture.get_size() * door.position, texture.get_size() * door.size),
		"texture": texture, "rate": rate}

func paint(canvas: Node2D, run: HordeRun, time: float, view: Rect2, left: float, right: float,
		bill_exit := Callable()) -> void:
	var clip := view.intersection(Rect2(left, view.position.y, right - left, view.size.y))
	if not clip.has_area(): return
	var bounds := journey_bounds(run, view.end.x)
	var travel := float(run.world_px) - bounds.x
	var screen_start := HordeRun.ANCHOR - travel
	for chapter in range(BACKDROPS.size()):
		var slice := chapter_clip(clip, screen_start, bounds.y, chapter)
		if not slice.has_area(): continue
		var backdrop := landscape_rect(view, chapter, travel / bounds.y)
		paint_landscape(canvas, backdrop, slice, chapter, time)
		paint_places(canvas, run, slice, backdrop, travel, bounds.y, chapter, time)
		if bill_exit.is_valid():
			bill_exit.call(canvas, MonsterCatalog.VALE_ANOMALIAS, chapter, slice)
		if chapter != 1: paint_verge_details(canvas, slice, travel, chapter)
		paint_air(canvas, slice, travel, time, chapter)
	for i in range(PASSAGES.size()):
		var x := screen_start + bounds.y * float(BOUNDARIES[i]) + (73.0 if i == 0 else 0.0)
		if x < clip.position.x - 510.0 or x > clip.end.x + 510.0: continue
		paint_passage(canvas, clip, x, i, time)

func paint_landscape(canvas: Node2D, dest: Rect2, clip: Rect2, chapter: int, time: float) -> void:
	draw_clipped(canvas, BACKDROPS[chapter], dest, clip)
	if chapter <= 1:
		var stream := Vector2(0.361, 0.375) if chapter == 0 else Vector2(0.320, 0.113)
		for i in range(9):
			var drop := fposmod(time * (0.70 + 0.10 * (i % 3)) + i * 0.31, 1.0)
			var flow := stream + Vector2(float(i % 5 - 2) * 0.003, drop * (0.182 if chapter == 0 else 0.54))
			if chapter == 1: flow.x += 0.012 * drop
			var at := dest.position + dest.size * flow
			if fits_point(clip, at, 18.0):
				canvas.draw_line(at, at + Vector2(1, 6.0 + drop * 9.0), Color(0.84, 1, 1, sin(drop * PI) * 0.20), 1.6, true)
		if chapter == 1:
			for i in range(9):
				var x := dest.position.x + dest.size.x * (0.17 + fposmod(float(i) * 0.104 + time * 0.013, 0.68))
				var y := dest.position.y + dest.size.y * 0.748 + float(i % 5) * 16.0
				draw_clipped(canvas, haze, Rect2(x, y, 84.0 + i * 3.0, 4.0), clip, Color(0.76, 0.98, 0.92, 0.16 + 0.10 * sin(time * 2.0 + i)))
	elif chapter == 2:
		var lamp := dest.position + dest.size * Vector2(0.524, 0.240)
		draw_clipped(canvas, haze, Rect2(lamp - Vector2(22, 22), Vector2(44, 44)), clip, Color(1, 0.40, 0.28, 0.26 + sin(time * 4.0) * 0.17))

func landscape_rect(view: Rect2, chapter: int, progress: float) -> Rect2:
	var dest := cover(BACKDROPS[chapter], view)
	dest.size *= 1.20
	var phase := clampf(inverse_lerp(float(BOUNDARIES[chapter]), float(BOUNDARIES[chapter + 1]), progress), 0.0, 1.0)
	dest.position.x = view.get_center().x - dest.size.x * 0.5 + view.size.x * lerpf(0.065, -0.065, phase)
	var rise := 72.0 if chapter in [0, 3] else 45.0
	dest.position.y = clampf(HordeRun.FLOOR - rise - dest.size.y * float(HORIZONS[chapter]), view.end.y - dest.size.y, view.position.y)
	return dest

func paint_places(canvas: Node2D, run: HordeRun, clip: Rect2, backdrop: Rect2, travel: float, length: float, chapter: int, time: float) -> void:
	var land := HordeRun.FLOOR - 79.0
	match chapter:
		0:
			paint_museum(canvas, backdrop, clip)
			paint_grove(canvas, clip, travel, chapter, land + 14.0)
		1:
			var x := 687.0 + (length * 0.380 - travel) * 0.31
			paint_lake_creature(canvas, Vector2(x, backdrop.position.y + backdrop.size.y * 0.762), time, clip)
		2:
			var x := 817.0 + (length * 0.559 - travel) * 0.27
			var base := Vector2(x, land - 2.0)
			footing(canvas, base, 263.0, 50.0, clip, chapter)
			shadow(canvas, base, 77.0, clip)
			prop(canvas, "torre", base, 203.0, clip, Color("d0b8b8"))
		3:
			paint_grove(canvas, clip, travel, chapter, land + 4.0)
			var x := 755.0 + (length * 0.858 - travel) * 0.44
			var base := Vector2(x, land + 4.0)
			footing(canvas, base, 302.0, 56.0, clip, chapter)
			paint_gate(canvas, base, time, clip)

	if chapter != 1:
		paint_verge(canvas, clip, travel, chapter)
	paint_sign(canvas, run, clip, travel, length, chapter)
	if chapter == 0:
		var kids := Vector2(962.0 + (length * 0.047 - travel) * 0.41, VERGE_Y + 3.0)
		visitors.explorers(canvas, clip, kids, travel * (VERGE_RATE - 0.41), time)

		var seller := Vector2(790.0 + (length * 0.101 - travel) * 0.61, VERGE_Y + 4.0)
		shadow(canvas, seller, 58, clip)
		visitors.stall_keeper(canvas, clip, seller, time, 3)
		support(canvas, "bilheteria", seller + Vector2(0, 4), Vector2(119, 62), clip)

		var pig := Vector2(706.0 + (length * 0.168 - travel) * VERGE_RATE, VERGE_Y + 1.0)
		visitors.pig(canvas, clip, pig, time)
		support(canvas, "cerca", pig + Vector2(12, 21), Vector2(134, 37), clip, Color("dec8a0"))

		var stump := Vector2(882.0 + (length * 0.179 - travel) * VERGE_RATE, VERGE_Y + 3.0)
		footing(canvas, stump, 117.0, 27.0, clip, 0)
		var box := prop_rect(stump, "toco", 67.0)
		visitors.peek(canvas, box, clip, time)
		draw_clipped(canvas, PROPS, box, clip, Color.WHITE, prop_regions["toco"])
	elif chapter == 2:
		var machine := Vector2(813.0 + (length * 0.648 - travel) * VERGE_RATE, VERGE_Y + 5.0)
		paint_machine(canvas, machine, time, clip)
		var worker := machine - Vector2(111, 0)
		shadow(canvas, worker, 49, clip)
		visitors.stall_keeper(canvas, clip, worker, time, 2)
		support(canvas, "bancada", worker + Vector2(3, 4), Vector2(118, 60), clip, Color("d9b8b3"))

func paint_museum(canvas: Node2D, backdrop: Rect2, clip: Rect2) -> void:
	# The last stair rests on the painted clearing and shares its camera transform.
	var step := backdrop.position + backdrop.size * Vector2(0.649, 0.779)
	var size := MUSEUM.get_size() * (backdrop.size.y * 0.265 / MUSEUM.get_height())
	var house := Rect2(step - size * Vector2(0.523, 0.970), size)
	var contact := Rect2(house.position + size * Vector2(0.015, 0.928), size * Vector2(0.982, 0.108))
	draw_clipped(canvas, haze, contact, clip, Color(0.22, 0.13, 0.16, 0.68))
	draw_clipped(canvas, MUSEUM, house, clip, Color("e2c9ae"))

func paint_grove(canvas: Node2D, clip: Rect2, travel: float, chapter: int, elevation: float) -> void:
	var offset := travel * 0.37
	for i in range(floori((clip.position.x + offset) / 805.0) - 1, ceili((clip.end.x + offset) / 805.0) + 1):
		var x := i * 805.0 - offset + sin(i * 6.13) * 105.0
		var height := 268.0 + 70.0 * absf(sin(i * 5.12))
		var size := PINES.get_size() * (height / PINES.get_height())
		var root := Vector2(x, elevation + sin(i * 4.13) * 6.0)
		footing(canvas, root, size.x * 1.32, 47.0, clip, chapter)
		draw_clipped(canvas, PINES, Rect2(root - Vector2(size.x * 0.5, size.y), size), clip, PINE_TINTS[chapter])

func paint_verge(canvas: Node2D, clip: Rect2, travel: float, chapter: int) -> void:
	var tile := terrain_tile(chapter)
	tile.size.y *= 0.25
	if chapter == 0:
		tile.position.y += 35.0
		tile.size.y -= 29.0
	var width := 380.0
	var scroll := travel * VERGE_RATE
	var band := clip.intersection(Rect2(clip.position.x, VERGE_Y - 2.0, clip.size.x, 61.0))
	if not band.has_area(): return
	var tint: Color = [Color("cbae87"), Color.WHITE, Color("b58f9d"), Color("8d9d9a")][chapter]
	for i in range(floori((band.position.x + scroll) / width), ceili((band.end.x + scroll) / width)):
		var x := i * width - scroll
		draw_clipped(canvas, TERRAIN, Rect2(x, band.position.y, width, 66.0), band, tint, tile)

func paint_verge_details(canvas: Node2D, clip: Rect2, travel: float, chapter: int) -> void:
	var offset := travel * 0.89
	for i in range(floori((clip.position.x + offset) / 493.0), ceili((clip.end.x + offset) / 493.0) + 1):
		var x := i * 493.0 - offset + sin(i * 6.87) * 92.0
		var foot := Vector2(x, HordeRun.FLOOR - 1.0)
		var height := 34.0 + absf(sin(i * 3.26)) * 11.0
		var tint := Color("d3b591") if chapter == 0 else Color("a79da4")
		support(canvas, BANK_NAMES[chapter], foot, Vector2(166.0, height), clip, tint)

func paint_sign(canvas: Node2D, run: HordeRun, clip: Rect2, travel: float, length: float, chapter: int) -> void:
	var x := HordeRun.ANCHOR + ((float(BOUNDARIES[chapter]) + 0.051) * length - travel) * VERGE_RATE
	var foot := Vector2(x, run.ground_y(x) + 3.0 if chapter == 1 else VERGE_Y + 6.0)
	if chapter != 1: footing(canvas, foot, 111.0, 25.0, clip, chapter)
	else: shadow(canvas, foot, 32.0, clip)
	var sign := prop(canvas, "placa", foot, 94.0, clip)
	if not clip.encloses(sign): return
	var label: String = ["TRILHA 03", "PONTE DO SALTO", "RÁDIO DO VALE", "ESTAÇÃO 03"][chapter]
	var line := sign.position + sign.size * Vector2(0.49, 0.285)
	var width := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	canvas.draw_string(FONT, line - Vector2(width * 0.5, 0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("432e36"))
	if chapter == 3:
		canvas.draw_string(FONT, line + Vector2(-28, 19), "WUHV SDVVRV", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("553943"))

func footing(canvas: Node2D, at: Vector2, width: float, height: float, clip: Rect2, chapter: int) -> void:
	var name: String = BANK_NAMES[chapter]
	support(canvas, name, at + Vector2(0, height * 0.73), Vector2(width, height), clip)

func support(canvas: Node2D, name: String, foot: Vector2, size: Vector2, clip: Rect2, tint := Color.WHITE) -> void:
	var rect := Rect2(foot - Vector2(size.x * 0.5, size.y), size)
	draw_clipped(canvas, BANKS, rect, clip, tint, prop_regions[name])

func paint_passage(canvas: Node2D, clip: Rect2, x: float, index: int, time: float) -> void:
	var tone: Color = PASSAGE_FOG[index]
	for i in range(8):
		var portion := float(i) / 7.0
		var centre := Vector2(x + sin(time * 0.37 + i * 2.5) * (14.0 + portion * 14.0), lerpf(clip.position.y - 14.0, HordeRun.FLOOR - 49.0, portion))
		var size := Vector2(355.0 + i * 23.0, 244.0 + i * 3.0)
		draw_clipped(canvas, haze, Rect2(centre - size * 0.5, size), clip, Color(tone, 0.86))
	var region: Rect2 = prop_regions[PASSAGES[index]]
	var height := maxf(608.0, HordeRun.FLOOR - clip.position.y + 36.0)
	var width := region.size.x * height / region.size.y
	var shape := Rect2(x - width * 0.5, HordeRun.FLOOR - height + 9.0, width, height)
	draw_clipped(canvas, SCREENS, shape, clip, Color.WHITE, region)
	for i in range(4):
		var drift := sin(time * 0.56 + i * 1.71) * 38.0
		var y := HordeRun.FLOOR - 171.0 + i * 36.0
		draw_clipped(canvas, haze, Rect2(x - 308.0 + drift, y, 610.0 + i * 24.0, 70.0 + i * 7.0), clip, Color(tone, 0.24 + i * 0.05))

func paint_road_fog(canvas: Node2D, run: HordeRun, time: float, clip: Rect2) -> void:
	var span := visible_ground(run, clip.position.x - 390.0, clip.end.x + 390.0)
	if span == Vector2.ZERO: return
	var length := span.y - span.x
	for i in range(5):
		var x := span.x + length * float(BOUNDARIES[i])
		if x < clip.position.x - 370.0 or x > clip.end.x + 370.0: continue
		var y := run.ground_y(x)
		var tone: Color = PASSAGE_FOG[mini(i, 3)]
		for layer in range(3):
			var drift := sin(time * 0.91 + layer * 1.53) * (32.0 + layer * 19.0)
			var size := Vector2(490.0 + layer * 93.0, 88.0 + layer * 23.0)
			var rect := Rect2(x + drift - size.x * 0.5, y - 69.0 - layer * 11.0, size.x, size.y)
			draw_clipped(canvas, haze, rect, clip, Color(tone, 0.26 + layer * 0.045))

func paint_lake_creature(canvas: Node2D, water: Vector2, time: float, clip: Rect2) -> void:
	if water.x < clip.position.x - 180.0 or water.x > clip.end.x + 180.0: return
	var rise := smoothstep(-0.2, 0.62, sin(time * 1.7 + 0.3))
	var depth := clip.intersection(Rect2(clip.position.x, clip.position.y, clip.size.x, water.y - clip.position.y))
	var silhouette := prop(canvas, "monstro", water + Vector2(sin(time * 1.15) * 23.0, 124.0 * (1.0 - rise)), 135.0, depth, Color("b1b7ae"))
	var lamp := silhouette.position + silhouette.size * Vector2(0.71, 0.35)
	if fits_point(depth, lamp, 18.0):
		draw_clipped(canvas, haze, Rect2(lamp - Vector2(18, 18), Vector2(36, 36)), depth, Color(1, 0.70, 0.27, 0.43))
	for i in range(5):
		var ripple := fposmod(time * 0.9 + i * 0.23, 1.0)
		var x := water.x + (i - 2) * 16.0 - ripple * 40.0
		draw_clipped(canvas, haze, Rect2(x - 48.0, water.y + ripple * 15.0, 96.0 + 50.0 * ripple, 3.0), clip, Color(0.72, 0.96, 0.94, (1.0 - ripple) * 0.35))

func paint_machine(canvas: Node2D, foot: Vector2, time: float, clip: Rect2) -> void:
	shadow(canvas, foot, 44.0, clip)
	var box := prop(canvas, "maquina", foot, 122.0, clip)
	var lamp := box.position + box.size * Vector2(0.79, 0.28)
	var pulse := (0.42 + 0.30 * sin(time * 6.1)) * (0.78 + 0.21 * sin(time * 15.3))
	draw_clipped(canvas, haze, Rect2(lamp - Vector2(23, 23), Vector2(46, 46)), clip, Color(1, 0.61, 0.27, pulse))

func paint_gate(canvas: Node2D, foot: Vector2, time: float, clip: Rect2) -> void:
	shadow(canvas, foot, 149.0, clip)
	var box := prop(canvas, "portal", foot, 172.0, clip, Color("9eafbd"))
	var at := box.position + box.size * Vector2(0.522, 0.502)
	if not fits_point(clip, at, 51.0): return
	var open := 0.52 + 0.48 * sin(time * 2.4 + 0.8)
	draw_clipped(canvas, haze, Rect2(at - Vector2(89, 94), Vector2(178, 188)), clip, Color(0.19, 0.93, 0.77, 0.09 + open * 0.28))
	for i in range(3):
		var radius := 24.0 + i * 5.2 + sin(time * 3.0 + i) * 2.0
		var start := time * (0.94 - i * 0.18) + i * 2.12
		canvas.draw_arc(at, radius, start, start + TAU * 0.64, 32, Color(0.31, 1.0, 0.84, (0.24 + open * 0.44) / (1.0 + i * 0.5)), 1.8, true)
	for i in range(6):
		var angle := TAU * float(i) / 6.0 + time * 0.24
		var radial := Vector2.from_angle(angle)
		var point := at + radial * 41.0
		canvas.draw_line(point, point - radial * 6.0 + radial.orthogonal() * 4.0, Color(0.70, 0.98, 0.72, open * 0.75), 2.0, true)
	var symbol := PackedVector2Array([at + Vector2(0, -14), at + Vector2(14, 10), at + Vector2(-14, 10), at + Vector2(0, -14)])
	var glow_color := Color(0.96, 0.78, 0.46, smoothstep(0.65, 0.95, open) * 0.82)
	canvas.draw_polyline(symbol, glow_color, 1.7, true)
	canvas.draw_circle(at + Vector2(0, 2), 2.8, glow_color, true, -1.0, true)

func paint_air(canvas: Node2D, clip: Rect2, travel: float, time: float, chapter: int) -> void:
	var fog := Color(0.86, 0.72, 0.56, 0.20) if chapter in [0, 2] else Color(0.57, 0.78, 0.83, 0.27)
	for i in range(5):
		var x := fposmod(i * 438.0 - travel * 0.37 + time * 21.0, 2190.0) - 260.0
		var y := HordeRun.FLOOR - 57.0 + sin(time * 0.57 + i) * 20.0
		draw_clipped(canvas, haze, Rect2(x - 210.0, y - 22.0, 420.0, 48.0), clip, fog)
	for i in range(17):
		var phase := i * 2.31 + time
		var x := fposmod(i * 126.0 - travel * 0.63 + sin(phase * 0.7) * 25.0, 2350.0) - 140.0
		var y := HordeRun.FLOOR - 27.0 - float(i % 7) * 27.0 + cos(phase * 1.28) * 14.0
		var at := Vector2(x, y)
		if not fits_point(clip, at, 8.0): continue
		var shine := 0.26 + 0.24 * sin(phase * 2.1)
		canvas.draw_circle(at, 7.0, Color(1.0, 0.78, 0.35, shine * 0.24))
		canvas.draw_circle(at, 1.65 + float(i % 3) * 0.4, Color(1.0, 0.95, 0.65, shine + 0.17), true, -1.0, true)

func paint_ground(canvas: Node2D, run: HordeRun, clip: Rect2, span: Vector2, offset: float) -> void:
	if not clip.has_area(): return
	var length := span.y - span.x
	var bridge_start := span.x + length * float(BOUNDARIES[1])
	var bridge_end := span.x + length * float(BOUNDARIES[2])
	var woods := span.x + length * float(BOUNDARIES[3])
	var trail := band(clip, span.x, bridge_start + 43.0)
	var town := band(clip, bridge_end - 62.0, woods + 141.0)
	var forest := band(clip, woods - 136.0, span.y)
	paint_trail(canvas, trail, offset, 0, Vector2(span.x, span.x + TUNNEL_BLEND))
	paint_trail(canvas, town, offset, 2)
	paint_trail(canvas, forest, offset, 3, Vector2(woods - 136.0, woods + 141.0), Vector2(span.y - TUNNEL_BLEND, span.y))
	var bridge := band(clip, bridge_start - 61.0, bridge_end + 61.0)
	if bridge.has_area():
		for x in [bridge_start - 13.0, bridge_end + 13.0]:
			footing(canvas, Vector2(x, clip.position.y + 52.0), 350.0, 104.0, clip, 1)
		paint_bridge_spans(canvas, run, bridge, offset)

func band(clip: Rect2, left: float, right: float) -> Rect2:
	return clip.intersection(Rect2(left, clip.position.y, maxf(0.0, right - left), clip.size.y))

func paint_trail(canvas: Node2D, rect: Rect2, offset: float, chapter: int, fade_in := Vector2.ZERO, fade_out := Vector2.ZERO) -> void:
	if not rect.has_area(): return
	var tile := terrain_tile(chapter)
	if chapter == 0:
		tile.position.y += 31.0
		tile.size.y -= 31.0
	paint_tiles(canvas, tile, rect, offset, maxf(172.0, rect.size.y), 312.0, fade_in, fade_out)

func paint_bridge_spans(canvas: Node2D, run: HordeRun, rect: Rect2, offset: float) -> void:
	var openings: Array[Vector2] = []
	for entity in run.entities:
		if entity.taken or (entity.kind != "gap" and not (entity.kind == "collapse" and entity.get("collapsed", false))):
			continue
		var left := maxf(rect.position.x, float(entity.x))
		var right := minf(rect.end.x, float(entity.x) + float(entity.width))
		if right > left and absf(float(entity.y) - rect.position.y) < 3.0:
			openings.append(Vector2(left, right))
	openings.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var start := rect.position.x
	for opening in openings:
		if opening.x > start:
			paint_bridge(canvas, Rect2(start, rect.position.y, opening.x - start, rect.size.y), offset)
		start = maxf(start, opening.y)
	if start < rect.end.x:
		paint_bridge(canvas, Rect2(start, rect.position.y, rect.end.x - start, rect.size.y), offset)

func paint_bridge(canvas: Node2D, rect: Rect2, offset: float) -> void:
	var floor_y := rect.position.y
	if rect.size.y > 32.0:
		for i in range(floori((rect.position.x + offset) / 260.0) - 1, ceili((rect.end.x + offset) / 260.0)):
			var x := i * 260.0 - offset
			var start := maxf(rect.position.x, x)
			var end := minf(rect.end.x - 4.0, x + 255.0)
			if end <= start: continue
			var dy := minf(rect.size.y - 22.0, 142.0)
			var cross := Vector2(start, floor_y + (start - x) * dy / 260.0 + 18.0)
			var join := Vector2(end, floor_y + (end - x) * dy / 260.0 + 18.0)
			canvas.draw_line(cross, join, Color("433143"), 13.0, true)
			canvas.draw_line(cross + Vector2(0, 3), join + Vector2(0, 3), Color("816052"), 2.3, true)
			var post := Rect2(x, floor_y + 12.0, 22.0, rect.size.y - 12.0).intersection(rect)
			if post.has_area():
				canvas.draw_rect(post, Color("543e4a"))
				canvas.draw_rect(Rect2(post.position, Vector2(minf(5.0, post.size.x), post.size.y)), Color("92684f"))
	var deck := rect.intersection(Rect2(rect.position, Vector2(rect.size.x, 31.0)))
	var panel := terrain_tile(1)
	panel.size.y *= 0.235
	paint_tiles(canvas, panel, deck, offset, 31.0, 290.0)

func paint_bridge_gap(canvas: Node2D, run: HordeRun, rect: Rect2, right: float) -> bool:
	if not rect.has_area() or run.area() != MonsterCatalog.VALE_ANOMALIAS or run.inside_tunnel(): return false
	var bounds := journey_bounds(run, right)
	var start := float(run.world_px) - HordeRun.ANCHOR - bounds.x
	if section((start + rect.position.x) / bounds.y) != 1 or section((start + rect.end.x) / bounds.y) != 1:
		return false
	# The deck is split by the opening so the lake remains visible through it.
	var thickness := minf(5.0, rect.size.x * 0.5)
	for x in [rect.position.x, rect.end.x - thickness]:
		canvas.draw_rect(Rect2(x, rect.position.y, thickness, minf(rect.size.y, 31.0)), Color("b17a59"))
	return true

func terrain_tile(chapter: int) -> Rect2:
	var index: int = TILE_INDICES[chapter]
	var size := TERRAIN.get_size() * 0.5
	var start := size * Vector2(index % 2, floori(float(index) * 0.5))
	return Rect2(start + Vector2.ONE, size - Vector2.ONE * 2.0)

func paint_tiles(canvas: Node2D, source: Rect2, clip: Rect2, offset: float, height: float, width: float, fade_in := Vector2.ZERO, fade_out := Vector2.ZERO) -> void:
	for i in range(floori((clip.position.x + offset) / width), ceili((clip.end.x + offset) / width)):
		var rect := Rect2(i * width - offset, clip.position.y, width, height)
		if fade_in == Vector2.ZERO and fade_out == Vector2.ZERO:
			draw_clipped(canvas, TERRAIN, rect, clip, Color.WHITE, source)
		else:
			feather_tile(canvas, rect, clip, source, fade_in, fade_out)

func feather_tile(canvas: Node2D, tile: Rect2, clip: Rect2, source: Rect2, fade_in: Vector2, fade_out: Vector2) -> void:
	var visible := tile.intersection(clip)
	if not visible.has_area(): return
	var xs: Array[float] = [visible.position.x, visible.end.x]
	for ramp in [fade_in, fade_out]:
		if ramp == Vector2.ZERO: continue
		for step in range(5):
			var x := lerpf(ramp.x, ramp.y, float(step) * 0.25)
			if x > visible.position.x and x < visible.end.x:
				xs.append(x)
	xs.sort()
	for i in range(xs.size() - 1):
		var l := xs[i]
		var r := xs[i + 1]
		if r <= l: continue
		var tl := terrain_opacity(l, fade_in, fade_out)
		var tr := terrain_opacity(r, fade_in, fade_out)
		var points := PackedVector2Array([Vector2(l, visible.position.y), Vector2(r, visible.position.y), Vector2(r, visible.end.y), Vector2(l, visible.end.y)])
		var colors := PackedColorArray([Color(1, 1, 1, tl), Color(1, 1, 1, tr), Color(1, 1, 1, tr), Color(1, 1, 1, tl)])
		var uvs := PackedVector2Array()
		for at in points:
			uvs.append((source.position + (at - tile.position) * source.size / tile.size) / TERRAIN.get_size())
		canvas.draw_polygon(points, colors, uvs, TERRAIN)

func terrain_opacity(x: float, fade_in: Vector2, fade_out: Vector2) -> float:
	var alpha := 1.0 if fade_in == Vector2.ZERO else smoothstep(fade_in.x, fade_in.y, x)
	return alpha if fade_out == Vector2.ZERO else alpha * (1.0 - smoothstep(fade_out.x, fade_out.y, x))

func prop(canvas: Node2D, name: String, foot: Vector2, height: float, clip: Rect2, tint := Color.WHITE) -> Rect2:
	var dest := prop_rect(foot, name, height)
	draw_clipped(canvas, PROPS, dest, clip, tint, prop_regions[name])
	return dest

func prop_rect(foot: Vector2, name: String, height: float) -> Rect2:
	var region: Rect2 = prop_regions[name]
	var size := region.size * (height / region.size.y)
	return Rect2(foot - Vector2(size.x * 0.5, size.y), size)

func shadow(canvas: Node2D, foot: Vector2, radius: float, clip: Rect2) -> void:
	draw_clipped(canvas, haze, Rect2(foot - Vector2(radius, 7), Vector2(radius * 2.0, 20.0)), clip, Color(0.20, 0.12, 0.17, 0.46))

func paint_thumbnail(canvas: Node2D, rect: Rect2) -> void:
	draw_clipped(canvas, VALLEY, cover(VALLEY, rect), rect)
	var size := MUSEUM.get_size() * (rect.size.y * 0.90 / MUSEUM.get_height())
	size *= minf(1.0, rect.size.x * 0.9 / size.x)
	var at := Vector2(rect.get_center().x - size.x * 0.5, rect.end.y - rect.size.y * 0.04 - size.y)
	draw_clipped(canvas, MUSEUM, Rect2(at, size), rect)

func cover(texture: Texture2D, rect: Rect2) -> Rect2:
	var fit := maxf(rect.size.x / texture.get_width(), rect.size.y / texture.get_height())
	var size := texture.get_size() * fit
	return Rect2(rect.get_center() - size * 0.5, size)

func draw_clipped(canvas: Node2D, texture: Texture2D, dest: Rect2, clip: Rect2, tint := Color.WHITE, region := Rect2()) -> void:
	var visible := dest.intersection(clip)
	if not visible.has_area(): return
	var source := region if region.has_area() else Rect2(Vector2.ZERO, texture.get_size())
	var scale := source.size / dest.size
	var sample := Rect2(source.position + (visible.position - dest.position) * scale, visible.size * scale)
	canvas.draw_texture_rect_region(texture, visible, sample, tint, false, true)

func fits_point(clip: Rect2, at: Vector2, padding: float) -> bool:
	var margin := Vector2.ONE * padding
	return clip.encloses(Rect2(at - margin, margin * 2.0))
