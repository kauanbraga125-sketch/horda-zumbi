extends SceneTree
func _initialize():validar.call_deferred()

func validar():
	var g=load("res://tests/visitar_mapa.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.sound.set_enabled(false)
	var hoje=g.vigia_diaria.hoje()
	assert(g.story.restore({}).watch_day==-1)
	g.data.story.cleared=0
	g.perform_action("map_tower")
	g.perform_action("torre_jogar")
	assert(not g.vigia_diaria.ativa and g.screen=="story_map")
	g.perform_action("map_cancel")
	g.data.story.cleared=1
	for i in 4:
		g._process(.02)
		await process_frame
	g.perform_action("story_energy")
	g._process(.1)
	await process_frame
	assert(g.story.refill_open)
	g.grava=false
	g.perform_action("story_claim")
	assert(g.data.story.energy==2 and g.story.refill_open)
	g.grava=true
	g.perform_action("story_claim")
	assert(g.data.story.energy==5 and not g.story.refill_open)
	assert(not g.story.claim(g))
	for i in 16:
		g._process(.12)
		await process_frame
	g.perform_action("story_energy")
	g.perform_action("story_refill_confirm")
	assert(g.data.story.energy==8 and g.data.eyes==13 and not g.story.refill_open)
	g.perform_action("map_tower")
	g.grava=false
	g.perform_action("torre_jogar")
	assert(g.data.story.watch_day<hoje and not g.vigia_diaria.ativa)
	g.grava=true
	g.perform_action("torre_jogar")
	assert(g.screen=="run" and g.runner.vigia_diaria and not g.runner.is_story_course())
	assert(g.story.restore(g.data.story).watch_day==hoje)
	assert(g.runner.course_profile().stage>=5)
	assert(not g.vigia_diaria.livre(g))
	g.intro_left=0.
	g.vigia_diaria.proxima=200.
	var spawn=false
	for i in 620:
		g._physics_process(1./60.)
		if i%12==0:
			g._process(.2)
			await process_frame
		for obj in g.runner.entities:
			if obj.kind=="eye":
				spawn=true
				break
		if spawn or g.screen!="run":break
	assert(spawn and g.screen=="run")
	var r=g.runner
	var m=r.members[r.leader_index()]
	for i in 4:r.add_entity("eye",m.x,m.y-48,0,36.)
	g._physics_process(1./60.)
	g._process(.16)
	await process_frame
	assert(g.vigia_diaria.quantidade==4 and g.data.eyes==13)
	r.completed_tunnels=8
	g.grava=false
	g.finish_run()
	assert(g.screen=="story_map" and g.data.eyes==13 and g.vigia_diaria.pendente==32)
	g._process(.1)
	await process_frame
	g.grava=true
	g.perform_action("torre_receber")
	g.perform_action("torre_receber")
	g.perform_action("torre_jogar")
	assert(g.data.eyes==45 and not g.vigia_diaria.ativa and not g.vigia_diaria.livre(g))
	g.data.story.watch_day=hoje-1
	assert(g.vigia_diaria.livre(g))
	g.perform_action("torre_jogar")
	g.perform_action("pause")
	g.perform_action("retry")
	assert(not g.vigia_diaria.ativa and g.screen=="story_map" and not g.vigia_diaria.livre(g))
	g.start_run()
	assert(not g.runner.vigia_diaria and g.runner.course_profile().stage==0)
	print("MAPA_OK | Fonte, trava diária, dia seguinte, recuperação de falha de gravação, 4 x 8 = 32, proteção contra crédito repetido e volta ao modo livre")
	# O driver de áudio tem seu próprio ciclo, mesmo nos testes sem janela.
	g.sound.set_process(false)
	for player in g.sound.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	g.queue_free()
	await create_timer(.45,true,false,true).timeout
	quit()
