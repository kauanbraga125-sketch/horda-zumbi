extends SceneTree

const Power := preload("res://scripts/webbound.gd")
const Economy := preload("res://scripts/campaign_economy.gd")
const FPS := 30.0
const HOLD := 0.24
const GAP_WIDTH := 358.0
const APPROACH := 114.0
const TOUCH := Vector2(900, 420)

var game
var purchases_ok := false

func _initialize() -> void:
	call_deferred("run")

func base_jump_only() -> bool:
	var runner := HordeRun.new()
	runner.start({}, 231, 0, [0], [0], [3, Power.ID], {})
	if not runner.collect_bonus_pickup(Power.PICKUP, Vector2(runner.ANCHOR, runner.FLOOR - 65.0)):
		return false
	for tick in range(120):
		if runner.webbound.active(): break
		runner.advance(1.0 / FPS)
	if not runner.webbound.active(): return false
	runner.jump()
	for tick in range(5): runner.advance(1.0 / FPS, true)
	var leader: Dictionary = runner.members[runner.leader_index()]
	runner.jump()
	return int(leader.air_jumps) == 1 and not leader.has("web_swing")

func prepare_course() -> HordeRun:
	game.capture_mode = true
	game.data = MonsterCatalog.defaults()
	game.data.tutorial_complete = true
	game.data.wallet = 10000
	game.data.levels.horde = 2
	var step := MonsterCatalog.POWER_UPGRADES.find_custom(func(item): return item.id == "webbound_swing")
	var locked := not Economy.power(game.data, Power.ID).is_empty()
	game.data.player_level = 6
	purchases_ok = step >= 0 and locked and game.buy_power(Power.ID) and game.buy_power_upgrade(step)
	for mission in HordeMissionCatalog.active(game.data):
		game.data.claimed.append(mission.key)
	game.start_run()
	game.intro_left = 0.0
	var street: HordeRun = game.runner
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
	street.world_px = 1690.0
	street.add_entity(Power.PICKUP, street.ANCHOR + 246.0, street.FLOOR - 65.0)
	for i in range(3):
		street.add_entity("coin", street.ANCHOR + 70.0 + i * 53.0, street.FLOOR - 42.0)
	return street

func run() -> void:
	root.size = Vector2i(1280, 720)
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for tick in range(190):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run") and current_scene.sound != null:
			game = current_scene
			break
	if not is_instance_valid(game):
		push_error("A cena do Horda Zumbi não abriu.")
		quit(1)
		return
	for tick in range(4): await process_frame
	var base_ok := base_jump_only()
	var street := prepare_course()
	var start_count := street.active_count()
	var cues := {}
	var gap: Dictionary = {}
	var swings := {}
	var anchors := {}
	var fixed_anchors := true
	var screen_clearance := INF
	var radius_error := 0.0
	var start_angle := INF
	var end_angle := -INF
	var start_y := INF
	var deepest_y := -INF
	var exit_vy := 0.0
	var ignores_third := false
	var reach_without_swing := 0.0
	var first_frame := Engine.get_process_frames()
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	for tick in range(405):
		await process_frame
		if street.dead or street.leader_index() < 0: break
		var now := float(Engine.get_process_frames() - first_frame) / FPS
		var leader: Dictionary = street.members[street.leader_index()]
		if street.webbound.active() and gap.is_empty():
			cues.ativo = now
			gap = street.add_entity("gap", float(leader.x) + 506.0, street.FLOOR, 0, GAP_WIDTH)
			for i in range(5):
				var height := 181.0 + float(i) * 15.0 + pow(float(i) / 4.0, 2.0) * 29.0
				street.add_entity("coin", float(gap.x) - 15.0 + i * 71.0, street.FLOOR - height)
			for i in range(3):
				street.add_entity("coin", float(gap.x) + GAP_WIDTH + 55.0 + i * 55.0, street.FLOOR - 52.0)
		if not cues.has("pulo") and not gap.is_empty() and float(gap.x) - float(leader.x) <= APPROACH:
			reach_without_swing = float(HordeBalance.jump_profile(HOLD).time) * float(street.speed)
			game.press_at(TOUCH, 1)
			cues.pulo = now
		if cues.has("pulo") and not cues.has("toque_solto") and now - float(cues.pulo) >= HOLD:
			game.release_touch(1)
			cues.toque_solto = now
		if cues.has("toque_solto") and not cues.has("swing") and now - float(cues.pulo) >= 0.43:
			game.press_at(TOUCH, 2)
			game.release_touch(2)
			cues.swing = now
		for member: Dictionary in street.members:
			if not member.has("web_swing"): continue
			var id := int(member.id)
			var motion: Dictionary = member.web_swing
			var anchor: Vector2 = motion.anchor
			swings[id] = true
			if not anchors.has(id): anchors[id] = anchor
			fixed_anchors = fixed_anchors and anchor == anchors[id]
			screen_clearance = minf(screen_clearance, float(street.view_top) - anchor.y)
			if not Power.Swing.latched(motion): continue
			if float(motion.released_at) < 0.0:
				var grip := Vector2(float(member.x) + float(street.world_px), member.y) + Power.Swing.GRIP
				radius_error = maxf(radius_error, absf(grip.distance_to(anchor) - float(motion.radius)))
				if motion.lead:
					if not is_finite(start_y):
						start_y = float(member.y)
						start_angle = float(motion.start_angle)
					deepest_y = maxf(deepest_y, float(member.y))
			elif motion.lead and not cues.has("soltura"):
				cues.soltura = now
				end_angle = float(motion.angle)
				exit_vy = float(member.vy)
		var swing: Dictionary = leader.get("web_swing", {})
		if not swing.is_empty() and float(swing.age) >= 0.23 and not cues.has("terceiro_toque"):
			var age := float(swing.age)
			game.press_at(TOUCH, 3)
			game.release_touch(3)
			ignores_third = int(leader.air_jumps) == 2 and is_equal_approx(float(leader.web_swing.age), age)
			cues.terceiro_toque = now
		if cues.has("swing") and not cues.has("pouso") and float(leader.x) >= float(gap.x) + GAP_WIDTH and int(leader.air_jumps) == 0:
			cues.pouso = now
		if cues.has("pouso") and now - float(cues.pouso) >= 2.0: break
	var atlas: ImageTexture = game.webbound_view.swing_frames.atlas
	var cel_ok := atlas != null and Vector2i(atlas.get_size()) == Vector2i(2688, 1800)
	var arc_ok := (fixed_anchors and screen_clearance > 25.0 and radius_error < 0.2
		and start_angle < -0.20 and end_angle > 0.33 and deepest_y - start_y > 18.0 and exit_vy < -90.0)
	var passed := (purchases_ok and base_ok and cel_ok and ignores_third and street.webbound.level == 2
		and street.webbound.deliveries.bonus_recruited == 1 and swings.size() == start_count + 1
		and cues.has("soltura") and cues.has("pouso")
		and arc_ok and reach_without_swing < APPROACH + GAP_WIDTH and street.losses == 0 and street.webbound.rescued == 0)
	var stats := {"inicio": float(first_frame) / FPS, "cenas": cues, "compra": purchases_ok,
		"base_sem_swing": base_ok, "folha": cel_ok, "horda_inicial": start_count,
		"passaram_com_swing": swings.size(), "terceiro_toque_bloqueado": ignores_third,
		"pontos_fixos": fixed_anchors, "ancoragem_acima_px": screen_clearance, "erro_do_raio_px": radius_error,
		"angulo_de_entrada": rad_to_deg(start_angle), "angulo_de_saida": rad_to_deg(end_angle),
		"descida_no_arco_px": deepest_y - start_y, "vy_na_soltura": exit_vy,
		"distancia_pulo_normal": reach_without_swing, "perdas": street.losses,
		"resgates": street.webbound.rescued, "ok": passed}
	var trace_path := OS.get_environment("WEBBOUND_SWING_TRACE")
	if not trace_path.is_empty():
		var trace := FileAccess.open(trace_path, FileAccess.WRITE)
		trace.store_string(JSON.stringify(stats, "\t") + "\n")
	print("WEBBOUND_SWING_PREVIEW ", JSON.stringify(stats))
	game.set_process(false)
	game.set_physics_process(false)
	game.sound.set_enabled(false)
	game.queue_free()
	for tick in range(4): await process_frame
	quit(0 if passed else 2)
