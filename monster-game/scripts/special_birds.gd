extends RefCounted
## Owns scene effects for the two equipped slots and advances them with the run.

const Carbono = preload("carbono_poder.gd")
const Lastro = preload("lastro_power.gd")
const Dimitri = preload("dimitri_power.gd")
const Estatica = preload("nevoeiro.gd")
const Turbina = preload("turbina_poder.gd")
const BillPowers = preload("bill_poderes.gd")
const Rabisco = preload("rabisco/rabisco_equipado.gd")

var game
var run
var copier: Carbono
var lastro: Lastro
var dimitri: Dimitri
var fog: Estatica
var carts: Turbina
var bill: BillPowers
var rabisco: Rabisco

func begin(host) -> void:
	close()
	game = host
	run = game.runner
	var ids := [str(run.bird.id),""]
	if run.bird.companion != null:
		ids[1] = run.bird.companion.id
	for index in ids.size():
		match ids[index]:
			"rabisco":
				rabisco = Rabisco.new()
				game.world_canvas.add_child(rabisco)
				if not rabisco.bind(game, index):
					rabisco.close()
					rabisco = null
			"lastro":
				lastro = Lastro.new()
				lastro.bind(game,index)
			"dimitri":
				dimitri = Dimitri.new()
				dimitri.bind(game,index)
			"estatica":
				fog = Estatica.new()
				game.add_child(fog)
				fog.bind(game,index)
			"bill":
				bill = BillPowers.new()
				bill.bind(game, index)
			"turbina":
				carts = Turbina.new()
				if not carts.bind(game,index):
					carts.close()
					carts = null
	var nest := ids.find("carbono")
	if nest >= 0:
		copier = Carbono.new()
		if not copier.bind(game,ids[1-nest],nest,self):
			copier = null
	if copier == null and lastro == null and dimitri == null and fog == null and carts == null and bill == null and rabisco == null:
		run = null
		game = null

func close() -> void:
	if rabisco != null:
		rabisco.close()
		rabisco = null
	if bill != null:
		bill.close(game)
		bill = null
	if copier != null:
		copier.close()
		copier = null
	if lastro != null:
		lastro.close()
		lastro = null
	if dimitri != null:
		dimitri.hide()
		dimitri.queue_free()
		dimitri = null
	if fog != null:
		fog.close()
		fog = null
	if carts != null:
		carts.close()
		carts = null
	if run != null:
		run.bird_route_blocked = false
	run = null
	game = null

func sync_visibility(next: String) -> void:
	if run == null:
		return
	if next in ["run","pause","revive","results"]:
		if copier != null:
			copier.hud.visible = next == "run"
		if lastro != null:
			lastro.ui.visible = next == "run"
		if carts != null:
			carts.timer_hud.visible = next == "run"
	elif next != "settings" or game.settings_from != "pause":
		close()
	else:
		if copier != null: copier.hud.hide()
		if lastro != null: lastro.ui.hide()
		if carts != null: carts.timer_hud.hide()

func pose_opening(intro, seconds: float, incoming: bool) -> void:
	if run == null:
		return
	if rabisco != null:
		rabisco.pose_opening(intro, seconds, incoming)
	var left: float = game.scenery.view_left
	if copier != null:
		copier.follow = copier.resting()
		var pose: Transform2D = intro.flight_pose(left,copier.slot_index,copier.follow,seconds,incoming)
		copier.rig.position = pose.origin
		copier.rig.rotation = pose.get_rotation()
		copier.flight_offset = seconds
		copier.rig.set_pose(seconds)
	if carts != null:
		carts.pilot_pos = carts.normal_pilot_point()
		var pose: Transform2D = intro.flight_pose(left,carts.slot_index,carts.pilot_pos,seconds,incoming)
		carts.pilot.position = pose.origin
		carts.pilot.rotation = pose.get_rotation()
		carts.flight_time = seconds
		carts.pilot.set_pose(seconds)
	if lastro != null:
		lastro.last_rest = lastro.resting_point()
		lastro.bird_point = lastro.last_rest
		lastro.flight_offset = seconds
		lastro.clip_frame = floori(seconds * float(lastro.flight.fps)) % int(lastro.flight.frames)
		lastro.transform = intro.bird_transform(left,lastro.slot_index,lastro.bird_point,seconds,incoming)
		lastro.queue_redraw()
	if dimitri != null:
		dimitri.position_world_relative = dimitri.follow_point()
		dimitri.flight_begin = -seconds
		dimitri.transform = intro.bird_transform(left,dimitri.slot_index,dimitri.position_world_relative,seconds,incoming)
		dimitri.queue_redraw()
	if fog != null:
		fog.tv_pos = fog.follow()
		fog.flight_offset = seconds
		fog.foreground.transform = intro.bird_transform(left,fog.slot_index,fog.tv_pos,seconds,incoming)
		fog.foreground.queue_redraw()


func before_step(dt: float, held: bool) -> bool:
	if run == null or run.dead:
		return held
	if fog != null:
		fog.before_step(dt)
	if copier != null:
		copier.before_frame(dt)
	if lastro != null:
		lastro.step(dt)
	if carts != null:
		carts.before_frame(dt,held)
	if bill != null: bill.before_step()
	run.bird_route_blocked = dimension_active()
	return held or (lastro != null and lastro.jump_assist())

func after_step(dt: float) -> void:
	if run == null:
		return
	if carts != null:
		if run.dead and carts.phase != Turbina.Phase.FLIGHT:
			carts.disembark()
		carts.after_frame(dt)
	if fog != null:
		fog.after_step(dt)
	if lastro != null:
		lastro.update_art(dt)
	if dimitri != null and not run.dead:
		dimitri.tick(dt)
	if copier != null:
		copier.after_frame(dt)
	if rabisco != null:
		rabisco.tick(dt)
	if bill != null:
		bill.step(game, dt, can_change_street())
	run.bird_route_blocked = dimension_active()

func dimension_active() -> bool:
	return (fog != null and fog.age >= 0.0) or (carts != null and carts.phase != Turbina.Phase.FLIGHT) or (rabisco != null and rabisco.busy())

func can_change_street() -> bool:
	if run == null or run.dead or run.leader_index() < 0 or dimension_active():
		return false
	return not (run.sky.active or run.sky.pending or run.space.active or run.sewer.active or run.sewer.encounter.pending
		or run.bird.rescue_pending() or run.transform_left > 0.0 or (lastro != null and lastro.cast_start >= 0.0))

func start_fog(copied: bool = false) -> bool:
	return fog != null and can_change_street() and fog.activate(copied)

func start_carts(copied: bool = false) -> bool:
	return carts != null and can_change_street() and carts.activate(copied)

func point_for(id: String, fallback: Vector2) -> Vector2:
	match id:
		"estatica":
			return fog.tv_pos if fog != null else fallback
		"turbina":
			return carts.pilot_pos if carts != null else fallback
		"lastro":
			return lastro.bird_point if lastro != null else fallback
		"dimitri":
			return dimitri.position_world_relative if dimitri != null else fallback
	if id == "bill" and bill != null: return bill.position()
	if id == "rabisco" and rabisco != null: return rabisco.rig.position
	if run.bird.id == id:
		return run.bird.point
	if run.bird.companion != null and run.bird.companion.id == id:
		return run.bird.companion.point
	return fallback

func press_at(point: Vector2) -> bool:
	if run == null or game.intro_left > 0.0 or run.dead:
		return false
	if lastro != null and lastro.press_at(point):
		return true
	if copier != null and copier.press_at(point):
		return true
	if dimitri != null and dimitri.press_at(point):
		return true
	var location: Vector2 = game.foreground_canvas.to_local(game.to_global(point))
	if fog != null and location.distance_to(fog.tv_pos) < 60.0:
		return start_fog()
	if carts != null and location.distance_to(carts.pilot_pos) < 69.0:
		return start_carts()
	if bill != null and location.distance_to(bill.position()) < 60.0:
		return use_bill("dinheiro")
	if rabisco != null and location.distance_to(rabisco.rig.position) < 70.0:
		return use_rabisco("tita")
	return false

func use_bill(key: String) -> bool:
	return bill != null and game.intro_left <= 0.0 and bill.use(game, key, can_change_street())

func rabisco_ready() -> bool:
	return rabisco != null and game.intro_left <= 0.0 and can_change_street() and (bill == null or not bill.occupied())

func use_rabisco(key: String) -> bool:
	return rabisco_ready() and rabisco.use(key)

func rabisco_track_step(dt: float) -> float:
	return rabisco.track_step(dt) if rabisco != null else dt

func rabisco_input(event: InputEvent) -> bool:
	return rabisco != null and rabisco.input_for_power(event)

func tick_frozen_rabisco(dt: float) -> void:
	if rabisco != null: rabisco.tick_if_frozen(dt)
