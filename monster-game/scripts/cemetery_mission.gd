extends RefCounted

const Course = preload("res://scripts/cemetery_course.gd")
enum Act { KEYS, SEALS, ESCAPE, COVEIRO, TUNNEL, COMPLETE }

const TITLES := ["Colete as chaves da tumba", "Encontre o ser desconhecido", "Ache uma saída", "Enfrente o Coveiro", "Chegue ao Túnel 6"]
const CITY_TUNNEL := 6
const APPROACH_TUNNELS := [3650.0, 9860.0, 16600.0]
const KEY_HINTS := ["", "Reúna a horda para tombar o avião", "Reúna a horda para tombar o tanque"]
const JUMP_HINTS := ["Salte entre as bombas", "Alcance a chave sobre o buraco", "Segure o salto sobre os espinhos"]
const LOW_SEAL_HINTS := ["Cruze o buraco e toque o selo", "Passe por baixo da bomba", "Pule a armadilha e toque o selo"]
const KEY_COUNT := 3
const ALL_FOUND := (1 << KEY_COUNT) - 1
const KEY_SPACING := Vector2(19.0, 27.0)
const SEAL_SPACING := Vector2(14.0, 21.0)
const RETRY_SPACING := Vector2(12.0, 18.0)
const ESCAPE_SECONDS := 180.0
const FINAL_STRETCH := 30.0
const ESCAPE_RECRUITS := [42.0, 113.0]
const KEY_SIZE := 53.0
const LOCK_RADIUS := 49.0
const LOCK_TIME := 0.72
const SEAL_PAD := 4.0
const HIGH_SEAL := Vector2(244.0, 180.0)
const LOW_SEAL := Vector2(173.0, 114.0)
const HIGH_SOCKET := Vector2(0.506, 0.321)
const LOW_SOCKET := Vector2(0.510, 0.479)
const TOMB_TRIGGER_DISTANCE := 190.0
const EXIT_CROSS_DISTANCE := 62.0

var act := -1
var found := 0
var count: int:
	get: return count_found(found)
var won := false
var scene_target: Dictionary = {}
var target_index := -1
var target_layout := -1
var next_room := 0.0
var end_room := 0.0
var next_chance_at := 0.0
var wave := 0
var last_wave := -1
var relief := 0
var final_stretch := false
var retry_until := 0.0
var reward_at := -INF
var reward_origin := Vector2.ZERO
var reward_key := -1
var rng := RandomNumberGenerator.new()

static func progress(raw: Variant) -> int:
	if (raw is int or raw is float) and is_finite(float(raw)):
		return clampi(int(raw), Act.KEYS, Act.COMPLETE)
	return Act.KEYS

static func seal_mask(raw: Variant) -> int:
	if (raw is int or raw is float) and is_finite(float(raw)):
		return clampi(int(raw), 0, ALL_FOUND)
	return 0

static func count_found(mask: int) -> int:
	var total := 0
	for i in range(KEY_COUNT):
		if (mask & (1 << i)) != 0:
			total += 1
	return total

func has_found(index: int) -> bool:
	return (found & (1 << index)) != 0

func reset(index: int, saved_seals: int = 0, saved_keys := false) -> void:
	act = index if index >= Act.KEYS and index <= Act.TUNNEL else -1
	found = seal_mask(saved_seals) if act == Act.SEALS else 0
	if act == Act.KEYS and saved_keys:
		found = ALL_FOUND
	won = false
	scene_target = {}
	target_index = -1
	target_layout = -1
	next_room = 0.0
	end_room = 0.0
	next_chance_at = 0.0
	wave = 0
	last_wave = -1
	relief = 0
	final_stretch = false
	retry_until = 0.0
	reward_at = -INF
	reward_origin = Vector2.ZERO
	reward_key = -1

func active() -> bool:
	return act >= 0

func heading_to_tomb() -> bool:
	return act in [Act.KEYS, Act.SEALS] and found == ALL_FOUND

func sectors() -> Array[int]:
	match act:
		Act.KEYS:
			if heading_to_tomb():
				return [Course.CRYPTS, Course.OSSUARY, Course.HILL, 0, Course.CHAPEL]
		Act.SEALS:
			if count >= 2:
				return [Course.CHAPEL, Course.OSSUARY, Course.HILL, 0, Course.CRYPTS]
			return [Course.CRYPTS, Course.CHAPEL, Course.OSSUARY, Course.HILL, 0]
		Act.ESCAPE: return [Course.OSSUARY, Course.CRYPTS, Course.CHAPEL, Course.HILL, 0]
		Act.COVEIRO, Act.TUNNEL: return [Course.HILL, 0, Course.CHAPEL, Course.OSSUARY, Course.CRYPTS]
	return [0, Course.CHAPEL, Course.CRYPTS, Course.OSSUARY, Course.HILL]

func begin(run) -> void:
	rng.seed = run.run_seed ^ 543231
	# The main runner still owns movement, collision and tunnel cadence.
	run.next_segment = 99999
	run.terrain.generated_to = INF
	run.terrain.segments[0].end = INF
	if act == Act.COVEIRO:
		run.tunnels.clear()
		run.bird_route_blocked = true
		return
	if act == Act.TUNNEL:
		begin_tunnel_road(run)
		return
	next_room = run.ANCHOR + rng.randf_range(1120.0, 1510.0)
	if act in [Act.KEYS, Act.SEALS] and found != ALL_FOUND:
		choose_target()
		next_chance_at = rng.randf_range(9.0, 16.0)

func begin_tunnel_road(run) -> void:
	var first := CITY_TUNNEL - APPROACH_TUNNELS.size() + 1
	var sector: int = run.cemetery.sector
	var start: float = run.cemetery.sector_start
	var destinations := [Course.CHAPEL if sector != Course.CHAPEL else 0, Course.HILL, Course.HILL]
	run.tunnels.clear()
	run.entered_tunnels = first - 1
	run.completed_tunnels = first - 1
	run.last_tunnel = first - 1
	run.bird_route_blocked = true
	for index in APPROACH_TUNNELS.size():
		var entry := float(run.world_px) + float(APPROACH_TUNNELS[index])
		run.schedule_tunnel(first + index, entry)
		var tunnel: Dictionary = run.tunnels[-1]
		tunnel.cemetery_start = start
		tunnel.cemetery_from = sector
		sector = destinations[index]
		tunnel.cemetery_to = sector
		start = entry + float(tunnel.length)
	next_room = float(run.world_px) + run.ANCHOR + 1380.0

func outside_tunnels(run, start: float, width: float) -> float:
	run.ensure_tunnels(start + width + 6200.0)
	for tunnel: Dictionary in run.tunnels:
		var entry: float = float(tunnel.entry) + run.ANCHOR - 570.0
		var exit: float = float(tunnel.entry) + float(tunnel.length) + run.ANCHOR + 890.0
		if start < exit and start + width > entry:
			start = exit
	return start

func sector_at(run, at: float) -> int:
	var player_distance: float = at - run.ANCHOR
	var sector := int(run.cemetery.sector)
	for tunnel: Dictionary in run.tunnels:
		var entry := float(tunnel.entry)
		if player_distance < entry:
			return int(tunnel.cemetery_from)
		if player_distance < entry + float(tunnel.length):
			return -1
		sector = int(tunnel.cemetery_to)
	return sector

func room_start(run, width: float) -> float:
	var visible_edge: float = maxf(run.view_right, run.ANCHOR + 900.0)
	var hidden: float = float(run.world_px) + visible_edge + 235.0
	return outside_tunnels(run, maxf(next_room, hidden), width)

func room_is_near(run, start: float) -> bool:
	return start - float(run.world_px) <= maxf(2100.0, float(run.view_right) + 820.0)

func spawn(run, kind: String, at: float, lift: float = 0.0, variant: int = 0, width: float = 70.0) -> Dictionary:
	var x := at - float(run.world_px)
	return run.add_entity(kind, x, run.ground_y(x) - lift, variant, width, true)

func air_bomb(run, at: float, lift: float = 171.0) -> void:
	spawn(run, "air_bomb", at, lift).vx = 0.0

static func seal_bounds(socket: Vector2, index: int) -> Rect2:
	var size := HIGH_SEAL if index == 1 else LOW_SEAL
	var anchor := HIGH_SOCKET if index == 1 else LOW_SOCKET
	return Rect2(socket - size * anchor, size)

static func vehicle_center(v: Dictionary, angle: float) -> Vector2:
	var height := float(v.height)
	var width := float(v.width)
	var wheel := Vector2(width * (0.25 if angle >= 0.0 else -0.30), height * 0.48)
	var lift := maxf(0.0, wheel.rotated(angle).y - wheel.y)
	return Vector2(v.x, float(v.y) - height * 0.5 - lift)

static func vehicle_key_anchor(v: Dictionary) -> Vector2:
	var angle := float(v.tilt)
	return vehicle_center(v, angle) + Vector2(float(v.width) * 0.12, -float(v.height) * 0.095).rotated(angle)

func choose_target() -> void:
	var missing: Array[int] = []
	for i in range(KEY_COUNT):
		if not has_found(i):
			missing.append(i)
	target_index = missing[rng.randi_range(0, missing.size() - 1)]
	target_layout = rng.randi_range(0, 2)

func reroll(previous: int, range_size: int) -> int:
	if previous < 0 or previous >= range_size:
		return rng.randi_range(0, range_size - 1)
	return (previous + rng.randi_range(1, range_size - 1)) % range_size

func place_goal(run, pace: float) -> bool:
	if act == Act.KEYS and target_index > 0:
		return place_vehicle_goal(run, pace)
	var length := pace * 3.0
	var at := room_start(run, length)
	if not room_is_near(run, at):
		return false
	var lip := at + pace * 0.29
	if act == Act.KEYS:
		var key_x := lip + pace * 0.39
		var lift := 244.0
		match target_layout:
			0:
				spawn(run, "bomb", lip)
				spawn(run, "bomb", lip + pace * 0.79)
			1:
				spawn(run, "gap", lip, 0, 0, pace * 0.53)
				spawn(run, "spikes", lip + pace * 0.66)
				key_x = lip + pace * 0.29
				lift = 267.0
			2:
				spawn(run, "spikes", lip)
				spawn(run, "bomb", lip + pace * 0.73)
				lift = 257.0
		scene_target = spawn(run, "chapter_key", key_x, lift, target_index)
	else:
		var seal_x := lip + pace * 1.37
		if target_index == 1:
			match target_layout:
				0: spawn(run, "bomb", lip)
				1: spawn(run, "gap", lip, 0, 0, pace * 0.41)
				2: spawn(run, "spikes", lip)
			seal_x = lip + pace * 0.95
		else:
			match target_layout:
				0: spawn(run, "gap", lip, 0, 0, pace * 0.49)
				1: air_bomb(run, lip, 170.0)
				2:
					spawn(run, "bomb", lip)
					spawn(run, "spikes", lip + pace * 0.58)
		var lift := seal_bounds(Vector2.ZERO, target_index).end.y - SEAL_PAD
		scene_target = spawn(run, "chapter_seal", seal_x, lift, target_index, 250.0)
	end_room = float(scene_target.x) + float(run.world_px) + maxf(230.0, pace * 0.70)
	next_room = at + length
	return true

func place_vehicle_goal(run, pace: float) -> bool:
	var plane := target_index == 1
	var need := 4 if plane else 8
	var recruits := maxi(2, need + 1 - run.active_count())
	var spacing := float([150.0, 177.0, 199.0][target_layout])
	var vehicle_kind := "plane" if plane else "tank"
	var half_width := float(MonsterCatalog.VEHICLES[vehicle_kind].width) * HordeBalance.VEHICLE_SCALE * 0.5
	var first := pace * (0.33 if target_layout == 0 else 1.80)
	var approach := first + float(recruits - 1) * spacing + half_width + pace * (1.56 + 0.17 * target_layout)
	var length := approach + half_width + pace * 0.98 + 150.0
	var at := room_start(run, length)
	if not room_is_near(run, at):
		return false
	match target_layout:
		1: spawn(run, "gap", at + pace * 0.25, 0, 0, pace * 0.34)
		2: air_bomb(run, at + pace * 0.38)
	for i in range(recruits):
		var person := spawn(run, "civilian", at + first + spacing * i, 0.0, rng.randi_range(0, 2))
		person.speaker = false
	var x: float = at + approach - run.world_px
	scene_target = run.add_entity(vehicle_kind, x, run.ground_y(x), 0, 70.0, false, 6 if plane else 2)
	scene_target.chapter_key_index = target_index
	scene_target.required_count = need
	end_room = at + approach + half_width + 195.0
	next_room = at + length
	return true

func place_tomb(run) -> bool:
	var length := 1340.0
	var at := room_start(run, length)
	if not room_is_near(run, at) or sector_at(run, at) != Course.OSSUARY:
		return false
	scene_target = spawn(run, "chapter_tomb", at + 160.0, 0.0, 0, 290.0)
	return true

func remaining(elapsed: float) -> float:
	return maxf(0.0, ESCAPE_SECONDS - elapsed)

func objective_hint(elapsed: float) -> String:
	if elapsed < retry_until:
		return "O desafio reaparece mais à frente"
	if heading_to_tomb():
		return "A tumba está à frente" if scene_target.get("kind", "") == "chapter_tomb" else "Siga pelos túneis até a Galeria"
	if act == Act.KEYS:
		if scene_target.is_empty():
			return "Avance até a próxima chave"
		return JUMP_HINTS[target_layout] if target_index == 0 else KEY_HINTS[target_index]
	if scene_target.is_empty():
		return "Procure os selos pelos trechos do cemitério"
	return "Salte até o selo elevado" if target_index == 1 else LOW_SEAL_HINTS[target_layout]

func step(run) -> void:
	if not active() or run.dead or won or act == Act.COVEIRO:
		return
	var leader: int = run.leader_index()
	if leader < 0:
		return
	var lead: Dictionary = run.members[leader]
	var pace := HordeDirector.stage_speed(run.tunnel_number())
	if act == Act.ESCAPE:
		step_escape(run, lead, pace)
		return
	if act == Act.TUNNEL:
		if run.completed_tunnels >= CITY_TUNNEL:
			won = true
			run.finish()
		elif not run.inside_tunnel() and run.world_px + 2350.0 < float(run.tunnels[-1].entry):
			extend_path(run, pace, false)
		return
	if not scene_target.is_empty():
		if scene_target.kind == "chapter_tomb":
			step_tomb(run, lead)
			return
		step_goal(run, lead)
	if heading_to_tomb() and scene_target.is_empty():
		if int(run.cemetery.sector) == Course.OSSUARY and not run.inside_tunnel() and place_tomb(run):
			return
	elif scene_target.is_empty() and float(run.elapsed) >= next_chance_at:
		if place_goal(run, pace):
			return
	extend_path(run, pace, false)

func step_goal(run, lead: Dictionary) -> void:
	var goal := scene_target
	if goal.has("engaged_at"):
		if float(run.elapsed) - float(goal.engaged_at) >= LOCK_TIME:
			goal.collected = true
			goal.activated_at = float(run.elapsed)
			run.events.append({"type": "chapter_seal_open", "x": goal.x, "y": goal.y, "index": target_index, "count": count})
			next_goal(run, SEAL_SPACING)
		return
	var vehicle := goal.has("chapter_key_index")
	if not vehicle and run.leader_touches(goal, LOCK_RADIUS if act == Act.SEALS else KEY_SIZE):
		if act == Act.SEALS:
			found |= 1 << target_index
			goal.engaged_at = float(run.elapsed)
			run.events.append({"type": "chapter_lock_start", "x": goal.x, "y": goal.y, "seal_mask": found})
		else:
			collect_key(run, Vector2(goal.x, goal.y))
	elif float(run.world_px) + run.ANCHOR >= end_room:
		retry_until = float(run.elapsed) + 3.0
		next_chance_at = float(run.elapsed) + rng.randf_range(RETRY_SPACING.x, RETRY_SPACING.y)
		goal.taken = true
		scene_target = {}
		target_layout = reroll(target_layout, 3)

func vehicle_flipped(run, vehicle: Dictionary) -> void:
	if act != Act.KEYS or scene_target.is_empty() or vehicle.id != scene_target.id:
		return
	if not vehicle.taken or int(vehicle.get("chapter_key_index", -1)) != target_index:
		return
	collect_key(run, vehicle_key_anchor(vehicle))

func collect_key(run, source: Vector2) -> void:
	var goal := scene_target
	goal.taken = true
	found |= 1 << target_index
	reward_key = target_index
	reward_at = float(run.elapsed)
	reward_origin = source + Vector2(run.world_px, 0.0)
	run.events.append({"type": "chapter_key_found", "x": source.x, "y": source.y, "index": target_index,
		"vehicle": str(goal.kind) if goal.has("chapter_key_index") else ""})
	next_goal(run, KEY_SPACING)

func next_goal(run, spacing: Vector2) -> void:
	scene_target = {}
	if found != ALL_FOUND:
		choose_target()
		next_chance_at = float(run.elapsed) + rng.randf_range(spacing.x, spacing.y)

func step_tomb(run, lead: Dictionary) -> void:
	if int(run.cemetery.sector) != Course.OSSUARY or run.inside_tunnel():
		return
	var gap := float(scene_target.x) - float(lead.x)
	if gap > TOMB_TRIGGER_DISTANCE:
		return
	won = true
	var event := "chapter_keys_at_tomb" if act == Act.KEYS else "chapter_rescue_ready"
	run.events.append({"type": event, "x": scene_target.x, "y": scene_target.y})
	run.finish()

func step_escape(run, lead: Dictionary, pace: float) -> void:
	if not scene_target.is_empty():
		if float(lead.x) >= float(scene_target.x) + EXIT_CROSS_DISTANCE:
			won = true
			run.events.append({"type": "chapter_escaped", "x": scene_target.x, "y": float(scene_target.y) - 80.0})
			run.finish()
		return
	var left := remaining(float(run.elapsed))
	if left <= 0.0:
		var at := room_start(run, 780.0) + 260.0
		if sector_at(run, at) not in [0, Course.CHAPEL, Course.HILL]:
			return
		scene_target = spawn(run, "chapter_exit", at, 0.0, 0, 420.0)
		run.events.append({"type": "chapter_gate_ready", "x": scene_target.x, "y": float(scene_target.y) - 125.0})
		return
	if left <= FINAL_STRETCH and not final_stretch:
		final_stretch = true
		run.events.append({"type": "chapter_final_stretch"})
	if left > 7.5:
		extend_path(run, pace, true)

func extend_path(run, pace: float, escape: bool) -> void:
	if not room_is_near(run, next_room):
		return
	var duration := rng.randf_range(4.5, 5.6)
	if escape:
		duration = rng.randf_range(3.2, 3.7) if not final_stretch else rng.randf_range(3.05, 3.36)
	elif act == Act.TUNNEL:
		duration = rng.randf_range(3.0, 3.40)
	var length := pace * duration
	var at := room_start(run, length)
	if not room_is_near(run, at):
		next_room = at
		return
	var pattern := reroll(last_wave, 6 if escape else 3)
	if escape:
		escape_wave(run, at, pace, pattern)
		# A little breathing room on only two bends in the entire escape.
		if relief < ESCAPE_RECRUITS.size() and float(run.elapsed) >= float(ESCAPE_RECRUITS[relief]):
			spawn(run, "civilian", at + pace * 2.62, 0.0, relief)
			relief += 1
	else:
		match pattern:
			0:
				spawn(run, "bomb", at + pace * 0.46)
				if act == Act.TUNNEL:
					spawn(run, "spikes", at + pace * 1.95)
			1: spawn(run, "gap", at + pace * 0.40, 0, 0, pace * 0.42)
			2:
				air_bomb(run, at + pace * 0.37)
				spawn(run, "spikes", at + pace * 1.42)
		if wave % 4 == 2 and run.active_count() < 5:
			spawn(run, "civilian", at + pace * 2.9, 0.0, rng.randi_range(0, 2))
	last_wave = pattern
	next_room = at + length
	wave += 1

func escape_wave(run, at: float, pace: float, pattern: int) -> void:
	var gap_width := pace * (0.52 if final_stretch else 0.47)
	match pattern:
		0:
			spawn(run, "bomb", at + pace * 0.34)
			spawn(run, "bomb", at + pace * 0.96)
			air_bomb(run, at + pace * 1.96, 179.0)
		1:
			spawn(run, "spikes", at + pace * 0.28)
			spawn(run, "gap", at + pace * 0.61, 0, 0, gap_width)
		2:
			air_bomb(run, at + pace * 0.26)
			spawn(run, "gap", at + pace * 1.34, 0, 0, gap_width)
			spawn(run, "spikes", at + pace * 1.99)
		3:
			spawn(run, "gap", at + pace * 0.25, 0, 0, gap_width * 0.82)
			spawn(run, "gap", at + pace * 1.98, 0, 0, gap_width * 0.87)
		4:
			spawn(run, "bomb", at + pace * 0.31)
			spawn(run, "bomb", at + pace * 0.64)
			spawn(run, "bomb", at + pace * 1.08)
		5:
			air_bomb(run, at + pace * 0.25, 166.0)
			spawn(run, "spikes", at + pace * 1.33)
			spawn(run, "bomb", at + pace * 1.89)
