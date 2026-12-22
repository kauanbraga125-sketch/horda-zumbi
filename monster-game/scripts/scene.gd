class_name HordeScene
extends RefCounted

const ForegroundOutline = preload("res://scripts/foreground_outline.gd")
const CityAlley = preload("res://scripts/city_alley.gd")
const CityAvenue = preload("res://scripts/city_avenue.gd")
const CityStreets = preload("res://scripts/city_streets.gd")

const LAYER_HEIGHTS := [224.0, 274.0, 254.0]
const LAYER_DEPTHS := [80.0, 5.0, -5.0]
const LAYER_SCROLL := [0.055, 0.19, 0.48]
const CITY_ARRIVAL_ART := "historia/chegada-cidade/rua"
const CITY_ARRIVAL_SIZE := Vector2(2172, 724)
const CITY_ARRIVAL_PAVEMENT := Vector2(310, 612)
const CITY_ARRIVAL_SCALE := 0.98
const CivilianArt = preload("res://scripts/sewer_art.gd")
# The entrance travels with its own tile, even when the tile index wraps.
const BILL_EXITS := {
	0: {"layer": 2, "doors": [Rect2(947, 215, 28, 43), Rect2(297, 207, 26, 44), Rect2(130, 201, 25, 41)], "kind": "stone"},
	1: {"layer": 2, "doors": [Rect2(68, 191, 52, 37), Rect2(1098, 177, 49, 42)], "kind": "hinge"},
	2: {"layer": 2, "doors": [Rect2(379, 174, 47, 49), Rect2(743, 171, 47, 49), Rect2(1119, 172, 47, 50)], "kind": "shutter"},
	3: {"layer": 2, "doors": [Rect2(1195, 165, 67, 50), Rect2(1453, 174, 46, 55), Rect2(37, 176, 61, 51)], "kind": "shutter"},
}
var paint_bill_exit := Callable()

var art: HordeArt
var actor: HordeActor
var civilians: Array[Dictionary] = []
var events: Array[String] = []
var clock = 0.0
var district = -1
var scream_left = 2.8
var comment_left = 3.0
var comment_serial = 0
var comment_rng = RandomNumberGenerator.new()
var crash_left = 5.0
var crash_age = -1.0
var view_left = 0.0
var view_right = 1280.0
var view_top = 0.0
var view_bottom = 720.0
var tunnel_sign_style: StyleBoxFlat = StyleBoxFlat.new()
var cemetery_art := preload("res://scripts/cemetery_scenery.gd").new()
var city_alley := CityAlley.new()
const AvenueArt := preload("res://scripts/avenue_art.gd")
var avenue := AvenueArt.new()
var city_avenue := CityAvenue.new()

func _init(source: HordeArt, rig: HordeActor) -> void :
	art = source;actor = rig
	tunnel_sign_style.bg_color = Color("2a2037")
	tunnel_sign_style.border_color = Color("c9a35c")
	tunnel_sign_style.set_border_width_all(3)
	tunnel_sign_style.set_corner_radius_all(11)
	reset()

func reset() -> void :
	clock = 0;district = -1;scream_left = 2.8;crash_left = 5;crash_age = -1
	cemetery_art.chapel.reset()
	city_alley.reset()
	city_avenue.reset()
	if avenue.mist != null: avenue = AvenueArt.new()
	civilians.clear();events.clear();comment_left = 3;comment_serial = 0;comment_rng.seed = 76542
	for i in range(6):
		civilians.append({"x": 120.0 + i * 235, "y": HordeRun.FLOOR - 16 - float(i % 3) * 14, "speed": 85.0 + i * 9, "reverse": i % 3 != 0, "phase": i * 0.21, "variant": i % 3, "speech_left": 0.0, "speech": ""})

func update(dt: float, run: HordeRun) -> void :
	clock += dt
	if run.pursuit.active: return
	if CityAlley.active(run):
		city_alley.update(self, run)
		city_avenue.update(self, run)
		if run.world_px >= CityAlley.segment(run).x:
			return
	if run.cemetery.active and run.cemetery.sector == run.cemetery.CHAPEL and not run.inside_tunnel():
		var ahead := run.current_tunnel()
		if not ahead.is_empty():
			var start: float = run.cemetery.sector_start
			var progress := (float(run.world_px) - start) / (float(ahead.entry) - start)
			for chime in range(cemetery_art.chapel.advance(start, progress, dt)):
				events.append("chapel_bell")
	elif run.cemetery.active and cemetery_art.chapel.age >= 0.0:
		# The previous section is still visible at the tunnel edge.
		cemetery_art.chapel.age += dt
	if district != run.area():
		district = run.area();scream_left = 2.8;crash_left = 4.0;crash_age = -1
	if district != 1 or run.inside_tunnel(): return
	for p in civilians:
		p.x += ( - p.speed if p.reverse else p.speed) * dt - run.speed * dt * 0.38
		p.phase += dt * 1.4;p.speech_left = maxf(0, float(p.speech_left) - dt)
		if p.x < -90: p.x = 1400
		if p.x > 1450: p.x = -70
	comment_left -= dt
	if comment_left <= 0 and run.speech_left <= 0 and run.voice_cooldown <= 0:
		for p in civilians:
			if p.x > view_left + 120 and p.x < view_right - 120:
				p.speech = ["A HORDA CHEGOU!", "CORRE! CORRE!", "SOCORRO!", "OLHA O CARRO!"][comment_serial % 4]
				p.speech_left = 2.0;comment_serial += 1
				run.speech_text = p.speech;run.speech_left = 2.0;run.speech_npc = int(MonsterCatalog.CIVILIANS[int(p.variant)].rig)
				comment_left = comment_rng.randf_range(6.5, 9.5)
				run.speech_cooldown = maxf(run.speech_cooldown, 2.7)
				break
	scream_left -= dt;crash_left -= dt
	if scream_left <= 0:
		events.append("background_scream");scream_left = comment_rng.randf_range(5.5, 7.5)
	if crash_left <= 0:
		crash_age = 0;crash_left = 11.0
	if crash_age >= 0:
		var before = crash_age
		crash_age += dt
		if before < 2.55 and crash_age >= 2.55: events.append("background_crash")
		if crash_age > 3.6: crash_age = -1

func sprite(canvas: Node2D, texture: Texture2D, centre: Vector2, height: float, tint: Color = Color.WHITE, angle: float = 0, reverse: bool = false, outline: bool = false) -> void:
	var size := texture.get_size() * (height / texture.get_height())
	var rect := Rect2(-size * 0.5, size)
	canvas.draw_set_transform(centre, angle, Vector2(-1 if reverse else 1, 1))
	if outline:
		ForegroundOutline.sprite(canvas, texture, rect, tint)
	else:
		canvas.draw_texture_rect(texture, rect, false, tint)
	canvas.draw_set_transform(Vector2.ZERO)

func helicopter(canvas: Node2D, centre: Vector2, height: float, time: float, angle: float = 0,
		tint: Color = Color.WHITE, reverse: bool = true) -> void :
	var texture = art.helicopter
	var size = texture.get_size() * (height / texture.get_height())
	canvas.draw_set_transform(centre, angle, Vector2(-1.0 if reverse else 1.0, 1.0))
	ForegroundOutline.sprite(canvas, texture, Rect2(-size * 0.5, size), tint)
	var hub = Vector2(4, - height * 0.42)
	var rotor = size.x * 0.43
	canvas.draw_line(hub - Vector2(rotor, 0), hub + Vector2(rotor, 0), Color(0.12, 0.09, 0.18, tint.a * 0.28), 7, true)
	canvas.draw_line(hub - Vector2(rotor * cos(time * 65), 2 * sin(time * 65)), hub + Vector2(rotor * cos(time * 65), 2 * sin(time * 65)), Color(0.85, 0.8, 0.9, tint.a), 3, true)
	canvas.draw_set_transform(Vector2.ZERO)

func road_end(run: HordeRun) -> float:
	if run.sewer.encounter.cutout_pending(): return run.sewer.encounter.dock_world-run.world_px-run.sewer.DOCK_TO_EDGE
	if run.sewer.active and run.sewer.phase=="entry": return run.sewer.shore_edge()
	return INF

func road_resume(run: HordeRun) -> float:
	if run.sewer.encounter.cutout_pending(): return run.sewer.encounter.right(run)
	if run.sewer.active and run.sewer.phase=="entry": return run.sewer.far_edge(run)
	return INF

func street_rect(canvas: Node2D,rect: Rect2,color: Color,_edge: float) -> void:
	# This is distant atmosphere, not the physical walkable road.
	canvas.draw_rect(rect,color)

func layer_width(texture: Texture2D, layer: int) -> float:
	return texture.get_width() * layer_scale(texture, layer)

func layer_scale(texture: Texture2D, layer: int) -> float:
	return float(LAYER_HEIGHTS[layer]) / texture.get_height()

func layer_tile(width: float, layer: int, tile: int, distance: float) -> Rect2:
	var height := float(LAYER_HEIGHTS[layer])
	return Rect2(tile * width - distance * float(LAYER_SCROLL[layer]),
		HordeRun.FLOOR - float(LAYER_DEPTHS[layer]) - height, width + 1.0, height)

func view_rect() -> Rect2:
	return Rect2(view_left, view_top, view_right - view_left, view_bottom - view_top)

static func cemetery_lantern(distance: float, index: int) -> Vector2:
	return Vector2(fposmod(index * 770.0 - distance, 2310.0) - 360.0, HordeRun.FLOOR - 100.5)

static func lampiao_apoiado(run:HordeRun,x:float)->bool:
	if run.terrain.near_edge(run.world_px+x-22.,35.):return false
	for obj in run.entities:
		if obj.kind=="gap" and x-22.>obj.x-36. and x-22.<obj.x+obj.width+36.:return false
	return true

func bill_exits(run: HordeRun) -> Array[Dictionary]:
	if run.area() == MonsterCatalog.VALE_ANOMALIAS:
		return art.vale.bill_exits(run, view_rect())
	var exits: Array[Dictionary] = []
	if run.cemetery.active and run.cemetery.sector > 0:
		return exits
	var spec: Dictionary = BILL_EXITS.get(run.area(), {})
	if spec.is_empty(): return exits
	var layer := int(spec.layer)
	var texture: AtlasTexture = art.world_layers[run.area()][layer]
	var width := layer_width(texture, layer)
	var drift := float(run.world_px) * float(LAYER_SCROLL[layer])
	for tile in range(floori((view_left + drift) / width), ceili((view_right + drift) / width) + 1):
		for door: Rect2 in spec.doors:
			exits.append({"area": run.area(), "layer": layer, "tile": tile, "door": door, "kind": spec.kind})
	return exits

func bill_exit_geometry(run: HordeRun, exit: Dictionary) -> Dictionary:
	if int(exit.area) == MonsterCatalog.VALE_ANOMALIAS:
		return art.vale.bill_exit_geometry(run, view_rect(), exit)
	var layer := int(exit.layer)
	var texture: AtlasTexture = art.world_layers[int(exit.area)][layer]
	var scale := layer_scale(texture, layer)
	var tile := layer_tile(layer_width(texture, layer), layer, int(exit.tile), run.world_px)
	var door: Rect2 = exit.door
	return {"box": Rect2(tile.position + door.position * scale, door.size * scale),
		"source": Rect2(texture.region.position + door.position, door.size),
		"texture": texture.atlas, "rate": float(LAYER_SCROLL[layer])}

func paint_outside(canvas: Node2D, run: HordeRun, time: float, area: int, left: float = 0, right: float = 1280) -> void :
	if area == MonsterCatalog.VALE_ANOMALIAS:
		art.vale.paint(canvas, run, time, view_rect(), left, right, paint_bill_exit)
		return
	var edge = road_end(run)
	street_rect(canvas,Rect2(left,view_top,right-left,view_bottom-view_top),Color("342049"),edge)
	clip_texture(canvas, art.sky, Rect2(view_left, view_top, view_right - view_left, 448 - view_top), left, right)
	for i in range(20):
		street_rect(canvas,Rect2(left,380+i*10,right-left,11),Color(.24,.14,.31,float(i)/20*.26),edge)
	for layer in range(3):
		var texture: Texture2D = art.world_layers[area][layer]
		var width := layer_width(texture, layer)
		var drift := float(run.world_px) * float(LAYER_SCROLL[layer])
		for tile in range(floori((left + drift) / width), ceili((right + drift) / width) + 1):
			clip_texture(canvas, texture, layer_tile(width, layer, tile, run.world_px), left, right)
		if paint_bill_exit.is_valid():
			paint_bill_exit.call(canvas, area, layer, Rect2(left, view_top, right - left, view_bottom - view_top))
	if area == 0:
		for i in range(3):
			var point := cemetery_lantern(float(run.world_px), i)
			if point.x+53>minf(right,edge) or point.x-53<left:continue
			if not lampiao_apoiado(run,point.x):continue
			point.y+=run.ground_y(point.x)-HordeRun.FLOOR
			var base:=point+Vector2(-22,100.5)
			canvas.draw_set_transform(base,0.,Vector2(1.,.14))
			canvas.draw_circle(Vector2.ZERO,35.,Color("090825",.55))
			canvas.draw_set_transform(Vector2.ZERO)
			sprite(canvas,art.items[10],point+Vector2(0,35),135,Color(.9,.92,1,1))
			canvas.draw_circle(point+Vector2(23,27),28.+1.7*sin(time*4+i),Color(1,.65,.23,.11+.035*sin(time*7+i)))
	elif area == 1:
		for i in range(5):
			var x = fposmod(i * 313 - run.world_px * 0.48, 1565) - 90
			if x > left and x < minf(right,edge-26): flame(canvas, Vector2(x, HordeRun.FLOOR - 26), time + i, 26)
		for p in ([] if run.sewer.active and run.sewer.phase=="entry" or run.sewer.encounter.cutout_pending() else civilians):
			if p.x > left and p.x < right:
				if int(p.variant) == 0:
					art.civil.paint(canvas, {"state": "normal", "civil_clip": "corrida", "civil_time": time + p.phase, "civil_flip": p.reverse}, Vector2(p.x, p.y), 66, Color(0.78, 0.76, 0.85, 0.86))
				elif int(p.variant) == 1 and art.woman.has_assets():
					art.woman.paint(canvas, {"woman_clip": "run", "woman_time": time + p.phase, "woman_reverse": p.reverse}, Vector2(p.x, p.y), 66, Color(0.78, 0.76, 0.85, 0.86))
				elif int(p.variant) == 2:
					CivilianArt.runner_new(canvas, 1, Vector2(p.x, p.y), 66, time + p.phase,
						Color(0.78, 0.76, 0.85, 0.86), 0.0, p.reverse)
				else: actor.paint(canvas, int(MonsterCatalog.CIVILIANS[int(p.variant)].rig), Vector2(p.x, p.y - absf(sin(time * 3 + p.variant)) * 6), 66, p.phase, "panic_run", time, 0, Color(0.78, 0.76, 0.85, 0.86), p.reverse)

		if crash_age >= 0 and is_inf(edge):
			var t = crash_age
			var point = Vector2(1040 - t * 135, 210 + minf(t, 2.55) * minf(t, 2.55) * 43)
			for i in range(9):
				var smoke = point + Vector2(17 + i * 17, -12 - i * 13)
				canvas.draw_circle(smoke, 7 + i * 1.6, Color(0.22, 0.13, 0.26, 0.3 - float(i) * 0.024))
			if t < 2.55:
				helicopter(canvas, point, 66, time, 0.12 + t * 0.25, Color(0.7, 0.69, 0.78, 0.88))
				flame(canvas, point + Vector2(30, 7), time, 12)
			else:
				sprite(canvas, art.props[5], Vector2(point.x, HordeRun.FLOOR - 53), 105 * (1 + (t - 2.55) * 0.2), Color(1, 1, 1, 1 - (t - 2.55) / 1.05))
	elif area == 2:
		for i in range(6):
			var x = fposmod(i * 280 - run.world_px * 0.19, 1680) - 80
			for puff in range(4):
				var age = fposmod(time * 0.35 + puff * 0.25 + i * 0.12, 1)
				canvas.draw_circle(Vector2(x + age * 26, 265 - age * 100), 12 + age * 24, Color(0.35, 0.28, 0.44, 0.16 * (1 - age)))
	elif area == 3:
		for i in range(12):
			var point = Vector2(fposmod(i * 142 - run.world_px * 0.48, 1704) - 60, HordeRun.FLOOR - 25)
			if point.x+14>edge: continue
			var glow = 0.16 + 0.1 * sin(time * 5 - i * 0.55)
			canvas.draw_circle(point, 14, Color(0.54, 0.9, 1, glow));canvas.draw_circle(point, 3, Color(0.7, 0.94, 1, 0.9))
		var beacon = Vector2(fposmod(1020 - run.world_px * 0.19, 1530), 244)
		canvas.draw_colored_polygon(PackedVector2Array([beacon, beacon + Vector2(220 * cos(time * 0.75), -75), beacon + Vector2(240 * cos(time * 0.75), 55)]), Color(1, 0.9, 0.65, 0.035))


func feather_bank(canvas: Node2D,texture: Texture2D,dest: Rect2,left: float,right: float,edge: float,near: bool) -> void:
	# Fade the lower scenery into the throat's atmosphere. Only actual road
	# tiles stop at the edge; no visible rectangle cuts the distant artwork.
	var x0 = maxf(left,dest.position.x);var x1 = minf(right,dest.end.x)
	if x1<=x0: return
	var start = edge-48.0;var end = edge+180.0
	var xs: Array[float] = [x0]
	for at in [start,end]:
		if at>x0 and at<x1: xs.append(at)
	xs.append(x1)
	var ys: Array[float] = [dest.position.y,dest.end.y-96.0,dest.end.y]
	var image = texture;var source = Rect2(Vector2.ZERO,texture.get_size())
	if texture is AtlasTexture: image = texture.atlas;source = texture.region
	for column in range(xs.size()-1):
		for row in range(2):
			var points = PackedVector2Array([Vector2(xs[column],ys[row]),Vector2(xs[column+1],ys[row]),Vector2(xs[column+1],ys[row+1]),Vector2(xs[column],ys[row+1])])
			var colors = PackedColorArray();var uvs = PackedVector2Array()
			for point in points:
				var h = clampf((point.x-start)/(end-start),0,1)
				var v = clampf((point.y-(dest.end.y-96.0))/96.0,0,1)
				var alpha = (1.0-h)*(1.0-h*v) if near else 1.0-h*v
				colors.append(Color(1,1,1,alpha))
				uvs.append((source.position+(point-dest.position)/dest.size*source.size)/image.get_size())
			canvas.draw_polygon(points,colors,uvs,image)

func flame(canvas: Node2D, pos: Vector2, time: float, height: float) -> void :
	canvas.draw_circle(pos - Vector2(0, height * 0.4), height * 1.2, Color(1, 0.48, 0.12, 0.07))
	for i in range(3):
		var sway = sin(time * 12 + i * 2) * height * 0.1
		canvas.draw_set_transform(pos + Vector2((i - 1) * height * 0.22, 0), sway * 0.013, Vector2(0.55, 0.9 + sin(time * 9 + i) * 0.18))
		canvas.draw_circle(Vector2(0, - height * 0.4), height * 0.45, Color("f29148") if i != 1 else Color("ffdc87"))
	canvas.draw_set_transform(Vector2.ZERO)


func clip_texture(canvas: Node2D, texture: Texture2D, dest: Rect2, left: float, right: float, bottom: float = INF) -> void :
	var x0 = maxf(left, dest.position.x); var x1 = minf(right, dest.end.x)
	var y1 = minf(bottom,dest.end.y)
	if x1 <= x0 or y1<=dest.position.y: return
	var width = texture.get_width(); var height = texture.get_height()
	var source = Rect2((x0 - dest.position.x) / dest.size.x * width, 0, (x1 - x0) / dest.size.x * width, (y1-dest.position.y)/dest.size.y*height)
	canvas.draw_texture_rect_region(texture, Rect2(x0, dest.position.y, x1 - x0, y1-dest.position.y), source)

func paint(canvas: Node2D, run: HordeRun, time: float) -> void :
	if run.pursuit.active:
		avenue.paint(self,canvas,run,time)
		return
	if CityAlley.active(run):
		CityStreets.paint(self, canvas, run, time)
		return
	if run.cemetery.active:
		paint_cemetery(canvas, run, time)
		return
	paint_outside(canvas, run, time, run.area(), view_left, view_right)
	for t in run.tunnels:
		var entrance = HordeRun.ANCHOR + float(t.entry) - run.world_px
		var exit = entrance + float(t.length)
		if entrance >= view_right or exit <= view_left: continue
		var left = maxf(view_left, entrance); var right = minf(minf(view_right,exit),road_end(run))
		if right > left:
			paint_tunnel(canvas, run, time, left, right)
		if exit < view_right:
			paint_outside(canvas, run, time, int(t.to), maxf(view_left, exit), view_right)

func paint_tunnel(canvas: Node2D, run: HordeRun, time: float, left: float, right: float) -> void:
	var width := art.tunnel.get_width() * 720.0 / art.tunnel.get_height()
	var offset := fposmod(run.world_px, width)
	for tile in range(floori((left + offset) / width), ceili((right + offset) / width)):
		clip_texture(canvas, art.tunnel, Rect2(tile * width - offset, 0, width + 1, 720), left, right)
	for i in range(8):
		var x := fposmod(i * 197 - run.world_px * 0.7, 1576) - 80
		if x > left + 25 and x < right - 25:
			var drip := fposmod(time * 0.5 + i * 0.17, 1)
			canvas.draw_line(Vector2(x, 255 + drip * 150), Vector2(x, 261 + drip * 150), Color(0.55, 0.9, 1, 0.28 * (1 - drip)), 2, true)
			canvas.draw_circle(Vector2(x, HordeRun.FLOOR - 8), 21, Color(0.3, 0.8, 0.85, 0.04 + 0.015 * sin(time * 4 + i)))
	for i in range(5):
		var x := fposmod(i * 302 - run.world_px, 1510) - 40
		if x > left + 15 and x < right - 15:
			canvas.draw_circle(Vector2(x, 300), 80, Color(1, 0.58, 0.22, 0.025 + 0.015 * sin(time * 9 + i)))
			canvas.draw_circle(Vector2(x + sin(time * 2 + i) * 13, 280 + fposmod(time * 26 + i * 40, 80)), 2, Color(1, 0.76, 0.38, 0.35))
		var lantern_x := fposmod(i * 382 - run.world_px * 0.82, 1910) - 85
		if lantern_x > left + 40 and lantern_x < right - 40:
			var glow_y := 195.0
			canvas.draw_line(Vector2(lantern_x, 50), Vector2(lantern_x, glow_y), Color("605171"), 3, true)
			canvas.draw_circle(Vector2(lantern_x, glow_y), 12, Color("ffb45e"))
			canvas.draw_circle(Vector2(lantern_x, glow_y), 39, Color(1.0, 0.61, 0.24, 0.09 + 0.025 * sin(time * 5.0 + i)))

func city_tunnel_exit(run: HordeRun) -> float:
	if run.cemetery_mission.act != HordeRun.CemeteryMission.Act.TUNNEL or run.tunnels.is_empty():
		return INF
	var tunnel: Dictionary = run.tunnels.back()
	return HordeRun.ANCHOR + float(tunnel.entry) + float(tunnel.length) - run.world_px

func city_arrival_rect(tunnel_exit: float) -> Rect2:
	return Rect2(Vector2(tunnel_exit, HordeRun.FLOOR) - CITY_ARRIVAL_PAVEMENT * CITY_ARRIVAL_SCALE,
		CITY_ARRIVAL_SIZE * CITY_ARRIVAL_SCALE)

func paint_cemetery(canvas: Node2D, run: HordeRun, time: float) -> void:
	var origin: float = HordeRun.ANCHOR - run.world_px
	var spans: Array[Dictionary] = run.cemetery.visible_spans(run.tunnels, origin, view_left, view_right, run.area())
	var city_exit := city_tunnel_exit(run)
	for span in spans:
		if span.tunnel.is_empty() and float(span.left) >= city_exit - 0.1:
			canvas.draw_rect(Rect2(span.left, view_top, span.right - span.left, view_bottom - view_top), Color("171b32"))
			var plate := cemetery_art.landscape(CITY_ARRIVAL_ART)
			if plate != null:
				clip_texture(canvas, plate, city_arrival_rect(city_exit), span.left, span.right)
		elif span.tunnel.is_empty():
			if int(span.sector) < 0:
				paint_outside(canvas, run, time, int(span.area), span.left, span.right)
			else:
				cemetery_art.paint(self, canvas, run, time, span)
		else:
			canvas.draw_rect(Rect2(span.left, view_top, span.right - span.left, view_bottom - view_top), Color("1c1427"))
			paint_tunnel(canvas, run, time, span.left, span.right)
			if int(span.sector) >= 0:
				var fog: Color = run.cemetery.SECTORS[int(span.sector)].fog
				cemetery_art.paint_mist(canvas, run, time, Color(fog, 0.34), HordeRun.FLOOR - 82.0, span.left, span.right)
	var chapel: int = run.cemetery.CHAPEL
	var hue: Color = run.cemetery.SECTORS[chapel].fog
	for passage in run.tunnels:
		var entrance := origin + float(passage.entry)
		if int(passage.cemetery_from) == chapel:
			cemetery_art.paint_threshold(canvas, run, entrance, hue, view_left, view_right)
		if int(passage.cemetery_to) == chapel:
			cemetery_art.paint_threshold(canvas, run, entrance + float(passage.length), hue, view_left, view_right)

func paint_cemetery_foreground(canvas: Node2D, run: HordeRun) -> void:
	if not run.cemetery.active:
		return
	var spans: Array[Dictionary] = run.cemetery.visible_spans(run.tunnels, HordeRun.ANCHOR - run.world_px, view_left, view_right)
	var city_exit := city_tunnel_exit(run)
	for span in spans:
		if not span.tunnel.is_empty() or float(span.left) >= city_exit - 0.1:
			continue
		if int(span.sector) == run.cemetery.CHAPEL:
			cemetery_art.paint_chapel_props(self, canvas, run, span, true)
		elif int(span.sector) == run.cemetery.HILL:
			cemetery_art.hill.paint_front(cemetery_art, canvas, run, span)

func paint_front(canvas: Node2D, run: HordeRun) -> void :
	if run.cemetery.active and cemetery_art.chapel.age >= 0.0:
		var origin: float = HordeRun.ANCHOR - run.world_px
		for span in run.cemetery.visible_spans(run.tunnels, origin, view_left, view_right):
			if span.tunnel.is_empty() and int(span.sector) == run.cemetery.CHAPEL:
				cemetery_art.paint_chapel_glass(self, canvas, run, span)
	for t in run.tunnels:
		for side in range(2):
			var boundary = HordeRun.ANCHOR + float(t.entry) + float(t.length) * side - run.world_px
			if boundary < -680 or boundary > 1960: continue
			var texture = art.tunnel_mouths[side]
			var height = 430.0
			var width = texture.get_width() * height / texture.get_height()

			sprite(canvas, texture, Vector2(boundary - 30, HordeRun.FLOOR - height * 0.5), height)
			if side == 0:
				var box = tunnel_sign_style
				var point = Vector2(boundary - 40, HordeRun.FLOOR - 345)
				canvas.draw_style_box(box, Rect2(point - Vector2(65, 35), Vector2(130, 70)))
				canvas.draw_string(art.title_font, point + Vector2(-45, -8), "TÚNEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("ffe7ba"))
				var value := str(t.number)
				if run.cemetery.active and not run.cemetery.mixed_route and run.cemetery_mission.act != HordeRun.CemeteryMission.Act.TUNNEL:
					value = str(run.cemetery.tunnel_slot(int(t.number)))
				canvas.draw_string(art.title_font, point + Vector2( - art.title_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x * 0.5, 23), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("ffc66a"))
	var clip := Rect2(view_left, view_top, view_right - view_left, view_bottom - view_top)
	art.vale.paint_foreground(canvas, run, clip)
