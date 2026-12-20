class_name MonsterCatalog
extends RefCounted

const ANCHOR = 340.0
const ZONE_LENGTH = 18000.0
const MAX_HORDE = 96
const CITY_AREA := 1
const VALE_ANOMALIAS := 4
const AWAKENING_POWER := 9
const AWAKENING_NAME := "SPECTRAL QUAKE"
const SCRAP_JACKPOT_POWER := 10
const SCRAP_JACKPOT_NAME := "SCRAP JACKPOT"
const SCRAP_UPGRADES := ["scrap_bomb", "scrap_heavy", "scrap_jackpot"]
const BONE_SPRING_POWER := 11
const BONE_SPRING_NAME := "BONE SPRING"
const BONE_UPGRADES := ["bone_bounce", "bone_bite", "bone_time"]
const PATCHWORK_TITAN_POWER := 12
const PATCHWORK_TITAN_NAME := "PATCHWORK TITAN"
const TITAN_UPGRADES := ["titan_rose", "titan_lilac", "titan_overload"]
const GRAVEWING_POWER := 13
const GRAVEWING_NAME := "GRAVEWING"
const GRAVEWING_UPGRADES := ["gravewing_ember", "gravewing_thermal", "gravewing_wave"]
const WEBBOUND_POWER := 14
const WEBBOUND_NAME := "WEBBOUND"
const WEBBOUND_UPGRADES := ["webbound_swing", "webbound_cocoons", "webbound_brood"]
const UNDERBITE_POWER := 15
const UNDERBITE_NAME := "UNDERBITE"
const UNDERBITE_UPGRADES := ["underbite_echo", "underbite_bite", "underbite_escape"]
const GRAVE_GRINDER_POWER := 16
const GRAVE_GRINDER_NAME := "GRAVE GRINDER"
const HORDE_UNLEASHED_POWER := 17
const HORDE_UNLEASHED_NAME := "HORDE UNLEASHED"
const ORDERED_POWER_UPGRADES := {
	GRAVE_GRINDER_POWER: ["grinder_saw", "grinder_turbo", "grinder_time"],
	# Existing IDs preserve purchases from the preview.
	HORDE_UNLEASHED_POWER: ["unleashed_climb", "unleashed_weight", "unleashed_slam", "unleashed_time"],
	SCRAP_JACKPOT_POWER: SCRAP_UPGRADES, BONE_SPRING_POWER: BONE_UPGRADES,
	PATCHWORK_TITAN_POWER: TITAN_UPGRADES, GRAVEWING_POWER: GRAVEWING_UPGRADES,
	WEBBOUND_POWER: WEBBOUND_UPGRADES, UNDERBITE_POWER: UNDERBITE_UPGRADES,
}
const AREAS = [
	{"name": "Cemitério", "price": 0, "description": "A primeira madrugada. Túmulos, névoa e criaturas à espera.", "color": Color("bba0dd")}, 
	{"name": "Cidade em Caos", "price": 7000, "description": "Civis fugindo, incêndios e helicópteros caindo ao fundo.", "color": Color("efb58a")},
	{"name": "Zona Industrial", "price": 3400, "description": "Fábricas, guindastes e tropas entre as chaminés.", "color": Color("9cddd5")}, 
	{"name": "Aeroporto", "price": 5000, "description": "Hangares, pistas iluminadas e grandes aviões.", "color": Color("b4d7ee")},
	{"name": "Vale das Anomalias", "price": 6800, "description": "Museu, ponte sobre o lago, vila do rádio e um bosque repleto de pistas.", "color": Color("ffc280")}
]
const VEHICLES = {
	"moto": {"name": "MOTO", "need": 2, "icon": 0, "height": 96.0, "width": 150.0, "collision": 80.0, "reward": 2, "rescues": 1, "rescue_min": 1, "reverse": true, "windows": []}, 
	"car": {"name": "CARRO", "need": 4, "icon": 1, "height": 122.0, "width": 246.0, "roof": 114.0, "collision": 102.0, "reward": 3, "rescues": 2, "rescue_min": 1, "reverse": false, "windows": [Vector2(-0.02, -0.23)], "window_size": Vector2(0.175, 0.23)}, 
	"bus": {"name": "ÔNIBUS", "need": 8, "icon": 2, "height": 234.0, "width": 470.0, "roof": 213.0, "collision": 150.0, "reward": 8, "rescues": 4, "rescue_min": 4, "reverse": false, "windows": [Vector2(-0.15, -0.08), Vector2(0.021, -0.08), Vector2(0.192, -0.08), Vector2(0.356, -0.08)], "window_size": Vector2(0.136, 0.3)}, 
	"truck": {"name": "CAMINHÃO", "need": 10, "icon": 3, "height": 226.0, "width": 460.0, "collision": 142.0, "reward": 10, "rescues": 4, "rescue_min": 3, "reverse": false, "windows": [Vector2(-0.25, -0.09)], "window_size": Vector2(0.084, 0.15)}, 
	"tank": {"name": "TANQUE", "need": 12, "icon": 4, "height": 184.0, "width": 370.0, "collision": 130.0, "reward": 12, "rescues": 3, "rescue_min": 2, "reverse": false, "windows": []}, 
	"plane": {"name": "AVIÃO", "need": 16, "icon": 5, "height": 324.0, "width": 680.0, "roof": 233.0, "collision": 160.0, "reward": 18, "rescues": 7, "rescue_min": 6, "reverse": false, "windows": [Vector2(-0.179, -0.046), Vector2(-0.109, -0.046), Vector2(-0.044, -0.046), Vector2(0.017, -0.046), Vector2(0.075, -0.046), Vector2(0.13, -0.046)], "window_size": Vector2(0.031, 0.074)}
}
const CIVILIANS = [{"rig": 4, "key": "civil_casaco_azul_nerd", "height": 112.0}, {"rig": 6, "key": "civil_mulher_nova", "height": 104.0}, {"rig": 7, "height": 110.0}]

const MONSTERS = [
	{"name": "Zumbi", "tag": "A horda começa aqui", "description": "Sua primeira criatura. Capture civis para aumentar a horda e coletar almas.", "color": Color("93e1be")}, 
	{"name": "Esqueleto", "tag": "Recruta da madrugada", "description": "Assusta civis e desmonta ao cair. Um visual diferente para sua horda.", "color": Color("f1ddba")}, 
	{"name": "Mascarado", "tag": "Bônus da máscara", "description": "A máscara transforma a horda. Protege de impactos e destrói pequenas ameaças.", "color": Color("f29786")}, 
	{"name": "Mosca Mutante", "tag": "Bônus do cristal", "description": "O cristal transforma o grupo. As asas permitem flutuar sobre buracos e perigos.", "color": Color("c39cf3")}
]
const UPGRADES = [
	{"id": "horde", "name": "PRIMEIRA HORDA", "icon": -1, "price": 300, "max": 3, "description": "Mais um zumbi no início de cada corrida."}, 
	{"id": "perk", "name": "METAMORFOSE", "icon": 0, "price": 500, "max": 3, "description": "Mais 2 segundos em cada transformação."}, 
	{"id": "frenzy", "name": "FRENESI IMPLACÁVEL", "icon": 5, "price": 900, "max": 1, "description": "O Frenesi protege de buracos, bombas e impactos depois desta melhoria."}
]
const CHALLENGES = [
	{"id": "recruits", "target": 5, "reward": 40, "title": "RECRUTE 5 CRIATURAS"}, 
	{"id": "coins", "target": 25, "reward": 50, "title": "COLETE 25 MOEDAS"}, 
	{"id": "distance", "target": 500, "reward": 75, "title": "ALCANCE 500 METROS"}
]

const SKIN_PRICES = [0, 1200, 2300, 4500]
const POWERS = [
	{"kind": AWAKENING_POWER, "name": AWAKENING_NAME, "price": 4200, "description": "Fantasmas viram veículos em cadeia. Aterrisse para lançar uma investida mais longa."},
	{"kind": SCRAP_JACKPOT_POWER, "name": SCRAP_JACKPOT_NAME, "price": 2600, "description": "Motos e carros virados rendem 4 moedas extras. Melhore o poder para cunhar a lataria do próximo veículo no toque."},
	{"kind": BONE_SPRING_POWER, "name": BONE_SPRING_NAME, "price": 2100, "description": "Vire um esqueleto por 8 s. Toque de novo no ar para dar um segundo impulso a cada salto."},
	{"kind": PATCHWORK_TITAN_POWER, "name": PATCHWORK_TITAN_NAME, "price": 2900, "description": "Vire um titã de metal por 6 s. O pisão quebra uma bomba ou um obstáculo perto dos pés."},
	{"kind": GRAVEWING_POWER, "name": GRAVEWING_NAME, "price": 3000, "description": "A horda vira um dragão por 7 s. Segure o pulo para sustentar o voo e solte para mergulhar."},
	{"kind":5,"name": "CAÇADOR NOTURNO", "price": 1750,"description":"Um único ajudante alado traz civis reais para a horda capturar."},
	{"kind":6,"name": "MANTO ESPECTRAL", "price": 2400,"description":"Um espectro absorve dois impactos. Buracos ainda exigem saltos."},
	{"kind":7,"name": "SIMBIONTE CÓSMICO", "price": 5200,"description":"Poder exclusivo do espaço: ácido e garras contra naves e ameaças."},
	{"kind":8,"name": "ESCUDO ORBITAL", "price": 3900,"description":"Poder exclusivo do espaço: três cargas contra disparos e colisões."},
	{"kind": WEBBOUND_POWER, "name": WEBBOUND_NAME, "price": 2800, "description": "Puxe um civil de fora da tela para a horda e salve um zumbi de uma queda. Dura 8 s."},
	{"kind": UNDERBITE_POWER, "name": UNDERBITE_NAME, "price": 2900, "description": "Cada zumbi vira um verme. Toque em Escavar para passar por baixo de bombas e espinhos. Dura 8 s."},
	{"kind": GRAVE_GRINDER_POWER, "name": GRAVE_GRINDER_NAME, "price": 2900, "description": "Serre veículos e obstáculos no chão automaticamente. Dura 8 s."},
	{"kind": HORDE_UNLEASHED_POWER, "name": HORDE_UNLEASHED_NAME, "price": 3300, "description": "Chame 30 reforços. Segure para subir, solte para cruzar um buraco e toque na descida para esmagar veículos. Dura 8 s."},

	{"kind": 3, "name": "SUPER FLY", "price": 0, "description": "Suba sozinho. Segure a tela para mergulhar."}, 
	{"kind": 2, "name": "MASCARADO", "price": 2300, "description": "Transforme a horda em uma força de destruição."}
]
const POWER_UPGRADES = [
	{"id": "fly_time", "kind": 3, "name": "VOO PROLONGADO", "price": 330, "max": 3, "description": "Mais 3 segundos de voo por nível."}, 
	{"id": "mask_time", "kind": 2, "name": "MAIS TEMPO", "price": 500, "max": 3, "description": "Mais 3 segundos de transformação por nível."}, 
	{"id": "mask_force", "kind": 2, "name": "MAIS FORÇA", "price": 650, "max": 3, "description": "Cada membro empurra com força extra."}, 
	{"id": "mask_shield", "kind": 2, "name": "ESCUDO", "price": 900, "max": 1, "description": "Absorve três impactos por transformação."}, 
	{"id": "mask_size", "kind": 2, "name": "TITÃ MASCARADO", "price": 1600, "max": 1, "description": "Aumenta o tamanho e dobra a força."}, 
	{"id": "mask_revive", "kind": 2, "name": "ÚLTIMO SUSPIRO", "price": 2500, "max": 1, "description": "Resgata a horda de um buraco uma vez por transformação."},
	{"id":"creeper_time","kind":5,"name":"VOO DA COLHEITA","price":500,"max":3,"description":"Mais 4 s de ajuda por nível: 16 até 28 s."},
	{"id":"creeper_rate","kind":5,"name":"PASSAGENS ÁGEIS","price":650,"max":3,"description":"Intervalo de 6 até 3,75 s. Uma criatura e um civil por passagem."},
	{"id":"spectral_time","kind":6,"name":"VÉU DURADOURO","price":500,"max":3,"description":"Mais 2 s por nível. Mantém duas proteções, sem imunidade a buracos."},
	{"id":"alien_time","kind":7,"name":"VÍNCULO ALIENÍGENA","price":650,"max":3,"description":"Mais 2 s de simbionte por nível no espaço."},
	{"id":"orbital_time","kind":8,"name":"CAMPO ESTÁVEL","price":500,"max":3,"description":"Mais 2 s por nível no espaço. Mantém três cargas."},
	{"id":"scrap_bomb","kind":SCRAP_JACKPOT_POWER,"name":"BOMBA DE BRONZE","price":600,"max":1,"description":"A primeira bomba tocada se desfaz em 4 moedas."},
	{"id":"scrap_heavy","kind":SCRAP_JACKPOT_POWER,"name":"LATARIA PESADA","price":950,"max":1,"description":"Ônibus e tanques rendem 8 moedas extras. O poder dura 11 segundos."},
	{"id":"scrap_jackpot","kind":SCRAP_JACKPOT_POWER,"name":"JACKPOT","price":1400,"max":1,"description":"Três conversões carregam o jackpot. O próximo veículo ou bomba se desfaz no toque e rende 16 moedas extras."},
	{"id": "bone_bounce", "kind": BONE_SPRING_POWER, "name": "VÉRTEBRA SALTITANTE", "price": 600, "max": 1, "description": "O segundo impulso lança uma vértebra contra uma bomba terrestre próxima à frente."},
	{"id": "bone_bite", "kind": BONE_SPRING_POWER, "name": "MORDIDA DE IMPACTO", "price": 950, "max": 1, "description": "Caia no teto após o segundo impulso para virar o veículo e quicar de volta no ar."},
	{"id": "bone_time", "kind": BONE_SPRING_POWER, "name": "MOLA DURADOURA", "price": 1300, "max": 1, "description": "A transformação dura 13 segundos."},
	{"id": "titan_rose", "kind": PATCHWORK_TITAN_POWER, "name": "OLHO ROSA", "price": 700, "max": 1, "description": "O primeiro laser varre a pista e aquece o que acerta. Dura 8 s."},
	{"id": "titan_lilac", "kind": PATCHWORK_TITAN_POWER, "name": "OLHO LILÁS", "price": 1050, "max": 1, "description": "Ativa o segundo laser e uma proteção contra impactos. Dura 10 s."},
	{"id": "titan_overload", "kind": PATCHWORK_TITAN_POWER, "name": "SOBRECARGA", "price": 1550, "max": 1, "description": "Cada laser aquece 65% mais rápido. Dura 12 s."},
	{"id": "gravewing_ember", "kind": GRAVEWING_POWER, "name": "BAFO DE BRASA", "price": 750, "max": 1, "description": "Solte o pulo no ar para cuspir fogo na descida. Estoura bombas e quebra caixotes. Dura 9 s."},
	{"id": "gravewing_thermal", "kind": GRAVEWING_POWER, "name": "CORRENTE TÉRMICA", "price": 1100, "max": 1, "description": "A primeira bomba incendiada em cada salto dá um novo impulso. Segure o pulo de novo para preparar outro rasante. Dura 11 s."},
	{"id": "gravewing_wave", "kind": GRAVEWING_POWER, "name": "FOGO SEPULCRAL", "price": 1650, "max": 1, "description": "Ao aterrissar de um rasante, mande uma onda de fogo pela pista e vire veículos próximos. Dura 13 s."},
	{"id": "webbound_swing", "kind": WEBBOUND_POWER, "name": "WEB SWING", "price": 800, "max": 1, "description": "Toque de novo no ar para balançar na teia uma vez por salto. Puxe veículos com +1 de força. Dura 10 s."},
	{"id": "webbound_cocoons", "kind": WEBBOUND_POWER, "name": "CASULOS", "price": 1150, "max": 1, "description": "Puxe dois civis extras por ativação. Passageiros dos veículos puxados entram na horda em casulos. Dura 13 s."},
	{"id": "webbound_brood", "kind": WEBBOUND_POWER, "name": "BROOD BREAKER", "price": 1700, "max": 1, "description": "A cada dois recrutas trazidos pela teia, recarregue o resgate ou guarde +3 de força para um veículo mais pesado. Dura 17 s."},
	{"id": "underbite_echo", "kind": UNDERBITE_POWER, "name": "SULCO DOURADO", "price": 800, "max": 1, "description": "Recolha as moedas acima do túnel ao escavar. Dura 10 s."},
	{"id": "underbite_bite", "kind": UNDERBITE_POWER, "name": "MORDIDA SUBTERRÂNEA", "price": 1200, "max": 1, "description": "Emerja sob motos e carros para virá-los e recrutar os passageiros. Dura 15 s."},
	{"id": "underbite_escape", "kind": UNDERBITE_POWER, "name": "FUGA PROFUNDA", "price": 1750, "max": 1, "description": "Se a horda cair num buraco, ela escava automaticamente até a outra borda. Dura 17 s."},
	{"id": "grinder_saw", "kind": GRAVE_GRINDER_POWER, "name": "SERRA VOADORA", "price": 800, "max": 1, "description": "A serra de pulso sai para atingir bombas aéreas e helicópteros e volta ao braço. Dura 10 s."},
	{"id": "grinder_turbo", "kind": GRAVE_GRINDER_POWER, "name": "PULO TURBINADO", "price": 1150, "max": 1, "description": "Segure o pulo para acender os propulsores após decolar e descer devagar. Solte para cair no ritmo normal. Dura 13 s."},
	{"id": "grinder_time", "kind": GRAVE_GRINDER_POWER, "name": "DURAÇÃO ESTENDIDA", "price": 1650, "max": 1, "description": "O Grave Grinder dura mais 5 s, chegando a 18 s por ativação."},
	{"id": "unleashed_climb", "kind": HORDE_UNLEASHED_POWER, "name": "DURAÇÃO II", "price": 850, "max": 1, "description": "Mais 3 s de Horde Unleashed, chegando a 11 s."},
	{"id": "unleashed_weight", "kind": HORDE_UNLEASHED_POWER, "name": "DURAÇÃO III", "price": 1250, "max": 1, "description": "Mais 3 s de Horde Unleashed, chegando a 14 s."},
	{"id": "unleashed_slam", "kind": HORDE_UNLEASHED_POWER, "name": "DURAÇÃO IV", "price": 1800, "max": 1, "description": "Mais 4 s de Horde Unleashed, chegando a 18 s."},
	{"id": "unleashed_time", "kind": HORDE_UNLEASHED_POWER, "name": "DURAÇÃO V", "price": 2350, "max": 1, "description": "Mais 4 s de Horde Unleashed, chegando a 22 s."},
]
const CIVIL_PHRASES = ["HELP ME!", "ME AJUDE!", "¡AYUDA!", "SOCORRO!", "RUN, MARTY!", "¡CORRE!", "NOPE!", "I WANT TO LIVE!", "SALVE-SE!", "¡NO ME COMAS!", "WINTER IS COMING!", "CADÊ O HERÓI?", "THIS IS FINE!", "¡SOCORRO!", "GAME OVER?!", "ME TIRA DAQUI!", "NOT TODAY!", "¡VÁMONOS!", "HASTA LA VISTA!", "CORRE, FORREST!", "WHY ME?!", "NÃO HOJE!", "¡POR AQUÍ!", "HELP!"]
const ARMY_PHRASES = ["CONTACT!", "MOVE! MOVE!", "RECUAR!", "¡ATRÁS!", "HOLD THE LINE!"]
const POLICE_PHRASES = ["STOP!", "POLICE!", "STOP! STOP!", "PARADO!", "¡ALTO!"]
const MISSIONS = [
	{"id": "recruits", "stat": "souls", "target": 8, "ritual": 22, "title": "CAPTURE 8 ALMAS", "mode": "sum"}, 
	{"id": "coins", "stat": "coins", "target": 40, "ritual": 20, "title": "COLETE 40 MOEDAS", "mode": "sum"}, 
	{"id": "distance", "stat": "distance", "target": 450, "ritual": 24, "title": "ALCANCE 450 METROS", "mode": "best"}, 
	{"id": "cars", "stat": "cars", "target": 2, "ritual": 26, "title": "VIRE 2 VEÍCULOS", "mode": "sum"}, 
	{"id": "jumps", "stat": "jumps", "target": 6, "ritual": 22, "title": "FAÇA 6 SALTOS SEGUROS", "mode": "sum"}, 
	{"id": "bonuses", "stat": "bonuses", "target": 3, "ritual": 22, "title": "ATIVE 3 BÔNUS", "mode": "sum"}, 
	{"id": "horde", "stat": "horde", "target": 10, "ritual": 26, "title": "FORME UMA HORDA DE 10", "mode": "best"}, 
	{"id": "distance_long", "stat": "distance", "target": 1000, "ritual": 28, "title": "ALCANCE 1000 METROS", "mode": "best"}, 
	{"id": "coins_many", "stat": "coins", "target": 140, "ritual": 24, "title": "COLETE 140 MOEDAS", "mode": "sum"}, 
	{"id": "cars_many", "stat": "cars", "target": 5, "ritual": 30, "title": "VIRE 5 VEÍCULOS", "mode": "sum"}, 
	{"id": "flights", "stat": "flights", "target": 3, "ritual": 26, "title": "VOE EM 3 TRANSFORMAÇÕES", "mode": "sum"}, 
	{"id": "boost", "stat": "boost", "target": 180, "ritual": 24, "title": "CORRA 180 M EM FRENESI", "mode": "sum"}, 
	{"id": "soldiers", "stat": "soldiers", "target": 4, "ritual": 28, "title": "CAPTURE 4 SOLDADOS", "mode": "sum"}, 
	{"id": "souls_many", "stat": "souls", "target": 35, "ritual": 30, "title": "CAPTURE 35 ALMAS", "mode": "sum"}, 
	{"id": "tunnels", "stat": "tunnels", "target": 2, "ritual": 28, "title": "ATRAVESSE 2 TÚNEIS", "mode": "best"}, 
	{"id": "groups", "stat": "groups", "target": 3, "ritual": 26, "title": "CAPTURE 3 GRUPOS DE CIVIS", "mode": "sum"}, 
	{"id": "rescues", "stat": "rescues", "target": 10, "ritual": 30, "title": "INFECTE 10 PASSAGEIROS", "mode": "sum"}, 
	{"id": "horde_large", "stat": "horde", "target": 18, "ritual": 32, "title": "FORME UMA HORDA DE 18", "mode": "best"}
]

static func scrap_power_level(upgrades: Dictionary) -> int:
	return ordered_power_level(SCRAP_JACKPOT_POWER, upgrades)

static func ordered_power_level(kind: int, upgrades: Dictionary) -> int:
	var level := 1
	for id in ORDERED_POWER_UPGRADES[kind]:
		if int(upgrades.get(id, 0)) < 1:
			break
		level += 1
	return level

static func active_missions(tier: int, context: Dictionary = {}) -> Array[Dictionary]:
	if int(context.get("mission_schema",0))>=2: return HordeMissionCatalog.active(context)
	var result: Array[Dictionary] = []
	var start = posmod(tier, 6) * 3
	var scale = 1 + int(tier / 6) * 0.35
	for i in range(3):
		var item = MISSIONS[start + i].duplicate()
		item.target = ceili(float(item.target) * scale)
		item.title = str(item.title).replace(str(MISSIONS[start + i].target), str(item.target))
		item.key = str(tier) + ":" + str(item.id)
		result.append(item)
	return result

static func unlocked_route(areas: Array) -> Array[int]:
	var route: Array[int] = [0]
	for value in areas:
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT, TYPE_STRING]: continue
		var area := int(value)
		if area >= 1 and area < AREAS.size() and area not in route:
			route.append(area)
	return route


static func defaults() -> Dictionary:
	var data = {"version": 7, "tutorial_complete": false, "audio_levels": {"music": 0.75, "effects": 0.85, "voices": 1.0}, "wallet": 120, "best": 0, "runs": 0, "audio": true, "levels": {"horde": 0, "jump": 0, "magnet": 0, "perk": 0, "frenzy": 0}, "claimed": [], "owned": [0], "skin": 0, "areas": [0], "power_owned": [3], "power_levels": {"fly_time": 0, "mask_time": 0, "mask_force": 0, "mask_shield": 0, "mask_size": 0, "mask_revive": 0}, "mission_tier": 0, "mission_progress": {}, "missions_completed": 0, "player_level": 1, "level_souls": 0, "best_souls": 0, "total_souls": 0, "active_souls": 0, "ritual_progress": 0, "ritual_pending": [], "ritual_ready": false}

	for item in POWER_UPGRADES: data.power_levels[item.id] = 0
	data.balance_v132 = true
	data.sewer_event_v138 = true
	data.journey_events_v139 = true
	data.merge(preload("res://scripts/bird_catalog.gd").defaults())
	data.merge(HordeMeta.defaults())
	data.story = preload("res://scripts/story_campaign.gd").defaults()
	HordeMissionCatalog.initialize(data)
	return data

static func upgrade_cost(item: Dictionary, level: int) -> int:
	return int(item.price) * (level + 1) + 50 * level * level
