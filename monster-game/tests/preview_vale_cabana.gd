extends SceneTree
## Capture the scenery with the normal chapter and camera.

const CABIN_STILLS := [1, 6, 9, 13, 16, 21, 29, 37, 43, 49, 55, 59]
const TOWN_STILLS := [13, 33, 35, 38, 43, 55, 61, 76, 84, 93, 101, 107, 110, 112, 118, 124, 127, 130, 137,
	143, 148, 152, 154, 160, 168, 174, 181, 188, 191, 195, 197, 201, 207, 213, 219, 227, 238, 243, 247,
	251, 254, 258, 260, 265, 270, 277, 280, 285, 289, 293, 298, 300, 304, 308, 312, 316, 318, 320, 322, 323,
	324, 326, 329, 332, 334, 336, 337, 339]
const CABIN_DISTANCE := 61
const TOWN_DISTANCE := 183
const DOCK_DISTANCE := 202
const LAKE_DISTANCE := 260

var orders: Dictionary = {}
var release_at := -1.0
var last_still := -1
var town_capture := false

func _initialize() -> void:
	call_deferred("start_chapter_capture")

func start_chapter_capture() -> void:
	if change_scene_to_file("res://boot.tscn") != OK:
		quit(1)
		return
	var game: Node2D
	for frame in range(180):
		await process_frame
		if is_instance_valid(current_scene) and current_scene.has_method("start_run"):
			game = current_scene
			break
	if game == null:
		push_error("O jogo não abriu")
		quit(1)
		return

	game.capture_mode = true
	var args := OS.get_cmdline_user_args()
	var dock_capture := "--cais" in args
	var lake_capture := "--lago" in args
	var full_course := "--percurso" in args
	town_capture = "--cidade" in args or dock_capture or lake_capture or full_course
	var end_distance := TOWN_DISTANCE if town_capture else CABIN_DISTANCE
	if full_course:
		end_distance = 340
	elif lake_capture:
		end_distance = LAKE_DISTANCE
	elif dock_capture:
		end_distance = DOCK_DISTANCE
	game.data.story.cleared = 4
	game.data.story.chapter_pass = game.StoryCampaign.GATE_CHAPTER
	game.story.difficulty = 0
	# The horde arrives on the trail without the cemetery paving intro.
	var arriving_horde: Array[int] = [0, 0, 0]
	game.story.start_chapter(game, game.StoryCampaign.GATE_CHAPTER, arriving_horde)
	if game.screen != "run" or game.runner.area() != MonsterCatalog.VALE_ANOMALIAS:
		push_error("O Vale não abriu")
		quit(1)
		return

	var opening_speed: float = game.runner.speed
	while game.screen == "run" and not game.runner.dead and game.runner.distance() < end_distance and game.runner.elapsed < 45.0:
		await physics_frame
		drive(game)
		game.runner.speech_left = 0.0
		if "--stills" in args:
			review(game)
	var success: bool = game.runner.distance() >= end_distance and not game.runner.dead
	if full_course:
		success = bool(game.story.reached_goal)
	print("CLAREIRA_RESULT ", {"completed_preview": success, "distance": game.runner.distance(), "recruits": game.runner.recruits,
		"jumps": game.runner.jump_sequence, "elapsed": game.runner.elapsed, "opening_speed": opening_speed})
	quit(0 if success else 2)

func drive(game: Node2D) -> void:
	var run: HordeRun = game.runner
	if game.jump_held and run.elapsed >= release_at:
		game.jump_held = false
		run.release_jump()
	if game.jump_held or HordeJump.available(run) < 0:
		return
	var leader := run.leader_index()
	if leader < 0:
		return
	var front: float = run.members[leader].x
	var position: float = run.world_px + front
	var tolerance: float = run.speed / float(Engine.physics_ticks_per_second)
	for chunk in run.generation_trace:
		for jump in chunk.commands:
			var marker: float = jump.x
			if position >= marker - tolerance * 0.55 and position <= marker + tolerance * 2.1 and not orders.has(marker):
				orders[marker] = true
				perform_jump(game, run, float(jump.hold))
				return
	for hazard in run.entities:
		if hazard.taken or hazard.get("path_mode", "") == "sequence":
			continue
		var lead: float = hazard.x - front
		if hazard.kind in ["bomb", "spikes"] and lead > 12.0 and lead <= run.speed * 0.25:
			perform_jump(game, run, 0.30)
			return

func perform_jump(game: Node2D, run: HordeRun, hold: float) -> void:
	game.jump_held = true
	release_at = run.elapsed + maxf(0.045, hold)
	run.jump()

func review(game: Node2D) -> void:
	var distance: int = game.runner.distance()
	var moments := TOWN_STILLS if town_capture else CABIN_STILLS
	if distance == last_still or distance not in moments:
		return
	last_still = distance
	await RenderingServer.frame_post_draw
	var prefix := "cidade" if town_capture else "clareira"
	root.get_texture().get_image().save_png("user://%s-%03d.png" % [prefix, distance])
