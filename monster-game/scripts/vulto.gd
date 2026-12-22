extends RefCounted
## A arena não grava progresso. O capítulo confere o último golpe e faz um único crédito.
const Reator=preload("res://scripts/industria/reator.gd")
const Duelo=preload("res://scripts/industria/duelo.gd")
const Finta=preload("res://scripts/coveiro_feints.gd")
const Salto=preload("res://scripts/sky.gd")
const FLOOR:=582.
const ANCHOR:=263.
const VEL:=328.
const FASES:=[3,3,4]
const CEUS:=[5,6,7]
const AVISO:=["SEGURE PARA PULAR","FIQUE NO CHÃO","SALTO LONGO","TOQUE CURTO"]
const TITULOS:=["A CAPELA","A AVENIDA","A FUNDIÇÃO","ALÉM DAS NUVENS"]
const IMPACTO:=.46
enum { PERDEU=-1, RODANDO, VIRAR, FIM }
var nivel:=1
var fase:=0
var vida:=5
var vida_max:=5
var idade:=0.
var desde:=0.
var acertos:=0
var total:=0
var atraso:=0.
var duracao:=0.
var tempo:=0.
var sinal:=false
var poder:=-1
var invertido:=false
var ferida:=-20.
var atingiu:=-20.
var devolveu:=-20.
var origem:=Vector2.ZERO
var segurando:=false
var fim:=0
var aleatorio:=RandomNumberGenerator.new()
var reator:=Reator.new()
var duelo:=Duelo.new()
var sons:Array[String]=[]
# Interface de corrida usada por sky.gd. O voo não altera a pista de entrada.
var sky=Salto.new()
var corpo:Dictionary={"id":0,"x":ANCHOR,"y":FLOOR,"vy":0.,"falling":false,"air_time":0.}
var members:Array[Dictionary]=[corpo]
var events:Array[Dictionary]=[]
var world_px:=0.
var transform_left:=0.
var perk_left:=0.
var hit_grace:=0.
var speed:=VEL
var quedas:=0
var lancamentos:=0
var proxima:=0.
var altura_alvo:=0.
var perigo:=0.
var duplo_ceu:=false
var ataque:=0
var passou_raio:=false
var y_chefe:=288.
var dica:=""
var ate:=-1.
var ultima_fase:=0
func leader_index()->int:return 0
func active_count()->int:return 2
func meta()->int:return CEUS[nivel] if fase==3 else FASES[fase]
func falar(s:String,d:float)->void:
	dica=s
	ate=idade+d

func iniciar(dif:int,semente:int)->void:
	nivel=clampi(dif,0,2)
	aleatorio.seed=semente
	vida_max=[7,5,4][nivel]
	vida=vida_max
	mudar(0)

func mudar(indice:int)->void:
	ultima_fase=fase
	fase=indice
	desde=idade
	fim=RODANDO
	acertos=0
	atraso=0.
	segurando=false
	corpo.y=FLOOR
	corpo.vy=0.
	sinal=false
	if fase<3:programar(true)
	else:
		fazer_mola()
		falar("Pule e caia sobre o trampolim",2.45)

func reiniciar()->void:
	vida=vida_max
	ferida=-20.
	atingiu=-20.
	devolveu=-20.
	sky.reset()
	total=[0,3,6,10][fase]
	mudar(fase)

func programar(inicio:=false)->void:
	var opcoes:Array=[[0,1,0,1,2],[0,1,3,1,3],[0,1,2,3,2,3]][fase].duplicate()
	if inicio:opcoes=[[0],[3,1],[2,3]][fase]
	else:opcoes.erase(poder)
	poder=opcoes[aleatorio.randi_range(0,opcoes.size()-1)]
	invertido=not inicio and poder in [0,1] and aleatorio.randf()<[.34,.51,.69][fase]
	reator.poder=poder
	duelo.tipo=[0,1,0,2][poder]
	duracao=[2.02,1.82,1.64][nivel]-.135*fase-.033*acertos+aleatorio.randf_range(-.11,.17)
	if inicio:duracao+=1.62
	if invertido:duracao=maxf(1.54,duracao)
	tempo=duracao
	sinal=false

func limiar()->float:return [.74,1.02,.73,.47][poder]
func aparencia()->int:return 1-poder if invertido and tempo>1.13 else poder
func comando(baixo:bool)->void:
	if not baixo:
		segurando=false
		return
	if segurando or fim!=RODANDO or atraso>0.:return
	segurando=true
	if sky.active:
		if sky.charges>0:sky.impulse(self)
		else:falar("Sem brasa • procure outra mola",.95)
	elif corpo.y>=FLOOR-.001 and corpo.vy>=0.:
		HordeBalance.launch(corpo)
		sons.append("jump")

func dano()->void:
	if idade-ferida<.84:return
	vida-=1
	ferida=idade
	sons.append("smash")
	if vida<=0:
		fim=PERDEU
		segurando=false

func devolver(p:Vector2)->void:
	devolveu=idade
	origem=p
	total+=1
	acertos+=1
	sons.append("space_dash")
	if acertos>=meta():atraso=1.28

func acertar_pista()->void:
	var h:float=FLOOR-corpo.y
	var acertou:=duelo.acerta(nivel,h) if fase==1 else reator.evitar(h,nivel)
	if acertou:devolver(Vector2(ANCHOR,corpo.y-59.))
	else:
		dano()
		falar("Tente de novo  •  "+AVISO[poder],.86)
	if atraso<=0.:
		programar()
		if not acertou:
			tempo+=.34
			duracao+=.34

func fazer_mola()->void:
	sky.active=false
	sky.pending=true
	sky.altitude=0.
	sky.velocity=0.
	sky.charges=0
	sky.pad_world=world_px+ANCHOR+VEL*2.53
	sky.bursts.clear()
	sky.objects.clear()
	corpo.y=FLOOR
	corpo.vy=0.
	sinal=false
	segurando=false

func ate_mola()->float:return (sky.pad_world-world_px-ANCHOR)/VEL
func decolar()->void:
	corpo.y=FLOOR-sky.PAD_HEIGHT
	sky.pending=false
	sky.launch_flight(self,corpo)
	lancamentos+=1
	sons.append("space_boost")
	falar("Use as brasas para alcançar a pena",1.88)
	proximo_voo(true)

func proximo_voo(primeiro:=false)->void:
	ataque=aleatorio.randi_range(0,2)
	proxima=idade+(2.25 if primeiro else aleatorio.randf_range(2.12,2.44)-.04*nivel)
	altura_alvo=1068. if primeiro else maxf(660.,sky.altitude+aleatorio.randf_range(322.,839.))
	var lado:=1. if aleatorio.randf()>.5 else -1.
	perigo=altura_alvo+lado*[415.,355.,325.][nivel]
	duplo_ceu=not primeiro and acertos>=3 and ataque==2
	passou_raio=false

func alvo_x()->float:return ANCHOR+(proxima-idade)*392.
func proj(h:float)->float:return FLOOR+maxf(0.,sky.altitude*.348-263.)-.348*h
func pe()->float:return proj(sky.altitude) if sky.active else float(corpo.y)

func movimento(dt:float)->void:
	var antes:=Vector2(ANCHOR,corpo.y)
	if corpo.y<FLOOR or corpo.vy<0.:
		HordeBalance.integrate(corpo,dt,segurando)
		if corpo.y>=FLOOR:
			corpo.y=FLOOR
			corpo.vy=0.
	if fase!=3:return
	if sky.contact(self,corpo,antes,dt*VEL):decolar()
	elif ate_mola()<-.43:
		sky.pad_world+=VEL*3.12
		sinal=false
		falar("Perdeu a mola? A próxima vem aí!",1.28)
	elif ate_mola()<.64 and not sinal:
		sinal=true
		sons.append("guard")

func voar(dt:float)->void:
	sky.flight_timers(self,dt)
	sky.apply_gravity(dt)
	sky.advance_altitude(dt)
	sky.peak=maxf(sky.peak,sky.altitude)
	while not sky.bursts.is_empty() and sky.age-sky.bursts[0].at>.85:sky.bursts.pop_front()
	while not events.is_empty():
		var e:Dictionary=events.pop_front()
		if e.type=="sky_boost":sons.append("space_boost")
	if sky.altitude<=0.:
		quedas+=1
		sons.append("heavy_land")
		fazer_mola()
		falar("Caia na próxima mola • dano preservado",2.04)
		return
	var dx:=alvo_x()-ANCHOR
	var dy:float=(altura_alvo-sky.altitude)*.348
	var dist:float=(perigo-sky.altitude)*.348
	var outro:float=2.*dy-dist
	var bateu:bool=absf(dist)<46. or (duplo_ceu and absf(outro)<44.)
	if not passou_raio and absf(dx)<(44. if ataque!=1 else 24.) and bateu:
		passou_raio=true
		dano()
		sky.knock_down(self,-290.)
		sky.objects.clear()
		falar("Desvie do olho vermelho",.85)
	elif not passou_raio and absf(dx)<43. and absf(dy)<=[80.,68.,59.][nivel]:
		devolver(Vector2(ANCHOR,pe()-52.))
		sky.charges=mini(sky.MAX_CHARGES,sky.charges+1)
		sky.touch_object(self,{"kind":"balloon"},origem,0)
		if atraso<=0.:proximo_voo()
	elif dx< -78.:
		if sky.charges>0:
			proxima=idade+1.66
			altura_alvo=maxf(590.,sky.altitude+315.)
			perigo=altura_alvo+391.
			duplo_ceu=false
			passou_raio=false
		else:
			proxima=idade+7.
			falar("Volte à pista e pegue outra mola",1.45)

func passo(dt:float)->void:
	if fim!=RODANDO:return
	idade+=dt
	world_px+=VEL*dt
	if devolveu>atingiu and idade-devolveu>=IMPACTO:
		atingiu=idade
		sons.append("explosion")
	var alvo:=clampf(267.+(pe()-350.)*.41+29.*sin(idade*1.63)-float(sky.velocity)*.092,173.,398.)
	y_chefe=lerpf(y_chefe,alvo,1.-exp(-2.25*dt))
	if atraso>0.:
		atraso-=dt
		if fase<3:movimento(dt)
		if atraso<=0.:
			if fase<2:mudar(fase+1)
			else:fim=VIRAR if fase==2 else FIM
		return
	if sky.active:voar(dt)
	else:movimento(dt)
	if fase==3:return
	tempo-=dt
	if tempo<limiar() and not sinal:
		sinal=true
		sons.append("guard")
	if tempo<=0.:acertar_pista()
