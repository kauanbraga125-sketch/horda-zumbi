extends Node2D
## Records one real cast from the other slot. A printed cast cannot feed itself.
const Copies = preload("catalogo_copias.gd")
const Flight = preload("carbono_voo.gd")
const Ink = preload("carbono_efeitos.gd")
const Return = preload("carbono_retorno.gd")
const Dimitri = preload("dimitri_bonus.gd")
const Fog = preload("nevoeiro.gd")
const Carts = preload("turbina_poder.gd")
const SkyVista = preload("res://scripts/sky_cosmic_vista.gd")
const Rust = preload("res://scripts/ferrugem_power.gd")
const TimeFilter = preload("carbono_tempo.gdshader")
const Fuba = preload("res://scripts/fuba_power.gd")

const SCAN := .59
const JAM := .55
const TOC_DELAY := .53
const RUST_DELAY := .72
const PAD_HEIGHT := 244.0
const FLYOUT_HEIGHT := 209.0
enum State { IDLE, PRINTING, READY, JAMMED, SPENT }

var game
var flight_offset := 0.0
var run
var partner := ""
var slot_index := 0
var birds
var state := State.IDLE
var snapshot: Dictionary = {}
var time := 0.0
var printed_at := -99.0
var pressed_at := -99.0
var effect_at := -99.0
var card := ""
var origin := Vector2.ZERO
var follow := Vector2.ZERO
var hit_world := Vector2.ZERO
var effect_color := Color("ffd385")
var rig: Flight
var fx: Ink
var hud: Node2D
var fog: Fog
var carts: Carts
var time_buffer: BackBufferCopy
var time_filter: ColorRect
var time_material: ShaderMaterial
var revival := Return.new()
var bonus_payload := ""
var reward_index := -1
var reward_until := -1.0
var reward_item := ""
var apito_until := -1.0
var slow_until := -1.0
var waiting := false
var applied := false
var strike: Dictionary = {}
var delivery: Dictionary = {}
var pending_projections: Array[float] = []
var pad_world := -1.0
var shot: Dictionary = {}
var ricochet: Dictionary = {}
var parry_prompt := false
var parried := false
var sky_launched := false
var pad_deadline := -1.0
var short_peak := 0.0
var previous_sky_visual
var copy_sky_visual
var ritual_go := false
var trace: Dictionary = {}
var rng := RandomNumberGenerator.new()

func bind(host, equipped_partner: String, nest: int, scene_birds) -> bool:
	game = host
	run = game.runner
	birds = scene_birds
	partner = equipped_partner
	slot_index = nest
	fog = birds.fog
	carts = birds.carts
	rng.seed = int(run.run_seed) ^ 0x43415242
	follow = resting()
	game.foreground_canvas.add_child(self)
	rig = Flight.new()
	add_child(rig)
	if not rig.configure():
		hide()
		queue_free()
		return false
	rig.scale = Vector2.ONE * .118
	rig.position = follow
	fx = Ink.new()
	fx.source = self
	add_child(fx)
	hud = Node2D.new()
	hud.z_index = 6
	hud.draw.connect(fx.paint_hud)
	game.add_child(hud)
	if partner == "goteira":
		time_buffer = BackBufferCopy.new()
		time_buffer.z_index = -1
		time_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		time_filter = ColorRect.new()
		time_filter.z_index = -1
		time_filter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		time_material = ShaderMaterial.new()
		time_material.shader = TimeFilter
		time_filter.material = time_material
		game.add_child(time_buffer)
		game.add_child(time_filter)
		time_buffer.hide()
		time_filter.hide()
	run.carbono = self
	return true


func close() -> void:
	restore_sky_visual()
	if run.carbono == self:
		run.carbono = null
	if time_buffer != null:
		time_buffer.hide()
		time_buffer.queue_free()
		time_filter.hide()
		time_filter.queue_free()
	if is_instance_valid(hud):
		hud.hide()
		hud.queue_free()
	hide()
	birds = null
	queue_free()


func partner_point() -> Vector2:
	return birds.point_for(partner, follow - Vector2(153, 0))


func restore_sky_visual() -> void:
	if previous_sky_visual != null:
		if run.sky.visual == copy_sky_visual:
			run.sky.visual = previous_sky_visual
		previous_sky_visual = null


func record_cast(id: String, payload: Dictionary = {}) -> bool:
	if state != State.IDLE or id != partner or not Copies.eligible(id) or run.dead:
		return false
	card = id
	effect_color = Copies.color(card)
	snapshot = payload.duplicate(true)
	printed_at = time
	state = State.PRINTING
	trace.receipt = id
	trace.received_at = time
	game.sound.play("space_energy", -22)
	return true

func observe_event(event: Dictionary) -> void:
	if state != State.IDLE or not Copies.for_event(partner, event):
		return
	var payload := event.duplicate(true)
	if partner == "tranco":
		var slot = run.bird.tranco_slot()
		if slot == null or slot.tranco.stored.is_empty():
			return
		payload.payload = slot.tranco.stored.back()
	if partner == "blefe_farsa":
		var slot = run.bird.cinema_slot()
		if slot == null or slot.cinema.kinds.is_empty():
			return
		payload.amount = slot.cinema.kinds.size()
	record_cast(partner, payload)

func leader() -> Dictionary:
	var index: int = run.leader_index()
	return {} if index < 0 else run.members[index]

func resting() -> Vector2:
	var member := leader()
	if member.is_empty():
		return follow
	var point := Vector2(float(member.x) + 93.0 - 50.0 * slot_index, float(member.y) - FLYOUT_HEIGHT - 32.0 * slot_index)
	var top: Vector2 = game.foreground_canvas.to_local(game.to_global(Vector2(0, 151)))
	point.y = maxf(point.y, top.y + 73.0)
	return point

func on_street() -> bool:
	return not (run.dead or run.sky.active or run.space.active or run.sewer.active or leader().is_empty() or run.bird.rescue_pending() or ritual_pending())

func press() -> bool:
	if card == "lastro" and parry_prompt and not parried:
		return try_parry()
	if state != State.READY or not on_street():
		return false
	state = State.JAMMED
	pressed_at = time
	origin = follow
	trace.used_at = time
	game.sound.play("metal_push", -19)
	return true

func press_at(point: Vector2) -> bool:
	var local := to_local(game.to_global(point))
	if parry_prompt and not shot.is_empty():
		if local.distance_to(Vector2(shot.x, shot.y)) < 64.0:
			try_parry()
			return true
	if state != State.READY:
		return false
	var page := rig.position + Vector2(-49,-88)
	return (local.distance_to(rig.position) < 64.0 or local.distance_to(page) < 29.0) and press()


func launcher_target() -> float:
	var member := leader()
	if member.is_empty():
		return -1.0
	var ahead := minf(float(run.view_right) - 112.0, float(member.x) + PAD_HEIGHT)
	if run.sky.pending or run.sewer.encounter.pending or run.bird_route_blocked:
		return -1.0
	if not run.has_floor(ahead - 94.0) or not run.has_floor(ahead + 94.0):
		return -1.0
	for entity in run.entities:
		if not entity.taken and entity.kind in ["gap","collapse","bomb","spikes"] and absf(float(entity.x) - ahead) < 128.0:
			return -1.0
	return ahead

func apply_copy() -> void:
	effect_at = time
	state = State.SPENT
	origin = follow
	game.sound.play("space_dash", -21)
	game.effects.spark(origin + Vector2(18, -28), effect_color, 11)
	waiting = true
	match card:
		"tranco":
			bonus_payload = str(snapshot.get("payload", ""))
		"dimitri":
			reward_index = int(snapshot.get("reward", -1))
		"blefe_farsa":
			var extra := maxi(1, int(snapshot.get("amount", 2)) - 1)
			extra = mini(extra, run.MAX_HORDE - run.members.size())
			for i in range(extra):
				pending_projections.append(time + .69 + float(i) * .13)
			trace.requested = maxi(extra,0)
			trace.added = 0
		"agourinho":
			ritual_go = true
		_:
			pass

func done() -> void:
	waiting = false
	applied = true
	if not trace.has("applied_at"):
		trace.applied_at = time

func effect_age() -> float:
	return time - effect_at if state == State.SPENT else -1.0

func world_rate() -> float:
	if time >= slow_until:
		return 1.0
	var age := effect_age()
	return 1.0 if age >= .41 and age < .52 or age >= .82 and age < .92 else .85

func apito_active() -> bool:
	return time < apito_until

func before_frame(dt: float) -> void:
	time += dt
	update_ricochet(dt)
	if state == State.PRINTING and time - printed_at >= SCAN:
		state = State.READY
		game.sound.play("power_warning", -24)
	if state == State.JAMMED and time - pressed_at >= JAM:
		apply_copy()
	if waiting:
		perform_when_ready()
	if reward_until > 0.0 and run.elapsed >= reward_until:
		run.run_items.erase(reward_item)
		reward_until = -1.0

func after_frame(dt: float, animate: bool = true) -> void:
	if time_filter != null:
		var a := effect_age()
		var f := smoothstep(0.0, .16, a) * (1.0 - smoothstep(1.10, 1.48, a))
		f *= .97 if world_rate() < .99 else .29
		time_buffer.visible = f > .01
		time_filter.visible = time_buffer.visible
		if time_filter.visible:
			var box: Rect2 = game.full_rect()
			time_filter.position = box.position
			time_filter.size = box.size
			time_material.set_shader_parameter("strength", f)
			time_material.set_shader_parameter("age", a)
	if sky_launched:
		if run.sky.active:
			short_peak = maxf(short_peak, float(run.sky.altitude))
			trace.sky_peak = short_peak
		else:
			restore_sky_visual()
			sky_launched = false
			pad_world = -1.0
	if not animate:
		return
	var goal := resting()
	if card == "fuba" and trace.has("rescue_member"):
		var live := time - float(trace.applied_at)
		var weight := smoothstep(0.0,.14,live) * (1.0-smoothstep(.21,.56,live))
		var foot := Vector2(hit_world.x - float(run.world_px), hit_world.y)
		goal = goal.lerp(foot + Vector2(-14,-42),weight)
	if run.sky.active:
		goal = Vector2(float(run.ANCHOR) + 119.0, float(run.FLOOR) - float(run.sky.altitude) - 109.0)
	follow = goal if run.sky.active else follow.lerp(goal, 1.0 - exp(-9.0 * dt))
	var age := time - pressed_at
	var posture := Vector2.ZERO
	if state == State.JAMMED or age < JAM + .15:
		var pulse := sin(clampf(age / (JAM + .15), 0.0, 1.0) * PI)
		posture = Vector2(-23.0 * pulse + sin(age * 104.0) * pulse * 7.0, 20.0 * pulse)
	rig.rotation = 0.0
	if card == "toc_toc" and state == State.SPENT and effect_age() < 1.2 and not strike.is_empty():
		var target := Vector2(float(strike.x), float(strike.y) - 52.0)
		var go := smoothstep(0.0, .35, effect_age()) * (1.0 - smoothstep(.68, 1.2, effect_age()))
		posture += (target - goal) * go + Vector2(-23.0, -66.0) * sin(go * PI)
		rig.rotation = .30 * sin(go * PI) - .18 * go
	if carts != null and carts.copy_style and carts.phase != Carts.Phase.FLIGHT:
		follow = carts.pilot_pos
		var cough := smoothstep(0.0, .065, fposmod(effect_age(), 1.34)) * (1.0 - smoothstep(.12, .31, fposmod(effect_age(), 1.34)))
		posture += Vector2(-12.0, 9.0) * cough
		rig.rotation = .13 * cough
	rig.position = follow + posture
	rig.set_pose(time + flight_offset + (sin(time * 71.0) * .04 if state == State.JAMMED else 0.0))
	fx.queue_redraw()
	hud.queue_redraw()

func perform_when_ready() -> void:
	if not on_street():
		return
	var age := effect_age()
	match card:
		"pipoco":
			if age >= .48:
				var x: float = float(leader().x) + 91.0
				var ent: Dictionary = run.add_entity("coin", x, run.ground_y(x) - 40.0)
				if ent.get("budgeted_coin",false):
					ent.budgeted_coin = false
					run.coin_credit += 1.0
				trace.coins_spawned = 1
				trace.coin_id = ent.id
				done()
		"toc_toc", "ferrugem":
			strike_if_ready(age)
		"fiapo":
			if age >= .71:
				drop_civilian()
		"lastro":
			update_launch(age)
		"dimitri":
			if age >= .86:
				redeem_reward()
		"estatica":
			if birds.start_fog(true):
				trace.inverted = true
				done()
		"goteira":
			var original = run.bird.goteira_slot()
			if original == null or original.goteira.world_rate() >= .99:
				effect_at = time
				origin = follow
				slow_until = time + 1.2
				game.sound.play("power_warning", -18)
				done()
		"apito":
			if run.bird.vehicle_multiplier() == 1:
				effect_at = time
				origin = follow
				apito_until = time + 3.0
				done()
		"sinaleiro":
			extend_bonus()
		"tranco":
			if age >= .48:
				redeem_vial()
		"blefe_farsa":
			project_recruits()
		"turbina":
			if birds.start_carts(true):
				trace.turbo_start_seconds = carts.initial_seconds
				done()
		_:
			pass

func strike_if_ready(age: float) -> void:
	if strike.is_empty():
		var finder := Rust.new()
		finder.mode = "street"
		if card == "toc_toc":
			var nearest := 650.0
			for entity in run.entities:
				if not finder.eligible(entity,run) or (not MonsterCatalog.VEHICLES.has(entity.kind) and entity.kind not in ["bomb","air_bomb"]):
					continue
				var ahead := finder.front(entity,run)
				if ahead >= float(run.speed) * (TOC_DELAY + .10) + 45.0 and ahead < nearest:
					strike = entity
					nearest = ahead
		else:
			strike = finder.find_target(run)
	var delay := TOC_DELAY if card == "toc_toc" else RUST_DELAY
	if strike.is_empty() or age < delay:
		return
	var finder := Rust.new()
	finder.mode = "street"
	if not run.entities.has(strike) or not finder.eligible(strike, run) or finder.front(strike, run) < 47.0:
		strike = {}
		return
	var target := finder.target_point(strike, run)
	hit_world = target + Vector2(float(run.world_px), 0)
	var vehicle: bool = MonsterCatalog.VEHICLES.has(strike.kind)
	var won := card == "ferrugem" or rng.randf() < (.01 if vehicle else .12)
	if won and vehicle:
		strike.ferrugem_destroyed = card == "ferrugem"
		run.flip_vehicle(strike)
	elif won:
		strike.taken = true
		if strike.kind in ["bomb", "air_bomb"]:
			run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken",0)) + 1
	else:
		strike.toc_toc_hit_at = run.elapsed
	game.effects.spark(target, effect_color, 13 if won else 6)
	game.sound.play("metal_push", -17)
	trace.hit = won
	trace.target = strike.kind
	done()

func drop_civilian() -> void:
	var x: float = float(leader().x) + float(run.speed) * .72
	for step in range(8):
		var at := x + step * 45.0
		if not run.has_floor(at) or not run.moving_lane_safe(at, 85.0):
			continue
		delivery = run.add_entity("civilian", at, run.ground_y(at) - 190.0, 0, 70, true)
		delivery.airdrop = true
		delivery.rescued_civil = true
		delivery.drop_at = run.elapsed
		delivery.drop_vy = -38.0
		delivery.vx = 12.0
		delivery.pose = "panic"
		delivery.speaker = false
		run.events.append({"type": "civil_drop", "carbono": true, "x": at, "y": delivery.y})
		trace.delivery_id = delivery.id
		done()
		return

func observe_course() -> void:
	if waiting and card == "fuba" and on_street():
		var detector := Fuba.new()
		for member in run.members:
			var x: float = member.x
			var floor_y: float = run.ground_y(x)
			if member.falling or float(member.vy) <= 0.0 or run.has_floor(x) or float(member.y) >= floor_y:
				continue
			var deficit := detector.time_to_rim(run, x, floor_y) - detector.descent_time(member, floor_y)
			if not is_finite(deficit) or deficit <= .016 or deficit > .14:
				continue
			member.fuba_until = run.elapsed + .14
			member.reform_hold_until = maxf(float(member.reform_hold_until), float(member.fuba_until))
			member.y -= 5.0
			hit_world = Vector2(x + float(run.world_px), float(member.y) - 26.0)
			game.effects.ring(Vector2(x, member.y - 26.0), effect_color)
			trace.rescue_member = member.id
			done()
			break

func update_launch(age: float) -> void:
	if pad_world < 0.0 and age >= .30:
		var x := launcher_target()
		if x < 0.0:
			return
		pad_world = x + float(run.world_px)
		pad_deadline = time + .76
		shot = next_shot()
		parry_prompt = not shot.is_empty()
	if pad_world < 0.0:
		return
	if parry_prompt and (shot.taken or float(shot.x) < float(leader().x) + 48.0):
		parry_prompt = false
	if time < pad_deadline:
		return
	parry_prompt = false
	var member := leader()
	previous_sky_visual = run.sky.visual
	copy_sky_visual = preload("sky_from_pad.gd").new()
	copy_sky_visual.warm()
	run.sky.visual = copy_sky_visual
	run.sky.pad_world = pad_world
	run.sky.begin(run, member)
	var apex := float(SkyVista.SPACE_FULL) + 275.0
	var impulse := sqrt(2.0 * float(run.sky.GRAVITY) * maxf(0.0, apex - float(run.sky.altitude)))
	run.sky.boost(run, impulse)
	run.sky.charges = 0
	sky_launched = true
	trace.launch = true
	done()

func next_shot() -> Dictionary:
	var x: float = leader().x
	var y: float = leader().y - 61.0
	for entity in run.entities:
		if entity.kind == "bullet" and not entity.taken and float(entity.x) > x + 52.0 \
				and float(entity.x) < x + 450.0 and absf(float(entity.y) - y) < 105.0:
			return entity
	return {}

func try_parry() -> bool:
	var gap: float = float(shot.get("x", INF)) - float(leader().get("x", 0.0))
	if shot.is_empty() or shot.taken or absf(gap - 137.0) > maxf(21.0, absf(run.speed-float(shot.vx)) * .067):
		return false
	parried = true
	parry_prompt = false
	shot.taken = true
	var x: float = shot.x
	var y: float = shot.y
	game.effects.spark(Vector2(x,y), effect_color, 12)
	game.sound.play("metal_push", -15)
	hit_world = Vector2(x + float(run.world_px), y)
	ricochet = {"world": hit_world.x, "y": y, "born": time}
	pad_deadline = minf(pad_deadline, time + .24)
	trace.parried = true
	return true

func update_ricochet(dt: float) -> void:
	if ricochet.is_empty():
		return
	var age := time - float(ricochet.born)
	if age > .48 or run.dead:
		ricochet.clear()
		return
	var old_x := float(ricochet.world) - float(run.world_px)
	ricochet.world += 1350.0 * dt
	var new_x := float(ricochet.world) - float(run.world_px)
	var y := float(ricochet.y)
	for enemy in run.entities:
		if enemy.taken or enemy.kind not in ["soldier","police"] or enemy.state != "normal":
			continue
		var x := float(enemy.x)
		if x >= old_x - 36.0 and x <= new_x + 36.0 and absf(float(enemy.y) - 54.0 - y) < 52.0:
			enemy.state = "retreat"
			enemy.vx = float(run.speed) + 220.0
			game.effects.spark(Vector2(x,y), effect_color, 12)
			trace.ricochet_hit = true
			ricochet.clear()
			return

func apply_short_bonus(kind: String, fraction: float) -> bool:
	if not run.power_eligible():
		return false
	var ids := {"mask": 2, "crystal": 3, "harvester": 5, "spectral": 6}
	var id := int(ids.get(kind, -1))
	var borrow: bool = id >= 0 and not id in run.power_owned
	if borrow:
		run.power_owned.append(id)
	var accepted: bool = run.collect_bonus_pickup(kind, follow)
	if borrow:
		run.power_owned.erase(id)
	if not accepted:
		return false
	if run.transform_left > 0.0:
		var seconds: float = HordeTuning.BASE_POWER_SECONDS + int(run.levels.get("perk", 0)) * 2 \
			+ int(run.power_levels.get("fly_time" if id == 3 else "mask_time", 0)) * 3 \
			+ (15.0 if run.run_items.has("bonus_time") else 0.0)
		run.borrowed_kind = id
		run.borrowed_seconds = maxf(1.0, seconds * fraction)
		trace.bonus_duration = run.borrowed_seconds
	elif run.blessings.left > 0.0:
		run.blessings.left *= fraction
		run.blessings.duration = run.blessings.left
		trace.bonus_duration = run.blessings.left
	elif run.boost_left > 0.0:
		run.boost_left *= fraction
		trace.bonus_duration = run.boost_left
	return true

func redeem_vial() -> void:
	if bonus_payload.is_empty() or not apply_short_bonus(bonus_payload, .60):
		return
	trace.bonus = bonus_payload
	done()

func redeem_reward() -> void:
	if reward_index < 0 or reward_index >= Dimitri.REWARDS.size():
		return
	var reward: Dictionary = Dimitri.REWARDS[reward_index]
	match str(reward.id):
		"double_coins", "coin_cars":
			if run.run_items.has(reward.id):
				return
			reward_item = reward.id
			run.run_items[reward_item] = true
			reward_until = run.elapsed + 3.5
			run.bonuses += 1
			trace.bonus_duration = 3.5
		"frenzy":
			if not run.power_eligible():
				return
			run.activate_boost()
			run.boost_left = 2.0
			run.mark_power_collected()
			run.bonuses += 1
			trace.bonus_duration = 2.0
		"fly", "mask":
			if not apply_short_bonus("crystal" if reward.id == "fly" else "mask", .50):
				return
			run.borrowed_seconds = 1.9
			trace.bonus_duration = 1.9
	trace.bonus = reward.id
	game.sound.play("glass_break", -21)
	done()

func extend_bonus() -> void:
	if maxf(run.perk_left, maxf(run.boost_left, run.blessings.left)) <= 0.0:
		return
	var extra := float(snapshot.get("extra", 10.0)) * .50
	if run.perk_left > 0.0:
		run.perk_left += extra
	elif run.boost_left > 0.0:
		run.boost_left += extra
	else:
		run.blessings.left += extra
		run.blessings.duration += extra
	trace.extra = extra
	done()

func project_recruits() -> void:
	while not pending_projections.is_empty() and pending_projections.front() <= time:
		var x: float = run.slot_x(run.members.size())
		if not run.has_floor(x):
			return
		pending_projections.pop_front()
		var previous: int = run.members.size()
		run.add_member(run.recruit_kind(), true, Vector2(x, run.ground_y(x) - 7.0))
		trace.added = int(trace.added) + int(run.members.size() - previous)
		game.effects.spark(Vector2(x, run.ground_y(x) - 58.0), effect_color, 9)
	if pending_projections.is_empty():
		done()

func before_loss(member: Dictionary) -> void:
	if ritual_go and on_street() and not run.bird_route_blocked and run.active_count() <= 1 and run.bird.agourinho.last_member(run, member):
		ritual_go = false
		revival.begin({"level": 1, "point": follow}, run, member)
		trace.ritual = true
		done()

func ritual_pending() -> bool:
	return revival.phase == "ritual"

func intercept_ritual(dt: float) -> bool:
	if revival.phase == "ritual":
		revival.advance(run, dt * 1.68)
		trace.returned = revival.returned_ids.size()
		return true
	if revival.phase == "shield":
		revival.advance(run, dt)
	return false
