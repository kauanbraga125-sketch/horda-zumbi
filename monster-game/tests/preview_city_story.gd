extends SceneTree

const Book = preload("res://scripts/story_campaign.gd")
const Course = preload("res://scripts/city_story_course.gd")
const DT := 1.0 / 60.0
const TOUCH := Vector2(710, 370)
const FINGER := 4
const KINDS := ["bomb", "crate", "spikes", "gap"]
const SHOTS := [
	[Vector2(12, 63)],
	[Vector2(25, 95)],
	[Vector2(22, 71), Vector2(90, 114)],
	[Vector2(94, 119), Vector2(163, 194), Vector2(256, 285)],
]

var game
var movie := false
var avenue_preview := false
var difficulty := 1
var failed := false
var checks := 0
var hold_until := 0.0
var used: Dictionary = {}
var last_city_result: Dictionary = {}

func _initialize() -> void:
	call_deferred("start")

func check(ok: bool, message: String) -> bool:
	checks += 1
	if not ok:
		failed = true
		push_error("CITY_CHECK " + message)
	return ok

func wait_show(seconds: float) -> void:
	var count := roundi(seconds * 30.0) if movie else 2
	for i in count:
		await process_frame

func steer(run) -> void:
	if game.jump_held and float(run.elapsed) >= hold_until:
		game.release_touch(FINGER)
	var front: int = run.leader_index()
	if game.intro_left > 0.0 or front < 0 or game.jump_held:
		return
	var lead: Dictionary = run.members[front]
	var x := float(lead.x)
	if not HordeJump.grounded(run, lead):
		return
	var speed := float(run.speed)
	var hold := 0.0
	var nearest := INF
	var target := -1
	for e in run.entities:
		var id := int(e.id)
		if bool(e.taken) or used.has(id):
			continue
		var distance := float(e.x) - x
		if distance < 8 or distance >= nearest:
			continue
		var kind := str(e.kind)
		var zone := 0.0
		var duration := 0.0
		if kind == "gap":
			zone = speed * 0.37 + 20.0
			duration = 0.87
		elif kind in KINDS:
			zone = speed * 0.34 + 28.0
			duration = 0.34
		elif kind == Course.RELAY and run.ground_y(float(e.x)) - float(e.y) > 120.0:
			zone = speed * 0.29 + 21.0
			duration = 0.32
		if duration > 0.0 and distance <= zone:
			nearest = distance
			target = id
			hold = duration
	for i in range(1, run.terrain.segments.size()):
		var high: Dictionary = run.terrain.segments[i]
		if float(high.height) <= float(run.terrain.segments[i - 1].height):
			continue
		var id := 10000 + i
		var distance := float(high.start) - float(run.world_px) - x
		if not used.has(id) and distance > 8 and distance < minf(nearest, speed * 0.42 + 25.0):
			target = id
			nearest = distance
			hold = 0.60
	if target >= 0:
		used[target] = true
		game.press_at(TOUCH, FINGER)
		hold_until = float(run.elapsed) + hold

func run_phase(phase: int) -> bool:
	var street: HordeRun = game.runner
	used.clear()
	hold_until = 0.0
	var avenue_start := 0.0
	if phase == 0 and not check_tower_schedule(street):
		return false
	if avenue_preview:
		avenue_start = float(street.tunnels[1].entry) - 830.0
	print("CITY_PHASE_START ", phase + 1, " frame=", Engine.get_process_frames(),
		" horde=", street.members.size(), " stage=", street.story_course.stage)
	await wait_show(0.18)
	var step_limit := maxi(9000, ceili(float(street.story_course.meters) * 30.0 / 250.0 / DT) + 1200)
	for i in step_limit:
		if game.screen != "run":
			break
		steer(street)
		var visible := false
		if avenue_preview:
			visible = street.world_px >= avenue_start
		elif movie:
			var distance := float(street.world_px) / 30.0
			for clip in SHOTS[phase]:
				if distance >= clip.x and distance < clip.y:
					visible = true
					break
		if visible:
			await process_frame
		else:
			game._physics_process(DT)
			game._process(DT)
	game.release_touch(FINGER)
	var ok: bool = game.screen == "story_result" and bool(game.story.outcome.won)
	if phase == 0 and ok:
		check(Course.tunnels_crossed(street) == Course.TOWER_TUNNELS and street.active_count() >= 5,
			"a fase termina no terceiro túnel com cinco membros ou mais")
		check(game.scenery.CityStreets.location(street) == "ACESSO AOS TELHADOS",
			"o terceiro túnel desemboca no acesso aos telhados")
		var avenue = game.scenery.city_avenue
		check(avenue.lights.played == avenue.Lights.POWER_MARKS.size(),
			"as duas ocorrências de luz da Avenida tocaram uma vez")
	print("CITY_PHASE_END ", phase + 1, " frame=", Engine.get_process_frames(), " ok=", ok,
		" meters=", street.distance(), " coins=", street.coins, " cars=", street.cars,
		" signals=", street.city_signals.keys(), " survivors=", street.active_count(), " losses=", street.loss_causes,
		" jumps=", used.keys())
	return ok

func check_tower_schedule(street: HordeRun) -> bool:
	if not check(street.tunnels.size() == 3 and street.completed_tunnels == Course.ARRIVAL_TUNNEL,
			"a chegada começa após o Túnel 6 e tem três túneis"):
		return false
	var previous_exit := 0.0
	var spans: Array[float] = []
	for i in street.tunnels.size():
		var tunnel := street.tunnels[i]
		var number := Course.ARRIVAL_TUNNEL + i + 1
		var pace := HordeDirector.stage_speed(number - 1)
		var projected := HordeTuning.tunnel_interval(pace)
		var spacing := float(tunnel.entry) - previous_exit
		if not check(int(tunnel.number) == number and is_equal_approx(spacing, projected)
				and is_equal_approx(float(tunnel.length), clampf(pace * 5.5, 2100.0, 4200.0)),
				"o Túnel %d segue a cadência original" % number):
			return false
		spans.append(spacing / 30.0)
		previous_exit = float(tunnel.entry) + float(tunnel.length)
	print("CITY_TOWER_ROUTE intervalos_m=", spans, " total_m=", previous_exit / 30.0)
	return check(game.scenery.city_avenue.load_art(game.scenery.cemetery_art), "a Avenida tem todos os sprites")

func check_tower_finish() -> void:
	var five: Array[int] = [1, 0, 0, 0, 0]
	game.story.start_chapter(game, Book.CITY_CHAPTER, five, 0)
	var street: HordeRun = game.runner
	var passage := street.tunnels[-1]
	var exit := float(passage.entry) + float(passage.length)
	street.world_px = exit - 1.0
	street.update_tunnels(true)
	game.story.observe(game)
	check(not street.dead and not game.story.reached_goal and street.active_count() == 5,
		"entrar no terceiro túnel ainda não conclui a fase")
	street.members.pop_back()
	street.cached_active = -1
	street.world_px = exit
	street.update_tunnels(true)
	game.story.observe(game)
	check(street.dead and not game.story.reached_goal and street.active_count() == 4,
		"a saída exige pelo menos cinco na horda")

func start() -> void:
	var args := OS.get_cmdline_user_args()
	movie = "--movie" in args
	avenue_preview = movie and "--avenue" in args
	var chase_preview := movie and "--chase" in args
	if "--easy" in args: difficulty = 0
	if "--hard" in args: difficulty = 2
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for frame in 180:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run"):
			game = current_scene
			break
	if not is_instance_valid(game):
		quit(1)
		return
	seed(38523)
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	game.data = MonsterCatalog.defaults()
	game.data.areas = [0, MonsterCatalog.CITY_AREA]
	game.data.owned = [0, 1]
	game.data.cemetery_mission = game.CemeteryMission.Act.COMPLETE
	game.data.story.cleared = Book.CITY_CHAPTER
	game.data.story.energy = 6
	game.data.story.difficulty = difficulty
	game.data.wallet = 850
	if not movie:
		game.sound.set_enabled(false)
	var legacy: Dictionary = Book.restore({"cleared": 2, "energy": 3})
	check(legacy.city_cleared == 4 and legacy.cleared == 2, "save antigo que já chegou à indústria")
	legacy = Book.restore({"cleared": 1, "city_cleared": 2, "city_horde": [0, 1, 9, "0"]})
	check(legacy.city_horde == [0, 1] and legacy.city_cleared == 2, "carregamento do ponto de controle")
	legacy = Book.restore({"cleared": 1, "city_chase_seen": true})
	check(bool(legacy.city_chase_seen) and int(legacy.city_chase_revision) == 1,
		"a abertura anterior destrava a versão com diálogo")
	if chase_preview:
		game.data.story.city_chase_seen = legacy.city_chase_seen
		game.data.story.city_chase_revision = legacy.city_chase_revision
	game.story.open(game, Book.CITY_CHAPTER)
	game.perform_action("story_city_3")
	check(game.story.city_selection == 0, "fases seguintes bloqueadas")
	if not avenue_preview and not chase_preview:
		await wait_show(2.60)
	if "--solo" in args:
		var formation: Array[int] = [1]
		game.story.start_chapter(game, Book.CITY_CHAPTER, formation)
	else:
		game.perform_action("story_start")
		check(game.screen == game.city_chase.SCREEN, "Jogar abre a cinemática na primeira visita")
		if avenue_preview:
			game.perform_action("city_chase_skip")
		else:
			await wait_show(2.25 if movie else 0.0)
			check(game.runner.world_px == 0.0 and int(game.read_save().story.city_chase_revision) < game.city_chase.REVISION,
				"a corrida aguarda a cinemática")
		for i in 1000:
			if game.screen != game.city_chase.SCREEN:
				break
			await process_frame
		check(game.screen == "run" and int(game.read_save().story.city_chase_revision) == game.city_chase.REVISION,
			"a cinemática entrega o controle e é marcada como vista")
	if chase_preview:
		for i in 300:
			if game.screen != "run" or game.runner.world_px >= 3390.0:
				break
			steer(game.runner)
			await process_frame
		print("CITY_CHASE_PREVIEW distance_m=", game.runner.world_px / 30.0, " frame=", Engine.get_process_frames())
		game.queue_free()
		await process_frame
		quit(2 if failed else 0)
		return
	if avenue_preview:
		var okay: bool = game.screen == "run" and await run_phase(0)
		if okay:
			await wait_show(2.5)
		game.queue_free()
		await process_frame
		quit(0 if okay and not failed else 2)
		return
	for phase in Course.STAGES.size():
		if not check(game.screen == "run" and game.story.city_attempt == phase, "entrada na fase %d" % (phase + 1)):
			break
		if not await run_phase(phase):
			check(false, "a fase %d deve ser vencível com o controle de pulo" % (phase + 1))
			break
		var saved: Dictionary = game.read_save()
		check(int(saved.story.city_cleared) == phase + 1 and int(saved.story.energy) == 5,
			"fase salva e energia cobrada só na entrada")
		if phase < Course.FINAL:
			check(int(saved.story.cleared) == 1 and Array(saved.story.city_horde) == Array(game.story.outcome.survivors),
				"checkpoint guarda a horda e mantém a indústria fechada")
			if not movie:
				game.data = saved
		else:
			last_city_result = game.story.outcome.duplicate()
			check(int(saved.story.cleared) == 2 and last_city_result.reward == Vector2i(1800, 5),
				"portão libera a Zona Industrial e paga a recompensa do capítulo")
		await wait_show(2.36 if phase == Course.FINAL else 1.30)
		if phase < Course.FINAL:
			game.perform_action("story_continue")
			var carried: Array = game.runner.members.map(func(member: Dictionary) -> int: return int(member.kind))
			check(carried == Array(saved.story.city_horde), "o checkpoint leva os sobreviventes à próxima fase")
	if not failed:
		game.perform_action("story_stop")
		game.perform_action("story_chapter_1")
		await wait_show(1.65)
		check(game.story.city_selection == 3 and int(game.data.story.city_cleared) == 4,
			"as quatro fases podem ser revisitadas")
		if not movie:
			var before: Dictionary = game.data.story.duplicate(true)
			game.perform_action("story_city_0")
			game.perform_action("story_start")
			if await run_phase(0):
				check(game.data.story == before and game.story.outcome.reward == Vector2i.ZERO,
					"reprise sem repetir recompensa nem apagar o save")
				game.perform_action("story_stop")
				game.perform_action("story_chapter_1")
				game.perform_action("story_city_1")
				game.perform_action("story_start")
				var starting: Array = game.runner.members.map(func(member: Dictionary) -> int: return int(member.kind))
				game.runner.finish()
				game.consume_run_events()
				game.perform_action("story_continue")
				var retried: Array = game.runner.members.map(func(member: Dictionary) -> int: return int(member.kind))
				check(game.story.city_attempt == 1 and retried == starting and game.data.story == before,
					"falha e reprise retomam a mesma fase com a horda e energia de entrada")
			check_tower_finish()
	print("CITY_STORY_OK checks=", checks, " failed=", failed, " difficulty=", difficulty)
	game.queue_free()
	for i in 4:
		await process_frame
	quit(2 if failed else 0)
