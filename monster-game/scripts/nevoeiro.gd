extends Node2D

const Assets = preload("special_bird_art.gd")
const Road = preload("nevoeiro_road.gd")
const Fog = preload("nevoeiro.gdshader")
const Criatura = preload("nevoeiro_criatura.gd")
const Camadas = preload("nevoeiro_camadas.gd")
const Recrutas = preload("nevoeiro_recrutas.gd")
const Estouro = preload("nevoeiro_estouro.gd")
const Transicao = preload("nevoeiro_transicao.gdshader")
const BRIDGE_GAP := 133.0
const MAX_LIFT := 184.0
const ROUTE_SEED := 0x41624d31
const MIST_SECONDS := .52
const MIST_IN := .035
const MIST_RETURN := .267

var game
var flight_offset := 0.0
var run
var backdrop_layer: Node2D
var foreground: Node2D
var effect_layer: Node2D
var buffer: BackBufferCopy
var filter: ColorRect
var material_fog: ShaderMaterial
var mist_cover: ColorRect
var material_cover: ShaderMaterial
var flight: Texture2D
var empty_tv: Texture2D
var giant: Texture2D
var head: Texture2D
var dimension: Texture2D
var below: Texture2D
var crawler: Criatura
var hanger: Criatura
var devil: Criatura
var mantle: Criatura
var camadas := Camadas.new()
var recrutas := Recrutas.new()
var estouro := Estouro.new()
var flight_data: Dictionary
var giant_data: Dictionary
var last_cast_at := -INF
var copy_style := false
var previous_road: HordeGameplayUI
var slot_index := 0
var duration := 10.0
var cooldown := 50.0

var clock := 0.0
var cast_at := -1.0
var ready_at := 0.0
var cast_world := 0.0
var age := -1.0
var veil := 0.0
var deck_visibility := 0.0
var ascent := 0.0
var route := 1
var route_rng := RandomNumberGenerator.new()
var hidden_pits := 0
var tv_pos := Vector2.ZERO
var burst_origin := Vector2.ZERO


func load_texture(directory: String, file: String) -> Texture2D:
	return Assets.texture(directory.path_join(file))


func bind(host, nest: int) -> void:
	game = host
	run = game.runner
	slot_index = nest
	var directory := Assets.BASE + "estatica"
	previous_road = game.gameplay_ui
	flight_data = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("Estatica_Voo.json")))
	giant_data = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("Estatica_Poder.json")))
	duration = giant_data.power_seconds
	cooldown = giant_data.recharge_seconds
	flight = load_texture(directory,"Estatica_Voo.webp.bin")
	empty_tv = load_texture(directory,"Estatica_Sem_Sinal.webp.bin")
	giant = load_texture(directory,giant_data.texture)
	head = load_texture(directory,"Estatica_Rosto_Colosso.webp.bin")
	dimension = load_texture(directory,"Estatica_Dimensao.webp.bin")
	below = load_texture(directory,"Estatica_Submundo.webp.bin")
	crawler = Criatura.new(load_texture(directory,"Estatica_Rastejante.webp.bin"),Criatura.Forma.RASTEJANTE)
	hanger = Criatura.new(load_texture(directory,"Estatica_Pendente.webp.bin"),Criatura.Forma.PENDENTE)
	devil = Criatura.new(load_texture(directory,"Estatica_Diabolico.webp.bin"),Criatura.Forma.DIABOLICO)
	mantle = Criatura.new(load_texture(directory,"Estatica_Manto.webp.bin"),Criatura.Forma.MANTO)
	camadas.terraco = load_texture(directory,"Estatica_Terraco.webp.bin")
	camadas.basalto = load_texture(directory,"Estatica_Basalto.webp.bin")
	camadas.teto = load_texture(directory,"Estatica_Teto.webp.bin")
	recrutas.atlas = load_texture(directory,"Estatica_Recrutas.webp.bin")
	recrutas.estranhos = load_texture(directory,"Estatica_Criaturas_Bizarras.webp.bin")
	var road := Road.new()
	road.channel = self
	game.gameplay_ui = road
	backdrop_layer = Node2D.new()
	game.world_canvas.add_child(backdrop_layer)
	game.world_canvas.move_child(backdrop_layer,game.foreground_canvas.get_index())
	backdrop_layer.draw.connect(paint_background)
	game.foreground_canvas.draw.disconnect(game.paint_foreground)
	game.foreground_canvas.draw.connect(paint_route)
	foreground = Node2D.new()
	game.foreground_canvas.add_child(foreground)
	foreground.draw.connect(paint_foreground)
	buffer = BackBufferCopy.new()
	buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	buffer.z_index = -1
	game.add_child(buffer)
	filter = ColorRect.new()
	filter.z_index = -1
	filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	material_fog = ShaderMaterial.new()
	material_fog.shader = Fog
	var noise := load_texture(directory,"Estatica_Nevoa.webp.bin")
	material_fog.set_shader_parameter("mist_noise",noise)
	filter.material = material_fog
	game.add_child(filter)
	mist_cover = ColorRect.new()
	mist_cover.z_index = 1
	mist_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	material_cover = ShaderMaterial.new()
	material_cover.shader = Transicao
	material_cover.set_shader_parameter("smoke", noise)
	mist_cover.material = material_cover
	game.add_child(mist_cover)
	effect_layer = Node2D.new()
	effect_layer.z_index = 2
	game.add_child(effect_layer)
	effect_layer.draw.connect(paint_burst)
	buffer.hide()
	filter.hide()
	reset_for_run()


func reset_for_run() -> void:
	run = game.runner
	run.close_bridge()
	run.fog_captures.clear()
	run.fog_joins.clear()
	clock = 0.0
	cast_at = -1.0
	ready_at = cooldown
	age = -1.0
	veil = 0.0
	deck_visibility = 0.0
	ascent = 0.0
	route = 1
	hidden_pits = 0
	route_rng.seed = int(run.run_seed)^ROUTE_SEED
	mist_cover.hide()
	game.foreground_canvas.transform = Transform2D.IDENTITY
	tv_pos = follow()


func close() -> void:
	run.close_bridge()
	game.gameplay_ui = previous_road
	game.foreground_canvas.transform = Transform2D.IDENTITY
	game.foreground_canvas.draw.disconnect(paint_route)
	game.foreground_canvas.draw.connect(game.paint_foreground)
	for node in [backdrop_layer,foreground,buffer,filter,mist_cover,effect_layer]:
		node.hide()
		node.queue_free()
	queue_free()


func paint_route() -> void:
	if deck_visibility<=.08:
		game.paint_foreground()
		return
	# Native street cavities still advance below this route. The new deck draws its own break.
	var street: Array[Dictionary] = run.entities
	var current: Array[Dictionary] = []
	for entity in street:
		if entity.kind not in ["gap","collapse"]:
			current.append(entity)
	hidden_pits = maxi(hidden_pits,street.size()-current.size())
	run.entities = current
	game.paint_foreground()
	run.entities = street


func follow() -> Vector2:
	var index: int = run.leader_index()
	if index < 0:
		return tv_pos
	var member: Dictionary = run.members[index]
	var p := Vector2(member.x,member.y)+Vector2(-52-84*slot_index,-172-36*slot_index)
	var top: Vector2 = game.foreground_canvas.to_local(game.to_global(Vector2(0,207)))
	p.y = maxf(p.y,top.y)
	return p


func activate(copied: bool = false) -> bool:
	if age >= 0.0 or (not copied and clock < ready_at) or run.dead or run.leader_index() < 0:
		return false
	if run.sky.active or run.space.active or run.sewer.active:
		return false
	copy_style = copied
	cast_at = clock
	last_cast_at = clock
	if not copied:
		ready_at = clock + cooldown
	cast_world = run.world_px
	age = 0.0
	route = -1 if route_rng.randi_range(0,1)==0 else 1
	burst_origin = game.to_local(game.foreground_canvas.to_global(tv_pos + Vector2(9.0, -9.0)))
	var lead: Dictionary = run.members[run.leader_index()]
	run.open_bridge(route, float(lead.x), BRIDGE_GAP)
	if not copied:
		run.events.append({"type":"estatica_on","bird":"estatica","route":route})
	game.sound.play("space_beam",-22)
	return true


func before_step(dt: float) -> void:
	clock += dt
	if cast_at<0.0:
		return
	age = clock-cast_at
	if run.dead or age+0.00001>=duration:
		run.close_bridge()
		cast_at = -1.0
		age = -1.0
		copy_style = false
		return
	var lift := MAX_LIFT*smoothstep(.30,4.32,age)*(1.0-smoothstep(7.47,9.99,age))
	run.raise_bridge(lift)


func after_step(dt: float) -> void:
	veil = 0.0
	deck_visibility = 0.0
	ascent = 0.0
	if age>=0:
		veil = smoothstep(.033,.63,age)*(1.0-smoothstep(9.37,10.0,age))
		deck_visibility = smoothstep(.078,.62,age)*(1.0-smoothstep(9.66,10.0,age))
		var climb := smoothstep(.28,1.28,age)*(1.0-smoothstep(3.39,4.72,age))
		var return_grade := smoothstep(7.44,8.27,age)*(1.0-smoothstep(9.16,10.0,age))
		ascent = float(route)*(-.148*climb+.136*return_grade)
		game.camera_zoom = lerpf(game.CAMERA_BASE_ZOOM,1.02,veil*.92)
		game.camera_ground_shift = float(route)*float(run.bridge_lift)*game.camera_zoom*.76
		game.configure_layout()
	# The executable collision model stays above its street death plane. This
	# origin maps its whole playable layer to the other side for the descent.
	var route_origin := (1.0-float(route))*float(run.bridge_lift)
	game.foreground_canvas.transform = Transform2D(Vector2(1.0,ascent),Vector2.DOWN,
		Vector2(0.0,route_origin-HordeRun.ANCHOR*ascent))
	tv_pos = tv_pos.lerp(follow(),1.0-exp(-dt*8.0))
	camadas.configurar(game.full_rect(), game.world_canvas.transform.affine_inverse(),
		maxf(0.0, float(run.world_px) - cast_world), float(run.bridge_lift), route < 0)
	buffer.visible = veil>.001
	filter.visible = buffer.visible
	if filter.visible:
		var full: Rect2 = game.full_rect()
		filter.position = full.position
		filter.size = full.size
		material_fog.set_shader_parameter("amount",veil)
		material_fog.set_shader_parameter("negative",1.0 if copy_style else 0.0)
		material_fog.set_shader_parameter("age",age)
		material_fog.set_shader_parameter("underworld",1.0 if route<0 else 0.0)
		material_fog.set_shader_parameter("deck_y",deck_on_screen())
		var scan := smoothstep(.10,.78,age) if age<2.0 else smoothstep(9.30,9.97,age)
		material_fog.set_shader_parameter("scan",scan)
	update_mist_cover()
	backdrop_layer.queue_redraw()
	foreground.queue_redraw()
	effect_layer.queue_redraw()


func update_mist_cover() -> void:
	if not is_finite(last_cast_at) or game.screen not in ["run", "pause"] or run.dead:
		mist_cover.hide()
		return
	var since := clock - last_cast_at
	var returning := since >= duration - MIST_RETURN
	var offset := duration - MIST_RETURN if returning else MIST_IN
	var phase := (since - offset) / MIST_SECONDS
	mist_cover.visible = phase > 0.0 and phase < 1.0
	if not mist_cover.visible:
		return
	var full: Rect2 = game.full_rect()
	var source: Vector2 = game.to_local(game.foreground_canvas.to_global(tv_pos)) if returning else burst_origin
	mist_cover.position = full.position
	mist_cover.size = full.size
	material_cover.set_shader_parameter("phase", phase)
	material_cover.set_shader_parameter("source", (source - full.position) / full.size)


func deck_on_screen() -> Vector2:
	var canvas: Node2D = game.foreground_canvas
	var view: Rect2 = get_viewport().get_visible_rect()
	var left := canvas.to_local(view.position).x
	var right := canvas.to_local(Vector2(view.end.x,view.position.y)).x
	var deck: float = run.ground_y(HordeRun.ANCHOR)
	var top: float = view.position.y
	return Vector2(canvas.to_global(Vector2(left,deck)).y-top,
		canvas.to_global(Vector2(right,deck)).y-top)/view.size.y


func atlas_frame(canvas: Node2D, texture: Texture2D, data: Dictionary, seconds: float,
		position: Vector2, scale_value: Vector2, angle: float, tint: Color) -> void:
	var index := posmod(floori(seconds*float(data.fps)+.0001),int(data.frames))
	var tile := Vector2(data.frame_size[0],data.frame_size[1])
	var origin := Vector2(data.pivot_px[0],data.pivot_px[1])
	var from := Vector2(index%int(data.columns),floori(index/float(data.columns)))*tile
	canvas.draw_set_transform(position,angle,scale_value)
	canvas.draw_texture_rect_region(texture,Rect2(-origin,tile),Rect2(from,tile),tint)
	canvas.draw_set_transform(Vector2.ZERO)


func giant_dimensions() -> Vector2:
	var s := 502.0/(float(giant_data.frame_size[1])*float(game.camera_zoom))
	return Vector2.ONE*s


func giant_position() -> Vector2:
	var r: Rect2 = game.full_rect()
	var movement := maxf(age-1.42,0.0)*63.0-(float(run.world_px)-cast_world)*.14
	var x := r.position.x+r.size.x*.598+movement
	var frame := posmod(floori(maxf(age-1.15,0.0)*float(giant_data.fps)+.0001),int(giant_data.frames))
	var foot_delta := float(giant_data.footline_px[frame])-float(giant_data.pivot_px[1])
	var foot_scale := giant_dimensions().y * float(game.camera_zoom)
	var anchor := camadas.apoio(x, false) - Vector2(0.0, foot_delta * foot_scale - 2.0)
	return camadas.camera_inversa * anchor


func paint_background() -> void:
	if veil<.001:
		return
	var s = game.scenery
	var view := Rect2(s.view_left,s.view_top,s.view_right-s.view_left,s.view_bottom-s.view_top)
	var layer: Texture2D = below if route<0 else dimension
	var cover := maxf(view.size.x/layer.get_width(),view.size.y/layer.get_height())*1.25
	var drift := clampf(camadas.rolagem * .047, 0.0, 175.0)
	var extent := layer.get_size()*cover
	var offset := Vector2(-drift+48.0,float(route)*float(run.bridge_lift)*.19-15.0)
	backdrop_layer.draw_texture_rect(layer,Rect2(view.get_center()-extent*.5+offset,extent),
		false,Color(1,1,1,veil))
	paint_airborne()
	camadas.pintar_chao(backdrop_layer, true, veil)
	paint_grounded()
	camadas.pintar_chao(backdrop_layer, false, veil)
	var elapsed_walk := maxf(age-1.15,0.0)
	var haunt := smoothstep(1.08,1.68,age)*(1.0-smoothstep(8.36,8.91,age))
	if haunt>.001:
		var point := giant_position()
		var projected: Vector2 = game.world_canvas.transform * point
		camadas.sombra(backdrop_layer, projected.x + 17.0, 147.0, false, haunt * .37)
		atlas_frame(backdrop_layer,giant,giant_data,elapsed_walk,point,giant_dimensions(),0.0,
			Color(.88,.88,.88,haunt*.91))
	if route < 0:
		camadas.pintar_teto(backdrop_layer, veil)


func inhabitants_visibility() -> float:
	return smoothstep(1.12,2.68,age)*(1.0-smoothstep(8.58,9.84,age))


func paint_airborne() -> void:
	var show := inhabitants_visibility()
	if show<=.001:
		return
	if route<0:
		var x := camadas.tela.end.x - 129.0 - camadas.rolagem * .046
		var raiz := Vector2(x + 11.0, 111.0 + float(run.bridge_lift) * .029)
		var inverse: Transform2D = camadas.camera_inversa
		var fixacao := inverse * Vector2(raiz.x - 7.0, camadas.teto_y + 27.0)
		var ponta := inverse * (raiz + Vector2(0.0, 17.0))
		backdrop_layer.draw_line(fixacao, ponta, Color(.25,.25,.25,show*.64),
			12.0 / float(game.camera_zoom), true)
		paint_far(hanger, raiz + Vector2(-11.0, 143.0), 286.0, 0.0, show*.69, age+.8)
		return
	var hover := 256.0+21.0*sin((age+1.15)*TAU/mantle.periodo-.8)
	var x := camadas.tela.end.x - 162.0 - camadas.rolagem * .032
	paint_far(mantle, Vector2(x, hover), 326.0, -.032, show*.56, age+1.15)


func paint_grounded() -> void:
	var show := inhabitants_visibility()
	if show <= .001:
		return
	var x := camadas.tela.position.x + (322.0 if route < 0 else 355.0)
	x -= camadas.rolagem * .083
	if route < 0:
		x += maxf(age-1.12, 0.0) * 33.0
	var height := 207.0 if route < 0 else 396.0
	var angle := camadas.fundo.x.angle()
	var foot := camadas.apoio(x, true) + Vector2(0.0, 2.0)
	camadas.sombra(backdrop_layer, x + (10.0 if route < 0 else 20.0),
		147.0 if route < 0 else 65.0, true, show * .31)
	var point := foot + Vector2(0.0, -height * .5).rotated(angle)
	if route < 0:
		paint_far(crawler, point, height, angle, show*.74, age)
	else:
		paint_far(devil, point, height, angle, show*.71, age+.44)


func paint_far(creature: Criatura, point: Vector2, height: float, tilt: float,
		alpha: float, seconds: float) -> void:
	var world: Vector2 = game.world_canvas.transform.affine_inverse()*point
	creature.desenhar(backdrop_layer,world,height/float(game.camera_zoom),tilt,alpha,seconds)


func paint_bridge(c: Node2D, offset: float) -> void:
	var view_left: float = game.scenery.view_left-60.0
	var view_right: float = game.scenery.view_right+60.0
	var progress := smoothstep(.08,1.05,age)
	var left := view_left
	var right := lerpf(HordeRun.ANCHOR+165.0,view_right,progress)
	var gap_left := float(run.break_from)-offset
	var gap_right := float(run.break_to)-offset
	var y: float = run.ground_y(HordeRun.ANCHOR)
	paint_deck_span(c,left,minf(right,gap_left),offset,y)
	paint_deck_span(c,maxf(left,gap_right),right,offset,y)
	if gap_left>left and gap_left<=right:
		paint_fracture(c,gap_left,y,-1.0)
	if gap_right>left and gap_right<=right:
		paint_fracture(c,gap_right,y,1.0)


func paint_deck_span(c: Node2D, left: float, right: float, offset: float, y: float) -> void:
	if right<=left:
		return
	var a := deck_visibility
	var start := Vector2(left,y)
	var end := Vector2(right,y)
	c.draw_rect(Rect2(left,y,right-left,38.0),Color(.103,.112,.127,a))
	c.draw_line(start+Vector2(0,35),end+Vector2(0,35),Color(.21,.224,.235,a),4.0,true)
	c.draw_line(start+Vector2(0,13),end+Vector2(0,13),Color(.40,.41,.41,a),2.5,true)
	c.draw_line(start,end,Color(.79,.81,.80,a),4.0,true)
	c.draw_line(start-Vector2(0,30),end-Vector2(0,30),Color(.27,.28,.28,a*.63),2.0,true)
	c.draw_line(start-Vector2(0,12),end-Vector2(0,12),Color(.24,.25,.25,a*.65),1.4,true)
	var board := ceilf((left+offset)/42.0)*42.0-offset
	while board<right:
		c.draw_line(Vector2(board,y+3),Vector2(minf(board+6,right),y+37),
			Color(.32,.33,.34,a*.64),1.35,true)
		board += 42.0
	var post := ceilf((left+offset)/136.0)*136.0-offset
	while post<right:
		c.draw_line(Vector2(post,y-35),Vector2(post,y+46),Color(.17,.179,.188,a),4.4,true)
		c.draw_line(Vector2(post-1,y-34),Vector2(post-1,y+6),Color(.51,.51,.50,a*.75),1.2,true)
		if post+110.0<right:
			c.draw_line(Vector2(post,y+38),Vector2(post+110.0,y+114),Color(.13,.138,.15,a*.91),5.4,true)
			c.draw_line(Vector2(post+110.0,y+39),Vector2(post,y+114),Color(.16,.167,.17,a*.83),4.0,true)
			c.draw_line(Vector2(post,y+114),Vector2(post+110.0,y+114),Color(.20,.21,.23,a*.76),3.0,true)
		post += 136.0


func paint_fracture(c: Node2D, x: float, y: float, side: float) -> void:
	for i in range(4):
		var length := (11.0+5.0*i)*side
		var joint := Vector2(x+4.0*side,y+5.0+i*7.2)
		c.draw_line(joint,joint+Vector2(length,6.0-2.0*i),Color(.76,.77,.78,deck_visibility*.83),2.1,true)


func paint_foreground() -> void:
	if game.screen not in ["run","pause"]:
		return
	paint_recruits()
	paint_captures()
	paint_joins()
	var s := float(flight_data.world_scale)
	var socket := tv_pos+Vector2(8.0,-4.0)
	var attack := 0.0
	var closing := 0.0
	var cut := 0.0
	if age>=0:
		attack = smoothstep(.06,.21,age)*(1.0-smoothstep(.79,1.31,age))
		closing = smoothstep(8.61,9.43,age)*(1.0-smoothstep(9.66,10.0,age))
		cut = smoothstep(.13,.42,age)*(1.0-smoothstep(9.61,9.93,age))
	var shake := attack+.68*closing
	var point := tv_pos+Vector2(sin(clock*103.0)*4.0,cos(clock*79.0)*3.0)*shake
	var angle := sin(clock*45.0)*.103*shake
	atlas_frame(foreground,flight,flight_data,clock+flight_offset,point,Vector2.ONE*s,angle,Color.WHITE)
	if cut>.001:
		atlas_frame(foreground,empty_tv,flight_data,clock+flight_offset,point,Vector2.ONE*s,angle,Color(1,1,1,cut))
	if age>=0 and (age<1.71 or age>8.31):
		paint_manifestation(socket+point-tv_pos)
	if age<0 and ready_at>clock:
		var progress := clampf(1.0-(ready_at-clock)/cooldown,0.0,1.0)
		foreground.draw_arc(point+Vector2(0,40),9.5,-PI*.5,-PI*.5+TAU*progress,36,
			Color(.64,.94,.83,.73),1.7,true)


func paint_burst() -> void:
	if game.screen in ["run", "pause"] and not copy_style:
		estouro.pintar(effect_layer, game.art.title_font, burst_origin, game.full_rect(), age)


func paint_recruits() -> void:
	if not run.bridge_open or deck_visibility < .15:
		return
	var show := smoothstep(.15, .39, deck_visibility)
	for monster in run.fog_monsters:
		if monster.taken:
			continue
		var point: Vector2 = run.fog_monster_position(monster)
		if point.x < game.scenery.view_left - 130.0 or point.x > game.scenery.view_right + 130.0:
			continue
		var species := int(monster.species)
		var seconds := float(run.elapsed) + float(monster.world_x) * .00081
		var flying := Recrutas.voa(species)
		if not flying:
			foreground.draw_set_transform(point + Vector2(0.0, 2.0), 0.0, Vector2(43.0, 6.0))
			foreground.draw_circle(Vector2.ZERO, 1.0, Color(.05, .03, .09, show * .57), true, -1, true)
			foreground.draw_set_transform(Vector2.ZERO)
		var pitch := .085 * sin(seconds * 5.4) if flying else 0.0
		recrutas.sprite(foreground, species, seconds, point, 1.0, show, pitch)
		var indicator := point - Vector2(0.0, Recrutas.marcador(species) + 4.0 * sin(seconds * 5.5))
		foreground.draw_polyline(PackedVector2Array([
			indicator + Vector2(-12.0, -7.0), indicator + Vector2(0.0, 2.0),
			indicator + Vector2(12.0, -7.0)]), Color(.06, .055, .084, show * .82), 6.0, true)
		foreground.draw_polyline(PackedVector2Array([
			indicator + Vector2(-11.0, -7.0), indicator + Vector2(0.0, 1.0),
			indicator + Vector2(11.0, -7.0)]), Color(.95, .89, .69, show), 2.4, true)


func paint_captures() -> void:
	for capture in run.fog_captures:
		var time := float(run.elapsed) - float(capture.at)
		var species := int(capture.species)
		var flying := Recrutas.voa(species)
		var x := float(capture.world_x) - float(run.world_px)
		var height := float(capture.height) + (0.0 if flying else 44.0)
		var contact := Vector2(x, run.ground_y(x) - height)
		var target: Vector2 = run.fog_join_point() - Vector2(0.0, 49.0)
		var travel := smoothstep(.07, .56, time)
		var centre := contact.lerp(target, travel)
		centre.y -= sin(PI * travel) * 43.0 + 4.0 * sin(time * 17.0)
		var shrink := 1.0 - .76 * smoothstep(.04, .38, time)
		var silhouette := 1.0 - smoothstep(.20, .40, time)
		if silhouette > .001:
			var anchor := centre + Vector2(0.0, 43.0 * shrink if not flying else 0.0)
			recrutas.sprite(foreground, species, float(run.elapsed), anchor, shrink,
				silhouette, -sin(8.0 * time) * .52)
		var pull := smoothstep(.03, .12, time)
		var radius := lerpf(67.0, 20.0 + 3.0 * sin(time * 13.0), smoothstep(.10, .50, time))
		foreground.draw_circle(centre, radius * .76, Color(.12, .095, .16, pull * .36), true, -1, true)
		for strand in range(3):
			var angle := time * 12.5 + strand * TAU / 3.0
			foreground.draw_arc(centre, radius * (1.0 + strand * .07), angle, angle + 1.16, 18,
				Color(.92, .90, .76, pull * (.68 - .11 * strand)), 3.1 - .6 * strand, true)
		for shard in range(16):
			var angle := shard * 2.4 + time * (5.0 + shard % 3)
			var p := centre + Vector2.from_angle(angle) * (radius * (.66 + .035 * shard))
			var edge := p + Vector2.from_angle(angle + .9) * (4.0 + shard % 5)
			foreground.draw_line(p, edge, Color(.81, .80, .77, pull * (.4 + .035 * (shard % 5))), 2.2, true)


func paint_joins() -> void:
	for join in run.fog_joins:
		var time := float(run.elapsed) - float(join.at)
		if time > .54:
			continue
		var member: Dictionary = run.member_by_id(join.member_id)
		if member.is_empty():
			continue
		var centre := Vector2(member.x, member.y - 49.0)
		var progress := smoothstep(0.0, .52, time)
		var fade := 1.0 - smoothstep(.09, .54, time)
		var light := Color("eee5ce") if int(join.kind) == 1 else Color("d9f1bc")
		var ring := 15.0 + 68.0 * progress
		foreground.draw_arc(centre, ring, 0.0, TAU, 38, Color(light, fade * .74), 3.2, true)
		foreground.draw_circle(centre, 27.0 + progress * 10.0, Color(light, fade * .36), true, -1, true)
		for i in range(12):
			var ray := Vector2.from_angle(i * 2.43 + time * 3.0)
			var point := centre + ray * (ring * (.72 + .042 * i))
			foreground.draw_circle(point, 2.2 + (i % 3) * .65,
				Color(light, fade * (.92 - i * .048)), true, -1, true)


func paint_manifestation(socket: Vector2) -> void:
	var returning := age>=8.31
	var t := 1.0-smoothstep(8.37,9.85,age) if returning else smoothstep(.18,1.64,age)
	var on := smoothstep(8.34,8.88,age) if returning else 1.0-smoothstep(1.10,1.71,age)
	var brightness := on*smoothstep(.008,.11,t)
	var far_point := giant_position()
	var final_scale := giant_dimensions()
	var pivot := Vector2(giant_data.pivot_px[0],giant_data.pivot_px[1])
	var face_center := Vector2(giant_data.head_px[0],giant_data.head_px[1])
	var face_delta := face_center-pivot
	var final_head := foreground.to_local(game.world_canvas.to_global(far_point+face_delta*final_scale))
	var arc := sin(PI*t)
	var point := socket.lerp(final_head,t)+Vector2(-66.0*arc,-88.0*arc)
	var width := lerpf(.034,final_scale.x,smoothstep(.075,.96,t))
	var length := lerpf(.044,final_scale.y,smoothstep(.020,.92,t))*(1.0+.25*arc)
	var size := Vector2(width,length)
	var twitch := .155*sin(t*PI*2.6)*arc
	var connect := brightness*(1.0-smoothstep(.54,.99,t))
	if connect>.001:
		for i in range(7):
			var pixels := PackedVector2Array()
			for j in range(17):
				var u := float(j)/16.0
				var drift := Vector2(sin(u*19.0+i*1.5+age*13.0),cos(u*11.0+i*2+age*10.0))
				pixels.append(socket.lerp(point,u)+drift*(9.0+2.3*i)*sin(PI*u))
			foreground.draw_polyline(pixels,Color(.81,.86,.83,connect*(.46-.035*i)),
				3.0-i*.23,true)
		for i in range(24):
			var u := fposmod(i*.178+age*.73,1.0)
			var px := socket.lerp(point,u)+Vector2(sin(i*14.23)*34,cos(i*4.13)*15)*arc
			foreground.draw_rect(Rect2(px,Vector2(2.4+i%3,1.65)),Color(.85,.88,.88,connect*.79))
	var mass := brightness*smoothstep(.15,.47,t)
	if mass>.001:
		var anchor := point-(face_delta*size).rotated(twitch)
		atlas_frame(foreground,giant,giant_data,maxf(age-1.15,0.0),anchor,size,twitch,
			Color(.90,.90,.90,mass))
	var eyes := brightness*(1.0-smoothstep(.39,.59,t))
	if eyes>.001:
		var extent := head.get_size()*(lerpf(12.0,76.0,t)/head.get_height())
		foreground.draw_set_transform(point,twitch,Vector2(1.0,.71+.39*arc))
		foreground.draw_texture_rect(head,Rect2(-extent*.5,extent),false,Color(1,1,1,eyes))
		foreground.draw_set_transform(Vector2.ZERO)
	var hit := brightness*(1.0-smoothstep(.06,.31,t))
	if hit>.001:
		var span := 15.0+83.0*t
		foreground.draw_line(socket-Vector2(span*.58,0),socket+Vector2(span,.8),
			Color(.89,1,.95,hit*.74),5.0*hit+1.0,true)
