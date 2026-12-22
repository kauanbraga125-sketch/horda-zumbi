extends SceneTree
## Percorre o fluxo de cobrança, derrota, pausa e reprise, sem tocar no perfil.
func _initialize():validar.call_deferred()

func chegada(g,n):
	g.story.start_chapter(g,3)
	g.runner.world_px=340.*30.
	g.runner.recruits=n
	g.story.observe(g)
	g.consume_run_events()
	if g.screen=="run":g.finish_run()

func validar():
	var g=load("res://tests/visitar_mapa.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.sound.set_enabled(false)
	g.rever_portao()
	assert(g.screen=="story_map")
	chegada(g,2)
	assert(g.screen=="story_result" and not g.story.outcome.won)
	assert(g.data.story.cleared==3)
	g.perform_action("story_stop")
	chegada(g,3)
	assert(g.screen=="avenue_scene" and g.data.story.cleared==3)
	var a=g.avenue_scene
	g.perform_action("avenue_skip")
	g._process(.1)
	assert(a.jogando() and not a.ja_pago)
	g.perform_action("avenue_skip")
	assert(a.pausado)
	a.comando(true,0,a.SAIR.get_center())
	g._process(.1)
	assert(g.screen=="story_result" and g.data.story.cleared==3 and not g.story.outcome.won)
	g.perform_action("story_stop")
	chegada(g,3)
	a=g.avenue_scene
	a.piloto_seed=811
	g._process(41.01)
	assert(a.jogando() and g.data.story.cleared==3)
	g.perform_action("avenue_skip")
	var t=a.d.idade
	g._process(1.)
	assert(a.pausado and a.d.idade==t)
	a.comando(true,0,a.VOLTAR.get_center())
	for i in 490:
		g._process(.1)
		if a.d.fim==a.d.PERDEU:break
	assert(a.d.fim==a.d.PERDEU and g.data.story.cleared==3)
	a.comando(true,0,a.VOLTAR.get_center())
	assert(a.d.fim==a.d.RODANDO)
	var piloto=preload("res://tests/piloto_vulto.gd").new()
	piloto.queda_planejada=true
	var saldo=g.data.eyes
	var ruptura=false
	for i in 3600:
		if a.parte==a.Parte.RUPTURA:
			assert(g.data.eyes==saldo and g.data.story.cleared==3)
			ruptura=true
			g.perform_action("avenue_skip")
		elif a.jogando():
			var key=piloto.escolher(a.d)
			if key!=0:a.comando(key==1,-2,Vector2.ZERO)
		g._process(1./30.)
		if a.parte==a.Parte.DESFECHO:break
		if i%30==0:await process_frame
	assert(ruptura and a.d.quedas==1 and a.d.lancamentos==2)
	assert(a.parte==a.Parte.DESFECHO and a.ja_pago and g.data.story.cleared==4)
	assert(g.story.outcome.won and g.story.outcome.golpes_portao==16)
	assert(g.data.eyes>saldo)
	var depois=g.data.eyes
	g._process(26.1)
	assert(g.screen=="story_result")
	g.perform_action("story_continue")
	g.change_screen("story_map")
	g.story_map.notice=g.story_map.Notice.ARRIVAL
	g.story_map.selected=3
	g.perform_action("rever_portao")
	assert(g.screen=="avenue_scene" and g.avenue_scene.reprise)
	for dt in [41.1,16.1,26.1]:
		assert(not g.avenue_scene.jogando())
		g._process(dt)
	assert(g.screen=="story_map" and g.data.eyes==depois)
	g.rever_portao()
	g.perform_action("avenue_skip")
	g._process(.1)
	assert(g.screen=="story_map" and g.data.eyes==depois)
	print("PORTAO_OK | 2 aliados insuficientes, saída, pausa, derrota, nova tentativa, queda, vitória, pagamento único e reprise. Saldo ",saldo," -> ",depois)
	# O driver de áudio tem seu próprio ciclo, mesmo nos testes sem janela.
	g.sound.set_process(false)
	for player in g.sound.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	g.queue_free()
	await create_timer(.45,true,false,true).timeout
	quit()
