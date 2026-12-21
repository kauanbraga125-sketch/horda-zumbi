extends SceneTree
## Perfil descartável. O salto, o relógio da pista e o julgamento são os da campanha.
const Desenho = preload("res://scripts/industria/gaiola.gd")
const Turno = preload("res://scripts/industria/turno.gd")
var erros := 0
var n := 0

func conferir(valor: bool, nome: String) -> void:
	n += 1
	if not valor:
		push_error(nome)
		erros += 1

func _initialize() -> void:
	call_deferred("executar")

func arte() -> void:
	var img := Image.new()
	var ok := img.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/industria/gaiola.webp"))
	conferir(ok==OK and img.get_size()==Vector2i(768,512),"Atlas da gaiola")
	if ok!=OK: return
	var recorte := img.get_region(Rect2i(144,218,236,165))
	conferir(recorte.get_used_rect().size==Vector2i.ZERO,"O interior da gaiola precisa ser transparente")
	for parte in [Desenho.CASCO,Desenho.TRINCO,Desenho.ELOS,Desenho.TERMINAL]:
		conferir(img.get_region(Rect2i(parte)).get_used_rect().has_area(),"Peça do atlas em branco")
	var p := Vector2(340,398)
	var limite := 0.
	var minimo := 1000.
	var maximo := 0.
	var anterior := p
	var salto := 0.
	for i in 540:
		var t := i/60.
		var tr := Desenho.pose(p,166.,t,1.93,-1.,false)
		var q: Vector2 = tr*Desenho.FECHO
		limite = maxf(limite,absf(q.x-p.x))
		minimo = minf(minimo,q.x)
		maximo = maxf(maximo,q.x)
		if i>0: salto = maxf(salto,q.distance_to(anterior))
		anterior = q
	conferir(maximo-minimo>10.,"A gaiola precisa balançar")
	conferir(limite<16.,"O fecho saiu da área do salto")
	conferir(salto<2.,"Descontinuidade no balanço")
	conferir(Desenho.pose(p,166.,8.,2.,-1.,false).is_equal_approx(Desenho.pose(p,166.,8.,2.,0.,false)),"Posição no impacto")
	conferir(Desenho.caminho(0.)==Vector2.ZERO,"Primeiro ponto do voo")
	conferir(Desenho.caminho(Desenho.FIM-Desenho.SOLTURA).y < -900.,"O pássaro some antes de sair do quadro")
	print("Desvio máximo do cadeado em pixels de jogo ",limite)

func jogar(nivel: int) -> void:
	var g = load("res://tests/jogar_industria.tscn").instantiate()
	g.nivel = nivel
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	var r = g.runner
	var f = r.fabrica
	conferir(f.cena==Turno.Tomada.ENTRADA,"Abertura")
	var trio: Array = f.bando.duplicate()
	conferir(trio[0]!=trio[1] and trio[2]=="ferrugem","Elenco da abertura")
	f.cinema(g,0.,true)
	r.entities.clear()
	r.terrain.reset()
	r.terrain.generated_to=r.world_px+27000.
	r.terrain.segments[0].end=r.terrain.generated_to
	r.next_pattern_world=r.world_px+22000.
	r.bonus_director.reschedule(r.world_px+r.ANCHOR,r.speed)
	var membros: int = r.active_count()
	# A primeira passa intacta. Na próxima, o líder salta com a mesma regra de sempre.
	for tentativa in 2:
		f.proxima=r.world_px+120.
		var antigo: float = f.golpe
		var alvo := -1.
		var saltou := false
		for quadro in 350:
			if f.acao==Turno.Evento.GAIOLA:
				alvo=f.alvo
				if tentativa==1 and not saltou and alvo-r.world_px-r.ANCHOR<=r.speed*.27:
					r.jump()
					saltou=true
			r.advance(1./60.,saltou)
			g.story.observe(g)
			r.events.clear()
			if f.golpe != antigo: break
		conferir(alvo>0. and f.golpe!=antigo,"Julgamento da gaiola")
		conferir(f.trilho_x==alvo and f.alvo<0.,"A gaiola deve continuar no trilho")
		conferir(f.acerto==saltou and f.pontos[0]==tentativa,"Resultado do salto")
		conferir(r.active_count()==membros,"Custo da horda alterado")
		conferir(f.ave_gaiola==trio[0],"Mudou de ave ao errar o salto")
		if saltou: conferir(f.aviso.begins_with(Turno.Aves.nome(trio[0])),"Nome no resgate")
		var ancora: float = f.trilho_x
		for quadro in 148:
			r.advance(1./60.,false)
			g.story.observe(g)
			r.events.clear()
		conferir(f.ave_gaiola==trio[0] and ancora==f.trilho_x and f.pontos[0]==tentativa,"Resgate contado duas vezes ou deslocado")
	f.iniciar_trecho(r)
	conferir(f.ave_gaiola.is_empty() and f.trilho_x<0.,"A gaiola ficou no próximo trecho")
	print("Dificuldade ",nivel," | 1 erro e 1 resgate | Pontos ",f.pontos[0])
	g.free()

func executar() -> void:
	arte()
	for i in 3: jogar(i)
	print("GAIOLA  |  %d verificações  |  %d falhas" % [n,erros])
	quit(0 if erros==0 else 1)

