extends SceneTree
## Simula distâncias da rota, sem tocar em nenhum save de jogador.
const D=preload("res://scripts/cidade_livre.gd")
const C=preload("res://scripts/city_story_course.gd")
const T=preload("res://scripts/circuito_torre.gd")
var total:=0
var falhas:=0

func conferir(ok:bool,motivo:String)->void:
	total+=1
	if not ok:
		falhas+=1
		if falhas<14:push_error(motivo)

func coletar(itens:Array,contagem:Dictionary)->void:
	for e in itens:
		if e.kind in ["gap","bomb","crate","collapse","air_bomb"]:
			contagem[e.kind]=int(contagem.get(e.kind,0))+1

func perigos(contagem:Dictionary,alvo:String)->void:
	for tipo in ["gap","bomb","crate"]:
		conferir(contagem.get(tipo,0)>0,alvo+" sem "+tipo)

func _initialize()->void:
	var r:=HordeRun.new()
	var totais:={}
	for i in D.BAIRROS.size():totais[i]={}
	var perfil:=MonsterCatalog.defaults()
	var normal:={"city_scenarios":range(3,16),"cemetery_scenarios":[1,2]}
	for inicio in [0,1,2]:
		r.start(perfil.levels,421+inicio,0,[0,1,2],[0,1],[3],{},inicio,normal)
		conferir(not r.is_story_course() and not r.sinal.ativo and not r.pursuit.active and not r.cemetery_mission.active(),"Modo livre")
		conferir(r.route.size()==r.city_slots.size() and r.route.size()==20 and r.area()==inicio,"Ordem de largada")
		for i in 2*r.route.size():
			r.ensure_tunnels(r.world_px+50000.)
			var t:=r.current_tunnel()
			var origem:int=r.area()
			var bairro:=r.city_district()
			conferir((origem==1)==(bairro>=0),"Plano do cenário")
			conferir((origem==0)==(r.cemetery.sector>=0),"Setor do cemitério")
			var espaco:=float(HordeTuning.TUNNEL_DISTANCE) if i==0 else HordeRun.tunnel_spacing(i+1)
			conferir(absf(t.entry-t.section_start-espaco)<.1,"Distância entre passagens")
			if bairro>=0:
				r.world_px=t.section_start+1800.
				r.speed=HordeDirector.stage_speed(i)
				r.cruise_speed=r.speed
				r.next_pattern_world=r.world_px+300.
				r.entities.clear()
				for j in 42:
					if r.next_pattern_world>=t.entry-1200.:break
					r.world_px=maxf(r.world_px,r.next_pattern_world-710.)
					r.spawn_next_pattern()
				coletar(r.entities,totais[bairro])
				conferir(not r.entities.any(func(e):return e.has("tel") or e.has("city_cargo_mode") or e.kind in ["city_relay","setpiece","fita"]),"Evento exclusivo em modo livre")
			r.world_px=t.entry
			r.update_tunnels(true)
			conferir(r.tunnel_number()==i+1 and r.inside_tunnel() and r.visible_district()==bairro,"Número de entrada")
			r.world_px=t.entry+t.length*.65
			conferir(r.visible_district()==r.city_district(1),"Troca no interior")
			r.world_px=t.entry+t.length+.01
			r.update_tunnels(true)
			conferir(not r.inside_tunnel() and r.completed_tunnels==i+1 and r.area()==t.to,"Saída")
			conferir(r.tunnels.size()<9,"Limite de passagens guardadas")
	for id in totais:perigos(totais[id],str(D.BAIRROS[id][1]))
	for nivel in 3:
		for fase in C.STAGES.size():
			var curso:=C.load_course(fase,nivel)
			r.start({"horde":9},curso.seed,0,[0,1],[0,1],[3],{},1,curso)
			var registro:={}
			if fase==C.FINAL:
				var circuito:=T.new()
				circuito.programar(r)
				for item in circuito.reservas:
					if item.has("obstaculo"):registro[item.obstaculo]=1
				r.world_px=circuito.fim
				circuito.abastecer(r)
				perigos(registro,"Roteiro da torre")
				registro.clear()
			coletar(r.entities,registro)
			perigos(registro,"Fase %d/%d"%[fase+1,nivel])
			if fase==C.AVENUE:
				r.entities.clear()
				r.pursuit.sewer_started=true
				r.pursuit.landing(r)
				registro.clear()
				coletar(r.entities,registro)
				perigos(registro,"Via Expressa")
			if fase==C.ROOFS:
				for i in 2:
					var t:Dictionary=r.tunnels[i]
					conferir(t.number==C.ARRIVAL_TUNNEL+i+1 and t.entry==r.sinal.GALERIAS[i][0]*30. and t.entry+t.length==r.sinal.GALERIAS[i][1]*30.,"Galeria numerada")
	print("LIVRE verificações=",total," falhas=",falhas," amostras por trecho=",totais)
	quit(1 if falhas else 0)
