extends "nevoeiro_run.gd"

var carbono
var borrowed_seconds := -1.0
var borrowed_kind := -1

func start(upgrades: Dictionary, seed_value: int = 0, skin: int = 0, areas: Array = [0, 1],
		collection: Array = [0], powers: Array = [3], power_upgrades: Dictionary = {}, starting_area: int = 0, chapter: Dictionary = {}) -> void:
	carbono = null
	borrowed_kind = -1
	borrowed_seconds = -1.0
	super.start(upgrades,seed_value,skin,areas,collection,powers,power_upgrades,starting_area,chapter)

func advance(dt: float, jump_held: bool = false) -> void:
	if is_instance_valid(carbono) and carbono.intercept_ritual(dt):
		return
	var speed_factor := 1.0
	if is_instance_valid(carbono):
		speed_factor = carbono.world_rate()
	super.advance(dt * speed_factor, jump_held)
	if is_instance_valid(carbono) and not dead:
		carbono.observe_course()

func vehicle_effort(entity: Dictionary) -> int:
	var effort := super.vehicle_effort(entity)
	if is_instance_valid(carbono) and carbono.apito_active() and bird.vehicle_multiplier() == 1:
		effort = floori(effort * 1.5)
	return effort

func activate_perk(kind: int) -> void:
	super.activate_perk(kind)
	if kind == borrowed_kind:
		perk_left = minf(perk_left, borrowed_seconds)
		borrowed_kind = -1
		borrowed_seconds = -1


func remove_member(index: int, cause: String) -> void:
	if is_instance_valid(carbono) and index >= 0 and index < members.size():
		carbono.before_loss(members[index])
	super.remove_member(index, cause)

func finish() -> void:
	if is_instance_valid(carbono) and carbono.ritual_pending():
		return
	super.finish()

func drain_events() -> Array[Dictionary]:
	var pending := super.drain_events()
	if is_instance_valid(carbono):
		for event in pending:
			carbono.observe_event(event)
	return pending
