extends SceneTree

const Economy = preload("res://scripts/campaign_economy.gd")
const Birds = preload("res://scripts/bird_catalog.gd")
const Cemetery = preload("res://scripts/cemetery_mission.gd")

var game
var frame := 0
var checks := 0
var failed := false
var movie := false

func _initialize() -> void:
	movie = "--previa" in OS.get_cmdline_user_args()
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failed = true
		push_error("MARKET CHECK: " + message)

func shot(label: String, seconds: float) -> void:
	if not movie:
		await process_frame
		return
	print("MARKET FRAME ", frame, " ", label)
	for i in roundi(seconds * 30.0):
		await process_frame
		frame += 1

func run() -> void:
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for i in 180:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("perform_action"):
			game = current_scene
			break
	if not is_instance_valid(game):
		quit(1)
		return
	check(not ProjectSettings.get_setting("testing/catalog_funds_enabled", true), "economia de produção")
	game.data = MonsterCatalog.defaults()
	game.data.wallet = 9400
	game.data.eyes = 60
	var legacy: Dictionary = game.data.duplicate(true)
	legacy.erase("bird_access")
	legacy.bird_copies.pipoco = 1
	legacy.bird_equipped = "pipoco"
	var migrated: Dictionary = game.validate_save(legacy)
	check(Birds.has_access(migrated) and migrated.bird_equipped == "pipoco" and migrated.eyes == 60, "aves antigas sem nova cobrança")
	legacy.bird_pending = {"id": "pipoco", "taps": 0, "lock_taps": 1, "source": "draw", "stage": "lock", "new": true}
	migrated = game.validate_save(legacy)
	check(Birds.has_access(migrated) and migrated.bird_pending.lock_taps == 1, "caixa pendente preservada")
	legacy.stock.power_harvester = 1
	check(HordeMeta.activate_preparation(legacy, "power_harvester") == "activated", "consumível recebido pode ser usado")
	check(not Birds.has_access(game.data), "partida nova começa com ninho fechado")
	check(not Birds.buy_access(game.data) and Birds.roll(game.data, game.reward_rng).is_empty(), "saldo não ignora o requisito das aves")

	game.open_market(0)
	check(not game.market.purchase_item(game.data, "object_buy_coin_magnet").is_empty(), "objeto inicial disponível")
	await shot("objetos", 3.5)
	game.perform_action("market_object_power_harvester")
	check(game.market.purchase_item(game.data, "object_buy_power_harvester").is_empty(), "sem compra no objeto bloqueado")
	check(not HordeMeta.buy_object(game.data, "power_harvester") and game.data.wallet == 9400, "objeto bloqueado pela economia")
	await shot("objeto_bloqueado", 3.7)
	game.perform_action("market_tab_1")
	game.perform_action("market_step_2_0")
	check(not game.buy_power(2) and not game.buy_upgrade(1), "melhorias e poderes respeitam requisitos")
	await shot("poder_bloqueado", 4.2)
	game.perform_action("market_tab_2")
	game.perform_action("market_filter_2")
	var street_cards: Array[Dictionary] = game.market.city_streets(game.data)
	check(street_cards.size() == 16 and street_cards.all(func(card): return not str(card.requires).is_empty()),
		"os 16 trechos aparecem com o bloqueio da História")
	game.perform_action("city_market_route")
	check(game.screen == "market", "o atalho de rua respeita o bloqueio")
	game.perform_action("market_accessory_area4")
	game.market.sync_scroll(game.market.items(game.data).size(), game.market.layout(game.full_rect()))
	game.market.scroll_by(2000.0)
	game.data.player_level = 99
	check(not game.buy_area(4) and not game.buy_area(1) and not game.buy_cemetery_area(3), "nível não ignora a História")
	game.data.player_level = 1
	game.toast_left = 0.0
	await shot("cenario_bloqueado", 4.0)
	game.perform_action("market_tab_4")
	check(game.screen == "market" and game.market.category == 4, "vitrine sem abrir a coleção")
	game.perform_action("birds_open")
	check(game.screen == "market", "atalho respeita o acesso")
	await shot("aves_bloqueadas", 4.8)

	var eligible: Dictionary = game.data.duplicate(true)
	eligible.player_level = 99
	eligible.story.cleared = 2
	eligible.story.industrial_done = 1
	eligible.eyes = Birds.ACCESS_PRICE
	check(not Birds.buy_access(eligible), "nível alto não pula o segundo turno")
	eligible.story.industrial_done = 2
	eligible.eyes -= 1
	check(Economy.aviary(eligible).is_empty() and not Birds.buy_access(eligible), "fase concluída, saldo insuficiente")
	eligible.eyes += 1
	check(Birds.buy_access(eligible) and eligible.eyes == 0, "acesso com saldo exato")
	game.data.story.cleared = 2
	game.data.cemetery_mission = Cemetery.Act.COMPLETE
	game.data.story.industrial_done = 2
	check(Economy.aviary(game.data).is_empty(), "Acima da Fumaça libera a compra")
	await shot("aves_disponiveis", 3.6)
	game.perform_action("bird_access_buy")
	check(game.shop_dialog.is_open() and game.data.eyes == 60, "compra exige confirmação")
	await shot("confirmacao", 2.9)
	game.perform_action("shop_confirm")
	check(Birds.has_access(game.data) and game.data.eyes == 30, "desconta 30 diamantes ao liberar")
	check(not Birds.buy_access(game.data) and game.data.eyes == 30, "sem nova cobrança")
	game.data = game.read_save()
	check(Birds.has_access(game.data) and game.data.eyes == 30, "acesso e saldo sobrevivem à reabertura")
	await shot("acesso_liberado", 3.4)
	game.perform_action("birds_open")
	check(game.screen == "birds" and game.birds_ui.page == "collection", "entrada na coleção comprada")
	await shot("colecao", 4.1)

	if movie:
		game.perform_action("bird_draw")
		check(game.data.eyes == 0 and not game.data.bird_pending.is_empty(), "o preço de caixa continua separado")
		await shot("caixa_maldita", 0.8)
		for i in Birds.OPEN_TAPS:
			game.perform_action("bird_lock")
			await shot("cadeado_da_caixa", 0.35)
		await shot("ovo", 2.4)
		for i in Birds.OPEN_TAPS:
			game.perform_action("bird_tap")
			await shot("casca", 0.37)
		await shot("revelacao", 3.5)
	else:
		check(not Birds.roll(game.data, game.reward_rng).is_empty() and game.data.eyes == 0, "caixa continua custando 30")

	var progress: Dictionary = MonsterCatalog.defaults()
	progress.story.cleared = 3
	check(not Economy.area(progress, 4).is_empty(), "o portão precisa ser concluído")
	progress.story.cleared = 4
	check(Economy.area(progress, 4).is_empty(), "Vale livre após o portão")
	progress.player_level = 2
	check(HordeMeta.buy_object(progress, "coin_bombs") == false, "nível sem moedas ainda exige pagamento")
	progress.wallet = 180
	check(HordeMeta.buy_object(progress, "coin_bombs") and progress.stock.coin_bombs == 1, "objeto liberado no nível")
	game.data.story.cleared = 1
	game.data.story.city_cleared = 2
	game.open_market(2, 2)
	check(game.market.items(game.data)[0].key == "city_rua", "a cidade liberada abre a vitrine com as novas capas")
	game.perform_action("market_accessory_city_beco")
	var selected: Dictionary = game.market.accessories_view.selected(game.market.items(game.data))
	check(selected.key == "city_beco" and not bool(selected.ready) and selected.button == "Ver no mapa",
		"o Beco abre a compra da cidade no mapa")
	game.perform_action("city_market_route")
	check(game.screen == "story_map", "o mercado encaminha a compra única da cidade")
	game.data.areas.append(MonsterCatalog.CITY_AREA)
	var before: Dictionary = game.data.duplicate(true)
	game.open_market(2, 2)
	game.perform_action("market_accessory_city_avenida")
	selected = game.market.accessories_view.selected(game.market.items(game.data))
	check(selected.key == "city_avenida" and bool(selected.ready) and int(selected.price) == 0,
		"a Avenida já faz parte da cidade comprada")
	game.perform_action("city_market_route")
	check(game.screen == "story" and game.story.selected == game.StoryCampaign.CITY_CHAPTER
		and game.story.city_selection == 0 and game.data == before,
		"abrir a rota seleciona A Rua Sem Luz sem consumir energia nem alterar o avanço")
	const D=preload("res://scripts/cidade_livre.gd")
	check(street_cards.slice(0,3).all(func(rua):return rua.price==0),"Três trechos incluídos")
	var antigo:Dictionary=game.data.duplicate(true)
	antigo.erase("city_scenarios")
	check(game.validate_save(antigo).city_scenarios.is_empty(),"Save anterior com a Cidade")
	antigo.city_scenarios=[-1,2,3.0,3,15.0,4.5,17,"10"]
	check(game.validate_save(antigo).city_scenarios==[3,15],"Filtrar IDs danificados")
	for etapa in 5:
		game.data.story.cleared=2 if etapa==4 else 1
		game.data.story.city_cleared=etapa
		var abertas:=0
		for id in range(3,16):
			var acesso:=D.requisito(game.data,id).is_empty()
			check(acesso==(etapa>=D.BAIRROS[id][2]),"Disponibilidade por fase e bairro")
			abertas+=int(acesso)
		check(abertas==[0,1,4,7,13][etapa],"Total disponível em cada etapa")
	game.data.story.cleared=1
	game.data.story.city_cleared=2
	game.data.wallet=2000
	game.open_market(2,2)
	check(not game.buy_city_area(14) and game.data.wallet==2000,"Sem compra antes de completar a torre")
	game.data.story.cleared=2
	game.data.story.city_cleared=4
	game.perform_action("market_accessory_city_canal")
	game.perform_action("city_area_14")
	check(game.shop_dialog.is_open() and game.data.wallet==2000,"Confirmação do Eco")
	game.perform_action("shop_cancel")
	check(game.data.city_scenarios.is_empty(),"Cancelar mantém a rota")
	game.perform_action("city_area_14")
	game.perform_action("shop_confirm")
	check(game.data.city_scenarios==[14] and game.data.wallet==200,"Compra do Eco por 1800")
	check(not game.buy_city_area(15) and game.data.wallet==200,"Falta saldo para o Campanário")
	game.buy_city_area(14)
	check(game.data.city_scenarios==[14] and game.data.wallet==200,"Sem cobrança duplicada")
	game.data=game.read_save()
	check(game.data.city_scenarios==[14] and game.data.wallet==200,"Compra gravada no save")
	check(game.market.purchase_item(game.data,"city_area_14").is_empty(),"Sem nova oferta após compra")
	print("MARKET ", checks, " verificações, ", frame, " quadros")
	game.queue_free()
	for j in 14:await process_frame
	quit(2 if failed else 0)
