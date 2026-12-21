extends RefCounted
## O avanço da pista determina a interceptação. Depois da pegada, os instantes
## de soltar e de atingir o fecho usam o mesmo relógio da simulação.
enum Etapa { ESPERA, ARMAR, VINDO, PEGAR, DEVOLVER, ACERTO, ERRO, ESQUIVA }
enum Carga { FOGO, PLASMA, IMA }
const COR := [Color("ff9238"),Color("d78aff"),Color("38ffdf")]
const ALTA := 167.
const CENTRO := 149.
const SAIDA := .24
const SOLTAR := .44
const IMPACTO := 1.06
const LARGURA := 374.
const ALTURA := 290.
var estado := Etapa.ESPERA
var portador := -1
var pegou := -80.
var origem := Vector2.ZERO
var punho := Vector2.ZERO
var saida := Vector2.ZERO
var instante := -80.
var toque := Vector2.ZERO
var lancamento := Vector2.ZERO
var segundos := 3.

var tipo: int = Carga.FOGO
var em_chamas := false
var anunciou := false
var abriu := false
var altura_no_toque := 0.

# Ordem fixa e legível. A terceira carga muda em cada série e é a única
# que o ímã segura. Uma falha repete o mesmo gesto após a recuperação.
const SERIES := [[Carga.FOGO,Carga.PLASMA,Carga.IMA],
	[Carga.PLASMA,Carga.IMA,Carga.FOGO],[Carga.IMA,Carga.FOGO,Carga.PLASMA],
	[Carga.FOGO,Carga.FOGO,Carga.IMA]]

func proximo(f) -> int:
	return SERIES[mini(3,f.devolvidos)][f.desvios]

func tempo(f) -> float:
	return [1.93,1.73,1.56][f.nivel]-.094*f.devolvidos-.041*f.desvios

func armar(f) -> void:
	# Um erro repete a manobra. Os acertos já obtidos vivem no capítulo.
	em_chamas = f.devolvidos>=3
	tipo=proximo(f)
	anunciou = false
	abriu = false
	estado = Etapa.ARMAR
	segundos = tempo(f)
	portador = -1

func fracao(r) -> float:
	var f = r.fabrica
	if estado not in [Etapa.ARMAR,Etapa.VINDO]: return 0.
	return clampf((r.world_px-f.inicio)/maxf(1.,f.alvo-f.inicio-r.ANCHOR),0.,1.)

func agir() -> bool:
	return estado==Etapa.VINDO and segundos<=[.76,1.15,.49][tipo]

func dica(f) -> String:
	if estado == Etapa.PEGAR: return "O ímã pegou!"
	if estado == Etapa.DEVOLVER: return ["Bola de fogo!", "Reversão de plasma!", "Pulso magnético!"][tipo]
	var n: int = f.devolvidos
	var msg := "3 desvios carregam o ímã"
	if estado in [Etapa.ARMAR,Etapa.VINDO]:
		msg = ["Salto alto", "Fique no chão", "Passe pelo meio"][tipo]
		if agir(): msg = ["PULE E SEGURE!", "NÃO PULE!", "TOQUE CURTO!"][tipo]
	elif n>0: msg = "Próxima sequência"
	return msg

func intervalo(nivel:int) -> Vector2:
	match tipo:
		Carga.FOGO: return Vector2([83.,105.,120.][nivel],INF)
		Carga.PLASMA: return Vector2(-INF,[49.,37.,26.][nivel])
		_: return Vector2([41.,52.,62.][nivel],[166.,152.,141.][nivel])

func acerta(nivel:int,altura:float) -> bool:
	var zona := intervalo(nivel)
	return altura>=zona.x and altura<=zona.y

func cor() -> Color:
	return COR[tipo]

func dica_erro() -> String:
	match tipo:
		Carga.FOGO: return "Segure o salto por mais tempo!"
		Carga.PLASMA: return "Deixe a caixa passar por cima!"
		_: return "Solte mais cedo!" if altura_no_toque>CENTRO-20. else "Toque curto entre as caixas!"

func idade(r) -> float:
	return r.elapsed-instante if estado in [Etapa.ERRO,Etapa.ACERTO,Etapa.ESQUIVA] else 99.

func posicao(r) -> Vector2:
	var f = r.fabrica
	var x := minf(865.,r.view_right-228.)
	var entrada := 1.-smoothstep(0.,2.26,(r.world_px-f.tramo_inicio)/maxf(1.,r.speed))
	var t: float = r.elapsed
	x += sin(t*1.38)*34. + sin(t*.69)*23. + entrada*520.
	if estado==Etapa.ACERTO:
		x += 29.*sin(clampf(idade(r)/.65,0.,1.)*PI)
	return Vector2(x,r.FLOOR-49.)

func apoio(r) -> Vector2:
	return posicao(r)-Vector2(0.,LARGURA*.151)

func fecho(r) -> Vector2:
	var f = r.fabrica
	var furia: float = float(f.devolvidos)/f.resistencia()
	return apoio(r)+Vector2(-86.,-446.*(1.+.014*sin(r.elapsed*(3.5+furia*1.9))))*ALTURA/938.

# Só o último trecho acompanha o chão. A parábola usa o ponto de queda
# na tela, e não a posição futura da caixa no mundo a cada quadro.
func queda(r) -> float:
	var f = r.fabrica
	var distancia: float = maxf(1.,f.alvo-f.inicio-r.ANCHOR)
	return clampf(1.-.49*(lancamento.x-r.ANCHOR)/distancia,.60,.89)

func trajetoria(r) -> Vector2:
	var f = r.fabrica
	var k := fracao(r)
	var fim := queda(r)
	var u := clampf((k-SAIDA)/(fim-SAIDA),0.,1.)
	var x: float = f.alvo-r.world_px
	var solo: float = r.ground_y(x)-[36.,ALTA,CENTRO][tipo]
	if k>=fim:
		var quique := clampf((k-fim)/(1.-fim),0.,1.)
		if tipo==Carga.PLASMA: return Vector2(x,solo-12.*sin(TAU*quique))
		if tipo==Carga.IMA: return Vector2(x,solo)
		return Vector2(x,solo-absf(sin(TAU*quique))*26.*(1.-quique))
	var alcance: float = f.alvo-f.inicio-r.ANCHOR
	var chegada: float = r.ANCHOR+(1.-fim)*alcance
	var espaco := maxf(0.,lancamento.x-chegada)
	var tangente := minf(espaco*.81,alcance*(fim-SAIDA)/3.)
	x = bezier_interpolate(lancamento.x,lancamento.x-espaco*.18,chegada+tangente,chegada,u)
	return Vector2(x,lerpf(lancamento.y,solo,u)-4.*u*(1.-u)*[85.,46.,32.][tipo])

func corpo(r) -> Vector2:
	for i in r.members.size():
		var m: Dictionary = r.members[i]
		if m.id==portador and not m.falling:
			return Vector2(r.member_x(i),m.y-r.member_depth(i))
	return punho

func mao(r, t: float) -> Vector2:
	var cima := smoothstep(.14,.31,t)
	var lance := smoothstep(.33,SOLTAR,t)
	var q := corpo(r)+Vector2(86.-21.*cima+42.*lance,-45.-11.*cima-24.*lance)
	return origem.lerp(q,smoothstep(.0,.14,t))

func arco(r, t: float) -> Vector2:
	var k := clampf((t-SOLTAR)/(IMPACTO-SOLTAR),0.,1.)
	var alvo := fecho(r)
	var y := -4.*k*(1.-k)*112.
	if tipo==Carga.PLASMA: y = -74.*sin(PI*k)+sin(k*TAU*1.5)*32.
	if tipo==Carga.IMA: y = 22.*sin(TAU*k)
	return saida.lerp(alvo,k)+Vector2(0.,y)

func deslocamento() -> Vector2:
	# Posição da caixa quando se desprende da mão, por gesto de arremesso.
	return [Vector2(-178.,-146.),Vector2(-158.,-243.),Vector2(-168.,-192.)][tipo]

func atualizar(g) -> void:
	var r = g.runner
	var f = r.fabrica
	if estado in [Etapa.ARMAR,Etapa.VINDO]:
		segundos = (f.alvo-r.world_px-r.ANCHOR)/maxf(r.speed,1.)
		if estado==Etapa.ARMAR and fracao(r)>=SAIDA:
			estado = Etapa.VINDO
			lancamento = apoio(r)+deslocamento()
			g.sound.play(["heavy_land","space_boost","guard"][tipo],-13)
			g.shake=maxf(g.shake,2.7)
		if estado==Etapa.VINDO and not abriu and fracao(r)>=queda(r)-.06:
			abriu = true
			g.sound.play(["metal_push","space_dash","space_boost"][tipo],-16)
		if agir() and not anunciou:
			anunciou = true
			if tipo!=Carga.PLASMA: g.sound.play("guard",-14)
		var i: int = r.leader_index()
		if i<0: return
		var m: Dictionary = r.members[i]
		if r.world_px+float(m.x)<f.alvo: return
		var solo: float = r.ground_y(m.x)
		origem = Vector2(m.x,solo-[36.,ALTA,CENTRO][tipo])
		altura_no_toque = solo-float(m.y)
		if m.get("agourinho_hidden",false) or not acerta(f.nivel,altura_no_toque):
			instante = r.elapsed
			estado = Etapa.ERRO
			toque = origem
			if tipo==Carga.IMA: toque.y = solo-(265. if altura_no_toque>CENTRO-20. else 33.)
			g.sound.play(["explosion","space_smash","glass_break"][tipo],-12)
			g.shake=maxf(g.shake,4.)
			f.julgar(r,false,f.Evento.TONEL,origem)
			f.mensagem(r,dica_erro(),1.85)
			return
		if f.desvios<2:
			instante=r.elapsed
			toque=origem
			estado=Etapa.ESQUIVA
			f.julgar(r,true,f.Evento.TONEL,origem)
			g.sound.play("guard",-15)
			return
		pegou = r.elapsed
		estado = Etapa.PEGAR
		portador = int(m.id)
		punho = Vector2(m.x,m.y)
		g.sound.play("metal_push",-12)
		return
	var t: float = r.elapsed-pegou
	if estado==Etapa.PEGAR and t>=SOLTAR:
		saida = mao(r,SOLTAR)
		estado = Etapa.DEVOLVER
		g.sound.play(["space_dash","space_boost","space_smash"][tipo],-13)
	if estado==Etapa.DEVOLVER and t>=IMPACTO:
		instante = r.elapsed
		estado = Etapa.ACERTO
		toque = fecho(r)
		f.julgar(r,true,f.Evento.TONEL,toque)
		var livre: bool = f.falta()==0
		if not livre: f.mensagem(r,"Fecho atingido!   %d/%d" % [f.devolvidos,f.resistencia()],1.95)
		g.shake = maxf(g.shake,6.2 if livre else 3.4)
		g.sound.play("glass_break" if livre else ["explosion","space_smash","smash"][tipo],-12)
		g.sound.play_extra("ape",-13)

