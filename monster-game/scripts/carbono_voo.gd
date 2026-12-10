extends Node2D

const Assets = preload("special_bird_art.gd")
## As asas giram sobre o eixo do voo. O arco do punho segue o impulso do ombro.

const DURATION := 3.2
const ART := Vector2(1536.0,1024.0)
const ANCHOR := Vector2(805.0,513.0)
const NEAR_SHOULDER := Vector2(917.0,444.0)
const FAR_SHOULDER := Vector2(981.0,436.0)
const ART_SPAN := Vector2(.480,.87726849)
const ART_CHORD := Vector2(-.87726849,.480)
const WRIST_AT := 185.0
const LID_HINGE := Vector2(459.0,193.0)
const HEAD_HINGE := Vector2(1053.0,511.0)
const TAIL_HINGE := Vector2(603.0,612.0)
const SPRING_BASE := Vector2(427.0,172.0)
const CHANNELS := 8
const LAYER = preload("carbono_camadas.gdshader")

var texture: ImageTexture
var silhouette: ImageTexture
var body: Node2D
var front: Node2D
var rear: Node2D
var torso := {}
var wing := {}
var body_points := PackedVector2Array()
var front_points := PackedVector2Array()
var rear_points := PackedVector2Array()
var influences := PackedFloat32Array()
var wing_samples := PackedVector2Array()
var seconds := 0.0
var bend := 0.0
var offset := Vector2.ZERO
var slip := 0.0
var wing_raise := 0.0
var near_tip := Vector2.ZERO
var far_tip := Vector2.ZERO
var wing_shade := Color.WHITE
var paper_flutter := 0.0
var lid_angle := 0.0
var lamp := 0.0


func configure(source_path: String = Assets.BASE + "carbono/carbono.webp.bin") -> bool:
	texture = Assets.texture(source_path,true)
	if texture == null or texture.get_size() != ART:
		return false
	var mask := Image.new()
	if mask.load_svg_from_string(FileAccess.get_file_as_string(Assets.BASE + "carbono/carbono_mascara.svg.bin")) != OK:
		return false
	silhouette = ImageTexture.create_from_image(mask)
	torso = grid(Rect2(Vector2.ZERO, ART),64,45)
	wing = grid(Rect2(680,396,702,628),37,40)
	body_points.resize(torso.source.size())
	front_points.resize(wing.source.size())
	rear_points.resize(wing.source.size())
	for p in torso.source:
		influences.append_array(weights_for(p))
	for p in wing.source:
		wing_samples.append(wing_coordinates(p))

	rear = make_layer(true)
	rear.draw.connect(paint_rear)
	body = make_layer(false)
	body.draw.connect(paint_body)
	front = make_layer(true)
	front.draw.connect(paint_front)
	set_pose(0)
	return true


func make_layer(is_wing: bool) -> Node2D:
	var surface := Node2D.new()
	surface.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var material := ShaderMaterial.new()
	material.shader = LAYER
	material.set_shader_parameter("masks",silhouette)
	material.set_shader_parameter("wing",is_wing)
	surface.material = material
	add_child(surface)
	return surface


static func grid(box: Rect2,columns: int,rows: int) -> Dictionary:
	var points := PackedVector2Array()
	var coordinates := PackedVector2Array()
	var triangles := PackedInt32Array()
	for y in range(rows+1):
		for x in range(columns+1):
			var uv := Vector2(float(x)/columns,float(y)/rows)
			var p := box.position+box.size*uv
			points.append(p)
			coordinates.append(p/ART)
			if x<columns and y<rows:
				var a := y*(columns+1)+x
				var b := a+columns+1
				triangles.append_array(PackedInt32Array([a,a+1,b,a+1,b+1,b]))
	return {"source":points,"uv":coordinates,"indices":triangles}


static func band(value: float,a: float,b: float,c: float,d: float) -> float:
	return smoothstep(a,b,value)*(1.0-smoothstep(c,d,value))


static func pulse(value: float,start: float,peak: float,end: float) -> float:
	return smoothstep(start,peak,value)*(1.0-smoothstep(peak,end,value))


static func weights_for(p: Vector2) -> PackedFloat32Array:
	var x := p.x
	var y := p.y
	var lid_edge := 207.0 - (x-445.0)*.106
	var lid := band(x,406.0,543.0,934.0,970.0)*(1.0-smoothstep(lid_edge-7.0,lid_edge+24.0,y))
	var spring := band(x,332.0,351.0,427.0,461.0)*(1.0-smoothstep(149.0,193.0,y))
	var page_top := 435.0-106.0*smoothstep(201.0,461.0,x)
	var page_end := 536.0+(1.0-smoothstep(198.0,388.0,x))*(-64.0)
	var paper := band(y,page_top-20.0,page_top-4.0,page_end+4.0,page_end+34.0)*(1.0-smoothstep(322.0,579.0,x))
	var tail := (1.0-smoothstep(378.0,625.0,x))*smoothstep(546.0,645.0,y)
	var head := smoothstep(988.0,1250.0,x)*(1.0-smoothstep(539.0,642.0,y))
	var blink := 1.0-smoothstep(.52,1.36,((p-Vector2(1262.0,384.0))/Vector2(65.0,61.0)).length())
	var feet := band(x,430.0,473.0,676.0,738.0)*smoothstep(672.0,736.0,y)
	var case_weight := band(x,339.0,497.0,893.0,972.0)*band(y,160.0,240.0,387.0,515.0)
	return PackedFloat32Array([lid,spring,paper,tail,head,blink,feet,case_weight])


func set_pose(clock: float) -> void:
	seconds = fposmod(clock,DURATION)
	var loop := TAU*seconds/DURATION
	var brace := pulse(seconds,1.12,1.40,1.72)
	slip = pulse(seconds,1.43,1.86,2.29)
	var lift := pulse(seconds,1.89,2.43,2.99)
	var beat := 4.0*loop - .46*sin(loop-.30) - .71*slip + 1.06*lift + .36
	wing_raise = stroke(beat)
	var neck := -.044*sin(beat-.60)+.10*slip-.074*lift
	var tail_angle := .074*sin(beat-1.25)+.14*slip-.10*lift
	var foot_angle := .084*sin(beat-.50)+.13*slip
	lid_angle = .037*sin(2.0*beat-.52)+.12*slip-.054*lift
	var spring_angle := .11*sin(2.0*beat-1.1)+.14*slip*sin(4.0*beat)
	var blink := maxf(pulse(seconds,.64,.718,.79),pulse(seconds,1.53,1.646,1.76))
	paper_flutter = 23.0*sin(3.0*beat)+10.0*sin(5.0*beat-.4)
	lamp = .77*slip*pow(.5+.5*sin(4.0*beat),2.0)+.45*lift
	bend = .036*sin(beat+.06)+.104*slip-.088*lift
	offset = Vector2(22.0*sin(2.0*loop)-57.0*slip+56.0*lift,
		20.0*sin(beat-.28)+151.0*slip-71.0*lift-24.0*brace)

	for i in body_points.size():
		var p: Vector2 = torso.source[i]
		var j := i*CHANNELS
		var q := p
		q += swing(p,LID_HINGE,lid_angle)*influences[j]
		q += swing(p,SPRING_BASE,spring_angle)*influences[j+1]
		var page_phase := (570.0-p.x)/77.0
		q.y += (23.0*sin(3.0*beat-page_phase)+11.0*sin(5.0*beat-page_phase*1.3)+34.0*slip)*influences[j+2]
		q.x += (13.0*sin(3.0*beat-page_phase*.81)-16.0*lift)*influences[j+2]
		q += swing(p,TAIL_HINGE,tail_angle)*influences[j+3]
		q += (swing(p,HEAD_HINGE,neck)+Vector2(-17.0*brace+24.0*lift,0.0))*influences[j+4]
		q.y -= blink*(p.y-384.0)*influences[j+5]*.80
		q += swing(p,Vector2(555.0,699.0),foot_angle)*influences[j+6]
		q += Vector2(8.0*sin(2.0*beat-.79)*slip,6.0*sin(2.0*beat+.27))*influences[j+7]
		body_points[i] = in_pose(q)

	# Rotation about the flight axis preserves the leading edge facing forward.
	var shoulder := lerpf(-.75,.94,wing_raise)
	var folding := 1.0 - .15 * wing_raise
	var follow := sin(beat - .35) * .17 * smoothstep(.09,.59,absf(shoulder))
	var wrist := shoulder + follow
	wing_shade = Color.WHITE.lerp(Color(.86,.91,1.0),wing_raise*.60)
	for i in front_points.size():
		var uv := wing_samples[i]
		front_points[i] = in_pose(project_wing(uv,shoulder,wrist,folding,false))
		rear_points[i] = in_pose(project_wing(uv,shoulder,wrist,folding,true))

	var tip := wing_coordinates(Vector2(1205.0,970.0))
	near_tip = project_wing(tip,shoulder,wrist,folding,false)
	far_tip = project_wing(tip,shoulder,wrist,folding,true)
	rear.queue_redraw()
	body.queue_redraw()
	front.queue_redraw()
	queue_redraw()


static func wing_coordinates(point: Vector2) -> Vector2:
	var local := point-NEAR_SHOULDER
	return Vector2(local.dot(ART_SPAN), local.dot(ART_CHORD))


static func project_wing(uv: Vector2, shoulder: float, wrist: float, fold: float, far: bool) -> Vector2:
	var depth_scale := .77 if far else 1.0
	var upper := minf(uv.x,WRIST_AT)
	var primary := maxf(0.0,uv.x-WRIST_AT)*fold
	var depth := upper*cos(shoulder) + primary*cos(wrist)
	var height := upper*sin(shoulder) + primary*sin(wrist)
	var bodyward := .22*depth if far else -.35*depth
	var perspective := -.11*depth if far else .13*depth
	var projection := Vector2(-.27*(upper+primary)+bodyward-.68*uv.y,
		-height+perspective+.12*uv.y)*depth_scale
	return (FAR_SHOULDER if far else NEAR_SHOULDER)+projection


static func swing(point: Vector2, hinge: Vector2, radians: float) -> Vector2:
	var delta := point-hinge
	return delta.rotated(radians)-delta


static func stroke(phase: float) -> float:
	var loop := fposmod(phase/TAU,1.0)
	return smoothstep(.08,.58,loop)*(1.0-smoothstep(.62,.96,loop))


func in_pose(point: Vector2) -> Vector2:
	return (point-ANCHOR).rotated(bend)+offset


func put(canvas: Node2D,mesh: Dictionary,points: PackedVector2Array,tint: Color) -> void:
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),mesh.indices,points,
		PackedColorArray([tint]),mesh.uv,PackedInt32Array(),PackedFloat32Array(),texture.get_rid())


func paint_rear() -> void:
	put(rear,wing,rear_points,Color(.63,.70,.93,1.0))


func paint_body() -> void:
	put(body,torso,body_points,Color.WHITE)


func paint_front() -> void:
	put(front,wing,front_points,wing_shade)


func _draw() -> void:
	# Short toner wisps appear only while the loose cover rattles.
	if lamp < .32:
		return
	for i in range(5):
		var a := fposmod(seconds*5.0+float(i)*.178,1.0)
		var start := in_pose(Vector2(447.0-a*84.0,180.0-a*71.0+sin(i*2.5)*13.0))
		var tint := Color("#a572d8",sin(PI*a)*lamp*.53)
		draw_line(start,start+Vector2(-3.0-7.0*a,-4.0*a),tint,2.25,true)
