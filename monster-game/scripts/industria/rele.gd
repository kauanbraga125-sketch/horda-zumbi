extends RefCounted
## Um único alvo de campanha por salto. A posição no mundo é fixada na decolagem.
enum Estado { INATIVO, LIVRE, CAPTURADO, PERDIDO }
const RAIO := Vector2(54.0, 61.0)
const NOMES := ["TURQUESA", "RUBI"]
var estado := Estado.INATIVO
var indice := 0
var metros := 0
var chegada := 0.0
var mundo := 0.0
var inicio := 0.0
var toque := Vector2.ZERO

func iniciar(r) -> void:
	var f = r.fabrica
	var s = r.sky
	estado = Estado.INATIVO
	f.dado = false
	if not f.em_missao_aerea() or r.entered_tunnels != f.tunel: return
	estado = Estado.LIVRE
	indice = f.pontos[1]
	metros = f.altura_voo()
	# No primeiro trajeto há uma janela de impulso. No segundo, duas.
	chegada = [[1.21, 1.39, 1.60],[1.84, 1.99, 2.16]][indice][f.nivel]
	mundo = s.start_world + r.ANCHOR + r.speed * chegada
	# O balão automático do voo livre desviaria a horda antes do relé.
	# Depois do trecho de precisão o percurso normal volta a valer.
	var fim: float = s.start_world + r.ANCHOR + r.speed * 3.55
	s.objects = s.objects.filter(func(o): return o.x > fim)

func posicao(r, idade: float) -> Vector2:
	return Vector2(mundo - r.world_px, r.FLOOR - 53.0 - metros*30.0 + 6.0*sin(idade*4.3))

func testar(r, anteriores: Dictionary, dx: float, dt: float) -> void:
	if estado != Estado.LIVRE: return
	var s = r.sky
	var f = r.fabrica
	var p := posicao(r, s.age)
	if not f.em_missao_aerea() or f.pontos[1] != indice:
		estado = Estado.INATIVO
		return
	var ultimo := posicao(r, s.age-dt) + Vector2(dx, 0)
	for m in r.members:
		if m.falling or m.get("agourinho_hidden", false): continue
		if not s.swept_pickup(m, anteriores, p, ultimo, RAIO): continue
		estado = Estado.CAPTURADO
		f.dado = true
		toque = p
		inicio = s.age
		f.julgar(r, true, f.Evento.VOO, p)
		return
	if p.x < r.view_left - 80.0:
		perder(r)

func perder(r) -> void:
	estado = Estado.PERDIDO
	r.fabrica.mensagem(r, "Relé perdido! Tente na próxima mola.", 2.5)
	r.events.append({"type":"industrial_miss"})

func pousar(r) -> void:
	if estado == Estado.INATIVO: return
	if estado == Estado.LIVRE: perder(r)
	if r.fabrica.em_missao_aerea():
		r.fabrica.proxima = r.world_px + r.speed * 2.8
	estado = Estado.INATIVO

func comando(s) -> String:
	if estado == Estado.PERDIDO: return "AGUARDE O PRÓXIMO TRAMPOLIM"
	if estado == Estado.CAPTURADO: return "RELÉ %s CAPTURADO!" % NOMES[indice]
	if s.age > chegada+.3: return "BUSQUE O RELÉ NA PRÓXIMA MOLA"
	if s.charges == 2 and s.age < 1.12:
		return "TOQUE PARA DAR IMPULSO!" if s.age >= .54 else "PREPARE O IMPULSO"
	if indice == 1 and s.charges == 1 and s.age < 1.89:
		return "TOQUE DE NOVO!" if s.age >= 1.32 else "PREPARE O SEGUNDO IMPULSO"
	return "ALCANCE O RELÉ %s" % NOMES[indice]


# Mostra a aproximação pela frente da horda mesmo se ela ficar abaixo do alvo.
# A câmera retorna pelo mesmo arco, sem saltar no quadro da colisão.
func enquadramento(s, zoom: float, atual: float) -> float:
	if estado == Estado.INATIVO: return atual
	var h: float = s.altitude*zoom
	var vista := maxf(h-55.,0.)*smoothstep(55.,128.,h)
	var volta := smoothstep(chegada-.44,chegada+.58,s.age)
	return lerpf(vista,atual,volta)

func orientar(s) -> bool:
	if estado == Estado.INATIVO: return false
	if estado == Estado.CAPTURADO: return s.age-inicio < 1.35
	if estado == Estado.PERDIDO: return s.age < chegada+1.8
	return true
