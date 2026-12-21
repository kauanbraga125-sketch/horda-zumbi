extends "res://tests/validar_industria.gd"
## Usa a corrida e o salto reais. Simulamos a coleta dos relés para isolar o
## combate das missões de voo, que são verificadas em validar_voo.gd.
const D = preload("res://scripts/industria/duelo.gd")

func laboratorio(nivel: int):
	var g = criar(2,nivel)
	var f = g.runner.fabrica
	conferir(f.resistencia()==4,"Resistência incorreta")
	atravessar(g)
	conferir(f.chefe()==-1 and f.objetivo()==F.Evento.VOO,"Ataque nas chaminés")
	atravessar(g)
	conferir(f.chefe()==0 and f.objetivo()==F.Evento.VOO,"Faltam dois relés")
	bom(g.runner)
	conferir(f.objetivo()==F.Evento.VOO,"Falta um relé")
	bom(g.runner)
	conferir(f.objetivo()==F.Evento.TONEL and f.fundo==4,"Laboratório sem caixa")
	return g

func pista(r) -> void:
	r.entities.clear()
	r.terrain.reset()
	r.terrain.generated_to=r.world_px+27000.
	r.terrain.segments[0].end=r.terrain.generated_to
	r.next_pattern_world=r.world_px+22000.
	r.bonus_director.reschedule(r.world_px+r.ANCHOR,r.speed)
	r.fabrica.proxima=r.world_px+r.speed*2.67
	r.events.clear()

func combate(nivel: int, fps: int) -> void:
	var g = laboratorio(nivel)
	var r = g.runner
	var f = r.fabrica
	pista(r)
	var d = f.duelo
	var antes: int = r.active_count()
	var tentativa := 0
	var segurar := 0.
	var dt := 1./fps
	var esquivas := 0
	var pegas := 0
	var voltas := 0
	var acertos := 0
	var erros := 0
	var anterior := 9999.
	var concluido := -1.
	var visto := false
	var testados := {}
	var errar := false
	var acao_feita := false
	var antes_do_erro := 0
	for passo in 49*fps:
		if f.acao==F.Evento.TONEL and f.total>tentativa:
			tentativa=f.total
			errar = not testados.has(d.tipo)
			testados[d.tipo] = true
			acao_feita = false
			antes_do_erro = f.devolvidos
		if d.estado==D.Etapa.VINDO and not acao_feita:
			var curto:bool = d.tipo==D.Carga.IMA and not errar
			if d.segundos<=(.398 if curto else .61):
				acao_feita=true
				if (d.tipo==D.Carga.PLASMA and errar) or (d.tipo==D.Carga.FOGO and not errar) or d.tipo==D.Carga.IMA:
					r.jump()
					segurar=.067 if curto else .76
		var estado: int = d.estado
		r.advance(dt,segurar>0.)
		segurar-=dt
		g.story.observe(g)
		r.events.clear()
		if d.estado==D.Etapa.VINDO:
			var p: Vector2 = d.trajetoria(r)
			if p.x>anterior+.02 or not p.is_finite(): conferir(false,"A caixa voltou para trás")
			anterior=p.x
			if d.agir(): visto=true
		if d.estado!=estado:
			match d.estado:
				D.Etapa.ARMAR:
					anterior=9999.
					visto=false
					conferir(d.segundos>.77,"Aviso disparou antes de carregar")
				D.Etapa.ERRO:
					erros+=1
					conferir(visto and errar and f.devolvidos==antes_do_erro and f.pontos[1]==2,"Erro sem aviso ou ganhou ponto")
				D.Etapa.ESQUIVA:
					esquivas+=1
					conferir(visto and not errar and f.devolvidos==acertos and f.desvios==esquivas-2*acertos,"Esquiva simples virou dano")
				D.Etapa.PEGAR:
					conferir(f.desvios==2 and esquivas==2*(acertos+1),"Pegou antes da terceira esquiva")
					pegas+=1
					conferir(visto and not errar and d.portador==r.members[r.leader_index()].id,"Pegada sem líder")
					conferir(d.mao(r,0.).is_equal_approx(d.origem),"Descontinuidade na pegada")
				D.Etapa.DEVOLVER:
					voltas+=1
					conferir(d.arco(r,D.SOLTAR).is_equal_approx(d.saida),"Descontinuidade na largada")
					conferir(d.arco(r,D.IMPACTO).distance_to(d.fecho(r))<.05,"Arco não chega ao fecho")
				D.Etapa.ACERTO:
					acertos+=1
					conferir(r.elapsed-d.pegou>=D.IMPACTO and r.elapsed-d.pegou<D.IMPACTO+dt+.002,"Instante de impacto")
					conferir(f.devolvidos==acertos and f.acao==F.Evento.NADA,"Pontuação do impacto")
					conferir(d.toque.distance_to(d.fecho(r))<5.,"Impacto deslocado")
		if d.estado in [D.Etapa.PEGAR,D.Etapa.DEVOLVER] and (f.devolvidos!=acertos or f.pontos[1]!=2):
			conferir(false,"Ponto antes do impacto")
			break
		if f.falta()==0:
			if concluido<0.: concluido=r.elapsed
			if r.elapsed-concluido>4.: break
		if r.dead: break
	print("Dificuldade ",nivel," | ",fps," Hz | ",erros," erros | ",pegas," pegadas | ",voltas," devoluções | ",acertos," impactos")
	conferir(erros==3 and r.active_count()==antes-3,"Cada erro deve causar dano uma vez")
	conferir(esquivas==8 and f.desvios==0 and pegas==4 and pegas==voltas and voltas==acertos and acertos==f.resistencia() and testados.size()==3,"Sequência incompleta")
	conferir(f.devolvidos==acertos and f.falta()==0 and f.objetivo()==F.Evento.NADA,"Gorila não foi libertado")
	atravessar(g)
	conferir(f.fase==2 and f.chefe()==1 and f.duelo.estado==D.Etapa.ESPERA,"Saída para a fundição")
	g.free()

func repetir() -> void:
	var g = laboratorio(2)
	var r = g.runner
	var f = r.fabrica
	for i in 5: bom(r)
	atravessar(g)
	conferir(f.fase==1 and f.repeticoes==1 and f.devolvidos==1 and f.desvios==2 and f.pontos[1]==2,"Repetição apagou os impactos")
	conferir(f.objetivo()==F.Evento.TONEL and f.duelo.estado==D.Etapa.ESPERA,"Ataque atravessou o túnel")
	pista(r)
	var t = r.current_tunnel()
	r.world_px=t.entry-r.speed*3.6
	f.proxima=r.world_px
	f.oferecer(r)
	conferir(f.acao==F.Evento.NADA,"Caixa junto à entrada do túnel")
	g.start_run(2)
	conferir(not g.runner.fabrica.ativo and g.runner.fabrica.chefe()==-1,"Gorila no modo livre")
	g.free()

func cenas(g) -> void:
	var f = g.runner.fabrica
	var antes:int = g.runner.active_count()
	for cena in [F.Tomada.CHAMINES,F.Tomada.MACACO]:
		f.cortar(cena)
		# Força o desenho real de todos os planos, incluindo a demonstração
		# das três manobras. A simulação de pista permanece parada.
		for t in ([.43,1.7,2.39,3.58,4.1,6.3,7.25] if cena==F.Tomada.CHAMINES else [.48,1.08,2.26,3.74,4.91,5.4,6.8,7.35,8.71,9.51,11.55,12.12]):
			f.cinema(g,t-f.tempo)
			g.configure_layout()
			g.queue_redraw()
			await process_frame
			conferir(f.cena==cena and f.devolvidos==0 and g.runner.active_count()==antes,"A cena alterou a partida")
		conferir(g.industria.acervo.has("vigias_do_ceu"),"Retratos não carregados")
		g.jump_held = true
		f.cinema(g,F.TEMPOS[cena]-f.tempo+.01)
		conferir(f.cena==F.Tomada.PISTA and not g.jump_held,"A cena não liberou a pista")
		conferir(not g.industria.acervo.has("vigias_do_ceu") and not g.industria.acervo.has("sinal-pisos"),"Texturas da cena ainda ativas")
		f.cortar(cena)
		g.jump_held = true
		f.cinema(g,.5)
		f.cinema(g,0.,true)
		conferir(f.cena==F.Tomada.PISTA and f.pontos[1]==2 and not g.jump_held,"Pular cena não pode contar como pulo")


func atalho() -> void:
	var menu = load("res://tests/menu_industria.tscn").instantiate()
	root.add_child(menu)
	menu.nivel=2
	menu.abrir(1,true)
	var g = menu.jogo
	g.set_process(false)
	g.set_physics_process(false)
	var r = g.runner
	var f = r.fabrica
	conferir(f.cena==F.Tomada.MACACO and f.fundo==4 and f.tunel==4 and f.visitados==5,"Atalho não chegou ao laboratório")
	conferir(f.objetivo()==F.Evento.TONEL and f.resistencia()==4 and f.devolvidos==0,"Atalho pulou combate")
	conferir(r.current_tunnel().number==5 and f.fase==1 and r.speed>380.,"Percurso da fase de teste")
	await cenas(g)
	var normal := false
	for i in 60*28:
		r.advance(1./60.)
		g.story.observe(g)
		r.events.clear()
		normal = normal or not r.entities.is_empty()
		if f.acao==F.Evento.TONEL or r.dead: break
	conferir(f.acao==F.Evento.TONEL and not r.dead and normal,"Primeiro ataque na pista com obstáculos")
	menu.free()

func alturas() -> void:
	var d=D.new()
	for nivel in 3:
		d.tipo = D.Carga.FOGO
		conferir(not d.acerta(nivel,0.) and d.acerta(nivel,204.),"Fogo rasteiro")
		d.tipo = D.Carga.PLASMA
		conferir(d.acerta(nivel,0.) and not d.acerta(nivel,80.),"Plasma alto")
		d.tipo = D.Carga.IMA
		conferir(not d.acerta(nivel,0.) and d.acerta(nivel,108.) and not d.acerta(nivel,188.),"Passagem central")
		for toque in [.04,.08,.105]:
			var perfil=HordeBalance.jump_profile(toque)
			for tempo in [.24,.31,.38,.44,.49]:
				var altura:float=-perfil.samples[roundi(tempo*120.)].y
				conferir(d.acerta(nivel,altura),"Toque curto fora da abertura %f %f %f" % [toque,tempo,altura])

func executar() -> void:
	alturas()
	await atalho()
	for nivel in 3:
		for fps in [30,60]: combate(nivel,fps)
	repetir()
	for i in 5:await process_frame
	print("GORILA  |  %d verificações  |  %d falhas" % [total,falhas])
	quit(1 if falhas else 0)
