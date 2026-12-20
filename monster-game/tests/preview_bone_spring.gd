extends SceneTree

const Power = preload("res://scripts/bone_spring.gd")
const Puppet = preload("res://scripts/bone_spring_sprites.gd")
const DT := 1.0 / 60.0
const FPS := 30.0

var game
var failed := false

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		push_error("BONE_SPRING: " + message)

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

func upgrades(level: int) -> Dictionary:
	var result := {}
	for i in range(level - 1):
		result[MonsterCatalog.BONE_UPGRADES[i]] = 1
	return result

func advance(r: HordeRun, frames: int, held := false) -> void:
	for i in range(frames):
		r.advance(DT, held)

func second_jump(r: HordeRun) -> void:
	r.jump()
	advance(r, 15, true)
	r.release_jump()
	r.jump()

func verify_levels() -> void:
	for level in range(1, 5):
		var r := HordeRun.new()
		r.start({"horde": 1}, 1709, 0, [0, 1], [0], [3, Power.ID], upgrades(level))
		flat_road(r)
		var pickup := r.add_entity(Power.PICKUP, r.ANCHOR + 110.0, r.FLOOR - 65.0)
		advance(r, 58)
		expect(pickup.taken and r.bone_spring.transforming(r) and not r.bone_spring.active(), "coleta comum inicia a transformação")
		expect(r.time_scale <= 0.25, "a coleta usa a câmera lenta")
		advance(r, 150)
		expect(r.bone_spring.active() and r.bone_spring.level == level, "melhorias entram na transformação")
		expect(r.bone_spring.duration == (13.0 if level == 4 else 8.0), "duração esperada")
		expect(not r.power_eligible() and not r.collect_bonus_pickup(Power.PICKUP, Vector2.ZERO), "não empilha transformações")
		var lead: Dictionary = r.members[r.leader_index()]
		var bomb := r.add_entity("bomb", float(lead.x) + 290.0)
		second_jump(r)
		expect(int(lead.air_jumps) == 2 and float(lead.vy) <= -Power.KICK_SPEED, "segundo toque dá impulso")
		var wave := int(r.jump_sequence)
		r.jump()
		expect(r.jump_sequence == wave and int(lead.air_jumps) == 2, "terceiro toque não repete o impulso")
		advance(r, 22, true)
		expect(r.members.any(func(m: Dictionary) -> bool: return m.id != lead.id and m.air_jumps == 2), "o seguidor repete o impulso na onda de salto")
		expect(bool(bomb.taken) == (level >= 2), "a vértebra só acerta no segundo nível")
		expect(int(r.mission_stats.get("bombs_broken", 0)) == (1 if level >= 2 else 0), "a bomba conta uma única vez")
		bomb.taken = true
		advance(r, 61)
		expect(lead.air_jumps == 0, "a próxima aterrissagem recarrega o impulso")
		var bus := r.add_entity("bus", float(lead.x) + r.speed * 0.75 + 182.0, r.FLOOR, 0, 70, false, 4)
		bus.required_count = 12
		second_jump(r)
		var bounced := false
		var roof_contact := false
		for i in range(59):
			r.advance(DT, true)
			bounced = bounced or (lead.air_jumps == 3 and float(lead.vy) < 0.0)
			roof_contact = roof_contact or int(lead.roof_id) == int(bus.id)
		expect(roof_contact, "o salto cruza o teto do ônibus")
		expect(bool(bus.get("bone_bitten", false)) == (level >= 3) and bounced == (level >= 3), "o terceiro nível vira o ônibus e rebate em contato real")
		if level >= 3:
			expect(r.cars == 1 and r.souls == 4 and not bus.has("roof_hold_until"), "o ônibus só vira uma vez e conta os passageiros")
		advance(r, 660)
		expect(not r.bone_spring.active() and r.bone_spring.echo_delays.is_empty(), "tempo esgotado solta a transformação")
		expect(int(lead.kind) == 0, "a espécie original volta ao terminar")

func verify_spawn() -> void:
	for owned in [false, true]:
		var r := HordeRun.new()
		r.start({}, 101, 0, [0], [0], [3, Power.ID] if owned else [3])
		flat_road(r)
		r.world_px = 9000.0
		r.bonus_director.next_window = 0.0
		r.bonus_director.eligible_at = r.world_px
		r.bonus_director.deadline = r.world_px
		r.bonus_director.tick(r)
		var found := r.entities.any(func(e: Dictionary) -> bool: return e.kind == Power.PICKUP)
		expect(found == owned, "o diretor libera o poder comprado antes do primeiro túnel")

func verify_market() -> void:
	game.data = MonsterCatalog.defaults()
	game.data.wallet = 20000
	var entries: Array[Dictionary] = game.market.progression.rows(game.data)
	var index := entries.find_custom(func(item: Dictionary) -> bool: return item.kind == Power.ID)
	expect(index >= 0 and entries[index].steps.size() == 4, "o mercado mostra as quatro etapas")
	expect(not game.buy_power(Power.ID), "o poder fica bloqueado no nível 1")
	game.data.player_level = 3
	expect(game.buy_power(Power.ID), "o poder fica disponível no nível 3")
	var first := MonsterCatalog.POWER_UPGRADES.find_custom(func(item: Dictionary) -> bool:
		return item.id == MonsterCatalog.BONE_UPGRADES[0])
	expect(not game.buy_power_upgrade(first), "a primeira melhoria exige o nível 4")
	game.data.player_level = 8
	expect(not game.buy_power_upgrade(first + 2), "a duração exige as melhorias anteriores")
	for n in range(3):
		expect(game.buy_power_upgrade(first + n), "compra da etapa %d" % (n + 2))
	var loaded: Dictionary = game.read_save()
	expect(Power.ID in loaded.power_owned and MonsterCatalog.ordered_power_level(Power.ID, loaded.power_levels) == 4,
		"o jogo restaura as compras no save")

func verify_running_contact() -> void:
	var r := HordeRun.new()
	r.start({"horde": 3}, 7351)
	flat_road(r)
	var view = game.bone_view
	for i in range(1, r.members.size()):
		var phase_gap: float = view.cycle_on_surface(r, r.members[i], -1) - view.cycle_on_surface(r, r.members[i - 1], -1)
		expect(absf(wrapf(phase_gap, -0.5, 0.5)) > 0.12, "vizinhos usam fases distintas da passada")
	var member: Dictionary = r.members[0]
	var unit := 1.0
	var error := 0.0
	for speed in [165.0, 305.0, 700.0, 1350.0]:
		var last := Vector2.ZERO
		var previous_phase := -1.0
		for i in range(120):
			r.world_px += speed * DT
			var phase: float = view.cycle_on_surface(r, member, -1, unit)
			var sample := Puppet.foot_motion(phase, "run", true, 0.0)
			var contact := Vector2(r.world_px + member.x + sample.x * unit, member.y + sample.y)
			if previous_phase >= 0 and floorf(phase) == floorf(previous_phase) and is_equal_approx(contact.y, last.y) and is_equal_approx(contact.y, r.FLOOR):
				error = maxf(error, absf(contact.x - last.x))
			previous_phase = phase
			last = contact
	expect(error < 0.002, "o sapato apoiado mantém sua posição no piso em todas as velocidades")
	var foot := Vector2(member.x, r.FLOOR)
	var gap := r.add_entity("gap", foot.x + 12.0, foot.y, 0, 92.0)
	r.rebuild_surfaces()
	var shoes: PackedVector3Array = view.supported_shoes(r, foot, -1, unit, 0.0, "run")
	var contacts := 0
	for pose: Vector3 in shoes:
		if is_zero_approx(pose.y):
			contacts += 1
			expect(view.can_plant(r, foot + view.toe_contact(pose), -1), "nenhum pé se apoia no buraco")
	expect(contacts == 1, "na borda ainda há um pé apoiado")
	gap.taken = true
	var bus := r.add_entity("bus", member.x + 82.0, r.FLOOR, 0, 70, false, 4)
	r.rebuild_surfaces()
	member.y = float(bus.y) - float(bus.roof)
	var phase_on_roof: float = view.cycle_on_surface(r, member, int(bus.id))
	bus.x -= 15.0
	member.x -= 15.0
	r.world_px += 50.0
	expect(is_equal_approx(phase_on_roof, view.cycle_on_surface(r, member, int(bus.id))), "passos no teto acompanham o veículo")
	print("BONE_CONTACT_MAX_DRIFT ", error)

func verify_jump_poses() -> void:
	var launch := Puppet.jump_pose(0.085, INF, -510.0, 40.0, 1, 1)
	var crest := Puppet.jump_pose(0.32, INF, 0.0, 129.0, 1, 1)
	var rebound := Puppet.jump_pose(0.39, 0.07, -462.0, 158.0, 1, 1)
	var reach := Puppet.jump_pose(0.75, INF, 379.0, 60.0, 1, 1)
	var land := Puppet.jump_pose(0.91, INF, 540.0, 0.0, 1, 1)
	var follow := Puppet.jump_pose(0.085, INF, -510.0, 40.0, 1, 2)
	var next_wave := Puppet.jump_pose(0.085, INF, -510.0, 40.0, 2, 1)
	expect(crest.far_shoe.y < launch.far_shoe.y - 9.0, "o joelho de trás recolhe no alto")
	expect(rebound.far_shoe.y > crest.far_shoe.y + 9.0 and rebound.far_shoe.z > crest.far_shoe.z + 0.25,
		"o rebote estica a perna e gira a bota")
	expect(reach.near_shoe.y > crest.near_shoe.y and reach.far_hand.y > crest.far_hand.y,
		"a descida estende as pernas e abre os braços")
	expect(is_zero_approx(land.blend), "a animação volta ao apoio ao chegar à superfície")
	expect(launch.near_shoe.x > launch.far_shoe.x and follow.far_shoe.x > follow.near_shoe.x,
		"os companheiros trocam a perna da frente")
	expect(launch.near_shoe == next_wave.far_shoe and launch.near_hand == next_wave.far_hand,
		"o mesmo personagem alterna a pose no próximo salto")
	var first_turn := Puppet.jump_pose(0.38, 0.12, -370.0, 146.0, 1, 1, true)
	var inverted := Puppet.jump_pose(0.45, 0.22, -220.0, 194.0, 1, 1, true)
	var last_turn := Puppet.jump_pose(0.64, 0.40, 50.0, 213.0, 1, 1, true)
	var upright := Puppet.jump_pose(0.68, 0.44, 110.0, 209.0, 1, 1, true)
	expect(first_turn.flip_angle > 0.0 and first_turn.flip_angle < PI * 0.5,
		"a cambalhota começa na direção da corrida")
	expect(absf(inverted.flip_angle - PI) < 0.20 and inverted.near_shoe.y < -27.0 and inverted.far_shoe.y < -27.0,
		"o esqueleto recolhe os dois pés de cabeça para baixo")
	expect(last_turn.flip_angle > TAU - 0.1 and is_zero_approx(upright.flip_angle),
		"o giro completa uma volta e fica em pé antes da queda")
	expect(is_zero_approx(launch.flip_angle) and is_zero_approx(rebound.flip_angle),
		"o pulo simples e o rebote do teto mantêm as próprias poses")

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
		push_error("BONE_SPRING: o jogo não abriu")
		quit(2)
		return
	for i in range(3):
		await process_frame
	if "--verify" in OS.get_cmdline_user_args():
		verify_levels()
		verify_spawn()
		verify_market()
		verify_running_contact()
		verify_jump_poses()
		print("BONE_LEVELS_OK ", not failed)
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
	var requested_fps := OS.get_environment("BONE_PREVIEW_FPS").to_int()
	var fps := float(requested_fps) if requested_fps > 0 else FPS
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.levels.horde = 3
	game.data.power_owned.append(Power.ID)
	game.data.power_levels.merge(upgrades(4), true)
	game.data.tutorial_complete = true
	for mission in HordeMissionCatalog.active(game.data):
		game.data.claimed.append(mission.key)
	game.start_run()
	game.intro_left = 0.0
	var r: HordeRun = game.runner
	flat_road(r)
	r.world_px = 1900.0
	var pickup := r.add_entity(Power.PICKUP, r.ANCHOR + 462.0, r.FLOOR - 65.0)
	for i in range(4):
		r.add_entity("coin", r.ANCHOR + 115.0 + i * 70.0, r.FLOOR - 47.0)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	var first_frame := Engine.get_process_frames()
	var gap: Dictionary = {}
	var bomb: Dictionary = {}
	var bus: Dictionary = {}
	var peak_zoom := 0.0
	var next_jump := 0
	var kick_at := -1.0
	var clip_at := {}
	var peak_warmth := 0.0
	var step_frames := 0
	var release_single_at := INF
	for i in range(ceili(18.5 * fps)):
		await process_frame
		if r.dead or r.leader_index() < 0:
			break
		var now := (Engine.get_process_frames() - first_frame) / fps
		var lead: Dictionary = r.members[r.leader_index()]
		if r.bone_spring.active():
			peak_warmth = maxf(peak_warmth, game.bone_view.lantern_warmth(game, Vector2(lead.x - 7.0, lead.y - 62.0)))
			step_frames += int(not game.bone_view.steps.is_empty())
		if r.bone_spring.transforming(r):
			peak_zoom = maxf(peak_zoom, float(game.camera_zoom))
			if not clip_at.has("coleta"):
				clip_at.coleta = now
		if r.bone_spring.active() and gap.is_empty():
			gap = r.add_entity("gap", r.ANCHOR + 760.0, r.FLOOR, 0, 213.0)
			bomb = r.add_entity("bomb", float(gap.x) + float(gap.width) + 475.0)
			bus = r.add_entity("bus", float(bomb.x) + 778.0, r.FLOOR, 0, 70, false, 4)
			bus.required_count = 12
			clip_at.ativo = now
		if gap.is_empty():
			continue
		if not clip_at.has("salto_simples") and now >= float(clip_at.ativo) + 0.65 and HordeJump.grounded(r, lead):
			r.jump()
			game.jump_held = true
			release_single_at = float(r.elapsed) + 0.18
			clip_at.salto_simples = now
		if r.elapsed >= release_single_at:
			r.release_jump()
			game.jump_held = false
			release_single_at = INF
		if clip_at.has("salto_simples") and not clip_at.has("pouso") and int(lead.air_jumps) == 0:
			clip_at.pouso = now
		if clip_at.has("impulso") and not clip_at.has("giro") and int(lead.air_jumps) == 2:
			if float(r.elapsed) - float(lead.bone_kick_at) >= Puppet.FLIP_SECONDS * 0.5:
				clip_at.giro = now
		if kick_at >= 0.0 and r.elapsed >= kick_at:
			r.release_jump()
			r.jump()
			game.jump_held = false
			kick_at = -1.0
			clip_at[["impulso", "vertebra", "salto_onibus"][next_jump - 1]] = now
		if kick_at < 0.0 and next_jump < 3 and HordeJump.grounded(r, lead):
			var edge_by_action := [float(gap.x), float(bomb.x), float(bus.x) - float(bus.width) * 0.465]
			var threshold: float = [102.0, 271.0, float(r.speed) * 0.75][next_jump]
			if float(edge_by_action[next_jump]) - float(lead.x) < threshold:
				if next_jump == 0:
					clip_at.salto_buraco = now
				r.jump()
				game.jump_held = true
				kick_at = float(r.elapsed) + (0.26 if next_jump == 2 else 0.23)
				next_jump += 1
		if bus.get("bone_bitten", false) and not clip_at.has("mordida"):
			clip_at.mordida = now
			for coin in range(6):
				r.add_entity("coin", r.ANCHOR + 520.0 + 73.0 * coin, r.FLOOR - 47.0)
			for civilian in range(2):
				r.add_entity("civilian", r.ANCHOR + 1200.0 + 169.0 * civilian, r.FLOOR, civilian)
		if not r.bone_spring.active() and clip_at.has("ativo") and not clip_at.has("fim"):
			clip_at.fim = now
		if clip_at.has("fim") and now - float(clip_at.fim) > 0.72:
			break
	expect(pickup.taken and peak_zoom > float(game.CAMERA_BASE_ZOOM) + 0.10, "coleta gravada usa zoom")
	expect(not bomb.is_empty() and bomb.taken and int(r.mission_stats.get("bombs_broken", 0)) == 1, "o vídeo mostra a bomba quebrar")
	expect(not bus.is_empty() and bus.get("bone_bitten", false) and r.losses == 0, "o vídeo mostra a mordida com a horda viva")
	expect(clip_at.has("pouso") and clip_at.has("salto_buraco") and clip_at.has("giro"),
		"a gravação inclui salto simples com pouso e cambalhota no segundo impulso")
	expect(float(step_frames) / fps >= 100.0 / FPS and peak_warmth > 0.7,
		"a gravação mostra passadas com faíscas e reflexos de lanterna")
	var file := FileAccess.open(OS.get_environment("BONE_PREVIEW_TRACE"), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"pegas": clip_at, "zoom": peak_zoom, "perdas": r.losses, "veiculos": r.cars,
			"passos_quadros": step_frames, "calor_lanterna_max": peak_warmth,
			"inicio": maxf(0.0, (first_frame - 2) / fps)}, "\t"))
	print("BONE_RECORD ", JSON.stringify(clip_at), " perdas=", r.losses, " zoom=", peak_zoom)
