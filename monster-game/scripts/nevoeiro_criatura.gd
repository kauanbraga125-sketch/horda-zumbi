extends RefCounted

enum Forma { RASTEJANTE, PENDENTE, DIABOLICO, MANTO }

const COLUNAS := 30
const LINHAS := 24
const QUADROS := 40
const PERIODOS := [2.36, 3.52, 3.18, 3.86]
const POSICAO_PATAS := [.045, .17, .245, .60, .758, .943]
const POSICAO_JOELHOS := [.083, .211, .28, .537, .693, .911]
const FASE_PATAS := [.10, .61, .34, .55, .06, .76]

var textura: Texture2D
var forma: Forma
var periodo: float
var largura: float
var coordenadas := PackedVector2Array()
var triangulos := PackedInt32Array()
var poses: Array[PackedVector2Array] = []
var vertices := PackedVector2Array()
var cor := PackedColorArray([Color.WHITE])


func _init(sprite: Texture2D, criatura: Forma) -> void:
	textura = sprite
	forma = criatura
	periodo = PERIODOS[forma]
	largura = float(textura.get_width()) / textura.get_height()
	var pontos_por_linha := COLUNAS + 1
	for linha in range(LINHAS + 1):
		for coluna in range(COLUNAS + 1):
			coordenadas.append(Vector2(float(coluna) / COLUNAS, float(linha) / LINHAS))
			if coluna < COLUNAS and linha < LINHAS:
				var a := linha * pontos_por_linha + coluna
				var b := a + pontos_por_linha
				triangulos.append_array(PackedInt32Array([a, a + 1, b, a + 1, b + 1, b]))
	# As poses guardam apenas os vértices. Todos os quadros usam o mesmo sprite.
	for quadro in range(QUADROS):
		var fase := float(quadro) / QUADROS
		var onda := fase * TAU
		var patas: Array[Vector2] = []
		if forma == Forma.RASTEJANTE:
			for diferenca in FASE_PATAS:
				patas.append(passo(fase + diferenca))
		var pose := PackedVector2Array()
		for ponto in coordenadas:
			match forma:
				Forma.RASTEJANTE:
					pose.append(rastejar(ponto, onda, patas))
				Forma.PENDENTE:
					pose.append(esticar_tentaculos(ponto, onda))
				Forma.DIABOLICO:
					pose.append(bater_asas(ponto, onda))
				Forma.MANTO:
					pose.append(ondular_manto(ponto, onda))
		poses.append(pose)
	vertices.resize(coordenadas.size())


func atualizar_pose(segundos: float) -> void:
	var quadro := fposmod(segundos / periodo, 1.0) * QUADROS
	var inicio := mini(floori(quadro), QUADROS - 1)
	var anterior := poses[inicio]
	var proximo := poses[(inicio + 1) % QUADROS]
	var fracao := quadro - inicio
	for i in range(vertices.size()):
		vertices[i] = anterior[i].lerp(proximo[i], fracao)


func desenhar(canvas: Node2D, centro: Vector2, altura: float, inclinacao: float,
		opacidade: float, segundos: float) -> void:
	atualizar_pose(segundos)
	cor[0] = Color(.90, .90, .90, opacidade)
	var escala := Vector2(largura * altura, altura)
	canvas.draw_set_transform(centro - (escala * .5).rotated(inclinacao), inclinacao, escala)
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), triangulos, vertices,
		cor, coordenadas, PackedInt32Array(), PackedFloat32Array(), textura.get_rid())
	canvas.draw_set_transform(Vector2.ZERO)


func passo(fase: float) -> Vector2:
	const APOIO := .58
	const PASSADA := .040
	var ciclo := fposmod(fase, 1.0)
	if ciclo < APOIO:
		return Vector2(lerpf(PASSADA, -PASSADA, ciclo / APOIO), 0.0)
	var avanco := (ciclo - APOIO) / (1.0 - APOIO)
	return Vector2(lerpf(-PASSADA, PASSADA, smoothstep(0.0, 1.0, avanco)),
		-.163 * pow(sin(PI * avanco), 1.3))


func rastejar(p: Vector2, fase: float, patas: Array[Vector2]) -> Vector2:
	var entre_juntas := smoothstep(.63, .97, p.y)
	var pata := patas[0]
	var esquerda := lerpf(POSICAO_JOELHOS[0], POSICAO_PATAS[0], entre_juntas)
	for i in range(1, patas.size()):
		var direita := lerpf(POSICAO_JOELHOS[i], POSICAO_PATAS[i], entre_juntas)
		if p.x <= direita:
			pata = patas[i - 1].lerp(patas[i], clampf(inverse_lerp(esquerda, direita, p.x), 0.0, 1.0))
			break
		esquerda = direita
		pata = patas[i]
	var membro := smoothstep(.51, .97, p.y)
	var costelas := (1.0 - membro) * sin(fase * 2.0 - p.x * 2.6)
	var pescoco := smoothstep(.62, .92, p.x) * (1.0 - smoothstep(.56, .83, p.y))
	return p + pata * membro + Vector2(.005 * costelas,
		.021 * costelas + .045 * sin(fase - .46) * pescoco)


func esticar_tentaculos(p: Vector2, fase: float) -> Vector2:
	var sino := smoothstep(.09, .32, p.y) * (1.0 - smoothstep(.42, .64, p.y))
	var tentaculo := smoothstep(.39, .90, p.y)
	var lado := p.x - .55
	var atraso := fase - p.y * 7.0
	var curva := .116 * sin(atraso + lado * 3.1) + .030 * sin(fase * 2.0 - p.y * 5.2 + lado * 8.2)
	var alcance := .028 * cos(atraso + lado * 8.5) + .019 * sin(fase + lado * 7.2)
	return p + Vector2(.16 * lado * sin(fase) * sino + curva * tentaculo,
		.025 * cos(fase) * sino + alcance * tentaculo)


func bater_asas(p: Vector2, fase: float) -> Vector2:
	var esquerda := (1.0 - smoothstep(.19, .52, p.x)) * smoothstep(.10, .23, p.y)
	var direita := smoothstep(.66, .92, p.x) * smoothstep(.29, .45, p.y)
	var batida := sin(fase) + .17 * sin(2.0 * fase - .68)
	var asa := giro(p, Vector2(.46, .40), -.46 * batida) * esquerda
	asa += giro(p, Vector2(.71, .45), .56 * sin(fase - .40)) * direita
	var cranio := smoothstep(.38, .63, p.x) * (1.0 - smoothstep(.19, .43, p.y))
	var cabeca := giro(p, Vector2(.64, .35), .142 * sin(fase - .8)) * cranio
	var peito := sin(fase - 1.0) * (1.0 - smoothstep(.68, .95, p.y))
	return p + asa + cabeca + Vector2((p.x - .57) * .03 * peito, .015 * peito)


func ondular_manto(p: Vector2, fase: float) -> Vector2:
	var esquerda := 1.0 - smoothstep(.22, .47, p.x)
	var direita := smoothstep(.58, .86, p.x)
	var atraso := p.y * .92
	var pontas := giro(p, Vector2(.43, .28), .46 * sin(fase - atraso)) * esquerda
	pontas += giro(p, Vector2(.65, .28), -.52 * sin(fase - atraso - .75)) * direita
	var tecido := smoothstep(.22, .96, p.y)
	return p + pontas + tecido * Vector2(.066 * sin(fase - p.y * 5.5),
		.037 * cos(fase - p.x * 5.2))


func giro(p: Vector2, junta: Vector2, angulo: float) -> Vector2:
	var proporcao := Vector2(largura, 1.0)
	var relativo := (p - junta) * proporcao
	return (relativo.rotated(angulo) - relativo) / proporcao
