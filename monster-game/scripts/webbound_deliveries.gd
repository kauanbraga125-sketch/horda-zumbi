extends RefCounted

const CAST_TIME := 0.20
const REEL_TIME := 0.86
const COCOON_TIME := 0.72

var passengers: Array[Dictionary] = []
var caller: Dictionary = {}
var calls_left := 0
var next_call := INF
var called := 0
var bonus_recruited := 0
var cocoon_recruited := 0

func reset() -> void:
	passengers.clear()
	caller = {}
	calls_left = 0
	next_call = INF
	called = 0
	bonus_recruited = 0
	cocoon_recruited = 0

func activate(at: float, level: int) -> void:
	calls_left = 2 if level >= 3 else 1
	next_call = at + 0.53

func enqueue(run, civilian: Dictionary, carrier: Dictionary, time: float, extra: bool) -> void:
	civilian.state = "webbound_delivery"
	civilian.speaker = false
	civilian.vx = 0.0
	civilian.delivery = {
		"from": Vector2(float(civilian.x) + float(run.world_px), civilian.y),
		"start": time, "carrier": int(carrier.id), "extra": extra,
	}
	passengers.append(civilian)

func call_from_outside(run, carrier: Dictionary) -> void:
	var x := maxf(float(run.view_right), float(run.planning_right)) + 116.0
	var y := maxf(float(run.view_top) + 185.0, float(carrier.y) - 112.0)
	var civilian: Dictionary = run.add_entity("civilian", x, y, called % 2, 70.0, true)
	enqueue(run, civilian, carrier, float(run.elapsed), true)
	caller = civilian
	called += 1
	calls_left -= 1
	next_call = float(run.elapsed) + 3.85
	run.events.append({"type": "webbound_reel", "x": carrier.x, "y": float(carrier.y) - 74.0})

static func progress(delivery: Dictionary, now: float) -> float:
	var age := now - float(delivery.start)
	return clampf((age - CAST_TIME) / REEL_TIME if delivery.extra else age / COCOON_TIME, 0.0, 1.0)

static func has_support(run, member: Dictionary) -> bool:
	var surface: Dictionary = run.member_floor(member)
	return surface.solid and absf(float(member.y) - float(surface.y)) < 5.0 and absf(float(member.vy)) < 30.0

func finish(run, civilian: Dictionary, receiver: Dictionary) -> void:
	var extra := bool(civilian.delivery.extra)
	var previous_count: int = run.active_count()
	civilian.webbound_caught = true
	run.complete_capture(civilian, Vector2(civilian.x, receiver.y))
	if extra:
		caller = {}
		if civilian.taken:
			bonus_recruited += 1
			run.events.append({"type": "webbound_recruit", "x": civilian.x, "y": float(civilian.y) - 54.0,
				"joined": run.active_count() > previous_count})
	elif civilian.taken:
		cocoon_recruited += 1

func step(run, can_call: bool) -> void:
	if passengers.is_empty() and (not can_call or calls_left <= 0 or float(run.elapsed) < next_call): return
	var lead: int = run.leader_index()
	if lead < 0: return
	var front: Dictionary = run.members[lead]
	var scroll := Vector2(float(run.world_px), 0.0)
	for index in range(passengers.size() - 1, -1, -1):
		var civilian := passengers[index]
		var flight: Dictionary = civilian.delivery
		var receiver: Dictionary = run.member_by_id(int(flight.carrier))
		if receiver.is_empty():
			receiver = front
			flight.carrier = int(front.id)
		var p := progress(flight, float(run.elapsed))
		var origin: Vector2 = flight.from - scroll
		var landing_x := float(receiver.x) - 24.0
		if int(receiver.roof_id) >= 0 or not run.has_floor(landing_x):
			landing_x = float(receiver.x)
		var target := Vector2(landing_x, float(receiver.y) - 4.0)
		var arc := 72.0 if flight.extra else 60.0
		var point := origin.lerp(target, smoothstep(0.0, 1.0, p)) - Vector2(0, sin(PI * p) * arc)
		civilian.x = point.x
		civilian.y = point.y
		if p >= 1.0 and has_support(run, receiver):
			finish(run, civilian, receiver)
			passengers.remove_at(index)
	if can_call and calls_left > 0 and caller.is_empty() and float(run.elapsed) >= next_call and has_support(run, front):
		call_from_outside(run, front)

func carry_over(run) -> void:
	if passengers.is_empty(): return
	var lead: int = run.leader_index()
	if lead < 0: return
	var receiver: Dictionary = run.members[lead]
	for civilian in passengers:
		civilian.x = receiver.x
		civilian.y = receiver.y
		finish(run, civilian, receiver)
	passengers.clear()
