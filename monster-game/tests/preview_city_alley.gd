extends SceneTree

const Visuals = preload("res://scripts/city_alley.gd")
const DT := 1.0 / 60.0
const LEAD_IN := 660.0
const LEAD_OUT := 820.0
const TOUCH := Vector2(804, 380)
const FINGER := 6

var game
var movie := false
var verify := false
var jumped: Dictionary = {}
var hold_until := 0.0
var entered_alley := false
var entered_next_tunnel := false

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	var args := OS.get_cmdline_user_args()
	verify = "--verify" in args
	movie = "--movie" in args
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for frame in 240:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run"):
			game = current_scene
			break
	if not is_instance_valid(game):
		push_error("Beco das Oficinas: o jogo não iniciou")
		quit(1)
		return
	if not "--space-test" in args:
		push_error("Use --space-test para iniciar a prévia com um perfil temporário")
		quit(1)
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN if movie else Input.MOUSE_MODE_VISIBLE)
	game.data = MonsterCatalog.defaults()
	game.data.owned = [0, 1]
	game.data.areas = [0, MonsterCatalog.CITY_AREA]
	if verify:
		game.sound.set_enabled(false)
	var native_route := HordeRun.new()
	native_route.route.assign([MonsterCatalog.CITY_AREA])
	native_route.ensure_tunnels(0.0)
	var first: Dictionary = native_route.tunnels[0]
	var alley_start := float(first.entry) + float(first.length)
	native_route.ensure_tunnels(alley_start + 1.0)
	var second: Dictionary = native_route.tunnels[1]
	var next_entry := float(second.entry)
	var scheduled := [first, second]
	var stretch := Vector2(alley_start, next_entry)
	var formation: Array[int] = [1, 0, 0]
	game.start_run(MonsterCatalog.CITY_AREA, false, {
		"name": "Beco das Oficinas", "area": MonsterCatalog.CITY_AREA, "city_alley_after": 0,
		"stage": 6, "seed": 880725, "goal": "horde", "target": 5, "meters": int(next_entry / 30.0),
	}, formation)
	var runner: HordeRun = game.runner
	configure(runner, scheduled, stretch)
	if not Visuals.active(runner) or Visuals.segment(runner) != stretch:
		push_error("Beco das Oficinas: os limites entre os túneis são inválidos")
		quit(1)
		return
	var expected_distance := HordeTuning.tunnel_interval(HordeDirector.stage_speed(int(second.number) - 1))
	if not is_equal_approx(next_entry - alley_start, expected_distance):
		push_error("Beco das Oficinas: o intervalo divergiu da cadência dos túneis do jogo")
		quit(1)
		return
	print("ALLEY_TUNNEL_SPACING ", {"exit_m": alley_start / 30.0, "entry_m": next_entry / 30.0,
		"length_m": (next_entry - alley_start) / 30.0})
	for spec in Visuals.FACADES:
		if game.scenery.cemetery_art.landscape(Visuals.ART + str(spec.name)) == null:
			quit(1)
			return
	var motion = game.scenery.city_alley.motion
	if not motion.load_art(game.scenery.cemetery_art):
		push_error("Beco das Oficinas: personagens de fundo ausentes")
		quit(1)
		return
	var parodies = game.scenery.city_alley.parodies
	if not parodies.load_art(game.scenery.cemetery_art):
		push_error("Beco das Oficinas: as animações de fundo estão ausentes")
		quit(1)
		return
	if not game.art.worker.has_assets():
		push_error("Beco das Oficinas: o atlas do operário funcional está ausente")
		quit(1)
		return
	if game.scenery.cemetery_art.landscape(Visuals.ART + "caixa-oficina") == null:
		quit(1)
		return

	if verify:
		game.set_physics_process(false)
		game.set_process(false)
	var end := next_entry + LEAD_OUT
	var ticks_left := ceili((end - runner.world_px) / 220.0 / DT) + 240
	while ticks_left > 0 and not runner.dead and game.screen in ["run", "pause"]:
		if movie or verify:
			steer(runner)
		if not entered_alley and runner.completed_tunnels == 1:
			entered_alley = true
		if not entered_next_tunnel and runner.entered_tunnels == 2:
			entered_next_tunnel = true
			print("ALLEY_NEXT_TUNNEL m=", runner.distance(), " horde=", runner.active_count())
		if runner.world_px >= end:
			break
		if game.screen == "run":
			ticks_left -= 1
		if verify:
			game._physics_process(DT)
			game._process(DT)
		else:
			await physics_frame
	game.release_touch(FINGER)

	var original_spacing := true
	for i in scheduled.size():
		var tunnel: Dictionary = runner.tunnels[i]
		var reference: Dictionary = scheduled[i]
		original_spacing = original_spacing and tunnel.entry == reference.entry and tunnel.length == reference.length
	var ok: bool = (entered_alley and entered_next_tunnel and runner.world_px >= end and not runner.dead
		and runner.active_count() > 0 and game.scenery.city_alley.bell_played
		and motion.impact_played and original_spacing)
	print("ALLEY_PREVIEW ", {"ok": ok, "distance": runner.distance(), "horde": runner.active_count(),
		"recruits": runner.recruits, "jumps": jumped.size(), "losses": runner.loss_causes,
		"background_impact": motion.impact_played, "original_spacing": original_spacing})
	quit(0 if ok else 1)

func configure(runner: HordeRun, scheduled: Array, stretch: Vector2) -> void:
	runner.entities.clear()
	runner.tunnels.assign(scheduled.duplicate(true))
	runner.next_segment = 99999
	runner.next_pattern_world = INF
	runner.bonus_director.next_window = INF
	runner.bird_route_blocked = true
	runner.voice_cooldown = 60.0
	var end_of_terrain := float(stretch.y) + float(runner.tunnels[-1].length) + 2800.0
	runner.terrain.generated_to = end_of_terrain
	runner.terrain.segments[-1].end = end_of_terrain
	for tunnel in runner.tunnels:
		tunnel.rewards_spawned = true
	for wave in [[0.091, 2], [0.118, 1], [0.388, 2], [0.760, 0], [0.891, 2]]:
		runner.add_entity("civilian", HordeRun.ANCHOR + lerpf(stretch.x, stretch.y, wave[0]), HordeRun.FLOOR, wave[1])
	runner.add_entity("crate", HordeRun.ANCHOR + lerpf(stretch.x, stretch.y, 0.265))
	runner.add_entity("gap", HordeRun.ANCHOR + lerpf(stretch.x, stretch.y, 0.505), HordeRun.FLOOR, 0, 160.0)
	runner.add_entity("crate", HordeRun.ANCHOR + lerpf(stretch.x, stretch.y, 0.795))
	runner.world_px = float(stretch.x) - LEAD_IN
	for entity in runner.entities:
		entity.x -= runner.world_px
	runner.update_tunnels()

func steer(runner: HordeRun) -> void:
	if game.jump_held and runner.elapsed >= hold_until:
		game.release_touch(FINGER)
	var lead := runner.leader_index()
	if lead < 0 or game.jump_held or not HordeJump.grounded(runner, runner.members[lead]):
		return
	var x := float(runner.members[lead].x)
	for entity in runner.entities:
		if entity.taken or entity.kind not in ["gap", "crate"] or jumped.has(entity.id):
			continue
		var ahead := float(entity.x) - x
		if ahead > 9.0 and ahead < runner.speed * 0.34 + 16.0:
			jumped[entity.id] = true
			game.press_at(TOUCH, FINGER)
			hold_until = runner.elapsed + (0.80 if entity.kind == "gap" else 0.38)
			return
