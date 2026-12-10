extends RefCounted

enum Tipo { CASCO, CAPUZ, MAO, COSTELAS, MANDIBULA, OLHOS }

const ANTIGO := Vector2(208, 224)
const BIZARRO := Vector2(304, 280)
const PASSOS := [0, 1, 2, 1]

var atlas: Texture2D
var estranhos: Texture2D


static func voa(tipo: int) -> bool:
	return tipo in [Tipo.COSTELAS, Tipo.OLHOS]


static func marcador(tipo: int) -> float:
	if voa(tipo):
		return 72.0
	return 121.0 if tipo == Tipo.MAO else 107.0


func sprite(canvas: Node2D, tipo: int, segundos: float, ancora: Vector2,
		magnitude: float, alpha: float, rotacao: float = 0.0) -> void:
	var cor := Color(1.0, 1.0, 1.0, alpha)
	if tipo < Tipo.MAO:
		var folga := .031 * sin(segundos * 6.2)
		var escala := Vector2(-.53 * (1.0 - folga), .53 * (1.0 + folga)) * magnitude
		canvas.draw_set_transform(ancora, rotacao, escala)
		canvas.draw_texture_rect_region(atlas, Rect2(-104.0, -208.0, ANTIGO.x, ANTIGO.y),
			Rect2(Vector2(0.0, tipo * ANTIGO.y), ANTIGO), cor)
	else:
		var fps := 9.2 if voa(tipo) else 5.9
		var pose: int = PASSOS[posmod(floori(segundos * fps), PASSOS.size())]
		var origem := Vector2(152.0, 146.0 if voa(tipo) else 246.0)
		var escala := .69 if tipo == Tipo.MANDIBULA else .61
		var tile := Vector2(pose, tipo - Tipo.MAO) * BIZARRO
		canvas.draw_set_transform(ancora, rotacao, Vector2.ONE * escala * magnitude)
		canvas.draw_texture_rect_region(estranhos, Rect2(-origem, BIZARRO), Rect2(tile, BIZARRO), cor)
	canvas.draw_set_transform(Vector2.ZERO)
