extends SceneTree

const Mission = preload("res://scripts/cemetery_mission.gd")
const Course = preload("res://scripts/cemetery_course.gd")
const Fight = preload("res://scripts/coveiro_fight.gd")
const Campaign = preload("res://scripts/story_campaign.gd")
const DT := 1.0 / 60.0
const HAZARDS := ["bomb", "spikes", "gap", "crate"]
const KEYS_SEED := 18131
const SEALS_SEED := 50291
const RETRY_SEED := 73219
const ESCAPE_SEED := 62501

var game
var failed := false
var checks := 0
var hold_until := -1.0
var jumped: Dictionary = {}
var missed_goal := -1
var encounters: Array[Dictionary] = []
var seen_goals: Dictionary = {}
var milestones: Dictionary = {}

func _initialize() -> void:
	call_deferred("start")

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failed = true
		push_error("CHECK FAILED: " + label)
	return ok

func reset_controls() -> void:
	hold_until = -1.0
	jumped.clear()
	missed_goal = -1
	encounters.clear()
	seen_goals.clear()
	milestones.clear()
	game.jump_held = false

func control(run: HordeRun) -> bool:
	var leader := run.leader_index()
	if leader < 0:
		return false
	var lead: Dictionary = run.members[leader]
	if float(run.elapsed) < hold_until:
		return true
	if float(lead.y) < run.ground_y(float(lead.x)) - 2.0 or absf(float(lead.vy)) > 1.0:
		return false
	var advance: float = run.speed * 0.37
	var goal: Dictionary = run.cemetery_mission.scene_target
	var nearest: Dictionary = {}
	for hazard: Dictionary in run.entities:
		if hazard.taken or hazard.kind not in HAZARDS or jumped.has(hazard.id):
			continue
		if not goal.is_empty() and int(goal.id) == missed_goal and absf(float(hazard.x) - float(goal.x)) < 330.0:
			continue
		var ahead := float(hazard.x) - float(lead.x)
		if ahead > 5.0 and ahead < advance and (nearest.is_empty() or hazard.x < nearest.x):
			nearest = hazard
	if nearest.is_empty():
		return false
	jumped[nearest.id] = true
	run.jump()
	hold_until = float(run.elapsed) + 1.27
	return true

func start() -> void:
	var boot: Node = load("res://boot.tscn").instantiate()
	root.add_child(boot)
	current_scene = boot
	for frame in range(180):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_cemetery_mission"):
			game = current_scene
			break
	if not check(is_instance_valid(game), "The real game boots"):
		quit(1)
		return
	for frame in range(6):
		await process_frame
	game.sound.set_enabled(false)
	game.change_screen("home")
	game.perform_action("story_map_open")
	game.perform_action("map_destination_0")
	for frame in range(180):
		if int(game.story_map.notice) == 1:
			break
		await process_frame
	game.perform_action("map_cemetery_story")
	if not check(game.screen == "story_opening", "A new story starts with Acorde a Horda"):
		quit(1)
		return
	game.perform_action("story_opening_skip")
	for frame in range(90):
		await process_frame
		if game.screen == "cemetery_tomb_intro":
			break
	if not check(game.screen == "cemetery_tomb_intro", "The tomb scene introduces the keys"):
		quit(1)
		return
	game.perform_action("cemetery_tomb_skip")
	for frame in range(90):
		await process_frame
		if game.screen == "run":
			break
	if not check(game.screen == "run" and game.runner.cemetery_mission.act == Mission.Act.KEYS, "The cemetery map starts the first mission"):
		quit(1)
		return
	game.set_physics_process(false)
	game.data.story.energy = 6
	await play_checks()
	print("CEMETERY_STORY checks=", checks, " failures=", failed)
	game.sound.set_enabled(false)
	game.set_process(false)
	game.queue_free()
	current_scene = null
	for frame in range(8):
		await process_frame
	quit(1 if failed else 0)

func start_attempt(chapter: int, seed_value: int) -> void:
	game.start_cemetery_mission(chapter, seed_value)
	reset_controls()

func observe(run: HordeRun) -> void:
	var mission = run.cemetery_mission
	var target: Dictionary = mission.scene_target
	var collectable: bool = target.get("kind", "") in ["chapter_key", "chapter_seal"] or target.has("chapter_key_index")
	if collectable and not seen_goals.has(target.id):
		seen_goals[target.id] = true
		var world: float = float(run.world_px) + float(target.x)
		encounters.append({
			"at": snappedf(run.elapsed, 0.01), "world": world, "layout": mission.target_layout,
			"index": mission.target_index, "kind": target.kind, "id": target.id,
			"sector": mission.sector_at(run, world),
		})
	var flipped: Array[String] = []
	for event: Dictionary in run.events:
		if event.type == "smash" and MonsterCatalog.VEHICLES.has(event.object):
			flipped.append(event.object)
		if not str(event.type).begins_with("chapter_"):
			continue
		var records: Array = milestones.get(event.type, [])
		records.append({
			"at": snappedf(run.elapsed, 0.01), "index": int(event.get("index", -1)),
			"vehicle": str(event.get("vehicle", "")), "sector": run.cemetery.sector,
		})
		milestones[event.type] = records
		if event.type == "chapter_key_found" and not str(event.vehicle).is_empty():
			check(str(event.vehicle) in flipped, "The normal vehicle flip immediately awards its key")

func simulation_step(use_controls: bool) -> void:
	var run: HordeRun = game.runner
	run.advance(DT, control(run) if use_controls else false)
	observe(run)
	game.consume_run_events()
	game.effects.update(DT, run.speed)

func simulate(limit: float, stop: Callable, use_controls := true) -> void:
	while game.screen == "run" and float(game.runner.elapsed) < limit and not stop.call():
		simulation_step(use_controls)

func print_run(label: String) -> void:
	var run: HordeRun = game.runner
	var mission = run.cemetery_mission
	print("STORY_", label, " seconds=", snappedf(run.elapsed, 0.001), " count=", mission.count,
		" won=", mission.won, " alive=", run.active_count(), " wave=", mission.wave,
		" relief=", mission.relief, " losses=", run.loss_causes)
	print("STORY_EVENTS ", label, " ", JSON.stringify(milestones))
	print("STORY_GOALS ", label, " ", JSON.stringify(encounters))

func play_checks() -> void:
	game.set_process(false)
	var migration: Dictionary = game.validate_save({"version": 7, "cemetery_mission": Mission.Act.SEALS})
	check(int(migration.cemetery_mission) == Mission.Act.SEALS and int(migration.cemetery_seals) == 0,
		"An existing save keeps its chapter and starts with no stored seals")

	start_attempt(Mission.Act.KEYS, KEYS_SEED + 1)
	simulate(32.0, func(): return not encounters.is_empty())
	var other_location: float = encounters[0].world if not encounters.is_empty() else -INF
	start_attempt(Mission.Act.KEYS, KEYS_SEED)
	simulate(32.0, func(): return not encounters.is_empty())
	check(not encounters.is_empty() and absf(float(encounters[0].world) - other_location) > 80.0,
		"Different attempts place the first encounter at a different distance")
	simulate(190.0, func(): return game.runner.cemetery_mission.heading_to_tomb())
	if not check(game.screen == "run" and not game.runner.cemetery_mission.won
			and game.cemetery_keys_ready() and game.read_save().cemetery_keys_ready
			and not milestones.has("chapter_keys_at_tomb"),
			"The third key saves the collection and leaves the route to the Ossuary playable"):
		return
	simulate(300.0, func(): return false)
	print_run("KEYS")
	if not check(game.screen == "cemetery_tomb_scene" and game.cemetery_tomb_scene.trying_keys
			and game.runner.cemetery_mission.won and game.cemetery_progress() == Mission.Act.KEYS,
			"The three keys only start their cutscene at the tomb"):
		return
	var key_arrival: Array = milestones.get("chapter_keys_at_tomb", [])
	check(key_arrival.size() == 1 and key_arrival[0].sector == Course.OSSUARY,
		"The first cinematic starts once in the actual Ossuary")
	var keys: Array = milestones.get("chapter_key_found", [])
	var vehicles: Array = keys.map(func(entry): return entry.vehicle)
	check(keys.size() == 3 and "plane" in vehicles and "tank" in vehicles and "" in vehicles,
		"There is one aerial pickup and one drop from each vehicle")
	if keys.size() == 3 and encounters.size() >= 3:
		for i in range(1, 3):
			check(float(encounters[i].at) - float(keys[i - 1].at) >= Mission.KEY_SPACING.x - 0.02,
				"A new key spawns after a full stretch of gameplay")
	else:
		check(false, "Three separate key encounters were observed")

	skip_tomb_scene()
	if not check(game.screen == "run" and game.runner.cemetery_mission.act == Mission.Act.SEALS
			and game.cemetery_progress() == Mission.Act.SEALS and not game.cemetery_keys_ready()
			and game.cemetery_seals() == 0 and 1 not in game.data.owned,
			"Continuing after the failed opening starts the seals with the skeleton still trapped"):
		return
	check_key_retry()

	start_attempt(Mission.Act.SEALS, SEALS_SEED)
	simulate(130.0, func(): return game.runner.cemetery_mission.count >= 2)
	print_run("TWO_SEALS")
	if not check(game.runner.cemetery_mission.count == 2 and not milestones.has("chapter_rescue_ready"), "Two seals can be saved before the rescue"):
		return
	var partial: int = game.runner.cemetery_mission.found
	var disk: Dictionary = game.read_save()
	check(int(disk.cemetery_seals) == partial, "The two unique seals are already on disk during the round")
	game.runner.finish()
	game.consume_run_events()
	check(game.screen == "cemetery_result" and game.cemetery_seals() == partial, "Losing the round preserves both seals")
	game.data = game.read_save()
	start_attempt(Mission.Act.SEALS, RETRY_SEED)
	check(game.runner.cemetery_mission.count == 2 and game.runner.cemetery.sector == Course.CHAPEL,
		"A resumed run needs one seal and starts one sector from the Ossuary")
	simulate(52.0, func(): return game.runner.cemetery_mission.found == Mission.ALL_FOUND)
	check(encounters.size() == 1 and (partial & (1 << int(encounters[0].index))) == 0
		and game.cemetery_seals() == Mission.ALL_FOUND, "The resumed round only spawns the missing seal")
	check(not milestones.has("chapter_rescue_ready") and game.runner.cemetery.sector != Course.OSSUARY,
		"Completing the collection outside the Ossuary does not open the tomb")
	simulate(135.0, func(): return false)
	print_run("RESCUE")
	if not check(game.screen == "cemetery_tomb_scene" and not game.cemetery_tomb_scene.trying_keys
			and game.runner.cemetery_mission.won
			and game.cemetery_progress() == Mission.Act.SEALS,
			"Arriving at the tomb starts the rescue before changing the saved mission"):
		return
	var rescue: Array = milestones.get("chapter_rescue_ready", [])
	check(rescue.size() == 1 and rescue[0].sector == Course.OSSUARY, "The rescue triggers once in the Ossuary")
	skip_tomb_scene()
	var formation: Array = game.runner.members.map(func(member: Dictionary): return int(member.kind))
	check(game.screen == "run" and game.runner.cemetery_mission.act == Mission.Act.ESCAPE
		and game.runner.cemetery.sector == Course.OSSUARY and formation == [1, 0, 0],
		"Continuing resumes play at the Ossuary with the skeleton leading the escape")
	disk = game.read_save()
	check(1 not in disk.owned and int(disk.cemetery_mission) == Mission.Act.ESCAPE,
		"The rescue saves the escape checkpoint and the market still gates the permanent leader")

	start_attempt(Mission.Act.ESCAPE, ESCAPE_SEED)
	simulate(224.0, func(): return false)
	print_run("ESCAPE")
	var exit: Array = milestones.get("chapter_gate_ready", [])
	if not check(exit.size() == 1 and float(exit[0].at) >= 180.0 and game.runner.cemetery_mission.won
			and game.screen == "cemetery_coveiro_scene" and milestones.get("chapter_escaped", []).size() == 1,
			"The gate opens after three minutes and the encounter starts only after crossing it"):
		return
	check(game.runner.cemetery_mission.wave >= 40 and game.runner.cemetery_mission.relief == 2 and game.runner.recruits <= 2,
		"The escape uses dense hazards and only two civilians")
	check(milestones.get("chapter_final_stretch", []).size() == 1 and game.cemetery_progress() == Mission.Act.ESCAPE,
		"The escape remains the saved stage until the encounter ends")

	var arriving_run: HordeRun = game.runner
	var arrival_track: float = arriving_run.world_px
	for frame in range(262):
		game._process(DT)
	check(game.screen == "cemetery_coveiro_scene" and game.world_canvas.visible and game.runner.world_px > arrival_track,
		"The scene coasts forward in the actual cemetery world")
	game.perform_action("cemetery_coveiro_skip")
	advance_game(2)
	check(game.screen == "cemetery_result" and int(game.read_save().cemetery_mission) == Mission.Act.COVEIRO,
		"The cutscene ends with the gate saved as a checkpoint for the fight")
	game.perform_action("cemetery_continue")
	if not check(game.screen == "run" and game.fighting_coveiro()
			and game.runner.members[0].kind == 1 and game.coveiro_battle.fight.health == 3,
			"Continuing starts the real three-phase fight with the skeleton"):
		return
	for frame in range(220):
		game._physics_process(DT)
	check(game.screen == "run" and game.coveiro_battle.wave.active,
		"The first wave is a native attack in the story fight")
	game.runner.finish()
	game.consume_run_events()
	check(game.screen == "cemetery_result" and game.cemetery_progress() == Mission.Act.COVEIRO,
		"A loss in combat keeps the checkpoint")
	game.perform_action("cemetery_continue")
	check(game.screen == "run" and game.fighting_coveiro() and game.coveiro_battle.fight.health == 3
		and game.runner.elapsed <= DT and game.runner.tunnels.is_empty(),
		"Retry starts the arena directly")
	test_victory_and_tunnel()
	check(game.buy_skin(1), "Completing the cemetery unlocks the skeleton purchase")
	game.change_screen("collection")
	game.perform_action("collection_leader_1")
	game.data = game.read_save()
	game.start_run()
	check(game.runner.members[0].kind == 1 and not game.runner.cemetery_mission.active(),
		"Free play still starts with the unlocked leader")

func test_victory_and_tunnel() -> void:
	var run: HordeRun = game.runner
	var battle = game.coveiro_battle
	var fight: Fight = battle.fight
	for index in range(4):
		run.entities.clear()
		battle.set_pattern(game, battle.Pattern.WAVE)
		fight.offer_shard(run)
		var leapt := false
		for tick in range(300):
			if game.screen != "run":
				break
			var takeoff := float(Fight.SHARD_TAKEOFF[fight.level - 1]) + (7.0 if index == 3 else 0.0)
			if not leapt and fight.shard_point(run).x - run.member_x(run.leader_index()) <= takeoff:
				leapt = true
				game.jump_held = true
				run.jump()
			game._physics_process(DT)
			if leapt and fight.state == Fight.State.ATTACK:
				break
		game.jump_held = false
		var expected_health: int = [2, 1, 1, 0][index]
		if not check(fight.health == expected_health and (game.screen == "cemetery_victory_scene") == (index == 3),
				"Only the last lunar shard can start the boss victory cutscene"):
			return
	check(int(game.read_save().cemetery_mission) == Mission.Act.TUNNEL, "The victory checkpoint commits before the movie ends")
	for frame in range(420):
		game._process(DT)
	check(game.screen == "cemetery_victory_scene" and game.world_canvas.visible,
		"The encounter stays on the road until the end or skip")
	game.perform_action("cemetery_victory_skip")
	advance_game(2)
	check(game.screen == "cemetery_result", "The victory cutscene ends at the mission-complete screen")
	game.perform_action("cemetery_continue")
	if not check(game.screen == "run" and run.cemetery_mission.act == Mission.Act.TUNNEL and not run.dead
			and run.members[0].kind == 1
			and run.tunnels.map(func(tunnel: Dictionary): return int(tunnel.number)) == [4, 5, 6],
			"Continuing starts the actual route to Tunnel 6"):
		return
	reset_controls()
	simulate(float(run.elapsed) + 90.0, func(): return false)
	print_run("TUNNEL")
	if not check(game.screen == "city_arrival_scene" and run.completed_tunnels == Mission.CITY_TUNNEL and run.cemetery_mission.won
			and int(game.read_save().cemetery_mission) == Mission.Act.COMPLETE
			and int(game.read_save().story.cleared) >= Campaign.CITY_CHAPTER,
			"Crossing Tunnel 6 starts the arrival and saves access to the city chapter"):
		return
	var formation: Array[int] = game.city_arrival.formation()
	advance_game(90)
	check(game.screen == "city_arrival_scene" and not game.world_canvas.visible, "The street takes over as the horde leaves the tunnel")
	game.perform_action("city_arrival_skip")
	advance_game(2)
	check(game.screen == "cemetery_result", "The arrival has a saved mission-complete screen")
	game.perform_action("cemetery_continue")
	check(game.screen == "story_map" and Campaign.city_needs_purchase(game.data),
		"Continuing takes a new player to the city's market offer")
	var city_price := int(MonsterCatalog.AREAS[MonsterCatalog.CITY_AREA].price)
	game.data.wallet = maxi(int(game.data.wallet), city_price + int(MonsterCatalog.SKIN_PRICES[1]))
	var before_purchase := int(game.data.wallet)
	game.perform_action("map_buy_city")
	check(MonsterCatalog.CITY_AREA in game.data.areas and int(game.data.wallet) == before_purchase - city_price,
		"The city purchase adds the route and charges the displayed price")
	game.perform_action("map_start")
	var energy: int = game.data.story.energy
	game.perform_action("story_start")
	check(game.screen == game.city_chase.SCREEN and run.area() == 1 and run.is_story_course()
		and game.story.attempt == Campaign.CITY_CHAPTER and formation.size() == run.members.size()
		and Array(formation) == run.members.map(func(member: Dictionary): return int(member.kind))
		and int(game.data.story.energy) == energy - 1,
		"Entering A rua sem luz carries the surviving horde and charges one attempt")
	game.perform_action("city_chase_skip")
	advance_game(2)
	check(game.screen == "run" and run.world_px == 0.0 and bool(game.read_save().story.city_chase_seen)
		and int(game.data.story.energy) == energy - 1,
		"Skipping the opening hands off to the run and saves the opening as seen")
	var previous: Dictionary = game.validate_save({"version": 7, "cemetery_mission": Mission.Act.COMPLETE})
	check(int(previous.story.cleared) == Campaign.CITY_CHAPTER, "A save that has already crossed Tunnel 6 can start the city chapter")

func advance_game(frames: int) -> void:
	for frame in range(frames):
		game._process(DT)

func skip_tomb_scene() -> void:
	game.perform_action("cemetery_tomb_scene_skip")
	advance_game(40)
	if check(game.screen == "cemetery_result" and not game.cemetery_save_pending,
			"The cinematic ends at the saved mission-complete screen"):
		game.perform_action("cemetery_continue")

func check_key_retry() -> void:
	var seed_value := 77101
	while seed_value < 77229:
		start_attempt(Mission.Act.KEYS, seed_value)
		var mission = game.runner.cemetery_mission
		if mission.target_index == 0 and mission.target_layout == 0:
			break
		seed_value += 1
	simulate(35.0, func(): return not encounters.is_empty())
	if not check(not encounters.is_empty() and encounters[0].index == 0 and encounters[0].layout == 0,
			"The missed-key test starts at a bomb pair"):
		return
	var first := encounters[0]
	missed_goal = int(first.id)
	simulate(72.0, func(): return encounters.size() >= 2)
	print_run("RETRY")
	check(encounters.size() >= 2 and encounters[1].index == first.index and encounters[1].layout != first.layout
		and float(encounters[1].world) > float(first.world) + 3500.0 and game.runner.cemetery_mission.count == 0,
		"The missed key moves to a different position and challenge instead of duplicating itself")
