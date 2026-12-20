extends SceneTree

const Power = preload("res://scripts/awakening.gd")
const FRESH := 6069
const DT := 1.0 / 60.0

var game
var checks := 0
var failed := false

func _initialize() -> void:
	call_deferred("main")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failed = true
		push_error("DESPERTAR: " + message)

func main() -> void:
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for i in 180:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run"):
			game = current_scene
			break
	if not is_instance_valid(game):
		quit(1)
		return
	for i in 3:
		await process_frame
	if "--previa" in OS.get_cmdline_user_args():
		await record()
	else:
		verify()
	print("DESPERTAR ", checks, " verificações")
	game.set_process(false)
	game.set_physics_process(false)
	game.queue_free()
	current_scene = null
	for i in 5:
		await process_frame
	quit(2 if failed else 0)

func flat_road(r: HordeRun) -> void:
	r.entities.clear()
	r.physics_gaps.clear()
	r.physics_surfaces.clear()
	r.next_pattern_world = 100000000.0
	r.terrain.segments[0].end = 100000000.0

func create_run(seed_value: int, owned_power := true) -> HordeRun:
	var r := HordeRun.new()
	var powers := [3, MonsterCatalog.AWAKENING_POWER] if owned_power else [3]
	r.start({}, seed_value, 0, [0, 1, 2, 3, 4], [0], powers)
	flat_road(r)
	return r

func finish_transformation(r: HordeRun) -> void:
	for i in ceili(r.transform_duration / DT) + 1:
		if r.transform_left <= 0.0:
			break
		r.advance(DT)

func check_bonus_draw(seed_first: int, area_offset: int, owned_power: bool) -> int:
	for seed_value in range(seed_first, seed_first + 400):
		var r := create_run(seed_value, owned_power)
		if area_offset > 0:
			r.world_px = 65000.0
			r.completed_tunnels = area_offset
			r.entered_tunnels = area_offset
			r.bonus_director.reschedule(r.world_px, 305.0)
		r.world_px = maxf(r.world_px, r.bonus_director.next_window - r.ANCHOR - 10.0)
		for frames in 80:
			r.world_px += 70.0
			r.bonus_director.tick(r)
			if not r.entities.is_empty():
				break
		for e in r.entities:
			if e.kind == Power.PICKUP:
				if area_offset == 0 and float(e.bonus_world) >= float(r.tunnels[0].entry):
					continue
				return seed_value
	return -1

func verify() -> void:
	var first := check_bonus_draw(1, 0, true)
	var later := check_bonus_draw(1, 3, true)
	print("SORTEIO antes_do_tunel=", first, " trecho_posterior=", later)
	check(first > 0, "a primeira janela pode sortear o poder antes do primeiro túnel")
	check(later > 0, "trechos posteriores continuam sorteando o poder")
	check(check_bonus_draw(first, 0, false) == -1, "a compra no Mercado controla o sorteio")
	game.data = MonsterCatalog.defaults()
	game.data.wallet = 5000
	check(not game.buy_power(MonsterCatalog.AWAKENING_POWER), "poder trancado inicialmente no Mercado")
	game.data.story.cleared = 1
	check(game.buy_power(MonsterCatalog.AWAKENING_POWER) and game.read_save().power_owned.has(MonsterCatalog.AWAKENING_POWER),
		"desbloqueio comprado e salvo")

	var r := create_run(FRESH)
	var start_count := r.active_count()
	var start := Vector2(r.ANCHOR, r.FLOOR - 65.0)
	var pickup_world := start + Vector2(r.world_px, 0.0)
	r.add_entity(Power.PICKUP, start.x, start.y)
	r.advance(DT)
	check(r.awakening_transforming() and r.bonuses == 1 and r.active_count() == start_count,
		"a coleta inicia a transformação sem contar os fantasmas na horda")
	check(r.awakening.seal_world.is_equal_approx(pickup_world), "a quebra começa na posição do selo")
	check(not r.collect_bonus_pickup(Power.PICKUP, start) and r.bonuses == 1, "não acumula ativações")
	var jump_before: int = r.jump_sequence
	r.jump()
	check(r.jump_sequence == jump_before, "a transformação retém o pulo como Super Fly e Mascarado")
	for i in 36:
		r.advance(DT)
	check(is_equal_approx(r.time_scale, 0.22) and not r.awakening.active() and r.awakening.waves.is_empty(),
		"a corrida desacelera antes do poder e da contagem começarem")
	finish_transformation(r)
	check(r.awakening.active() and is_equal_approx(r.awakening.left, Power.SECONDS),
		"o poder recebe a duração toda ao concluir a transformação")

	var bus := r.add_entity("bus", r.ANCHOR + 445.0, r.FLOOR, 0, 70, false, 4)
	var car := r.add_entity("car", r.ANCHOR + 1040.0, r.FLOOR, 0, 70, false, 2)
	r.jump()
	for i in 155:
		r.advance(DT, i < 20)
	var events := r.drain_events()
	var lands := events.filter(func(e): return e.type == "awakening_land")
	var hits := events.filter(func(e): return e.type == "awakening_hit")
	var breaks := events.filter(func(e): return e.type == "awakening_seal_break")
	check(breaks.size() == 1, "o som da quebra dispara uma única vez na coleta")
	check(lands.size() == 1, "só a aterrissagem do líder dispara a onda reforçada")
	check(hits.size() == 2 and bus.taken and car.taken and r.cars == 2 and r.awakening.flipped == 2, "ônibus vira e a onda alcança o carro")
	check(r.souls == 6 and r.active_count() == start_count + 6, "passageiros usam a conversão normal uma única vez")
	for i in 560:
		r.advance(DT)
	check(not r.awakening.active() and not r.awakening.visible() and r.active_count() == start_count + 6,
		"fim e dissolução removem só a horda espectral")
	var gap_run := create_run(FRESH)
	gap_run.collect_bonus_pickup(Power.PICKUP, start)
	finish_transformation(gap_run)
	gap_run.add_entity("gap", gap_run.ANCHOR + 250.0, gap_run.FLOOR, 0, 160.0)
	var target := gap_run.add_entity("car", gap_run.ANCHOR + 650.0, gap_run.FLOOR, 0, 70, false, 2)
	gap_run.awakening.launch(gap_run, gap_run.ANCHOR, true)
	gap_run.awakening.advance_waves(gap_run, 0.64)
	check(not target.taken and gap_run.awakening.waves.is_empty(), "a onda termina na borda do buraco")
	for kind in [2, 3]:
		var standard := create_run(FRESH)
		standard.power_owned.append(2)
		standard.grant_perk(kind)
		finish_transformation(standard)
		check(standard.perk_kind == kind and standard.perk_left > 0.0 and not standard.awakening.visible(),
			"o poder %d conclui a própria transformação" % kind)

func record() -> void:
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.story.cleared = 1
	game.data.tutorial_complete = true
	game.data.power_owned.append(MonsterCatalog.AWAKENING_POWER)
	game.data.levels.horde = 2
	game.start_run()
	game.intro_left = 0.0
	var r: HordeRun = game.runner
	flat_road(r)
	r.bonus_director.next_window = INF
	r.world_px = 1020.0
	var pickup_x := r.ANCHOR + 640.0
	r.add_entity(Power.PICKUP, pickup_x, r.FLOOR - 65.0)
	r.add_entity("bus", pickup_x + 820.0, r.FLOOR, 0, 70, false, 4)
	r.add_entity("car", pickup_x + 1358.0, r.FLOOR, 0, 70, false, 2)
	r.add_entity("tank", pickup_x + 2500.0, r.FLOOR, 0, 70, false, 3)
	for i in 6:
		r.add_entity("coin", pickup_x + 1680.0 + 60 * i, r.FLOOR - 104.0 - 80.0 * sin(i * PI / 5))
	var jumps := 0
	var release := -1.0
	var closest_zoom := 0.0
	var restored_camera := false
	for frame in 445 + ceili(r.transform_duration * 30.0):
		await process_frame
		if r.awakening_transforming():
			closest_zoom = maxf(closest_zoom, game.camera_zoom)
		elif r.awakening.active() and r.awakening.age > 1.3:
			restored_camera = restored_camera or is_equal_approx(game.camera_zoom, game.CAMERA_BASE_ZOOM)
		if r.awakening.active() and (jumps == 0 and r.awakening.age >= 0.78 or jumps == 1 and r.awakening.age >= 5.28):
			r.jump()
			game.jump_held = true
			jumps += 1
			release = r.elapsed + 0.24
		if game.jump_held and r.elapsed >= release:
			game.jump_held = false
			r.release_jump()
		if frame % 30 == 0:
			print("QUADRO ", frame, " metros=", r.distance(), " duração=", snappedf(r.awakening.left, 0.01),
				" carros=", r.cars, " saltos=", r.jump_sequence, " velocidade=", snappedf(r.time_scale, 0.01),
				" zoom=", snappedf(game.camera_zoom, 0.001))
	check(is_equal_approx(closest_zoom, game.CAMERA_TRANSFORM_ZOOM) and restored_camera,
		"a câmera alcança o zoom das outras transformações e volta ao normal")
	check(jumps == 2 and r.clean_jumps >= 2, "a prévia mostrou dois saltos completos")
	check(r.cars >= 2 and r.souls >= 6, "a prévia mostrou conversão de dois veículos")
	check(r.tunnel_number() == 0 and not r.awakening.active(), "efeito completo antes do primeiro túnel")
