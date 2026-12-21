extends "res://tests/validar_industria.gd"
## Godot --headless --path . --script res://tests/validar_voo.gd
const Aves = preload("res://scripts/bird_catalog.gd")
const Avenida = preload("res://scripts/avenue_gauntlet.gd")

func pista(g) -> void:
	var r = g.runner
	var f = r.fabrica
	r.entities.clear()
	r.terrain.reset()
	r.terrain.generated_to = r.world_px + 32000.
	r.terrain.segments[0].end = r.terrain.generated_to
	r.next_pattern_world = r.world_px + 30000.
	r.bonus_director.reschedule(r.world_px+r.ANCHOR,r.speed)
	f.proxima = r.world_px + r.speed*.35

func tentativa(g, toques: Array, fps: int) -> void:
	var r = g.runner
	var s = r.sky
	var f = r.fabrica
	var inicio: int = r.flights
	var anterior: int = f.pontos[1]
	var saltou := false
	var pulsos := 0
	var tocou := false
	var distancia := INF
	var altura := 0.
	for quadro in fps*15:
		var segurar: bool = s.pending and s.pad_world-r.world_px-r.ANCHOR <= r.speed*1.27
		if segurar and not saltou:
			r.jump()
			saltou = true
		if s.active:
			if pulsos < toques.size() and s.age >= toques[pulsos]:
				r.jump()
				pulsos+=1
			altura = maxf(s.altitude,altura)
			for m in r.members:
				if m.falling or m.get("agourinho_hidden",false): continue
				var p: Vector2 = f.rele.posicao(r,s.age)
				distancia = minf(distancia, (Vector2(m.x,m.y-53.)-p).length())
		r.advance(1./fps,segurar)
		g.story.observe(g)
		r.events.clear()
		if s.active and f.dado: tocou = true
		if r.flights>inicio and not s.active: break
		if r.dead or f.cena: break
	var alvo: bool = not toques.is_empty()
	print("Nível ", f.nivel," fps ",fps," impulsos ",pulsos," pico ",snappedf(altura/30.,.1)," desvio ",snappedf(distancia,.1)," pontos ",f.pontos[1]," mola ",r.flights," v ",r.speed)
	conferir(saltou and r.flights==inicio+1 and not s.active and not r.dead,"Mola e pouso")
	conferir(tocou==alvo and f.pontos[1]==anterior+int(alvo),"Um ponto só quando o corpo alcança o relé")
	conferir(f.rele.estado == f.rele.Estado.INATIVO,"Alvo antigo após pouso")

func voo(nivel: int, fps: int) -> void:
	var g = criar(2,nivel)
	var r = g.runner
	var f = r.fabrica
	pista(g)
	if nivel==1 and fps==60:
		# A altura sozinha não concede o item, nem mesmo em um frame de pico.
		var pico: float = r.sky.peak
		r.sky.active = true
		r.sky.peak = 2000.
		g.story.observe(g)
		conferir(f.pontos[1]==0,"Pico sem contato")
		r.sky.active = false
		r.sky.peak = pico
		f.total = 6
		tentativa(g,[],fps)
		conferir(f.objetivo()==F.Evento.VOO,"Missão continua após o erro")
	tentativa(g,[.85],fps)
	conferir(f.pontos[1]==1 and f.altura_voo()==[38,41,44][nivel],"Segunda meta mais alta")
	if nivel==1 and fps==60:
		tentativa(g,[],fps)
		conferir(f.pontos[1]==1,"Errar a segunda não apaga a primeira")
	tentativa(g,[.85,1.6],fps)
	conferir(f.pontos[1]==2 and f.objetivo()!=F.Evento.VOO,"Dois relés terminam a coleta")
	g.free()

func mercado() -> void:
	var g = criar(2)
	var d: Dictionary = g.data
	d.eyes = 60
	d.player_level = 99
	conferir(not Aves.buy_access(d) and d.eyes==60,"Comprar só após a fase 2")
	conferir(g.runner.bird.id=="ferrugem" and Aves.copies(d,"ferrugem")==1,"O resgate mantém o companheiro")
	Avenida.grant(d,32)
	d = g.validate_save(JSON.parse_string(JSON.stringify(d)))
	conferir(not Aves.has_access(d) and Aves.copies(d,"maquinista")==1,"Prêmios não compram acesso no carregamento")
	var legado: Dictionary = d.duplicate(true)
	legado.erase("bird_access")
	conferir(Aves.has_access(g.validate_save(legado)),"Coleção antiga sem campo")
	legado.bird_access=true
	conferir(Aves.has_access(g.validate_save(legado)),"Compra anterior")
	d.eyes = 29
	d.story.industrial_done = 2
	conferir(not Aves.buy_access(d) and d.eyes==29,"Saldo insuficiente")
	d.eyes=30
	conferir(Aves.buy_access(d) and d.eyes==0,"Preço exato")
	d.eyes=60
	d = g.validate_save(JSON.parse_string(JSON.stringify(d)))
	conferir(Aves.has_access(d) and not Aves.buy_access(d) and d.eyes==60,"Reabertura sem nova cobrança")
	conferir(Aves.copies(d,"ferrugem")==1 and Aves.copies(d,"maquinista")==1,"Companheiros preservados")
	d.story.cleared = 3
	d.story.industrial_done = 0
	conferir(Aves.Economy.aviary(d).is_empty(),"Capítulo completo")
	g.free()

func colisao() -> void:
	var g = criar(2)
	var r = g.runner
	var f = r.fabrica
	var alvo = f.rele
	var s = r.sky
	pista(g)
	conferir(r.sewer.encounter.offer(r,true,"space"),"Trampolim de campanha")
	s.begin(r,r.members[0])
	var p: Vector2 = alvo.posicao(r,s.age)
	var m: Dictionary = r.members[0]
	m.y = p.y+53.
	s.altitude = alvo.metros*30.
	s.peak = s.altitude
	g.story.observe(g)
	alvo.testar(r,{},0.,0.)
	conferir(not f.dado and f.pontos[1]==0,"Altura do relé sem cruzar a posição horizontal")
	m.x = p.x
	m.agourinho_hidden = true
	alvo.testar(r,{},0.,0.)
	conferir(f.pontos[1]==0,"Membro oculto")
	m.agourinho_hidden = false
	m.x = p.x+82.
	alvo.testar(r,{m.id:Vector2(m.x,m.y)},164.,.07)
	alvo.testar(r,{m.id:Vector2(m.x,m.y)},164.,.07)
	conferir(f.pontos[1]==1,"Cruzamento entre quadros conta uma única vez")
	g.data.industrial_scenarios = [2]
	g.start_run(2)
	conferir(r.sewer.encounter.offer(r,true,"space"),"Trampolim livre")
	s.begin(r,r.members[0])
	conferir(r.fabrica.rele.estado==alvo.Estado.INATIVO and s.objects.any(func(o):return o.kind=="balloon"),"Voo livre mantém o balão sem relé")
	g.free()

func executar() -> void:
	colisao()
	mercado()
	for nivel in 3:
		voo(nivel,60)
	voo(1,30)
	print("VOO E NINHO | ",total," verificações | ",falhas," falhas")
	quit(int(falhas>0))

