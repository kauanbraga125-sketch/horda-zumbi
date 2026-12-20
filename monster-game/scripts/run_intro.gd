extends RefCounted
## Draws the opening while the runner's simulation stays on its first frame.

const DURATION := 1.5
const DEBRIS_SECONDS := 1.12
const MIST_END := 2.96
const CRACK_TIME := .19
const BURST_TIME := .54
const BURST_SECONDS := .42
const EMERGENCE_STAGGER := .093
const BODY_HEIGHT := 112.0
const CLIP = preload("res://scripts/intro_clip.gdshader")
const MIST = preload("res://scripts/intro_mist.gdshader")
const ZOMBIE_RIG: Texture2D = preload("res://assets/art/rig-zombie-v71.png")
const ZOMBIE_HAND := Rect2(554,533,197,246)

var stage: Node2D
var below: Node2D
var above: Node2D
var back_mist: Node2D
var front_mist: Node2D
var bursts: Node2D
var bodies: Array[Node2D] = []
var flights: Array[Node2D] = []
var holes: Array[Dictionary] = []
var opening_run: HordeRun
var age := 0.0
var start_world := 0.0
var active := false
var mist_span := Vector2.ZERO

func attach(g, canvas: Node2D) -> void:
	stage = canvas
	below = Node2D.new()
	stage.add_child(below)
	below.z_index = -1
	below.draw.connect(paint_ground.bind(g, below))
	above = Node2D.new()
	stage.add_child(above)
	above.z_index = 1
	above.draw.connect(paint_debris.bind(g, above))
	var noise := FastNoiseLite.new()
	noise.seed = 47
	noise.frequency = .035
	noise.fractal_octaves = 3
	var noise_map := NoiseTexture2D.new()
	noise_map.width = 128
	noise_map.height = 128
	noise_map.generate_mipmaps = false
	noise_map.seamless = true
	noise_map.noise = noise
	back_mist = mount_mist(g, noise_map, false)
	front_mist = mount_mist(g, noise_map, true)
	bursts = Node2D.new()
	bursts.z_index = 3
	stage.add_child(bursts)
	bursts.draw.connect(paint_blasts.bind(g))
	for index in range(2):
		var flight := Node2D.new()
		stage.add_child(flight)
		flight.draw.connect(paint_bird.bind(g, flight, index))
		flights.append(flight)
	stage.hide()

func mount_mist(g, noise_map: NoiseTexture2D, front: bool) -> Node2D:
	var canvas := Node2D.new()
	var shader_material := ShaderMaterial.new()
	shader_material.shader = MIST
	shader_material.set_shader_parameter("noise_map", noise_map)
	shader_material.set_shader_parameter("wind", .24 if front else .11)
	canvas.material = shader_material
	canvas.z_index = 2 if front else -1
	stage.add_child(canvas)
	canvas.draw.connect(paint_mist.bind(g, canvas, front))
	return canvas

func begin(g) -> void:
	for body in bodies:
		body.hide()
		body.queue_free()
	bodies.clear()
	holes.clear()
	opening_run = g.runner
	start_world = opening_run.world_px
	age = 0.0
	active = true
	mist_span = Vector2(HordeRun.ANCHOR, HordeRun.ANCHOR)
	for index in range(opening_run.members.size() - 1, -1, -1):
		var x := opening_run.member_x(index)
		var foot := Vector2(x,opening_run.ground_y(x) - opening_run.member_depth(index))
		mist_span.x = minf(mist_span.x, x)
		mist_span.y = maxf(mist_span.y, x)
		var body := Node2D.new()
		var clip := ShaderMaterial.new()
		clip.shader = CLIP
		body.material = clip
		body.draw.connect(paint_body.bind(g, body, index))
		stage.add_child(body)
		bodies.append(body)
		holes.append({"index":index, "foot":foot,"delay":float(mini(index, 3)) * EMERGENCE_STAGGER})
	sync(g)

func advance(g, dt: float) -> void:
	var before := age
	age = minf(DURATION, age + dt)
	if before < CRACK_TIME and age >= CRACK_TIME:
		g.sound.play("smash", -17)
	if before < BURST_TIME and age >= BURST_TIME:
		g.sound.play("explosion", -21)
	if before < .81 and age >= .81:
		g.sound.play("heavy_land", -22)

func sync(g) -> void:
	if opening_run == null:
		return
	if g.runner != opening_run or g.screen not in ["run", "pause", "results", "revive", "settings"]:
		stage.hide()
		opening_run = null
		active = false
		return
	if active and g.intro_left <= 0.0:
		active = false
		# Snap the visual rigs to the same follow points used by the first race tick.
		pose_birds(g, age, false)
	var completed := age >= DURATION - .00001
	var running_time := float(opening_run.elapsed)
	stage.visible = g.screen in ["run","pause"] and (active or (completed and running_time < MIST_END - DURATION))
	if not stage.visible:
		return
	if active:
		age = DURATION - g.intro_left
		pose_birds(g, age, true)
	for i in bodies.size():
		var body := bodies[i]
		var hole := holes[i]
		var t := age - float(hole.delay)
		body.visible = active and t > .17
		if body.visible:
			var foot: Vector2 = hole.foot
			var haul := smoothstep(.21,.50,t)
			var climb := smoothstep(.48,.72,t)
			var hop := sin(PI * smoothstep(.61,.89,t))
			var steps := smoothstep(.66,1.11,t)
			body.position = foot + Vector2(-8.0 * (1.0-steps), 122.0 - 53.0*haul - 69.0*climb - 12.0*hop)
			body.rotation = (.28 * haul - .11 * climb) * (1.0 - steps)
			body.scale = Vector2(1.0 + .075*haul*(1.0-climb), 1.0 - .075*haul*(1.0-climb))
			body.material.set_shader_parameter("floor_line",stage.to_global(foot + Vector2(0,5)).y)
			body.queue_redraw()
	below.visible = active or running_time < DEBRIS_SECONDS
	above.visible = below.visible
	if below.visible:
		below.queue_redraw()
		above.queue_redraw()
	var clock := visual_time()
	bursts.visible = active and clock > BURST_TIME and clock < BURST_TIME + BURST_SECONDS + 3 * EMERGENCE_STAGGER
	if bursts.visible:
		bursts.queue_redraw()
	back_mist.material.set_shader_parameter("age", clock)
	front_mist.material.set_shader_parameter("age", clock)
	back_mist.queue_redraw()
	front_mist.queue_redraw()

func pose_birds(g, seconds: float, incoming: bool) -> void:
	var bird = opening_run.bird
	var slots := [bird,bird.companion]
	for i in flights.size():
		var slot = slots[i]
		var canvas := flights[i]
		canvas.visible = incoming and slot != null and not slot.id.is_empty() and slot.id not in slot.SCENE_BIRDS
		if slot == null or slot.id.is_empty() or slot.id in slot.SCENE_BIRDS:
			continue
		slot.pose_opening(opening_run,seconds)
		var home: Vector2 = slot.point
		canvas.transform = bird_transform(g.scenery.view_left,i,home,seconds,incoming)
		canvas.queue_redraw()
	g.special_birds.pose_opening(self,seconds,incoming)

func paint_bird(g, canvas: Node2D, index: int) -> void:
	var slot = opening_run.bird if index == 0 else opening_run.bird.companion
	if slot == null:
		return
	var previous: Node2D = g.paint_target
	g.paint_target = canvas
	slot.paint_slot(g)
	g.paint_target = previous

static func bird_transform(left: float, slot: int, home: Vector2, seconds: float, incoming: bool) -> Transform2D:
	var pose := flight_pose(left,slot,home,seconds,incoming)
	var angle := pose.get_rotation()
	return Transform2D(angle,pose.origin - home.rotated(angle))

static func flight_pose(left: float, slot: int, home: Vector2, seconds: float, incoming: bool) -> Transform2D:
	if not incoming:
		return Transform2D(0.0,home)
	var p := clampf((seconds - (.045 + .205*slot)) / 1.02,0.0,1.0)
	var takeoff := smoothstep(0.0,.91,p)
	var sweep := sin(p * TAU) * sin(p * PI)
	var entry := Vector2(left - 164.0, home.y - 53.0 - 120.0*slot)
	var target := entry.lerp(home,takeoff)
	target.x += 19.0 * smoothstep(.66,.84,p) * (1.0 - smoothstep(.85,1.0,p))
	target.y += (40.0 if slot == 0 else -22.0)*sweep + sin(p * PI) * sin(p * TAU*3.0)*5.0
	var bank := (.24 if slot == 0 else .32) * (1.0-smoothstep(.28,.86,p))
	bank -= .27*smoothstep(.33,.56,p)*(1.0-smoothstep(.59,.93,p))
	return Transform2D(bank,target)

func paint_body(g, canvas: Node2D, index: int) -> void:
	if index >= opening_run.members.size():
		return
	var member: Dictionary = opening_run.members[index]
	var kind := int(member.kind)
	var t := age - float(mini(index,3)) * EMERGENCE_STAGGER
	var state := "run"
	var land := .135
	var air := -1.0
	var phase := float(member.run_phase)
	var time := float(index)*.071
	if t < .50:
		land += .012*sin(t*12.0)
	elif t < .79:
		state = "rise"
		air = lerpf(.035,.119,smoothstep(.50,.76,t))
		land = 0.0
	elif t < 1.02:
		land = .15*(1.0-smoothstep(.79,1.02,t))
		phase -= .13*(1.0-smoothstep(.79,1.02,t))
	else:
		land = 0.0
	g.actor.paint(canvas,kind,Vector2.ZERO,BODY_HEIGHT,phase,state,time,land,Color.WHITE,
		false,1.0,true,air,-80.0,opening_run.cosmetics_for(member,kind))

func visual_time() -> float:
	return age if active else DURATION + float(opening_run.elapsed)

func ground_time(hole: Dictionary) -> float:
	return visual_time() - float(hole.delay)

func ground_point(hole: Dictionary) -> Vector2:
	return Vector2(hole.foot) - Vector2(opening_run.world_px - start_world, 0.0)

func opacity() -> float:
	return 1.0 if active else 1.0 - smoothstep(.37,DEBRIS_SECONDS,float(opening_run.elapsed))

func paint_mist(g, canvas: Node2D, front: bool) -> void:
	var clock := visual_time()
	var swell := smoothstep(.14, .83, clock)
	var fade := 1.0 - smoothstep(1.24, MIST_END, clock)
	var in_vale := opening_run.area() == MonsterCatalog.VALE_ANOMALIAS
	var floor_y := HordeRun.FLOOR
	if not front:
		var left := float(g.scenery.view_left) - 90.0
		var width := float(g.scenery.view_right) + 110.0 - left
		var band := Rect2(left, floor_y - 204, width, 245)
		if in_vale:
			band = Rect2(left, floor_y - 55.0, width, 73.0)
		var tint := Color("d5ab81") if in_vale else Color("a597bf")
		canvas.draw_rect(band, Color(tint, (.30 + .31 * swell) * fade * (0.38 if in_vale else 1.0)))
		return
	# The foreground gathers at the cracks, then spreads close to the paving.
	var spread := smoothstep(.52, MIST_END, clock)
	var left := mist_span.x - 160.0 - 125.0 * spread
	var width := mist_span.y - left + 242.0 + 145.0 * spread
	var band := Rect2(left, floor_y - 111.0 - 17.0 * swell, width, 145.0 + 6.0 * swell)
	if in_vale:
		band = Rect2(left, floor_y - 37.0, width, 59.0)
	var tint := Color("d8b594") if in_vale else Color("c4b6ce")
	canvas.draw_rect(band, Color(tint, (.16 + .72 * swell) * fade * (0.42 if in_vale else 1.0)))
	for hole in holes:
		var t := ground_time(hole) - BURST_TIME
		if t <= 0.0 or t >= .81:
			continue
		var at := ground_point(hole)
		var p := t / .81
		var size := Vector2(lerpf(44.0, 147.0, p), lerpf(42.0, 102.0, p))
		at += Vector2(-p * 34.0, 12.0 - p * 26.0)
		var plume := Rect2(at - Vector2(size.x * .5, size.y), size)
		var density := smoothstep(0.0, .16, p) * (1.0 - smoothstep(.26, 1.0, p))
		canvas.draw_rect(plume, Color("#b4a4bb", density * .55))

func stone(canvas: Node2D, texture: AtlasTexture, vertices: PackedVector2Array, source: Vector2, tint: Color) -> void:
	var uv := PackedVector2Array()
	var origin: Vector2 = vertices[0]
	var tex_size := texture.atlas.get_size()
	for p in vertices:
		uv.append((source + (p - origin) * 2.875) / tex_size)
	canvas.draw_polygon(vertices,PackedColorArray([tint]),uv,texture.atlas)

func paint_ground(g, canvas: Node2D) -> void:
	var ground: AtlasTexture = g.gameplay_ui.ground_texture
	for hole in holes:
		var point := ground_point(hole)
		var t := ground_time(hole)
		var fade := opacity()
		var crack := smoothstep(.055,.27,t)
		var open := smoothstep(.19,.39,t)
		if crack <= .001 or fade <= .001:
			continue
		var w := (10.0+16.5*open) * crack
		var depth := 2.0+10.0*open
		var rock := ground.region.position + Vector2(370.0 + int(hole.index)*248.0,13.0)
		var dark := Color("#100b1b",fade)
		var fissure := PackedVector2Array([point+Vector2(-w-11,5),point+Vector2(-w*.70,2),point+Vector2(-w*.25,9),
			point+Vector2(w*.10,3),point+Vector2(w*.40,12),point+Vector2(w*.91,9),point+Vector2(w+13,14)])
		canvas.draw_polyline(fissure, Color("#171525",fade*.94), 2.8*crack, true)
		canvas.draw_polyline(PackedVector2Array([fissure[2],point+Vector2(-w*.36,19),point+Vector2(-w*.14,23)]),
			Color("#191626",fade*.75),1.55*crack,true)
		var opening := PackedVector2Array([point+Vector2(-w,1),point+Vector2(-w*.65,-depth*.42),
			point+Vector2(-w*.12,-depth*.64),point+Vector2(w*.43,-depth*.51),point+Vector2(w,2),
			point+Vector2(w*.70,depth*.60),point+Vector2(-w*.11,depth),point+Vector2(-w*.68,depth*.65)])
		canvas.draw_colored_polygon(opening,dark)
		var kick := 10.0 * sin(PI*smoothstep(.18,.62,t))
		var back := PackedVector2Array([point+Vector2(-w*.89,-1),point+Vector2(-w*.83,-5.5-kick),
			point+Vector2(-w*.30,-7.0-kick*.80),point+Vector2(-w*.15,-2.0-kick*.46),point+Vector2(-w*.40,3.0)])
		stone(canvas,ground,back,rock,Color(.87,.90,.81,fade))
		canvas.draw_polyline(PackedVector2Array([back[0],back[1],back[2],back[3]]),Color("#566061",fade),1.4,true)

func paint_debris(g, canvas: Node2D) -> void:
	var ground: AtlasTexture = g.gameplay_ui.ground_texture
	for hole in holes:
		var t := ground_time(hole)
		if t < .13:
			continue
		var point := ground_point(hole)
		var fade := opacity()
		var open := smoothstep(.17,.39,t)
		var w := lerpf(8.0,26.5,open)
		var rock := ground.region.position + Vector2(400.0 + int(hole.index)*248.0,24.0)
		var lip := PackedVector2Array([point+Vector2(-w,4),point+Vector2(-w*.65,1.5),
			point+Vector2(-w*.13,4+4*open),point+Vector2(w*.38,3),
			point+Vector2(w*.74,0),point+Vector2(w+3,5),point+Vector2(w*.70,11),
			point+Vector2(-w*.34,11),point+Vector2(-w*.89,8)])
		stone(canvas,ground,lip,rock,Color(.87,.88,.74,fade))
		canvas.draw_polyline(PackedVector2Array([lip[0],lip[1],lip[2],lip[3],lip[4],lip[5]]),
			Color("#79765b",fade),1.65,true)
		if active and int(hole.index) < opening_run.members.size():
			var kind := int(opening_run.members[int(hole.index)].kind)
			paint_hand(g, canvas, point, kind, t, -1.0)
			paint_hand(g, canvas, point, kind, t-.072, 1.0)
		paint_burst(canvas,ground,rock,point,t-CRACK_TIME,int(hole.index),false)
		paint_burst(canvas,ground,rock,point,t-BURST_TIME,int(hole.index),true)

func paint_hand(g, canvas: Node2D, hole: Vector2, kind: int, t: float, side: float) -> void:
	var reach := smoothstep(.08,.265,t)
	var let_go := smoothstep(.55,.675,t)
	var visible := reach*(1.0-let_go)
	if visible <= .01:
		return
	var hand_point := hole + Vector2(side*(8.0+10.0*reach + 9.0*let_go),
		lerpf(6.0,-3.0,reach) - 17.0*sin(PI*reach) - 13.0*let_go)
	var wrist := hole + Vector2(side*(4.0+9.0*reach),lerpf(5.0,-9.0,reach)-8.0*let_go)
	var bone := kind == 1
	var shade := Color("#ddceb6",visible) if bone else Color("#98a649",visible)
	canvas.draw_line(wrist,hand_point,Color("#24182a",visible),10.0 if bone else 14.0,true)
	canvas.draw_line(wrist,hand_point,shade,6.2 if bone else 10.0,true)
	canvas.draw_set_transform(hand_point,side*(.21+.60*(1.0-reach))-.10,Vector2(side,1.0))
	var box := Rect2(-8.5,-4.5,17,20)
	if bone:
		canvas.draw_texture_rect(g.art.rigs[1][4],box,false,Color(1,1,1,visible))
	else:
		canvas.draw_texture_rect_region(ZOMBIE_RIG,box,ZOMBIE_HAND,Color(1,.99,.78,visible),false,true)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)

func paint_blasts(g) -> void:
	for hole in holes:
		var t := ground_time(hole) - BURST_TIME
		if t > 0.0 and t < BURST_SECONDS:
			paint_blast(g, bursts, ground_point(hole), t, int(hole.index))

func paint_blast(g, canvas: Node2D, at: Vector2, t: float, index: int) -> void:
	var p := t / BURST_SECONDS
	var alpha := smoothstep(0.0, .13, p) * (1.0 - smoothstep(.47, 1.0, p))
	var expand := 1.0 - pow(1.0 - p, 3.0)
	var size := Vector2(lerpf(28.0, 119.0, expand), lerpf(22.0, 84.0, expand))
	var area := Rect2(at - size * Vector2(.48, .68), size)
	# Crossfade the game's three impact sprites as the initial flash becomes smoke.
	var frame := minf(1.999, p * 2.27)
	var first := floori(frame)
	var blend := frame - first
	canvas.draw_texture_rect(g.art.vfx[3 + first], area, false, Color(.96, .87, .96, alpha * (1.0 - blend) * .81))
	canvas.draw_texture_rect(g.art.vfx[4 + first], area, false, Color(.96, .87, .96, alpha * blend * .81))

	var rim_alpha := smoothstep(0.0, .10, p) * (1.0 - smoothstep(.25, .66, p))
	var rim := PackedVector2Array()
	var reach := lerpf(13.0, 88.0, expand)
	for i in range(21):
		var angle := lerpf(.14, PI - .14, i / 20.0)
		rim.append(at + Vector2(reach * cos(angle), reach * .19 * sin(angle)))
	canvas.draw_polyline(rim, Color("#d7bcff", rim_alpha * .71), 2.0, true)
	for i in range(7):
		var direction := -1.0 if i % 2 == 0 else 1.0
		var pitch := .39 + float((i * 3 + index) % 7) * .175
		var velocity := Vector2(direction * cos(pitch), -sin(pitch)) * (151.0 + 13.0 * i)
		var tip := at + velocity * t + Vector2(0.0, 245.0 * t * t)
		var tail := tip - velocity * .043 * (1.0 - p)
		var spark := Color("#e8d3ff", alpha * .76) if i % 3 == 0 else Color("#bbf7e1", alpha * .67)
		canvas.draw_line(tail, tip, spark, lerpf(2.4, .7, p), true)

func paint_burst(canvas: Node2D, ground: AtlasTexture, rock: Vector2, at: Vector2, t: float, index: int, strong: bool) -> void:
	if t <= .0 or t >= .54:
		return
	var a := t/.54
	for j in range(9 if strong else 4):
		var side := (-1.0 if j%2 == 0 else 1.0)
		var spread := 19.0 + float(j)*9.6
		var seed := sin(float(index*11+j*7)*.73)
		var lift := (164.0 if strong else 119.0) + 49.0 * seed
		var spot := at + Vector2(side*(6.0 + spread * a),-2.0 + (302.0*t*t - lift*t))
		var size := (5.0 if strong else 2.7) * (.66 + float(j%3)*.25)
		var v := Vector2(size,0).rotated(seed*3.9+a*side*5.8)
		var chip := PackedVector2Array([spot-v,spot-v.orthogonal()*.67,spot+v*.83,spot+v.orthogonal()*.55])
		stone(canvas,ground,chip,rock + Vector2(j*17,19),Color(.91,.94,.82,1.0-smoothstep(.54,1.0,a)))
