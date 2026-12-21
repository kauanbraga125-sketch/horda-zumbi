extends RefCounted
## A escolha de uma ave para a cena não altera a coleção nem equipa poderes.
const Catalogo = preload("res://scripts/bird_catalog.gd")
const EXTRAS := ["pipoco","agourinho","fiapo","fuba","barao","tranco","apito","goteira"]
const FICHAS := {
	"ferrugem": { "arte":"v176/ferrugem_idle", "dim":Vector2(384,384), "col":3, "tam":535., "cor":Color("75fff1"), "ritmo":1., "fps":16., "voo":[4,5,2,1,0,1,2,1] },
	"pipoco": { "arte":"v136/pipoco", "dim":Vector2(384,384), "col":3, "tam":459., "cor":Color("cbff71"), "ritmo":.88, "fps":12., "voo":[5,1,2,1,0,1,2,1] },
	"agourinho": { "arte":"v177/agourinho", "dim":Vector2(384,384), "col":3, "tam":527., "cor":Color("d693ff"), "ritmo":.74, "fps":9., "voo":[0,1,2,1] },
	"fiapo": { "arte":"v136/fiapo", "dim":Vector2(384,384), "col":3, "tam":435., "cor":Color("acecff"), "ritmo":1.19, "fps":17., "voo":[4,1,2,1,0,1,2,1] },
	"fuba": { "arte":"fuba/flight", "dim":Vector2(192,192), "col":3, "tam":515., "cor":Color("ffd462"), "ritmo":1.27, "fps":12., "voo":[5,1,2,3,0,1,2,3] },
	"barao": { "arte":"v180/barao_idle", "dim":Vector2(384,384), "col":3, "tam":615., "cor":Color("ffbd60"), "ritmo":.81, "fps":10., "voo":[5,0,1,2,1,0,1,2,1,0] },
	"tranco": { "arte":"tranco/flight", "dim":Vector2(324,222), "col":3, "tam":391., "cor":Color("6affc2"), "ritmo":1.5, "fps":24., "voo":[0,4,1,2,3,5] },
	"apito": { "arte":"apito/flight", "dim":Vector2(128,128), "col":6, "tam":535., "cor":Color("ff8756"), "ritmo":1.03, "fps":14. },
	"goteira": { "arte":"goteira/flight", "dim":Vector2(128,128), "col":6, "tam":545., "cor":Color("ffe594"), "ritmo":.94, "fps":13. },
}

class Rodizio:
	# Embaralhamento independente do gerador de obstáculos e recompensas.
	var _rng := RandomNumberGenerator.new()
	var _fila: Array[String] = []
	var _ultimo: Array[String] = []
	func _init() -> void:
		_rng.randomize()

	func trio(retomar: bool) -> Array[String]:
		if retomar and not _ultimo.is_empty(): return _ultimo.duplicate()
		if _fila.is_empty():
			_fila.assign(EXTRAS)
			for i in _fila.size():
				var j := _rng.randi_range(i,_fila.size()-1)
				var a := _fila[i]
				_fila[i] = _fila[j]
				_fila[j] = a
			# Mesmo na troca de ciclo, as duas mais recentes ficam para depois.
			for i in 2:
				if _fila[i] not in _ultimo: continue
				for j in range(2,_fila.size()):
					if _fila[j] in _ultimo: continue
					var a := _fila[i]
					_fila[i] = _fila[j]
					_fila[j] = a
					break
		_ultimo.assign([_fila.pop_front(),_fila.pop_front(),"ferrugem"])
		return _ultimo.duplicate()

static func nome(id: String) -> String:
	return String(Catalogo.NAMES[Catalogo.IDS.find(id)]).to_lower().capitalize()

static func recorte(id: String, quadro: int) -> Rect2:
	var f: Dictionary = FICHAS[id]
	var coluna: int = f.col
	var celula: Vector2 = f.dim
	return Rect2(Vector2(quadro%coluna, floori(float(quadro)/coluna))*celula,celula)

static func bater(id: String, t: float) -> int:
	var f: Dictionary = FICHAS[id]
	var n := floori(t*float(f.fps))
	if not f.has("voo"): return posmod(n,72)
	return f.voo[posmod(n,f.voo.size())]

static func posicao(id: String, t: float, asa: float, idade: float) -> Vector4:
	# Posição no poleiro, inclinação e quadro de animação.
	var ciclo := fposmod(t,3.34)
	var pisca := ciclo>2.29 and ciclo<2.42
	var pulo := sin(PI*clampf((ciclo-2.53)/.38,0.,1.))
	var x := -10.+sin(4.*t)*11.+sin(8.*t)*10.*asa
	var y := 44.-asa*(57.+12.*sin(t*16.))-31.*pulo+5.*sin(t*4.1)
	var ang := .048*sin(t*4.2)
	var i := 2
	if ciclo>.40 and ciclo<2.05:
		i = [0,1,2,1,0,1,2,1,4,5,2,1][int((ciclo-.40)*14.)%12]
	elif pisca: i=3
	elif pulo>.65: i=5
	match id:
		"pipoco":
			var duplo := absf(sin(TAU*clampf((ciclo-1.91)/.85,0.,1.)))
			y = 42.-duplo*51.-asa*24.+sin(t*5.)*4.
			x = 6.+duplo*16.
			ang += .084*duplo
			i = 3 if pisca else (5 if duplo>.42 else (0 if asa>.48 else 2))
		"fiapo":
			x += sin(43.*t)*(1.+9.*pulo)
			y += 12.+32.*asa+6.*sin(23.*t)*asa
			ang -= pulo*.14
			i = 4 if pulo>.05 else (3 if pisca else (bater(id,t) if asa>.13 else 2))
		"agourinho":
			x = 8.+19.*sin(t*3.3)
			y = 10.+29.*sin(t*5.)-21.*asa
			ang = sin(t*3.3)*.085
			i = 3 if pisca else (5 if pulo>.20 else bater(id,t))
		"barao":
			x = -18.+7.*sin(t*4.)
			y = 43.+sin(t*4.)*6.-asa*29.
			ang = .16*pulo-.068*sin(t*3.)
			i = 5 if pulo>.15 else (3 if pisca else (bater(id,t) if asa>.12 else 2))
		"fuba":
			x = 49.+9.*pulo
			y = 42.-asa*54.-pulo*34.+sin(12.*t)*5.
			ang += .126*pulo
			i = 6 if pulo>.11 else (4 if pisca else (bater(id,t) if asa>.14 else 8))
		"tranco":
			x = -17.+sin(t*5.)*16.-20.*pulo
			y = 20.+sin(5.7*t)*34.+sin(t*14.)*5.
			ang += .20*pulo
			i = 7 if pisca else (6 if pulo>.5 else bater(id,t))
		"apito":
			x = 57.+7.*sin(t*4.)
			y = 66.-asa*48.-pulo*29.+sin(t*14.)*4.
			ang = -.11*cos(t*4.)+.045*cos(t*8.)
			i = posmod(floori(t*12.),72)
		"goteira":
			x = 40.+sin(4.*t)*6.
			y = 83.-54.*asa-17.*pulo+sin(t*8.)*4.
			ang = .07*sin(t*5.)+.079*pulo
			i = posmod(floori(t*12.),72)
	if idade>=0.:
		if id in ["tranco","goteira","apito"]: i = bater(id,idade)
		elif idade<.055: i = 4 if id=="fuba" else 3
		elif idade<.12: i = 7 if id=="fuba" else 4
		else: i = bater(id,0.)
	return Vector4(x,y,ang,i)

static func desvio(id: String, u: float) -> Vector2:
	var k := smoothstep(0.,.32,u)*(1.-smoothstep(.86,1.44,u))
	match id:
		"agourinho": return Vector2(-31.,-30.+14.*cos(5.*u))*k
		"pipoco": return Vector2(-26.,22.+16.*sin(u*11.))*k
		"fiapo": return Vector2(18.,sin(12.*u)*13.)*k
		"fuba": return Vector2(-10.,sin(u*14.)*18.)*k
		"tranco": return Vector2(62.,-26.)*k
		"barao": return Vector2(-46.,24.)*k
		"apito": return Vector2(22.,cos(u*9.)*9.)*k
		"goteira": return Vector2(26.,-12.+sin(8.*u)*13.)*k
	return Vector2.ZERO
