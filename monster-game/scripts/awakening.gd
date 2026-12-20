extends RefCounted
## Ghosts contribute through the shockwaves. Only the living horde occupies the formation.

const PICKUP := "awakening"
const CHANCE := 0.07
const SECONDS := 10.0
const SEAL_BREAK_PROGRESS := 0.34
const FIRST_ATTACK := 0.48
const FADE_SECONDS := 0.85
const BASE_REACH := 305.0
const LANDING_REACH := 665.0
const CHAIN_REACH := 365.0
const CHAIN_LENGTH := 3
const BREAKABLES := ["bomb", "crate", "spikes"]

var left := 0.0
var duration := SECONDS
var age := 0.0
var fading := 0.0
var spawn_world := 0.0
var seal_world := Vector2.ZERO
var armed := false
var next_wave_at := 0.0
var last_cast_age := -100.0
var warning := 4
var flipped := 0
var waves: Array[Dictionary] = []
var bursts: Array[Dictionary] = []

func active() -> bool:
	return left > 0.0

func visible() -> bool:
	return active() or fading > 0.0 or not bursts.is_empty()

func reset() -> void:
	left = 0.0
	age = 0.0
	fading = 0.0
	seal_world = Vector2.ZERO
	armed = false
	last_cast_age = -100.0
	waves.clear()
	bursts.clear()

func prepare(run, point: Vector2) -> void:
	reset()
	var leader: Dictionary = run.members[run.leader_index()]
	spawn_world = run.world_px + float(leader.x)
	seal_world = point + Vector2(run.world_px, 0.0)
	run.events.append({"type": "awakening_start", "x": point.x, "y": point.y})

func activate(run) -> void:
	duration = run.bird.timed_bonus_duration(SECONDS, run)
	left = duration
	warning = 4
	flipped = 0
	armed = true
	next_wave_at = 0.0

func end(run) -> void:
	left = 0.0
	armed = false
	waves.clear()
	fading = FADE_SECONDS
	run.bird.bonus_ended()
	run.events.append({"type": "awakening_end"})

func tick(run, dt: float) -> void:
	if not visible():
		return
	age += dt
	fading = maxf(0.0, fading - dt)
	while not bursts.is_empty() and age - float(bursts[0].age) >= 0.82:
		bursts.pop_front()
	if not active():
		return
	left = maxf(0.0, left - dt)
	if left <= 0.0 or run.sky.active or run.sewer.active or run.space.active:
		end(run)
		return
	var seconds := ceili(left)
	if seconds < warning:
		warning = seconds
		run.events.append({"type": "power_warning"})

func launch(run, x: float, leaping: bool) -> void:
	if not active() or age < next_wave_at or run.inside_tunnel() or not run.has_floor(x):
		return
	var origin: float = run.world_px + x
	waves.append({"from": origin, "front": origin, "limit": origin + (LANDING_REACH if leaping else BASE_REACH),
		"hits": 0, "strong": leaping, "born": age})
	last_cast_age = age
	if leaping:
		burst(run, x, true)
		run.events.append({"type": "awakening_land", "x": x, "y": run.ground_y(x)})
	next_wave_at = age + 0.40
	armed = false

func burst(run, x: float, strong: bool, vehicle_width := 0.0) -> void:
	bursts.append({"x": run.world_px + x, "y": run.ground_y(x), "age": age,
		"strong": strong, "vehicle_width": vehicle_width})

func advance_waves(run, dt: float) -> void:
	if not active():
		return
	if run.inside_tunnel():
		waves.clear()
		return
	var lead: int = run.leader_index()
	if lead < 0:
		return
	var member: Dictionary = run.members[lead]
	var x := float(member.x)
	if absf(float(member.y) - float(run.ground_y(x))) < 9.0 and run.has_floor(x):
		if armed and age >= FIRST_ATTACK:
			launch(run, x, false)
		elif waves.is_empty() and age >= next_wave_at and threat_near(run, x):
			launch(run, x, false)
	for i in range(waves.size() - 1, -1, -1):
		var wave := waves[i]
		var from := float(wave.front)
		var to := minf(float(wave.limit), from + maxf(1090.0, float(run.speed) * 2.55) * dt)
		var bank := ground_edge(run, from, to)
		sweep(run, wave, from, bank, dt)
		wave.front = bank
		if bank < to or bank >= float(wave.limit):
			waves.remove_at(i)

func threat_near(run, x: float) -> bool:
	var reach := x + 135.0 + float(run.speed) * 0.13
	for e in run.entities:
		if not e.taken and (MonsterCatalog.VEHICLES.has(e.kind) or e.kind in BREAKABLES):
			var edge := float(e.x) - float(e.width) * 0.5
			if edge <= reach and float(e.x) + float(e.width) * 0.5 >= x:
				return true
	return false

func ground_edge(run, from: float, to: float) -> float:
	var end := to
	if float(run.terrain.floor_at(to)) < float(run.terrain.floor_at(from - 0.01)) - 12.0:
		for segment in run.terrain.segments:
			if float(segment.start) >= from:
				end = minf(end, float(segment.start))
				break
	for e in run.entities:
		if e.taken or (e.kind != "gap" and not (e.kind == "collapse" and e.get("collapsed", false))):
			continue
		var edge: float = run.world_px + float(e.x)
		if edge + float(e.width) > from and edge <= end:
			end = maxf(from, minf(end, edge))
	return end

func sweep(run, wave: Dictionary, from: float, to: float, dt: float) -> void:
	if to <= from:
		return
	for e in run.entities:
		if e.taken or (not MonsterCatalog.VEHICLES.has(e.kind) and e.kind not in BREAKABLES):
			continue
		var edge: float = run.world_px + float(e.x) - float(e.width) * 0.5
		var previous := edge - float(e.vx) * dt
		if minf(edge, previous) > to or maxf(edge, previous) < from - 14.0:
			continue
		if MonsterCatalog.VEHICLES.has(e.kind):
			run.flip_vehicle(e, true)
			flipped += 1
			wave.hits += 1
			if int(wave.hits) < CHAIN_LENGTH:
				wave.limit = maxf(float(wave.limit), edge + float(e.width) + CHAIN_REACH)
			burst(run, edge - run.world_px, bool(wave.strong), float(e.width))
			run.events.append({"type": "awakening_hit", "x": edge - run.world_px, "y": e.y})
		else:
			e.taken = true
			if e.kind == "bomb":
				run.mission_stats.bombs_broken = int(run.mission_stats.get("bombs_broken", 0)) + 1
			burst(run, edge - run.world_px, false)
			run.events.append({"type": "smash", "object": e.kind, "x": e.x, "y": e.y - 28.0})
