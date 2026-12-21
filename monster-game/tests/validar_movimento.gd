extends "res://tests/validar_industria.gd"
## Godot 4.8, --headless --path . --script res://tests/validar_movimento.gd
const M = preload("res://scripts/industria/movimento.gd")

func verificar_atlas(g) -> void:
	var tex: Texture2D = g.industria.textura("companhia")
	conferir(tex!=null and tex.has_alpha(),"Atlas com transparência")
	if not tex: return
	var area := Rect2(Vector2.ZERO,tex.get_size())
	conferir(M.REGIOES.size()==48,"Elenco completo")
	var todos: Array[int] = []
	for id in 7:
		var elenco := M.grupo(id)
		conferir(elenco.size()==6,"Seis por trecho")
		todos.append_array(elenco)
	todos.append_array([14,15,30,31,46,47])
	for i in 48:
		var r: Rect2 = M.REGIOES[i]
		conferir(todos.count(i)==1 and r.has_area() and area.encloses(r),"Recorte %d"%i)
		for j in i: conferir(not r.intersects(M.REGIOES[j]),"Interseção de recortes")
		conferir(M.altura(i,r.size.x)==r.size.y,"Proporção")
	for rodas in M.RODAS:
		for v in rodas:
			conferir(abs(v.x)+v.z<=.51 and v.z>0.,"Eixo fora do recorte")

func geometria() -> void:
	for w in [921.,1104.,1550.]:
		var v := Rect2(-107.,90.,w,589.)
		for d in [-1924.,-1.,0.,745.,231455.]:
			for passo in [183.,422.,473.,721.,828.]:
				var faixa := M.ciclos(v,d,passo,200.)
				for i in range(faixa.x-2,faixa.y+2):
					var centro:float = i*passo-d
					var dentro := centro>=v.position.x-200. and centro<=v.end.x+200.
					conferir(dentro==(i>=faixa.x and i<faixa.y),"Corte na lateral")
	var a := M.ancora(-31.,1254.,false,222.,111.)
	var b := M.ancora(-31.,1254.,true,222.,111.)
	conferir(a.x+b.x==1192. and a.y==b.y,"Espelhamento")

func amostrar(g) -> void:
	var r = g.runner
	g.configure_layout()
	var estado := [r.world_px,r.members.size(),r.entities.size(),r.speed,r.fabrica.pontos.duplicate()]
	g.world_canvas.queue_redraw()
	g.foreground_canvas.queue_redraw()
	g.queue_redraw()
	await process_frame
	await process_frame
	conferir(estado==[r.world_px,r.members.size(),r.entities.size(),r.speed,r.fabrica.pontos],"O desenho mudou a simulação")

func executar() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280,720)
	var g = criar(1,1)
	verificar_atlas(g)
	geometria()
	var r = g.runner
	var f = r.fabrica
	for id in 7:
		f.fundo = id
		f.fase = 0 if id<2 else (1 if id<5 else 2)
		f.visitados = id+1
		f.acao = f.Evento.GAIOLA if id==0 else f.Evento.NADA
		g.ui_time = id*3.72
		await amostrar(g)
	g.data.areas.assign([0,1,2])
	g.start_run(2)
	r = g.runner
	f = r.fabrica
	f.livre.assign([0,1,2,3,4,5,6])
	for id in 7:
		f.livre[0] = id
		for q in 4:
			g.ui_time = q*1.38+id*2.2
			r.world_px = 2168.*q
			conferir(f.visivel(r)==id and f.chefe()<0,"Corrida livre sem chefe")
			await amostrar(g)
	r.ensure_tunnels(51000.)
	var tunel:Dictionary = r.current_tunnel()
	for q in 6:
		r.world_px = tunel.entry+tunel.length*(q*.25-.12)
		await amostrar(g)
	g.free()
	await process_frame
	# A missão aérea usa a mesma câmera do jogo, com entrada e saída da névoa.
	g = criar(2,1)
	r = g.runner
	r.entities.clear()
	r.terrain.reset()
	r.terrain.generated_to = r.world_px + 32000.
	r.terrain.segments[0].end = r.terrain.generated_to
	r.next_pattern_world = r.world_px + 30000.
	r.bonus_director.reschedule(r.world_px+r.ANCHOR,r.speed)
	r.fabrica.proxima = r.world_px + r.speed*.35
	var saltou := false
	var pulso := false
	var alto := false
	for frame in 415:
		var s = r.sky
		var segurar:bool = s.pending and s.pad_world-r.world_px-r.ANCHOR<=r.speed*1.27
		if segurar and not saltou:
			r.jump()
			saltou = true
		if s.active and not pulso and s.age>=.85:
			r.jump()
			pulso = true
		r.advance(1./60.,segurar)
		g.story.observe(g)
		r.events.clear()
		if s.active and s.altitude>460.: alto = true
		if frame%27==0: await amostrar(g)
	conferir(alto and r.fabrica.pontos[1]==1 and not r.sky.active,"Voo, contato com o relé e pouso")
	g.free()
	await process_frame
	print("Movimento · ",total," verificações, ",falhas," falhas")
	quit(int(falhas>0))
