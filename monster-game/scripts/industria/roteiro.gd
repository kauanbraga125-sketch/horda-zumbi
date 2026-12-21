extends RefCounted
const NOMES = preload("circuito.gd").NOMES
const TITULOS := ["Asas de Ferro", "Acima da Fumaça", "O Coração da Fábrica"]
const MISSOES := ["Abra três gaiolas. A reforçada custa dois zumbis. Salte no verde para salvar Ferrugem.",
	"Pegue dois relés. Desvie de três caixas por golpe. Acerte a coleira quatro vezes.",
	"Desvie das três sequências do Fundidor e desligue o Núcleo."]
const DESCRICOES := ["Plataformas suspensas e guindastes à beira do rio.",
	"Vitral esmeralda e revoadas sobre as oficinas.",
	"Autômatos ganham vida nas prensas da fábrica.",
	"Dirigíveis cruzam a tempestade acima dos telhados.",
	"Espécimes esquecidos nas cápsulas de vidro.",
	"Ferro derretido entre as correntes das fornalhas.",
	"A turbina que abastecia o portão do Vale."]
const PRECO := [950, 1050, 1200, 1350, 1500, 1650, 1800]
const LIBERA := [1, 1, 2, 2, 2, 3, 3]
const INICIO := [0, 2, 5]
const AVES = preload("res://scripts/bird_catalog.gd")
static func setores(lista: Variant) -> Array[int]:
	var ok: Array[int] = []
	if lista is Array:
		for id in lista:
			if (id is int or id is float) and id >= 0 and id < NOMES.size() and int(id) == id and int(id) not in ok:
				ok.append(int(id))
	ok.sort()
	return ok

static func etapa(data: Dictionary) -> int:
	return 3 if int(data.story.cleared) >= 3 else int(data.story.get("industrial_done", 0))

static func requisito(data: Dictionary, id: int) -> String:
	if id < 0 or id >= 7: return "Cenário indisponível"
	if id in data.get("industrial_scenarios", []): return ""
	if etapa(data) < LIBERA[id]: return "Conclua a fase %d da Indústria" % LIBERA[id]
	if 2 not in data.areas: return "Libere a Zona Industrial"
	return ""

static func liberar_ave(data: Dictionary) -> void:
	if AVES.copies(data, "ferrugem") < 1:
		data.bird_copies["ferrugem"] = 1
	data.bird_discovered["ferrugem"] = true
	var pares: Array = AVES.equipped_slots(data)
	if "ferrugem" not in pares and "" in pares:
		AVES.equip(data, "ferrugem", pares.find(""))

static func pode_voar(data: Dictionary) -> bool:
	return data.get("voo_livre",false)==true or etapa(data)>=2

static func migrar(data: Dictionary) -> void:
	if etapa(data)>=2: data.voo_livre = true
	if etapa(data) >= 1:
		if 2 not in data.areas: data.areas.append(2)
		if not bool(data.story.get("industrial_bird", false)):
			liberar_ave(data)
			data.story.industrial_bird = true

static func salvar(g, fase: int) -> bool:
	if fase <= int(g.data.story.industrial_done) or int(g.data.story.cleared) != 2: return true
	var salvo: Dictionary = g.data.duplicate(true)
	var s: Dictionary = g.data.story
	s.industrial_done = fase
	s.industrial_tunnel = g.runner.completed_tunnels
	s.industrial_meters = g.runner.distance()
	s.industrial_horde = []
	for m in g.runner.members:
		if not m.falling and not m.get("agourinho_hidden", false): s.industrial_horde.append(int(m.kind))
	migrar(g.data)
	if g.save_game(): return true
	g.data = salvo
	return false

static func curso(data: Dictionary, fase: int, dificuldade: int) -> Dictionary:
	var ultimo := etapa(data) == fase
	var tunel: int = int(data.story.get("industrial_tunnel",0)) if ultimo else INICIO[fase]
	tunel = maxi(tunel, INICIO[fase])
	return {"area":2,"industrial":true,"goal":"industrial","target":3,"stage":tunel,
		"meters":0,"level":fase,"difficulty":dificuldade,
		"offset":int(data.story.get("industrial_meters",0)) if ultimo else 0,
		"seed": 73157 + 587 * dificuldade + 1613 * fase + 71 * tunel}

