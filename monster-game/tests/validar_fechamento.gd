extends "res://tests/validar_industria.gd"
## Cenários de migração e gravação em memória. O perfil do jogador fica intacto.
const Economia = preload("res://scripts/campaign_economy.gd")
const Aves = preload("res://scripts/bird_catalog.gd")

func perfis(g) -> void:
	var padrao = MonsterCatalog.defaults()
	conferir(not F.Livro.pode_voar(padrao),"Conta nova com acesso antecipado")
	padrao.runs=10
	var novo = g.validate_save(JSON.parse_string(JSON.stringify(padrao)))
	conferir(not F.Livro.pode_voar(novo),"Rodadas na versão nova não contam como legado")
	var antigo = padrao.duplicate(true)
	antigo.erase("voo_livre")
	var migrado = g.validate_save(JSON.parse_string(JSON.stringify(antigo)))
	conferir(F.Livro.pode_voar(migrado),"Conta pré-0.11.58 perdeu o trampolim")
	conferir(F.Livro.pode_voar(g.validate_save(migrado)),"Segundo carregamento do perfil antigo")
	conferir(not Aves.has_access(migrado),"Voo não compra o Ninho")
	var modelo = g.data.duplicate(true)
	for i in 3:
		var d = modelo.duplicate(true)
		d.story.industrial_done=i
		d.story.industrial_tunnel=[0,2,5][i]
		d.story.industrial_meters=500*i
		d.voo_livre=false
		d=g.validate_save(JSON.parse_string(JSON.stringify(d)))
		g.data=d
		g.start_run(0)
		var e = g.runner.sewer.encounter
		conferir(e.voo_livre==(i==2),"Etapa de liberação do voo %d"%i)
		conferir(e.rota_disponivel("sewer")=="sewer","Entrada do esgoto")
		conferir(e.rota_disponivel("space")==("space" if i==2 else ""),"Trampolim aleatório")
		conferir(e.rota_disponivel("both")==("both" if i==2 else "sewer"),"Encontro duplo")
		conferir(not Aves.has_access(d) and Economia.aviary(d).is_empty()==(i==2),"Ninho à venda")
		conferir(not g.runner.is_story_course() and g.runner.fabrica.chefe()==-1,"Sem chefe no modo livre")
		for id in 7:
			var liberado:bool = i>=F.Livro.LIBERA[id]
			conferir(F.Livro.requisito(d,id).is_empty()==liberado,"Mercado %d/%d"%[i,id])
		if i==2:
			d.eyes=30
			conferir(Aves.buy_access(d) and d.eyes==0,"Compra de 30 diamantes")
			conferir(Aves.has_access(g.validate_save(d)) and not Aves.buy_access(d),"Compra persistente")
	conferir(Economia.CHAPTER_REWARDS[2]==Vector2i(2700,8),"Recompensa industrial")

func ritmo() -> void:
	var f=F.new(58)
	f.ativo=true
	for fase in 3:
		f.fase=fase
		f.visitados=[2,5,7][fase]
		for nivel in 3:
			f.nivel=nivel
			var anterior:=0.
			for etapa in range(45):
				var p = HordeDirector.profile(0,7,0.,0.,etapa)
				var base:float=p.speed
				var intervalo:float=p.pace_min
				f.ajustar_ritmo(p)
				conferir(p.speed>=anterior and p.speed<=1350. and p.speed>=305.,"Velocidade de túnel")
				if nivel==1: conferir(p.speed==base,"Ritmo normal de referência")
				conferir(p.pace_max>=p.pace_min and p.pace_min>0.,"Intervalo válido")
				if f.chefe()>=0: conferir(p.pace_min>intervalo,"Janela de combate")
				anterior=p.speed

func executar() -> void:
	var g=criar()
	perfis(g)
	ritmo()
	g.free()
	await process_frame
	print("FECHAMENTO  |  ",total," verificações  |  ",falhas," falhas")
	quit(int(falhas>0))
