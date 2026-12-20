extends SceneTree

const Power := preload("res://scripts/webbound.gd")
const Stride := preload("res://scripts/webbound_stride.gd")
const Actions := preload("res://scripts/webbound_actions.gd")
const FPS := 30.0
const SWING_HOLD := 0.24
const SWING_PIT := 358.0
var game

func _initialize() -> void:
	call_deferred("run")

func prepare_course() -> HordeRun:
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.tutorial_complete = true
	game.data.power_owned.append(Power.ID)
	for upgrade in MonsterCatalog.WEBBOUND_UPGRADES:
		game.data.power_levels[upgrade] = 1
	for mission in HordeMissionCatalog.active(game.data):
		game.data.claimed.append(mission.key)
	game.start_run()
	game.intro_left = 0.0
	var street: HordeRun = game.runner
	clear_course(street)
	street.add_entity(Power.PICKUP, street.ANCHOR + 293.0, street.FLOOR - 65.0)
	for i in range(3):
		street.add_entity("coin", street.ANCHOR + 95.0 + i * 53.0, street.FLOOR - 42.0)
	return street

func clear_course(street: HordeRun) -> void:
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

func check_extra_recruit() -> bool:
	var flat := HordeRun.new()
	flat.start({}, 231, 0, [0], [0], [Power.ID], {})
	clear_course(flat)
	var count := flat.active_count()
	var spawn_slots := flat.remaining_soul_slots()
	flat.collect_bonus_pickup(Power.PICKUP, Vector2(flat.ANCHOR, flat.FLOOR - 65.0))
	var seen := {}
	var margin := 0.0
	var arrived := false
	for tick in range(390):
		flat.advance(1.0 / FPS)
		for e: Dictionary in flat.entities:
			if e.kind != "civilian" or seen.has(int(e.id)): continue
			seen[int(e.id)] = bool(e.get("delivery", {}).get("extra", false))
			margin = float(e.x) - float(flat.view_right)
		for e: Dictionary in flat.drain_events():
			if e.type == "webbound_recruit": arrived = true
	var passed := (flat.webbound.level == 1 and not flat.webbound.active() and arrived
		and seen.size() == 1 and bool(seen.values()[0]) and margin > 70.0 and flat.webbound.deliveries.called == 1
		and flat.active_count() == count + 1 and flat.souls == 1 and flat.recruits == 1
		and flat.remaining_soul_slots() == spawn_slots)
	print("WEBBOUND_BASE ", {"horda": flat.active_count(), "almas": flat.souls, "fora_da_tela_px": margin, "ok": passed})
	return passed

func check_stride() -> bool:
	var runner_art: Stride = game.webbound_view.stride
	if not runner_art.ready(): return false
	var seen := {}
	for sample in range(Stride.FRAME_COUNT * 4):
		seen[Stride.frame_index(Stride.CYCLE_LENGTH * sample / float(Stride.FRAME_COUNT * 4))] = true
	var pixels := runner_art.atlas.get_image()
	var maximum_offset := 0.0
	var airborne := 0
	for index in Stride.FRAME_COUNT:
		var region := Stride.frame_rect(index)
		if not Rect2i(Vector2i.ZERO, pixels.get_size()).encloses(region): return false
		var lowest := -1
		for y in range(region.end.y - 1, region.end.y - 50, -1):
			for x in range(region.position.x, region.end.x):
				if pixels.get_pixel(x, y).a >= 0.55:
					lowest = y
					break
			if lowest >= 0: break
		if lowest < 0: return false
		var relative := lowest - region.position.y
		if float(Stride.CONTACTS[index]) >= 0.0:
			maximum_offset = maxf(maximum_offset, absf(relative - Stride.ORIGIN.y) * Stride.SCALE)
		elif relative < Stride.ORIGIN.y - 2.0:
			airborne += 1
	var loops := Stride.frame_index(Stride.CYCLE_LENGTH) == Stride.frame_index(0.0)
	var passed := loops and seen.size() == Stride.FRAME_COUNT and maximum_offset < 1.2 and airborne >= 4
	print("WEBBOUND_STRIDE ", {"poses_completas": seen.size(), "poses_no_ar": airborne, "erro_da_sola_px": maximum_offset, "ok": passed})
	return passed

func check_actions() -> bool:
	var atlas: ImageTexture = game.webbound_view.actions.atlas
	if atlas == null: return false
	var pixels := atlas.get_image()
	var bounds := Rect2i(Vector2i.ZERO, pixels.get_size())
	var sole_error := 0.0
	for index in Actions.HANDS.size():
		var region := Actions.frame_rect(index)
		if not bounds.encloses(region): return false
		var hand := region.position + Vector2i(Actions.HANDS[index])
		if pixels.get_pixelv(hand).a < 0.70: return false
		if index > Actions.Cel.READY and index != Actions.Cel.DEEP_LAND: continue
		var lowest := -1
		for y in range(region.end.y - 1, region.position.y + 380, -1):
			for x in range(region.position.x, region.end.x):
				if pixels.get_pixel(x, y).a >= 0.63:
					lowest = y - region.position.y
					break
			if lowest >= 0: break
		if lowest < 0: return false
		sole_error = maxf(sole_error, absf(float(lowest) - Actions.ORIGIN.y) * Actions.SCALE)
	var passed := sole_error <= 1.2
	print("WEBBOUND_ACTIONS ", {"poses": Actions.HANDS.size(), "erro_apoio_px": sole_error, "ok": passed})
	return passed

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
	var street := prepare_course()
	var base_ok := check_extra_recruit()
	var stride_ok := check_stride()
	var actions_ok := check_actions()
	var web: Power = street.webbound
	var cues := {}
	var gap: Dictionary = {}
	var swing_gap: Dictionary = {}
	var swinging_members := {}
	var cocoon_ids := {}
	var duplicated_passengers := false
	var car: Dictionary = {}
	var bus: Dictionary = {}
	var first_frame := Engine.get_process_frames()
	var started := float(first_frame) / FPS
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	for i in range(780):
		await process_frame
		var now := float(Engine.get_process_frames() - first_frame) / FPS
		if street.dead or street.leader_index() < 0: break
		var lead: Dictionary = street.members[street.leader_index()]
		if web.transforming(street) and not cues.has("coleta"):
			cues.coleta = now
		if web.active() and gap.is_empty():
			cues.ativo = now
			gap = street.add_entity("gap", float(lead.x) + 276.0, street.FLOOR, 0, 229.0)
		if not web.rescuer.is_empty() and not cues.has("resgate"):
			cues.resgate = now
		if web.rescued > 0 and not cues.has("salvo"):
			cues.salvo = now
		if web.deliveries.called > 0 and not cues.has("primeira_teia"):
			cues.primeira_teia = now
		if web.deliveries.bonus_recruited > 0 and not cues.has("primeiro_recruta"):
			cues.primeiro_recruta = now
		if web.deliveries.called == 2 and not cues.has("segunda_teia"):
			cues.segunda_teia = now
		if web.deliveries.bonus_recruited == 2 and web.rescue_ready and car.is_empty():
			cues.captura = now
			car = street.add_entity("car", float(lead.x) + 376.0, street.FLOOR, 0, 70, true, 2)
			car.required_count = 4
			car.passengers = [0, 1]
		if not car.is_empty() and not web.tug.is_empty() and not cues.has("puxao"):
			cues.puxao = now
		if web.flips > 0 and not cues.has("carro"):
			cues.carro = now
		for entity: Dictionary in street.entities:
			if entity.get("webbound_cocoon", false):
				cocoon_ids[int(entity.id)] = true
				if not cues.has("casulos"): cues.casulos = now
				duplicated_passengers = duplicated_passengers or not game.passenger_captures.active.is_empty()
		if web.brood_ready and bus.is_empty():
			cues.carga = now
			bus = street.add_entity("bus", float(lead.x) + 493.0, street.FLOOR, 0, 70, true, 2)
			bus.required_count = 8
		if not bus.is_empty() and not web.tug.is_empty() and web.tug.charged and not cues.has("brood"):
			cues.brood = now
		if web.brood_flips > 0 and not cues.has("onibus"):
			cues.onibus = now
		if cues.has("onibus") and swing_gap.is_empty() and now - float(cues.onibus) > 1.85:
			swing_gap = street.add_entity("gap", float(lead.x) + 492.0, street.FLOOR, 0, SWING_PIT)
			for coin in range(5):
				var coin_x := float(swing_gap.x) - 15.0 + coin * 71.0
				street.add_entity("coin", coin_x, street.FLOOR - 181.0 - float(coin) * 17.0)
		if not swing_gap.is_empty() and not cues.has("swing_pulo") and float(swing_gap.x) - float(lead.x) <= 114.0:
			street.jump()
			game.jump_held = true
			cues.swing_pulo = now
		if cues.has("swing_pulo") and not cues.has("swing_solto") and now - float(cues.swing_pulo) >= SWING_HOLD:
			game.jump_held = false
			street.release_jump()
			cues.swing_solto = now
		if cues.has("swing_solto") and not cues.has("swing_toque") and now - float(cues.swing_pulo) >= 0.43:
			street.jump()
			cues.swing_toque = now
		for member: Dictionary in street.members:
			if member.has("web_swing"):
				swinging_members[int(member.id)] = true
				if not cues.has("swing"): cues.swing = now
		if cues.has("swing") and not cues.has("swing_pouso") and float(lead.x) >= float(swing_gap.x) + SWING_PIT and int(lead.air_jumps) == 0:
			cues.swing_pouso = now
		if cues.has("ativo") and not web.active():
			if not cues.has("fim"): cues.fim = now
			if now - float(cues.fim) > 0.82: break
	var check := (base_ok and stride_ok and actions_ok and web.rescued == 1
		and web.deliveries.bonus_recruited == 2 and web.deliveries.cocoon_recruited == 4 and web.captured == 6
		and web.flips == 2 and web.brood_flips == 1 and street.losses == 0 and cocoon_ids.size() >= 2
		and not duplicated_passengers and swinging_members.size() >= 3 and cues.has("swing_pouso") and cues.has("fim"))
	var stats := {"cenas": cues, "inicio": started, "resgates": web.rescued, "recrutas_extras": web.deliveries.bonus_recruited,
		"capturados_na_teia": web.captured, "veiculos": web.flips, "brood": web.brood_flips,
		"casulos": cocoon_ids.size(), "web_swing": swinging_members.size(), "poses_novas": actions_ok,
		"duplicacao_de_passageiros": duplicated_passengers, "base": base_ok, "almas": street.souls,
		"perdas": street.losses, "horda": street.active_count(), "ok": check}
	var trace_path := OS.get_environment("WEBBOUND_TRACE")
	if not trace_path.is_empty():
		var trace := FileAccess.open(trace_path, FileAccess.WRITE)
		trace.store_string(JSON.stringify(stats, "\t") + "\n")
	print("WEBBOUND_PREVIEW ", JSON.stringify(stats))
	game.set_process(false)
	game.set_physics_process(false)
	game.sound.set_enabled(false)
	game.queue_free()
	for i in range(4): await process_frame
	quit(0 if check else 2)
