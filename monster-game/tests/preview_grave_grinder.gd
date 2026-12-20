extends SceneTree

const Power := preload("res://scripts/grave_grinder.gd")
const FPS := 60
var game
var cue_frame := 0

func _initialize() -> void:
	call_deferred("demo")

func quiet_track(run: HordeRun) -> void:
	run.entities.clear()
	run.physics_gaps.clear()
	run.physics_surfaces.clear()
	run.tunnels.clear()
	run.next_segment = 99999
	run.next_pattern_world = INF
	run.bonus_director.next_window = INF
	run.terrain.reset()
	run.terrain.generated_to = 1.0e8
	run.terrain.segments[0].end = 1.0e8
	run.world_px = 1610.0

func verify_base() -> bool:
	var street := HordeRun.new()
	street.start({}, 72, 0, [0], [0], [Power.ID], {})
	quiet_track(street)
	var bomb := street.add_entity("bomb", street.ANCHOR + 165.0, street.FLOOR)
	var car := street.spawn_rushing_car(street.ANCHOR + 590.0, 0)
	var bus := street.add_entity("bus", street.ANCHOR + 810.0, street.FLOOR, 0, 70.0, false, 1)
	var air := street.add_entity("air_bomb", street.ANCHOR + 370.0, street.FLOOR - 240.0)
	street.collect_bonus_pickup(Power.PICKUP, Vector2(street.ANCHOR, street.FLOOR - 62.0))
	for i in range(220):
		street.advance(1.0 / 60.0)
	var passed: bool = bool(bomb.taken) and not bool(air.taken) and street.losses == 0 \
		and street.grave_grinder.active() and is_equal_approx(street.grave_grinder.duration, 8.0) \
		and car.get("grinder_sawn", false) and bus.get("grinder_sawn", false) \
		and street.cars == 2 and street.active_count() == 2 and street.rescues == 1
	print("GRINDER_BASE ", {"bomba":bomb.taken, "aerea":air.taken,
		"carro_em_movimento":car.get("grinder_sawn", false), "onibus":bus.get("grinder_sawn", false),
		"passageiros":street.rescues, "ok":passed})
	return passed

func verify_extension() -> bool:
	var street := HordeRun.new()
	street.start({}, 74, 0, [0], [0], [Power.ID], {"grinder_saw": 1, "grinder_turbo": 1, "grinder_time": 1})
	quiet_track(street)
	street.collect_bonus_pickup(Power.PICKUP, Vector2(street.ANCHOR, street.FLOOR - 62.0))
	var power: Power = street.grave_grinder
	if not is_equal_approx(power.duration, 18.0) or not power.turbo_upgraded:
		return false
	for i in range(17 * FPS):
		street.advance(1.0 / FPS)
	if not power.active() or absf(power.left - 1.0) > 0.02:
		return false
	for i in range(FPS + 1):
		street.advance(1.0 / FPS)
	return not power.active()

func verify_docking() -> float:
	var street := HordeRun.new()
	street.start({}, 73, 0, [0], [0], [Power.ID], {"grinder_saw": 1})
	quiet_track(street)
	street.add_entity("air_bomb", street.ANCHOR + 490.0, street.FLOOR - 252.0)
	street.collect_bonus_pickup(Power.PICKUP, Vector2(street.ANCHOR, street.FLOOR - 62.0))
	var power: Power = street.grave_grinder
	for i in range(135):
		var previous := power.state
		street.advance(1.0 / 60.0)
		if previous == Power.FlightState.INBOUND and power.state == Power.FlightState.READY:
			var lead: Dictionary = street.members[street.leader_index()]
			return power.position.distance_to(power.wrist(street, lead, false))
	return INF

func demo() -> void:
	root.size = Vector2i(1280, 720)
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for i in range(200):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run") and current_scene.sound != null:
			game = current_scene
			break
	if not is_instance_valid(game):
		quit(1)
		return
	var base_ok := verify_base()
	var duration_ok := verify_extension()
	var dock_error := verify_docking()
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.tutorial_complete = true
	game.data.player_level = 9
	game.data.wallet = 7000
	var market_ok: bool = game.buy_power(Power.ID)
	var saw_upgrade := MonsterCatalog.POWER_UPGRADES.find_custom(func(row): return row.id == "grinder_saw")
	var turbo_upgrade := MonsterCatalog.POWER_UPGRADES.find_custom(func(row): return row.id == "grinder_turbo")
	var time_upgrade := MonsterCatalog.POWER_UPGRADES.find_custom(func(row): return row.id == "grinder_time")
	market_ok = market_ok and not game.buy_power_upgrade(time_upgrade) \
		and game.buy_power_upgrade(saw_upgrade) and game.buy_power_upgrade(turbo_upgrade) \
		and not game.buy_power_upgrade(time_upgrade)
	game.data.player_level = 10
	market_ok = market_ok and game.buy_power_upgrade(time_upgrade) \
		and MonsterCatalog.ordered_power_level(Power.ID, game.data.power_levels) == 4
	var art_ok: bool = game.grinder_view.load_art()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	game.start_run()
	game.intro_left = 0.0
	var street: HordeRun = game.runner
	quiet_track(street)
	street.add_entity(Power.PICKUP, street.ANCHOR + 230.0, street.FLOOR - 64.0)
	var mine := street.add_entity("bomb", street.ANCHOR + 538.0, street.FLOOR)
	var car := street.add_entity("car", street.ANCHOR + 830.0, street.FLOOR, 0, 70.0, false, 0)
	var bus := street.add_entity("bus", street.ANCHOR + 1460.0, street.FLOOR, 0, 70.0, false, 1)
	var first := street.add_entity("air_bomb", street.ANCHOR + 1260.0, street.FLOOR - 262.0)
	var second := street.add_entity("helicopter", street.ANCHOR + 2070.0, street.FLOOR - 270.0)
	var third := street.add_entity("air_bomb", street.ANCHOR + 2730.0, street.FLOOR - 225.0)
	for i in range(11):
		var x := street.ANCHOR + 270.0 + i * 170.0
		street.add_entity("coin", x, street.FLOOR - 62.0)
	var power: Power = street.grave_grinder
	var cues := {}
	var flights := 0
	var returns := 0
	var last := Power.FlightState.READY
	var armed := false
	cue_frame = Engine.get_process_frames()
	for i in range(10 * FPS + 24):
		await process_frame
		if street.dead:
			break
		if i == 7 * FPS + 26:
			game.press_at(Vector2(735, 410), 1)
		elif i == 9 * FPS:
			game.release_touch(1)
		var lead := street.leader_index()
		if lead >= 0 and power.jet_strength(street, street.members[lead]) > 0.18 and not cues.has("jato"):
			cues.jato = float(i) / FPS
		if power.active() and not armed:
			cues.ativou = float(i) / FPS
			armed = true
		if car.get("grinder_sawn", false) and not cues.has("carro"):
			cues.carro = float(i) / FPS
		if bus.get("grinder_sawn", false) and not cues.has("onibus"):
			cues.onibus = float(i) / FPS
		if power.state != last:
			if power.state == Power.FlightState.OUTBOUND:
				flights += 1
				cues["solta_%d" % flights] = float(i) / FPS
			if power.state == Power.FlightState.INBOUND:
				cues["impacto_%d" % flights] = float(i) / FPS
			if power.state == Power.FlightState.READY and last == Power.FlightState.INBOUND:
				returns += 1
				cues["encaixe_%d" % returns] = float(i) / FPS
			last = power.state
	var passed: bool = base_ok and duration_ok and market_ok and art_ok and armed and mine.taken and first.taken and second.taken \
		and cues.has("carro") and cues.has("onibus") and cues.has("jato") and power.duration == 18.0 \
		and flights >= 2 and returns == flights and street.losses == 0 and dock_error < 1
	var report := {"ok":passed, "base":base_ok, "mercado":market_ok, "arte":art_ok, "coleta":armed,
		"chao":mine.taken, "bomba_aerea":first.taken, "helicoptero":second.taken, "segunda_bomba":third.taken,
		"duracao_estendida":duration_ok, "duracao":power.duration, "saidas":flights, "voltas":returns,
		"desvio_do_encaixe":dock_error, "perdas":street.losses,
		"inicio":float(cue_frame) / FPS, "cenas":cues}
	var trace := OS.get_environment("GRINDER_TRACE")
	if not trace.is_empty():
		var file := FileAccess.open(trace, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t") + "\n")
	print("GRINDER_PREVIEW ", JSON.stringify(report))
	game.set_physics_process(false)
	game.set_process(false)
	game.sound.set_enabled(false)
	game.queue_free()
	for i in range(4):
		await process_frame
	quit(0 if passed else 2)
