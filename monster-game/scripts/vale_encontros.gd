extends "res://scripts/vale_floresta.gd"
## Story-only encounters registered to the painted storefronts and clearing.

const PACIFICA_POSES := [&"pacifica_0", &"pacifica_1", &"pacifica_2"]
const GIDEON_POSES := [&"gideon_0", &"gideon_1", &"gideon_2"]
const FRIENDS_POSES := [&"amigas_0", &"amigas_1", &"amigas_2"]
const CAFE_GLASS := Rect2(0.260, 0.661, 0.136, 0.120)
const MARKET_ALLEY := Rect2(0.662, 0.589, 0.042, 0.292)
const STREET_SOLES := [Vector2(0.35, 0.974), Vector2(0.65, 0.974)]
const AMULET: Array[Vector2] = [Vector2(0.84, 0.57), Vector2(0.86, 0.30), Vector2(0.73, 0.50)]
const PIG_MESH_COLUMNS := 17
const PIG_MESH_ROWS := [0.0, 0.32, 0.64, 0.76, 0.83, 0.90, 0.96, 1.0]

func paint_workshop_surprise(canvas: Node2D, clip: Rect2, workbench: Vector2, pig_foot: Vector2,
		meters: float, time: float, cast: Dictionary, mist: Texture2D) -> void:
	var vat := workbench + Vector2(10.0, -53.0)
	var burst := (meters - 33.0) / 9.5
	paint_vale_burst(canvas, clip, vat, burst, 75.0, Color("adf565"))
	if burst > 0.14 and burst < 1.52:
		var age := burst / 1.52
		var smoke_size := Vector2(89.0, 64.0) * lerpf(0.41, 1.45, age)
		var smoke := Rect2(vat + Vector2(age * 45.0, -age * 56.0) - smoke_size * 0.5, smoke_size)
		draw_clipped(canvas, mist, smoke, clip, Rect2(Vector2.ZERO, mist.get_size()), Color(0.48, 0.75, 0.36, sin(age * PI) * 0.72))
	paint_ginga_walk(canvas, clip, pig_foot, meters, time, cast[&"ginga"])

func paint_ginga_walk(canvas: Node2D, clip: Rect2, home: Vector2, meters: float, time: float, pig: Dictionary) -> void:
	const OUTING := 155.0
	var out := smoothstep(33.0, 48.0, meters)
	var back := smoothstep(52.0, 68.0, meters)
	var foot := home + Vector2(OUTING * (out - back), 0.0)
	var body := lake_actor_box(pig, foot, 46.0)
	if not body.grow(14.0).intersects(clip):
		return
	var turn := cos(smoothstep(48.3, 51.3, meters) * PI)
	var facing := -1.0 if turn < 0.0 else 1.0
	var profile := lerpf(0.48, 1.0, absf(turn)) * facing
	var pace := sin(out * PI) + sin(back * PI)
	var stride := (out + back) * OUTING / 27.0 * TAU
	light(canvas, foot + Vector2(0.0, 1.0), Vector2(61.0, 9.0), Color(0.19, 0.10, 0.08, 0.75), clip)
	paint_ginga_stride(canvas, pig, body, foot, profile, stride, pace)
	for i in range(3):
		var dust := fposmod(time * 2.0 + float(i) / 3.0, 1.0)
		light(canvas, foot + Vector2(-facing * (16.0 + dust * 29.0), -dust * 8.0),
			Vector2(21.0, 11.0) * (0.6 + dust), Color(0.78, 0.61, 0.43, (1.0 - dust) * pace * 0.29), clip)

func paint_ginga_stride(canvas: Node2D, pig: Dictionary, body: Rect2, foot: Vector2,
		profile: float, stride: float, pace: float) -> void:
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var texture: Texture2D = pig.texture
	var source: Rect2 = pig.region
	for row: float in PIG_MESH_ROWS:
		var hoof_weight := smoothstep(0.75, 0.97, row) * pace
		var sway := sin(stride * 2.0) * 0.9 * pace * (1.0 - hoof_weight)
		for column in range(PIG_MESH_COLUMNS):
			var u := float(column) / (PIG_MESH_COLUMNS - 1)
			var near_leg := (u < 0.233 or (u > 0.409 and u < 0.617))
			var phase := stride + (PI if near_leg else 0.0) + (0.62 if u > 0.409 else 0.0)
			var step_x := cos(phase) * 3.3 * hoof_weight
			var step_y := maxf(0.0, sin(phase)) * 4.5 * hoof_weight
			var at := body.position + body.size * Vector2(u, row)
			vertices.append(Vector2(foot.x + (at.x - foot.x + step_x) * profile, at.y - step_y + sway))
			colors.append(Color("ebc8b0"))
			uv.append((source.position + source.size * Vector2(u, row)) / texture.get_size())
	draw_surface(canvas, PIG_MESH_COLUMNS, vertices, colors, uv, texture)

func paint_town_hauntings(canvas: Node2D, clip: Rect2, town: Rect2, meters: float, time: float, cast: Dictionary) -> void:
	var arrival := smoothstep(97.0, 105.0, meters)
	var spirit := arrival * (1.0 - smoothstep(114.0, 124.0, meters))
	if spirit > 0.01:
		var window := Rect2(town.position + town.size * CAFE_GLASS.position, town.size * CAFE_GLASS.size)
		var figure: Dictionary = cast[&"fantasma_lenhador"]
		var crossing := smoothstep(99.0, 123.0, meters)
		var foot := window.position + window.size * Vector2(lerpf(0.15, 0.77, crossing), 1.09) + Vector2(0.0, 3.0 * sin(time * 5.9))
		var ghost := lake_actor_box(figure, foot, 71.0)
		var bounds := [0.0, 0.289, 0.655, 1.0]
		for i in range(bounds.size() - 1):
			var pane := band(clip.intersection(window), window.position.x + window.size.x * bounds[i] + 2.0,
				window.position.x + window.size.x * bounds[i + 1] - 2.0)
			if not pane.has_area():
				continue
			light(canvas, foot - Vector2(0.0, 28.0), Vector2(110.0, 71.0), Color(0.34, 0.82, 0.94, spirit * 0.62), pane)
			draw_clipped(canvas, figure.texture, ghost, pane, figure.region, Color(0.65, 0.94, 1.0, spirit * 0.87))
		paint_vale_burst(canvas, clip.intersection(window), foot - Vector2(11.0, 28.0), (meters - 108.0) / 6.2,
			42.0, Color("80deee"))

	var peek := smoothstep(135.0, 146.0, meters) * (1.0 - smoothstep(154.0, 164.0, meters))
	if peek > 0.01:
		var alley := Rect2(town.position + town.size * MARKET_ALLEY.position, town.size * MARKET_ALLEY.size)
		var shadow: Dictionary = cast[&"esconde_atras"]
		var foot := alley.position + Vector2(76.0 - 36.0 * peek, alley.size.y + 11.0)
		var body := lake_actor_box(shadow, foot, 131.0)
		var inside := alley.intersection(clip)
		light(canvas, foot - Vector2(8.0, 55.0), Vector2(73.0, 124.0), Color(0.03, 0.025, 0.060, 0.61 * peek), inside)
		draw_clipped(canvas, shadow.texture, body, inside, shadow.region, Color(0.58, 0.63, 0.65, 0.87 * peek))
		var eyes := body.position + body.size * Vector2(0.145, 0.181)
		light(canvas, eyes, Vector2(31.0, 14.0), Color(0.98, 0.73, 0.33, peek * 0.62), inside)

func paint_town_guests(canvas: Node2D, clip: Rect2, town: Rect2, meters: float, time: float, cast: Dictionary) -> void:
	var pacifica := 0 if meters < 96.0 else (1 if meters < 113.0 else 2)
	var flinch := smoothstep(110.0, 121.0, meters)
	var foot := town.position + town.size * Vector2(0.351, 0.936) + Vector2(flinch * 13.0, 0.0)
	var scout := paint_bank_creature(canvas, clip, cast[PACIFICA_POSES[pacifica]], foot, 104.0, Color("e5c9b7"), STREET_SOLES)
	if pacifica == 1 and scout.intersects(clip):
		var torch := scout.position + scout.size * Vector2(0.089, 0.196)
		var tip := town.position + town.size * Vector2(0.300, 0.713) + Vector2(0.0, 5.0 * sin(time * 5.2))
		var beam := PackedVector2Array([torch, tip - Vector2(11.0, 20.0), tip, tip + Vector2(-11.0, 19.0)])
		canvas.draw_polygon(beam, PackedColorArray([Color(0.96, 0.83, 0.55, 0.30), Color(0.96, 0.83, 0.55, 0.0),
			Color(0.96, 0.83, 0.55, 0.12), Color(0.96, 0.83, 0.55, 0.0)]))
		light(canvas, torch, Vector2(24.0, 21.0), Color(1.0, 0.88, 0.57, 0.63), clip)

	var gideon := 0 if meters < 120.0 else (1 if meters < 132.0 else 2)
	var psychic_foot := town.position + town.size * Vector2(0.549, 0.924)
	var psychic := paint_bank_creature(canvas, clip, cast[GIDEON_POSES[gideon]], psychic_foot, 86.0, Color("e3cbbf"), STREET_SOLES)
	var stone := psychic.position + psychic.size * AMULET[gideon]
	var charge := smoothstep(115.0, 125.0, meters) * (1.0 - smoothstep(130.0, 138.0, meters))
	light(canvas, stone, Vector2(40.0, 37.0), Color(0.84, 0.50, 1.0, charge * (0.71 + 0.23 * sin(time * 8.3))), clip)
	light(canvas, psychic_foot, Vector2(116.0, 22.0), Color(0.71, 0.41, 0.86, charge * 0.40), clip)
	paint_vale_burst(canvas, clip, stone, (meters - 126.0) / 8.9, 88.0, Color("e29cff"))

	var friends := 0 if meters < 140.0 else (1 if meters < 152.0 else 2)
	var duck := smoothstep(148.0, 163.0, meters)
	var duo := town.position + town.size * Vector2(0.765, 0.938) + Vector2(duck * 25.0, 0.0)
	paint_bank_creature(canvas, clip, cast[FRIENDS_POSES[friends]], duo, 109.0, Color("dcd1bd"),
		[Vector2(0.18, 0.977), Vector2(0.37, 0.977), Vector2(0.62, 0.977), Vector2(0.83, 0.977)])
