extends RefCounted
# Reward data is already saved. This class only presents that immutable report.
const ProgressionArt = preload("res://scripts/progression_art.gd")
const Decor = preload("res://scripts/story_decor.gd")
const SOUL_FLIGHT = 0.72
const FIRST_ARRIVAL = 1.0
const BOARD_PAUSE = 0.76
var presentation = HordeExperimentPresentation.new()
var entered = false
var clock = 0.0
var souls = 0
var old_altar = 0
var landed = 0
var interval = 0.15
var essence_at = 1.8
var report: Dictionary = {}
var reward_coins = 0
var reward_eyes = 0
var reward_level = 0
var reward_clock = -20.0
var full_clock = -20.0
var coin_beat = -1
var glass_played := false
var empty_style: StyleBoxFlat
var filled_style: StyleBoxFlat
var flash_style: StyleBoxFlat
var soul_frames: Array[AtlasTexture] = []
var souls_open := false
var collecting := false
var new_pair := -1
const SOUL_SEQUENCE = [0,1,2,5,3,5,2,1]

func _init() -> void:
	empty_style = cell_style(Color("25172f"), Color("61416f"))
	filled_style = cell_style(Color("16434a"), Color("67decf"))
	flash_style = cell_style(Color("267c83"), Color("c5fff1"))
	var image=Image.new()
	if image.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/results_v110/souls.webp"))==OK:
		var sheet=ImageTexture.create_from_image(image)
		var meta=JSON.parse_string(FileAccess.get_file_as_string("res://assets/art/results_v110/manifest.json"))
		for region in meta.regions:
			var tex=AtlasTexture.new();tex.atlas=sheet;tex.region=Rect2(region[0],region[1],region[2],region[3]);tex.filter_clip=true
			soul_frames.append(tex)

func soul(g, point: Vector2, height: float, time: float, tint: Color = Color.WHITE, animate: bool = true) -> void:
	if soul_frames.is_empty(): g.animated_soul(point,height,time,tint);return
	var phase=fposmod(time*3.1,SOUL_SEQUENCE.size()) if animate else 0.0
	var index=floori(phase);var blend=smoothstep(0.25,0.9,phase-index) if animate else 0.0
	for layer in range(2):
		var weight=1.0-blend if layer==0 else blend
		if weight<0.005: continue
		var texture=soul_frames[SOUL_SEQUENCE[(index+layer)%SOUL_SEQUENCE.size()]]
		var size=texture.get_size()*height/texture.get_height()
		g.paint_target.draw_texture_rect(texture,Rect2(point-size*0.5,size),false,Color(tint,tint.a*weight))

func cell_style(face: Color, edge: Color) -> StyleBoxFlat:
	var box = StyleBoxFlat.new();box.bg_color = face;box.border_color = edge
	box.set_border_width_all(1);box.border_width_bottom = 2;box.set_corner_radius_all(7)
	box.anti_aliasing = true
	return box

func reset() -> void:
	entered = false;clock = 0.0;landed = 0;reward_coins = 0;reward_eyes = 0
	reward_level = 0;reward_clock = -20;full_clock = -20;coin_beat = -1
	glass_played = false
	souls_open = false
	collecting = false
	new_pair = -1
	report.clear();presentation.reset(1,0)

func enter(g) -> void:
	if entered: return
	entered = true;clock = 0.0;landed = 0
	souls = maxi(0,int(g.runner.souls));old_altar = clampi(int(g.run_report.get("old_altar",g.data.altar_souls)),0,99)
	collecting = souls > 0
	souls_open = collecting
	var pairs := int(g.run_report.get("graves", 0))
	new_pair = int(g.data.grave_serial) - pairs + 1 if pairs > 0 else -1
	interval = clampf(4.8/maxf(24.0,float(souls)),0.025,0.15)
	essence_at = clampf(0.9+float(mini(souls,20))*interval*0.4,1.3,2.1)
	report = {"old_level":int(g.data.player_level),"old_progress":int(g.data.level_souls),"points":0,"coins":0,"eyes":0,"bonuses":0,"steps":[],"sources":[]}
	if not g.run_ritual_reports.is_empty():
		report.old_level=int(g.run_ritual_reports[0].old_level);report.old_progress=int(g.run_ritual_reports[0].old_progress)
		for part in g.run_ritual_reports:
			for key in ["points","coins","eyes","bonuses"]: report[key]+=int(part.get(key,0))
			report.steps.append_array(part.get("steps",[]))
			report.sources.append_array(part.get("sources", []))
	presentation.reset(int(report.old_level),float(report.old_progress))
	if int(report.points)>0: presentation.enqueue(report, 1.8, true)
	g.result_time=0

func leave(g, complete := true) -> void:
	souls_open = false
	collecting = false
	g.sound.results_fill(false)
	# The prize room can be visited mid-animation and return to the same report.
	if not entered or not complete: return
	landed=souls;clock=maxf(clock,arrival_at(souls-1)+BOARD_PAUSE+1.0 if souls>0 else 1.0)
	reward_coins=int(report.get("coins",0));reward_eyes=int(report.get("eyes",0));reward_level=int(g.data.player_level) if int(report.get("bonuses",0))>0 else 0
	presentation.reset(int(g.data.player_level),float(g.data.level_souls))
	g.hub.presentation.reset(int(g.data.player_level),float(g.data.level_souls))

func action(g, value: String) -> bool:
	if value == "results_souls":
		souls_open = true
		g.sound.play("ui_confirm", -15)
		return true
	if not souls_open:
		return false
	if value in ["back", "results_souls_close"]:
		g.sound.play("ui_back", -15)
		finish_collection(g, collecting and new_pair >= 0)
		return true
	if value == "graves_open":
		finish_collection(g, true)
		return true
	return true

func finish_collection(g, visit_graves: bool) -> void:
	var focus := new_pair if collecting else -1
	collecting = false
	souls_open = false
	if visit_graves:
		g.hub.open_graves(g, focus)

func arrival_at(index: int) -> float:
	return FIRST_ARRIVAL+index*interval+floori(float(old_altar+index)/100.0)*BOARD_PAUSE

func arrival_count(at: float) -> int:
	# Binary search keeps long runs bounded; only visible flights are drawn.
	var low=0;var high=souls
	while low<high:
		var mid=(low+high)/2
		if arrival_at(mid)<=at: low=mid+1
		else: high=mid
	return low

func update(g, dt: float) -> void:
	if not entered: enter(g)
	var before=clock;clock+=maxf(0,dt);g.result_time=clock
	var previous=landed;landed=arrival_count(clock)
	for i in range(maxi(previous,landed-4),landed):
		# A stalled frame cannot replay a burst of old sound cues.
		if clock-arrival_at(i)<0.14: g.sound.results_soul(i)
		if (old_altar+i+1)%100==0:
			full_clock=arrival_at(i);g.sound.results_one_shot("result_full",1.0,-13)
	if souls_open:
		g.sound.results_fill(false)
		if collecting and clock >= arrival_at(souls - 1) + 1.05:
			finish_collection(g, new_pair >= 0)
		return
	var advance=maxf(0,clock-essence_at)-maxf(0,before-essence_at)
	if advance>0:
		presentation.advance(advance)
		for phase in presentation.transitions:
			if phase.kind == "react":
				full_clock = clock
				glass_played = false
				g.sound.results_one_shot("result_full", 1.08, -14)
			if phase.kind=="award":
				reward_coins+=int(phase.coins);reward_eyes+=int(phase.eyes);reward_level=int(phase.new_level)
				reward_clock=clock;coin_beat=-1;g.sound.results_one_shot("result_reward",1.0,-12)
	var filling=clock>=essence_at and presentation.stage()=="fill"
	g.sound.results_fill(filling,presentation.portion())
	if presentation.stage() == "react" and presentation.portion() >= HordeExperimentVessel.SHATTER_AT and not glass_played:
		glass_played = true
		g.sound.results_one_shot("glass_break", 1.04, -13)
	if presentation.stage()=="award":
		var diamond_prize := int(presentation.current.eyes)
		var beat := mini(9, floori((presentation.elapsed - 0.66) / 0.115))
		if diamond_prize > 0:
			beat = presentation.shown_prize("eyes") - 1
		if beat > coin_beat and beat >= 0 and (int(presentation.current.coins) > 0 or diamond_prize > 0):
			coin_beat = beat
			g.sound.results_one_shot("result_coin", (1.21 if diamond_prize > 0 else 0.96) + beat * 0.022, -19)
	if not presentation.busy() and clock>=essence_at:
		if presentation.shown_level!=int(g.data.player_level) or not is_equal_approx(presentation.shown_xp,float(g.data.level_souls)):
			presentation.reset(int(g.data.player_level),float(g.data.level_souls))

func board_state() -> Dictionary:
	var total=old_altar+landed;var amount=total%100;var clear=0.0
	if landed>0 and amount==0:
		var age=clock-arrival_at(landed-1)
		if age<BOARD_PAUSE:
			amount=100;clear=smoothstep(0.32,BOARD_PAUSE,age)
	return {"amount":amount,"clear":clear,"graves":floori(float(total)/100.0)*2}

static func layout(view: Rect2) -> Dictionary:
	var margin=maxf(26,view.size.x*0.038)
	var left=view.position.x+margin;var width=view.size.x-margin*2
	var stats: Array[Rect2]=[];var gap=10.0;var stat_w=(width-gap*3)/4
	for i in range(4): stats.append(Rect2(left+i*(stat_w+gap),view.position.y+90,stat_w,65))
	var body=Rect2(left,view.position.y+178,width,view.size.y-270)
	var board=Rect2(body.position,Vector2((width-16)*0.414,body.size.y))
	var chamber=Rect2(board.end.x+16,body.position.y,body.end.x-board.end.x-16,body.size.y)
	var altar=Rect2(board.position+Vector2(16,59),Vector2(board.size.x-32,board.size.y-219))
	var vessel=Rect2(chamber.position+Vector2(chamber.size.x*0.49,49),Vector2(chamber.size.x*0.49,chamber.size.y-178))
	var badge=Rect2(chamber.position+Vector2(22,100),Vector2(chamber.size.x*0.45,chamber.size.y*0.36))
	var reward=Rect2(chamber.position+Vector2(18,chamber.size.y-63),Vector2(chamber.size.x-36,49))
	var nav_y=view.end.y-78
	var nav=[Rect2(left,nav_y,minf(225,width*0.22),58),Rect2(view.get_center().x-minf(290,width*0.29)*0.5,nav_y,minf(290,width*0.29),58),Rect2(left+width-minf(300,width*0.31),nav_y-4,minf(300,width*0.31),66)]
	return {"stats":stats,"body":body,"board":board,"chamber":chamber,"altar":altar,"vessel":vessel,"badge":badge,"reward":reward,"nav":nav,"wallet":Rect2(left+width-308,view.position.y+23,308,58)}

static func souls_layout(view: Rect2) -> Dictionary:
	var center := view.get_center()
	var width := minf(view.size.x - 80, 725.0)
	var plate := Rect2(center - Vector2(width * 0.5, 302), Vector2(width, 604))
	var tiles := Rect2(plate.position + Vector2(36, 120), Vector2(plate.size.x - 72, 358))
	var close := Rect2(center.x - 203, plate.end.y - 65, 195, 45)
	return {"plate": plate, "tiles": tiles, "close": close, "graves": Rect2(center.x + 8, close.position.y, 195, 45)}

static func cell_rect(grid: Rect2, index: int) -> Rect2:
	var gap=4.0;var size=(grid.size-Vector2.ONE*gap*9)/10.0
	var start=grid.position+Vector2(index%10,int(index/10))*(size+Vector2.ONE*gap)
	var end=start+size
	start=Vector2(ceilf(start.x),ceilf(start.y));end=Vector2(floorf(end.x),floorf(end.y))
	return Rect2(start,end-start)

static func remaining_graves(data: Dictionary) -> int:
	var result=0
	for pair in data.graves:
		for claimed in pair.claimed:
			if not claimed: result+=1
	return result

func paint(g) -> void:
	if not entered: enter(g)
	var d=layout(g.full_rect());var view: Rect2=g.full_rect()
	g.home_menu.backdrop(g,view)
	g.paint_target.draw_rect(view,Color(0.035,0.012,0.065,0.19))
	g.home_menu.label(g,"A NOITE TERMINOU",Vector2(d.body.position.x,view.position.y+59),40,g.GOLD,false,d.body.size.x-335,true,4)
	g.hub.wallet(g,d.wallet)
	stats(g,d.stats)
	framed(g,d.board,"ALTAR DE ALMAS",29)
	framed(g,d.chamber,"AMPOLA DE ESSÊNCIA",25)
	altar_board(g, d)
	chamber(g,d)
	Decor.button(g, d.nav[0], "MENU", "home", 23)
	Decor.button(g, d.nav[1], "VER LÁPIDES (%d)" % remaining_graves(g.data), "graves_open", 23)
	Decor.button(g, d.nav[2], "JOGAR DE NOVO", "play", 25, "gold")
	if souls_open:
		var popup := souls_layout(view)
		g.buttons.clear()
		g.home_menu.register(g, popup.close, "results_souls_close")
		g.home_menu.register(g, popup.graves, "graves_open")

func framed(g, rect: Rect2, title: String, size: int) -> void:
	Decor.frame(g, rect, Color("2b1b39"), Color("e4ac48"), true)
	var banner=Rect2(rect.position+Vector2(15,9),Vector2(rect.size.x-30,41))
	Decor.plaque(g, banner, "gaveta")
	g.home_menu.label(g,title,banner.get_center()+Vector2(0,9),size,g.GOLD,true,banner.size.x-25,true,2)
	# The existing isolated skull and a few drawn cobweb strands match the menu art.
	HordeExperimentArt.draw(g.paint_target,"specimen_skull",Rect2(rect.get_center().x-14,rect.position.y-16,28,26))
	for side in [0,1]:
		var origin=rect.position+Vector2(13 if side==0 else rect.size.x-13,53)
		var sign_x=1.0 if side==0 else -1.0
		for i in range(3):
			var a=Vector2(sign_x*(12+i*8),3);var b=Vector2(sign_x*2,19+i*6)
			g.paint_target.draw_line(origin+a,origin+b,Color(0.78,0.66,0.83,0.18),0.8,true)

func stats(g, cards: Array[Rect2]) -> void:
	var names=["ALMAS","DISTÂNCIA","MOEDAS","MAIOR HORDA"]
	var values=[str(souls),str(g.runner.distance())+" m",str(g.runner.coins),str(g.runner.max_horde)]
	var art=["mission_souls","mission_distance","mission_coins","mission_horde"]
	for i in range(4):
		var box=cards[i]
		g.paint_target.draw_style_box(g.hub.profile_ui.panel,box)
		if i==0: soul(g,box.position+Vector2(41,34),53,g.ui_time)
		elif i==1: g.scenery.sprite(g.paint_target,g.art.items[4],box.position+Vector2(41,35),47)
		else: HordeExperimentArt.draw(g.paint_target,art[i],Rect2(box.position+Vector2(8,6),Vector2(66,57)))
		g.home_menu.label(g,names[i],box.position+Vector2(78,25),16,g.MINT,false,box.size.x-88)
		g.home_menu.label(g,values[i],box.position+Vector2(78,55),30,g.GOLD,false,box.size.x-88,true,2)

func altar_board(g, d: Dictionary) -> void:
	var board: Rect2 = d.board
	var pic: Rect2 = d.altar
	var canvas: Node2D = g.paint_target
	var graveyard := Decor.texture("premios_cemiterio/clareira")
	Decor.frame(g, pic.grow(3), Color("261633"), Color("b07850"))
	if graveyard != null:
		canvas.draw_texture_rect_region(graveyard, pic, Rect2(456, 164, 958, 460))
	var spirit := pic.position + pic.size * Vector2(0.23 + sin(clock * 0.95) * 0.025, 0.47) + Vector2(0, sin(clock * 3.1) * 8)
	ProgressionArt.light(canvas, spirit, Vector2(140, 100), Color("55d6f75a"))
	soul(g, spirit, 45, clock)
	var state := board_state()
	var amount := int(state.amount)
	var gained := int(state.graves)
	var center := board.get_center().x
	g.home_menu.label(g, "+%d ALMAS NESTA PARTIDA" % landed, Vector2(center, pic.end.y + 26), 19, Color("9beded"), true, pic.size.x - 20)
	var bar := Rect2(pic.position.x + 27, pic.end.y + 37, pic.size.x - 54, 27)
	g.progress_bar(bar, float(amount) / 100.0, Color("489db1"))
	g.home_menu.label(g, "%d / 100 ALMAS" % amount, bar.get_center() + Vector2(0, 6), 18, g.CREAM, true, bar.size.x - 18)
	var hint := "Novo par de lápides liberado!" if gained > 0 else "100 almas liberam um par de lápides."
	g.home_menu.label(g, hint, Vector2(center, bar.end.y + 25), 17, g.MINT if gained > 0 else g.CREAM, true, pic.size.x - 18)
	Decor.button(g, Rect2(center - 119, board.end.y - 58, 238, 41), "VER ALMAS", "results_souls", 20)

func paint_soul_grid(g, grid: Rect2) -> void:
	var state=board_state();var recent: Dictionary={}
	for i in range(maxi(0,landed-20),landed):
		var age=clock-arrival_at(i)
		if age<0.7: recent[(old_altar+i)%100]=age
	for index in range(100):
		var box=cell_rect(grid,index);var active=index<int(state.amount)
		var age=float(recent.get(index,20.0));var pulse=exp(-age*7.0) if active else 0.0
		var clear=float(state.clear)
		var alpha=1.0-smoothstep(float(index%10)*0.045,float(index%10)*0.045+0.55,clear) if clear>0 else 1.0
		g.paint_target.draw_style_box(empty_style,box)
		if active:
			if alpha > 0.05:
				g.paint_target.draw_style_box(flash_style if pulse>0.45 else filled_style,box.grow(pulse*1.2))
			g.paint_target.draw_line(box.position+Vector2(7,3),Vector2(box.end.x-7,box.position.y+3),Color(0.57,1.0,0.89,0.22*alpha),1,true)
		var size=minf(box.size.y*0.84,box.size.x*0.73)*(1.0+pulse*0.32)
		var point=box.get_center()+Vector2(0,-sin(age*17)*pulse*2.0 if age<0.7 else (sin(g.ui_time*2+index)*0.45 if active else 0))
		if active: glow(g.paint_target,point,size*0.68,Color(0.3,1,0.87,0.13*alpha+pulse*0.12))
		soul(g,point,size,g.ui_time+index*0.13,Color(1,1,1,alpha) if active else Color(0.30,0.24,0.40,0.64),active)
		if pulse>0.07:
			for j in range(4):
				var angle=j*TAU/4+index;var at=point+Vector2(cos(angle),sin(angle))*(7+age*24)
				g.paint_target.draw_circle(at,1.1,Color(0.7,1,0.9,pulse*0.9))

func paint_souls_popup(g, view: Rect2) -> Rect2:
	var layout := souls_layout(view)
	var plate: Rect2 = layout.plate
	var grid: Rect2 = layout.tiles
	var center := plate.get_center().x
	var state := board_state()
	g.paint_target.draw_rect(view, Color("0d071bd0"))
	Decor.frame(g, plate, Color("2c1f42"), Color("f0bd6b"), true)
	var banner := Rect2(plate.position + Vector2(107, 18), Vector2(plate.size.x - 214, 52))
	Decor.plaque(g, banner, "selecionada")
	g.home_menu.label(g, "COLETA DE ALMAS", banner.get_center() + Vector2(0, 10), 30, g.GOLD, true, banner.size.x - 30, true)
	g.home_menu.label(g, "%d / 100 ALMAS" % int(state.amount), grid.position + Vector2(1, -16), 23, g.CREAM, false, 243)
	g.home_menu.label(g, "+%d NESTA PARTIDA" % landed, Vector2(grid.end.x - 126, grid.position.y - 16), 20, g.MINT, true, 245)
	paint_soul_grid(g, grid)
	if int(state.graves) > 0:
		g.home_menu.label(g, "NOVO PAR DE LÁPIDES LIBERADO!", Vector2(center, grid.end.y + 30), 22, g.GOLD, true, grid.size.x - 8)
	Decor.button(g, layout.close, "CONTINUAR" if collecting else "FECHAR", "", 21)
	Decor.button(g, layout.graves, "VER LÁPIDES", "", 21, "gold")
	return grid

func chamber(g, d: Dictionary) -> void:
	var badge: Rect2 = d.badge
	var p: HordeExperimentPresentation = presentation
	var vessel: Rect2 = d.vessel
	var source := essence_source()
	var header := "DESAFIO CONCLUÍDO" if is_challenge(source) else "ESSÊNCIA"
	var task := str(source.get("title", "")) if is_challenge(source) else ""
	var points := int(source.get("points", 0))
	var lit := points > 0
	var center := badge.get_center().x
	Decor.frame(g, badge, Color("274b41") if lit else Color("2b203a"), Color("a5c88c") if lit else Color("987368"), true)
	if lit:
		Decor.seal(g, Vector2(center, badge.position.y - 2), 27, clock)
	else:
		HordeExperimentArt.draw(g.paint_target, "specimen_vial", Rect2(center - 19, badge.position.y + 4, 38, 37))
	g.home_menu.label(g, header, Vector2(center, badge.position.y + 55), 25, g.CREAM, true, badge.size.x - 26, true, 3)
	if not task.is_empty():
		g.pages.lines(g, task, Rect2(badge.position + Vector2(15, 67), Vector2(badge.size.x - 30, 37)), 18, g.CREAM, true, 2)
	var detail := "+%d ESSÊNCIA" % points if lit else "Nenhum desafio concluído"
	g.home_menu.label(g, detail, Vector2(center, badge.end.y - 20), 28 if lit else 19, g.MINT if lit else g.CREAM, true, badge.size.x - 26)
	var count := 0
	for item: Dictionary in report.sources:
		count += int(is_challenge(item))
	if count > 0:
		g.home_menu.label(g, "%d DESAFIO%s" % [count, " CONCLUÍDO" if count == 1 else "S CONCLUÍDOS"],
			Vector2(center, badge.end.y + 31), 18, g.MINT, true, badge.size.x - 8)
	g.hub.experiment(g, vessel)
	var level: int = p.shown_level
	var shown_level: int = int(p.current.new_level) if p.stage() == "award" else level
	var counter := "AMPOLA CHEIA!" if p.stage() == "react" else ("PRÊMIO LIBERADO" if p.stage() == "award" else "%d / %d" % [floori(p.shown_xp), HordeProgress.level_target(level)])
	g.home_menu.label(g, counter, Vector2(vessel.get_center().x, vessel.end.y + 20), 24, g.CREAM, true, vessel.size.x - 10, true)
	var subtitle := "NÍVEL %d · %s" % [shown_level, str(HordeExperimentArt.variant(shown_level).name)]
	g.home_menu.label(g, subtitle, Vector2(vessel.get_center().x, vessel.end.y + 43), 17, g.GOLD, true, vessel.size.x - 9)
	var reward: Rect2=d.reward
	g.home_menu.slab(g,reward,Color("422336") if reward_level>0 else Color("2a1a34"),g.GOLD if reward_level>0 else Color("8b7053"),11,3)
	if reward_level>0:
		var coins: int = int(p.current.coins) if p.stage() == "award" else reward_coins
		var diamonds: int = int(p.current.eyes) if p.stage() == "award" else reward_eyes
		var label_text := ""
		if coins > 0:
			var shown: int = p.shown_prize("coins") if p.stage() == "award" else coins
			label_text = "+" + amount_text(shown, false)
		if diamonds > 0:
			var shown: int = p.shown_prize("eyes") if p.stage() == "award" else diamonds
			label_text += ("  ·  " if coins > 0 else "") + "+" + amount_text(shown, true)
		prize_icon(g, reward.position + Vector2(35, 25), 40.0, diamonds > 0 and coins == 0)
		g.home_menu.label(g,"SUBIU DE NÍVEL!",reward.position+Vector2(71,20),18,g.GOLD,false,reward.size.x-80,true,2)
		g.home_menu.label(g,label_text,reward.position+Vector2(71,40),20,Color("dda7ff") if diamonds > 0 and coins == 0 else g.GOLD,false,reward.size.x-80)
	else:
		var diamonds := HordeMeta.level_eyes(level + 1)
		prize_icon(g, reward.position + Vector2(35, 25), 40.0, diamonds > 0)
		g.home_menu.label(g,"ENCHA A AMPOLA PARA SUBIR DE NÍVEL",reward.position+Vector2(69,19),13,g.MINT,false,reward.size.x-78)
		var next := amount_text(diamonds if diamonds > 0 else HordeProgress.level_coins(level + 1), diamonds > 0)
		g.home_menu.label(g,next if level<500 else "NÍVEL MÁXIMO",reward.position+Vector2(69,39),19,g.GOLD,false,reward.size.x-78)

func is_challenge(source: Dictionary) -> bool:
	var key := str(source.get("key", ""))
	return not key.is_empty() and not key.begins_with("free_play_")

func essence_source() -> Dictionary:
	var active: Dictionary = presentation.current.get("source", {})
	if not active.is_empty():
		return active
	if not presentation.queue.is_empty():
		return presentation.queue[0].get("source", {})
	return {} if report.sources.is_empty() else report.sources[-1]

static func amount_text(amount: int, diamond: bool) -> String:
	var currency := "DIAMANTE" if diamond else "MOEDA"
	return "%s %s%s" % [HordeMarket.amount(amount), currency, "" if amount == 1 else "S"]

func prize_icon(g, point: Vector2, size: float, diamond: bool) -> void:
	if diamond:
		g.hub.eye(g, point, size)
	else:
		g.scenery.sprite(g.paint_target, g.art.items[1], point, size)

func glow(canvas: CanvasItem, point: Vector2, radius: float, color: Color) -> void:
	for i in range(4,0,-1):
		var tint=color;tint.a*=0.18
		canvas.draw_circle(point,radius*float(i)/2.0,tint)

func soul_position(d: Dictionary, index: int, t: float) -> Vector2:
	var altar: Rect2 = d.altar
	var to := altar.position + altar.size * Vector2(0.29 if index % 3 != 0 else 0.73, 0.52)
	var origin := Vector2(d.board.end.x - 35, d.board.position.y + 57)
	if d.has("grid"):
		to = cell_rect(d.grid, (old_altar + index) % 100).get_center()
		origin = d.grid.position + Vector2(d.grid.size.x - 44, -27)
	origin+=Vector2(sin(index*2.4)*6,cos(index*1.3)*4)
	var a=origin+Vector2(-50-index%5*7,-13)
	var b=to+Vector2(40+sin(index)*12,-28)
	return origin.bezier_interpolate(a,b,to,smoothstep(0.0,1.0,t))

func paint_overlay(g, canvas: Node2D) -> void:
	if not entered: return
	var before=g.paint_target;g.paint_target=canvas
	var d=layout(g.full_rect())
	if souls_open:
		d.grid = paint_souls_popup(g, g.full_rect())
	for i in range(landed,mini(souls,landed+ceili(SOUL_FLIGHT/interval)+2)):
		var t=(clock-(arrival_at(i)-SOUL_FLIGHT))/SOUL_FLIGHT
		if t<=0 or t>=1: continue
		var point=soul_position(d,i,t)
		var line=PackedVector2Array()
		for j in range(13): line.append(soul_position(d,i,maxf(0,t-0.22+0.22*j/12.0)))
		canvas.draw_polyline(line,Color(0.22,1.0,0.85,0.12),8,true)
		canvas.draw_polyline(line,Color(0.53,1.0,0.95,0.7),1.5,true)
		var size=lerpf(36.0,22.0,smoothstep(0.45,1.0,t))*smoothstep(0.0,0.15,t)
		glow(canvas,point,20,Color(0.22,1,0.86,0.28))
		soul(g,point,size,g.ui_time+i*0.19)
		for j in range(3):
			var at=soul_position(d,i,maxf(0,t-0.08-j*0.055))+Vector2(sin(i+j)*3,cos(t*13+j)*3)
			canvas.draw_circle(at,1.5-j*0.25,Color(0.6,1,0.92,0.65-j*0.18))
	if not souls_open:
		if clock>=essence_at and presentation.stage()=="fill": paint_stream(g,canvas,d)
		g.hub.vessel.burst(canvas, presentation)
		if presentation.stage() == "award":
			paint_reward_emblem(g, canvas, presentation, g.hub.vessel.award_origin())
			paint_prize_flight(g, canvas, presentation, g.hub.vessel.award_origin(),
				g.hub.overlay.wallet_target, g.hub.overlay.diamond_target)
	var state=board_state()
	if int(state.amount)==100:
		var power=1.0-float(state.clear)
		var area: Rect2 = d.grid if souls_open else d.altar
		for i in range(16):
			var at=area.position+area.size*Vector2(0.08+0.84*fposmod(i*0.618,1),0.18+0.67*fposmod(i*0.357,1))
			star(canvas,at,2.4,Color(0.7,1,0.87,power*0.7))
	g.paint_target=before

func paint_reward_emblem(g, canvas: Node2D, p: HordeExperimentPresentation, origin: Vector2) -> void:
	if maxi(int(p.current.coins), int(p.current.eyes)) < 1:
		return
	var diamond := int(p.current.eyes) > 0
	var color := Color("b893ff") if diamond else Color("ffca68")
	var fade := smoothstep(0.0, 0.26, p.elapsed) * (1.0 - smoothstep(1.80, 2.17, p.elapsed))
	var open := smoothstep(0.02, 0.58, p.elapsed)
	var at := origin + Vector2(0, -12.0 - 8.0 * sin(p.elapsed * 3.0))
	ProgressionArt.light(canvas, at, Vector2(186, 218), Color(color, fade * 0.62))
	for index in 8:
		var angle := index * TAU / 8.0 + p.elapsed * 0.64
		var point := at + Vector2(cos(angle), sin(angle) * 0.74) * (34.0 + open * 33.0)
		star(canvas, point, 2.6 + sin(p.elapsed * 4.0 + index) * 1.3, Color(color.lightened(0.6), fade * 0.8))
	if fade > 0.05:
		prize_icon(g, at, (74.0 if diamond else 83.0) * fade, diamond)

func paint_stream(g, canvas: Node2D, d: Dictionary) -> void:
	var color: Color=HordeExperimentArt.variant(presentation.shown_level).color
	var source: Vector2=d.badge.get_center()+Vector2(0,-22)
	var end: Vector2 = g.hub.vessel.inlet()
	var a=source+Vector2(6,-60);var b=end+Vector2(-48,-23)
	var line=PackedVector2Array();var power=sin(presentation.portion()*PI)
	for i in range(33):
		var t=i/32.0;var point=source.bezier_interpolate(a,b,end,t)
		point+=Vector2(0,sin(t*18-clock*12)*2.4*sin(t*PI))
		line.append(point)
	canvas.draw_polyline(line,Color(color,0.08+power*0.06),13,true)
	canvas.draw_polyline(line,Color(color,0.65),4,true)
	canvas.draw_polyline(line,Color(color.lightened(0.65),0.9),1.2,true)
	for i in range(9):
		var t=fposmod(clock*1.3-i*0.115,1.0)
		var point=source.bezier_interpolate(a,b,end,t)
		canvas.draw_circle(point,1.2+sin(t*PI)*1.5,Color(color.lightened(0.5),sin(t*PI)*0.9))
	# Interior falling droplets make the incoming stream read as liquid.
	var pane: Rect2=g.hub.vessel.pane
	var surface=pane.position.y+pane.size.y*(1.0-presentation.amount())
	for i in range(5):
		var t=fposmod(clock*1.5+i*0.21,1.0)
		var point=Vector2(pane.get_center().x+sin(i*2.4)*pane.size.x*0.12,lerpf(pane.position.y+5,maxf(pane.position.y+6,surface),t))
		canvas.draw_circle(point,1.7,Color(color.lightened(0.5),0.7))

func prize_position(from: Vector2, to: Vector2, index: int, t: float) -> Vector2:
	var angle=index*2.39996
	var burst=Vector2(cos(angle)*49,sin(angle)*35)
	return from+(to-from)*smoothstep(0.12,1.0,t)+burst*sin(t*PI)*(1-t)+Vector2(0,-sin(t*PI)*69)

func paint_prize_flight(g, canvas: Node2D, p: HordeExperimentPresentation, from: Vector2, coin_target: Vector2, diamond_target: Vector2) -> void:
	for key in ["coins", "eyes"]:
		var amount := int(p.current.get(key, 0))
		if amount <= 0:
			continue
		var diamond: bool = key == "eyes"
		var target := diamond_target if diamond else coin_target
		var tint := Color("b987ff") if diamond else Color("ffc04b")
		var count := mini(12 if diamond else 14, amount)
		for index in count:
			var delay := 1.02 * float(index + 1) / count if diamond else 1.02 * index / maxi(1, count - 1)
			var life: float = (p.elapsed - delay) / 0.66
			if life >= 1.0 and life < 1.2:
				star(canvas, target, 5.0 + (life - 1.0) * 38.0, Color(tint, (1.2 - life) * 4.0))
			if life <= 0.0 or life >= 1.0:
				continue
			var point := prize_position(from, target, index, life)
			var trail := PackedVector2Array()
			for step in 7:
				trail.append(prize_position(from, target, index, maxf(0.0, life - 0.12 + 0.12 * step / 6.0)))
			canvas.draw_polyline(trail, Color(tint, 0.22), 4.0, true)
			canvas.draw_polyline(trail, Color(tint.lerp(Color.WHITE, 0.68), 0.40), 1.3, true)
			prize_icon(g, point, (28.0 if diamond else 22.0) + sin(life * PI) * 11.0, diamond)
			star(canvas, point + Vector2(-8, -8), 2.3, Color(tint.lightened(0.60), 0.72))
		glow(canvas, target, 25, Color(tint, sin(p.award_portion() * PI) * 0.41))

func star(canvas: CanvasItem, point: Vector2, size: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([point+Vector2(0,-size*2),point+Vector2(size*0.35,-size*0.35),point+Vector2(size,0),point+Vector2(size*0.35,size*0.35),point+Vector2(0,size*2),point+Vector2(-size*0.35,size*0.35),point+Vector2(-size,0),point+Vector2(-size*0.35,-size*0.35)]),color)
