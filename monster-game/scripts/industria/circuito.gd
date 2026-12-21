extends RefCounted
## Estado do objetivo. A simulação principal é a única dona de distância, perigo e velocidade.
const NOMES := ["Pátio dos Guindastes", "Galpão das Gaiolas", "Linha de Montagem",
	"Mar de Chaminés", "Laboratório dos Esquecidos", "Fundição Infernal", "O Núcleo"]
const FIM := [1, 4, 6]
const META := 3
var fase := 0
var fundo := 0
var pontos := [0, 0, 0]
var visitados := 1
var repeticoes := 0
var passagens := 0
var venceu := false
var _anterior := -1
var _baralho: Array[int] = []
var _sorteio := RandomNumberGenerator.new()

func _init(semente: int = 0) -> void:
	if semente == 0:
		_sorteio.randomize()
	else:
		_sorteio.seed = semente

func falta() -> int:
	return META - int(pontos[fase])

func acertar() -> bool:
	if venceu or falta() == 0:
		return false
	pontos[fase] += 1
	return true

func _sortear_visto() -> int:
	# Sorteio separado do gerador de obstáculos, sem repetir o fundo atual.
	# Com só dois cenários, a única opção justa é alternar.
	var candidatos: Array[int] = []
	for rodada in 2:
		if _baralho.is_empty() or rodada == 1:
			_baralho.clear()
			for i in visitados:
				_baralho.append(i)
		for i in _baralho:
			if i != fundo and (visitados < 3 or i != _anterior):
				candidatos.append(i)
		if not candidatos.is_empty():
			break
	var destino := candidatos[_sorteio.randi_range(0, candidatos.size() - 1)]
	_baralho.erase(destino)
	return destino

func concluir_passagem(numero: int) -> bool:
	# Chamado na saída real do túnel. O evento de entrada e o voo não contam duas vezes.
	if venceu or numero != passagens + 1:
		return false
	passagens = numero
	var destino := visitados
	if visitados <= FIM[fase]:
		visitados += 1
	elif falta() > 0:
		destino = _sortear_visto()
		repeticoes += 1
	elif fase == FIM.size() - 1:
		venceu = true
		return true
	else:
		fase += 1
		visitados += 1
		repeticoes = 0
		_baralho.clear()
	_anterior = fundo
	fundo = destino
	return true
