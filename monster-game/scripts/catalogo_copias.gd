extends RefCounted

const Catalog = preload("res://scripts/bird_catalog.gd")
const EFFECTS = {
	"pipoco": [0, "Pipoco", "Uma moeda sai de verdade", "ffc358", "bird_spit", 1.45],
	"toc_toc": [0, "Toc-Toc", "A segunda bicada pode falhar", "ffaf83", "toc_toc_peck", 1.35],
	"fuba": [0, "Fubá", "Rajada mais curta", "b7eaff", "fuba_rescue", .95],
	"goteira": [0, "Goteira", "A câmera lenta engasga", "8affdb", "goteira_pulse", 1.70],
	"apito": [0, "Apito", "Força ×1,5 por 3 s", "ffc07d", "apito_rally", 3.0],
	"fiapo": [1, "Fiapo", "Entrega o civil mais à frente", "eed997", "bird_fetch_grab", 1.65],
	"lastro": [1, "Lastro", "Rebote preciso e órbita mais curta", "98ebff", "lastro_launch", 5.0],
	"dimitri": [1, "Dimitri", "Um balão com bônus mais curto", "df9aff", "dimitri_reward", 3.0],
	"estatica": [1, "Estática", "O nevoeiro sai em negativo", "ad9bff", "estatica_on", 10.0],
	"ferrugem": [2, "Ferrugem", "Dois trancos antes do disparo", "baff83", "ferrugem_fire", 1.35],
	"sinaleiro": [2, "Sinaleiro", "Metade do tempo extra", "ffee83", "sinaleiro_extend", 1.8],
	"tranco": [2, "Tranco", "Resgata um bônus com duração menor", "9fffa0", "tranco_store", 2.25],
	"blefe_farsa": [2, "Blefe e Farsa", "Um reforço a menos", "a5c4ff", "cinema_on", 2.15],
	"agourinho": [3, "Agourinho", "Traz 8 de volta com escudo curto", "c0a4ff", "bird_rescue", 2.75],
	"turbina": [3, "Turbina", "Turbo inicial de 7 s", "80ffe4", "turbina_on", 8.82],
}

static func eligible(id: String) -> bool:
	return EFFECTS.has(id) and Catalog.tier(id) in range(Catalog.tier("carbono") + 1)

static func for_event(id: String, event: Dictionary) -> bool:
	if not eligible(id) or event.has("carbono"):
		return false
	var expected := str(EFFECTS[id][4])
	return not expected.is_empty() and expected == str(event.get("type", "")) \
			and str(event.get("bird", id)) == id

static func title(id: String) -> String:
	return str(EFFECTS[id][1])

static func detail(id: String) -> String:
	return str(EFFECTS[id][2])

static func color(id: String) -> Color:
	return Color(str(EFFECTS[id][3]))

static func duration(id: String) -> float:
	return float(EFFECTS[id][5])
