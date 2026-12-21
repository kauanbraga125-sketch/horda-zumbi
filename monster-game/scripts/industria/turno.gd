extends "res://scripts/industria/circuito.gd"
const Duelo = preload("duelo.gd")
var duelo := Duelo.new()
var desvios := 0
var reator := preload("reator.gd").new()
const Desafio = preload("desafio.gd")
const Aves = preload("aves.gd")
const Livro = preload("roteiro.gd")
enum Evento { NADA, GAIOLA, VOO, TONEL, BRASA, ARCO }
enum Tomada { PISTA, ENTRADA, ASAS, CHAMINES, MACACO, REATOR, VALE }
const TEMPOS := [0.0, 7.4, 6.0, 8.6, 12.6, 9.8, 15.6]
var ativo := false
var nivel := 1
var tunel := 0
var metros_antes := 0
var livre: Array[int] = []
var cena := Tomada.PISTA
var tempo := 0.0
var acao := Evento.NADA
var alvo := -1.0
var proxima := 0.0
var inicio := 0.0
var total := 0
var dado := false
var rele := preload("rele.gd").new()
var devolvidos := 0
var golpe := -80.0
var acerto := false
var ponto := Vector2.ZERO
var aviso := ""
var ate := 0.0
var pendente := false
var pausa_salvar := 0.0
var tramo_inicio := 0.0
var fase_ativa := 0
# Uma fila por sessão, inclusive quando o menu de testes recria o corredor.
static var _rodizio := Aves.Rodizio.new()
var bando: Array[String] = ["pipoco","agourinho","ferrugem"]
var ave_gaiola := ""
var trava := Desafio.new()
# Suporte em coordenadas do mundo, independente da resolução do objetivo.
var trilho_x := -1.
var centro_y := 0.
var entrada_gaiola := 0.
var mundo_no_toque := 0.

func iniciar(curso: Dictionary, extras: Array[int], rota: Array[int], ruas: Array[int]) -> void:
	ativo = curso.get("industrial", false)
	if not ativo:
		if not curso.is_empty() or extras.is_empty() or 2 not in rota: return
		var base := rota.find(2)
		livre.resize(rota.size())
		livre.fill(-1)
		for i in extras.size():
			var pos := base + i + 1
			rota.insert(pos, 2)
			livre.insert(pos, extras[i])
			if not ruas.is_empty(): ruas.insert(pos, -1)
		return
	fase = curso.level
	if fase in [0,1]: bando = _rodizio.trio(fase==1)
	fase_ativa = fase
	for i in fase: pontos[i] = 3
	nivel = curso.difficulty
	fundo = Livro.INICIO[fase]
	_anterior = fundo - 1
	visitados = fundo + 1
	tunel = curso.stage
	passagens = tunel
	metros_antes = curso.offset
	_sorteio.seed = int(curso.seed) ^ 14971
	cortar([Tomada.ENTRADA, Tomada.ASAS, Tomada.REATOR][fase])

func cortar(qual: int) -> void:
	cena = qual
	tempo = 0.0

func cinema(g, dt: float, pular := false) -> void:
	if cena == Tomada.PISTA: return
	var antes := tempo
	tempo += dt
	if not pular and cena==Tomada.ENTRADA and antes<3.55 and tempo>=3.55:
		g.sound.play("metal_push",-15)
	if not pular and cena==Tomada.ASAS and antes<2.8 and tempo>=2.8:
		g.sound.play("soul_capture",-16)
	if not pular and cena in [Tomada.VALE,Tomada.REATOR]:
		g.industria.desfecho.som(g,antes,tempo,cena==Tomada.VALE)
	if not pular and cena in [Tomada.CHAMINES,Tomada.MACACO]:
		g.industria.encontro.som(g,antes,tempo,cena==Tomada.CHAMINES)
	if tempo < TEMPOS[cena] and not pular: return
	if cena in [Tomada.CHAMINES,Tomada.MACACO,Tomada.REATOR,Tomada.VALE]:
		# Atores e passarelas só são necessários durante estas cenas.
		for chave in ["vigias_do_ceu","sinal-pecas","sinal-pisos","travessia","vulto"]: g.industria.acervo.erase(chave)
	if cena==Tomada.ASAS:
		for chave in ["gaiola","travas"]: g.industria.acervo.erase(chave)
	if cena==Tomada.REATOR:
		for chave in ["cargas","gorila","esteira","fuligem"]: g.industria.acervo.erase(chave)
	g.jump_held = false
	g.jump_touches.clear()
	if cena == Tomada.VALE:
		g.story.reached_goal = true
		cortar(Tomada.PISTA)
		g.runner.finish()
		g.consume_run_events()
	else:
		cortar(Tomada.PISTA)

func visivel(r) -> int:
	if ativo: return fundo
	if livre.is_empty(): return -1
	var t: Dictionary = r.current_tunnel()
	var adiante: bool = not t.is_empty() and r.world_px >= t.entry + t.length * 0.5
	return livre[posmod(r.completed_tunnels + int(adiante), livre.size())]

func mensagem(r, valor: String, seg := 2.45) -> void:
	aviso = valor
	ate = r.elapsed + seg

# Ajustes exclusivos da campanha. A progressão por túnel continua sendo a do corredor.
func ajustar_ritmo(perfil: Dictionary) -> void:
	var intervalo: float = [1.09,1.,.96][nivel]
	if chefe()>=0 and falta()>0: intervalo *= 1.09
	perfil.pace_min *= intervalo
	perfil.pace_max *= intervalo
	perfil.speed = minf(1350.,maxf(305.,perfil.speed * [.96,1.,1.035][nivel]))
	if fase==0 and pontos[0]==1: perfil.recruit_chance = minf(.55,perfil.recruit_chance+.065)

func iniciar_trecho(r) -> void:
	duelo = Duelo.new()
	# O próximo túnel conserva a série, sem carregar explosões pelo túnel.
	reator.momento=-100.
	reator.devolucao=false
	tramo_inicio = r.world_px
	trilho_x = -1.
	ave_gaiola = ""
	trava = Desafio.new()
	proxima = r.world_px + maxf(840.0, r.speed * (2.8 if repeticoes else 4.8))
	total = 0
	acao = Evento.NADA
	alvo = -1.0
	if repeticoes: mensagem(r, "NOVA CHANCE    •    %d/3 MANTIDOS" % pontos[fase], 2.25)

func passagem(g) -> void:
	var r = g.runner
	tunel = r.completed_tunnels
	if venceu:
		cortar(Tomada.VALE)
		g.sound.play("explosion", -9)
		return
	if fase_ativa != fase:
		fase_ativa = fase
		pendente = not Livro.salvar(g, fase)
		if fase == 1 and r.bird.id.is_empty():
			var perfil: Dictionary = g.data.duplicate(true)
			Livro.liberar_ave(perfil)
			r.bird.configure(perfil)
		if fase == 2 and not pendente:
			mensagem(r, "Voo livre e Ninho liberados!" if g.data.bird_access else "Voo livre! Ninho por 30 diamantes", 4.4)
		g.story.fase_fabrica = fase
		g.sound.play("challenge", -12)
		cortar(Tomada.ASAS if fase == 1 else Tomada.REATOR)
	elif not repeticoes and fundo in [3, 4]:
		cortar(Tomada.CHAMINES if fundo == 3 else Tomada.MACACO)
		g.sound.play("tunnel", -14)
	iniciar_trecho(r)

func chefe() -> int:
	if not ativo: return -1
	if fase == 1 and visitados >= 5: return 0
	if fase == 2: return 1
	return -1

func objetivo() -> int:
	if falta() <= 0: return Evento.NADA
	if fase == 0: return Evento.GAIOLA
	if fase == 1:
		if pontos[1] < 2: return Evento.VOO
		return Evento.TONEL if visitados >= 5 else Evento.NADA
	if pontos[2] == 2 and visitados < 7: return Evento.NADA
	return Evento.ARCO if reator.tipo(self)==reator.Golpe.RAIO else Evento.BRASA

func em_missao_aerea() -> bool:
	return ativo and cena == Tomada.PISTA and objetivo() == Evento.VOO

func altura_voo() -> int:
	return [27, 30, 33][nivel] + pontos[1] * 11

func resistencia() -> int:
	return 4

func dica() -> String:
	if falta() == 0:
		return ["Gaiolas abertas. Siga até o túnel.", "Gorila livre! Siga até a fundição.", "O Núcleo apagou! Alcance o túnel."][fase]
	match objetivo():
		Evento.GAIOLA:
			if acao==Evento.GAIOLA: return trava.indicacao()
			return ["Salte na fechadura dourada", "Próxima gaiola com correntes", "Salte quando o raio apagar"][pontos[0]]
		Evento.VOO: return "Toque no relé a %d m de altura." % altura_voo()
		Evento.TONEL: return duelo.dica(self)
		Evento.ARCO, Evento.BRASA: return reator.dica(self)
	return "Encontre o gorila no laboratório" if fase == 1 else "Persiga o Fundidor até o Núcleo"

func oferecer(r) -> void:
	var tipo := objetivo()
	if tipo == Evento.NADA or r.world_px < proxima: return
	if tipo==Evento.GAIOLA and total>=2: return
	proxima = r.world_px + 0.22 * r.speed
	if not r.power_eligible() or r.bonus_director.active(r) or r.bird_route_blocked: return
	var t: Dictionary = r.current_tunnel()
	if t.is_empty() or t.entry - r.world_px < r.speed * 4.3: return
	if tipo == Evento.VOO:
		if not r.sewer.encounter.offer(r, false, "space"): return
		dado = false
	else:
		var frente: float = clampf(r.speed * [2.25, 1.95, 1.70][nivel], 530.0, 1010.0)
		# Mesmo se o circuito repetir muitas vezes, o aviso precede a janela do salto.
		if tipo==Evento.GAIOLA: frente = maxf(frente,r.speed*1.30)
		if tipo==Evento.TONEL:
			frente = r.speed*duelo.tempo(self)
		if fase==2: frente=r.speed*reator.tempo(self)
		var x: float = r.ANCHOR + frente
		var margem := 240.
		if tipo==Evento.TONEL:
			# A manobra que exige ficar no chão não pode coincidir com um salto
			# obrigatório ou com o fim de um salto sobre um obstáculo.
			margem = maxf(margem,r.speed*(1.22 if duelo.proximo(self)==Duelo.Carga.PLASMA else .89))
		if tipo==Evento.ARCO: margem=maxf(margem,r.speed*1.22)
		# Deixe espaço para pousar depois de um salto alto, sem apagar obstáculos.
		var pouso := 220.
		if (tipo==Evento.TONEL and duelo.proximo(self)==Duelo.Carga.FOGO) or tipo==Evento.BRASA:
			pouso = maxf(pouso,r.speed*.58)
		if not r.safe_world_position(r.world_px + x) or not r.moving_lane_safe(x,margem,pouso): return
		if r.members.any(func(m):return m.falling): return
		for e in r.entities:
			if e.taken: continue
			if e.kind in ["gap", "collapse", "air_bomb", "bullet", "helicopter"] and e.x + e.width >= r.ANCHOR - 80 and e.x < x + 180: return
		acao = tipo
		inicio = r.world_px
		alvo = inicio + x
		if tipo == Evento.TONEL: duelo.armar(self)
		if fase==2: reator.armar(self)
		if tipo == Evento.GAIOLA:
			trava = Desafio.new()
			trava.preparar(r,pontos[0],nivel)
			ave_gaiola = bando[pontos[0]]
			trilho_x = alvo
			centro_y = r.ground_y(x)-176.
			entrada_gaiola = r.elapsed
		r.events.append({"type":"industrial_alert"})
	total += 1
	var intervalo:float = [6.8,7.4,7.6][nivel] if tipo == Evento.VOO else 14.0
	if tipo==Evento.TONEL or fase==2: return # A resolução escolhe o intervalo dentro da série.
	proxima = r.world_px + r.speed * intervalo

func julgar(r, sucesso: bool, tipo: int, onde: Vector2) -> void:
	if tipo == Evento.NADA or tipo != objetivo() or falta() == 0: return
	if tipo==Evento.GAIOLA and not ave_gaiola.is_empty() and acao!=Evento.GAIOLA: return
	golpe = r.elapsed
	acerto = sucesso
	ponto = onde
	if tipo == Evento.GAIOLA:
		mundo_no_toque = r.world_px
	acao = Evento.NADA
	alvo = -1.0
	if tipo==Evento.TONEL:
		var pausa := 1.04 if not sucesso else (.96-.12*devolvidos if desvios==2 else .25-.061*devolvidos)
		proxima=r.world_px+r.speed*pausa
		if sucesso and desvios<2:
			desvios+=1
			mensagem(r,"Ímã carregando   •   %d/3"%desvios,.55)
			return
	if fase==2:
		var devolucao:=reator.resolver(r,sucesso,onde)
		if sucesso and not devolucao:
			mensagem(r,"Desvio   •   %d/%d"%[reator.elo,reator.SERIES[pontos[2]].size()],.56)
			return
	if sucesso:
		if tipo == Evento.TONEL:
			desvios=0
			devolvidos += 1
			if devolvidos >= resistencia(): acertar()
		else: acertar()
		var frase: String = ["", "Gaiola aberta!", "Relé capturado!", "Caixa devolvida!", "Circuito rompido!", "Circuito rompido!"][tipo]
		if falta() == 0: frase = ["Ferrugem está livre!", "A coleira quebrou!", "Energia cortada!"][fase]
		if tipo==Evento.GAIOLA and not ave_gaiola.is_empty():
			frase = Aves.nome(ave_gaiola)+" está livre!"
			if trava.pago>0: frase = Aves.nome(ave_gaiola)+" livre!   −2 zumbis"
			elif trava.alternativa: frase = Aves.nome(ave_gaiola)+" livre sem custo!"
		mensagem(r, frase, 1.85)
		r.events.append({"type":"industrial_hit","x":onde.x,"y":onde.y,"gaiola":tipo == Evento.GAIOLA})
	else:
		if tipo in [Evento.TONEL, Evento.ARCO, Evento.BRASA]: r.damage(r.leader_index(), "impact")
		var erro := "Tente de novo"
		if tipo==Evento.GAIOLA and not trava.falha.is_empty(): erro=trava.falha
		if fase==2:
			mensagem(r,reator.ACOES[reator.poder]+"   •   %d/%d" % [reator.elo,reator.SERIES[pontos[2]].size()],1.24)
		else: mensagem(r, erro+"   •   %d/3" % pontos[fase], 1.55)
		r.events.append({"type":"industrial_miss"})

func analisar(g) -> void:
	var r = g.runner
	if not ativo or cena != Tomada.PISTA or r.dead or r.bird.rescue_pending(): return
	if pendente and r.elapsed >= pausa_salvar:
		pendente = not Livro.salvar(g, fase_ativa)
		pausa_salvar = r.elapsed + 8.0
		if pendente: g.show_toast("Não foi possível salvar a fase. Tentando novamente.")
	if r.entered_tunnels > tunel:
		var t: Dictionary = r.current_tunnel()
		if r.completed_tunnels > tunel or (not t.is_empty() and r.world_px >= t.entry + t.length * 0.5):
			concluir_passagem(tunel + 1)
		if r.completed_tunnels > tunel: passagem(g)
		return
	if r.sky.active or r.space.active or r.sewer.active or r.active_count() <= 0: return
	if fase==2: reator.som(g)
	if acao == Evento.NADA:
		oferecer(r)
		return
	if acao==Evento.TONEL:
		duelo.atualizar(g)
		return
	if fase==2:
		reator.atualizar(g)
		return
	var i: int = r.leader_index()
	if i < 0: return
	var m: Dictionary = r.members[i]
	if acao==Evento.GAIOLA: trava.atualizar(r,m,alvo)
	if r.world_px + float(m.x) < alvo: return
	var altura: float = r.ground_y(m.x) - float(m.y)
	var precisa: float = [55.0, 73.0, 95.0][nivel]
	var ok := altura >= precisa
	if acao==Evento.GAIOLA: ok = trava.tentar(r,i,ok)
	julgar(r, ok, acao, Vector2(m.x, m.y - 55.0))

