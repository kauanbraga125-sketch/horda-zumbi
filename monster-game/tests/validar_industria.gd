extends SceneTree
## Campanha real em memória. Para a parte de física, isola só a pista do trampolim.
const F = preload("res://scripts/industria/turno.gd")
const S = preload("res://scripts/story_campaign.gd")
var falhas := 0
var total := 0
func conferir(ok: bool, detalhe: String) -> void:
	total += 1
	if not ok:
		falhas += 1
		if falhas <= 12: push_error(detalhe)

func _initialize() -> void:
	call_deferred("executar")

func criar(fase: int = 1, dificuldade: int = 1):
	var g = load("res://tests/jogar_industria.tscn").instantiate()
	g.iniciar_fase = fase
	g.nivel = dificuldade
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.runner.fabrica.cinema(g,0,true)
	return g

func atravessar(g) -> void:
	var r = g.runner
	var f = r.fabrica
	r.ensure_tunnels(r.world_px + 50000.)
	var t: Dictionary = r.current_tunnel()
	var n: int = t.number
	r.world_px = t.entry + t.length * .55
	r.update_tunnels(true)
	g.story.observe(g)
	g.story.observe(g)
	conferir(f.passagens == n and f.tunel == n-1, "Meio do túnel contado duas vezes")
	r.world_px = t.entry + t.length + .1
	r.update_tunnels(true)
	g.story.observe(g)
	conferir(f.tunel == n and r.tunnel_number() == n,"Saída do túnel %d" % n)
	if f.cena != F.Tomada.VALE: f.cinema(g,0,true)

func bom(r) -> void:
	var f = r.fabrica
	f.julgar(r,true,f.objetivo(), Vector2(238,320))

func campanha() -> void:
	var g = criar()
	var r = g.runner
	var f = r.fabrica
	conferir(f.ativo and f.fundo == 0 and f.fase == 0,"Prólogo")
	g.data.wallet = 90000
	conferir(not g.comprar_industria(1),"Mercado antes da missão")
	bom(r)
	bom(r)
	atravessar(g)
	conferir(f.fundo == 1 and f.pontos[0] == 2,"Gaiolas")
	bom(r)
	atravessar(g)
	conferir(f.fase == 1 and f.fundo == 2 and not g.data.bird_access,"Ferrugem não compra o Ninho")
	conferir(g.data.story.industrial_done == 1 and r.bird.id != "", "Ferrugem")
	for i in 5: F.Livro.migrar(g.data)
	conferir(g.data.bird_copies.ferrugem == 1,"Duplicou o pássaro")
	conferir(g.comprar_industria(0) and not g.comprar_industria(2), "Bloqueio da segunda fase")
	bom(r)
	atravessar(g)
	bom(r)
	conferir(f.objetivo() == F.Evento.NADA,"Gorila adiantado")
	atravessar(g)
	conferir(f.fundo == 4 and f.chefe() == 0,"Laboratório")
	for i in f.resistencia()*3: bom(r)
	atravessar(g)
	var retomada = g.validate_save(JSON.parse_string(JSON.stringify(g.data)))
	var s: Dictionary = retomada.story
	conferir(0 in retomada.industrial_scenarios and retomada.bird_copies.get("ferrugem") == 1, "Perfil serializado")
	var curso: Dictionary = F.Livro.curso(retomada,2,1)
	conferir(curso.stage == 5 and curso.offset == r.distance(),"Distância ao retomar")
	conferir(s.industrial_done == 2 and s.industrial_tunnel == 5 and s.industrial_meters == r.distance() and s.industrial_horde.size()>0,"Retomada da fase 3")
	conferir(f.fase == 2 and f.fundo == 5 and f.chefe() == 1,"Fundidor")
	bom(r)
	conferir(f.objetivo() == F.Evento.ARCO,"Ataque alto")
	for i in 4: bom(r)
	atravessar(g)
	conferir(f.fundo == 6 and f.falta() == 1,"Núcleo")
	atravessar(g)
	conferir(f.fundo < 5 and f.falta() == 1 and f.repeticoes == 1 and r.course_profile().stage == 7,"Loop sem reiniciar dificuldade")
	for i in 4: bom(r)
	atravessar(g)
	conferir(f.venceu and f.cena == F.Tomada.VALE and g.data.story.cleared == 2,"O Vulto deve aparecer no Vale")
	f.cinema(g,F.TEMPOS[F.Tomada.VALE])
	conferir(g.story.outcome.get("won",false) and g.data.story.cleared == 3 and F.Livro.etapa(g.data)==3,"Vitória e próximo capítulo")
	var dinheiro: int = g.data.wallet
	g.story.save_progress(g)
	conferir(dinheiro == g.data.wallet,"Recompensa repetida")
	g.data.wallet = 100000
	for id in 7: conferir(g.comprar_industria(id),"Cenário do Mercado %d"%id)
	g.start_run(2)
	conferir(not r.fabrica.ativo and not r.is_story_course() and r.fabrica.chefe() == -1,"Free Play sem chefe")
	for id in 7: conferir(id in r.fabrica.livre,"Rota livre %d"%id)
	g.free()

func movimento() -> void:
	var g = criar(2)
	var r = g.runner
	var f = r.fabrica
	r.entities.clear()
	r.terrain.reset()
	r.terrain.generated_to = r.world_px + 23000.
	r.terrain.segments[0].end = r.terrain.generated_to
	r.next_pattern_world = r.world_px + 22000.
	r.bonus_director.reschedule(r.world_px+r.ANCHOR,r.speed)
	var saltou := false
	var voo := false
	var impulso := false
	for quadro in 1200:
		var segurar: bool = r.sky.pending and r.sky.pad_world-r.world_px-r.ANCHOR <= r.speed*1.27
		if segurar and not saltou:
			r.jump()
			saltou = true
		if r.sky.active:
			voo = true
			if r.sky.age > .85 and not impulso:
				r.jump()
				impulso = true
		r.advance(1./60.,segurar)
		g.story.observe(g)
		r.events.clear()
		if f.pontos[1]: break
	print("Trampolim ", saltou, " | voo ", voo, " | pico em m ",r.sky.peak/30., " | relé ",f.pontos[1])
	conferir(saltou and voo and f.pontos[1] == 1,"Trampolim e primeiro relé")
	g.free()

func perigos() -> void:
	var dados = MonsterCatalog.defaults()
	var r = HordeRun.new()
	var soma = {}
	for i in 7: soma[i] = {}
	for rodada in 16:
		for indice in 7:
			var qual := 0 if indice < 2 else 1 if indice < 5 else 2
			var cfg := F.Livro.curso(dados,qual,rodada%3)
			cfg.stage = indice
			r.start(dados.levels,3117+rodada*10+indice,0,[2],[0,1],[3],{},2,cfg)
			r.fabrica.fundo = indice
			var t: Dictionary = r.current_tunnel()
			conferir(t.number == indice+1 and is_equal_approx(t.entry,HordeRun.tunnel_spacing(indice+1)),"Distância de cada cenário")
			for j in 64:
				if r.next_pattern_world >= t.entry - 1200.: break
				r.world_px=maxf(r.world_px,r.next_pattern_world-710.)
				r.spawn_next_pattern()
			for e in r.entities:
				if e.kind in ["bomb","gap","collapse","crate","air_bomb"]:
					soma[indice][e.kind] = soma[indice].get(e.kind,0)+1
	for i in 7:
		for tipo in ["bomb","gap","crate"]:
			conferir(soma[i].get(tipo,0) > 0, "Faltou %s em %d" % [tipo, i])
	print("Perigos por cenário ",soma)

func misto() -> void:
	var dados = MonsterCatalog.defaults()
	var r = HordeRun.new()
	for inicial in [0,1,2]:
		var mistura = {"city_scenarios":range(3,16),"cemetery_scenarios":[1,2],"industrial_scenarios":range(7)}
		r.start(dados.levels,3117+inicial,0,[0,1,2],[0,1],[3],{},inicial,mistura)
		var vistos := {}
		for i in r.route.size()*2:
			r.ensure_tunnels(r.world_px+50000.)
			var t: Dictionary = r.current_tunnel()
			var id: int = r.fabrica.visivel(r)
			if id >= 0:
				vistos[id] = vistos.get(id,0)+1
				var opcoes := {}
				t.ameacas = 0
				for j in 3: opcoes[r.Distritos.obstaculo(r,r.world_px+1200.+j*940.)] = true
				conferir(opcoes.has_all(["gap","bomb","crate"]), "Obstáculos do Free Play")
			conferir(id == -1 or r.area()==2, "Índice da fábrica")
			conferir((r.area()==0) == (r.cemetery.sector>=0), "Índice de cemitério")
			conferir((r.area()==1) == (r.city_district()>=0), "Índice de cidade")
			r.world_px=t.entry+t.length+.1
			r.update_tunnels(true)
		for i in 7: conferir(vistos.get(i,0)==2, "Fundo ausente na rota mista")

func teste_menu() -> void:
	var menu = load("res://tests/menu_industria.tscn").instantiate()
	root.add_child(menu)
	menu.set_process(false)
	for i in 3:
		menu.abrir(i)
		var g = menu.jogo
		var r = g.runner
		conferir(g.screen == "run" and r.fabrica.fase == i and r.fabrica.ativo,"Seletor %d"%i)
		r.fabrica.cinema(g,0,true)
		g.perform_action("pause")
		conferir(g.screen=="pause","Pausa")
		menu.retornar()
		await process_frame
	menu.free()

func executar() -> void:
	for i in 32:
		var f = F.new(i+11)
		for passo in 6:
			if passo in [1,4]:
				for _n in 3: f.acertar()
			f.concluir_passagem(passo+1)
		for n in range(7,84):
			var antes: int = f.fundo
			var penultimo: int = f._anterior
			f.concluir_passagem(n)
			conferir(f.fundo != antes and f.fundo != penultimo and not f.venceu and f.visitados == 7 and f.pontos[2] == 0, "Repetição em %d" % n)
	misto()
	perigos()
	campanha()
	movimento()
	await teste_menu()
	print("INDÚSTRIA  |  %d verificações  |  %d falhas" % [total,falhas])
	quit(1 if falhas else 0)

