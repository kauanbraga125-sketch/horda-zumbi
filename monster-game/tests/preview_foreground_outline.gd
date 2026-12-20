extends SceneTree

const FPS := 60
const INK_META := &"foreground_outline"
const TOUCH := Vector2(685, 402)
const FINGER := 8
const Power := preload("res://scripts/horde_unleashed.gd")

var game
var rendered := 0
var short_test := false

func _initialize() -> void:
	call_deferred("run_preview")

func frames(seconds: float) -> void:
	for i in range(roundi(seconds * FPS)):
		await process_frame
		rendered += 1

func open_track(area: int) -> HordeRun:
	game.capture_mode = true
	game.capture_freeze = true
	game.data = MonsterCatalog.defaults()
	game.data.tutorial_complete = true
	game.data.areas = [0, 1]
	game.data.owned = [0, 1]
	game.data.power_owned = [3, Power.ID]
	game.data.levels.horde = 3
	game.start_run(area)
	game.intro_left = 0.0
	game.toast_left = 0.0
	game.run_intro.sync(game)
	var street: HordeRun = game.runner
	street.rng.seed = 72231 + area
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
	street.world_px = 1650.0
	for i in street.members.size():
		street.members[i].kind = 1 if i == 1 else 0
		street.members[i].run_phase = 0.21 * i + 0.11
	return street

func coin_line(street: HordeRun, x: float, height: float, count: int) -> void:
	var row := street.new_coin_row(count)
	for i in count:
		street.add_entity("coin", x + i * 54.0, street.FLOOR - height - sin(i * 0.42) * 36.0).coin_row = row

func city() -> bool:
	var street := open_track(1)
	var lead := float(street.ANCHOR)
	var floor_y := float(street.FLOOR)
	var bomb := street.add_entity("bomb", lead + 187.0, floor_y)
	street.add_entity("air_bomb", lead + 251.0, floor_y - 292.0)
	street.add_entity("civilian", lead + 331.0, floor_y, 1, 70.0, true)
	var car := street.add_entity("car", lead + 497.0, floor_y, 0, 70.0, false, 2)
	street.add_entity("helicopter", lead + 795.0, floor_y - 354.0)
	street.add_entity("moto", lead + 1150.0, floor_y, 0, 70.0, false, 1)
	street.add_entity("bus", lead + 1690.0, floor_y, 0, 70.0, false, 4)
	coin_line(street, lead + 590.0, 64.0, 4)
	coin_line(street, lead + 1210.0, 64.0, 5)

	game.foreground_canvas.remove_meta(INK_META)
	print("COMPARE_BEFORE_FRAME ", Engine.get_process_frames())
	await frames(1.22 if not short_test else 0.10)
	if short_test:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../city-before.png")
	game.foreground_canvas.set_meta(INK_META, true)
	print("COMPARE_AFTER_FRAME ", Engine.get_process_frames())
	await frames(1.45 if not short_test else 0.10)
	if short_test:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://../city-after.png")
		return true

	game.capture_freeze = false
	print("CITY_START_FRAME ", Engine.get_process_frames())
	var jumped_at := -1
	for tick in range(420):
		await frames(1.0 / FPS)
		var front := street.leader_index()
		if front < 0 or street.dead:
			break
		var distance := float(bomb.x) - street.member_x(front)
		if jumped_at < 0 and distance < 125.0 and distance > 40.0:
			game.press_at(TOUCH, FINGER)
			jumped_at = tick
		if jumped_at >= 0 and tick == jumped_at + 20:
			game.release_touch(FINGER)
	game.release_touch(FINGER)
	var valid := jumped_at >= 0 and not street.dead
	print("CITY_GAMEPLAY ", {"jump": jumped_at, "running": not street.dead, "car_taken": car.taken,
		"rescues": street.rescues, "coins": street.coins, "losses": street.losses})
	return valid

func cemetery() -> bool:
	var street := open_track(0)
	var lead := float(street.ANCHOR)
	var floor_y := float(street.FLOOR)
	var reliquary := street.add_entity(HordeBonusDirector.RELIQUARY, lead + 272.0, floor_y - 65.0)
	street.add_entity("bomb", lead + 930.0, floor_y)
	var car := street.add_entity("car", lead + 1130.0, floor_y, 0, 70.0, false, 1)
	var tank := street.add_entity("tank", lead + 1840.0, floor_y, 0, 70.0, false, 2)
	coin_line(street, lead + 470.0, 65.0, 5)
	coin_line(street, lead + 1335.0, 65.0, 6)
	var found := false
	for seed_value in 700:
		street.bonus_director.rng.seed = seed_value
		if street.bonus_director.draw_reward(street) == Power.PICKUP:
			street.bonus_director.rng.seed = seed_value
			found = true
			break
	if not found:
		return false
	game.capture_freeze = false
	print("CEMETERY_START_FRAME ", Engine.get_process_frames())
	await frames(7.8)
	var valid: bool = bool(reliquary.taken) and street.unleashed.active() and bool(car.taken)
	print("CEMETERY_GAMEPLAY ", {"relic": reliquary.taken, "unleashed": street.unleashed.active(),
		"smash_car": car.get("unleashed_smashed", false), "smash_tank": tank.get("unleashed_smashed", false),
		"losses": street.losses, "time": street.elapsed, "bonuses": street.bonuses})
	return valid

func run_preview() -> void:
	root.size = Vector2i(1280, 720)
	seed(58730)
	short_test = "--inspect" in OS.get_cmdline_user_args()
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	for i in 180:
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run") and current_scene.sound != null:
			game = current_scene
			break
	if not is_instance_valid(game):
		quit(1)
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	var city_ok := await city()
	var cemetery_ok := true
	if not short_test:
		cemetery_ok = await cemetery()
	print("FOREGROUND_PREVIEW ", {"city": city_ok, "cemetery": cemetery_ok, "frames": rendered})
	game.queue_free()
	for i in 5:
		await process_frame
	quit(0 if city_ok and cemetery_ok else 1)
