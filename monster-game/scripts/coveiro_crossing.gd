extends RefCounted

const ART := "historia/coveiro-movimento/tampa-da-vala"
const LENGTH := 2425.0
const APPROACH := 1200.0
const BREAK_DISTANCE := 630.0
const THROW_DISTANCE := 350.0
const FLIGHT_TIME := 0.54
const STEP_BOUNCE := 0.22
const FIRST_ROOF_ID := 1000000
const PLATFORMS: Array[Vector3] = [
	Vector3(210, 176, 28), Vector3(483, 162, 64), Vector3(768, 188, 20), Vector3(1046, 170, 53),
	Vector3(1330, 160, 84), Vector3(1618, 184, 41), Vector3(1900, 172, 70), Vector3(2192, 205, 24),
]
const DECOY_LAYOUTS := [
	[Vector3(1, -105, 126), Vector3(3, 108, 137), Vector3(6, -111, 126)],
	[Vector3(2, 106, 122), Vector3(5, -112, 139), Vector3(7, 108, 132)],
]

class Lid:
	var index: int
	var center: float
	var width: float
	var height: float
	var from := Vector2.ZERO
	var thrown_at := INF
	var stepped_at := -INF
	var fading_at := INF
	var locked := false

	func _init(order: int, start: float, bank_y: float, layout: Vector3) -> void:
		index = order
		center = start + layout.x
		width = layout.y
		height = bank_y - layout.z

	func deck_y(clock: float) -> float:
		var step_age := clock - stepped_at
		var kick := sin(clampf(step_age / STEP_BOUNCE, 0.0, 1.0) * PI) * 3.4
		return height + 2.1 * sin(clock * 4.2 + index * 1.7) + kick

var left := INF
var right := INF
var bank_y := HordeRun.FLOOR
var opened_at := INF
var cleared_at := INF
var lids: Array[Lid] = []
var decoys: Array[Lid] = []
var next_lid := 0
var atlas: Texture2D
var _warned := false
var _member_lids: Dictionary = {}

func load_art(art) -> bool:
	atlas = art.landscape(ART)
	return atlas != null and atlas.get_size() == Vector2(720, 76)

func plan(run, decoy_layout := -1) -> void:
	left = float(run.world_px) + HordeRun.ANCHOR + APPROACH
	right = left + LENGTH
	bank_y = run.ground_y(left - float(run.world_px))
	opened_at = INF
	cleared_at = INF
	_warned = false
	next_lid = 0
	_member_lids.clear()
	lids.clear()
	decoys.clear()
	for index in PLATFORMS.size():
		lids.append(Lid.new(index, left, bank_y, PLATFORMS[index]))
	if decoy_layout >= 0:
		for location: Vector3 in DECOY_LAYOUTS[decoy_layout % DECOY_LAYOUTS.size()]:
			var plate := lids[int(location.x)]
			var layout := Vector3(plate.center - left + location.y, plate.width * 0.85, location.z)
			decoys.append(Lid.new(plate.index, left, bank_y, layout))

func over_pit(world_x: float) -> bool:
	return opened_at != INF and world_x > left and world_x < right

func support_at(world_x: float, feet: float, clock: float, fallback: Dictionary) -> Dictionary:
	if not over_pit(world_x):
		return fallback
	for lid in lids:
		if clock < lid.thrown_at + FLIGHT_TIME or clock >= lid.fading_at:
			continue
		if absf(world_x - lid.center) > lid.width * 0.5 - 6.0:
			continue
		var deck := lid.deck_y(clock)
		if feet <= deck + 12.0:
			return {"y": deck, "solid": true, "roof": FIRST_ROOF_ID + lid.index}
	return fallback

func throw_frame(run) -> int:
	var clock: float = run.elapsed
	if next_lid > 0:
		var age := clock - lids[next_lid - 1].thrown_at
		if age < 0.13:
			return 2
		if age < 0.27:
			return 3
	if next_lid >= lids.size():
		return -1
	var remaining := lids[next_lid].center - float(run.world_px) - HordeRun.ANCHOR - THROW_DISTANCE
	if remaining <= 0.0:
		return 2
	if remaining < 62.0:
		return 1
	return 0 if remaining < 123.0 else -1

func advance(game, coveiro) -> void:
	var run = game.runner
	var clock: float = run.elapsed
	var track: float = run.world_px
	var front: float = track + run.ANCHOR
	if not _warned and front >= left - 860.0:
		_warned = true
		game.sound.play("power_warning", -19)
	if opened_at == INF and front >= left - BREAK_DISTANCE:
		opened_at = clock
		game.shake = maxf(game.shake, 5.0)
		game.sound.play("glass_break", -15)
		game.sound.play("heavy_land", -20)
		game.effects.dust(Vector2(left - track, bank_y), 12, 1.15)
	if next_lid < lids.size() and lids[next_lid].center - front <= THROW_DISTANCE:
		var lid := lids[next_lid]
		var spade: Vector2 = coveiro.throw_point()
		lid.from = spade + Vector2(track, 0)
		lid.thrown_at = clock
		for decoy in decoys:
			if decoy.index == lid.index:
				decoy.from = lid.from
				decoy.thrown_at = clock + 0.046
		next_lid += 1
		game.effects.spark(spade, Color("f9d1ff"), 9)
		game.sound.play("creeper_wing", -16)
		game.sound.play("metal_push", -24)
	for lid in lids:
		if not lid.locked and clock >= lid.thrown_at + FLIGHT_TIME:
			lid.locked = true
			game.effects.spark(Vector2(lid.center - track, lid.deck_y(clock)), Color("9ff1e6"), 8)
			game.sound.play("soul_capture", -23)
	for decoy in decoys:
		var age := clock - decoy.thrown_at
		if decoy.fading_at == INF and age >= FLIGHT_TIME + 0.17 and (decoy.center - front < 158.0 or age > 1.22):
			decoy.fading_at = clock
			game.effects.spark(Vector2(decoy.center - track, decoy.deck_y(clock)), Color("c3a2fd"), 7)
	var rear := INF
	for member: Dictionary in run.members:
		if member.falling:
			continue
		rear = minf(rear, track + float(member.x))
		var index := int(member.roof_id) - FIRST_ROOF_ID
		var on_lid := index >= 0 and index < lids.size() and is_zero_approx(float(member.vy))
		on_lid = on_lid and absf(float(member.y) - lids[index].deck_y(clock)) < 1.0
		var previous := int(_member_lids.get(member.id, -1))
		if on_lid and previous != index:
			if clock - lids[index].stepped_at >= STEP_BOUNCE:
				lids[index].stepped_at = clock
			game.effects.spark(Vector2(member.x, member.y + 2.0), Color("ffe3ab"), 5)
		_member_lids[member.id] = index if on_lid else -1
	if rear == INF:
		return
	for lid in lids:
		if lid.locked and lid.fading_at == INF and rear > lid.center + lid.width * 0.5 + 46.0:
			lid.fading_at = clock
	if cleared_at == INF and rear > right + 12.0:
		cleared_at = clock
		game.sound.play("perfect", -19)
