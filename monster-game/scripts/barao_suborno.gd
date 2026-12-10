extends RefCounted
## One street purchase per run, charged by coins that reached the player.

const Catalog = preload("res://scripts/bird_catalog.gd")
const CHARGE_COINS := Catalog.BARAO_BUY_COINS
const DURATION := Catalog.BARAO_BUY_SECONDS
const COMMISSION := 5
const PARK_SECONDS := .92
const FIRST_PAYMENT := .26
const PAYMENT_GAP := .17
const PAYMENT_LIFE := .58

var collected := 0
var used := false
var age := -1.0
var next_payment := FIRST_PAYMENT
var parked: Array[Dictionary] = []
var payments: Array[Dictionary] = []

func reset() -> void:
	clear_parking()
	payments.clear()
	collected = 0
	used = false
	age = -1.0
	next_payment = FIRST_PAYMENT

func ready() -> bool:
	return not used and collected >= CHARGE_COINS

func active() -> bool:
	return age >= 0.0 and age < DURATION

func on_street(r) -> bool:
	return not (r.sky.active or r.space.active or r.sewer.active or r.bird_route_blocked)

func credit(r, amount: int) -> void:
	if used or ready():
		return
	collected = mini(CHARGE_COINS, collected + amount)
	if ready():
		r.events.append({"type": "barao_vault_ready"})

func commission(r, vehicle: Dictionary) -> void:
	var target_x := float(vehicle.x) + maxf(67.0, float(r.speed) * .27)
	var floor_x := safe_landing_spot(r, target_x)
	var x := target_x if is_inf(floor_x) else floor_x
	var at := Vector2(x, r.ground_y(x) - 49.0)
	var bag: Dictionary = r.add_entity("coin", at.x, at.y, 0, 54, true)
	bag.barao_bag = COMMISSION
	bag.barao_drop_at = r.elapsed
	bag.barao_drop_offset = float(vehicle.x) - x
	bag.pickup_after = float(r.elapsed) + .30
	r.events.append({"type": "barao_commission", "x": vehicle.x, "y": at.y})

func press(g, bird, point: Vector2) -> bool:
	var r = g.runner
	if not ready() or not on_street(r) or r.dead or r.transform_left > 0 or r.bird.rescue_pending():
		return false
	if r.leader_index() < 0:
		return false
	var world_point: Vector2 = g.world_canvas.transform.affine_inverse() * point
	var hotspot := Rect2(Vector2(bird.point) - Vector2(51, 68), Vector2(111, 120))
	if not hotspot.has_point(world_point):
		return false
	used = true
	age = 0.0
	next_payment = FIRST_PAYMENT
	r.events.append({"type": "barao_buy_street", "x": bird.point.x, "y": bird.point.y})
	return true

func advance(r, dt: float) -> void:
	while not payments.is_empty() and float(r.elapsed) - float(payments[0].at) >= PAYMENT_LIFE:
		payments.pop_front()
	for i in range(parked.size() - 1, -1, -1):
		var vehicle := parked[i]
		var parking_age := float(r.elapsed) - float(vehicle.barao_park_at)
		if parking_age >= PARK_SECONDS:
			vehicle.erase("barao_visible")
			parked.remove_at(i)
		else:
			vehicle.vx = float(vehicle.barao_park_speed) * (1.0 - smoothstep(0.0, .32, parking_age))
	if not active():
		return
	age = minf(DURATION, age + dt)
	if not active() or not on_street(r) or age < next_payment:
		return
	var lead: int = r.leader_index()
	if lead < 0:
		return
	var lead_x := float(r.members[lead].x)
	var target := next_target(r, lead_x)
	if target.is_empty():
		return
	next_payment = age + PAYMENT_GAP
	var soldier: bool = target.kind == "soldier"
	var height := 75.0 if soldier else float(target.height) * .73
	var point := Vector2(minf(float(target.x), float(r.view_right) - 40.0), float(target.y) - height)
	payments.append({"point": point + Vector2(float(r.world_px), 0), "at": r.elapsed, "soldier": soldier})
	if soldier:
		r.soldier.enlist(r, target, DURATION - age)
	else:
		park_vehicle(r, target, lead_x)
	r.events.append({"type": "barao_payment", "x": point.x, "y": point.y, "soldier": soldier})

func next_target(r, lead_x: float) -> Dictionary:
	var best: Dictionary = {}
	var nearest := INF
	for entity in r.entities:
		if entity.taken or entity.state == "capture" or entity.has("barao_ally_until"):
			continue
		var is_vehicle := MonsterCatalog.VEHICLES.has(entity.kind)
		if not is_vehicle and entity.kind != "soldier":
			continue
		var front := float(entity.x) - (float(entity.width) * .5 if is_vehicle else 16.0)
		if float(entity.x) < lead_x - 12 or front > float(r.view_right) - 48 or front >= nearest:
			continue
		best = entity
		nearest = front
	return best

func park_vehicle(r, vehicle: Dictionary, lead_x: float) -> void:
	vehicle.taken = true
	vehicle.barao_visible = true
	vehicle.barao_park_at = r.elapsed
	vehicle.barao_park_speed = clampf(float(vehicle.vx), -210, 150)
	vehicle.vx = vehicle.barao_park_speed
	vehicle.roof_hold_until = float(r.elapsed) + .42
	vehicle.contacts.clear()
	parked.append(vehicle)

	var passengers: Array = vehicle.passengers.duplicate()
	if passengers.is_empty():
		passengers.append(0)
	vehicle.passengers.clear()
	var door_x := float(vehicle.x) - minf(63.0, float(vehicle.width) * .23)
	var lane_x := maxf(door_x, lead_x + 103.0 + float(r.speed) * .12)
	for passenger in passengers:
		var at := safe_landing_spot(r, lane_x)
		if is_inf(at):
			break
		lane_x = at + 38.0
		var person: Dictionary = r.add_entity("civilian", at, r.ground_y(at), int(passenger), 70, true)
		person.from_vehicle = true
		person.rescued = true
		person.group = int(vehicle.id) + 2000000
		person.speaker = false
		person.barao_exit_at = r.elapsed
		person.barao_exit_offset = Vector2(clampf(door_x - at, -76.0, 34.0), -float(vehicle.height) * .36)

func safe_landing_spot(r, x: float) -> float:
	for step in range(13):
		var candidate := x + step * 27.0
		if r.has_floor(candidate) and r.civilian_floor_safe(candidate, 19.0):
			return candidate
	return INF

func clear_parking() -> void:
	for vehicle in parked:
		vehicle.erase("barao_visible")
	parked.clear()
