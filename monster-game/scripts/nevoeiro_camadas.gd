extends RefCounted

var terraco: Texture2D
var basalto: Texture2D
var teto: Texture2D
var tela: Rect2
var camera_inversa: Transform2D
var rolagem := 0.0
var subterraneo := false
var fundo: Transform2D
var perto: Transform2D
var teto_y := 0.0


func configurar(view: Rect2, inverse: Transform2D, distancia: float, altura: float, descida: bool) -> void:
	tela = view
	camera_inversa = inverse
	rolagem = distancia
	subterraneo = descida
	var eixo := tela.get_center().x
	var nivel_fundo := 529.0 + altura * .073 if descida else 486.0 - altura * .036
	var nivel_perto := 607.0 + altura * .048 if descida else 541.0 - altura * .041
	var declive_fundo := .026 if descida else -.019
	var declive_perto := .012 if descida else -.034
	fundo = plano(nivel_fundo, declive_fundo, eixo)
	perto = plano(nivel_perto, declive_perto, eixo)
	teto_y = minf(view.position.y - 42.0, -34.0) + altura * .033


func plano(nivel: float, declive: float, eixo: float) -> Transform2D:
	return Transform2D(Vector2(1.0, declive), Vector2.DOWN, Vector2(0.0, nivel - eixo * declive))


func apoio(x: float, ao_fundo: bool) -> Vector2:
	var camada := fundo if ao_fundo else perto
	return camada * Vector2(x, 0.0)


func pintar_chao(canvas: Node2D, ao_fundo: bool, alpha: float) -> void:
	var camada := fundo if ao_fundo else perto
	var rocha := basalto if subterraneo else terraco
	var altura := 107.0 if ao_fundo else 164.0
	var claridade := .85 if ao_fundo else .90
	var deslize := rolagem * (.083 if ao_fundo else .141)
	var junta := -altura * .065
	pintar_faixa(canvas, camada, rocha, altura, deslize, junta,
		Color(claridade, claridade, claridade, alpha * (.66 if ao_fundo else .90)))


func pintar_teto(canvas: Node2D, alpha: float) -> void:
	var topo := plano(teto_y, .006, tela.get_center().x)
	var altura := 177.0 + maxf(0.0, -tela.position.y) * .42
	pintar_faixa(canvas, topo, teto, altura, rolagem * .072 + 184.0, 0.0,
		Color(.77, .77, .77, alpha * .89))


func sombra(canvas: Node2D, x: float, raio: float, ao_fundo: bool, alpha: float) -> void:
	var camada := fundo if ao_fundo else perto
	var escala := Transform2D(0.0, Vector2(raio, raio * .072), 0.0, Vector2(x, 2.5))
	canvas.draw_set_transform_matrix(camera_inversa * camada * escala)
	canvas.draw_circle(Vector2.ZERO, 1.0, Color(.065, .063, .071, alpha), true, -1, true)
	canvas.draw_set_transform(Vector2.ZERO)


func pintar_faixa(canvas: Node2D, perfil: Transform2D, textura: Texture2D, altura: float,
		deslize: float, margem: float, cor: Color) -> void:
	var largura := float(textura.get_width()) / textura.get_height() * altura
	var faixa := floori((tela.position.x + deslize) / largura)
	var x := faixa * largura - deslize
	while x < tela.end.x:
		var espelho := posmod(faixa, 2) == 1
		var parte := Transform2D(Vector2.LEFT if espelho else Vector2.RIGHT, Vector2.DOWN,
			Vector2(x + (largura if espelho else 0.0), margem))
		canvas.draw_set_transform_matrix(camera_inversa * perfil * parte)
		canvas.draw_texture_rect(textura, Rect2(0.0, 0.0, largura, altura), false, cor)
		faixa += 1
		x += largura
	canvas.draw_set_transform(Vector2.ZERO)
