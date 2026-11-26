extends Node2D

const Assets = preload("special_bird_art.gd")
const FIRST_CHARGE = 45.0
const SECOND_CHARGE = 75.0
const MAX_TRIPS = 2
const REBOUND_LEAD = 188.0
const GOOD_WINDOW = .152
const PERFECT_WINDOW = .067
const GOLD = Color("ffca77")
const MINT = Color("a2efdc")
const IVORY = Color("f8e8cc")
const CORAL = Color("ff9c94")
const INK = Color("211528")
const SKY_ORBIT = preload("res://scripts/sky_cosmic_vista.gd")
const TRIP_APEX = SKY_ORBIT.SPACE_FULL + 880.0
const SKY_VIEW = preload("sky_from_pad.gd")

var game
var flight_offset := 0.0
var slot_index := 0
var prior_sky_visual
var sky_view = SKY_VIEW.new()
var r
var ui: Node2D
var remaining = FIRST_CHARGE
var now = 0.0
var uses = 0
var last_ready = -1.0
var flight = {}
var atlas = {}
var action_meta = {}
var anchor_tex: Texture2D
var pad_tex: Texture2D
var current_shooter: Dictionary = {}
var seen_shots = {}
var bullet: Dictionary = {}
var shot_open = -1.0
var press_target = -1.0
var swing_at = -1.0
var swing_mark = 0
var swing_from = Vector2.ZERO
var anchor_impact = Vector2.ZERO
var hit_delay = 0.0
var resolved = false
var return_shots: Array[Dictionary] = []
var score_log: Array[Dictionary] = []
var grade_time = -99.0
var grade_value = 0
var miss_count = 0
var tap_time = -99.0
var charge_pulse = -99.0
var impacted = Vector2.ZERO
var impact_time = -99.0
var impact_world = 0.0
var enemy_impact = Vector2.ZERO
var enemy_impact_world = 0.0
var enemy_impact_time = -99.0
var bird_point = Vector2.ZERO
var last_rest = Vector2.ZERO
var clip = "Voo"
var clip_frame = 0
var cast_start = -1.0
var cast_launch = false
var cast_jump_time = -1.0
var pad_world = 0.0
var pad_start_world = 0.0
var pad_position = Vector2.ZERO
var hook = Vector2.ZERO
var ankle = Vector2.ZERO
var draw_pad = false
var line_live = false
var pad_w = 250.0
var sky_entered = -1.0
var in_orbit_at = -1.0
var traveling = false

func bind(g, nest: int) -> void:
	game = g
	slot_index = nest
	var folder := Assets.BASE + "lastro"
	r = g.runner
	action_meta = JSON.parse_string(FileAccess.get_file_as_string(folder+"/Lastro_Poderes.json"))
	flight = JSON.parse_string(FileAccess.get_file_as_string(folder+"/Lastro_Voo.json"))
	flight.frames = flight.frame_count
	atlas.Voo = read_texture(folder+"/"+flight.texture)
	for name in action_meta.clips: atlas[name] = read_texture(folder+"/"+action_meta.clips[name].texture)
	var offset: Array = action_meta.rebote_impacto_relativo_px
	anchor_impact = Vector2(offset[0],offset[1])*float(action_meta.world_scale)
	hit_delay = float(action_meta.rebote_impacto_quadro-action_meta.rebote_antecipacao_quadros)/float(action_meta.fps)
	anchor_tex = read_texture(folder+"/Lastro_Ancora.webp.bin")
	sky_view.warm()
	pad_tex = sky_view.sprites.pad
	game.foreground_canvas.add_child(self)
	ui = Node2D.new()
	ui.z_index = 5
	game.add_child(ui)
	ui.draw.connect(paint_hud)
	last_rest = resting_point()
	bird_point = last_rest

func read_texture(path: String) -> Texture2D:
	return Assets.texture(path)


func close() -> void:
	restore_sky_visual()
	if is_instance_valid(ui):
		ui.hide()
		ui.queue_free()
	hide()
	queue_free()


func restore_sky_visual() -> void:
	if prior_sky_visual != null:
		if r.sky.visual == sky_view:
			r.sky.visual = prior_sky_visual
		prior_sky_visual = null


func warm_tick(dt: float) -> void:
	remaining = maxf(0,remaining-dt)

func leader() -> Dictionary:
	var index: int = r.leader_index()
	if index<0:return {}
	return r.members[index]

func resting_point() -> Vector2:
	var lead = leader()
	if lead.is_empty():return last_rest
	var offset = Vector2(-48-83*slot_index,-169-41*slot_index)
	if r.sky.active: offset = Vector2(-64,-132)
	var p: Vector2 = Vector2(lead.x,lead.y)+offset
	var ceiling: Vector2 = game.foreground_canvas.to_local(game.to_global(Vector2(0,160)))
	p.y = maxf(ceiling.y + 40.0,p.y)
	return p

func eligible() -> bool:
	return not r.dead and not r.space.active and not r.sky.active and not r.sewer.active and not r.sky.pending and not r.sewer.encounter.pending and not r.bird_route_blocked and cast_start<0 and uses<MAX_TRIPS

func attack_active() -> bool:
	return not bullet.is_empty() and swing_at<0 and not bullet.taken and now<press_target+GOOD_WINDOW

func find_shot() -> void:
	if not eligible() or not bullet.is_empty() or swing_at>=0:return
	var lead = leader()
	if lead.is_empty():return
	var earliest = INF
	if seen_shots.size() >= 64:
		for id in seen_shots.keys():
			if id < r.next_entity_id - 64:seen_shots.erase(id)
	for shot in r.entities:
		if shot.kind!="bullet" or shot.taken or float(shot.vx)>=0 or seen_shots.has(shot.id):continue
		if str(shot.get("shot_mode",""))=="rocket":continue
		var closing = r.speed-float(shot.vx)
		var eta = (float(shot.x)-float(lead.x)-34)/closing
		var projected_y = float(shot.y)+eta*float(shot.vy)
		if eta<.25 or eta>.76 or projected_y<float(lead.y)-106 or projected_y>float(lead.y)-1:continue
		if eta>=earliest:continue
		earliest = eta
		bullet = shot
		current_shooter = {}
		for soldier in r.entities:
			if soldier.kind == "soldier" and not soldier.taken and float(soldier.x) > float(shot.x):
				if current_shooter.is_empty() or float(soldier.x) < float(current_shooter.x):
					current_shooter = soldier
		press_target = now+(float(shot.x)-float(lead.x)-REBOUND_LEAD)/closing
	if bullet.is_empty():return
	seen_shots[bullet.id] = true
	shot_open = now
	game.sound.play("power_warning",-24)

func press_at(point: Vector2) -> bool:
	if attack_active() and point.distance_to(press_point()) < 71.0:
		press_rebound()
		return true
	if eligible() and remaining <= 0.0 and ready_button().has_point(point):
		press_launch()
		return true
	return false


func ready_button() -> Rect2:
	var rect: Rect2 = game.full_rect()
	return Rect2(rect.end - Vector2(342,243),Vector2(291,58))


func press_point() -> Vector2:
	return ready_button().get_center() + Vector2(65,-13)


func jump_assist() -> bool:
	return cast_jump_time >= 0 and not r.sky.active and now - cast_jump_time < .29


func press_rebound() -> void:
	var error = absf(now-press_target)
	var lead = leader()
	var eta = (float(bullet.x)-float(lead.x)-35)/(r.speed-float(bullet.vx))
	swing_mark = 0 if error>GOOD_WINDOW or eta<hit_delay+.012 else 5 if error<=PERFECT_WINDOW else 3
	tap_time = now
	swing_at = now
	swing_from = bird_point
	resolved = false
	if swing_mark==0:game.sound.play("creeper_wing",-20)

func press_launch() -> void:
	if not eligible() or remaining > 0.0:
		return
	var lead = leader()
	if lead.is_empty():return
	cast_start = now
	cast_launch = false
	cast_jump_time = -1.0
	sky_entered = -1.0
	in_orbit_at = -1.0
	pad_start_world = r.world_px+float(lead.x)+635
	pad_world = pad_start_world
	hook = bird_point+Vector2(-19,38)
	game.sound.play("space_energy",-14)
	tap_time = now

func rebound_hit() -> void:
	resolved = true
	grade_value = swing_mark
	grade_time = now
	if swing_mark==0 or bullet.taken:
		grade_value = 0
		miss_count += 1
		return
	remaining = maxf(0,remaining-float(swing_mark))
	impact_time = now
	impact_world = r.world_px
	impacted = Vector2(bullet.x,bullet.y)
	charge_pulse = now
	score_log.append({"at":now,"seconds":swing_mark,"remaining":remaining})
	var shot = bullet
	var shooter = current_shooter
	shot.vx = maxf(1180,r.speed+850)
	if not shooter.is_empty():
		var travel = maxf(.25,(float(shooter.x)-float(shot.x))/(float(shot.vx)-float(shooter.vx)))
		shot.vy = (float(shooter.y)-72-float(shot.y))/travel
	else:
		shot.vy = -20
	shot.previous_x = shot.x
	shot.previous_y = shot.y
	return_shots.append({"bullet":shot,"soldier":shooter,"at":now})
	game.sound.play("guard",-9)
	if swing_mark==5:game.sound.play("perfect",-15)
	game.effects.spark(impacted,GOLD,12 if swing_mark==3 else 19)
	game.effects.ring(impacted,MINT if swing_mark==5 else GOLD)

func check_returns() -> void:
	for i in range(return_shots.size()-1,-1,-1):
		var record: Dictionary = return_shots[i]
		var shot: Dictionary = record.bullet
		var soldier: Dictionary = record.soldier
		if shot.taken or now-float(record.at)>1.9:
			return_shots.remove_at(i)
			continue
		if soldier.is_empty() or soldier.taken or float(shot.x)<float(soldier.x)-25:continue
		enemy_impact_time = now
		enemy_impact_world = r.world_px
		enemy_impact = Vector2(shot.x,shot.y)
		shot.taken = true
		soldier.state = "retreat"
		soldier.vx = r.speed+220
		game.effects.spark(enemy_impact,GOLD,10)
		game.sound.play("metal_push",-19)
		return_shots.remove_at(i)

func cast_tick() -> void:
	var lead = leader()
	if lead.is_empty():return
	var age = now-cast_start
	var actual_pad = float(lead.x)+235
	if not cast_launch:
		var pull = smoothstep(.59,1.17,age)
		pad_world = lerpf(pad_start_world,r.world_px+actual_pad,pull)
		if age>=1.23:
			cast_launch = true
			r.sky.pending = true
			r.sky.pad_world = pad_world
			cast_jump_time = now
			r.jump()
	if cast_launch and not r.sky.active and r.world_px + float(lead.x) > pad_world + 176.0:
		if r.sky.pending and is_equal_approx(r.sky.pad_world, pad_world):
			r.sky.pending = false
		cast_start = -1.0
		cast_jump_time = -1.0
		return
	if r.sky.active and sky_entered<0:
		sky_entered = now
		prior_sky_visual = r.sky.visual
		r.sky.visual = sky_view
		uses += 1
		r.events.append({"type":"lastro_launch","bird":"lastro","apex":TRIP_APEX})
		pad_world = r.sky.pad_world
		impact_time = now
		impact_world = r.world_px
		impacted = Vector2(pad_world-r.world_px,r.FLOOR-60)
		game.effects.ring(impacted,MINT)
		# Lastro's spring is an amplified launch on the regular vertical route.
		var velocity = sqrt(2.0*r.sky.GRAVITY*maxf(0,TRIP_APEX-r.sky.altitude))
		r.sky.boost(r,velocity)
		traveling = true
		cast_start = -1.0

func step(dt: float) -> void:
	now += dt
	if traveling and not r.sky.active:
		traveling = false
		restore_sky_visual()
		cast_jump_time = -1.0
		sky_entered = -1.0
		in_orbit_at = -1.0
		remaining = SECOND_CHARGE
		last_ready = -1
	if eligible() and remaining>0:remaining = maxf(0,remaining-dt)
	if eligible() and remaining<=0 and last_ready<0:
		last_ready = now
		game.sound.play("space_energy",-14)
		game.effects.spark(resting_point(),MINT,10)
	if traveling and r.sky.altitude>=SKY_ORBIT.SPACE_FULL and in_orbit_at<0:in_orbit_at = now
	check_returns()
	if cast_start>=0:
		cast_tick()
	elif swing_at>=0:
		var live = now-swing_at
		if live>=hit_delay and not resolved:rebound_hit()
		if live>=float(action_meta.clips.Rebote.frames-action_meta.rebote_antecipacao_quadros)/float(action_meta.fps):
			swing_at = -1
			bullet = {}
	elif not bullet.is_empty() and (bullet.taken or now>press_target+GOOD_WINDOW):
		grade_value = 0
		grade_time = now
		miss_count += 1
		bullet = {}
	find_shot()

func update_art(dt: float) -> void:
	var destination = resting_point()
	last_rest = last_rest.lerp(destination,1-exp(-9*dt))
	if r.sky.active:last_rest.y = destination.y
	bird_point = last_rest
	clip = "Voo"
	clip_frame = floori((now+flight_offset)*float(flight.fps))%int(flight.frames)
	draw_pad = false
	line_live = false
	if cast_start>=0 and not r.sky.active:
		var age = now-cast_start
		var lead = leader()
		var tug = smoothstep(.51,.78,age)*(1-smoothstep(1.12,1.59,age))
		var forward = smoothstep(.09,.39,age)*(1-smoothstep(.48,.77,age))
		bird_point += Vector2(71*forward-36*tug,18*tug-16*forward)
		clip = "Pescada"
		clip_frame = mini(47,floori(age*30))
		var x = pad_world-r.world_px
		pad_position = Vector2(x,r.ground_y(x))
		draw_pad = not lead.is_empty()
		ankle = bird_point+Vector2(-16,37)
		var throw = smoothstep(.18,.59,age)
		hook = ankle.lerp(pad_position+Vector2(-82,-41),throw)+Vector2(0,-76*sin(PI*throw))
		line_live = age<1.71
	elif r.sky.active and sky_entered>=0 and now-sky_entered<1.8:
		clip = "Decolagem"
		clip_frame = clampi(floori((now-sky_entered)*30),0,53)
		bird_point += Vector2(18,42)*(1-smoothstep(.2,1.2,now-sky_entered))
		if r.sky.active:
			var x = pad_world-r.world_px
			pad_position = Vector2(x,r.ground_y(x))
			draw_pad = true
	elif swing_at>=0:
		var time = now-swing_at
		clip = "Rebote"
		clip_frame = mini(int(action_meta.clips.Rebote.frames)-1,int(action_meta.rebote_antecipacao_quadros)+floori(time*30+.0001))
		var target = last_rest+Vector2(88,42)
		if swing_mark>0 and not resolved and not bullet.is_empty():
			var dt_hit = maxf(0,hit_delay-time)
			target = Vector2(float(bullet.x)+(float(bullet.vx)-r.speed)*dt_hit,float(bullet.y)+float(bullet.vy)*dt_hit)-anchor_impact
		elif swing_mark>0 and resolved:
			target = impacted-Vector2(r.world_px-impact_world,0)-anchor_impact
		if time<=hit_delay:
			bird_point = swing_from.lerp(target,smoothstep(0,hit_delay,time))
		else:
			bird_point = target.lerp(last_rest,smoothstep(hit_delay+.035,.64,time))
	elif attack_active():
		clip = "Rebote"
		var anticipation = smoothstep(shot_open,press_target,now)
		clip_frame = mini(int(action_meta.rebote_antecipacao_quadros),floori(10*anticipation))
		bird_point += Vector2(21,13)*anticipation
	queue_redraw()
	ui.queue_redraw()

func _draw() -> void:
	if not is_instance_valid(game):return
	if draw_pad:paint_pad()
	if line_live:paint_chain()
	for shot_record in return_shots:
		var shot: Dictionary = shot_record.bullet
		draw_line(Vector2(shot.x-31,shot.y),Vector2(shot.x,shot.y),Color(.35,.86,.99,.8),2.7,true)
		draw_circle(Vector2(shot.x,shot.y),3.7,IVORY)
	var dt = now-impact_time
	if dt>=0 and dt<.45:
		var at = impacted-Vector2(r.world_px-impact_world,0)
		var alpha = 1-smoothstep(.02,.45,dt)
		if alpha>0:
			draw_arc(at,9+dt*105,0,TAU,40,Color(MINT,alpha*.87),3.3,true)
			for k in range(8):
				var d = Vector2.RIGHT.rotated(k*TAU/8+.15)
				draw_line(at+d*(8+dt*93),at+d*(21+dt*112),Color(GOLD,alpha),2.3,true)
	if swing_at>=0 and now-swing_at<hit_delay+.18 and now-swing_at>hit_delay-.02:
		var p = bird_point+anchor_impact
		var a = clampf(1-(now-swing_at-hit_delay)/.18,0,1)
		draw_arc(p+Vector2(-24,-11),33,PI*.05,PI*.64,17,Color(GOLD,a*.67),3.4,true)
		draw_arc(p+Vector2(-29,-12),44,PI*.05,PI*.73,22,Color(MINT,a*.36),2.2,true)
	var hit_age = now-enemy_impact_time
	if hit_age>=0 and hit_age<.31:
		var p = enemy_impact-Vector2(r.world_px-enemy_impact_world,0)
		draw_circle(p,13+hit_age*37,Color(GOLD,(1-hit_age/.31)*.33))
	paint_bird()

func paint_pad() -> void:
	var lower = pad_position
	var squeeze = 0.0
	if r.sky.active and sky_entered>=0:squeeze = 29*bump(0,.085,.24,now-sky_entered)
	elif cast_jump_time>=0:squeeze = 4*sin((now-cast_jump_time)*20)
	elif cast_start>=0:squeeze = 5*sin((now-cast_start)*24)*smoothstep(.59,1.16,now-cast_start)
	var h = 104-squeeze
	draw_set_transform(lower,0,Vector2(1,.12))
	draw_circle(Vector2(0,6),113,Color(.045,.027,.06,.45))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(pad_tex,Rect2(lower+Vector2(-pad_w*.5,-h+10),Vector2(pad_w,h)),false)

func bump(a: float,b: float,c: float,v: float) -> float:
	return smoothstep(a,b,v)*(1-smoothstep(b,c,v))

func paint_chain() -> void:
	var length = ankle.distance_to(hook)
	if length>7:
		var count = clampi(ceili(length/13),3,65)
		var delta = hook-ankle
		var direction = delta.angle()
		var sag = minf(34, length*.105)
		for i in range(count+1):
			var u = float(i)/count
			var p = ankle.lerp(hook,u)+Vector2(0,sin(u*PI)*sag)
			draw_set_transform(p,direction+.1*sin(i*1.7),Vector2.ONE)
			var points = PackedVector2Array([Vector2(-6,-1),Vector2(-4,-3),Vector2(4,-3),Vector2(6,0),Vector2(4,3),Vector2(-4,3),Vector2(-6,-1)])
			draw_polyline(points,Color("38262f"),3,true)
			draw_polyline(points,Color("bb8762") if i%2==0 else Color("e2aa72"),1.2,true)
		draw_set_transform(Vector2.ZERO)
	var angle = lerpf(-.58,.38,smoothstep(.17,.6,now-cast_start))
	draw_set_transform(hook,angle,Vector2.ONE)
	var box = Vector2(anchor_tex.get_size())*.30
	draw_texture_rect(anchor_tex,Rect2(-box*Vector2(.77,.27),box),false)
	draw_set_transform(Vector2.ZERO)

func paint_bird() -> void:
	var cell: Vector2
	var centre: Vector2
	var columns: int
	var scale_value: float
	if clip=="Voo":
		cell = Vector2(flight.frame_width,flight.frame_height)
		centre = Vector2(flight.pivot_px[0],flight.pivot_px[1])
		columns = int(flight.columns)
		scale_value = float(flight.world_scale_preview)
	else:
		cell = Vector2(action_meta.frame_size[0],action_meta.frame_size[1])
		centre = Vector2(action_meta.pivot_px[0],action_meta.pivot_px[1])
		columns = int(action_meta.clips[clip].columns)
		scale_value = float(action_meta.world_scale)
	var tile = Vector2(clip_frame%columns,floori(float(clip_frame)/columns))*cell
	draw_texture_rect_region(atlas[clip],Rect2(bird_point-centre*scale_value,cell*scale_value),Rect2(tile,cell))

func box(canvas: Node2D,rect: Rect2, fill: Color,edge: Color, radius: int = 12) -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(radius)
	canvas.draw_style_box(style,rect)

func words(canvas: Node2D,value: String,p: Vector2,size: int,color: Color,centered := false) -> void:
	var font = ThemeDB.fallback_font
	var off = font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5 if centered else 0.0
	p.x -= off
	canvas.draw_string_outline(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color(.09,.048,.115,.9))
	canvas.draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func anchor_icon(canvas: Node2D,p: Vector2,c: Color) -> void:
	canvas.draw_circle(p+Vector2(0,-17),5,c,false,2.5,true)
	canvas.draw_line(p+Vector2(0,-12),p+Vector2(0,17),c,3.3,true)
	canvas.draw_line(p+Vector2(-8,-5),p+Vector2(8,-5),c,2.8,true)
	canvas.draw_arc(p+Vector2(0,3),14,.02,PI-.02,23,c,3.0,true)
	for d in [-1,1]:
		var point = p+Vector2(d*14,3)
		canvas.draw_colored_polygon(PackedVector2Array([point+Vector2(d*5,2),point+Vector2(0,-5),point+Vector2(-d*6,3)]),c)

func paint_hud() -> void:
	if game.screen != "run" or r.sky.active or r.space.active or r.sewer.active or game.intro_left > 0.0:return
	var view: Rect2 = game.full_rect()
	var charge_panel := Rect2(Vector2(view.end.x-212.0,view.position.y+95.0),Vector2(150,36))
	var ready = remaining<=0 and eligible()
	var cap = FIRST_CHARGE if uses==0 else SECOND_CHARGE
	var pulse = 1-smoothstep(0,.55,now-charge_pulse)
	var edge = MINT if ready else GOLD.lerp(MINT,pulse)
	box(ui,charge_panel,Color(.105,.062,.135,.91),Color(edge,.78),11)
	var symbol = charge_panel.position+Vector2(23,18)
	ui.draw_set_transform(symbol,0,Vector2.ONE*.56)
	anchor_icon(ui,Vector2.ZERO,edge)
	ui.draw_set_transform(Vector2.ZERO)
	var bar = Rect2(charge_panel.position+Vector2(44,17),Vector2(68,5))
	ui.draw_rect(bar,Color("493451"))
	ui.draw_rect(Rect2(bar.position,Vector2(bar.size.x*clampf(1-remaining/cap,0,1),bar.size.y)),edge)
	for i in range(MAX_TRIPS):
		var dot = charge_panel.position+Vector2(125+11*i,19)
		var available = i<MAX_TRIPS-uses
		ui.draw_circle(dot,3.45,edge if available else Color(edge,.28),available,-1.0 if available else 1.2,true)
	if attack_active():
		var timing = absf(now-press_target)
		var color = MINT if timing<PERFECT_WINDOW else GOLD if timing<GOOD_WINDOW else Color("cfb1de")
		var until = (press_target-now)/maxf(.2,press_target-shot_open)
		var radius = 34+clampf(until,-.22,1)*27
		ui.draw_circle(press_point(),37,Color(INK,.91))
		ui.draw_arc(press_point(),34,0,TAU,48,Color(color,.53),2,true)
		ui.draw_arc(press_point(),radius,0,TAU,52,Color(color,.99),3.6,true)
		anchor_icon(ui,press_point(),color)
	elif now-grade_time<.88 and grade_value>0:
		var age = now-grade_time
		var opacity = 1-smoothstep(.48,.88,age)
		var tint = MINT if grade_value==5 else GOLD
		words(ui,"−%d s" % grade_value,press_point()+Vector2(0,9-29*age),33,Color(tint,opacity),true)
	elif ready:
		var rect = ready_button()
		box(ui,rect,Color(.075,.19,.21,.95),MINT,15)
		anchor_icon(ui,rect.position+Vector2(34,31),MINT)
		words(ui,"Que tal ir ao espaço?",rect.position+Vector2(60,40),23,IVORY)
	if now-tap_time<.20:
		var progress = (now-tap_time)/.20
		var center = ready_button().get_center() if cast_start>=0 else press_point()
		ui.draw_arc(center,21+progress*29,0,TAU,40,Color(IVORY,(1-progress)*.76),2.5,true)
