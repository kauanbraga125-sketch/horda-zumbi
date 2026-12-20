extends "res://scripts/sewer_presentation.gd"
var notice = ""
var notice_left = 0.0
func notify(message: String) -> void: notice = message;notice_left = 1.7

# O aviso aparece na janela do comando, antes de o casco alcançar o perigo.
func prompt(g,s,center:Vector2) -> bool:
	if not s.compact_fleet or s.phase!="ride" or s.boats.is_empty():return false
	for foe in s.objects:
		if foe.taken or foe.passed or (not foe.get("surprise",false) and foe.kind not in ["jacare","redemoinho","galeria","marola_vigia","boia_vigia"]):continue
		var dt:float=(foe.x-s.boats.front().x)/s.scroll_speed(g.runner)
		var text:String=""
		var tip:="PULE!"
		var limit:=.61
		if foe.get("surprise",false):
			var mix=g.runner.pursuit.extra.mix
			text=mix.TITLE[foe.kind]
			tip=mix.ACTION[foe.kind]
			limit=mix.NOW[foe.kind]
		match foe.kind:
			"jacare":
				text="MORDIDA"
				limit=.67
				tip="SALTO ALTO!"
			"redemoinho":text="REDEMOINHO"
			"galeria":
				text="GALERIA"
				tip="SEGURE O PULO!"
			"boia_vigia":
				text="BOIA DO VIGIA"
				dt=dt/s.RING_SPEED if foe.age>s.RING_AIR else (dt-s.RING_AIR+foe.age)/s.RING_SPEED+s.RING_AIR-foe.age
			"marola_vigia":
				text="ONDA POR TRÁS"
				dt=maxf(0.,s.CRASH_AT-foe.age)+(s.boats.back().x-foe.x)/s.REAR_SPEED
		if dt<.03 or dt>2.2:continue
		var now:=dt<=limit
		var tint:Color=g.MINT if now else g.GOLD
		var w:=minf(452.,g.full_rect().size.x-511.)
		var plate:=Rect2(center-Vector2(w*.5,25.),Vector2(w,52.))
		g.panel(plate,Color("151426ed"),Color(tint,.86),9,2,false)
		g.home_menu.label(g,text+"  •  "+(tip if now or foe.get("surprise",false) else "ATENÇÃO"),center+Vector2(0,5),21,tint,true,w-20.,true,2)
		g.progress_bar(Rect2(plate.position+Vector2(17,40),Vector2(w-34.,4.)),clampf(1.-dt/1.94,0.,1.),tint)
		return true
	return false


func hud(g,s) -> void:
	var view: Rect2 = g.full_rect();var o = view.position;var right = view.end.x
	for i in range(2):
		var box = Rect2(o+Vector2(23+i*151,19),Vector2(140,68))
		g.home_menu.slab(g,box,Color("231b32"),Color("937894"),11,3)
		g.home_menu.label(g,"HORDA" if i==0 else "MOEDAS",box.position+Vector2(12,20),13,g.MINT,false)
		g.home_menu.label(g,str(g.runner.active_count() if i==0 else g.runner.coins),box.position+Vector2(13,54),30,g.CREAM if i==0 else g.GOLD,false)
	var centre = Rect2(o.x+345,o.y+19,maxf(240,view.size.x-690),68)
	g.home_menu.slab(g,centre,Color("231b32"),Color("937894"),11,3)
	var title = "O CHÃO CEDEU!"
	var status = "ATENÇÃO"
	if s.phase == "ride":
		title = ["GALERIA INUNDADA", "CASA DAS BOMBAS", "TETO EM COLAPSO"][clampi(int(s.ride_age / 11), 0, 2)]
		if s.current(g.runner)>.13: title = "CORRENTEZA FORTE!"
		status = "SAÍDA EM %d s" % ceili(s.left)
	elif s.phase == "exit":
		title = "RAMPA À FRENTE" if s.phase_age<s.exit_first else "SALTO DE SAÍDA"
		status = "ALINHANDO" if s.phase_age<s.exit_first else "SALTANDO!"
		if g.runner.members.all(func(m):return m.sewer_pose=="land"):
			title = "DE VOLTA À CORRIDA"
			status = "POUSO"
	else:
		var fall_time: float = s.fall_age(g.runner)
		if fall_time >= 0: status = "DESCENDO"
		if fall_time >= 0.25: title = "SEGURE FIRME!" if s.phase_age >= 3.5 else "DESCENDO AO ESGOTO"
	g.home_menu.label(g,title,centre.get_center()+Vector2(0,-9),20,g.GOLD,true,centre.size.x-20)
	var progress = s.phase_age/s.ENTRY_SECONDS if s.phase=="entry" else 1-float(s.left)/s.duration
	g.progress_bar(Rect2(centre.position+Vector2(16,43),Vector2(centre.size.x-32,9)),progress,g.MINT)
	var timer = Rect2(right-319,o.y+19,192,68)
	g.home_menu.slab(g,timer,Color("231b32"),Color("937894"),11,3)
	g.home_menu.label(g,status,timer.get_center()+Vector2(0,9),23,g.CREAM,true,170)
	var pause = Rect2(right-105,o.y+19,73,68)
	g.home_menu.slab(g,pause,Color("493053"),Color("bd915b"),11,3);g.gameplay_ui.glyph(g,"pause",pause.get_center(),34,g.CREAM);g.home_menu.register(g,pause,"pause")
	if not prompt(g,s,Vector2(view.get_center().x,o.y+118.)) and notice_left>0:
		g.home_menu.label(g,notice,Vector2(view.get_center().x,o.y+124),23,g.CREAM,true,view.size.x-80)
	var flood: float = s.wave_strength() if s.phase=="exit" else 1.0
	if flood>0.005:
		var wave_color: Color = g.CORAL if s.pressure>.7 else g.MINT
		wave_color.a *= flood
		g.home_menu.label(g,"ONDA • %d KM/H" % roundi(s.scroll_speed(g.runner)*.12),Vector2(o.x+27,o.y+111),15,wave_color,false)
		g.progress_bar(Rect2(o.x+27,o.y+118,190,8),s.pressure*flood,wave_color)
	g.home_menu.label(g,"ALMAS %d • MAIOR HORDA %d" % [g.runner.souls,g.runner.max_horde],Vector2(right-290,o.y+118),15,g.MINT,false,265)
	if s.phase=="ride":
		var duck = Rect2(right-233,view.end.y-(145 if g.lab_active else 91),206,65)
		g.button(duck,"ABAIXAR","sewer_duck",Color("4b776a"),-2,23)
		if s.ride_age<5 and notice_left<=0: g.home_menu.label(g,"TOQUE PARA SALTAR • ABAIXE NO BOTÃO",Vector2(view.get_center().x,o.y+158),18,g.CREAM,true,view.size.x-80)
	if g.lab_active:
		var labels = ["RECOMEÇAR","ENCHENTE +","IR PARA SAÍDA"]
		for i in range(3):
			var width = (view.size.x-85)/3
			g.button(Rect2(o.x+25+i*(width+15),view.end.y-73,width,44),labels[i],["lab_sewer_restart","lab_sewer_wave","lab_sewer_exit"][i],Color("513c67"),-2,18)
