extends "res://tests/preview_city_story.gd"
## Simula uma partida com teclado, uma volta extra e erros intencionais em cada desafio.
const RotaCidade=preload("res://scripts/city_story_course.gd")
var baixo:=false
var alto:=false

func tecla(k:Key,descer:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=descer
	game._input(e)

func toque(k:Key)->void:
	tecla(k,true)
	tecla(k,false)

func girar(diferenca:float)->void:
	var a:=diferenca<-.025
	var b:=diferenca>.025
	if a!=alto:tecla(KEY_UP,a)
	if b!=baixo:tecla(KEY_DOWN,b)
	alto=a
	baixo=b

func start()->void:
	var g=load("res://tests/jogar_torre.tscn").instantiate()
	if "--leve" in OS.get_cmdline_user_args():g.dificuldade=0
	if "--dificil" in OS.get_cmdline_user_args():g.dificuldade=2
	g.tamanho_inicial=10
	game=g
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g._process(.03)
	var b=g.torre
	var perfil:Dictionary=g.data.story.duplicate(true)
	var pausa:=false
	var congelado:=-1.
	var controle:bool="--sem-fusivel" in OS.get_cmdline_user_args()
	var painel:=false
	var errou:=false
	var reteve:=false
	var resgate:=false
	var viu_canal:=false
	var no_painel:=0
	var maior:=0
	var atacou:=false
	var falha_tecla:=false
	piloto_torre.tecla=true
	piloto_torre.perder_peca=true
	piloto_torre.demonstrar=true
	piloto_torre.deixar_passar=true
	seed(8463)
	for i in 49000:
		if g.screen=="story_result":break
		if g.screen!="run":
			check(false,"Tela inesperada "+g.screen)
			break
		var a=b.rota
		if not b.ativo():
			if b.fase==b.Parte.RUA:
				if a.volta>=3 and not reteve:
					reteve=true
					check(g.runner.city_signals.size()==1 and a.fusiveis_vistos==2,"Reter o primeiro e repetir só a peça perdida")
				if controle and a.volta>=3:break
				piloto_torre.correr(g)
			else:
				viu_canal=true
				maior=maxi(maior,a.marco)
				piloto_torre.correr(g)
		elif b.fase==b.Parte.PAINEL and not painel:
			painel=true
			no_painel=g.runner.active_count()
			check(g.runner.city_signals.size()==2 and a.volta==3 and a.fusiveis_vistos==3,"Chegar com as duas peças na terceira volta")
			check(g.runner.completed_tunnels==RotaCidade.ARRIVAL_TUNNEL+9 and g.runner.distance()>=floori(RotaCidade.tower_finish(9)/30.),"Pista percorreu três voltas")
		elif b.fase==b.Parte.ENTRADA and congelado<0.:
			congelado=g.runner.world_px
			check(a.falhas==2,"Impacto no canal e primeira janela perdida")
			check(maior==a.meta and a.vindo==a.meta+3,"Recuperar o eco antes da janela")
			check(b.reserva.size()==no_painel-1,"Perder uma pessoa no canal")
		elif b.fase==b.Parte.DUELO:
			if not pausa and b.golpe==b.Golpe.VINDO:
				var instante:float=b.idade
				toque(KEY_ESCAPE)
				g._physics_process(.52)
				check(g.screen=="pause" and b.idade==instante,"Pausa")
				toque(KEY_ESCAPE)
				pausa=true
			if b.golpe in [b.Golpe.AVISO,b.Golpe.VINDO]:
				girar(b.frente-b.angulo)
				if b.golpe==b.Golpe.VINDO and not b.tentou:
					if not falha_tecla:
						falha_tecla=true
						toque(KEY_SPACE)
					elif b.na_batida() and b.resta()<.24:toque(KEY_SPACE)
			elif b.golpe==b.Golpe.CARGA:
				girar((b.fenda(b.trancas)-b.EIXO).angle()-b.angulo)
				if b.pronto() and b.desvio()<.048:
					girar(0.)
					toque(KEY_SPACE)
			elif b.golpe==b.Golpe.BOTE:
				atacou=true
				if b.defesa_bote() and not b.tentou:toque(KEY_SPACE)
			elif b.golpe==b.Golpe.FALHA and not errou:
				errou=true
				check(b.integridade==b.reserva.size()-1 and b.trancas==0,"O bloqueio cedo custa um único integrante")
			else:girar(0.)
		elif b.fase==b.Parte.PORTA and not resgate:
			resgate=true
			check(not g.story.reached_goal and g.data.story==perfil,"Não adiantar a vitória")
			check(g.runner.world_px==congelado,"A corrida fica congelada na torre")
			check(g.runner.active_count()==b.reserva.size()-1,"As perdas da luta persistem no resgate")
		elif b.fase==b.Parte.ABRACO and b.t>.65:toque(KEY_SPACE)
		g._physics_process(DT)
		g._process(DT)
		if i%480==0:await process_frame
	if controle:
		check(reteve and not b.ativo() and not g.story.reached_goal and g.screen=="run" and not painel,"Sem o segundo fusível há nova volta e nenhum resgate")
	else:
		check(viu_canal and pausa and errou and resgate and reteve and painel,"Rota completa, repetição, pausa e resgate")
		check(atacou==(b.grau!=0) and b.contra==b.grau,"Retaliação conforme o modo")
		check(g.screen=="story_result" and g.story.outcome.get("resgate",false),"Vitória após o resgate")
		check(int(g.data.story.cleared)==2,"Liberou o terceiro capítulo")
		check(b.trancas==3 and b.integridade==b.reserva.size()-1,"Três trancas com o teclado")
		check(g.data.story.energy==perfil.energy,"Retomadas sem gastar energia")
	print("TESTE_TORRE dificuldade=",b.grau," verificações=",checks," voltas=",b.rota.volta," recuos=",b.rota.falhas," trancas=",b.trancas," horda=",b.nomes.size()," falhou=",failed)
	g.queue_free()
	for w in 12:await process_frame
	quit(1 if failed else 0)
