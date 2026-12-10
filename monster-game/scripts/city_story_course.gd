extends RefCounted

const RELAY := "city_relay"
const SIGN := "city_sign"
const TOUCH_RADIUS := 53.0
const ARRIVAL_TUNNEL := preload("res://scripts/cemetery_mission.gd").CITY_TUNNEL
const TOWER_TUNNELS := 3
const TOWER_EXIT := ARRIVAL_TUNNEL + TOWER_TUNNELS
const STAGES := [
	{"name": "A Rua Sem Luz", "tower_route": true, "goal": "horde", "target": 5, "stages": [6, 6, 6],
		"objective": "Cruze 3 túneis com 5 na horda", "counter": "HORDA", "tint": Color("ffb887"), "exit": "TELHADOS",
		"brief": "Siga o sinal até a Torre do Relógio e termine a travessia com pelo menos cinco na horda.",
		"ending": "A horda alcançou o pé da Torre do Relógio. A escada de serviço leva aos telhados."},
	{"name": "Avenida Travada", "meters": 225, "goal": "vehicles", "target": 2, "stages": [2, 4, 6],
		"objective": "Vire 2 veículos", "counter": "VEÍCULOS", "tint": Color("ff916f"), "exit": "TELHADOS",
		"brief": "Reúna civis, encoste nos veículos e deixe a horda empurrar. Vire dois para abrir passagem.",
		"ending": "A horda atravessou o trânsito. Três antenas dos telhados podem localizar a origem do sinal."},
	{"name": "Sinal nos Telhados", "meters": 245, "goal": "city_signals", "target": 3, "stages": [3, 5, 7],
		"objective": "Acenda 3 antenas", "counter": "ANTENAS", "tint": Color("8cd4ff"), "exit": "SUBESTAÇÃO",
		"brief": "Segure para saltar até as marquises e tocar três das quatro antenas azuis.",
		"ending": "As antenas apontaram para a subestação. O portão industrial precisa de dois fusíveis."},
	{"name": "O Portão Industrial", "meters": 285, "goal": "city_signals", "target": 2, "stages": [3, 5, 7],
		"objective": "Recupere 2 fusíveis", "counter": "FUSÍVEIS", "tint": Color("8bf3c1"), "exit": "ZONA INDUSTRIAL",
		"brief": "Salte para pegar o fusível suspenso e vire o carro marcado para recuperar o outro.",
		"ending": "Os dois fusíveis reativaram o portão. A voz no rádio vinha das máquinas da Zona Industrial."},
]
const FINAL := 3

# Each value is a fraction of the open stretch between consecutive tunnel mouths.
const TOWER_ROAD := [
	[
		["civilian", 0.043, 2], ["civilian", 0.060, 1], ["coins", 0.077, 5, 46],
		["crate", 0.122], ["gap", 0.177, 146], ["coins", 0.220, 5, 51],
		["bomb", 0.264], ["car", 0.316, 2], ["civilian", 0.357, 0],
		["crate", 0.412], ["gap", 0.469, 165], ["coins", 0.514, 6, 50],
		["air_bomb", 0.549, 192], ["bomb", 0.600], ["gap", 0.654, 160],
		["coins", 0.706, 4, 48], ["car", 0.758, 1], ["crate", 0.825], ["coins", 0.893, 5, 50],
	],
	[
		["civilian", 0.056, 1], ["crate", 0.101], ["coins", 0.132, 5, 50],
		["gap", 0.172, 156], ["civilian", 0.214, 2], ["crate", 0.265],
		["bomb", 0.321], ["coins", 0.366, 5, 53], ["car", 0.413, 1],
		["gap", 0.505, 180], ["civilian", 0.558, 1], ["air_bomb", 0.593, 204],
		["bomb", 0.649], ["coins", 0.710, 6, 54], ["crate", 0.795],
		["gap", 0.859, 194], ["civilian", 0.910, 2], ["coins", 0.941, 5, 51],
	],
	[
		["civilian", 0.050, 0], ["car", 0.101, 1], ["bomb", 0.150], ["gap", 0.199, 168],
		["car", 0.250, 1], ["coins", 0.301, 6, 48], ["crate", 0.358],
		["gap", 0.425, 199], ["car", 0.487, 1], ["civilian", 0.534, 1], ["bomb", 0.585],
		["car", 0.641, 1], ["gap", 0.709, 205], ["coins", 0.750, 5, 50],
		["car", 0.801, 1], ["crate", 0.854], ["gap", 0.904, 179], ["coins", 0.952, 5, 50],
	],
]

# Positions are in meters from the start. The last value on each pickup is height above the road.
const ROUTES := [
	[],
	[
		["civilian", 12, 2], ["civilian", 22, 0], [SIGN, 29, "EMPURRE COM A HORDA"],
		["moto", 36, 1], ["coins", 50, 4, 49], ["civilian", 63, 2],
		["car", 80, 2], ["air_bomb", 110, 204], ["coins", 116, 4, 49],
		["civilian", 132, 2], ["car", 155, 2], ["bomb", 181],
		["coins", 193, 5, 49], ["moto", 209, 1],
	],
	[
		["civilian", 11, 2], [SIGN, 20, "SEGURE PARA SUBIR"], [RELAY, 33, 0, 187],
		["coins", 46, 4, 133], [RELAY, 60, 1, 65], ["coins", 75, 4, 54],
		[SIGN, 89, "SEGURE O PULO"], ["gap", 97, 229], [RELAY, 104, 2, 187],
		["coins", 122, 4, 49], ["coins", 136, 4, 155], [RELAY, 149, 3, 70],
		["air_bomb", 176, 201], ["coins", 183, 5, 50], ["bomb", 209], ["coins", 223, 4, 58],
	],
	[
		["civilian", 12, 2], ["civilian", 23, 0], ["civilian", 36, 2],
		["civilian", 47, 1], ["bomb", 64], ["coins", 77, 4, 49],
		[SIGN, 92, "FUSÍVEL SUSPENSO"], [RELAY, 105, 0, 183], [RELAY, 131, 0, 174],
		["civilian", 152, 2], [SIGN, 164, "VIRE O CARRO"], ["cargo", 177, 2],
		["air_bomb", 200, 200], ["helicopter", 225, 240], [SIGN, 241, "SEGURE O PULO"],
		["gap", 249, 220], ["coins", 261, 5, 49],
	],
]

static func load_course(index: int, difficulty: int) -> Dictionary:
	var course: Dictionary = STAGES[index].duplicate()
	course.area = MonsterCatalog.CITY_AREA
	course.city_stage = index
	course.stage = int(course.stages[difficulty])
	course.seed = 56956 + difficulty * 1717 + index * 561
	if course.get("tower_route", false):
		course.meters = floori(tower_finish() / 30.0)
		course.city_alley_after = 0
		course.city_avenue_after = 1
		course.city_difficulty = difficulty
	return course

static func tower_entries() -> Array[float]:
	var entries: Array[float] = []
	var previous_exit := 0.0
	for number in range(ARRIVAL_TUNNEL + 1, TOWER_EXIT + 1):
		var entrance := previous_exit + HordeRun.tunnel_spacing(number)
		entries.append(entrance)
		previous_exit = entrance + HordeRun.tunnel_length(number)
	return entries

static func tower_finish() -> float:
	return tower_entries()[-1] + HordeRun.tunnel_length(TOWER_EXIT)

static func x_at(meters: float) -> float:
	return HordeRun.ANCHOR + meters * 30.0

static func populate(run) -> void:
	var index := int(run.story_course.city_stage)
	run.next_segment = 99999
	run.next_pattern_world = INF
	run.bonus_director.next_window = INF
	if run.story_course.get("tower_route", false):
		populate_tower_road(run)
		return
	if index == 2:
		run.terrain.segments.assign([
			{"start": -100000.0, "end": x_at(51), "height": 0.0},
			{"start": x_at(51), "end": x_at(71), "height": 91.0},
			{"start": x_at(71), "end": x_at(140), "height": 0.0},
			{"start": x_at(140), "end": x_at(165), "height": 112.0},
			{"start": x_at(165), "end": run.terrain.generated_to, "height": 0.0},
		])
	for entry in ROUTES[index]:
		place(run, entry)

static func populate_tower_road(run) -> void:
	run.entered_tunnels = ARRIVAL_TUNNEL
	run.completed_tunnels = ARRIVAL_TUNNEL
	run.last_tunnel = ARRIVAL_TUNNEL
	run.bird_route_blocked = true
	run.terrain.generated_to = INF
	run.terrain.segments.assign([{"start": -100000.0, "end": INF, "height": 0.0}])
	var previous_exit := 0.0
	var entries := tower_entries()
	for i in entries.size():
		run.schedule_tunnel(ARRIVAL_TUNNEL + 1 + i, entries[i])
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
	run.events.append({"type": "city_signal", "x": point.x, "y": point.y})
