extends SceneTree
## Partida reproduzível, sem gravação de progresso. Sem --cortes, filma-se a corrida toda.
const Piloto=preload("res://tests/piloto_torre.gd")
const Rota=preload("res://scripts/city_story_course.gd")
const DT=1./60.
var piloto=Piloto.new()
var capturas:={}
var cortes:Array=[]
var saida:=""
var posicao:=0
var verificacoes:=0
var erros:=0
var quadros:=0
var log_eventos:Array=[]
var guia:=false
var seco:=false
var fuga:=false
var alongar:=false
var pausas:={}
var esperar:=0
var fim_fuga:=false
var ultimo_erro:=0
var fim_perdido:=-1
var chaves_vistas:={}
var horda_inicial:=0
var perfil:={}

# Ensaio opcional com entradas normais. Deixe uma brasa passar, perca
# uma janela e volte a errar sob pressão até o guardião escapar.
func comandos(g)->void:
	var a=g.torre.rota
	if alongar and a.canal:
		if a.fugindo():return
		if a.fim_janela>=.0 and (fuga or a.falhas<a.limite_erros-1) and not g.jump_held:return
		piloto.jogar(g)
		return
	if not fuga or not a.canal or g.jump_held:
		piloto.jogar(g)
		return
	if a.fugindo():return
	if a.fim_janela>=.0 and a.falhas==1:return
	if (a.marco>=a.meta-2 or (a.meta==5 and a.marco==2) or a.falhas>=2) and not a.objetos.is_empty() and a.falhas!=1:
		var o:Dictionary=a.objetos.back()
		if not o.feito and o.alto:return
		if not o.feito and not o.alto and a.falhas>=2:
			var r=g.runner
			var i:int=r.leader_index()
			if i>=0 and (o.at-r.members[i].x)/r.speed<.55 and HordeJump.grounded(r,r.members[i]):
				piloto.salto(g,true)
				piloto.segurar_ate=r.elapsed+.65
			return
	piloto.jogar(g)

func testar_pausa(g,motivo:String)->void:
	if pausas.has(motivo) or g.jump_held:return
	pausas[motivo]=true
	var estado:=[g.runner.elapsed,g.runner.world_px,g.torre.t,g.torre.rota.falhas]
	for i in 2:
		for baixo in [true,false]:
			var e:=InputEventKey.new()
			e.keycode=KEY_ESCAPE
			e.pressed=baixo
			g._input(e)
		if i==0:
			g._physics_process(.73)
			conferir(g.screen=="pause" and estado==[g.runner.elapsed,g.runner.world_px,g.torre.t,g.torre.rota.falhas],"Congelar "+motivo+" durante pausa")
	conferir(g.screen=="run","Retomar "+motivo)

func _initialize()->void:
	call_deferred("iniciar")

func conferir(ok:bool,qual:String)->void:
	verificacoes+=1
	if not ok:
		push_error(qual)
		erros+=1

func evento(g,n:int,txt:String)->void:
	var r=g.runner
	print("MARCA ",n," ",snappedf(n/30.,.01),"s ",r.distance(),"m ",txt," horda ",r.active_count()," fusíveis ",r.city_signals.size())
	log_eventos.append([n,r.distance(),txt,r.active_count(),r.city_signals.size()])

func iniciar()->void:
	var args:=OS.get_cmdline_user_args()
	seco="--simular" in args
	fuga="--fuga" in args
	alongar="--volta-longa" in args
	for arg in args:
		if arg.begins_with("--plano="):
			var plano=JSON.parse_string(FileAccess.get_file_as_string(arg.trim_prefix("--plano=")))
			saida=plano.get("saida","")
			cortes=plano.get("cortes",[])
			for captura in plano.get("fotos",[]):capturas[int(captura)]=true
			guia=not capturas.is_empty()
	var g=load("res://tests/jogar_torre.tscn").instantiate()
	g.tamanho_inicial=12
	if "--dificil" in args:g.dificuldade=2
	if "--leve" in args:g.dificuldade=0
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g._process(.02)
	seed(185763)
	var b=g.torre
	perfil=g.data.story.duplicate(true)
	b.gravar=true
	var r=g.runner
	var ultima:=0.
	var anterior:=0
	var encontrou:=0
	var sala:=0
	var em_tunel:=false
	var ordem_real:=Rota.ARRIVAL_TUNNEL
	var perdas:int=r.losses
	var last_fase:=-1
	piloto.demonstrar="--demonstrar" in args
	piloto.perder_peca="--repetir" in args
	if not seco:await process_frame
	for n in 22050:
		if g.screen!="run" and (not fuga or g.screen!="story_result"):break
		if g.screen=="story_result":
			if not fim_fuga:
				evento(g,n,"RESULTADO")
				fim_fuga=true
			esperar+=1
			if esperar>70:break
		var a=b.rota
		for sub in 2:
			if g.screen!="run":break
			comandos(g)
			ultima=r.world_px
			g._physics_process(DT)
			g._process(DT)
			if a.volta!=anterior:
				anterior=a.volta
				evento(g,n,"volta "+str(anterior))
				for t in a.setores:
					ordem_real+=1
					conferir(t.number==ordem_real and is_equal_approx(t.entry-t.inicio,HordeRun.tunnel_spacing(ordem_real)) and is_equal_approx(t.length,HordeRun.tunnel_length(ordem_real)),"distância e comprimento")
				var ant:float=0.
				for o in a.objetos:
					conferir(o.base>ant,"sequência de colisões")
					ant=o.base
			if r.inside_tunnel()!=em_tunel:
				em_tunel=r.inside_tunnel()
				evento(g,n,("entrada " if em_tunel else "saída ")+str(r.entered_tunnels))
				if em_tunel:
					var atual=r.current_tunnel()
					conferir(ultima<atual.entry and r.world_px>=atual.entry,"entrada no instante exato")
					encontrou+=1
				else:
					sala+=1
					conferir(r.completed_tunnels==Rota.ARRIVAL_TUNNEL+sala,"registro de saída")
			if b.fase!=last_fase:
				last_fase=b.fase
				evento(g,n,b.Parte.keys()[b.fase])
				if b.fase==b.Parte.PAINEL:
					conferir(r.city_signals.size()==2 and sala==3*a.volta and encontrou==sala,"painel atrás de todos os túneis")
					conferir(a.fusiveis_vistos==a.volta,"uma peça por volta")
			if r.losses!=perdas:
				perdas=r.losses
				evento(g,n,"baixa")
			if a.canal:
				if horda_inicial==0:horda_inicial=r.active_count()
				if seco and fuga and g.screen=="run":
					if a.fugindo():testar_pausa(g,"fuga")
					elif not a.poder_atual().is_empty():testar_pausa(g,"feitiço")
				if a.falhas!=ultimo_erro:
					ultimo_erro=a.falhas
					evento(g,n,"erro "+str(a.falhas))
				if a.fugindo() and fim_perdido<0:
					fim_perdido=n
					evento(g,n,"FUGA")
				if a.fim_janela>=0. and not chaves_vistas.has(a.fim_janela):
					chaves_vistas[a.fim_janela]=true
					evento(g,n,"JANELA")
			if not b.ativo():
				for o in a.objetos:
					if o.feito and absf(o.instante-r.elapsed)<.0001:
						if o.alvo in ["fusivel","contato"] or a.canal or n<1700:
							evento(g,n,str(o.alvo)+" "+str(o.ok))
		if seco:
			if n%450==0:await process_frame
			continue
		if guia:
			if capturas.has(n):
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(saida+"/%05d.png"%n)
				quadros+=1
			elif n%540==0:await process_frame
			continue
		if not cortes.is_empty():
			while posicao<cortes.size() and n>=cortes[posicao][1]:posicao+=1
			if posicao>=cortes.size():break
			if n<cortes[posicao][0]:continue
			if n==cortes[posicao][0]:print("CORTE ",n," ",quadros," ",Engine.get_process_frames())
		await process_frame
		quadros+=1
	if cortes.is_empty() and fuga:
		conferir(fim_fuga and not g.story.reached_goal and g.runner.dead,"Fim de fase na fuga")
		conferir(g.story.outcome.get("eco_perdido",false) and not g.story.outcome.get("won",true),"Resultado por limite de erros")
		conferir(b.rota.falhas==b.rota.limite_erros and b.rota.objetos.is_empty(),"Parar ataques no último erro")
		conferir(g.data.story==perfil and b.trancas==0,"Não desbloquear o próximo capítulo")
		conferir(g.runner.active_count()==horda_inicial-(0 if alongar else b.rota.falhas-1),"A janela perdida conta uma vez e não custa um integrante")
		conferir(fim_perdido>0 and b.rota.forca_fuga(g.runner.elapsed)>=.999,"Fuga completa")
		if seco:
			conferir(pausas.size()==2,"Pausas no feitiço e na fuga")
			conferir(g.story.outcome.get("reward")==Vector2i.ZERO,"Sem prêmio por escapar")
			g.perform_action("story_continue")
			conferir(g.story.city_attempt==Rota.FINAL and not g.runner.dead and b.fase==b.Parte.RUA,"Recomeçar na mesma fase")
			conferir(b.rota.falhas==0 and not b.rota.fugindo() and not b.rota.canal and g.runner.active_count()==g.tamanho_inicial,"Recomeçar sem herdar perdas")
	elif cortes.is_empty():
		conferir(g.screen=="story_result" and b.trancas==3,"resgate completo")
		conferir(encontrou==(9 if piloto.perder_peca else 6),"quantidade de túneis")
		if alongar:
			conferir(b.rota.falhas==b.rota.limite_erros-1 and g.runner.active_count()==horda_inicial,"Recuperação com uma só chance")
			print("Percurso no canal ",g.runner.world_px-b.rota.origem," px")
	if saida!="":
		var arq:=FileAccess.open(saida+"/passos.json",FileAccess.WRITE)
		arq.store_string(JSON.stringify({"eventos":log_eventos,"som":b.log_som,"quadros":quadros}))
		arq.close()
	print("FIM DA CORRIDA  ",verificacoes," verificações  ",erros," erros  ",quadros," quadros")
	g.queue_free()
	for k in 4:await process_frame
	quit(1 if erros else 0)
