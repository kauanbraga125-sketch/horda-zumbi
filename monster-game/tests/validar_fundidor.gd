extends "res://tests/validar_industria.gd"
## O teste comete um erro em cada um dos quatro tipos, refaz o gesto correto
## e acompanha a luta até a vitória. Sem efeitos ou simulação no modo livre.
const R := preload("res://scripts/industria/reator.gd")

func preparar(r) -> void:
	r.entities.clear()
	r.terrain.reset()
	r.terrain.generated_to=r.world_px+27000.
	r.terrain.segments[0].end=r.terrain.generated_to
	r.next_pattern_world=r.world_px+22000.
	r.bonus_director.reschedule(r.world_px+r.ANCHOR,r.speed)
	r.fabrica.proxima=r.world_px+r.speed*2.48
	r.events.clear()

func combate(nivel:int,fps:int) -> void:
	var g=criar(3,nivel)
	var r=g.runner
	var f=r.fabrica
	var b=f.reator
	var vistos:Dictionary={}
	var antes:int=r.active_count()
	var erros:=0
	var certos:=0
	var dt:=1./fps
	var anterior:=99.
	for trecho in 2:
		preparar(r)
		var segurar:=0.
		var saltou:=false
		var errar:=false
		var fim:=-1.
		var tentativas:=0
		var elo:=0
		var rodadas:=0
		for i in 42*fps:
			if f.acao and tentativas<f.total:
				tentativas=f.total
				errar=not vistos.has(b.poder)
				vistos[b.poder]=true
				saltou=false
				elo=b.elo
				rodadas=f.pontos[2]
				conferir(b.tempo(f)<=anterior+.001,"Intervalo crescente")
				anterior=b.tempo(f)
				conferir(b.poder==b.tipo(f) and b.segundos>1.2,"Poder sem tempo de reação")
			var curto:bool=b.poder==R.Golpe.ONDA
			if f.acao and not saltou and b.segundos<=(.39 if curto else .61):
				saltou=true
				if (b.poder!=R.Golpe.RAIO)!=errar:
					r.jump()
					segurar=.067 if curto else .74
			var acao:int=f.acao
			r.advance(dt,segurar>0.)
			segurar-=dt
			g.story.observe(g)
			r.events.clear()
			if acao and not f.acao:
				conferir(b.lancou and b.sinal and b.esquivou!=errar,"Ataque sem aviso ou manobra não reconhecida")
				if errar:
					erros+=1
					conferir(elo==b.elo and f.pontos[2]==rodadas and not b.devolucao,"Erro avançou a sequência")
				else:
					certos+=1
					if elo+1==R.SERIES[rodadas].size():
						conferir(b.devolucao and b.elo==0 and f.pontos[2]==rodadas+1,"Falhou ao refletir")
					else:
						conferir(not b.devolucao and b.elo==elo+1 and f.pontos[2]==rodadas,"Retorno antes de completar a série")
			if not f.objetivo() and fim<0.:fim=r.elapsed
			if (fim>0. and r.elapsed-fim>2.9) or r.dead:break
		conferir(f.pontos[2]==trecho+2 and b.refletiu and not r.dead,"Retorno do trecho %d"%trecho)
		atravessar(g)
	conferir(erros==4 and certos==9 and antes-r.active_count()==4,"Dano incorreto")
	conferir(f.venceu and f.cena==F.Tomada.VALE and not g.story.reached_goal,"Vitória antes do portão")
	f.cinema(g,.1,true)
	conferir(g.story.outcome.get("won",false) and g.data.story.cleared==3,"Pular o final não concluiu a fase")
	print("Fundidor ",nivel," a ",fps," Hz | ",certos," desvios | ",erros," erros")
	g.free()

func passagem() -> void:
	var g=criar(3,1)
	var r=g.runner
	var f=r.fabrica
	bom(r)
	var proximo:int=f.reator.tipo(f)
	atravessar(g)
	atravessar(g)
	conferir(f.repeticoes==1 and f.reator.elo==1 and f.reator.tipo(f)==proximo,"Perdeu progresso da sequência")
	preparar(r)
	r.world_px=r.current_tunnel().entry-3.1*r.speed
	f.proxima=r.world_px
	f.oferecer(r)
	conferir(f.acao==0,"Golpe no túnel")
	g.start_run(2)
	conferir(not g.runner.fabrica.ativo and g.runner.fabrica.chefe()==-1,"Fundidor no modo livre")
	g.free()

func cenas() -> void:
	var menu=load("res://tests/menu_industria.tscn").instantiate()
	root.add_child(menu)
	menu.abrir(2)
	var g=menu.jogo
	g.set_process(false)
	g.set_physics_process(false)
	var r=g.runner
	var f=r.fabrica
	conferir(f.cena==F.Tomada.REATOR and f.chefe()==1 and f.fundo==5,"Entrada da fundição")
	for tomada in [F.Tomada.REATOR,F.Tomada.VALE]:
		var antes:float=r.elapsed
		for q in range(1,int(F.TEMPOS[tomada]*4.)):
			f.cinema(g,.25)
			g.configure_layout()
			g.queue_redraw()
			await process_frame
			conferir(f.cena==tomada and r.elapsed==antes,"A cena moveu a pista")
		if tomada==F.Tomada.REATOR:
			g.jump_held=true
			f.cinema(g,F.TEMPOS[tomada]-f.tempo+.01)
			conferir(not g.jump_held and f.cena==0 and g.industria.acervo.has("fundidor"),"Fundidor ou entrada ausente")
			var normal:=false
			for q in 60*28:
				r.advance(1./60.)
				g.story.observe(g)
				r.events.clear()
				normal=normal or not r.entities.is_empty()
				if f.acao or r.dead:break
			conferir(f.acao and normal and not r.dead,"Sem ataque na pista normal")
			# Nova partida para chegar ao fim sem o ataque acima.
			menu.retornar()
			menu.abrir(2)
			g=menu.jogo
			g.set_process(false)
			g.set_physics_process(false)
			r=g.runner
			f=r.fabrica
			f.cinema(g,0.,true)
			for i in 5:bom(r)
			atravessar(g)
			for i in 4:bom(r)
			atravessar(g)
		else:
			conferir(g.industria.acervo.has("travessia") and g.industria.acervo.has("vulto"),"Fuga sem arte")
			f.cinema(g,1.)
			conferir(not g.industria.acervo.has("travessia") and g.data.story.cleared==3,"Final sem liberação")
	menu.free()

func executar() -> void:
	for nivel in 3:
		for fps in [30,60]: combate(nivel,fps)
	passagem()
	await cenas()
	for i in 5:await process_frame
	print("FUNDIDOR  |  %d verificações  |  %d falhas"%[total,falhas])
	quit(1 if falhas else 0)
