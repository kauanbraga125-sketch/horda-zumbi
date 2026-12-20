extends SceneTree

const Power = preload("res://scripts/scrap_jackpot.gd")
const DT := 1.0 / 60.0
const FPS := 30.0

var game
var failed := false

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, detail: String) -> void:
	if not ok:
		failed = true
		push_error("SCRAP_PREVIEW: " + detail)

func flat_road(r: HordeRun) -> void:
	r.entities.clear()
	r.physics_gaps.clear()
	r.physics_surfaces.clear()
	r.next_segment = 99999
	r.next_pattern_world = 1.0e8
	r.bonus_director.next_window = INF
	r.terrain.segments[0].end = 1.0e8

func purchased_upgrades(level: int) -> Dictionary:
	var upgrades := {}
	for i in range(level - 1):
		upgrades[MonsterCatalog.SCRAP_UPGRADES[i]] = 1
	return upgrades

func verify_levels() -> void:
	for level in range(1, 5):
		var r := HordeRun.new()
		r.start({"horde": 3}, 1708, 0, [0, 1], [0], [3, Power.ID], purchased_upgrades(level))
		flat_road(r)
		expect(r.collect_bonus_pickup(Power.PICKUP, Vector2(r.ANCHOR + 12, r.FLOOR - 62)), "o selo inicia a transformação")
		expect(r.scrap.transforming(r) and not r.scrap.active(), "o cronômetro aguarda a transformação")
		for i in 37:
			r.advance(DT)
		expect(is_equal_approx(float(r.time_scale), 0.22), "a coleta altera a velocidade pela câmera lenta original")
		for i in 135:
			r.advance(DT)
		expect(r.scrap.active() and r.scrap.level == level, "o nível correto fica ativo")
		var car := r.add_entity("car", r.ANCHOR + 900.0)
		r.flip_vehicle(car)
		expect(r.coins == int(MonsterCatalog.VEHICLES.car.reward) + 4, "carro rende quatro moedas do poder")
		expect(not car.has("roof_hold_until"), "a lataria convertida deixa de servir de plataforma")
		var tank := r.add_entity("tank", r.ANCHOR + 1400.0)
		var before: int = r.coins
		r.flip_vehicle(tank)
		expect(r.coins == before + int(MonsterCatalog.VEHICLES.tank.reward) + (8 if level >= 3 else 0), "tanque usa a melhoria pesada")
		var bomb := r.add_entity("bomb", r.ANCHOR + 1750.0)
		expect(r.scrap.convert_bomb(r, bomb) == (level >= 2), "a bomba respeita o nível")
		var another := r.add_entity("bomb", r.ANCHOR + 1950.0)
		if level < 4:
			expect(not r.scrap.convert_bomb(r, another), "o poder inicial protege de uma bomba")
		else:
			expect(r.scrap.ready_to_discharge(), "três conversões carregam o jackpot")
			before = r.coins
			expect(r.scrap.convert_bomb(r, another) and r.coins == before + 16, "o jackpot paga o prêmio uma vez")
			expect(not r.scrap.ready_to_discharge() and r.scrap.marks == 0 and r.scrap.spent, "o jackpot gasta as cargas")

func verify_market() -> void:
	game.data = MonsterCatalog.defaults()
	game.data.wallet = 10000
	expect(not game.buy_power(Power.ID), "o poder fica trancado no Mercado antes do nível 4")
	game.data.player_level = 9
	expect(game.buy_power(Power.ID), "o Mercado vende o poder base")
	var first := MonsterCatalog.POWER_UPGRADES.find_custom(func(item: Dictionary) -> bool:
		return item.id == MonsterCatalog.SCRAP_UPGRADES[0])
	expect(not game.buy_power_upgrade(first + 2), "a fase final exige as melhorias anteriores")
	for i in MonsterCatalog.SCRAP_UPGRADES.size():
		expect(game.buy_power_upgrade(first + i), "o Mercado libera cada etapa na ordem")
	var save: Dictionary = game.read_save()
	expect(Power.ID in save.power_owned and MonsterCatalog.scrap_power_level(save.power_levels) == 4,
		"o jogo restaura o poder e as três melhorias compradas")

func run() -> void:
	root.size = Vector2i(1280, 720)
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for i in 190:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run"):
			game = current_scene
			break
	if not is_instance_valid(game):
		push_error("SCRAP_PREVIEW: inicialização do jogo não concluiu")
		quit(2)
		return
	for i in 3:
		await process_frame
	if "--verify" in OS.get_cmdline_user_args():
		verify_levels()
		verify_market()
		print("SCRAP_LEVELS_OK ", not failed)
	else:
		await record()
	game.set_process(false)
	game.set_physics_process(false)
	game.sound.set_enabled(false)
	game.queue_free()
	for i in 4:
		await process_frame
	quit(2 if failed else 0)

func record() -> void:
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.levels.horde = 3
	game.data.tutorial_complete = true
	game.start_run()
	# Keep the coin and charge feedback legible in the staged encounter.
	for mission in HordeMissionCatalog.active(game.data):
		game.data.claimed.append(mission.key)
	game.intro_left = 0.0
	var r: HordeRun = game.runner
	r.start(game.data.levels, 80604, 0, [0, 1], [0], [3, Power.ID], purchased_upgrades(4))
	flat_road(r)
	r.world_px = 1020.0
	var pickup_x: float = r.ANCHOR + 532.0
	r.add_entity(Power.PICKUP, pickup_x, r.FLOOR - 65.0)
	var moto := r.add_entity("moto", pickup_x + 348.0)
	var car := r.add_entity("car", pickup_x + 739.0)
	var bomb := r.add_entity("bomb", pickup_x + 1110.0)
	var bus := r.add_entity("bus", pickup_x + 1645.0)
	bus.required_count = 12

	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	var start_frame := Engine.get_process_frames()
	var cast_at := -1.0
	var charged_at := -1.0
	var discharge_at := -1.0
	var peak_zoom := 0.0
	var horde_before_bus := 0
	for i in 420:
		await process_frame
		if cast_at < 0.0 and r.scrap.transforming(r):
			cast_at = Engine.get_process_frames() / FPS
		if r.scrap.transforming(r):
			peak_zoom = maxf(peak_zoom, float(game.camera_zoom))
		if r.scrap.ready_to_discharge():
			if charged_at < 0.0:
				charged_at = Engine.get_process_frames() / FPS
			horde_before_bus = r.active_count()
		if r.scrap.spent and discharge_at < 0.0:
			discharge_at = Engine.get_process_frames() / FPS
		if discharge_at > 0.0 and Engine.get_process_frames() / FPS - discharge_at > 2.16:
			break
		if i % 30 == 0:
			print("SCRAP_FRAME ", i, " speed=", r.time_scale, " coins=", r.coins, " marks=", r.scrap.marks, " hits=", r.cars)
	expect(cast_at >= 0.0 and peak_zoom > float(game.CAMERA_BASE_ZOOM) + 0.06, "a câmera aproxima na coleta")
	expect(moto.taken and car.taken and bomb.taken and charged_at > cast_at, "três conversões reais carregam o prêmio")
	expect(bus.taken and r.scrap.spent and discharge_at > charged_at, "o ônibus é convertido no contato")
	expect(horde_before_bus >= 1 and horde_before_bus < int(bus.required_count) and r.losses == 0, "confirma o efeito ao encostar e a sobrevivência da horda")
	var masks: Dictionary = game.scrap_view.mint.silhouettes
	for name in ["moto", "car", "bomb", "bus"]:
		expect(masks.has(name) and masks[name].stamps.size() >= 10, "a silhueta vem do sprite de " + name)
	expect(game.scrap_view.footprints.blink_count >= 3, "as passadas no chão formam pegadas animadas")
	var counts := {}
	for name in masks:
		counts[name] = masks[name].stamps.size()
	var trace := {
		"base": "0.11.7", "level": r.scrap.level, "active_horde": r.active_count(),
		"coins": r.coins, "vehicles": r.cars, "losses": r.losses,
		"trim_start": maxf(0.0, (start_frame - 2) / FPS), "cast": cast_at,
		"charged": charged_at, "discharge": discharge_at, "zoom_peak": peak_zoom,
		"coin_shapes": counts, "blinking_steps": game.scrap_view.footprints.blink_count,
	}
	var path := OS.get_environment("SCRAP_PREVIEW_TRACE")
	var file := FileAccess.open(path, FileAccess.WRITE)
	expect(file != null, "o relatório da gravação deve ser salvo")
	if file != null:
		file.store_string(JSON.stringify(trace, "\t"))
		file.close()
	print("SCRAP_RECORD ", JSON.stringify(trace))
