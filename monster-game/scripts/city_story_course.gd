extends RefCounted

const RELAY := "city_relay"
const SIGN := "city_sign"
const TOUCH_RADIUS := 53.0
const ARRIVAL_TUNNEL := preload("res://scripts/cemetery_mission.gd").CITY_TUNNEL
const TOWER_TUNNELS := 3
const TOWER_EXIT := ARRIVAL_TUNNEL + TOWER_TUNNELS
const AVENUE := 1
const ROOFS := 2
const RadioCourse = preload("res://scripts/sinal.gd")
const STAGES := [
	{"name": "A Rua Sem Luz", "tower_route": true, "goal": "horde", "target": 5, "stages": [6, 6, 6],
		"objective": "Cruze 3 túneis com 5 na horda", "counter": "HORDA", "tint": Color("ffb887"), "exit": "AVENIDA",
		"brief": "Siga o sinal até a Torre do Relógio e termine a travessia com pelo menos cinco na horda.",
		"ending": "A ponte da ilha caiu. Lia está presa na torre. Sigam o cabo pela avenida até o Vigia."},
	{"name": "Avenida Travada", "avenue_run": true, "goal": "vehicles", "target": 2, "stages": [2, 4, 6],
		"objective": "Vire 2 veículos", "counter": "VEÍCULOS", "tint": Color("ff916f"), "exit": "TELHADOS",
		"brief": "Pule quando o Vigia avançar. Vire dois veículos e siga o cabo de Lia até a estação.",
		"ending": "Lia está na torre. Ligue três antenas nos telhados para rastrear quem usou a voz dela."},
	{"name": "Sinal nos Telhados", "telhados": true, "meters": RadioCourse.TOTAL, "goal": "city_signals", "target": 3, "stages": [3, 5, 7],
		"objective": "3 antenas e 5 na horda", "counter": "ANTENAS", "tint": Color("8cd4ff"), "exit": "SUBESTAÇÃO",
		"brief": "Rastreie a gravação. Ligue 3 antenas e termine com 5 na horda.",
		"ending": "As três antenas apontam para a subestação. O Vigia desliga o rádio. A voz continua."},
	{"name": "A Última Badalada", "badalada": true, "goal": "city_signals", "target": 2, "stages": [3, 5, 7],
		"objective": "Recupere 2 fusíveis", "counter": "FUSÍVEIS", "tint": Color("8bf3c1"), "exit": "SUBESTAÇÃO",
		"brief": "Cruze os três setores. Desligue o campo e pegue um fusível por volta.",
		"ending": "Lia está com o pai. A corrente do Vulto seguiu pelos cabos até a fábrica."},
]
const FINAL := 3

# Each value is a fraction of the open stretch between consecutive tunnel mouths.
const TOWER_ROAD := [
	[
		["civilian", 0.043, 2], ["civilian", 0.060, 1], ["coins", 0.077, 5, 46],
		["city_cargo", 0.122, 0], ["gap", 0.177, 146], ["coins", 0.220, 5, 51],
		["bomb", 0.264], ["car", 0.316, 2], ["civilian", 0.357, 0],
		["city_cargo", 0.412, 1], ["gap", 0.469, 165], ["coins", 0.514, 6, 50],
		["air_bomb", 0.549, 192], ["bomb", 0.600], ["gap", 0.654, 160],
		["coins", 0.706, 4, 48], ["car", 0.758, 1], ["crate", 0.825], ["coins", 0.893, 5, 50],
	],
	[
		["civilian", 0.056, 1], ["city_cargo", 0.101, 1], ["coins", 0.132, 5, 50],
		["gap", 0.172, 156], ["civilian", 0.214, 2], ["crate", 0.265],
		["city_cargo", 0.321, 3], ["coins", 0.366, 5, 53], ["car", 0.413, 1],
		["gap", 0.505, 180], ["civilian", 0.558, 1], ["air_bomb", 0.593, 204],
		["city_cargo", 0.649, 4], ["coins", 0.710, 6, 54], ["crate", 0.795],
		["gap", 0.859, 194], ["civilian", 0.910, 2], ["coins", 0.941, 5, 51],
	],
	[
		["civilian", 0.050, 0], ["car", 0.101, 1], ["bomb", 0.150], ["gap", 0.199, 168],
		["car", 0.250, 1], ["coins", 0.301, 6, 48], ["city_cargo", 0.358, 2],
		["gap", 0.425, 199], ["car", 0.487, 1], ["civilian", 0.534, 1],
		["city_cargo", 0.554, 5], ["city_cargo", 0.605, 6], ["city_cargo", 0.657, 7],
		["gap", 0.709, 205], ["coins", 0.750, 5, 50], ["car", 0.768, 1],
		["car", 0.801, 1], ["crate", 0.854], ["gap", 0.904, 179], ["coins", 0.952, 5, 50],
	],
]

# Positions are in meters from the start. The last value on each pickup is height above the road.
const ROUTES := [
	[],
	[], # A Avenida usa os intervalos normais de túnel em AvenuePursuit.
	[], # Sinal nos Telhados usa sinal.gd.
	[], # A subestação agenda voltas de três setores em circuito_torre.gd.
]

static func load_course(index: int, difficulty: int) -> Dictionary:
	var course: Dictionary = STAGES[index].duplicate()
	course.area = MonsterCatalog.CITY_AREA
	course.city_stage = index
	if index in [ROOFS,FINAL]: course.city_difficulty = difficulty
	course.stage = int(course.stages[difficulty])
	course.seed = 56956 + difficulty * 1717 + index * 561
	if index == FINAL:
		course.stage = ARRIVAL_TUNNEL
		course.meters = ceili(tower_finish(TOWER_TUNNELS * 2) / 30.0)
	if course.get("avenue_run", false):
		course.meters = floori(tower_finish() / 30.0)
		course.city_difficulty = difficulty
		course.stage = ARRIVAL_TUNNEL
	if course.get("tower_route", false):
		course.meters = floori(tower_finish() / 30.0)
		course.city_alley_after = 0
		course.city_avenue_after = 1
		course.city_difficulty = difficulty
	return course

static func tower_entries(count: int = TOWER_TUNNELS) -> Array[float]:
	var entries: Array[float] = []
	var previous_exit := 0.0
	for number in range(ARRIVAL_TUNNEL + 1, ARRIVAL_TUNNEL + count + 1):
		var entrance := previous_exit + HordeRun.tunnel_spacing(number)
		entries.append(entrance)
		previous_exit = entrance + HordeRun.tunnel_length(number)
	return entries

static func tower_finish(count: int = TOWER_TUNNELS) -> float:
	return tower_entries(count)[-1] + HordeRun.tunnel_length(ARRIVAL_TUNNEL + count)

static func x_at(meters: float) -> float:
	return HordeRun.ANCHOR + meters * 30.0

static func populate(run) -> void:
	var index := int(run.story_course.city_stage)
	run.next_segment = 99999
	run.next_pattern_world = INF
	run.bonus_director.next_window = INF
	if run.story_course.get("avenue_run", false):
		schedule_city_route(run)
		run.pursuit.setup(run)
		return
	if run.story_course.get("tower_route", false):
		populate_tower_road(run)
		return
	if index == FINAL:
		run.entered_tunnels = ARRIVAL_TUNNEL
		run.completed_tunnels = ARRIVAL_TUNNEL
		run.last_tunnel = ARRIVAL_TUNNEL
		run.bird_route_blocked=true
		run.terrain.generated_to=INF
		run.terrain.segments.assign([{"start":-100000.0,"end":INF,"height":0.0}])
		return
	if index == ROOFS:
		run.last_tunnel=ARRIVAL_TUNNEL
		run.completed_tunnels=ARRIVAL_TUNNEL
		run.entered_tunnels=ARRIVAL_TUNNEL
		for j in run.sinal.GALERIAS.size():
			var galeria:Array=run.sinal.GALERIAS[j]
			run.schedule_tunnel(ARRIVAL_TUNNEL+1+j,galeria[0]*30.)
			run.tunnels.back().length=(galeria[1]-galeria[0])*30.
			run.tunnels.back().rewards_spawned=true
		run.sinal.iniciar(run)
		return
	for entry in ROUTES[index]:
		place(run, entry)

static func schedule_city_route(run) -> void:
	run.entered_tunnels = ARRIVAL_TUNNEL
	run.completed_tunnels = ARRIVAL_TUNNEL
	run.last_tunnel = ARRIVAL_TUNNEL
	run.bird_route_blocked = true
	run.terrain.generated_to = INF
	run.terrain.segments.assign([{"start": -100000.0, "end": INF, "height": 0.0}])
	var entries := tower_entries()
	for i in entries.size():
		run.schedule_tunnel(ARRIVAL_TUNNEL + 1 + i, entries[i])

static func populate_tower_road(run) -> void:
	schedule_city_route(run)
	var previous_exit := 0.0
	var entries := tower_entries()
	for i in entries.size():
		for spec in TOWER_ROAD[i]:
			var encounter: Array = spec.duplicate()
			encounter[1] = lerpf(previous_exit, entries[i], float(spec[1])) / 30.0
			if spec[0] == "gap":
				encounter[2] += 21.0 * (int(run.story_course.city_difficulty) - 1)
			place(run, encounter)
		previous_exit = entries[i] + float(run.tunnels[i].length)

static func tunnels_crossed(run: HordeRun) -> int:
	return clampi(run.completed_tunnels - ARRIVAL_TUNNEL, 0, TOWER_TUNNELS)

static func place(run, entry: Array) -> void:
	var kind := str(entry[0])
	var x := x_at(float(entry[1]))
	var floor_y: float = run.ground_y(x)
	match kind:
		"coins":
			var count := int(entry[2])
			var row: int = run.new_coin_row(count)
			for i in count:
				var at := x + float(i) * HordeBalance.COIN_SPACING
				run.add_entity("coin", at, floor_y - float(entry[3])).coin_row = row
		"civilian":
			run.add_entity(kind, x, floor_y, int(entry[2]), 70.0, true)
		"city_cargo":
			run.add_entity("crate", x, floor_y).city_cargo_profile = int(entry[2])
		"moto", "car", "cargo":
			var vehicle: Dictionary = run.add_entity("car" if kind == "cargo" else kind,
				x, floor_y, 0, 70.0, false, int(entry[2]))
			if kind == "cargo":
				vehicle.city_signal = 1
		"gap":
			run.add_entity(kind, x, floor_y, 0, float(entry[2]))
		"air_bomb", "helicopter":
			var hazard: Dictionary = run.add_entity(kind, x, floor_y - float(entry[2]))
			hazard.vx = 0.0
		RELAY:
			run.add_entity(RELAY, x, floor_y - float(entry[3])).city_signal = int(entry[2])
		SIGN:
			run.add_entity(SIGN, x, floor_y).message = str(entry[2])
		_:
			run.add_entity(kind, x, floor_y)

static func collect(run, index: int, point: Vector2) -> void:
	if run.city_signals.has(index):
		return
	run.city_signals[index] = true
	if run.sinal.ativo: run.sinal.acender(run,index)
	run.events.append({"type": "city_signal", "x": point.x, "y": point.y})
