extends SceneTree

const Power := preload("res://scripts/horde_unleashed.gd")
const FPS := 60
const DT := 1.0 / FPS
const TOUCH := Vector2(687.0, 388.0)
const FINGER := 1
var game

func _initialize() -> void:
	call_deferred("demo")

func quiet_track(street: HordeRun) -> void:
	street.entities.clear()
	street.physics_gaps.clear()
	street.physics_surfaces.clear()
	street.tunnels.clear()
	street.next_segment = 99999
	street.next_pattern_world = INF
	street.bonus_director.next_window = INF
	street.terrain.reset()
	street.terrain.generated_to = 100000000.0
	street.terrain.segments[0].end = street.terrain.generated_to
	street.world_px = 1610.0

func base_rules() -> bool:
	var street := HordeRun.new()
	street.start({}, 436, 0, [0], [0], [Power.ID], {})
	quiet_track(street)
	var lead := float(street.ANCHOR)
	var floor := float(street.FLOOR)
	street.collect_bonus_pickup(Power.PICKUP, Vector2(lead, floor - 64.0))
	for i in range(ceilf(street.transform_duration * FPS) + 1):
		street.advance(DT)
	var power := street.unleashed
	var car := street.add_entity("car", lead + 370.0, floor, 0, 70.0, false, 1)
	var gap := street.add_entity("gap", lead + 990.0, floor, 0, 280.0)
	var spans := 0
	var released := false
	for i in range(365):
		var ready: bool = float(gap.x) - lead < 380.0
		if power.raised > 0.6 and not power.next_span.is_empty():
			released = true
		street.advance(DT, ready and not released)
		for event in street.drain_events():
			if event.type == "unleashed_crossed":
				spans += 1
		if street.dead:
			break
	var success: bool = power.duration == 8.0 and power.population() == 30 \
		and car.get("unleashed_smashed", false) and spans == 1 and street.losses == 0 \
		and street.rescues == 1 and street.active_count() == 2
	print("UNLEASHED_BASE ", {"ok": success, "travessias": spans, "resgates": street.rescues,
		"perdas": street.losses, "reforcos": power.population()})
	return success

func upgrade_index(id: String) -> int:
	return MonsterCatalog.POWER_UPGRADES.find_custom(func(row): return row.id == id)

func aim_for_reward(street: HordeRun, kind: String) -> bool:
	for candidate in range(700):
		street.bonus_director.rng.seed = candidate
		if street.bonus_director.draw_reward(street) == kind:
			street.bonus_director.rng.seed = candidate
			return true
	return false

func progression_rules() -> bool:
	var street := HordeRun.new()
	var levels := {}
	var order: Array = MonsterCatalog.ORDERED_POWER_UPGRADES[Power.ID]
	for tier in range(5):
		street.start({}, 437, 0, [0], [0], [Power.ID], levels)
		quiet_track(street)
		var power := street.unleashed
		if not street.collect_bonus_pickup(Power.PICKUP, Vector2(street.ANCHOR, street.FLOOR - 65.0)):
			return false
		while power.transforming(street):
			street.advance(DT)
		if power.duration != Power.DURATIONS[tier] or power.population() != 30:
			return false
		for i in range(31):
			street.advance(DT, true)
		street.advance(DT)
		street.jump()
		for i in range(13):
			street.advance(DT, true)
		if power.drop_time > 0.0 or power.raised < 0.86 or power.fast_drop:
			return false
		street.advance(DT)
		street.jump()
		street.advance(DT, true)
		street.advance(DT)
		if not power.fast_drop:
			return false
		for i in range(13):
			street.advance(DT)
		if power.slam_left <= 0.0:
			return false
		if tier < order.size():
			levels[order[tier]] = 1
	return true

func demo() -> void:
	root.size = Vector2i(1280, 720)
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for tick in range(250):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run") and current_scene.sound != null:
			game = current_scene
			break
	if not is_instance_valid(game):
		quit(1)
		return
	var base_ok := base_rules()
	var levels_ok := progression_rules()
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.tutorial_complete = true
	game.data.player_level = 13
	game.data.wallet = 12000
	var market_ok: bool = game.buy_power(Power.ID) and not game.buy_power_upgrade(upgrade_index("unleashed_time"))
	for id in ["unleashed_climb", "unleashed_weight", "unleashed_slam", "unleashed_time"]:
		market_ok = market_ok and game.buy_power_upgrade(upgrade_index(id))
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	game.start_run()
	game.intro_left = 0.0
	game.toast_left = 0.0
	var street: HordeRun = game.runner
	quiet_track(street)
	street.add_member(0, false, Vector2(street.ANCHOR - 52.0, street.FLOOR))
	var x := float(street.ANCHOR) + 373.0
	var floor := float(street.FLOOR)
	var mystery := street.add_entity(HordeBonusDirector.RELIQUARY, x + 195.0, floor - 65.0)
	var draw_ok := aim_for_reward(street, Power.PICKUP)
	street.add_entity("bomb", x + 540.0, floor)
	var car := street.add_entity("car", x + 830.0, floor, 0, 70.0, false, 1)
	var gaps: Array[Dictionary] = [
		street.add_entity("gap", x + 1570.0, floor, 0, 495.0),
		street.add_entity("gap", x + 3770.0, floor, 0, 550.0),
	]
	var bus := street.add_entity("bus", x + 2550.0, floor, 0, 70.0, false, 2)
	var tank := street.add_entity("tank", x + 4850.0, floor, 0, 70.0, false, 2)
	for gap in gaps:
		var row := street.new_coin_row(5)
		for j in range(5):
			var at := float(gap.x) - 360.0 + j * 68.0
			street.add_entity("coin", at, floor - 256.0 - sin(float(j) * PI / 4.0) * 42.0).coin_row = row
	for i in range(7):
		street.add_entity("coin", x + 2670.0 + i * 140.0, floor - 62.0)
	var cues := {}
	var power: Power = street.unleashed
	var next_gap := 0
	var previous_span := false
	var grip_count := 0
	var completed := 0
	var slam_cued := [false, false]
	var pressed_at := -1
	var pressing_slam := -1
	var practice := 0
	var practice_started := 0.0
	var second: Dictionary = {}
	var second_revealed := -1.0
	var starting_frame := Engine.get_process_frames()
	var peak := 0.0
	var count_at_peak := 0
	var landed := 0
	var losses_seen := 0
	for tick in range(37 * FPS):
		await process_frame
		if street.dead:
			break
		var t := float(tick) / FPS
		if street.losses > losses_seen:
			cues["perda_%d" % street.losses] = t
			losses_seen = street.losses
		var front := street.leader_index()
		if front < 0:
			continue
		var lead_x: float = street.members[front].x
		if power.transforming(street) and not cues.has("coleta"):
			cues.coleta = t
		if power.active() and not cues.has("sino"):
			cues.sino = t
		if power.active() and next_gap == 0:
			var since := t - float(cues.get("sino", t))
			if practice == 0 and since > 0.73:
				game.press_at(TOUCH, FINGER)
				practice = 1
				practice_started = t
			elif practice == 1 and t - practice_started >= 0.47:
				game.release_touch(FINGER)
				practice = 2
				practice_started = t
			elif practice == 2 and t - practice_started >= 0.19:
				game.press_at(TOUCH, FINGER)
				practice = 3
			elif practice == 3 and power.drop_time <= 0.0:
				cues.retomou_subida = t
				practice = 4
				practice_started = t
			elif practice == 4 and t - practice_started >= 0.16:
				game.release_touch(FINGER)
				practice = 5
		if power.active() and practice == 5 and next_gap < gaps.size() and power.span.is_empty() and power.drop_time <= 0.0:
			var remaining := float(gaps[next_gap].x) - lead_x
			var label := "subida_%d" % (next_gap + 1)
			if remaining < 444.0 and not cues.has(label):
				game.press_at(TOUCH, FINGER)
				cues[label] = t
			if game.jump_held and remaining <= 90.0 and not power.next_span.is_empty():
				game.release_touch(FINGER)
				cues["solta_%d" % (next_gap + 1)] = t
				next_gap += 1
		if not power.span.is_empty() and bool(power.span.latched) and grip_count < next_gap:
			grip_count += 1
			cues["agarrada_%d" % grip_count] = t
		if previous_span and power.span.is_empty():
			completed += 1
			cues["travessia_%d" % completed] = t
		previous_span = not power.span.is_empty()
		if completed > 0 and power.drop_time > 0.0 and not slam_cued[completed - 1] and pressed_at < 0 and pressing_slam < 0:
			var vehicle := bus if completed == 1 else tank
			var front_edge := float(vehicle.x) - float(vehicle.width) * 0.5
			if front_edge - lead_x < 215.0 and power.raised >= 0.29:
				game.press_at(TOUCH, FINGER)
				pressed_at = tick
				pressing_slam = completed - 1
				cues["pancada_%d" % completed] = t
		if pressed_at >= 0 and tick - pressed_at >= 2:
			game.release_touch(FINGER)
			pressed_at = -1
		if pressing_slam >= 0 and power.fast_drop:
			slam_cued[pressing_slam] = true
			pressing_slam = -1
		if power.slam_left > 0.0 and landed < completed:
			landed += 1
			cues["impacto_%d" % landed] = t
		for target in [["carro", car], ["onibus", bus], ["tanque", tank]]:
			if target[1].get("unleashed_smashed", false) and not cues.has(target[0]):
				cues[target[0]] = t
		peak = maxf(peak, power.raised)
		count_at_peak = maxi(count_at_peak, street.active_count() + power.visible_reinforcements(street))
		if cues.has("sino") and not power.active() and not cues.has("fim"):
			cues.fim = t
		if cues.has("fim") and second.is_empty() and t - float(cues.fim) >= 0.28:
			draw_ok = draw_ok and aim_for_reward(street, "boost")
			second = street.add_entity(HordeBonusDirector.RELIQUARY, lead_x + 373, floor - 65)
			cues.segunda_reliquia = t
		if not second.is_empty() and second.taken and second_revealed < 0.0 and street.boost_left > 0.0:
			second_revealed = t
			cues.segundo_poder = t
		if second_revealed >= 0.0 and t - second_revealed >= 1.65:
			break
	var passed: bool = base_ok and levels_ok and market_ok and draw_ok and completed == 2 and grip_count == 2 and landed == 2 \
		and slam_cued.all(func(value): return value) and bus.get("unleashed_smashed", false) \
		and tank.get("unleashed_smashed", false) and street.losses == 0 and street.active_count() == 7 \
		and count_at_peak == 37 and peak >= 0.98 and not power.active() and cues.has("fim") \
		and mystery.taken and second_revealed >= 0.0 and cues.has("retomou_subida")
	var report := {"ok": passed, "base": base_ok, "mercado": market_ok, "horda": street.active_count(),
		"maior_horda": count_at_peak, "salvos": street.rescues, "perdas": street.losses, "moedas": street.coins,
		"travessias": completed, "garras": grip_count, "pancadas": slam_cued, "torre": peak,
		"causas_de_perda": street.loss_causes, "cinco_niveis": levels_ok, "reliquias": draw_ok and second_revealed >= 0.0,
		"inicio": float(starting_frame) / FPS, "cenas": cues}
	var path := OS.get_environment("UNLEASHED_TRACE")
	if not path.is_empty():
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t") + "\n")
	print("UNLEASHED_PREVIEW ", JSON.stringify(report))
	game.set_physics_process(false)
	game.set_process(false)
	game.sound.set_enabled(false)
	game.queue_free()
	for i in range(4):
		await process_frame
	quit(0 if passed else 2)
