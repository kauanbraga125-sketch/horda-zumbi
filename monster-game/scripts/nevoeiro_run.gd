extends HordeRun

const Recrutas = preload("nevoeiro_recrutas.gd")
const CONVERSION_SECONDS := .54

var bridge_open := false
var bridge_lift := 0.0
var break_from := 0.0
var break_to := 0.0
var fog_monsters: Array[Dictionary] = []
var fog_captures: Array[Dictionary] = []
var fog_joins: Array[Dictionary] = []


func start(upgrades: Dictionary, seed_value: int = 0, skin: int = 0, areas: Array = [0, 1],
		collection: Array = [0], powers: Array = [3], power_upgrades: Dictionary = {}, starting_area: int = 0, chapter: Dictionary = {}) -> void:
	bridge_open = false
	bridge_lift = 0.0
	fog_monsters.clear()
	fog_captures.clear()
	fog_joins.clear()
	super.start(upgrades, seed_value, skin, areas, collection, powers, power_upgrades, starting_area, chapter)


func open_bridge(direction: int, leader_x: float, gap: float) -> void:
	var pace := maxf(speed, 280.0)
	var lead_world: float = world_px + leader_x
	break_from = lead_world + pace * 4.84
	break_to = break_from + gap
	for member in members:
		if not member.falling:
			var floor_y := super.ground_y(float(member.x))
			member.y += FLOOR - floor_y
			member.surface_y = FLOOR
	var home := Recrutas.Tipo.CASCO if direction < 0 else Recrutas.Tipo.CAPUZ
	var airborne := Recrutas.Tipo.COSTELAS if direction < 0 else Recrutas.Tipo.OLHOS
	var crawler := Recrutas.Tipo.MAO if direction < 0 else Recrutas.Tipo.MANDIBULA
	fog_monsters.assign([
		{"world_x": lead_world + pace * 3.10, "species": home, "taken": false},
		{"world_x": break_from + gap * .41, "species": airborne, "taken": false},
		{"world_x": break_to + pace * 1.96, "species": crawler, "taken": false},
	])
	fog_joins.clear()
	bridge_open = true


func close_bridge() -> void:
	if not bridge_open:
		return
	var deck := FLOOR - bridge_lift
	bridge_open = false
	bridge_lift = 0.0
	for member in members:
		if member.falling:
			continue
		var x: float = member.x
		var height := maxf(0.0, deck - float(member.y))
		var floor_y := super.ground_y(x)
		member.y = floor_y - height
		member.surface_y = floor_y
		if not super.has_floor(x):
			member.y = minf(float(member.y), floor_y - 65.0)
			member.glide_left = maxf(float(member.glide_left), .58)
	fog_monsters.clear()


func advance(dt: float, jump_held: bool = false) -> void:
	var previous_world := float(world_px)
	super.advance(dt, jump_held)
	if dead:
		fog_captures.clear()
		return
	if sky.active or space.active or sewer.active:
		return
	if world_px <= previous_world or bird.rescue_pending() or active_count() == 0:
		return
	if bridge_open:
		check_fog_contacts(float(world_px) - previous_world)
	finish_fog_captures()


func fog_monster_position(monster: Dictionary) -> Vector2:
	var species := int(monster.species)
	var rhythm := float(elapsed) * 5.0 + float(monster.world_x) * .007
	var x := float(monster.world_x) - float(world_px)
	if Recrutas.voa(species):
		x += 9.0 * sin(rhythm * .56)
		return Vector2(x, ground_y(x) - 169.0 + 12.0 * sin(rhythm))
	if species >= Recrutas.Tipo.MAO:
		x += 34.0 * sin(rhythm * .35)
	return Vector2(x, ground_y(x))


func check_fog_contacts(scroll_step: float) -> void:
	for monster in fog_monsters:
		if monster.taken:
			continue
		var point := fog_monster_position(monster)
		var flying := Recrutas.voa(int(monster.species))
		if point.x < view_left - 84.0 or point.x > view_right + 84.0:
			continue
		if not flying and not has_floor(point.x):
			continue
		for member in members:
			if member.falling:
				continue
			var height := ground_y(float(member.x)) - float(member.y)
			if flying and height < 64.0:
				continue
			var body_y := float(member.y) - (52.0 if flying else 0.0)
			if absf(body_y - point.y) > (51.0 if flying else 57.0):
				continue
			var member_x := float(member.x)
			if member_x < point.x - 49.0 or member_x > point.x + scroll_step + 49.0:
				continue
			monster.taken = true
			fog_captures.append({
				"world_x": float(world_px) + point.x,
				"height": ground_y(point.x) - point.y,
				"at": float(elapsed),
				"species": monster.species,
				"jump_height": height,
			})
			break


func fog_join_point() -> Vector2:
	var x := slot_x(members.size())
	return Vector2(x, ground_y(x))


func finish_fog_captures() -> void:
	for i in range(fog_captures.size() - 1, -1, -1):
		var capture := fog_captures[i]
		if float(elapsed) - float(capture.at) < CONVERSION_SECONDS:
			continue
		var slot := fog_join_point()
		if not has_floor(slot.x):
			continue
		# A recruit must not enter just before the horde's jump or in the gap.
		var leading: Dictionary = members[leader_index()]
		if (bridge_open and float(world_px) + float(leading.x) > break_from - 105.0
				and float(world_px) + slot.x <= break_to + 24.0):
			continue
		var new_id: int = next_member_id
		add_member(recruit_kind(), true, slot)
		fog_captures.remove_at(i)
		if next_member_id == new_id:
			continue
		var recruited: Dictionary = members.back()
		events.back().x = slot.x
		events.back().y = slot.y - 50.0
		fog_joins.append({
			"species": capture.species,
			"caught_at": capture.at,
			"jump_height": capture.jump_height,
			"member_id": new_id,
			"kind": int(recruited.kind),
			"at": float(elapsed),
		})


func ground_y(x: float) -> float:
	return FLOOR - bridge_lift if bridge_open else super.ground_y(x)


func has_floor(x: float) -> bool:
	if bridge_open:
		var absolute: float = world_px+x
		return absolute <= break_from or absolute >= break_to
	return super.has_floor(x)


func raise_bridge(height: float) -> void:
	var step := height-bridge_lift
	bridge_lift = height
	for member in members:
		if not member.falling:
			member.surface_y = float(member.get("surface_y", member.y)) - step
			member.y = float(member.y)-step
