extends SceneTree
## O ensaio usa o jogo com perfil descartável e todas as entradas do mapa.
const Livro=preload("res://scripts/story_campaign.gd")
const Economia=preload("res://scripts/campaign_economy.gd")
const Mapa=preload("res://scripts/story_map.gd")
var falhas:=0
var contagem:=0

func checar(ok:bool,msg:String)->void:
	contagem+=1
	if not ok:
		falhas+=1
		push_error(msg)

func _initialize()->void:
	call_deferred("inicio")

func quadro(g,nome:String)->void:
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():return
	for j in 35:g._process(1./60.)
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	var arquivo:=OS.get_cmdline_user_args()[0]+"/"+nome+".jpg"
	checar(root.get_texture().get_image().save_jpg(arquivo,.96)==OK,"Imagem "+nome)
	await process_frame

func inicio()->void:
	checar(Livro.CHAPTERS.size()==4 and Mapa.DESTINATIONS.size()==4 and Economia.CHAPTER_REWARDS.size()==4,"Quatro capítulos e destinos")
	for i in 4:
		checar(Livro.CHAPTERS[i].area==Mapa.DESTINATIONS[i].area,"Área "+str(i))
		checar(Economia.CHAPTER_NAMES[i].to_upper()==Mapa.DESTINATIONS[i].label,"Nome "+str(i))
	for i in 6:
		var velho:Dictionary={"cleared":i,"energy":13,"chapter_pass":4 if i==4 else -1}
		var novo:=Livro.restore(velho)
		checar(novo.cleared==[0,1,2,3,3,4][i] and novo.energy==13,"Conversão de perfil "+str(i))
		checar(Livro.restore(novo)==novo,"Restaurar duas vezes "+str(i))
		if i==4:
			checar(novo.chapter_pass==3 and novo.legacy_airport,"Acesso já pago")
			var dados=MonsterCatalog.defaults()
			dados.story=novo
			checar(Economia.area(dados,3).is_empty() and not Economia.area(dados,4).is_empty(),"Mercado antigo")
	var g=load("res://tests/jogar_torre.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.story.clear_attempt()
	g.change_screen("story_map")
	g.data.story.cleared=2
	var mapa=g.story_map
	g.perform_action("map_boss")
	checar(mapa.notice==Mapa.Notice.LOCKED and not mapa.moving(),"Bloqueio do Portão")
	g.perform_action("map_cancel")
	g.data.story.cleared=3
	checar(mapa.is_available(g,3) and not mapa.is_available(g,4),"Só os quatro capítulos do mundo 1")
	await quadro(g,"mapa")
	g.perform_action("map_destination_3")
	checar(mapa.moving() and mapa.selected==3,"Caminho da fábrica ao portão")
	for i in 340:mapa.update(g,1./60.)
	checar(mapa.notice==Mapa.Notice.ARRIVAL and not mapa.moving(),"Chegada ao Portão")
	g.perform_action("map_start")
	checar(g.screen=="story" and g.story.selected==3,"Abrir o capítulo quatro")
	await quadro(g,"livro")
	g.perform_action("story_start")
	checar(g.screen=="run" and g.story.attempt==3 and g.runner.area()==MonsterCatalog.VALE_ANOMALIAS,"Passagem do Portão")
	checar(g.runner.story_course.name=="Portão do Chefe","Nome do percurso")
	g.story.clear_attempt()
	g.data.story.cleared=2
	g.story.open(g,2)
	g.perform_action("story_start")
	checar(g.screen=="run" and g.story.attempt==2 and g.runner.area()==2,"Percurso da Indústria")
	print("MUNDO_1 verificações=",contagem," falhas=",falhas)
	g.queue_free()
	for j in 12:await process_frame
	quit(1 if falhas else 0)
