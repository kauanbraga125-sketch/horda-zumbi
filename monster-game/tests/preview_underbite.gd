extends SceneTree

const Power := preload("res://scripts/underbite.gd")
const FPS := 30.0

var game
var start_frame := 0
var cues := {}

func _initialize() -> void:
	call_deferred("run")

func empty_road(street: HordeRun) -> void:
	street.entities.clear()
	street.physics_gaps.clear()
	street.physics_surfaces.clear()
	street.tunnels.clear()
	street.next_segment = 99999
	street.next_pattern_world = 1.0e8
	street.bonus_director.next_window = INF
	street.terrain.reset()
	street.terrain.generated_to = 1.0e8
	street.terrain.segments[0].end = 1.0e8
	street.world_px = 1610.0

func base_check() -> bool:
	var street := HordeRun.new()
	street.start({}, 351, 0, [0], [0], [Power.ID], {})
	empty_road(street)
	street.collect_bonus_pickup(Power.PICKUP, Vector2(street.ANCHOR, street.FLOOR - 65.0))
	for i in range(108):
		if street.underbite.active(): break
		street.advance(1.0 / FPS)
	var power: Power = street.underbite
	var lead: Dictionary = street.members[street.leader_index()]
	var gap := street.add_entity("gap", float(lead.x) + 64.0, street.FLOOR, 0, 420.0)
	var gap_blocks_dig := power.available(street) and not power.dig(street) and not power.busy()
	street.entities.erase(gap)
	street.physics_gaps.erase(gap)
	var bomb := street.add_entity("bomb", float(lead.x) + 171.0, street.FLOOR)
	var first_dive := power.dig(street)
	var no_overlap := not power.dig(street)
	for i in range(94):
		street.advance(1.0 / FPS)
		if not power.busy(): break
	for i in range(ceili(power.duration * FPS)):
		if power.left <= 0.14: break
		street.advance(1.0 / FPS)
	var second_dive := power.dig(street)
	for i in range(8):
		if power.left <= 0.0: break
		street.advance(1.0 / FPS)
	var finishes_after_expiry := power.busy() and power.left == 0.0 and not power.dig(street)
	for i in range(94):
		if not power.active(): break
		street.advance(1.0 / FPS)
	var ended := not power.active() and not power.dig(street)
	var passed: bool = (power.level == 1 and is_equal_approx(power.duration, 8.0)
		and gap_blocks_dig and first_dive and no_overlap and second_dive and power.uses == 2
		and finishes_after_expiry and ended and not bomb.taken and street.losses == 0)
	print("UNDERBITE_BASE ", {"mergulhos": power.uses, "bomba_intacta": not bomb.taken,
		"saida_ao_zerar": finishes_after_expiry, "encerrou": ended, "ok": passed})
	return passed

func prepare(horde: int, seed: int) -> HordeRun:
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.tutorial_complete = true
	game.data.player_level = 10
	game.data.power_owned.append(Power.ID)
	for upgrade in MonsterCatalog.UNDERBITE_UPGRADES:
		game.data.power_levels[upgrade] = 1
	for mission in HordeMissionCatalog.active(game.data):
		game.data.claimed.append(mission.key)
	game.start_run()
	game.intro_left = 0.0
	var street: HordeRun = game.runner
	street.run_seed = seed
	empty_road(street)
	while street.active_count() < horde:
		street.add_member(0, false)
	for i in range(street.members.size()):
		street.members[i].x = street.slot_x(i)
	street.add_entity(Power.PICKUP, street.ANCHOR + 262, street.FLOOR - 65.0)
	for i in range(3):
		street.add_entity("coin", street.ANCHOR + 78.0 + i * 53.0, street.FLOOR - 42.0)
	return street

func clock() -> float:
	return float(Engine.get_process_frames() - start_frame) / FPS

func press_dig() -> void:
	var hud: Dictionary = game.gameplay_ui.hud_layout(game.full_rect())
	game.press_at(hud.effect.get_center(), 1)
	game.release_touch(1)

func preview_road() -> bool:
	var street := prepare(3, 44)
	var power: Power = street.underbite
	var bomb := street.add_entity("bomb", street.ANCHOR + 952.0, street.FLOOR)
	var spikes := street.add_entity("spikes", float(bomb.x) + 84.0, street.FLOOR)
	var coins: Array[Dictionary] = []
	for i in range(3):
		coins.append(street.add_entity("coin", float(bomb.x) + i * 47.0 - 24.0,
			street.FLOOR - 147.0 - sin(float(i) * PI * 0.5) * 27.0))
	var car := street.add_entity("car", street.ANCHOR + 2150.0, street.FLOOR, 0, 70.0, true, 2)
	car.passengers = [0, 1]
	var pressed_first := false
	var pressed_second := false
	var emerged := 0
	for i in range(756):
		await process_frame
		if street.dead or street.leader_index() < 0: break
		var lead: Dictionary = street.members[street.leader_index()]
		if power.transforming(street) and not cues.has("coleta"): cues.coleta = clock()
		if power.active() and not cues.has("corrida"): cues.corrida = clock()
		if power.active() and not pressed_first and float(bomb.x) - float(lead.x) < 168.0:
			pressed_first = true
			press_dig()
			cues.mergulho = clock()
		var rising := 0
		for path: Dictionary in power.journeys.values():
			if path.lifted: rising += 1
		emerged = maxi(emerged, rising)
		if rising > 0 and not cues.has("emersao"): cues.emersao = clock()
		if power.uses == 1 and not power.busy() and not pressed_second and float(car.x) - float(lead.x) < 278.0:
			pressed_second = true
			press_dig()
			cues.mordida = clock()
		if not cues.has("sulco") and not game.underbite_view.coins.is_empty(): cues.sulco = clock()
		if not cues.has("bico_aberto") and power.bite_progress(street) >= 0.40: cues.bico_aberto = clock()
		if power.flips > 0 and not cues.has("carro"):
			cues.carro = clock()
		if power.uses == 2 and not power.busy() and cues.has("carro") and clock() - float(cues.carro) > 1.23:
			press_dig()
			if power.uses == 3: cues.terceiro_mergulho = clock()
		if power.uses == 3 and not power.busy() and clock() - float(cues.terceiro_mergulho) > 2.23: break
	var collected := coins.filter(func(coin): return coin.taken).size()
	var ok: bool = (pressed_first and pressed_second and power.uses == 3 and power.left > 0.0
		and not bomb.taken and not spikes.taken and collected == 3 and car.taken and power.flips == 1
		and cues.has("sulco") and cues.has("bico_aberto")
		and street.souls == 2 and street.losses == 0 and emerged == 3)
	print("UNDERBITE_ROAD ", {"usos": power.uses, "moedas_escavadas": collected, "carro": power.flips,
		"sairam": emerged, "almas": street.souls, "perdas": street.losses, "ok": ok})
	return ok

func preview_escape() -> bool:
	var street := prepare(5, 67)
	var power: Power = street.underbite
	var gap := street.add_entity("gap", street.ANCHOR + 946.0, street.FLOOR, 0, 378.0)
	cues.inicio_resgate = clock()
	var completed := false
	for i in range(495):
		await process_frame
		if street.dead or street.leader_index() < 0: break
		if power.active() and not cues.has("antes_do_buraco"): cues.antes_do_buraco = clock()
		if power.rescues > 0 and not cues.has("resgate"): cues.resgate = clock()
		if power.rescues > 0 and not power.busy() and not completed:
			completed = true
			cues.outra_borda = clock()
			for m: Dictionary in street.members:
				completed = completed and (float(m.x) > float(gap.x) + float(gap.width)) and not m.falling
			if not completed: break
		if completed and clock() - float(cues.outra_borda) >= 1.65: break
	var ok: bool = completed and power.rescues == 1 and power.available(street) and street.active_count() == 5 and street.losses == 0
	print("UNDERBITE_ESCAPE ", {"horda": street.active_count(), "resgates": power.rescues,
		"tempo_restante": power.left, "perdas": street.losses, "ok": ok})
	return ok

func run() -> void:
	root.size = Vector2i(1280, 720)
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for i in range(190):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run") and current_scene.sound != null:
			game = current_scene
			break
	if not is_instance_valid(game):
		push_error("A cena do Horda Zumbi não abriu.")
		quit(1)
		return
	for i in range(4): await process_frame
	var base_ok := base_check()
	var art_ok: bool = game.underbite_view.atlas != null and game.underbite_view.exit_offsets.size() == 24 \
		and game.underbite_view.earth.soil != null and game.underbite_view.bite.poses.all(func(p): return p != null)
	start_frame = Engine.get_process_frames()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	var road_ok := await preview_road()
	var escape_ok := await preview_escape()
	var passed := base_ok and art_ok and road_ok and escape_ok
	var trace := {"ok": passed, "inicio": float(start_frame) / FPS, "cenas": cues,
		"base": base_ok, "folha": art_ok, "pista": road_ok, "resgate": escape_ok}
	var target := OS.get_environment("UNDERBITE_TRACE")
	if not target.is_empty():
		var file := FileAccess.open(target, FileAccess.WRITE)
		file.store_string(JSON.stringify(trace, "\t") + "\n")
	print("UNDERBITE_PREVIEW ", JSON.stringify(trace))
	game.set_process(false)
	game.set_physics_process(false)
	game.sound.set_enabled(false)
	game.queue_free()
	for i in range(4): await process_frame
	quit(0 if passed else 2)
