extends RefCounted

const ID := MonsterCatalog.WEBBOUND_POWER
const PICKUP := "webbound"
const CHANCE := 0.16
const DURATION := [8.0, 10.0, 13.0, 17.0]
const RESCUE_TIME := 0.76
const Swing := preload("res://scripts/webbound_swing.gd")
const Deliveries := preload("res://scripts/webbound_deliveries.gd")

var left := 0.0
var duration := 8.0
var level := 1
var pickup_world := Vector2.ZERO
var rescue_ready := true
var brood_ready := false
var silk_captures := 0
var rescued := 0
var captured := 0
var flips := 0
var brood_flips := 0
var last_flip_at := -INF
var last_pullers: Array[int] = []
var rescuer: Dictionary = {}
var tug: Dictionary = {}
var swing_delays: Dictionary = {}
var deliveries := Deliveries.new()

func reset() -> void:
	left = 0.0
	rescue_ready = true
	brood_ready = false
	silk_captures = 0
	rescued = 0
	captured = 0
	flips = 0
	brood_flips = 0
	last_flip_at = -INF
	last_pullers.clear()
	rescuer.clear()
	tug.clear()
	swing_delays.clear()
	deliveries.reset()

func active() -> bool:
	return left > 0.0

func transforming(run) -> bool:
	return run.transform_kind == ID and run.transform_left > 0.0

func prepare(run, point: Vector2) -> void:
	reset()
	level = maxi(MonsterCatalog.ordered_power_level(ID, run.power_levels),
		clampi(int(run.power_levels.get("webbound_preview", 1)), 1, 4))
	pickup_world = point + Vector2(float(run.world_px), 0)
	run.transform_kind = ID
	run.transform_left = run.transform_duration
	run.events.append({"type": "webbound_start", "x": point.x, "y": point.y})

func activate(run) -> void:
	duration = run.bird.timed_bonus_duration(DURATION[level - 1], run)
	left = duration
	deliveries.activate(float(run.elapsed), level)
	run.events.append({"type": "webbound_on"})

func advance(run, dt: float) -> void:
	if not active(): return
	left = 0.0 if run.sky.active or run.sewer.active or run.space.active else maxf(0.0, left - dt)
	if left <= 0.0:
		run.bird.bonus_ended()
		tug.clear()
		swing_delays.clear()
		for member: Dictionary in run.members:
			member.erase("web_swing")
		run.events.append({"type": "webbound_end"})

func swing_unlocked() -> bool:
	return active() and level >= 2

func press_swing(run, member: Dictionary) -> bool:
	if not swing_unlocked() or HordeJump.grounded(run, member) or int(member.air_jumps) == 0:
		return false
	if int(member.air_jumps) != 1 or int(rescuer.get("member", -1)) == int(member.id):
		return true
	var wave := int(member.wave_id)
	if swing_delays.has(wave): return true
	for old in swing_delays.keys():
		if int(old) < wave - 8: swing_delays.erase(old)
	swing_delays[wave] = float(run.elapsed) - float(member.last_jump_at)
	run.jump_buffer_until = -1.0
	begin_swing(run, member, true)
	return true

func begin_swing(run, member: Dictionary, lead: bool, elapsed_step := 0.0) -> void:
	member.web_swing = Swing.start(run, member, lead, elapsed_step)
	member.air_jumps = 2
	member.hold_open = false
	member.release_left = 0.0
	member.coyote = 0.0
	if lead:
		run.events.append({"type": "webbound_swing", "x": member.x, "y": member.y})

# Followers repeat the same move at the same time into their own jumps.
func move_swing(run, member: Dictionary, dt: float) -> float:
	if not swing_unlocked() or member.falling: return dt
	if int(member.air_jumps) == 1 and swing_delays.has(member.wave_id):
		var delay := float(swing_delays[member.wave_id])
		if float(run.elapsed) - float(member.last_jump_at) + 0.00001 >= delay:
			begin_swing(run, member, false, dt)
	var swing: Dictionary = member.get("web_swing", {})
	if swing.is_empty(): return dt
	return Swing.advance(run, member, swing, dt)

func try_rescue(run, member: Dictionary) -> bool:
	if not active() or not rescue_ready or not rescuer.is_empty() or member.falling: return false
	var x := float(member.x)
	for gap: Dictionary in run.physics_gaps:
		var far := float(gap.x) + float(gap.width)
		if x <= float(gap.x) or x >= far or not run.has_floor(far + 35.0): continue
		var offset := Vector2(float(run.world_px), 0)
		var floor_y := float(run.ground_y(far + 35.0))
		rescuer = {"member": int(member.id), "start": float(run.elapsed),
			"from": Vector2(x, member.y) + offset, "rim": Vector2(far + 6.0, floor_y - 3.0) + offset,
			"dest": Vector2(far + 35.0, floor_y) + offset}
		rescue_ready = false
		member.jump_queue.clear()
		member.jump_delay = -1.0
		member.jump_at = -1.0
		member.hold_open = false
		member.erase("web_swing")
		run.events.append({"type": "webbound_save", "x": far + 6.0, "y": floor_y})
		return true
	return false

func move_rescue(run, member: Dictionary) -> bool:
	if int(rescuer.get("member", -1)) != int(member.id): return false
	var p := clampf((float(run.elapsed) - float(rescuer.start)) / RESCUE_TIME, 0, 1)
	var origin: Vector2 = rescuer.from
	var low := origin + Vector2(-18.0, 103.0)
	var end: Vector2 = rescuer.dest
	var swing := smoothstep(0.28, 0.84, p)
	var point := origin.lerp(low, smoothstep(0.0, 0.26, p)).lerp(end, swing) - Vector2(0, sin(swing * PI) * 171.0)
	member.x = point.x - float(run.world_px)
	member.y = point.y
	member.vy = 0.0
	member.air_pose = 1.0
	if p >= 1.0:
		member.surface_y = point.y
		member.landed_at = float(run.elapsed)
		member.air_pose = 0.0
		member.coyote = 0.1
		rescuer.clear()
		rescued += 1
		run.events.append({"type": "webbound_land", "x": member.x, "y": member.y})
	return true

func recruited(run, entity: Dictionary) -> void:
	if not active() or not entity.get("webbound_caught", false): return
	captured += 1
	if level < 4: return
	silk_captures += 1
	if silk_captures < 2: return
	silk_captures = 0
	var charge_attack := rescue_ready
	if charge_attack: brood_ready = true
	else: rescue_ready = true
	run.events.append({"type": "webbound_ready", "brood": charge_attack})

func haul(run, entity: Dictionary) -> bool:
	if not active() or level < 2 or entity.rushing: return false
	var edge := float(entity.x) - float(entity.width) * 0.5
	if not tug.is_empty():
		if int(tug.vehicle.id) != int(entity.id): return false
		var p := clampf((float(run.elapsed) - float(tug.start)) / float(tug.duration), 0, 1)
		for i in range(tug.hands.size()):
			var member: Dictionary = run.member_by_id(int(tug.hands[i]))
			if not member.is_empty():
				member.x = minf(float(member.x), edge - 25.0 - i * 25.0)
		entity.tilt = -0.43 * smoothstep(0.19, 1.0, p) + sin(p * 25.0) * p * 0.055
		if p < 1.0: return true
		var charged: bool = tug.charged
		last_flip_at = float(run.elapsed)
		last_pullers.assign(tug.hands)
		tug.clear()
		if charged:
			brood_ready = false
			brood_flips += 1
		flips += 1
		entity.webbound_flip = true
		run.flip_vehicle(entity)
		return true
	var lead_index: int = run.leader_index()
	if lead_index < 0: return false
	var range_to_wheel := edge - float(run.members[lead_index].x)
	if range_to_wheel < -20.0 or range_to_wheel > 133.0: return false
	var hands: Array[int] = []
	for member: Dictionary in run.members:
		if (not member.falling and int(rescuer.get("member", -1)) != int(member.id)
				and float(member.y) >= float(entity.y) - 13.0 and absf(float(member.vy)) < 5.0
				and float(member.x) >= edge - 430.0 and float(member.x) <= edge + 12.0
				and run.has_floor(member.x)):
			hands.append(int(member.id))
	if hands.is_empty(): return false
	var force := hands.size() * int(run.member_force()) * int(run.bird.vehicle_multiplier())
	var charged := brood_ready and force + 1 < int(entity.required_count)
	var bonus := 3 if charged else 1
	if force + bonus < int(entity.required_count): return false
	tug = {"vehicle": entity, "start": float(run.elapsed), "duration": 0.70 if charged else 0.46,
		"hands": hands, "strength": force, "bonus": bonus, "charged": charged}
	entity.state = "pushing"
	run.events.append({"type": "webbound_tug", "x": edge, "y": float(entity.y) - 48.0, "charged": charged})
	return true

func cocoons(run, vehicle: Dictionary) -> bool:
	if level < 3 or not vehicle.get("webbound_flip", false) or vehicle.passengers.is_empty(): return false
	var lead: int = run.leader_index()
	if lead < 0: return false
	var receiver: Dictionary = run.members[lead]
	var y := float(vehicle.y) - float(vehicle.height) * 0.66 + 46.0
	for i in range(vehicle.passengers.size()):
		var x := float(vehicle.x) + (float(i) - float(vehicle.passengers.size() - 1) * 0.5) * 35.0
		var entity: Dictionary = run.add_entity("civilian", x, y - i * 8.0,
			int(vehicle.passengers[i]), 70.0, true)
		entity.webbound_cocoon = true
		entity.rescued = true
		entity.from_vehicle = true
		entity.group = int(vehicle.id) + 2000000
		deliveries.enqueue(run, entity, receiver, float(run.elapsed) + i * 0.12, false)
	run.events.append({"type": "webbound_cocoon", "x": vehicle.x, "y": y - 46.0})
	return true
