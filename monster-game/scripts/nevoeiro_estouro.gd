extends RefCounted

const FRASE := "BIZARRO!"


func pintar(canvas: Node2D, font: Font, origem: Vector2, sala: Rect2, tempo: float) -> void:
	if tempo < 0.0 or tempo > 1.41:
		return
	var centro := Vector2(clampf(origem.x + 165.0, sala.position.x + 211.0, sala.end.x - 211.0),
		clampf(origem.y - 103.0, sala.position.y + 181.0, sala.end.y - 235.0))
	var calor := Color(.96, .62, .26)
	var violeta := Color(.61, .47, .74)
	choque(canvas, origem, tempo, calor, .2, 127.0)
	choque(canvas, centro + Vector2(141.0, -38.0), tempo - .15, violeta, 1.3, 94.0)
	choque(canvas, centro + Vector2(-126.0, 31.0), tempo - .26, calor, 2.0, 71.0)

	var entrada := smoothstep(.105, .31, tempo)
	var visivel := entrada * (1.0 - smoothstep(.96, 1.38, tempo))
	if visivel <= .001:
		return
	var pulo := 1.0 + .18 * sin(PI * smoothstep(.12, .74, tempo))
	var passo := centro + Vector2(0.0, -17.0 * entrada)
	canvas.draw_set_transform(passo, -.074 + .025 * sin(tempo * 32.0), Vector2.ONE * pulo)
	estrela(canvas, Vector2(168.0, 66.0), 17, .8, Color(.19, .13, .24, visivel * .97),
		Color(.89, .62, .31, visivel * .96))
	var tamanho := 56
	var largura := font.get_string_size(FRASE, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var escala := minf(1.0, 257.0 / largura)
	var legenda := Vector2(-largura * .5, (font.get_ascent(tamanho) - font.get_descent(tamanho)) * .48)
	canvas.draw_set_transform(passo, -.074 + .025 * sin(tempo * 32.0), Vector2.ONE * pulo * escala)
	canvas.draw_string_outline(font, legenda + Vector2(0.0, 4.0), FRASE,
		HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 16, Color(.051, .027, .079, visivel))
	canvas.draw_string(font, legenda + Vector2(0.0, 2.0), FRASE, HORIZONTAL_ALIGNMENT_LEFT,
		-1, tamanho, Color(.85, .50, .24, visivel))
	canvas.draw_string(font, legenda, FRASE, HORIZONTAL_ALIGNMENT_LEFT,
		-1, tamanho, Color(1.0, .94, .76, visivel))
	canvas.draw_set_transform(Vector2.ZERO)


func choque(canvas: Node2D, centro: Vector2, tempo: float, cor: Color,
		semente: float, alcance: float) -> void:
	if tempo < 0.0 or tempo > .71:
		return
	var progresso := clampf(tempo / .71, 0.0, 1.0)
	var onda := 1.0 - pow(1.0 - progresso, 2.4)
	var perda := (1.0 - smoothstep(.23, .71, tempo)) * smoothstep(0.0, .068, tempo)
	var raio := lerpf(14.0, alcance, onda)
	if perda <= .001:
		return
	var nucleo := (1.0 - smoothstep(.08, .25, tempo)) * perda
	canvas.draw_set_transform(centro, semente * .14)
	if nucleo > .001:
		estrela(canvas, Vector2(raio, raio * .58), 11, semente,
			Color(cor, nucleo * .44), Color(1.0, .93, .79, nucleo * .91))
	canvas.draw_arc(Vector2.ZERO, raio, semente, semente + TAU * .83, 46,
		Color(cor, perda * .64), lerpf(5.0, 1.2, onda), true)
	for i in range(21):
		var a := i * TAU / 21.0 + sin(i * 7.14 + semente) * .25 + semente
		var direcao := Vector2.from_angle(a) * Vector2(1.0, .72)
		var curso := raio * (.78 + .3 * sin(i * 3.13 + semente))
		var ponta := direcao * curso
		canvas.draw_line(ponta, ponta + direcao * (6.0 + onda * (6.0 + 13.0 * absf(cos(i)))),
			Color(cor.lerp(Color("fff2d9"), .38), perda * (.62 + (i % 3) * .14)),
			1.7 + (i % 3) * .7, true)
	canvas.draw_set_transform(Vector2.ZERO)


func estrela(canvas: Node2D, raio: Vector2, pontas: int, semente: float,
		miolo: Color, borda: Color) -> void:
	var forma := PackedVector2Array()
	for i in range(pontas * 2):
		var a := i * PI / pontas + semente
		var r := .70 if i % 2 else .95 + .12 * sin(i * 12.1 + semente)
		forma.append(Vector2.from_angle(a) * raio * r)
	canvas.draw_colored_polygon(forma, miolo)
	forma.append(forma[0])
	canvas.draw_polyline(forma, borda, 2.6, true)
