extends RefCounted
## Uma instância por tentativa. O relógio e a posição pertencem à corrida.
enum Tipo { COMUM, REFORCADA, ELETRICA }
const CUSTO := 2
var tipo := Tipo.COMUM
var alternativa := false
var inicio := 0.
var antes := 0.
var fim := 0.
var segundos := INF
var verde_desde := -1.
var encerrado_em := -1.
var salto_valido := false
var adiantado := false
var pago := 0
var origens: Array[Vector2] = []
var falha := ""
var onda_inicial := 0

static func abertura(nivel: int, velocidade: float) -> float:
	# Tempo que falta para a fechadura passar. A janela encolhe com a velocidade,
	# mas sempre permite ganhar a altura necessária com os atributos básicos.
	var pressao := clampf((velocidade-305.)/680.,0.,1.)
	return [0.74,0.67,0.60][nivel] - .115*pressao

func preparar(r, indice: int, nivel: int) -> void:
	tipo = indice as Tipo
	inicio = r.elapsed
	onda_inicial = r.jump_sequence
	antes = abertura(nivel,r.speed)
	fim = [.125,.16,.20][nivel]
	alternativa = tipo==Tipo.REFORCADA and r.active_count()<=CUSTO

func livre() -> bool:
	return tipo==Tipo.ELETRICA and (salto_valido or (verde_desde>=0. and encerrado_em<0.))

func atualizar(r, m: Dictionary, alvo: float) -> void:
	if tipo==Tipo.REFORCADA:
		# O preço só pode diminuir depois do aviso. Não cobrar ao recrutar no trajeto.
		if r.active_count()<=CUSTO: alternativa=true
		return
	if tipo!=Tipo.ELETRICA: return
	segundos = (alvo-r.world_px-float(m.x))/maxf(r.speed,1.)
	if verde_desde<0. and segundos<=antes and segundos>fim:
		verde_desde=r.elapsed
		r.events.append({"type":"industrial_ready"})
	if segundos<=fim and encerrado_em<0.: encerrado_em=r.elapsed
	# O início da onda é o toque que realmente gerou o salto. Os seguidores
	# decolam mais tarde, mas continuam sujeitos ao mesmo sinal do líder.
	var toque := float(r.wave_started.get(m.wave_id,-1.))
	salto_valido = int(m.wave_id)>onda_inicial and verde_desde>=0. and toque>=verde_desde and (encerrado_em<0. or toque<encerrado_em)

	adiantado = int(m.air_jumps)>0 and int(m.wave_id)>onda_inicial and (verde_desde<0. or toque<verde_desde)

func indicacao() -> String:
	if tipo==Tipo.REFORCADA:
		return "Horda pequena! Salte sem custo." if alternativa else "Salte para trocar 2 zumbis pela ave"
	if tipo==Tipo.ELETRICA:
		if salto_valido: return "No tempo certo!"
		if adiantado: return "Cedo demais! Espere o verde."
		if livre(): return "Sem corrente! Salte agora!"
		if encerrado_em>=0.: return "A corrente voltou!"
		return "Espere o sinal verde"
	return "Salte na fechadura dourada"

func tentar(r, lider: int, alto: bool) -> bool:
	var m: Dictionary = r.members[lider]
	if tipo==Tipo.ELETRICA and not salto_valido:
		falha="Saltou cedo demais" if adiantado else "Salte quando ficar verde"
		return false
	if not alto:
		falha="Salte mais alto" if int(m.wave_id)>onda_inicial else "Tente na próxima"
		return false
	if tipo!=Tipo.REFORCADA: return true
	# Ignora saltos iniciados antes do anúncio. Nunca toma a decisão pelo jogador.
	var toque := float(r.wave_started.get(m.wave_id,-1.))
	if toque<inicio or int(m.wave_id)<=onda_inicial:
		falha="Tente na próxima"
		return false
	if pago>0: return false
	if alternativa or r.active_count()<=CUSTO:
		alternativa=true
		return true
	# Escolher os dois últimos primeiro. Uma queda não conta como pagamento.
	var candidatos: Array[int] = []
	for i in r.members.size():
		if i!=lider and not r.members[i].falling and not r.members[i].get("agourinho_hidden",false):
			candidatos.append(i)
	candidatos.sort_custom(func(a,b): return r.members[a].x<r.members[b].x)
	if candidatos.size()<CUSTO:
		alternativa=true
		return true
	candidatos.resize(CUSTO)
	candidatos.sort()
	candidatos.reverse()
	for i in candidatos:
		var membro: Dictionary = r.members[i]
		origens.append(Vector2(membro.x,membro.y-50.))
		r.remove_member(i,"gaiola")
	pago=CUSTO
	r.refresh_formation()
	return true

