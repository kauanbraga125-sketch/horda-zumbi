extends "res://scripts/vale_maquina.gd"
## The nocturnal trail beyond the eastern shore, drawn in the route's world space.

const NIGHT_SCROLL := 0.57
const NIGHT_BODY := Vector2(2940.0, 599.0)
const NIGHT_HOLLOW_ROUTE := 0.853
const NIGHT_HOLLOW_DOOR := Rect2(0.419, 0.755, 0.172, 0.177)
const NIGHT_WATCHER := [&"sentinela_0", &"sentinela_1", &"sentinela_2"]
const WATCHER_EYES: Array[Vector2] = [Vector2(0.76, 0.46), Vector2(0.64, 0.33), Vector2(0.80, 0.31)]
const GNOMES := [&"gnomo_0", &"gnomo_1", &"gnomo_2"]
const MULTIBEAR := [&"multiurso_0", &"multiurso_1", &"multiurso_2"]
const MIMIC := [&"metamorfo_0", &"metamorfo_1", &"metamorfo_2"]
const MINOTAUR := [&"minotauro_0", &"minotauro_1", &"minotauro_2"]
const EYE_BAT := [&"olho_alado_0", &"olho_alado_1", &"olho_alado_2"]
const PTERODACTYL := [&"pterodactilo_0", &"pterodactilo_1", &"pterodactilo_2"]
const WING_BEATS := [0, 1, 2, 1]
# Ground contacts are registered in sprite coordinates for every pose.
const BEAR_SOLES := [
	[Vector2(0.17, 0.964), Vector2(0.42, 0.956), Vector2(0.56, 0.975), Vector2(0.88, 0.963)],
	[Vector2(0.14, 0.966), Vector2(0.37, 0.951), Vector2(0.54, 0.975), Vector2(0.88, 0.960)],
	[Vector2(0.15, 0.965), Vector2(0.37, 0.957), Vector2(0.52, 0.977), Vector2(0.90, 0.961)],
]
const MIMIC_SOLES := [
	[Vector2(0.17, 0.967), Vector2(0.47, 0.971), Vector2(0.73, 0.959), Vector2(0.88, 0.954)],
	[Vector2(0.21, 0.967), Vector2(0.47, 0.971), Vector2(0.68, 0.960)],
	[Vector2(0.18, 0.973), Vector2(0.53, 0.972)],
]
const MINOTAUR_SOLES := [
	[Vector2(0.27, 0.977), Vector2(0.69, 0.976)],
	[Vector2(0.16, 0.978), Vector2(0.71, 0.974)],
	[Vector2(0.22, 0.978)],
]

var night_panorama: Texture2D

func night_box(travel: float, length: float) -> Rect2:
	var x := screen_x(travel, length, LAKE_END, NIGHT_SCROLL) - 86.0
	return Rect2(Vector2(x, FLOOR + 13.0 - NIGHT_BODY.y), NIGHT_BODY)

func night_soil(travel: float, length: float) -> Color:
	return Color.WHITE.lerp(Color("9eadbf"), smoothstep(LAKE_END, 0.875, travel / maxf(1.0, length)))

func paint_night_background(canvas: Node2D, clip: Rect2, travel: float, length: float, cast: Dictionary) -> void:
	var woods := night_box(travel, length)
	if not woods.intersects(clip):
		return
	# Keep the dusk sky visible through the cedar boughs at the lakeshore.
	var opening := woods.position.x + 84.0
	var shaded := opening + 602.0
	for section in [band(clip, opening, shaded), band(clip, shaded, woods.end.x)]:
		if not section.has_area():
			continue
		var a := smoothstep(opening, shaded, section.position.x) * 0.61
		var b := smoothstep(opening, shaded, section.end.x) * 0.61
		var edge := Color(0.030, 0.083, 0.155, a)
		var deep := Color(0.030, 0.083, 0.155, b)
		var vertices := PackedVector2Array([section.position, Vector2(section.end.x, section.position.y),
			section.end, Vector2(section.position.x, section.end.y)])
		canvas.draw_polygon(vertices, PackedColorArray([edge, deep, deep, edge]))
	draw_clipped(canvas, night_panorama, woods, clip, Rect2(Vector2.ZERO, night_panorama.get_size()), Color("c9d2de"))
	# The roots sit in the bank and travel with it as the camera moves.
	var cedar: Dictionary = cast[&"cedro_frente"]
	var foot := Vector2(screen_x(travel, length, 0.822, NIGHT_SCROLL), FLOOR - 69.0)
	var box := lake_actor_box(cedar, foot, 533.0)
	var proportions := Vector2(0.58, 1.12)
	box = Rect2(foot + (box.position - foot) * proportions, box.size * proportions)
	light(canvas, foot + Vector2(-10.0, -2.0), Vector2(box.size.x * 1.07, 30.0), Color(0.05, 0.09, 0.11, 0.71), clip)
	draw_clipped(canvas, cedar.texture, box, clip, cedar.region, Color("91a6ba"))

func night_hollow_box(travel: float, length: float, cast: Dictionary) -> Rect2:
	var foot := Vector2(screen_x(travel, length, NIGHT_HOLLOW_ROUTE, NIGHT_SCROLL), FLOOR - 43.0)
	return lake_actor_box(cast[&"oco_noturno"], foot, 204.0)

func paint_night_clearings(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float,
		cast: Dictionary, mist: Texture2D) -> void:
	if not night_box(travel, length).intersects(clip):
		return
	paint_night_fliers(canvas, clip, travel, length, time, cast)
	paint_night_gnomes(canvas, clip, travel, length, time, cast)
	var hollow := night_hollow_box(travel, length, cast)
	var root: Dictionary = cast[&"oco_noturno"]
	var root_foot := Vector2(hollow.get_center().x, hollow.end.y - 2.0)
	light(canvas, root_foot, Vector2(hollow.size.x * 1.15, 19.0), Color(0.095, 0.11, 0.15, 0.72), clip)
	draw_clipped(canvas, root.texture, hollow, clip, root.region, Color("adbbc9"))

	var stone_foot := Vector2(screen_x(travel, length, 0.936, 0.65), FLOOR - 35.0)
	var stone: Dictionary = cast[&"marca_noturna"]
	var stone_box := lake_actor_box(stone, stone_foot, 70.0)
	light(canvas, stone_foot, Vector2(72.0, 11.0), Color(0.08, 0.14, 0.16, 0.67), clip)
	draw_clipped(canvas, stone.texture, stone_box, clip, stone.region, Color("b2cbd3"))
	var rune := stone_box.position + stone_box.size * Vector2(0.51, 0.45)
	var ember := 0.22 + 0.12 * sin(time * 3.9) + 0.03 * sin(time * 11.4)
	light(canvas, rune, Vector2(44.0, 38.0), Color(0.28, 0.93, 0.92, ember), clip)
	light(canvas, stone_foot + Vector2(-5.0, 0.0), Vector2(108.0, 27.0), Color(0.29, 0.85, 0.81, ember * 0.43), clip)

	var progress := travel / length
	var retreat := smoothstep(0.763, 0.789, progress)
	var foot := Vector2(screen_x(travel, length, 0.760, NIGHT_SCROLL) - retreat * 31.0,
		FLOOR - 66.0 - retreat * 8.0)
	var frame := 2 if retreat > 0.03 else (1 if fposmod(time, 1.62) > 0.61 else 0)
	var watcher: Dictionary = cast[NIGHT_WATCHER[frame]]
	var creature := lake_actor_box(watcher, foot, 73.0)
	if retreat < 0.997 and creature.intersects(clip):
		light(canvas, foot, Vector2(creature.size.x * 0.94, 12.0), Color(0.06, 0.10, 0.11, 0.74 * (1.0 - retreat)), clip)
		draw_clipped(canvas, watcher.texture, creature, clip, watcher.region, Color(Color("d2c6a5"), 1.0 - retreat))
		var eyes := creature.position + creature.size * WATCHER_EYES[frame]
		var blink := smoothstep(0.035, 0.097, absf(fposmod(time, 1.9) - 0.73))
		light(canvas, eyes, Vector2(37.0, 20.0), Color(0.97, 0.70, 0.26, blink * (1.0 - retreat) * 0.43), clip)

	for i in range(3):
		var angle := i * 2.18 + time * 0.51
		var x := screen_x(travel, length, 0.787 + i * 0.105, NIGHT_SCROLL) - 309.0
		# Let the mist taper out above the visible lip of the trail.
		var veil := Rect2(x + sin(angle) * 45.0, FLOOR - 151.0 + cos(angle * 0.93) * 10.0,
			837.0 - i * 54.0, 100.0 + i * 9.0)
		draw_clipped(canvas, mist, veil, clip, Rect2(Vector2.ZERO, mist.get_size()), Color(0.49, 0.70, 0.76, 0.48))
	paint_night_beasts(canvas, clip, travel, length, time, cast)
	for i in range(20):
		var phase := float(i) * 2.373 + time * (0.79 + (i % 4) * 0.12)
		var x := screen_x(travel, length, 0.781 + 0.0139 * i, 0.62) + sin(phase) * 28.0
		var point := Vector2(x, FLOOR - 35.0 - (i % 6) * 23.0 + cos(phase * 0.84) * 15.0)
		if clip.has_point(point):
			var shine := 0.18 + 0.38 * smoothstep(-0.28, 0.94, sin(phase * 2.5))
			var color := Color(0.73, 0.98, 0.83) if i % 3 != 0 else Color(1.0, 0.69, 0.31)
			light(canvas, point, Vector2(18.0, 17.0), Color(color, shine * 0.44), clip)
			canvas.draw_circle(point, 1.25, Color(color, shine), true, -1.0, true)

func paint_night_gnomes(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float,
		cast: Dictionary) -> void:
	var progress := travel / length
	var hide := smoothstep(0.817, 0.838, progress)
	if hide < 1.0:
		var stack := 0
		if progress > 0.773 and progress < 0.822:
			stack = 2 if sin(time * 7.3) > 0.56 or hide > 0.1 else 1
		var foot := Vector2(screen_x(travel, length, 0.801, 0.62) + 30.0 + hide * 39.0, FLOOR - 45.0 - hide * 15.0)
		foot.x += sin(time * 5.4) * 3.0
		paint_bank_creature(canvas, clip, cast[GNOMES[stack]], foot, 128.0, Color(Color("e0cdb7"), 1.0 - hide))


func paint_night_beasts(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float,
		cast: Dictionary) -> void:
	var progress := travel / length
	var bear_bank := Vector2(screen_x(travel, length, 0.863, 0.66) + 107.0, FLOOR - 26.0)
	var bear_step := smoothstep(0.881, 0.915, progress)
	var bear_foot := bear_bank - Vector2(bear_step * 52.0, 0.0)
	var bear_pose := 0 if progress < 0.815 else 1
	if progress >= 0.845 and progress < 0.886 and sin(time * 5.0) > -0.52:
		bear_pose = 2
	if bear_step < 1.0:
		var visibility := 1.0 - smoothstep(0.52, 1.0, bear_step)
		paint_bank_creature(canvas, clip, cast[MULTIBEAR[bear_pose]], bear_foot, 149.0,
			Color(Color("c6b9c4"), visibility), BEAR_SOLES[bear_pose])
	paint_bank_cover(canvas, clip, cast[&"samambaias"], bear_bank + Vector2(-83.0, 6.0), 13.0)

	var mimic_bank := Vector2(screen_x(travel, length, 0.900, 0.67), FLOOR - 23.0)
	var opened := smoothstep(0.879, 0.906, progress)
	var mimic_pose := mini(2, floori(opened * 3.0))
	var creep := smoothstep(0.908, 0.944, progress)
	if creep < 1.0:
		var mimic_foot := mimic_bank - Vector2(42.0 * creep, 0.0)
		var visibility := 1.0 - smoothstep(0.52, 1.0, creep)
		var body := paint_bank_creature(canvas, clip, cast[MIMIC[mimic_pose]], mimic_foot,
			lerpf(114.0, 142.0, opened), Color(Color("c6bed1"), visibility), MIMIC_SOLES[mimic_pose])
		var intensity := (sin(opened * PI) * 0.60 + 0.16) * visibility
		light(canvas, body.position + body.size * Vector2(0.59, 0.45), Vector2(61.0, 49.0),
			Color(0.95, 0.81, 0.45, intensity), clip)
	paint_bank_cover(canvas, clip, cast[&"rochas"], mimic_bank + Vector2(49.0, 6.0), 12.0)
	paint_bank_cover(canvas, clip, cast[&"samambaias"], mimic_bank + Vector2(-41.0, 7.0), 11.0)

	var minotaur_bank := Vector2(screen_x(travel, length, 0.951, 0.69), FLOOR - 32.0)
	var minotaur_step := smoothstep(0.947, 0.988, progress)
	var minotaur_pose := 0 if progress < 0.924 else (1 if minotaur_step < 0.04 else 2)
	if minotaur_step < 1.0:
		var foot := minotaur_bank - Vector2(minotaur_step * 62.0, 0.0)
		var visibility := 1.0 - smoothstep(0.52, 1.0, minotaur_step)
		paint_bank_creature(canvas, clip, cast[MINOTAUR[minotaur_pose]], foot, 134.0,
			Color(Color("b2b5c6"), visibility), MINOTAUR_SOLES[minotaur_pose])
	paint_bank_cover(canvas, clip, cast[&"samambaias"], minotaur_bank + Vector2(-53.0, 7.0), 15.0)
	paint_bank_cover(canvas, clip, cast[&"rochas"], minotaur_bank + Vector2(51.0, 4.0), 14.0)

func paint_bank_creature(canvas: Node2D, clip: Rect2, art: Dictionary, foot: Vector2, height: float,
		tint: Color, soles: Array = []) -> Rect2:
	var box := lake_actor_box(art, foot, height)
	if box.intersects(clip):
		light(canvas, foot + Vector2(-4.0, 3.0), Vector2(box.size.x * 1.11, 27.0),
			Color(0.07, 0.05, 0.06, 0.77 * tint.a), clip)
		for sole: Vector2 in soles:
			var contact := box.position + box.size * sole + Vector2(0.0, 1.4)
			light(canvas, contact, Vector2(box.size.x * 0.23, 9.0),
				Color(0.033, 0.024, 0.031, 0.92 * tint.a), clip)
		draw_clipped(canvas, art.texture, box, clip, art.region, tint)
	return box

func paint_bank_cover(canvas: Node2D, clip: Rect2, art: Dictionary, foot: Vector2, height: float) -> void:
	var box := sprite_box(art, foot, height)
	light(canvas, foot, Vector2(box.size.x, 8.0), Color(0.08, 0.055, 0.065, 0.65), clip)
	draw_clipped(canvas, art.texture, box, clip, art.region, Color("929e91"))

func paint_night_fliers(canvas: Node2D, clip: Rect2, travel: float, length: float, time: float,
		cast: Dictionary) -> void:
	var progress := travel / length
	if progress >= 0.782 and progress < 0.912:
		var wing: int = WING_BEATS[floori(time * 8.0) % WING_BEATS.size()]
		var flight := clampf((progress - 0.782) / 0.13, 0.0, 1.0)
		var at := Vector2(screen_x(travel, length, 0.877, 0.48) + lerpf(606.0, -1002.0, flight),
			FLOOR - 273.0 - 62.0 * sin(flight * PI) + sin(time * 4.6) * 11.0)
		var art: Dictionary = cast[PTERODACTYL[wing]]
		var beast := lake_actor_box(art, at, 112.0)
		draw_clipped(canvas, art.texture, beast, clip, art.region, Color("a0bacc"))
	if progress < 0.885:
		return
	for i in range(3):
		var wing: int = WING_BEATS[floori(time * 10.0 + i * 1.5) % WING_BEATS.size()]
		var phase := time * (1.82 - i * 0.15) + i * 3.11
		var at := Vector2(screen_x(travel, length, 0.976 + i * 0.014, 0.71) + 94.0 * cos(phase),
			FLOOR - 187.0 - (i % 2) * 213.0 + 23.0 * sin(phase * 1.34))
		var art: Dictionary = cast[EYE_BAT[wing]]
		var bat := lake_actor_box(art, at, 66.0 - i * 7.0)
		if bat.intersects(clip):
			light(canvas, at, Vector2(41.0, 39.0), Color(1.0, 0.72, 0.33, 0.25), clip)
			draw_clipped(canvas, art.texture, bat, clip, art.region, Color("c8beca"))
