extends RefCounted

const OMEN_AT := 0.78
const CAST_TIMES: Array[float] = [2.33, 3.17, 4.06, 4.87]
const CLEAR_HEIGHTS: Array[Vector2] = [Vector2(65, 140), Vector2(0, 16),
	Vector2(166, 227), Vector2(0, 16)]
const GENTLE_TIMES: Array[float] = [2.22, 3.56, 4.81, 6.21]
const GENTLE_HEIGHTS: Array[Vector2] = [Vector2(43, 166), Vector2(0, 33),
	Vector2(125, 245), Vector2(0, 31)]
const SPEED := 172.0
const HALF_WIDTH := 23.0
const HEAD_HEIGHT := 102.0
const SHATTER_TIME := 0.44
const IMPACT_AT := 0.60
const OUTRO_TIME := 1.86
const VIOLET := Color("d2a0fb")
const MINT := Color("b8f6ee")
const GOLD := Color("ffe0a6")

class Gate:
	var index: int
	var world_x: float
	var born: float
	var floor_y: float
	var lowest: float
	var highest: float
	var passed_at := INF
	var hit := false
	var struck: Dictionary = {}

	func _init(order: int, x: float, floor_height: float, time: float, clearance: Vector2) -> void:
		index = order
		world_x = x
		born = time
		floor_y = floor_height
		lowest = clearance.x
		highest = clearance.y

	func opening_top() -> float:
		return floor_y - highest - HEAD_HEIGHT

	func opening_bottom() -> float:
		return floor_y - lowest

var gates: Array[Gate] = []
var elapsed := 0.0
var cleared_at := INF
var opened := 0
var hits := 0
var clean := 0
var return_world := 0.0
var cast_times: Array[float] = CAST_TIMES
var _clearances: Array[Vector2] = CLEAR_HEIGHTS
var _gentle := false
var _start := 0.0
var _last_track := 0.0

func reset(run, gentle := false) -> void:
	gates.clear()
	elapsed = 0.0
	cleared_at = INF
	opened = 0
	hits = 0
	clean = 0
	return_world = 0.0
	_gentle = gentle
	cast_times = GENTLE_TIMES if gentle else CAST_TIMES
	_clearances = GENTLE_HEIGHTS if gentle else CLEAR_HEIGHTS
	_start = float(run.elapsed)
	_last_track = float(run.world_px)

func throw_frame(phase: float) -> int:
	var next := gates.size()
	if next > 0:
		var since := phase - cast_times[next - 1]
		if since < 0.12:
			return 2
		if since < 0.27:
			return 3
	if next == cast_times.size():
		return -1
	var until := cast_times[next] - phase
	if until <= 0.0:
		return 2
	if until < 0.18:
		return 1
	return 0 if until < 0.33 else -1

func shade() -> float:
	var opacity := smoothstep(OMEN_AT, 2.12, elapsed)
	return opacity * (1.0 - smoothstep(0.48, 1.52, elapsed - cleared_at))

func arrival(gate: Gate, run) -> float:
	var lead: int = run.leader_index()
	if lead < 0 or gate.passed_at != INF:
		return INF
	var to_impact := gate.world_x - float(run.world_px) - float(run.member_x(lead)) - HALF_WIDTH
	return to_impact / (float(run.speed) + SPEED)

func advance(game, source: Vector2) -> void:
	var run = game.runner
	var before := elapsed
	elapsed = float(run.elapsed) - _start
	var step := elapsed - before
	var track: float = run.world_px
	if before < OMEN_AT and elapsed >= OMEN_AT:
		game.sound.play("chapel_bell", -12)
		game.sound.play("power_warning", -18)
	for gate in gates:
		var previous := gate.world_x - _last_track
		gate.world_x -= SPEED * step
		if gate.passed_at == INF:
			advance_gate(game, gate, previous, gate.world_x - track)
	_last_track = track
	if run.dead:
		return
	if gates.size() < cast_times.size() and elapsed >= cast_times[gates.size()]:
		var gate := Gate.new(gates.size(), track + source.x, run.ground_y(source.x), elapsed, _clearances[gates.size()])
		gates.append(gate)
		game.effects.spark(source, VIOLET, 14)
		game.sound.play("metal_push", -16)
		game.sound.play("soul_capture", -18)
		game.shake = maxf(game.shake, 2.4)
	if opened == cast_times.size() and cleared_at == INF:
		cleared_at = elapsed
		return_world = gates.back().world_x
		game.sound.play("glass_break", -12)

func advance_gate(game, gate: Gate, previous_x: float, x: float) -> void:
	var run = game.runner
	var rear := INF
	for index in run.members.size():
		var member: Dictionary = run.members[index]
		if member.falling:
			continue
		var feet_x := float(member.x)
		rear = minf(rear, feet_x)
		if (_gentle and gate.hit) or gate.struck.has(member.id) or feet_x < x - HALF_WIDTH or feet_x > previous_x + HALF_WIDTH:
			continue
		var above := gate.floor_y - float(member.y)
		if above >= gate.lowest - 1.5 and above <= gate.highest + 1.5:
			continue
		if run.damage(index, "eclipse_do_coveiro"):
			gate.hit = true
			gate.struck[member.id] = true
			hits += 1
			game.effects.spark(Vector2(feet_x, float(member.y) - 45.0), VIOLET, 16)
			game.shake = maxf(game.shake, 4.6)
			break
	if rear == INF or x + HALF_WIDTH >= rear:
		return
	gate.passed_at = elapsed
	opened += 1
	if not gate.hit:
		clean += 1
		game.sound.play("creeper_wing", -22)
	var mouth := Vector2(x, (gate.opening_top() + gate.opening_bottom()) * 0.5)
	game.effects.spark(mouth, MINT if not gate.hit else VIOLET, 10)
