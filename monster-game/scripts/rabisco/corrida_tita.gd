extends "res://scripts/special_bird_run.gd"

const Power = preload("tita_de_papel.gd")
const PICKUPS := ["crystal", "mask", "shield", "boost", "space_brain", "harvester", "spectral"]
var papel := Power.new()
var shell_step := false

func start(upgrades: Dictionary, seed_value: int = 0, skin: int = 0, areas: Array = [0, 1],
		collection: Array = [0], powers: Array = [3], power_upgrades: Dictionary = {}, starting_area: int = 0, chapter: Dictionary = {}) -> void:
	papel = Power.new()
	shell_step = false
	super.start(upgrades, seed_value, skin, areas, collection, powers, power_upgrades, starting_area, chapter)

func jump() -> void:
	if papel.wrap_active():
		papel.request_jump()
	else:
		super.jump()

func advance(dt: float, jump_held: bool = false) -> void:
	if dead:
		return
	if not papel.wrap_active():
		super.advance(dt, jump_held)
		if papel.phase != Power.Phase.REST:
			papel.tick(self, dt, jump_held)
		return

	var disabled: Array[Dictionary] = []
	var routes_blocked := bird_route_blocked
	bird_route_blocked = true
	shell_step = true
	for e in entities:
		if e.taken:
			continue
		if e.kind in PICKUPS or (papel.is_hazard(e) and float(e.x) < ANCHOR + 380.0):
			e.taken = true
			disabled.append(e)
	# Native simulation advances the street and the real horde. For this step,
	# riders have support from the shell and incoming hits resolve on its hull.
	for m in members:
		m.y = ground_y(float(m.x))
		m.vy = 0.0
		m.falling = false
	cached_active = -1
	super.advance(dt, false)
	for e in disabled:
		e.taken = false
	shell_step = false
	bird_route_blocked = routes_blocked
	if papel.phase == Power.Phase.FALL:
		for m in members:
			m.falling = true
		cached_active = -1
	papel.tick(self, dt, jump_held)

func has_floor(x: float) -> bool:
	return shell_step or super.has_floor(x)

func damage(index: int, cause: String = "impact") -> bool:
	return false if shell_step else super.damage(index, cause)

func power_eligible() -> bool:
	return not shell_step and super.power_eligible()
