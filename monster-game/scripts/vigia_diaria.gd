extends RefCounted
const Economia=preload("res://scripts/campaign_economy.gd")
const Arte=preload("res://scripts/reliquias_mapa.gd")
var ativa:=false
var proxima:=0.
var sorte:=RandomNumberGenerator.new()
var quantidade:=0
var ultimo:=""
var dia_resultado:=-1
var voos:Array[Dictionary]=[]
var pendente:=-1
static func hoje()->int:
	return Economia.day(int(Time.get_unix_time_from_system()),Economia.local_offset())

func livre(g)->bool:
	return not ativa and g.data.story.cleared>=1 and int(g.data.story.get("watch_day",-1))<hoje() and pendente<0

func iniciar(g)->void:
	if g.screen!="story_map" or not livre(g):return
	var state:Dictionary=g.data.story.duplicate()
	state.watch_day=hoje()
	if not g.story.save_energy(g,state,g.data.eyes):return
	sorte.randomize()
	ativa=true
	quantidade=0
	proxima=sorte.randf_range(1570.,2350.)
	ultimo=""
	g.story_map.notice=g.story_map.Notice.NONE
	var grupo:Array[int]=[]
	g.start_run(0,false,{},grupo,false,true)
	g.show_toast("TORRE DA VIGIA  •  MIRE NOS DIAMANTES",1.85)

func limpar()->void:
	voos.clear()

func passo(g)->void:
	var r=g.runner
	if not ativa or r.dead or r.world_px<proxima:return
	if r.sky.active or r.sewer.active or r.space.active or r.inside_tunnel():return
	var x:float=r.ANCHOR+maxf(668.,r.speed*1.4)
	var abs_x:float=r.world_px+x
	if not r.safe_world_position(abs_x) or not r.terrain.safe_span(abs_x-65.,abs_x+65.):return
	# Os cristais exigem um salto deliberado. Nunca coloque um dentro de um obstáculo.
	var y:float=r.ground_y(x)-sorte.randf_range(177.,259.)
	for obj in r.entities:
		if not obj.taken and obj.kind not in ["coin","civilian","eye"] and absf(obj.x-x)<obj.width*.5+63. and absf(obj.y-y)<148.:
			proxima=r.world_px+93.
			return
	r.add_entity("eye",x,y,0,36.)
	proxima=r.world_px+sorte.randf_range(4320.,6630.)

func pegar(g,mundo:Vector2)->void:
	if ativa:quantidade+=1
	voos.append({"p":g.world_to_ui(mundo),"t":float(g.ui_time)})

func pagar(g)->bool:
	if pendente<0:return true
	var antes:int=g.data.eyes
	g.data.eyes=mini(antes+pendente,Economia.MAX_BALANCE)
	if not g.save_game():
		g.data.eyes=antes
		g.show_toast("Falha ao salvar. Tente receber outra vez.")
		return false
	pendente=-1
	return true

func fechar(g)->void:
	if not ativa:return
	ativa=false
	var fator:=maxi(1,int(g.runner.completed_tunnels))
	pendente=mini(Economia.MAX_BALANCE-int(g.data.eyes),quantidade*fator)
	ultimo="%d × %d   =   %d diamantes" % [quantidade,fator,pendente]
	dia_resultado=hoje()
	g.run_settled=true
	g.jump_held=false
	g.end_delay=-1.
	if not g.test_mode and not g.capture_mode:g.analytics.end_run(g.runner)
	g.sound.play("challenge" if pendente>0 else "finish")
	g.change_screen("story_map")
	g.story_map.notice=g.story_map.Notice.TOWER
	pagar(g)

func painel(g)->void:
	var t:float=g.ui_time
	while not voos.is_empty() and t-voos.front().t>1.19:voos.pop_front()
	if not ativa and voos.is_empty():return
	var view:Rect2=g.full_rect()
	var placar:=Rect2(view.end.x-268,view.position.y+113.,245.,57.)
	var alvo:=placar.position+Vector2(33,29)
	var c:Node2D=g.paint_target
	var n:int=quantidade if ativa else g.data.eyes
	var pulso:=0.
	for v in voos:
		var u:float=t-v.t
		if u<.79:n-=1
		pulso=maxf(pulso,1.-absf(u-.84)*6.)
	g.home_menu.slab(g,placar,Color("181633"),Arte.GELO,12,4)
	var valor:="%d  ×  %d" % [maxi(0,n),maxi(1,g.runner.completed_tunnels)] if ativa else str(maxi(0,n))
	g.home_menu.label(g,valor,placar.get_center()+Vector2(19,9),27,Arte.GELO,true,162,true,3)
	Arte.gema(c,alvo,29.+11.*pulso,t)
	for v in voos:
		var u:float=t-v.t
		var a:Vector2=v.p
		var b:=a.lerp(alvo,.43)-Vector2(0,179)
		if u<.55:
			var frac:=u/.55
			c.draw_arc(a,11.+65.*frac,0.,TAU,38,Color(Arte.GELO,1.-frac),3.,true)
			for j in 14:
				var pos:=a+Vector2.from_angle(TAU*j/14.)*(13.+frac*(54.+j%5*9.))
				Arte.estrela(c,pos,10.*(1.-frac),Arte.GELO if j%2 else Color.WHITE)
		if u<.8:
			for j in range(6,-1,-1):
				var f:=smoothstep(.16,.79,u-.027*j)
				var p:=a.lerp(b,f).lerp(b.lerp(alvo,f),f)
				if j==0:Arte.gema(c,p,30.+16.*sin(f*PI),t)
				else:c.draw_circle(p,8.-j,Color(Arte.GELO,.65-.08*j))
