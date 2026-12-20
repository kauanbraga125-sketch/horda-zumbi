extends SceneTree
## Rode com verificar.py, sempre numa cópia isolada. Não usa a área de transferência.
const Cidade = preload("res://scripts/cidade_livre.gd")
const Cemiterio = preload("res://scripts/cemetery_mission.gd")
const SALDO := 45321
var n := 0
var erros := 0

func _initialize() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/HordaQA-"):
		push_error("Diretório de teste ausente. Use verificar.py.")
		quit(2)
		return
	call_deferred("executar")

func conferir(ok: bool, texto: String) -> void:
	n += 1
	if not ok:
		push_error(texto)
		erros += 1

func conferir_perfil(d: Dictionary) -> void:
	var saldo := SALDO
	for i in range(3,16):
		saldo -= int(Cidade.BAIRROS[i][3])
	conferir(d.wallet == saldo, "Saldo após compras")
	conferir(d.best == 2184 and d.runs == 32 and d.player_level == 9, "Recorde, corridas e nível")
	conferir(d.areas == [0,1] and d.owned == [0,1] and d.skin == 1, "Regiões, personagens e líder")
	conferir(d.story.cleared == 2 and d.story.city_cleared == 4, "Capítulo encerrado")
	conferir(d.city_scenarios == range(3,16), "Cenários comprados")
	conferir(d.audio == false and is_equal_approx(d.audio_levels.music, 0.31), "Preferências de áudio")

func simular_compras(g) -> void:
	var antigo := MonsterCatalog.defaults()
	antigo.erase("city_scenarios")
	antigo.areas = [0,1]
	antigo.owned = [0,1]
	antigo.skin = 1
	antigo.player_level = 9
	antigo.best = 2184
	antigo.runs = 32
	antigo.audio = false
	antigo.audio_levels.music = 0.31
	antigo.tutorial_complete = true
	antigo.wallet = SALDO
	antigo.cemetery_mission = Cemiterio.Act.COMPLETE
	antigo.story.cleared = 1
	antigo.story.city_cleared = 2
	antigo.story.city_horde = [0,0,1,0,1]
	g.data = g.validate_save(JSON.parse_string(JSON.stringify(antigo)))
	conferir(g.data.city_scenarios == [] and g.data.wallet == SALDO, "Migração sem compras nem cobrança")
	conferir(g.data.story.city_cleared == 2 and g.data.story.city_horde == [0,0,1,0,1], "Reinício do ponto salvo")
	g.open_market(2,2)
	for fase in range(5):
		g.data.story.cleared = 2 if fase == 4 else 1
		g.data.story.city_cleared = fase
		for i in range(3,16):
			var oferta: Dictionary = g.market.purchase_item(g.data, "city_area_%d" % i)
			conferir((not oferta.is_empty()) == (fase >= Cidade.BAIRROS[i][2]), "Requisito da fase %d para %d" % [fase,i])
			if oferta.is_empty():
				conferir(not g.buy_city_area(i) and g.data.wallet == SALDO, "Bloqueio sem débito %d" % i)
	conferir(g.data.city_scenarios.is_empty(), "Completar capítulo apenas libera a compra")
	g.data.wallet = 799
	g.perform_action("city_area_3")
	g.perform_action("shop_confirm")
	conferir(g.data.wallet == 799 and g.data.city_scenarios.is_empty(), "Saldo insuficiente")
	g.perform_action("shop_cancel")
	g.data.wallet = SALDO
	g.perform_action("city_area_14")
	g.perform_action("shop_cancel")
	conferir(g.data.wallet == SALDO and g.data.city_scenarios.is_empty(), "Cancelar compra")
	for i in range(15,2,-1):
		var preco := int(Cidade.BAIRROS[i][3])
		var saldo := int(g.data.wallet)
		g.perform_action("city_area_%d" % i)
		conferir(g.shop_dialog.is_open() and g.data.wallet == saldo, "Confirmar antes de debitar %d" % i)
		g.perform_action("shop_confirm")
		conferir(g.data.wallet == saldo - preco and i in g.data.city_scenarios, "Preço e entrega %d" % i)
		g.perform_action("city_area_%d" % i)
		g.perform_action("shop_confirm")
		conferir(g.data.wallet == saldo - preco and g.data.city_scenarios.count(i) == 1, "Compra única %d" % i)
	conferir_perfil(g.read_save())
	# Mesmo pacote textual gerado em backup_export. O teste começa na prévia já decodificada.
	var texto := JSON.stringify({"signature":"HORDA-BACKUP-1", "data":g.data})
	var copia: Dictionary = JSON.parse_string(texto)
	g.data = MonsterCatalog.defaults()
	conferir(g.save_game(), "Gravar perfil temporário vazio")
	g.perform_action("backup_open")
	g.backup_preview = copia.data
	g.perform_action("backup_cancel")
	conferir(g.backup_preview.is_empty() and g.read_save().runs == 0, "Cancelar restauração")
	g.backup_preview = JSON.parse_string(texto).data
	g.perform_action("backup_confirm")
	conferir_perfil(g.data)
	conferir_perfil(g.read_save())
	var sujo: Dictionary = g.data.duplicate(true)
	sujo.city_scenarios = [3,3,4,3.5,-1,99,15,"14",2]
	conferir(g.validate_save(sujo).city_scenarios == [3,4,15], "Remover IDs inválidos e duplicados")
	conferir(g.save_game(), "Gerar cópia local de segurança")
	var f := FileAccess.open(g.SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string("{}")
		f.close()
		conferir_perfil(g.read_save())
	else:
		conferir(false, "Não foi possível simular interrupção de gravação")

func testar_rota(g) -> void:
	# Segundo processo. A cópia .bak criada no primeiro processo deve ter sido recuperada.
	conferir_perfil(g.data)
	g.start_run(1)
	var r = g.runner
	conferir(r.city_slots == range(16) + [-1], "Restaurar a rota de 16 cenários e Cemitério")
	conferir(g.screen == "run" and not g.story.active(), "Entrar no modo livre")
	for i in range(34):
		var t: Dictionary = r.current_tunnel()
		r.world_px = t.entry - 900.0
		r.update_tunnels()
		conferir(t.rewards_spawned and not t.entered, "Preparar recompensas %d" % (i+1))
		r.world_px = t.entry
		r.update_tunnels()
		conferir(r.events.any(func(e): return e.type == "tunnel_enter" and e.number == i+1), "Entrada %d" % (i+1))
		g.consume_run_events()
		conferir(r.tunnel_number() == i+1 and r.inside_tunnel(), "Numeração %d" % (i+1))
		r.world_px = t.entry + t.length + 0.01
		r.update_tunnels()
		conferir(r.events.any(func(e): return e.type == "tunnel_exit" and e.number == i+1), "Saída %d" % (i+1))
		g.consume_run_events()
		var proximo := (i+1) % 17
		conferir(r.city_district() == (-1 if proximo == 16 else proximo), "Ordem dos trechos %d" % (i+1))
		conferir(g.screen == "run" and not g.torre.ligada and not r.is_story_course() and not r.sinal.ativo and not r.pursuit.active and not r.cemetery_mission.active(), "Modo livre sem chefes %d" % (i+1))
		r.entities.clear()
	conferir_perfil(g.read_save())

func executar() -> void:
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(2)
		return
	var g
	for i in 900:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("perform_action"):
			g = current_scene
			break
	if not is_instance_valid(g):
		push_error("A inicialização do jogo não terminou")
		quit(2)
		return
	for i in 3: await process_frame
	g.set_process(false)
	g.set_physics_process(false)
	if "--reabrir" in OS.get_cmdline_user_args():
		testar_rota(g)
	else:
		simular_compras(g)
	g.queue_free()
	for i in 4: await process_frame
	print("HORDA_QA verificacoes=",n," falhas=",erros)
	quit(0 if erros == 0 else 1)
