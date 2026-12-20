extends SceneTree

const Titan = preload("res://scripts/patchwork_titan.gd")
const TitanRig = preload("res://scripts/patchwork_titan_rig.gd")
const DT := 1.0 / 60.0
const FPS := 30.0

var game
var failed := false

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error("PATCHWORK TITAN: " + message)

func upgrades(level: int) -> Dictionary:
	var result := {}
	for i in range(level - 1):
		result[MonsterCatalog.TITAN_UPGRADES[i]] = 1
	return result

func flat_road(r: HordeRun) -> void:
	r.entities.clear()
	r.physics_gaps.clear()
	r.physics_surfaces.clear()
	r.next_segment = 99999
	r.next_pattern_world = 1.0e8
	r.bonus_director.next_window = INF
	r.terrain.reset()
	r.terrain.generated_to = 1.0e8
	r.terrain.segments[0].end = 1.0e8

func new_run(level: int, own := true) -> HordeRun:
	var r := HordeRun.new()
	r.start({"horde": 3}, 11732, 0, [0], [0], [3, Titan.ID] if own else [3], upgrades(level))
	flat_road(r)
	return r

func verify_levels() -> void:
	var locked := new_run(1, false)
	expect(not locked.collect_bonus_pickup(Titan.PICKUP, Vector2.ZERO), "o poder fechado não é coletado")
	for level in range(1, 5):
		var r := new_run(level)
		var pickup := r.add_entity(Titan.PICKUP, HordeRun.ANCHOR + 135.0, r.FLOOR - 65.0)
		for i in range(46):
			r.advance(DT)
		expect(pickup.taken and r.titan.transforming(r) and r.time_scale < 0.70, "a coleta normal inicia a montagem")
		for i in range(176):
			r.advance(DT)
		expect(r.titan.active() and r.titan.level == level, "a transformação usa as compras da corrida")
		expect(r.titan.duration == Titan.DURATION[level - 1] and r.titan.lens_count() == mini(2, level - 1),
			"tempo e quantidade de feixes seguem os níveis")
		expect(r.titan.beams.size() == r.titan.lens_count(), "os olhos comprados disparam")
		expect(not r.power_eligible(), "a transformação não acumula bônus concorrente")
		if level >= 3:
			expect(r.titan.guard(r, Vector2.ZERO) and not r.titan.guard(r, Vector2.ZERO), "a blindagem absorve só um impacto")
		r.titan.left = DT * 0.5
		r.advance(DT)
		expect(not r.titan.active() and r.titan.beams.is_empty() and r.titan.heated.is_empty(), "o fim limpa os feixes e o calor")

func verify_thermal() -> void:
	var r := new_run(2)
	r.titan.level = 2
	r.titan.activate(r)
	var beam: Dictionary = r.titan.beams[0]
	var origin: Vector2 = beam.origin
	var angle := Titan.beam_angle(0, 0.0)
	var x := origin.x + (r.FLOOR - 37.0 - origin.y) / tan(angle)
	var bomb := r.add_entity("bomb", x)
	r.titan.follow(r, 0.09)
	expect(not bomb.taken and r.titan.heated.has(bomb.id), "a primeira passada aquece sem quebrar")
	expect(is_equal_approx((r.titan.beams[0].end - origin).angle(), angle), "a presença de um alvo não redireciona o feixe")
	var initial_heat := float(r.titan.heated.get(bomb.id, {}).get("amount", -1.0))
	r.titan.left = r.titan.duration - 0.85
	r.titan.follow(r, 0.12)
	expect(is_equal_approx(float(r.titan.heated.get(bomb.id, {}).get("amount", -2.0)), initial_heat),
		"o calor não aumenta quando o laser está fora")
	r.titan.left = r.titan.duration
	r.titan.follow(r, 0.09)
	expect(not bomb.taken and float(r.titan.heated.get(bomb.id, {}).get("amount", -1.0)) > initial_heat,
		"o segundo contato continua o aquecimento")
	r.titan.follow(r, 0.10)
	r.titan.follow(r, 0.10)
	expect(bomb.taken and bomb.get("titan_laser", false) and int(r.mission_stats.get("bombs_broken", 0)) == 1,
		"a destruição só ocorre após exposição suficiente e conta uma única vez")
	var early := new_run(2)
	var advanced := new_run(4)
	early.titan.level = 2
	advanced.titan.level = 4
	expect(is_equal_approx(advanced.titan.heat_rate(), early.titan.heat_rate() * 1.65), "a sobrecarga acelera o aquecimento")
	expect(absf(Titan.beam_angle(0, 0.3) - Titan.beam_angle(0, 0.9)) > 0.3, "a varredura muda de ângulo com o tempo")
	var stool := r.add_entity("crate", HordeRun.ANCHOR + 64.0)
	r.titan.stomp(r, Vector2(HordeRun.ANCHOR, r.FLOOR))
	expect(stool.taken and not stool.get("titan_laser", false), "o pisão quebra um obstáculo próximo mesmo sem feixe")

func verify_market() -> void:
	game.data = MonsterCatalog.defaults()
	game.data.wallet = 20000
	expect(not game.buy_power(Titan.ID), "compra exige chegar ao nível 4")
	game.data.player_level = 4
	expect(game.buy_power(Titan.ID), "titã pode ser comprado no mercado")
	var first := MonsterCatalog.POWER_UPGRADES.find_custom(func(item: Dictionary) -> bool:
		return item.id == MonsterCatalog.TITAN_UPGRADES[0])
	game.data.player_level = 9
	expect(not game.buy_power_upgrade(first + 2), "as melhorias têm ordem")
	for i in range(3):
		expect(game.buy_power_upgrade(first + i), "melhoria %d comprada pelo fluxo normal" % (i + 1))
	var loaded: Dictionary = game.read_save()
	expect(Titan.ID in loaded.power_owned and MonsterCatalog.ordered_power_level(Titan.ID, loaded.power_levels) == 4,
		"o save restaura o novo poder e as melhorias")

func verify_stride() -> void:
	const PHASE_DELTA := 0.0005
	var support_speed := Vector3(-TitanRig.STEP_LENGTH, 0.0, 0.0)
	for near: bool in [true, false]:
		var phase_offset := 0.0 if near else 0.5
		for boundary: float in [TitanRig.STANCE, 1.0]:
			var phase := boundary - phase_offset
			var before := TitanRig.boots(phase - PHASE_DELTA, near, true, 0.0)
			var at_contact := TitanRig.boots(phase, near, true, 0.0)
			var after := TitanRig.boots(phase + PHASE_DELTA, near, true, 0.0)
			expect(is_zero_approx(at_contact.y) and is_zero_approx(at_contact.z), "a sola assenta de forma plana na troca de apoio")
			expect(((at_contact - before) / PHASE_DELTA).distance_to(support_speed) < 3.0
				and ((after - at_contact) / PHASE_DELTA).distance_to(support_speed) < 3.0,
				"o pé mantém a velocidade ao sair e voltar ao chão")
		var distance := phase_offset * TitanRig.STEP_LENGTH
		var delta := PHASE_DELTA * TitanRig.STEP_LENGTH
		var before := TitanRig.sample(Vector2.ZERO, distance - delta, 0.0, 0.0, true)
		var after := TitanRig.sample(Vector2.ZERO, distance + delta, 0.0, 0.0, true)
		expect(absf(before.torso.y - after.torso.y) < 0.05, "o tronco mantém a altura na troca de apoio")

func run() -> void:
	root.size = Vector2i(1280, 720)
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for i in range(190):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run"):
			game = current_scene
			break
	if not is_instance_valid(game):
		push_error("PATCHWORK TITAN: o jogo não abriu")
		quit(2)
		return
	for i in range(3):
		await process_frame
	if "--verify" in OS.get_cmdline_user_args():
		verify_levels()
		verify_thermal()
		verify_market()
		verify_stride()
		print("TITAN_VERIFY ", not failed)
	else:
		await record()
	game.set_process(false)
	game.set_physics_process(false)
	game.sound.set_enabled(false)
	game.queue_free()
	for i in range(4):
		await process_frame
	quit(2 if failed else 0)

func record() -> void:
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.levels.horde = 3
	game.data.power_owned.append(Titan.ID)
	game.data.power_levels.merge(upgrades(4), true)
	game.data.tutorial_complete = true
	for mission in HordeMissionCatalog.active(game.data):
		game.data.claimed.append(mission.key)
	game.start_run()
	game.intro_left = 0.0
	var r: HordeRun = game.runner
	flat_road(r)
	r.world_px = 1900.0
	var pickup := r.add_entity(Titan.PICKUP, r.ANCHOR + 365.0, r.FLOOR - 65.0)
	for i in range(4):
		r.add_entity("coin", r.ANCHOR + 101.0 + i * 65.0, r.FLOOR - 48.0)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	var first_frame := Engine.get_process_frames()
	var cue := {}
	var targets: Array[Dictionary] = []
	var jump_release := INF
	var peak_heat := 0.0
	var peak_zoom := 0.0
	var laser_bombs := 0
	var laser_cars := 0
	var seen: Dictionary = {}
	for i in range(533):
		await process_frame
		if r.dead or r.leader_index() < 0:
			break
		var now := float(Engine.get_process_frames() - first_frame) / FPS
		var lead: Dictionary = r.members[r.leader_index()]
		if r.titan.transforming(r):
			peak_zoom = maxf(peak_zoom, float(game.camera_zoom))
			if not cue.has("coleta"):
				cue.coleta = now
		if r.titan.active() and not cue.has("ativo"):
			cue.ativo = now
			targets.append(r.add_entity("bomb", r.ANCHOR + 421.0))
			targets.append(r.add_entity("car", r.ANCHOR + 715.0, r.FLOOR, 0, 70, false, 2))
			targets.append(r.add_entity("bomb", r.ANCHOR + 1080.0))
			targets.append(r.add_entity("bus", r.ANCHOR + 1490.0, r.FLOOR, 0, 70, false, 4))
			targets.append(r.add_entity("crate", r.ANCHOR + 2100.0))
			targets.append(r.add_entity("car", r.ANCHOR + 2520.0, r.FLOOR, 0, 70, false, 1))
		if not cue.has("ativo"):
			continue
		for heat in r.titan.heated.values():
			peak_heat = maxf(peak_heat, float(heat.amount))
			if not cue.has("calor") and heat.amount >= 0.35:
				cue.calor = now
		for target in targets:
			if target.taken and target.get("titan_laser", false) and not seen.has(target.id):
				seen[target.id] = true
				if target.kind == "bomb":
					laser_bombs += 1
					if not cue.has("bomba"): cue.bomba = now
				elif MonsterCatalog.VEHICLES.has(target.kind):
					laser_cars += 1
					if not cue.has("veiculo"): cue.veiculo = now
		if r.titan.active() and now - float(cue.ativo) >= 4.15 and not cue.has("salto") and HordeJump.grounded(r, lead):
			r.jump()
			game.jump_held = true
			jump_release = float(r.elapsed) + 0.16
			cue.salto = now
		if float(r.elapsed) >= jump_release:
			r.release_jump()
			game.jump_held = false
			jump_release = INF
		if cue.has("salto") and not cue.has("pisao") and float(lead.landed_at) > 0.0 and float(r.elapsed) - float(lead.landed_at) < 0.06:
			cue.pisao = now
		if not r.titan.active() and now > float(cue.ativo) + 0.1:
			cue.fim = now
			break
	expect(pickup.taken and cue.has("ativo") and peak_zoom > 1.20, "a prévia grava a coleta real em câmera lenta")
	expect(cue.has("calor") and peak_heat >= 0.40, "a prévia mostra calor acumulado")
	expect(laser_bombs > 0 and laser_cars > 0, "a prévia mostra bomba e veículo destruídos pelo tempo do laser")
	expect(cue.has("pisao"), "a prévia mostra o salto e a aterrissagem pesada")
	var result := {"cenas": cue, "bombas_laser": laser_bombs, "veiculos_laser": laser_cars,
		"calor_max": peak_heat, "zoom": peak_zoom, "perdas": r.losses,
		"inicio": maxf(0.0, float(first_frame - 2) / FPS)}
	var trace := FileAccess.open(OS.get_environment("TITAN_PREVIEW_TRACE"), FileAccess.WRITE)
	if trace != null:
		trace.store_string(JSON.stringify(result, "\t"))
	print("TITAN_RECORD ", JSON.stringify(result))
