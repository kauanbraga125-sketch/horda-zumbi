extends Node2D

enum Mode {FLY, FALL, LAND, SIT, AWAY}

const MAX_BALLOONS = 4
const DOUBLE_TAP = 0.33
const LAND_SETTLE = 0.41
const COLORS = [Color("ff8b75"), Color("ffca73"), Color("dab0ef"), Color("80e5d6")]
const Assets = preload("special_bird_art.gd")
const Bonus = preload("dimitri_bonus.gd")
const REVEAL_HANDOFF = 0.80
const CLAIM_AT = 1.12

var game
var slot_index := 0
var directory: String
var stock_order: Array[String] = []
var r
var data: Dictionary
var textures: Dictionary = {}
var animations: Dictionary = {}
var shade_order: Array[int] = []
var balloons = MAX_BALLOONS
var mode = Mode.FLY
var now = 0.0
var entered = 0.0
var flight_begin = 0.0
var first_tap = -99.0
var press_time = -99.0
var activation_at = -99.0
var activation_count = 0
var has_released = false
var position_world_relative = Vector2.ZERO
var absolute_x = 0.0
var horizontal_speed = 0.0
var fall_speed = 0.0
var launches: Array[Dictionary] = []
var bursts: Array[Dictionary] = []
var bonuses = Bonus.new()
var complete_at = -99.0
var complete_point = Vector2.ZERO
var travel_seconds = 1.0

func bind(host, nest: int) -> void:
	game = host
	r = host.runner
	slot_index = nest
	directory = Assets.BASE + "dimitri"
	data = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join("Dimitri_Voo.json")))
	animations.merge(data.clips)
	animations.merge(data.projectiles)
	animations.merge(data.fx)
	for color in data.release_order:
		shade_order.append(data.balloons.colors.find(color))
	travel_seconds = float(data.balloons.travel_seconds)
	game.foreground_canvas.add_child(self)
	reset_for_new_run()
	warm_balloon()


func stock(id: String) -> Texture2D:
	if not textures.has(id):
		textures[id] = Assets.texture(directory.path_join(animations[id].texture))
	stock_order.erase(id)
	stock_order.append(id)
	while stock_order.size() > 7:
		textures.erase(stock_order.pop_front())
	return textures[id]


func warm_balloon() -> void:
	if balloons <= 0:
		return
	for action in ["Voo_","Toque_","Ativa_"]:
		stock(action + str(balloons))


func reset_for_new_run() -> void:
	r = game.runner
	bonuses.reset(int(r.run_seed))
	complete_at = -99.0
	mode = Mode.FLY
	balloons = MAX_BALLOONS
	first_tap = -99.0
	press_time = -99.0
	activation_at = -99.0
	activation_count = 0
	has_released = false
	flight_begin = now
	entered = now
	position_world_relative = follow_point()
	launches.clear()
	bursts.clear()
	queue_redraw()

func follow_point() -> Vector2:
	var lead: int = r.leader_index()
	if lead < 0:
		return position_world_relative
	var member: Dictionary = r.members[lead]
	var point := Vector2(member.x,member.y)+Vector2(-53-88*slot_index,-158-32*slot_index+(MAX_BALLOONS-balloons)*5)
	var ceiling := world_y_for_ui(267)
	point.x -= minf(34.0,maxf(0.0,ceiling-point.y)*.26)
	point.y = maxf(point.y,ceiling)
	return point

func world_y_for_ui(y: float) -> float:
	var view: Rect2 = game.full_rect()
	return (game.world_canvas.transform.affine_inverse()*Vector2(0,view.position.y+y)).y

func press_at(point: Vector2) -> bool:
	if mode != Mode.FLY or balloons <= 0 or r.dead or activating():
		return false
	if r.sky.active or r.space.active or r.sewer.active:
		return false
	var center: Vector2 = game.foreground_canvas.to_global(position_world_relative)
	if game.to_local(center).distance_to(point) > 67:
		return false
	var interval: float = now - first_tap
	if interval > DOUBLE_TAP:
		first_tap = now
		press_time = now
		return true
	activation_at = now + maxf(0.0, float(data.activation.tap_focus_frame)/float(data.fps) - interval)
	activation_count = balloons
	has_released = false
	first_tap = -99.0
	return true


func activating() -> bool:
	return activation_count > 0 and now - activation_at < float(data.activation.frames)/float(data.fps)

func release_balloon() -> void:
	has_released = true
	var color = shade_order[MAX_BALLOONS-balloons]
	var launch_offset: Array = data.balloons.launch_offsets_px[color]
	var origin = position_world_relative + Vector2(launch_offset[0], launch_offset[1])*float(data.world_scale)
	origin.x += r.world_px
	var target = position_world_relative + Vector2(r.world_px + r.speed*travel_seconds + 336, -10)
	launches.append({"origin":origin, "target":target, "at":now, "color":color,
		"scroll":float(r.speed)*travel_seconds, "last":balloons == 1})
	balloons -= 1
	game.sound.play("creeper_wing", -27)
	if balloons > 0:
		warm_balloon()
		return
	mode = Mode.FALL
	entered = now
	absolute_x = position_world_relative.x + r.world_px
	horizontal_speed = r.speed*1.09
	fall_speed = -65.0

func tick(dt: float) -> void:
	now += dt
	if mode == Mode.FLY and activating() and not has_released \
			and now - activation_at + .00001 >= float(data.activation.release_frame)/float(data.fps):
		release_balloon()
	match mode:
		Mode.FLY:
			position_world_relative = position_world_relative.lerp(follow_point(), 1.0-exp(-dt*8.0))
		Mode.FALL:
			horizontal_speed = move_toward(horizontal_speed, 0.0, r.speed*dt*.51)
			absolute_x += horizontal_speed*dt
			fall_speed += 731.0*dt
			position_world_relative.x = absolute_x - r.world_px
			position_world_relative.y += fall_speed*dt
			var surface = r.ground_y(position_world_relative.x)
			if position_world_relative.y >= surface-24:
				position_world_relative.y = surface
				mode = Mode.LAND
				entered = now
				game.sound.play("heavy_land", -29)
		Mode.LAND, Mode.SIT:
			position_world_relative.x = absolute_x - r.world_px
			position_world_relative.y = r.ground_y(position_world_relative.x)
			if mode == Mode.LAND and now-entered >= LAND_SETTLE:
				mode = Mode.SIT
				entered = now
			if game.world_to_ui(position_world_relative).x < -96:
				mode = Mode.AWAY
		Mode.AWAY:
			pass
	for i in range(launches.size()-1, -1, -1):
		var entry = launches[i]
		if now - float(entry.at) + .00001 < travel_seconds:
			continue
		var reward: int = bonuses.draw_reward()
		bursts.append({"point":entry.target, "at":now, "color":entry.color, "reward":reward})
		game.sound.play("glass_break", -25)
		if bool(entry.last):
			complete_at = now
			complete_point = finish_center()
		launches.remove_at(i)
	for i in range(bursts.size()-1, -1, -1):
		if now - float(bursts[i].at) >= CLAIM_AT:
			bonuses.pending.append(int(bursts[i].reward))
			bursts.remove_at(i)
	bonuses.expire_and_claim(r)
	for reward in bonuses.applied:
		r.events.append({"type":"dimitri_reward","bird":"dimitri","reward":reward.selection})
	bonuses.applied.clear()
	queue_redraw()

func finish_center() -> Vector2:
	var lead: int = r.leader_index()
	var view: Rect2 = game.full_rect()
	if lead < 0:
		return view.position+Vector2(316,288)
	var m: Dictionary = r.members[lead]
	var p: Vector2 = game.world_to_ui(Vector2(m.x,m.y))
	return Vector2(clampf(p.x-37,view.position.x+206,view.end.x-225),view.position.y+288)

func paint_frame(id: String, point: Vector2, seconds: float) -> void:
	var spec: Dictionary = animations[id]
	var frame = maxi(0, floori(seconds*float(data.fps)+.0001))
	frame = posmod(frame, int(spec.frames)) if spec.loop else mini(int(spec.frames)-1, frame)
	var size = Vector2(spec.frame_size[0],spec.frame_size[1])
	var anchor = Vector2(spec.pivot_px[0], spec.pivot_px[1])
	var tile = Vector2(frame%int(spec.columns), floori(float(frame)/int(spec.columns)))*size
	var scale_value = float(spec.world_scale)
	var texture := stock(id)
	if texture == null:
		return
	draw_texture_rect_region(texture, Rect2(point-anchor*scale_value, size*scale_value),
		Rect2(tile, size))

func throw_point(entry: Dictionary, progress: float) -> Vector2:
	var p = clampf(progress, 0.0, 1.0)
	var from: Vector2 = entry.origin
	var destination: Vector2 = entry.target
	var drift = float(entry.scroll)
	var thrust = 1.0 - pow(1.0-p, 1.48)
	var arc = -46.0*sin(PI*p) + 7.5*sin(3.0*PI*p)*(1.0-p)
	var coordinates = Vector2(from.x+drift*p+(destination.x-from.x-drift)*thrust,
		lerpf(from.y,destination.y,p)+arc)
	return coordinates - Vector2(r.world_px,0)

func paint_throw(entry: Dictionary) -> void:
	var age = now - float(entry.at)
	var p = clampf(age/travel_seconds, 0.0, 1.0)
	var point = throw_point(entry,p)
	var tint = COLORS[int(entry.color)]
	for k in range(5):
		var q = p - .042*float(k+1)
		if q <= 0.0:
			break
		var ghost = throw_point(entry,q) + Vector2(-12-2*k,4-4*k)
		var strength = (.58-.093*k)*sin(PI*.96*p)
		draw_line(ghost, ghost+Vector2(-14-2*k,2+1.4*k), Color(tint,strength), 1.95, true)
		if k%2 == 0:
			draw_circle(ghost+Vector2(-8,5), 1.9-.25*k, Color(1,.93,.70,strength), true, -1, true)
	var name = str(data.balloons.colors[int(entry.color)])
	paint_frame("Lanca_"+name, point, age)

func paint_burst(entry: Dictionary) -> void:
	var elapsed = now-float(entry.at)
	var point: Vector2 = entry.point-Vector2(r.world_px,0)
	var name = str(data.balloons.colors[int(entry.color)])
	var effect = "Estouro_"+name
	if elapsed < float(animations[effect].frames)/float(data.fps):
		paint_frame(effect,point,elapsed)
	paint_reward(Bonus.REWARDS[int(entry.reward)],point,elapsed)

func paint_reward(reward: Dictionary, origin: Vector2, elapsed: float) -> void:
	var reveal = smoothstep(.07,.20,elapsed)
	if reveal <= 0.0:
		return
	var lift = smoothstep(.08,.33,elapsed)
	var travel = smoothstep(REVEAL_HANDOFF,CLAIM_AT,elapsed)
	var fade = reveal*(1.0-smoothstep(.936,CLAIM_AT,elapsed))
	var center = origin+Vector2(0,-17-28*lift+3.4*sin(10.0*elapsed)*lift)
	center.y = maxf(center.y,world_y_for_ui(205))
	var lead: int = r.leader_index()
	if lead >= 0:
		var member: Dictionary = r.members[lead]
		center = center.lerp(Vector2(member.x,member.y-67),travel)
		center.y -= 22*sin(PI*travel)
	var bounce = 1.0+.19*sin(PI*lift)
	var scale_value = (.64+.36*reveal)*(1.0-.41*travel)*bounce
	var radius = 25.0*scale_value
	var tint: Color = reward.color
	draw_circle(center,radius+5,Color(tint,fade*.15),true,-1,true)
	draw_circle(center,radius,Color(.12,.065,.18,.89*fade),true,-1,true)
	draw_arc(center,radius,0,TAU,42,Color(tint,.84*fade),2.5,true)
	draw_arc(center,radius+4.5,1.4+3*elapsed,4.2+3*elapsed,24,Color(tint,fade*.4),1.6,true)
	if reward.has("kind"):
		var kind: int = reward.kind
		game.actor.paint(self,kind,center+Vector2(0,22*scale_value),48*scale_value,
			fposmod(elapsed*1.75,1.0),"fly" if kind==3 else "idle",elapsed,0.0,Color(1,1,1,fade))
	elif int(reward.icon) < 6:
		game.hub.polish.draw(self,"objects",int(reward.icon),center,Vector2.ONE*50*scale_value,
			Color(1,1,1,fade),.063*sin(elapsed*9.4))
	else:
		game.scenery.sprite(self,game.art.items[int(reward.icon)-4],center,
			41*scale_value,Color(1,1,1,fade),.063*sin(elapsed*9.4))
	var title_fade = smoothstep(.15,.28,elapsed)*(1.0-smoothstep(.76,.87,elapsed))
	if title_fade <= 0.0:
		return
	var font: Font = game.art.title_font
	var title: String = reward.name
	var width = font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
	var baseline = center+Vector2(-width*.5,radius+20)
	draw_string_outline(font,baseline,title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,5,
		Color(.12,.04,.17,title_fade))
	draw_string(font,baseline,title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,
		Color(Color("fff2cd").lerp(tint,.31),title_fade))

func paint_press() -> void:
	var age = now - press_time
	if age >= 0.0 and age <= .23:
		var t = age/.23
		var point = position_world_relative + Vector2(11,-5-11*t)
		draw_arc(point, 18+18*t, -.77*PI, .79*PI, 37, Color(1,.84,.51,.81*(1-t)), 1.7, true)
		for k in range(4):
			var v = Vector2.RIGHT.rotated(.65+TAU*k/4.0)*(19+12*t)
			draw_circle(point+v, 2.5*(1-t)+.65, Color(1,.92,.72,(1-t)*.85), true, -1, true)
	var hit = now-activation_at-float(data.activation.release_frame)/float(data.fps)
	if hit < -.075 or hit > .23:
		return
	var strength = smoothstep(-.075,-.015,hit)*(1.0-smoothstep(.04,.23,hit))
	var t = clampf((hit+.075)/.305,0.0,1.0)
	var strike = position_world_relative + Vector2(28+14*t,-24-6*t)
	draw_arc(strike,18+12*t,-1.04*PI,-.20*PI+t*.65,29,
		Color(1,.85,.41,.96*strength),3.9,true)
	draw_arc(strike+Vector2(4,-3),24+15*t,-.90*PI,-.15*PI+t*.53,29,
		Color(.80,.97,1.0,.76*strength),1.85,true)
	for k in range(5):
		var v = Vector2.RIGHT.rotated(-.37-.27*k)*(15+37*t+3*k)
		draw_circle(strike+v,2.8*(1-t)+.6,Color(1,.93,.64,strength),true,-1,true)

func _draw() -> void:
	if not is_instance_valid(game):
		return
	for entry in launches:
		paint_throw(entry)
	for entry in bursts:
		paint_burst(entry)
	var p = position_world_relative
	match mode:
		Mode.FLY:
			if activating() and now >= activation_at:
				paint_frame("Ativa_%d" % activation_count,p,now-activation_at)
			elif now - press_time < float(animations["Toque_4"].frames)/float(data.fps):
				paint_frame("Toque_%d" % balloons,p,now-press_time)
			else:
				paint_frame("Voo_%d" % balloons,p,now-flight_begin)
		Mode.FALL:
			paint_frame("Descida",p,now-entered)
		Mode.LAND:
			paint_frame("Pouso",p,(now-entered)*.59/LAND_SETTLE)
			var age = now-entered
			for i in range(7):
				var x = (i-3)*(5+51*age)
				var y = -sin(age*PI/LAND_SETTLE)*(8+(i%3)*4)
				draw_circle(p+Vector2(x,y),maxf(1,5-7*age),Color(.83,.64,.51,.49*(1-age/LAND_SETTLE)))
		Mode.SIT:
			paint_frame("Sentado",p,now-entered)
		Mode.AWAY:
			pass
	if mode in [Mode.FLY,Mode.FALL]:
		paint_press()
	var complete_age = now-complete_at
	var clip: String = data.completion.clip
	if complete_age >= 0 and complete_age < float(animations[clip].frames)/float(data.fps):
		var p_world: Vector2 = game.world_canvas.transform.affine_inverse()*complete_point
		paint_frame(clip,p_world,complete_age)
