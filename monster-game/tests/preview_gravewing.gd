extends SceneTree

const Dragon = preload("res://scripts/gravewing.gd")
const DT := 1.0 / 60.0
const FPS := 30.0
var game
var failed := false

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, note: String) -> void:
	if not ok:
		failed = true
		push_error("GRAVEWING: " + note)

func upgrades(level: int) -> Dictionary:
	var items := {}
	for i in range(level - 1):
		items[MonsterCatalog.GRAVEWING_UPGRADES[i]] = 1
	return items

func flat_course(r: HordeRun) -> void:
	r.entities.clear()
	r.physics_gaps.clear()
	r.physics_surfaces.clear()
	r.tunnels.clear()
	r.next_segment = 99999
	r.next_pattern_world = 1.0e8
	r.bonus_director.next_window = INF
	r.terrain.reset()
	r.terrain.generated_to = 1.0e8
	r.terrain.segments[0].end = 1.0e8
	r.world_px = 1650.0

func make_run(level: int, owned := true) -> HordeRun:
	var r := HordeRun.new()
	r.start({"horde": 3}, 27824, 0, [0], [0], [3, Dragon.ID] if owned else [3], upgrades(level))
	flat_course(r)
	return r

func activate(r: HordeRun) -> void:
	var pickup := r.add_entity(Dragon.PICKUP, r.ANCHOR + 125.0, r.FLOOR - 65.0)
	for i in range(52):
		r.advance(DT)
	expect(pickup.taken and r.gravewing.transforming(r) and r.time_scale < 0.70, "a coleta real inicia a montagem em câmera lenta")
	for i in range(150):
		r.advance(DT)
	expect(r.gravewing.active(), "a invocação chega à corrida")

func verify_flight_and_upgrades() -> void:
	var locked := make_run(1, false)
	expect(not locked.collect_bonus_pickup(Dragon.PICKUP, Vector2.ZERO), "o selo exige o poder comprado")
	var first_duration := 0.0
	for level in range(1, 5):
		var r := make_run(level)
		activate(r)
		expect(r.gravewing.level == level and is_equal_approx(r.gravewing.duration, Dragon.DURATION[level - 1]), "a partida usa a trilha comprada")
		expect(not r.power_eligible(), "o dragão usa uma transformação por vez")
		var count := r.active_count()
		r.add_member(0)
		expect(r.active_count() == count + 1 and r.slot_x(r.members.size() - 1) < r.slot_x(0), "um recruta entra no fim do corpo")
		r.jump()
		for i in range(65):
			r.advance(DT, true)
		expect(r.gravewing.glide_time > 0.2, "manter o pulo sustenta o voo")
		if level == 1:
			first_duration = r.gravewing.glide_time
		if level == 4:
			expect(r.gravewing.glide_time > first_duration + 0.20, "a forma final sustenta o voo por mais tempo")
		r.release_jump()
		expect((r.gravewing.breath_left > 0.0) == (level >= 2), "o bafo começa com o primeiro upgrade")
		r.gravewing.left = DT * 0.5
		r.advance(DT)
		expect(not r.gravewing.active() and r.gravewing.breath_left == 0.0 and r.gravewing.wave_travel < 0.0, "o fim da transformação limpa o ataque")

func verify_costume_carriers() -> void:
	var r := make_run(1)
	activate(r)
	var before := r.active_count()
	r.add_member(0)
	var indices := Dragon.costume_carriers(r)
	expect(indices.size() == before + 1 and indices[0] == r.leader_index(),
		"a fantasia monta um tecido por integrante, com a cabeça no líder")
	var grounded: Dictionary = r.members[indices[-1]]
	grounded.x = -35.0
	grounded.y = r.FLOOR
	var planted := Dragon.costume_hem(grounded)
	var neighbour_pose := Dragon.costume_hem(r.members[indices[-2]])
	var size := Dragon.costume_size(indices.size() - 1)
	var grounded_tip := Dragon.tail_tip(grounded, indices.size() - 1)
	grounded.y -= 85.0
	expect(Dragon.costume_hem(grounded).is_equal_approx(planted - Vector2(0, 85)),
		"a peça acompanha o mesmo zumbi do chão ao ar")
	expect(Dragon.costume_hem(r.members[indices[-2]]).is_equal_approx(neighbour_pose)
		and Dragon.costume_size(indices.size() - 1).is_equal_approx(size),
		"o pulo de um portador mantém o tamanho da sua peça e o apoio do vizinho")
	var airborne_tip := Dragon.tail_tip(grounded, indices.size() - 1)
	expect(airborne_tip.is_equal_approx(grounded_tip - Vector2(0, 85))
		and r.gravewing.tail_touches(r, airborne_tip) and not r.gravewing.tail_touches(r, grounded_tip),
		"a ponta da cauda e a coleta acompanham o salto do último portador")
	grounded.falling = true
	expect(Dragon.costume_carriers(r).size() == before, "o tecido de um zumbi que caiu sai da fila")

func verify_market() -> void:
	game.data = MonsterCatalog.defaults()
	game.data.wallet = 20000
	game.data.player_level = 4
	expect(not game.buy_power(Dragon.ID), "o nível 4 mantém o Gravewing bloqueado")
	game.data.player_level = 5
	expect(game.buy_power(Dragon.ID), "o Gravewing libera compra no nível 5")
	var step := MonsterCatalog.POWER_UPGRADES.find_custom(func(item: Dictionary) -> bool:
		return item.id == MonsterCatalog.GRAVEWING_UPGRADES[0])
	game.data.player_level = 10
	expect(not game.buy_power_upgrade(step + 1), "as melhorias seguem a ordem")
	for i in range(3):
		expect(game.buy_power_upgrade(step + i), "a melhoria é comprada pelo mercado")
	var saved: Dictionary = game.read_save()
	expect(Dragon.ID in saved.power_owned and MonsterCatalog.ordered_power_level(Dragon.ID, saved.power_levels) == 4,
		"as melhorias do dragão sobrevivem ao carregamento")

func stage_bomb(r: HordeRun, lead: Dictionary) -> Dictionary:
	var strike := r.gravewing.mouth(lead) + r.gravewing.aim(lead) * 184.0
	strike.x += r.speed * 0.13
	var bomb := r.add_entity("air_bomb", strike.x, strike.y)
	bomb.vx = 0.0
	return bomb

func verify_attacks() -> void:
	var r := make_run(4)
	activate(r)
	r.jump()
	for i in range(40): r.advance(DT, true)
	var lead: Dictionary = r.members[r.leader_index()]
	var bomb := stage_bomb(r, lead)
	r.release_jump()
	for i in range(15): r.advance(DT)
	expect(bomb.taken and r.gravewing.breath_bombs == 1 and r.gravewing.thermal_available,
		"um bafo quebra a bomba e abre a corrente térmica")
	var wave := int(r.jump_sequence)
	r.jump()
	for i in range(17): r.advance(DT, true)
	expect(wave == r.jump_sequence and r.gravewing.thermal_bounces == 1, "o segundo rasante usa o impulso do mesmo salto")
	var car := r.add_entity("car", r.ANCHOR + 386.0, r.FLOOR, 0, 70, false, 2)
	r.release_jump()
	for i in range(58): r.advance(DT)
	expect(car.taken and car.get("gravewing_burned", false) and r.gravewing.vehicles_flipped == 1,
		"a onda corre pela pista, vira o veículo e resgata os passageiros")
	expect(r.losses == 0, "o rasante atravessa o trecho sem perder elos")
	print("GRAVEWING_ATTACKS ", {
		"bombas": r.gravewing.breath_bombs, "rebotes": r.gravewing.thermal_bounces,
		"veiculos": r.gravewing.vehicles_flipped, "perdas": r.losses,
	})

func verify_stomp_trail() -> void:
	var r := make_run(4)
	activate(r)
	var lead: Dictionary = r.members[r.leader_index()]
	var dragon := r.gravewing
	var gap_distance := 90.0
	r.add_entity("gap", float(lead.x) + gap_distance, r.FLOOR, 0, 183.0)
	dragon.diving = true
	dragon.touchdown(r, lead, -1)
	for i in range(15):
		if dragon.wave_travel < 0.0: break
		dragon.advance_wave(r, DT)
	expect(dragon.wave_travel < 0.0 and dragon.wave_covered > 0.0 and dragon.wave_covered <= gap_distance,
		"a frente e o rastro de fogo ficam no trecho percorrido antes do buraco")
	dragon.reset()
	expect(dragon.wave_covered == 0.0 and dragon.wave_started_at == -INF, "a nova invocação limpa o pisão anterior")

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
		push_error("GRAVEWING: o jogo não abriu")
		quit(2)
		return
	for i in range(3): await process_frame
	if "--verify" in OS.get_cmdline_user_args():
		verify_flight_and_upgrades()
		verify_costume_carriers()
		verify_market()
		verify_attacks()
		verify_stomp_trail()
		print("GRAVEWING_VERIFY ", not failed)
	else:
		await record()
	game.set_process(false)
	game.set_physics_process(false)
	game.sound.set_enabled(false)
	game.queue_free()
	for i in range(4): await process_frame
	quit(2 if failed else 0)

func record() -> void:
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.levels.horde = 3
	game.data.power_owned.append(Dragon.ID)
	game.data.power_levels.merge(upgrades(4), true)
	game.data.tutorial_complete = true
	for mission in HordeMissionCatalog.active(game.data): game.data.claimed.append(mission.key)
	game.start_run()
	game.intro_left = 0.0
	var r: HordeRun = game.runner
	flat_course(r)
	for i in range(2): r.add_member(0, false)
	r.add_entity(Dragon.PICKUP, r.ANCHOR + 280.0, r.FLOOR - 65.0)
	for i in range(3): r.add_entity("coin", r.ANCHOR + 93.0 + float(i) * 68.0, r.FLOOR - 46.0)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	var first_frame := Engine.get_process_frames()
	var cue := {}
	var gap: Dictionary = {}
	var car: Dictionary = {}
	var cold_start := 0.0
	var rebound_at := INF
	var peak_zoom := 0.0
	var initial_count := r.active_count()
	for i in range(590):
		await process_frame
		var now := float(Engine.get_process_frames() - first_frame) / FPS
		if r.dead or r.leader_index() < 0: break
		var lead: Dictionary = r.members[r.leader_index()]
		if r.gravewing.transforming(r):
			peak_zoom = maxf(peak_zoom, float(game.camera_zoom))
			if not cue.has("coleta"): cue.coleta = now
		if r.gravewing.active() and not cue.has("ativo"):
			cue.ativo = now
			gap = r.add_entity("gap", r.ANCHOR + 372.0, r.FLOOR, 0, 225.0)
			for j in range(5):
				r.add_entity("coin", float(gap.x) - 35.0 + float(j) * 62.0, r.FLOOR - 185.0 - sin(float(j) / 4.0 * PI) * 55.0)
		if not cue.has("ativo"): continue
		if not cue.has("voo") and float(gap.x) < float(lead.x) + 110.0:
			r.jump()
			game.jump_held = true
			cue.voo = now
		elif cue.has("voo") and not cue.has("pouso") and now - float(cue.voo) >= 1.10:
			if game.jump_held:
				game.jump_held = false
				r.release_jump()
			if HordeJump.grounded(r, lead) and float(gap.x) + float(gap.width) < float(lead.x):
				cue.pouso = now
				var person := r.add_entity("civilian", r.ANCHOR + 420.0, r.FLOOR, 2)
				person.vx = 0.0
		if cue.has("pouso") and r.active_count() > initial_count and not cue.has("elo"):
			cue.elo = now
		if cue.has("pouso") and not cue.has("ataque") and now - float(cue.pouso) > 2.35 and HordeJump.grounded(r, lead):
			cue.ataque = now
			cold_start = float(r.elapsed)
			r.jump()
			game.jump_held = true
		if cue.has("ataque") and not cue.has("bafo") and float(r.elapsed) - cold_start > 0.66:
			stage_bomb(r, lead)
			game.jump_held = false
			r.release_jump()
			cue.bafo = now
		if r.gravewing.thermal_available and not cue.has("rebote"):
			cue.rebote = now
			rebound_at = float(r.elapsed)
			r.jump()
			game.jump_held = true
		if cue.has("rebote") and not cue.has("segundo_rasante") and float(r.elapsed) - rebound_at > 0.33:
			car = r.add_entity("car", r.ANCHOR + 386.0, r.FLOOR, 0, 70, false, 2)
			game.jump_held = false
			r.release_jump()
			cue.segundo_rasante = now
		if r.gravewing.wave_travel >= 0.0 and cue.has("segundo_rasante") and not cue.has("onda"):
			cue.onda = now
		if not car.is_empty() and car.get("gravewing_burned", false) and not cue.has("veiculo"):
			cue.veiculo = now
		if not r.gravewing.active() and not cue.has("fim"):
			cue.fim = now
		if cue.has("fim") and now - float(cue.fim) > 0.72:
			break
	expect(peak_zoom > 1.2 and cue.has("coleta") and cue.has("ativo"), "vídeo mostra selo, zoom e montagem")
	expect(cue.has("voo") and cue.has("pouso") and r.gravewing.glide_time > 0.25, "vídeo mostra o salto real sobre o buraco")
	expect(cue.has("elo") and r.recruits > 0, "vídeo mostra o recrutamento de um elo")
	expect(cue.has("veiculo") and r.gravewing.breath_bombs > 0 and r.gravewing.thermal_bounces > 0,
		"vídeo registra fogo, impulso térmico e veículo virado")
	var result := {"cenas": cue, "bombas": r.gravewing.breath_bombs, "ondas": r.gravewing.vehicles_flipped,
		"perdas": r.losses, "voo": r.gravewing.glide_time, "recrutas": r.recruits, "zoom": peak_zoom,
		"inicio": float(first_frame - 2) / FPS}
	var trace := FileAccess.open(OS.get_environment("GRAVEWING_TRACE"), FileAccess.WRITE)
	if trace != null: trace.store_string(JSON.stringify(result, "\t"))
	print("GRAVEWING_RECORD ", JSON.stringify(result))
