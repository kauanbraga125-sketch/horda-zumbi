extends RefCounted

const CHAPEL := 1
const CRYPTS := 2
const OSSUARY := 3
const HILL := 4
const SECTORS := [
	{"name": "Sepulturas Antigas", "art": "", "fog": Color("a58abd"), "price": 0,
		"description": "O caminho de entrada entre lápides antigas e névoa."},
	{"name": "Capela em Ruínas", "art": "capela", "fog": Color("bd8a91"), "price": 700,
		"description": "Vitrais, sinos e um pátio tomado pela vegetação."},
	{"name": "Criptas Alagadas", "art": "criptas", "fog": Color("75d8c4"), "price": 950,
		"description": "Passagens de pedra sobre a água e criaturas à espreita."},
	{"name": "Galeria do Ossuário", "art": "ossuario", "fog": Color("da9c70"), "price": 1400,
		"description": "Arcos e corredores de pedra iluminados por velas."},
	{"name": "Colina dos Mausoléus", "art": "colina", "fog": Color("9fa7e2"), "price": 1850,
		"description": "Mausoléus, escadarias e monumentos sob o luar."},
]

var active := false
var mixed_route := false
var sector := 0
var sector_start := 0.0
var _order: Array[int] = []
var _rng := RandomNumberGenerator.new()

func reset(enabled: bool, seed_value: int) -> void:
	active = enabled
	mixed_route = false
	sector = 0
	sector_start = 0.0
	_order.assign(range(SECTORS.size()))
	_rng.seed = seed_value ^ 4729841

func begin_in(order: Array[int]) -> void:
	_order.assign(order)
	sector = _order[0]

static func purchased_sectors(values) -> Array[int]:
	var result: Array[int] = []
	if values is Array:
		for value in values:
			if not (value is int or value is float):
				continue
			var index := int(value)
			if index == value and index > 0 and index < SECTORS.size() and index not in result:
				result.append(index)
	result.sort()
	return result

func extend_route(route: Array[int], purchased: Array[int]) -> void:
	var sectors: Array[int] = [0]
	sectors.append_array(purchased)
	var order: Array[int] = []
	var regions: Array[int] = route.duplicate()
	route.clear()
	for region in regions:
		if region == 0:
			for index in sectors:
				route.append(region)
				order.append(index)
		else:
			route.append(region)
			order.append(-1)
	active = true
	mixed_route = true
	begin_in(order)

func label_tunnel(tunnel: Dictionary, start: float) -> void:
	var number := int(tunnel.number)
	tunnel.cemetery_start = start
	tunnel.cemetery_from = _order[(number - 1) % _order.size()]
	tunnel.cemetery_to = _order[number % _order.size()]
	if not mixed_route and number % _order.size() == 0:
		shuffle_sectors()

func trim_passed(tunnels: Array[Dictionary], distance: float) -> void:
	while tunnels.size() > 1 and tunnels[0].completed and float(tunnels[0].entry) + float(tunnels[0].length) < distance - 6000.0:
		tunnels.pop_front()

func shuffle_sectors() -> void:
	var previous := _order.duplicate()
	for index in range(_order.size() - 1, 1, -1):
		var other := _rng.randi_range(1, index)
		var value := _order[index]
		_order[index] = _order[other]
		_order[other] = value
	if _order == previous:
		_order[1] = previous[-1]
		_order[-1] = previous[1]

func arrive(tunnel: Dictionary) -> void:
	sector = int(tunnel.cemetery_to)
	sector_start = float(tunnel.entry) + float(tunnel.length)

func location() -> String:
	return SECTORS[sector].name

func visible_spans(tunnels: Array[Dictionary], origin_x: float, left: float, right: float,
		area := 0) -> Array[Dictionary]:
	var spans: Array[Dictionary] = []
	if left >= right:
		return spans
	var cursor := left
	var current_sector := sector
	var current_area := area
	var start := sector_start
	for tunnel in tunnels:
		var entry := float(tunnel.entry)
		var exit := entry + float(tunnel.length)
		var mouth := origin_x + entry
		var threshold := origin_x + exit
		var before := int(tunnel.cemetery_from)
		var after := int(tunnel.cemetery_to)
		if mouth > cursor:
			var limit := minf(mouth, right)
			var section_start := float(tunnel.cemetery_start)
			spans.append({"left": cursor, "right": limit, "sector": before,
				"area": int(tunnel.get("from", 0)),
				"start": section_start, "length": entry - section_start, "tunnel": {}})
			cursor = limit
			if cursor >= right:
				return spans
		if threshold > cursor:
			var limit := minf(threshold, right)
			spans.append({"left": cursor, "right": limit, "sector": after, "area": int(tunnel.get("to", 0)),
				"start": entry, "tunnel": tunnel})
			cursor = limit
			if cursor >= right:
				return spans
		current_sector = after
		current_area = int(tunnel.get("to", 0))
		start = exit
	if cursor < right:
		var stage := 0 if tunnels.is_empty() else int(tunnels[-1].number)
		var interval := HordeTuning.tunnel_interval(HordeDirector.stage_speed(stage))
		spans.append({"left": cursor, "right": right, "sector": current_sector, "area": current_area,
			"start": start, "length": interval, "tunnel": {}})
	return spans

static func tunnel_slot(number: int) -> int:
	return posmod(number - 1, SECTORS.size()) + 1
