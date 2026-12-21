extends SceneTree
## Saltos reais. Pista plana e sem bônus para isolar as três travas do capítulo.
const D=preload("res://scripts/industria/desafio.gd")
const T=preload("res://scripts/industria/turno.gd")
var g
var r
var f
var falhas:=0
var total:=0
var rodada:=0

func conferir(ok:bool,msg:String):
	total+=1
	if not ok:
		falhas+=1
		if falhas<15: push_error(msg)

func _initialize():call_deferred("rodar")

func iniciar(nivel:int):
	g=load("res://tests/jogar_industria.tscn").instantiate()
	g.nivel=nivel
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	r=g.runner
	f=r.fabrica
	f.cinema(g,0,true)

func preparar():
	r.entities.clear()
	r.terrain.reset()
	r.terrain.generated_to=r.world_px+27000.
	r.terrain.segments[0].end=r.terrain.generated_to
	r.next_pattern_world=r.world_px+22000.
	r.bonus_director.reschedule(r.world_px+r.ANCHOR,r.speed)
	f.proxima=r.world_px+r.speed*.35
	r.events.clear()

func tunel():
	r.ensure_tunnels(r.world_px+50000.)
	var t:Dictionary=r.current_tunnel()
	r.world_px=t.entry+t.length+1.
	r.update_tunnels(true)
	g.story.observe(g)
	r.speed=HordeDirector.stage_speed(r.completed_tunnels)
	r.cruise_speed=r.speed
	r.last_effective_speed=r.speed
	conferir(f.trilho_x<0. and f.trava.origens.is_empty(),"O efeito ficou no outro túnel")

func jogar(indice:int,antecedencia:float,esperado:bool,custo:int,variar:=false):
	preparar()
	var antes:int=r.active_count()
	var chefe:int=r.members[r.leader_index()].id
	var ave:String=f.bando[indice]
	var golpe:float=f.golpe
	var saltou:=false
	var pulos:=0
	var aviso:=false
	var sinais:=0
	var perdas:=0
	var contagem:=0
	var ficou_verde:=false
	for frame in 360:
		if f.acao==T.Evento.GAIOLA:
			if not aviso:
				aviso=true
				conferir(f.trava.tipo==indice and f.ave_gaiola==ave,"Oferta errada")
				if indice==1:
					conferir(f.trava.alternativa==(antes<=2),"Preço inicial")
					if variar:
						r.add_member(0,false)
						r.add_member(0,false)
						antes+=2
			var falta:float=(f.alvo-r.world_px-r.ANCHOR)/r.speed
			if f.trava.livre():ficou_verde=true
			if not saltou and antecedencia>0. and falta<=antecedencia:
				if indice==2:conferir(f.trava.livre()==esperado,"Sinal na decolagem")
				r.jump()
				saltou=true
				pulos=25
		r.advance(1./60.,pulos>0)
		pulos-=1
		g.story.observe(g)
		for e in r.events:
			if e.type=="industrial_ready":sinais+=1
			if e.type=="hit" and e.cause=="gaiola":perdas+=1
			if e.type=="industrial_hit":contagem+=1
		r.events.clear()
		if f.golpe!=golpe: break
	conferir(aviso and f.golpe!=golpe,"A gaiola não foi julgada")
	conferir(f.acerto==esperado and f.pontos[0]==indice+int(esperado),"Resultado do salto")
	conferir(f.ave_gaiola==ave and contagem==int(esperado),"Ave ou evento de resgate")
	conferir(not r.dead and r.active_count()==antes-custo and perdas==custo,"Custo cobrado")
	conferir(f.trava.pago==custo and f.trava.origens.size()==custo,"Almas da retaguarda")
	conferir(not r.member_by_id(chefe).is_empty(),"Perda do líder")
	if indice==2:conferir(ficou_verde and sinais==1,"Janela e som da descarga")
	for j in 108:
		r.advance(1./60.,false)
		g.story.observe(g)
		r.events.clear()
	conferir(f.pontos[0]==indice+int(esperado) and r.active_count()==antes-custo,"Contabilização duplicada")
	print("Trava ",indice," | ",ave," | ",f.aviso," | ",antes," -> ",r.active_count())

func rodar():
	const Pecas = preload("res://scripts/industria/ferragens.gd")
	var img := Image.new()
	var status:=img.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://assets/art/industria/travas.webp"))
	conferir(status==OK and img.get_size()==Vector2i(627,627) and img.get_pixel(0,0).a==0.,"Arte das travas")
	for src in [Pecas.FERRO,Pecas.RAIO,Pecas.ISOLADOR,Pecas.ELOS]:
		conferir(Rect2i(Vector2i.ZERO,img.get_size()).encloses(Rect2i(src)) and img.get_region(Rect2i(src)).get_used_rect().has_area(),"Recorte do atlas")
	for nivel in 3:
		iniciar(nivel)
		var trio:Array=f.bando.duplicate()
		jogar(0,.31,true,0)
		jogar(1,-1.,false,0)
		tunel()
		r.shields=1
		jogar(1,.32,true,2)
		conferir(r.shields==1,"O sacrifício consumiu o escudo")
		jogar(2,.90,false,0)
		tunel()
		conferir(f.repeticoes>0 and f.fase==0 and f.bando==trio and f.pontos[0]==2,"Progresso após errar")
		jogar(2,.31,true,0)
		tunel()
		conferir(f.fase==1 and f.cena==T.Tomada.ASAS and f.bando==trio,"Passagem de fase")
		conferir(g.data.bird_copies.get("ferrugem",0)==1,"Recompensa duplicada")
		g.free()
		var anterior:=1.
		for velocidade in [305.,500.,750.,984.,1350.]:
			var janela:=D.abertura(nivel,velocidade)
			conferir(janela<=anterior and janela>.41,"Janela progressiva e alcançável")
			anterior=janela
	iniciar(1)
	f.pontos[0]=2
	jogar(2,.08,false,0)
	jogar(2,.32,true,0)
	g.free()
	for vivos in [1,2,3,2]:
		iniciar(1)
		r.members.resize(vivos)
		r.cached_active=-1
		r.refresh_formation()
		f.pontos[0]=1
		var recrutou:bool=rodada==3
		jogar(1,.32,true,2 if vivos==3 else 0,recrutou)
		g.free()
		rodada+=1
	print("TRAVAS | %d verificações | %d falhas" % [total,falhas])
	quit(0 if falhas==0 else 1)

