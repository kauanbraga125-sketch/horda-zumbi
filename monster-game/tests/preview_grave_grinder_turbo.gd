extends SceneTree

const Power := preload("res://scripts/grave_grinder.gd")
const FPS := 60
const DT := 1.0 / FPS
const GAP_WIDTH := 490.0
var game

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

func measure_jump(turbo: bool, hold: float) -> Dictionary:
	var street := HordeRun.new()
	street.start({}, 83, 0, [0], [0], [Power.ID], {"grinder_saw": 1, "grinder_turbo": int(turbo)})
	quiet_track(street)
	var edge := street.ANCHOR + 21.0
	var goal: float = float(street.world_px) + edge + GAP_WIDTH
	street.add_entity("gap", edge, street.FLOOR, 0, GAP_WIDTH)
	street.collect_bonus_pickup(Power.PICKUP, Vector2(street.ANCHOR, street.FLOOR - 64.0))
	street.jump()
	var pulses := 0
	var highest := 0.0
	var landed := false
	for i in range(180):
		street.advance(DT, float(i) * DT < hold)
		for event in street.drain_events():
			if event.type == "grinder_ignite":
				pulses += 1
		if street.dead:
			break
		if street.leader_index() < 0:
			continue
		var m: Dictionary = street.members[street.leader_index()]
		highest = maxf(highest, street.FLOOR - float(m.y))
		if street.world_px + float(m.x) >= goal and street.has_floor(float(m.x)) and absf(float(m.y) - street.FLOOR) < 1.0:
			landed = true
			break
	return {"pulses": pulses, "height": roundi(highest), "landed": landed, "losses": street.losses,
		"duration": street.grave_grinder.duration}

func verify_air_dock() -> bool:
	var street := HordeRun.new()
	street.start({}, 84, 0, [0], [0], [Power.ID], {"grinder_saw": 1, "grinder_turbo": 1})
	quiet_track(street)
	var bomb := street.add_entity("air_bomb", street.ANCHOR + 520.0, street.FLOOR - 325.0)
	street.collect_bonus_pickup(Power.PICKUP, Vector2(street.ANCHOR, street.FLOOR - 64.0))
	street.jump()
	var power: Power = street.grave_grinder
	for i in range(134):
		var previous := power.state
		street.advance(DT, i < 75)
		if previous == Power.FlightState.INBOUND and power.state == Power.FlightState.READY:
			var m: Dictionary = street.members[street.leader_index()]
			return bool(bomb.taken) and power.turbo_pose(m) >= 0 and power.fired_this_jump(m) \
				and power.position.distance_to(power.wrist(street, m, false)) < 0.05
	return false

func verify_descent_control() -> Dictionary:
	var street := HordeRun.new()
	street.start({}, 87, 0, [0], [0], [Power.ID], {"grinder_saw": 1, "grinder_turbo": 1})
	quiet_track(street)
	street.collect_bonus_pickup(Power.PICKUP, Vector2(street.ANCHOR, street.FLOOR - 64.0))
	street.jump()
	var power: Power = street.grave_grinder
	var held_samples := 0
	var held_speed := 0.0
	var held_flame := 1.0
	var released_speed := 0.0
	var released_flame := 1.0
	var ignitions := 0
	for i in range(114):
		var held := i < 98
		street.advance(DT, held)
		for event in street.drain_events():
			if event.type == "grinder_ignite":
				ignitions += 1
		var lead: Dictionary = street.members[street.leader_index()]
		if held and float(lead.air_time) > HordeBalance.MAX_HOLD + 0.05 and float(lead.vy) > 0.0:
			held_samples += 1
			held_speed = maxf(held_speed, float(lead.vy))
			held_flame = minf(held_flame, power.jet_strength(street, lead))
		elif i == 111:
			released_speed = float(lead.vy)
			released_flame = power.jet_strength(street, lead)
	var passed := ignitions == 1 and held_samples >= 12 and held_flame >= 0.9 \
		and held_speed <= Power.DESCENT_SPEED + 0.01 and released_speed >= held_speed + 120.0 and released_flame < 0.01
	return {"ok": passed, "quadros_segurando": held_samples, "velocidade_segurando": held_speed,
		"velocidade_soltando": released_speed, "chama_segurando": held_flame, "chama_soltando": released_flame}

func demo() -> void:
	root.size = Vector2i(1280, 720)
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for i in range(210):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run") and current_scene.sound != null:
			game = current_scene
			break
	if not is_instance_valid(game):
		quit(1)
		return
	var regular := measure_jump(false, 1.25)
	var quick := measure_jump(true, 0.08)
	var boosted := measure_jump(true, 1.25)
	var dock_ok := verify_air_dock()
	var descent := verify_descent_control()
	var jump_ok: bool = boosted.landed and boosted.pulses == 1 and boosted.duration == 13.0 \
		and not regular.landed and regular.pulses == 0 and quick.pulses == 0 and boosted.height > regular.height + 42
	print("GRINDER_TURBO_REGRA ", {"normal": regular, "toque": quick, "segurado": boosted,
		"encaixe_no_ar": dock_ok, "descida": descent, "ok": jump_ok and descent.ok})
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.tutorial_complete = true
	game.data.player_level = 9
	game.data.wallet = 6800
	var market_ok: bool = game.buy_power(Power.ID)
	var saw_index := MonsterCatalog.POWER_UPGRADES.find_custom(func(row): return row.id == "grinder_saw")
	var turbo_index := MonsterCatalog.POWER_UPGRADES.find_custom(func(row): return row.id == "grinder_turbo")
	market_ok = market_ok and not game.buy_power_upgrade(turbo_index) and game.buy_power_upgrade(saw_index) and game.buy_power_upgrade(turbo_index)
	var art_ok: bool = game.grinder_view.load_art() and game.grinder_view.load_turbo()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	game.start_run()
	game.intro_left = 0.0
	var street: HordeRun = game.runner
	quiet_track(street)
	street.add_member(0, false)
	for i in range(street.members.size()):
		street.members[i].x = street.slot_x(i)
	street.add_entity(Power.PICKUP, street.ANCHOR + 224.0, street.FLOOR - 64.0)
	street.add_entity("crate", street.ANCHOR + 484.0, street.FLOOR)
	var cliffs := [
		street.add_entity("gap", street.ANCHOR + 752.0, street.FLOOR, 0, GAP_WIDTH),
		street.add_entity("gap", street.ANCHOR + 2080.0, street.FLOOR, 0, GAP_WIDTH),
	]
	var bomb := street.add_entity("air_bomb", street.ANCHOR + 1342.0, street.FLOOR - 331.0)
	for i in range(6):
		var location := street.ANCHOR + 740.0 + float(i) * 88.0
		street.add_entity("coin", location, street.FLOOR - 153.0 - sin(float(i) * PI / 5.0) * 136.0)
	for i in range(6):
		var location := street.ANCHOR + 2080.0 + float(i) * 88.0
		street.add_entity("coin", location, street.FLOOR - 165.0 - sin(float(i) * PI / 5.0) * 113.0)
	var start_frame := Engine.get_process_frames()
	var held_at := -1.0
	var current_gap := 0
	var landings := 0
	var previous_grounded := true
	var airborne_phases: Dictionary = {}
	var overlaps := false
	var slow_frames := 0
	var cues := {}
	for tick in range(12 * FPS + 12):
		await process_frame
		if street.dead or street.leader_index() < 0:
			break
		var t := float(tick) / FPS
		var lead: Dictionary = street.members[street.leader_index()]
		var grounded := street.has_floor(float(lead.x)) and absf(float(lead.y) - street.FLOOR) < 1.0
		if current_gap < cliffs.size() and grounded and int(lead.air_jumps) == 0 \
				and float(cliffs[current_gap].x) - float(lead.x) <= 25.0:
			game.press_at(Vector2(735, 410), 1)
			held_at = t
			current_gap += 1
			cues["decolagem_%d" % current_gap] = t
		var group_grounded: bool = street.members.all(func(member): return not member.falling and int(member.air_jumps) == 0)
		if held_at >= 0.0 and ((current_gap == 1 and group_grounded and t - held_at > 0.50)
				or (current_gap == 2 and t - held_at >= 1.58)):
			game.release_touch(1)
			cues["soltou_%d" % current_gap] = t
			held_at = -1.0
		var power: Power = street.grave_grinder
		var pose := power.turbo_pose(lead)
		if pose >= 0:
			airborne_phases[pose] = true
		if power.jet_strength(street, lead) > 0.15 and current_gap > 0:
			var marker := "jato_%d" % current_gap
			if not cues.has(marker): cues[marker] = t
			overlaps = overlaps or power.detached()
			if current_gap == 1 and float(lead.vy) > 0.0 and not grounded and game.jump_held:
				slow_frames += 1
				if not cues.has("comeco_descida"): cues.comeco_descida = t
		if grounded and not previous_grounded and current_gap > landings:
			landings += 1
			cues["pouso_%d" % landings] = t
		previous_grounded = grounded
	var passed: bool = jump_ok and descent.ok and dock_ok and market_ok and art_ok and current_gap == 2 and landings == 2 \
		and street.active_count() == 2 and street.losses == 0 and bomb.taken and overlaps and airborne_phases.size() == 4 and slow_frames >= 75
	var report := {"ok": passed, "regra": jump_ok, "encaixe_no_ar": dock_ok, "mercado": market_ok, "folha": art_ok,
		"abismos": landings, "horda": street.active_count(), "perdas": street.losses, "bomba": bomb.taken,
		"serra_durante_impulso": overlaps, "poses": airborne_phases.keys(), "descida": descent, "quadros_descida": slow_frames,
		"inicio": float(start_frame) / FPS, "cenas": cues}
	var trace := OS.get_environment("GRINDER_TURBO_TRACE")
	if not trace.is_empty():
		var file := FileAccess.open(trace, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "\t") + "\n")
	print("GRINDER_TURBO_PREVIEW ", JSON.stringify(report))
	game.set_process(false)
	game.set_physics_process(false)
	game.sound.set_enabled(false)
	game.queue_free()
	for i in range(4):
		await process_frame
	quit(0 if passed else 2)
